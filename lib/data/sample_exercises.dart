import '../domain/models.dart';

/// SAMPLE data for development only. Replaced by the licensed
/// exercise dataset (with GIFs) before launch.
const List<Exercise> kSampleExercises = [
  // Chest
  Exercise(id: 'push-up', name: 'Push-up', part: BodyPart.chest, equipment: Equipment.bodyweight, pattern: 'horizontal-press', compound: true, reps: '10-15'),
  Exercise(id: 'bb-bench', name: 'Barbell Bench Press', part: BodyPart.chest, equipment: Equipment.barbell, pattern: 'horizontal-press', minLevel: Level.intermediate, compound: true, sets: 4, reps: '6-10'),
  Exercise(id: 'db-bench', name: 'Dumbbell Bench Press', part: BodyPart.chest, equipment: Equipment.dumbbell, pattern: 'horizontal-press', compound: true),
  Exercise(id: 'incline-db', name: 'Incline Dumbbell Press', part: BodyPart.chest, equipment: Equipment.dumbbell, pattern: 'incline-press', compound: true),
  Exercise(id: 'db-fly', name: 'Dumbbell Fly', part: BodyPart.chest, equipment: Equipment.dumbbell, pattern: 'fly', reps: '10-15'),
  Exercise(id: 'cable-cross', name: 'Cable Crossover', part: BodyPart.chest, equipment: Equipment.cable, pattern: 'fly', reps: '12-15'),
  // Back
  Exercise(id: 'pull-up', name: 'Pull-up', part: BodyPart.back, equipment: Equipment.pullupBar, pattern: 'vertical-pull', minLevel: Level.intermediate, compound: true, reps: '5-10'),
  Exercise(id: 'lat-pulldown', name: 'Lat Pulldown', part: BodyPart.back, equipment: Equipment.machine, pattern: 'vertical-pull', compound: true),
  Exercise(id: 'bb-row', name: 'Barbell Row', part: BodyPart.back, equipment: Equipment.barbell, pattern: 'horizontal-row', minLevel: Level.intermediate, compound: true, heavyLowerBack: true),
  Exercise(id: 'db-row', name: 'One-arm Dumbbell Row', part: BodyPart.back, equipment: Equipment.dumbbell, pattern: 'horizontal-row', compound: true),
  Exercise(id: 'cable-row', name: 'Seated Cable Row', part: BodyPart.back, equipment: Equipment.cable, pattern: 'horizontal-row', compound: true),
  Exercise(id: 'deadlift', name: 'Deadlift', part: BodyPart.back, equipment: Equipment.barbell, pattern: 'hinge', minLevel: Level.advanced, compound: true, heavyLowerBack: true, sets: 4, reps: '3-6'),
  Exercise(id: 'superman', name: 'Superman Hold', part: BodyPart.back, equipment: Equipment.bodyweight, pattern: 'back-extension', reps: '20-30 sec'),
  // Shoulders
  Exercise(id: 'ohp', name: 'Overhead Press', part: BodyPart.shoulders, equipment: Equipment.barbell, pattern: 'vertical-press', minLevel: Level.intermediate, compound: true, reps: '6-10'),
  Exercise(id: 'db-shoulder-press', name: 'Dumbbell Shoulder Press', part: BodyPart.shoulders, equipment: Equipment.dumbbell, pattern: 'vertical-press', compound: true),
  Exercise(id: 'pike-push-up', name: 'Pike Push-up', part: BodyPart.shoulders, equipment: Equipment.bodyweight, pattern: 'vertical-press', minLevel: Level.intermediate, compound: true),
  Exercise(id: 'lateral-raise', name: 'Lateral Raise', part: BodyPart.shoulders, equipment: Equipment.dumbbell, pattern: 'lateral-raise', reps: '12-15'),
  Exercise(id: 'face-pull', name: 'Face Pull', part: BodyPart.shoulders, equipment: Equipment.cable, pattern: 'rear-delt', reps: '12-15'),
  // Arms
  Exercise(id: 'db-curl', name: 'Dumbbell Curl', part: BodyPart.arms, equipment: Equipment.dumbbell, pattern: 'curl'),
  Exercise(id: 'hammer-curl', name: 'Hammer Curl', part: BodyPart.arms, equipment: Equipment.dumbbell, pattern: 'hammer-curl'),
  Exercise(id: 'bench-dip', name: 'Bench Dip', part: BodyPart.arms, equipment: Equipment.bodyweight, pattern: 'dip', reps: '10-15'),
  Exercise(id: 'pushdown', name: 'Triceps Pushdown', part: BodyPart.arms, equipment: Equipment.cable, pattern: 'pushdown', reps: '10-15'),
  Exercise(id: 'diamond-push-up', name: 'Diamond Push-up', part: BodyPart.arms, equipment: Equipment.bodyweight, pattern: 'close-press', minLevel: Level.intermediate),
  // Legs
  Exercise(id: 'bw-squat', name: 'Bodyweight Squat', part: BodyPart.legs, equipment: Equipment.bodyweight, pattern: 'squat', compound: true, reps: '15-20'),
  Exercise(id: 'goblet-squat', name: 'Goblet Squat', part: BodyPart.legs, equipment: Equipment.dumbbell, pattern: 'squat', compound: true),
  Exercise(id: 'bb-squat', name: 'Barbell Back Squat', part: BodyPart.legs, equipment: Equipment.barbell, pattern: 'squat', minLevel: Level.intermediate, compound: true, heavyLowerBack: true, sets: 4, reps: '5-8'),
  Exercise(id: 'lunge', name: 'Walking Lunge', part: BodyPart.legs, equipment: Equipment.bodyweight, pattern: 'lunge', compound: true, reps: '10 each leg'),
  Exercise(id: 'rdl', name: 'Romanian Deadlift', part: BodyPart.legs, equipment: Equipment.dumbbell, pattern: 'hinge', minLevel: Level.intermediate, compound: true, heavyLowerBack: true),
  Exercise(id: 'leg-press', name: 'Leg Press', part: BodyPart.legs, equipment: Equipment.machine, pattern: 'leg-press', compound: true),
  Exercise(id: 'leg-curl', name: 'Lying Leg Curl', part: BodyPart.legs, equipment: Equipment.machine, pattern: 'leg-curl'),
  Exercise(id: 'calf-raise', name: 'Calf Raise', part: BodyPart.legs, equipment: Equipment.bodyweight, pattern: 'calf', reps: '15-20'),
  // Core
  Exercise(id: 'plank', name: 'Plank', part: BodyPart.core, equipment: Equipment.bodyweight, pattern: 'plank', reps: '30-60 sec'),
  Exercise(id: 'dead-bug', name: 'Dead Bug', part: BodyPart.core, equipment: Equipment.bodyweight, pattern: 'anti-extension', reps: '10 each side'),
  Exercise(id: 'crunch', name: 'Crunch', part: BodyPart.core, equipment: Equipment.bodyweight, pattern: 'crunch', reps: '15-20'),
  Exercise(id: 'russian-twist', name: 'Russian Twist', part: BodyPart.core, equipment: Equipment.bodyweight, pattern: 'rotation', reps: '20 total'),
  Exercise(id: 'hanging-leg-raise', name: 'Hanging Leg Raise', part: BodyPart.core, equipment: Equipment.pullupBar, pattern: 'leg-raise', minLevel: Level.intermediate, reps: '8-12'),
];
