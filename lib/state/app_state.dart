import 'package:flutter/widgets.dart';

import '../domain/draw_engine.dart';
import '../domain/models.dart';

/// In-memory state. Saving to the device comes in the next step.
class AppState extends ChangeNotifier {
  AppState({required this.engine});

  final DrawEngine engine;

  /// Free respins per day (plan: 3 free, +1 per rewarded ad).
  static const int freeRespins = 3;

  DrawSettings _settings = const DrawSettings();
  final Map<BodyPart, DateTime> _lastTrained = {};
  int _respinsUsed = 0;
  DateTime _usageDay = _today();

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _rollDay() {
    final today = _today();
    if (today != _usageDay) {
      _usageDay = today;
      _respinsUsed = 0;
    }
  }

  DrawSettings get settings => _settings;
  Map<BodyPart, DateTime> get lastTrained => Map.unmodifiable(_lastTrained);

  int get respinsLeft {
    _rollDay();
    return freeRespins - _respinsUsed;
  }

  void updateSettings(DrawSettings settings) {
    _settings = settings;
    notifyListeners();
  }

  /// Returns false when no free respins are left today.
  bool useRespin() {
    _rollDay();
    if (_respinsUsed >= freeRespins) return false;
    _respinsUsed++;
    notifyListeners();
    return true;
  }

  /// Records the parts of a finished workout for the recovery rule.
  void markDone(List<Exercise> workout) {
    final now = DateTime.now();
    for (final e in workout) {
      _lastTrained[e.part] = now;
    }
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  AppState get state => notifier!;

  /// Rebuilds the caller on change. Use inside build().
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;

  /// No subscription. Use in callbacks and initState.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.state;
}
