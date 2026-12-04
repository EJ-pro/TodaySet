/// Plain saved records, independent of the database package.
/// Weights are kilograms.
class StoredSet {
  const StoredSet({required this.id, this.weightKg, this.reps, this.seconds});

  final String id;
  final double? weightKg;
  final int? reps;
  final int? seconds;
}

class StoredLog {
  const StoredLog({
    required this.id,
    required this.exerciseId,
    required this.sets,
  });

  final String id;
  final String exerciseId;
  final List<StoredSet> sets;
}

class StoredSession {
  const StoredSession({
    required this.id,
    required this.startedAt,
    required this.duration,
    required this.logs,
    this.source = 'drawn',
  });

  final String id;

  /// WorkoutSource name: drawn, daily or manual.
  final String source;
  final DateTime startedAt;
  final Duration duration;
  final List<StoredLog> logs;
}

/// One body-weight entry, in kilograms.
class StoredWeight {
  const StoredWeight({
    required this.id,
    required this.measuredAt,
    required this.weightKg,
  });

  final String id;
  final DateTime measuredAt;
  final double weightKg;
}

/// Everything loaded at startup.
class StoredData {
  const StoredData({
    this.settings = const {},
    this.hidden = const {},
    this.sessions = const [],
    this.weights = const [],
  });

  final Map<String, String> settings;
  final Set<String> hidden;

  /// Oldest first.
  final List<StoredSession> sessions;

  /// Oldest first.
  final List<StoredWeight> weights;
}

/// Where app data lives. The app talks only to this, so the storage
/// (local SQLite now, plus a server later) can change without touching screens.
abstract class AppRepository {
  Future<StoredData> load();

  /// Inserts or replaces the given keys.
  Future<void> saveSettings(Map<String, String> values);

  Future<void> setHidden(String exerciseId, bool hidden);

  /// Inserts or replaces a whole session with its exercises and sets.
  Future<void> saveSession(StoredSession session);

  /// Inserts or replaces a body-weight entry.
  Future<void> saveWeight(StoredWeight weight);

  /// Marks a body-weight entry deleted.
  Future<void> deleteWeight(String id);

  Future<void> close();
}

/// Keeps everything in memory. For tests.
class MemoryRepository implements AppRepository {
  final Map<String, String> settings = {};
  final Set<String> hidden = {};
  final Map<String, StoredSession> sessions = {};
  final Map<String, StoredWeight> weights = {};
  int writes = 0;

  @override
  Future<StoredData> load() async {
    final list = sessions.values.toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final weightList = weights.values.toList()
      ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
    return StoredData(
      settings: Map.of(settings),
      hidden: Set.of(hidden),
      sessions: list,
      weights: weightList,
    );
  }

  @override
  Future<void> saveSettings(Map<String, String> values) async {
    writes++;
    settings.addAll(values);
  }

  @override
  Future<void> setHidden(String exerciseId, bool value) async {
    writes++;
    value ? hidden.add(exerciseId) : hidden.remove(exerciseId);
  }

  @override
  Future<void> saveSession(StoredSession session) async {
    writes++;
    sessions[session.id] = session;
  }

  @override
  Future<void> saveWeight(StoredWeight weight) async {
    writes++;
    weights[weight.id] = weight;
  }

  @override
  Future<void> deleteWeight(String id) async {
    writes++;
    weights.remove(id);
  }

  @override
  Future<void> close() async {}
}
