import 'models.dart';

/// Body areas a user can mark as injured. Exercises that load an injured
/// area are kept out of draws, swaps and tips.
enum InjuryArea { neck, shoulder, elbow, wrist, lowerBack, hip, knee, ankle }

/// Personal details, all optional. Weight lives in its own log.
enum Sex { male, female, other }

/// Which areas each movement pattern loads. Patterns come from the catalog
/// generator (tools/build_repdb_catalog.py). Conservative on purpose: when
/// a movement clearly stresses a joint, it is listed.
const Map<String, Set<InjuryArea>> patternRisks = {
  'squat': {InjuryArea.knee, InjuryArea.hip},
  'lunge': {InjuryArea.knee, InjuryArea.hip, InjuryArea.ankle},
  'leg-press': {InjuryArea.knee, InjuryArea.hip},
  'leg-extension': {InjuryArea.knee},
  'leg-curl': {InjuryArea.knee},
  'calf': {InjuryArea.ankle},
  'hinge': {InjuryArea.lowerBack, InjuryArea.hip},
  'back-extension': {InjuryArea.lowerBack},
  'hip-thrust': {InjuryArea.hip},
  'glute-kickback': {InjuryArea.hip},
  'hip-abduction': {InjuryArea.hip},
  'hip-adduction': {InjuryArea.hip},
  'horizontal-press': {InjuryArea.shoulder, InjuryArea.wrist},
  'incline-press': {InjuryArea.shoulder, InjuryArea.wrist},
  'decline-press': {InjuryArea.shoulder, InjuryArea.wrist},
  'close-grip-press': {InjuryArea.shoulder, InjuryArea.elbow, InjuryArea.wrist},
  'dip': {InjuryArea.shoulder, InjuryArea.elbow, InjuryArea.wrist},
  'fly': {InjuryArea.shoulder},
  'vertical-press': {InjuryArea.shoulder, InjuryArea.elbow},
  'lateral-raise': {InjuryArea.shoulder},
  'front-raise': {InjuryArea.shoulder},
  'upright-row': {InjuryArea.shoulder, InjuryArea.wrist},
  'rear-delt': {InjuryArea.shoulder},
  'rotator-cuff': {InjuryArea.shoulder},
  'shoulder-mobility': {InjuryArea.shoulder},
  'shrug': {InjuryArea.neck},
  'vertical-pull': {InjuryArea.shoulder, InjuryArea.elbow},
  'horizontal-row': {InjuryArea.elbow},
  'pullover': {InjuryArea.shoulder},
  'curl': {InjuryArea.elbow, InjuryArea.wrist},
  'hammer-curl': {InjuryArea.elbow, InjuryArea.wrist},
  'triceps-ext': {InjuryArea.elbow},
  'forearm': {InjuryArea.wrist, InjuryArea.elbow},
  'carry': {InjuryArea.wrist, InjuryArea.lowerBack},
  'plank': {InjuryArea.shoulder, InjuryArea.wrist, InjuryArea.lowerBack},
  'anti-extension': {InjuryArea.lowerBack, InjuryArea.shoulder},
  'crunch': {InjuryArea.neck, InjuryArea.lowerBack},
  'leg-raise': {InjuryArea.lowerBack, InjuryArea.hip},
  'side-bend': {InjuryArea.lowerBack},
  'rotation': {InjuryArea.lowerBack},
};

/// Extra rules from the exercise id, for things the pattern can't tell.
const Map<String, Set<InjuryArea>> _idRisks = {
  'push-up': {InjuryArea.wrist, InjuryArea.shoulder},
  'jump': {InjuryArea.knee, InjuryArea.ankle},
  'plyo': {InjuryArea.knee, InjuryArea.ankle},
  'burpee': {InjuryArea.knee, InjuryArea.ankle, InjuryArea.wrist},
  'skater': {InjuryArea.knee, InjuryArea.ankle},
  'pistol': {InjuryArea.knee},
  'sissy': {InjuryArea.knee},
  'shrimp': {InjuryArea.knee},
  'nordic': {InjuryArea.knee},
  'overhead': {InjuryArea.shoulder},
  'behind-the-neck': {InjuryArea.shoulder, InjuryArea.neck},
  'handstand': {InjuryArea.shoulder, InjuryArea.wrist, InjuryArea.neck},
  'swing': {InjuryArea.lowerBack},
  'good-morning': {InjuryArea.lowerBack},
  'deadlift': {InjuryArea.lowerBack},
  'muscle-up': {InjuryArea.shoulder, InjuryArea.elbow},
  'farmers': {InjuryArea.wrist},
};

/// Areas this exercise puts load on.
Set<InjuryArea> injuryRisks(Exercise e) {
  final out = <InjuryArea>{...?patternRisks[e.pattern]};
  if (e.heavyLowerBack) out.add(InjuryArea.lowerBack);
  for (final rule in _idRisks.entries) {
    if (e.id.contains(rule.key)) out.addAll(rule.value);
  }
  return out;
}

/// Words in a free-text injury note that point to an area (Korean, English).
const Map<InjuryArea, List<String>> _keywords = {
  InjuryArea.neck: ['목', 'neck', '경추'],
  InjuryArea.shoulder: ['어깨', 'shoulder', '회전근', 'rotator'],
  InjuryArea.elbow: ['팔꿈치', 'elbow', '엘보'],
  InjuryArea.wrist: ['손목', 'wrist'],
  InjuryArea.lowerBack: ['허리', '요추', '디스크', 'lower back', 'back pain', 'lumbar', 'disc'],
  InjuryArea.hip: ['골반', '고관절', '엉덩이', 'hip', 'pelvis'],
  InjuryArea.knee: ['무릎', 'knee', '십자인대', 'acl', '연골', 'meniscus'],
  InjuryArea.ankle: ['발목', 'ankle', '아킬레스', 'achilles'],
};

/// Areas mentioned in a free-text note, e.g. "왼쪽 무릎 연골" → knee.
/// '목' alone is matched only as a separate word, so 발목/손목 don't count as neck.
Set<InjuryArea> areasInText(String text) {
  final t = text.toLowerCase();
  final out = <InjuryArea>{};
  for (final e in _keywords.entries) {
    for (final word in e.value) {
      if (word == '목') {
        final cleaned = t.replaceAll('발목', '').replaceAll('손목', '');
        if (cleaned.contains('목')) out.add(e.key);
      } else if (t.contains(word)) {
        out.add(e.key);
      }
    }
  }
  return out;
}

/// Areas of [e] that clash with the user's injuries.
Set<InjuryArea> injuryConflicts(Exercise e, Set<InjuryArea> injured) =>
    injured.isEmpty ? const {} : injuryRisks(e).intersection(injured);
