import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// Hides its AuthUser: the app has its own (auth/auth_service.dart).
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../auth/auth_service.dart';
import '../sync/sync_store.dart';
import 'plus.dart';

/// [Plus] on Google Play Billing (in_app_purchase) with server checks.
///
/// Flow: store sheet → purchase arrives on the purchase stream → the
/// verify-purchase Edge Function asks Google and records it for this
/// account → only then the purchase is completed (acknowledged). A
/// purchase that couldn't be checked stays unacknowledged and comes back
/// on the stream at the next start; Google refunds it after 3 days if it
/// is never acknowledged, so nobody pays for Plus they didn't get.
///
/// The account's Plus comes from the server (subscriptions table), so it
/// follows the person to any phone they sign in on. The last known expiry
/// is kept on the phone (plus.until) for offline starts.
class PlayPlus extends Plus {
  PlayPlus({required this.client, required this.auth, this.store});

  final SupabaseClient client;
  final AuthService auth;

  /// Where the last known expiry is kept; null keeps it in memory.
  final SyncStore? store;

  static const String _cacheKey = 'plus.until';

  final InAppPurchase _iap = InAppPurchase.instance;
  final StreamController<PlusEvent> _events = StreamController.broadcast();
  final Map<PlusPlan, ProductDetails> _products = {};
  final Map<PlusPlan, PlusOffer> _offers = {};
  StreamSubscription<List<PurchaseDetails>>? _purchases;
  DateTime? _until;
  bool _available = false;
  bool _busy = false;
  bool _restoring = false;
  bool _restoredAny = false;
  String? _userId;
  Future<void>? _starting;

  @override
  bool get active => _until?.isAfter(DateTime.now()) ?? false;

  @override
  DateTime? get until => active ? _until : null;

  @override
  bool get storeAvailable => _available;

  @override
  Map<PlusPlan, PlusOffer> get offers => Map.unmodifiable(_offers);

  @override
  bool get busy => _busy;

  @override
  Stream<PlusEvent> get events => _events.stream;

  void _setBusy(bool v) {
    if (_busy == v) return;
    _busy = v;
    notifyListeners();
  }

