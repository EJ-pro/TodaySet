"""Build the app's exercise catalog from the RepDB free dataset.

    python tools/build_repdb_catalog.py          # download (first time) and build
    python tools/build_repdb_catalog.py --update # pull the latest RepDB first

RepDB free tier (https://repdb.co, license: local-media/repdb/LICENSE-DATA.md):
- free for commercial use inside apps, with a visible "Exercise data by RepDB
  (repdb.co)" link (we show it in Me > credits)
- images may be resized, cropped, recoloured for in-app use
- NO redistribution as a dataset -> everything derived from RepDB stays out of
  git (this repo is public): local-media/repdb/, assets/exercises/,
  lib/data/catalog.g.dart, docs/repdb-catalog-review.json
- NO generative-AI derivation of the images

Outputs
  assets/exercises/*.webp          flat illustrations (start/peak, or one main)
  lib/data/catalog.g.dart          const list used by the app
  docs/repdb-catalog-review.json   our tags per exercise, for review

TodaySet tags (pattern, lower-back load, how sets are logged, drawable) are
derived here from RepDB fields; Korean names come from tools/repdb_ko_names.json.
"""

import json
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPDB_DIR = os.path.join(ROOT, 'local-media', 'repdb')
REPDB_URL = 'https://github.com/RepDB/exercise-dataset.git'
KO_NAMES = os.path.join(ROOT, 'tools', 'repdb_ko_names.json')
# Korean steps/tips are a translation of RepDB text (a derived dataset): local only.
KO_STEPS = os.path.join(ROOT, 'local-media', 'repdb-ko', 'steps_ko.json')
ASSET_DIR = os.path.join(ROOT, 'assets', 'exercises')
OUT_DART = os.path.join(ROOT, 'lib', 'data', 'catalog.g.dart')
OUT_REVIEW = os.path.join(ROOT, 'docs', 'repdb-catalog-review.json')
SPARSE = ['/exercises.json', '/images/flat/', '/LICENSE-DATA.md', '/ATTRIBUTION.md']


# ---------- download ----------
def git(*args, cwd=None):
    subprocess.run(['git', *args], cwd=cwd, check=True)


def fetch(update):
    if not os.path.isdir(os.path.join(REPDB_DIR, '.git')):
        os.makedirs(os.path.dirname(REPDB_DIR), exist_ok=True)
        print('Downloading RepDB free dataset ...')
        git('clone', '--depth', '1', '--filter=blob:none', '--no-checkout', REPDB_URL, REPDB_DIR)
        git('sparse-checkout', 'init', '--no-cone', cwd=REPDB_DIR)
        git('sparse-checkout', 'set', '--no-cone', *SPARSE, cwd=REPDB_DIR)
        git('checkout', cwd=REPDB_DIR)
    elif update:
        print('Updating RepDB ...')
        git('pull', '--ff-only', cwd=REPDB_DIR)


# ---------- mapping ----------
PART = {
    'chest': 'chest', 'back': 'back', 'shoulders': 'shoulders', 'core': 'core',
    'upper_arms': 'arms', 'lower_arms': 'arms', 'upper_legs': 'legs', 'lower_legs': 'legs',
}
MUSCLE_PART = [
    (('gluteus', 'quadriceps', 'hamstrings', 'adductors', 'abductors', 'gastrocnemius', 'soleus', 'hip_flexors'), 'legs'),
    (('deltoid',), 'shoulders'),
    (('latissimus', 'trapezius', 'rhomboids', 'erector'), 'back'),
    (('pectoralis',), 'chest'),
    (('biceps', 'triceps', 'brachi', 'forearm'), 'arms'),
]

BARBELL = {'barbell', 'ez_bar', 'trap_bar'}
PULLUP = {'pull_up_bar', 'dip_station'}
BAND = {'resistance_band', 'loop_band'}
MACHINE_WORDS = ('machine', 'leg_press', 'leg_curl', 'leg_extension', 'hack_squat', 'pec_deck', 'rower',
                 'stationary_bike', 'elliptical', 'treadmill', 'stair_climber', 'ski_erg', 'air_bike',
                 'glute_ham_developer')
WEIGHTED_OTHER = {'plates', 'sandbag', 'medicine_ball', 'slam_ball', 'wall_ball'}


