# Icona del gioco: la mamma arrabbiata (foto profilo della chiamata) con il badge verde "chiamata in arrivo".
# Produce icon.png (512, per Godot) e icon.ico (Windows, piu' misure).
#   python3 tools/genera_icona.py
from PIL import Image, ImageDraw, ImageFilter
import math

S = 512
base = Image.open("assets/mamma/arrabbiata.png").convert("RGBA").resize((S, S), Image.LANCZOS)
# angoli arrotondati puliti
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), radius=96, fill=255)
icona = Image.new("RGBA", (S, S), (0, 0, 0, 0))
icona.paste(base, (0, 0), mask)
# bordo scuro sottile
bordo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(bordo).rounded_rectangle((3, 3, S - 4, S - 4), radius=94, outline=(40, 12, 8, 255), width=7)
icona = Image.alpha_composite(icona, bordo)
# badge verde con la cornetta in basso a destra (con ombra)
cx, cy, r = 404, 404, 86
ombra = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(ombra).ellipse((cx - r + 6, cy - r + 10, cx + r + 6, cy + r + 10), fill=(0, 0, 0, 140))
icona = Image.alpha_composite(icona, ombra.filter(ImageFilter.GaussianBlur(8)))
d = ImageDraw.Draw(icona)
d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 255, 255, 255))
d.ellipse((cx - r + 9, cy - r + 9, cx + r - 9, cy + r - 9), fill=(46, 196, 92, 255))
# cornetta classica: impugnatura curva con le due capsule (orecchio e bocca) piegate in giu', poi inclinata
cor = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dc = ImageDraw.Draw(cor)
W = (255, 255, 255, 255)
dc.arc((cx - 46, cy - 30, cx + 46, cy + 52), start=200, end=340, fill=W, width=20)
dc.rounded_rectangle((cx - 58, cy - 6, cx - 26, cy + 28), radius=9, fill=W)
dc.rounded_rectangle((cx + 26, cy - 6, cx + 58, cy + 28), radius=9, fill=W)
cor = cor.rotate(35, center=(cx, cy + 4), resample=Image.BICUBIC)
icona = Image.alpha_composite(icona, cor)
icona.save("icon.png")
icona.save("icon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("icon.png, icon.ico")
