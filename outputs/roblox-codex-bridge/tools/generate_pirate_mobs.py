#!/usr/bin/env python3
import json
import math
from pathlib import Path

from generate_meadow_fang import cone_mesh, curved_tail, ellipsoid


ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "baselines" / "glossy-simulator-ui"
OUTPUT = BASELINE / "pirate_mobs_task.json"
RUNTIME = BASELINE / "PirateMobRuntime.lua"


def transformed(geometry, scale=(1, 1, 1), rotation=(0, 0, 0)):
    vertices, faces = geometry
    rx, ry, rz = [math.radians(value) for value in rotation]
    sx, sy, sz = scale
    result = []
    for x, y, z in vertices:
        x, y, z = x * sx, y * sy, z * sz
        y, z = y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx)
        x, z = x * math.cos(ry) + z * math.sin(ry), -x * math.sin(ry) + z * math.cos(ry)
        x, y = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz)
        result.append([round(x, 4), round(y, 4), round(z, 4)])
    return result, faces


def cylinder(radius=0.5, length=2.0, segments=10):
    vertices = []
    for y in (-length * 0.5, length * 0.5):
        for index in range(segments):
            angle = math.tau * index / segments
            vertices.append([radius * math.cos(angle), y, radius * math.sin(angle)])
    vertices.append([0, -length * 0.5, 0])
    bottom_center = len(vertices)
    vertices.append([0, length * 0.5, 0])
    top_center = len(vertices)
    faces = []
    for index in range(segments):
        following = (index + 1) % segments
        faces.append([index + 1, following + 1, segments + following + 1, segments + index + 1])
        faces.append([bottom_center, following + 1, index + 1])
        faces.append([top_center, segments + index + 1, segments + following + 1])
    return vertices, faces


def cutlass():
    vertices = [
        [-0.16, -1.7, -0.08], [0.16, -1.7, -0.08], [0.16, 1.15, -0.08], [-0.16, 1.45, -0.08],
        [-0.16, -1.7, 0.08], [0.16, -1.7, 0.08], [0.16, 1.15, 0.08], [-0.16, 1.45, 0.08],
        [-0.72, -1.35, -0.13], [0.72, -1.35, -0.13], [-0.72, -1.35, 0.13], [0.72, -1.35, 0.13],
    ]
    faces = [
        [1, 2, 3, 4], [5, 8, 7, 6], [1, 5, 6, 2], [4, 3, 7, 8], [2, 6, 7, 3], [1, 4, 8, 5],
        [9, 10, 12, 11], [9, 11, 12, 10],
    ]
    return vertices, faces


def tricorne_brim(scale=1.0):
    vertices = [
        [-2.0 * scale, 0, -0.85 * scale], [2.0 * scale, 0, -0.85 * scale],
        [1.25 * scale, 0, 1.15 * scale], [0, 0.42 * scale, 0.45 * scale],
        [-1.25 * scale, 0, 1.15 * scale],
        [-2.0 * scale, -0.22 * scale, -0.85 * scale], [2.0 * scale, -0.22 * scale, -0.85 * scale],
        [1.25 * scale, -0.22 * scale, 1.15 * scale], [0, 0.18 * scale, 0.45 * scale],
        [-1.25 * scale, -0.22 * scale, 1.15 * scale],
    ]
    faces = [
        [1, 2, 3], [1, 3, 4], [1, 4, 5],
        [10, 8, 6], [10, 9, 8], [8, 7, 6],
        [1, 6, 7, 2], [2, 7, 8, 3], [3, 8, 9, 4], [4, 9, 10, 5], [5, 10, 6, 1],
    ]
    return vertices, faces


def mesh_op(model, name, position, color, geometry, material="SmoothPlastic"):
    vertices, faces = geometry
    return {
        "op": "createEditableMesh", "name": name, "parent": model,
        "vertices": vertices, "faces": faces, "position": position,
        "color": color, "material": material, "anchored": True,
        "properties": {"CanCollide": False, "CanTouch": False, "CanQuery": True, "CastShadow": True},
    }


def root_op(model, position, size):
    return {
        "op": "createPart", "name": "HumanoidRootPart", "parent": model,
        "shape": "Block", "position": position, "size": size, "color": "#FFFFFF",
        "anchored": True, "material": "SmoothPlastic",
        "properties": {"Transparency": 1, "CanCollide": False, "CanTouch": False, "CanQuery": False},
    }


