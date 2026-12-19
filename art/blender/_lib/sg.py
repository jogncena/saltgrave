"""Saltgrave-Helfer für Blender-Skripte (Blender 4.x).

In jedem Asset-Skript:
    import sys, pathlib
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "_lib"))
    import sg
    sg.reset()
    ... Modell bauen ...
    sg.export("prop_barrel_01")

Regeln (Art Bible v2): 1 Einheit = 1 m, Vorderseite +Y, Smooth Shading,
nur Materialien M_<palette> (sg.mat("wood")) oder T_<name>.
"""
from __future__ import annotations

import json
import os
from pathlib import Path

import bmesh
import bpy

ROOT = Path(__file__).resolve().parents[3]
PALETTE = {k: v for k, v in json.loads((ROOT / "game/data/palette.json").read_text(encoding="utf-8")).items()
           if not k.startswith("_")}


def reset() -> None:
    """Leere Szene ohne Startwürfel, Kamera, Licht."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def mat(name: str, roughness: float = 0.8):
    """Palettenmaterial M_<name> (wird wiederverwendet)."""
    if name not in PALETTE:
        raise ValueError(f"'{name}' ist keine Palettenfarbe")
    full = "M_" + name
    m = bpy.data.materials.get(full)
    if m:
        return m
    m = bpy.data.materials.new(full)
    m.use_nodes = True
    h = PALETTE[name].lstrip("#")
    rgb = [_srgb_to_linear(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)]
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    if name.endswith("_glow"):
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 3.0
    return m


def assign(obj, material) -> None:
    obj.data.materials.clear()
    obj.data.materials.append(material)


def smooth(obj, bevel: float = 0.0, segments: int = 2) -> None:
    """Weiche Schattierung (+ optional Fase) – kein Klötzchen-Look."""
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = segments
        b.limit_method = "ANGLE"
    obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL").keep_sharp = True
    for p in obj.data.polygons:
        p.use_smooth = True


def apply_all(obj) -> None:
    bpy.context.view_layer.objects.active = obj
    for o in bpy.context.selected_objects:
        o.select_set(False)
    obj.select_set(True)
    for m in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def triangles() -> int:
    total = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        me = o.evaluated_get(dg).to_mesh()
        total += sum(len(p.vertices) - 2 for p in me.polygons)
        o.evaluated_get(dg).to_mesh_clear()
    return total


def export(asset_id: str) -> Path:
    """Exportiert die ganze Szene als <asset_id>.glb nach SALTGRAVE_OUT_DIR (CI) oder art/models."""
    out_dir = Path(os.environ.get("SALTGRAVE_OUT_DIR", ROOT / "art" / "models"))
    out_dir.mkdir(parents=True, exist_ok=True)
    path = out_dir / f"{asset_id}.glb"
    print(f"[saltgrave] {asset_id}: {triangles()} Dreiecke")
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True,
                              export_apply=True, export_animations=True)
    print(f"[saltgrave] exportiert: {path}")
    return path
