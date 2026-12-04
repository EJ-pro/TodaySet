"""Gym visual videos -> app assets.

Input  (not in git): local-media/gymvisual/original/{green,steps}/
Map              : tools/gymvisual_100.json (RepDB id -> Gym visual id)
Output (not in git): assets/gymvisual/<repdbId>.mp4, <repdbId>-1.webp, <repdbId>-2.webp

- Video: green screen keyed out onto the app's figure colour (#22222A),
  cropped to the figure (from the two step images, same camera), 16:9,
  960x540, 30 fps, H.264, no audio, faststart.
- Stills: start and end poses (STEP1/STEP2, transparent PNG), cropped to the
  figure (same frame for both), square, 512 px, WebP with alpha.

Licence (Gym visual, 2026-12-03 mail): use in paid/subscription apps allowed,
colours may be changed. Do not redistribute the files.

Runs again safely: finished files are skipped. Re-run until it says done.
  python tools/build_gymvisual.py [--seconds 160] [--only bench-press] [--force]
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time

from PIL import Image

args_since = 0
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'local-media', 'gymvisual', 'original')
OUT = os.path.join(ROOT, 'assets', 'gymvisual')
MAP = os.path.join(ROOT, 'tools', 'gymvisual_100.json')

BG = '0x22222A'          # ExerciseFigure.videoBackground in lib/core/widgets.dart
KEY = '0x00FE00'         # Gym visual green
SIZE = (960, 540)
THUMB = 512


def fix_rank(name):
    """Prefer the latest fix (FIX3 > FIX2 > FIX > none) and the plain angle."""
    m = re.search(r'FIX(\d*)', name)
    rank = 0 if not m else (int(m.group(1)) if m.group(1) else 1)
    pov = 1 if 'POV' in name else 0
    return (-pov, rank)


def pick(folder, gv_id, suffix):
    files = [f for f in os.listdir(os.path.join(SRC, folder))
             if f.startswith(gv_id) and f.endswith(suffix) and 'without-weight' not in f]
    return sorted(files, key=fix_rank)[-1] if files else None


def pick_steps(gv_id):
    bases = {}
    for f in os.listdir(os.path.join(SRC, 'steps')):
        m = re.match(r'(.+)-STEP(\d)\.png$', f)
        if m and f.startswith(gv_id):
            bases.setdefault(m.group(1), {})[int(m.group(2))] = f
    full = {b: s for b, s in bases.items() if 1 in s and 2 in s}
    if not full:
        return None
    best = sorted(full, key=fix_rank)[-1]
    return full[best][1], full[best][2]


def figure_box(a, b):
    """Union of the figure in both step images (1920x1080, same camera as the video)."""
    boxes = []
    for f in (a, b):
        im = Image.open(os.path.join(SRC, 'steps', f)).convert('RGBA')
        box = im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox()
        if box:
            boxes.append(box)
    if not boxes:
        return None
    return (min(x[0] for x in boxes), min(x[1] for x in boxes),
            max(x[2] for x in boxes), max(x[3] for x in boxes))


def crop_for(box, frame=(1920, 1080), pad=1.18, min_w=760):
    """16:9 crop around [box] with some room for the movement, inside the frame."""
    fw, fh = frame
    if box is None:
        return 0, 0, fw, fh
    l, t, r, b = box
    w, h = (r - l) * pad, (b - t) * pad
    w = max(w, h * 16 / 9, min_w)
    h = w * 9 / 16
    if w > fw or h > fh:
        return 0, 0, fw, fh
    cx, cy = (l + r) / 2, (t + b) / 2
    x = min(max(cx - w / 2, 0), fw - w)
    y = min(max(cy - h / 2, 0), fh - h)
    w, h = int(w) // 2 * 2, int(h) // 2 * 2
    return int(x), int(y), w, h


def video(src, dst, crop):
    tmp = dst[:-4] + '.part.mp4'
    x, y, w, h = crop
    cmd = [
        'ffmpeg', '-v', 'error', '-y',
        '-f', 'lavfi', '-i', f'color=c={BG}:s=1920x1080:r=30',
        '-i', src,
        '-filter_complex',
        f'[1:v]chromakey={KEY}:0.18:0.05,despill=type=green[k];'
        f'[0:v][k]overlay=shortest=1,crop={w}:{h}:{x}:{y},'
        f'scale={SIZE[0]}:{SIZE[1]},format=yuv420p',
        '-an', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '27',
        '-profile:v', 'main', '-movflags', '+faststart', tmp,
    ]
    subprocess.run(cmd, check=True)
    os.replace(tmp, dst)


def stills(a, b, dst1, dst2):
    ims = [Image.open(os.path.join(SRC, 'steps', f)).convert('RGBA') for f in (a, b)]
    boxes = [im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox() for im in ims]
    boxes = [x for x in boxes if x]
    l = min(x[0] for x in boxes); t = min(x[1] for x in boxes)
    r = max(x[2] for x in boxes); btm = max(x[3] for x in boxes)
    side = int(max(r - l, btm - t) * 1.08)
    cx, cy = (l + r) // 2, (t + btm) // 2
    for im, dst in zip(ims, (dst1, dst2)):
        canvas = Image.new('RGBA', (side, side), (0, 0, 0, 0))
        canvas.paste(im, (side // 2 - cx, side // 2 - cy))
        canvas.resize((THUMB, THUMB), Image.LANCZOS).save(dst, 'WEBP', quality=82, method=5)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--seconds', type=float, default=160)
    ap.add_argument('--only')
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--redo-video', action='store_true',
                    help='rebuild videos (newer than this run start are kept)')
    args = ap.parse_args()

    os.makedirs(OUT, exist_ok=True)
    rows = json.load(open(MAP, encoding='utf-8'))['videos']
    start = time.time()
    global args_since
    # --redo-video: rebuild videos older than the stamp file (made on first run).
    # Delete this file to start a new full redo.
    stamp = os.path.join(ROOT, 'local-media', 'gymvisual', '.redo-stamp')
    if args.redo_video and not os.path.exists(stamp):
        open(stamp, 'w').close()
    args_since = os.path.getmtime(stamp) if args.redo_video else 0
    done = missing = 0
    for row in rows:
        rid, gid = row['repdbId'], row['gvId']
        if args.only and rid != args.only:
            continue
        mp4 = os.path.join(OUT, f'{rid}.mp4')
        w1 = os.path.join(OUT, f'{rid}-1.webp')
        w2 = os.path.join(OUT, f'{rid}-2.webp')
        fresh = os.path.exists(mp4) and (
            not args.redo_video or os.path.getmtime(mp4) > args_since)
        if not args.force and fresh and os.path.exists(w1) and os.path.exists(w2):
            done += 1
            continue
        if time.time() - start > args.seconds:
            print(f'time up: {done}/{len(rows)} done, run again')
            return 2
        green = pick('green', gid, '.mp4')
        steps = pick_steps(gid)
        if not green or not steps:
            print('MISSING', rid, gid, green, steps)
            missing += 1
            continue
        if args.force or not os.path.exists(w1) or not os.path.exists(w2):
            stills(steps[0], steps[1], w1, w2)
        if args.force or not fresh:
            video(os.path.join(SRC, 'green', green), mp4,
                  crop_for(figure_box(steps[0], steps[1])))
        done += 1
        print(f'{done:3d} {rid} <- {green}', flush=True)
    print(f'done: {done}/{len(rows)}, missing {missing}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
