import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/catalog.g.dart';
import 'data/repository.dart';
import 'domain/draw_engine.dart';
import 'features/health/health_notice_screen.dart';
import 'features/intro/intro_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';
import 'state/app_state.dart';

class TodaySetApp extends StatefulWidget {
  const TodaySetApp({
    super.key,
    this.repository,
    this.stored,
    this.showIntro = true,
  });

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

  @override
  void initState() {
    super.initState();
    if (_intro) {
      _introTimer = Timer(IntroScreen.hold, () {
        if (mounted) setState(() => _intro = false);
      });
    }
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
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
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: _intro ? const IntroScreen() : const _Root(),
          ),
        ),
      ),
    );
  }
}

/// Health notice until accepted, then S01 on first run, then the tab shell.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.needsHealthNotice) return const HealthNoticeScreen();
    return state.onboarded ? const AppShell() : const OnboardingScreen();
  }
}
