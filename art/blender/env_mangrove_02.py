import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_mangrove_02.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_mangrove_01 import mangrove
from env_palm_01 import finish

sg.reset()
mangrove(2, 4.58, 8)
finish("env_mangrove_02", OUTPUT_PATH)
