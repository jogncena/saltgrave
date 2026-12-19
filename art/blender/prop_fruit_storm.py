import os
import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\prop_fruit_storm.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_fruit_ember import fruit

sg.reset()
fruit("prop_fruit_storm")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("prop_fruit_storm")
