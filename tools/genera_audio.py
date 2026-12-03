#!/usr/bin/env python3
"""Compone e sintetizza tutto l'audio del gioco (nessun campione esterno, nessun diritto da pagare).
Musica e ambiente -> .ogg (loop senza stacchi), effetti e voci -> .wav
Uso: python3 tools/genera_audio.py   (serve ffmpeg per gli .ogg)
"""
import os, subprocess, tempfile
import numpy as np
from scipy.signal import lfilter, butter, fftconvolve
from scipy.io import wavfile

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "assets", "audio"))
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2026)


# ---------------------------------------------------------------- base

def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def env_ar(n, a=0.005, r=0.05):
    e = np.ones(n)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    na, nr = min(na, n), min(nr, n)
    e[:na] = np.linspace(0, 1, na)
    e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, x)


def lp(x, f, order=2):
    b, a = butter(order, f / (SR / 2), btype="low")
    return lfilter(b, a, x)


def hp(x, f, order=2):
    b, a = butter(order, f / (SR / 2), btype="high")
    return lfilter(b, a, x)


def add(buf, sig, start):
    i = int(start * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[:j - i]


def reverb(x, secs=1.2, wet=0.18, damp=5000):
    n = int(secs * SR)
    ir = rng.standard_normal(n) * np.exp(-np.linspace(0, 7, n))
    ir = lp(ir, damp)
    ir /= np.sqrt(np.sum(ir ** 2))
    if x.ndim == 1:
        return x + wet * fftconvolve(x, ir)[:len(x)]
    return np.stack([x[:, c] + wet * fftconvolve(x[:, c], np.roll(ir, c * 37))[:len(x)] for c in range(2)], 1)


def pan(sig, p):
    # p: -1 sinistra .. +1 destra
    l = np.cos((p + 1) * np.pi / 4)
    r = np.sin((p + 1) * np.pi / 4)
    return np.stack([sig * l, sig * r], 1)


def master(x, peak=0.89):
    x = x - np.mean(x, axis=0)
    x = x / (np.max(np.abs(x)) + 1e-9) * 1.15
    x = np.tanh(x)  # limitatore morbido
    return x / np.max(np.abs(x)) * peak


def save_wav(name, x, peak=0.89):
    x = master(x, peak)
    wavfile.write(f"{OUT}/{name}.wav", SR, (x * 32767).astype(np.int16))


def save_ogg(name, x, q=6):
    x = master(x)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        tmp = f.name
    wavfile.write(tmp, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], check=True)
    os.remove(tmp)


# ---------------------------------------------------------------- strumenti

def pluck(f, dur, bright=0.55, decay=0.996, amp=1.0):
    n = int(dur * SR)
    N = max(2, int(round(SR / f - 0.5)))
    x = np.zeros(n + N)
    burst = rng.uniform(-1, 1, N)
    burst = lfilter([bright], [1, -(1 - bright)], burst)
    x[:N] = burst
    a = np.zeros(N + 2)
    a[0] = 1
    a[N] = -0.5 * decay
    a[N + 1] = -0.5 * decay
    y = lfilter([1], a, x)[:n]
    return y * env_ar(n, 0.001, 0.02) * amp


def additive(freq, dur, harm=12, tilt=1.2, odd_only=False, vib=0.0, vib_rate=5.5):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = freq * (1 + vib * np.sin(2 * np.pi * vib_rate * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.zeros(n)
    for k in range(1, harm + 1):
        if odd_only and k % 2 == 0:
            continue
        if k * freq > SR * 0.45:
            break
        y += np.sin(k * ph) / k ** tilt
    return y


def accordion(notes, dur, amp=0.25):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m in notes:
        for det in (-0.004, 0.0, 0.0045):
            y += additive(hz(m) * (1 + det), dur, harm=14, tilt=1.1)
    trem = 1 + 0.12 * np.sin(2 * np.pi * 5.8 * t)
    return y * trem * env_ar(n, 0.04, 0.08) * amp / len(notes)


def tamb(amp=0.3, dur=0.08):
    n = int(dur * SR)
    s = rng.uniform(-1, 1, n)
    s = bp(s, 6000, 12000) * np.exp(-np.linspace(0, 9, n))
    return s * amp


def kick(amp=0.8):
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    f = 50 + 110 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14) * amp


def tick(amp=0.25, f=1500):
    n = int(0.05 * SR)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 120) + rng.uniform(-1, 1, n) * np.exp(-t * 400) * 0.3) * amp


def strings_trem(notes, dur, amp=0.12):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m in notes:
        for det in (-0.003, 0.003):
            y += additive(hz(m) * (1 + det), dur, harm=16, tilt=1.0, vib=0.004)
    y = lp(y, 3500) * (0.65 + 0.35 * np.abs(np.sin(2 * np.pi * 6.5 * t)))
    return y * env_ar(n, 0.08, 0.1) * amp / len(notes)


# ---------------------------------------------------------------- musica: home (tarantella)

AM, DM, E7, C, G7, F = [57, 60, 64], [62, 65, 69], [56, 59, 62, 64], [60, 64, 67], [55, 59, 62, 65], [53, 57, 60]
ROOT = {id(AM): 45, id(DM): 50, id(E7): 40, id(C): 48, id(G7): 43, id(F): 41}


def tarantella():
    e = 0.2  # croma (6/8, tempo vivace)
    mel = [
        [76, 81, 80, 81, 83, 84], [83, 81, 80, 81, 76, 72], [74, 76, 77, 76, 74, 71], [72, 71, 69, 0, 69, 0],
        [76, 81, 80, 81, 83, 84], [86, 84, 83, 81, 77, 74], [76, 80, 83, 80, 76, 74], [72, 71, 69, 69, 0, 0],
        [79, 79, 76, 72, 76, 79], [79, 77, 74, 71, 74, 77], [76, 72, 69, 72, 76, 81], [80, 76, 71, 76, 80, 83],
        [77, 81, 84, 81, 77, 72], [76, 79, 84, 79, 76, 72], [76, 77, 80, 83, 80, 77], [81, 0, 76, 0, 69, 0],
    ]
    chords = [AM, AM, E7, AM, AM, DM, E7, AM, C, G7, AM, E7, F, C, E7, AM]
    bars = len(mel)
    total = bars * 6 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        t0 = rep * total
        for b in range(bars):
            ch = chords[b]
            root = ROOT[id(ch)]
            for i in range(6):
                tt = t0 + (b * 6 + i) * e
                m = mel[b][i]
                if m:
                    # mandolino: tremolo di due plettrate per croma, due corde leggermente stonate
                    for k, a in ((0, 0.55), (0.5, 0.38)):
                        add(buf, pan(pluck(hz(m) * 1.0015, e * 0.9, 0.6, 0.994, a), 0.25), tt + k * e)
                        add(buf, pan(pluck(hz(m) * 0.9985, e * 0.9, 0.6, 0.994, a * 0.7), 0.35), tt + k * e + 0.004)
                    if b >= 8:
                        add(buf, pan(accordion([m - 12], e * 0.95, 0.22), -0.2), tt)
                # basso sui tempi forti, "chitarra" sugli altri
                if i in (0, 3):
                    bn = root if i == 0 else root + 7
                    add(buf, pan(pluck(hz(bn), e * 2.6, 0.35, 0.993, 0.9), 0.0), tt)
                    add(buf, pan(tamb(0.15), 0.5), tt)
                else:
                    for j, cm in enumerate(ch[:3]):
                        add(buf, pan(pluck(hz(cm), e * 0.8, 0.45, 0.99, 0.28), -0.4 + j * 0.15), tt + j * 0.008)
                    add(buf, pan(tamb(0.07), 0.5), tt)
            add(buf, pan(accordion([n + 12 for n in ch[:3]], 6 * e, 0.16), -0.35), t0 + b * 6 * e)
    buf = reverb(buf, 1.4, 0.12)
    s = int(total * SR)
    return buf[s:2 * s]


