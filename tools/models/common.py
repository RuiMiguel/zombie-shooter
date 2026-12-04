"""Helpers shared by the Blender model scripts (zombie, brute).

Each model script imports this, builds its parts with `box`, `cone` and
`ellipsoid`, tags them with `part(...)`, and calls `finish`, which joins every
part into one mesh, keys a walk cycle and exports the .glb.
"""

import math
import pathlib
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = pathlib.Path(__file__).resolve().parents[2]
FPS = 24

objects = []
_current_part = ['body']


def rad(*degrees):
    return tuple(math.radians(d) for d in degrees)


def part(name):
    """Objects built from now on belong to the body part `name`."""
    _current_part[0] = name


def place(name, material, bm, loc, rot):
    """Turns `bm` into an object, moved and turned into world space."""
    bm.transform(Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4())
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    obj['material'] = material
    obj['part'] = _current_part[0]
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
    return Vector(loc) + Euler(rot).to_matrix() @ Vector((0, 0, -sz))


def cone(name, material, radius, depth, loc, rot=(0, 0, 0), segments=3):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, segments=segments,
        radius1=radius, radius2=0, depth=depth,
    )
    place(name, material, bm, loc, rot)


def ellipsoid(name, material, radii, loc, rot=(0, 0, 0), segments=10,
              rings=7):
    """A low-poly rounded blob with semi-axes `radii`, flat shaded."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings,
                              radius=1.0)
    for v in bm.verts:
        v.co.x *= radii[0]
        v.co.y *= radii[1]
        v.co.z *= radii[2]
    place(name, material, bm, loc, rot)


def blob_between(name, material, start, end, radius, taper=1.0, **kwargs):
    """A rounded limb segment from `start` to `end`, `radius` thick."""
    start, end = Vector(start), Vector(end)
    direction = end - start
    rotation = Vector((0, 0, 1)).rotation_difference(direction).to_euler()
    ellipsoid(name, material, (radius, radius * taper, direction.length / 2),
              (start + end) / 2, rotation, **kwargs)
    return end


def make_materials(spec):
    """`spec`: name -> (linear color, roughness, emissive color or None)."""
    made = {}
    for name, (color, roughness, emissive) in spec.items():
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


def join_parts(materials, pivots):
    """One object per part, with one material slot per color.

    Each moving part's origin moves to its pivot (`pivots`: part name ->
    point), so rotating the object swings it from the joint.
    """
    bpy.ops.object.select_all(action='DESELECT')
    groups = {}
    for o in objects:
        groups.setdefault(o['part'], []).append(o)
    joined = {}
    for name, group in groups.items():
        for o in group:
            o.data.materials.append(materials[o['material']])
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
        obj = group[0]
        obj.name = name
        obj.data.name = name
        if name in pivots:
            pivot = Vector(pivots[name])
            obj.data.transform(Matrix.Translation(-pivot))
            obj.location = pivot
        joined[name] = obj
        bpy.ops.object.select_all(action='DESELECT')
    return joined


def swing(obj, values):
    """Keys `obj`'s rotation about X at (frame, degrees) pairs."""
    obj.rotation_mode = 'XYZ'
    for frame, degrees in values:
        obj.rotation_euler[0] = math.radians(degrees)
        obj.keyframe_insert('rotation_euler', index=0, frame=frame)


def animate(parts, cycle=24, leg=28, arm=9, jaw=9):
    """A looping walk of `cycle` frames: legs and arms swing in opposition and
    the jaw chomps twice. The last frame repeats the first, so the loop has no
    jump. Angles are in degrees."""
    q = cycle // 4

    def wave(amount):
        return [(1, 0), (1 + q, amount), (1 + 2 * q, 0),
                (1 + 3 * q, -amount), (1 + 4 * q, 0)]

    def opposite(amount):
        return [(f, -d) for f, d in wave(amount)]

    swing(parts['leg_l'], wave(leg))
    swing(parts['leg_r'], opposite(leg))
    swing(parts['arm_l'], opposite(arm))
    swing(parts['arm_r'], wave(arm))
    swing(parts['jaw'], [(1, 0), (1 + q, jaw), (1 + 2 * q, 0),
                         (1 + 3 * q, jaw), (1 + 4 * q, 0)])
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = cycle + 1


def render(path, camera_at=(1.6, -3.4, 1.5), look_at=(0, 0, 0.8), lens=70):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'MATERIAL'
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.world = bpy.data.worlds.new('w')
    scene.world.color = (0.8, 0.8, 0.8)
    camera = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    scene.collection.objects.link(camera)
    camera.location = camera_at
    direction = Vector(look_at) - camera.location
    camera.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    camera.data.lens = lens
    scene.camera = camera
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def finish(out, materials, pivots, cycle=24, leg=28, arm=9, jaw=9,
           camera_at=(1.6, -3.4, 1.5), look_at=(0, 0, 0.8)):
    """Joins the parts, animates, exports `out` and handles the options."""
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    animate(join_parts(materials, pivots), cycle, leg, arm, jaw)
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out), export_format='GLB', export_apply=True,
        export_yup=True, export_materials='EXPORT', export_animations=True,
        export_animation_mode='ACTIVE_ACTIONS', export_frame_range=True,
        export_force_sampling=True,
    )
    print(f'wrote {out}')
    if '--save' in args:
        bpy.ops.wm.save_as_mainfile(filepath=args[args.index('--save') + 1])
    if '--frame' in args:
        bpy.context.scene.frame_set(int(args[args.index('--frame') + 1]))
    if '--render' in args:
        render(args[args.index('--render') + 1], camera_at, look_at)
