import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_tree_jungle_02.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish
from env_tree_jungle_01 import tree_jungle

sg.reset()
tree_jungle(2, 8.44, 5)
finish("env_tree_jungle_02", OUTPUT_PATH)
