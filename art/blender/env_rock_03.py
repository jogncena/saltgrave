import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_rock_03.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish
from env_rock_01 import rock

sg.reset()
rock(3, (1.23, 1.58, 2.54))
finish("env_rock_03", OUTPUT_PATH)
