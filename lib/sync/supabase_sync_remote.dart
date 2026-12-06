// Hides its AuthUser: the app has its own (auth/auth_service.dart).
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'sync_models.dart';
import 'sync_store.dart';

/// [SyncRemote] on the Supabase tables from supabase/migrations.
/// Row Level Security limits every call to the signed-in user's rows.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._client);

  final SupabaseClient _client;

  /// Rows per upsert request.
  static const int _batch = 500;

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in.');
    return id;
  }

  static String? _ts(DateTime? t) => t?.toUtc().toIso8601String();

  Future<void> _upsert(
    String table,
    List<Map<String, dynamic>> rows,
    String onConflict,
  ) async {
    for (var i = 0; i < rows.length; i += _batch) {
      final end = i + _batch > rows.length ? rows.length : i + _batch;
      await _client
          .from(table)
          .upsert(rows.sublist(i, end), onConflict: onConflict);
    }
  }

  @override
  Future<void> push(ChangeSet c) async {
    final uid = _uid;
    // Parents first: the server's foreign keys check every child.
    await _upsert('workout_sessions', [
      for (final s in c.sessions)
        {
          'id': s.id,
          'user_id': uid,
          'started_at': _ts(s.startedAt),
          'duration_seconds': s.durationSeconds,
          'source': s.source,
          'updated_at': _ts(s.updatedAt),
          'deleted_at': _ts(s.deletedAt),
        },
    ], 'id');
    await _upsert('exercise_logs', [
      for (final l in c.logs)
        {
          'id': l.id,
          'user_id': uid,
          'session_id': l.sessionId,
          'exercise_id': l.exerciseId,
          'sort_order': l.sortOrder,
          'updated_at': _ts(l.updatedAt),
          'deleted_at': _ts(l.deletedAt),
        },
    ], 'id');
    await _upsert('set_logs', [
      for (final s in c.sets)
        {
          'id': s.id,
          'user_id': uid,
          'exercise_log_id': s.exerciseLogId,
          'sort_order': s.sortOrder,
          'weight_kg': s.weightKg,
          'reps': s.reps,
          'seconds': s.seconds,
          'updated_at': _ts(s.updatedAt),
          'deleted_at': _ts(s.deletedAt),
        },
    ], 'id');
    await _upsert('hidden_exercises', [
      for (final h in c.hidden)
        {
          'user_id': uid,
          'exercise_id': h.exerciseId,
          'updated_at': _ts(h.updatedAt),
          'deleted_at': _ts(h.deletedAt),
        },
    ], 'user_id,exercise_id');
    await _upsert('app_settings', [
      for (final s in c.settings)
        {
          'user_id': uid,
          'setting_key': s.key,
          'setting_value': s.value,
          'updated_at': _ts(s.updatedAt),
        },
    ], 'user_id,setting_key');
    await _upsert('body_weights', [
      for (final w in c.weights)
        {
          'id': w.id,
          'user_id': uid,
          'measured_at': _ts(w.measuredAt),
          'weight_kg': w.weightKg,
          'updated_at': _ts(w.updatedAt),
          'deleted_at': _ts(w.deletedAt),
        },
    ], 'id');
  }

  @override
  Future<PullPage> pull(
    SyncTable table,
    SyncCursor? after, {
    int limit = 500,
  }) async {
    var query = _client.from(table.remote).select();
    if (after != null) {
      // Rows after (time, key): later time, or same time and later key.
      // Values are quoted: times contain ':' and '.'.
      final k = table.keyColumn;
      query = query.or(
        'server_updated_at.gt."${after.at}",'
        'and(server_updated_at.eq."${after.at}",$k.gt."${after.key}")',
      );
    }
    final List<Map<String, dynamic>> rows = await query
        .order('server_updated_at', ascending: true)
        .order(table.keyColumn, ascending: true)
        .limit(limit);
    if (rows.isEmpty) return const PullPage(changes: ChangeSet(), rows: 0);

    DateTime t(Object? v) => DateTime.parse(v! as String);
    DateTime? tn(Object? v) => v == null ? null : DateTime.parse(v as String);
    double? d(Object? v) => (v as num?)?.toDouble();

    final last = rows.last;
    final next = SyncCursor(
      t(last['server_updated_at']).toUtc().toIso8601String(),
      '${last[table.keyColumn]}',
    );
    final changes = switch (table) {
      SyncTable.workoutSessions => ChangeSet(
        sessions: [
          for (final r in rows)
            SessionRecord(
              id: r['id'] as String,
              startedAt: t(r['started_at']),
              durationSeconds: r['duration_seconds'] as int,
              source: r['source'] as String,
              updatedAt: t(r['updated_at']),
              deletedAt: tn(r['deleted_at']),
            ),
        ],
      ),
      SyncTable.exerciseLogs => ChangeSet(
        logs: [
          for (final r in rows)
            LogRecord(
              id: r['id'] as String,
              sessionId: r['session_id'] as String,
              exerciseId: r['exercise_id'] as String,
              sortOrder: r['sort_order'] as int,
              updatedAt: t(r['updated_at']),
              deletedAt: tn(r['deleted_at']),
            ),
        ],
      ),
      SyncTable.setLogs => ChangeSet(
        sets: [
          for (final r in rows)
            SetRecord(
              id: r['id'] as String,
              exerciseLogId: r['exercise_log_id'] as String,
              sortOrder: r['sort_order'] as int,
              weightKg: d(r['weight_kg']),
              reps: r['reps'] as int?,
              seconds: r['seconds'] as int?,
              updatedAt: t(r['updated_at']),
              deletedAt: tn(r['deleted_at']),
            ),
        ],
      ),
      SyncTable.hiddenExercises => ChangeSet(
        hidden: [
          for (final r in rows)
            HiddenRecord(
              exerciseId: r['exercise_id'] as String,
              updatedAt: t(r['updated_at']),
              deletedAt: tn(r['deleted_at']),
            ),
        ],
      ),
      SyncTable.appSettings => ChangeSet(
        settings: [
          for (final r in rows)
            SettingRecord(
              key: r['setting_key'] as String,
              value: r['setting_value'] as String,
              updatedAt: t(r['updated_at']),
            ),
        ],
      ),
      SyncTable.bodyWeights => ChangeSet(
        weights: [
          for (final r in rows)
            WeightRecord(
              id: r['id'] as String,
              measuredAt: t(r['measured_at']),
              weightKg: d(r['weight_kg'])!,
              updatedAt: t(r['updated_at']),
              deletedAt: tn(r['deleted_at']),
            ),
        ],
      ),
    };
    return PullPage(changes: changes, rows: rows.length, next: next);
  }

  @override
  Future<void> recordConsent(String kind, String version, bool agreed) async {
    await _client.from('consents').insert({
      'user_id': _uid,
      'kind': kind,
      'version': version,
      'agreed': agreed,
    });
  }

  @override
  Future<void> deleteHealthData() async {
    await _client.rpc('delete_my_health_data');
  }
}
