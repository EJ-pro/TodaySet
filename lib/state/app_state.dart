import 'dart:math';

import 'package:flutter/widgets.dart';

import '../data/repository.dart';
import '../domain/draw_engine.dart';
import '../domain/ids.dart';
import '../domain/injury.dart';
import '../domain/models.dart';
import '../l10n/strings.dart';

/// One body-weight entry (kilograms).
class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.measuredAt,
    required this.kg,
  });

  final String id;
  final DateTime measuredAt;
  final double kg;
}

/// Result of finishing a workout, shown on the Done screen.
class SessionResult {
  SessionResult({
    required this.session,
    required this.newCards,
    required this.newBests,
  });

  final WorkoutSession session;
  final List<Exercise> newCards;

  /// Exercises whose best set improved, with the new best set.
  final Map<Exercise, SetLog> newBests;
}

/// App state.
///
/// Starts from [stored] (loaded from the database before the first frame)
/// and writes every change to [repository] right away, in order.
/// Without a repository it lives in memory (widget tests).
///
/// Weights in [SetLog] are always kilograms. Screens convert with
/// [toDisplayWeight] / [toKg] for lb users.
class AppState extends ChangeNotifier {
  AppState({required this.engine, this.repository, StoredData? stored}) {
    if (stored != null) _restore(stored);
  }

  final DrawEngine engine;
  final AppRepository? repository;

  /// Free respins per day (plan: 3 free, +1 per rewarded ad).
  static const int freeRespins = 3;
  static const int restSeconds = 90;

  static const double kgPerLb = 0.45359237;

  /// Raise this when the health notice text changes in substance:
  /// everyone sees it again and has to accept it again.
  static const int healthNoticeVersion = 1;

  bool _onboarded = false;
  int _healthNoticeAccepted = 0;
  AppLanguageChoice _language = AppLanguageChoice.system;
  DrawSettings _settings = const DrawSettings();
  WeightUnit _unit = WeightUnit.kg;
  final Set<String> _excluded = {};
  final List<WorkoutSession> _sessions = [];
  final Set<String> _collected = {};
  final Map<BodyPart, DateTime> _lastTrained = {};
  int _respinsUsed = 0;
  int _bonusRespins = 0;
  bool _plus = false;

  // Profile (all optional) and injuries.
  double? _heightCm;
  int? _birthYear;
  Sex? _sex;
  final Set<InjuryArea> _injuries = {};
  String _injuryNote = '';
  final List<WeightEntry> _weights = [];
  Set<String>? _blockedCache;
  DateTime _usageDay = _today();

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _rollDay() {
    final today = _today();
    if (today != _usageDay) {
      _usageDay = today;
      _respinsUsed = 0;
      _bonusRespins = 0;
    }
  }

  // ---- read ----
  bool get onboarded => _onboarded;

  /// True until the current health notice has been accepted.
  bool get needsHealthNotice => _healthNoticeAccepted < healthNoticeVersion;
  AppLanguageChoice get language => _language;

  /// App locale: the user's choice, or the device language (Korean or English).
  Locale resolveLocale(Locale device) => switch (_language) {
    AppLanguageChoice.system =>
      device.languageCode == 'ko' ? const Locale('ko') : const Locale('en'),
    AppLanguageChoice.en => const Locale('en'),
    AppLanguageChoice.ko => const Locale('ko'),
  };
  DrawSettings get settings => _settings;
  WeightUnit get unit => _unit;
  String get unitLabel => _unit == WeightUnit.kg ? 'kg' : 'lb';
  Set<String> get excluded => Set.unmodifiable(_excluded);
  Map<BodyPart, DateTime> get lastTrained => Map.unmodifiable(_lastTrained);
  Set<String> get collected => Set.unmodifiable(_collected);

  double? get heightCm => _heightCm;
  int? get birthYear => _birthYear;
  Sex? get sex => _sex;
  Set<InjuryArea> get injuries => Set.unmodifiable(_injuries);
  String get injuryNote => _injuryNote;

  /// Picked areas plus areas found in the free-text note.
  Set<InjuryArea> get activeInjuries => {
    ..._injuries,
    ...areasInText(_injuryNote),
  };

  /// Body-weight log, oldest first.
  List<WeightEntry> get weights => List.unmodifiable(_weights);

