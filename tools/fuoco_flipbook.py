# Fiamme realistiche animate (flipbook 8x8, ciclo senza stacchi) + sbuffo di fumo + scintilla.
#   assets/tex/fuoco_fb.png   1024x2048: 64 fotogrammi 128x256 di una lingua di fuoco (sfondo nero, per fusione additiva)
#   assets/tex/fumo_fb.png    1024x1024: 16 fotogrammi 256x256 di fumo che si allarga (alpha)
#   assets/tex/scintilla.png  64x64
import numpy as np
from PIL import Image
rng = np.random.default_rng(7)
OUT = 'assets/tex/'

def field(h, w, k0, k1, seed):
    # rumore periodico (si ripete in x e y) con spettro tra le frequenze k0..k1
    r = np.random.default_rng(seed).standard_normal((h, w))
    F = np.fft.fft2(r)
    ky = np.fft.fftfreq(h)[:, None] * h
    kx = np.fft.fftfreq(w)[None, :] * w
    k = np.sqrt(kx ** 2 + (ky * w / h) ** 2) + 1e-6
    filt = np.exp(-((np.log(k) - np.log((k0 * k1) ** 0.5)) ** 2) / (2 * (np.log(k1 / k0) / 2.5) ** 2)) / k ** 0.3
    f = np.real(np.fft.ifft2(F * filt))
    return f / f.std()

def sample(f, x, y):
    # campionamento bilineare con ripetizione (x, y in pixel del campo)
    h, w = f.shape
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int)
    fx = x - x0; fy = y - y0
    x0 %= w; y0 %= h; x1 = (x0 + 1) % w; y1 = (y0 + 1) % h
    return (f[y0, x0] * (1 - fx) * (1 - fy) + f[y0, x1] * fx * (1 - fy) + f[y1, x0] * (1 - fx) * fy + f[y1, x1] * fx * fy)

def blackbody(t):
    # t 0..1 -> colore del fuoco: rosso scuro, arancio, giallo, bianco caldo
    stops = np.array([0.0, 0.18, 0.38, 0.6, 0.82, 1.0])
    cols = np.array([[0, 0, 0], [0.45, 0.04, 0.0], [0.95, 0.22, 0.02], [1.0, 0.52, 0.08], [1.0, 0.82, 0.38], [1.0, 0.97, 0.85]])
    out = np.zeros(t.shape + (3,))
    for c in range(3):
        out[..., c] = np.interp(t, stops, cols[:, c])
    return out

def fuoco():
    FW, FH, N = 128, 256, 64
    PH = 512                       # periodo verticale dei campi (pixel)
    A = field(PH, 256, 3, 10, 1)   # grandi lingue
    B = field(PH, 256, 8, 30, 2)   # turbolenza
    C = field(PH, 256, 20, 70, 3)  # dettaglio fine
    sheet = np.zeros((FH * 8, FW * 8, 3))
    yy, xx = np.mgrid[0:FH, 0:FW]
    x = (xx + 0.5) / FW * 2 - 1           # -1..1
    y = 1 - (yy + 0.5) / FH               # 0 in basso, 1 in alto
    for fi in range(N):
        ph = fi / N
        # i campi salgono: in N fotogrammi fanno un numero intero di periodi -> ciclo perfetto
        sa = ph * PH * 1.0; sb = ph * PH * 2.0; sc = ph * PH * 3.0
        px = (x + 1) * 64; py = (1 - y) * 260
        wx = sample(A, px + 40, py + sa) * 0.2 + sample(B, px, py + sb) * 0.06
        xw = x + wx * (0.15 + 0.9 * y)                 # le lingue ondeggiano di piu' in alto
        width = 0.56 * (1 - y) ** 0.7 * (0.72 + 0.28 * np.clip(y / 0.14, 0, 1)) + 0.015
        shape = np.clip(1 - (np.abs(xw) / width) ** 1.6, -1, 1)
        n = sample(A, px, py + sa) * 0.6 + sample(B, px + 17, py + sb) * 0.32 + sample(C, px + 5, py + sc) * 0.08
        I = shape - y * (0.9 - 0.5 * n) - (0.18 - 0.2 * n) * (0.3 + y)
        I = np.clip(I * 1.5, 0, 1)
        I *= np.clip(y / 0.05, 0, 1) ** 0.7 * np.clip((1 - y) / 0.1, 0, 1)
        col = blackbody(I ** 1.1 * 0.93) * np.clip(I * 2.5, 0, 1)[..., None]
        r, c = divmod(fi, 8)
        sheet[r * FH:(r + 1) * FH, c * FW:(c + 1) * FW] = col
    Image.fromarray((np.clip(sheet, 0, 1) ** (1 / 1.0) * 255).astype(np.uint8)).save(OUT + 'fuoco_fb.png')

def fumo():
    S, N = 256, 16
    A = field(256, 256, 2, 8, 11); B = field(256, 256, 6, 24, 12)
    yy, xx = np.mgrid[0:S, 0:S]
    u = (xx + 0.5) / S * 2 - 1; v = (yy + 0.5) / S * 2 - 1
    r = np.sqrt(u * u + v * v)
    sheet = np.zeros((S * 4, S * 4, 4))
    for fi in range(N):
        t = fi / (N - 1)
        rad = 0.45 + 0.45 * t
        n = sample(A, (u * 0.6 + 1) * 128 + t * 40, (v * 0.6 + 1) * 128 - t * 60) * 0.6 + sample(B, (u + 1) * 128, (v + 1) * 128 - t * 90) * 0.4
        d = 1 - r / rad + n * 0.28
        a = np.clip(d * 2.2, 0, 1) ** 1.3 * (1 - t) ** 0.8 * 0.85
        g = 0.16 + 0.12 * np.clip(n * 0.5 + 0.5, 0, 1) - 0.06 * (1 - t)
        rr, cc = divmod(fi, 4)
        tile = sheet[rr * S:(rr + 1) * S, cc * S:(cc + 1) * S]
        tile[..., 0] = g * 1.05; tile[..., 1] = g * 0.95; tile[..., 2] = g * 0.9; tile[..., 3] = a
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), 'RGBA').save(OUT + 'fumo_fb.png')

def scintilla():
    S = 64
    yy, xx = np.mgrid[0:S, 0:S]
    r = np.sqrt(((xx + 0.5) / S * 2 - 1) ** 2 + ((yy + 0.5) / S * 2 - 1) ** 2)
    i = np.exp(-(r / 0.18) ** 2) + 0.35 * np.exp(-(r / 0.5) ** 2)
    col = blackbody(np.clip(i, 0, 1)) * np.clip(i, 0, 1)[..., None]
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(OUT + 'scintilla.png')

def nebbia():
    # sbuffo di nebbiolina chiara e morbida (per il fascio divino)
    S = 256
    A = field(256, 256, 2, 7, 21); B = field(256, 256, 6, 20, 22)
    yy, xx = np.mgrid[0:S, 0:S]
    u = (xx + 0.5) / S * 2 - 1; v = (yy + 0.5) / S * 2 - 1
    r = np.sqrt(u * u + v * v)
    n = A * 0.65 + B * 0.35
    a = np.clip(1 - r, 0, 1) ** 1.6 * np.clip(0.55 + 0.35 * n, 0, 1)
    a = a / a.max() * 0.9
    img = np.zeros((S, S, 4)); img[..., 0] = 1.0; img[..., 1] = 0.98; img[..., 2] = 0.94; img[..., 3] = a
    Image.fromarray((img * 255).astype(np.uint8), 'RGBA').save(OUT + 'nebbia.png')

fuoco(); fumo(); scintilla(); nebbia()
print('ok')
