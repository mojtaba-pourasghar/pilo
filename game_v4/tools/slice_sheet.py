"""شیت شفاف را به تکه‌ها (اجزای متصل) می‌برد. python3 slice_sheet.py in.png outdir [--dil 8] [--min 900]
نام خروجی: <idx>_<x>_<y>.png  (ردیف‌خوان: بالا→پایین، چپ→راست)"""
import sys, os, numpy as np
from PIL import Image
from scipy import ndimage as ndi
def run(src, out, dil=8, minarea=900):
    im = Image.open(src).convert("RGBA"); a = np.asarray(im); m = a[..., 3] > 25
    lab, n = ndi.label(ndi.binary_dilation(m, iterations=dil))
    objs = ndi.find_objects(lab); items = []
    for i, sl in enumerate(objs):
        mm = (lab[sl] == i + 1) & ndi.binary_dilation(m[sl], iterations=dil)
        if mm.sum() < minarea: continue
        items.append(sl)
    # ترتیب ردیف‌خوان با ردیف‌بندی تقریبی
    hs = [s[0].stop - s[0].start for s in items]; rowh = max(40, int(np.median(hs) * 0.6))
    items.sort(key=lambda s: (round(((s[0].start + s[0].stop) / 2) / rowh), s[1].start))
    os.makedirs(out, exist_ok=True); res = []
    for k, sl in enumerate(items):
        crop = im.crop((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
        # فقط پیکسل‌های همین جزء (پیکسل‌های همسایه را پاک کن)
        mk = (lab[sl] > 0)
        c = np.asarray(crop).copy(); c[..., 3] = np.where(mk | (c[..., 3] > 25), c[..., 3], 0)
        f = f"{k:02d}.png"; Image.fromarray(c).save(os.path.join(out, f)); res.append((f, sl[1].start, sl[0].start, crop.size))
    return res
if __name__ == "__main__":
    r = run(sys.argv[1], sys.argv[2], int(sys.argv[sys.argv.index("--dil")+1]) if "--dil" in sys.argv else 8, int(sys.argv[sys.argv.index("--min")+1]) if "--min" in sys.argv else 900)
    for x in r: print(x)
