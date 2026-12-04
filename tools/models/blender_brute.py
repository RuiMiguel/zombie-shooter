"""Builds the brute zombie in Blender and exports assets/models/brute.glb.

A short, heavy, blue zombie: big round head with one heavy brow and a gap-
toothed grin, torn tan shirt, ragged black shorts, bare feet with toes, and
thick arms reaching forward. Built from rounded low-poly blobs.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P tools/models/blender_brute.py

Options after `--` are the same as for blender_zombie.py (--render, --frame,
--save). The walk is slower and heavier than the normal zombie's. Part names
(leg_l, leg_r, arm_l, arm_r, jaw) are what the game's animation clip binds to.
"""

import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import bpy  # noqa: E402
from common import (  # noqa: E402
    ROOT, blob_between, box, cone, ellipsoid, finish, make_materials, part,
    rad,
)

OUT = ROOT / 'assets/models/brute.glb'

# name: (linear base color, roughness, emissive color or None)
MATERIALS = {
    'skin': ((0.16, 0.35, 0.62), 0.8, None),
    'shirt': ((0.55, 0.36, 0.16), 0.9, None),
    'shorts': ((0.02, 0.02, 0.03), 0.9, None),
    'hair': ((0.015, 0.015, 0.02), 0.7, None),
    'cream': ((0.75, 0.66, 0.45), 0.6, None),
    'pupil': ((0.01, 0.01, 0.01), 0.4, None),
    'mouth': ((0.03, 0.01, 0.02), 0.9, None),
}

PIVOTS = {
    'leg_l': (0.20, 0, 0.58),
    'leg_r': (-0.20, 0, 0.58),
    'arm_l': (0.46, 0, 1.05),
    'arm_r': (-0.46, 0, 1.05),
    'jaw': (0, 0, 1.2),
}


def build_legs():
    for side, name in ((1, 'l'), (-1, 'r')):
        part(f'leg_{name}')
        x = 0.20 * side
        # Thick short leg, bare foot with five toes.
        ellipsoid(f'leg_{name}', 'skin', (0.17, 0.17, 0.30), (x, 0, 0.33))
        ellipsoid(f'foot_{name}', 'skin', (0.17, 0.25, 0.08),
                  (x, -0.08, 0.08))
        for i, dx in enumerate((-0.11, -0.055, 0.0, 0.055, 0.11)):
            size = 0.05 if i != 0 else 0.06
            ellipsoid(f'toe_{name}{i}', 'skin', (size, size, size),
                      (x + dx * side, -0.31 + abs(dx) * 0.25, 0.055),
                      segments=7, rings=5)
        # Ragged black shorts with a hole and torn teeth along the hem.
        box(f'shorts_{name}', 'shorts', (0.34, 0.36, 0.28), (x, 0, 0.66),
            top=1.0, bot=1.08)
        for i, dx in enumerate((-0.12, -0.04, 0.04, 0.12)):
            cone(f'tear_{name}{i}', 'shorts', 0.045,
                 0.10 if i % 2 else 0.07,
                 (x + dx, -0.18, 0.46), rot=rad(180, 0, 0))
            cone(f'tear_b{name}{i}', 'shorts', 0.045, 0.08,
                 (x + dx, 0.18, 0.46), rot=rad(180, 0, 0))


def build_torso():
    part('body')
    # A big belly, with the tan shirt over the chest and ragged at the hem.
    ellipsoid('belly', 'skin', (0.40, 0.31, 0.34), (0, -0.02, 0.84))
    ellipsoid('shirt', 'shirt', (0.44, 0.34, 0.27), (0, 0.0, 0.99),
              segments=12, rings=7)
    # Ragged hem: teeth in a ring around the bottom of the shirt.
    for i in range(12):
        angle = math.radians(i * 30)
        depth = 0.15 if i % 2 == 0 else 0.09
        cone(f'hem{i}', 'shirt', 0.06, depth,
             (0.43 * math.cos(angle), 0.33 * math.sin(angle),
              0.76 - depth / 2 + 0.03), rot=rad(180, 0, 0))
    # V-shaped tear on the chest: bare chest showing.
    cone('vneck', 'skin', 0.15, 0.24, (0, -0.30, 1.08), rot=rad(180, 0, 0))
    ellipsoid('neck', 'skin', (0.17, 0.15, 0.10), (0, -0.02, 1.2))


