import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_flowers_02.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_flowers_01 import flowers
from env_palm_01 import finish

sg.reset()
flowers(2, 0.53, 5)
finish("env_flowers_02", OUTPUT_PATH)