# ---------------------------------------------------------------- musica: livello (ansia comica)

DMI, A7, GMI, BB = [62, 65, 69], [57, 61, 64, 67], [55, 58, 62], [58, 62, 65]
ROOT2 = {id(DMI): 38, id(A7): 45, id(GMI): 43, id(BB): 46}


def ansia():
    e = 0.17
    mel = [
        [74, 0, 77, 76], [74, 73, 74, 0], [76, 0, 79, 77], [76, 75, 76, 0],
        [77, 76, 77, 81], [79, 77, 76, 74], [70, 74, 79, 74], [73, 76, 79, 81],
        [86, 0, 89, 88], [86, 85, 86, 0], [88, 0, 91, 89], [88, 87, 88, 0],
        [74, 77, 82, 77], [70, 74, 79, 82], [81, 79, 77, 73], [74, 0, 62, 0],
    ]
    chords = [DMI, DMI, A7, A7, DMI, DMI, GMI, A7, DMI, DMI, A7, A7, BB, GMI, A7, DMI]
    # seconda parte: arpeggi sugli accordi + salita cromatica finale (piu' ansia)
    chords2 = [GMI, GMI, DMI, DMI, A7, A7, DMI, DMI, BB, BB, GMI, GMI, A7, A7, A7, DMI]
    pats = [[0, 1, 2, 1], [2, 1, 0, -1], [0, 2, 1, 2], [1, 0, 2, 0]]
    for k, ch in enumerate(chords2):
        tones = [n + 12 for n in ch[:3]]
        mel.append([tones[i] if i >= 0 else 0 for i in pats[k % 4]])
    mel[-4:] = [[81, 82, 83, 84], [85, 86, 87, 88], [89, 88, 85, 81], [74, 0, 50, 0]]
    chords = chords + chords2
    bars = len(mel)
    total = bars * 4 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        t0 = rep * total
        for b in range(bars):
            ch = chords[b]
            root = ROOT2[id(ch)]
            nxt = ROOT2[id(chords[(b + 1) % bars])]
            bass = [root, root + 7, root + 12, nxt - 1]
            for i in range(4):
                tt = t0 + (b * 4 + i) * e
                add(buf, pan(pluck(hz(bass[i]), e * 0.7, 0.3, 0.985, 0.85), -0.1), tt)          # pizzicato
                add(buf, pan(tick(0.22 if i % 2 == 0 else 0.13, 1700 if i % 2 == 0 else 2300), 0.6), tt)  # orologio
                if i % 2 == 0:
                    add(buf, pan(kick(0.5), 0.0), tt)
                m = mel[b][i]
                if m:
                    # "clarinetto" comico staccato + pizzicato raddoppiato
                    n = int(e * 0.55 * SR)
                    cl = additive(hz(m), e * 0.55, harm=11, tilt=0.9, odd_only=True, vib=0.006) * env_ar(n, 0.01, 0.04) * 0.32
                    add(buf, pan(lp(cl, 4000), 0.2), tt)
                    add(buf, pan(pluck(hz(m), e * 0.5, 0.7, 0.98, 0.25), 0.35), tt)
            # archi in tremolo che crescono nella seconda meta'
            amp = 0.06 if b < 8 else (0.11 if b < 24 else 0.15)
            add(buf, pan(strings_trem([n - 12 for n in ch[:3]], 4 * e, amp), -0.45), t0 + b * 4 * e)
    buf = reverb(buf, 1.0, 0.15)
    s = int(total * SR)
    return buf[s:2 * s]


# ---------------------------------------------------------------- voce cartoon della mamma ("gne gne gne")

def res(x, F, bw):
    return 1.0 / (1.0 + ((x - F) / bw) ** 2)


