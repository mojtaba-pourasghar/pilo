"""TASK_36 row 2: cut the full-side bat picture (art_pass/named/murkmoth.png) into body + two wings so the wings can beat.
Wing pieces overlap the body by ~22 px (so the hinge never opens a gap); the body piece has the wing areas removed."""
from PIL import Image, ImageDraw, ImageFilter
K = 1215 / 900.0
src = Image.open('art/art_pass/named/murkmoth.png').convert('RGBA')
W, H = src.size
def poly(pts):
    m = Image.new('L', (W, H), 0)
    ImageDraw.Draw(m).polygon([(x * K, y * K) for x, y in pts], fill=255)
    return m
near = poly([(0, 0), (446, 0), (446, 345), (420, 362), (330, 440), (286, 525), (0, 525)])
far = poly([(640, 100), (900, 100), (900, 525), (800, 525), (752, 440), (730, 370), (696, 332), (640, 292)])
def apply(mask, name, dilate=0):
    m = mask.filter(ImageFilter.MaxFilter(dilate * 2 + 1)) if dilate else mask
    a = src.split()[3]
    out = src.copy()
    out.putalpha(Image.composite(a, Image.new('L', (W, H), 0), m))
    out.save('art/rig3/murkmoth/' + name)
apply(near, 'bat_wing_n.png', 22)
apply(far, 'bat_wing_f.png', 10)
both = Image.new('L', (W, H), 0)
both.paste(255, mask=near); both.paste(255, mask=far)
keep = both.point(lambda v: 255 - v)
body = src.copy()
body.putalpha(Image.composite(src.split()[3], Image.new('L', (W, H), 0), keep))
body.save('art/rig3/murkmoth/bat_body.png')
print('ok', W, H)
