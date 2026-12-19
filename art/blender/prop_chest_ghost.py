"""Geistertruhe mit Lichtfugen, Seepocken und Tang."""

import os
import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\prop_chest_ghost.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
import sg

sys.dont_write_bytecode = True
from prop_chest_01 import chest

sg.reset()
chest("ghost")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("prop_chest_ghost")