def syllable(f0, dur, kind, contour, fmul=1.0, kmax=4200, breath=0.0):
    """Una sillaba cartoon. fmul alza le formanti (voce femminile), kmax = frequenza massima
    delle armoniche, breath = quanto 'soffio' aggiungere (voce femminile piu' ariosa)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    u = t / dur
    f = f0 * contour(u) * (1 + 0.025 * np.sin(2 * np.pi * 7 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "gne":
        F1 = 260 + 300 * np.clip(u * 3, 0, 1)
        F2 = 2150 - 250 * np.clip(u * 2, 0, 1)
    else:  # "wah"
        F1 = 320 + 450 * np.clip(u * 2.5, 0, 1)
        F2 = 850 + 350 * np.clip(u * 2.5, 0, 1)
    F1 = F1 * fmul
    F2 = F2 * fmul
    y = np.zeros(n)
    K = int(kmax / f0)
    for k in range(1, K + 1):
        x = f * k
        a = res(x, F1, 90 * fmul) + 0.65 * res(x, F2, 150 * fmul) + 0.25 * res(x, 3000 * fmul, 350 * fmul)
        y += a * np.sin(k * ph) / np.sqrt(k)
    if breath > 0.0:
        # soffio: rumore nella zona delle formanti alte, che segue l'intensita' della voce
        nz = bp(rng.uniform(-1, 1, n), 1800 * fmul, 4800, 2)
        ry = np.sqrt(np.mean(y ** 2)) + 1e-9
        rn = np.sqrt(np.mean(nz ** 2)) + 1e-9
        y = y + nz * (ry / rn) * breath
    nasal = np.where(u < 0.25, 0.45, 1.0) if kind == "gne" else 1.0
    return y * nasal * env_ar(n, 0.008, 0.03)


# Voce femminile e acuta: nota di base ~1.6 volte piu' alta della versione precedente,
# formanti alzate del 18% (come in una voce di donna) e un filo di soffio.
MAMMA_FORMANTI = 1.18
MAMMA_SOFFIO = 0.09
# Volume di ogni umore (RMS in dB), circa 3.5 dB sotto la voce precedente:
# una voce piu' acuta sembra piu' forte, quindi va abbassata un po' di piu'.
MAMMA_RMS_DB = {"parla": -17.5, "arrabbiata": -13.5, "felice": -16.3, "scioccata": -14.0, "preoccupata": -15.7}


def mamma(style, seed):
    r = np.random.default_rng(seed)
    cfg = {
        "parla": (530, (11, 16), (0.08, 0.14), (0.01, 0.04)),
        "arrabbiata": (690, (15, 22), (0.06, 0.11), (0.003, 0.015)),
        "felice": (600, (8, 12), (0.09, 0.15), (0.01, 0.03)),
        "scioccata": (580, (3, 4), (0.08, 0.1), (0.02, 0.04)),
        "preoccupata": (490, (8, 11), (0.11, 0.18), (0.02, 0.05)),
    }[style]
    def syl(f0, d, kind, c):
        return syllable(f0, d, kind, c, MAMMA_FORMANTI, 6500, MAMMA_SOFFIO)
    base, (s0, s1), (d0, d1), (g0, g1) = cfg
    ns = int(r.integers(s0, s1 + 1))
    parts = []
    melody = [1.0, 1.12, 1.26, 1.12, 1.0, 1.33]
    for i in range(ns):
        d = r.uniform(d0, d1)
        f0 = base * r.uniform(0.88, 1.15)
        kind = "gne" if r.random() < 0.7 else "wah"
        if style == "arrabbiata":
            c = (lambda u, a=r.uniform(0.1, 0.35): 1 + a * np.sin(np.pi * u))
        elif style == "felice":
            f0 = base * melody[i % len(melody)]
            c = (lambda u: 1 + 0.08 * u)
        elif style == "preoccupata":
            c = (lambda u: 1.08 - 0.22 * u)
        else:
            c = (lambda u, a=r.uniform(-0.12, 0.15): 1 + a * u)
        parts.append(syl(f0, d, kind, c))
        parts.append(np.zeros(int(r.uniform(g0, g1) * SR)))
        if style == "parla" and r.random() < 0.12:
            parts.append(np.zeros(int(0.12 * SR)))
    if style == "scioccata":
        parts.append(syl(base * 1.1, 0.6, "gne", lambda u: 1 + 0.6 * u ** 1.5))
    if style == "felice":
        parts.append(syl(base * 1.35, 0.35, "wah", lambda u: 1 - 0.15 * u))
    y = np.concatenate(parts)
    if style == "arrabbiata":
        y = np.tanh(y / np.max(np.abs(y)) * 2.2)
    y = bp(y, 380, 4400, 2)   # suono "da telefono" (banda un po' piu' larga: con la voce acuta servono piu' armoniche)
    return reverb(y, 0.25, 0.08)


def trombone_triste():
    notes = [(62, 0.42), (61, 0.42), (60, 0.42), (59, 1.3)]
    parts = []
    for i, (m, d) in enumerate(notes):
        vib = 0.03 if i == 3 else 0.0
        n = int(d * SR)
        t = np.arange(n) / SR
        f = hz(m) * (1 + vib * np.sin(2 * np.pi * 6 * t) * np.clip(t * 2, 0, 1))
        ph = 2 * np.pi * np.cumsum(f) / SR
        u = t / d
        F1 = 300 + 500 * np.clip(u * 3, 0, 1) * (1 - 0.4 * u)
        y = np.zeros(n)
        for k in range(1, 30):
            y += res(f * k, F1, 160) * np.sin(k * ph) / k ** 0.6
        parts.append(y * env_ar(n, 0.04, 0.12 if i < 3 else 0.5))
    return reverb(np.concatenate(parts), 0.8, 0.15)


# ---------------------------------------------------------------- effetti

def squillo():
    d = 3.4
    n = int(d * SR)
    t = np.arange(n) / SR
    tone = (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 480 * t)) * (np.sin(2 * np.pi * 20 * t) > 0)
    gate = ((t % 2.0) < 1.0).astype(float)
    y = tone * gate
    y = bp(y, 300, 3400)
    return reverb(y * env_ar(n, 0.01, 0.05), 0.3, 0.1)


def campanella(notes, step=0.09):
    out = np.zeros(int((len(notes) * step + 1.0) * SR))
    for i, m in enumerate(notes):
        n = int(1.0 * SR)
        t = np.arange(n) / SR
        f = hz(m)
        y = sum(a * np.sin(2 * np.pi * f * p * t) * np.exp(-t * dcy) for p, a, dcy in ((1, 1, 5), (2.01, 0.45, 8), (3.02, 0.2, 12), (4.2, 0.12, 16)))
        add(out, y, i * step)
    return reverb(out, 0.9, 0.2)


def errore():
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = 150 - 50 * t
    y = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.6
    return lp(y, 1800) * env_ar(n, 0.005, 0.08)


def urto():
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(120 * np.exp(-t * 8) + 45) / SR) * np.exp(-t * 12)
    noise = lp(rng.uniform(-1, 1, n), 900) * np.exp(-t * 25) * 0.8
    clink = np.zeros(n)
    for p, a in ((2650, 1.0), (3920, 0.6), (5510, 0.4), (7100, 0.25)):
        clink += a * np.sin(2 * np.pi * p * t) * np.exp(-t * 9)
    clink = np.roll(clink, int(0.03 * SR)) * 0.25
    return reverb(thud + noise + clink, 0.5, 0.12)


def splat():
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    body = lp(noise, 700) * np.exp(-t * 9) * 1.4
    squelch = bp(noise, 400, 2200) * np.exp(-((t - 0.05) / 0.06) ** 2) * 1.2
    low = np.sin(2 * np.pi * np.cumsum(90 * np.exp(-t * 6) + 40) / SR) * np.exp(-t * 10)
    return reverb(body + squelch + low, 0.4, 0.1)


def vittoria():
    e = 0.12
    seq = [69, 72, 76, 81, 80, 81, 84, 88]
    out = np.zeros(int((len(seq) * e + 1.6) * SR))
    for i, m in enumerate(seq):
        add(out, pluck(hz(m), 0.6, 0.6, 0.995, 0.7), i * e)
        add(out, pluck(hz(m) * 1.002, 0.6, 0.6, 0.995, 0.5), i * e + 0.06)
    add(out, accordion([69, 73, 76, 81], 1.2, 0.5), len(seq) * e)
    return reverb(out, 1.2, 0.2)


def click(f=1800, amp=0.5):
    n = int(0.04 * SR)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 160) + rng.uniform(-1, 1, n) * np.exp(-t * 600) * 0.2) * amp


def brusio(secs=24.0):
    """Chiacchiericcio del pub: tante voci lontane + bicchieri."""
    n = int(secs * SR)
    buf = np.zeros((2 * n, 2))
    r = np.random.default_rng(7)
    for v in range(14):
        base = r.uniform(105, 240)
        p = r.uniform(-0.9, 0.9)
        tt = r.uniform(0, 1.0)
        while tt < 2 * secs - 1:
            k = int(r.integers(3, 9))
            for _ in range(k):
                d = r.uniform(0.09, 0.2)
                c = (lambda u, a=r.uniform(-0.15, 0.15): 1 + a * u)
                s = syllable(base * r.uniform(0.85, 1.15), d, "gne" if r.random() < 0.5 else "wah", c) * r.uniform(0.15, 0.35)
                add(buf, pan(s, p), tt)
                tt += d + r.uniform(0.01, 0.06)
            tt += r.uniform(0.4, 2.2)
    for _ in range(int(secs * 0.9) * 2):
        m = int(0.8 * SR)
        t = np.arange(m) / SR
        f0 = r.uniform(2400, 3600)
        cl = sum(a * np.sin(2 * np.pi * f0 * q * t) * np.exp(-t * dd) for q, a, dd in ((1, 1, 9), (1.48, 0.5, 12), (2.1, 0.3, 15)))
        add(buf, pan(cl * r.uniform(0.04, 0.1), r.uniform(-0.8, 0.8)), r.uniform(0, 2 * secs - 1))
    buf = np.stack([lp(buf[:, 0], 2600), lp(buf[:, 1], 2600)], 1)
    buf = reverb(buf, 1.6, 0.4, 3000)
    return buf[n:2 * n]


# ---------------------------------------------------------------- livello 2: l'appuntamento

def violin(m, dur, amp=0.2, vib=0.007, att=0.08):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = additive(hz(m), dur, harm=18, tilt=0.95, vib=vib, vib_rate=5.6)
    y = bp(y, 300, 6500, 1)
    bow = lp(np.random.default_rng(int(m * 7 + dur * 100)).uniform(-1, 1, n), 5000) * 0.04
    return (y + bow) * env_ar(n, att, min(0.15, dur * 0.4)) * amp


def valzer():
    """Valzer romantico da ristorante (violino + arpa + contrabbasso) con un orologio che ticchetta: amore e ansia."""
    q = 0.38                                       # una semiminima (3/4)
    FM, DMm, GM7, C7, BBm, AM7 = [53, 57, 60], [50, 53, 57], [55, 58, 62, 65], [48, 52, 55, 58], [46, 50, 53], [45, 49, 52, 55]
    prog = [FM, FM, DMm, DMm, GM7, C7, FM, C7, FM, FM, DMm, DMm, BBm, C7, FM, FM,
            BBm, BBm, FM, FM, GM7, GM7, C7, C7, DMm, AM7, DMm, BBm, FM, C7, FM, FM]
    # melodia: (nota, durata in semiminime) per battuta
    mel = [[(72, 2), (74, 1)], [(76, 3)], [(77, 2), (76, 1)], [(74, 3)], [(74, 1), (76, 1), (77, 1)], [(79, 2), (77, 1)], [(76, 2), (72, 1)], [(67, 3)],
           [(72, 2), (74, 1)], [(76, 3)], [(81, 2), (79, 1)], [(77, 3)], [(77, 1), (79, 1), (81, 1)], [(82, 2), (79, 1)], [(77, 3)], [(0, 1), (72, 1), (74, 1)],
           [(77, 2), (74, 1)], [(70, 3)], [(76, 2), (72, 1)], [(69, 3)], [(74, 1), (77, 1), (82, 1)], [(81, 2), (79, 1)], [(79, 1), (76, 1), (72, 1)], [(70, 3)],
           [(77, 1), (81, 1), (86, 1)], [(85, 2), (81, 1)], [(86, 2), (84, 1)], [(82, 3)], [(81, 1), (79, 1), (77, 1)], [(79, 2), (76, 1)], [(77, 3)], [(0, 3)]]
    bars = len(prog)
    total = bars * 3 * q
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        t0 = rep * total
        for b in range(bars):
            ch = prog[b]
            tb = t0 + b * 3 * q
            # contrabbasso sul primo tempo, arpa sui due "zum-pa-pa"
            add(buf, pan(pluck(hz(ch[0] - 12), q * 2.4, 0.3, 0.994, 0.9), -0.05), tb)
            for k in (1, 2):
                for j, cm in enumerate(ch[1:]):
                    add(buf, pan(pluck(hz(cm + 12), q * 0.9, 0.5, 0.993, 0.22), -0.35 + j * 0.2), tb + k * q + j * 0.012)
            # orologio dell'ansia: sempre presente, piu' forte nella seconda meta'
            for k in range(3):
                add(buf, pan(tick(0.09 if b < 16 else 0.15, 1900 if k == 0 else 2500), 0.65), tb + k * q)
            if b >= 16 and b % 2 == 1:
                add(buf, pan(tick(0.1, 3100), 0.7), tb + 1.5 * q)
            # violino
            tt = tb
            for m, d in mel[b]:
                if m:
                    add(buf, pan(violin(m, d * q * 1.02, 0.24), 0.18), tt)
                tt += d * q
            # archi morbidi sotto
            pad = strings_trem([n for n in ch[:3]], 3 * q, 0.05 if b < 16 else 0.08)
            add(buf, pan(pad, -0.4), tb)
    buf = reverb(buf, 1.6, 0.22)
    s = int(total * SR)
    return buf[s:2 * s]


def brusio_elegante(secs=24.0):
    """Ristorante di lusso: poche voci basse, posate sui piatti, bicchieri."""
    n = int(secs * SR)
    buf = np.zeros((2 * n, 2))
    r = np.random.default_rng(17)
    for v in range(9):
        base = r.uniform(110, 210)
        p = r.uniform(-0.9, 0.9)
        tt = r.uniform(0, 2.0)
        while tt < 2 * secs - 1:
            for _ in range(int(r.integers(3, 8))):
                d = r.uniform(0.1, 0.22)
                c = (lambda u, a=r.uniform(-0.1, 0.1): 1 + a * u)
                sy = syllable(base * r.uniform(0.9, 1.1), d, "gne" if r.random() < 0.4 else "wah", c) * r.uniform(0.08, 0.2)
                add(buf, pan(sy, p), tt)
                tt += d + r.uniform(0.02, 0.07)
            tt += r.uniform(1.0, 3.5)
    for _ in range(int(secs * 1.6) * 2):
        m = int(0.35 * SR)
        t = np.arange(m) / SR
        f0 = r.uniform(3800, 6200)
        cl = sum(a * np.sin(2 * np.pi * f0 * qq * t) * np.exp(-t * dd) for qq, a, dd in ((1, 1, 22), (1.33, 0.6, 30), (2.7, 0.3, 40)))
        add(buf, pan(cl * r.uniform(0.02, 0.06), r.uniform(-0.8, 0.8)), r.uniform(0, 2 * secs - 1))
    buf = np.stack([lp(buf[:, 0], 2400), lp(buf[:, 1], 2400)], 1)
    buf = reverb(buf, 1.8, 0.45, 2800)
    return buf[n:2 * n]


def lei(style, seed):
    """Voce cartoon di lei: 'la-la-mm', piu' dolce di quella della mamma e senza filtro del telefono."""
    r = np.random.default_rng(seed)
    parts = []
    if style == "parla":
        base = 300
        ns = int(r.integers(7, 12))
        for i in range(ns):
            d = r.uniform(0.09, 0.16)
            f0 = base * r.uniform(0.92, 1.12) * (1 + 0.15 * (i == ns - 1))
            c = (lambda u, a=r.uniform(-0.08, 0.14): 1 + a * u)
            parts.append(syllable(f0, d, "wah" if r.random() < 0.6 else "gne", c) * 0.8)
            parts.append(np.zeros(int(r.uniform(0.015, 0.05) * SR)))
    elif style == "ride":
        base = 420
        for i in range(int(r.integers(5, 8))):
            d = r.uniform(0.06, 0.09)
            f0 = base * (1.1 - i * 0.05)
            parts.append(syllable(f0, d, "wah", lambda u: 1 - 0.1 * u))
            br = bp(r.uniform(-1, 1, int(0.05 * SR)), 1500, 5000) * 0.25 * np.exp(-np.linspace(0, 4, int(0.05 * SR)))
            parts.append(br)
    else:  # "offesa": "Ehm?!" che sale, poi uno sbuffo
        parts.append(syllable(260, 0.18, "gne", lambda u: 1 - 0.05 * u))
        parts.append(np.zeros(int(0.06 * SR)))
        parts.append(syllable(280, 0.32, "wah", lambda u: 1 + 0.6 * u ** 2))
        parts.append(np.zeros(int(0.12 * SR)))
        nb = int(0.35 * SR)
        parts.append(bp(r.uniform(-1, 1, nb), 600, 4000) * np.exp(-np.linspace(0, 5, nb)) * 0.5)
    y = np.concatenate(parts)
    return reverb(hp(y, 160), 0.6, 0.12)


