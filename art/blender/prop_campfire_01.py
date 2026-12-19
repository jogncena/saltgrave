"""Rastplatz · Steinring, Scheite und mehrschichtiges Feuer."""

import os
import pathlib
import sys
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\prop_campfire_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
import sg

parts = []


def loft(rows, color, bevel=0):
    """Verbinde geschlossene Querschnitte, auch bei gespiegelten Bauteilen."""
    n = len(rows[0])
    faces = [list(range(n))]
    vertices = [v for row in rows for v in row]
    faces.append(list(range(len(vertices) - n, len(vertices))))
    for i in range(0, len(vertices) - n, n):
        for j in range(n):
            p, q = i + j, i + (j + 1) % n
            faces.append((p, q, q + n, p + n))
    mesh = bpy.data.meshes.new(color)
    mesh.from_pydata(vertices, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(color, mesh)
    bpy.context.collection.objects.link(obj)
    sg.assign(obj, sg.mat(color))
    sg.smooth(obj, bevel=bevel, segments=1)
    if bevel:
        obj.modifiers["Bevel"].angle_limit = 0.90
    sg.apply_all(obj)
    return obj


def assemble(name, origin=(0, 0, 0)):
    """Ein Spielknoten pro Baugruppe. Die Geometrie bleibt in Weltkoordinaten."""
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = parts[0]
    obj.name = name
    obj.data.name = name
    obj.data.transform(Matrix.Translation(-Vector(origin)))
    obj.location = origin
    parts.clear()
    return obj


def spar(a, b, r, color, n=8, tip=None, bevel=0):
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    ring = [cos(tau * i / n) * u + sin(tau * i / n) * v for i in range(n)]
    parts.append(
        loft([[p + d * s for d in ring] for p, s in [(a, r), (b, tip or r)]], color, bevel)
    )


def soften(obj, ratio):
    """Erst abrunden, dann die dichten Stellen im Netz vereinfachen."""
    sub = obj.modifiers.new("Rundung", "SUBSURF")
    sub.levels = 1
    obj.modifiers.new("Budget", "DECIMATE").ratio = ratio
    sg.apply_all(obj)
    parts.append(obj)


def stone_ring():
    for i in range(10):
        t = tau * i / 10 + 0.036 * sin(5 * i + 2)
        u = Vector((cos(t), sin(t), 0))
        v = Vector((-sin(t), cos(t), 0))
        p = (0.598 + 0.018 * cos(7 * i)) * u
        h = 0.244 + 0.063 * sin(9 * i)
        rows = []
        for z, r in [(0, 0.75), (0, 1), (0.67, 1), (1, 0.72)]:
            row = []
            for j in range(7):
                a = tau * j / 7
                offset = 0.163 * cos(a) * u + 0.215 * sin(a) * v
                row.append(
                    p
                    + offset * (r + 0.09 * sin(i + j * 8))
                    + Vector((0.025 * z, 0, z * h * (1 + 0.11 * cos(a + i))))
                )
            rows.append(row)
        soften(loft(rows, "stone_dark" if i % 3 == 0 else "stone"), 0.52)
    assemble("stones")


def woodpile():
    for i in range(4):
        t = 0.47 + i * pi / 2
        u = Vector((cos(t), sin(t), 0))
        p = Vector((-0.20 * sin(t), 0.20 * cos(t), 0.105 + 0.163 * (i % 2)))
        a, b = p - u * 0.48, p + u * 0.48
        spar(a, b, 0.103, "wood_dark", 9, 0.091, 0.012)
        for end, s in ((a, -1), (b, 1)):
            spar(end - u * s * 0.01, end + u * s * 0.008, 0.074, "wood", 9)
            spar(end, end + u * s * 0.01, 0.038, "wood_dark", 8)
        spar(
            b - 0.28 * u,
            b - 0.28 * u + Vector((0.048, -0.043, 0.133)),
            0.044,
            "wood_dark",
            6,
            0.031,
        )
    assemble("logs")


def tongue(x, y, z, r, h, lean, color):
    rows = []
    for t, scale in [
        (0, 0.52),
        (0.18, 1),
        (0.41, 0.89),
        (0.72, 0.36),
        (0.9, 0.22),
        (1, 0.022),
    ]:
        dx = lean * (0.32 * sin(t * tau) + t * t)
        rows.append(
            [
                (
                    x + dx + scale * r * cos(tau * i / 8),
                    y + 0.86 * scale * r * sin(tau * i / 8),
                    z + t * h,
                )
                for i in range(8)
            ]
        )
    soften(loft(rows, color), 0.57)


def campfire():
    stone_ring()
    woodpile()
    tongue(0, 0, 0.16, 0.241, 0.80, 0.097, "lantern_glow")
    for j in range(3):
        rows = []
        for i in range(14):
            t = i / 13
            a = tau * j / 3 + 4.8 * t
            r = 0.219 * (1 - t * t) + 0.024
            w = (0.162 + 0.072 * sin(t * 7)) * (1.015 - t) ** 0.58
            rows.append(
                [
                    (
                        (r + 0.53 * w * cos(b)) * cos(a) - w * sin(b) * sin(a) + 0.21 * t * t,
                        (r + 0.53 * w * cos(b)) * sin(a) + w * sin(b) * cos(a),
                        0.164 + t * (0.974 - 0.102 * j),
                    )
                    for b in (k * tau / 8 for k in range(8))
                ]
            )
        parts.append(loft(rows, "fire_glow"))
    assemble("fire", (0, 0, 0.17))
    marker = bpy.data.objects.new("MKR_flame", None)
    marker.location = (0, 0, 0.585)
    bpy.context.collection.objects.link(marker)


if __name__ == "__main__":
    sg.reset()
    campfire()
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
    sg.export("prop_campfire_01")
