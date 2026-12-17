#!/usr/bin/env python3
"""katana-scene mövzusu üçün aktivlər: fon (opaq PNG), ləçək, parıltı, bar. Yalnız Pillow."""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops
sys.path.insert(0, str(Path(__file__).parent))
from make_assets import solid, bar_fill, glow, smooth

def scene_bg(src, W=1920, H=1080):
    im = Image.open(src).convert("RGB")
    ar = W / H; w, h = im.size
    if w / h > ar:   # cover-crop
        nw = int(h * ar); im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        nh = int(w / ar); im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    im = im.resize((W, H), Image.Resampling.LANCZOS)
    # bar oxunaqlığı üçün altda qaralma + yüngül vinyet (opaq, alfa tələb etmir)
    ov = Image.new("L", (W, H), 0); px = []
    for y in range(H):
        fy = y / H; a_bot = smooth((fy - 0.80) / 0.20) * 0.62
        for x in range(0, 1):
            pass
        px.extend([int(255 * a_bot)] * W)
    ov.putdata(px)
    dark = Image.new("RGB", (W, H), (3, 1, 6))
    im = Image.composite(dark, im, ov)
    v = Image.radial_gradient("L").resize((W, H), Image.Resampling.BICUBIC)   # 0 mərkəz -> 255 kənar
    v = v.point(lambda t: int(max(0, t - 110) * 0.55))
    return Image.composite(Image.new("RGB", (W, H), (3, 1, 6)), im, v)

def petal(s=32):
    im = Image.new("RGBA", (s * 4, s * 4), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((s * 0.6, s * 1.3, s * 3.4, s * 2.7), fill=(176, 28, 52, 235))
    d.ellipse((s * 1.2, s * 1.55, s * 3.0, s * 2.35), fill=(214, 70, 90, 200))
    im = im.filter(ImageFilter.GaussianBlur(1.2))
    return im.resize((s, s), Image.Resampling.LANCZOS)

if __name__ == "__main__":
    src, out = sys.argv[1], Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
    scene_bg(src).save(out / "background.png", optimize=True)
    petal().save(out / "petal.png", optimize=True)
    solid((95, 16, 32, 255)).save(out / "px-outline.png"); solid((10, 6, 10, 255)).save(out / "px-track.png")
    bar_fill().save(out / "bar-fill.png"); glow().save(out / "bar-glow.png")
    print("OK", [p.name for p in sorted(out.iterdir())])
