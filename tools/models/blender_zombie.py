"""Builds the stylized low-poly zombie in Blender and exports it.

Run it headless (no window) with:

    /Applications/Blender.app/Contents/MacOS/Blender -b -P tools/models/blender_zombie.py

Options go after a `--`:

    ... -P tools/models/blender_zombie.py -- --render /tmp/zombie.png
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
    box('patch', 'patch', (0.10, 0.02, 0.10), (0.13, -0.125, 0.36))


def build_torso():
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
    box('mouth', 'mouth', (0.14, 0.04, 0.07), (0, -0.185, 1.145))
    box('jaw', 'face', (0.22, 0.06, 0.05), (0, -0.17, 1.095))


def build_arms():
    for side, name in ((1, 'l'), (-1, 'r')):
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


def join_by_material(materials):
    """One object per material, so a zombie draws in ten calls, not seventy."""
    bpy.ops.object.select_all(action='DESELECT')
    joined = []
    groups = {name: [] for name in materials}
    for o in objects:
        groups[o['material']].append(o)
    for name, material in materials.items():
        group = groups[name]
        if not group:
            continue
        for o in group:
            o.data.materials.append(material)
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
        group[0].name = name
        joined.append(group[0])
        bpy.ops.object.select_all(action='DESELECT')
    return joined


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
    join_by_material(materials)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT), export_format='GLB', export_apply=True,
        export_yup=True, export_materials='EXPORT',
    )
    print(f'wrote {OUT}')
    if '--save' in args:
        bpy.ops.wm.save_as_mainfile(filepath=args[args.index('--save') + 1])
    if '--render' in args:
        render(args[args.index('--render') + 1])


main()
