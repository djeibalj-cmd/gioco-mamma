# Texture della salita del Purgatorio (realismo).
#   rupe_a.jpg / rupe_n.png / rupe_o.png      parete di roccia: blocchi spaccati, strati, fessure, licheni
#   cemento_a.jpg / cemento_n.png / cemento_o.png   lastre di cemento: pori, ghiaietto, macchie d'acqua, usura
#   ciuffo_erba.png                            ciuffo d'erba (RGBA) per i prati ai piedi della montagna
#   erba_a.jpg / erba_n.png / erba_o.png       terreno erboso visto da vicino
# Avvio: python3 tools/purgatorio_tex.py   (scrive in assets/tex)
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "tex")
N = 1024


def noise(n, octaves=6, seed=0, base=4, persist=0.5):
    # rumore frattale tileabile
    r = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        g = base * (2 ** o)
        grid = r.random((g, g)).astype(np.float32)
        ext = np.tile(grid, (3, 3))
        img = Image.fromarray((ext * 255).astype(np.uint8)).resize((n * 3, n * 3), Image.BICUBIC).crop((n, n, 2 * n, 2 * n))
        out += np.asarray(img, np.float32) / 255.0 * amp
        tot += amp
        amp *= persist
    return out / tot


def voronoi(n, k, seed):
    # celle tileabili: distanza dal punto piu' vicino (f1), dal secondo (f2) e indice della cella
    r = np.random.default_rng(seed)
    pts = r.random((k, 2)).astype(np.float32)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    f1 = np.full((n, n), 9.0, np.float32)
    f2 = np.full((n, n), 9.0, np.float32)
    idx = np.zeros((n, n), np.int32)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(xx - px)
        dx = np.minimum(dx, 1.0 - dx)
        dy = np.abs(yy - py)
        dy = np.minimum(dy, 1.0 - dy)
        d = np.sqrt(dx * dx + dy * dy * 2.2)   # celle schiacciate: blocchi piu' larghi che alti (strati)
        m1 = d < f1
        f2 = np.where(m1, f1, np.minimum(f2, d))
        idx = np.where(m1, i, idx)
        f1 = np.where(m1, d, f1)
    return f1, f2, idx


def normal_map(h, k):
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    nx, ny, nz = -gx * k, gy * k, np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    return (np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5)


def save(a, name, q=None):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    if name.endswith(".jpg"):
        im.save(os.path.join(OUT, name), quality=q or 92)
    else:
        im.save(os.path.join(OUT, name))