  @override
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    final cached = await store?.deviceValue(_cacheKey);
    _until = cached == null ? null : DateTime.tryParse(cached);
    notifyListeners();
    auth.addListener(_onAuth);
    try {
      _purchases = _iap.purchaseStream.listen(
        _onPurchases,
        onError: (Object e) => debugPrint('TodaySet: plus: stream: $e'),
      );
      _available = await _iap.isAvailable();
      if (_available) {
        final response = await _iap.queryProductDetails({
          for (final p in PlusPlan.values) p.productId,
        });
        if (response.error != null) {
          debugPrint('TodaySet: plus: products: ${response.error}');
        }
        for (final d in response.productDetails) {
          final plan = PlusPlan.fromProductId(d.id);
          // One base plan per product: keep the first entry per product.
          if (plan == null || _products.containsKey(plan)) continue;
          _products[plan] = d;
          _offers[plan] = PlusOffer(
            plan: plan,
            price: d.price,
            rawPrice: d.rawPrice,
          );
        }
        if (response.notFoundIDs.isNotEmpty) {
          debugPrint('TodaySet: plus: not in Play Console: ${response.notFoundIDs}');
        }
      }
    } catch (e, stack) {
      debugPrint('TodaySet: plus: start failed: $e\n$stack');
    }
    notifyListeners();
    _onAuth();
  }

  void _onAuth() {
    final uid = auth.user?.id;
    if (uid == _userId) return;
    _userId = uid;
    if (uid == null) {
      // Plus belongs to the account: forget it on sign-out.
      unawaited(_save(null));
    } else {
      unawaited(refresh());
    }
  }

  Future<void> _save(DateTime? until) async {
    _until = until;
    notifyListeners();
    try {
      await store?.setDeviceValue(_cacheKey, until?.toUtc().toIso8601String());
    } catch (e) {
      debugPrint('TodaySet: plus: cache: $e');
    }
  }

  /// Calls verify-purchase and stores the expiry it returns.
  Future<void> _verify(Map<String, Object?> body) async {
    final res = await client.functions.invoke('verify-purchase', body: body);
    final data = res.data;
    final raw = data is Map ? data['plusUntil'] : null;
    await _save(raw is String ? DateTime.tryParse(raw) : null);
  }

  @override
  Future<void> refresh() async {
    if (!auth.signedIn) return;
    try {
      await _verify({'refresh': true});
    } catch (e) {
      // Offline: keep the last known expiry.
      debugPrint('TodaySet: plus: refresh failed: $e');
    }
  }

  @override
  Future<void> buy(PlusPlan plan) async {
    final product = _products[plan];
    final uid = auth.user?.id;
    if (product == null || uid == null || _busy) {
      _events.add(PlusEvent.failed);
      return;
    }
    _setBusy(true);
    try {
      // Ties the purchase to this account: verify-purchase rejects it for
      // anyone else. A hash, as Google asks (no personal data).
      final account = sha256.convert(utf8.encode(uid)).toString();
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(
          productDetails: product,
          applicationUserName: account,
        ),
      );
      if (!started) {
        _setBusy(false);
        _events.add(PlusEvent.failed);
      }
    } catch (e) {
      debugPrint('TodaySet: plus: buy failed: $e');
      _setBusy(false);
      _events.add(PlusEvent.failed);
    }
  }

  @override
  Future<void> restore() async {
    if (_busy) return;
    _setBusy(true);
    _restoring = true;
    _restoredAny = false;
    try {
      await _iap.restorePurchases();
      // Restored purchases arrive on the stream; give them a moment.
      await Future<void>.delayed(const Duration(seconds: 3));
      await refresh();
      _events.add(
        active
            ? PlusEvent.restored
            : (_restoredAny ? PlusEvent.failed : PlusEvent.nothingToRestore),
      );
    } catch (e) {
      debugPrint('TodaySet: plus: restore failed: $e');
      _events.add(PlusEvent.failed);
    } finally {
      _restoring = false;
      _setBusy(false);
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      final plan = PlusPlan.fromProductId(p.productID);
      switch (p.status) {
        case PurchaseStatus.pending:
          _events.add(PlusEvent.pending);
        case PurchaseStatus.canceled:
          _setBusy(_restoring);
          _events.add(PlusEvent.canceled);
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        case PurchaseStatus.error:
          _setBusy(_restoring);
          debugPrint('TodaySet: plus: purchase error: ${p.error}');
          _events.add(PlusEvent.failed);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (plan == null) continue;
          if (p.status == PurchaseStatus.restored) _restoredAny = true;
          await _handleOwned(p, plan);
      }
    }
  }

  Future<void> _handleOwned(PurchaseDetails p, PlusPlan plan) async {
    final restored = p.status == PurchaseStatus.restored;
    if (!auth.signedIn) {
      // Checked after sign-in (the stream delivers it again on next start).
      _setBusy(_restoring);
      return;
    }
    try {
      await _verify({
        'productId': plan.productId,
        'purchaseToken': p.verificationData.serverVerificationData,
      });
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      if (!restored) {
        _events.add(active ? PlusEvent.purchased : PlusEvent.failed);
      }
    } on FunctionException catch (e) {
      final details = e.details;
      final code = details is Map ? details['error'] : null;
      debugPrint('TodaySet: plus: verify ${e.status} $code');
      if (code == 'other_account') {
        _events.add(PlusEvent.otherAccount);
      } else if (!restored) {
        _events.add(PlusEvent.failed);
      }
    } catch (e) {
      debugPrint('TodaySet: plus: verify failed: $e');
      if (!restored) _events.add(PlusEvent.failed);
    } finally {
      if (!restored) _setBusy(_restoring);
    }
  }

  @override
  void dispose() {
    auth.removeListener(_onAuth);
    _purchases?.cancel();
    _events.close();
    super.dispose();
  }
}
