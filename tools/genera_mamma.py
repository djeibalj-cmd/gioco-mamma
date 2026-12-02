#!/usr/bin/env python3
"""Ritratti "foto profilo" della mamma per la chiamata (5 umori), dipinti col codice.
Uscita: assets/mamma/<umore>.png (384x384, angoli arrotondati).
Per usare foto vere basta sostituire questi file con immagini quadrate con lo stesso nome.
"""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "assets", "mamma"))
os.makedirs(OUT, exist_ok=True)
S = 1024
CX, CY = 512, 500          # centro del viso
FRX, FRY = 172, 214        # semiassi del viso
SKIN = (226, 178, 146)


def layer():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def blurred(img, r):
    return img.filter(ImageFilter.GaussianBlur(r))


def comp(base, top):
    return Image.alpha_composite(base, top)


def ellipse_mask(cx, cy, rx, ry, blur=0):
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
    return blurred(m, blur) if blur else m


def background(rng):
    y = np.linspace(0, 1, S)[:, None, None]
    top = np.array([96, 74, 58]) / 255
    bot = np.array([168, 126, 88]) / 255
    img = np.repeat(top + (bot - top) * y, S, 1)
    im = Image.fromarray((img * 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(im)
    # piastrelle della cucina e mensola con barattoli (sfocati: profondita' di campo)
    for yy in range(0, 520, 86):
        for xx in range(-40, S, 86):
            d.rectangle((xx + 3, yy + 3, xx + 83, yy + 83), fill=(214, 200, 170))
    d.rectangle((0, 520, S, 548), fill=(110, 70, 40))
    for i, x in enumerate(range(40, S, 150)):
        col = [(170, 60, 40), (220, 180, 90), (90, 120, 80), (200, 120, 60)][i % 4]
        d.rounded_rectangle((x, 400, x + 70, 520), 12, fill=col)
        d.rectangle((x + 10, 385, x + 60, 405), fill=(150, 150, 150))
    d.ellipse((760, 60, 1100, 360), fill=(255, 236, 190))   # finestra luminosa
    im = blurred(im, 26)
    bok = layer()
    db = ImageDraw.Draw(bok)
    for _ in range(18):
        x, yy, r = rng.integers(0, S), rng.integers(0, 600), rng.integers(20, 60)
        db.ellipse((x - r, yy - r, x + r, yy + r), fill=(255, 225, 170, int(rng.integers(30, 80))))
    return comp(im, blurred(bok, 6))


def body(im):
    lay = layer()
    d = ImageDraw.Draw(lay)
    d.ellipse((90, 800, 934, 1500), fill=(70, 30, 42, 255))           # vestito
    d.polygon([(300, 860), (724, 860), (800, 1024), (224, 1024)], fill=(232, 222, 202, 255))  # grembiule
    d.line((330, 860, 380, 760), fill=(232, 222, 202, 255), width=34)
    d.line((694, 860, 644, 760), fill=(232, 222, 202, 255), width=34)
    rng = np.random.default_rng(3)
    for _ in range(70):
        x, y = rng.integers(240, 790), rng.integers(870, 1024)
        if lay.getpixel((int(x), int(y)))[0] > 200:
            c = [(200, 60, 80), (80, 110, 190), (230, 170, 60)][rng.integers(0, 3)]
            for k in range(5):
                a = k / 5 * math.tau
                d.ellipse((x + math.cos(a) * 9 - 6, y + math.sin(a) * 9 - 6, x + math.cos(a) * 9 + 6, y + math.sin(a) * 9 + 6), fill=c + (255,))
            d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(250, 220, 90, 255))
    im = comp(im, lay)
    sh = layer()
    ImageDraw.Draw(sh).ellipse((220, 760, 804, 960), fill=(0, 0, 0, 90))
    return comp(im, blurred(sh, 40))


def neck(im):
    lay = layer()
    d = ImageDraw.Draw(lay)
    d.polygon([(420, 640), (604, 640), (630, 830), (394, 830)], fill=SKIN + (255,))
    d.ellipse((380, 760, 644, 880), fill=SKIN + (255,))
    im = comp(im, lay)
    sh = layer()
    ImageDraw.Draw(sh).ellipse((400, 640, 624, 760), fill=(90, 40, 30, 120))
    im = comp(im, blurred(sh, 22))
    # collana di perle
    p = layer()
    dp = ImageDraw.Draw(p)
    for i in range(23):
        a = math.pi * (0.12 + 0.76 * i / 22)
        x, y = 512 + math.cos(a) * 150, 770 + math.sin(a) * 80
        dp.ellipse((x - 13, y - 13, x + 13, y + 13), fill=(236, 230, 218, 255))
        dp.ellipse((x - 7, y - 9, x - 1, y - 3), fill=(255, 255, 255, 255))
    return comp(im, p)


def hair_back(im, rng):
    lay = layer()
    d = ImageDraw.Draw(lay)
    for _ in range(260):
        a = rng.uniform(-math.pi * 1.05, math.pi * 0.05)
        r = rng.uniform(150, 255)
        x, y = CX + math.cos(a) * r * 1.05, CY - 40 + math.sin(a) * r
        if y > CY + 150:
            continue
        rr = rng.uniform(30, 52)
        c = int(rng.integers(36, 70))
        d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(c, int(c * 0.66), int(c * 0.48), 255))
    for _ in range(140):
        a = rng.uniform(-math.pi, 0)
        r = rng.uniform(170, 250)
        x, y = CX + math.cos(a) * r * 1.05, CY - 40 + math.sin(a) * r
        d.arc((x - 26, y - 26, x + 26, y + 26), rng.uniform(180, 260), rng.uniform(300, 360), fill=(120, 84, 60, 200), width=5)
    return comp(im, blurred(lay, 1.2))