def equipment_of(e):
    eq = e.get('equipment')
    if not eq:
        return 'bodyweight'
    if eq in ('dumbbell', 'kettlebell', 'cable'):
        return eq
    if eq in BARBELL:
        return 'barbell'
    if eq in PULLUP:
        return 'pullupBar'
    if eq in BAND:
        return 'band'
    if eq == 'smith_machine' or eq == 'lat_pulldown_machine' or any(w in eq for w in MACHINE_WORDS):
        return 'machine'
    return 'other'  # bench, rings, TRX, balls, sled, ropes, boxes ...


def part_of(e):
    if e['category'] == 'stretching':
        return 'stretching'
    if e['category'] == 'cardio':
        return 'cardio'
    if e['body_part'] in PART:
        return PART[e['body_part']]
    muscles = ' '.join(e.get('primary_muscles') or [])
    for keys, part in MUSCLE_PART:
        if any(k in muscles for k in keys):
            return part
    return 'core'


# Movement pattern from RepDB's variation group, refined by name. Two exercises
# with the same pattern never land in one draw.
GROUP_PATTERN = {
    'bench-press': 'horizontal-press', 'floor-press': 'horizontal-press', 'push-up': 'horizontal-press',
    'dips': 'dip', 'chest-fly': 'fly', 'pullover': 'pullover',
    'row': 'horizontal-row', 'rear-delt-row': 'rear-delt', 'reverse-fly': 'rear-delt',
    'pull-up': 'vertical-pull', 'lat-pulldown': 'vertical-pull',
    'deadlift': 'hinge', 'kettlebell-swing': 'hinge',
    'squat': 'squat', 'lunge': 'lunge', 'step-up': 'lunge',
    'hip-thrust': 'hip-thrust', 'leg-press': 'leg-press', 'leg-curl': 'leg-curl', 'leg-extension': 'leg-extension',
    'calf-raise': 'calf', 'hip-abduction': 'hip-abduction', 'hip-adduction': 'hip-adduction',
    'overhead-press': 'vertical-press', 'lateral-raise': 'lateral-raise', 'front-raise': 'front-raise',
    'upright-row': 'upright-row', 'shrug': 'shrug', 'shoulder-rotation': 'rotator-cuff',
    'bicep-curl': 'curl', 'barbell-curl': 'curl', 'wrist-curl': 'forearm',
    'skull-crusher': 'triceps-ext', 'overhead-tricep-extension': 'triceps-ext',
    'tricep-kickback': 'triceps-ext', 'tricep-pushdown': 'triceps-ext',
    'crunch': 'crunch', 'leg-raise': 'leg-raise', 'plank': 'plank', 'back-extension': 'back-extension',
}
NAME_PATTERN = [  # used when there is no variation group
    (r'knee raise|leg raise|toes to bar|hanging pike', 'leg-raise'),
    (r'pallof', 'anti-rotation'),
    (r'wrist curl|reverse wrist', 'forearm'),
    (r'concentration curl|preacher curl', 'curl'),
    (r'lateral raise', 'lateral-raise'),
    (r'svend', 'horizontal-press'),
    (r'landmine press|push press', 'vertical-press'),
    (r'cable row|kneeling cable row', 'horizontal-row'),
    (r'romanian deadlift|rdl', 'hinge'),
    (r'kickback', 'glute-kickback'),
    (r'side bend', 'side-bend'),
    (r'band pull apart', 'rear-delt'),
    (r'cossack|somersault squat', 'squat'),
    (r'lying leg raise|flutter|scissor', 'leg-raise'),
    (r'farmer|carry', 'carry'),
    (r'ab wheel|rollout', 'anti-extension'),
    (r'windshield|cocoon|jackknife|cross-body crunch', 'crunch'),
    (r'glute bridge|hip bridge', 'hip-thrust'),
    (r'terminal knee extension', 'leg-extension'),
    (r'lateral walk|sumo walk', 'hip-abduction'),
    (r'halo', 'shoulder-mobility'),
    (r'high pull', 'upright-row'),
    (r'muscle up|rope climb', 'vertical-pull'),
]


