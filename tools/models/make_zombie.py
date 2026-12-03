"""Writes assets/models/zombie.glb: a low-poly zombie made of boxes.

Pure standard library, so it runs anywhere:

    python3 tools/models/make_zombie.py

The model is in meters, +Y up, feet on y = 0, facing +Z, with its arms held
out in front. It is a stand-in: export a Blender model to the same path and
the game picks it up unchanged (see docs/walkthrough/phase-12-assets-and-first-model.md).
"""

import json
import pathlib
import struct

# name, (r, g, b) linear base color, roughness
MATERIALS = {
    'skin': ((0.35, 0.55, 0.30), 0.8),
    'shirt': ((0.45, 0.25, 0.20), 0.9),
    'pants': ((0.20, 0.22, 0.35), 0.9),
}

# material, center (x, y, z), size (w, h, d)
BOXES = [
    ('pants', (-0.12, 0.30, 0.0), (0.18, 0.60, 0.20)),   # left leg
    ('pants', (0.12, 0.30, 0.0), (0.18, 0.60, 0.20)),    # right leg
    ('shirt', (0.0, 0.88, 0.0), (0.46, 0.56, 0.26)),     # torso
    ('skin', (0.0, 1.38, 0.02), (0.30, 0.30, 0.30)),     # head
    ('skin', (-0.32, 1.05, 0.28), (0.12, 0.12, 0.60)),   # left arm, forward
    ('skin', (0.32, 1.05, 0.28), (0.12, 0.12, 0.60)),    # right arm, forward
]

# Face normal and the four corners (as signs) of a unit cube, wound
# counter-clockwise seen from outside.
FACES = [
    ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]),
    ((0, 0, -1), [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)]),
    ((1, 0, 0), [(1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)]),
    ((-1, 0, 0), [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]),
    ((0, 1, 0), [(-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)]),
    ((0, -1, 0), [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]),
]


def build():
    names = list(MATERIALS)
    blob = bytearray()
    views, accessors, primitives = [], [], []

    for index, name in enumerate(names):
        positions, normals, indices = [], [], []
        for material, (cx, cy, cz), (w, h, d) in BOXES:
            if material != name:
                continue
            for normal, corners in FACES:
                base = len(positions)
                for sx, sy, sz in corners:
                    positions.append(
                        (cx + sx * w / 2, cy + sy * h / 2, cz + sz * d / 2)
                    )
                    normals.append(normal)
                indices += [base, base + 1, base + 2, base, base + 2, base + 3]

        def add(data, fmt, target, ctype, ctypecount, kind, minmax=None):
            while len(blob) % 4:
                blob.append(0)
            offset = len(blob)
            for item in data:
                blob.extend(struct.pack(fmt, *item) if isinstance(item, tuple)
                            else struct.pack(fmt, item))
            views.append({'buffer': 0, 'byteOffset': offset,
                          'byteLength': len(blob) - offset, 'target': target})
            accessor = {'bufferView': len(views) - 1, 'componentType': ctype,
                        'count': ctypecount, 'type': kind}
            if minmax:
                accessor['min'], accessor['max'] = minmax
            accessors.append(accessor)
            return len(accessors) - 1

        lows = [min(p[i] for p in positions) for i in range(3)]
        highs = [max(p[i] for p in positions) for i in range(3)]
        pos = add(positions, '<3f', 34962, 5126, len(positions), 'VEC3',
                  (lows, highs))
        nor = add(normals, '<3f', 34962, 5126, len(normals), 'VEC3')
        idx = add(indices, '<H', 34963, 5123, len(indices), 'SCALAR')
        primitives.append({'attributes': {'POSITION': pos, 'NORMAL': nor},
                           'indices': idx, 'material': index})

    gltf = {
        'asset': {'version': '2.0', 'generator': 'make_zombie.py'},
        'scene': 0,
        'scenes': [{'nodes': [0]}],
        'nodes': [{'name': 'zombie', 'mesh': 0}],
        'meshes': [{'name': 'zombie', 'primitives': primitives}],
        'materials': [
            {'name': name,
             'pbrMetallicRoughness': {
                 'baseColorFactor': [*MATERIALS[name][0], 1],
                 'metallicFactor': 0, 'roughnessFactor': MATERIALS[name][1]}}
            for name in names
        ],
        'accessors': accessors,
        'bufferViews': views,
        'buffers': [{'byteLength': len(blob)}],
    }
    return gltf, bytes(blob)


def pad(data, fill):
    return data + fill * (-len(data) % 4)


def main():
    gltf, blob = build()
    json_chunk = pad(json.dumps(gltf, separators=(',', ':')).encode(), b' ')
    bin_chunk = pad(blob, b'\0')
    total = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
    out = (struct.pack('<4sII', b'glTF', 2, total)
           + struct.pack('<I4s', len(json_chunk), b'JSON') + json_chunk
           + struct.pack('<I4s', len(bin_chunk), b'BIN\0') + bin_chunk)
    path = pathlib.Path(__file__).resolve().parents[2] / 'assets/models/zombie.glb'
    path.write_bytes(out)
    print(f'wrote {path} ({len(out)} bytes)')


if __name__ == '__main__':
    main()