def add_deckhand_crab(ops):
    model = "PirateMob_DeckhandCrab"
    ops.append({"op": "createModel", "name": model, "parent": "Workspace"})
    ops.extend([
        mesh_op(model, "Body", [-16, 2.5, -27], "#E74E43", ellipsoid((2.8, 1.45, 2.25), 5, 10)),
        mesh_op(model, "Head", [-16, 3.25, -29], "#FF7662", ellipsoid((2.0, 1.35, 1.55), 5, 10)),
        mesh_op(model, "Bandana", [-16, 4.25, -28.95], "#2166D1", ellipsoid((2.08, 0.3, 1.62), 4, 10)),
        mesh_op(model, "EyePatch", [-16.7, 3.65, -30.45], "#101827", ellipsoid((0.58, 0.48, 0.16), 4, 8)),
        mesh_op(model, "Eye", [-15.15, 3.7, -30.48], "#FFF7C8", ellipsoid((0.34, 0.4, 0.16), 4, 8), "Neon"),
    ])
    limb = ellipsoid((1.25, 0.28, 0.38), 4, 8)
    claw = ellipsoid((0.95, 0.75, 0.7), 4, 8)
    for suffix, x in (("L", -19.0), ("R", -13.0)):
        ops.append(mesh_op(model, "ClawArm" + suffix, [x, 2.8, -28.3], "#B92D37", limb))
        ops.append(mesh_op(model, "Claw" + suffix, [x + (-0.75 if suffix == "L" else 0.75), 2.85, -29.0], "#FF7762", claw))
    for index, (x, z) in enumerate(((-18.0, -26.2), (-18.1, -27.7), (-13.9, -26.2), (-13.8, -27.7)), start=1):
        ops.append(mesh_op(model, "Leg" + str(index), [x, 1.15, z], "#8E2835", transformed(cone_mesh(0.34, 1.8, 7), rotation=(0, 0, -48 if x < -16 else 48))))
    ops.append(root_op(model, [-16, 2.6, -27.8], [8.5, 5.2, 7]))


def add_bone_raider(ops):
    model = "PirateMob_BoneRaider"
    ops.append({"op": "createModel", "name": model, "parent": "Workspace"})
    ops.extend([
        mesh_op(model, "Coat", [12, 3.5, -43], "#263A6B", ellipsoid((1.85, 2.35, 1.25), 5, 9)),
        mesh_op(model, "Skull", [12, 6.1, -43.35], "#EEE2BA", ellipsoid((1.45, 1.25, 1.25), 5, 9)),
        mesh_op(model, "Jaw", [12, 5.35, -44.15], "#D7C895", ellipsoid((1.0, 0.52, 0.58), 4, 8)),
        mesh_op(model, "EyePatch", [11.45, 6.15, -44.5], "#111827", ellipsoid((0.52, 0.4, 0.13), 4, 8)),
        mesh_op(model, "Eye", [12.55, 6.18, -44.5], "#68E5FF", ellipsoid((0.28, 0.34, 0.14), 4, 8), "Neon"),
        mesh_op(model, "HatBrim", [12, 7.35, -43.25], "#17233F", tricorne_brim(0.85)),
        mesh_op(model, "HatCrown", [12, 7.55, -43.25], "#22335A", ellipsoid((1.25, 0.72, 0.9), 4, 9)),
    ])
    arm = ellipsoid((0.38, 1.45, 0.42), 4, 8)
    leg = ellipsoid((0.48, 1.35, 0.55), 4, 8)
    ops.extend([
        mesh_op(model, "ArmLeft", [9.95, 3.6, -43.1], "#EEE2BA", transformed(arm, rotation=(0, 0, -18))),
        mesh_op(model, "ArmRight", [14.05, 3.6, -43.1], "#EEE2BA", transformed(arm, rotation=(0, 0, 18))),
        mesh_op(model, "LegLeft", [11.15, 1.25, -42.9], "#384E84", leg),
        mesh_op(model, "LegRight", [12.85, 1.25, -42.9], "#384E84", leg),
        mesh_op(model, "Cutlass", [14.75, 3.2, -44.0], "#BFE8FF", transformed(cutlass(), rotation=(0, 0, -22)), "Metal"),
    ])
    ops.append(root_op(model, [12, 3.8, -43], [6.8, 8.2, 5.5]))


