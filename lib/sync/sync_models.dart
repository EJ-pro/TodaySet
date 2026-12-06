/// Rows exchanged with the server, independent of drift and Supabase.
///
/// Times are instants (compare with isBefore/isAfter, never ==). Weights are
/// kilograms. These mirror the server tables in
/// supabase/migrations/20261204000000_init.sql.
library;

/// Settings that follow the account to every phone. Everything else in
/// app_settings stays on the phone (language, the health-notice version,
/// today's respin counters, sync bookkeeping).
const Set<String> kSyncedSettingKeys = {
  'onboarded',
  'unit',
  'access',
  'level',
  'parts',
  'count',
  'heightCm',
  'birthYear',
  'sex',
  kHealthSyncKey,
  ...kHealthSettingKeys,
};

/// Health data (개인정보 보호법 민감정보): sent to the server only while the
/// account's [kHealthSyncKey] consent is on. Body weights count too.
const Set<String> kHealthSettingKeys = {'injuries', 'injuryNote'};

/// 'true' when the person agreed to back up body weight and injuries.
/// Synced, so every phone of the account follows the same choice.
const String kHealthSyncKey = 'healthSync';

/// Phone-only bookkeeping keys in app_settings.
const String kSyncOwnerKey = 'sync.owner';
String syncCursorKey(SyncTable t) => 'sync.cursor.${t.name}';

/// Server tables in pull order: parents before children.
enum SyncTable {
  workoutSessions('workout_sessions', 'id'),
  exerciseLogs('exercise_logs', 'id'),
  setLogs('set_logs', 'id'),
  hiddenExercises('hidden_exercises', 'exercise_id'),
  appSettings('app_settings', 'setting_key'),
  bodyWeights('body_weights', 'id');

  const SyncTable(this.remote, this.keyColumn);

  /// Table name on the server.
  final String remote;

  /// Column that orders rows sharing one server_updated_at.
  final String keyColumn;
}

/// Where the last pull of a table stopped: the last row's server time and
/// key. Server times come from one clock, so they never go backwards.
class SyncCursor {
  const SyncCursor(this.at, this.key);

  /// Server time as UTC ISO-8601 ("…Z"), microseconds kept.
  final String at;
  final String key;

  String encode() => '$at|$key';

  static SyncCursor? decode(String? s) {
    if (s == null) return null;
    final i = s.indexOf('|');
    if (i <= 0) return null;
    return SyncCursor(s.substring(0, i), s.substring(i + 1));
  }

  @override
  String toString() => encode();
}

class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.startedAt,
    required this.durationSeconds,
    required this.source,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final DateTime startedAt;
  final int durationSeconds;
  final String source;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class LogRecord {
  const LogRecord({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.sortOrder,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String sessionId;
  final String exerciseId;
  final int sortOrder;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class SetRecord {
  const SetRecord({
    required this.id,
    required this.exerciseLogId,
    required this.sortOrder,
    required this.updatedAt,
    this.weightKg,
    this.reps,
    this.seconds,
    this.deletedAt,
  });

  final String id;
  final String exerciseLogId;
  final int sortOrder;
  final double? weightKg;
  final int? reps;
  final int? seconds;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class HiddenRecord {
  const HiddenRecord({
    required this.exerciseId,
    required this.updatedAt,
    this.deletedAt,
  });

  final String exerciseId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class SettingRecord {
  const SettingRecord({
    required this.key,
    required this.value,
    required this.updatedAt,
  });

  final String key;
  final String value;
  final DateTime updatedAt;
}

class WeightRecord {
  const WeightRecord({
    required this.id,
    required this.measuredAt,
    required this.weightKg,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final DateTime measuredAt;
  final double weightKg;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

/// A batch of rows: local changes to push, or a page pulled from the server.
class ChangeSet {
  const ChangeSet({
    this.sessions = const [],
    this.logs = const [],
    this.sets = const [],
    this.hidden = const [],
    this.settings = const [],
    this.weights = const [],
    this.maxSeq = 0,
  });

  final List<SessionRecord> sessions;
  final List<LogRecord> logs;
  final List<SetRecord> sets;
  final List<HiddenRecord> hidden;
  final List<SettingRecord> settings;
  final List<WeightRecord> weights;

  /// Local changes only: the last outbox entry they cover.
  final int maxSeq;

  int get count =>
      sessions.length +
      logs.length +
      sets.length +
      hidden.length +
      settings.length +
      weights.length;

  bool get isEmpty => count == 0;

  /// Without body weights and the health settings (no consent).
  ChangeSet withoutHealth() => ChangeSet(
    sessions: sessions,
    logs: logs,
    sets: sets,
    hidden: hidden,
    settings: [
      for (final s in settings)
        if (!kHealthSettingKeys.contains(s.key)) s,
    ],
    maxSeq: maxSeq,
  );

  /// Drops rows the server would refuse (its CHECK limits), so one bad
  /// value can't block every later sync. Returns the kept rows.
  ChangeSet withinServerLimits() {
    bool okSet(SetRecord s) =>
        (s.weightKg == null || (s.weightKg! >= 0 && s.weightKg! < 2000)) &&
        (s.reps == null || (s.reps! >= 0 && s.reps! <= 10000)) &&
        (s.seconds == null || (s.seconds! >= 0 && s.seconds! <= 86400)) &&
        s.sortOrder >= 0;
    bool okExercise(String id) => id.isNotEmpty && id.length <= 120;
    return ChangeSet(
      sessions: [
        for (final s in sessions)
          if (s.durationSeconds >= 0 &&
              const {'drawn', 'daily', 'manual'}.contains(s.source))
            s,
      ],
      logs: [
        for (final l in logs)
          if (okExercise(l.exerciseId) && l.sortOrder >= 0) l,
      ],
      sets: [for (final s in sets) if (okSet(s)) s],
      hidden: [for (final h in hidden) if (okExercise(h.exerciseId)) h],
      settings: [
        for (final s in settings)
          if (s.key.isNotEmpty && s.key.length <= 64 && s.value.length <= 4000)
            s,
      ],
      weights: [
        for (final w in weights)
          if (w.weightKg >= 20 && w.weightKg <= 700) w,
      ],
      maxSeq: maxSeq,
    );
  }
}

/// One page of a pulled table, and where the next page starts.
class PullPage {
  const PullPage({required this.changes, required this.rows, this.next});

  final ChangeSet changes;

  /// Rows in the page (all one table).
  final int rows;

  /// Cursor after the last row; null when the page is empty.
  final SyncCursor? next;
}

/// What applying a pulled page did locally.
class ApplyResult {
  const ApplyResult({this.applied = 0, this.orphans = 0});

  /// Rows written (newer than the local copy, or new).
  final int applied;

  /// Child rows whose parent isn't here yet (pushed by another phone
  /// mid-pull). The table is pulled again rather than skipping them.
  final int orphans;
}
