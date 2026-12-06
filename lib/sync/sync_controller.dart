import 'dart:async';

import 'package:flutter/widgets.dart';

import '../auth/auth_service.dart';
import '../data/repository.dart';
import '../state/app_state.dart';
import 'sync_engine.dart';
import 'sync_models.dart';
import 'sync_store.dart';

enum SyncStatus { idle, syncing, failed }

/// Keeps this phone and the server in step for the signed-in account.
///
/// - Signing in: a phone with records from before (no owner yet) uploads
///   them all, then pulls the account's; both are kept (UUIDs, no clashes).
/// - Syncs on sign-in, when the app comes back to the front, and a few
///   seconds after each local change. Offline is normal: changes wait in
///   the outbox and go with the next successful run.
/// - Signing out or deleting the account removes the account's data from
///   the phone ([clearLocal]), so the next account starts empty.
/// Design: docs/02 Dev/Supabase 연동과 로그인.md › 동기화.
class SyncController extends ChangeNotifier with WidgetsBindingObserver {
  SyncController({
    required this.state,
    required this.repository,
    required this.store,
    required this.remote,
    required this.auth,
    this.debounce = const Duration(seconds: 3),
  });

  final AppState state;
  final AppRepository repository;
  final SyncStore store;
  final SyncRemote remote;
  final AuthService auth;
  final Duration debounce;

  late final SyncEngine _engine = SyncEngine(store: store, remote: remote);

  SyncStatus _status = SyncStatus.idle;
  DateTime? _lastSynced;
  bool _ready = false;
  bool _healthSync = false;
  String? _attachedUser;
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;

  SyncStatus get status => _status;

  /// Last successful run on this app start.
  DateTime? get lastSynced => _lastSynced;

  /// False while a phone signs in to an account for the first time and the
  /// account's records are still coming: the app waits on a loading screen.
  bool get ready => _ready || !auth.signedIn;

  /// The account's choice to back up body weight and injuries.
  bool get healthSync => _healthSync;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    auth.addListener(_onAuth);
    state.onWrite = _schedule;
    _onAuth();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    auth.removeListener(_onAuth);
    if (state.onWrite == _schedule) state.onWrite = null;
    super.dispose();
  }

  void _set(SyncStatus s) {
    if (_status == s) return;
    _status = s;
    notifyListeners();
  }

  void _onAuth() {
    final uid = auth.user?.id;
    if (uid == _attachedUser) return;
    _attachedUser = uid;
    if (uid != null) unawaited(_attach(uid));
  }

  Future<void> _attach(String uid) async {
    try {
      await state.flush();
      final owner = await store.deviceValue(kSyncOwnerKey);
      if (owner == uid) {
        // Same account as last time: show the app now, sync behind it.
        _ready = true;
        notifyListeners();
      } else {
        if (owner != null) {
          // Another account's data (shouldn't be here: sign-out clears it).
          await store.clearAccountData();
          await _reload();
        } else {
          // Records from before this phone had an account: upload them.
          await store.markPending();
        }
        await store.setDeviceValue(kSyncOwnerKey, uid);
      }
      _healthSync = await store.healthSyncOn();
      await syncNow().timeout(const Duration(seconds: 15), onTimeout: () {});
    } catch (e, stack) {
      debugPrint('TodaySet: sync: attach failed: $e\n$stack');
    } finally {
      if (!_ready) {
        _ready = true;
        notifyListeners();
      }
    }
  }

  void _schedule() {
    if (!auth.signedIn) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(syncNow()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed && auth.signedIn) {
      unawaited(syncNow());
    }
  }

  /// Runs a sync now. A call during a run makes one more run after it.
  Future<void> syncNow() {
    if (!auth.signedIn) return Future.value();
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    final run = _run();
    _running = run;
    return run;
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        _timer?.cancel();
        _set(SyncStatus.syncing);
        // Pending in-memory changes go to the database (and outbox) first.
        await state.flush();
        final result = await _engine.run();
        _lastSynced = DateTime.now();
        _healthSync = await store.healthSyncOn();
        if (result.pulled > 0) await _reload();
        _set(SyncStatus.idle);
        notifyListeners();
      } while (_again && auth.signedIn);
    } catch (e) {
      debugPrint('TodaySet: sync failed: $e');
      _set(SyncStatus.failed);
    } finally {
      _running = null;
    }
  }

  Future<void> _reload() async {
    await state.flush();
    state.replaceAll(await repository.load());
  }

  /// Before signing out: tries a last push. Returns how many changes are
  /// still only on this phone (offline), so the screen can warn.
  Future<int> prepareSignOut() async {
    await state.flush();
    try {
      await syncNow().timeout(const Duration(seconds: 10));
    } catch (_) {
      // Counted below.
    }
    return store.pendingCount();
  }

  /// After signing out or deleting the account: removes the account's data
  /// from this phone and resets the app to a fresh start (phone settings
  /// such as language stay).
  Future<void> clearLocal() async {
    _timer?.cancel();
    await _running;
    await state.flush();
    await store.clearAccountData();
    _attachedUser = null;
    _ready = false;
    _healthSync = false;
    _lastSynced = null;
    await _reload();
    _set(SyncStatus.idle);
    notifyListeners();
  }

  /// Turns the health-data backup on or off. On: records the consent and
  /// uploads body weights and injuries. Off: records the withdrawal and
  /// deletes them from the server; this phone keeps its copies.
  /// Needs the network; throws when it fails, and nothing changes then.
  Future<void> setHealthSync(bool on, {String version = '1'}) async {
    if (on == _healthSync) return;
    await remote.recordConsent('health_data', version, on);
    if (!on) await remote.deleteHealthData();
    await store.setHealthSync(on);
    if (on) await store.markPending(healthOnly: true);
    _healthSync = on;
    notifyListeners();
    await syncNow();
  }
}

/// Gives screens the [SyncController]; null without a server.
class SyncScope extends InheritedNotifier<SyncController> {
  const SyncScope({
    super.key,
    required SyncController? controller,
    required super.child,
  }) : super(notifier: controller);

  static SyncController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SyncScope>()?.notifier;

  static SyncController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SyncScope>()?.notifier;
}
