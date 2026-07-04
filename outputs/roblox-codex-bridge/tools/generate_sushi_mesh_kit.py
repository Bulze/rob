#!/usr/bin/env python3
import json
import math
import struct
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "asset-kit" / "sushi-rush-meshes"


class Mesh:
    def __init__(self, name):
        self.name = name
        self.vertices = []
        self.faces = []

    def v(self, x, y, z):
        self.vertices.append((x, y, z))
        return len(self.vertices)

    def face(self, *idx):
        self.faces.append(idx)

    def add_box(self, cx, cy, cz, sx, sy, sz):
        x, y, z = sx / 2, sy / 2, sz / 2
        pts = [
            self.v(cx - x, cy - y, cz - z), self.v(cx + x, cy - y, cz - z),
            self.v(cx + x, cy + y, cz - z), self.v(cx - x, cy + y, cz - z),
            self.v(cx - x, cy - y, cz + z), self.v(cx + x, cy - y, cz + z),
            self.v(cx + x, cy + y, cz + z), self.v(cx - x, cy + y, cz + z),
        ]
        self.face(pts[0], pts[1], pts[2], pts[3])
        self.face(pts[4], pts[8 - 3], pts[8 - 2], pts[7])
        self.face(pts[0], pts[4], pts[7], pts[3])
        self.face(pts[1], pts[5], pts[6], pts[2])
        self.face(pts[3], pts[2], pts[6], pts[7])
        self.face(pts[0], pts[1], pts[5], pts[4])

    def add_cylinder(self, cx, cy, cz, radius, height, sides=24):
        bottom = []
        top = []
        for i in range(sides):
            a = math.tau * i / sides
            bottom.append(self.v(cx + math.cos(a) * radius, cy - height / 2, cz + math.sin(a) * radius))
            top.append(self.v(cx + math.cos(a) * radius, cy + height / 2, cz + math.sin(a) * radius))
        cb = self.v(cx, cy - height / 2, cz)
        ct = self.v(cx, cy + height / 2, cz)
        for i in range(sides):
            j = (i + 1) % sides
            self.face(bottom[i], bottom[j], top[j], top[i])
            self.face(cb, bottom[i], bottom[j])
            self.face(ct, top[j], top[i])

    def add_sphere(self, cx, cy, cz, radius, rings=8, sides=16, squash=(1, 1, 1)):
        rows = []
        for r in range(rings + 1):
            phi = math.pi * r / rings
            row = []
            for s in range(sides):
                theta = math.tau * s / sides
                x = math.sin(phi) * math.cos(theta) * radius * squash[0]
                y = math.cos(phi) * radius * squash[1]
                z = math.sin(phi) * math.sin(theta) * radius * squash[2]
                row.append(self.v(cx + x, cy + y, cz + z))
            rows.append(row)
        for r in range(rings):
            for s in range(sides):
                self.face(rows[r][s], rows[r][(s + 1) % sides], rows[r + 1][(s + 1) % sides], rows[r + 1][s])

    def write(self, path):
        with open(path, "w", encoding="utf-8") as handle:
            handle.write("# Sushi Rush Cafe custom mesh generated for Roblox import\n")
            handle.write("o %s\n" % self.name)
            for x, y, z in self.vertices:
                handle.write("v %.5f %.5f %.5f\n" % (x, y, z))
            for face in self.faces:
                handle.write("f %s\n" % " ".join(str(i) for i in face))

    def write_gltf(self, path):
        positions = []
        indices = []
        for x, y, z in self.vertices:
            positions.extend([x, y, z])
        for face in self.faces:
            face = [i - 1 for i in face]
            if len(face) == 3:
                indices.extend(face)
            elif len(face) == 4:
                indices.extend([face[0], face[1], face[2], face[0], face[2], face[3]])

        pos_bytes = struct.pack("<%sf" % len(positions), *positions)
        idx_bytes = struct.pack("<%sH" % len(indices), *indices)
        pad = (4 - (len(pos_bytes) % 4)) % 4
        pos_padded = pos_bytes + b"\x00" * pad
        bin_data = pos_padded + idx_bytes
        path.with_suffix(".bin").write_bytes(bin_data)

        xs = positions[0::3] or [0]
        ys = positions[1::3] or [0]
        zs = positions[2::3] or [0]
        gltf = {
            "asset": {"version": "2.0", "generator": "Roblox Codex Bridge"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"mesh": 0, "name": self.name}],
            "meshes": [{
                "name": self.name,
                "primitives": [{"attributes": {"POSITION": 0}, "indices": 1, "mode": 4}],
            }],
            "buffers": [{"uri": path.with_suffix(".bin").name, "byteLength": len(bin_data)}],
            "bufferViews": [
                {"buffer": 0, "byteOffset": 0, "byteLength": len(pos_bytes), "target": 34962},
                {"buffer": 0, "byteOffset": len(pos_padded), "byteLength": len(idx_bytes), "target": 34963},
            ],
            "accessors": [
                {
                    "bufferView": 0,
                    "componentType": 5126,
                    "count": len(self.vertices),
                    "type": "VEC3",
                    "min": [min(xs), min(ys), min(zs)],
                    "max": [max(xs), max(ys), max(zs)],
                },
                {
                    "bufferView": 1,
                    "componentType": 5123,
                    "count": len(indices),
                    "type": "SCALAR",
                    "min": [min(indices) if indices else 0],
                    "max": [max(indices) if indices else 0],
                },
            ],
        }
        path.write_text(json.dumps(gltf, indent=2), encoding="utf-8")


