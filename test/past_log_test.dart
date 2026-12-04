import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/sample_exercises.dart';
import 'package:todayset/domain/draw_engine.dart';
import 'package:todayset/domain/models.dart';
import 'package:todayset/state/app_state.dart';

void main() {
  final engine = DrawEngine(kSampleExercises);

  List<ExerciseLog> oneSet(String id) => [
    ExerciseLog(engine.byId(id)!, [SetLog(reps: 10, done: true)]),
  ];

  test('a workout logged on a past day goes in date order', () {
    final state = AppState(engine: engine);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);
    state.completeSession(
      startedAt: today,
      duration: const Duration(minutes: 30),
      logs: oneSet('push_up'),
    );
    final yesterday = today.subtract(const Duration(days: 1));
    state.completeSession(
      startedAt: yesterday,
      duration: const Duration(minutes: 20),
      logs: oneSet('goblet_squat'),
      source: WorkoutSource.manual,
    );

    // Newest first.
    expect(state.sessions.map((x) => x.startedAt), [today, yesterday]);
    // Yesterday + today make a two-day streak.
    expect(state.streak, 2);
    // "Last time" still comes from the newest session.
    expect(state.lastSets(engine.byId('push_up')!), isNotNull);
  });

  test('a past day never moves recovery back in time', () {
    final state = AppState(engine: engine);
    final now = DateTime.now();
    state.completeSession(
      startedAt: now.subtract(const Duration(minutes: 30)),
      duration: const Duration(minutes: 30),
      logs: oneSet('goblet_squat'),
    );
    final before = state.lastTrained[BodyPart.legs]!;
    state.completeSession(
      startedAt: now.subtract(const Duration(days: 3)),
      duration: const Duration(minutes: 30),
      logs: oneSet('goblet_squat'),
      source: WorkoutSource.manual,
    );
    expect(state.lastTrained[BodyPart.legs], before);
  });
}
