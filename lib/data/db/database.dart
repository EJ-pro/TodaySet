import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

// On-device database (SQLite via drift).
//
// Every row syncs with the server (Supabase, lib/sync):
// - text UUID primary keys, so rows made offline on two devices never clash
// - updated_at on every row, to know which copy is newer
// - deleted_at instead of hard deletes, so a delete can be synced too
// - sync_outbox (schema 4, plain SQL) lists rows changed on this phone
// Times are stored as UTC ISO-8601 text (see build.yaml).
// Weights are always kilograms; the screen converts for lb users.

@DataClassName('SessionRow')
@TableIndex(name: 'idx_sessions_started_at', columns: {#startedAt})
class WorkoutSessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get durationSeconds => integer()();

  /// How it started: drawn, daily or manual. Added in schema 2.
  TextColumn get source => text().withDefault(const Constant('drawn'))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExerciseLogRow')
@TableIndex(name: 'idx_exercise_logs_session', columns: {#sessionId})
@TableIndex(name: 'idx_exercise_logs_exercise', columns: {#exerciseId})
class ExerciseLogs extends Table {
  TextColumn get id => text()();

  /// → workout_sessions.id (see [customConstraints]).
  TextColumn get sessionId => text()();

  /// Catalog id, e.g. "barbell_squat". Not a foreign key: the catalog is code.
  TextColumn get exerciseId => text()();

  /// Order within the session, from 0.
  IntColumn get sortOrder => integer()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  // Declared as SQL rather than with references(): drift_dev 2.31 with
  // analyzer 10 silently drops references(Table, #col). Tested in
  // repository_test.dart ("foreign keys are on and deletes cascade").
  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (session_id) REFERENCES workout_sessions (id) ON DELETE CASCADE',
  ];
}

@DataClassName('SetLogRow')
@TableIndex(name: 'idx_set_logs_exercise_log', columns: {#exerciseLogId})
class SetLogs extends Table {
  TextColumn get id => text()();

  /// → exercise_logs.id (see [customConstraints]).
  TextColumn get exerciseLogId => text()();

  /// Order within the exercise, from 0.
  IntColumn get sortOrder => integer()();
  RealColumn get weightKg => real().nullable()();
  IntColumn get reps => integer().nullable()();
  IntColumn get seconds => integer().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (exercise_log_id) REFERENCES exercise_logs (id) ON DELETE CASCADE',
  ];
}

/// Exercises the user took out of draws. Showing one again sets deleted_at.
@DataClassName('HiddenExerciseRow')
class HiddenExercises extends Table {
  TextColumn get exerciseId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {exerciseId};
}

/// Settings and small counters as key/value text.
@DataClassName('SettingRow')
class AppSettings extends Table {
  TextColumn get settingKey => text()();
  TextColumn get settingValue => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {settingKey};
}

/// Body-weight log, one row per entry. Added in schema 3.
@DataClassName('BodyWeightRow')
@TableIndex(name: 'idx_body_weights_measured_at', columns: {#measuredAt})
class BodyWeights extends Table {
  TextColumn get id => text()();
  DateTimeColumn get measuredAt => dateTime()();
  RealColumn get weightKg => real()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    WorkoutSessions,
    ExerciseLogs,
    SetLogs,
    HiddenExercises,
    AppSettings,
    BodyWeights,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the app database file. Pass an [executor] in tests
  /// (e.g. `NativeDatabase.memory()`).
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'todayset'));

  /// Bump this and add a step in [migration] whenever a table changes.
  /// 1: first version. 2: workout_sessions.source. 3: body_weights.
  /// 4: sync_outbox.
  @override
  int get schemaVersion => 4;

  /// Rows changed on this phone and not yet pushed: one entry per write,
  /// in order. Kept as plain SQL (no generated code): only the sync code
  /// in DriftRepository reads it. kind: session, hidden, setting, weight.
  static const String outboxTableSql =
      'CREATE TABLE IF NOT EXISTS sync_outbox ('
      'seq INTEGER PRIMARY KEY AUTOINCREMENT, '
      'kind TEXT NOT NULL, '
      'row_key TEXT NOT NULL)';

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(outboxTableSql);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Existing sessions were all drawn: the column default covers them.
        await m.addColumn(workoutSessions, workoutSessions.source);
      }
      if (from < 3) {
        await m.createTable(bodyWeights);
        await m.createIndex(idxBodyWeightsMeasuredAt);
      }
      if (from < 4) {
        // Records from before stay out of it: the first sign-in queues
        // them all (SyncStore.markPending).
        await customStatement(outboxTableSql);
      }
    },
    beforeOpen: (details) async {
      // SQLite leaves foreign keys off unless asked, per connection.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
