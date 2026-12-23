"""ساخت تصویر با Cloudflare Workers AI از روی tools/art/manifest.json.
کلید فقط از متغیرهای محیطی CF_API_TOKEN و CF_ACCOUNT_ID خوانده می‌شود (قانون ۱۲: هرگز در مخزن).
اجرا: python tools/art/cf_generate.py [--only id1,id2] [--redo]
"""
import argparse, base64, json, os, sys, urllib.request, urllib.error
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
MAN = ROOT / "tools/art/manifest.json"
def run(item, tok, acc):
    model = item.get("model", "@cf/leonardo/lucid-origin")
    w, h = item.get("width", 1536), item.get("height", 768)
    body = {"prompt": item["prompt"], "width": w, "height": h, "steps": item.get("steps", 30)}
    req = urllib.request.Request(f"https://api.cloudflare.com/client/v4/accounts/{acc}/ai/run/{model}",
        data=json.dumps(body).encode(), headers={"Authorization": "Bearer " + tok, "Content-Type": "application/json"})
    data = urllib.request.urlopen(req, timeout=180).read()
    if data[:4] == b"\x89PNG" or data[:3] == b"\xff\xd8\xff":
        return data
    j = json.loads(data); img = j.get("result", {}).get("image")
    if not img: raise RuntimeError(str(j)[:300])
    return base64.b64decode(img)
def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--only"); ap.add_argument("--redo", action="store_true"); a = ap.parse_args()
    tok, acc = os.environ.get("CF_API_TOKEN"), os.environ.get("CF_ACCOUNT_ID")
    if not tok or not acc: sys.exit("CF_API_TOKEN و CF_ACCOUNT_ID تنظیم نشده‌اند")
    items = json.loads(MAN.read_text(encoding="utf-8"))["items"]
    only = set(a.only.split(",")) if a.only else None
    for it in items:
        if only and it["id"] not in only: continue
        out = ROOT / it["out"]
        if out.exists() and not a.redo: continue
        try:
            raw = run(it, tok, acc)
        except urllib.error.HTTPError as e:
            print("خطا", it["id"], e.code, e.read()[:200]); continue
        out.parent.mkdir(parents=True, exist_ok=True)
        tmp = out.with_suffix(".tmpimg"); tmp.write_bytes(raw)
        from PIL import Image
        Image.open(tmp).convert("RGB").save(out); tmp.unlink()
        print("ساخته شد", it["id"])
if __name__ == "__main__": main()
