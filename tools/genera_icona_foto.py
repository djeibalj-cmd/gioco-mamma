# Icona dalla foto fatta generare dall'utente (steam/icona_sorgente.png, sfondo grigio chiaro):
# scontorna la mamma, la specchia, mette la cucina sfocata dietro, tutto dentro il riquadro arrotondato.
# Uscita: icon.png (512), icon.ico, steam/icona_1024.png
import os
import numpy as np
from scipy import ndimage
from PIL import Image, ImageFilter, ImageDraw, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import importlib.util
spec = importlib.util.spec_from_file_location("gfm", os.path.join(ROOT, "tools", "genera_foto_mamma.py"))

src = Image.open(os.path.join(ROOT, "steam", "icona_sorgente.png")).convert("RGB")
a = np.asarray(src).astype(np.float32)
sat = a.max(2) - a.min(2)
lum = a.mean(2)
g = ndimage.gaussian_filter(lum, 1.0)
grad = np.hypot(ndimage.sobel(g, 0), ndimage.sobel(g, 1))
cand = (sat < 22) & (lum > 150) & (grad < 14)
lab, n = ndimage.label(cand)
bordo = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
bg = np.isin(lab, list(bordo))
bg = ndimage.binary_closing(np.pad(bg, 4, mode='edge'), iterations=2)[4:-4, 4:-4]   # pad: senza, il bordo diventa 'mamma'
fg = ~bg
fg = ndimage.binary_fill_holes(fg)
fg = ndimage.binary_opening(fg, iterations=1)
# tieni solo il pezzo piu' grande (la mamma)
lab2, n2 = ndimage.label(fg)
if n2 > 1:
    sizes = ndimage.sum(fg, lab2, range(1, n2 + 1))
    fg = lab2 == (1 + int(np.argmax(sizes)))
m = Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
mamma = src.convert("RGBA")
mamma.putalpha(m)
mamma = ImageOps.mirror(mamma)
mamma.save(os.path.join(os.environ.get("DEBUG_DIR", "/tmp"), "scontornata.png"))

N = 1024
# sfondo: la cucina sfocata delle foto delle chiamate
def sfondo(n):
    import random
    random.seed(3)
    im = Image.new("RGB", (n, n)); d = ImageDraw.Draw(im)
    for y in range(n):
        t = y / n
        d.line([(0, y), (n, y)], fill=(int(205 - 70 * t), int(175 - 70 * t), int(135 - 60 * t)))
    d.rectangle((0, int(n * 0.62), n, n), fill=(120, 85, 60))
    d.rectangle((int(n * 0.05), int(n * 0.08), int(n * 0.32), int(n * 0.40)), fill=(170, 140, 105))
    d.rectangle((int(n * 0.68), int(n * 0.08), int(n * 0.95), int(n * 0.40)), fill=(170, 140, 105))
    b = Image.new("RGBA", (n, n), (0, 0, 0, 0)); bd = ImageDraw.Draw(b)
    for _ in range(26):
        x, y = random.uniform(0, n), random.uniform(0, n * 0.75); r = random.uniform(n * 0.03, n * 0.08)
        c = random.choice([(255, 235, 190), (255, 210, 150), (220, 240, 255), (255, 190, 170)])
        bd.ellipse((x - r, y - r, x + r, y + r), fill=c + (random.randint(40, 110),))
    im = im.convert("RGBA"); im.alpha_composite(b)
    return im.filter(ImageFilter.GaussianBlur(n * 0.025))
ic = sfondo(N)
# la mamma un po' piu' piccola, appoggiata al bordo di sotto: mano e ciabatta con margine dai lati
S = float(os.environ.get("SCALA", "1.35"))   # >1 = zoom: la mano tesa esce a sinistra, testa e ciabatta restano dentro
w = int(N * S); h = int(mamma.size[1] * w / mamma.size[0])
mm = mamma.resize((w, h), Image.LANCZOS)
x = int(os.environ.get("OFFX", "-250"))
y = int(os.environ.get("OFFY", str(N - h) if S <= 1.0 else "90"))
sh = Image.new("RGBA", mm.size, (0, 0, 0, 0)); sh.putalpha(mm.getchannel("A").point(lambda v: int(v * 0.4)))
ic.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18)), (x + 14, y + 10))
ic.alpha_composite(mm, (x, y))
v = Image.new("L", (N, N), 0)
ImageDraw.Draw(v).ellipse((-N * 0.25, -N * 0.25, N * 1.25, N * 1.25), fill=255)
v = v.filter(ImageFilter.GaussianBlur(N * 0.12))
ic = Image.composite(ic, Image.new("RGBA", (N, N), (20, 12, 8, 255)), v.point(lambda q: int(140 + q * 115 / 255)))
mk = Image.new("L", (N * 4, N * 4), 0)
ImageDraw.Draw(mk).rounded_rectangle((0, 0, N * 4 - 1, N * 4 - 1), radius=int(N * 0.18) * 4, fill=255)
ic.putalpha(mk.resize((N, N), Image.LANCZOS))
ic.save(os.path.join(ROOT, "steam", "icona_1024.png"))
ic.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
ic.save(os.path.join(ROOT, "icon.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("ok")
