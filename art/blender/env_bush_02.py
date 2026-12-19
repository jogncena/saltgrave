import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_bush_02.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_bush_01 import bush
from env_palm_01 import finish

sg.reset()
bush(2, 0.95, 8)
finish("env_bush_02", OUTPUT_PATH)
