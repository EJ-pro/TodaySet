enum BodyPart { chest, back, shoulders, arms, legs, core }

extension BodyPartInfo on BodyPart {
  String get label => switch (this) {
        BodyPart.chest => 'Chest',
        BodyPart.back => 'Back',
        BodyPart.shoulders => 'Shoulders',
        BodyPart.arms => 'Arms',
        BodyPart.legs => 'Legs',
        BodyPart.core => 'Core',
      };
}

enum Equipment { bodyweight, dumbbell, barbell, machine, cable, pullupBar }

/// What the user has access to. Chosen once, changeable in settings.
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
  });

  final String id;
  final String name;
  final BodyPart part;
  final Equipment equipment;

  /// Movement pattern. Two exercises with the same pattern never
  /// appear in one draw (e.g. dumbbell and barbell bench press).
  final String pattern;

  /// Lowest level that gets this exercise.
  final Level minLevel;

  /// Multi-joint lift. Compounds are ordered first in a workout.
  final bool compound;

  /// Loads the lower back heavily. At most one per draw.
  final bool heavyLowerBack;

  final int sets;
  final String reps;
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
