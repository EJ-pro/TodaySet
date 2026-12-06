import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../sync/sync_models.dart';
import '../../sync/sync_store.dart';
import '../repository.dart';
import 'database.dart';

/// [AppRepository] on the local SQLite database, and the phone side of
/// server sync ([SyncStore]).
class DriftRepository implements AppRepository, SyncStore {
  DriftRepository(this.db);

  final AppDatabase db;

  static DateTime _now() => DateTime.now().toUtc();

  // SQLite allows 999 bound variables per statement: query ids in chunks.
  static const int _chunk = 500;

  static Iterable<List<T>> _chunks<T>(List<T> items) sync* {
    for (var i = 0; i < items.length; i += _chunk) {
      yield items.sublist(i, i + _chunk > items.length ? items.length : i + _chunk);
    }
  }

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

  // ---- local writes (each queues an outbox entry) ----

  Future<void> _enqueue(String kind, String key) => db.customStatement(
    'INSERT INTO sync_outbox (kind, row_key) VALUES (?, ?)',
    [kind, key],
  );

  /// Writes only keys whose value changed, so updated_at moves only for real
  /// changes (it decides which phone wins). Synced keys are queued.
  @override
  Future<void> saveSettings(Map<String, String> values) async {
    if (values.isEmpty) return;
    await db.transaction(() async {
      final keys = values.keys.toList();
      final current = <String, String>{};
      for (final part in _chunks(keys)) {
        final rows = await (db.select(
          db.appSettings,
        )..where((t) => t.settingKey.isIn(part))).get();
        for (final r in rows) {
          current[r.settingKey] = r.settingValue;
        }
      }
      final changed = {
        for (final e in values.entries)
          if (current[e.key] != e.value) e.key: e.value,
      };
      if (changed.isEmpty) return;
      final now = _now();
      await db.batch((b) {
        b.insertAllOnConflictUpdate(db.appSettings, [
          for (final e in changed.entries)
            AppSettingsCompanion.insert(
              settingKey: e.key,
              settingValue: e.value,
              updatedAt: now,
            ),
        ]);
      });
      for (final key in changed.keys) {
        if (kSyncedSettingKeys.contains(key)) await _enqueue('setting', key);
      }
    });
  }

