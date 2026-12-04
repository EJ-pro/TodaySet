import 'ids.dart';

/// The six drawable parts, plus stretching and cardio clips that are
/// shown in the collection but never drawn.
enum BodyPart { chest, back, shoulders, arms, legs, core, stretching, cardio }

extension BodyPartInfo on BodyPart {
  String get label => switch (this) {
    BodyPart.chest => 'Chest',
    BodyPart.back => 'Back',
    BodyPart.shoulders => 'Shoulders',
    BodyPart.arms => 'Arms',
    BodyPart.legs => 'Legs',
    BodyPart.core => 'Core',
    BodyPart.stretching => 'Stretching',
    BodyPart.cardio => 'Cardio',
  };

  /// Short label for small cards.
  String get short => switch (this) {
    BodyPart.chest => 'CHEST',
    BodyPart.back => 'BACK',
    BodyPart.shoulders => 'SHLD',
    BodyPart.arms => 'ARMS',
    BodyPart.legs => 'LEGS',
    BodyPart.core => 'CORE',
    BodyPart.stretching => 'STRETCH',
    BodyPart.cardio => 'CARDIO',
  };
}

enum Equipment {
  bodyweight,
  dumbbell,
  barbell,
  machine,
  cable,
  pullupBar,
  kettlebell,
  band,
  other,
}

extension EquipmentInfo on Equipment {
  String get label => switch (this) {
    Equipment.bodyweight => 'Bodyweight',
    Equipment.dumbbell => 'Dumbbell',
    Equipment.barbell => 'Barbell',
    Equipment.machine => 'Machine',
    Equipment.cable => 'Cable',
    Equipment.pullupBar => 'Pull-up bar',
    Equipment.kettlebell => 'Kettlebell',
    Equipment.band => 'Band',
    Equipment.other => 'Other',
  };
}

/// What the user has access to. Chosen in first-run setup.
enum EquipmentAccess { gym, dumbbells, bodyweight }

extension EquipmentAccessInfo on EquipmentAccess {
  String get label => switch (this) {
    EquipmentAccess.gym => 'Gym',
    EquipmentAccess.dumbbells => 'Dumbbells',
    EquipmentAccess.bodyweight => 'Bodyweight',
  };

  Set<Equipment> get allowed => switch (this) {
    EquipmentAccess.gym => Equipment.values.toSet(),
    EquipmentAccess.dumbbells => {Equipment.bodyweight, Equipment.dumbbell},
    EquipmentAccess.bodyweight => {Equipment.bodyweight},
  };
}

enum Level { beginner, intermediate, advanced }

extension LevelInfo on Level {
  String get label => switch (this) {
    Level.beginner => 'Beginner',
    Level.intermediate => 'Intermediate',
    Level.advanced => 'Advanced',
  };
}

enum WeightUnit { kg, lb }

/// How a set is recorded (catalog field "기록 방식").
enum LogType { weightReps, reps, time }

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.part,
    required this.equipment,
    required this.pattern,
    this.minLevel = Level.beginner,
    this.compound = false,
    this.heavyLowerBack = false,
    this.sets = 3,
    this.reps = '8-12',
    this.logType = LogType.weightReps,
    this.nameKo = '',
    this.images = const [],
    this.video,
    this.steps = const [],
    this.stepsKo = const [],
    this.tips = const [],
    this.tipsKo = const [],
    this.number = 0,
    this.drawable = true,
  });

  /// Catalog ID, e.g. `push-up` (RepDB ids; samples in tests use `push_up`).
  final String id;
  final String name;
  final BodyPart part;
  final Equipment equipment;

  /// Movement pattern. Two exercises with the same pattern never
  /// appear in one draw (e.g. dumbbell and barbell bench press).
  final String pattern;
  final Level minLevel;
  final bool compound;
  final bool heavyLowerBack;
  final int sets;
  final String reps;
  final LogType logType;

  /// Korean display name from the catalog.
  final String nameKo;

  /// Illustration asset paths: start and end of the movement, or a single
  /// image for holds and stretches. Empty when there is none.
  final List<String> images;

  /// Still image for lists and cards.
  String? get thumb => images.isEmpty ? null : images.first;

  /// Looping video asset (Gym visual), when there is one. Its stills are
  /// then in [images] (transparent, shown on a dark background).
  final String? video;

  /// How-to steps and form tips (English from the catalog; Korean when added).
  final List<String> steps;
  final List<String> stepsKo;
  final List<String> tips;
  final List<String> tipsKo;

  /// Card number in the collection.
  final int number;

  /// False for exercises kept out of draws (stretching, cardio, Olympic
  /// lifts, skill holds, yoga poses). They can still be logged by hand.
  final bool drawable;
}

class DrawSettings {
  const DrawSettings({
    this.parts = const {},
    this.count = 4,
    this.access = EquipmentAccess.gym,
    this.level = Level.beginner,
  });

  static const int minCount = 3;
  static const int maxCount = 8;

  /// Empty means "all random".
  final Set<BodyPart> parts;
  final int count;
  final EquipmentAccess access;
  final Level level;

  bool get allRandom => parts.isEmpty;

  DrawSettings copyWith({
    Set<BodyPart>? parts,
    int? count,
    EquipmentAccess? access,
    Level? level,
  }) {
    return DrawSettings(
      parts: parts ?? this.parts,
      count: count ?? this.count,
      access: access ?? this.access,
      level: level ?? this.level,
    );
  }
}

class SetLog {
  SetLog({String? id, this.weight, this.reps, this.seconds, this.done = false})
    : id = id ?? newId();

  /// Stable id, kept when saved and synced.
  final String id;

  /// Always kilograms. Screens convert for lb users.
  double? weight;
  int? reps;
  int? seconds;
  bool done;

  /// Weight × reps for weighted sets, used for "best" and volume.
  double get volume => (weight ?? 0) * (reps ?? 0);
}

class ExerciseLog {
  ExerciseLog(this.exercise, this.sets, {String? id}) : id = id ?? newId();

  /// Stable id, kept when saved and synced.
  final String id;

  final Exercise exercise;
  final List<SetLog> sets;

  List<SetLog> get doneSets => sets.where((s) => s.done).toList();
}

/// How a workout started. Saved with the session.
enum WorkoutSource { drawn, daily, manual }

class WorkoutSession {
  WorkoutSession({
    required this.id,
    required this.startedAt,
    required this.duration,
    required this.logs,
    this.source = WorkoutSource.drawn,
  });

  final WorkoutSource source;

  /// UUID, also the database key.
  final String id;
  final DateTime startedAt;
  final Duration duration;

  /// Only exercises with at least one finished set.
  final List<ExerciseLog> logs;

  int get totalSets => logs.fold(0, (sum, l) => sum + l.doneSets.length);

  double get volume => logs.fold(
    0,
    (sum, l) => sum + l.doneSets.fold<double>(0, (s, set) => s + set.volume),
  );

  Set<BodyPart> get parts => logs.map((l) => l.exercise.part).toSet();

  String get title => workoutTitle(logs.map((l) => l.exercise).toList());
}

/// "Chest + Legs day", or "Full body day" for 3+ parts.
String workoutTitle(List<Exercise> exercises) {
  final parts = <BodyPart>[];
  for (final e in exercises) {
    if (!parts.contains(e.part)) parts.add(e.part);
  }
  if (parts.isEmpty) return "Today's set";
  if (parts.length > 2) return 'Full body day';
  return '${parts.map((p) => p.label).join(' + ')} day';
}
