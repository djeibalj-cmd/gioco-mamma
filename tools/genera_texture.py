#!/usr/bin/env python3
"""Genera le texture PBR procedurali del gioco.
Per ogni materiale: <nome>_a.jpg (colore), <nome>_n.png (normal map, Y+), <nome>_o.png (R=AO, G=ruvidezza, B=metallo).
Uso: python3 tools/genera_texture.py
"""
import os, math
import numpy as np
import cv2
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "assets", "tex"))
os.makedirs(OUT, exist_ok=True)
FONTS = "/usr/share/fonts/truetype/"


# ---------------------------------------------------------------- utilita'

def noise(h, w, ch, cw, rng):
    g = rng.random((ch, cw)).astype(np.float32)
    up = cv2.resize(np.tile(g, (3, 3)), (3 * w, 3 * h), interpolation=cv2.INTER_CUBIC)
    return up[h:2 * h, w:2 * w]


def fbm(h, w, ch, cw, octaves, rng, pers=0.5):
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += amp * noise(h, w, ch * 2 ** o, cw * 2 ** o, rng)
        tot += amp
        amp *= pers
    return out / tot


def blur(x, s):
    if x.ndim == 3:
        return gaussian_filter(x, (s, s, 0), mode="wrap")
    return gaussian_filter(x, s, mode="wrap")


def lerp(a, b, t):
    a = np.asarray(a, np.float32)
    b = np.asarray(b, np.float32)
    return a + (b - a) * t[..., None]


def c(r, g, b):
    return np.array([r, g, b], np.float32) / 255.0


