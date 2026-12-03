"""Build the app's exercise catalog from the catalog draft.

Inputs
  docs/todayset-exercise-catalog-full-draft.json   909 exercises with video
  docs/helbotin-video-inventory.json               source folder per video (가슴/등/...)
  lib/data/sample_exercises.dart                   36 hand-tagged exercises (win over guesses)

Outputs
  lib/data/catalog.g.dart                          const list used by the app
  docs/todayset-exercise-catalog-auto.json         the same guesses, for review

Guesses come from the source folder (body part) and keywords in the English
name (equipment, movement pattern, level, tracking). Only exercises with a
known body part and a recognised pattern are drawable; the rest show in the
collection but stay out of draws until someone classifies them.

Run from the repo root:  python tools/build_app_catalog.py
"""

import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, 'docs', 'todayset-exercise-catalog-full-draft.json')
INVENTORY = os.path.join(ROOT, 'docs', 'helbotin-video-inventory.json')
SAMPLES = os.path.join(ROOT, 'lib', 'data', 'sample_exercises.dart')
OUT_DART = os.path.join(ROOT, 'lib', 'data', 'catalog.g.dart')
OUT_JSON = os.path.join(ROOT, 'docs', 'todayset-exercise-catalog-auto.json')
VIDEO_DIR = 'assets/media/videos'
THUMB_DIR = 'assets/media/thumbs'

FOLDER_PART = {
    '가슴': 'chest', '등': 'back', '어깨': 'shoulders', '이두': 'arms', '삼두': 'arms',
    '전완근': 'arms', '하체': 'legs', '코어': 'core', '스트레칭': 'stretching', '유산소': 'cardio',
}

# (regex on the lowercased English name, equipment). First match wins.
EQUIPMENT_RULES = [
    (r'bodyweight|body weight', 'bodyweight'),
    (r'smith|machine|lever|pec deck|peck deck|leg press|hack squat|leg extension|leg curl|seated row machine|assisted', 'machine'),
    (r'cable|pulley|lat pulldown|pulldown|pushdown|face pull|crossover', 'cable'),
    (r'barbell|\bbar\b|ez[- ]?bar|t[- ]?bar|landmine|deadlift|bench press|back squat|front squat|good morning|clean|snatch|jerk|military press|overhead press', 'barbell'),
    (r'dumbbell|\bdb\b|goblet', 'dumbbell'),
    (r'kettlebell', 'kettlebell'),
    (r'band|resistance', 'band'),
    (r'trx|suspension|ring|\bball\b|bosu|roller|wheel|sled|rope|battle|box jump|plate', 'other'),
    (r'pull[- ]?up|chin[- ]?up|hanging|hang |muscle[- ]?up|dip\b|dips', 'pullupBar'),
]

# (regex, pattern). First match wins; order matters (specific before generic).
PATTERN_RULES = [
    (r'leg press', 'leg-press'),
    (r'leg curl|hamstring curl|nordic', 'leg-curl'),
    (r'leg extension', 'leg-extension'),
    (r'calf|calves', 'calf'),
    (r'hip thrust|glute bridge|bridge', 'hip-thrust'),
    (r'deadlift|good morning|hip hinge|rdl', 'hinge'),
    (r'lunge|split squat|step[- ]?up', 'lunge'),
    (r'squat', 'squat'),
    (r'incline.*(press|push)', 'incline-press'),
    (r'decline.*(press|push)', 'decline-press'),
    (r'bench press|chest press|floor press|push[- ]?up|pushup', 'horizontal-press'),
    (r'fly|flye|crossover|pec deck|peck deck', 'fly'),
    (r'pullover', 'pullover'),
    (r'pulldown|pull[- ]?up|chin[- ]?up|muscle[- ]?up', 'vertical-pull'),
    (r'face pull|rear delt|reverse fly|reverse flye', 'rear-delt'),
    (r'\brow\b|rows\b', 'horizontal-row'),
    (r'shrug', 'shrug'),
    (r'shoulder press|overhead press|military press|arnold press|push press|pike', 'vertical-press'),
    (r'lateral raise|side raise', 'lateral-raise'),
    (r'front raise', 'front-raise'),
    (r'upright row', 'upright-row'),
    (r'hammer curl', 'hammer-curl'),
    (r'wrist curl|reverse curl|forearm', 'forearm'),
    (r'curl', 'curl'),
    (r'pushdown|push[- ]?down|skull|tricep|triceps|kickback|close grip', 'triceps-ext'),
    (r'\bdip\b|dips', 'dip'),
    (r'plank', 'plank'),
    (r'crunch|sit[- ]?up|situp|v[- ]?up', 'crunch'),
    (r'leg raise|knee raise|toes to bar|toe to bar', 'leg-raise'),
    (r'twist|woodchop|wood chop|rotation|russian', 'rotation'),
    (r'back extension|hyperextension|superman', 'back-extension'),
    (r'dead bug|bird dog|hollow', 'anti-extension'),
    (r'mountain climber', 'mountain-climber'),
]

