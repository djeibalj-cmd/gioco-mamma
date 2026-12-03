#!/usr/bin/env python3
"""Texture dell'ufficio del colloquio (livello 4).
Uso: python3 tools/texture_ufficio.py            (tutte)
     python3 tools/texture_ufficio.py moquette   (solo una: nome della funzione senza make_)
"""
import os, sys, math
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_texture import OUT, HERE, fbm, blur, lerp, c, save  # noqa: E402

FONT_B = os.path.join(HERE, "..", "assets", "font", "Poppins-Bold.ttf")
FONT_R = os.path.join(HERE, "..", "assets", "font", "Poppins-Regular.ttf")
FONT_M = os.path.join(HERE, "..", "assets", "font", "Poppins-Medium.ttf")


def pf(p, s):
    try:
        return ImageFont.truetype(p, s)
    except Exception:
        return ImageFont.load_default()


def make_carpet():
    """Moquette da ufficio grigio-blu: anelli fitti del pelo, piccole macchie, piu' consumata nei passaggi."""
    S = 1024
    rng = np.random.default_rng(601)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    loops = 0.5 + 0.25 * np.sin(xx * np.pi / 3.0) * np.sin(yy * np.pi / 3.0) + 0.25 * fbm(S, S, 300, 300, 1, rng)
    tone = fbm(S, S, 6, 6, 4, rng)
    fleck = (rng.random((S, S)) > 0.97).astype(np.float32)
    col = lerp(c(58, 64, 78), c(84, 92, 108), np.clip(tone * 0.6 + loops * 0.5, 0, 1))
    col = lerp(col, c(40, 44, 52), fleck * 0.6)
    hm = loops * 2.0 + tone
    rough = np.clip(0.92 + 0.05 * loops, 0, 1)
    save("moquette", col, hm, 0.75 + 0.25 * loops, rough)


def make_ceiling():
    """Pannelli del controsoffitto 60x60 con la trama forata e il profilo metallico."""
    S = 1024
    rng = np.random.default_rng(602)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    P = S / 2                                   # 2 pannelli per lato (texture = 1.2 m)
    gx = np.minimum(np.mod(xx, P), P - np.mod(xx, P))
    gy = np.minimum(np.mod(yy, P), P - np.mod(yy, P))
    grid = (np.minimum(gx, gy) < 7).astype(np.float32)
    holes = ((np.mod(xx, 9) - 4.5) ** 2 + (np.mod(yy, 9) - 4.5) ** 2 < 2.2).astype(np.float32) * (fbm(S, S, 30, 30, 2, rng) > 0.35)
    tone = fbm(S, S, 4, 4, 3, rng)
    col = c(225, 224, 218) * (0.95 + 0.05 * tone)[..., None]
    col = lerp(col, c(150, 150, 150), holes * 0.5)
    col = lerp(col, c(205, 207, 210), grid)
    hm = -holes * 1.5 + grid * 2
    save("controsoffitto", col, hm, None, np.clip(0.85 - 0.5 * grid, 0, 1), grid * 0.8)


