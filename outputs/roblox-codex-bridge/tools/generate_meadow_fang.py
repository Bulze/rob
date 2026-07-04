#!/usr/bin/env python3
import json
import math
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "baselines" / "glossy-simulator-ui"
OUTPUT = BASELINE / "first_mob_task.json"
RUNTIME = BASELINE / "FirstMobRuntime.lua"


def ellipsoid(radii, rings=6, segments=10, squash=None):
    rx, ry, rz = radii
    vertices = [[0, ry, 0]]
    for ring in range(1, rings):
        phi = math.pi * ring / rings
        for segment in range(segments):
            theta = math.tau * segment / segments
            x = rx * math.sin(phi) * math.cos(theta)
            y = ry * math.cos(phi)
            z = rz * math.sin(phi) * math.sin(theta)
            if squash:
                x, y, z = squash(x, y, z)
            vertices.append([round(x, 4), round(y, 4), round(z, 4)])
    vertices.append([0, -ry, 0])
    bottom = len(vertices)
    faces = []
    for segment in range(segments):
        faces.append([1, 2 + segment, 2 + ((segment + 1) % segments)])
    for ring in range(rings - 2):
        start = 2 + ring * segments
        next_start = start + segments
        for segment in range(segments):
            current = start + segment
            following = start + ((segment + 1) % segments)
            below = next_start + segment
            below_following = next_start + ((segment + 1) % segments)
            faces.append([current, below, below_following, following])
    last_start = 2 + (rings - 2) * segments
    for segment in range(segments):
        faces.append([last_start + segment, bottom, last_start + ((segment + 1) % segments)])
    return vertices, faces


def ear_mesh(mirror=1):
    x0 = 0.15 * mirror
    x1 = 1.25 * mirror
    return (
        [
            [x0, -0.9, -0.45], [x1, -0.75, -0.15], [0.55 * mirror, 1.35, 0],
            [x0, -0.9, 0.45], [x1, -0.75, 0.15],
        ],
        [[1, 2, 3], [4, 3, 5], [1, 3, 4], [2, 5, 3], [1, 4, 5, 2]],
    )


def crystal_mesh(scale=1.0):
    vertices = [
        [0, 1.45 * scale, 0],
        [0.65 * scale, 0, 0], [0, 0, 0.52 * scale],
        [-0.65 * scale, 0, 0], [0, 0, -0.52 * scale],
        [0, -0.45 * scale, 0],
    ]
    faces = [[1, 2, 3], [1, 3, 4], [1, 4, 5], [1, 5, 2], [6, 3, 2], [6, 4, 3], [6, 5, 4], [6, 2, 5]]
    return vertices, faces


def cone_mesh(radius=0.42, height=1.3, segments=8):
    vertices = [[0, height * 0.5, 0], [0, -height * 0.5, 0]]
    for index in range(segments):
        angle = math.tau * index / segments
        vertices.append([radius * math.cos(angle), -height * 0.5, radius * math.sin(angle)])
    faces = []
    for index in range(segments):
        current = 3 + index
        following = 3 + ((index + 1) % segments)
        faces.append([1, current, following])
        faces.append([2, following, current])
    return vertices, faces


def curved_tail():
    path = [(0, 0, 0), (0.2, 0.25, 0.75), (0.55, 0.75, 1.35), (0.35, 1.45, 1.8)]
    radii = [0.58, 0.47, 0.31, 0.12]
    segments = 8
    vertices = []
    for point, radius in zip(path, radii):
        for index in range(segments):
            angle = math.tau * index / segments
            vertices.append([point[0] + radius * math.cos(angle), point[1] + radius * math.sin(angle), point[2]])
    faces = []
    for ring in range(len(path) - 1):
        start = ring * segments + 1
        next_start = (ring + 1) * segments + 1
        for index in range(segments):
            faces.append([
                start + index,
                next_start + index,
                next_start + ((index + 1) % segments),
                start + ((index + 1) % segments),
            ])
    return vertices, faces


def mesh_op(name, position, color, geometry, material="SmoothPlastic"):
    vertices, faces = geometry
    return {
        "op": "createEditableMesh",
        "name": name,
        "parent": "FirstMob_MeadowFang",
        "vertices": vertices,
        "faces": faces,
        "position": position,
        "color": color,
        "material": material,
        "anchored": True,
        "properties": {"CanCollide": False, "CanTouch": False, "CanQuery": True, "CastShadow": True},
    }


