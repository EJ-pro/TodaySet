import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/domain/models.dart';
import 'package:todayset/domain/training_stats.dart';

const squat = Exercise(
  id: 'squat',
  name: 'Squat',
  part: BodyPart.legs,
  equipment: Equipment.barbell,
  pattern: 'squat',
);
const bench = Exercise(
  id: 'bench',
  name: 'Bench Press',
  part: BodyPart.chest,
  equipment: Equipment.barbell,
  pattern: 'bench',
);

WorkoutSession session(
  String id,
  DateTime at,
  Exercise e,
  int sets,
  double kg,
  int reps, {
  int minutes = 45,
}) {
  return WorkoutSession(
    id: id,
    startedAt: at,
    duration: Duration(minutes: minutes),
    logs: [
      ExerciseLog(e, [
        for (var i = 0; i < sets; i++)
          SetLog(weight: kg, reps: reps, done: true),
      ]),
    ],
  );
}

void main() {
  // Thursday 3 Dec 2026, 10:00. The week starts Monday 30 Nov.
  final now = DateTime(2026, 12, 3, 10);
  final sessions = [
    session('lastweek', DateTime(2026, 11, 25, 19), bench, 3, 50, 10),
    session('mon', DateTime(2026, 11, 30, 18), squat, 4, 100, 5, minutes: 46),
    session('wed', DateTime(2026, 12, 2, 19), bench, 3, 60, 10, minutes: 48),
  ];
  final stats = TrainingStats(sessions, now: now);

  test('week starts on Monday', () {
    expect(stats.weekStart, DateTime(2026, 11, 30));
  });

  test('this week totals leave out last week', () {
    expect(stats.workoutDays, 2);
    expect(stats.sets, 7);
    expect(stats.volume, 3800);
    expect(stats.time, const Duration(minutes: 94));
    expect(stats.lastWeekVolume, 1500);
    expect(stats.volumeChangePercent, 153);
  });

  test('daily volume is Monday first', () {
    expect(stats.dailyVolume, [2000, 0, 1800, 0, 0, 0, 0]);
  });

  test('recovery time grows with sets, between 24 and 72 hours', () {
    expect(TrainingStats.recoveryFor(0), const Duration(hours: 24));
    expect(TrainingStats.recoveryFor(6), const Duration(hours: 48));
    expect(TrainingStats.recoveryFor(20), const Duration(hours: 72));
  });

  test('readiness follows the last session of each part', () {
    final r = stats.readiness;
    // Chest: 3 sets → 36 h needed, 15 h since Wednesday 19:00.
    expect(r[BodyPart.chest], closeTo(15 / 36, 0.001));
    // Legs: 4 sets → 40 h needed, 64 h since Monday 18:00.
    expect(r[BodyPart.legs], 1);
    // Never trained.
    expect(r[BodyPart.back], 1);
    expect(stats.readyParts, [BodyPart.legs]);
    expect(stats.last?.id, 'wed');
  });

  test('no sessions gives zeros and no change', () {
    final empty = TrainingStats(const [], now: now);
    expect(empty.workoutDays, 0);
    expect(empty.volume, 0);
    expect(empty.volumeChangePercent, isNull);
    expect(empty.readyParts, isEmpty);
    expect(empty.last, isNull);
  });

  test('month calendar counts sets per day of this month only', () {
    expect(stats.monthSets, {2: 3});
    expect(stats.monthActiveDays, 1);
  });

  test('part balance covers the last four weeks', () {
    final sets = stats.partSets();
    expect(sets[BodyPart.chest], 6);
    expect(sets[BodyPart.legs], 4);
    expect(sets[BodyPart.back], 0);
    // 10 sets in total: too few to call a part lagging.
    expect(stats.laggingPart, isNull);
  });

  test('lagging part is the lowest one under half the average', () {
    const row = Exercise(
      id: 'row',
      name: 'Row',
      part: BodyPart.back,
      equipment: Equipment.cable,
      pattern: 'row',
    );
    const press = Exercise(
      id: 'press',
      name: 'Press',
      part: BodyPart.shoulders,
      equipment: Equipment.dumbbell,
      pattern: 'press',
    );
    const curl = Exercise(
      id: 'curl',
      name: 'Curl',
      part: BodyPart.arms,
      equipment: Equipment.dumbbell,
      pattern: 'curl',
    );
    const plank = Exercise(
      id: 'plank',
      name: 'Plank',
      part: BodyPart.core,
      equipment: Equipment.bodyweight,
      pattern: 'plank',
      logType: LogType.time,
    );
    final day = DateTime(2026, 12, 1, 18);
    final full = TrainingStats([
      session('a', day, squat, 6, 100, 5),
      session('b', day, bench, 6, 60, 10),
      session('c', day, row, 6, 50, 10),
      session('d', day, curl, 6, 12, 10),
      session('e', day, plank, 6, 0, 0),
      session('f', day, press, 1, 20, 10),
    ], now: now);
    // 31 sets, average ~5.2; shoulders have 1.
    expect(full.laggingPart, BodyPart.shoulders);
  });

  test('daily tip is the same all day and needs tips', () {
    const withTips = Exercise(
      id: 'tipped',
      name: 'Tipped',
      part: BodyPart.legs,
      equipment: Equipment.barbell,
      pattern: 'tipped',
      tips: ['Brace first.', 'Push the floor away.'],
    );
    final catalog = [squat, bench, withTips];
    final morning = TrainingStats.tipExercise(catalog, DateTime(2026, 12, 3, 7));
    final night = TrainingStats.tipExercise(catalog, DateTime(2026, 12, 3, 23));
    expect(morning, same(withTips));
    expect(night, same(withTips));
    expect(TrainingStats.tipExercise([squat], DateTime(2026, 12, 3)), isNull);
    expect(TrainingStats.tipIndex(2, DateTime(2026, 12, 3)), 20261203 % 2);
  });

  test('streaks: current ends today or yesterday, longest is the best run', () {
    expect(stats.currentStreak, 1); // Wednesday only; Thursday not trained yet
    expect(stats.longestStreak, 1);

    final run = TrainingStats([
      session('n20', DateTime(2026, 11, 20, 9), squat, 3, 100, 5),
      session('n21', DateTime(2026, 11, 21, 9), squat, 3, 100, 5),
      session('n22', DateTime(2026, 11, 22, 9), squat, 3, 100, 5),
      session('n23', DateTime(2026, 11, 23, 9), squat, 3, 100, 5),
      session('d01', DateTime(2026, 12, 1, 9), bench, 3, 60, 10),
      session('d02', DateTime(2026, 12, 2, 9), bench, 3, 60, 10),
      session('d02b', DateTime(2026, 12, 2, 20), squat, 3, 100, 5),
      session('d03', DateTime(2026, 12, 3, 8), bench, 3, 60, 10),
    ], now: now);
    expect(run.currentStreak, 3);
    expect(run.longestStreak, 4);
    expect(run.setsByDay[DateTime(2026, 12, 2)], 6);
  });

  test('heat levels', () {
    expect(TrainingStats.heatLevel(0), 0);
    expect(TrainingStats.heatLevel(5), 1);
    expect(TrainingStats.heatLevel(6), 2);
    expect(TrainingStats.heatLevel(12), 3);
    expect(TrainingStats.heatLevel(20), 4);
  });
}
