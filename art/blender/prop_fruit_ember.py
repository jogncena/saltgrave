import os
import pathlib
import sys
from math import cos, pi, sin, tau

from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\prop_fruit_ember.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import itertools

import sg
from prop_chest_01 import assemble, loft, parts, spar

Z = Vector((0, 0, 1))


def ray(a):
    return Vector((cos(a), sin(a), 0))


def skin(a, b, offset=0):
    return (0.109 + offset) * cos(b) * ray(a) + (0.103 + (0.103 + offset) * sin(b)) * Z


def leaf():
    rows = []
    for j in range(9):
        t = j / 8
        center = Vector(
            (-0.006 - 0.093 * t, 0.007 + 0.015 * t, 0.192 + 0.057 * t + 0.021 * sin(t * pi))
        )
        w = 0.002 + 0.031 * sin(pi * t) ** 0.86
        rows.append(
            [center + Vector((0, y * w, z * w)) for y, z in [(-1, 0), (0, 0.73), (1, 0), (0, 0.27)]]
        )
    obj = loft(rows, "leaf", 0.0012)
    obj.data.materials.append(sg.mat("grass"))
    for p in obj.data.polygons:
        if p.normal.z < 0.15:
            p.material_index = 1
    parts.append(obj)


def stalk(storm):
    if storm:
        path = [
            (0, 0, 0.184),
            (-0.012, 0, 0.26),
            (0.027, 0, 0.249),
            (0.006, 0, 0.29),
            (0.046, 0, 0.267),
        ]
        for a, b in itertools.pairwise(path):
            spar(a, b, 0.011, "gold", 8, 0.008, 0.001)
    else:
        rows = []
        path = [
            Vector((x, 0, z))
            for x, z in [
                (0, 0.186),
                (0.006, 0.21),
                (0.03, 0.224),
                (0.044, 0.239),
                (0.043, 0.258),
                (0.026, 0.27),
                (0.009, 0.263),
                (0.004, 0.25),
            ]
        ]
        for j, p in enumerate(path):
            d = (path[min(j + 1, len(path) - 1)] - path[max(0, j - 1)]).normalized()
            u = Vector((0, 1, 0))
            v = d.cross(u)
            rows.append(
                [
                    p + (u * cos(tau * i / 8) + v * sin(tau * i / 8)) * (0.013 - 0.0008 * j)
                    for i in range(8)
                ]
            )
        parts.append(loft(rows, "gold"))
    leaf()


def vein(points, width):
    rows = []
    for j, (a, b) in enumerate(points):
        r = width * (0.32 if j == len(points) - 1 else 1)
        p = skin(a, b)
        u = ray(a + pi / 2) * r
        v = (cos(b) * ray(a) + sin(b) * Z) * (0.0033 if r > 0.002 else 0.002)
        rows.append([p + u, p + v, p - u, p - v])
    parts.append(loft(rows, "fire_glow"))


def ember():
    for i in range(6):
        a = tau * i / 6
        line = [(a + 0.156 * sin(2.5 * j + i), 1.31 - j * 0.23) for j in range(12)]
        vein(line, 0.0057)
        for k in (3, 7):
            x, y = line[k]
            vein(
                [(x, y), (x + 0.25, y - 0.043), (x + 0.37, y - 0.21), (x + 0.56, y - 0.24)], 0.0037
            )


def frost():
    for i in range(9):
        a = tau * i / 9
        b = 0.62 * sin(i * 3.6) + 0.28
        p = skin(a, b, -0.014)
        u = ray(a + pi / 2)
        d = ray(a) * 0.59 + Z * 0.81
        v = u.cross(d)
        rows = []
        for t, r in [(0, 0.012), (0.037, 0.017), (0.054 + 0.013 * cos(i), 0.0008)]:
            rows.append(
                [p + d * t + r * (u * cos(j * tau / 5) + v * sin(j * tau / 5)) for j in range(5)]
            )
        parts.append(loft(rows, "foam" if i % 3 else "sea_light", 0.0008))


def storm():
    # Überlappende Reihen handbreiter, nach unten spitz zulaufender Schuppen.
    for i in range(5):
        count = 9 if i in (0, 4) else 12
        for j in range(count):
            a = tau * (j + 0.5 * (i % 2)) / count
            b = -0.81 + 0.418 * i
            rows = []
            for h, w, d in [
                (-0.32, 0.014, 0.006),
                (-0.142, 0.232, 0.008),
                (0.076, 0.257, 0.006),
                (0.239, 0.127, -0.002),
            ]:
                rows.append(
                    [
                        skin(a + x * tau / count * w * 2, b + h, d + z)
                        for x, z in [(-1, -0.005), (0, 0.002), (1, -0.005), (0, -0.013)]
                    ]
                )
            parts.append(loft(rows, "mage_purple"))


def fruit(key):
    ice = "frost" in key
    violet = "storm" in key
    color = "sea_light" if ice else "mage_dark" if violet else "pirate_red"
    sg.mat(color, 0.23)
    sg.mat("gold", 0.31)
    n = 11 if ice else 20
    rows = []
    for j in range(11):
        b = pi * (j / 10 - 0.5) * 0.98
        rows.append([skin(tau * (i + (0.5 * (j % 2) if ice else 0)) / n, b) for i in range(n)])
    obj = loft(rows, color)
    if ice:
        obj.modifiers.new("Kristall", "TRIANGULATE")
        sg.apply_all(obj)
        obj.data.materials.append(sg.mat("foam", 0.21))
        for p in obj.data.polygons:
            p.use_smooth = False
            if p.index % 11 in (2, 7) or p.normal.z > 0.89:
                p.material_index = 1
    parts.append(obj)
    if ice:
        frost()
    elif violet:
        storm()
    else:
        ember()
    stalk(violet)
    mesh = assemble(key).data
    mesh.transform(Matrix.Translation(-Z * min(v.co.z for v in mesh.vertices)))


if __name__ == "__main__":
    sg.reset()
    fruit("prop_fruit_ember")
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
    sg.export("prop_fruit_ember")
