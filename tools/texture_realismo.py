#!/usr/bin/env python3
"""Texture della passata di realismo (dicembre 2026).
  dettaglio   micro-dettaglio neutro che forme.gd applica da solo ai materiali "a tinta unita"
              (colore quasi bianco che moltiplica il colore del materiale: macchie, polvere, grana;
              normal map con grana fine e piccole ammaccature; ruvidita' che varia del 25%)
  alluminio_opaco  alluminio anodizzato sabbiato dei portatili: tinta uniforme, grana finissima, niente righe
  prato       erba vera vista dall'alto (fili, trifoglio, zolle, terra che si vede)
Uso: python3 tools/texture_realismo.py [nome]
"""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_texture import fbm, noise, blur, lerp, c, save  # noqa: E402

S = 1024


def make_dettaglio():
    rng = np.random.default_rng(41)
    # macchie larghe e morbide (sporco, usura), piu' una grana fine
    big = fbm(S, S, 3, 3, 5, rng)
    mid = fbm(S, S, 12, 12, 4, rng)
    fine = noise(S, S, 256, 256, rng)
    spk = (rng.random((S, S)) > 0.9965).astype(np.float32)
    spk = blur(spk, 0.8) * 4.0
    v = 0.94 + 0.05 * (big - 0.5) * 2.0 + 0.025 * (mid - 0.5) * 2.0 + 0.02 * (fine - 0.5) - 0.06 * np.clip(spk, 0, 1)
    # leggerissima variazione di tinta (caldo/freddo), cosi' le superfici non sembrano plastica stampata
    tint = fbm(S, S, 4, 4, 3, rng) - 0.5
    alb = np.stack([v + 0.012 * tint, v, v - 0.012 * tint], -1)
    alb = np.clip(alb, 0.8, 1.0)
    # rilievo: grana + piccole ammaccature + graffi sottili
    hm = 0.9 * noise(S, S, 384, 384, rng) + 1.6 * (fbm(S, S, 40, 40, 3, rng) - 0.5)
    for _ in range(70):
        x0, y0 = rng.integers(0, S, 2)
        ang = rng.uniform(0, np.pi)
        L = rng.integers(20, 120)
        xs = (x0 + np.cos(ang) * np.arange(L)).astype(int) % S
        ys = (y0 + np.sin(ang) * np.arange(L)).astype(int) % S
        hm[ys, xs] -= 1.2
    hm = blur(hm, 0.7)
    rough = np.clip(0.86 + 0.14 * (big - 0.5) * 2.0 + 0.06 * (mid - 0.5), 0.7, 1.0)
    ao = np.clip(1.0 - 0.08 * np.clip(0.5 - big, 0, 1), 0.85, 1.0)
    save("dettaglio", alb, hm, ao, rough)


def make_alluminio_opaco():
    rng = np.random.default_rng(23)
    grana = noise(S, S, 512, 512, rng)
    macro = fbm(S, S, 4, 4, 3, rng)
    v = 0.86 + 0.02 * (grana - 0.5) + 0.015 * (macro - 0.5)
    alb = np.stack([v, v, v * 1.01], -1)
    hm = 0.6 * noise(S, S, 512, 512, rng) + 0.25 * noise(S, S, 160, 160, rng)
    hm = blur(hm, 0.5)
    rough = np.clip(0.64 + 0.05 * (macro - 0.5) + 0.04 * (grana - 0.5), 0.55, 0.75)
    save("alluminio_opaco", np.clip(alb, 0, 1), hm, None, rough)


def make_prato():
    rng = np.random.default_rng(7)
    base = fbm(S, S, 6, 6, 5, rng)
    patches = fbm(S, S, 3, 3, 4, rng)
    soil = np.clip((fbm(S, S, 10, 10, 4, rng) - 0.68) * 5.0, 0, 1) * 0.7      # chiazze di terra
    col = lerp(c(58, 92, 34), c(104, 138, 52), base)
    col = lerp(col, c(132, 140, 64), np.clip((patches - 0.55) * 3.0, 0, 1))   # erba piu' secca
    col = lerp(col, c(92, 72, 48), soil * 0.85)
    hm = np.zeros((S, S), np.float32)
    acc = np.zeros((S, S, 3), np.float32)
    w = np.zeros((S, S), np.float32)
    # fili d'erba: tratti corti, orientati un po' a caso, chiari in punta
    for _ in range(26000):
        x, y = rng.integers(0, S, 2)
        ang = rng.uniform(0, 2 * np.pi)
        L = rng.integers(5, 16)
        shade = rng.uniform(0.75, 1.3)
        g = np.array([0.32, 0.5, 0.16], np.float32) * shade
        for k in range(L):
            xx = int(x + np.cos(ang) * k) % S
            yy = int(y + np.sin(ang) * k) % S
            t = k / L
            acc[yy, xx] += g * (0.8 + 0.5 * t)
            w[yy, xx] += 1.0
            hm[yy, xx] += 1.0 + t
    m = w > 0
    blade = np.zeros_like(acc)
    blade[m] = acc[m] / w[m][:, None]
    cover = np.clip(blur(w, 0.6) * 0.9, 0, 1) * (1.0 - soil * 0.7)
    col = col * (1 - cover[..., None] * 0.75) + blade * cover[..., None] * 0.75
    # trifoglio sparso
    for _ in range(260):
        x, y = rng.integers(0, S, 2)
        for a in (0, 2.1, 4.2):
            cx, cy = int(x + 4 * np.cos(a)) % S, int(y + 4 * np.sin(a)) % S
            col[max(cy - 2, 0):cy + 3, max(cx - 2, 0):cx + 3] = c(70, 120, 40)
            hm[max(cy - 2, 0):cy + 3, max(cx - 2, 0):cx + 3] += 1.5
    col *= (0.85 + 0.3 * noise(S, S, 200, 200, rng))[..., None]
    hm = blur(hm, 0.8) * 1.4
    ao = np.clip(0.6 + 0.4 * blur(cover, 3.0) * 0 + 0.4 * np.clip(blur(hm, 2.0) / (hm.max() + 1e-6) * 3, 0, 1), 0.55, 1.0)
    rough = np.full((S, S), 0.92, np.float32)
    save("prato", np.clip(col, 0, 1), hm, ao, rough)


if __name__ == "__main__":
    which = sys.argv[1:] or ["dettaglio", "prato", "alluminio_opaco"]
    for n in which:
        globals()["make_" + n]()
        print("fatta", n)
