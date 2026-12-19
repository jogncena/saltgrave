import os
import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\wpn_pistol_flintlock.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from wpn_cutlass_rusty import weapon

sg.reset()
weapon("wpn_pistol_flintlock")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("wpn_pistol_flintlock")