  /// Latest logged weight in kilograms.
  double? get currentWeightKg => _weights.isEmpty ? null : _weights.last.kg;

  /// Exercise ids that load an injured area.
  Set<String> get injuryBlocked {
    return _blockedCache ??= () {
      final injured = activeInjuries;
      if (injured.isEmpty) return <String>{};
      return {
        for (final e in engine.exercises)
          if (injuryConflicts(e, injured).isNotEmpty) e.id,
      };
    }();
  }

  /// What draws, swaps and tips leave out: hidden exercises plus
  /// exercises that clash with an injury.
  Set<String> get drawExcluded => {..._excluded, ...injuryBlocked};

  /// Injured areas this exercise loads (empty when it's fine).
  Set<InjuryArea> injuryConflictsFor(Exercise e) =>
      injuryConflicts(e, activeInjuries);

  /// Kilograms → the user's unit, for showing.
  double toDisplayWeight(double kg) =>
      _unit == WeightUnit.kg ? kg : kg / kgPerLb;

  /// The user's unit → kilograms, for saving.
  double toKg(double value) => _unit == WeightUnit.kg ? value : value * kgPerLb;

  /// Newest first.
  List<WorkoutSession> get sessions => List.unmodifiable(_sessions.reversed);

  /// TodaySet Plus is on (set from the store/server, not saved here).
  bool get plus => _plus;

  void setPlus(bool value) {
    if (_plus == value) return;
    _plus = value;
    notifyListeners();
  }

  /// Respins left today. Plus has no limit.
  int get respinsLeft {
    if (_plus) return 1 << 20;
    _rollDay();
    return freeRespins + _bonusRespins - _respinsUsed;
  }

