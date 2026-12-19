import os
import pathlib
import sys
from math import cos, pi, sin, tau

import bpy
from mathutils import Vector

OUTPUT_PATH = r"C:\saltgrave\wpn_cutlass_rusty.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_chest_01 import assemble, loft, parts, plank, spar


def marker(name, p):
    obj = bpy.data.objects.new("MKR_" + name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = p
    obj.empty_display_size = 0.035


def curve(path, color, n=8):
    """Querschnitte entlang einer Mittellinie, mit variabler Stärke."""
    rows = []
    for i, (p, r) in enumerate(path):
        axis = (
            Vector(path[min(i + 1, len(path) - 1)][0]) - Vector(path[max(0, i - 1)][0])
        ).normalized()
        v = axis.cross(Vector((1, 0, 0))).normalized()
        u = v.cross(axis)
        rows.append(
            [Vector(p) + r * (u * cos(tau * j / n) + v * sin(tau * j / n)) for j in range(n)]
        )
    parts.append(loft(rows, color))


def band(y, r, w, color="gold", z=0):
    spar((0, y - w / 2, z), (0, y + w / 2, z), r, color, 12, bevel=0.003)


def edge(t, thin):
    return (0.082 if thin else 0.198) * t**2


def sword(thin):
    back = -0.13 if thin else -0.10
    front = 0.87 if thin else 0.75
    guard = 0.115 if thin else 0.086
    width = 0.035 if thin else 0.065
    spar(
        (0, back + 0.01, 0),
        (0, guard, 0),
        0.032,
        "ninja_black" if thin else "wood_dark",
        12,
        bevel=0.004,
    )
    for i in range(7):
        band(
            back + 0.034 + i * (guard - back - 0.057) / 6,
            0.034,
            0.018 if thin else 0.009,
            "ninja_red" if thin else "leather",
        )
    band(back + 0.012, 0.044, 0.024)
    band(guard, 0.085 if thin else 0.109, 0.024, "metal_dark" if thin else "gold")
    band(guard + 0.015, 0.054, 0.023)
    if thin:
        band(guard, 0.088, 0.007)
    else:
        # Gebauchte Korbschale mit drei Streben und Messingknauf.
        for side in (-1, 0, 1):
            curve(
                [
                    (
                        (
                            side * 0.069 * sin(pi * t),
                            back + 0.02 + (guard - back - 0.02) * t,
                            -0.025 - 0.112 * sin(pi * t) ** 0.6,
                        ),
                        0.015 if side else 0.024,
                    )
                    for t in (i / 12 for i in range(13))
                ],
                "gold",
            )
        band(guard - 0.019, 0.075, 0.026, "gold")
    rows = []
    sections = [(i / 20, 0) for i in range(21)]
    if thin:
        for t in (0.385, 0.666, 0.776):
            sections.extend([(t - 0.011, 0), (t, 0.021), (t + 0.011, 0)])
    for t, chip in sorted(sections):
        y = guard + (front - guard) * t
        z = edge(t, thin)
        w = width * (1 + 0.18 * t) * min(1, 0.018 + (1 - t) * 6)
        d = 0.31 * w
        rows.append(
            [
                (x, y, z + h)
                for x, h in [
                    (-d, w * 0.62),
                    (0, w),
                    (d, w * 0.62),
                    (d, -w * 0.22),
                    (0, -w + chip),
                    (-d, -w * 0.22),
                ]
            ]
        )
    blade = loft(rows, "metal", 0.001)
    blade.data.materials.append(sg.mat("foam", 0.24))
    for f in blade.data.polygons:
        if f.normal.z < -0.14:
            f.material_index = 1
    parts.append(blade)
    if not thin:
        for t, h, r in [
            (0.09, 0.013, 0.022),
            (0.143, 0.002, 0.01),
            (0.37, 0.02, 0.014),
            (0.63, 0.012, 0.018),
            (0.686, 0.018, 0.008),
        ]:
            y = guard + (front - guard) * t
            z = edge(t, thin) + h
            for sign in (-1, 1):
                x = sign * width * 0.31 * (1 + 0.18 * t)
                spar((x * 0.92, y, z), (x * 1.07, y, z), r, "hair_red", 6, tip=r * 0.89)
    marker("tip", (0, front, edge(1, thin)))


def pistol():
    curve(
        [
            ((0, y, z), r)
            for y, z, r in [
                (-0.084, -0.127, 0.039),
                (-0.066, -0.071, 0.041),
                (-0.025, 0.007, 0.057),
                (0.039, 0.032, 0.052),
                (0.246, 0.041, 0.035),
            ]
        ],
        "wood",
        12,
    )
    spar((0, -0.091, -0.14), (0, -0.08, -0.113), 0.048, "gold", 12, bevel=0.005)
    spar((0, -0.052, 0.074), (0, 0.322, 0.074), 0.047, "metal_dark", 16, tip=0.056, bevel=0.006)
    for y, r in [(-0.029, 0.056), (0.084, 0.06), (0.23, 0.064), (0.304, 0.068)]:
        band(y, r, 0.024, z=0.074)
    band(0.319, 0.042, 0.007, "ninja_black", 0.074)
    # Hahn, Feuerstein, Schlossplatte und Abzug
    for s in (-1, 1):
        plank((s * 0.047, 0.021, 0.032), (0.018, 0.122, 0.052), "gold", 0.008)
        spar((0, 0.002, 0.048), (s * 0.063, 0.002, 0.048), 0.018, "metal_dark", 10, bevel=0.003)
    spar((0.047, 0.002, 0.048), (0.047, -0.045, 0.16), 0.017, "metal_dark")
    plank((0.047, -0.019, 0.156), (0.045, 0.078, 0.032), "metal_dark")
    plank((0.047, 0.019, 0.157), (0.04, 0.039, 0.022), "stone_light", 0.005)
    curve(
        [
            ((0, y, z), 0.01)
            for y, z in [
                (-0.03, -0.034),
                (0.003, -0.069),
                (0.068, -0.066),
                (0.085, -0.04),
                (0.09, 0.005),
            ]
        ],
        "gold",
    )
    spar((0, 0.013, 0.004), (0, 0.04, -0.042), 0.012, "metal_dark", 8, 0.006)
    marker("muzzle", (0, 0.323, 0.074))


def bow():
    for s, length in [(-1, 0.52), (1, 0.68)]:
        path = [
            ((0, y, s * t * length), r)
            for t, y, r in [
                (0, 0, 0.026),
                (0.19, 0.012, 0.038),
                (0.39, 0.008, 0.044),
                (0.62, -0.058, 0.031),
                (0.78, -0.139, 0.021),
                (0.9, -0.173, 0.017),
                (1, -0.143, 0.009),
            ]
        ]
        curve(path, "wood_dark", 10)
        curve([((x, y + r * 0.75, z), r * 0.42) for (x, y, z), r in path], "wood_light")
        spar(path[-2][0], path[-1][0], 0.021, "gold", 8, 0.01)
        spar((0, 0, 0.104 * s), (0, 0, 0.12 * s), 0.041, "gold", 12, bevel=0.003)
    for i in range(-4, 5):
        spar(
            (0, 0, i * 0.022 - 0.011), (0, 0, i * 0.022 + 0.01), 0.035, "ninja_red", 12, bevel=0.003
        )
    spar((0, -0.173, -0.468), (0, -0.173, 0.612), 0.004, "rope")
    marker("tip", (0, -0.143, 0.68))
    marker("muzzle", (0, 0.042, 0))


def focus(staff):
    scale = 1 if staff else 0.49
    back, front = (-0.71, 0.99) if staff else (-0.117, 0.333)
    base = front - 0.355 * scale

    def trunk(t):
        return Vector(
            (0.018 * scale * sin(10 * t), back + t * (base - back), 0.028 * scale * sin(14 * t))
        )

    curve(
        [(trunk(i / 20), scale * (0.056 + 0.014 * cos(5 * i / 4))) for i in range(21)],
        "wood_dark" if staff else "wood",
        10,
    )
    for i in range(3):
        path = []
        for j in range(22):
            t = j / 21
            a = i * tau / 3 + 6 * t
            r = (0.047 + 0.092 * min(1, t**8)) * scale
            path.append(
                (trunk(t) + Vector((r * cos(a), 0, r * sin(a))), scale * (0.018 + 0.016 * t))
            )
        for j in range(1, 7):
            t = j / 6
            r = scale * (0.14 - 0.091 * t * t)
            path.append(
                (
                    (r * cos(a + t), base + scale * t * (0.226 + 0.031 * i), r * sin(a + t)),
                    scale * (0.036 - 0.034 * t),
                )
            )
        curve(path, "wood" if staff else "wood_light", 6)
    for y in (-0.084, 0.082, base - 0.037 * scale):
        band(y if staff else y * 0.76, 0.084 * scale, 0.033 * scale)
    spar(
        (0, base - 0.05 * scale, 0),
        (0, base + 0.03 * scale, 0),
        0.085 * scale,
        "gold",
        10,
        0.143 * scale,
        0.004,
    )
    color = "fire_glow" if staff else "magic_glow"
    curve(
        [
            ((0, base + h * scale, 0), scale * r)
            for h, r in [(0, 0.048), (0.098, 0.121), (0.213, 0.116), (0.355, 0.002)]
        ],
        color,
        7,
    )
    marker("muzzle", (0, front, 0))
    marker("tip", (0, front, 0))


def weapon(key):
    sg.mat("gold", 0.32)
    sg.mat("metal", 0.22)
    if "pistol" in key:
        pistol()
    elif "bow" in key:
        bow()
    elif "wand" in key or "staff" in key:
        focus("staff" in key)
    else:
        sword("katana" in key)
    mesh = assemble(key).data
    # Schräg stehende Querschnitte am Griffende verlängern die Hölzer leicht.
    if "wand" in key or "staff" in key:
        length = 1.7 if "staff" in key else 0.45
        y = [v.co.y for v in mesh.vertices]
        factor = length / (max(y) - min(y))
        for v in mesh.vertices:
            v.co.y *= factor
        for obj in bpy.context.scene.objects:
            if obj.type == "EMPTY":
                obj.location.y *= factor


if __name__ == "__main__":
    sg.reset()
    weapon("wpn_cutlass_rusty")
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
    sg.export("wpn_cutlass_rusty")
