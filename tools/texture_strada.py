#!/usr/bin/env python3
"""Texture della strada del centro storico (livello 3, la fuga), di notte dopo la pioggia.
Uso: python3 tools/texture_strada.py           (tutte)
     python3 tools/texture_strada.py sampietrini (solo una: nome della funzione senza make_)
Nomi propri, non tocca le texture dei livelli 1 e 2.
"""
import os, sys, math
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_texture import OUT, fbm, blur, lerp, c, save  # noqa: E402


def wet_mask(S, rng, amount=0.38):
    """Zone bagnate e pozzanghere (1 = acqua): macchie morbide, ripetibili."""
    m = fbm(S, S, 3, 3, 4, rng)
    return np.clip((m - (1 - amount)) * 5.0, 0, 1)


def make_cobbles():
    """Sampietrini di basalto a file sfalsate, fughe di sabbia scura, pietre consumate e lucide,
    pozzanghere (nelle pozzanghere: colore piu' scuro, rilievo piatto, superficie a specchio)."""
    S = 1024
    rng = np.random.default_rng(401)
    n = 10                                   # pietre per lato (texture = 1 m)
    p = S / n
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    row = np.floor(yy / p)
    xs = xx + (row % 2) * p * 0.5                     # file sfalsate di mezza pietra
    col = np.floor(np.mod(xs, S) / p)
    lx = np.mod(xs, p) / p - 0.5
    ly = np.mod(yy, p) / p - 0.5
    sid = (row * n + col).astype(int) % (n * n)
    # forma: quadrato molto arrotondato, un po' irregolare per pietra
    jit = rng.uniform(0.86, 1.0, (n * n, 2))
    ax = np.abs(lx) / (0.5 * jit[sid, 0])
    ay = np.abs(ly) / (0.5 * jit[sid, 1])
    d = (ax ** 4 + ay ** 4) ** 0.25
    rough_edge = (fbm(S, S, 40, 40, 2, rng) - 0.5) * 0.12
    stone = np.clip((0.93 - d + rough_edge) * 12.0, 0, 1)
    dome = np.clip(1.0 - d ** 2, 0, 1) * stone
    tone = rng.uniform(0.0, 1.0, n * n)[sid]
    grain = fbm(S, S, 128, 128, 2, rng)
    speck = (rng.random((S, S)) > 0.985).astype(np.float32)
    base = lerp(c(48, 47, 50), c(92, 88, 86), np.clip(tone * 0.6 + grain * 0.5, 0, 1))
    base = lerp(base, c(140, 130, 118), speck * 0.4)
    joint = c(30, 26, 22) * (0.8 + 0.4 * fbm(S, S, 16, 16, 2, rng))[..., None]
    col_img = lerp(joint, base, stone)
    # strada umida in modo uniforme (le pozzanghere vere sono "decal" sparse a caso nel gioco:
    # se fossero qui si ripeterebbero ogni metro)
    col_img *= 0.8
    hm = dome * 5.0 + grain * 0.6
    rough = np.clip(0.36 - 0.16 * dome * stone + 0.3 * (1 - stone) + 0.06 * grain, 0.08, 1)
    ao = np.clip(0.55 + 0.45 * stone, 0, 1)
    save("sampietrini", col_img, hm, ao, rough)


