#!/usr/bin/env python3
"""Texture della cera delle candele (livello 2): colore avorio con colature, rilievo leggero, ruvidita' variabile.
Uso: python3 tools/texture_cera.py  ->  assets/tex/cera_a.jpg, cera_n.png, cera_o.png (1024 px)"""
import numpy as np
from genera_texture import fbm, blur, save

S = 1024
rng = np.random.default_rng(31)
base = fbm(S, S, 4, 4, 5, rng)
# colature verticali: rumore stirato in verticale
drip = blur(fbm(S, S, 3, 24, 3, rng), 1.0)
drip = np.clip((drip - 0.5) * 3.0, 0, 1)
fine = fbm(S, S, 64, 64, 2, rng)
col0 = np.array([0.93, 0.89, 0.80], np.float32)
col1 = np.array([0.86, 0.80, 0.68], np.float32)
t = np.clip(base * 0.7 + drip * 0.5, 0, 1)[..., None]
albedo = col0 * (1 - t) + col1 * t
albedo *= (0.96 + 0.06 * fine)[..., None]
hm = drip * 6.0 + base * 3.0 + fine * 0.6
rough = 0.35 + 0.25 * base + 0.15 * (1 - drip)
ao = 0.85 + 0.15 * (1 - drip)
save("cera", albedo, hm, ao, rough)
print("ok cera")
