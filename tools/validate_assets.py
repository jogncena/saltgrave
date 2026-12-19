#!/usr/bin/env python3
"""Saltgrave Asset-Check: prüft .glb-Lieferungen gegen die Art Bible.

Nutzung:
    python3 tools/validate_assets.py art/incoming/            # Ordner
    python3 tools/validate_assets.py art/incoming/shp_rowboat.glb

Prüft: Dateiname, Dreiecks-Budget, Materialnamen (M_<palette> oder T_<name>, max. 8),
Pflicht-Unterobjekte, grobe Maße. Ohne externe Abhängigkeiten.
Exit-Code 1, wenn mindestens ein Asset durchfällt.
"""
from __future__ import annotations

import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PALETTE = {k for k in json.loads((ROOT / "game/data/palette.json").read_text(encoding="utf-8")) if not k.startswith("_")}

NAME_RE = re.compile(r"^(chr|clo|shp|wpn|env|prop|fx)_[a-z0-9_]+\.glb$")

# (min, max) Dreiecke je Präfix; spezielle IDs überschreiben das
# Art Bible v2 (weicher Stil, mittlere Polygonzahl)
BUDGET = {
    "chr": (300, 9000), "clo": (300, 4000), "wpn": (300, 2500), "prop": (100, 4000),
    "env": (200, 15000), "fx": (20, 3000), "shp": (1500, 45000),
}
BUDGET_ID = {
    "shp_rowboat": (1500, 5000), "shp_sloop": (6000, 20000), "shp_ghost_sloop": (6000, 20000),
    "prop_chest_01": (500, 4000), "prop_barrel_01": (100, 1500), "prop_campfire_01": (500, 4000),
}
BUDGET_PREFIX_ID = {"chr_body": (4000, 9000)}
# grobe erwartete Größe (längste Kante in m)
SIZE_ID = {
    "shp_rowboat": (3.0, 4.6), "shp_sloop": (10.0, 18.0), "shp_ghost_sloop": (10.0, 20.0),
    "prop_chest_01": (0.8, 1.3), "prop_barrel_01": (0.7, 1.1), "prop_campfire_01": (1.0, 4.0),
}
SIZE_PREFIX = {"chr_body": (1.5, 2.1), "wpn": (0.2, 2.2), "prop": (0.1, 6.0), "env": (0.3, 80.0)}
REQUIRED = {
    "shp_rowboat": ["oar_L", "oar_R"],
    "shp_sloop": ["hull", "mast_1", "sail_main", "helm"],
    "prop_chest_01": ["lid"],
    "prop_campfire_01": ["fire"],
    "shp_ghost_sloop": ["hull", "mast_1", "sail_main", "helm"],
}
MAX_MATERIALS = 8
# Objekte, deren Ursprung in der Mitte liegt (schwimmen/rollen)
ORIGIN_CENTER = {"prop_barrel_01"}


def read_glb(path: Path) -> tuple[dict, bytes]:
    data = path.read_bytes()
    magic, version, _length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError("keine gültige glTF-2.0-Binary (.glb)")
    off = 12
    gltf, binary = None, b""
    while off < len(data):
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            gltf = json.loads(chunk.decode("utf-8"))
        elif ctype == 0x004E4942:
            binary = chunk
        off += 8 + clen
    if gltf is None:
        raise ValueError("JSON-Teil fehlt")
    return gltf, binary


def _mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def _node_matrix(n: dict):
    if "matrix" in n:
        m = n["matrix"]
        return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    t = n.get("translation", [0, 0, 0])
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    s = n.get("scale", [1, 1, 1])
    r = [
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ]
    return [
        [r[0][0] * s[0], r[0][1] * s[1], r[0][2] * s[2], t[0]],
        [r[1][0] * s[0], r[1][1] * s[1], r[1][2] * s[2], t[1]],
        [r[2][0] * s[0], r[2][1] * s[1], r[2][2] * s[2], t[2]],
        [0, 0, 0, 1],
    ]


def analyse(gltf: dict) -> dict:
    acc = gltf.get("accessors", [])
    meshes = gltf.get("meshes", [])
    nodes = gltf.get("nodes", [])
    tris_per_mesh = []
    for m in meshes:
        t = 0
        for p in m.get("primitives", []):
            if p.get("mode", 4) != 4:
                continue
            if "indices" in p:
                t += acc[p["indices"]]["count"] // 3
            else:
                t += acc[p["attributes"]["POSITION"]]["count"] // 3
        tris_per_mesh.append(t)

    # Szene durchlaufen: Dreiecke je Instanz + Weltgrenzen aus Accessor-min/max
    lo = [float("inf")] * 3
    hi = [float("-inf")] * 3
    total = 0
    scene = gltf.get("scenes", [{}])[gltf.get("scene", 0)] if gltf.get("scenes") else {"nodes": list(range(len(nodes)))}

    def walk(idx: int, parent):
        nonlocal total
        n = nodes[idx]
        m = _mat_mul(parent, _node_matrix(n))
        if "mesh" in n:
            total += tris_per_mesh[n["mesh"]]
            for p in meshes[n["mesh"]].get("primitives", []):
                a = acc[p["attributes"]["POSITION"]]
                if "min" in a and "max" in a:
                    for cx in (a["min"][0], a["max"][0]):
                        for cy in (a["min"][1], a["max"][1]):
                            for cz in (a["min"][2], a["max"][2]):
                                v = [sum(m[r][c] * (cx, cy, cz, 1)[c] for c in range(4)) for r in range(3)]
                                for i in range(3):
                                    lo[i] = min(lo[i], v[i])
                                    hi[i] = max(hi[i], v[i])
        for c in n.get("children", []):
            walk(c, m)

    ident = [[1 if i == j else 0 for j in range(4)] for i in range(4)]
    for r in scene.get("nodes", []):
        walk(r, ident)
    size = [hi[i] - lo[i] for i in range(3)] if total else [0, 0, 0]
    return {
        "tris": total,
        "materials": [m.get("name", "") for m in gltf.get("materials", [])],
        "node_names": [n.get("name", "") for n in nodes],
        "size": size,
        "min": lo,
        "animations": [a.get("name", "") for a in gltf.get("animations", [])],
    }


