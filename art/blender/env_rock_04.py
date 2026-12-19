import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_rock_04.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish
from env_rock_01 import rock

sg.reset()
rock(4, (2.76, 1.94, 1.59))
finish("env_rock_04", OUTPUT_PATH)