def pattern_of(e, part):
    if part in ('stretching', 'cardio'):
        return None
    name = e['name_en'].lower()
    group = e.get('variation_group')
    if group in ('static-hold', 'clean', 'snatch', 'jerk', 'turkish-get-up', 'ball-slam', 'cardio', 'leg-swing'):
        return None
    pattern = GROUP_PATTERN.get(group)
    if pattern is None:
        for rx, value in NAME_PATTERN:
            if re.search(rx, name):
                pattern = value
                break
    if pattern is None:
        return None
    # refinements
    if pattern == 'horizontal-press':
        if 'pike' in name or 'handstand' in name:
            return 'vertical-press'
        if 'incline' in name and 'push' not in name:
            return 'incline-press'
        if 'decline' in name and 'push' not in name:
            return 'decline-press'
        if 'close-grip' in name or 'close grip' in name:
            return 'close-grip-press'  # triceps-focused
    if pattern == 'squat' and ('split' in name or 'bulgarian' in name):
        return 'lunge'
    if pattern == 'curl':
        if 'hammer' in name:
            return 'hammer-curl'
        if 'reverse' in name:
            return 'forearm'
    if pattern == 'crunch' and 'twist' in name:
        return 'rotation'
    if pattern == 'plank' and ('dips' in name or 'pulses' in name):
        return None  # odd group members
    return pattern


def heavy_lower_back(e, pattern, equipment):
    name = e['name_en'].lower()
    if 'jefferson' in name:
        return True
    if pattern == 'hinge' and equipment == 'barbell':
        return True
    if pattern == 'hinge' and equipment in ('dumbbell', 'kettlebell') and 'single' not in name and 'swing' not in name:
        return True
    if pattern == 'squat' and equipment == 'barbell' and 'box' not in name:
        return True
    if pattern == 'horizontal-row' and equipment == 'barbell' and 'inverted' not in name and 'bench pull' not in name:
        return True
    return False


TIME_NAME = r'\bhold\b|plank|\bhang\b|wall sit|carry|walk\b|l-sit|l sit|planche|lever|human flag|pose|stand\b'


def log_type_of(e, part, equipment):
    name = e['name_en'].lower()
    if part in ('cardio', 'stretching') or e.get('force_type') == 'static' or re.search(TIME_NAME, name):
        return 'time'
    if e.get('is_bodyweight') or equipment in ('bodyweight', 'pullupBar', 'band'):
        return 'reps'
    if equipment == 'other' and e.get('equipment') not in WEIGHTED_OTHER:
        return 'reps'
    return 'weightReps'


def sets_reps(log_type, compound, equipment, part):
    if part == 'cardio':
        return 1, '10-20 min'
    if log_type == 'time':
        return 3, '30-45 sec' if part != 'stretching' else '30 sec'
    if compound and equipment == 'barbell':
        return 4, '6-10'
    if compound:
        return 3, '8-12'
    return 3, '10-15'


def dart_str(value):
    return "'" + value.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$').replace('\n', ' ') + "'"


def dart_list(values):
    return '[' + ', '.join(dart_str(v) for v in values) + ']'