def normal_map(hm):
    """hm: altezza in 'pixel'. Restituisce normal map Y+ (OpenGL, come vuole Godot)."""
    gx = (np.roll(hm, -1, 1) - np.roll(hm, 1, 1)) * 0.5
    gy = (np.roll(hm, -1, 0) - np.roll(hm, 1, 0)) * 0.5
    n = np.stack([-gx, gy, np.ones_like(hm)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(name, albedo=None, hm=None, ao=None, rough=None, metal=None):
    if albedo is not None:
        Image.fromarray((np.clip(albedo, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}_a.jpg", quality=92)
    if hm is not None:
        Image.fromarray(normal_map(hm.astype(np.float32))).save(f"{OUT}/{name}_n.png", optimize=True)
    if rough is not None:
        shape = rough.shape
        ao = np.ones(shape, np.float32) if ao is None else ao
        metal = np.zeros(shape, np.float32) if metal is None else metal
        orm = np.stack([ao, rough, metal], -1)
        Image.fromarray((np.clip(orm, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}_o.png", optimize=True)


def font(rel, size):
    try:
        return ImageFont.truetype(FONTS + rel, size)
    except Exception:
        return ImageFont.load_default()


# ---------------------------------------------------------------- legno

def wood_field(S, rng, freq_lo, freq_hi, n_keys, key, xl):
    phase = rng.uniform(0, 8, n_keys)[key]
    freq = rng.uniform(freq_lo, freq_hi, n_keys)[key]
    warp = (fbm(S, S, 3, 18, 3, rng) - 0.5) * 2.0
    fib = fbm(S, S, 3, S // 3, 2, rng)
    t = xl * freq + warp * 2.6 + phase
    ring = (0.5 + 0.5 * np.sin(2 * np.pi * t)) ** 1.7
    return ring, fib


def make_floor():
    S, npl = 1024, 8
    rng = np.random.default_rng(11)
    pw = S // npl
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    pid = (xx // pw).astype(np.int32)
    xl = (xx % pw) / pw
    seg = np.zeros((S, S), np.int32)
    jd = np.minimum(yy, S - yy)
    for p in range(npl):
        cols = slice(p * pw, (p + 1) * pw)
        for j in sorted(rng.integers(150, S - 150, size=int(rng.integers(1, 3)))):
            seg[:, cols] += (yy[:, cols] >= j).astype(np.int32)
            jd[:, cols] = np.minimum(jd[:, cols], np.abs(yy[:, cols] - j))
    key = pid * 3 + np.clip(seg, 0, 2)
    K = npl * 3
    tint = rng.uniform(0.78, 1.18, K)[key]
    shift = rng.uniform(-0.04, 0.04, K)[key]
    ring, fib = wood_field(S, rng, 3.0, 6.0, K, key, xl)
    dark = np.clip(0.55 * ring + 0.45 * fib, 0, 1)
    col = lerp(c(170, 118, 72), c(80, 47, 27), dark) * tint[..., None]
    col[..., 0] += shift
    col[..., 2] -= shift * 0.5
    edge = np.minimum(xl, 1 - xl) * pw
    line = np.clip(np.maximum(1.0 - edge / 2.5, 1.0 - jd / 2.0), 0, 1)
    sc = np.zeros((S, S), np.float32)
    for _ in range(900):
        x0, y0 = rng.uniform(0, S, 2)
        ang = rng.normal(math.pi / 2, 0.15)
        ln = rng.uniform(10, 80)
        cv2.line(sc, (int(x0), int(y0)), (int(x0 + math.cos(ang) * ln), int(y0 + math.sin(ang) * ln)),
                 float(rng.uniform(0.3, 1.0)), 1, cv2.LINE_AA)
    dirt = fbm(S, S, 5, 5, 4, rng)
    col = col * (0.82 + 0.3 * dirt)[..., None] * (1 + 0.15 * sc[..., None])
    col *= (1 - 0.8 * line)[..., None]
    hm = (0.9 * ring + 0.6 * fib) * 0.7 - 2.5 * line - 0.5 * sc
    rough = np.clip(0.38 + 0.25 * fbm(S, S, 8, 8, 3, rng) + 0.25 * sc + 0.5 * line, 0, 1)
    ao = 1 - 0.6 * line
    save("pavimento", col, hm, ao, rough)


def make_wood():
    S = 512
    rng = np.random.default_rng(12)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    key = np.zeros((S, S), np.int32)
    ring, fib = wood_field(S, rng, 7.0, 7.0, 1, key, xx / S)
    dark = np.clip(0.6 * ring + 0.4 * fib, 0, 1)
    col = lerp(c(150, 96, 56), c(62, 36, 20), dark)
    col *= (0.9 + 0.2 * fbm(S, S, 4, 4, 3, rng))[..., None]
    hm = (ring + 0.8 * fib) * 0.6
    rough = np.clip(0.42 + 0.2 * fib, 0, 1)
    save("legno", col, hm, None, rough)


# ---------------------------------------------------------------- muri

def make_plaster():
    S = 512
    rng = np.random.default_rng(41)
    low = fbm(S, S, 4, 4, 4, rng)
    mid = fbm(S, S, 16, 16, 4, rng)
    fine = fbm(S, S, 128, 128, 2, rng)
    trowel = fbm(S, S, 3, 30, 3, rng)
    t = 0.5 * low + 0.3 * mid + 0.2 * trowel
    col = c(214, 168, 112) * (0.8 + 0.36 * t)[..., None]
    col[..., 2] *= (0.92 + 0.12 * low)
    spk = (rng.random((S, S)) > 0.997).astype(np.float32)
    col *= (1 - 0.25 * blur(spk, 0.7) * 4)[..., None]
    hm = 5 * mid + 2.0 * fine + 4 * trowel
    rough = np.clip(0.82 + 0.12 * fine, 0, 1)
    save("intonaco", col, hm, None, rough)


def make_brick():
    S, bw, bh, m = 512, 128, 32, 5
    rng = np.random.default_rng(42)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    row = (yy // bh).astype(np.int32)
    xo = (xx + (row % 2) * bw / 2) % S
    col_i = (xo // bw).astype(np.int32)
    bx = xo % bw
    by = yy % bh
    d = np.minimum.reduce([bx - m / 2, bw - m / 2 - bx, by - m / 2, bh - m / 2 - by])
    brick = np.clip(d / 3.0, 0, 1)
    nb = (S // bh) * (S // bw)
    bid = row * (S // bw) + col_i
    tone = rng.uniform(0.75, 1.15, nb)[bid]
    burnt = (rng.random(nb) > 0.85).astype(np.float32)[bid]
    n1 = fbm(S, S, 32, 32, 3, rng)
    bcol = lerp(c(178, 88, 56), c(120, 60, 42), n1 * 0.6 + burnt * 0.5) * tone[..., None]
    mcol = c(176, 164, 144) * (0.85 + 0.3 * fbm(S, S, 64, 64, 2, rng))[..., None]
    col = lerp(mcol, bcol, brick)
    pits = fbm(S, S, 96, 96, 2, rng)
    hm = brick * 6 + pits * 1.5 * brick
    rough = np.clip(0.85 + 0.1 * pits, 0, 1)
    ao = 0.55 + 0.45 * brick
    save("mattoni", col * (0.85 + 0.15 * ao)[..., None], hm, ao, rough)


# ---------------------------------------------------------------- tessuti e pelle

def make_leather():
    S, N = 512, 3
    rng = np.random.default_rng(51)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    a = (xx + yy) * N
    b = (xx - yy) * N
    pillow = (np.abs(np.sin(np.pi * a)) * np.abs(np.sin(np.pi * b))) ** 0.55
    ua = (a % 1.0) - 0.5
    ub = (b % 1.0) - 0.5
    dist = np.sqrt(np.minimum(np.abs(ua), 0.5 - np.abs(ua)) ** 2 + np.minimum(np.abs(ub), 0.5 - np.abs(ub)) ** 2)
    button = np.clip(1 - dist / 0.06, 0, 1)
    grain = fbm(S, S, 96, 96, 2, rng)
    col = c(96, 24, 28) * (0.45 + 0.6 * pillow ** 0.7)[..., None] * (0.9 + 0.2 * grain)[..., None]
    col = lerp(col, c(40, 10, 12), (button > 0.05).astype(np.float32) * 0.7)
    hm = pillow * 22 + grain * 1.2 - button * 6
    rough = np.clip(0.42 + 0.2 * grain - 0.1 * pillow, 0, 1)
    ao = 0.45 + 0.55 * pillow ** 0.5
    save("pelle", col, hm, ao, rough)


def make_cloth():
    S, n = 512, 8
    rng = np.random.default_rng(61)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    cw = S / n
    cx = np.floor(xx / cw).astype(np.int32)
    cy = np.floor(yy / cw).astype(np.int32)
    red = c(176, 30, 38)
    white = c(236, 230, 218)
    hx = (cx % 2).astype(np.float32)
    hy = (cy % 2).astype(np.float32)
    # quadretti stile tovaglia: rosso pieno dove entrambe le righe sono rosse, rosa dove una sola
    mix = blur(0.5 * hx + 0.5 * hy, 1.0)
    col = lerp(white, red, mix)
    weave = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / 4) * np.sin(yy * 2 * np.pi / 4)
    fuzz = fbm(S, S, 64, 64, 2, rng)
    col *= (0.9 + 0.08 * weave + 0.06 * fuzz)[..., None]
    hm = weave * 0.8 + fuzz * 0.6
    rough = np.clip(0.88 + 0.08 * fuzz, 0, 1)
    save("tovaglia", col, hm, None, rough)


def make_skin():
    S = 512
    rng = np.random.default_rng(21)
    low = fbm(S, S, 4, 4, 3, rng)
    pink = fbm(S, S, 6, 6, 3, rng)
    col = c(206, 150, 118) * (0.92 + 0.14 * low)[..., None]
    col[..., 1] *= (0.97 + 0.05 * pink)
    col[..., 2] *= (0.95 + 0.09 * pink)
    vein = np.exp(-((fbm(S, S, 3, 10, 2, rng) - 0.5) / 0.015) ** 2)
    col = lerp(col, c(150, 130, 150), vein * 0.08)
    hair = np.zeros((S, S), np.float32)
    for _ in range(2800):
        x0, y0 = rng.uniform(0, S, 2)
        ang = rng.normal(math.pi / 2, 0.25)
        ln = rng.uniform(5, 13)
        cv2.line(hair, (int(x0), int(y0)), (int(x0 + math.cos(ang) * ln), int(y0 + math.sin(ang) * ln)), 1.0, 1, cv2.LINE_AA)
    hair = np.clip(hair, 0, 1)
    col = lerp(col, c(70, 46, 32), hair * 0.16)
    pores = fbm(S, S, 160, 160, 1, rng)
    for _ in range(40):
        x0, y0 = rng.integers(0, S, 2)
        cv2.circle(col, (int(x0), int(y0)), int(rng.integers(1, 3)), (0.55, 0.36, 0.25), -1, cv2.LINE_AA)
    hm = pores * 1.2 + hair * 0.6
    rough = np.clip(0.5 + 0.15 * pores, 0, 1)
    save("pelle_umana", col, hm, None, rough)


def make_shirt():
    S = 512
    rng = np.random.default_rng(31)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    weave = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / 3) * np.sin(yy * 2 * np.pi / 3)
    folds = 1 - np.abs(2 * fbm(S, S, 6, 2, 3, rng) - 1)
    col = c(236, 237, 240) * (0.8 + 0.18 * folds + 0.03 * weave)[..., None]
    hm = folds * 14 + weave * 0.5
    rough = np.full((S, S), 0.85, np.float32)
    save("camicia", col, hm, None, rough)


# ---------------------------------------------------------------- cibo

def make_bread():
    S = 512
    rng = np.random.default_rng(71)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    v = yy / S  # 0 = bordo del panino, 1 = cima
    m = fbm(S, S, 8, 8, 4, rng)
    crack = np.exp(-((fbm(S, S, 6, 6, 3, rng) - 0.5) / 0.02) ** 2)
    col = lerp(c(232, 190, 128), c(160, 88, 36), np.clip(v * 1.2, 0, 1) * (0.7 + 0.5 * m))
    col = lerp(col, c(245, 225, 180), crack * 0.15)
    flour = blur((rng.random((S, S)) > 0.9985).astype(np.float32), 1.2) * 6
    col = lerp(col, c(240, 232, 214), np.clip(flour, 0, 0.6))
    hm = m * 6 - crack * 1.0
    rough = np.clip(0.6 + 0.2 * m, 0, 1)
    save("pane", col, hm, None, rough)


def make_crumb():
    S = 256
    rng = np.random.default_rng(72)
    n = fbm(S, S, 56, 56, 3, rng)
    holes = np.clip((0.42 - n) * 8, 0, 1)
    col = c(238, 218, 176) * (1 - 0.16 * holes)[..., None]
    hm = -holes * 4 + n * 2
    save("mollica", col, hm, None, np.full((S, S), 0.8, np.float32))


def make_patty():
    S = 256
    rng = np.random.default_rng(73)
    n = fbm(S, S, 48, 48, 4, rng)
    char = np.clip((n - 0.62) * 6, 0, 1)
    col = lerp(c(110, 62, 40), c(40, 22, 16), np.clip(n * 0.8 + char, 0, 1))
    hm = n * 8
    save("carne", col, hm, None, np.clip(0.55 - 0.2 * n, 0, 1))


def make_lettuce():
    S = 256
    rng = np.random.default_rng(74)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S - 0.5
    th = np.arctan2(yy, xx)
    r = np.sqrt(xx ** 2 + yy ** 2)
    n = fbm(S, S, 8, 8, 3, rng)
    veins = np.exp(-(np.sin(th * 9 + n * 2.5)) ** 2 / 0.015) * np.clip(r * 3, 0, 1)
    col = lerp(c(96, 150, 52), c(176, 214, 110), np.clip(veins * 0.8 + r * 0.6, 0, 1))
    hm = veins * 3 + n * 3
    save("insalata", col, hm, None, np.full((S, S), 0.5, np.float32))


# ---------------------------------------------------------------- metallo vassoio

def make_tray():
    S = 512
    rng = np.random.default_rng(81)
    rows = gaussian_filter(rng.random(S * 2).astype(np.float32), 0.8, mode="wrap")[:S]
    hm = np.repeat(rows[:, None], S, 1) * 1.4 + fbm(S, S, 32, 32, 2, rng) * 0.3
    rough = np.clip(0.22 + 0.12 * fbm(S, S, 6, 6, 3, rng) + 0.05 * np.repeat(rows[:, None], S, 1), 0, 1)
    save("acciaio", None, hm, None, rough, np.ones((S, S), np.float32))


# ---------------------------------------------------------------- immagini (finestra, lavagna, quadri)

def make_night():
    W, H = 1024, 512
    rng = np.random.default_rng(91)
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    sky = lerp(c(12, 18, 44), c(70, 54, 86), np.clip(y * 1.6, 0, 1))
    sky = lerp(sky, c(220, 120, 64), np.clip((y - 0.55) * 2.2, 0, 1) ** 2)
    img = np.repeat(sky, W, 1)
    # palazzi
    for _ in range(14):
        x0 = rng.integers(-60, W)
        w = rng.integers(80, 220)
        top = rng.integers(int(H * 0.25), int(H * 0.6))
        img[top:, max(0, x0):min(W, x0 + w)] = c(18, 16, 22)
        for _ in range(int(w * (H - top) / 900)):
            wx = rng.integers(max(0, x0) + 6, max(max(0, x0) + 8, min(W, x0 + w) - 10))
            wy = rng.integers(top + 6, H - 10)
            if rng.random() < 0.55:
                img[wy:wy + 9, wx:wx + 6] = c(255, 196, 120) * rng.uniform(0.5, 1.0)
    img = blur(img, 3.5)
    # luci sfocate (bokeh)
    lay = np.zeros_like(img)
    for _ in range(45):
        x0, y0 = rng.integers(0, W), rng.integers(int(H * 0.5), H)
        rad = int(rng.integers(8, 26))
        colr = [c(255, 180, 90), c(255, 220, 160), c(255, 90, 60), c(160, 200, 255)][rng.integers(0, 4)]
        cv2.circle(lay, (int(x0), int(y0)), rad, tuple(float(v) * float(rng.uniform(0.25, 0.7)) for v in colr), -1, cv2.LINE_AA)
    img = np.clip(img + blur(lay, 2.0), 0, 1)
    Image.fromarray((img * 255).astype(np.uint8)).save(f"{OUT}/notte_a.jpg", quality=90)


def make_menu():
    W, H = 768, 1024
    rng = np.random.default_rng(92)
    base = c(30, 38, 36) * (0.85 + 0.3 * fbm(H, W, 6, 5, 4, rng))[..., None]
    smear = blur((rng.random((H, W)) > 0.5).astype(np.float32), 9) * 0.08
    base = base + smear[..., None]
    im = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    chalk = (236, 236, 226)
    d.text((W // 2, 110), "MENÙ DEL GIORNO", font=font("google-fonts/ofl/cardo/Cardo-Bold.ttf", 66), fill=chalk, anchor="mm")
    d.line((120, 160, W - 120, 160), fill=chalk, width=3)
    items = [("Panino della mamma", "3"), ("Polpette al sugo", "6"), ("Lasagne della domenica", "8"),
             ("Parmigiana", "7"), ("Pasta e fagioli", "6"), ("Tiramisù", "4"), ("Birra alla spina", "4"), ("Vino della casa", "5")]
    f = font("google-fonts/ofl/cardo/Cardo-Italic.ttf", 44)
    y = 240
    for name, price in items:
        d.text((90, y), name, font=f, fill=chalk)
        d.text((W - 90, y), price + " €", font=f, fill=(250, 210, 120), anchor="ra")
        y += 88
    d.text((W // 2, H - 80), "Chiama tua madre!", font=font("google-fonts/ofl/cardo/Cardo-Italic.ttf", 40), fill=(240, 170, 170), anchor="mm")
    im = im.filter(ImageFilter.GaussianBlur(0.8))
    im.save(f"{OUT}/lavagna_a.jpg", quality=90)


def poster(name, bg, ink, title, sub, draw_fn):
    W, H = 512, 704
    rng = np.random.default_rng(abs(hash(name)) % 1000)
    paper = np.array(bg, np.float32) / 255 * (0.85 + 0.25 * fbm(H, W, 6, 5, 4, rng))[..., None]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    vig = 1 - 0.35 * (((xx / W - 0.5) * 2) ** 2 + ((yy / H - 0.5) * 2) ** 2) ** 1.5
    paper *= vig[..., None]
    im = Image.fromarray((np.clip(paper, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.rectangle((18, 18, W - 18, H - 18), outline=ink, width=4)
    d.text((W // 2, 92), title, font=font("dejavu/DejaVuSerif-Bold.ttf", 64), fill=ink, anchor="mm")
    d.text((W // 2, H - 70), sub, font=font("google-fonts/ofl/cardo/Cardo-Italic.ttf", 34), fill=ink, anchor="mm")
    draw_fn(d, W, H)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    im.save(f"{OUT}/{name}_a.jpg", quality=90)


def make_posters():
    def cup(d, W, H):
        cx, cy = W // 2, H // 2 + 20
        d.ellipse((cx - 150, cy + 70, cx + 150, cy + 120), fill=(120, 40, 30))
        d.pieslice((cx - 110, cy - 110, cx + 110, cy + 110), 0, 180, fill=(150, 46, 34))
        d.rectangle((cx - 110, cy - 20, cx + 110, cy), fill=(150, 46, 34))
        d.ellipse((cx + 90, cy - 20, cx + 160, cy + 50), outline=(150, 46, 34), width=14)
        for k in (-40, 0, 40):
            d.arc((cx + k - 25, cy - 160, cx + k + 25, cy - 60), 90, 270, fill=(90, 60, 40), width=6)
    def beer(d, W, H):
        cx, cy = W // 2, H // 2 + 10
        d.rectangle((cx - 90, cy - 120, cx + 90, cy + 150), fill=(226, 160, 40))
        for k in range(-80, 100, 40):
            d.ellipse((cx + k - 34, cy - 160, cx + k + 34, cy - 92), fill=(250, 244, 230))
        d.arc((cx + 70, cy - 70, cx + 170, cy + 90), 270, 90, fill=(226, 160, 40), width=22)
    def wine(d, W, H):
        cx, cy = W // 2, H // 2
        d.pieslice((cx - 100, cy - 170, cx + 100, cy + 30), 0, 180, fill=(110, 10, 30))
        d.rectangle((cx - 6, cy + 30, cx + 6, cy + 170), fill=(230, 210, 150))
        d.ellipse((cx - 80, cy + 160, cx + 80, cy + 190), fill=(230, 210, 150))
    poster("quadro1", (234, 216, 178), (130, 36, 28), "ESPRESSO", "il caffè come lo fa la mamma", cup)
    poster("quadro2", (34, 70, 56), (236, 206, 130), "BIRRA", "fresca alla spina", beer)
    poster("quadro3", (236, 220, 190), (110, 14, 34), "VINO", "rosso della casa", wine)


def make_watch():
    S = 256
    im = Image.new("RGB", (S, S), (24, 28, 34))
    d = ImageDraw.Draw(im)
    d.ellipse((6, 6, S - 6, S - 6), fill=(232, 228, 216))
    for i in range(60):
        a = i / 60 * 2 * math.pi
        r0 = 108 if i % 5 == 0 else 116
        d.line((S / 2 + math.cos(a) * r0, S / 2 + math.sin(a) * r0, S / 2 + math.cos(a) * 122, S / 2 + math.sin(a) * 122),
               fill=(30, 30, 34), width=5 if i % 5 == 0 else 2)
    d.line((S / 2, S / 2, S / 2 + 60, S / 2 - 30), fill=(20, 20, 24), width=8)
    d.line((S / 2, S / 2, S / 2 - 20, S / 2 - 95), fill=(20, 20, 24), width=5)
    d.ellipse((S / 2 - 8, S / 2 - 8, S / 2 + 8, S / 2 + 8), fill=(180, 30, 30))
    im.save(f"{OUT}/orologio_a.jpg", quality=92)


def make_rock():
    S = 1024
    rng = np.random.default_rng(101)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    warp = fbm(S, S, 4, 4, 4, rng)
    strata = 0.5 + 0.5 * np.sin((yy / S * 22 + warp * 5.0) * np.pi)
    big = fbm(S, S, 6, 6, 5, rng)
    mid = fbm(S, S, 24, 24, 4, rng)
    crack = np.exp(-((fbm(S, S, 8, 8, 4, rng) - 0.5) / 0.005) ** 2)
    crack2 = np.exp(-((fbm(S, S, 14, 5, 3, rng) - 0.5) / 0.004) ** 2)
    cr = np.clip(crack + crack2 * 0.7, 0, 1)
    col = lerp(c(132, 118, 104), c(84, 74, 66), np.clip(0.6 * strata + 0.4 * big, 0, 1))
    col *= (0.8 + 0.4 * mid)[..., None]
    lichen = np.clip((fbm(S, S, 20, 20, 3, rng) - 0.62) * 6, 0, 1)
    col = lerp(col, c(140, 136, 110), lichen * 0.3)
    col *= (1 - 0.3 * cr)[..., None]
    hm = big * 26 + mid * 9 + strata * 5 - cr * 7
    rough = np.clip(0.82 + 0.12 * mid - 0.1 * lichen, 0, 1)
    ao = 1 - 0.5 * cr
    save("roccia", col, hm, ao, rough)


# ---------------------------------------------------------------- livello 2: ristorante elegante

def damask_motif(S, rng, cells=2, thr=0.56):
    """Ornamento 'damascato': rumore morbido specchiato a sinistra/destra e sfalsato, poi soglia."""
    cw = S // cells
    n = fbm(cw, cw // 2, 4, 2, 4, rng)
    half = np.concatenate([n, n[:, ::-1]], 1)            # simmetrico come un damasco
    yy, xx = np.mgrid[0:cw, 0:cw].astype(np.float32) / cw - 0.5
    env = np.clip(1.0 - (np.abs(xx) * 1.7) ** 2 - (np.abs(yy) * 1.25) ** 3, 0, 1)   # forma a goccia/medaglione
    field = half * (0.55 + 0.6 * env)
    tile = np.tile(field, (cells, cells))
    shifted = np.roll(np.roll(tile, cw // 2, 0), cw // 2, 1)   # seconda fila sfalsata a mezzo passo
    m = np.maximum(np.clip((tile - thr) * 14, 0, 1), np.clip((shifted - thr - 0.04) * 14, 0, 1) * 0.0)
    return blur(m, 1.0)


def make_wallpaper():
    S = 512
    rng = np.random.default_rng(201)
    m = damask_motif(S, rng, 2, 0.55)
    m2 = np.roll(np.roll(m, S // 4, 0), S // 4, 1)
    motif = np.clip(m + m2, 0, 1)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    stripe = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / 6)
    paper = fbm(S, S, 16, 16, 3, rng)
    base = c(92, 14, 26) * (0.86 + 0.1 * stripe + 0.1 * paper)[..., None]
    gold = c(176, 128, 66) * (0.85 + 0.25 * paper)[..., None]
    col = lerp(base, gold, motif * 0.85)
    hm = motif * 3 + stripe * 0.4 + paper * 0.5
    rough = np.clip(0.8 - 0.42 * motif + 0.05 * paper, 0, 1)
    metal = motif * 0.55
    save("carta_parati", col, hm, None, rough, metal)


def make_linen():
    S = 512
    rng = np.random.default_rng(202)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    weave = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / 3) * np.sin(yy * 2 * np.pi / 3)
    m = damask_motif(S, rng, 2, 0.57)
    slub = fbm(S, S, 128, 6, 2, rng)
    col = c(240, 236, 226) * (0.93 + 0.04 * weave + 0.04 * slub - 0.018 * m)[..., None]
    hm = weave * 0.6 + slub * 0.5 + m * 0.8
    rough = np.clip(0.82 - 0.25 * m, 0, 1)
    save("lino", col, hm, None, rough)


def make_face_skin():
    S = 512
    rng = np.random.default_rng(203)
    low = fbm(S, S, 4, 4, 3, rng)
    pink = fbm(S, S, 8, 8, 3, rng)
    col = c(232, 184, 156) * (0.95 + 0.08 * low)[..., None]
    col[..., 1] *= (0.98 + 0.03 * pink)
    col[..., 2] *= (0.97 + 0.05 * pink)
    pores = fbm(S, S, 200, 200, 1, rng)
    freck = blur((rng.random((S, S)) > 0.9993).astype(np.float32), 1.3) * 4
    col = lerp(col, c(196, 132, 100), np.clip(freck, 0, 0.35))
    hm = pores * 0.8 + low * 0.5
    rough = np.clip(0.46 + 0.12 * pores - 0.06 * low, 0, 1)
    save("pelle_viso", col, hm, None, rough)


def make_hair():
    """Ciocche di capelli castani: le striature vanno lungo V (dall'alto in basso)."""
    W, H = 512, 512
    rng = np.random.default_rng(204)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    strands = np.zeros((H, W), np.float32)
    for k in (2, 5, 11, 23):
        line = rng.random(W * k).astype(np.float32)
        line = cv2.resize(np.tile(line[None, :], (2, 1)), (W, 2), interpolation=cv2.INTER_LINEAR)[0]
        strands += np.repeat(line[None, :], H, 0) / k ** 0.3
    warp = (fbm(H, W, 3, 6, 3, rng) - 0.5) * 18
    idx = (xx + warp).astype(np.int32) % W
    strands = np.take_along_axis(strands, idx, 1)
    strands = (strands - strands.min()) / (np.ptp(strands) + 1e-6)
    clump = fbm(H, W, 2, 14, 2, rng)
    col = lerp(c(30, 17, 11), c(112, 68, 38), np.clip(strands * 0.75 + clump * 0.35, 0, 1) ** 1.4)
    col = lerp(col, c(150, 98, 58), np.clip((strands - 0.82) * 4, 0, 1) * 0.6)     # colpi di sole
    hm = strands * 7 + clump * 3
    rough = np.clip(0.48 - 0.16 * strands, 0, 1)
    save("capelli", col, hm, None, rough)


def make_eye():
    """Bulbo oculare visto di fronte (proiezione piana): sclera, venuzze, iride nocciola-verde, pupilla."""
    S = 512
    rng = np.random.default_rng(205)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S - 0.5
    r = np.sqrt(xx ** 2 + yy ** 2)
    th = np.arctan2(yy, xx)
    col = np.ones((S, S, 3), np.float32) * c(236, 230, 226)
    col = lerp(col, c(222, 196, 190), np.clip((r - 0.3) * 4, 0, 1))
    veins = np.zeros((S, S), np.float32)
    for _ in range(22):
        a = rng.uniform(0, 2 * np.pi)
        pts = []
        rr = rng.uniform(0.46, 0.5)
        aa = a
        while rr > 0.27:
            pts.append((int((0.5 + np.cos(aa) * rr) * S), int((0.5 + np.sin(aa) * rr) * S)))
            rr -= rng.uniform(0.01, 0.025)
            aa += rng.normal(0, 0.05)
        for i in range(len(pts) - 1):
            cv2.line(veins, pts[i], pts[i + 1], float(rng.uniform(0.3, 0.9)), 1, cv2.LINE_AA)
    col = lerp(col, c(206, 110, 110), np.clip(veins, 0, 1) * 0.3)
    IR, PU = 0.243, 0.088
    fib = fbm(S, S, 3, 48, 2, rng)
    fibers = 0.5 + 0.5 * np.sin(th * 90 + fib * 9)
    iris_t = np.clip((r - PU) / (IR - PU), 0, 1)
    iris = lerp(c(150, 102, 42), c(82, 108, 64), iris_t ** 0.7)
    iris *= (0.7 + 0.45 * fibers)[..., None]
    iris = lerp(iris, c(36, 26, 14), np.clip((iris_t - 0.82) * 5, 0, 1))       # anello scuro del limbo
    iris = lerp(iris, c(196, 150, 70), np.exp(-((iris_t - 0.18) / 0.08) ** 2) * 0.5)
    inside = np.clip((IR - r) * S / 2.0, 0, 1)
    col = lerp(col, iris, inside)
    pupil = np.clip((PU - r) * S / 1.5, 0, 1)
    col = lerp(col, c(8, 6, 6), pupil)
    rough = np.clip(0.08 + 0.0 * r, 0, 1)
    hm = inside * 0.0 + fibers * inside * 1.5
    save("occhio", col, hm, None, rough)


def make_phone_screen():
    """Schermata di chiamata sul telefono in grembo (con la foto della mamma)."""
    W, H = 384, 832
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    bg = lerp(c(18, 40, 34), c(6, 10, 12), np.clip(y * 1.3, 0, 1))
    im = Image.fromarray((np.repeat(bg, W, 1) * 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(im)
    pop_b = os.path.join(HERE, "..", "assets", "font", "Poppins-Bold.ttf")
    pop_r = os.path.join(HERE, "..", "assets", "font", "Poppins-Regular.ttf")
    def pf(p, s):
        try:
            return ImageFont.truetype(p, s)
        except Exception:
            return ImageFont.load_default()
    d.text((W // 2, 60), "Chiamata vocale", font=pf(pop_r, 20), fill=(200, 230, 210), anchor="mm")
    photo = os.path.join(HERE, "..", "assets", "mamma", "normale.png")
    if os.path.exists(photo):
        ph = Image.open(photo).convert("RGBA").resize((200, 200), Image.LANCZOS)
        mask = Image.new("L", (200, 200), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, 199, 199), fill=255)
        im.paste(ph, (W // 2 - 100, 120), mask)
    d.ellipse((W // 2 - 104, 116, W // 2 + 104, 324), outline=(70, 200, 120), width=5)
    d.text((W // 2, 370), "Mamma", font=pf(pop_b, 44), fill=(255, 255, 255), anchor="mm")
    d.text((W // 2, 418), "00:47", font=pf(pop_r, 24), fill=(180, 210, 190), anchor="mm")
    rng = np.random.default_rng(206)
    for i in range(18):
        h = float(rng.uniform(8, 60))
        x = 62 + i * 15
        d.rounded_rectangle((x, 500 - h / 2, x + 7, 500 + h / 2), 3, fill=(80, 230, 140))
    for i, (lab, colr) in enumerate((("muto", (60, 66, 70)), ("vivavoce", (60, 66, 70)), ("video", (60, 66, 70)))):
        cx = 90 + i * 102
        d.ellipse((cx - 34, 600, cx + 34, 668), fill=colr)
        d.text((cx, 690), lab, font=pf(pop_r, 16), fill=(200, 200, 200), anchor="mm")
    d.ellipse((W // 2 - 42, 716, W // 2 + 42, 800), fill=(230, 50, 50))
    d.rounded_rectangle((W // 2 - 20, 752, W // 2 + 20, 764), 5, fill=(255, 255, 255))
    im.convert("RGB").save(f"{OUT}/schermo_a.jpg", quality=92)


def make_menu_card():
    """Copertina del menu del ristorante (quella che vedi quando lei legge il menu)."""
    W, H = 512, 704
    rng = np.random.default_rng(207)
    base = c(70, 12, 22) * (0.85 + 0.25 * fbm(H, W, 8, 6, 4, rng))[..., None]
    im = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    gold = (214, 172, 96)
    d.rectangle((24, 24, W - 24, H - 24), outline=gold, width=3)
    d.rectangle((36, 36, W - 36, H - 36), outline=gold, width=1)
    d.text((W // 2, 250), "Amore", font=font("google-fonts/ofl/cardo/Cardo-Italic.ttf", 92), fill=gold, anchor="mm")
    d.text((W // 2, 340), "Mio", font=font("google-fonts/ofl/cardo/Cardo-Italic.ttf", 92), fill=gold, anchor="mm")
    d.text((W // 2, 430), "RISTORANTE", font=font("dejavu/DejaVuSerif-Bold.ttf", 30), fill=gold, anchor="mm")
    d.ellipse((W // 2 - 8, 500, W // 2 + 8, 516), fill=gold)
    im = im.filter(ImageFilter.GaussianBlur(0.5))
    im.save(f"{OUT}/menu_a.jpg", quality=90)


def make_satin():
    """Raso del vestito di lei: trama fine e pieghe morbide."""
    S = 512
    rng = np.random.default_rng(208)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    folds = fbm(S, S, 3, 10, 3, rng)
    weave = 0.5 + 0.5 * np.sin(yy * 2 * np.pi / 2.5)
    col = c(18, 92, 70) * (0.75 + 0.5 * folds)[..., None] * (0.97 + 0.03 * weave)[..., None]
    hm = folds * 16 + weave * 0.3
    rough = np.clip(0.3 + 0.1 * folds, 0, 1)
    save("raso", col, hm, None, rough)


LIVELLO2 = (make_wallpaper, make_linen, make_face_skin, make_hair, make_eye, make_phone_screen, make_menu_card, make_satin)

if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "livello2":
        for f in LIVELLO2:
            f()
            print("ok", f.__name__)
        sys.exit(0)
    for f in (make_floor, make_wood, make_plaster, make_brick, make_leather, make_cloth, make_skin, make_shirt,
              make_bread, make_crumb, make_patty, make_lettuce, make_tray, make_night, make_menu, make_posters, make_watch, make_rock) + LIVELLO2:
        f()
        print("ok", f.__name__)
