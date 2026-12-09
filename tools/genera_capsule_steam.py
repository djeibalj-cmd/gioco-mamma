# Copertine Steam (capsule, libreria, hero, logo) in steam/capsule/.
# Stile: giallo del gioco a raggi tipo fumetto, mamma "sticker" (bordo bianco), titolo come nel menu,
# notifica meme "Mamma - 47 chiamate perse".
import os, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "steam", "capsule"); os.makedirs(OUT, exist_ok=True)
FB = os.path.join(ROOT, "assets", "font", "Poppins-Bold.ttf")
FM = os.path.join(ROOT, "assets", "font", "Poppins-Medium.ttf")
EM = "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf"
GIALLO = (255, 196, 0); GIALLO_CHIARO = (255, 214, 64); GIALLO_SCURO = (240, 170, 0)
CREMA = (255, 250, 242); ARANCIO = (255, 153, 66); BORDO = (31, 10, 8)
MAMMA = Image.open(os.path.join(ROOT, "steam", "mamma_scontornata.png")).convert("RGBA")
# ritaglio stretto attorno alla mamma
MAMMA = MAMMA.crop(MAMMA.getchannel("A").getbbox())

def sfondo(w, h, cx, cy, raggi=28):
    im = Image.new("RGBA", (w, h), GIALLO + (255,))
    d = ImageDraw.Draw(im)
    R = math.hypot(w, h) * 1.2
    for i in range(raggi):
        if i % 2:
            continue
        a0 = 2 * math.pi * i / raggi; a1 = 2 * math.pi * (i + 1) / raggi
        d.polygon([(cx, cy), (cx + R * math.cos(a0), cy + R * math.sin(a0)), (cx + R * math.cos(a1), cy + R * math.sin(a1))], fill=GIALLO_CHIARO + (255,))
    # retino a puntini negli angoli in basso
    dots = Image.new("RGBA", (w, h), (0, 0, 0, 0)); dd = ImageDraw.Draw(dots)
    s = max(10, int(min(w, h) * 0.035))
    for y in range(0, h + s, s):
        for x in range(0, w + s, s):
            t = max(0.0, 1.0 - math.hypot(x - 0, y - h) / (min(w, h) * 0.9)) + max(0.0, 1.0 - math.hypot(x - w, y - h) / (min(w, h) * 0.6))
            r = s * 0.42 * min(1.0, t)
            if r > 0.6:
                dd.ellipse((x - r, y - r, x + r, y + r), fill=GIALLO_SCURO + (255,))
    im.alpha_composite(dots)
    # vignetta leggera
    v = Image.new("L", (w, h), 0); ImageDraw.Draw(v).ellipse((-w * 0.2, -h * 0.3, w * 1.2, h * 1.3), fill=255)
    v = v.filter(ImageFilter.GaussianBlur(min(w, h) * 0.15))
    scuro = Image.new("RGBA", (w, h), (200, 110, 0, 255))
    return Image.composite(im, scuro, v.point(lambda q: int(170 + q * 85 / 255)))

def sticker(img, bordo_px):
    a = img.getchannel("A")
    big = Image.new("RGBA", (img.width + bordo_px * 4, img.height + bordo_px * 4), (0, 0, 0, 0))
    big.paste(img, (bordo_px * 2, bordo_px * 2), img)
    a2 = big.getchannel("A").point(lambda v: 255 if v > 60 else 0)
    k = bordo_px * 2 + 1
    stroke = a2.filter(ImageFilter.MaxFilter(k if k % 2 else k + 1)).filter(ImageFilter.GaussianBlur(0.8))
    out = Image.new("RGBA", big.size, (0, 0, 0, 0))
    sh = Image.new("RGBA", big.size, (60, 25, 0, 0)); sh.putalpha(stroke.point(lambda v: int(v * 0.45)))
    out.alpha_composite(sh.filter(ImageFilter.GaussianBlur(bordo_px * 1.5)), (int(bordo_px * 0.8), int(bordo_px * 1.6)) if False else (0, 0))
    white = Image.new("RGBA", big.size, (255, 255, 255, 0)); white.putalpha(stroke)
    lay = Image.new("RGBA", big.size, (0, 0, 0, 0))
    lay.alpha_composite(white); lay.alpha_composite(big)
    res = Image.new("RGBA", (big.width + bordo_px * 3, big.height + bordo_px * 3), (0, 0, 0, 0))
    sh2 = Image.new("RGBA", big.size, (90, 40, 0, 0)); sh2.putalpha(stroke.point(lambda v: int(v * 0.5)))
    res.alpha_composite(sh2.filter(ImageFilter.GaussianBlur(bordo_px * 1.2)), (bordo_px, bordo_px * 2))
    res.alpha_composite(lay)
    return res