def main():
    fetch(update='--update' in sys.argv)
    data = json.load(open(os.path.join(REPDB_DIR, 'exercises.json'), encoding='utf-8'))
    exercises = data['exercises']
    ko = json.load(open(KO_NAMES, encoding='utf-8'))
    ko_steps = json.load(open(KO_STEPS, encoding='utf-8'))['exercises'] if os.path.exists(KO_STEPS) else {}

    os.makedirs(ASSET_DIR, exist_ok=True)
    copied = 0
    lines, review = [], []
    stats = {'total': 0, 'drawable': 0, 'missingKo': 0, 'missingImage': 0, 'koSteps': 0}
    for number, e in enumerate(exercises, start=1):
        ex_id = e['id']
        flat = (e.get('images') or {}).get('flat') or {}
        images = []
        for key in ('start', 'peak', 'main'):
            src = flat.get(key)
            if not src:
                continue
            src_path = os.path.join(REPDB_DIR, src)
            if not os.path.exists(src_path):
                stats['missingImage'] += 1
                continue
            name = os.path.basename(src)
            dst = os.path.join(ASSET_DIR, name)
            if not os.path.exists(dst) or os.path.getsize(dst) != os.path.getsize(src_path):
                shutil.copyfile(src_path, dst)
                copied += 1
            images.append('assets/exercises/' + name)

        # Gym visual video + stills (tools/build_gymvisual.py), when built.
        video = None
        gv = os.path.join(ROOT, 'assets', 'gymvisual', ex_id)
        if all(os.path.exists(gv + x) for x in ('.mp4', '-1.webp', '-2.webp')):
            video = f'assets/gymvisual/{ex_id}.mp4'
            images = [f'assets/gymvisual/{ex_id}-1.webp', f'assets/gymvisual/{ex_id}-2.webp']
            stats['videos'] = stats.get('videos', 0) + 1

        part = part_of(e)
        equipment = equipment_of(e)
        pattern = pattern_of(e, part)
        level = e.get('difficulty') or 'beginner'
        compound = e.get('mechanic') == 'compound'
        heavy = heavy_lower_back(e, pattern, equipment)
        log_type = log_type_of(e, part, equipment)
        sets, reps = sets_reps(log_type, compound, equipment, part)
        drawable = (e['category'] in ('strength', 'plyometrics')
                    and part in ('chest', 'back', 'shoulders', 'arms', 'legs', 'core')
                    and pattern is not None)
        name_ko = ko.get(ex_id, '')
        if not name_ko:
            stats['missingKo'] += 1
        stats['total'] += 1
        stats['drawable'] += drawable

        fields = [
            f'id: {dart_str(ex_id)}', f'number: {number}',
            f"name: {dart_str(e['name_en'])}", f'nameKo: {dart_str(name_ko)}',
            f'part: BodyPart.{part}', f'equipment: Equipment.{equipment}',
            f"pattern: {dart_str(pattern or 'misc-' + ex_id)}", f'minLevel: Level.{level}',
        ]
        if compound:
            fields.append('compound: true')
        if heavy:
            fields.append('heavyLowerBack: true')
        fields += [f'sets: {sets}', f'reps: {dart_str(reps)}', f'logType: LogType.{log_type}',
                   f'images: {dart_list(images)}',
                   *([f'video: {dart_str(video)}'] if video else []),
                   f"steps: {dart_list(e.get('instructions_en') or [])}",
                   f"tips: {dart_list(e.get('tips_en') or [])}"]
        tr = ko_steps.get(ex_id)
        # Use a translation only when it lines up with the English sentence by sentence.
        if tr and len(tr.get('steps', [])) == len(e.get('instructions_en') or []) \
                and len(tr.get('tips', [])) == len(e.get('tips_en') or []):
            fields += [f"stepsKo: {dart_list(tr['steps'])}", f"tipsKo: {dart_list(tr['tips'])}"]
            stats['koSteps'] += 1
        if not drawable:
            fields.append('drawable: false')
        lines.append('  Exercise(' + ', '.join(fields) + '),')
        review.append({'id': ex_id, 'name': e['name_en'], 'nameKo': name_ko, 'part': part, 'equipment': equipment,
                       'repdbEquipment': e.get('equipment'), 'pattern': pattern, 'level': level, 'compound': compound,
                       'heavyLowerBack': heavy, 'logType': log_type, 'drawable': drawable})

    header = (
        '// GENERATED by tools/build_repdb_catalog.py from the RepDB free dataset.\n'
        '// Do not edit or commit (RepDB license: no redistribution as a dataset).\n'
        '// Exercise data by RepDB (repdb.co).\n'
        f"// {stats['total']} exercises, {stats['drawable']} drawable.\n\n"
        "import '../domain/models.dart';\n\n"
        'const List<Exercise> kCatalog = [\n'
    )
    with open(OUT_DART, 'w', encoding='utf-8', newline='\n') as f:
        f.write(header + '\n'.join(lines) + '\n];\n')
    with open(OUT_REVIEW, 'w', encoding='utf-8', newline='\n') as f:
        json.dump({'note': 'TodaySet tags derived from RepDB. Local only (not committed).', 'stats': stats,
                   'exercises': review}, f, ensure_ascii=False, indent=1)
    print(f"{stats} | images copied: {copied}")


if __name__ == '__main__':
    main()