def make_slabs():
    """Lastre di pietra del marciapiede (40 x 60 cm sfalsate), macchie e bordi consumati."""
    S = 1024
    rng = np.random.default_rng(402)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    rw, rh = S / 2.5, S / 1.66                     # lastre 0.4 x 0.6 m su una texture di 1 m
    row = np.floor(yy / rh)
    xs = np.mod(xx + (row % 2) * rw * 0.5, S)
    colid = np.floor(xs / rw)
    sid = (row * 7 + colid).astype(int) % 40
    gx = np.minimum(np.mod(xs, rw), rw - np.mod(xs, rw))
    gy = np.minimum(np.mod(yy, rh), rh - np.mod(yy, rh))
    gap = np.minimum(gx, gy)
    joint = np.clip(1.0 - gap / 3.0, 0, 1)
    bevel = np.clip(1.0 - gap / 9.0, 0, 1)
    tone = rng.uniform(0, 1, 40)[sid]
    mott = fbm(S, S, 10, 10, 4, rng)
    stain = np.clip((fbm(S, S, 4, 4, 3, rng) - 0.6) * 3, 0, 1)
    col = lerp(c(118, 112, 104), c(160, 152, 140), np.clip(tone * 0.5 + mott * 0.6, 0, 1))
    col = lerp(col, c(70, 66, 60), stain * 0.5)
    col = lerp(col, c(40, 36, 32), joint)
    wet = wet_mask(S, rng, 0.3)
    col *= (1.0 - 0.3 * wet)[..., None]
    hm = mott * 1.5 - bevel * 3
    rough = np.clip((0.7 + 0.1 * mott) * (1 - 0.8 * wet) + 0.06 * wet + 0.2 * joint, 0.03, 1)
    save("lastre", col, hm, 1 - 0.45 * bevel, rough)


def make_old_plaster():
    """Intonaco vecchio quasi neutro (il colore lo da' il materiale: ocra, rosa, giallo...):
    chiazze, colature d'acqua dall'alto, crepe sottili e qualche toppa di intonaco nuovo."""
    S = 1024
    rng = np.random.default_rng(403)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    low = fbm(S, S, 3, 3, 4, rng)
    mid = fbm(S, S, 14, 14, 3, rng)
    fine = fbm(S, S, 160, 160, 1, rng)
    # colature verticali
    streak_src = np.clip((fbm(1, S, 1, 40, 3, rng)[0] - 0.55) * 4, 0, 1)
    streak_len = fbm(1, S, 1, 12, 2, rng)[0]
    streaks = streak_src[None, :] * np.clip(1.0 - (yy / S) / (0.25 + 0.75 * streak_len[None, :]), 0, 1)
    streaks = blur(streaks, 2.0)
    # crepe sottili
    cracks = np.zeros((S, S), np.float32)
    for _ in range(14):
        x, y = rng.uniform(0, S, 2)
        a = rng.uniform(0, math.pi)
        pts = []
        for _ in range(int(rng.integers(8, 20))):
            pts.append((int(x), int(y)))
            a += rng.normal(0, 0.22)
            x += math.cos(a) * rng.uniform(5, 14)
            y += math.sin(a) * rng.uniform(5, 14)
        for i in range(len(pts) - 1):
            cv2.line(cracks, pts[i], pts[i + 1], 1.0, 1, cv2.LINE_AA)
    patch = np.clip((fbm(S, S, 5, 5, 3, rng) - 0.68) * 8, 0, 1)
    lum = 0.86 + 0.1 * low + 0.06 * mid + 0.03 * fine
    col = np.stack([lum, lum * 0.98, lum * 0.95], -1)
    col = lerp(col, c(150, 140, 128), streaks * 0.45)
    col = lerp(col, c(235, 232, 225), patch * 0.35)
    col = lerp(col, c(70, 62, 55), cracks * 0.7)
    hm = mid * 3 + fine * 1.5 - cracks * 2.5 + patch * 0.8
    rough = np.clip(0.86 + 0.08 * fine - 0.1 * streaks, 0, 1)
    save("intonaco_vecchio", np.clip(col, 0, 1), hm, 1 - 0.3 * cracks, rough)


def make_shutters():
    """Persiane verdi a lamelle, vernice un po' scrostata. Un'anta: 512 x 1024."""
    W, H = 512, 1024
    rng = np.random.default_rng(404)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    frame = (xx < 34) | (xx > W - 34) | (yy < 34) | (yy > H - 34) | (np.abs(yy - H * 0.5) < 14)
    slat = np.mod(yy, 30.0) / 30.0
    slat_h = np.where(frame, 0.6, 0.25 + 0.75 * slat)
    groove = np.where(frame, 0.0, np.clip(1 - np.mod(yy, 30.0) / 3.0, 0, 1))
    chip = np.clip((fbm(H, W, 20, 10, 3, rng) - 0.7) * 6, 0, 1)
    dirt = fbm(H, W, 6, 3, 3, rng)
    green = c(38, 78, 52) * (0.85 + 0.25 * dirt)[..., None]
    col = lerp(green, c(150, 130, 100), chip * 0.7)
    col *= (1 - 0.5 * groove)[..., None]
    col *= (0.75 + 0.3 * slat_h)[..., None]
    hm = slat_h * 4 - groove * 2 - chip * 0.6
    rough = np.clip(0.55 + 0.3 * chip - 0.1 * slat_h, 0, 1)
    save("persiana", col, hm, 1 - 0.5 * groove, rough)


