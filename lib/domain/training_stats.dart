import 'dart:math';

import 'draw_engine.dart';
import 'models.dart';

/// Home dashboard numbers, worked out from the saved sessions only
/// (no health-app data). Weeks run Monday to Sunday.
class TrainingStats {
  TrainingStats(this._sessions, {required this._now});

  /// Weekly goals shown on the ring. Fixed for now; a setting can come later.
  static const int weeklyWorkoutGoal = 4;
  static const int weeklySetGoal = 60;

  /// Parts shown under Muscle readiness (stretching and cardio are not tracked).
  static const List<BodyPart> trackedParts = [
    BodyPart.legs,
    BodyPart.core,
    BodyPart.shoulders,
    BodyPart.back,
    BodyPart.arms,
    BodyPart.chest,
  ];

  final List<WorkoutSession> _sessions;
  final DateTime _now;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Monday 00:00 of the current week.
  DateTime get weekStart {
    final today = _day(_now);
    return DateTime(today.year, today.month, today.day - (today.weekday - 1));
  }

  bool _inRange(DateTime t, DateTime from, DateTime to) =>
      !t.isBefore(from) && t.isBefore(to);

  List<WorkoutSession> _between(DateTime from, DateTime to) => [
    for (final s in _sessions)
      if (_inRange(s.startedAt, from, to)) s,
  ];

  List<WorkoutSession> get thisWeek =>
      _between(weekStart, weekStart.add(const Duration(days: 7)));

  List<WorkoutSession> get lastWeek =>
      _between(weekStart.subtract(const Duration(days: 7)), weekStart);

  /// Days this week with at least one workout.
  int get workoutDays => thisWeek.map((s) => _day(s.startedAt)).toSet().length;

  int get sets => thisWeek.fold(0, (sum, s) => sum + s.totalSets);

  /// Kilograms.
  double get volume => thisWeek.fold(0.0, (sum, s) => sum + s.volume);

  double get lastWeekVolume => lastWeek.fold(0.0, (sum, s) => sum + s.volume);

  Duration get time =>
      thisWeek.fold(Duration.zero, (sum, s) => sum + s.duration);

  /// Change against last week in whole percent, or null when last week had none.
  int? get volumeChangePercent {
    final before = lastWeekVolume;
    if (before <= 0) return null;
    return ((volume - before) / before * 100).round();
  }

  /// Kilograms per day, Monday first (7 values).
  List<double> get dailyVolume {
    final out = List<double>.filled(7, 0);
    for (final s in thisWeek) {
      out[s.startedAt.weekday - 1] += s.volume;
    }
    return out;
  }

  /// Hours a part needs after its last session: 24 h plus 4 h per hard set,
  /// between 24 and 72 h (6 sets → 48 h, the draw engine's rest window).
  static Duration recoveryFor(int sets) =>
      Duration(hours: (24 + 4 * sets).clamp(24, 72).toInt());

  /// 0 (just trained) to 1 (ready) per tracked part. Parts never trained are 1.
  Map<BodyPart, double> get readiness {
    final out = <BodyPart, double>{};
    for (final part in trackedParts) {
      WorkoutSession? last;
      var partSets = 0;
      for (final s in _sessions) {
        final n = s.logs
            .where((l) => l.exercise.part == part)
            .fold(0, (sum, l) => sum + l.doneSets.length);
        if (n == 0) continue;
        if (last == null || s.startedAt.isAfter(last.startedAt)) {
          last = s;
          partSets = n;
        }
      }
      if (last == null) {
        out[part] = 1.0;
        continue;
      }
      final need = recoveryFor(partSets).inMinutes;
      final since = _now.difference(last.startedAt).inMinutes;
      out[part] = (since / need).clamp(0.0, 1.0).toDouble();
    }
    return out;
  }

  /// Fully recovered parts that have been trained before, in display order.
  List<BodyPart> get readyParts {
    final r = readiness;
    final trained = {
      for (final s in _sessions) ...s.parts,
    };
    return [
      for (final p in trackedParts)
        if (trained.contains(p) && (r[p] ?? 0) >= 1) p,
    ];
  }