def face(im, mood):
    arr = np.zeros((S, S, 4), np.float32)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    nx = (xx - CX) / FRX
    ny = (yy - CY) / FRY
    # viso leggermente piu' largo in basso (guance)
    nxw = nx / (1 + 0.06 * np.clip(ny, 0, 1))
    r2 = nxw ** 2 + ny ** 2
    inside = np.clip((1 - r2) * 25, 0, 1)
    base = np.array(SKIN, np.float32) / 255
    if mood == "arrabbiata":
        base = np.array([238, 150, 128]) / 255
    light = 1.06 - 0.28 * r2 - 0.08 * nx + 0.05 * (-ny)
    col = base[None, None, :] * light[..., None]
    blush = np.exp(-(((nx.__abs__() - 0.55) / 0.22) ** 2 + ((ny - 0.25) / 0.2) ** 2))
    col = col * (1 - 0.12 * blush[..., None]) + np.array([0.95, 0.45, 0.45]) * 0.12 * blush[..., None] * (1.8 if mood in ("felice", "arrabbiata") else 1.0)
    arr[..., :3] = np.clip(col, 0, 1)
    arr[..., 3] = inside
    im = comp(im, Image.fromarray((arr * 255).astype(np.uint8), "RGBA"))
    # orecchie e orecchini
    lay = layer()
    d = ImageDraw.Draw(lay)
    for s in (-1, 1):
        ex = CX + s * 168
        d.ellipse((ex - 30, CY - 40, ex + 30, CY + 50), fill=SKIN + (255,))
    im = comp(lay, im)
    gold = layer()
    dg = ImageDraw.Draw(gold)
    for s in (-1, 1):
        ex = CX + s * 172
        dg.ellipse((ex - 26, CY + 40, ex + 26, CY + 100), outline=(214, 170, 60, 255), width=9)
        dg.arc((ex - 26, CY + 40, ex + 26, CY + 100), 200, 250, fill=(255, 240, 170, 255), width=5)
    return comp(im, gold)


def shading(im, mood):
    lay = layer()
    d = ImageDraw.Draw(lay)
    d.ellipse((CX + 60, CY - 160, CX + 200, CY + 220), fill=(120, 60, 40, 60))      # lato in ombra
    d.ellipse((CX - 120, CY + 150, CX + 120, CY + 230), fill=(120, 60, 40, 50))     # sotto il mento
    d.arc((CX - 120, CY + 40, CX - 30, CY + 170), 100, 200, fill=(130, 70, 55, 140), width=7)   # pieghe naso-labiali
    d.arc((CX + 30, CY + 40, CX + 120, CY + 170), -20, 80, fill=(130, 70, 55, 140), width=7)
    d.ellipse((CX - 14, CY + 50, CX + 26, CY + 82), fill=(140, 70, 55, 120))           # naso
    d.ellipse((CX - 34, CY + 62, CX - 12, CY + 80), fill=(110, 50, 40, 160))
    d.ellipse((CX + 12, CY + 62, CX + 34, CY + 80), fill=(110, 50, 40, 160))
    im = comp(im, blurred(lay, 9))
    hi = layer()
    dh = ImageDraw.Draw(hi)
    dh.ellipse((CX - 14, CY + 30, CX + 6, CY + 58), fill=(255, 235, 215, 150))
    dh.ellipse((CX - 110, CY - 170, CX + 30, CY - 90), fill=(255, 235, 215, 70))
    return comp(im, blurred(hi, 10))


