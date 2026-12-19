import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_tree_pine_02.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish
from env_tree_pine_01 import pine

sg.reset()
pine(8.13, 4, 0.65)
finish("env_tree_pine_02", OUTPUT_PATH)