def sedia():
    """Sedia che striscia sul pavimento (lei se ne va)."""
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    f = 180 + 90 * np.sin(2 * np.pi * 3.5 * t) + 40 * t
    saw = 2 * ((np.cumsum(f) / SR) % 1.0) - 1
    y = bp(saw, 150, 2200) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 11 * t)))
    y += bp(rng.uniform(-1, 1, n), 400, 3000) * 0.4
    return reverb(y * env_ar(n, 0.03, 0.2), 0.5, 0.15)


def fruscio():
    """Fruscio di stoffa quando abbassi lo sguardo sul telefono."""
    n = int(0.25 * SR)
    y = bp(rng.uniform(-1, 1, n), 1200, 6000) * np.sin(np.linspace(0, np.pi, n)) ** 2
    return y * 0.6


def cuore():
    """Battito del cuore (quando lei sta per andarsene)."""
    out = np.zeros(int(0.8 * SR))
    for k, a in ((0.0, 1.0), (0.2, 0.7)):
        nn = int(0.15 * SR)
        t = np.arange(nn) / SR
        add(out, np.sin(2 * np.pi * np.cumsum(60 * np.exp(-t * 20) + 38) / SR) * np.exp(-t * 28) * a, k)
    return lp(out, 300)


def save_wav_rms(name, x, rms_db, peak=0.95):
    """Salva con un volume preciso (RMS), senza superare il picco."""
    x = master(x, peak)
    x = x * (10 ** (rms_db / 20) / (np.sqrt(np.mean(x ** 2)) + 1e-9))
    m = np.max(np.abs(x))
    if m > peak:
        x = x / m * peak
    wavfile.write(f"{OUT}/{name}.wav", SR, (x * 32767).astype(np.int16))


