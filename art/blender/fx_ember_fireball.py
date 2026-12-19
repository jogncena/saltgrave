import os
import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\fx_ember_fireball.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from fx_slash_arc_01 import effect

sg.reset()
effect("fx_ember_fireball")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("fx_ember_fireball")
