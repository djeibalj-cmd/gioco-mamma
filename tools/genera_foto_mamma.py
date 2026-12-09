# Foto della mamma VERA (modello 3D del gioco) per il riquadro delle chiamate e per l'icona.
# I render 1024x1024 con sfondo trasparente stanno in tools/render_mamma/ (fatti con ritratto_mamma.gd:
# scena con un Node3D che ha quello script, lanciata con SHOT_DIR=<cartella>).
# Uscita: assets/mamma/<umore>.png (384x384, angoli arrotondati) + icon.png / icon.ico
import os, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R = os.path.join(ROOT, "tools", "render_mamma")
UMORI = {"normale": "ascolta", "felice": "phone", "preoccupata": "ride", "arrabbiata": "piange", "scioccata": "sconvolta"}
# taglio (frazioni del render): niente dita o mani mozzate sul bordo in basso
TAGLIO = (0.15, 0.12, 0.85, 0.82)
# con le mani al petto si inquadra piu' largo: mani intere, non solo le unghie sul bordo
TAGLIO_MANI = (0.05, 0.10, 0.95, 1.0)
CON_MANI = ("ride", "sconvolta")

def sfondo(n, seed=3):
    # cucina sfocata: muro caldo, pensili, luci a bolla
    random.seed(seed)
    im = Image.new("RGB", (n, n))
    d = ImageDraw.Draw(im)
    for y in range(n):
        t = y / n
        d.line([(0, y), (n, y)], fill=(int(205 - 70 * t), int(175 - 70 * t), int(135 - 60 * t)))
    d.rectangle((0, int(n * 0.62), n, n), fill=(120, 85, 60))            # piano di lavoro
    d.rectangle((int(n * 0.05), int(n * 0.08), int(n * 0.32), int(n * 0.40)), fill=(170, 140, 105))
    d.rectangle((int(n * 0.68), int(n * 0.08), int(n * 0.95), int(n * 0.40)), fill=(170, 140, 105))
    b = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    bd = ImageDraw.Draw(b)
    for _ in range(26):
        x, y = random.uniform(0, n), random.uniform(0, n * 0.75)
        r = random.uniform(n * 0.03, n * 0.08)
        c = random.choice([(255, 235, 190), (255, 210, 150), (220, 240, 255), (255, 190, 170)])
        bd.ellipse((x - r, y - r, x + r, y + r), fill=c + (random.randint(40, 110),))
    im = im.convert("RGBA")
    im.alpha_composite(b)
    return im.filter(ImageFilter.GaussianBlur(n * 0.025))

def foto(nome_render, n, taglio=None):
    src = Image.open(os.path.join(R, "r_%s.png" % nome_render)).convert("RGBA")
    w, h = src.size
    t = taglio or (TAGLIO_MANI if nome_render in CON_MANI else TAGLIO)
    src = src.crop((int(t[0] * w), int(t[1] * h), int(t[2] * w), int(t[3] * h))).resize((n, n), Image.LANCZOS)
    im = sfondo(n)
    # ombra morbida dietro la mamma
    sh = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    sh.putalpha(src.getchannel("A").point(lambda a: int(a * 0.45)))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(n * 0.03)), (int(n * 0.02), int(n * 0.015)))
    im.alpha_composite(src)
    im = ImageEnhance.Contrast(im).enhance(1.05)
    # vignettatura
    v = Image.new("L", (n, n), 0)
    ImageDraw.Draw(v).ellipse((-n * 0.25, -n * 0.25, n * 1.25, n * 1.25), fill=255)
    v = v.filter(ImageFilter.GaussianBlur(n * 0.12))
    dark = Image.new("RGBA", (n, n), (20, 12, 8, 255))
    im = Image.composite(im, dark, v.point(lambda a: int(110 + a * 145 / 255)))
    return im

def arrotonda(im, rad):
    n = im.size[0]
    m = Image.new("L", (n * 4, n * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), radius=rad * 4, fill=255)
    out = im.copy()
    out.putalpha(m.resize((n, n), Image.LANCZOS))
    return out

for umore, rnd in UMORI.items():
    arrotonda(foto(rnd, 384), 40).save(os.path.join(ROOT, "assets", "mamma", umore + ".png"))

# ICONA: la mamma arrabbiata, tutto dentro il riquadro, cornetta verde in basso a destra (dentro)
N = 1024
ic = foto("piange", N, (0.17, 0.11, 0.89, 0.83))   # mamma un po' a sinistra: la cornetta non copre la faccia
d = ImageDraw.Draw(ic)
cx, cy, r = int(N * 0.80), int(N * 0.80), int(N * 0.135)
sh = Image.new("RGBA", (N, N), (0, 0, 0, 0))
ImageDraw.Draw(sh).ellipse((cx - r, cy - r + 12, cx + r, cy + r + 12), fill=(0, 0, 0, 120))
ic.alpha_composite(sh.filter(ImageFilter.GaussianBlur(14)))
d = ImageDraw.Draw(ic)
d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(52, 199, 89))
# cornetta: glifo U+2706 di DejaVu Sans (cornetta dentro un cerchio), bianco
from PIL import ImageFont
f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", int(r * 2.0))
d.text((cx, cy), "\u2706", font=f, fill=(255, 255, 255), anchor="mm")
ic = arrotonda(ic, int(N * 0.18))
ic.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
ic.save(os.path.join(ROOT, "icon.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
ic.save(os.path.join(ROOT, "steam", "icona_1024.png"))
print("ok")
