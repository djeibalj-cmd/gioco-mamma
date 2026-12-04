# Genera i cartelli e le scritte meme dei trailer (1920x1080)
import os, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
G = os.environ.get("GIOCO", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cards")
os.makedirs(OUT, exist_ok=True)
W, H = 1920, 1080
FB = G + "/assets/font/Poppins-Bold.ttf"
FM = G + "/assets/font/Poppins-Medium.ttf"
def font(p, s): return ImageFont.truetype(p, s)

LIV = [
 ("cameriere", "IL CAMERIERE", "Porta il panino al tavolo senza farlo cadere.", (0.92,0.55,0.16), ("POV: hai UN solo compito", "e la mamma chiama ADESSO")),
 ("appuntamento", "L'APPUNTAMENTO", "Cena con Giulia. Il telefono è sotto il tavolo...", (0.88,0.2,0.38), ("Primo appuntamento con lei", "Mamma: «Hai mangiato?»")),
 ("fuga", "LA FUGA", "Scappa dai carabinieri. Lei vuole sapere se hai mangiato.", (0.15,0.42,0.95), ("Ti inseguono i carabinieri", "Mamma: «Metti la giacca»")),
 ("colloquio", "IL COLLOQUIO", "Non sudare davanti alla selezionatrice.", (0.2,0.5,0.95), ("Colloquio per il posto fisso", "La mamma in cuffia. Ovviamente.")),
 ("mamma", "LA MAMMA IN PERSONA", "Il boss. Scappa per casa e schiva le ciabatte.", (0.86,0.16,0.14), ("Quando torni a casa alle 4", "e lei ha già la ciabatta in mano")),
 ("funambolo", "IL FUNAMBOLO", "Un cavo tra due montagne. Lei vuole sapere se ti sei coperto.", (0.95,0.45,0.2), ("Su un filo a 2000 metri", "«TI SEI COPERTO?»")),
 ("funerale", "IL FUNERALE", "Lo zio Gino è morto. Non ridere. NON RIDERE.", (0.45,0.3,0.55), ("Il funerale dello zio Gino", "NON. RIDERE.")),
 ("call", "LA CALL DI LAVORO", "Riunione col capo, microfono acceso, mamma in linea.", (0.3,0.45,0.95), ("Riunione col capo, microfono acceso", "e la mamma in linea")),
 ("patente", "L'ESAME DI GUIDA", "L'esaminatore ha bocciato anche sua madre.", (0.85,0.15,0.15), ("Esame della patente", "Lei: in vivavoce")),
 ("eredita", "L'EREDITÀ", "Il boss: la zia Carmela. Arraffa l'eredità prima di lei.", (0.6,0.25,0.85), ("Lo zio ha lasciato tutto «a chi arriva prima»", "la zia Carmela ha 74 anni e corre")),
 ("aldila", "L'ALDILÀ", "Sei morto. Lei chiama lo stesso.", (0.85,0.65,0.2), ("Sei morto.", "Lei chiama lo stesso.")),
]

def c255(c, k=1.0): return tuple(int(max(0, min(1, v * k)) * 255) for v in c)

def outlined(d, xy, txt, f, fill, stroke, sw, anchor="mm"):
    d.text(xy, txt, font=f, fill=fill, stroke_width=sw, stroke_fill=stroke, anchor=anchor)

def fit(txt, path, size, maxw):
    while size > 20:
        f = font(path, size)
        if f.getbbox(txt)[2] - f.getbbox(txt)[0] <= maxw: return f
        size -= 4
    return font(path, size)

def bg_grad(c1, c2):
    im = Image.new("RGB", (W, H))
    px = im.load()
    for y in range(0, H, 2):
        for x in range(0, W, 2):
            dx, dy = (x - W/2)/W, (y - H*0.45)/H
            t = min(1.0, math.sqrt(dx*dx*1.2 + dy*dy*1.6) * 1.6)
            col = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
            px[x, y] = col; px[x+1 if x+1<W else x, y] = col
            px[x, y+1 if y+1<H else y] = col; px[x+1 if x+1<W else x, y+1 if y+1<H else y] = col
    return im

def rays(im, col, n=24, alpha=26):
    ov = Image.new("RGBA", (W, H), (0,0,0,0)); d = ImageDraw.Draw(ov)
    cx, cy = W/2, H*0.45
    for i in range(n):
        a0 = i * 2*math.pi/n; a1 = a0 + math.pi/n
        d.polygon([(cx, cy), (cx + math.cos(a0)*2400, cy + math.sin(a0)*2400), (cx + math.cos(a1)*2400, cy + math.sin(a1)*2400)], fill=col + (alpha,))
    im.paste(ov, (0, 0), ov)

def logo(d, cy, scale=1.0):
    f1 = font(FB, int(170*scale)); f2 = font(FB, int(92*scale))
    outlined(d, (W/2+6, cy+10), "RISPONDI", f1, (0,0,0,110), (0,0,0,110), int(22*scale))
    outlined(d, (W/2, cy), "RISPONDI", f1, (255,250,242), (30,10,8), int(18*scale))
    outlined(d, (W/2, cy + 150*scale), "ALLA MAMMA", f2, (255,153,66), (30,10,8), int(14*scale))

# ---------- 1. chiamata in arrivo
def chiamata():
    im = bg_grad((30, 26, 38), (6, 5, 9)).convert("RGBA")
    d = ImageDraw.Draw(im)
    # telefono
    pw, ph = 520, 980
    x0, y0 = (W - pw)//2, (H - ph)//2 + 20
    sh = Image.new("RGBA", (W, H), (0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle([x0+10, y0+24, x0+pw+10, y0+ph+24], 70, fill=(0,0,0,170))
    sh = sh.filter(ImageFilter.GaussianBlur(26)); im.alpha_composite(sh)
    d.rounded_rectangle([x0, y0, x0+pw, y0+ph], 70, fill=(14, 14, 18), outline=(70, 70, 80), width=5)
    scr = Image.new("RGBA", (pw-36, ph-36))
    sp = scr.load()
    for y in range(scr.height):
        t = y / scr.height
        c = (int(70 + 40*t), int(40 + 10*t), int(90 - 40*t), 255)
        for x in range(scr.width): sp[x, y] = c
    mask = Image.new("L", scr.size, 0); ImageDraw.Draw(mask).rounded_rectangle([0,0,scr.width-1,scr.height-1], 56, fill=255)
    im.paste(scr, (x0+18, y0+18), mask)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([W/2-70, y0+40, W/2+70, y0+70], 15, fill=(0,0,0))
    # foto della mamma
    ph_img = Image.open(G + "/assets/mamma/normale.png").convert("RGBA").resize((300, 300), Image.LANCZOS)
    m = Image.new("L", (300, 300), 0); ImageDraw.Draw(m).ellipse([0,0,299,299], fill=255)
    cy = y0 + 330
    d.ellipse([W/2-162, cy-162, W/2+162, cy+162], fill=(255,255,255,60))
    im.paste(ph_img, (int(W/2-150), int(cy-150)), m)
    d = ImageDraw.Draw(im)
    f = font(FB, 64)
    d.text((W/2, cy + 230), "Mamma", font=f, fill=(255,255,255), anchor="mm")
    # cuore
    hx, hy, r = W/2 + d.textlength("Mamma", font=f)/2 + 44, cy + 232, 13
    d.ellipse([hx-r*2, hy-r*1.6, hx, hy+r*0.4], fill=(255,70,90)); d.ellipse([hx, hy-r*1.6, hx+r*2, hy+r*0.4], fill=(255,70,90))
    d.polygon([(hx-r*1.95, hy-r*0.3), (hx+r*1.95, hy-r*0.3), (hx, hy+r*2.1)], fill=(255,70,90))
    d.text((W/2, cy + 300), "sta chiamando...", font=font(FM, 36), fill=(235,225,240), anchor="mm")
    d.text((W/2, cy + 345), "(per la 14ª volta oggi)", font=font(FM, 26), fill=(200,190,210), anchor="mm")
    by = y0 + ph - 150
    for bx, col, lab in [(W/2-130, (235,60,60), "Rifiuta"), (W/2+130, (60,200,90), "Rispondi")]:
        d.ellipse([bx-58, by-58, bx+58, by+58], fill=col)
        d.text((bx, by+92), lab, font=font(FM, 28), fill=(240,240,240), anchor="mm")
    # cornetta disegnata (arco spesso con le due estremita')
    for bx, rot in [(W/2-130, 135), (W/2+130, 0)]:
        ic = Image.new("RGBA", (120, 120), (0,0,0,0)); di = ImageDraw.Draw(ic)
        di.arc([22, 30, 98, 106], 200, 340, fill=(255,255,255), width=14)
        for ang in (200, 340):
            ex = 60 + 38 * math.cos(math.radians(ang)); ey = 68 + 38 * math.sin(math.radians(ang))
            di.ellipse([ex-13, ey-8, ex+13, ey+14], fill=(255,255,255))
        ic = ic.rotate(-rot, resample=Image.BICUBIC, center=(60, 60))
        im.alpha_composite(ic, (int(bx-60), int(by-62)))
    im.convert("RGB").save(OUT + "/chiamata.png")

# ---------- 2. cartelli di testo
def cartello(name, righe, c1=(40, 14, 10), c2=(8, 4, 4), accent=(255,153,66), sub=None):
    im = bg_grad(c1, c2).convert("RGBA"); rays(im, (255,190,120), alpha=14)
    d = ImageDraw.Draw(im)
    n = len(righe); y = H/2 - (n-1) * 70 - (40 if sub else 0)
    for i, (t, col) in enumerate(righe):
        f = fit(t, FB, 128, W - 200)
        outlined(d, (W/2, y + i*140), t, f, col, (20, 8, 6), 14)
    if sub:
        d.text((W/2, y + n*140 + 10), sub, font=font(FM, 44), fill=(255, 225, 200), anchor="mm")
    im.convert("RGB").save(OUT + "/" + name + ".png")

def logo_card(name, sotto=None, piccolo=None):
    im = bg_grad((120, 40, 20), (14, 4, 4)).convert("RGBA"); rays(im, (255, 210, 140), alpha=22)
    d = ImageDraw.Draw(im)
    logo(d, H/2 - 120)
    if sotto:
        outlined(d, (W/2, H/2 + 190), sotto, font(FB, 56), (255,255,255), (20,8,6), 6)
    if piccolo:
        d.text((W/2, H/2 + 270), piccolo, font=font(FM, 36), fill=(255, 215, 180), anchor="mm")
    im.convert("RGB").save(OUT + "/" + name + ".png")

# ---------- 3. scritte meme (trasparenti, sopra il gioco)
def meme(name, top, bottom):
    im = Image.new("RGBA", (W, H), (0,0,0,0)); d = ImageDraw.Draw(im)
    for txt, y in [(top, 96), (bottom, H - 110)]:
        if not txt: continue
        t = txt.upper()
        f = fit(t, FB, 92, W - 160)
        # fascia scura morbida dietro il testo
        band = Image.new("RGBA", (W, H), (0,0,0,0))
        ImageDraw.Draw(band).rectangle([0, y-80, W, y+80], fill=(0,0,0,120))
        band = band.filter(ImageFilter.GaussianBlur(30)); im.alpha_composite(band)
        d = ImageDraw.Draw(im)
        outlined(d, (W/2, y), t, f, (255,255,255), (0,0,0), 9)
    im.save(OUT + "/" + name + ".png")

# ---------- 4. cartello del livello (mini trailer)
def livello(i):
    key, title, desc, acc, _ = LIV[i]
    a = c255(acc)
    im = bg_grad(c255(acc, 0.42), c255(acc, 0.07)).convert("RGBA"); rays(im, (255,255,255), alpha=10)
    d = ImageDraw.Draw(im)
    f = font(FB, 64)
    tag = "LIVELLO %d" % (i + 1) + ("  ·  BOSS" if i in (4, 9) else "")
    tw = d.textlength(tag, font=f)
    d.rounded_rectangle([W/2 - tw/2 - 40, H/2 - 260, W/2 + tw/2 + 40, H/2 - 160], 50, fill=a)
    d.text((W/2, H/2 - 210), tag, font=f, fill=(255,255,255), anchor="mm")
    ft = fit(title, FB, 170, W - 160)
    outlined(d, (W/2 + 6, H/2 + 10), title, ft, (0,0,0), (0,0,0), 20)
    outlined(d, (W/2, H/2), title, ft, (255,250,242), (25,8,6), 16)
    fd = fit(desc, FM, 48, W - 260)
    d.text((W/2, H/2 + 160), desc, font=fd, fill=(255, 235, 220), anchor="mm")
    im.convert("RGB").save(OUT + "/livello_%02d.png" % (i + 1))

chiamata()
cartello("frase_1", [("CI SONO DUE TIPI DI CHIAMATE:", (255,255,255))])
cartello("frase_2", [("QUELLE IMPORTANTI...", (255,255,255)), ("E QUELLE DELLA MAMMA.", (255,153,66))])
cartello("frase_3", [("11 LIVELLI.", (255,255,255)), ("1 MAMMA.", (255,153,66)), ("0 VIE DI FUGA.", (255,90,80))])
cartello("frase_4", [("NON LE PUOI DIRE", (255,255,255)), ("«TI RICHIAMO DOPO».", (255,153,66))])
logo_card("logo")
logo_card("logo_fine", "PRESTO SU PC", "Tastiera o controller  ·  Italiano e inglese")
for i in range(len(LIV)):
    livello(i)
    meme("meme_%02d" % (i + 1), *LIV[i][4])
    logo_card("fine_%02d" % (i + 1), "LIVELLO %d: %s" % (i + 1, LIV[i][1]), "Presto su PC  ·  11 livelli, 1 mamma")
print("ok", len(os.listdir(OUT)))