# Patterns that are normally done without equipment. If the name names no
# equipment and the pattern is not in this set, the equipment is unknown and
# the exercise stays out of draws.
BODYWEIGHT_OK = {
    'horizontal-press', 'incline-press', 'decline-press', 'squat', 'lunge', 'crunch', 'plank', 'leg-raise',
    'rotation', 'back-extension', 'anti-extension', 'mountain-climber', 'hip-thrust', 'calf', 'dip',
    'vertical-pull', 'vertical-press',
}

COMPOUND = {
    'leg-press', 'hip-thrust', 'hinge', 'lunge', 'squat', 'incline-press', 'decline-press', 'horizontal-press',
    'vertical-pull', 'horizontal-row', 'vertical-press', 'dip', 'upright-row', 'pullover',
}

ADVANCED = r'snatch|clean|jerk|pistol|muscle[- ]?up|handstand|dragon flag|one arm push|nordic|planche|front lever|human flag'
INTERMEDIATE_PATTERNS = {'hinge', 'vertical-pull', 'dip'}
TIME_WORDS = r'plank|hold|hang\b|hanging hold|wall sit|static|isometric|l[- ]?sit|hollow'


def first(rules, text, default=None):
    for rx, value in rules:
        if re.search(rx, text):
            return value
    return default


def guess(exercise, folder):
    name = (exercise['names'].get('en') or exercise['id'].replace('_', ' ')).lower()
    part = FOLDER_PART.get(folder)
    pattern = first(PATTERN_RULES, name)
    if part in ('stretching', 'cardio'):
        pattern = None
    equipment = first(EQUIPMENT_RULES, name)
    equipment_known = True
    if equipment is None:
        if pattern in BODYWEIGHT_OK:
            equipment = 'bodyweight'
        else:
            equipment, equipment_known = 'other', False

    if re.search(ADVANCED, name):
        level = 'advanced'
    elif equipment == 'barbell' and pattern in COMPOUND:
        level = 'intermediate'
    elif pattern in INTERMEDIATE_PATTERNS or equipment == 'pullupBar':
        level = 'intermediate'
    else:
        level = 'beginner'

    compound = pattern in COMPOUND
    heavy_back = (
        (pattern == 'hinge' and equipment in ('barbell', 'dumbbell', 'kettlebell'))
        or (pattern == 'squat' and equipment == 'barbell')
        or (pattern == 'horizontal-row' and equipment == 'barbell')
    )

    if re.search(TIME_WORDS, name):
        tracking = 'time'
    elif equipment in ('bodyweight', 'pullupBar', 'band') or (equipment == 'other' and pattern in BODYWEIGHT_OK):
        tracking = 'reps'
    else:
        tracking = 'weight_and_reps'

    if tracking == 'time':
        sets, reps = 3, '30-45 sec'
    elif compound and equipment == 'barbell':
        sets, reps = 4, '6-10'
    elif compound:
        sets, reps = 3, '8-12'
    else:
        sets, reps = 3, '10-15'

    drawable = part in ('chest', 'back', 'shoulders', 'arms', 'legs', 'core') and pattern is not None and equipment_known
    return {
        'part': part or 'core', 'partKnown': part is not None, 'equipment': equipment,
        'pattern': pattern or 'misc-' + exercise['id'], 'level': level, 'compound': compound,
        'heavyLowerBack': bool(heavy_back), 'tracking': tracking, 'sets': sets, 'reps': reps,
        'drawable': drawable,
    }


