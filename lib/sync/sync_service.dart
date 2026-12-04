/// Server sync, phase 2. This file fixes the contract; the Supabase
/// implementation comes with local schema 4 (the `dirty` flags below).
///
/// Design (docs/02 Dev/Supabase 연동과 로그인.md › 동기화):
/// - Local first. Screens keep writing to SQLite only; sync runs after a
///   write (debounced), on app start and on resume. Offline is normal.
/// - Push: rows with `dirty = 1` are upserted to Supabase in parent→child
///   order (sessions → exercise_logs → set_logs), then marked clean if
///   their `updated_at` didn't change meanwhile.
/// - Pull: rows with `server_updated_at` > the last pull cursor. The cursor
///   is the server's clock (a trigger sets it), never the phone's.
/// - Conflicts: last write wins on the client `updated_at`. Ids are UUIDs
///   made on the phone, so two phones never create the same row.
/// - Deletes are `deleted_at` tombstones, synced like any other change.
/// - Health data (injuries, body weight) syncs only with its own consent
///   (`sync.healthConsent`); without it, it stays on this phone.
abstract class SyncService {
  /// Pushes local changes, then pulls the server's. Safe to call often:
  /// overlapping calls share one run.
  Future<SyncResult> sync();

  /// After the first sign-in on this phone: uploads what was recorded
  /// before (if anything), then pulls the account's data. Both sets are
  /// kept; UUIDs make the merge a plain union.
  Future<void> adoptLocalData(String userId);

  /// Before sign-out: pushes what's left, then wipes the local database so
  /// the next account on this phone starts empty. Returns false if there
  /// were unsynced changes it couldn't push (ask before wiping them).
  Future<bool> flushAndClear();
}

class SyncResult {
  const SyncResult({this.pushed = 0, this.pulled = 0, this.error});

  final int pushed;
  final int pulled;

  /// Null on success. Sync failures never block the app.
  final Object? error;

  bool get ok => error == null;
}

/// Does nothing. Until phase 2, and when Supabase isn't configured.
class NoopSyncService implements SyncService {
  const NoopSyncService();

  @override
  Future<SyncResult> sync() async => const SyncResult();

  @override
  Future<void> adoptLocalData(String userId) async {}

  @override
  Future<bool> flushAndClear() async => true;
}
