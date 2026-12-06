import 'sync_models.dart';

/// The phone side of sync. DriftRepository implements it.
///
/// Every local write also records an outbox entry in the same transaction;
/// writes coming from the server don't, so they are never pushed back.
abstract class SyncStore {
  /// Rows changed on this phone since the last successful push. A session
  /// comes with all of its exercise logs and sets.
  Future<ChangeSet> pendingChanges();

  /// Forgets outbox entries up to [seq] once they reached the server.
  /// Entries added meanwhile stay.
  Future<void> clearPending(int seq);

  /// Distinct rows still waiting to be pushed.
  Future<int> pendingCount();

  /// Queues every existing row for upload: the first sign-in on a phone
  /// with records from before. [healthOnly] queues just body weights and
  /// the injury settings (consent just turned on).
  Future<void> markPending({bool healthOnly = false});

  /// Writes a pulled page: a row wins only if it is newer than the local
  /// copy (last write wins on updated_at). Never queues anything.
  Future<ApplyResult> applyRemote(ChangeSet changes);

  Future<SyncCursor?> cursor(SyncTable table);
  Future<void> saveCursor(SyncTable table, SyncCursor cursor);

  /// Phone-only bookkeeping (e.g. [kSyncOwnerKey]); null clears it.
  Future<String?> deviceValue(String key);
  Future<void> setDeviceValue(String key, String? value);

  /// The account's [kHealthSyncKey] choice as stored on this phone.
  Future<bool> healthSyncOn();

  /// Sets [kHealthSyncKey] as a local change (it is pushed like any setting).
  Future<void> setHealthSync(bool on);

  /// Removes the account's data from this phone (sign-out, account
  /// deletion): records, synced settings, outbox and sync bookkeeping.
  /// Phone settings (language, health-notice version) stay.
  Future<void> clearAccountData();
}

/// The server side of sync. SupabaseSyncRemote implements it.
abstract class SyncRemote {
  /// Upserts [changes] parents first. The server keeps a row's newer copy
  /// when two phones disagree (keep_newer trigger).
  Future<void> push(ChangeSet changes);

  /// Rows of [table] changed on the server after [after], oldest first.
  Future<PullPage> pull(SyncTable table, SyncCursor? after, {int limit});

  /// Appends a consent record (agreed or withdrawn).
  Future<void> recordConsent(String kind, String version, bool agreed);

  /// Deletes body weights and injury settings from the server (consent
  /// withdrawn). Phone copies stay.
  Future<void> deleteHealthData();
}