# ---------------------------------------------------------------- livello 3: la fuga

def snare(amp=0.35):
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30) * 0.5
    noise = bp(rng.uniform(-1, 1, n), 1500, 9000) * np.exp(-t * 22)
    return (body + noise) * amp


def fuga():
    """Galoppo comico da inseguimento (re minore, veloce): basso 'zum-pa', clarinetto in staccato,
    mandolino in tremolo, colpi d'archi e rullante. Melodia originale."""
    e = 0.135
    mel = [
        [74, 0, 74, 76], [77, 76, 74, 73], [74, 0, 81, 0], [81, 79, 77, 76],
        [77, 0, 77, 79], [81, 79, 77, 76], [74, 76, 77, 79], [81, 0, 0, 0],
        [82, 81, 79, 77], [76, 77, 79, 76], [81, 79, 77, 76], [74, 73, 74, 76],
        [77, 76, 77, 79], [81, 82, 81, 79], [77, 76, 73, 69], [74, 0, 62, 0],
        [86, 85, 86, 81], [77, 81, 86, 0], [88, 86, 85, 81], [76, 79, 85, 0],
        [89, 88, 86, 85], [86, 85, 83, 81], [79, 81, 82, 85], [86, 0, 74, 0],
        [70, 74, 77, 82], [81, 77, 74, 70], [69, 73, 76, 81], [79, 76, 73, 69],
        [74, 77, 81, 86], [85, 81, 76, 73], [74, 76, 77, 79], [81, 85, 86, 0],
    ]
    chords = [DMI, DMI, DMI, A7, DMI, A7, DMI, A7, GMI, A7, DMI, A7, DMI, BB, A7, DMI,
              DMI, DMI, A7, A7, DMI, DMI, GMI, DMI, BB, BB, A7, A7, DMI, A7, GMI, DMI]
    bars = len(mel)
    total = bars * 4 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        t0 = rep * total
        for b in range(bars):
            ch = chords[b]
            root = ROOT2[id(ch)]
            for i in range(4):
                tt = t0 + (b * 4 + i) * e
                if i % 2 == 0:            # "zum": basso e cassa
                    add(buf, pan(pluck(hz(root - 12 if i == 0 else root - 5), e * 1.6, 0.3, 0.99, 1.0), 0.0), tt)
                    add(buf, pan(kick(0.55), 0.0), tt)
                else:                     # "pa": accordo in staccato e rullante
                    for j, cm in enumerate(ch[:3]):
                        add(buf, pan(pluck(hz(cm), e * 0.5, 0.5, 0.98, 0.3), -0.35 + j * 0.12), tt + j * 0.006)
                    add(buf, pan(snare(0.22), 0.1), tt)
                add(buf, pan(tamb(0.06), 0.55), tt + e * 0.5)
                m = mel[b][i]
                if m:
                    n = int(e * 0.7 * SR)
                    cl = additive(hz(m), e * 0.7, harm=11, tilt=0.9, odd_only=True, vib=0.004) * env_ar(n, 0.008, 0.03) * 0.34
                    add(buf, pan(lp(cl, 4200), 0.15), tt)
                    if b >= 16:           # nella seconda parte il mandolino raddoppia in tremolo
                        for k in (0.0, 0.5):
                            add(buf, pan(pluck(hz(m + 12) * 1.001, e * 0.45, 0.6, 0.99, 0.22), 0.35), tt + k * e)
            # colpo d'archi all'inizio di ogni battuta, piu' forte nella seconda parte
            add(buf, pan(strings_trem([n - 12 for n in ch[:3]], 2 * e, 0.07 if b < 16 else 0.12), -0.4), t0 + b * 4 * e)
            if b % 8 == 7:                # rullata di fine frase
                for k in range(4):
                    add(buf, pan(snare(0.12 + 0.05 * k), 0.1), t0 + (b * 4 + 2) * e + k * e * 0.5)
    buf = reverb(buf, 0.9, 0.12)
    s = int(total * SR)
    return buf[s:2 * s]


