#!/usr/bin/env python3
"""Texture della bomba della pagina "SCEGLI IL LIVELLO": carta dei candelotti di dinamite e scheda elettronica.
Uso: python3 tools/texture_bomba.py
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_texture import OUT, HERE, fbm, blur, lerp, c, save  # noqa: E402


def make_dynamite():
    """Carta rossa del candelotto: la scritta corre lungo il candelotto (asse V della CylinderMesh)."""
    W, H = 512, 1024          # U = giro attorno, V = lunghezza
    rng = np.random.default_rng(501)
    paper = fbm(H, W, 16, 8, 4, rng)
    folds = 0.5 + 0.5 * np.sin(np.linspace(0, 1, W)[None, :] * 2 * np.pi * 3 + fbm(H, W, 2, 6, 2, rng) * 2)
    col = c(176, 26, 22) * (0.85 + 0.2 * paper + 0.06 * folds)[..., None]
    img = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8))
    # scritta stampata (ruotata: corre lungo il candelotto), un po' consumata
    txt = Image.new("L", (H, W // 2), 0)
    d = ImageDraw.Draw(txt)
    try:
        f = ImageFont.truetype(os.path.join(HERE, "..", "assets", "font", "Poppins-Bold.ttf"), 120)
    except Exception:
        f = ImageFont.load_default()
    d.text((H // 2, W // 4), "DINAMITE", font=f, fill=255, anchor="mm")
    txt = txt.rotate(90, expand=True).filter(ImageFilter.GaussianBlur(0.8))
    mask = np.zeros((H, W), np.float32)
    tm = np.asarray(txt, np.float32) / 255
    mask[:, W // 4: W // 4 + tm.shape[1]] = tm[:H, :min(tm.shape[1], W - W // 4)]
    wear = np.clip(fbm(H, W, 30, 15, 3, rng) * 1.6 - 0.25, 0, 1)
    col = np.asarray(img, np.float32) / 255
    col = lerp(col, c(25, 18, 16), mask * wear * 0.9)
    # fascette alle estremita'
    v = np.linspace(0, 1, H)[:, None]
    band = ((v < 0.05) | (v > 0.95)).astype(np.float32) * np.ones((1, W), np.float32)
    col = lerp(col, c(210, 190, 150), band)
    hm = paper * 1.5 + folds * 0.6 - mask * 0.3
    rough = np.clip(0.75 + 0.1 * paper - 0.15 * mask, 0, 1)
    save("dinamite", col, hm, None, rough)


def make_pcb():
    """Scheda elettronica verde con piste di rame, piazzole di saldatura e serigrafia bianca."""
    S = 512
    rng = np.random.default_rng(502)
    base = c(22, 92, 48) * (0.9 + 0.15 * fbm(S, S, 8, 8, 3, rng))[..., None]
    img = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    metal = Image.new("L", (S, S), 0)
    dm = ImageDraw.Draw(metal)
    for _ in range(46):
        x, y = rng.integers(20, S - 20, 2)
        pts = [(int(x), int(y))]
        for _ in range(int(rng.integers(2, 5))):
            if rng.random() < 0.5:
                x = int(np.clip(x + rng.integers(-160, 160), 10, S - 10))
            else:
                y = int(np.clip(y + rng.integers(-160, 160), 10, S - 10))
            pts.append((int(x), int(y)))
        w = int(rng.choice([3, 4, 6]))
        d.line(pts, fill=(176, 120, 60), width=w)
        dm.line(pts, fill=255, width=w)
        for p in (pts[0], pts[-1]):
            d.ellipse((p[0] - 7, p[1] - 7, p[0] + 7, p[1] + 7), fill=(200, 200, 205))
            dm.ellipse((p[0] - 7, p[1] - 7, p[0] + 7, p[1] + 7), fill=255)
            d.ellipse((p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2), fill=(30, 30, 30))
    for i in range(6):     # serigrafia: riquadri dei componenti
        x, y = rng.integers(30, S - 120, 2)
        d.rectangle((int(x), int(y), int(x) + int(rng.integers(40, 100)), int(y) + int(rng.integers(20, 60))), outline=(230, 235, 230), width=2)
    col = np.asarray(img, np.float32) / 255
    m = np.asarray(metal, np.float32) / 255
    hm = m * 2.0
    rough = np.clip(0.45 - 0.25 * m, 0, 1)
    metal_c = m * 0.8
    save("scheda", col, hm, None, rough, metal_c)


if __name__ == "__main__":
    make_dynamite()
    make_pcb()
    print("ok texture bomba")
