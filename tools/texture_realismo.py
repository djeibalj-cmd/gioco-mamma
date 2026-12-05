#!/usr/bin/env python3
"""Texture della passata di realismo (dicembre 2026).
  dettaglio   micro-dettaglio neutro che forme.gd applica da solo ai materiali "a tinta unita"
              (colore quasi bianco che moltiplica il colore del materiale: macchie, polvere, grana;
              normal map con grana fine e piccole ammaccature; ruvidita' che varia del 25%)
  alluminio_opaco  alluminio anodizzato sabbiato dei portatili: tinta uniforme, grana finissima, niente righe
  roccia_infernale  roccia vulcanica grezza bordeaux/cremisi del pozzo dell'Inferno: creste, crepe, vene di lava
              (mappa _e.png di emissione), impurita' minerali (zolfo, cenere), cavita' scure
  masso_lavico  basalto scuro con chiazze ossidate e crepe di lava (massi che cadono nell'Inferno)
  basalto_vulcanico  pavimento dell'arena di Lucifero: basalto poroso quasi nero, pieghe a corda, scorie, cenere, cristalli
  scoria_vulcanica  pavimento dell'arena di Lucifero (dalla foto dell'utente): scoria lavica bruno-nera fatta di
              grumi e granuli a piu' scale, pori neri tra i grumi, ossido rossiccio, puntini chiari; niente crepe accese
  prato       erba vera vista dall'alto (fili, trifoglio, zolle, terra che si vede)
Uso: python3 tools/texture_realismo.py [nome]
"""
import os, sys
import numpy as np
from PIL import Image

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


def _worley_f2f1(S, npts, rng, warp=None):
    """distanza dal bordo delle celle di Voronoi (F2 - F1), ripetibile senza cuciture.
    warp = (dx, dy) spostamenti per pixel: rende le crepe storte e naturali."""
    pts = rng.random((npts, 2)) * S
    allp = np.concatenate([pts + np.array([dx, dy]) * S for dx in (-1, 0, 1) for dy in (-1, 0, 1)])
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    if warp is not None:
        xx = xx + warp[0]
        yy = yy + warp[1]
    f1 = np.full((S, S), 1e9, np.float32)
    f2 = np.full((S, S), 1e9, np.float32)
    for px, py in allp:
        d = np.sqrt((xx - px) ** 2 + (yy - py) ** 2)
        f2 = np.where(d < f1, f1, np.minimum(f2, d))
        f1 = np.minimum(f1, d)
    return f2 - f1


def make_masso_lavico():
    make_roccia_infernale("masso_lavico", 4242,
                          [(30, 26, 26), (72, 62, 60), (118, 102, 96)], (110, 30, 24), 0.32)


