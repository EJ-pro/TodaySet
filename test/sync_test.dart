import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/db/database.dart';
import 'package:todayset/data/db/drift_repository.dart';
import 'package:todayset/data/repository.dart';
import 'package:todayset/sync/sync_engine.dart';
import 'package:todayset/sync/sync_models.dart';
import 'package:todayset/sync/sync_store.dart';

/// In-memory server with the real server's rules: newer updated_at wins
/// (keep_newer), every write gets a later server time, pull is ordered by
/// (server time, key).
class FakeRemote implements SyncRemote {
  final Map<SyncTable, Map<String, ({Object row, DateTime updated, String at})>>
  tables = {for (final t in SyncTable.values) t: {}};
  final List<(String, bool)> consents = [];
  int _tick = 0;
  int pushes = 0;

  String _now() => DateTime.utc(2026, 12, 6).add(Duration(microseconds: ++_tick)).toIso8601String();

  // One server time per push, like Postgres now() in one transaction:
  // rows sharing a time must still page correctly.
  late String _at;

  void _put(SyncTable t, String key, Object row, DateTime updated) {
    final old = tables[t]![key];
    if (old != null && updated.isBefore(old.updated)) return; // keep_newer
    tables[t]![key] = (row: row, updated: updated, at: _at);
  }

  @override
  Future<void> push(ChangeSet c) async {
    pushes++;
    _at = _now();
    for (final r in c.sessions) {
      _put(SyncTable.workoutSessions, r.id, r, r.updatedAt);
    }
    for (final r in c.logs) {
      _put(SyncTable.exerciseLogs, r.id, r, r.updatedAt);
    }
    for (final r in c.sets) {
      _put(SyncTable.setLogs, r.id, r, r.updatedAt);
    }
    for (final r in c.hidden) {
      _put(SyncTable.hiddenExercises, r.exerciseId, r, r.updatedAt);
    }
    for (final r in c.settings) {
      _put(SyncTable.appSettings, r.key, r, r.updatedAt);
    }
    for (final r in c.weights) {
      _put(SyncTable.bodyWeights, r.id, r, r.updatedAt);
    }
  }

