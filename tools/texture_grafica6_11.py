#!/usr/bin/env python3
"""Texture PBR del rifacimento grafico dei livelli 6-11 (stesso formato di genera_texture.py:
<nome>_a.jpg colore, <nome>_n.png normal map, <nome>_o.png R=AO G=ruvidezza B=metallo).
Uso: python3 tools/texture_grafica6_11.py [nome ...]   (senza nomi: tutte)
"""
import sys, math
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFilter
import genera_texture as G
from genera_texture import fbm, blur, lerp, c, save, noise

FONTS = G.FONTS


def F(size, bold=True):
    return G.font("dejavu/DejaVuSans-Bold.ttf" if bold else "dejavu/DejaVuSans.ttf", size)


def tileable_dots(S, n, rmin, rmax, rng):
    """macchie/sassolini sparsi, ripetibili: restituisce (altezza, indice)"""
    h = np.zeros((S, S), np.float32)
    for _ in range(n):
        x, y = rng.uniform(0, S, 2)
        r = rng.uniform(rmin, rmax)
        for dx in (-S, 0, S):
            for dy in (-S, 0, S):
                cv2.circle(h, (int(x + dx), int(y + dy)), int(r), float(rng.uniform(0.5, 1.0)), -1, cv2.LINE_AA)
    return h


# ---------------------------------------------------------------- auto

def plastica_auto():
    # plastica goffrata del cruscotto (grana fine a buccia d'arancia)
    S = 512
    rng = np.random.default_rng(101)
    g1 = fbm(S, S, 128, 128, 2, rng)
    g2 = fbm(S, S, 32, 32, 3, rng)
    pits = blur(rng.random((S, S)).astype(np.float32), 1.2)
    hm = g1 * 2.2 + (pits > 0.53) * 1.2 + g2 * 0.6
    col = np.ones((S, S, 3), np.float32) * c(150, 150, 152) * (0.93 + 0.07 * g2)[..., None]
    rough = np.clip(0.62 + 0.18 * g1, 0, 1)
    save("plastica_auto", col, hm, 0.9 + 0.1 * g1, rough)


def gomma():
    # gomma della ruota: righe sottili concentriche (lungo U) e grana
    S = 256
    rng = np.random.default_rng(102)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    rib = 0.5 + 0.5 * np.sin(yy / S * 2 * np.pi * 24)
    g = fbm(S, S, 64, 64, 2, rng)
    col = np.ones((S, S, 3), np.float32) * c(150, 150, 152) * (0.85 + 0.1 * g)[..., None]
    hm = rib * 0.8 + g * 0.8
    save("gomma", col, hm, 0.9 + 0.1 * rib, np.clip(0.82 + 0.1 * g, 0, 1))


