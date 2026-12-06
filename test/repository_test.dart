import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/db/database.dart';
import 'package:todayset/data/db/drift_repository.dart';
import 'package:todayset/data/repository.dart';
import 'package:todayset/data/sample_exercises.dart';
import 'package:todayset/domain/draw_engine.dart';
import 'package:todayset/domain/models.dart';
import 'package:todayset/l10n/strings.dart';
import 'package:todayset/state/app_state.dart';

final engine = DrawEngine(kSampleExercises);

/// Makes changes through AppState, then checks a fresh AppState
/// loaded from the same repository sees all of them.
Future<void> roundTrip(AppRepository repo) async {
  final first = AppState(engine: engine, repository: repo);
  expect(first.needsHealthNotice, isTrue);
  first.acceptHealthNotice();
  first.completeOnboarding(
    access: EquipmentAccess.dumbbells,
    level: Level.intermediate,
    unit: WeightUnit.lb,
  );
  first.setLanguage(AppLanguageChoice.ko);
  first.updateSettings(
    first.settings.copyWith(parts: {BodyPart.legs}, count: 5),
  );
  first.setExcluded(engine.byId('push_up')!, true);
  first.setExcluded(engine.byId('walking_lunge')!, true);
  first.setExcluded(engine.byId('walking_lunge')!, false);
  final squat = engine.byId('goblet_squat')!;
  first.completeSession(
    startedAt: DateTime(2026, 12, 3, 9, 15, 30, 250),
    duration: const Duration(minutes: 40),
    source: WorkoutSource.manual,
    logs: [
      ExerciseLog(squat, [
        SetLog(weight: first.toKg(45), reps: 10, done: true),
        SetLog(weight: first.toKg(50), reps: 8, done: true),
        SetLog(), // not done: never saved
      ]),
      ExerciseLog(engine.byId('plank')!, [SetLog()]), // no sets done: dropped
    ],
  );
  first.useRespin();
  await first.flush();

  final second = AppState(
    engine: engine,
    repository: repo,
    stored: await repo.load(),
  );
  expect(second.onboarded, isTrue);
  expect(second.needsHealthNotice, isFalse);
  expect(second.language, AppLanguageChoice.ko);
  expect(second.unit, WeightUnit.lb);
  expect(second.settings.access, EquipmentAccess.dumbbells);
  expect(second.settings.level, Level.intermediate);
  expect(second.settings.parts, {BodyPart.legs});
  expect(second.settings.count, 5);
  expect(second.excluded, {'push_up'});
  expect(second.respinsLeft, AppState.freeRespins - 1);

  expect(second.sessions, hasLength(1));
  final session = second.sessions.single;
  expect(session.id, first.sessions.single.id);
  expect(session.startedAt, DateTime(2026, 12, 3, 9, 15, 30, 250));
  expect(session.duration, const Duration(minutes: 40));
  expect(session.source, WorkoutSource.manual);
  expect(second.recentExercises().map((e) => e.id), ['goblet_squat']);
  expect(session.logs.single.exercise.id, 'goblet_squat');
  final sets = session.logs.single.sets;
  expect(sets, hasLength(2));
  // Saved in kg, shown back in lb.
  expect(sets.first.weight, closeTo(45 * AppState.kgPerLb, 1e-9));
  expect(second.toDisplayWeight(sets.first.weight!), closeTo(45, 1e-9));
  expect(sets.last.reps, 8);

  // Derived from history.
  expect(second.collected, {'goblet_squat'});
  expect(second.lastTrained.keys, {BodyPart.legs});
}