def sirena(secs=6.0):
    """Sirena bitonale che si alterna su due note, un po' lontana (in loop)."""
    n = int(secs * SR)
    t = np.arange(n) / SR
    hi = (np.floor(t / 0.5) % 2) == 0
    f = np.where(hi, 880.0, 660.0)
    f = lp(f, 40, 1)                                  # passaggio morbido tra le note
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(k * ph) / k ** 0.8 for k in range(1, 9))
    y = bp(y, 400, 4000) * (0.9 + 0.1 * np.sin(2 * np.pi * 7 * t))
    y = reverb(y, 1.5, 0.35, 3000)
    return y


def passo(seed, wet=False):
    r = np.random.default_rng(seed)
    n = int(0.18 * SR)
    t = np.arange(n) / SR
    thump = bp(r.uniform(-1, 1, n), 60, 380) * np.exp(-t * 38) * 1.6
    grit = bp(r.uniform(-1, 1, n), 1800, 7000) * np.exp(-t * 90) * 0.5
    y = thump + grit
    if wet:
        y += bp(r.uniform(-1, 1, n), 1200, 6000) * np.exp(-t * 18) * 0.45 * (0.6 + 0.4 * np.sin(2 * np.pi * 37 * t))
    return y * env_ar(n, 0.001, 0.03)


def fiatone(secs=4.0):
    """Respiro affannato di chi corre (in loop): dentro-fuori due volte al secondo."""
    n = int(secs * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    k = 0
    for start in np.arange(0, secs, 0.5):
        inhale = k % 2 == 0
        m = int((0.2 if inhale else 0.26) * SR)
        tt = np.arange(m) / SR
        env = np.sin(np.pi * tt / (m / SR)) ** (0.8 if inhale else 0.6)
        nz = bp(rng.uniform(-1, 1, m), 500 if inhale else 350, 2600 if inhale else 1800) * env * (0.7 if inhale else 1.0)
        add(y, nz, start + (0.0 if inhale else 0.03))
        k += 1
    return lp(y, 4000)


def salto():
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    whoosh = bp(rng.uniform(-1, 1, n), 300, 2500) * np.sin(np.pi * t / 0.35) ** 2 * 0.6
    hup = syllable(170, 0.12, "wah", lambda u: 1 + 0.25 * u) * 0.5
    y = whoosh.copy()
    add(y, hup, 0.0)
    return y


def atterraggio():
    y = passo(77, True) * 1.4
    add(y, passo(78, False), 0.03)
    return y


def ahia():
    """Urto contro un ostacolo: botta + 'ahia!' cartoon (voce maschile)."""
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    y = bp(rng.uniform(-1, 1, n), 80, 900) * np.exp(-t * 20) * 1.2
    add(y, syllable(220, 0.14, "wah", lambda u: 1 + 0.2 * u) * 0.6, 0.06)
    add(y, syllable(260, 0.2, "gne", lambda u: 1 - 0.35 * u) * 0.6, 0.22)
    return y


def frenata():
    """Gomme che stridono sui sampietrini bagnati."""
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    f = 1900 + 300 * np.sin(2 * np.pi * 13 * t) + rng.normal(0, 60, n).cumsum() * 0.002
    sq = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.5 + 0.5 * bp(rng.uniform(-1, 1, n), 5, 40) * 4)
    y = bp(sq, 1200, 4500) * np.exp(-t * 1.6) * 0.5 + bp(rng.uniform(-1, 1, n), 200, 2000) * np.exp(-t * 2.5) * 0.4
    return reverb(y, 0.8, 0.2)


def livello3():
    save_ogg("musica_fuga", fuga()); print("ok musica_fuga")
    save_ogg("sirena", sirena()); print("ok sirena")
    save_ogg("fiatone", fiatone()); print("ok fiatone")
    for i in range(3):
        save_wav(f"passo_{i + 1}", passo(900 + i))
    save_wav("passo_bagnato", passo(950, True))
    for name, fn in (("salto", salto), ("atterraggio", atterraggio), ("ahia", ahia), ("frenata", frenata)):
        save_wav(name, fn())
    print("ok effetti livello 3")


def voci_mamma():
    for style, count in (("parla", 4), ("arrabbiata", 3), ("felice", 2), ("scioccata", 2), ("preoccupata", 2)):
        for i in range(count):
            save_wav_rms(f"mamma_{style}_{i + 1}", mamma(style, 100 + i * 17 + len(style)), MAMMA_RMS_DB[style])
    print("ok voci della mamma")


def livello2():
    save_ogg("musica_livello2", valzer()); print("ok musica_livello2")
    save_ogg("brusio_ristorante", brusio_elegante()); print("ok brusio_ristorante")
    for style, count in (("parla", 4), ("ride", 2), ("offesa", 2)):
        for i in range(count):
            save_wav(f"lei_{style}_{i + 1}", lei(style, 500 + i * 31 + len(style)))
    print("ok voce di lei")
    for name, fn in (("sedia", sedia), ("fruscio", fruscio), ("cuore", cuore)):
        save_wav(name, fn())
    print("ok effetti livello 2")


# ---------------------------------------------------------------- livello 4: il colloquio

