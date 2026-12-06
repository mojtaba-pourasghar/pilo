#!/usr/bin/env python3
"""Contact sheet of the screenshots in a folder: python3 contact.py <folder> <out.jpg> [cols] [width]"""
import sys, os
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 3
tw = int(sys.argv[4]) if len(sys.argv) > 4 else 640
files = sorted(f for f in os.listdir(d) if f.lower().endswith(".png"))
ims = [Image.open(os.path.join(d, f)).convert("RGB") for f in files]
if not ims:
    sys.exit("no images")
th = int(tw * ims[0].height / ims[0].width)
rows = (len(ims) + cols - 1) // cols
sheet = Image.new("RGB", (cols * tw, rows * (th + 22)), (20, 24, 32))
dr = ImageDraw.Draw(sheet)
for i, (f, im) in enumerate(zip(files, ims)):
    x, y = (i % cols) * tw, (i // cols) * (th + 22)
    sheet.paste(im.resize((tw, th)), (x, y + 22))
    dr.text((x + 6, y + 4), f, fill=(255, 230, 120))
sheet.save(out, quality=88)
print(out, sheet.size)
