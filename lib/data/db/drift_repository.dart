import 'package:drift/drift.dart';

import '../repository.dart';
import 'database.dart';

/// [AppRepository] on the local SQLite database.
class DriftRepository implements AppRepository {
  DriftRepository(this.db);

  final AppDatabase db;

  static DateTime _now() => DateTime.now().toUtc();

  @override
  Future<StoredData> load() async {
    final settingRows = await db.select(db.appSettings).get();
    final hiddenRows = await (db.select(
      db.hiddenExercises,
    )..where((t) => t.deletedAt.isNull())).get();
    final sessionRows =
        await (db.select(db.workoutSessions)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.startedAt)]))
            .get();
    final logRows =
        await (db.select(db.exerciseLogs)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    final setRows =
        await (db.select(db.setLogs)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    final weightRows =
        await (db.select(db.bodyWeights)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.measuredAt)]))
            .get();

    final setsByLog = <String, List<StoredSet>>{};
    for (final r in setRows) {
      setsByLog
          .putIfAbsent(r.exerciseLogId, () => [])
          .add(
            StoredSet(
              id: r.id,
              weightKg: r.weightKg,
              reps: r.reps,
              seconds: r.seconds,
            ),
          );
    }
    final logsBySession = <String, List<StoredLog>>{};
    for (final r in logRows) {
      logsBySession
          .putIfAbsent(r.sessionId, () => [])
          .add(
            StoredLog(
              id: r.id,
              exerciseId: r.exerciseId,
              sets: setsByLog[r.id] ?? const [],
            ),
          );
    }

    return StoredData(
      settings: {for (final r in settingRows) r.settingKey: r.settingValue},
      hidden: {for (final r in hiddenRows) r.exerciseId},
      sessions: [
        for (final r in sessionRows)
          StoredSession(
            id: r.id,
            startedAt: r.startedAt.toLocal(),
            duration: Duration(seconds: r.durationSeconds),
            source: r.source,
            logs: logsBySession[r.id] ?? const [],
          ),
      ],
      weights: [
        for (final r in weightRows)
          StoredWeight(
            id: r.id,
            measuredAt: r.measuredAt.toLocal(),
            weightKg: r.weightKg,
          ),
      ],
    );
  }

  @override
  Future<void> saveSettings(Map<String, String> values) async {
    if (values.isEmpty) return;
    final now = _now();
    await db.batch((b) {
      b.insertAllOnConflictUpdate(db.appSettings, [
        for (final e in values.entries)
          AppSettingsCompanion.insert(
            settingKey: e.key,
            settingValue: e.value,
            updatedAt: now,
          ),
      ]);
    });
  }

  @override
  Future<void> setHidden(String exerciseId, bool hidden) async {
    final now = _now();
    await db
        .into(db.hiddenExercises)
        .insertOnConflictUpdate(
          HiddenExercisesCompanion.insert(
            exerciseId: exerciseId,
            updatedAt: now,
            deletedAt: Value(hidden ? null : now),
          ),
        );
  }

  @override
  Future<void> saveSession(StoredSession session) async {
    final now = _now();
    await db.transaction(() async {
      await db
          .into(db.workoutSessions)
          .insertOnConflictUpdate(
            WorkoutSessionsCompanion.insert(
              id: session.id,
              startedAt: session.startedAt.toUtc(),
              durationSeconds: session.duration.inSeconds,
              source: Value(session.source),
              updatedAt: now,
            ),
          );
      for (var i = 0; i < session.logs.length; i++) {
        final log = session.logs[i];
        await db
            .into(db.exerciseLogs)
            .insertOnConflictUpdate(
              ExerciseLogsCompanion.insert(
                id: log.id,
                sessionId: session.id,
                exerciseId: log.exerciseId,
                sortOrder: i,
                updatedAt: now,
              ),
            );
        for (var j = 0; j < log.sets.length; j++) {
          final set = log.sets[j];
          await db
              .into(db.setLogs)
              .insertOnConflictUpdate(
                SetLogsCompanion.insert(
                  id: set.id,
                  exerciseLogId: log.id,
                  sortOrder: j,
                  weightKg: Value(set.weightKg),
                  reps: Value(set.reps),
                  seconds: Value(set.seconds),
                  updatedAt: now,
                ),
              );
        }
      }
    });
  }

  @override
  Future<void> saveWeight(StoredWeight weight) async {
    await db
        .into(db.bodyWeights)
        .insertOnConflictUpdate(
          BodyWeightsCompanion.insert(
            id: weight.id,
            measuredAt: weight.measuredAt.toUtc(),
            weightKg: weight.weightKg,
            updatedAt: _now(),
          ),
        );
  }

  @override
  Future<void> deleteWeight(String id) async {
    final now = _now();
    await (db.update(db.bodyWeights)..where((t) => t.id.equals(id))).write(
      BodyWeightsCompanion(updatedAt: Value(now), deletedAt: Value(now)),
    );
  }

  @override
  Future<void> close() => db.close();
}