def make_roccia_infernale(nome="roccia_infernale", seed=666,
                          pal=((34, 6, 8), (92, 16, 18), (140, 36, 30)), ossido=None, hot_soglia=0.42):
    rng = np.random.default_rng(seed)
    S2 = S
    # rilievo da parete di montagna: creste "ridged" grandi + medie + grana
    r1 = 1.0 - np.abs(fbm(S2, S2, 3, 3, 6, rng) * 2.0 - 1.0)
    r2 = 1.0 - np.abs(fbm(S2, S2, 9, 9, 5, rng) * 2.0 - 1.0)
    grain = noise(S2, S2, 300, 300, rng)
    grit = noise(S2, S2, 90, 90, rng)
    # crepe storte: Voronoi deformato da rumore, poche e irregolari
    wx = (fbm(S2, S2, 6, 6, 4, rng) - 0.5) * 90.0
    wy = (fbm(S2, S2, 6, 6, 4, rng) - 0.5) * 90.0
    cd = _worley_f2f1(S2, 26, rng, (wx, wy))
    rotte = np.clip((fbm(S2, S2, 5, 5, 3, rng) - 0.35) * 3.0, 0, 1)   # le crepe si interrompono
    crack = np.clip(1.0 - cd / (3.0 + 4.0 * grit), 0, 1) ** 1.5 * rotte
    hm = 2.2 * r1 ** 1.6 + 1.2 * r2 ** 1.3 + 0.45 * grit + 0.25 * grain - 0.7 * crack
    hm = blur(hm, 0.7)
    h01 = (hm - hm.min()) / (hm.max() - hm.min())
    # colore: bordeaux cupo nelle conche, cremisi sugli spigoli, basalto scuro a chiazze
    col = lerp(c(*pal[0]), c(*pal[1]), np.clip(h01 * 1.5 - 0.15, 0, 1))
    col = lerp(col, c(*pal[2]), np.clip((h01 - 0.66) * 3.2, 0, 1))
    if ossido is not None:
        # chiazze ossidate rosso cupo sul basalto (il ferro della roccia cotto dal calore)
        ox = np.clip((fbm(S2, S2, 6, 6, 4, rng) - 0.5) * 3.5, 0, 1)
        col = lerp(col, c(*ossido), ox * 0.7)
    basalt = np.clip((fbm(S2, S2, 4, 4, 5, rng) - 0.55) * 4.0, 0, 1)
    col = lerp(col, c(36, 24, 24), basalt * 0.7)
    # impurita': cenere nelle cavita', zolfo in venature sottili, scaglie minerali
    ash = np.clip((0.4 - h01) * 3.0, 0, 1) * np.clip(grit * 1.8 - 0.5, 0, 1)
    col = lerp(col, c(80, 68, 64), ash * 0.55)
    sv = 1.0 - np.abs(fbm(S2, S2, 7, 7, 4, rng) * 2.0 - 1.0)
    sulf = np.clip((sv - 0.965) * 20.0, 0, 1) * np.clip(h01 * 2 - 0.3, 0, 1)
    col = lerp(col, c(160, 112, 46), sulf * 0.4)
    flecks = blur((rng.random((S2, S2)) > 0.997).astype(np.float32), 0.6) * 3.0
    col = lerp(col, c(190, 160, 140), np.clip(flecks, 0, 1) * 0.45)
    col = col * (1.0 - 0.8 * crack[..., None])
    # lava solo in alcune crepe
    hot = np.clip((fbm(S2, S2, 3, 3, 3, rng) - hot_soglia) * 4.0, 0, 1)
    lava = np.clip(crack * 1.6 - 0.2, 0, 1) * hot
    glow = blur(lava, 1.6)
    col = lerp(col, c(255, 105, 18), np.clip(lava * 1.3, 0, 1) * 0.9)
    col *= (0.93 + 0.12 * grain)[..., None] * (0.86 + 0.28 * grit)[..., None]
    ao = np.clip(0.4 + 0.8 * blur(h01, 2.5), 0.3, 1.0) * (1.0 - 0.45 * crack)
    rough = np.clip(0.9 + 0.08 * (grain - 0.5) - 0.3 * lava, 0.55, 1.0)
    save(nome, np.clip(col, 0, 1), hm * 3.2, ao, rough)
    emi = np.stack([np.clip(glow * 1.7, 0, 1), np.clip(glow * 0.55, 0, 1), np.clip(glow * 0.08, 0, 1)], -1)
    Image.fromarray((emi * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex", nome + "_e.png"), optimize=True)


def make_basalto_vulcanico():
    """roccia vulcanica VERA per il pavimento dell'arena di Lucifero: basalto quasi nero e poroso
    (vescicole = bollicine di gas rimaste nella roccia), colata "a corda" (pahoehoe) con le pieghe,
    lastre spaccate dal raffreddamento, scorie rosso-brune ossidate, cenere grigia nelle conche,
    cristalli che luccicano (olivina), crepe calde rare (mappa _e.png)."""
    rng = np.random.default_rng(1313)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    big = fbm(S, S, 3, 3, 5, rng)
    mid = fbm(S, S, 8, 8, 5, rng)
    grain = noise(S, S, 380, 380, rng)
    grit = noise(S, S, 120, 120, rng)
    # pieghe "a corda": onde curve deformate da rumore (la lava si e' raggrinzita raffreddandosi)
    w1 = (fbm(S, S, 4, 4, 4, rng) - 0.5) * 3.0
    rope_t = (xx * 2 + yy * 1) * 2 * np.pi * 9.0 + w1 * 9.0
    rope = (0.5 + 0.5 * np.sin(rope_t)) ** 2.2
    rope_zone = np.clip((fbm(S, S, 3, 3, 3, rng) - 0.45) * 4.0, 0, 1)
    # lastre da raffreddamento: Voronoi storto, giunti stretti
    wx = (fbm(S, S, 5, 5, 4, rng) - 0.5) * 60.0
    wy = (fbm(S, S, 5, 5, 4, rng) - 0.5) * 60.0
    cd = _worley_f2f1(S, 18, rng, (wx, wy))
    joint = np.clip(1.0 - cd / (2.5 + 3.0 * grit), 0, 1) ** 1.4
    # vescicole: tante bollicine piccole (buchi scuri con l'orlo un po' rialzato)
    ves_h = np.zeros((S, S), np.float32)
    ves_dark = np.zeros((S, S), np.float32)
    dens = fbm(S, S, 4, 4, 3, rng)
    for _ in range(9000):
        x, y = rng.integers(0, S, 2)
        if rng.random() > dens[y, x] * 1.4:
            continue
        r = rng.choice([1, 1, 1, 2, 2, 2, 3, 4])
        y0, y1, x0, x1 = y - r - 1, y + r + 2, x - r - 1, x + r + 2
        gy, gx = np.mgrid[y0:y1, x0:x1]
        el = rng.uniform(0.6, 1.6)
        d = np.sqrt(((gy - y) * el) ** 2 + ((gx - x) / el) ** 2) / max(r, 1)
        hole = np.clip(1.0 - d, 0, 1)
        rim = np.clip(1.0 - np.abs(d - 1.1) * 3.0, 0, 1) * 0.35
        iy, ix = gy % S, gx % S
        ves_h[iy, ix] += rim - hole * 1.2
        ves_dark[iy, ix] = np.maximum(ves_dark[iy, ix], hole)
    # superficie grezza da colata raffreddata: creste a piu' scale (ridged), non una lastra liscia
    rg1 = np.clip(1.0 - np.abs(fbm(S, S, 14, 14, 5, rng) * 2.0 - 1.0), 0, 1)
    rg2 = np.clip(1.0 - np.abs(fbm(S, S, 36, 36, 4, rng) * 2.0 - 1.0), 0, 1)
    rg3 = np.clip(1.0 - np.abs(fbm(S, S, 90, 90, 3, rng) * 2.0 - 1.0), 0, 1)
    hm = (1.2 * big + 0.6 * mid + 1.5 * rg1 ** 2.0 + 0.9 * rg2 ** 2.2 + 0.4 * rg3 ** 2.0 + 0.6 * rope * rope_zone
          + 0.2 * grit - 1.1 * joint + 0.5 * ves_h)
    hm = blur(hm, 0.6)
    h01 = (hm - hm.min()) / (hm.max() - hm.min())
    # colore: basalto quasi nero, un filo bluastro sulle parti lisce, bruno dove e' scoria
    col = lerp(c(12, 11, 11), c(58, 54, 52), np.clip(h01 * 1.6 - 0.25, 0, 1) ** 1.2)
    col = col * (0.75 + 0.45 * rg2 ** 2)[..., None]
    col = lerp(col, c(62, 60, 62), np.clip((h01 - 0.7) * 3.0, 0, 1) * 0.6)
    scoria = np.clip((fbm(S, S, 7, 7, 5, rng) - 0.58) * 3.0, 0, 1) * np.clip(rg1 * 1.5 - 0.3, 0, 1)
    col = lerp(col, c(66, 36, 26), scoria * 0.5)
    ox = np.clip((fbm(S, S, 9, 9, 3, rng) - 0.6) * 4.0, 0, 1) * scoria
    col = lerp(col, c(100, 50, 30), ox * 0.35)
    # cenere grigia depositata nelle conche e nei giunti
    ash = np.clip((0.42 - h01) * 2.6, 0, 1) * np.clip(grit * 1.6 - 0.3, 0, 1)
    col = lerp(col, c(92, 88, 84), ash * 0.5)
    col = lerp(col, c(70, 66, 62), joint[..., None][..., 0] * 0.25)
    # buchi delle vescicole: neri
    col = col * (1.0 - 0.75 * np.clip(ves_dark, 0, 1))[..., None]
    # cristalli che luccicano (olivina verdina e plagioclasio chiaro)
    gl = blur((rng.random((S, S)) > 0.9992).astype(np.float32), 0.45) * 2.0
    gl2 = blur((rng.random((S, S)) > 0.9996).astype(np.float32), 0.5) * 2.0
    col = lerp(col, c(70, 82, 50), np.clip(gl, 0, 1) * 0.35)
    col = lerp(col, c(120, 118, 112), np.clip(gl2, 0, 1) * 0.3)
    col *= (0.9 + 0.18 * grain)[..., None] * (0.9 + 0.2 * grit)[..., None]
    # crepe calde: solo in pochi giunti, sottili
    hot = np.clip((fbm(S, S, 3, 3, 3, rng) - 0.6) * 5.0, 0, 1)
    lava = np.clip(joint * 1.7 - 0.5, 0, 1) * hot
    col = lerp(col, c(90, 20, 6), np.clip(lava, 0, 1) * 0.7)
    ao = np.clip(0.35 + 0.85 * blur(h01, 2.0), 0.25, 1.0) * (1.0 - 0.5 * joint) * (1.0 - 0.6 * np.clip(ves_dark, 0, 1))
    rough = np.clip(0.93 + 0.06 * (grain - 0.5) - 0.45 * np.clip(gl + gl2, 0, 1) - 0.15 * (1 - rope_zone) * 0.3, 0.4, 1.0)
    save("basalto_vulcanico", np.clip(col, 0, 1), hm * 4.5, ao, rough)
    glow = blur(lava, 1.2)
    emi = np.stack([np.clip(glow * 1.8, 0, 1), np.clip(glow * 0.5, 0, 1), np.clip(glow * 0.06, 0, 1)], -1)
    Image.fromarray((emi * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex", "basalto_vulcanico_e.png"), optimize=True)


def make_pelle_demone():
    """pelle di Lucifero: rosso cupo coriaceo, pori, rughe, vene scure, squame dure sulle spalle;
    _e.png = crepe che si accendono di fuoco nella seconda fase (si moltiplica per l'emissione)."""
    rng = np.random.default_rng(1666)
    S2 = S
    pores = noise(S2, S2, 380, 380, rng)
    pores = np.clip((pores - 0.62) * 4.0, 0, 1)
    wr = 1.0 - np.abs(fbm(S2, S2, 10, 10, 4, rng) * 2.0 - 1.0)
    wrinkle = np.clip((wr - 0.86) * 7.0, 0, 1)
    wx = (fbm(S2, S2, 5, 5, 3, rng) - 0.5) * 60.0
    wy = (fbm(S2, S2, 5, 5, 3, rng) - 0.5) * 60.0
    cells = _worley_f2f1(S2, 90, rng, (wx, wy))
    scale_lines = np.clip(1.0 - cells / 4.0, 0, 1) ** 2
    vein_n = 1.0 - np.abs(fbm(S2, S2, 4, 4, 4, rng) * 2.0 - 1.0)
    veins = np.clip((vein_n - 0.9) * 10.0, 0, 1)
    mott = fbm(S2, S2, 6, 6, 4, rng)
    hm = 0.6 * mott - 0.35 * pores - 0.5 * wrinkle - 0.6 * scale_lines + 0.25 * veins + 0.1 * noise(S2, S2, 120, 120, rng)
    col = lerp(c(96, 14, 12), c(150, 34, 24), np.clip(mott * 1.4 - 0.2, 0, 1))
    col = lerp(col, c(62, 8, 10), np.clip(veins * 0.8 + wrinkle * 0.5, 0, 1))
    col = lerp(col, c(40, 6, 8), scale_lines * 0.55)
    col = lerp(col, c(70, 12, 14), pores * 0.35)
    soot = np.clip((fbm(S2, S2, 3, 3, 4, rng) - 0.6) * 3.0, 0, 1)
    col = lerp(col, c(48, 20, 18), soot * 0.5)
    ao = np.clip(1.0 - 0.5 * scale_lines - 0.35 * wrinkle - 0.25 * pores, 0.3, 1.0)
    rough = np.clip(0.55 + 0.15 * mott + 0.2 * scale_lines - 0.1 * veins, 0.35, 0.9)
    save("pelle_demone", col, hm * 2.0, ao, rough)
    emi = np.clip(scale_lines * 1.4 + veins * 0.6, 0, 1)
    e = np.stack([emi, emi * 0.42, emi * 0.06], -1)
    Image.fromarray((e * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex", "pelle_demone_e.png"), optimize=True)


def make_corno():
    """corno di montone: anelli di crescita, striature lungo il corno, avorio sporco -> nero (v = lungo il corno)."""
    rng = np.random.default_rng(77)
    S2 = S
    yy = np.mgrid[0:S2, 0:S2][0].astype(np.float32) / S2
    streak = fbm(S2, S2, 24, 2, 4, rng)
    rings = 0.5 + 0.5 * np.sin(yy * np.pi * 2 * 22 + (fbm(S2, S2, 3, 6, 3, rng) - 0.5) * 6.0)
    rings = rings ** 3
    hm = 0.6 * streak - 0.8 * rings + 0.15 * noise(S2, S2, 200, 200, rng)
    col = lerp(c(150, 128, 98), c(58, 46, 38), np.clip(streak * 1.2 - 0.1, 0, 1))
    col = col * (1.0 - 0.45 * rings[..., None])
    ao = np.clip(1.0 - 0.5 * rings, 0.4, 1.0)
    rough = np.clip(0.45 + 0.3 * rings + 0.1 * streak, 0.3, 0.9)
    save("corno", col, hm * 2.0, ao, rough)


def make_pelo_capra():
    """pelo nero-bruno da caprone, ciocche lunghe verso il basso (v = giu')."""
    rng = np.random.default_rng(99)
    S2 = S
    strands = fbm(S2, S2, 8, 90, 4, rng)
    clumps = fbm(S2, S2, 4, 14, 3, rng)
    hm = 0.7 * strands + 0.5 * clumps
    col = lerp(c(18, 12, 10), c(70, 44, 32), np.clip(strands * 1.3 - 0.25 + 0.3 * (clumps - 0.5), 0, 1))
    ao = np.clip(0.5 + 0.6 * strands, 0.3, 1.0)
    rough = np.clip(0.75 + 0.15 * strands, 0.6, 1.0)
    save("pelo_capra", col, hm * 2.5, ao, rough)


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

def _cells_f12(S, npts, rng):
    """Voronoi ripetibile: F1, F2 (distanze dai due centri piu' vicini) e indice della cella."""
    from scipy.spatial import cKDTree
    pts = rng.random((npts, 2)) * S
    allp = np.concatenate([pts + np.array([dx, dy]) * S for dx in (-1, 0, 1) for dy in (-1, 0, 1)])
    ids = np.tile(np.arange(npts), 9)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    wx = (fbm(S, S, 6, 6, 3, rng) - 0.5) * S / np.sqrt(npts) * 0.7
    wy = (fbm(S, S, 6, 6, 3, rng) - 0.5) * S / np.sqrt(npts) * 0.7
    d, k = cKDTree(allp).query(np.stack([(xx + wx).ravel() % S, (yy + wy).ravel() % S], -1), k=2)
    return d[:, 0].reshape(S, S).astype(np.float32), d[:, 1].reshape(S, S).astype(np.float32), ids[k[:, 0]].reshape(S, S)


def make_scoria_vulcanica():
    """scoria lavica vera (foto dell'utente): superficie tutta a grumi e granuli (cavolfiore) a tre scale,
    pori e fessure quasi neri tra i grumi, bruno scuro con chiazze rossicce di ossido e zone nero carbone,
    rari puntini chiari (cristalli); opaca. Niente crepe accese: la luce la fa la lava."""
    rng = np.random.default_rng(2024)
    hm = np.zeros((S, S), np.float32)
    gran = np.ones((S, S), np.float32)
    edges = np.zeros((S, S), np.float32)
    for npts, amp in ((60, 0.6), (420, 0.6), (2600, 0.5)):
        f1, f2, ids = _cells_f12(S, npts, rng)
        cell = S / np.sqrt(npts)
        e = np.clip((f2 - f1) / (cell * 0.55), 0, 1)
        hgt = rng.uniform(0.5, 1.0, npts)[ids]
        hm += e ** 0.6 * hgt * amp
        gran *= (1.0 + (rng.uniform(-0.12, 0.12, npts)[ids]) * e ** 0.6)
        edges = np.maximum(edges, (1.0 - np.clip(e * 4.0, 0, 1)) * amp)
    fine = noise(S, S, 300, 300, rng)
    hm += 0.1 * fine + 0.5 * fbm(S, S, 4, 4, 4, rng)
    hm = blur(hm, 0.6)
    h01 = (hm - hm.min()) / (hm.max() - hm.min())
    # pori irregolari, piu' fitti nelle conche
    pores = np.zeros((S, S), np.float32)
    for _ in range(3500):
        x, y = rng.integers(0, S, 2)
        if h01[y, x] > 0.5 and rng.random() > 0.25:
            continue
        r = rng.choice([1, 1, 2, 2, 3])
        el = rng.uniform(0.5, 1.8)
        gy, gx = np.mgrid[y - r - 2:y + r + 3, x - r - 2:x + r + 3]
        dd = np.sqrt(((gy - y) * el) ** 2 + ((gx - x) / el) ** 2) / r
        pores[gy % S, gx % S] = np.maximum(pores[gy % S, gx % S], np.clip(1.0 - dd, 0, 1))
    hm = hm - 0.5 * pores
    crev = np.clip((0.33 - h01) * 3.0, 0, 1)
    # tinta: bruno scuro, zone rossicce (ossido) e zone nero carbone, a chiazze morbide
    z1 = fbm(S, S, 4, 4, 5, rng)
    z2 = fbm(S, S, 7, 7, 4, rng)
    col = lerp(c(44, 35, 31), c(72, 45, 34), np.clip((z1 - 0.5) * 3.0 + 0.5, 0, 1) * 0.8)
    col = lerp(col, c(26, 24, 24), np.clip((z2 - 0.55) * 3.5, 0, 1))
    col = col * gran[..., None]
    col = col * (0.4 + 1.0 * h01 ** 1.4)[..., None]
    col = col * (1.0 - 0.75 * crev)[..., None] * (1.0 - 0.15 * np.clip(edges, 0, 1))[..., None]
    col = col * (1.0 - 0.85 * pores)[..., None]
    sp = blur((rng.random((S, S)) > 0.9988).astype(np.float32), 0.45) * 2.5
    col = lerp(col, c(150, 142, 128), np.clip(sp, 0, 1) * 0.5 * (h01 > 0.45))
    col *= (0.92 + 0.14 * fine)[..., None]
    ao = np.clip(0.3 + 0.9 * blur(h01, 1.5), 0.2, 1.0) * (1.0 - 0.6 * pores) * (1.0 - 0.4 * crev)
    rough = np.clip(0.94 - 0.25 * np.clip(sp, 0, 1) + 0.04 * (fine - 0.5), 0.5, 1.0)
    save("scoria_vulcanica", np.clip(col, 0, 1), hm * 6.0, ao, rough)
    hh = blur(hm, 0.8)
    hh = (hh - hh.min()) / (hh.max() - hh.min())
    Image.fromarray((hh * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex", "scoria_vulcanica_h.png"), optimize=True)


if __name__ == "__main__":
    which = sys.argv[1:] or ["dettaglio", "prato", "alluminio_opaco", "roccia_infernale", "masso_lavico", "pelle_demone", "corno", "pelo_capra"]
    for n in which:
        globals()["make_" + n]()
        print("fatta", n)
