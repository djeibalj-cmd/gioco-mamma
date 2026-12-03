#!/usr/bin/env python3
"""Texture dei livelli 6-10.
  zio_gino_a.jpg   la foto dello zio Gino sul cavalletto (livello 7): foto tessera da patente, venuta male
  asfalto_*        l'asfalto della strada dell'esame di guida (livello 9)
  marmo_*          il marmo bianco dello sportello delle anime (livello 10)
Uso: python3 tools/texture_livelli6_10.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import genera_texture as G

OUT = G.OUT
FONTS = G.FONTS


def font(name, size):
    for p in [FONTS + "dejavu/" + name, FONTS + name]:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


# ---------------------------------------------------------------- zio Gino

def zio_gino():
    W, H = 480, 620
    rng = np.random.default_rng(7)
    # sfondo da fototessera: azzurrino sfumato
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    bg = G.lerp(G.c(150, 170, 190), G.c(95, 112, 135), np.clip((yy / H) * 0.8 + np.abs(xx / W - 0.5) * 0.6, 0, 1))
    img = Image.fromarray((bg * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    cx = W // 2
    # giacca, camicia, cravatta
    d.ellipse([cx - 230, 430, cx + 230, 760], fill=(58, 52, 50))
    d.polygon([(cx - 70, 440), (cx + 70, 440), (cx, 560)], fill=(236, 232, 222))
    d.polygon([(cx - 18, 452), (cx + 18, 452), (cx + 28, 560), (cx, 600), (cx - 28, 560)], fill=(120, 30, 40))
    d.polygon([(cx - 70, 440), (cx - 10, 470), (cx - 95, 610)], fill=(48, 43, 41))
    d.polygon([(cx + 70, 440), (cx + 10, 470), (cx + 95, 610)], fill=(48, 43, 41))
    # collo e orecchie
    d.rectangle([cx - 52, 360, cx + 52, 455], fill=(214, 160, 130))
    d.ellipse([cx - 150, 220, cx - 105, 300], fill=(205, 150, 120))
    d.ellipse([cx + 105, 220, cx + 150, 300], fill=(205, 150, 120))
    # testa (un po' a pera)
    d.ellipse([cx - 125, 110, cx + 125, 420], fill=(222, 168, 136))
    d.ellipse([cx - 112, 300, cx + 112, 430], fill=(218, 163, 132))
    # riporto: tre ciocche tirate da un lato all'altro sulla pelata
    for i, yy0 in enumerate([132, 150, 170]):
        d.arc([cx - 150, yy0 - 10, cx + 130, yy0 + 90], 195, 330, fill=(60, 50, 45), width=7 - i)
    d.ellipse([cx - 130, 200, cx - 98, 260], fill=(150, 145, 140))
    d.ellipse([cx + 98, 200, cx + 130, 260], fill=(150, 145, 140))
    # sopracciglia folte
    d.polygon([(cx - 95, 232), (cx - 25, 222), (cx - 25, 236), (cx - 92, 246)], fill=(70, 60, 55))
    d.polygon([(cx + 95, 232), (cx + 25, 222), (cx + 25, 236), (cx + 92, 246)], fill=(70, 60, 55))
    # occhiali spessi
    for sx in (-1, 1):
        ex = cx + sx * 58
        d.ellipse([ex - 44, 240, ex + 44, 300], outline=(30, 25, 22), width=7)
        d.ellipse([ex - 12, 260, ex + 12, 280], fill=(255, 255, 255))
        d.ellipse([ex - 6 + sx * 3, 264, ex + 6 + sx * 3, 276], fill=(40, 30, 25))
        d.arc([ex - 20, 252, ex + 20, 268], 200, 340, fill=(150, 100, 80), width=3)   # occhio mezzo chiuso (foto venuta male)
    d.line([(cx - 14, 268), (cx + 14, 268)], fill=(30, 25, 22), width=6)
    # naso grande
    d.ellipse([cx - 30, 270, cx + 30, 345], fill=(206, 140, 112))
    d.ellipse([cx - 22, 322, cx - 4, 338], fill=(150, 90, 70))
    d.ellipse([cx + 4, 322, cx + 22, 338], fill=(150, 90, 70))
    # baffoni
    d.chord([cx - 90, 330, cx + 90, 400], 180, 360, fill=(80, 70, 62))
    d.polygon([(cx - 90, 365), (cx - 115, 385), (cx - 70, 372)], fill=(80, 70, 62))
    d.polygon([(cx + 90, 365), (cx + 115, 385), (cx + 70, 372)], fill=(80, 70, 62))
    # bocca un po' storta, mezzo sbadiglio
    d.ellipse([cx - 24, 378, cx + 30, 402], fill=(110, 50, 45))
    # neo sulla guancia
    d.ellipse([cx + 62, 330, cx + 72, 340], fill=(90, 55, 40))
    img = img.filter(ImageFilter.GaussianBlur(1.4))
    # pellicola: grana, colori smorti, vignetta, flash
    a = np.asarray(img).astype(np.float32) / 255.0
    a = a * np.array([1.04, 0.98, 0.88]) + 0.03
    a += (rng.random((H, W, 1)) - 0.5) * 0.07
    vig = np.clip(1.15 - (((xx - W / 2) / W) ** 2 + ((yy - H / 2) / H) ** 2) * 1.4, 0.6, 1.0)
    a *= vig[..., None]
    flash = np.exp(-(((xx - cx + 20) / 50) ** 2 + ((yy - 160) / 30) ** 2)) * 0.35
    a += flash[..., None]
    # bordo bianco da foto stampata, con didascalia
    out = Image.new("RGB", (W + 40, H + 110), (240, 236, 226))
    out.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), (20, 20))
    dd = ImageDraw.Draw(out)
    f = font("DejaVuSerif-Bold.ttf", 40)
    txt = "Gino  1948 - 2026"
    tw = dd.textlength(txt, font=f)
    dd.text(((W + 40 - tw) / 2, H + 38), txt, font=f, fill=(40, 35, 30))
    out = out.resize((512, 680), Image.LANCZOS)
    out.save(os.path.join(OUT, "zio_gino_a.jpg"), quality=92)


# ---------------------------------------------------------------- asfalto

def asfalto():
    S = 1024
    rng = np.random.default_rng(31)
    base = G.fbm(S, S, 8, 8, 6, rng)
    grit = rng.random((S, S)).astype(np.float32)
    grit = G.blur(grit, 0.6)
    stones = (grit > 0.82).astype(np.float32) * 0.5 + (grit < 0.08).astype(np.float32) * -0.4
    patch = G.fbm(S, S, 3, 3, 3, rng)
    col = G.lerp(G.c(48, 48, 52), G.c(82, 80, 78), np.clip(base * 0.9 + stones * 0.5, 0, 1))
    col = G.lerp(col, G.c(36, 36, 40), np.clip((patch - 0.55) * 4.0, 0, 1) * 0.6)     # rattoppi scuri
    # crepe
    cr = G.fbm(S, S, 6, 6, 4, rng)
    crack = np.clip(1.0 - np.abs(cr - 0.5) * 80.0, 0, 1) * (G.fbm(S, S, 4, 4, 2, rng) > 0.55)
    col = col * (1.0 - crack[..., None] * 0.6)
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "asfalto_a.jpg"), quality=90)
    h = base * 0.4 + grit * 0.5 - crack * 0.6
    _normal(h, "asfalto", 3.0)
    o = np.zeros((S, S, 3), np.float32)
    o[..., 0] = 1.0 - crack * 0.6
    o[..., 1] = np.clip(0.82 + grit * 0.15 - (patch > 0.6) * 0.1, 0, 1)
    Image.fromarray((o * 255).astype(np.uint8)).save(os.path.join(OUT, "asfalto_o.png"))


def _normal(h, name, k):
    gy, gx = np.gradient(h.astype(np.float32))
    n = np.dstack([-gx * k, gy * k, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_n.png"))


# ---------------------------------------------------------------- marmo

def marmo():
    S = 1024
    rng = np.random.default_rng(77)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    warp = G.fbm(S, S, 4, 4, 6, rng)
    v = np.sin((xx * 3.0 + yy * 5.0 + warp * 6.0) * np.pi * 2.0)
    vein = np.clip(1.0 - np.abs(v) * 7.0, 0, 1) ** 2
    fine = np.clip(1.0 - np.abs(np.sin((xx * 9 - yy * 4 + G.fbm(S, S, 8, 8, 5, rng) * 4.0) * np.pi * 2.0)) * 18.0, 0, 1)
    cloud = G.fbm(S, S, 6, 6, 5, rng)
    col = G.lerp(G.c(246, 244, 240), G.c(222, 220, 218), cloud)
    col = G.lerp(col, G.c(150, 150, 158), vein * 0.75)
    col = G.lerp(col, G.c(190, 175, 150), fine * 0.35)
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "marmo_a.jpg"), quality=92)
    _normal(vein * 0.2 + cloud * 0.05, "marmo", 1.0)
    o = np.zeros((S, S, 3), np.float32)
    o[..., 0] = 1.0
    o[..., 1] = 0.16 + vein * 0.1
    Image.fromarray((o * 255).astype(np.uint8)).save(os.path.join(OUT, "marmo_o.png"))


if __name__ == "__main__":
    zio_gino()
    asfalto()
    marmo()
    print("ok")
