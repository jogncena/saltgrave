import os
import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_house_medieval_03.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_house_medieval_01 import build

sg.reset()
build("env_house_medieval_03")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("env_house_medieval_03")
