#!/usr/bin/env python3
"""Fon, progress-bar və parıltı şəkilləri. Yalnız Pillow."""
import argparse, json, math, random
from pathlib import Path
from PIL import Image, ImageChops

def smooth(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)

def over(base, col, a):
    """straight-alpha 'over': base=(r,g,b,a 0..1) ; col=(r,g,b); a 0..1"""
    br, bg_, bb, ba = base
    oa = a + ba * (1 - a)
    if oa <= 0: return (0.0, 0.0, 0.0, 0.0)
    f = lambda c0, c1: (c1 * a + c0 * ba * (1 - a)) / oa
    return (f(br, col[0]), f(bg_, col[1]), f(bb, col[2]), oa)

def make_vignette(W=1920, H=1080):
    """Şəffaf mərkəzli RGBA örtük: kənarlarda qaralma + qırmızı halo + yer parıltısı + zəif buz-mavi vurğu.
    Personajın üstünə qoyulur, beləliklə xanə kənarları görünmür."""
    w, h = W // 4, H // 4
    cx, cy, rx, ry = 0.5, 0.46, 0.23, 0.36
    px = []
    for y in range(h):
        fy = y / h
        for x in range(w):
            fx = x / w
            r = math.hypot((fx - cx) / rx, (fy - cy) / ry)
            px_ = (0.0, 0.0, 0.0, 0.0)
            ring = math.sin(math.pi * smooth((r - 1.05) / 1.6)) if r > 1.05 else 0.0
            px_ = over(px_, (150, 14, 36), 0.32 * ring)
            if fy < cy:
                px_ = over(px_, (70, 120, 185), 0.10 * ring * (1 - fy / cy))
            g = smooth((fy - 0.78) / 0.22) * math.exp(-((fx - 0.5) / 0.30) ** 2)
            px_ = over(px_, (170, 16, 40), 0.30 * g)
            px_ = over(px_, (2, 0, 3), 0.97 * smooth((r - 1.0) / 1.15))
            px.append(tuple(max(0, min(255, int(round(v * (255 if i == 3 else 1))))) for i, v in enumerate(px_)))
    im = Image.new("RGBA", (w, h)); im.putdata(px)
    return im.resize((W, H), Image.Resampling.BICUBIC)

def solid(color, size=(4, 4)):
    return Image.new("RGBA", size, color)

def bar_fill(w=256, h=4):
    stops = [(0.0, (95, 8, 22)), (0.80, (225, 30, 58)), (0.94, (240, 70, 90)), (1.0, (215, 235, 255))]
    im = Image.new("RGBA", (w, h))
    for x in range(w):
        t = x / (w - 1)
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t0 <= t <= t1:
                u = (t - t0) / (t1 - t0); c = tuple(int(c0[k] + (c1[k] - c0[k]) * u) for k in range(3)); break
        for y in range(h):
            im.putpixel((x, y), c + (255,))
    return im

def glow(s=64):
    im = Image.new("RGBA", (s, s))
    for y in range(s):
        for x in range(s):
            d = math.hypot((x + .5 - s / 2) / (s / 2), (y + .5 - s / 2) / (s / 2))
            a = max(0.0, 1 - d); a = a ** 2
            im.putpixel((x, y), (150, 205, 255, int(255 * a)))
    return im

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("outdir"); ap.add_argument("--report", default="build/report.json")
    a = ap.parse_args(); out = Path(a.outdir)
    bg = tuple(json.loads(Path(a.report).read_text())["bg"]) if Path(a.report).exists() else (28, 28, 30)
    print("fon rəngi:", bg)
    make_vignette().save(out / "vignette.png", optimize=True)
    solid((95, 16, 32, 255)).save(out / "px-outline.png")
    solid((10, 6, 10, 255)).save(out / "px-track.png")
    bar_fill().save(out / "bar-fill.png"); glow().save(out / "bar-glow.png")
    print("OK")