def add_cannon_brute(ops):
    model = "PirateMob_CannonBrute"
    ops.append({"op": "createModel", "name": model, "parent": "Workspace"})
    ops.extend([
        mesh_op(model, "Body", [-14, 4.0, -59], "#3B82A6", ellipsoid((2.8, 3.0, 1.9), 6, 10)),
        mesh_op(model, "Belly", [-14, 3.7, -60.65], "#9ED5C8", ellipsoid((1.7, 2.15, 0.55), 5, 9)),
        mesh_op(model, "Head", [-14, 6.55, -60.1], "#58AFC2", ellipsoid((2.3, 1.6, 1.75), 5, 10)),
        mesh_op(model, "Snout", [-14, 6.0, -61.55], "#BCE4D5", ellipsoid((1.5, 0.75, 0.7), 4, 9)),
        mesh_op(model, "Bandana", [-14, 7.65, -60.05], "#D9344D", ellipsoid((2.25, 0.34, 1.72), 4, 10)),
        mesh_op(model, "EyePatch", [-14.85, 6.8, -61.58], "#101827", ellipsoid((0.58, 0.48, 0.14), 4, 8)),
        mesh_op(model, "Eye", [-13.1, 6.82, -61.6], "#FFE36D", ellipsoid((0.32, 0.38, 0.14), 4, 8), "Neon"),
    ])
    arm = ellipsoid((0.7, 1.7, 0.75), 5, 8)
    leg = ellipsoid((0.72, 1.3, 0.82), 4, 8)
    ops.extend([
        mesh_op(model, "ArmLeft", [-17.0, 4.0, -59.4], "#397D9D", transformed(arm, rotation=(0, 0, -15))),
        mesh_op(model, "ArmRight", [-11.0, 4.0, -59.4], "#397D9D", transformed(arm, rotation=(0, 0, 15))),
        mesh_op(model, "LegLeft", [-15.15, 1.35, -58.7], "#21395D", leg),
        mesh_op(model, "LegRight", [-12.85, 1.35, -58.7], "#21395D", leg),
        mesh_op(model, "ArmCannon", [-10.2, 4.0, -60.0], "#202B3B", transformed(cylinder(0.72, 2.5, 10), rotation=(0, 0, 90)), "Metal"),
    ])
    ops.append(root_op(model, [-14, 4.0, -59], [8.8, 9.2, 7]))


def add_captain_kraken(ops):
    model = "PirateBoss_CaptainKraken"
    ops.append({"op": "createModel", "name": model, "parent": "Workspace"})
    ops.extend([
        mesh_op(model, "Body", [12, 5.2, -78], "#5A2D82", ellipsoid((3.0, 3.3, 2.25), 6, 11)),
        mesh_op(model, "Coat", [12, 4.7, -79.55], "#8B2748", ellipsoid((2.35, 2.65, 0.72), 5, 10)),
        mesh_op(model, "Head", [12, 8.1, -79.0], "#8A4DB2", ellipsoid((3.0, 2.45, 2.35), 6, 11)),
        mesh_op(model, "EyePatch", [10.9, 8.35, -81.1], "#121827", ellipsoid((0.72, 0.58, 0.16), 4, 9)),
        mesh_op(model, "Eye", [13.2, 8.35, -81.15], "#69F6FF", ellipsoid((0.42, 0.5, 0.16), 4, 8), "Neon"),
        mesh_op(model, "HatBrim", [12, 10.6, -78.9], "#17233F", tricorne_brim(1.35)),
        mesh_op(model, "HatCrown", [12, 11.0, -78.9], "#263A62", ellipsoid((2.0, 1.0, 1.35), 4, 10)),
        mesh_op(model, "HatGem", [12, 10.95, -80.25], "#FFD83D", ellipsoid((0.42, 0.52, 0.18), 4, 8), "Neon"),
    ])
    tail = curved_tail()
    for index, (x, z, angle) in enumerate(((9.3, -77.0, -55), (10.5, -76.2, -28), (12, -76.0, 0), (13.5, -76.2, 28), (14.7, -77.0, 55)), start=1):
        ops.append(mesh_op(model, "Tentacle" + str(index), [x, 2.1, z], "#69358F", transformed(tail, scale=(1.15, 1.55, 1.3), rotation=(0, angle, 180))))
    ops.append(mesh_op(model, "CaptainCutlass", [16.0, 5.1, -80.2], "#D2F2FF", transformed(cutlass(), scale=(1.35, 1.35, 1.35), rotation=(0, 0, -20)), "Metal"))
    ops.append(root_op(model, [12, 5.3, -78.5], [11, 12.5, 9]))


def main():
    names = ["FirstMob_MeadowFang", "FirstMobRuntime", "PirateMobRuntime", "PirateMob_DeckhandCrab", "PirateMob_BoneRaider", "PirateMob_CannonBrute", "PirateBoss_CaptainKraken"]
    ops = [{"op": "deleteByName", "name": name} for name in names]
    add_deckhand_crab(ops)
    add_bone_raider(ops)
    add_cannon_brute(ops)
    add_captain_kraken(ops)
    ops.append({"op": "createScript", "name": "PirateMobRuntime", "parent": "ServerScriptService", "source": RUNTIME.read_text(encoding="utf-8")})
    ops.append({"op": "message", "text": "Four custom pirate mobs with levels, attacks, HP, and a boss were installed."})
    task = {
        "title": "Custom pirate mob family with boss AI",
        "notes": "Deckhand Crab, Bone Raider, Cannon Brute, and Captain Kraken use custom EditableMesh parts with server combat AI and distinct progression values.",
        "ops": ops,
    }
    OUTPUT.write_text(json.dumps(task, indent=2), encoding="utf-8")
    print(OUTPUT)


if __name__ == "__main__":
    main()
