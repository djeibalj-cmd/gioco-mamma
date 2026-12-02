#!/usr/bin/env python3
"""Texture del ristorante "Amore Mio" (livello 2), piu' dettagliate (1024 px e oltre).
Uso: python3 tools/texture_ristorante.py          (rigenera tutte quelle del ristorante)
     python3 tools/texture_ristorante.py capelli  (solo una, per nome della funzione senza make_)
Non tocca le texture del livello 1: quelle nuove hanno nomi propri (pavimento2, noce, notte2, ...).
"""
import os, sys, math
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_texture import OUT, HERE, fbm, noise, blur, lerp, c, save, normal_map  # noqa: E402


def aa_canvas(S, k=2):
    """Tela in scala di grigi disegnata a risoluzione doppia (bordi lisci quando si riduce)."""
    im = Image.new("L", (S * k, S * k), 0)
    return im, ImageDraw.Draw(im), k


def shrink(im, S):
    return np.asarray(im.resize((S, S), Image.LANCZOS), np.float32) / 255.0


def tile_place(dst, src, cx, cy):
    """Somma src (quadrata) centrata in (cx, cy) su dst, ripetendo ai bordi (texture senza cuciture)."""
    S = dst.shape[0]
    h = src.shape[0]
    x0, y0 = int(cx - h // 2), int(cy - h // 2)
    for dy in (-S, 0, S):
        for dx in (-S, 0, S):
            xa, ya = x0 + dx, y0 + dy
            xs0, ys0 = max(0, -xa), max(0, -ya)
            xd0, yd0 = max(0, xa), max(0, ya)
            xd1, yd1 = min(S, xa + h), min(S, ya + h)
            if xd1 <= xd0 or yd1 <= yd0:
                continue
            dst[yd0:yd1, xd0:xd1] = np.maximum(dst[yd0:yd1, xd0:xd1], src[ys0:ys0 + yd1 - yd0, xs0:xs0 + xd1 - xd0])


# ---------------------------------------------------------------- ornamenti vettoriali (damasco)

def leaf_poly(x, y, ang, length, width, bend, steps=28):
    """Foglia d'acanto stilizzata: costola curva, larghezza a goccia, punta affilata."""
    left, right = [], []
    a = math.radians(ang)
    px, py = x, y
    for i in range(steps + 1):
        s = i / steps
        da = a + bend * s
        nx, ny = -math.sin(da), math.cos(da)
        w = width * (math.sin(math.pi * min(1.0, s * 1.08)) ** 0.75) * (1 - 0.15 * s)
        # piccole dentellature sul bordo
        w *= 1.0 + 0.12 * math.sin(s * math.pi * 7) * (s > 0.15)
        left.append((px + nx * w, py + ny * w))
        right.append((px - nx * w, py - ny * w))
        px += math.cos(da) * length / steps
        py += math.sin(da) * length / steps
    return left + right[::-1]


def scroll_line(cx, cy, r0, turns, start, direction=1, steps=90):
    pts = []
    for i in range(steps):
        t = i / (steps - 1)
        th = start + direction * t * turns * 2 * math.pi
        r = r0 * math.exp(-2.0 * t)
        pts.append((cx + r * math.cos(th), cy + r * math.sin(th)))
    return pts


def damask_cell(S):
    """Un medaglione damascato simmetrico (meta' destra disegnata e specchiata). S = lato della cella."""
    im, d, k = aa_canvas(S)
    u = S * k / 512.0           # unita': la cella e' pensata a 512 px
    cx = S * k / 2

    def P(x, y):
        return (cx + x * u, S * k / 2 + y * u)

    def poly(pts):
        d.polygon([P(x, y) for x, y in pts], fill=255)

    def line(pts, w):
        d.line([P(x, y) for x, y in pts], fill=255, width=max(1, int(w * u)), joint="curve")

    def dot(x, y, r):
        xx, yy = P(x, y)
        d.ellipse((xx - r * u, yy - r * u, xx + r * u, yy + r * u), fill=255)

    # stelo centrale e cornice a goccia (ogiva)
    line([(0, -210), (0, 205)], 9)
    frame = []
    for i in range(61):
        t = i / 60
        th = math.pi * t
        r = 1 - 0.18 * math.sin(th) ** 6
        frame.append((150 * math.sin(th) ** 0.85 * r, -232 * math.cos(th) + 18 * math.sin(2 * th)))
    line(frame, 7)
    # foglie grandi
    poly(leaf_poly(4, 70, -40, 150, 34, -0.9))
    poly(leaf_poly(4, 150, 12, 112, 26, -1.1))
    poly(leaf_poly(4, -110, -70, 112, 24, 0.8))
    poly(leaf_poly(4, 10, -10, 78, 15, -0.5))
    # foglie piccole lungo la cornice e tralci interni
    for yy_, ang, ln, bd in ((-175, -15, 60, 0.9), (-60, 10, 70, -0.8), (35, -60, 58, 0.7), (110, 50, 70, -0.6), (190, -20, 52, 0.8)):
        poly(leaf_poly(118 if yy_ < 0 else 112, yy_, ang + 180, ln, 13, bd, 18))
    line(scroll_line(52, -95, 30, 1.0, 0.0, 1), 5)
    line(scroll_line(60, 105, 28, 1.0, math.pi, -1), 5)
    for yy_ in (-150, -80, 20, 120, 175):
        dot(30, yy_, 6)
    # volute
    line(scroll_line(104, -150, 44, 1.2, math.pi * 0.9, -1), 7)
    line(scroll_line(122, 104, 36, 1.1, -math.pi * 0.3, 1), 6)
    line(scroll_line(70, 205, 30, 1.0, math.pi, -1), 5)
    # rosa centrale
    for i in range(8):
        a = i / 8 * 2 * math.pi
        xx, yy = 0 + 24 * math.cos(a), -40 + 24 * math.sin(a)
        poly(leaf_poly(xx * 0.3, -40 + (yy + 40) * 0.3, math.degrees(a), 34, 13, 0.3, 14))
    dot(0, -40, 13)
    # bocciolo in cima e in fondo
    poly(leaf_poly(0, -205, -90, 46, 16, 0.0, 16))
    for s in (-1, 1):
        poly(leaf_poly(0, -200, -90 + s * 35, 40, 10, s * 0.6, 14))
    poly(leaf_poly(0, 212, 90, 26, 13, 0.0, 12))
    # perline lungo la cornice
    for i in range(3, 58, 6):
        t = i / 60
        th = math.pi * t
        dot(150 * math.sin(th) ** 0.85 * 0.84, -232 * math.cos(th) * 0.92, 4.5)
    half = np.asarray(im, np.float32) / 255.0
    full = np.maximum(half, half[:, ::-1])          # simmetria sinistra/destra
    return np.asarray(Image.fromarray((full * 255).astype(np.uint8)).resize((S, S), Image.LANCZOS), np.float32) / 255.0


def small_flower(S):
    im, d, k = aa_canvas(S)
    u = S * k / 160.0
    cx = cy = S * k / 2
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        pts = leaf_poly(0, 0, math.degrees(a), 58, 17, 0.0, 16)
        d.polygon([(cx + x * u, cy + y * u) for x, y in pts], fill=255)
    for i in range(4):
        a = i * math.pi / 2
        pts = leaf_poly(0, 0, math.degrees(a), 34, 8, 0.0, 12)
        d.polygon([(cx + x * u, cy + y * u) for x, y in pts], fill=255)
    d.ellipse((cx - 9 * u, cy - 9 * u, cx + 9 * u, cy + 9 * u), fill=0)
    d.ellipse((cx - 6 * u, cy - 6 * u, cx + 6 * u, cy + 6 * u), fill=255)
    return shrink(im, S)


def damask_pattern(S):
    """Disegno completo a 'mezza goccia': medaglioni grandi + fiorellini sfalsati. Ripetibile."""
    # medaglioni grandi a quinconce (su una diagonale), fiori nei vuoti
    cell = damask_cell(int(S * 0.7))
    m = np.zeros((S, S), np.float32)
    for cx, cy in ((S // 4, S // 4), (3 * S // 4, 3 * S // 4)):
        tile_place(m, cell, cx, cy)
    fl = small_flower(S // 6)
    for cx, cy in ((3 * S // 4, S // 4), (S // 4, 3 * S // 4)):
        tile_place(m, fl, cx, cy)
    fs = small_flower(S // 8)
    for cx, cy in ((0, 0), (S // 2, S // 2)):
        tile_place(m, fs, cx, cy)
    return m


# ---------------------------------------------------------------- texture

def make_wallpaper():
    """Carta da parati damascata: seta bordeaux rigata + disegno in oro antico in rilievo (floccato)."""
    S = 1024
    rng = np.random.default_rng(301)
    m = damask_pattern(S)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    silk = 0.5 + 0.5 * np.sin(xx * 2 * np.pi / 4.0)                     # righine della seta
    moire = fbm(S, S, 3, 24, 3, rng)                                     # marezzatura
    paper = fbm(S, S, 32, 32, 3, rng)
    base = c(104, 18, 30) * (0.84 + 0.07 * silk + 0.12 * moire + 0.05 * paper)[..., None]
    edge = np.clip(blur(m, 2.2) - m * 0.9, 0, 1)                         # ombra ai bordi del disegno
    base *= (1 - 0.35 * edge)[..., None]
    gold_tone = fbm(S, S, 12, 12, 3, rng)
    gold = lerp(c(150, 104, 48), c(208, 164, 92), gold_tone) * (0.9 + 0.1 * paper)[..., None]
    col = lerp(base, gold, m)
    hm = blur(m, 1.0) * 5.0 + silk * 0.35 + paper * 0.4
    rough = np.clip(0.52 - 0.12 * silk * (1 - m) + m * (-0.18 + 0.12 * gold_tone), 0.05, 1)
    metal = m * 0.7
    ao = 1 - 0.4 * edge
    save("carta_parati", col, hm, ao, rough, metal)


def make_linen():
    """Lino della tovaglia: armatura a tela con fili irregolari e un damascato tono su tono."""
    S = 1024
    rng = np.random.default_rng(302)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    P = 4.0                                                               # passo dei fili
    sx = fbm(S, S, 1, 256, 2, rng)                                        # spessore irregolare dei fili (slub)
    sy = fbm(S, S, 256, 1, 2, rng)
    warp = np.abs(np.sin(xx * np.pi / P)) ** 0.6 * (0.8 + 0.4 * sx)
    weft = np.abs(np.sin(yy * np.pi / P)) ** 0.6 * (0.8 + 0.4 * sy)
    over = ((np.floor(xx / P) + np.floor(yy / P)) % 2).astype(np.float32)
    weave = over * warp + (1 - over) * weft
    m = blur(damask_pattern(S), 1.5)
    stain = fbm(S, S, 4, 4, 3, rng)
    col = c(244, 240, 231) * (0.9 + 0.08 * weave + 0.02 * stain - 0.01 * m)[..., None]
    hm = weave * 1.4 + m * 0.6
    rough = np.clip(0.78 - 0.22 * m - 0.05 * weave, 0, 1)                 # il damascato si vede col riflesso
    ao = 0.85 + 0.15 * weave
    save("lino", col, hm, ao, rough)


def make_hair():
    """Capelli castani: migliaia di fili sottili disegnati uno per uno, raccolti in ciocche che
    ondeggiano insieme (fili lungo V, dall'alto in basso). Ripetibile in orizzontale e in verticale."""
    W = H = 1024
    K = 2                                   # disegno a risoluzione doppia, poi riduco (fili lisci)
    rng = np.random.default_rng(303)
    # fondo scuro (tra le ciocche si vede l'ombra)
    under = fbm(H, W, 2, 40, 3, rng)
    base = lerp(c(16, 9, 6), c(48, 27, 15), under)
    img = Image.fromarray((base * 255).astype(np.uint8)).resize((W * K, H * K), Image.BILINEAR)
    hgt = Image.new("L", (W * K, H * K), 40)
    d = ImageDraw.Draw(img)
    dh = ImageDraw.Draw(hgt)
    ys = np.linspace(0, H, 65)
    n_clumps = 70
    for _ in range(n_clumps):
        xc = rng.uniform(0, W)
        k1, k2 = int(rng.integers(1, 3)), int(rng.integers(2, 5))
        a1, a2 = rng.uniform(4, 14), rng.uniform(1, 4)
        p1, p2 = rng.uniform(0, 6.28), rng.uniform(0, 6.28)
        spread = rng.uniform(5, 14)
        tone = rng.uniform(0.0, 1.0)
        for _ in range(int(rng.integers(60, 120))):
            off = rng.normal(0, spread)
            jit = rng.uniform(0.5, 2.0)
            pj = rng.uniform(0, 6.28)
            b = np.clip(tone * 0.55 + rng.beta(2, 3) * 0.6, 0, 1)
            col = lerp(c(34, 19, 11), c(138, 88, 50), np.array([b ** 1.3], np.float32))[0]
            if rng.random() < 0.04:
                col = c(176, 122, 74)                     # filo schiarito dal sole
            rgb = tuple(int(v * 255) for v in col)
            xs = xc + off + a1 * np.sin(2 * np.pi * k1 * ys / H + p1) + a2 * np.sin(2 * np.pi * k2 * ys / H + p2) + jit * np.sin(2 * np.pi * 3 * ys / H + pj)
            for dx in (-W, 0, W):
                pts = [((x + dx) * K, y * K) for x, y in zip(xs, ys)]
                if max(p[0] for p in pts) < 0 or min(p[0] for p in pts) > W * K:
                    continue
                d.line(pts, fill=rgb, width=1 if rng.random() < 0.7 else 2)
                dh.line(pts, fill=int(120 + 120 * b), width=2)
    col = np.asarray(img.resize((W, H), Image.LANCZOS), np.float32) / 255.0
    hm = np.asarray(hgt.resize((W, H), Image.LANCZOS), np.float32) / 255.0
    rough = np.clip(0.74 - 0.2 * hm, 0, 1)          # capelli: riflesso morbido, non lucido
    ao = 0.55 + 0.45 * hm
    save("capelli", col, hm * 4, ao, rough)


def make_satin():
    """Raso verde smeraldo del vestito: trama diagonale finissima e pieghe morbide."""
    S = 1024
    rng = np.random.default_rng(304)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    folds = blur(fbm(S, S, 2, 14, 4, rng), 4)          # pieghe lunghe, verticali
    twill = 0.5 + 0.5 * np.sin((xx * 0.35 + yy) * 2 * np.pi / 3.0)
    col = lerp(c(16, 84, 62), c(28, 112, 84), folds) * (0.97 + 0.03 * twill)[..., None]
    hm = folds * 30 + twill * 0.25
    rough = np.clip(0.24 + 0.08 * (1 - folds), 0, 1)
    save("raso", col, hm, None, rough)


def make_parquet():
    """Parquet a spina ungherese (chevron) in noce chiaro verniciato."""
    S = 1024
    rng = np.random.default_rng(305)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    C = S // 4                     # larghezza di una colonna di chevron
    Wp = 64.0                      # larghezza delle doghe (misurata in verticale)
    col_i = np.floor(xx / C)
    xl = xx - col_i * C
    left = xl < C / 2
    run = np.where(left, xl, C - xl)
    s = yy - run
    plank = np.mod(np.floor(s / Wp), S // Wp)
    pid = (col_i * 2 + (~left)) * (S // Wp) + plank
    n_ids = int(4 * 2 * (S // Wp))
    tone = rng.uniform(0.0, 1.0, n_ids)[pid.astype(np.int32)]
    offu = rng.uniform(0, 3000, n_ids)[pid.astype(np.int32)]
    offv = rng.uniform(0, 3000, n_ids)[pid.astype(np.int32)]
    across = np.mod(s, Wp)
    along = run * math.sqrt(2)
    # venatura: campo grande stirato lungo le doghe, letto in coordinate locali di ogni doga
    G = 4096
    fib = fbm(256, G, 64, 6, 3, rng)                    # fibre lunghe
    ring_w = fbm(256, G, 4, 24, 3, rng)
    gu = np.mod(along * 1.6 + offu, G - 1).astype(np.float32)
    gv = np.mod(across * 2.0 + offv * 0.05, 255).astype(np.float32)
    fibers = cv2.remap(fib, gu, gv, cv2.INTER_LINEAR)
    warp = cv2.remap(ring_w, gu, gv, cv2.INTER_LINEAR)
    rings = (0.5 + 0.5 * np.sin((across / Wp * 3.0 + warp * 4.0 + tone * 5) * 2 * np.pi)) ** 1.6
    v = np.clip(0.45 * rings + 0.4 * fibers + 0.25 * tone, 0, 1)
    col = lerp(c(92, 54, 30), c(170, 112, 66), v)
    col *= (0.86 + 0.22 * tone)[..., None]
    # fughe: tra le doghe, al centro della V e tra le colonne
    d_edge = np.minimum(across, Wp - across) / math.sqrt(2)
    d_mid = np.abs(xl - C / 2)
    d_col = np.minimum(xl, C - xl)
    gap = np.minimum(np.minimum(d_edge, d_mid), d_col)
    seam = np.clip(1.5 - gap, 0, 1)
    bevel = np.clip(1 - gap / 3.0, 0, 1)
    col *= (1 - 0.55 * seam)[..., None]
    scratches = np.zeros((S, S), np.float32)
    for _ in range(220):
        x0, y0 = rng.integers(0, S, 2)
        a = rng.uniform(0, math.pi)
        L = rng.uniform(10, 70)
        cv2.line(scratches, (int(x0), int(y0)), (int(x0 + math.cos(a) * L), int(y0 + math.sin(a) * L)), float(rng.uniform(0.3, 1.0)), 1, cv2.LINE_AA)
    wear = fbm(S, S, 6, 6, 3, rng)
    hm = fibers * 1.2 + rings * 0.6 - bevel * 3.0 - scratches * 0.4
    rough = np.clip(0.26 + 0.12 * wear + 0.25 * scratches + 0.3 * seam + 0.06 * fibers, 0, 1)
    ao = 1 - 0.5 * bevel
    save("pavimento2", col, hm, ao, rough)


def make_walnut():
    """Noce scuro laccato per boiserie, travi e mobili."""
    S = 1024
    rng = np.random.default_rng(306)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    warp = fbm(S, S, 2, 3, 4, rng)                      # la vena si sposta piano (pochi punti in verticale)
    fib = fbm(S, S, 4, 300, 2, rng)
    figure = fbm(S, S, 3, 12, 3, rng)
    t = xx / S * 18 + warp * 2.2 + figure * 0.35
    rings = (0.5 + 0.5 * np.sin(2 * np.pi * t)) ** 2.2
    pores = (rng.random((S, S)) > 0.985).astype(np.float32)
    pores = cv2.resize(cv2.resize(pores, (S // 2, S * 2)), (S, S))      # pori allungati lungo la vena
    v = np.clip(0.5 * rings + 0.35 * fib + 0.2 * figure, 0, 1)
    col = lerp(c(46, 26, 17), c(118, 72, 44), v)
    col = lerp(col, c(26, 14, 9), np.clip(pores * 0.7, 0, 1))
    hm = rings * 0.8 + fib * 0.6 - pores * 1.2
    rough = np.clip(0.3 + 0.08 * fib + 0.2 * pores, 0, 1)
    save("noce", col, hm, None, rough)


def make_velvet():
    """Velluto 'stropicciato' neutro (il colore lo da' il materiale): pelo che cambia verso."""
    S = 1024
    rng = np.random.default_rng(307)
    crush = blur(fbm(S, S, 5, 5, 4, rng), 2)
    pile = fbm(S, S, 220, 220, 1, rng)
    lum = 0.72 + 0.26 * crush + 0.04 * pile
    col = np.stack([lum, lum, lum], -1)
    hm = crush * 4 + pile * 0.8
    rough = np.clip(0.82 + 0.1 * pile, 0, 1)
    save("velluto", col, hm, None, rough)


def make_night_city():
    """Panorama notturno per le finestre (2 finestre: meta' sinistra e meta' destra).
    Cielo blu notte con alone arancio della citta', tre file di palazzi con finestre accese,
    una cupola e un campanile, lampioni e fari sfocati in strada."""
    W, H = 2048, 1280
    rng = np.random.default_rng(308)
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    sky = lerp(c(8, 12, 34), c(44, 36, 78), np.clip(y * 1.5, 0, 1))
    sky = lerp(sky, c(190, 100, 60), np.clip((y - 0.45) * 2.0, 0, 1) ** 2.2)
    img = np.repeat(sky, W, 1).copy()
    stars = (rng.random((H, W)) > 0.9993).astype(np.float32) * np.clip(1 - y * 2.2, 0, 1)
    img += blur(stars, 0.7)[..., None] * 2.5
    clouds = fbm(H, W, 3, 8, 4, rng)
    img = lerp(img, c(70, 50, 80), np.clip((clouds - 0.55) * 2.5, 0, 1) * np.clip(0.9 - y, 0, 1)[..., 0:1].repeat(W, 1) * 0.5)

    def building_row(base_y, hmin, hmax, colr, wcol, density, wsize, haze):
        x = int(rng.integers(-80, 0))
        while x < W:
            w = int(rng.integers(90, 240))
            top = int(base_y - rng.uniform(hmin, hmax))
            body = colr * rng.uniform(0.8, 1.15)
            img[top:, max(0, x):min(W, x + w)] = body
            # cornicione
            img[top:top + 6, max(0, x - 4):min(W, x + w + 4)] = body * 1.25
            # finestre in griglia
            cw, ch = wsize
            for wy in range(top + 18, H - 20, ch * 2):
                for wx in range(x + 12, x + w - cw - 8, cw * 2):
                    if 0 <= wx < W - cw and rng.random() < density:
                        warm = rng.random() < 0.8
                        wc = (c(255, 196, 120) if warm else c(170, 210, 255)) * rng.uniform(0.45, 1.0) * wcol
                        img[wy:wy + ch, wx:wx + cw] = wc
            if rng.random() < 0.25:     # lucina rossa sul tetto
                img[top - 10:top - 4, x + w // 2:x + w // 2 + 5] = c(255, 50, 40)
            x += w + int(rng.integers(-10, 25))
        # foschia: le file lontane si schiariscono verso il cielo
        img[:] = img

    building_row(H * 0.62, 120, 330, c(30, 26, 44), 0.55, 0.35, (10, 14), 0.5)
    img = lerp(img, c(60, 46, 80), np.full((H, W), 0.25, np.float32))
    # cupola e campanile (silhouette)
    cx, base = 1340, int(H * 0.6)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    dome = ((xx - cx) / 150) ** 2 + ((yy - base) / 170) ** 2 < 1
    dome &= yy < base
    img[dome] = c(24, 20, 34)
    img[base - 210:base - 160, cx - 14:cx + 14] = c(24, 20, 34)
    img[base - 240:base - 205, cx - 4:cx + 4] = c(24, 20, 34)
    img[base:base + 200, cx - 170:cx + 170] = c(24, 20, 34)
    tx = 620
    img[int(H * 0.22):, tx:tx + 70] = c(22, 18, 30)
    img[int(H * 0.17):int(H * 0.22), tx + 10:tx + 60] = c(22, 18, 30)
    tri = (yy < H * 0.17) & (yy > H * 0.1) & (np.abs(xx - (tx + 35)) < (yy - H * 0.1) * 0.35)
    img[tri] = c(22, 18, 30)
    img[int(H * 0.25):int(H * 0.29), tx + 18:tx + 52] = c(255, 190, 110) * 0.6   # cella campanaria illuminata
    building_row(H * 0.8, 160, 420, c(20, 17, 26), 1.0, 0.5, (14, 20), 0.2)
    building_row(H * 1.02, 220, 380, c(12, 10, 15), 1.15, 0.6, (20, 28), 0.0)
    img = blur(img, 1.6)
    # strada: lampioni e fari sfocati (bokeh)
    lay = np.zeros_like(img)
    for _ in range(40):
        x0, y0 = int(rng.integers(0, W)), int(rng.integers(int(H * 0.82), H))
        rad = int(rng.integers(10, 30))
        colr = [c(255, 180, 90), c(255, 210, 150), c(255, 190, 120), c(255, 80, 60)][int(rng.integers(0, 4))]
        cv2.circle(lay, (x0, y0), rad, tuple(float(v) * float(rng.uniform(0.15, 0.4)) for v in colr), -1, cv2.LINE_AA)
    lay = blur(lay, 2.5)
    img = np.clip(img + lay, 0, 1)
    img = lerp(img, c(255, 150, 80), np.clip((y - 0.55) * 1.2, 0, 1).repeat(W, 1) * 0.12)   # alone della citta'
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/notte2_a.jpg", quality=90)


def make_painting():
    """Quadro a olio: colline toscane al tramonto con cipressi e un casale.
    Dipinto 'a pennellate': migliaia di tratti corti col colore preso dalla scena di base."""
    W, H = 744, 1024
    rng = np.random.default_rng(309)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    y = yy / H
    sky = lerp(c(60, 80, 140), c(240, 170, 100), np.clip((y - 0.05) / 0.45, 0, 1))
    sky = lerp(sky, c(255, 214, 140), np.clip(1 - np.sqrt(((xx - W * 0.68) / W) ** 2 + ((yy - H * 0.44) / H) ** 2) * 4.5, 0, 1))
    img = sky.copy()
    ridges = []
    layers = [(0.46, c(150, 120, 140), 0.05), (0.55, c(126, 120, 80), 0.06), (0.66, c(110, 124, 60), 0.07), (0.8, c(84, 104, 42), 0.08)]
    for base, colr, amp in layers:
        r = base + amp * (np.sin(xx[0] / W * 2 * np.pi * rng.uniform(0.6, 1.4) + rng.uniform(0, 6)) * 0.6
                          + (fbm(1, W, 1, 6, 3, rng)[0] - 0.5) * 1.6)
        ridges.append(r)
        mask = y > r[None, :]
        shade = np.clip((y - r[None, :]) * 6, 0, 1)
        land = lerp(np.broadcast_to(colr, (H, W, 3)), colr * 0.7, shade)
        img[mask] = land[mask]
    # campo di grano in primo piano
    wheat = y > 0.86 + 0.03 * np.sin(xx / W * 5)
    img[wheat] = lerp(np.broadcast_to(c(200, 160, 70), (H, W, 3)), c(150, 110, 40), np.clip((y - 0.86) * 6, 0, 1))[wheat]
    # casale
    hx, hy = int(W * 0.3), int(H * 0.6)
    img[hy - 40:hy, hx:hx + 70] = c(220, 180, 130)
    img[hy - 40:hy, hx + 70:hx + 92] = c(180, 140, 100)
    for i in range(22):
        img[hy - 40 - i, hx - 4 + i:hx + 96 - i] = c(160, 70, 50)
    img[hy - 28:hy - 18, hx + 14:hx + 22] = c(80, 50, 40)
    img[hy - 28:hy - 18, hx + 44:hx + 52] = c(80, 50, 40)
    # cipressi
    for i, (cxp, cyp, h) in enumerate([(0.12, 0.72, 260), (0.18, 0.7, 210), (0.56, 0.62, 120), (0.6, 0.63, 100), (0.84, 0.8, 330), (0.9, 0.82, 280)]):
        cxp, cyp = cxp * W, cyp * H
        t = np.clip((cyp - yy) / h, 0, 1)
        wdt = h * 0.11 * np.sin(np.pi * np.clip(t, 0, 1) ** 0.75) * (1 - 0.3 * t)
        m = (np.abs(xx - cxp) < wdt) & (yy < cyp) & (yy > cyp - h)
        img[m] = lerp(np.broadcast_to(c(30, 52, 30), (H, W, 3)), c(60, 80, 40), np.clip((xx - cxp) / (wdt + 1) * 0.5 + 0.3, 0, 1))[m]
    base_img = blur(img, 1.5)
    # pennellate
    canvas = (base_img * 255).astype(np.uint8).copy()
    height = np.zeros((H, W), np.float32)
    flow = fbm(H, W, 4, 3, 3, rng)
    for _ in range(26000):
        x0, y0 = int(rng.integers(0, W)), int(rng.integers(0, H))
        colr = base_img[y0, x0] * rng.uniform(0.92, 1.08)
        yf = y0 / H
        if yf < 0.45:
            ang = (flow[y0, x0] - 0.5) * 1.6
        else:
            ang = (flow[y0, x0] - 0.5) * 0.7
        L = rng.uniform(6, 16)
        wdt = int(rng.integers(2, 5))
        x1, y1 = int(x0 + math.cos(ang) * L), int(y0 + math.sin(ang) * L)
        cv2.line(canvas, (x0, y0), (x1, y1), tuple(int(v) for v in np.clip(colr * 255, 0, 255)), wdt, cv2.LINE_AA)
        cv2.line(height, (x0, y0), (x1, y1), float(rng.uniform(0.4, 1.0)), wdt, cv2.LINE_AA)
    out = canvas.astype(np.float32) / 255.0
    # trama della tela e leggera vernice ingiallita
    weave = 0.5 + 0.25 * np.sin(xx * np.pi / 2.0) + 0.25 * np.sin(yy * np.pi / 2.0)
    out *= (0.96 + 0.06 * weave)[..., None]
    out = lerp(out, c(220, 190, 120), np.full((H, W), 0.06, np.float32))
    vig = 1 - 0.25 * (((xx / W - 0.5) * 2) ** 2 + ((yy / H - 0.5) * 2) ** 2) ** 1.5
    out *= vig[..., None]
    hm = blur(height, 0.8) * 3 + weave * 0.6
    rough = np.clip(0.38 - 0.1 * height, 0, 1)
    save("quadro_ristorante", out, hm, None, rough)


def make_phone_screen():
    """Schermata della chiamata, a doppia risoluzione, con barra di stato.
    schermo2_a.jpg: completa (con nome, durata, onde) - usata se lo schermo 'vivo' non e' disponibile.
    schermo_sfondo_a.jpg: solo sfondo, foto e pulsanti: il gioco ci scrive sopra durata e onde in tempo reale."""
    W, H = 768, 1664
    pop_b = os.path.join(HERE, "..", "assets", "font", "Poppins-Bold.ttf")
    pop_r = os.path.join(HERE, "..", "assets", "font", "Poppins-Regular.ttf")
    pop_m = os.path.join(HERE, "..", "assets", "font", "Poppins-Medium.ttf")

    def pf(p, s):
        try:
            return ImageFont.truetype(p, s)
        except Exception:
            return ImageFont.load_default()

    photo_p = os.path.join(HERE, "..", "assets", "mamma", "normale.png")
    ph = Image.open(photo_p).convert("RGB") if os.path.exists(photo_p) else Image.new("RGB", (400, 400), (90, 70, 60))
    # sfondo: la foto della mamma sfocata e scurita (come le app di chiamata)
    bg = ph.resize((H, H), Image.LANCZOS).crop(((H - W) // 2, 0, (H - W) // 2 + W, H)).filter(ImageFilter.GaussianBlur(38))
    bgn = np.asarray(bg, np.float32) / 255.0
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    bgn = bgn * (0.42 - 0.18 * y) + c(6, 20, 16) * 0.5
    base = Image.fromarray((np.clip(bgn, 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(base)
    # barra di stato
    d.text((60, 52), "21:47", font=pf(pop_m, 30), fill=(255, 255, 255), anchor="lm")
    for i in range(4):
        hh = 10 + i * 6
        d.rounded_rectangle((W - 190 + i * 14, 62 - hh, W - 181 + i * 14, 62), 2, fill=(255, 255, 255))
    d.rounded_rectangle((W - 120, 40, W - 64, 66), 6, outline=(255, 255, 255), width=3)
    d.rounded_rectangle((W - 115, 45, W - 80, 61), 3, fill=(255, 255, 255))
    d.rectangle((W - 62, 48, W - 58, 58), fill=(255, 255, 255))
    d.text((W // 2, 150), "Chiamata vocale", font=pf(pop_r, 34), fill=(210, 235, 220), anchor="mm")
    # foto tonda con anello verde
    S = 400
    phr = ph.resize((S, S), Image.LANCZOS)
    mask = Image.new("L", (S * 2, S * 2), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, S * 2 - 1, S * 2 - 1), fill=255)
    mask = mask.resize((S, S), Image.LANCZOS)
    base.paste(phr, (W // 2 - S // 2, 230), mask)
    d.ellipse((W // 2 - S // 2 - 10, 220, W // 2 + S // 2 + 10, 240 + S), outline=(70, 210, 125), width=8)
    # pulsanti
    labels = ("muto", "vivavoce", "video")
    for i, lab in enumerate(labels):
        cx = 180 + i * 204
        d.ellipse((cx - 72, 1200, cx + 72, 1344), fill=(64, 74, 70))
        if i == 0:      # microfono
            d.rounded_rectangle((cx - 16, 1236, cx + 16, 1290), 16, outline=(255, 255, 255), width=6)
            d.arc((cx - 30, 1250, cx + 30, 1306), 0, 180, fill=(255, 255, 255), width=6)
            d.line((cx, 1306, cx, 1318), fill=(255, 255, 255), width=6)
        elif i == 1:    # altoparlante
            d.polygon([(cx - 34, 1256), (cx - 14, 1256), (cx + 8, 1234), (cx + 8, 1310), (cx - 14, 1288), (cx - 34, 1288)], fill=(255, 255, 255))
            for r in (22, 38):
                d.arc((cx + 8 - r, 1272 - r, cx + 8 + r, 1272 + r), -45, 45, fill=(255, 255, 255), width=5)
        else:           # videocamera
            d.rounded_rectangle((cx - 40, 1248, cx + 14, 1296), 10, fill=(255, 255, 255))
            d.polygon([(cx + 18, 1272), (cx + 40, 1254), (cx + 40, 1290)], fill=(255, 255, 255))
        d.text((cx, 1380), lab, font=pf(pop_r, 28), fill=(225, 225, 225), anchor="mm")
    d.ellipse((W // 2 - 86, 1440, W // 2 + 86, 1612), fill=(232, 52, 52))
    d.rounded_rectangle((W // 2 - 42, 1518, W // 2 + 42, 1536), 9, fill=(255, 255, 255))
    d.rounded_rectangle((W // 2 - 120, 1640, W // 2 + 120, 1648), 4, fill=(200, 205, 203))
    base.convert("RGB").save(f"{OUT}/schermo_sfondo_a.jpg", quality=92)
    # versione completa (statica)
    full = base.copy()
    d = ImageDraw.Draw(full)
    d.text((W // 2, 740), "Mamma", font=pf(pop_b, 88), fill=(255, 255, 255), anchor="mm")
    d.text((W // 2, 836), "00:47", font=pf(pop_r, 46), fill=(190, 220, 200), anchor="mm")
    rng = np.random.default_rng(310)
    for i in range(22):
        h = float(rng.uniform(16, 120))
        x = 130 + i * 24
        d.rounded_rectangle((x, 1000 - h / 2, x + 12, 1000 + h / 2), 6, fill=(80, 230, 140))
    full.convert("RGB").save(f"{OUT}/schermo2_a.jpg", quality=92)


TUTTE = (make_wallpaper, make_linen, make_hair, make_satin, make_parquet, make_walnut, make_velvet,
         make_night_city, make_painting, make_phone_screen)

if __name__ == "__main__":
    scelte = sys.argv[1:]
    for f in TUTTE:
        if not scelte or f.__name__[5:] in scelte:
            f()
            print("ok", f.__name__)
