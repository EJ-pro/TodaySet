import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ads/ads.dart';
import 'auth/auth_service.dart';
import 'core/theme.dart';
import 'data/catalog.g.dart';
import 'data/repository.dart';
import 'domain/draw_engine.dart';
import 'features/auth/login_screen.dart';
import 'features/health/health_notice_screen.dart';
import 'features/intro/intro_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';
import 'l10n/strings.dart';
import 'purchase/plus.dart';
import 'state/app_state.dart';
import 'sync/sync_controller.dart';
import 'sync/sync_store.dart';

class TodaySetApp extends StatefulWidget {
  const TodaySetApp({
    super.key,
    this.repository,
    this.stored,
    this.showIntro = true,
    this.auth,
    this.syncRemote,
    this.ads,
    this.plus,
  });

  /// TodaySet Plus (Google Play). Null runs free-tier (widget tests).
  final Plus? plus;

  /// Ads (AdMob). Null runs without ads (widget tests).
  final Ads? ads;

  /// Server side of sync. With [auth] and a [repository] that can sync
  /// (DriftRepository), the app keeps the account's data on the server.
  final SyncRemote? syncRemote;

  /// Sign-in. Null runs without a server and without the login screen
  /// (widget tests, builds without .env.json).
  final AuthService? auth;

  /// Where data is saved. Null keeps everything in memory (widget tests).
  final AppRepository? repository;

  /// Data loaded at startup, if any.
  final StoredData? stored;

  /// Show the localized intro before the app. Off in most widget tests.
  final bool showIntro;

  @override
  State<TodaySetApp> createState() => _TodaySetAppState();
}

class _TodaySetAppState extends State<TodaySetApp> {
  late final AppState _state = AppState(
    engine: DrawEngine(kCatalog),
    repository: widget.repository,
    stored: widget.stored,
  );

  late bool _intro = widget.showIntro;
  Timer? _introTimer;
  SyncController? _sync;

  @override
  void initState() {
    super.initState();
    final auth = widget.auth;
    final repository = widget.repository;
    final remote = widget.syncRemote;
    if (auth != null && remote != null && repository is SyncStore) {
      _sync = SyncController(
        state: _state,
        repository: repository!,
        store: repository as SyncStore,
        remote: remote,
        auth: auth,
      )..start();
    }
    final plus = widget.plus;
    if (plus != null) {
      plus.addListener(_onPlus);
      unawaited(plus.start());
    }
    if (_intro) {
      _introTimer = Timer(IntroScreen.hold, () {
        if (mounted) setState(() => _intro = false);
      });
    }
  }

  /// Plus turns off ads and the respin limit.
  void _onPlus() {
    final active = widget.plus?.active ?? false;
    _state.setPlus(active);
    widget.ads?.setSuppressed(active);
  }

  @override
  void dispose() {
    widget.plus?.removeListener(_onPlus);
    _introTimer?.cancel();
    _sync?.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlusScope(
      plus: widget.plus,
      child: AdsScope(
      ads: widget.ads,
      child: AuthScope(
      auth: widget.auth,
      child: SyncScope(
      controller: _sync,
      child: AppScope(
      state: _state,
      // Rebuild MaterialApp when the language setting changes.
      child: ListenableBuilder(
        listenable: _state,
        builder: (context, _) => MaterialApp(
          title: 'TodaySet',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: _state.resolveLocale(
            WidgetsBinding.instance.platformDispatcher.locale,
          ),
          supportedLocales: const [Locale('en'), Locale('ko')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Large system font sizes (common on Galaxy) are honored up to a
          // point; beyond it fixed-height rows would overflow.
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: child ?? const SizedBox.shrink(),
          ),
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: _intro ? const IntroScreen() : const _Root(),
          ),
        ),
      ),
      ),
      ),
      ),
      ),
    );
  }
}

/// Health notice until accepted, then login (when a server is configured),
/// then S01 on first run, then the tab shell.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final auth = AuthScope.of(context);
    final sync = SyncScope.of(context);
    if (state.needsHealthNotice) return const HealthNoticeScreen();
    if (auth != null && !auth.signedIn) return const LoginScreen();
    // First sign-in on this phone: wait for the account's records (and its
    // onboarding answers) before deciding between setup and home.
    if (sync != null && !sync.ready) return const _Loading();
    return state.onboarded ? const AppShell() : const OnboardingScreen();
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.loadingAccount,
              style: AppText.inter(15, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}
