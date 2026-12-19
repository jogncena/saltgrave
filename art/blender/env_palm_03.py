import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_palm_03.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish, palm

sg.reset()
palm(3, 4.28, (0.591, -0.361), 7)
finish("env_palm_03", OUTPUT_PATH)
