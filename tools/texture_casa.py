#!/usr/bin/env python3
"""Texture della casa della mamma (livello 5).
Uso: python3 tools/texture_casa.py              (tutte)
     python3 tools/texture_casa.py rovere        (solo una: nome della funzione senza make_)
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_texture import OUT, HERE, fbm, blur, lerp, c, save, wood_field  # noqa: E402

FONT_B = os.path.join(HERE, "..", "assets", "font", "Poppins-Bold.ttf")


def pf(p, s):
    try:
        return ImageFont.truetype(p, s)
    except Exception:
        return ImageFont.load_default()


def tiles(S, nx, ny, grout_px, rng, stagger=False):
    """Restituisce (indice piastrella, distanza dal bordo in px) per una griglia di piastrelle."""
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    tw, th = S / nx, S / ny
    row = np.floor(yy / th)
    xo = xx + (np.mod(row, 2) * tw * 0.5 if stagger else 0)
    col = np.floor(xo / tw)
    lx = np.mod(xo, tw)
    ly = np.mod(yy, th)
    edge = np.minimum(np.minimum(lx, tw - lx), np.minimum(ly, th - ly))
    idx = (row * 97 + np.mod(col, nx)).astype(np.int32)
    return idx, edge, lx / tw, ly / th


def make_oak():
    """Parquet a listoni di rovere chiaro (soggiorno, corridoio, camere)."""
    S = 1024
    rng = np.random.default_rng(701)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    PW = S / 6                                   # 6 listoni sulla larghezza della texture
    plank = np.floor(xx / PW).astype(np.int32)
    seg_len = S / 2
    off = rng.uniform(0, seg_len, 6)[plank]
    seg = np.floor((yy + off) / seg_len).astype(np.int32)
    key = (plank * 7 + seg) % 40
    ring, fib = wood_field(S, rng, 0.014, 0.03, 40, key, xx + key * 37.0)
    tone = rng.uniform(0.85, 1.12, 40)[key]
    base = lerp(c(196, 158, 112), c(150, 108, 66), np.clip(ring * 0.35 + fib * 0.55, 0, 1)) * tone[..., None]
    lx = np.mod(xx, PW)
    ly = np.mod(yy + off, seg_len)
    gap = (np.minimum(lx, PW - lx) < 2.0) | (np.minimum(ly, seg_len - ly) < 2.0)
    base = lerp(base, c(70, 50, 34), gap.astype(np.float32) * 0.85)
    wear = fbm(S, S, 5, 5, 3, rng)
    hm = fib * 1.2 + ring * 0.6 - gap * 3.0
    rough = np.clip(0.42 + 0.2 * fib + 0.12 * wear + gap * 0.3, 0, 1)
    save("rovere", base, hm, 1.0 - gap * 0.4, rough)


def make_kitchen_floor():
    """Gres beige 60x60 della cucina (texture = 1.2 m)."""
    S = 1024
    rng = np.random.default_rng(702)
    idx, edge, u, v = tiles(S, 2, 2, 3, rng)
    tone = (0.94 + 0.08 * rng.random(400))[idx % 400]
    stone = fbm(S, S, 12, 12, 5, rng)
    speck = (rng.random((S, S)) > 0.985).astype(np.float32)
    base = lerp(c(214, 200, 178), c(186, 168, 144), stone) * tone[..., None]
    base = lerp(base, c(140, 120, 100), speck * 0.5)
    grout = np.clip(1.0 - edge / 3.0, 0, 1)
    base = lerp(base, c(150, 140, 128), grout)
    hm = stone * 0.6 - grout * 3.0
    save("gres", base, hm, 1.0 - grout * 0.35, np.clip(0.3 + 0.15 * stone + grout * 0.5, 0, 1))


def make_subway():
    """Piastrelle diamantate bianche del paraschizzi della cucina (10x20, sfalsate)."""
    S = 1024
    rng = np.random.default_rng(703)
    idx, edge, u, v = tiles(S, 5, 10, 3, rng, stagger=True)
    tone = (0.95 + 0.06 * rng.random(2000))[idx % 2000]
    bevel = np.clip(edge / 9.0, 0, 1)
    base = c(238, 236, 230) * tone[..., None]
    grout = np.clip(1.0 - edge / 3.0, 0, 1)
    base = lerp(base, c(170, 166, 158), grout)
    hm = bevel * 6.0
    save("piastrelle_cucina", base, hm, 1.0 - grout * 0.3, np.clip(0.12 + grout * 0.6, 0, 1))


def make_bath():
    """Piastrelle del bagno 20x20 azzurro polvere con qualche decoro."""
    S = 1024
    rng = np.random.default_rng(704)
    idx, edge, u, v = tiles(S, 5, 5, 3, rng)
    tone = (0.93 + 0.08 * rng.random(600))[idx % 600]
    base = c(150, 190, 205) * tone[..., None]
    deco = (rng.random(600) < 0.12)[idx % 600]
    r = np.sqrt((u - 0.5) ** 2 + (v - 0.5) ** 2)
    flower = deco & (np.abs(np.sin(np.arctan2(v - 0.5, u - 0.5) * 4.0)) * 0.18 + 0.12 > r)
    base = lerp(base, c(40, 80, 130), flower.astype(np.float32) * 0.85)
    grout = np.clip(1.0 - edge / 3.0, 0, 1)
    base = lerp(base, c(225, 225, 220), grout)
    save("piastrelle_bagno", base, np.clip(edge / 6.0, 0, 1) * 4.0, 1.0 - grout * 0.3, np.clip(0.1 + grout * 0.6, 0, 1))


def make_sofa_fabric():
    """Tessuto del divano: trama a canestro, verde salvia."""
    S = 512
    rng = np.random.default_rng(705)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    P = 8.0
    wx = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / P)
    wy = 0.5 + 0.5 * np.sin(yy * 2 * np.pi / P)
    check = (np.mod(np.floor(xx / P) + np.floor(yy / P), 2)).astype(np.float32)
    weave = np.where(check > 0.5, wx, wy)
    slub = fbm(S, S, 40, 8, 2, rng)
    base = lerp(c(84, 104, 88), c(132, 150, 128), np.clip(weave * 0.6 + slub * 0.5, 0, 1))
    save("tessuto_divano", base, weave * 2.0 + slub, 0.8 + 0.2 * weave, np.full((S, S), 0.95, np.float32))


def make_denim():
    """Jeans: twill diagonale blu con fili bianchi."""
    S = 512
    rng = np.random.default_rng(706)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    tw = 0.5 + 0.5 * np.sin((xx + yy) * 2 * np.pi / 6.0)
    thread = fbm(S, S, 256, 6, 2, rng)
    fade = fbm(S, S, 4, 4, 3, rng)
    base = lerp(c(30, 44, 74), c(78, 98, 136), np.clip(tw * 0.45 + thread * 0.4 + fade * 0.3 - 0.1, 0, 1))
    save("jeans", base, tw * 1.5 + thread, None, np.full((S, S), 0.92, np.float32))


def make_rug():
    """Tappeto persiano della nonna: bordo, medaglione centrale, motivi ripetuti (tutto inventato)."""
    W, H = 1024, 1536
    rng = np.random.default_rng(707)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    u = (xx / W) * 2 - 1
    v = (yy / H) * 2 - 1
    red = c(128, 30, 32)
    navy = c(30, 36, 66)
    cream = c(222, 204, 168)
    gold = c(196, 150, 70)
    img = np.ones((H, W, 3), np.float32) * red
    # motivo a losanghe nel campo
    d = np.abs(np.mod(u * 6, 2) - 1) + np.abs(np.mod(v * 9, 2) - 1)
    img = lerp(img, navy, (np.abs(d - 0.9) < 0.12).astype(np.float32))
    img = lerp(img, gold, (d < 0.25).astype(np.float32) * 0.9)
    # medaglione
    m = np.abs(u) * 1.0 + np.abs(v) * 0.8
    img = lerp(img, navy, ((m < 0.55) & (m > 0.48)).astype(np.float32))
    img = lerp(img, cream, (m < 0.48).astype(np.float32))
    petals = np.cos(np.arctan2(v, u) * 8) * 0.08 + 0.3
    img = lerp(img, red, (m < petals).astype(np.float32))
    img = lerp(img, gold, (m < 0.1).astype(np.float32))
    # bordi
    b = np.minimum(1 - np.abs(u), (1 - np.abs(v)) * H / W)
    img = lerp(img, navy, ((b < 0.16) & (b > 0.06)).astype(np.float32))
    zig = (np.abs(np.mod((xx + yy) / 20.0, 2) - 1) < 0.35) & (b < 0.14) & (b > 0.08)
    img = lerp(img, cream, zig.astype(np.float32))
    img = lerp(img, cream, (b < 0.04).astype(np.float32) * 0.7)
    pile = fbm(H, W, 200, 140, 2, rng)
    wear = fbm(H, W, 6, 4, 3, rng)
    img = img * (0.82 + 0.25 * pile)[..., None] * (0.9 + 0.15 * wear)[..., None]
    img = blur(img, 0.8)
    save("tappeto", img, pile * 2.0, None, np.full((H, W), 0.97, np.float32))


def make_sheets():
    """Copriletto matrimoniale a fiori piccoli su fondo crema (stile casa della mamma)."""
    S = 1024
    rng = np.random.default_rng(708)
    im = Image.new("RGB", (S, S), (236, 226, 208))
    d = ImageDraw.Draw(im)
    for _ in range(260):
        x, y = rng.integers(0, S, 2)
        col = [(190, 90, 110), (120, 140, 190), (220, 170, 80)][int(rng.integers(0, 3))]
        for k in range(5):
            a = k * 2 * math.pi / 5 + rng.uniform(0, 1)
            px, py = x + math.cos(a) * 9, y + math.sin(a) * 9
            d.ellipse((px - 6, py - 6, px + 6, py + 6), fill=col)
        d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(240, 220, 120))
        d.line((x, y + 10, x + 14, y + 26), fill=(110, 140, 90), width=3)
    im = im.filter(ImageFilter.GaussianBlur(1.0))
    a = np.asarray(im).astype(np.float32) / 255.0
    weave = fbm(S, S, 256, 256, 1, rng)
    a = a * (0.94 + 0.08 * weave)[..., None]
    save("copriletto", a, weave, None, np.full((S, S), 0.95, np.float32))


def make_wallpaper_home():
    """Carta da parati del soggiorno: righe verticali tenui color sabbia."""
    S = 1024
    rng = np.random.default_rng(709)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    stripe = np.mod(xx, 128.0)
    band = ((stripe > 20) & (stripe < 44)).astype(np.float32)
    thin = ((np.abs(stripe - 70) < 2)).astype(np.float32)
    paper = fbm(S, S, 60, 60, 3, rng)
    base = c(226, 214, 190) * (0.96 + 0.06 * paper)[..., None]
    base = lerp(base, c(208, 190, 160), band * 0.8)
    base = lerp(base, c(190, 160, 120), thin * 0.6)
    save("parati_casa", base, paper * 0.8 + band * 0.6, None, np.full((S, S), 0.8, np.float32))


def make_tv():
    """Schermo della TV: un quiz del pomeriggio inventato (studio blu, scritte, conduttore stilizzato)."""
    W, H = 1024, 576
    rng = np.random.default_rng(710)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    g = np.exp(-(((xx - W * 0.5) / 380) ** 2) - ((yy - H * 0.35) / 260) ** 2)
    img = lerp(np.ones((H, W, 3), np.float32) * c(10, 20, 70), c(60, 120, 230), g)
    for k in range(9):                                   # luci dello studio
        x = 60 + k * 112
        img += c(255, 230, 180) * np.exp(-(((xx - x) / 18) ** 2) - ((yy - 40) / 18) ** 2)[..., None] * 0.9
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.ellipse((440, 150, 584, 300), fill=(230, 180, 150))               # conduttore
    d.rectangle((420, 290, 604, 470), fill=(40, 40, 60))
    d.polygon([(512, 300), (495, 360), (512, 420), (529, 360)], fill=(200, 30, 40))
    d.rounded_rectangle((90, 440, 934, 540), 30, fill=(250, 200, 40))
    d.text((W // 2, 490), "CHI VINCE LA PENTOLA?", font=pf(FONT_B, 44), fill=(60, 20, 10), anchor="mm")
    d.rounded_rectangle((30, 30, 190, 80), 12, fill=(220, 30, 40))
    d.text((110, 55), "IN DIRETTA", font=pf(FONT_B, 24), fill=(255, 255, 255), anchor="mm")
    im = im.filter(ImageFilter.GaussianBlur(1.2))
    im.save(f"{OUT}/tv_quiz_a.jpg", quality=90)


def make_plush():
    """Pile delle ciabatte della mamma (rosa, morbido)."""
    S = 256
    rng = np.random.default_rng(711)
    fur = fbm(S, S, 128, 128, 2, rng)
    tone = fbm(S, S, 8, 8, 2, rng)
    base = lerp(c(196, 98, 128), c(236, 150, 178), np.clip(fur * 0.7 + tone * 0.4, 0, 1))
    save("pile", base, fur * 3.0, 0.75 + 0.25 * fur, np.full((S, S), 1.0, np.float32))


def make_clothes():
    """Atlante di stoffe per la montagna di panni da stirare: 4x4 riquadri (righe, quadri, tinta unita, fiori)."""
    S = 1024
    rng = np.random.default_rng(712)
    im = Image.new("RGB", (S, S))
    d = ImageDraw.Draw(im)
    Q = S // 4
    pal = [(220, 220, 214), (60, 80, 140), (180, 40, 50), (240, 200, 80), (90, 140, 90), (230, 160, 170), (40, 40, 44), (140, 170, 210)]
    for i in range(4):
        for j in range(4):
            x0, y0 = i * Q, j * Q
            a = pal[int(rng.integers(0, 8))]
            b = pal[int(rng.integers(0, 8))]
            d.rectangle((x0, y0, x0 + Q, y0 + Q), fill=a)
            kind = (i + j * 4) % 4
            if kind == 0:
                for k in range(0, Q, 24):
                    d.rectangle((x0 + k, y0, x0 + k + 9, y0 + Q), fill=b)
            elif kind == 1:
                for k in range(0, Q, 32):
                    d.rectangle((x0 + k, y0, x0 + k + 12, y0 + Q), fill=b)
                    d.rectangle((x0, y0 + k, x0 + Q, y0 + k + 12), fill=b)
            elif kind == 2:
                for _ in range(30):
                    px, py = x0 + int(rng.integers(8, Q - 8)), y0 + int(rng.integers(8, Q - 8))
                    d.ellipse((px - 6, py - 6, px + 6, py + 6), fill=b)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32) / 255.0
    weave = fbm(S, S, 300, 300, 1, rng)
    a = a * (0.9 + 0.12 * weave)[..., None]
    save("panni", a, weave * 1.5, None, np.full((S, S), 0.95, np.float32))


def make_apron():
    """Grembiule della mamma: quadretti bianchi e rossi (vichy)."""
    S = 512
    rng = np.random.default_rng(713)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    P = 32.0
    a = (np.mod(xx, P) < P / 2).astype(np.float32)
    b = (np.mod(yy, P) < P / 2).astype(np.float32)
    v = a * 0.5 + b * 0.5
    base = lerp(c(246, 242, 236), c(196, 40, 52), v * v * 0.9 + (a * b) * 0.1)
    weave = fbm(S, S, 128, 128, 1, rng)
    base = base * (0.94 + 0.08 * weave)[..., None]
    save("vichy", base, weave, None, np.full((S, S), 0.9, np.float32))


TUTTE = (make_oak, make_kitchen_floor, make_subway, make_bath, make_sofa_fabric, make_denim, make_rug,
         make_sheets, make_wallpaper_home, make_tv, make_plush, make_clothes, make_apron)

if __name__ == "__main__":
    scelte = sys.argv[1:]
    for f in TUTTE:
        if not scelte or f.__name__[5:] in scelte:
            f()
            print("ok", f.__name__)