def build_head():
    part('body')
    ellipsoid('head', 'skin', (0.31, 0.28, 0.30), (0, -0.02, 1.38))
    ellipsoid('cheeks', 'skin', (0.26, 0.22, 0.14), (0, -0.07, 1.25))
    ellipsoid('nose', 'skin', (0.07, 0.08, 0.06), (0, -0.30, 1.35),
              segments=8, rings=6)
    for side in (1, -1):
        ellipsoid('ear', 'skin', (0.05, 0.07, 0.10), (0.32 * side, 0, 1.37))
        # Cream eyes with black pupils; the right one droops.
        ellipsoid('eye', 'cream', (0.075, 0.05, 0.075),
                  (0.115 * side, -0.255, 1.43 - (0.02 if side < 0 else 0)),
                  segments=8, rings=6)
        ellipsoid('pupil', 'pupil', (0.03, 0.02, 0.03),
                  (0.12 * side, -0.295, 1.42 - (0.02 if side < 0 else 0)),
                  segments=6, rings=4)
    # One thick eyebrow on a slant, and a thin one.
    box('brow_l', 'hair', (0.17, 0.05, 0.035), (0.12, -0.27, 1.53),
        rot=rad(0, 0, 14))
    box('brow_r', 'hair', (0.15, 0.04, 0.025), (-0.12, -0.27, 1.51),
        rot=rad(0, 0, 8))
    # Hair: a swept tuft on top and bushy sides, bald between.
    for i, (x, z, tilt) in enumerate(((0.0, 1.70, 0), (0.09, 1.67, -25),
                                      (-0.09, 1.66, 25))):
        cone(f'tuft{i}', 'hair', 0.07, 0.17, (x, -0.05, z),
             rot=rad(0, tilt, 0), segments=4)
    for side in (1, -1):
        ellipsoid('sidehair', 'hair', (0.08, 0.12, 0.14),
                  (0.29 * side, 0.06, 1.5), segments=8, rings=6)
        ellipsoid('backhair', 'hair', (0.12, 0.08, 0.12),
                  (0.13 * side, 0.22, 1.5), segments=8, rings=6)
    # Jaw: the chin, an open mouth and two big teeth. This part chomps.
    part('jaw')
    ellipsoid('chin', 'skin', (0.20, 0.17, 0.09), (0, -0.14, 1.12))
    box('mouth', 'mouth', (0.22, 0.05, 0.08), (0, -0.27, 1.19), bot=0.9)
    for dx in (-0.04, 0.05):
        box('tooth', 'cream', (0.04, 0.03, 0.06), (dx, -0.285, 1.2))


def build_arms():
    for side, name in ((1, 'l'), (-1, 'r')):
        part(f'arm_{name}')
        shoulder = (0.46 * side, 0, 1.05)
        ellipsoid(f'shoulder_{name}', 'skin', (0.16, 0.15, 0.15), shoulder,
                  segments=8, rings=6)
        # Ragged sleeve stub.
        box(f'sleeve_{name}', 'shirt', (0.20, 0.24, 0.12),
            (0.46 * side, 0, 1.12), top=0.95)
        for i, dy in enumerate((-0.07, 0.0, 0.07)):
            cone(f'sleeve_tear_{name}{i}', 'shirt', 0.04, 0.07,
                 (0.50 * side, dy, 1.02), rot=rad(180, 0, 0))
        elbow = blob_between(
            f'upper_{name}', 'skin', shoulder,
            (0.52 * side, -0.14, 0.82), 0.14, taper=1.0)
        wrist = blob_between(
            f'fore_{name}', 'skin', elbow,
            (0.50 * side, -0.38, 0.72), 0.13)
        # Big hand: palm and four fingers reaching forward, plus a thumb.
        ellipsoid(f'palm_{name}', 'skin', (0.10, 0.08, 0.07),
                  (wrist[0], wrist[1] - 0.05, wrist[2] - 0.01),
                  segments=8, rings=6)
        for i, dx in enumerate((-0.06, -0.02, 0.02, 0.06)):
            length = 0.15 if i in (1, 2) else 0.12
            blob_between(
                f'finger_{name}{i}', 'skin',
                (wrist[0] + dx, wrist[1] - 0.10, wrist[2] - 0.02),
                (wrist[0] + dx * 1.2, wrist[1] - 0.10 - length,
                 wrist[2] - 0.07), 0.026, segments=6, rings=4)
        blob_between(
            f'thumb_{name}', 'skin',
            (wrist[0] - 0.09 * side, wrist[1] - 0.05, wrist[2] - 0.01),
            (wrist[0] - 0.14 * side, wrist[1] - 0.14, wrist[2] - 0.05),
            0.03, segments=6, rings=4)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = make_materials(MATERIALS)
    build_legs()
    build_torso()
    build_head()
    build_arms()
    # A slower, heavier walk: a longer cycle with a wider swing.
    finish(OUT, materials, PIVOTS, cycle=36, leg=22, arm=7, jaw=6,
           camera_at=(1.7, -4.0, 1.6), look_at=(0, 0, 0.85))


main()
