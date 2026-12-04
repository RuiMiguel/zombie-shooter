"""Builds the stylized low-poly zombie in Blender and exports it.

Run it headless (no window) with:

    /Applications/Blender.app/Contents/MacOS/Blender -b -P tools/models/blender_zombie.py

Options go after a `--`:

    ... -- --render /tmp/zombie.png
    ... -- --render /tmp/z.png --frame 7
    ... -- --save tools/models/zombie.blend

It writes assets/models/zombie.glb (meters, feet at z = 0, facing -Y in
Blender, which the glTF exporter turns into +Z). The model is rigged by parts:
each leg, each arm and the jaw is its own object pivoting at its joint, with a
looping walk animation exported into the .glb; the rest is one static mesh.
Part names (leg_l, leg_r, arm_l, arm_r, jaw) are what the game's animation
clip binds to. The shared helpers are in common.py.
"""

import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import bpy  # noqa: E402
from common import (  # noqa: E402
    ROOT, box, cone, finish, make_materials, part, rad,
)
from mathutils import Euler, Vector  # noqa: E402

OUT = ROOT / 'assets/models/zombie.glb'

# name: (linear base color, roughness, emissive color or None)
MATERIALS = {
    'skin': ((0.28, 0.50, 0.10), 0.85, None),
    'hands': ((0.40, 0.62, 0.08), 0.85, None),
    'face': ((0.20, 0.45, 0.14), 0.85, None),
    'shirt': ((0.03, 0.30, 0.22), 0.9, None),
    'pants': ((0.05, 0.09, 0.18), 0.9, None),
    'shoes': ((0.04, 0.06, 0.10), 0.8, None),
    'hair': ((0.28, 0.09, 0.04), 0.8, None),
    'patch': ((0.55, 0.30, 0.04), 0.9, None),
    'mouth': ((0.02, 0.02, 0.03), 0.9, None),
    'eyes': ((1.0, 0.45, 0.10), 0.5, (1.0, 0.45, 0.10)),
}

PIVOTS = {
    'leg_l': (0.13, 0, 0.58),
    'leg_r': (-0.13, 0, 0.58),
    'arm_l': (0.31, 0, 1.0),
    'arm_r': (-0.31, 0, 1.0),
    'jaw': (0, 0, 1.26),
}


def build_legs():
    for side, name in ((1, 'l'), (-1, 'r')):
        part(f'leg_{name}')
        x = 0.13 * side
        box(f'leg_{name}', 'pants', (0.21, 0.24, 0.50), (x, 0, 0.58),
            rot=rad(0, 0, 0), top=1.0, bot=0.92, pivot_top=True)
        # Torn cuff: three little teeth at the bottom of each leg.
        for i, dx in enumerate((-0.06, 0.0, 0.06)):
            cone(f'cuff_{name}{i}', 'pants', 0.05, 0.08,
                 (x + dx, -0.11, 0.12), rot=rad(180, 0, 0))
        box(f'shoe_{name}', 'shoes', (0.24, 0.40, 0.13), (x, -0.06, 0.065),
            top=0.9, bot=1.0)
    # A patch on the left knee.
    part('leg_l')
    box('patch', 'patch', (0.10, 0.02, 0.10), (0.13, -0.125, 0.36))


def build_torso():
    part('body')
    box('torso', 'shirt', (0.46, 0.28, 0.48), (0, 0, 0.82), top=1.2, bot=1.0)
    # Ragged hem: a row of teeth around the bottom of the shirt.
    for i, dx in enumerate((-0.18, -0.09, 0.0, 0.09, 0.18)):
        depth = 0.12 if i % 2 == 0 else 0.08
        cone(f'hem_f{i}', 'shirt', 0.055, depth,
             (dx, -0.135, 0.58 - depth / 2 + 0.02), rot=rad(180, 0, 0))
        cone(f'hem_b{i}', 'shirt', 0.055, depth,
             (dx, 0.135, 0.58 - depth / 2 + 0.02), rot=rad(180, 0, 0))
    # Neck.
    box('neck', 'skin', (0.14, 0.14, 0.10), (0, 0, 1.07))


def build_head():
    part('body')
    box('head', 'face', (0.40, 0.36, 0.40), (0, 0, 1.28), top=1.0, bot=0.80)
    # Hair: a flat-topped block with a fringe and sideburns.
    box('hair', 'hair', (0.43, 0.39, 0.14), (0, 0.0, 1.52), top=0.92)
    box('fringe', 'hair', (0.41, 0.06, 0.07), (0, -0.19, 1.46))
    for side in (1, -1):
        box('burn', 'hair', (0.03, 0.16, 0.12), (0.215 * side, 0.0, 1.38))
        box('ear', 'face', (0.05, 0.07, 0.11), (0.225 * side, 0.0, 1.27))
    # Brow ridge, glowing eyes, nose and open mouth.
    box('brow', 'skin', (0.38, 0.07, 0.06), (0, -0.19, 1.36))
    for side in (1, -1):
        box('eye', 'eyes', (0.09, 0.04, 0.05), (0.095 * side, -0.185, 1.315),
            rot=rad(0, 0, -14 * side))
    box('nose', 'skin', (0.08, 0.08, 0.13), (0, -0.20, 1.24), bot=0.8)
    part('jaw')
    box('mouth', 'mouth', (0.14, 0.04, 0.07), (0, -0.185, 1.145))
    box('jaw', 'face', (0.22, 0.06, 0.05), (0, -0.17, 1.095))


def build_arms():
    for side, name in ((1, 'l'), (-1, 'r')):
        part(f'arm_{name}')
        shoulder = (0.31 * side, 0, 1.0)
        # Short sleeve, then the arm swinging out and forward.
        swing = rad(-35, -12 * side, 0)
        box(f'sleeve_{name}', 'shirt', (0.14, 0.14, 0.16), shoulder,
            rot=swing, bot=0.9, pivot_top=True)
        elbow = box(f'upper_{name}', 'skin', (0.10, 0.10, 0.30),
                    Vector(shoulder) + Euler(swing).to_matrix() @ Vector((0, 0, -0.12)),
                    rot=swing, bot=0.9, pivot_top=True)
        bend = rad(-60, -6 * side, 0)
        wrist = box(f'fore_{name}', 'skin', (0.09, 0.09, 0.28), elbow,
                    rot=bend, bot=0.85, pivot_top=True)
        palm_rot = rad(-70, -4 * side, 0)
        fingertip = box(f'palm_{name}', 'hands', (0.13, 0.06, 0.11), wrist,
                        rot=palm_rot, pivot_top=True)
        basis = Euler(palm_rot).to_matrix()
        for i, dx in enumerate((-0.045, -0.015, 0.015, 0.045)):
            length = 0.12 if i in (1, 2) else 0.10
            start = Vector(wrist) + basis @ Vector((dx * 1.25, 0, -0.11))
            box(f'finger_{name}{i}', 'hands', (0.034, 0.034, length), start,
                rot=rad(-105, -4 * side + (i - 1.5) * 5, 0),
                bot=0.8, pivot_top=True)
        thumb_start = Vector(wrist) + basis @ Vector((0.06 * side, 0, -0.03))
        box(f'thumb_{name}', 'hands', (0.04, 0.04, 0.09), thumb_start,
            rot=rad(-50, -35 * side, 0), bot=0.8, pivot_top=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = make_materials(MATERIALS)
    build_legs()
    build_torso()
    build_head()
    build_arms()
    finish(OUT, materials, PIVOTS)


main()
