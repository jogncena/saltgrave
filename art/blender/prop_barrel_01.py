"""prop_barrel_01 – schwimmendes Holzfass (MUSTERLÖSUNG für Asset-Skripte).

Maße: Ø 0,6 m, Höhe 0,9 m · Ursprung: Mitte (es schwimmt) · Budget 100–1.500 Dreiecke
Materialien: M_wood, M_wood_light, M_metal_dark
"""
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "_lib"))
import bpy  # noqa: E402
import sg  # noqa: E402

sg.reset()

# Körper: Zylinder mit bauchiger Mitte
bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.27, depth=0.9, location=(0, 0, 0))
body = bpy.context.object
body.name = "body"
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.subdivide(number_cuts=2)
bpy.ops.object.mode_set(mode="OBJECT")
for v in body.data.vertices:
    bulge = 1.0 + 0.13 * math.cos(v.co.z / 0.45 * math.pi / 2)
    v.co.x *= bulge
    v.co.y *= bulge
sg.assign(body, sg.mat("wood"))
sg.smooth(body, bevel=0.015, segments=1)
sg.apply_all(body)

# Drei Eisenreifen
for i, z in enumerate((-0.32, 0.0, 0.32)):
    r = 0.27 * (1.0 + 0.13 * math.cos(z / 0.45 * math.pi / 2)) + 0.012
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.018, major_segments=16,
                                     minor_segments=4, location=(0, 0, z))
    hoop = bpy.context.object
    hoop.name = f"hoop_{i}"
    sg.assign(hoop, sg.mat("metal_dark"))
    sg.smooth(hoop)

# Eine helle Daube als Akzent
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -0.305, 0))
stave = bpy.context.object
stave.name = "stave_light"
stave.scale = (0.09, 0.02, 0.78)
sg.assign(stave, sg.mat("wood_light"))
sg.smooth(stave, bevel=0.008, segments=1)
sg.apply_all(stave)

sg.export("prop_barrel_01")