def tessuto_sedile():
    # tessuto dei sedili: trama a spina con fili in rilievo e qualche pallino
    S = 512
    rng = np.random.default_rng(103)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    w = 8.0
    herring = np.sin((xx + np.abs(((yy // 32) % 2) * 2 - 1) * yy) / w * np.pi)
    fuzz = fbm(S, S, 96, 96, 2, rng)
    spk = (rng.random((S, S)) > 0.985).astype(np.float32)
    col = np.ones((S, S, 3), np.float32) * c(170, 172, 180) * (0.78 + 0.12 * herring + 0.1 * fuzz)[..., None]
    col = lerp(col, c(220, 225, 240), blur(spk, 0.6) * 0.8)
    hm = herring * 1.2 + fuzz * 1.0
    save("tessuto_sedile", col, hm, 0.85 + 0.15 * (herring * 0.5 + 0.5), np.clip(0.92 + 0.05 * fuzz, 0, 1))


def pelle_volante():
    # pelle del volante: pori fitti e cuciture
    S = 512
    rng = np.random.default_rng(104)
    pores = blur(rng.random((S, S)).astype(np.float32), 1.5)
    g = fbm(S, S, 24, 24, 4, rng)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    stitch = ((np.abs(xx - S * 0.5) < 3) & ((yy % 16) < 9)).astype(np.float32)
    col = np.ones((S, S, 3), np.float32) * c(36, 34, 34) * (0.85 + 0.25 * g)[..., None]
    col = lerp(col, c(120, 118, 112), blur(stitch, 0.7))
    hm = -(pores > 0.52).astype(np.float32) * 1.5 + g * 3.0 + stitch * 2.0
    save("pelle_volante", col, hm, 0.95 - 0.1 * (pores > 0.52).astype(np.float32), np.clip(0.5 + 0.15 * g, 0, 1))


def strumenti():
    # quadro strumenti: tachimetro (0-180 km/h) a sinistra e contagiri (0-8) a destra
    W, H = 1024, 512
    img = Image.new("RGB", (W, H), (8, 9, 12))
    d = ImageDraw.Draw(img)
    for k, (cx, maxv, step, lab, red) in enumerate([(256, 180, 20, "km/h", None), (768, 8, 1, "x1000 rpm", 6)]):
        cy = 256
        R = 230
        d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(14, 16, 22), outline=(170, 175, 185), width=6)
        d.ellipse([cx - R + 14, cy - R + 14, cx + R - 14, cy + R - 14], outline=(40, 44, 55), width=2)
        a0, a1 = math.radians(225), math.radians(-45)
        n = int(maxv / step)
        for i in range(n * 5 + 1):
            v = i / (n * 5)
            a = a0 + (a1 - a0) * v
            big = i % 5 == 0
            r1 = R - 22
            r2 = R - (60 if big else 40)
            colr = (240, 70, 60) if red is not None and v * maxv >= red else (235, 238, 245)
            d.line([(cx + math.cos(a) * r1, cy - math.sin(a) * r1), (cx + math.cos(a) * r2, cy - math.sin(a) * r2)], fill=colr, width=6 if big else 3)
            if big:
                val = int(round(v * maxv))
                t = str(val)
                fnt = F(31)
                tw = d.textlength(t, font=fnt)
                rt = R - 98
                d.text((cx + math.cos(a) * rt - tw / 2, cy - math.sin(a) * rt - 22), t, font=fnt, fill=colr)
        fnt2 = F(26, False)
        tw = d.textlength(lab, font=fnt2)
        d.text((cx - tw / 2, cy + 70), lab, font=fnt2, fill=(150, 160, 180))
        if k == 0:
            d.rounded_rectangle([cx - 70, cy + 120, cx + 70, cy + 165], 8, fill=(30, 60, 40))
            d.text((cx - 56, cy + 124), "012 345", font=F(30), fill=(140, 255, 170))
        else:
            # spie
            for j, col in enumerate([(255, 180, 40), (60, 200, 255), (255, 60, 50)]):
                d.ellipse([cx - 70 + j * 50, cy + 125, cx - 46 + j * 50, cy + 149], fill=tuple(int(v * 0.35) for v in col))
    a = np.asarray(img).astype(np.float32) / 255.0
    save("strumenti", a)


def radio():
    W, H = 512, 256
    img = Image.new("RGB", (W, H), (10, 12, 16))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([12, 12, W - 12, H - 12], 18, fill=(18, 30, 50))
    d.text((34, 30), "RADIO MARIA", font=F(40), fill=(150, 220, 255))
    d.text((34, 90), "FM 105.7  -  Il rosario", font=F(26, False), fill=(120, 170, 210))
    d.text((34, 140), "delle 15:00", font=F(26, False), fill=(120, 170, 210))
    for i in range(16):
        h = 20 + int(30 * abs(math.sin(i * 1.7)))
        d.rectangle([34 + i * 26, 230 - h, 52 + i * 26, 230], fill=(60, 140, 220))
    save("radio", np.asarray(img).astype(np.float32) / 255.0)


def facciata():
    # facciata di condominio: intonaco con macchie di umidita' in basso e colature sotto le finestre
    S = 1024
    rng = np.random.default_rng(105)
    g = fbm(S, S, 6, 6, 6, rng)
    fine = fbm(S, S, 128, 128, 2, rng)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    streak = blur(np.clip(noise(S, S, 4, 64, rng) - 0.55, 0, 1) * 3.0, 2.0) * (0.5 + 0.5 * yy)
    col = np.ones((S, S, 3), np.float32) * (0.92 + 0.08 * g)[..., None] * (0.94 + 0.06 * fine)[..., None]
    col *= (1.0 - 0.25 * streak)[..., None]
    hm = fine * 4.0 + g * 2.0
    save("facciata", col, hm, 1.0 - 0.2 * streak, np.clip(0.85 + 0.1 * fine, 0, 1))


def fogliame():
    # chioma fitta: tante foglie ovali sovrapposte, luce dall'alto, buchi scuri tra le foglie
    S = 1024
    rng = np.random.default_rng(106)
    col = np.zeros((S, S, 3), np.float32)
    hm = np.zeros((S, S), np.float32)
    base = c(40, 62, 30)
    col[:] = base * 0.45
    img_h = np.zeros((S, S), np.float32)
    for i in range(5200):
        x, y = rng.uniform(0, S, 2)
        L = rng.uniform(14, 30)
        a = rng.uniform(0, math.pi)
        shade = rng.uniform(0.55, 1.15)
        tone = lerp(c(58, 92, 38)[None, None, :] * np.ones((1, 1, 3), np.float32), c(110, 140, 52)[None, None, :] * np.ones((1, 1, 3), np.float32), np.array([[rng.uniform(0, 1)]], np.float32))[0, 0]
        for dx in (-S, 0, S):
            for dy in (-S, 0, S):
                cx, cy = int(x + dx), int(y + dy)
                if -40 < cx < S + 40 and -40 < cy < S + 40:
                    cv2.ellipse(col, (cx, cy), (int(L), int(L * 0.42)), math.degrees(a), 0, 360, tuple(float(v) for v in tone * shade), -1, cv2.LINE_AA)
                    cv2.ellipse(img_h, (cx, cy), (int(L), int(L * 0.42)), math.degrees(a), 0, 360, float(i) / 5200.0 + 0.2, -1, cv2.LINE_AA)
                    cv2.line(col, (int(cx - math.cos(a) * L * 0.8), int(cy - math.sin(a) * L * 0.8)), (int(cx + math.cos(a) * L * 0.8), int(cy + math.sin(a) * L * 0.8)), tuple(float(v) for v in tone * shade * 0.75), 1, cv2.LINE_AA)
    hm = blur(img_h, 1.5) * 25.0
    ao = np.clip(0.35 + img_h * 0.9, 0, 1)
    col *= (0.6 + 0.5 * ao)[..., None]
    save("fogliame", col, hm, ao, np.full((S, S), 0.7, np.float32))


def corteccia():
    S = 512
    rng = np.random.default_rng(107)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    warp = fbm(S, S, 4, 16, 3, rng)
    ridges = np.abs(np.sin((xx / S * 10 + warp * 1.5) * np.pi))
    cracks = fbm(S, S, 6, 40, 4, rng)
    hm = ridges ** 0.5 * 10 + cracks * 6
    col = lerp(c(50, 40, 32), c(118, 102, 86), np.clip(ridges ** 0.7 * 0.8 + cracks * 0.3, 0, 1))
    save("corteccia", col, hm, 0.5 + 0.5 * ridges ** 0.5, np.full((S, S), 0.9, np.float32))


def vetrina():
    # vetrina di un negozio vista da fuori: interno sfocato, scaffali e luce
    W, H = 512, 256
    rng = np.random.default_rng(108)
    img = Image.new("RGB", (W, H), (40, 36, 34))
    d = ImageDraw.Draw(img)
    for row in range(3):
        y = 50 + row * 65
        d.rectangle([0, y + 40, W, y + 46], fill=(90, 80, 70))
        x = 6
        while x < W:
            w = int(rng.integers(12, 40))
            h = int(rng.integers(18, 40))
            colr = tuple(int(v) for v in rng.integers(60, 230, 3))
            d.rectangle([x, y + 40 - h, x + w, y + 40], fill=colr)
            x += w + int(rng.integers(2, 8))
    img = img.filter(ImageFilter.GaussianBlur(2.5))
    a = np.asarray(img).astype(np.float32) / 255.0
    yy = np.linspace(0, 1, H)[:, None, None]
    a = a * (0.7 + 0.5 * (1 - yy)) + 0.06
    save("vetrina", a)


def marmo_scacchi():
    # pavimento di chiesa: quadroni di marmo bianco e grigio-rosa a scacchiera, fughe sottili
    S = 1024
    rng = np.random.default_rng(109)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    n = 2
    cell = ((np.floor(xx * n) + np.floor(yy * n)) % 2).astype(np.float32)
    warp = fbm(S, S, 4, 4, 6, rng)
    v = np.sin((xx * 3.0 + yy * 4.0 + warp * 5.0) * np.pi * 2.0)
    vein = np.clip(1.0 - np.abs(v) * 6.0, 0, 1) ** 2
    cloud = fbm(S, S, 8, 8, 5, rng)
    light = lerp(c(236, 232, 224), c(214, 208, 198), cloud) * (1 - 0.35 * vein)[..., None]
    dark = lerp(c(120, 100, 98), c(92, 76, 74), cloud) * (1 + 0.5 * vein)[..., None]
    col = lerp(light, dark, cell)
    fx = np.abs((xx * n) % 1.0 - 0.5)
    fy = np.abs((yy * n) % 1.0 - 0.5)
    joint = np.clip((np.maximum(fx, fy) - 0.496) * 300, 0, 1)
    col = col * (1 - 0.5 * joint)[..., None]
    wear = fbm(S, S, 3, 3, 4, rng)
    rough = np.clip(0.18 + 0.25 * wear + 0.5 * joint, 0, 1)
    save("marmo_scacchi", col, cloud * 1.5 - joint * 4.0, 1 - 0.4 * joint, rough)


def cielo_stelle():
    # volta blu con le stelle dorate (come nelle chiese antiche)
    S = 512
    rng = np.random.default_rng(110)
    img = Image.new("RGB", (S, S), (22, 40, 98))
    d = ImageDraw.Draw(img)
    for _ in range(60):
        x, y = rng.uniform(0, S, 2)
        r = rng.uniform(6, 11)
        pts = []
        for k in range(10):
            a = math.pi / 2 + k * math.pi / 5
            rr = r if k % 2 == 0 else r * 0.42
            pts.append((x + math.cos(a) * rr, y - math.sin(a) * rr))
        d.polygon(pts, fill=(232, 186, 78))
    a = np.asarray(img).astype(np.float32) / 255.0
    g = fbm(S, S, 6, 6, 4, rng)
    a = a * (0.82 + 0.25 * g)[..., None]
    gold = (a[..., 0] > 0.6).astype(np.float32)
    save("cielo_stelle", a, gold * 2.0 + g, None, np.clip(0.8 - 0.5 * gold, 0, 1), gold * 0.8)


ALL = {k: v for k, v in list(globals().items()) if callable(v) and k in (
    "plastica_auto", "gomma", "tessuto_sedile", "pelle_volante", "strumenti", "radio", "facciata", "fogliame", "corteccia", "vetrina", "marmo_scacchi", "cielo_stelle")}

if __name__ == "__main__":
    names = sys.argv[1:] or list(ALL)
    for n in names:
        ALL[n]()
        print("ok", n)