  @override
  Future<void> setHidden(String exerciseId, bool hidden) async {
    final now = _now();
    await db.transaction(() async {
      await db
          .into(db.hiddenExercises)
          .insertOnConflictUpdate(
            HiddenExercisesCompanion.insert(
              exerciseId: exerciseId,
              updatedAt: now,
              deletedAt: Value(hidden ? null : now),
            ),
          );
      await _enqueue('hidden', exerciseId);
    });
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
      await _enqueue('session', session.id);
    });
  }

  @override
  Future<void> saveWeight(StoredWeight weight) async {
    await db.transaction(() async {
      await db
          .into(db.bodyWeights)
          .insertOnConflictUpdate(
            BodyWeightsCompanion.insert(
              id: weight.id,
              measuredAt: weight.measuredAt.toUtc(),
              weightKg: weight.weightKg,
              updatedAt: _now(),
              // Saving again revives an entry deleted on another phone.
              deletedAt: const Value(null),
            ),
          );
      await _enqueue('weight', weight.id);
    });
  }

  @override
  Future<void> deleteWeight(String id) async {
    final now = _now();
    await db.transaction(() async {
      await (db.update(db.bodyWeights)..where((t) => t.id.equals(id))).write(
        BodyWeightsCompanion(updatedAt: Value(now), deletedAt: Value(now)),
      );
      await _enqueue('weight', id);
    });
  }

  @override
  Future<void> close() => db.close();

  // ---- SyncStore ----

  @override
  Future<ChangeSet> pendingChanges() async {
    final rows = await db
        .customSelect('SELECT seq, kind, row_key FROM sync_outbox ORDER BY seq')
        .get();
    if (rows.isEmpty) return const ChangeSet();
    var maxSeq = 0;
    final keys = <String, Set<String>>{};
    for (final r in rows) {
      final seq = r.read<int>('seq');
      if (seq > maxSeq) maxSeq = seq;
      keys.putIfAbsent(r.read<String>('kind'), () => {}).add(r.read<String>('row_key'));
    }

    final sessions = <SessionRecord>[];
    final logs = <LogRecord>[];
    final sets = <SetRecord>[];
    for (final part in _chunks((keys['session'] ?? {}).toList())) {
      final sessionRows = await (db.select(
        db.workoutSessions,
      )..where((t) => t.id.isIn(part))).get();
      sessions.addAll(sessionRows.map(_sessionRecord));
      final logRows = await (db.select(
        db.exerciseLogs,
      )..where((t) => t.sessionId.isIn(part))).get();
      logs.addAll(logRows.map(_logRecord));
      for (final logPart in _chunks([for (final l in logRows) l.id])) {
        final setRows = await (db.select(
          db.setLogs,
        )..where((t) => t.exerciseLogId.isIn(logPart))).get();
        sets.addAll(setRows.map(_setRecord));
      }
    }

    final hidden = <HiddenRecord>[];
    for (final part in _chunks((keys['hidden'] ?? {}).toList())) {
      final hiddenRows = await (db.select(
        db.hiddenExercises,
      )..where((t) => t.exerciseId.isIn(part))).get();
      hidden.addAll(
        hiddenRows.map(
          (r) => HiddenRecord(
            exerciseId: r.exerciseId,
            updatedAt: r.updatedAt,
            deletedAt: r.deletedAt,
          ),
        ),
      );
    }

    final settings = <SettingRecord>[];
    final settingKeys = [
      for (final k in keys['setting'] ?? <String>{})
        if (kSyncedSettingKeys.contains(k)) k,
    ];
    for (final part in _chunks(settingKeys)) {
      final settingRows = await (db.select(
        db.appSettings,
      )..where((t) => t.settingKey.isIn(part))).get();
      settings.addAll(
        settingRows.map(
          (r) => SettingRecord(
            key: r.settingKey,
            value: r.settingValue,
            updatedAt: r.updatedAt,
          ),
        ),
      );
    }

    final weights = <WeightRecord>[];
    for (final part in _chunks((keys['weight'] ?? {}).toList())) {
      final weightRows = await (db.select(
        db.bodyWeights,
      )..where((t) => t.id.isIn(part))).get();
      weights.addAll(weightRows.map(_weightRecord));
    }

    return ChangeSet(
      sessions: sessions,
      logs: logs,
      sets: sets,
      hidden: hidden,
      settings: settings,
      weights: weights,
      maxSeq: maxSeq,
    );
  }

  @override
  Future<void> clearPending(int seq) => db.customStatement(
    'DELETE FROM sync_outbox WHERE seq <= ?',
    [seq],
  );

  @override
  Future<int> pendingCount() async {
    final row = await db
        .customSelect(
          "SELECT COUNT(DISTINCT kind || ':' || row_key) AS n FROM sync_outbox",
        )
        .getSingle();
    return row.read<int>('n');
  }

  @override
  Future<void> markPending({bool healthOnly = false}) async {
    final health = kHealthSettingKeys.map((k) => "'$k'").join(', ');
    final synced = kSyncedSettingKeys.map((k) => "'$k'").join(', ');
    await db.transaction(() async {
      if (!healthOnly) {
        await db.customStatement(
          "INSERT INTO sync_outbox (kind, row_key) "
          "SELECT 'session', id FROM workout_sessions",
        );
        await db.customStatement(
          "INSERT INTO sync_outbox (kind, row_key) "
          "SELECT 'hidden', exercise_id FROM hidden_exercises",
        );
      }
      await db.customStatement(
        "INSERT INTO sync_outbox (kind, row_key) "
        "SELECT 'weight', id FROM body_weights",
      );
      await db.customStatement(
        "INSERT INTO sync_outbox (kind, row_key) "
        "SELECT 'setting', setting_key FROM app_settings "
        "WHERE setting_key IN (${healthOnly ? health : synced})",
      );
    });
  }

  /// True when [remote] is newer than the local copy (or there is none).
  /// Equal times mean the same write coming back from the server: skipped,
  /// so a phone's own pushes don't count as changes.
  static bool _wins(DateTime remote, DateTime? local) =>
      local == null || remote.isAfter(local);

  @override
  Future<ApplyResult> applyRemote(ChangeSet c) async {
    var applied = 0;
    var orphans = 0;
    await db.transaction(() async {
      // Sessions.
      for (final part in _chunks(c.sessions)) {
        final local = {
          for (final r in await (db.select(
            db.workoutSessions,
          )..where((t) => t.id.isIn(part.map((s) => s.id)))).get())
            r.id: r.updatedAt,
        };
        final win = [
          for (final s in part)
            if (_wins(s.updatedAt, local[s.id])) s,
        ];
        if (win.isEmpty) continue;
        await db.batch((b) {
          b.insertAllOnConflictUpdate(db.workoutSessions, [
            for (final s in win)
              WorkoutSessionsCompanion.insert(
                id: s.id,
                startedAt: s.startedAt.toUtc(),
                durationSeconds: s.durationSeconds,
                source: Value(s.source),
                updatedAt: s.updatedAt.toUtc(),
                deletedAt: Value(s.deletedAt?.toUtc()),
              ),
          ]);
        });
        applied += win.length;
      }

      // Exercise logs: only under a session that is here.
      for (final part in _chunks(c.logs)) {
        final parents = {
          for (final r in await (db.select(db.workoutSessions)
                ..where((t) => t.id.isIn(part.map((l) => l.sessionId).toSet())))
              .get())
            r.id,
        };
        final local = {
          for (final r in await (db.select(
            db.exerciseLogs,
          )..where((t) => t.id.isIn(part.map((l) => l.id)))).get())
            r.id: r.updatedAt,
        };
        final win = <LogRecord>[];
        for (final l in part) {
          if (!parents.contains(l.sessionId)) {
            orphans++;
          } else if (_wins(l.updatedAt, local[l.id])) {
            win.add(l);
          }
        }
        if (win.isEmpty) continue;
        await db.batch((b) {
          b.insertAllOnConflictUpdate(db.exerciseLogs, [
            for (final l in win)
              ExerciseLogsCompanion.insert(
                id: l.id,
                sessionId: l.sessionId,
                exerciseId: l.exerciseId,
                sortOrder: l.sortOrder,
                updatedAt: l.updatedAt.toUtc(),
                deletedAt: Value(l.deletedAt?.toUtc()),
              ),
          ]);
        });
        applied += win.length;
      }

      // Sets: only under an exercise log that is here.
      for (final part in _chunks(c.sets)) {
        final parents = {
          for (final r in await (db.select(db.exerciseLogs)
                ..where(
                  (t) => t.id.isIn(part.map((s) => s.exerciseLogId).toSet()),
                ))
              .get())
            r.id,
        };
        final local = {
          for (final r in await (db.select(
            db.setLogs,
          )..where((t) => t.id.isIn(part.map((s) => s.id)))).get())
            r.id: r.updatedAt,
        };
        final win = <SetRecord>[];
        for (final s in part) {
          if (!parents.contains(s.exerciseLogId)) {
            orphans++;
          } else if (_wins(s.updatedAt, local[s.id])) {
            win.add(s);
          }
        }
        if (win.isEmpty) continue;
        await db.batch((b) {
          b.insertAllOnConflictUpdate(db.setLogs, [
            for (final s in win)
              SetLogsCompanion.insert(
                id: s.id,
                exerciseLogId: s.exerciseLogId,
                sortOrder: s.sortOrder,
                weightKg: Value(s.weightKg),
                reps: Value(s.reps),
                seconds: Value(s.seconds),
                updatedAt: s.updatedAt.toUtc(),
                deletedAt: Value(s.deletedAt?.toUtc()),
              ),
          ]);
        });
        applied += win.length;
      }

      // Hidden exercises.
      for (final part in _chunks(c.hidden)) {
        final local = {
          for (final r in await (db.select(
            db.hiddenExercises,
          )..where((t) => t.exerciseId.isIn(part.map((h) => h.exerciseId)))).get())
            r.exerciseId: r.updatedAt,
        };
        final win = [
          for (final h in part)
            if (_wins(h.updatedAt, local[h.exerciseId])) h,
        ];
        if (win.isEmpty) continue;
        await db.batch((b) {
          b.insertAllOnConflictUpdate(db.hiddenExercises, [
            for (final h in win)
              HiddenExercisesCompanion.insert(
                exerciseId: h.exerciseId,
                updatedAt: h.updatedAt.toUtc(),
                deletedAt: Value(h.deletedAt?.toUtc()),
              ),
          ]);
        });
        applied += win.length;
      }

      // Settings: only keys that follow the account.
      final settings = [
        for (final s in c.settings)
          if (kSyncedSettingKeys.contains(s.key)) s,
      ];
      for (final part in _chunks(settings)) {
        final local = {
          for (final r in await (db.select(
            db.appSettings,
          )..where((t) => t.settingKey.isIn(part.map((s) => s.key)))).get())
            r.settingKey: r.updatedAt,
        };
        final win = [
          for (final s in part)
            if (_wins(s.updatedAt, local[s.key])) s,
        ];
        if (win.isEmpty) continue;
        await db.batch((b) {
          b.insertAllOnConflictUpdate(db.appSettings, [
            for (final s in win)
              AppSettingsCompanion.insert(
                settingKey: s.key,
                settingValue: s.value,
                updatedAt: s.updatedAt.toUtc(),
              ),
          ]);
        });
        applied += win.length;
      }

      // Body weights.
      for (final part in _chunks(c.weights)) {
        final local = {
          for (final r in await (db.select(
            db.bodyWeights,
          )..where((t) => t.id.isIn(part.map((w) => w.id)))).get())
            r.id: r.updatedAt,
        };
        final win = [
          for (final w in part)
            if (_wins(w.updatedAt, local[w.id])) w,
        ];
        if (win.isEmpty) continue;
        await db.batch((b) {
          b.insertAllOnConflictUpdate(db.bodyWeights, [
            for (final w in win)
              BodyWeightsCompanion.insert(
                id: w.id,
                measuredAt: w.measuredAt.toUtc(),
                weightKg: w.weightKg,
                updatedAt: w.updatedAt.toUtc(),
                deletedAt: Value(w.deletedAt?.toUtc()),
              ),
          ]);
        });
        applied += win.length;
      }
    });
    if (orphans > 0) {
      debugPrint('TodaySet: sync: $orphans rows wait for their parent');
    }
    return ApplyResult(applied: applied, orphans: orphans);
  }

  @override
  Future<SyncCursor?> cursor(SyncTable table) async =>
      SyncCursor.decode(await deviceValue(syncCursorKey(table)));

  @override
  Future<void> saveCursor(SyncTable table, SyncCursor cursor) =>
      setDeviceValue(syncCursorKey(table), cursor.encode());

  @override
  Future<String?> deviceValue(String key) async {
    final row = await (db.select(
      db.appSettings,
    )..where((t) => t.settingKey.equals(key))).getSingleOrNull();
    return row?.settingValue;
  }

  /// Writes without queueing: these keys never leave the phone.
  @override
  Future<void> setDeviceValue(String key, String? value) async {
    assert(!kSyncedSettingKeys.contains(key), '$key is a synced setting');
    if (value == null) {
      await (db.delete(
        db.appSettings,
      )..where((t) => t.settingKey.equals(key))).go();
      return;
    }
    await db
        .into(db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            settingKey: key,
            settingValue: value,
            updatedAt: _now(),
          ),
        );
  }

  @override
  Future<bool> healthSyncOn() async =>
      await deviceValue(kHealthSyncKey) == 'true';

  @override
  Future<void> setHealthSync(bool on) => saveSettings({kHealthSyncKey: '$on'});

  @override
  Future<void> clearAccountData() async {
    final synced = kSyncedSettingKeys.map((k) => "'$k'").join(', ');
    await db.transaction(() async {
      // Children first; the foreign keys would cascade anyway.
      await db.delete(db.setLogs).go();
      await db.delete(db.exerciseLogs).go();
      await db.delete(db.workoutSessions).go();
      await db.delete(db.hiddenExercises).go();
      await db.delete(db.bodyWeights).go();
      await db.customStatement('DELETE FROM sync_outbox');
      await db.customStatement(
        "DELETE FROM app_settings WHERE setting_key IN ($synced) "
        "OR setting_key LIKE 'sync.%' OR setting_key LIKE 'plus.%'",
      );
    });
  }

  // ---- row → record ----

  static SessionRecord _sessionRecord(SessionRow r) => SessionRecord(
    id: r.id,
    startedAt: r.startedAt,
    durationSeconds: r.durationSeconds,
    source: r.source,
    updatedAt: r.updatedAt,
    deletedAt: r.deletedAt,
  );

  static LogRecord _logRecord(ExerciseLogRow r) => LogRecord(
    id: r.id,
    sessionId: r.sessionId,
    exerciseId: r.exerciseId,
    sortOrder: r.sortOrder,
    updatedAt: r.updatedAt,
    deletedAt: r.deletedAt,
  );

  static SetRecord _setRecord(SetLogRow r) => SetRecord(
    id: r.id,
    exerciseLogId: r.exerciseLogId,
    sortOrder: r.sortOrder,
    weightKg: r.weightKg,
    reps: r.reps,
    seconds: r.seconds,
    updatedAt: r.updatedAt,
    deletedAt: r.deletedAt,
  );

  static WeightRecord _weightRecord(BodyWeightRow r) => WeightRecord(
    id: r.id,
    measuredAt: r.measuredAt,
    weightKg: r.weightKg,
    updatedAt: r.updatedAt,
    deletedAt: r.deletedAt,
  );
}