def rupe():
    # calcare di montagna: superficie granulosa e butterata, strati, poche fratture nette, colature, licheni
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    f1, f2, idx = voronoi(N, 18, 3)
    edge = f2 - f1
    crack = np.clip(1.0 - edge / 0.0045, 0, 1)
    crack *= np.clip((noise(N, 4, 6, 4) - 0.6) * 8.0, 0.0, 1.0)
    rnd = np.random.default_rng(9)
    tilt = rnd.random((18, 3)).astype(np.float32)
    tx, ty, tb = tilt[idx, 0] - 0.5, tilt[idx, 1] - 0.5, tilt[idx, 2]
    # facce dei blocchi: piani inclinati (roccia spaccata) che scendono verso le fratture
    face = (xx * tx + yy * ty) * 0.35 + np.clip(edge / 0.05, 0, 1) ** 0.6 * 0.18
    warp = noise(N, 5, 5, 3)
    strata = 0.5 + 0.5 * np.sin((yy * 7.0 + warp * 1.8) * math.pi * 2.0)
    strata = strata ** 3
    grit = noise(N, 6, 7, 16, 0.7)          # grana ruvida a tutte le scale
    pits = np.clip((noise(N, 3, 8, 96, 0.5) - 0.62) * 5.0, 0, 1)   # buchetti
    h = face * 0.6 + strata * 0.1 + grit * 0.5 - pits * 0.12 - crack * 0.35
    # cavita': quanto un punto e' piu' basso dei vicini (sporco e ombra nelle conche)
    hb = np.asarray(Image.fromarray((np.clip(h / max(h.max(), 1e-3), 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6)), np.float32) / 255.0 * max(h.max(), 1e-3)
    cav = np.clip((hb - h) * 4.0, 0, 1)
    tone = 0.9 + tb * 0.14
    big = noise(N, 4, 11, 3)
    base = np.stack([0.6 + big * 0.1, 0.55 + big * 0.09, 0.48 + big * 0.07], -1) * tone[..., None]
    base *= (0.8 + grit[..., None] * 0.4)
    base *= (1.0 - strata[..., None] * 0.1)
    base *= (1.0 - cav[..., None] * 0.55)
    streak = noise(N, 4, 12, 4)
    sx = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).resize((N, N // 16)).resize((N, N), Image.BICUBIC), np.float32) / 255.0
    base *= (1.0 - np.clip(sx - 0.55, 0, 1)[..., None] * 0.7)
    lich = np.clip((noise(N, 5, 13, 16) - 0.64) * 6.0, 0, 1) * (1.0 - crack)
    base = base * (1 - lich[..., None] * 0.55) + np.array([0.6, 0.6, 0.36]) * lich[..., None] * 0.55
    lich2 = np.clip((noise(N, 5, 14, 24) - 0.68) * 7.0, 0, 1)
    base = base * (1 - lich2[..., None] * 0.35) + np.array([0.82, 0.8, 0.74]) * lich2[..., None] * 0.35
    base *= (1.0 - crack[..., None] * 0.45)
    save(base, "rupe_a.jpg")
    save(normal_map(h, 6.0), "rupe_n.png")
    ao = np.clip(1.0 - cav * 0.7 - crack * 0.5, 0.2, 1.0)
    rough = np.clip(0.84 + (grit - 0.5) * 0.2 - lich2 * 0.1, 0, 1)
    save(np.stack([ao, rough, np.zeros_like(ao)], -1), "rupe_o.png")


def cemento():
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    big = noise(N, 5, 21, 3)
    mid = noise(N, 5, 22, 12)
    fine = noise(N, 4, 23, 96, 0.6)
    rnd = np.random.default_rng(24)
    # pori: puntini scuri e piccoli crateri
    pori = np.zeros((N, N), np.float32)
    im = Image.new("L", (N, N), 0)
    dr = ImageDraw.Draw(im)
    for _ in range(2600):
        x, y = rnd.random() * N, rnd.random() * N
        r = rnd.random() ** 4 * 2.6 + 0.5
        dr.ellipse([x - r, y - r, x + r, y + r], fill=int(120 + rnd.random() * 135))
    pori = np.asarray(im.filter(ImageFilter.GaussianBlur(0.7)), np.float32) / 255.0
    # ghiaietto a vista (consumato): sassolini piu' chiari/scuri
    im2 = Image.new("L", (N, N), 128)
    dr2 = ImageDraw.Draw(im2)
    for _ in range(1600):
        x, y = rnd.random() * N, rnd.random() * N
        r = rnd.random() * 4.5 + 1.5
        dr2.ellipse([x - r, y - r * (0.6 + rnd.random() * 0.4), x + r, y + r], fill=int(60 + rnd.random() * 140))
    ghiaia = (np.asarray(im2.filter(ImageFilter.GaussianBlur(1.0)), np.float32) / 255.0 - 0.5)
    # macchie d'acqua e muffa
    macchie = np.clip((big - 0.45) * 2.5, 0, 1)
    colate = np.asarray(Image.fromarray((noise(N, 4, 25, 6) * 255).astype(np.uint8)).resize((N, N // 20)).resize((N, N), Image.BICUBIC), np.float32) / 255.0
    g = 0.62 + (mid - 0.5) * 0.16 + (fine - 0.5) * 0.1 + ghiaia * 0.12 * np.clip(mid * 2 - 0.6, 0, 1)
    g = g - macchie * 0.14 - np.clip(colate - 0.6, 0, 1) * 0.35 - pori * 0.18
    base = np.stack([g * 1.0, g * 0.985, g * 0.95], -1)
    # leggera patina verde nelle zone umide
    base[..., 0] -= macchie * 0.03
    base[..., 2] -= macchie * 0.04
    # crepette sottili
    f1, f2, _ = voronoi(N, 14, 26)
    cr = np.clip(1.0 - (f2 - f1) / 0.004, 0, 1) * np.clip((noise(N, 4, 27, 6) - 0.55) * 5.0, 0, 1)
    base *= (1.0 - cr[..., None] * 0.55)
    save(base, "cemento_a.jpg")
    h = 0.6 + (fine - 0.5) * 0.25 + ghiaia * 0.18 - pori * 0.5 - cr * 0.5 + (mid - 0.5) * 0.15
    save(normal_map(h, 3.2), "cemento_n.png")
    ao = np.clip(1.0 - pori * 0.45 - cr * 0.4, 0, 1)
    rough = np.clip(0.86 + (fine - 0.5) * 0.12 - macchie * 0.12, 0, 1)
    save(np.stack([ao, rough, np.zeros_like(ao)], -1), "cemento_o.png")


def erba():
    # terreno erboso visto dall'alto: fili fitti di verdi diversi, terra che spunta, trifoglio
    rnd = random.Random(31)
    big = noise(N, 5, 31, 4)
    im = Image.new("RGB", (N, N), (58, 74, 30))
    a = np.asarray(im, np.float32) / 255.0
    terra = np.clip((noise(N, 5, 32, 8) - 0.66) * 3.0, 0, 1) * 0.6
    a = a * (1 - terra[..., None]) + np.array([0.3, 0.24, 0.16]) * terra[..., None]
    im = Image.fromarray((a * 255).astype(np.uint8))
    dr = ImageDraw.Draw(im)
    hm = Image.new("L", (N, N), 60)
    dh = ImageDraw.Draw(hm)
    for _ in range(60000):
        x, y = rnd.random() * N, rnd.random() * N
        L = rnd.random() * 14 + 5
        ang = rnd.random() * math.tau
        x2, y2 = x + math.cos(ang) * L, y + math.sin(ang) * L
        b = big[int(y) % N, int(x) % N]
        t = rnd.random()
        col = (int(50 + 60 * t + 40 * b), int(80 + 70 * t + 30 * b), int(22 + 30 * t))
        if rnd.random() < 0.06:
            col = (int(150 + 40 * t), int(140 + 30 * t), int(70 + 20 * t))   # fili secchi
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                dr.line([(x + ox, y + oy), (x2 + ox, y2 + oy)], fill=col, width=2)
                dh.line([(x + ox, y + oy), (x2 + ox, y2 + oy)], fill=int(120 + 135 * t), width=2)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.5)), np.float32) / 255.0
    a *= (0.95 + (big[..., None] - 0.5) * 0.08)
    save(a, "erba_a.jpg")
    h = np.asarray(hm.filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255.0
    save(normal_map(h, 2.5), "erba_n.png")
    save(np.stack([0.5 + h * 0.5, np.full_like(h, 0.9), np.zeros_like(h)], -1), "erba_o.png")


def ciuffo():
    # ciuffo d'erba: tanti fili curvi che partono dal basso, verdi con le punte piu' chiare (RGBA)
    w, hh = 512, 512
    im = Image.new("RGBA", (w, hh), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    rnd = random.Random(41)
    for _ in range(140):
        x0 = w * 0.5 + rnd.gauss(0, w * 0.17)
        L = hh * (0.45 + rnd.random() * 0.52)
        bend = rnd.gauss(0, 0.35)
        wd = 5 + rnd.random() * 5
        t0 = rnd.random()
        pts = []
        for k in range(13):
            f = k / 12.0
            pts.append((x0 + bend * L * f * f, hh - 2 - L * f))
        for k in range(12):
            f = k / 12.0
            c = (int(40 + 70 * t0 + 80 * f), int(70 + 70 * t0 + 70 * f), int(18 + 30 * t0 + 20 * f), 255)
            if t0 > 0.9:
                c = (int(140 + 50 * f), int(130 + 40 * f), int(60 + 20 * f), 255)
            dr.line([pts[k], pts[k + 1]], fill=c, width=max(1, int(wd * (1.0 - f * 0.85))))
    im.save(os.path.join(OUT, "ciuffo_erba.png"))


if __name__ == "__main__":
    rupe()
    cemento()
    erba()
    ciuffo()
    print("ok")