def eye(d, cx, cy, mood, side, w=46):
    if mood == "felice":
        d.arc((cx - w, cy - 24, cx + w, cy + 30), 200, 340, fill=(40, 24, 20, 255), width=9)
        d.arc((cx - w + 6, cy + 18, cx + w - 6, cy + 40), 20, 160, fill=(150, 90, 70, 160), width=4)
        return
    open_ = {"normale": 0.7, "arrabbiata": 0.55, "scioccata": 1.35, "preoccupata": 0.95}[mood]
    h = 24 * open_
    d.ellipse((cx - w, cy - h, cx + w, cy + h), fill=(246, 240, 232, 255))
    look = {"normale": 16 * side * 0 + 18, "arrabbiata": 0, "scioccata": 0, "preoccupata": -6}[mood]
    ir = 19 if mood != "scioccata" else 15
    ix = cx + look
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse((cx - w, cy - h, cx + w, cy + h), fill=255)
    iris = layer()
    di = ImageDraw.Draw(iris)
    di.ellipse((ix - ir, cy - ir, ix + ir, cy + ir), fill=(96, 60, 34, 255))
    di.ellipse((ix - ir * 0.5, cy - ir * 0.5, ix + ir * 0.5, cy + ir * 0.5), fill=(15, 10, 8, 255))
    di.ellipse((ix - 10, cy - 12, ix - 3, cy - 5), fill=(255, 255, 255, 255))
    return (iris, m, (cx, cy, w, h))


def eyes_and_brows(im, mood):
    lids = []
    for side in (-1, 1):
        cx, cy = CX + side * 72, CY - 20
        lay = layer()
        d = ImageDraw.Draw(lay)
        r = eye(d, cx, cy, mood, side)
        im = comp(im, lay)
        if r:
            iris, m, box = r
            im.paste(Image.alpha_composite(im, iris), (0, 0), m)
            lids.append(box)
    lay = layer()
    d = ImageDraw.Draw(lay)
    for (cx, cy, w, h) in lids:
        d.arc((cx - w - 2, cy - h - 2, cx + w + 2, cy + h + 2), 190, 350, fill=(30, 18, 14, 255), width=8)   # linea delle ciglia
        d.arc((cx - w, cy - h - 22, cx + w, cy + h + 6), 205, 335, fill=(150, 90, 70, 150), width=4)          # piega palpebra
        for k in range(5):                                                                                    # zampe di gallina
            a = math.radians(-20 + k * 10)
            sx = cx + (w + 10) * (1 if cx > CX else -1)
            d.line((sx, cy + k * 4 - 6, sx + math.cos(a) * 22 * (1 if cx > CX else -1), cy + k * 4 - 6 + math.sin(a) * 6), fill=(150, 90, 70, 110), width=3)
    # sopracciglia
    shapes = {
        "normale": [((-120, -86), (-40, -78)), ((40, -100), (120, -112))],     # uno alzato: sospettosa
        "felice": [((-120, -92), (-36, -102)), ((36, -102), (120, -92))],
        "arrabbiata": [((-122, -100), (-34, -66)), ((34, -66), (122, -100))],
        "scioccata": [((-120, -116), (-36, -124)), ((36, -124), (120, -116))],
        "preoccupata": [((-120, -78), (-34, -104)), ((34, -104), (120, -78))],
    }[mood]
    for (a, b) in shapes:
        x0, y0 = CX + a[0], CY + a[1]
        x1, y1 = CX + b[0], CY + b[1]
        d.line((x0, y0, x1, y1), fill=(48, 30, 22, 255), width=17)
        d.ellipse((x0 - 8, y0 - 8, x0 + 8, y0 + 8), fill=(48, 30, 22, 255))
    im = comp(im, blurred(lay, 1.0))
    # occhiali da lettura con catenella
    g = layer()
    dg = ImageDraw.Draw(g)
    for side in (-1, 1):
        cx, cy = CX + side * 74, CY - 2
        dg.rounded_rectangle((cx - 60, cy - 40, cx + 60, cy + 38), 26, fill=(255, 255, 255, 22), outline=(200, 160, 70, 255), width=6)
        dg.line((cx - 40, cy - 30, cx - 20, cy - 34), fill=(255, 255, 255, 120), width=5)
    dg.arc((CX - 16, CY - 30, CX + 16, CY - 4), 200, 340, fill=(200, 160, 70, 255), width=6)
    for side in (-1, 1):
        pts = [(CX + side * (134 + i * 3), CY - 10 + i * i * 1.6 + i * 6) for i in range(0, 22)]
        dg.line(pts, fill=(214, 180, 90, 255), width=4)
    return comp(im, g)