def epiano(f, dur, amp=0.2):
    """Pianoforte elettrico (tipo "rhodes"): parziali che decadono a velocita' diverse e un tocco di campanella."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = (np.sin(2 * np.pi * f * t) * np.exp(-t * 1.6)
         + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 3.5)
         + 0.12 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-t * 6.0)
         + 0.08 * np.sin(2 * np.pi * 14.1 * f * t) * np.exp(-t * 30.0))
    trem = 1.0 + 0.08 * np.sin(2 * np.pi * 4.5 * t)
    return y * trem * env_ar(n, 0.003, 0.08) * amp


def vibrafono(f, dur, amp=0.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 4.0 * f * t) * np.exp(-t * 8) + 0.08 * np.sin(2 * np.pi * 10.0 * f * t) * np.exp(-t * 20)
    return y * np.exp(-t * 2.2) * (1.0 + 0.25 * np.sin(2 * np.pi * 5.5 * t)) * env_ar(n, 0.002, 0.05) * amp


def spazzola(amp=0.12, dur=0.12):
    n = int(dur * SR)
    return bp(rng.uniform(-1, 1, n), 2500, 9000) * np.exp(-np.arange(n) / SR * 30) * amp


def colloquio_musica():
    """Bossa da sala d'attesa (pianoforte elettrico, contrabbasso, vibrafono, spazzole) che pero' mette ansia:
    accordi un po' sospesi e un orologio che ticchetta sopra. Melodia originale."""
    beat = 60.0 / 112.0
    e = beat / 2.0
    AM9, D9, GM7, CM7, FSM7B5, B7B9, EM7, A7 = [57, 60, 64, 67, 71], [50, 54, 57, 60, 64], [55, 59, 62, 66], [48, 52, 55, 59], [54, 57, 60, 64], [47, 51, 54, 57, 60], [52, 55, 59, 62], [45, 49, 52, 55]
    prog = [AM9, D9, GM7, CM7, FSM7B5, B7B9, EM7, A7, AM9, D9, GM7, CM7, FSM7B5, B7B9, EM7, EM7]
    mel = [[(76, 3), (74, 1), (72, 2), (71, 2)], [(69, 6), (0, 2)], [(71, 2), (74, 2), (78, 3), (76, 1)], [(76, 6), (0, 2)],
           [(72, 2), (71, 2), (69, 2), (67, 2)], [(66, 2), (69, 2), (72, 2), (71, 2)], [(71, 8)], [(0, 4), (73, 2), (76, 2)],
           [(79, 3), (78, 1), (76, 2), (74, 2)], [(72, 4), (74, 2), (72, 2)], [(71, 3), (69, 1), (67, 2), (71, 2)], [(76, 6), (0, 2)],
           [(75, 2), (76, 2), (78, 2), (79, 2)], [(81, 3), (79, 1), (78, 2), (75, 2)], [(76, 8)], [(0, 8)]]
    bars = len(prog)
    total = bars * 8 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    clave = [0, 3, 6, 10, 13]                     # ritmo di bossa sulle 16 crome di due battute
    for rep in range(2):
        t0 = rep * total
        for b in range(bars):
            ch = prog[b]
            tb = t0 + b * 8 * e
            root = ch[0] - 12
            # contrabbasso: tonica e quinta col ritmo puntato della bossa
            for (k, m, d) in ((0, root, 3), (3, root + 7, 1), (4, root + 7, 3), (7, root, 1)):
                add(buf, pan(pluck(hz(m), d * e * 1.1, 0.25, 0.993, 0.8), -0.05), tb + k * e)
            # pianoforte elettrico sugli accenti della clave
            for c in clave:
                if (b % 2) * 8 <= c < (b % 2) * 8 + 8:
                    k = c - (b % 2) * 8
                    for j, cm in enumerate(ch[1:]):
                        add(buf, pan(epiano(hz(cm), e * 1.6, 0.075), -0.3 + j * 0.15), tb + k * e + j * 0.008)
            # spazzole e cerchio del rullante
            for k in range(8):
                add(buf, pan(spazzola(0.06 if k % 2 else 0.09), 0.3), tb + k * e)
            for k in (2, 5):
                add(buf, pan(tick(0.1, 1300), 0.2), tb + k * e)
            # orologio sopra la musica: tic-tac sul tempo (ansia)
            for k in range(4):
                add(buf, pan(tick(0.05, 2200 if k % 2 == 0 else 1800), 0.65), tb + k * beat)
            # vibrafono (melodia)
            tt = tb
            for m, d in mel[b]:
                if m:
                    add(buf, pan(vibrafono(hz(m), d * e * 1.3, 0.16), 0.15), tt)
                tt += d * e
    buf = reverb(buf, 1.2, 0.16)
    s = int(total * SR)
    return buf[s:2 * s]


def ufficio_ambiente(secs=24.0):
    """Ufficio all'ultimo piano: ronzio dell'aria condizionata, tastiere lontane, una stampante, voci ovattate."""
    n = int(secs * SR)
    r = np.random.default_rng(404)
    buf = np.zeros((2 * n, 2))
    hum = lp(r.uniform(-1, 1, 2 * n), 260, 2) * 0.35 + np.sin(2 * np.pi * 100 * np.arange(2 * n) / SR) * 0.01
    buf += np.stack([hum, np.roll(hum, 999)], 1)
    # tastiere: raffiche di click qua e la'
    tt = 0.0
    while tt < 2 * secs - 2:
        tt += r.uniform(0.6, 2.4)
        p = r.uniform(-0.8, 0.8)
        for k in range(r.integers(4, 14)):
            add(buf, pan(lp(tick(0.05, r.uniform(2600, 3600)), 3000), p), tt + k * r.uniform(0.07, 0.16))
    # voci ovattate dal corridoio
    for v in range(4):
        base = r.uniform(110, 220)
        p = r.uniform(-0.9, 0.9)
        tt = r.uniform(0, 3)
        while tt < 2 * secs - 2:
            d = r.uniform(0.12, 0.3)
            nn = int(d * SR)
            f = base * r.uniform(0.85, 1.2)
            syl = additive(f, d, harm=8, tilt=1.4) * np.sin(np.linspace(0, np.pi, nn)) ** 2
            add(buf, pan(lp(syl, 700) * 0.05, p), tt)
            tt += d + r.uniform(0.02, 0.25) + (r.uniform(1.0, 3.5) if r.random() < 0.12 else 0)
    buf = reverb(buf, 0.8, 0.2)
    return buf[n:2 * n]


def tic():
    """Tic dell'orologio da parete."""
    return lp(tick(0.5, 2300), 6000) + lp(tick(0.15, 900), 2000)


def fazzoletto():
    """Fazzoletto di cotone strofinato sulla fronte."""
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    y = bp(rng.uniform(-1, 1, n), 900, 7000) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 4.7 * t)))
    return y * np.sin(np.linspace(0, np.pi, n)) ** 1.5 * 0.7


def porta():
    """La porta che si spalanca e sbatte contro il muro."""
    n = int(1.0 * SR)
    t = np.arange(n) / SR
    creak_f = 300 + 250 * np.sin(2 * np.pi * 1.3 * t)
    creak = np.sin(2 * np.pi * np.cumsum(creak_f) / SR) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 37 * t))) * np.exp(-t * 6) * 0.25
    out = bp(creak, 200, 3000)
    thud_t = np.arange(int(0.5 * SR)) / SR
    thud = (np.sin(2 * np.pi * np.cumsum(90 * np.exp(-thud_t * 8) + 50) / SR) * np.exp(-thud_t * 12)
            + bp(rng.uniform(-1, 1, len(thud_t)), 200, 2500) * np.exp(-thud_t * 25) * 0.6)
    add(out, thud, 0.22)
    return reverb(out, 0.7, 0.25)


def livello4():
    save_ogg("musica_colloquio", colloquio_musica()); print("ok musica_colloquio")
    save_ogg("ufficio", ufficio_ambiente()); print("ok ufficio")
    for name, fn in (("tic", tic), ("fazzoletto", fazzoletto), ("porta", porta)):
        save_wav(name, fn())
    print("ok effetti livello 4")


# ---------------------------------------------------------------- livello 5: la mamma in persona