  /// Most recent session, if any.
  WorkoutSession? get last {
    WorkoutSession? out;
    for (final s in _sessions) {
      if (out == null || s.startedAt.isAfter(out.startedAt)) out = s;
    }
    return out;
  }

  /// Finished sets per day of the current month (day of month → sets).
  Map<int, int> get monthSets {
    final out = <int, int>{};
    for (final s in _sessions) {
      final t = s.startedAt;
      if (t.year != _now.year || t.month != _now.month) continue;
      out[t.day] = (out[t.day] ?? 0) + s.totalSets;
    }
    return out;
  }

  /// Days this month with at least one finished set.
  int get monthActiveDays => monthSets.values.where((n) => n > 0).length;

  /// Sets per tracked part over the last [days] days (default four weeks).
  Map<BodyPart, int> partSets({int days = 28}) {
    final from = _day(_now).subtract(Duration(days: days - 1));
    final out = {for (final p in trackedParts) p: 0};
    for (final s in _sessions) {
      if (s.startedAt.isBefore(from) || s.startedAt.isAfter(_now)) continue;
      for (final l in s.logs) {
        final p = l.exercise.part;
        if (out.containsKey(p)) out[p] = out[p]! + l.doneSets.length;
      }
    }
    return out;
  }

  /// Below this many sets in four weeks there is too little to judge balance.
  static const int balanceMinSets = 12;

  /// The tracked part with the fewest sets, when it has less than half the
  /// average. Null when balanced or when there is too little data.
  BodyPart? get laggingPart {
    final sets = partSets();
    final total = sets.values.fold(0, (a, b) => a + b);
    if (total < balanceMinSets) return null;
    final average = total / trackedParts.length;
    BodyPart? low;
    for (final p in trackedParts) {
      if (low == null || sets[p]! < sets[low]!) low = p;
    }
    return sets[low]! < average * 0.5 ? low : null;
  }

  /// Exercise for today's tip: a drawable exercise with tips, the same for
  /// everyone on a given day.
  static Exercise? tipExercise(List<Exercise> catalog, DateTime day) {
    final pool = [
      for (final e in catalog)
        if (e.drawable && e.tips.isNotEmpty) e,
    ];
    if (pool.isEmpty) return null;
    return pool[Random(DrawEngine.dailySeed(day)).nextInt(pool.length)];
  }

  /// Which of [count] tips to show on [day].
  static int tipIndex(int count, DateTime day) =>
      count <= 0 ? 0 : DrawEngine.dailySeed(day) % count;

  /// Finished sets per calendar day (date at 00:00 → sets), all time.
  Map<DateTime, int> get setsByDay {
    final out = <DateTime, int>{};
    for (final s in _sessions) {
      final d = _day(s.startedAt);
      out[d] = (out[d] ?? 0) + s.totalSets;
    }
    return out;
  }

  Set<DateTime> get _activeDays => {
    for (final e in setsByDay.entries)
      if (e.value > 0) e.key,
  };

  /// Days in a row with a workout, ending today, or yesterday if today has
  /// none yet (so the streak isn't lost before you train today).
  int get currentStreak {
    final days = _activeDays;
    var day = _day(_now);
    if (!days.contains(day)) day = DateTime(day.year, day.month, day.day - 1);
    var count = 0;
    while (days.contains(day)) {
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
  }

  /// Longest run of consecutive workout days ever.
  int get longestStreak {
    final days = _activeDays.toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? prev;
    for (final d in days) {
      final next = prev == null
          ? null
          : DateTime(prev.year, prev.month, prev.day + 1);
      run = (next != null && next == d) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  /// Heatmap level 0–4 for a day's sets (0, 1–5, 6–11, 12–19, 20+).
  static int heatLevel(int sets) {
    if (sets <= 0) return 0;
    if (sets <= 5) return 1;
    if (sets <= 11) return 2;
    if (sets <= 19) return 3;
    return 4;
  }
}