def mouth(im, mood):
    lay = layer()
    d = ImageDraw.Draw(lay)
    lip = (178, 38, 56, 255)
    mx, my = CX + 4, CY + 128
    if mood == "normale":   # labbra strette, smorfia di sospetto
        d.polygon([(mx - 52, my + 4), (mx - 10, my - 8), (mx + 4, my - 4), (mx + 18, my - 9), (mx + 56, my - 6), (mx + 20, my + 4), (mx - 10, my + 6)], fill=lip)
        d.polygon([(mx - 50, my + 5), (mx + 54, my - 5), (mx + 20, my + 20), (mx - 16, my + 20)], fill=(160, 32, 50, 255))
        d.line((mx - 50, my + 4, mx + 56, my - 6), fill=(90, 20, 30, 255), width=4)
    elif mood == "felice":
        d.chord((mx - 78, my - 40, mx + 78, my + 56), 0, 180, fill=(70, 18, 24, 255))
        d.rectangle((mx - 60, my + 8, mx + 60, my + 22), fill=(248, 244, 236, 255))
        d.arc((mx - 80, my - 42, mx + 80, my + 60), 0, 180, fill=lip, width=14)
        d.line((mx - 80, my + 8, mx + 80, my + 8), fill=lip, width=9)
    elif mood == "arrabbiata":
        d.rounded_rectangle((mx - 70, my - 30, mx + 70, my + 78), 40, fill=(60, 12, 16, 255))
        d.rectangle((mx - 52, my - 28, mx + 52, my - 10), fill=(246, 240, 230, 255))
        d.ellipse((mx - 40, my + 30, mx + 40, my + 74), fill=(200, 80, 90, 255))
        d.rounded_rectangle((mx - 74, my - 34, mx + 74, my + 82), 44, outline=lip, width=14)
    elif mood == "scioccata":
        d.ellipse((mx - 34, my - 26, mx + 34, my + 62), fill=(60, 12, 16, 255))
        d.ellipse((mx - 34, my - 26, mx + 34, my + 62), outline=lip, width=13)
    else:  # preoccupata
        pts = [(mx - 50 + i * 10, my + 10 - 8 * math.sin(i / 10 * math.pi) + (6 if i in (0, 10) else 0)) for i in range(11)]
        d.line(pts, fill=lip, width=16)
    im = comp(im, blurred(lay, 1.0))
    hi = layer()
    ImageDraw.Draw(hi).ellipse((mx - 20, my - 14, mx + 10, my - 6), fill=(255, 220, 220, 90))
    return comp(im, blurred(hi, 3))


def hair_front(im, rng):
    lay = layer()
    d = ImageDraw.Draw(lay)
    for _ in range(70):
        a = rng.uniform(-math.pi * 0.95, -math.pi * 0.05)
        x = CX + math.cos(a) * 165
        y = CY - 150 + math.sin(a) * 85
        rr = rng.uniform(24, 40)
        c = int(rng.integers(40, 76))
        d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(c, int(c * 0.66), int(c * 0.48), 255))
    im = comp(im, blurred(lay, 1.0))
    # bigodini
    cur = layer()
    dc = ImageDraw.Draw(cur)
    specs = [(-130, -250, -25, (238, 132, 168)), (-45, -285, -8, (120, 170, 230)), (45, -285, 8, (238, 132, 168)), (130, -250, 25, (120, 170, 230))]
    for dx, dy, ang, col in specs:
        cx, cy = CX + dx, CY + dy
        r = layer()
        dr = ImageDraw.Draw(r)
        dr.rounded_rectangle((cx - 52, cy - 34, cx + 52, cy + 34), 30, fill=col + (255,))
        for k in range(-40, 44, 13):
            dr.line((cx + k, cy - 30, cx + k, cy + 30), fill=tuple(int(v * 0.78) for v in col) + (255,), width=5)
        dr.rounded_rectangle((cx - 48, cy - 30, cx + 48, cy - 16), 8, fill=(255, 255, 255, 90))
        r = r.rotate(ang, center=(cx, cy), resample=Image.BICUBIC)
        cur = comp(cur, r)
    sh = blurred(cur.split()[3].point(lambda v: v * 0.5), 10)
    shadow = Image.new("RGBA", (S, S), (40, 20, 10, 0))
    shadow.putalpha(sh)
    im = comp(im, ImageChops.offset(shadow, 6, 12))
    return comp(im, cur)