def make_city_day():
    """Panorama della citta' dall'ultimo piano, nel tardo pomeriggio: grattacieli, foschia, sole basso."""
    W, H = 2048, 1024
    rng = np.random.default_rng(603)
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    sky = lerp(c(96, 140, 196), c(236, 206, 170), np.clip((y - 0.05) / 0.55, 0, 1) ** 1.2)
    img = np.repeat(sky, W, 1).copy()
    clouds = fbm(H, W, 3, 10, 5, rng)
    img = lerp(img, c(250, 236, 220), np.clip((clouds - 0.55) * 3, 0, 1) * np.clip(0.6 - y, 0, 1).repeat(W, 1))
    sun = np.exp(-(((np.arange(W) - W * 0.78) / 160.0) ** 2)[None, :] - ((np.arange(H)[:, None] - H * 0.42) / 120.0) ** 2)
    img = img + c(255, 220, 170) * sun[..., None] * 0.6

    def row(base, hmin, hmax, wmin, wmax, colr, haze, win):
        x = int(rng.integers(-100, 0))
        while x < W:
            w = int(rng.integers(wmin, wmax))
            top = int(base - rng.uniform(hmin, hmax))
            body = colr * rng.uniform(0.85, 1.15)
            x0, x1 = max(0, x), min(W, x + w)
            img[top:, x0:x1] = body
            # facciata vetrata: fasce orizzontali e montanti, riflesso del cielo
            if win:
                for yy in range(top + 8, H, 14):
                    img[yy:yy + 3, x0:x1] *= 0.82
                for xx in range(x0 + 6, x1, 18):
                    img[top:, xx:xx + 2] *= 0.85
                refl = np.linspace(1.15, 0.8, x1 - x0, dtype=np.float32)[None, :, None] if x1 > x0 else 1
                img[top:, x0:x1] = img[top:, x0:x1] * refl
            if rng.random() < 0.3 and w > 120:     # antenna o pennone sul tetto
                img[top - 40:top, x0 + w // 2:x0 + w // 2 + 4] = body * 0.9
            x += w + int(rng.integers(0, 40))
        img[:] = lerp(img, c(200, 190, 185), np.full((H, W), haze, np.float32))

    row(H * 0.72, 60, 260, 80, 220, c(120, 126, 150), 0.35, False)
    row(H * 0.86, 120, 420, 120, 300, c(80, 92, 118), 0.2, True)
    row(H * 1.02, 200, 520, 180, 360, c(60, 70, 92), 0.08, True)
    img = blur(img, 1.2)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/citta_giorno_a.jpg", quality=90)


def make_cv():
    """Curriculum vitae su carta (righe di testo finte, foto tessera, intestazioni). Nomi inventati."""
    W, H = 744, 1052
    im = Image.new("RGB", (W, H), (246, 244, 238))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(604)
    d.text((60, 70), "CURRICULUM VITAE", font=pf(FONT_B, 40), fill=(30, 40, 70))
    d.rectangle((60, 128, W - 60, 131), fill=(30, 40, 70))
    d.rectangle((W - 210, 160, W - 60, 350), fill=(190, 180, 170))
    d.ellipse((W - 175, 190, W - 95, 270), fill=(150, 120, 100))
    d.rectangle((W - 190, 280, W - 80, 350), fill=(70, 80, 110))
    y = 165
    for title in ("Dati personali", "Esperienze", "Istruzione", "Lingue", "Hobby"):
        d.text((60, y), title.upper(), font=pf(FONT_B, 22), fill=(30, 40, 70))
        y += 40
        for _ in range(int(rng.integers(3, 6))):
            w = int(rng.integers(260, 520 if y > 370 else 380))
            d.rectangle((60, y + 6, 60 + w, y + 14), fill=(90, 90, 96))
            y += 28
        y += 24
    # macchia di caffe' (dettaglio realistico)
    d.ellipse((480, 880, 600, 990), outline=(200, 170, 130), width=5)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    im.save(f"{OUT}/curriculum_a.jpg", quality=90)


def make_folder():
    """Cartellina di cartone azzurra con l'elastico."""
    W, H = 512, 704
    rng = np.random.default_rng(605)
    base = c(120, 160, 196) * (0.9 + 0.15 * fbm(H, W, 30, 20, 3, rng))[..., None]
    im = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.rectangle((40, 60, W - 40, 170), outline=(80, 110, 140), width=3)
    d.text((W // 2, 115), "CANDIDATI", font=pf(FONT_B, 40), fill=(60, 80, 110), anchor="mm")
    for x in (60, W - 60):
        d.rectangle((x - 6, 0, x + 6, H), fill=(30, 30, 34))
    im.filter(ImageFilter.GaussianBlur(0.5)).save(f"{OUT}/cartellina_a.jpg", quality=90)


def make_binders():
    """Dorsi di raccoglitori colorati su uno scaffale (striscia ripetibile in orizzontale)."""
    W, H = 1024, 256
    rng = np.random.default_rng(606)
    im = Image.new("RGB", (W, H), (40, 36, 32))
    d = ImageDraw.Draw(im)
    x = 0
    cols = [(30, 60, 120), (150, 30, 30), (40, 110, 60), (30, 30, 34), (200, 170, 50), (90, 90, 100), (230, 230, 226)]
    while x < W:
        w = int(rng.integers(34, 70))
        colr = tuple(int(v) for v in cols[int(rng.integers(0, len(cols)))])
        top = int(rng.integers(8, 40))
        d.rectangle((x, top, x + w - 3, H), fill=colr)
        d.rectangle((x + 8, top + 40, x + w - 11, top + 100), fill=(240, 238, 230))
        d.ellipse((x + w // 2 - 9, top + 150, x + w // 2 + 7, top + 166), fill=(20, 20, 20))
        for k in range(3):
            d.rectangle((x + 12, top + 52 + k * 14, x + w - 16, top + 56 + k * 14), fill=(110, 110, 110))
        x += w
    im.filter(ImageFilter.GaussianBlur(0.7)).save(f"{OUT}/raccoglitori_a.jpg", quality=90)


def make_certificate():
    """Attestato incorniciato (testo inventato e sfocato, sigillo dorato)."""
    W, H = 704, 512
    im = Image.new("RGB", (W, H), (244, 238, 222))
    d = ImageDraw.Draw(im)
    d.rectangle((20, 20, W - 20, H - 20), outline=(150, 120, 60), width=6)
    d.rectangle((34, 34, W - 34, H - 34), outline=(150, 120, 60), width=2)
    d.text((W // 2, 110), "ATTESTATO", font=pf(FONT_B, 54), fill=(60, 50, 40), anchor="mm")
    d.text((W // 2, 175), "di eccellenza nella gestione delle risorse umane", font=pf(FONT_R, 22), fill=(80, 70, 60), anchor="mm")
    for k in range(4):
        d.rectangle((140, 230 + k * 30, W - 140, 238 + k * 30), fill=(120, 110, 100))
    d.ellipse((W // 2 - 50, 370, W // 2 + 50, 470), fill=(200, 160, 60))
    d.ellipse((W // 2 - 36, 384, W // 2 + 36, 456), outline=(150, 110, 30), width=4)
    im.filter(ImageFilter.GaussianBlur(0.8)).save(f"{OUT}/attestato_a.jpg", quality=90)


def make_blinds():
    """Lamelle delle veneziane in alluminio (texture chiara con leggera spazzolatura)."""
    S = 256
    rng = np.random.default_rng(607)
    brush = fbm(S, S, 120, 4, 2, rng)
    col = c(214, 214, 210) * (0.93 + 0.07 * brush)[..., None]
    save("lamella", col, brush * 0.5, None, np.clip(0.35 + 0.1 * brush, 0, 1), np.full((S, S), 0.6, np.float32))


TUTTE = (make_carpet, make_ceiling, make_city_day, make_cv, make_folder, make_binders, make_certificate, make_blinds)

if __name__ == "__main__":
    scelte = sys.argv[1:]
    for f in TUTTE:
        if not scelte or f.__name__[5:] in scelte:
            f()
            print("ok", f.__name__)