def sushi_roll():
    m = Mesh("sushi_roll_custom")
    m.add_cylinder(0, 0, 0, 1.4, 1.2, 32)
    m.add_cylinder(0, 0, 0, 1.05, 1.28, 32)
    m.add_sphere(-0.35, 0.68, 0.15, 0.42, squash=(1.1, 0.32, 0.8))
    m.add_sphere(0.35, 0.68, -0.12, 0.34, squash=(1.0, 0.28, 0.7))
    return m


def nigiri():
    m = Mesh("salmon_nigiri_custom")
    m.add_sphere(0, 0, 0, 1.25, squash=(1.65, 0.42, 0.9))
    m.add_sphere(0, 0.52, 0, 1.22, squash=(1.75, 0.24, 0.82))
    m.add_box(0, 0.73, 0, 2.1, 0.08, 0.05)
    m.add_box(0, 0.75, 0.28, 2.0, 0.08, 0.05)
    m.add_box(0, 0.75, -0.28, 2.0, 0.08, 0.05)
    return m


def chef_counter():
    m = Mesh("chef_counter_custom")
    m.add_box(0, 0.6, 0, 5.4, 1.2, 1.4)
    m.add_box(0, 1.35, -0.15, 5.9, 0.28, 1.7)
    m.add_box(-1.7, 1.7, -0.45, 1.0, 0.45, 0.45)
    m.add_box(0, 1.7, -0.45, 1.0, 0.45, 0.45)
    m.add_box(1.7, 1.7, -0.45, 1.0, 0.45, 0.45)
    m.add_cylinder(-2.2, 1.95, 0.45, 0.22, 0.65, 16)
    m.add_cylinder(2.2, 1.95, 0.45, 0.22, 0.65, 16)
    return m


def mascot():
    m = Mesh("sushi_cat_mascot_custom")
    m.add_sphere(0, 1.0, 0, 0.95, squash=(1.15, 0.85, 0.95))
    m.add_sphere(0, 2.0, -0.05, 0.68, squash=(1.0, 0.9, 0.9))
    m.add_box(-0.42, 2.55, -0.05, 0.38, 0.7, 0.28)
    m.add_box(0.42, 2.55, -0.05, 0.38, 0.7, 0.28)
    m.add_sphere(-0.25, 2.08, -0.62, 0.08, squash=(1, 1, 0.35))
    m.add_sphere(0.25, 2.08, -0.62, 0.08, squash=(1, 1, 0.35))
    m.add_cylinder(0, 1.55, -0.72, 0.42, 0.18, 16)
    m.add_box(-0.62, 0.95, -0.05, 0.28, 1.1, 0.32)
    m.add_box(0.62, 0.95, -0.05, 0.28, 1.1, 0.32)
    m.add_box(-0.28, 0.12, 0, 0.28, 0.55, 0.35)
    m.add_box(0.28, 0.12, 0, 0.28, 0.55, 0.35)
    return m


def lantern():
    m = Mesh("paper_lantern_custom")
    m.add_sphere(0, 0, 0, 1.0, rings=10, sides=24, squash=(0.9, 1.25, 0.9))
    m.add_cylinder(0, 1.32, 0, 0.42, 0.16, 24)
    m.add_cylinder(0, -1.32, 0, 0.42, 0.16, 24)
    m.add_box(0, 1.58, 0, 0.08, 0.4, 0.08)
    return m


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    meshes = {
        "sushi_roll_custom.obj": sushi_roll(),
        "salmon_nigiri_custom.obj": nigiri(),
        "chef_counter_custom.obj": chef_counter(),
        "sushi_cat_mascot_custom.obj": mascot(),
        "paper_lantern_custom.obj": lantern(),
    }
    for filename, mesh in meshes.items():
        mesh.write(OUT / filename)
        mesh.write_gltf(OUT / filename.replace(".obj", ".gltf"))
    readme = OUT / "README_IMPORT.txt"
    readme.write_text(
        "Sushi Rush Cafe mesh kit\\n"
        "\\n"
        "These are real mesh files, not Roblox Part placeholders.\\n"
        "Best path in Roblox Studio if Asset Manager is missing: Avatar > Import 3D, then select the .gltf files.\\n"
        "If your Studio has Asset Manager: View > Asset Manager > Bulk Import also works for supported formats.\\n"
        "After importing/uploading, copy each MeshPart asset id into the bridge prompt/app so Codex can place MeshParts instead of geometric blocks.\\n"
        "\\n"
        "Files:\\n"
        "- sushi_roll_custom.gltf / .obj\\n"
        "- salmon_nigiri_custom.gltf / .obj\\n"
        "- chef_counter_custom.gltf / .obj\\n"
        "- sushi_cat_mascot_custom.gltf / .obj\\n"
        "- paper_lantern_custom.gltf / .obj\\n",
        encoding="utf-8",
    )
    print(OUT)


if __name__ == "__main__":
    main()
