#!/usr/bin/env python3
import json
import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[3]
BRIDGE = ROOT / "outputs" / "roblox-codex-bridge"
OUT = BRIDGE / "blender-assets" / "sushi-rush-premium"
TASK = BRIDGE / "examples" / "sushi_blender_world_import.json"


def mat(name, color, roughness=0.62, metallic=0.0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return material


MATS = {}


def material(name, color, roughness=0.62, metallic=0.0):
    if name not in MATS:
        MATS[name] = mat(name, color, roughness, metallic)
    return MATS[name]


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()


def assign(obj, material_name, color, roughness=0.62, metallic=0.0):
    obj.data.materials.append(material(material_name, color, roughness, metallic))
    return obj


def bevel(obj, amount=0.08, segments=2):
    mod = obj.modifiers.new("soft bevel", "BEVEL")
    mod.width = amount
    mod.segments = segments
    mod.affect = "EDGES"
    obj.modifiers.new("weighted normals", "WEIGHTED_NORMAL")
    return obj


def cube(name, loc, scale, mat_name, color, bevel_width=0.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign(obj, mat_name, color)
    if bevel_width:
        bevel(obj, bevel_width, 3)
    return obj


def cyl(name, loc, radius, depth, mat_name, color, vertices=48, bevel_width=0.02):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    obj = bpy.context.object
    obj.name = name
    assign(obj, mat_name, color)
    if bevel_width:
        bevel(obj, bevel_width, 2)
    return obj


def sphere(name, loc, scale, mat_name, color, segments=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=16, radius=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign(obj, mat_name, color)
    obj.modifiers.new("weighted normals", "WEIGHTED_NORMAL")
    return obj


def torus(name, loc, major, minor, mat_name, color):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=56, minor_segments=10, location=loc)
    obj = bpy.context.object
    obj.name = name
    assign(obj, mat_name, color)
    obj.modifiers.new("weighted normals", "WEIGHTED_NORMAL")
    return obj


def make_text(name, text, loc, size, mat_name, color):
    bpy.ops.object.text_add(location=loc, rotation=(math.radians(90), 0, 0))
    obj = bpy.context.object
    obj.name = name
    obj.data.body = text
    obj.data.align_x = "CENTER"
    obj.data.align_y = "CENTER"
    obj.data.size = size
    obj.data.extrude = 0.04
    assign(obj, mat_name, color)
    return obj


def character(prefix, loc, shirt, apron=(1, 1, 1, 1), hair=(0.08, 0.06, 0.05, 1), chef=False):
    x, y, z = loc
    sphere(prefix + "_head", (x, y, z + 3.2), (0.55, 0.6, 0.55), "skin", (1.0, 0.72, 0.52, 1))
    sphere(prefix + "_hair", (x, y - 0.05, z + 3.78), (0.62, 0.42, 0.55), prefix + "_hair_mat", hair)
    sphere(prefix + "_torso", (x, y, z + 2.05), (0.72, 0.45, 0.95), prefix + "_shirt", shirt)
    cube(prefix + "_apron", (x, y - 0.47, z + 2.05), (1.05, 0.08, 1.55), prefix + "_apron", apron, 0.03)
    cyl(prefix + "_arm_l", (x - 0.78, y, z + 2.05), 0.18, 1.35, "skin", (1.0, 0.72, 0.52, 1), vertices=16)
    cyl(prefix + "_arm_r", (x + 0.78, y, z + 2.05), 0.18, 1.35, "skin", (1.0, 0.72, 0.52, 1), vertices=16)
    bpy.data.objects[prefix + "_arm_l"].rotation_euler[1] = math.radians(18)
    bpy.data.objects[prefix + "_arm_r"].rotation_euler[1] = math.radians(-18)
    cube(prefix + "_leg_l", (x - 0.25, y, z + 0.75), (0.35, 0.35, 1.35), "pants", (0.11, 0.16, 0.24, 1), 0.04)
    cube(prefix + "_leg_r", (x + 0.25, y, z + 0.75), (0.35, 0.35, 1.35), "pants", (0.11, 0.16, 0.24, 1), 0.04)
    sphere(prefix + "_eye_l", (x - 0.18, y - 0.5, z + 3.28), (0.055, 0.03, 0.055), "eye", (0.02, 0.02, 0.025, 1), segments=12)
    sphere(prefix + "_eye_r", (x + 0.18, y - 0.5, z + 3.28), (0.055, 0.03, 0.055), "eye", (0.02, 0.02, 0.025, 1), segments=12)
    if chef:
        cyl(prefix + "_chef_hat_band", (x, y, z + 4.13), 0.52, 0.22, "white", (1, 1, 1, 1), vertices=28)
        sphere(prefix + "_chef_hat_puff", (x, y, z + 4.38), (0.62, 0.62, 0.28), "white", (1, 1, 1, 1), segments=24)


def sushi_roll(prefix, loc, scale=1.0):
    x, y, z = loc
    cyl(prefix + "_rice", (x, y, z), 0.65 * scale, 0.42 * scale, "rice", (0.98, 0.98, 0.92, 1), vertices=40)
    cyl(prefix + "_nori", (x, y, z), 0.47 * scale, 0.47 * scale, "nori", (0.02, 0.12, 0.07, 1), vertices=40)
    sphere(prefix + "_salmon", (x - 0.12 * scale, y, z + 0.04 * scale), (0.22 * scale, 0.22 * scale, 0.12 * scale), "salmon", (1.0, 0.36, 0.28, 1), segments=16)
    sphere(prefix + "_avocado", (x + 0.15 * scale, y, z - 0.05 * scale), (0.18 * scale, 0.18 * scale, 0.1 * scale), "avocado", (0.34, 0.88, 0.36, 1), segments=16)


def restaurant():
    cube("SR_foundation", (0, 0, 0.2), (18, 14, 0.4), "warm_floor", (0.85, 0.55, 0.28, 1), 0.12)
    cube("SR_back_wall", (0, 5.9, 3.2), (18, 0.45, 6.2), "cream_wall", (1.0, 0.86, 0.55, 1), 0.08)
    cube("SR_left_wall", (-9.0, 0, 3.2), (0.45, 12, 6.2), "cream_wall", (1.0, 0.86, 0.55, 1), 0.08)
    cube("SR_right_wall", (9.0, 0, 3.2), (0.45, 12, 6.2), "cream_wall", (1.0, 0.86, 0.55, 1), 0.08)
    cube("SR_roof_main", (0, 0, 6.7), (19.5, 14.5, 0.9), "terracotta", (0.78, 0.16, 0.08, 1), 0.12)
    cube("SR_roof_cap", (0, 0, 7.45), (16.0, 11.5, 0.55), "red_roof", (0.92, 0.28, 0.12, 1), 0.08)
    cube("SR_front_glass_l", (-4.6, -6.08, 3.1), (5.6, 0.25, 4.2), "glass_blue", (0.45, 0.9, 1.0, 0.45), 0.03)
    cube("SR_front_glass_r", (4.6, -6.08, 3.1), (5.6, 0.25, 4.2), "glass_blue", (0.45, 0.9, 1.0, 0.45), 0.03)
    cube("SR_door_frame_l", (-1.65, -6.25, 2.7), (0.35, 0.5, 4.4), "dark_trim", (0.09, 0.08, 0.08, 1), 0.04)
    cube("SR_door_frame_r", (1.65, -6.25, 2.7), (0.35, 0.5, 4.4), "dark_trim", (0.09, 0.08, 0.08, 1), 0.04)
    cube("SR_sign_board", (0, -6.45, 5.85), (8.8, 0.35, 1.2), "cyan_neon", (0.0, 0.78, 0.95, 1), 0.08)
    make_text("SR_sign_text", "SUSHI RUSH", (0, -6.72, 5.87), 0.65, "white", (1, 1, 1, 1))
    cube("SR_counter_base", (0, -1.7, 1.1), (11.5, 2.0, 2.0), "counter_wood", (0.62, 0.34, 0.1, 1), 0.15)
    cube("SR_counter_top", (0, -1.85, 2.25), (12.4, 2.45, 0.38), "counter_top", (0.95, 0.73, 0.42, 1), 0.09)
    cube("SR_display_case", (-3.1, -2.95, 2.85), (4.4, 0.72, 1.0), "display_glass", (0.72, 0.95, 1.0, 0.35), 0.06)
    cube("SR_register", (4.3, -2.65, 2.9), (1.2, 1.0, 0.8), "register", (0.08, 0.1, 0.14, 1), 0.08)
    cube("SR_register_screen", (4.3, -3.23, 3.25), (0.9, 0.08, 0.52), "screen", (0.0, 0.85, 1.0, 1), 0.02)
    for i, x in enumerate([-5.2, -2.6, 0, 2.6, 5.2]):
        sushi_roll(f"SR_display_roll_{i}", (x, -3.05, 3.55), 0.55)
    for i, (x, y) in enumerate([(-6.5, 2.5), (-2.3, 3.2), (2.3, 3.2), (6.5, 2.5)]):
        cyl(f"SR_table_{i}", (x, y, 0.95), 0.9, 0.22, "table_top", (0.65, 0.38, 0.16, 1), vertices=32)
        cyl(f"SR_table_leg_{i}", (x, y, 0.45), 0.12, 0.9, "dark_trim", (0.09, 0.08, 0.08, 1), vertices=16)
        cube(f"SR_chair_a_{i}", (x - 1.25, y, 0.65), (0.7, 0.65, 0.85), "chair_blue", (0.2, 0.5, 0.9, 1), 0.06)
        cube(f"SR_chair_b_{i}", (x + 1.25, y, 0.65), (0.7, 0.65, 0.85), "chair_blue", (0.2, 0.5, 0.9, 1), 0.06)
    for i, x in enumerate([-7, -3.5, 3.5, 7]):
        sphere(f"SR_lantern_{i}", (x, -5.8, 5.15), (0.42, 0.42, 0.62), "lantern", (1.0, 0.42, 0.08, 1), segments=24)
        cyl(f"SR_lantern_cap_{i}", (x, -5.8, 5.82), 0.25, 0.12, "dark_trim", (0.09, 0.08, 0.08, 1), vertices=16)


def lobby():
    cyl("SR_lobby_round_plaza", (0, -14, 0.05), 10.5, 0.18, "plaza_yellow", (0.95, 0.78, 0.22, 1), vertices=72)
    torus("SR_lobby_outer_ring", (0, -14, 0.2), 10.7, 0.18, "dark_trim", (0.09, 0.08, 0.08, 1))
    cube("SR_lobby_path", (0, -8.6, 0.15), (4.2, 10.8, 0.2), "path_light", (1.0, 0.95, 0.83, 1), 0.08)
    cyl("SR_fountain_base", (0, -14, 0.8), 2.0, 1.0, "fountain_blue", (0.2, 0.7, 1.0, 1), vertices=48)
    sphere("SR_fountain_water", (0, -14, 1.55), (1.45, 1.45, 0.38), "water_neon", (0.28, 0.9, 1.0, 1), segments=32)
    for name, x, y, color in [
        ("daily", -7.5, -16.8, (0.2, 0.88, 0.25, 1)),
        ("upgrade", 7.5, -16.8, (0.16, 0.5, 1.0, 1)),
        ("trade", -7.5, -10.8, (0.95, 0.2, 0.58, 1)),
        ("craft", 7.5, -10.8, (1.0, 0.58, 0.12, 1)),
    ]:
        cube(f"SR_booth_{name}_base", (x, y, 0.9), (3.2, 2.0, 1.6), f"{name}_booth", color, 0.18)
        cube(f"SR_booth_{name}_awning", (x, y - 0.1, 2.05), (3.7, 2.3, 0.4), f"{name}_booth", color, 0.1)
    for name, x, color in [
        ("ocean", -4.6, (0.0, 0.75, 0.95, 1)),
        ("market", 0, (0.62, 0.24, 1.0, 1)),
        ("garden", 4.6, (0.12, 0.84, 0.32, 1)),
    ]:
        torus(f"SR_portal_{name}_ring", (x, -23.0, 2.4), 1.25, 0.18, f"{name}_portal", color)
        sphere(f"SR_portal_{name}_glow", (x, -23.0, 2.4), (0.95, 0.12, 0.95), f"{name}_glow", color, segments=24)


def build():
    clear_scene()
    restaurant()
    lobby()
    character("SR_chef_main", (-3.8, -2.45, 0.05), (1, 1, 1, 1), apron=(0.95, 0.12, 0.12, 1), chef=True)
    character("SR_cashier", (4.4, -2.45, 0.05), (0.0, 0.78, 0.95, 1), apron=(1, 1, 1, 1), hair=(0.32, 0.13, 0.04, 1))
    character("SR_customer_green", (-5.2, -14.1, 0.05), (0.18, 0.82, 0.26, 1), apron=(0.18, 0.82, 0.26, 1), hair=(0.07, 0.07, 0.08, 1))
    character("SR_customer_orange", (5.4, -14.6, 0.05), (1.0, 0.45, 0.12, 1), apron=(1.0, 0.45, 0.12, 1), hair=(0.14, 0.08, 0.03, 1))
    character("SR_customer_pink", (0.6, -18.2, 0.05), (0.95, 0.18, 0.55, 1), apron=(0.95, 0.18, 0.55, 1), hair=(0.06, 0.04, 0.08, 1))
    bpy.ops.object.light_add(type="AREA", location=(0, -8, 11))
    bpy.context.object.name = "SR_key_light"
    bpy.context.object.data.energy = 600
    bpy.context.object.data.size = 8
    bpy.ops.object.camera_add(location=(0, -31, 14), rotation=(math.radians(62), 0, 0))
    bpy.context.scene.camera = bpy.context.object
    bpy.context.scene.render.resolution_x = 1600
    bpy.context.scene.render.resolution_y = 1000


def apply_modifiers(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    for mod in list(obj.modifiers):
        try:
            bpy.ops.object.modifier_apply(modifier=mod.name)
        except Exception:
            pass
    obj.select_set(False)


def object_to_op(obj):
    mesh = obj.data
    vertices = [[round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5)] for v in mesh.vertices]
    faces = []
    for poly in mesh.polygons:
        ids = [i + 1 for i in poly.vertices]
        if len(ids) >= 3:
            faces.append(ids[:4])
    color = "#ffffff"
    material_name = "SmoothPlastic"
    if obj.data.materials:
        rgba = obj.data.materials[0].node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
        color = "#%02x%02x%02x" % (int(rgba[0] * 255), int(rgba[1] * 255), int(rgba[2] * 255))
        if "neon" in obj.data.materials[0].name.lower() or "glow" in obj.data.materials[0].name.lower():
            material_name = "Neon"
        elif "wood" in obj.data.materials[0].name.lower():
            material_name = "Wood"
        elif "glass" in obj.data.materials[0].name.lower():
            material_name = "Glass"
    return {
        "op": "createEditableMesh",
        "name": obj.name,
        "parent": "BlenderSushiWorld",
        "vertices": vertices,
        "faces": faces,
        "position": [round(obj.location.x, 5), round(obj.location.z, 5), round(obj.location.y, 5)],
        "color": color,
        "material": material_name,
        "anchored": True,
    }


def export_all():
    OUT.mkdir(parents=True, exist_ok=True)
    TASK.parent.mkdir(parents=True, exist_ok=True)
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            apply_modifiers(obj)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "sushi_rush_premium.blend"))
    bpy.ops.export_scene.gltf(filepath=str(OUT / "sushi_rush_premium.glb"), export_format="GLB")
    bpy.ops.wm.obj_export(filepath=str(OUT / "sushi_rush_premium.obj"))
    mesh_ops = [
        {"op": "deleteByName", "name": "BlenderSushiWorld"},
        {"op": "deleteByName", "name": "PremiumSushi"},
        {"op": "deleteByName", "name": "LobbyPolish"},
        {"op": "deleteByName", "name": "LobbyStands"},
        {"op": "deleteByName", "name": "LobbyPortals"},
        {"op": "deleteByName", "name": "LobbyDecor"},
        {"op": "createFolder", "name": "BlenderSushiWorld", "parent": "Workspace"},
    ]
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and obj.name.startswith("SR_"):
            mesh_ops.append(object_to_op(obj))
    mesh_ops.append({"op": "message", "text": "Blender-generated Sushi Rush world imported as editable meshes."})
    task = {
        "title": "Blender Sushi Rush premium world import",
        "notes": "Generated in Blender headless, exported to GLB/OBJ/BLEND, then imported to Studio as EditableMesh MeshParts.",
        "ops": mesh_ops,
    }
    TASK.write_text(json.dumps(task, indent=2), encoding="utf-8")
    bpy.context.scene.camera = bpy.data.objects.get("Camera") or bpy.context.scene.camera
    bpy.context.scene.render.filepath = str(OUT / "sushi_rush_preview.png")
    try:
        bpy.ops.render.render(write_still=True)
    except Exception:
        pass


if __name__ == "__main__":
    build()
    export_all()
    print(OUT)
    print(TASK)