def mamma_sticker(altezza, bordo=None, taglia_basso=1.0):
    m = MAMMA
    if taglia_basso < 1.0:
        m = m.crop((0, 0, m.width, int(m.height * taglia_basso)))
    sc = altezza / m.height
    m = m.resize((max(1, int(m.width * sc)), altezza), Image.LANCZOS)
    return sticker(m, bordo or max(4, int(altezza * 0.012)))

def titolo(larg, ruota=-4.0, una_riga=False):
    # "RISPONDI" crema + "ALLA MAMMA" arancio, bordo scuro spesso, ombra: come nel menu del gioco
    H = 1000
    im = Image.new("RGBA", (int(larg * 1.6), H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def scritta(testo, frac_w, y, col):
        size = 300
        f = ImageFont.truetype(FB, size)
        tw = d.textlength(testo, font=f)
        size = int(size * larg * frac_w / tw); f = ImageFont.truetype(FB, size)
        st = max(3, int(size * 0.09))
        bb = d.textbbox((0, 0), testo, font=f, stroke_width=st)
        x = (im.width - (bb[2] - bb[0])) // 2 - bb[0]
        # ombra
        d.text((x, y + int(size * 0.07)), testo, font=f, fill=BORDO + (150,), stroke_width=st, stroke_fill=BORDO + (150,))
        d.text((x, y), testo, font=f, fill=col + (255,), stroke_width=st, stroke_fill=BORDO + (255,))
        return y + (bb[3] - bb[1])
    if una_riga:
        scritta("RISPONDI ALLA MAMMA", 1.0, 40, CREMA)
    else:
        y = scritta("RISPONDI", 1.0, 20, CREMA)
        scritta("ALLA MAMMA", 0.82, y + 18, ARANCIO)
    im = im.crop(im.getchannel("A").getbbox())
    return im.rotate(ruota, resample=Image.BICUBIC, expand=True)

def notifica(larg):
    # bolla bianca tipo notifica del telefono
    h = int(larg * 0.27)
    im = Image.new("RGBA", (larg + 40, h + 40), (0, 0, 0, 0))
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0)); ImageDraw.Draw(sh).rounded_rectangle((20, 26, 20 + larg, 26 + h), radius=int(h * 0.32), fill=(80, 40, 0, 120))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((20, 16, 20 + larg, 16 + h), radius=int(h * 0.32), fill=(255, 255, 255, 245))
    r = int(h * 0.32); cx = 20 + int(h * 0.5); cy = 16 + h // 2
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(52, 199, 89, 255))
    fe = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", int(r * 1.5))
    d.text((cx, cy), "✆", font=fe, fill=(255, 255, 255), anchor="mm")
    tx = cx + r + int(h * 0.18)
    f1 = ImageFont.truetype(FB, int(h * 0.3)); f2 = ImageFont.truetype(FM, int(h * 0.22))
    d.text((tx, cy - int(h * 0.04)), "Mamma", font=f1, fill=(20, 20, 24), anchor="ls")
    cuore = Image.new("RGBA", (160, 160), (0, 0, 0, 0)); ImageDraw.Draw(cuore).text((80, 80), "❤️", font=ImageFont.truetype(EM, 109), embedded_color=True, anchor="mm")
    cs = int(h * 0.26); cuore = cuore.resize((cs, cs), Image.LANCZOS)
    im.alpha_composite(cuore, (int(tx + d.textlength("Mamma", font=f1) + h * 0.07), cy - int(h * 0.04) - cs + int(cs * 0.12)))
    d.text((tx, cy + int(h * 0.26)), "47 chiamate perse", font=f2, fill=(230, 50, 50), anchor="ls")
    fo = ImageFont.truetype(FM, int(h * 0.17))
    d.text((20 + larg - int(h * 0.25), 16 + int(h * 0.3)), "ora", font=fo, fill=(140, 140, 150), anchor="rs")
    return im