def boss_musica():
    """Boss finale comico: tarantella in mi minore 'da cattivo', fisarmonica che incalza, timpani,
    archi in tremolo e ottoni (additive) sulle note lunghe. Melodia originale."""
    e = 0.118
    EM = [64, 67, 71]; AM = [69, 72, 76]; B7 = [71, 75, 78, 81]; CM = [72, 76, 79]; DM = [74, 78, 81]
    roots = {id(EM): 40, id(AM): 45, id(B7): 47, id(CM): 48, id(DM): 50}
    mel = [
        [76, 0, 76, 75], [76, 79, 78, 76], [75, 0, 71, 0], [71, 72, 74, 75],
        [76, 0, 76, 75], [76, 79, 81, 79], [78, 76, 75, 78], [76, 0, 0, 0],
        [81, 0, 81, 79], [77, 76, 77, 79], [83, 81, 79, 78], [79, 0, 76, 0],
        [84, 83, 81, 79], [81, 79, 78, 76], [75, 76, 78, 75], [76, 0, 64, 0],
    ]
    chords = [EM, EM, B7, B7, EM, EM, B7, EM, AM, AM, DM, EM, CM, AM, B7, EM] * 2
    # la ripresa: melodia un'ottava sopra (piu' isterica), ottoni sempre
    mel = mel + [[x + 12 if x and x < 80 else x for x in bar] for bar in mel]
    bars = len(mel)
    total = bars * 6 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        t0 = rep * total
        for b in range(bars):
            ch = chords[b]
            root = roots[id(ch)]
            for i in range(6):                       # 6/8: "tum ta ta, tum ta ta"
                tt = t0 + (b * 6 + i) * e
                if i % 3 == 0:
                    add(buf, pan(pluck(hz(root - 12 if i == 0 else root - 5), e * 2.2, 0.3, 0.99, 1.0), 0.0), tt)
                    add(buf, pan(kick(0.75 if i == 0 else 0.5), 0.0), tt)
                else:
                    add(buf, pan(accordion([n - 12 for n in ch[:3]], e * 0.6, 0.18), -0.3), tt)
                    add(buf, pan(tamb(0.08), 0.5), tt)
                m = mel[b][i % 4] if i < 4 else 0
                if i >= 4 and mel[b][3] and b % 2 == 1:
                    m = mel[b][3] + (2 if i == 4 else 0)
                if m:
                    n = int(e * 0.85 * SR)
                    acc = accordion([m], e * 0.85, 0.3) + additive(hz(m - 12), e * 0.85, harm=9, tilt=1.0, vib=0.003) * env_ar(n, 0.01, 0.04) * 0.14
                    add(buf, pan(lp(acc, 5000), 0.15), tt)
            # archi in tremolo e "ottoni" in crescendo nella seconda meta'
            add(buf, pan(strings_trem([n - 12 for n in ch[:3]], 6 * e, 0.07 if b < 8 else 0.11), -0.45), t0 + b * 6 * e)
            if b >= 8 and not (16 <= b < 20):
                for j, cm in enumerate(ch[:3]):
                    nn = int(e * 1.8 * SR)
                    brass = additive(hz(cm - 12), e * 1.8, harm=14, tilt=0.8, vib=0.004) * env_ar(nn, 0.05, 0.2) * 0.07
                    add(buf, pan(lp(brass, 2500), 0.4 - j * 0.2), t0 + b * 6 * e)
            if b % 4 == 3:                           # rullata di timpani a fine frase
                for k in range(6):
                    add(buf, pan(kick(0.25 + 0.06 * k), 0.0), t0 + (b * 6 + 3) * e + k * e * 0.5)
    buf = reverb(buf, 1.0, 0.14)
    s = int(total * SR)
    return buf[s:2 * s]


def lancio():
    """La ciabatta che vola: fruscio che sale e scende (whoosh)."""
    n = int(0.42 * SR)
    t = np.arange(n) / SR
    x = rng.uniform(-1, 1, n)
    out = np.zeros(n)
    # banco di filtri che segue la curva del whoosh
    for k, fc in enumerate(np.linspace(500, 2600, 9)):
        g = np.exp(-((t - 0.12 - 0.12 * k / 8) / 0.07) ** 2)
        out += bp(x, fc * 0.8, fc * 1.25) * g
    return out * np.sin(np.linspace(0, np.pi, n)) * 0.9


def ciabattata():
    """CIAFF! La ciabatta di pile che arriva in pieno: schiocco secco piu' un tonfo sordo."""
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    crack = bp(rng.uniform(-1, 1, n), 1200, 7000) * np.exp(-t * 70) * 1.0
    smack = bp(rng.uniform(-1, 1, n), 400, 1800) * np.exp(-t * 30) * 0.7
    thud = np.sin(2 * np.pi * np.cumsum(160 * np.exp(-t * 18) + 70) / SR) * np.exp(-t * 16) * 0.8
    return reverb(crack + smack + thud, 0.3, 0.12)


def cassetto():
    """Il cassetto del comodino che si apre: legno che scorre e un piccolo colpo a fine corsa."""
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    slide = bp(rng.uniform(-1, 1, n), 300, 2500) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 23 * t))) * np.clip(1 - t / 0.4, 0, 1) * 0.5
    k = np.arange(int(0.15 * SR)) / SR
    knock = (np.sin(2 * np.pi * 220 * k) * np.exp(-k * 40) + bp(rng.uniform(-1, 1, len(k)), 500, 3000) * np.exp(-k * 60)) * 0.6
    add(slide, knock, 0.4)
    return reverb(slide, 0.3, 0.15)


def tasto():
    """Bip del tastierino del telefono (due toni)."""
    n = int(0.11 * SR)
    t = np.arange(n) / SR
    y = (np.sin(2 * np.pi * 770 * t) + np.sin(2 * np.pi * 1336 * t)) * 0.35
    return y * env_ar(n, 0.004, 0.03)


def livello5():
    save_ogg("musica_mamma", boss_musica()); print("ok musica_mamma")
    for name, fn in (("lancio", lancio), ("ciabattata", ciabattata), ("cassetto", cassetto), ("tasto", tasto)):
        save_wav(name, fn())
    print("ok effetti livello 5")


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "livello2":
        livello2()
        sys.exit(0)
    if len(sys.argv) > 1 and sys.argv[1] == "livello3":
        livello3()
        sys.exit(0)
    if len(sys.argv) > 1 and sys.argv[1] == "livello4":
        livello4()
        sys.exit(0)
    if len(sys.argv) > 1 and sys.argv[1] == "livello5":
        livello5()
        sys.exit(0)
    if len(sys.argv) > 1 and sys.argv[1] == "mamma":
        voci_mamma()
        sys.exit(0)
    save_ogg("musica_home", tarantella()); print("ok musica_home")
    save_ogg("musica_livello1", ansia()); print("ok musica_livello1")
    save_ogg("brusio_pub", brusio()); print("ok brusio_pub")
    voci_mamma()
    for name, fn in (("squillo", squillo), ("giusto", lambda: campanella([84, 91])), ("sbagliato", errore), ("urto", urto),
                     ("splat", splat), ("vittoria", vittoria), ("trombone_triste", trombone_triste),
                     ("click", lambda: click(1500, 0.6)), ("hover", lambda: click(2600, 0.3))):
        save_wav(name, fn())
    print("ok effetti")
    livello2()
    livello3()
    livello4()
    livello5()
