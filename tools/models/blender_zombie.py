"""Builds the stylized low-poly zombie in Blender and exports it.

Run it headless (no window) with:

    /Applications/Blender.app/Contents/MacOS/Blender -b -P tools/models/blender_zombie.py

The model is rigged by parts: each leg, each arm and the jaw is its own
object, pivoting where it joins the body, with a looping `walk` animation
(keyframes) exported into the .glb. The rest is one static mesh.

Options go after a `--`:

    ... -P tools/models/blender_zombie.py -- --render /tmp/zombie.png
    ... -P tools/models/blender_zombie.py -- --render /tmp/z.png --frame 7
    ... -P tools/models/blender_zombie.py -- --save tools/models/zombie.blend

It writes assets/models/zombie.glb (meters, feet at z = 0, facing -Y in Blender,
which the glTF exporter turns into +Z). Everything is built from tapered boxes
and cones with flat shading, then joined into one mesh per material so a
zombie costs a handful of draw calls. Edit the numbers below, or open the saved
.blend and sculpt it by hand.
"""

import math
import pathlib
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = pathlib.Path(__file__).resolve().parents[2]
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

objects = []

# Which part of the body the objects being built belong to. Parts other than
# 'body' move in the walk animation, around the pivot listed here.
current_part = ['body']
PIVOTS = {
    'leg_l': (0.13, 0, 0.58),
    'leg_r': (-0.13, 0, 0.58),
    'arm_l': (0.31, 0, 1.0),
    'arm_r': (-0.31, 0, 1.0),
    'jaw': (0, 0, 1.26),
}
FPS = 24
CYCLE = 24  # frames in one walk cycle (one second)


def rad(*degrees):
    return tuple(math.radians(d) for d in degrees)


def place(name, material, bm, loc, rot):
    """Turns [bm] into an object, moved and turned into world space."""
    bm.transform(Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4())
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    obj['material'] = material
    obj['part'] = current_part[0]
    bpy.context.scene.collection.objects.link(obj)
    objects.append(obj)
    return obj


def box(name, material, size, loc, rot=(0, 0, 0), top=1.0, bot=1.0,
        pivot_top=False, taper_y=True):
    """A box. `top` and `bot` scale its upper and lower faces (a taper).

    With `pivot_top` the box hangs from `loc` (for limbs); `rot` then swings
    it about that point. Returns the point at its far end.
    """
    sx, sy, sz = size
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        k = top if v.co.z > 0 else bot
        v.co.x *= sx * k
        v.co.y *= sy * (k if taper_y else 1)
        v.co.z *= sz
        if pivot_top:
            v.co.z -= sz / 2
    place(name, material, bm, loc, rot)
    end = Vector(loc) + Euler(rot).to_matrix() @ Vector((0, 0, -sz))
    return end


def cone(name, material, radius, depth, loc, rot=(0, 0, 0), segments=3):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, segments=segments,
        radius1=radius, radius2=0, depth=depth,
    )
    place(name, material, bm, loc, rot)


def build_legs():
    for side, name in ((1, 'l'), (-1, 'r')):
        current_part[0] = f'leg_{name}'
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
    current_part[0] = 'leg_l'
    box('patch', 'patch', (0.10, 0.02, 0.10), (0.13, -0.125, 0.36))


def build_torso():
    current_part[0] = 'body'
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
    current_part[0] = 'body'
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
    current_part[0] = 'jaw'
    box('mouth', 'mouth', (0.14, 0.04, 0.07), (0, -0.185, 1.145))
    box('jaw', 'face', (0.22, 0.06, 0.05), (0, -0.17, 1.095))


def build_arms():
    for side, name in ((1, 'l'), (-1, 'r')):
        current_part[0] = f'arm_{name}'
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


def make_materials():
    made = {}
    for name, (color, roughness, emissive) in MATERIALS.items():
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        shader = material.node_tree.nodes['Principled BSDF']
        shader.inputs['Base Color'].default_value = (*color, 1)
        shader.inputs['Roughness'].default_value = roughness
        shader.inputs['Metallic'].default_value = 0
        material.diffuse_color = (*color, 1)
        if emissive:
            shader.inputs['Emission Color'].default_value = (*emissive, 1)
            shader.inputs['Emission Strength'].default_value = 4.0
        made[name] = material
    return made


def join_parts(materials):
    """One object per part, with one material slot per color.

    That is ten or so draw calls for a whole zombie. Each moving part's origin
    is moved to its pivot, so rotating the object swings it from the joint.
    """
    bpy.ops.object.select_all(action='DESELECT')
    groups = {}
    for o in objects:
        groups.setdefault(o['part'], []).append(o)
    joined = {}
    for part, group in groups.items():
        for o in group:
            o.data.materials.append(materials[o['material']])
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
        obj = group[0]
        obj.name = part
        obj.data.name = part
        if part in PIVOTS:
            pivot = Vector(PIVOTS[part])
            obj.data.transform(Matrix.Translation(-pivot))
            obj.location = pivot
        joined[part] = obj
        bpy.ops.object.select_all(action='DESELECT')
    return joined


def swing(obj, axis, values):
    """Keys `obj`'s rotation about `axis` (0 = X) at (frame, degrees) pairs."""
    obj.rotation_mode = 'XYZ'
    for frame, degrees in values:
        obj.rotation_euler[axis] = math.radians(degrees)
        obj.keyframe_insert('rotation_euler', index=axis, frame=frame)


def animate(parts):
    """A one-second walk cycle: legs and arms swing in opposition, jaw chomps.

    The last frame repeats the first, so the loop has no jump.
    """
    q = CYCLE // 4
    cycle = lambda amount: [
        (1, 0), (1 + q, amount), (1 + 2 * q, 0),
        (1 + 3 * q, -amount), (1 + 4 * q, 0),
    ]
    opposite = lambda amount: [(f, -d) for f, d in cycle(amount)]
    swing(parts['leg_l'], 0, cycle(28))
    swing(parts['leg_r'], 0, opposite(28))
    # Arms swing against the legs, a little, on top of their reaching pose.
    swing(parts['arm_l'], 0, opposite(9))
    swing(parts['arm_r'], 0, cycle(9))
    swing(parts['jaw'], 0, [
        (1, 0), (1 + q, 9), (1 + 2 * q, 0), (1 + 3 * q, 9), (1 + 4 * q, 0),
    ])
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = CYCLE + 1


def render(path):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'MATERIAL'
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new('w')
    scene.world.color = (0.8, 0.8, 0.8)
    camera = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    scene.collection.objects.link(camera)
    camera.location = (1.6, -3.4, 1.5)
    direction = Vector((0, 0, 0.8)) - camera.location
    camera.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    camera.data.lens = 70
    scene.camera = camera
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = make_materials()
    build_legs()
    build_torso()
    build_head()
    build_arms()
    animate(join_parts(materials))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT), export_format='GLB', export_apply=True,
        export_yup=True, export_materials='EXPORT',
        export_animations=True, export_animation_mode='ACTIVE_ACTIONS',
        export_frame_range=True, export_force_sampling=True,
    )
    print(f'wrote {OUT}')
    if '--save' in args:
        bpy.ops.wm.save_as_mainfile(filepath=args[args.index('--save') + 1])
    if '--frame' in args:
        bpy.context.scene.frame_set(int(args[args.index('--frame') + 1]))
    if '--render' in args:
        render(args[args.index('--render') + 1])


main()
