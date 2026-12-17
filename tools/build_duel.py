#!/usr/bin/env python3
"""katana-duel mövzusunu qurur: fon + qız (hero) + düşmən (foe) sprite sheet-ləri (yaşıl fon) + bar.
Tələb: numpy, Pillow.  İstifadə:
  build_duel.py --bg bg.jpg --hero hero.jpg --foe foe.jpg --out theme/katana-duel [--flip-foe]"""
import argparse, json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, str(Path(__file__).parent))
from make_assets import solid, bar_fill, glow
from make_scene import scene_bg, petal

GRID = 4
HERO_H_FRAC = 0.44        # qızın ayaq-baş hündürlüyü (1080p ekranın hissəsi)
FOE_REL = 1.00            # düşmən ölçüsü qıza nisbətən
BASE_W, BASE_H = 1920, 1080

def load_cells(path):
    im = Image.open(path).convert("RGB"); W, H = im.size; cw, ch = W // GRID, H // GRID
    a = np.asarray(im).astype(np.float32)
    key = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
    m = key > 150
    bg = np.median(a[m], axis=0); K = float(np.median(key[m]))
    cells = [a[(i // GRID) * ch:(i // GRID + 1) * ch, (i % GRID) * cw:(i % GRID + 1) * cw] for i in range(GRID * GRID)]
    return cells, bg, K

def key_cell(c, bg, K, strong=False):
    key = c[..., 1] - np.maximum(c[..., 0], c[..., 2])
    a_raw = np.clip(1 - key / K, 0, 1)
    a = np.clip((a_raw - 0.06) / (0.92 - 0.06), 0, 1)
    F = (c - (1 - a_raw)[..., None] * bg) / np.maximum(a_raw, 0.05)[..., None]
    F = np.clip(F, 0, 255)
    # despill: tam qeyri-şəffaf pikselləri yüngül, yarı-şəffaf (parıltı/tüstü) pikselləri sərt təmizlə
    lim = np.where((a > 0.97) & (not strong), np.maximum(F[..., 0], F[..., 2]), 0.5 * (F[..., 0] + F[..., 2]))
    F[..., 1] = np.minimum(F[..., 1], lim)
    F[a <= 0] = 0
    return np.dstack([F, a * 255]).astype(np.uint8)                          # straight RGBA

def anchor(rgba):
    ys, xs = np.nonzero(rgba[..., 3] > 128)
    if len(ys) < 4000: return None
    y0, y1 = np.percentile(ys, 0.3), np.percentile(ys, 99.7)
    sel = ys > y0 + 0.68 * (y1 - y0)
    return float(np.median(xs[sel])), float(y1), float(y1 - y0)

def process(path, flip, strong=False):
    cells, bg, K = load_cells(path)
    keyed = [key_cell(c, bg, K, strong) for c in cells]
    anc, last = [], None
    for k in keyed:
        r = anchor(k)
        if r is None: r = last
        anc.append(r); last = r if r else last
    first = next(a for a in anc if a)
    anc = [a if a else first for a in anc]
    L = T = 10 ** 9; R = B = -10 ** 9
    for k, (ax, ay, _) in zip(keyed, anc):
        ys, xs = np.nonzero(k[..., 3] > 8)
        if len(ys) == 0: continue
        L = min(L, xs.min() - ax); R = max(R, xs.max() - ax); T = min(T, ys.min() - ay); B = max(B, ys.max() - ay)
    L, T, R, B = int(np.floor(L)) - 2, int(np.floor(T)) - 2, int(np.ceil(R)) + 2, int(np.ceil(B)) + 2
    cw, chh = R - L + 1, B - T + 1
    frames = []
    for k, (ax, ay, _) in zip(keyed, anc):
        can = Image.new("RGBA", (cw, chh), (0, 0, 0, 0))
        can.paste(Image.fromarray(k, "RGBA"), (int(round(-ax - L)), int(round(-ay - T))))
        frames.append(can)
    ax_c, ay_c = -L, -T                      # ankraj kanvasın içində
    if flip:
        frames = [f.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for f in frames]; ax_c = cw - 1 - ax_c
    return frames, (ax_c, ay_c), anc[0][2], bg, K

def rescale(frames, anchor_xy, s):
    out = []
    for f in frames:
        w, h = f.size
        g = f.convert("RGBa").resize((max(1, round(w * s)), max(1, round(h * s))), Image.Resampling.LANCZOS).convert("RGBA")
        out.append(g)
    return out, (anchor_xy[0] * s, anchor_xy[1] * s)

def shadow(w=320, h=64):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); px = im.load()
    for y in range(h):
        for x in range(w):
            d = np.hypot((x + .5 - w / 2) / (w / 2), (y + .5 - h / 2) / (h / 2))
            a = max(0.0, 1 - d) ** 1.4
            px[x, y] = (0, 0, 0, int(200 * a))
    return im

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bg", required=True); ap.add_argument("--hero", required=True); ap.add_argument("--foe", required=True)
    ap.add_argument("--out", required=True); ap.add_argument("--flip-foe", action="store_true")
    ap.add_argument("--flip-hero", action="store_true")
    a = ap.parse_args(); out = Path(a.out); out.mkdir(parents=True, exist_ok=True)
    hero, hanc, hh, hbg, hK = process(a.hero, a.flip_hero)
    foe, fanc, fh, fbg, fK = process(a.foe, a.flip_foe, strong=True)
    s = HERO_H_FRAC * BASE_H / hh
    hero, hanc = rescale(hero, hanc, s)
    foe, fanc = rescale(foe, fanc, s * FOE_REL * (hh / fh) ** 0)   # eyni piksel miqyası
    for i, f in enumerate(hero): f.save(out / f"hero-{i:02d}.png", optimize=True)
    for i, f in enumerate(foe): f.save(out / f"foe-{i:02d}.png", optimize=True)
    scene_bg(a.bg).save(out / "background.png", optimize=True)
    petal().save(out / "petal.png", optimize=True)
    shadow().save(out / "shadow.png", optimize=True)
    solid((95, 16, 32, 255)).save(out / "px-outline.png"); solid((10, 6, 10, 255)).save(out / "px-track.png")
    bar_fill().save(out / "bar-fill.png"); glow().save(out / "bar-glow.png")
    P = {"HERO_AX": round(hanc[0]), "HERO_AY": round(hanc[1]), "FOE_AX": round(fanc[0]), "FOE_AY": round(fanc[1]),
         "HERO_W": hero[0].size[0], "HERO_H": hero[0].size[1], "FOE_W": foe[0].size[0], "FOE_H": foe[0].size[1]}
    tpl = (Path(__file__).parent / "duel.script.in").read_text()
    for k, v in P.items(): tpl = tpl.replace(f"@{k}@", str(v))
    (out / "katana-duel.script").write_text(tpl)
    (out / "katana-duel.plymouth").write_text("""[Plymouth Theme]
Name=Katana Duel
Description=Moonlit castle courtyard: swordswoman vs. shadow samurai, falling petals, boot-progress bar (script theme)
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/katana-duel
ScriptFile=/usr/share/plymouth/themes/katana-duel/katana-duel.script
""")
    print(json.dumps(P), "scale", round(s, 3), "hero bg", hbg.round(), "foe bg", fbg.round())
    total = sum(p.stat().st_size for p in out.iterdir()); print(f"cəmi {total/1e6:.1f} MB")

if __name__ == "__main__":
    main()
