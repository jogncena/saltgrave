import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_palm_02.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish, palm

sg.reset()
palm(2, 5.78, (-1.677, 0.356), 9)
finish("env_palm_02", OUTPUT_PATH)
