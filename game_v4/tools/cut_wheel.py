"""TASK_41 row 2: the lift's pulley wheel as its own clean piece (art/l1/n/pulley_wheel.png).
The old code used a rectangular REGION of pulley_down.png; the rectangle also held a bit of the wooden post, a leaf and moss, so a hard-edged
box of wood showed round the wheel. Here only the wheel disc (a feathered ellipse) and the rope strip beside it are kept; the box is cut
with soft alpha, never a straight edge. Usage: python tools/cut_wheel.py"""
from PIL import Image, ImageFilter
import numpy as np
src = Image.open("art/l1/n/pulley_down.png").convert("RGBA")
X0, Y0, X1, Y1 = 100, 0, 176, 100                       # (the anchor of the old region, 127.5/45, is at 27.5/45 here)
im = src.crop((X0, Y0, X1, Y1))
w, h = im.size
yy, xx = np.mgrid[0:h, 0:w].astype(float)
cx, cy, rx, ry = 142.0 - X0, 41.0 - Y0, 31.0, 43.0
ell = np.clip(1.0 - (np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2) - 1.0) * 6.0, 0.0, 1.0)
rope = np.clip(np.minimum((xx - (148.0 - X0)) / 3.0, ((172.0 - X0) - xx) / 3.0), 0.0, 1.0)
mask = np.maximum(ell, rope)
a = np.array(im)
a[:, :, 3] = (a[:, :, 3] * mask).astype(np.uint8)
Image.fromarray(a).save("art/l1/n/pulley_wheel.png")
print("ok", im.size)