def capsule(w, h, nome, testo=True, mamma_h=1.05, mamma_x=0.55, tit_w=0.5, tit_xy=(0.04, 0.1), notif=None, ruota=-4.0, una_riga=False, taglia=1.0, mamma_y=0.04):
    im = sfondo(w, h, int(w * (mamma_x + 0.2)), int(h * 0.35))
    m = mamma_sticker(int(h * mamma_h), taglia_basso=taglia)
    # ancorata in alto a destra: la ciabatta resta sempre dentro, il resto puo' uscire in basso/a sinistra
    marg = int(min(w, h) * 0.03)
    im.alpha_composite(m, (w - m.width - marg - int(w * (1.0 - mamma_x)) * 0, marg + int(h * mamma_y)))
    if notif:
        n = notifica(int(w * notif[0]))
        im.alpha_composite(n, (int(w * notif[1]), int(h * notif[2])))
    if testo:
        t = titolo(int(w * tit_w), ruota, una_riga)
        im.alpha_composite(t, (int(w * tit_xy[0]), int(h * tit_xy[1])))
    im.convert("RGB").save(os.path.join(OUT, nome + ".png"))
    return im

# header 920x430, main 1232x706, small 462x174, vertical 748x896, library 600x900, hero 3840x1240, logo 1280x720
capsule(920, 430, "header_920x430", mamma_y=0.0, mamma_h=1.12, mamma_x=0.50, tit_w=0.50, tit_xy=(0.03, 0.08), notif=(0.36, 0.04, 0.56))
capsule(1232, 706, "main_1232x706", mamma_y=0.0, mamma_h=1.12, mamma_x=0.50, tit_w=0.50, tit_xy=(0.03, 0.1), notif=(0.34, 0.05, 0.56))
capsule(462, 174, "small_462x174", mamma_h=1.75, mamma_y=0.0, tit_w=0.52, tit_xy=(0.02, 0.08))
# verticali: titolo sopra, mamma sotto
def verticale(w, h, nome):
    im = sfondo(w, h, w // 2, int(h * 0.55))
    m = mamma_sticker(int(h * 0.78))
    im.alpha_composite(m, ((w - m.width) // 2 + int(w * 0.04), int(h * 0.30)))
    n = notifica(int(w * 0.62)); im.alpha_composite(n, (int(w * 0.03), int(h * 0.80)))
    t = titolo(int(w * 0.86), -4.0); im.alpha_composite(t, ((w - t.width) // 2, int(h * 0.035)))
    im.convert("RGB").save(os.path.join(OUT, nome + ".png"))
verticale(748, 896, "vertical_748x896")
verticale(600, 900, "library_600x900")
# hero della libreria: niente testo, la mamma a destra (il logo lo mette Steam sopra a sinistra)
h = capsule(3840, 1240, "library_hero_3840x1240", testo=False, mamma_h=1.15, mamma_x=0.60)
# logo della libreria: solo il titolo su trasparente
lg = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); t = titolo(1180, -3.0)
t.thumbnail((1240, 680)); lg.alpha_composite(t, ((1280 - t.width) // 2, (720 - t.height) // 2)); lg.save(os.path.join(OUT, "library_logo_1280x720.png"))
print("ok")