  /// Days in a row with a workout, counting today or ending yesterday.
  int get streak {
    if (_sessions.isEmpty) return 0;
    final days = _sessions
        .map(
          (s) => DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day),
        )
        .toSet();
    var day = _today();
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(day)) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// Parts trained within the recovery window, for the resting notice.
  List<BodyPart> get recoveringParts {
    final now = DateTime.now();
    return _lastTrained.entries
        .where((e) => now.difference(e.value) < DrawEngine.recoveryWindow)
        .map((e) => e.key)
        .toList();
  }

  /// Sets from the most recent session that had [exercise].
  List<SetLog>? lastSets(Exercise exercise) {
    for (final s in _sessions.reversed) {
      for (final l in s.logs) {
        if (l.exercise.id == exercise.id) return l.doneSets;
      }
    }
    return null;
  }

  /// Exercises from recent sessions, newest first, no repeats.
  List<Exercise> recentExercises({int limit = 12}) {
    final seen = <String>{};
    final out = <Exercise>[];
    for (final s in _sessions.reversed) {
      for (final l in s.logs) {
        if (seen.add(l.exercise.id)) out.add(l.exercise);
        if (out.length >= limit) return out;
      }
    }
    return out;
  }

  DateTime? lastDate(Exercise exercise) {
    for (final s in _sessions.reversed) {
      if (s.logs.any((l) => l.exercise.id == exercise.id)) return s.startedAt;
    }
    return null;
  }

  SetLog? bestSet(Exercise exercise) {
    SetLog? best;
    for (final s in _sessions) {
      for (final l in s.logs) {
        if (l.exercise.id != exercise.id) continue;
        for (final set in l.doneSets) {
          if (best == null || _score(exercise, set) > _score(exercise, best)) {
            best = set;
          }
        }
      }
    }
    return best;
  }

  static double _score(Exercise e, SetLog s) => switch (e.logType) {
    LogType.weightReps => s.volume,
    LogType.reps => (s.reps ?? 0).toDouble(),
    LogType.time => (s.seconds ?? 0).toDouble(),
  };

  // ---- draw ----
  List<Exercise> draw(Random random, {List<Exercise> locked = const []}) {
    return engine.draw(
      _settings,
      random: random,
      locked: locked,
      lastTrained: _lastTrained,
      excluded: drawExcluded,
    );
  }

  /// Today's common draw: all random, 4 exercises, seeded by the date.
  List<Exercise> dailyDraw() {
    final seed = DrawEngine.dailySeed(DateTime.now());
    return engine.draw(
      _settings.copyWith(parts: {}, count: 4),
      random: Random(seed),
      excluded: drawExcluded,
    );
  }

  int get availableCount =>
      engine.eligible(_settings, excluded: drawExcluded).length;

  // ---- write ----
  void acceptHealthNotice() {
    _healthNoticeAccepted = healthNoticeVersion;
    _changedSettings();
  }

  void completeOnboarding({
    EquipmentAccess? access,
    Level? level,
    WeightUnit? unit,
    double? weightKg,
    double? heightCm,
    int? birthYear,
    Sex? sex,
    Set<InjuryArea>? injuries,
    String? injuryNote,
  }) {
    _settings = _settings.copyWith(access: access, level: level);
    if (unit != null) _unit = unit;
    if (heightCm != null) _heightCm = heightCm;
    if (birthYear != null) _birthYear = birthYear;
    if (sex != null) _sex = sex;
    if (injuries != null) {
      _injuries
        ..clear()
        ..addAll(injuries);
    }
    if (injuryNote != null) _injuryNote = injuryNote.trim();
    _blockedCache = null;
    _onboarded = true;
    if (weightKg != null) logWeight(weightKg);
    _changedSettings();
  }

  /// Height, birth year and sex. Pass null to clear a field.
  void setProfile({double? heightCm, int? birthYear, Sex? sex}) {
    _heightCm = heightCm;
    _birthYear = birthYear;
    _sex = sex;
    _changedSettings();
  }

  void setInjuries(Set<InjuryArea> areas, String note) {
    _injuries
      ..clear()
      ..addAll(areas);
    _injuryNote = note.trim();
    _blockedCache = null;
    _changedSettings();
  }

  /// Logs a body weight (kilograms). One entry per day: logging again on the
  /// same day replaces that day's entry.
  void logWeight(double kg, {DateTime? at}) {
    final when = at ?? DateTime.now();
    final day = DateTime(when.year, when.month, when.day);
    final i = _weights.indexWhere(
      (w) => DateTime(w.measuredAt.year, w.measuredAt.month, w.measuredAt.day) == day,
    );
    final entry = WeightEntry(
      id: i >= 0 ? _weights[i].id : newId(),
      measuredAt: when,
      kg: kg,
    );
    if (i >= 0) {
      _weights[i] = entry;
    } else {
      _weights.add(entry);
      _weights.sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
    }
    notifyListeners();
    _write(
      (r) => r.saveWeight(
        StoredWeight(id: entry.id, measuredAt: entry.measuredAt, weightKg: kg),
      ),
    );
  }

  void deleteWeight(String id) {
    final before = _weights.length;
    _weights.removeWhere((w) => w.id == id);
    if (_weights.length == before) return;
    notifyListeners();
    _write((r) => r.deleteWeight(id));
  }

  void updateSettings(DrawSettings settings) {
    _settings = settings;
    _changedSettings();
  }

  void setLanguage(AppLanguageChoice choice) {
    _language = choice;
    _changedSettings();
  }

  /// Only changes how weights are shown and typed; saved kilograms stay as they are.
  void setUnit(WeightUnit unit) {
    _unit = unit;
    _changedSettings();
  }

  /// Returns false when no respins are left today.
  bool useRespin() {
    if (_plus) return true;
    _rollDay();
    if (respinsLeft <= 0) return false;
    _respinsUsed++;
    _changedSettings();
    return true;
  }

  /// Placeholder for the rewarded ad: grants one respin.
  void grantBonusRespin() {
    _rollDay();
    _bonusRespins++;
    _changedSettings();
  }

  void setExcluded(Exercise exercise, bool hidden) {
    final changed = hidden
        ? _excluded.add(exercise.id)
        : _excluded.remove(exercise.id);
    if (!changed) return;
    notifyListeners();
    _write((r) => r.setHidden(exercise.id, hidden));
  }

  SessionResult completeSession({
    required DateTime startedAt,
    required Duration duration,
    required List<ExerciseLog> logs,
    WorkoutSource source = WorkoutSource.drawn,
  }) {
    final kept = [
      for (final l in logs)
        if (l.doneSets.isNotEmpty)
          ExerciseLog(l.exercise, l.doneSets, id: l.id),
    ];

    final newBests = <Exercise, SetLog>{};
    for (final l in kept) {
      final before = bestSet(l.exercise);
      SetLog? top;
      for (final s in l.doneSets) {
        if (top == null || _score(l.exercise, s) > _score(l.exercise, top)) {
          top = s;
        }
      }
      if (top != null &&
          before != null &&
          _score(l.exercise, top) > _score(l.exercise, before)) {
        newBests[l.exercise] = top;
      }
    }

    final session = WorkoutSession(
      id: newId(),
      startedAt: startedAt,
      duration: duration,
      logs: kept,
      source: source,
    );

    final newCards = <Exercise>[];
    if (kept.isNotEmpty) {
      // Keep oldest-first order: a logged past day goes in its place.
      var at = _sessions.length;
      while (at > 0 && _sessions[at - 1].startedAt.isAfter(startedAt)) {
        at--;
      }
      _sessions.insert(at, session);
      // Recovery counts from when it ended; a past day only moves it forward.
      final ended = startedAt.add(duration);
      for (final l in kept) {
        final prev = _lastTrained[l.exercise.part];
        if (prev == null || ended.isAfter(prev)) {
          _lastTrained[l.exercise.part] = ended;
        }
        if (_collected.add(l.exercise.id)) newCards.add(l.exercise);
      }
      notifyListeners();
      _write((r) => r.saveSession(_toStored(session)));
    }
    return SessionResult(
      session: session,
      newCards: newCards,
      newBests: newBests,
    );
  }

  // ---- saving ----
  Future<void> _pending = Future.value();

  /// Called after each write is queued (sync schedules a push from it).
  VoidCallback? onWrite;

  /// Runs writes one after another, so a later write never lands before an
  /// earlier one. A failed write is logged and does not stop the next.
  void _write(Future<void> Function(AppRepository repo) op) {
    final repo = repository;
    if (repo == null) return;
    _pending = _pending.then((_) => op(repo)).catchError((
      Object error,
      StackTrace stack,
    ) {
      debugPrint('TodaySet: save failed: $error\n$stack');
    });
    onWrite?.call();
  }

  /// Replaces everything with freshly loaded data: after a sync brought
  /// changes from another phone, or after the account's data was removed.
  void replaceAll(StoredData data) {
    _restore(data);
    notifyListeners();
  }

  /// Completes when every write so far has finished.
  Future<void> flush() => _pending;

  void _changedSettings() {
    notifyListeners();
    final values = settingsMap();
    _write((r) => r.saveSettings(values));
  }

  static const _kOnboarded = 'onboarded';
  static const _kHealthNotice = 'healthNoticeVersion';
  static const _kLanguage = 'language';
  static const _kUnit = 'unit';
  static const _kAccess = 'access';
  static const _kLevel = 'level';
  static const _kParts = 'parts';
  static const _kCount = 'count';
  static const _kUsageDay = 'usageDay';
  static const _kRespinsUsed = 'respinsUsed';
  static const _kBonusRespins = 'bonusRespins';
  static const _kHeight = 'heightCm';
  static const _kBirthYear = 'birthYear';
  static const _kSex = 'sex';
  static const _kInjuries = 'injuries';
  static const _kInjuryNote = 'injuryNote';

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Settings as saved key/value text.
  @visibleForTesting
  Map<String, String> settingsMap() => {
    _kOnboarded: '$_onboarded',
    _kHealthNotice: '$_healthNoticeAccepted',
    _kLanguage: _language.name,
    _kUnit: _unit.name,
    _kAccess: _settings.access.name,
    _kLevel: _settings.level.name,
    _kParts: [for (final p in _settings.parts) p.name].join(','),
    _kCount: '${_settings.count}',
    _kUsageDay: _day(_usageDay),
    _kRespinsUsed: '$_respinsUsed',
    _kBonusRespins: '$_bonusRespins',
    _kHeight: _heightCm?.toString() ?? '',
    _kBirthYear: _birthYear?.toString() ?? '',
    _kSex: _sex?.name ?? '',
    _kInjuries: [for (final a in _injuries) a.name].join(','),
    _kInjuryNote: _injuryNote,
  };

  static StoredSession _toStored(WorkoutSession s) => StoredSession(
    id: s.id,
    startedAt: s.startedAt,
    duration: s.duration,
    source: s.source.name,
    logs: [
      for (final l in s.logs)
        StoredLog(
          id: l.id,
          exerciseId: l.exercise.id,
          sets: [
            for (final set in l.doneSets)
              StoredSet(
                id: set.id,
                weightKg: set.weight,
                reps: set.reps,
                seconds: set.seconds,
              ),
          ],
        ),
    ],
  );

  /// Reads saved data. Unknown values fall back to defaults; exercises no
  /// longer in the catalog are skipped (their rows stay in the database).
  void _restore(StoredData data) {
    final m = data.settings;
    T pick<T extends Enum>(List<T> values, String? name, T fallback) =>
        name == null ? fallback : (values.asNameMap()[name] ?? fallback);
    int number(String? v, int fallback) => int.tryParse(v ?? '') ?? fallback;

    _onboarded = m[_kOnboarded] == 'true';
    _healthNoticeAccepted = number(m[_kHealthNotice], 0);
    _language = pick(
      AppLanguageChoice.values,
      m[_kLanguage],
      AppLanguageChoice.system,
    );
    _unit = pick(WeightUnit.values, m[_kUnit], WeightUnit.kg);

    final parts = <BodyPart>{};
    for (final name in (m[_kParts] ?? '').split(',')) {
      final part = BodyPart.values.asNameMap()[name];
      if (part != null) parts.add(part);
    }
    _settings = DrawSettings(
      parts: parts,
      count: number(
        m[_kCount],
        4,
      ).clamp(DrawSettings.minCount, DrawSettings.maxCount).toInt(),
      access: pick(EquipmentAccess.values, m[_kAccess], EquipmentAccess.gym),
      level: pick(Level.values, m[_kLevel], Level.beginner),
    );

    final usage = DateTime.tryParse(m[_kUsageDay] ?? '');
    _usageDay = usage == null
        ? _today()
        : DateTime(usage.year, usage.month, usage.day);
    _respinsUsed = number(m[_kRespinsUsed], 0);
    _bonusRespins = number(m[_kBonusRespins], 0);
    _rollDay();

    _heightCm = double.tryParse(m[_kHeight] ?? '');
    _birthYear = int.tryParse(m[_kBirthYear] ?? '');
    _sex = Sex.values.asNameMap()[m[_kSex] ?? ''];
    _injuries.clear();
    for (final name in (m[_kInjuries] ?? '').split(',')) {
      final area = InjuryArea.values.asNameMap()[name];
      if (area != null) _injuries.add(area);
    }
    _injuryNote = m[_kInjuryNote] ?? '';
    _blockedCache = null;
    _weights
      ..clear()
      ..addAll([
        for (final w in data.weights)
          WeightEntry(id: w.id, measuredAt: w.measuredAt, kg: w.weightKg),
      ])
      ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));

    _excluded
      ..clear()
      ..addAll(data.hidden);

    _sessions.clear();
    for (final s in data.sessions) {
      final logs = <ExerciseLog>[];
      for (final l in s.logs) {
        final exercise = engine.byId(l.exerciseId);
        if (exercise == null || l.sets.isEmpty) continue;
        logs.add(
          ExerciseLog(exercise, [
            for (final set in l.sets)
              SetLog(
                id: set.id,
                weight: set.weightKg,
                reps: set.reps,
                seconds: set.seconds,
                done: true,
              ),
          ], id: l.id),
        );
      }
      if (logs.isEmpty) continue;
      _sessions.add(
        WorkoutSession(
          id: s.id,
          startedAt: s.startedAt,
          duration: s.duration,
          logs: logs,
          source:
              WorkoutSource.values.asNameMap()[s.source] ?? WorkoutSource.drawn,
        ),
      );
    }
    _sessions.sort((a, b) => a.startedAt.compareTo(b.startedAt));

    // Cards and recovery come from the history, so they can never disagree with it.
    _collected.clear();
    _lastTrained.clear();
    for (final s in _sessions) {
      final ended = s.startedAt.add(s.duration);
      for (final l in s.logs) {
        _collected.add(l.exercise.id);
        final prev = _lastTrained[l.exercise.part];
        if (prev == null || ended.isAfter(prev)) {
          _lastTrained[l.exercise.part] = ended;
        }
      }
    }
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  AppState get state => notifier!;

  /// Rebuilds the caller on change. Use inside build().
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;

  /// No subscription. Use in callbacks and initState.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.state;
}
