# Texture del boss del Purgatorio (L'ARCHIVISTA DELLE COLPE) e della sua arena.
#   statua_a.jpg / statua_n.png / statua_o.png   marmo statuario bianco con venature grigie (lucido)
#   pagina_a.jpg                                  pagina del registro: carta antica scritta a mano (inchiostro)
#   faldone_a.jpg                                 dorso di un faldone d'archivio con etichetta
#   pav_marmo_a/n/o                               pavimento della terrazza: lastre di marmo lucido con le fughe
#   timbro.png                                    impronta del timbro "DELUSA" (inchiostro rosso, RGBA)
# Avvio: python3 tools/archivista_tex.py   (scrive in assets/tex)
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "tex")
FONT = os.path.join(os.path.dirname(__file__), "..", "assets", "font")
rng = np.random.default_rng(7)


def noise(n, octaves=6, seed=0, base=4):
    # rumore frattale tileabile (somma di rumori bilineari a griglie sempre piu' fini)
    r = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        g = base * (2 ** o)
        grid = r.random((g, g)).astype(np.float32)
        img = Image.fromarray((grid * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
        # tileabile: la griglia si ripete, ridimensiono una griglia estesa
        ext = np.tile(grid, (2, 2))
        img = Image.fromarray((ext * 255).astype(np.uint8)).resize((n * 2, n * 2), Image.BICUBIC).crop((n // 2, n // 2, n // 2 + n, n // 2 + n))
        out += np.asarray(img, np.float32) / 255.0 * amp
        tot += amp
        amp *= 0.5
    return out / tot


def marmo():
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    f1 = noise(n, 7, 1, 3)
    f2 = noise(n, 6, 2, 5)
    f3 = noise(n, 5, 3, 8)
    # venature: bande sottili deformate dal rumore (vene principali diagonali + capillari)
    v1 = np.abs(np.sin((xx * 2.0 + yy * 1.0) * math.pi * 2.0 + f1 * 9.0))
    vena = np.power(1.0 - v1, 24.0) * 0.8
    v2 = np.abs(np.sin((xx * 1.0 - yy * 3.0) * math.pi * 2.0 + f2 * 14.0))
    cap = np.power(1.0 - v2, 30.0) * 0.6
    v3 = np.abs(np.sin((xx * 5.0 + yy * 2.0) * math.pi * 2.0 + f3 * 18.0))
    fine = np.power(1.0 - v3, 60.0) * 0.35
    vene = np.clip(vena + cap + fine, 0, 1)
    nuvola = (f2 - 0.5) * 0.08 + (f3 - 0.5) * 0.05
    base = np.stack([0.93 + nuvola, 0.925 + nuvola, 0.91 + nuvola * 0.9], -1)
    col_vena = np.array([0.55, 0.56, 0.6])
    a = base * (1 - vene[..., None] * 0.55) + col_vena * vene[..., None] * 0.55 * 0.6
    a = np.clip(a, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8)).save(os.path.join(OUT, "statua_a.jpg"), quality=92)
    # rilievo leggerissimo (le vene sono appena incise) + grana
    h = 1.0 - vene * 0.6 + (noise(n, 4, 9, 64) - 0.5) * 0.3
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    k = 1.2
    nx, ny, nz = -gx * k, gy * k, np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    nm = np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5
    Image.fromarray((nm * 255).astype(np.uint8)).save(os.path.join(OUT, "statua_n.png"))
    ao = 0.92 - vene * 0.1
    rough = 0.28 + vene * 0.25 + (f3 - 0.5) * 0.12
    o = np.stack([ao, rough, np.zeros_like(ao)], -1)
    Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "statua_o.png"))


def pagina():
    w, h = 512, 704
    f = noise(1024, 6, 11, 4)[:h, :w]
    base = np.stack([0.93 - f * 0.12, 0.88 - f * 0.14, 0.74 - f * 0.16], -1)
    # bordi bruniti
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.minimum(np.minimum(xx, w - 1 - xx) / w, np.minimum(yy, h - 1 - yy) / h)
    bord = np.clip(1.0 - d / 0.08, 0, 1) ** 2
    base = base * (1 - bord[..., None] * 0.35)
    im = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    dr = ImageDraw.Draw(im)
    r = random.Random(5)
    # titolo e righe scritte a mano: tratti ondulati d'inchiostro, con date in rosso a sinistra
    try:
        ft = ImageFont.truetype(os.path.join(FONT, "Poppins-Bold.ttf"), 26)
    except OSError:
        ft = None
    dr.text((40, 34), "REGISTRO DELLE COLPE", fill=(90, 20, 18), font=ft)
    y = 90
    while y < h - 40:
        x = 40
        dr.line([(36, y + 10), (54, y + 10)], fill=(150, 30, 25), width=3)
        x = 66
        end = w - 40 - r.randint(0, 120)
        pts = []
        while x < end:
            word = r.randint(18, 60)
            pts = []
            for k in range(word // 3):
                pts.append((x + k * 3, y + 8 + math.sin(k * 1.7 + r.random() * 3) * 4 + r.random() * 2))
            if len(pts) > 1:
                dr.line(pts, fill=(40, 28, 22), width=2)
            x += word + r.randint(8, 14)
        y += r.randint(30, 36)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    im.save(os.path.join(OUT, "pagina_a.jpg"), quality=90)


def faldone():
    w, h = 256, 512
    f = noise(512, 5, 21, 6)[:h, :w]
    base = np.stack([0.42 + f * 0.1, 0.36 + f * 0.08, 0.27 + f * 0.06], -1)
    im = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    dr = ImageDraw.Draw(im)
    dr.rectangle([30, 60, 226, 250], fill=(236, 228, 205), outline=(60, 45, 30), width=3)
    try:
        f1 = ImageFont.truetype(os.path.join(FONT, "Poppins-Bold.ttf"), 30)
        f2 = ImageFont.truetype(os.path.join(FONT, "Poppins-Medium.ttf"), 20)
    except OSError:
        f1 = f2 = None
    dr.text((46, 78), "COLPE", fill=(110, 20, 18), font=f1)
    dr.text((46, 124), "vol. 4.312", fill=(40, 30, 25), font=f2)
    dr.text((46, 160), "chiamate perse", fill=(40, 30, 25), font=f2)
    dr.text((46, 196), "2019 - oggi", fill=(40, 30, 25), font=f2)
    dr.ellipse([103, 360, 153, 410], fill=(30, 22, 18), outline=(150, 140, 120), width=4)
    im.save(os.path.join(OUT, "faldone_a.jpg"), quality=90)


def timbro():
    n = 512
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    col = (185, 18, 22, 255)
    dr.rounded_rectangle([20, 150, n - 20, n - 150], radius=26, outline=col, width=18)
    dr.rounded_rectangle([46, 176, n - 46, n - 176], radius=14, outline=col, width=6)
    try:
        f = ImageFont.truetype(os.path.join(FONT, "Poppins-Bold.ttf"), 92)
    except OSError:
        f = None
    tw = dr.textlength("DELUSA", font=f)
    dr.text(((n - tw) / 2, n / 2 - 78), "DELUSA", fill=col, font=f)
    # inchiostro irregolare: buchi a caso
    a = np.asarray(im).copy()
    m = noise(n, 5, 31, 16)
    holes = m < 0.36
    a[..., 3] = np.where(holes, (a[..., 3] * 0.25).astype(np.uint8), a[..., 3])
    Image.fromarray(a).save(os.path.join(OUT, "timbro.png"))


def pavimento():
    # lastre di marmo lucido 4x4 (ogni lastra con il suo taglio di venatura e tono), fughe sottili
    n = 1024
    a = np.asarray(Image.open(os.path.join(OUT, "statua_a.jpg")).convert("RGB"), np.float32) / 255.0
    f1 = noise(n, 7, 41, 3)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    out = np.zeros_like(a)
    h = np.ones((n, n), np.float32)
    r = random.Random(3)
    cells = 4
    cs = n // cells
    for j in range(cells):
        for i in range(cells):
            # ogni lastra prende un pezzo diverso del marmo, girato, con tono un po' diverso
            ox, oy = r.randint(0, n - 1), r.randint(0, n - 1)
            blk = np.roll(np.roll(a, -oy, 0), -ox, 1)[:cs, :cs]
            if r.random() < 0.5:
                blk = blk.transpose(1, 0, 2)
            blk = 1.0 - (1.0 - blk) * 0.55
            tone = np.array([1.0, 0.98 + r.random() * 0.02, 0.95 + r.random() * 0.04]) * (0.95 + r.random() * 0.06)
            out[j * cs:(j + 1) * cs, i * cs:(i + 1) * cs] = blk * tone
    gx = np.minimum(xx * cells % 1.0, 1.0 - xx * cells % 1.0)
    gy = np.minimum(yy * cells % 1.0, 1.0 - yy * cells % 1.0)
    g = np.minimum(gx, gy) * cs
    fuga = np.clip(1.0 - (g - 1.0) / 2.0, 0, 1)
    out = out * (1 - fuga[..., None] * 0.45) + np.array([0.55, 0.5, 0.46]) * fuga[..., None] * 0.45
    # leggera usura: piu' opaco/scuro vicino alle fughe e a chiazze
    out *= (1.0 - (f1 - 0.5)[..., None] * 0.06)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "pav_marmo_a.jpg"), quality=92)
    h = 1.0 - fuga * 0.8
    gx2 = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    gy2 = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    nx, ny, nz = -gx2 * 2.0, gy2 * 2.0, np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    nm = np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5
    Image.fromarray((nm * 255).astype(np.uint8)).save(os.path.join(OUT, "pav_marmo_n.png"))
    ao = 1.0 - fuga * 0.5
    rough = 0.12 + fuga * 0.6 + (f1 - 0.5) * 0.14
    o = np.stack([ao, np.clip(rough, 0.05, 1), np.zeros_like(ao)], -1)
    Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "pav_marmo_o.png"))


if __name__ == "__main__":
    marmo()
    pavimento()
    pagina()
    faldone()
    timbro()
    print("ok")
