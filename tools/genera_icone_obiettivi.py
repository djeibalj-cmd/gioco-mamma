# Genera le icone degli obiettivi (256x256): assets/obiettivi/<ID>.png (sbloccato) e <ID>_off.png (bloccato, grigio)
# Servono sia al menu obiettivi del gioco sia a Steam (Steam vuole JPG 256x256: vedi cartella steam/obiettivi).
# Emoji: Noto Color Emoji (licenza OFL, uso commerciale ok).
import os, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "obiettivi")
STEAM = os.path.join(ROOT, "steam", "obiettivi")
os.makedirs(OUT, exist_ok=True); os.makedirs(STEAM, exist_ok=True)
EMOJI = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf", 109)
# id -> (emoji, colore sfondo)
ICONE = {
 "ACH_PRONTO": ("📞", (60, 150, 90)), "ACH_RISPOSTE_50": ("👍", (60, 120, 190)), "ACH_RISPOSTE_200": ("🏅", (200, 150, 40)),
 "ACH_SBAGLIATE_25": ("🙄", (170, 70, 70)), "ACH_LV1": ("🥪", (190, 110, 50)), "ACH_LV2": ("💘", (200, 70, 120)),
 "ACH_LV3": ("🚓", (50, 80, 170)), "ACH_LV4": ("💼", (90, 90, 110)), "ACH_LV5": ("🩴", (200, 90, 40)),
 "ACH_LV6": ("🧣", (60, 140, 160)), "ACH_LV7": ("⚰️", (70, 60, 80)), "ACH_LV8": ("🔇", (70, 110, 160)),
 "ACH_LV9": ("🚗", (180, 60, 60)), "ACH_LV10": ("📜", (150, 120, 70)), "ACH_LV11": ("👻", (110, 90, 170)),
 "ACH_LV12": ("🦷", (80, 160, 170)), "ACH_LV13": ("🔥", (190, 50, 30)), "ACH_LV14": ("⛰️", (120, 130, 90)),
 "ACH_LV15": ("🌹", (210, 170, 70)), "ACH_TUTTI": ("👑", (210, 160, 40)), "ACH_PRIMO_KO": ("😵", (150, 70, 90)),
 "ACH_TESTARDO": ("🐏", (130, 100, 70)), "ACH_PERFETTO": ("✨", (90, 80, 170)), "ACH_ZEN": ("🧘", (70, 160, 130)),
 "ACH_RASOIO": ("😰", (190, 80, 50)), "ACH_FINALI5": ("🔀", (100, 80, 160)), "ACH_SEGRETO": ("🚨", (180, 40, 50)),
 "ACH_NOTTE": ("🌙", (40, 50, 110)), "ACH_MUTO": ("🔕", (90, 90, 100)), "ACH_PAD": ("🎮", (70, 70, 150)),
 "ACH_ORA": ("⏰", (160, 110, 50)), "ACH_POLLO": ("🐔", (210, 180, 40)), "ACH_INFERNO_INTATTO": ("🩴", (215, 165, 35)),
 "ACH_PURGATORIO_INTATTO": ("👣", (110, 120, 140)), "ACH_PARADISO_INTATTO": ("💭", (120, 150, 210)),
}
S = 256
def badge(emoji, col, oro_bordo):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # sfondo: gradiente radiale
    c1 = tuple(min(255, int(v * 1.35 + 30)) for v in col); c2 = tuple(int(v * 0.45) for v in col)
    bg = Image.new("RGB", (S, S))
    px = bg.load()
    for y in range(S):
        for x in range(S):
            t = min(1.0, math.hypot(x - S * 0.42, y - S * 0.36) / (S * 0.75))
            px[x, y] = tuple(int(c1[i] * (1 - t) + c2[i] * t) for i in range(3))
    m = Image.new("L", (S * 4, S * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((8, 8, S * 4 - 8, S * 4 - 8), radius=170, fill=255)
    m = m.resize((S, S), Image.LANCZOS)
    im.paste(bg, (0, 0), m)
    bordo = (255, 205, 80) if oro_bordo else (255, 255, 255)
    d.rounded_rectangle((5, 5, S - 6, S - 6), radius=42, outline=bordo + (230,), width=7)
    # emoji grande con ombra
    e = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    ImageDraw.Draw(e).text((80, 80), emoji, font=EMOJI, embedded_color=True, anchor="mm")
    e = e.resize((172, 172), Image.LANCZOS)
    sh = Image.new("RGBA", e.size, (0, 0, 0, 0)); sh.putalpha(e.getchannel("A").point(lambda a: a * 0.55))
    sh = sh.filter(ImageFilter.GaussianBlur(6))
    im.alpha_composite(sh, ((S - 172) // 2 + 4, (S - 172) // 2 + 9))
    im.alpha_composite(e, ((S - 172) // 2, (S - 172) // 2))
    return im
def spento(im):
    g = ImageOps.grayscale(im.convert("RGB")).point(lambda v: int(v * 0.55 + 20))
    out = Image.merge("RGBA", (g, g, g, im.getchannel("A")))
    return out
for k, (em, col) in ICONE.items():
    on = badge(em, col, k.endswith("_INTATTO") or k in ("ACH_TUTTI", "ACH_LV15"))
    off = spento(on)
    on.save(os.path.join(OUT, k + ".png")); off.save(os.path.join(OUT, k + "_off.png"))
    for im, suf in ((on, ""), (off, "_off")):
        b = Image.new("RGB", (S, S), (16, 18, 24)); b.paste(im, (0, 0), im)
        b.save(os.path.join(STEAM, k + suf + ".jpg"), quality=92)
# foglio di anteprima
n = len(ICONE); cols = 9; rows = math.ceil(n / cols)
sheet = Image.new("RGB", (cols * 132, rows * 132), (20, 20, 26))
for i, k in enumerate(ICONE):
    sheet.paste(Image.open(os.path.join(OUT, k + ".png")).resize((128, 128)), ((i % cols) * 132 + 2, (i // cols) * 132 + 2), Image.open(os.path.join(OUT, k + ".png")).resize((128, 128)))
sheet.save(os.path.join(os.environ.get("ANTEPRIMA_DIR", OUT), "_anteprima.png"))
print(n, "icone")