def extras(im, mood):
    lay = layer()
    d = ImageDraw.Draw(lay)
    if mood == "arrabbiata":
        # vena sulla fronte e cucchiaio di legno brandito
        d.line([(CX + 80, CY - 190), (CX + 96, CY - 170), (CX + 82, CY - 150), (CX + 98, CY - 130)], fill=(160, 40, 50, 230), width=9)
        spoon = layer()
        ds = ImageDraw.Draw(spoon)
        ds.rounded_rectangle((860, 240, 894, 1100), 15, fill=(176, 120, 70, 255))
        ds.line((870, 300, 870, 1100), fill=(205, 150, 95, 255), width=6)
        ds.ellipse((818, 120, 936, 292), fill=(186, 130, 78, 255))
        ds.ellipse((840, 142, 912, 270), fill=(158, 102, 56, 255))
        spoon = spoon.rotate(-14, center=(876, 640), resample=Image.BICUBIC)
        sh = blurred(spoon.split()[3].point(lambda v: v * 0.45), 12)
        shadow = Image.new("RGBA", (S, S), (30, 15, 5, 0))
        shadow.putalpha(sh)
        im = comp(im, ImageChops.offset(shadow, -10, 14))
        im = comp(im, spoon)
    elif mood == "scioccata":
        d.polygon([(CX + 175, CY - 120), (CX + 160, CY - 80), (CX + 190, CY - 80)], fill=(180, 220, 255, 230))
        d.ellipse((CX + 158, CY - 96, CX + 192, CY - 62), fill=(180, 220, 255, 230))
        d.ellipse((CX + 166, CY - 90, CX + 176, CY - 80), fill=(255, 255, 255, 230))
    elif mood == "preoccupata":
        d.ellipse((CX + 60, CY + 6, CX + 80, CY + 34), fill=(190, 225, 255, 200))
    return comp(im, blurred(lay, 0.8))


def finish(im, rng, mood):
    im = blurred(im, 1.1)
    arr = np.asarray(im).astype(np.float32) / 255
    rgb = arr[..., :3]
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S - 0.5
    vig = 1 - 0.55 * (xx ** 2 + yy ** 2) ** 1.2 * 2.2
    rgb = rgb * vig[..., None]
    rgb = rgb * np.array([1.04, 1.0, 0.94])                       # tono caldo
    rgb = (rgb - 0.5) * 1.06 + 0.5                                 # contrasto
    rgb += rng.normal(0, 0.018, rgb.shape)                         # grana fotografica
    out = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((384, 384), Image.LANCZOS)
    mask = Image.new("L", (384 * 4, 384 * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 384 * 4 - 1, 384 * 4 - 1), 60 * 4, fill=255)
    out.putalpha(mask.resize((384, 384), Image.LANCZOS))
    return out


def portrait(mood):
    rng = np.random.default_rng(42)
    im = background(rng)
    im = hair_back(im, np.random.default_rng(5))
    im = body(im)
    im = neck(im)
    im = face(im, mood)
    im = shading(im, mood)
    im = eyes_and_brows(im, mood)
    im = mouth(im, mood)
    im = hair_front(im, np.random.default_rng(9))
    im = extras(im, mood)
    finish(im, rng, mood).save(f"{OUT}/{mood}.png", optimize=True)


if __name__ == "__main__":
    for m in ("normale", "felice", "arrabbiata", "scioccata", "preoccupata"):
        portrait(m)
        print("ok", m)