  @override
  Future<PullPage> pull(SyncTable t, SyncCursor? after, {int limit = 500}) async {
    final rows = tables[t]!.entries.toList()
      ..sort((a, b) {
        final c = a.value.at.compareTo(b.value.at);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    final page = [
      for (final e in rows)
        if (after == null ||
            e.value.at.compareTo(after.at) > 0 ||
            (e.value.at == after.at && e.key.compareTo(after.key) > 0))
          e,
    ].take(limit).toList();
    if (page.isEmpty) return const PullPage(changes: ChangeSet(), rows: 0);
    List<T> of<T>() => [for (final e in page) e.value.row as T];
    final changes = switch (t) {
      SyncTable.workoutSessions => ChangeSet(sessions: of()),
      SyncTable.exerciseLogs => ChangeSet(logs: of()),
      SyncTable.setLogs => ChangeSet(sets: of()),
      SyncTable.hiddenExercises => ChangeSet(hidden: of()),
      SyncTable.appSettings => ChangeSet(settings: of()),
      SyncTable.bodyWeights => ChangeSet(weights: of()),
    };
    return PullPage(
      changes: changes,
      rows: page.length,
      next: SyncCursor(page.last.value.at, page.last.key),
    );
  }

  @override
  Future<void> recordConsent(String kind, String version, bool agreed) async {
    consents.add((kind, agreed));
  }

  @override
  Future<void> deleteHealthData() async {
    tables[SyncTable.bodyWeights]!.clear();
    tables[SyncTable.appSettings]!.removeWhere(
      (k, _) => kHealthSettingKeys.contains(k),
    );
  }
}

DriftRepository phone() => DriftRepository(AppDatabase(NativeDatabase.memory()));

StoredSession session(String id, {DateTime? at}) => StoredSession(
  id: '00000000-0000-4000-8000-${id.padLeft(12, '0')}',
  startedAt: at ?? DateTime.utc(2026, 12, 5, 9),
  duration: const Duration(minutes: 40),
  source: 'manual',
  logs: [
    StoredLog(
      id: '10000000-0000-4000-8000-${id.padLeft(12, '0')}',
      exerciseId: 'goblet_squat',
      sets: [
        StoredSet(
          id: '20000000-0000-4000-8000-${id.padLeft(12, '0')}',
          weightKg: 20,
          reps: 10,
        ),
      ],
    ),
  ],
);

void main() {
  late FakeRemote server;
  setUp(() => server = FakeRemote());

  test('a workout logged on one phone shows up on another', () async {
    final a = phone();
    final b = phone();
    await a.saveSession(session('1'));
    expect(await a.pendingCount(), 1);

    final pushed = await SyncEngine(store: a, remote: server).run();
    expect(pushed.pushed, 3); // session, log, set
    expect(await a.pendingCount(), 0);

    final pulled = await SyncEngine(store: b, remote: server).run();
    expect(pulled.pulled, 3);
    final data = await b.load();
    expect(data.sessions.single.logs.single.sets.single.reps, 10);
    // Pulled rows are not queued to go back up.
    expect(await b.pendingCount(), 0);
  });

  test("a phone's own pushes don't come back as changes", () async {
    final a = phone();
    await a.saveSession(session('1'));
    final first = await SyncEngine(store: a, remote: server).run();
    expect(first.pulled, 0);
    final again = await SyncEngine(store: a, remote: server).run();
    expect(again.pushed, 0);
    expect(again.pulled, 0);
  });

  test('the later change wins on both phones', () async {
    final a = phone();
    final b = phone();
    await a.saveSettings({'unit': 'kg'});
    await SyncEngine(store: a, remote: server).run();
    await SyncEngine(store: b, remote: server).run();

    await b.saveSettings({'unit': 'lb'}); // later
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await SyncEngine(store: b, remote: server).run();
    await SyncEngine(store: a, remote: server).run();
    expect((await a.load()).settings['unit'], 'lb');
    expect((await b.load()).settings['unit'], 'lb');
  });

  test('an older copy pushed late does not roll the server back', () async {
    final a = phone();
    final b = phone();
    await a.saveSettings({'level': 'beginner'});
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await b.saveSettings({'level': 'advanced'}); // newer, pushed first
    await SyncEngine(store: b, remote: server).run();
    await SyncEngine(store: a, remote: server).run(); // pushes the older one
    expect((await a.load()).settings['level'], 'advanced');
  });

  test('phone-only settings never leave the phone', () async {
    final a = phone();
    await a.saveSettings({'language': 'ko', 'respinsUsed': '2', 'unit': 'lb'});
    await SyncEngine(store: a, remote: server).run();
    expect(server.tables[SyncTable.appSettings]!.keys, {'unit'});
  });

  test('saving the same values queues nothing', () async {
    final a = phone();
    await a.saveSettings({'unit': 'lb', 'level': 'beginner'});
    await SyncEngine(store: a, remote: server).run();
    await a.saveSettings({'unit': 'lb', 'level': 'beginner'});
    expect(await a.pendingCount(), 0);
  });

  test('health data waits for consent', () async {
    final a = phone();
    await a.saveWeight(
      StoredWeight(
        id: '30000000-0000-4000-8000-000000000001',
        measuredAt: DateTime.utc(2026, 12, 5),
        weightKg: 72.5,
      ),
    );
    await a.saveSettings({'injuries': 'knee', 'unit': 'kg'});
    await SyncEngine(store: a, remote: server).run();
    expect(server.tables[SyncTable.bodyWeights], isEmpty);
    expect(server.tables[SyncTable.appSettings]!.keys, {'unit'});
    expect(await a.pendingCount(), 0);

    // Consent on: the health rows are queued again and go up.
    await a.setHealthSync(true);
    await a.markPending(healthOnly: true);
    await SyncEngine(store: a, remote: server).run();
    expect(server.tables[SyncTable.bodyWeights]!.length, 1);
    expect(
      server.tables[SyncTable.appSettings]!.keys,
      containsAll(['unit', 'injuries', kHealthSyncKey]),
    );
  });

  test('a deleted weight is deleted on the other phone', () async {
    final a = phone();
    final b = phone();
    await a.setHealthSync(true);
    const id = '30000000-0000-4000-8000-000000000002';
    await a.saveWeight(
      StoredWeight(id: id, measuredAt: DateTime.utc(2026, 12, 5), weightKg: 70),
    );
    await SyncEngine(store: a, remote: server).run();
    await SyncEngine(store: b, remote: server).run();
    expect((await b.load()).weights, hasLength(1));

    await Future<void>.delayed(const Duration(milliseconds: 5));
    await a.deleteWeight(id);
    await SyncEngine(store: a, remote: server).run();
    await SyncEngine(store: b, remote: server).run();
    expect((await b.load()).weights, isEmpty);
  });

  test('records from before the first sign-in are uploaded', () async {
    final a = phone();
    await a.saveSession(session('1'));
    await a.setHidden('push_up', true);
    await a.clearPending(1 << 30); // as if written before the outbox existed
    expect(await a.pendingCount(), 0);

    await a.markPending();
    await SyncEngine(store: a, remote: server).run();
    expect(server.tables[SyncTable.workoutSessions], hasLength(1));
    expect(server.tables[SyncTable.setLogs], hasLength(1));
    expect(server.tables[SyncTable.hiddenExercises]!.keys, {'push_up'});
  });

  test('changes made during a push stay queued', () async {
    final a = phone();
    await a.saveSession(session('1'));
    final pending = await a.pendingChanges();
    await a.saveSession(session('2')); // after the snapshot
    await a.clearPending(pending.maxSeq);
    expect(await a.pendingCount(), 1);
  });

  test('a child row without its parent waits instead of being lost', () async {
    final a = phone();
    final orphan = await a.applyRemote(
      ChangeSet(
        logs: [
          LogRecord(
            id: '10000000-0000-4000-8000-000000000009',
            sessionId: '00000000-0000-4000-8000-000000000009',
            exerciseId: 'goblet_squat',
            sortOrder: 0,
            updatedAt: DateTime.utc(2026, 12, 5),
          ),
        ],
      ),
    );
    expect(orphan.orphans, 1);
    expect(orphan.applied, 0);
  });

  test('pulls in pages without skipping rows that share a server time', () async {
    final a = phone();
    for (var i = 1; i <= 7; i++) {
      await a.saveSession(session('$i'));
    }
    await SyncEngine(store: a, remote: server).run();
    final b = phone();
    await SyncEngine(store: b, remote: server, pageSize: 2).run();
    expect((await b.load()).sessions, hasLength(7));
  });

  test("signing out removes the account's data but keeps phone settings", () async {
    final a = phone();
    await a.saveSession(session('1'));
    await a.saveSettings({'language': 'ko', 'unit': 'lb', 'healthNoticeVersion': '1'});
    await a.setDeviceValue(kSyncOwnerKey, 'user-1');
    await a.clearAccountData();
    final data = await a.load();
    expect(data.sessions, isEmpty);
    expect(data.settings, {'language': 'ko', 'healthNoticeVersion': '1'});
    expect(await a.pendingCount(), 0);
    expect(await a.deviceValue(kSyncOwnerKey), isNull);
  });

  test('server limits keep one bad value from blocking sync', () {
    final c = ChangeSet(
      weights: [
        WeightRecord(id: 'a', measuredAt: DateTime.utc(2026), weightKg: 5, updatedAt: DateTime.utc(2026)),
        WeightRecord(id: 'b', measuredAt: DateTime.utc(2026), weightKg: 70, updatedAt: DateTime.utc(2026)),
      ],
      sets: [
        SetRecord(id: 's', exerciseLogId: 'l', sortOrder: 0, reps: 99999, updatedAt: DateTime.utc(2026)),
      ],
    ).withinServerLimits();
    expect(c.weights.map((w) => w.id), ['b']);
    expect(c.sets, isEmpty);
  });

  test('synced keys match the keys the app saves', () {
    // AppState.settingsMap keys that should follow the account.
    const appKeys = {
      'onboarded', 'healthNoticeVersion', 'language', 'unit', 'access',
      'level', 'parts', 'count', 'usageDay', 'respinsUsed', 'bonusRespins',
      'heightCm', 'birthYear', 'sex', 'injuries', 'injuryNote',
    };
    expect(appKeys.containsAll(kSyncedSettingKeys.difference({kHealthSyncKey})), isTrue);
    expect(kSyncedSettingKeys.contains('language'), isFalse);
  });
}
