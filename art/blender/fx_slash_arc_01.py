import os
import pathlib
import sys
from itertools import pairwise
from math import cos, pi, sin, tau

import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\fx_slash_arc_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_chest_01 import assemble, loft, parts, spar

WHITE = "foam"
X, Y, Z = [Vector(v) for v in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]]


def radial(a):
    return cos(a) * X + sin(a) * Y


def strip(sample, steps=14, n=6):
    """Jede Station beschreibt Mittelpunkt und beide Halbachsen eines Bandes."""
    rows = []
    for j in range(steps + 1):
        p, u, v = sample(j / steps)
        rows.append([p + cos(tau * k / n) * u + sin(tau * k / n) * v for k in range(n)])
    parts.append(loft(rows, WHITE))


def ball(p, r, n=12):
    def section(t):
        a = (t - 0.5) * 3.08
        return p + Z * r * sin(a), X * r * cos(a), Y * r * cos(a)

    strip(section, 8, n)


def slash(version):
    heavy = version == 3
    rot = Matrix.Rotation((version - 1) * pi / 4, 3, "Y")

    def stroke(t):
        a = 0.03 + 3.09 * t
        width = (0.155, 0.109, 0.31)[version - 1] * (0.018 + sin(pi * t) ** 0.52 * (1.55 - t))
        radius = 1.5 if heavy else 1.2
        if strand:
            width *= 0.127
            radius -= 0.19 * strand * (1.9 - t)
            a += 0.09 * strand
        ray = rot @ radial(a)
        return (radius - width) * ray, width * ray, rot @ Z * width * 0.17

    for strand in range(3 if heavy else 1):
        strip(stroke, 32, 6)


def star():
    contour = []
    for i, r in enumerate([0.36, 0.16, 0.23, 0.325, 0.18, 0.27, 0.15]):
        for j, w in enumerate([r, 0.084]):
            a = tau * (i + 0.5 * j) / 7
            contour.append(w * (cos(a) * X + sin(a) * Z))
    parts.append(
        loft(
            [[p * s + Y * y for p in contour] for s, y in [(0.78, -0.012), (1, 0), (0.78, 0.012)]],
            WHITE,
            0.003,
        )
    )


def cloud(version):
    count = version + 2
    for i in range(count):
        a = tau * i / count
        ball(
            (0.125 + 0.04 * version) * radial(a) + Z * 0.085 * sin(2 * a + 0.5),
            0.155 + 0.026 * version + 0.034 * cos(a),
            12,
        )


def flame(version):
    def tongue(t):
        r = 0.007 + 0.224 * (1 - t) ** 0.74
        p = Z * (t - 0.5) + X * (0.143 * sin(5 * t + version) + 0.18 * t) + Y * 0.099 * sin(6 * t)
        return p, r * radial(t * 2), 0.53 * r * radial(t * 2 + pi / 2)

    strip(tongue, 19, 10)


def ring(radius, width, axis, segments):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=radius, minor_radius=width, major_segments=segments, minor_segments=6
    )
    obj = bpy.context.object
    obj.rotation_euler = axis
    sg.assign(obj, sg.mat(WHITE))
    sg.smooth(obj)
    sg.apply_all(obj)
    parts.append(obj)


def glyphs():
    ring(0.974, 0.026, (0, 0, 0), 34)
    ring(0.631, 0.021, (0, 0, 0), 30)
    # Acht Siegel im 3×3-Raster, vom Kiel bis zur geteilten Welle.
    for i, lines in enumerate(["1735", "24628", "183", "02846", "273", "0652", "1627", "04628"]):

        def point(k, i=i):
            a = tau * i / 8
            return radial(a) * (0.8 + 0.104 * (k // 3 - 1)) + radial(a + pi / 2) * (
                0.091 * (k % 3 - 1)
            )

        for a, b in pairwise(lines):
            spar(point(int(a)), point(int(b)), 0.021, WHITE, 6)


def projectile(ghost):
    center = Y * (0.37 if ghost else 0.29)
    ball(center, 0.23 if ghost else 0.32, 16)

    def tail(t):
        a = tau * (i % 3) / 3 + (pi / 3 if i >= 3 else 0) + t * (2 if ghost else 4.7)
        side = cos(a) * X + sin(a) * Z
        tangent = sin(a) * X - cos(a) * Z
        length = 0.97 if ghost else (1.05 if i < 3 else 0.67)
        off = (0.08 + 0.063 * sin(t * 5)) if ghost else 0.31 * (1.03 - t * t * 0.84)
        p = center - Y * (length * t) + off * side
        if ghost:
            p += Z * 0.105 * sin(8 * t) + X * 0.13 * sin(5 * t)
        w = (0.14 if ghost else (0.152 if i < 3 else 0.081)) * (1.027 - t) ** 0.8
        return p, tangent * w, side * w * 0.67

    count = 3 if ghost else 6
    for i in range(count):
        strip(tail, 15, 6)


def sun():
    ball(Vector(), 0.57, 14)
    for i in range(12):
        d = radial(tau * i / 12)
        spar(d * 0.49, d * (1 if i % 2 else 0.82), 0.12, WHITE, 8, 0.005)
    for sign in (-1, 1):
        ring(0.76, 0.029, (sign * 0.73, 0.15, 0), 30)


def surf(version):
    def jet(t):
        a = tau * i / 7 + 0.42 * version
        d = radial(a)
        h = 2 - 0.19 * ((3 * i + version) % 5)
        p = d * (0.055 + (0.45 + i * 0.085) * t * t) + Z * (h * (1.52 * t - 0.52 * t * t) - 1)
        w = (0.05 + 0.096 * t + 0.049 * sin(8 * t)) * (0.08 + min(1, (1 - t) ** 0.4 * 2.7))
        return p, radial(a + pi / 2) * w, (d - t * Z) * w * 0.61

    for i in range(7):
        strip(jet, 12, 6)
        if i % 2:
            ball(jet(1)[0] + 0.18 * radial(tau * i / 7 + 0.42 * version) + Z * 0.108, 0.063, 8)


def effect(key):
    v = int(key[-1]) if key[-1].isdigit() else 0
    if "arc" in key:
        slash(v)
    elif "muzzle" in key:
        star()
    elif "smoke" in key:
        cloud(v)
    elif "tongue" in key:
        flame(v)
    elif "shockwave" in key:
        ring(0.84, 0.16, (0, 0, 0), 64)
        for vert in parts[-1].data.vertices:
            vert.co.z *= 1.01 - vert.co.xy.length
    elif "rune" in key:
        glyphs()
    elif "sunorb" in key:
        sun()
    elif "splash" in key:
        surf(v)
    else:
        projectile("ghost" in key)
    mesh = assemble(key).data
    # Der Schlag folgt einem Kreis um die Hand. Dessen Mitte ist der Drehpunkt.
    if "arc" not in key:
        mid = Vector(
            [
                (max(v.co[i] for v in mesh.vertices) + min(v.co[i] for v in mesh.vertices)) / 2
                for i in range(3)
            ]
        )
        mesh.transform(Matrix.Translation(-mid))


if __name__ == "__main__":
    sg.reset()
    effect("fx_slash_arc_01")
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
    sg.export("fx_slash_arc_01")
