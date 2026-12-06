import 'package:flutter/foundation.dart';

import 'sync_models.dart';
import 'sync_store.dart';

/// What one sync run did.
class SyncResult {
  const SyncResult({this.pushed = 0, this.pulled = 0});

  /// Rows sent to the server.
  final int pushed;

  /// Rows from the server written on this phone.
  final int pulled;
}

/// One sync run: push this phone's changes, then pull the server's.
/// Pure logic over [SyncStore] and [SyncRemote], so tests can run it
/// against an in-memory server.
class SyncEngine {
  SyncEngine({required this.store, required this.remote, this.pageSize = 500});

  final SyncStore store;
  final SyncRemote remote;
  final int pageSize;

  /// Throws when the server can't be reached; nothing is lost then: the
  /// outbox and the cursors only move after a step succeeded.
  Future<SyncResult> run() async {
    final pushed = await _push();
    final pulled = await _pull();
    return SyncResult(pushed: pushed, pulled: pulled);
  }

  Future<int> _push() async {
    final pending = await store.pendingChanges();
    if (pending.isEmpty) return 0;
    final consent = await store.healthSyncOn();
    var send = consent ? pending : pending.withoutHealth();
    final checked = send.withinServerLimits();
    if (checked.count != send.count) {
      debugPrint(
        'TodaySet: sync: ${send.count - checked.count} rows are outside the '
        "server's limits and stay on this phone",
      );
    }
    send = checked;
    if (!send.isEmpty) await remote.push(send);
    // Health rows held back without consent are dropped from the outbox too:
    // turning consent on queues them again (markPending(healthOnly: true)).
    await store.clearPending(pending.maxSeq);
    return send.count;
  }

  Future<int> _pull() async {
    var pulled = 0;
    // A child row can arrive before its parent when another phone pushes
    // mid-pull. Its table then keeps its cursor and the pull runs again.
    for (var pass = 0; pass < 2; pass++) {
      var waiting = false;
      for (final table in SyncTable.values) {
        var cursor = await store.cursor(table);
        while (true) {
          final page = await remote.pull(table, cursor, limit: pageSize);
          if (page.rows == 0) break;
          final result = await store.applyRemote(page.changes);
          pulled += result.applied;
          if (result.orphans > 0) {
            waiting = true;
            break;
          }
          cursor = page.next!;
          await store.saveCursor(table, cursor);
          if (page.rows < pageSize) break;
        }
      }
      if (!waiting) break;
    }
    return pulled;
  }
}
