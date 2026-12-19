"""Strandpalme und gemeinsame Formen für das Natur-Kit. Boden z = 0."""

import os
import pathlib
import sys
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\env_palm_01.glb"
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
        obj.modifiers["Bevel"].angle_limit = 0.48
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


UP = Vector((0, 0, 1))


def radial(angle):
    return Vector((cos(angle), sin(angle), 0))


def organic(rows, color, ratio):
    obj = loft(rows, color)
    if ratio:
        obj.modifiers.new("Rundung", "SUBSURF").levels = 1
        obj.modifiers.new("Budget", "DECIMATE").ratio = ratio
        sg.apply_all(obj)
    parts.append(obj)


def limb(points, radii, color="wood", sides=7, ratio=0.51):
    """Querschnitte mit dem Ast mitdrehen, auch am Bogen der Stelzwurzeln."""
    path = list(map(Vector, points))
    rows = []
    u = Vector((1, 0, 0))
    for j, (p, r) in enumerate(zip(path, radii, strict=True)):
        tangent = (path[min(j + 1, len(path) - 1)] - path[max(j - 1, 0)]).normalized()
        v = tangent.cross(u)
        if v.length < 0.001:
            v = tangent.orthogonal()
        v.normalize()
        u = v.cross(tangent)
        rows.append(
            [p + r * (cos(i * tau / sides) * u + sin(i * tau / sides) * v) for i in range(sides)]
        )
    organic(rows, color, ratio)


def forked_trunk(nodes, edges):
    """Skin erzeugt eine durchgehende Rinde an den Gabelungen."""
    mesh = bpy.data.meshes.new("Stamm")
    mesh.from_pydata([p for p, r in nodes], edges, [])
    obj = bpy.data.objects.new("Stamm", mesh)
    bpy.context.collection.objects.link(obj)
    sg.assign(obj, sg.mat("wood"))
    skin = obj.modifiers.new("Rinde", "SKIN")
    skin.use_smooth_shade = True
    for i, (_, r) in enumerate(nodes):
        v = mesh.skin_vertices[0].data[i]
        v.radius = (r, r)
        v.use_root = i == 0
    obj.modifiers.new("Rundung", "SUBSURF").levels = 1
    obj.modifiers.new("Budget", "DECIMATE").ratio = 0.54
    sg.apply_all(obj)
    parts.append(obj)


def crown(center, size, color, phase=0, ratio=0.57):
    x, y, z = center
    w, d, h = size
    rows = []
    for level, radius in [(-1, 0.37), (-0.55, 1), (0.34, 1.119), (0.921, 0.596), (1.06, 0.21)]:
        row = []
        for i in range(8):
            a = phase + i * tau / 8
            f = radius * (1 + 0.181 * sin(i * 7.966 + phase))
            row.append(
                (
                    x + w * f * cos(a),
                    y + d * f * sin(a),
                    z + h * (level + 0.177 * sin(a * 3 + phase)),
                )
            )
        rows.append(row)
    organic(rows, color, ratio)


def leaf(base, angle, length, width, rise, arch, color, split=False):
    """Gewölbtes Blatt mit Mittelrippe und optional eingeschnittenem Rand."""
    along = radial(angle)
    across = UP.cross(along)
    rows = []
    steps = 12 if split else 6
    for i in range(steps + 1):
        t = i / steps
        p = Vector(base) + t * length * along + (t * rise + sin(pi * t) * arch) * UP
        p += width * 0.3 * t * t * across * sin(angle * 5)
        w = width * (0.026 + 0.974 * sin(pi * t) ** 0.62)
        # Die Einschnitte beider Blatthälften sind gegeneinander versetzt.
        left = 0.33 if split and i in (4, 7, 9) else 1
        right = 0.42 if split and i in (3, 6, 9) else 1
        rows.append(
            [
                p + across * w * u + UP * w * v
                for u, v in [
                    (-left, -0.09),
                    (-0.25, 0.126),
                    (0, 0.19),
                    (0.31, 0.132),
                    (right, -0.16),
                    (0, -0.074),
                ]
            ]
        )
    organic(rows, color, 0)


def finish(asset_id, path):
    name = asset_id[4:-3]
    obj = assemble(name)
    # Der Teil unterhalb der Bodenlinie wird beim Skalieren separat behandelt.
    low = min(v.co.z for v in obj.data.vertices)
    if low >= 0:
        raise ValueError(f"{asset_id}: Wurzel fehlt")
    for v in obj.data.vertices:
        if v.co.z < 0:
            v.co.z *= -0.30 / low
    obj.data.update()
    if not 200 <= sg.triangles() <= 3000:
        raise ValueError(f"{asset_id}: {sg.triangles()} Dreiecke")
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(path).parent))
    sg.export(asset_id)


def palm(variant, height, lean, fronds):
    # Der Stamm folgt einer S-Kurve. Überlappende Ansatzringe fangen Licht.
    bend = Vector((*lean, 0))

    def stem(t):
        sway = (0.18 if variant == 2 else -0.293) * sin(t * pi * 1.14)
        return UP * (t * (height - 1.11)) + bend * (t + sway) + Vector((0, 0.176 * sin(t * tau), 0))

    path = [stem(i / 10) for i in range(11)]
    limb(
        [-0.32 * UP] + path,
        [0.342, 0.363, 0.25, 0.194, 0.166, 0.147, 0.152, 0.145, 0.131, 0.148, 0.156, 0.223],
        "wood",
        9,
        0.58,
    )
    for i in range(8):
        t = 0.14 + i * 0.10
        r = 0.241 - 0.09 * t
        limb(
            [stem(t - 0.014), stem(t), stem(t + 0.009)], [r * 0.89, r * 1.043, r], "wood_dark", 9, 0
        )
    top = path[-1]
    for i in range(fronds):
        a = i * tau / fronds + 0.667 * variant
        leaf(
            top,
            a,
            (2.22, 2.45, 1.84)[variant - 1] + 0.193 * cos(i * 7),
            0.52 + 0.065 * sin(i),
            (-0.57, -1.23, -0.226)[variant - 1] + 0.441 * sin(i * 4),
            0.809,
            "jungle" if i % 2 else "grass",
            True,
        )
    for i in range(5):
        leaf(
            top,
            i * tau / 5 + variant,
            1.435 + 0.12 * cos(i),
            0.398,
            0.285 + 0.264 * sin(i * 2),
            0.843,
            "grass" if i % 2 else "leaf",
            False,
        )
    for i in range(3):
        crown(
            top + 0.179 * radial(i * tau / 3) - 0.157 * UP,
            (0.189, 0.181, 0.222),
            "wood_dark",
            i,
            0.32,
        )


if __name__ == "__main__":
    sg.reset()
    palm(1, 4.91, (1.135, 0.24), 8)
    finish("env_palm_01", OUTPUT_PATH)
