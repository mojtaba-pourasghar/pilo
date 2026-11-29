"""زمینهٔ سفید متصل به لبه را شفاف می‌کند و داخل شکل‌ها را دست‌نخورده می‌گذارد.
python3 white_to_alpha.py <ورودی> <خروجی> [--thr 240]
قطعه‌های سفید داخلی (مثل چشم) حفظ می‌شوند؛ ناحیهٔ سفید متصل به کادر و نواحی سفید بزرگ (>۳۰۰۰ پیکسل) حذف می‌شوند."""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as ndi
def run(src, dst, thr=240, big_area=3000):  # big_area بزرگ = فقط سفید متصل به لبه حذف شود
    im = Image.open(src).convert("RGBA"); a = np.asarray(im).copy()
    rgb = a[..., :3].astype(float); mn = rgb.min(-1)
    white = mn >= thr
    lab, n = ndi.label(white)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    sizes = ndi.sum(white, lab, index=np.arange(1, n+1))
    big = {i+1 for i, v in enumerate(sizes) if v > big_area}   # مناطق سفید بزرگ داخل قاب هم حذف شوند
    bg = np.isin(lab, list(edge | big))
    # لبهٔ نرم: پیکسل‌های نزدیک به سفید که مجاور پس‌زمینه‌اند، آلفای تدریجی می‌گیرند
    near = ndi.binary_dilation(bg, iterations=3) & ~bg
    soft = np.clip((255 - mn) / (255 - thr + 1e-6), 0, 1)
    alpha = np.where(bg, 0.0, np.where(near, np.clip(soft * 1.0, 0, 1), 1.0))
    # حذف هالهٔ سفید روی لبه: رنگ لبه را از داخل بکش
    inner = ndi.binary_erosion(~bg, iterations=2)
    idx = ndi.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    fill = a[..., :3][idx[0], idx[1]]
    out = np.where(near[..., None], fill, a[..., :3])
    res = np.dstack([out, (alpha * a[..., 3]).astype("uint8")]).astype("uint8")
    Image.fromarray(res, "RGBA").save(dst)
if __name__ == "__main__":
    run(sys.argv[1], sys.argv[2], int(sys.argv[sys.argv.index("--thr")+1]) if "--thr" in sys.argv else 240,
        int(sys.argv[sys.argv.index("--big")+1]) if "--big" in sys.argv else 3000)
