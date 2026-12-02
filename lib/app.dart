import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/sample_exercises.dart';
import 'domain/draw_engine.dart';
import 'features/home/home_screen.dart';
import 'state/app_state.dart';

class TodaySetApp extends StatefulWidget {
  const TodaySetApp({super.key});

  @override
  State<TodaySetApp> createState() => _TodaySetAppState();
}

class _TodaySetAppState extends State<TodaySetApp> {
  final AppState _state = AppState(engine: DrawEngine(kSampleExercises));

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'TodaySet',
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
