#!/usr/bin/env python3
"""Skriptin yerləşdirmə məntiqini təqlid edən önbaxış (Plymouth render deyil)."""
import sys, re
from pathlib import Path
from PIL import Image
T = Path(sys.argv[1]); frames = [int(x) for x in sys.argv[2].split(",")]; out = sys.argv[3]
s = (T / "katana-duel.script").read_text()
g = lambda n: int(re.search(rf"global\.{n}\s*=\s*(\d+);", s).group(1))
HAX, HAY, FAX, FAY = g("HERO_AX"), g("HERO_AY"), g("FOE_AX"), g("FOE_AY")
W, H = 1920, 1080; by = int(H * 0.845); hx = int(W * 0.40); fx = int(W * 0.63)
bg = Image.open(T / "background.png").convert("RGBA"); sh = Image.open(T / "shadow.png").resize((360, 70))
tiles = []
for i in frames:
    im = bg.copy()
    im.alpha_composite(sh, (hx - 180, by - 35)); im.alpha_composite(sh, (fx - 180, by - 35))
    im.alpha_composite(Image.open(T / f"foe-{i:02d}.png"), (fx - FAX, by - FAY))
    im.alpha_composite(Image.open(T / f"hero-{i:02d}.png"), (hx - HAX, by - HAY))
    tiles.append(im.convert("RGB").resize((960, 540), Image.Resampling.LANCZOS))
cols = 2; rows = (len(tiles) + 1) // 2
sheet = Image.new("RGB", (960 * cols, 540 * rows))
for k, t in enumerate(tiles): sheet.paste(t, ((k % cols) * 960, (k // cols) * 540))
sheet.save(out); print("OK", out, sheet.size)