def load_samples():
    """Hand-tagged values from sample_exercises.dart, keyed by id."""
    src = open(SAMPLES, encoding='utf-8').read()
    out = {}
    for line in src.splitlines():
        m = re.search(r"Exercise\((.*)\),\s*$", line.strip())
        if not m:
            continue
        body = m.group(1)
        ex_id = re.search(r"id: '([^']+)'", body).group(1)
        out[ex_id] = body
    return out


def dart_str(value):
    return "'" + value.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"


def main():
    catalog = json.load(open(CATALOG, encoding='utf-8'))['exercises']
    inventory = json.load(open(INVENTORY, encoding='utf-8'))['videos']
    folder_by_source = {v['sourceId']: v['path'].split('/')[3] for v in inventory}
    samples = load_samples()

    lines = []
    review = []
    stats = {'drawable': 0, 'handTagged': 0, 'total': 0}
    number = 0
    for ex in catalog:
        ex_id = ex['id']
        media = ex.get('media') or {}
        filename = media.get('filename') or ex_id + '.mp4'
        if not os.path.exists(os.path.join(ROOT, VIDEO_DIR, filename)):
            continue
        number += 1
        stats['total'] += 1
        folder = folder_by_source.get(str(media.get('sourceInventoryId')), '')
        video = f"{VIDEO_DIR}/{filename}"
        thumb = f"{THUMB_DIR}/{ex_id}.jpg"
        thumb_value = dart_str(thumb) if os.path.exists(os.path.join(ROOT, thumb)) else 'null'
        name_en = ex['names'].get('en') or ex_id.replace('_', ' ').title()
        name_ko = ex['names'].get('ko') or ''

        if ex_id in samples:
            # Hand-tagged: keep its tags, point media at the new folders.
            body = samples[ex_id]
            body = re.sub(r"video: '[^']*'", 'video: ' + dart_str(video), body)
            body = re.sub(r"thumb: '[^']*'", 'thumb: ' + thumb_value, body)
            body = re.sub(r"number: \d+", f'number: {number}', body)
            lines.append(f'  Exercise({body}),')
            stats['handTagged'] += 1
            stats['drawable'] += 1
            review.append({'id': ex_id, 'source': 'hand', 'folder': folder})
            continue

        g = guess(ex, folder)
        if g['drawable']:
            stats['drawable'] += 1
        tracking = {'weight_and_reps': 'LogType.weightReps', 'reps': 'LogType.reps', 'time': 'LogType.time'}[g['tracking']]
        fields = [
            f"id: {dart_str(ex_id)}",
            f"number: {number}",
            f"name: {dart_str(name_en)}",
            f"nameKo: {dart_str(name_ko)}",
            f"part: BodyPart.{g['part']}",
            f"equipment: Equipment.{g['equipment']}",
            f"pattern: {dart_str(g['pattern'])}",
            f"minLevel: Level.{g['level']}",
        ]
        if g['compound']:
            fields.append('compound: true')
        if g['heavyLowerBack']:
            fields.append('heavyLowerBack: true')
        fields += [f"sets: {g['sets']}", f"reps: {dart_str(g['reps'])}", f"logType: {tracking}",
                   f"video: {dart_str(video)}", f"thumb: {thumb_value}"]
        if not g['drawable']:
            fields.append('drawable: false')
        lines.append('  Exercise(' + ', '.join(fields) + '),')
        review.append({'id': ex_id, 'source': 'auto', 'folder': folder, 'nameEn': name_en, 'nameKo': name_ko, **g})

    header = (
        '// GENERATED by tools/build_app_catalog.py — do not edit by hand.\n'
        '// Tags for auto-classified exercises are guesses; review them in\n'
        '// docs/todayset-exercise-catalog-auto.json.\n'
        f"// {stats['total']} exercises, {stats['drawable']} drawable, {stats['handTagged']} hand-tagged.\n\n"
        "import '../domain/models.dart';\n\n"
        'const List<Exercise> kCatalog = [\n'
    )
    with open(OUT_DART, 'w', encoding='utf-8', newline='\n') as f:
        f.write(header + '\n'.join(lines) + '\n];\n')
    with open(OUT_JSON, 'w', encoding='utf-8', newline='\n') as f:
        json.dump({'note': 'Auto-classified guesses. source=hand means tags were set by hand.', 'stats': stats, 'exercises': review},
                  f, ensure_ascii=False, indent=1)
    print(stats)


if __name__ == '__main__':
    main()