def make_door():
    """Portone di legno scuro a riquadri, con borchie."""
    W, H = 512, 1024
    rng = np.random.default_rng(405)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    warp = fbm(H, W, 3, 12, 3, rng)
    grain = (0.5 + 0.5 * np.sin((xx / W * 30 + warp * 4) * 2 * np.pi)) ** 1.5
    fib = fbm(H, W, 300, 6, 2, rng)
    col = lerp(c(46, 28, 18), c(96, 60, 36), np.clip(grain * 0.6 + fib * 0.4, 0, 1))
    hm = grain * 0.8 + fib * 0.4
    # riquadri (bugnato a cornice)
    for (x0, y0, x1, y1) in ((48, 60, W // 2 - 20, 450), (W // 2 + 20, 60, W - 48, 450), (48, 520, W // 2 - 20, H - 70), (W // 2 + 20, 520, W - 48, H - 70)):
        inside = (xx > x0) & (xx < x1) & (yy > y0) & (yy < y1)
        edge = inside & ((xx < x0 + 18) | (xx > x1 - 18) | (yy < y0 + 18) | (yy > y1 - 18))
        hm = np.where(edge, hm - 2.5, hm)
        hm = np.where(inside & ~edge, hm + 2.0, hm)
        col = np.where(edge[..., None], col * 0.7, col)
    seam = np.abs(xx - W / 2) < 3
    col[seam] *= 0.4
    hm = np.where(seam, hm - 4, hm)
    img = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for y in (40, 490, H - 45):
        for x in range(40, W - 30, 54):
            d.ellipse((x - 7, y - 7, x + 7, y + 7), fill=(40, 34, 28))
            d.ellipse((x - 4, y - 5, x + 2, y + 1), fill=(120, 105, 80))
    col = np.asarray(img, np.float32) / 255
    rough = np.clip(0.6 - 0.1 * grain, 0, 1)
    save("portone", col, hm, None, rough)


def make_rolling_shutter():
    """Saracinesca di negozio chiusa: lamiera ondulata, ruggine, scritte scolorite."""
    S = 1024
    rng = np.random.default_rng(406)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    wave = 0.5 + 0.5 * np.sin(yy / S * 2 * np.pi * 34)
    rust = np.clip((fbm(S, S, 6, 6, 4, rng) - 0.62) * 4, 0, 1)
    rust += np.clip(1 - (S - yy) / 120.0, 0, 1) * 0.5 * fbm(S, S, 3, 30, 2, rng)
    rust = np.clip(rust, 0, 1)
    base = lerp(c(120, 124, 128), c(160, 164, 168), wave)
    col = lerp(base, c(120, 66, 34), rust * 0.8)
    img = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    # scarabocchi colorati (graffiti astratti, nessuna scritta)
    for _ in range(5):
        colr = tuple(int(v) for v in rng.choice([[200, 60, 80], [60, 120, 200], [230, 200, 60], [40, 40, 40]]))
        x, y = rng.uniform(100, S - 100, 2)
        pts = []
        for k in range(30):
            pts.append((x + math.sin(k * 0.6) * 60 + k * 9 - 130, y + math.cos(k * 0.9) * 40))
        d.line(pts, fill=colr, width=int(rng.integers(8, 16)), joint="curve")
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    col = np.asarray(img, np.float32) / 255 * (0.9 + 0.1 * wave)[..., None]
    hm = wave * 6 - rust * 0.5
    rough = np.clip(0.45 + 0.4 * rust, 0, 1)
    save("saracinesca", col, hm, None, rough, np.clip(0.7 - rust, 0, 1))


def make_lit_window():
    """Finestra illuminata da dentro: tenda chiara con pieghe, luce calda, ombra di una lampada."""
    W, H = 256, 512
    rng = np.random.default_rng(407)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    folds = 0.5 + 0.5 * np.sin(xx / W * 2 * np.pi * 7 + fbm(H, W, 2, 4, 2, rng) * 3)
    glow = np.exp(-(((xx - W * 0.55) / (W * 0.6)) ** 2 + ((yy - H * 0.45) / (H * 0.5)) ** 2))
    col = lerp(c(120, 70, 30), c(255, 205, 140), np.clip(glow * (0.6 + 0.4 * folds), 0, 1))
    # croce del telaio
    col[(np.abs(xx - W / 2) < 5) | (np.abs(yy - H * 0.38) < 5)] = c(30, 22, 16)
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/finestra_luce_a.jpg", quality=90)


def make_bar_window():
    """Vetrina del bar vista da fuori di notte: bancone, bottiglie sfocate, luce calda."""
    W, H = 1024, 512
    rng = np.random.default_rng(408)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    y = yy / H
    col = lerp(np.broadcast_to(c(90, 50, 24), (H, W, 3)), c(255, 196, 120), np.clip(1 - np.abs(y - 0.35) * 2.2, 0, 1))
    img = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for row in (0.2, 0.42):
        x = 40
        while x < W - 40:
            hh = rng.uniform(40, 70)
            colr = tuple(int(v) for v in rng.choice([[60, 120, 60], [140, 70, 20], [200, 200, 210], [120, 20, 30], [220, 160, 40]]))
            y0 = row * H
            d.rounded_rectangle((x, y0 - hh, x + 18, y0), 6, fill=colr)
            x += rng.uniform(26, 40)
        d.rectangle((0, row * H, W, row * H + 8), fill=(70, 40, 20))
    d.rectangle((0, H * 0.62, W, H), fill=(60, 34, 18))          # bancone
    d.rectangle((0, H * 0.6, W, H * 0.63), fill=(180, 150, 110))
    for x in range(120, W, 260):                                  # sgabelli
        d.rectangle((x, H * 0.72, x + 8, H), fill=(30, 20, 14))
        d.ellipse((x - 30, H * 0.69, x + 38, H * 0.74), fill=(120, 30, 30))
    img = img.filter(ImageFilter.GaussianBlur(6))
    img.save(f"{OUT}/vetrina_bar_a.jpg", quality=90)


def make_puddle():
    """Pozzanghera (decal): colore scuro con trasparenza ai bordi irregolari + ORM quasi a specchio."""
    S = 512
    rng = np.random.default_rng(409)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S - 0.5
    r = np.sqrt(xx ** 2 + yy ** 2)
    edge = fbm(S, S, 6, 6, 4, rng) - 0.5
    m = np.clip((0.36 + edge * 0.28 - r) * 14.0, 0, 1)
    m = blur(m, 2.0)
    rgba = np.zeros((S, S, 4), np.float32)
    rgba[..., :3] = c(14, 14, 18)
    rgba[..., 3] = m * 0.85
    Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA").save(f"{OUT}/pozzanghera_a.png")
    orm = np.stack([np.ones_like(m), 0.02 + 0.0 * m, np.zeros_like(m)], -1)
    Image.fromarray((orm * 255).astype(np.uint8)).save(f"{OUT}/pozzanghera_o.png")


TUTTE = (make_puddle, make_cobbles, make_slabs, make_old_plaster, make_shutters, make_door, make_rolling_shutter, make_lit_window, make_bar_window)

if __name__ == "__main__":
    scelte = sys.argv[1:]
    nomi = {"sampietrini": "make_cobbles", "lastre": "make_slabs", "intonaco": "make_old_plaster", "persiana": "make_shutters",
            "portone": "make_door", "saracinesca": "make_rolling_shutter", "finestra": "make_lit_window", "vetrina": "make_bar_window", "pozzanghera": "make_puddle"}
    for f in TUTTE:
        if not scelte or any(nomi.get(s, s) == f.__name__ for s in scelte):
            f()
            print("ok", f.__name__)