def main():
    ops = [
        {"op": "deleteByName", "name": "FirstMob_MeadowFang"},
        {"op": "deleteByName", "name": "FirstMobRuntime"},
        {"op": "createModel", "name": "FirstMob_MeadowFang", "parent": "Workspace"},
    ]

    body_shape = ellipsoid((3.25, 2.2, 3.55), rings=7, segments=12, squash=lambda x, y, z: (x * (1 - max(y, 0) * 0.025), y, z))
    head_shape = ellipsoid((2.65, 2.15, 2.35), rings=7, segments=12, squash=lambda x, y, z: (x * (1 + max(-z, 0) * 0.045), y, z))
    muzzle_shape = ellipsoid((1.85, 1.08, 1.28), rings=6, segments=12)
    foot_shape = ellipsoid((0.9, 0.72, 1.18), rings=5, segments=9)
    eye_shape = ellipsoid((0.48, 0.58, 0.3), rings=5, segments=9)
    eye_glint = ellipsoid((0.13, 0.17, 0.09), rings=4, segments=8)

    ops.extend([
        mesh_op("Body", [0, 3.45, -28], "#35C998", body_shape),
        mesh_op("Head", [0, 4.65, -31.15], "#67E0A3", head_shape),
        mesh_op("Muzzle", [0, 3.95, -33.05], "#DDF5BF", muzzle_shape),
        mesh_op("EarLeft", [-1.45, 6.55, -31.15], "#238C72", ear_mesh(-1)),
        mesh_op("EarRight", [1.45, 6.55, -31.15], "#238C72", ear_mesh(1)),
        mesh_op("Tail", [0, 3.4, -24.55], "#238C72", curved_tail()),
    ])

    for suffix, x, z in (("FL", -1.95, -30.25), ("FR", 1.95, -30.25), ("BL", -1.95, -26.05), ("BR", 1.95, -26.05)):
        ops.append(mesh_op("Paw" + suffix, [x, 1.15, z], "#207A69", foot_shape))

    for suffix, x in (("Left", -1.05), ("Right", 1.05)):
        ops.append(mesh_op("Eye" + suffix, [x, 4.95, -33.34], "#102642", eye_shape, "Neon"))
        ops.append(mesh_op("EyeGlint" + suffix, [x - 0.12, 5.12, -33.62], "#FFFFFF", eye_glint, "Neon"))

    for index, (z, scale, color) in enumerate(((-26.2, 1.0, "#45D9FF"), (-27.9, 1.2, "#7A72FF"), (-29.5, 0.92, "#FF6EC7")), start=1):
        ops.append(mesh_op("BackCrystal" + str(index), [0, 6.0, z], color, crystal_mesh(scale), "Neon"))

    fang = cone_mesh(0.24, 0.85, 8)
    ops.append(mesh_op("FangLeft", [-0.78, 3.55, -34.0], "#FFF7D6", fang))
    ops.append(mesh_op("FangRight", [0.78, 3.55, -34.0], "#FFF7D6", fang))

    ops.append({
        "op": "createPart",
        "name": "HumanoidRootPart",
        "parent": "FirstMob_MeadowFang",
        "shape": "Block",
        "position": [0, 3.6, -28.8],
        "size": [6.2, 5.8, 8.2],
        "color": "#FFFFFF",
        "anchored": True,
        "material": "SmoothPlastic",
        "properties": {"Transparency": 1, "CanCollide": False, "CanTouch": False, "CanQuery": False},
    })
    ops.append({
        "op": "createScript",
        "name": "FirstMobRuntime",
        "parent": "ServerScriptService",
        "source": RUNTIME.read_text(encoding="utf-8"),
    })
    ops.append({"op": "message", "text": "Custom Meadow Fang mob, HP system, and respawn loop installed."})

    task = {
        "title": "First custom mob - Meadow Fang combat target",
        "notes": "Procedural multi-part custom mesh mob with 75 HP, health bar, idle animation, XP attributes, gate/boss reward metadata, and respawn.",
        "ops": ops,
    }
    OUTPUT.write_text(json.dumps(task, indent=2), encoding="utf-8")
    print(OUTPUT)


if __name__ == "__main__":
    main()