void main() {
  test('memory repository: everything survives a restart', () async {
    await roundTrip(MemoryRepository());
  });

  group('SQLite', () {
    AppDatabase? db;

    setUp(() async {
      try {
        db = AppDatabase(NativeDatabase.memory());
        await db!.customSelect('SELECT 1').get();
      } catch (error) {
        db = null;
        markTestSkipped('SQLite is not available on this machine: $error');
      }
    });

    tearDown(() async => db?.close());

    test('everything survives a restart', () async {
      if (db == null) return;
      await roundTrip(DriftRepository(db!));
    });

    test('foreign keys are on and deletes cascade', () async {
      if (db == null) return;
      final repo = DriftRepository(db!);
      await repo.saveSession(
        StoredSession(
          id: 's1',
          startedAt: DateTime(2026, 12, 3),
          duration: const Duration(minutes: 10),
          logs: const [
            StoredLog(
              id: 'l1',
              exerciseId: 'push_up',
              sets: [StoredSet(id: 'x1', reps: 12)],
            ),
          ],
        ),
      );
      await db!.customStatement("DELETE FROM workout_sessions WHERE id = 's1'");
      expect(await db!.select(db!.setLogs).get(), isEmpty);
    });

    test('a set pointing at a missing exercise log is rejected', () async {
      if (db == null) return;
      await expectLater(
        db!.customStatement(
          "INSERT INTO set_logs (id, exercise_log_id, sort_order, updated_at) VALUES ('x', 'nope', 0, '2026-12-03T00:00:00.000Z')",
        ),
        throwsA(anything),
      );
    });

    test('saving the same session twice does not duplicate rows', () async {
      if (db == null) return;
      final repo = DriftRepository(db!);
      final session = StoredSession(
        id: 's1',
        startedAt: DateTime(2026, 12, 3),
        duration: const Duration(minutes: 10),
        logs: const [
          StoredLog(
            id: 'l1',
            exerciseId: 'push_up',
            sets: [
              StoredSet(id: 'x1', reps: 12),
              StoredSet(id: 'x2', reps: 10),
            ],
          ),
        ],
      );
      await repo.saveSession(session);
      await repo.saveSession(session);
      final loaded = await repo.load();
      expect(loaded.sessions, hasLength(1));
      expect(loaded.sessions.single.logs.single.sets.map((s) => s.reps), [
        12,
        10,
      ]);
    });

    test('a version 1 database is upgraded and keeps its rows', () async {
      if (db == null) return;
      // Only one database open at a time (drift warns otherwise).
      await db!.close();
      db = null;
      final old = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(
              'CREATE TABLE workout_sessions (id TEXT NOT NULL PRIMARY KEY, started_at TEXT NOT NULL, '
              'duration_seconds INTEGER NOT NULL, updated_at TEXT NOT NULL, deleted_at TEXT NULL)',
            );
            raw.execute(
              'CREATE TABLE exercise_logs (id TEXT NOT NULL PRIMARY KEY, session_id TEXT NOT NULL '
              'REFERENCES workout_sessions (id) ON DELETE CASCADE, exercise_id TEXT NOT NULL, sort_order INTEGER NOT NULL, '
              'updated_at TEXT NOT NULL, deleted_at TEXT NULL)',
            );
            raw.execute(
              'CREATE TABLE set_logs (id TEXT NOT NULL PRIMARY KEY, exercise_log_id TEXT NOT NULL '
              'REFERENCES exercise_logs (id) ON DELETE CASCADE, sort_order INTEGER NOT NULL, weight_kg REAL NULL, '
              'reps INTEGER NULL, seconds INTEGER NULL, updated_at TEXT NOT NULL, deleted_at TEXT NULL)',
            );
            raw.execute(
              'CREATE TABLE hidden_exercises (exercise_id TEXT NOT NULL PRIMARY KEY, updated_at TEXT NOT NULL, deleted_at TEXT NULL)',
            );
            raw.execute(
              'CREATE TABLE app_settings (setting_key TEXT NOT NULL PRIMARY KEY, setting_value TEXT NOT NULL, updated_at TEXT NOT NULL)',
            );
            raw.execute(
              "INSERT INTO workout_sessions VALUES ('old', '2026-12-01T09:00:00.000Z', 600, '2026-12-01T09:10:00.000Z', NULL)",
            );
            raw.execute(
              "INSERT INTO exercise_logs VALUES ('l', 'old', 'push_up', 0, '2026-12-01T09:10:00.000Z', NULL)",
            );
            raw.execute(
              "INSERT INTO set_logs VALUES ('x', 'l', 0, NULL, 12, NULL, '2026-12-01T09:10:00.000Z', NULL)",
            );
            raw.execute('PRAGMA user_version = 1');
          },
        ),
      );
      addTearDown(old.close);
      final loaded = await DriftRepository(old).load();
      expect(loaded.sessions.single.id, 'old');
      expect(loaded.sessions.single.source, 'drawn');
      expect(loaded.sessions.single.logs.single.sets.single.reps, 12);
      // Schema 4 adds the sync outbox, empty: old rows are queued only at
      // the first sign-in (markPending).
      expect(await DriftRepository(old).pendingCount(), 0);
    });

    test(
      'showing a hidden exercise again keeps a deleted marker for sync',
      () async {
        if (db == null) return;
        final repo = DriftRepository(db!);
        await repo.setHidden('push_up', true);
        await repo.setHidden('push_up', false);
        expect((await repo.load()).hidden, isEmpty);
        final rows = await db!.select(db!.hiddenExercises).get();
        expect(rows.single.deletedAt, isNotNull);
      },
    );
  });
}
