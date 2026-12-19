#!/usr/bin/env python3
"""Baut alle 3D-Assets aus den Blender-Skripten in art/blender/ und kopiert
handgemachte .glb aus art/models/ nach game/assets/models/<präfix>/.

Die Blender-Skripte sind die QUELLE der Modelle (von ChatGPT/Codex geschrieben).
Die erzeugten .glb sind Build-Ergebnisse (nicht im Git).

Nutzung:
    python3 tools/build_assets.py              # alles bauen
    python3 tools/build_assets.py prop_barrel_01   # nur bestimmte IDs
Umgebung: BLENDER=/pfad/zu/blender (Standard: "blender" im PATH)
Exit-Code 1, wenn ein Skript fehlschlägt oder kein .glb erzeugt.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = ROOT / "art" / "blender"
HANDMADE = ROOT / "art" / "models"
OUT = ROOT / "game" / "assets" / "models"


def target_for(glb: Path) -> Path:
    prefix = glb.stem.split("_")[0]
    return OUT / prefix / glb.name


def build_script(blender: str, script: Path) -> list[Path]:
    with tempfile.TemporaryDirectory() as tmp:
        env = dict(os.environ, SALTGRAVE_OUT_DIR=tmp)
        res = subprocess.run(
            [blender, "-b", "--factory-startup", "--python-exit-code", "1", "--python", str(script)],
            env=env, capture_output=True, text=True, timeout=600,
        )
        log = (res.stdout + res.stderr).strip().splitlines()
        tail = "\n".join("      " + l for l in log[-15:])
        made = sorted(Path(tmp).glob("*.glb"))
        if res.returncode != 0 or not made:
            print(f"[FEHLER] {script.name} (Exit {res.returncode}, {len(made)} .glb)\n{tail}")
            return []
        out = []
        for g in made:
            dst = target_for(g)
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(g, dst)
            out.append(dst)
        print(f"[OK]     {script.name} -> {', '.join(p.name for p in out)}")
        return out


def main(argv: list[str]) -> int:
    only = set(argv[1:])
    blender = os.environ.get("BLENDER", "blender")
    failed = 0
    scripts = sorted(SCRIPTS.glob("*.py")) if SCRIPTS.exists() else []
    if scripts and shutil.which(blender) is None and not Path(blender).exists():
        print(f"Blender nicht gefunden ('{blender}'). Setze BLENDER=/pfad/zu/blender.")
        return 1
    for s in scripts:
        if only and s.stem not in only:
            continue
        if not build_script(blender, s):
            failed += 1
    for g in sorted(HANDMADE.glob("*.glb")) if HANDMADE.exists() else []:
        if only and g.stem not in only:
            continue
        dst = target_for(g)
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(g, dst)
        print(f"[KOPIE]  {g.name}")
    icons = ROOT / "art" / "icons"
    if icons.exists():
        dst_dir = ROOT / "game" / "assets" / "icons"
        dst_dir.mkdir(parents=True, exist_ok=True)
        for f in sorted(list(icons.glob("*.svg")) + list(icons.glob("*.png"))):
            shutil.copy2(f, dst_dir / f.name)
            print(f"[ICON]   {f.name}")
    print(f"\nFertig. {failed} Fehler.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