def check(path: Path) -> tuple[list[str], dict | None]:
    problems: list[str] = []
    name = path.name
    if not NAME_RE.match(name):
        problems.append(f"Dateiname '{name}' entspricht nicht <präfix>_<name>.glb (nur a-z, 0-9, _)")
    asset_id = path.stem
    prefix = asset_id.split("_")[0]
    try:
        gltf, _ = read_glb(path)
    except Exception as e:  # noqa: BLE001
        return [f"Datei nicht lesbar: {e}"], None
    info = analyse(gltf)

    budget = BUDGET.get(prefix, (1, 50000))
    for pre, b in BUDGET_PREFIX_ID.items():
        if asset_id.startswith(pre):
            budget = b
    lo, hi = BUDGET_ID.get(asset_id, budget)
    if not lo <= info["tris"] <= hi:
        problems.append(f"{info['tris']} Dreiecke – Budget {lo}–{hi}")

    mats = info["materials"]
    if len(mats) > MAX_MATERIALS:
        problems.append(f"{len(mats)} Materialien – maximal {MAX_MATERIALS}")
    def ok_mat(m: str) -> bool:
        base = m.split(".")[0]
        return (base.startswith("M_") and base[2:] in PALETTE) or (base.startswith("T_") and len(base) > 2)
    bad = sorted({m for m in mats if not ok_mat(m)})
    if bad:
        shown = ", ".join(f"'{m}'" for m in bad[:5]) + (f" (+{len(bad) - 5} weitere)" if len(bad) > 5 else "")
        problems.append(f"Material {shown} nicht erlaubt – nur M_<palette> (z. B. M_wood_dark) oder T_<name> mit Textur")

    if prefix == "wpn" and not any(x in info["node_names"] for x in ("MKR_tip", "MKR_muzzle")):
        problems.append("Waffe braucht Marker MKR_tip (Klingenspitze) oder MKR_muzzle (Mündung/Stabspitze)")
    for req in REQUIRED.get(asset_id, []):
        if req not in info["node_names"]:
            problems.append(f"Pflicht-Objekt '{req}' fehlt")

    longest = max(info["size"]) if info["size"] else 0
    rng = SIZE_ID.get(asset_id, SIZE_PREFIX.get("chr_body" if asset_id.startswith("chr_body") else prefix))
    if rng and not rng[0] <= longest <= rng[1]:
        problems.append(f"Größe {longest:.2f} m (längste Kante) – erwartet {rng[0]}–{rng[1]} m. Maßstab 1 Einheit = 1 m?")

    if (asset_id.startswith("chr_body") or prefix in ("prop", "env")) and asset_id not in ORIGIN_CENTER and info["tris"] and abs(info["min"][1]) > 0.35:
        problems.append(f"Ursprung nicht am Boden (tiefster Punkt liegt bei y={info['min'][1]:.2f} m)")

    if asset_id.startswith("chr_body") or prefix == "clo":
        if not any(n == "Armature" or n.startswith("Armature") for n in info["node_names"]) and not gltf.get("skins"):
            problems.append("Skelett 'Armature' fehlt (Figuren und Kleidung müssen auf das gemeinsame Skelett gewichtet sein)")
    if asset_id.startswith("chr_body"):
        needed = {"idle", "walk", "run", "swim", "row", "sit_campfire"}
        have = set(info["animations"])
        if not needed <= have:
            problems.append(f"Animationen fehlen: {', '.join(sorted(needed - have))}")
    return problems, info


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    files: list[Path] = []
    for a in argv[1:]:
        p = Path(a)
        files += sorted(p.rglob("*.glb")) if p.is_dir() else [p]
    if not files:
        print("Keine .glb-Dateien gefunden.")
        return 0
    failed = 0
    for f in files:
        problems, info = check(f)
        status = "OK " if not problems else "NEIN"
        extra = ""
        if info:
            s = info["size"]
            extra = f"  ({info['tris']} Dreiecke, {s[0]:.2f}×{s[1]:.2f}×{s[2]:.2f} m, {len(info['materials'])} Mat.)"
        print(f"[{status}] {f.name}{extra}")
        for pr in problems:
            print(f"        - {pr}")
        failed += bool(problems)
    print(f"\n{len(files) - failed}/{len(files)} Assets bestanden.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
