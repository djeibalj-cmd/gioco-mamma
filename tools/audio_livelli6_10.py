#!/usr/bin/env python3
"""Audio dei livelli 6-10, tutto sintetizzato (melodie originali, nessun campione esterno).
Uso: python3 tools/audio_livelli6_10.py
"""
import numpy as np
import genera_audio as A
from genera_audio import SR, hz, env_ar, bp, lp, hp, add, reverb, pan, pluck, additive, accordion, tamb, kick, tick
from genera_audio import strings_trem, epiano, vibrafono, spazzola, syllable, save_wav, save_ogg, snare

rng = np.random.default_rng(610)


def loopify(x, secs, xf=0.8):
    """Taglia a 'secs' secondi e incrocia la coda con l'inizio: il loop non ha stacchi."""
    n = int(secs * SR)
    k = int(xf * SR)
    y = x[:n].copy()
    fade = np.linspace(0, 1, k)
    if y.ndim == 2:
        fade = fade[:, None]
    y[:k] = y[:k] * fade + x[n:n + k] * (1 - fade)
    return y


# ---------------------------------------------------------------- strumenti in piu'

def calliope(m, dur, amp=0.2):
    """Organetto da circo: canne a fischio, armoniche dispari, vibrato largo."""
    n = int(dur * SR)
    y = additive(hz(m), dur, harm=9, tilt=1.3, odd_only=True, vib=0.012, vib_rate=6.5)
    y += 0.3 * additive(hz(m) * 2, dur, harm=4, tilt=1.6, vib=0.012, vib_rate=6.5)
    return lp(y, 5000) * env_ar(n, 0.015, 0.05) * amp


def organo(notes, dur, amp=0.2, att=0.12):
    """Organo da chiesa: registri 8' + 4' + 2' e un lento 'leslie' (tremolo)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m in notes:
        f = hz(m)
        y += additive(f, dur, harm=10, tilt=1.5) + 0.5 * additive(f * 2, dur, harm=6, tilt=1.8) + 0.25 * np.sin(2 * np.pi * f * 4 * t)
    y *= 1 + 0.06 * np.sin(2 * np.pi * 5.2 * t)
    return lp(y, 4200) * env_ar(n, att, 0.2) * amp / max(1, len(notes))


def arpa(m, dur, amp=0.25):
    y = pluck(hz(m), dur, 0.75, 0.9985, amp)
    o = pluck(hz(m + 12), dur * 0.6, 0.9, 0.997, amp * 0.3)
    y[:len(o)] += 0.3 * o
    return y


def coro_pad(notes, dur, amp=0.15, seed=1):
    """Coro di 'aaah': ogni voce e' una sillaba lunga con le formanti della A."""
    n = int(dur * SR)
    y = np.zeros(n)
    r = np.random.default_rng(seed)
    for m in notes:
        for v in range(3):
            f0 = hz(m) * (1 + r.uniform(-0.004, 0.004))
            s = syllable(f0, dur, "wah", lambda u: 1.0 + 0.0 * u, 1.05 if m > 60 else 0.92, 5000, 0.05)
            y += s
    t = np.arange(n) / SR
    y *= np.minimum(1.0, t / 0.6) * np.minimum(1.0, (dur - t) / 0.6)
    return lp(y, 5500) * amp / (len(notes) * 3) * 6


def save_loop(name, x, secs):
    save_ogg(name, loopify(x, secs))
    print("ok", name)


# ---------------------------------------------------------------- musiche

def musica_funambolo():
    """Valzer da circo in re minore, sempre in bilico: organetto, fisarmonica, rullante che cresce."""
    b = 0.2                         # una battuta di 3/4 = 3b
    DMI, A7, GMI, BB, E7 = [62, 65, 69], [61, 64, 67, 69], [62, 67, 70], [62, 65, 70], [62, 64, 68, 71]
    roots = {id(DMI): 38, id(A7): 45, id(GMI): 43, id(BB): 46, id(E7): 40}
    chords = [DMI, DMI, A7, A7, A7, A7, DMI, DMI, GMI, GMI, DMI, DMI, E7, A7, DMI, A7] * 2
    mel = [
        [74, 73, 74], [77, 0, 74], [76, 75, 76], [79, 0, 76], [73, 74, 76], [79, 77, 76], [74, 0, 69], [0, 69, 70],
        [70, 72, 74], [79, 0, 77], [77, 76, 74], [74, 0, 72], [71, 72, 74], [76, 74, 73], [74, 0, 0], [69, 70, 73],
        [81, 80, 81], [86, 0, 81], [79, 78, 79], [85, 0, 79], [76, 77, 79], [82, 81, 79], [77, 0, 74], [0, 74, 76],
        [77, 76, 74], [82, 0, 79], [81, 79, 77], [77, 0, 74], [80, 81, 83], [85, 83, 81], [86, 0, 74], [73, 0, 69],
    ]
    bars = len(mel)
    total = bars * 3 * b
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        t0 = rep * total
        for k in range(bars):
            ch = chords[k]
            root = roots[id(ch)]
            for i in range(3):
                tt = t0 + (k * 3 + i) * b
                if i == 0:
                    add(buf, pan(pluck(hz(root - 12), b * 1.5, 0.3, 0.99, 1.0), 0.0), tt)
                    add(buf, pan(kick(0.4), 0.0), tt)
                else:
                    add(buf, pan(accordion([n - 12 for n in ch[:3]], b * 0.5, 0.16), -0.35), tt)
                m = mel[k][i]
                if m:
                    add(buf, pan(calliope(m, b * 0.9, 0.22), 0.2), tt)
            # rullante che cresce a fine frase (il cavo trema)
            if k % 8 >= 6:
                for j in range(12):
                    add(buf, pan(snare(0.05 + 0.02 * j * (k % 8 - 5)) * 0.6, 0.3), t0 + k * 3 * b + j * b / 4)
            add(buf, pan(strings_trem([n - 12 for n in ch[:3]], 3 * b, 0.05 if k < 16 else 0.08), -0.5), t0 + k * 3 * b)
    buf = reverb(buf, 1.1, 0.16)
    s = int(total * SR)
    return buf[s:2 * s]


def musica_funerale():
    """Corale d'organo in do minore, lentissimo e serio (cosi' le cose assurde fanno piu' ridere)."""
    d = 2.2
    prog = [[48, 55, 60, 63], [44, 56, 60, 63], [41, 53, 60, 65], [43, 55, 59, 62],
            [48, 55, 60, 63], [46, 58, 62, 65], [44, 56, 60, 63], [43, 55, 59, 62],
            [44, 56, 60, 65], [41, 56, 60, 65], [43, 55, 62, 67], [48, 55, 60, 63]]
    top = [75, 75, 77, 74, 72, 74, 75, 74, 77, 80, 79, 72]
    total = len(prog) * d
    buf = np.zeros((int(total * 2 * SR) + 2 * SR, 2))
    for rep in range(2):
        for i, ch in enumerate(prog):
            tt = rep * total + i * d
            add(buf, pan(organo(ch, d * 1.05, 0.5), -0.15), tt)
            add(buf, pan(organo([top[i]], d * 1.02, 0.22, 0.2), 0.2), tt)
            add(buf, pan(organo([ch[0] - 12], d * 1.05, 0.3), 0.0), tt)
    buf = reverb(buf, 3.0, 0.4, 3500)
    s = int(total * SR)
    return buf[s:2 * s]


def musica_call():
    """Musichetta da attesa aziendale: bossa all'epiano, vibrafono, spazzole. Sinergica."""
    e = 0.25
    prog = [[60, 64, 67, 71], [57, 60, 64, 67], [62, 65, 69, 72], [55, 59, 62, 65]] * 4
    roots = [48, 45, 50, 43] * 4
    mel = [[76, 0, 74, 72, 0, 71, 72, 0], [69, 0, 0, 72, 71, 69, 67, 0], [74, 0, 72, 74, 0, 77, 76, 0], [74, 0, 0, 0, 71, 72, 74, 0]]
    mel = mel + [[79, 0, 77, 76, 0, 74, 76, 0], [72, 0, 0, 76, 74, 72, 69, 0], [77, 0, 76, 77, 0, 81, 79, 0], [77, 76, 74, 71, 0, 0, 0, 0]]
    mel = mel * 2
    bars = len(prog)
    total = bars * 8 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        for k in range(bars):
            t0 = rep * total + k * 8 * e
            for i, step in enumerate([0, 3, 4, 7]):
                add(buf, pan(pluck(hz(roots[k] - 12 + (7 if i % 2 else 0)), e * 1.8, 0.25, 0.992, 0.8), 0.0), t0 + step * e)
            for step in (0, 3, 6):
                for m in prog[k]:
                    add(buf, pan(epiano(hz(m), e * 1.6, 0.06), -0.3), t0 + step * e)
            for j in range(8):
                add(buf, pan(spazzola(0.08 if j % 2 else 0.12), 0.4), t0 + j * e)
                m = mel[k][j]
                if m and rep == 0 or (m and k % 2 == 0):
                    add(buf, pan(vibrafono(hz(m), e * 2.5, 0.16), 0.25), t0 + j * e)
    buf = reverb(buf, 1.0, 0.2)
    s = int(total * SR)
    return buf[s:2 * s]


def musica_patente():
    """Tensione da quiz: pizzicato, orologio, clarinetto staccato in mi minore, timpani a fine frase."""
    e = 0.16
    EM, AM, B7, C = [64, 67, 71], [69, 72, 76], [71, 75, 78], [72, 76, 79]
    roots = {id(EM): 40, id(AM): 45, id(B7): 47, id(C): 48}
    chords = [EM, EM, AM, B7, EM, C, AM, B7] * 4
    mel = [
        [76, 0, 79, 0, 78, 76, 75, 0], [76, 0, 71, 0, 67, 0, 71, 0], [72, 0, 76, 0, 81, 79, 76, 0], [75, 0, 78, 0, 81, 0, 78, 75],
        [76, 0, 79, 0, 83, 81, 79, 0], [79, 0, 76, 0, 72, 0, 76, 79], [81, 0, 76, 0, 72, 74, 76, 0], [75, 76, 78, 79, 81, 79, 78, 75],
    ]
    mel = mel + [[n + 12 if n and n < 82 else n for n in bar] for bar in mel] + mel + [[0] * 8] * 7 + [[71, 72, 73, 74, 75, 76, 77, 78]]
    bars = len(chords)
    total = bars * 8 * e
    buf = np.zeros((int(total * 2 * SR) + SR, 2))
    for rep in range(2):
        for k in range(bars):
            ch = chords[k]
            t0 = rep * total + k * 8 * e
            root = roots[id(ch)]
            for j in range(8):
                tt = t0 + j * e
                add(buf, pan(pluck(hz(root - 12 + [0, 12, 7, 12][j % 4]), e * 0.8, 0.3, 0.985, 0.7), -0.1), tt)
                add(buf, pan(tick(0.18 if j % 2 == 0 else 0.1, 1900 if j % 2 == 0 else 2500), 0.6), tt)
                if j % 4 == 0:
                    add(buf, pan(kick(0.55), 0.0), tt)
                if j % 4 == 2:
                    add(buf, pan(snare(0.15), 0.1), tt)
                m = mel[k][j]
                if m:
                    n = int(e * 0.6 * SR)
                    cl = additive(hz(m), e * 0.6, harm=11, tilt=0.9, odd_only=True, vib=0.005) * env_ar(n, 0.01, 0.04) * 0.3
                    add(buf, pan(lp(cl, 4000), 0.2), tt)
            add(buf, pan(strings_trem([n - 12 for n in ch], 8 * e, 0.07 if k < 16 else 0.11), -0.45), t0)
    buf = reverb(buf, 0.9, 0.14)
    s = int(total * SR)
    return buf[s:2 * s]


def musica_aldila():
    """Paradiso da ufficio: arpa, coro di 'aaah', campanelline. In fa maggiore, serenissimo."""
    bar = 2.4
    prog = [[53, 57, 60, 65], [50, 57, 62, 65], [46, 58, 62, 65], [48, 55, 60, 64]] * 3
    bells = [[81, 0, 79, 77], [74, 0, 77, 0], [74, 72, 70, 0], [72, 0, 0, 0],
             [81, 0, 84, 81], [79, 0, 77, 0], [74, 77, 82, 0], [79, 0, 76, 0],
             [77, 0, 81, 0], [86, 0, 84, 81], [82, 81, 79, 77], [76, 0, 72, 0]]
    total = len(prog) * bar
    buf = np.zeros((int(total * 2 * SR) + 2 * SR, 2))
    for rep in range(2):
        for k, ch in enumerate(prog):
            t0 = rep * total + k * bar
            arp = [ch[0], ch[1] + 12, ch[2] + 12, ch[3] + 12, ch[2] + 24, ch[3] + 12, ch[2] + 12, ch[1] + 12]
            for j, m in enumerate(arp):
                add(buf, pan(arpa(m, 1.4, 0.22), -0.4 + 0.1 * j), t0 + j * bar / 8)
            add(buf, pan(coro_pad([n + 12 for n in ch[1:]], bar * 1.1, 0.5, k), 0.0), t0)
            for j, m in enumerate(bells[k]):
                if m:
                    add(buf, pan(vibrafono(hz(m + 12), 1.2, 0.08), 0.45), t0 + j * bar / 4)
    buf = reverb(buf, 2.5, 0.35, 6000)
    s = int(total * SR)
    return buf[s:2 * s]


# ---------------------------------------------------------------- ambienti (loop)

def vento(secs=20.0):
    n = int((secs + 1) * SR)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for c in range(2):
        x = rng.uniform(-1, 1, n)
        g = 0.55 + 0.45 * np.sin(2 * np.pi * t / 5.3 + c) * np.sin(2 * np.pi * t / 2.1 + 0.5 * c)
        low = lp(x, 400) * 1.2
        m = 0.5 + 0.5 * np.sin(2 * np.pi * t / 4.0 + c)
        whistle = (bp(x, 700, 1100) * m + bp(x, 1200, 1800) * (1 - m)) * 0.5
        out[:, c] = (low + whistle * g) * g
    return out


def chiesa(secs=24.0):
    n = int((secs + 1) * SR)
    r = np.random.default_rng(77)
    tone = lp(r.uniform(-1, 1, n), 150, 2) * 0.6
    buf = np.stack([tone, np.roll(tone, 777)], 1)
    tt = 1.0
    while tt < secs - 1:
        kind = r.random()
        p = r.uniform(-0.9, 0.9)
        if kind < 0.45:          # colpo di tosse
            for k in range(r.integers(1, 3)):
                d = 0.18
                m = int(d * SR)
                x = bp(r.uniform(-1, 1, m), 300, 2500) * np.exp(-np.arange(m) / SR * 14) * 0.5
                add(buf, pan(x, p), tt + k * 0.3)
        elif kind < 0.75:        # panca che scricchiola
            m = int(0.4 * SR)
            ts = np.arange(m) / SR
            x = np.sin(2 * np.pi * np.cumsum(180 + 90 * np.sin(2 * np.pi * 3 * ts)) / SR) * (np.sin(2 * np.pi * 31 * ts) > 0.3) * np.exp(-ts * 5) * 0.12
            add(buf, pan(bp(x, 150, 2000), p), tt)
        else:                    # bisbiglio
            m = int(1.2 * SR)
            x = bp(r.uniform(-1, 1, m), 2500, 6000) * np.abs(np.sin(np.linspace(0, 9 * np.pi, m))) * 0.05
            add(buf, pan(x, p), tt)
        tt += r.uniform(1.5, 4.0)
    return reverb(buf, 3.0, 0.5, 3000)


def motore(secs=4.0):
    """Motore dell'utilitaria: 32 Hz esatti, cosi' 4 secondi fanno un loop perfetto."""
    n = int(secs * SR)
    t = np.arange(n) / SR
    f = 32.0
    y = np.zeros(n)
    for k in range(1, 14):
        y += np.sin(2 * np.pi * f * k * t + k * 0.7) / k ** 0.9 * (1.3 if k in (2, 4) else 1.0)
    puls = 0.5 + 0.5 * np.sin(2 * np.pi * f * 2 * t) ** 8
    nz = np.roll(bp(np.tile(rng.uniform(-1, 1, n // 4 + 1), 4)[:n], 80, 900), 0) * puls * 0.4
    y = lp(y * 0.4 + nz, 1200)
    return np.stack([y, y], 1)


def coro(secs=16.0):
    prog = [[65, 69, 72], [62, 69, 74], [70, 74, 77], [67, 72, 76]]
    d = secs / 4
    buf = np.zeros((int((secs + 2) * SR), 2))
    for i, ch in enumerate(prog + prog[:1]):
        add(buf, pan(coro_pad(ch, d + 1.2, 0.5, 20 + i), (i % 2) * 0.4 - 0.2), i * d - 0.3 if i else 0)
    return reverb(buf, 3.0, 0.5)


# ---------------------------------------------------------------- effetti

def aquila():
    """Il grido dell'aquila: fischio stridulo che scende, due volte."""
    out = np.zeros(int(1.4 * SR))
    for k, (t0, d) in enumerate([(0.0, 0.5), (0.6, 0.7)]):
        n = int(d * SR)
        u = np.arange(n) / n
        f = 2600 + 1400 * (1 - u) ** 2 * (1 + 0.15 * np.sin(2 * np.pi * 34 * u))
        y = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(2 * np.pi * 2 * np.cumsum(f) / SR)
        y += bp(rng.uniform(-1, 1, n), 2000, 6000) * 0.4
        add(out, y * np.sin(np.pi * u) ** 0.6 * (0.8 if k else 1.0), t0)
    return reverb(out, 1.6, 0.4)


def caduta():
    """Fischio di caduta da cartone animato, che scende per due secondi."""
    n = int(2.4 * SR)
    u = np.arange(n) / n
    f = 2200 * (1 - u * 0.75)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.6 + 0.4 * u)
    wind = bp(rng.uniform(-1, 1, n), 300, 1800) * u * 0.6
    return reverb(y * env_ar(n, 0.05, 0.3) * 0.7 + wind, 1.0, 0.2)


def ding():
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * 1318 * t) * np.exp(-t * 6) + 0.6 * np.sin(2 * np.pi * 1760 * t) * np.exp(-t * 8) * (t > 0.09)
    return y * 0.6


def scricchiolio():
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    f = 120 + 60 * np.sin(2 * np.pi * 0.8 * t)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * (np.sin(2 * np.pi * 23 * t) > 0.2) * np.exp(-t * 1.6)
    return reverb(bp(y, 100, 2500) * 0.8, 2.0, 0.35)


def suoneria():
    """Suoneria 'reggaeton' dalla borsa della nonna: dembow e synth plasticoso, a volume altissimo."""
    e = 0.13
    out = np.zeros(int(3.2 * SR))
    mel = [76, 0, 76, 79, 0, 76, 74, 72, 74, 0, 74, 76, 0, 74, 72, 69]
    for k in range(24):
        tt = k * e
        if k % 8 in (0, 4):
            add(out, kick(0.6), tt)
        if k % 8 in (3, 6):
            add(out, snare(0.25), tt)
        m = mel[k % 16]
        if m:
            nn = int(e * 0.8 * SR)
            sq = np.sign(np.sin(2 * np.pi * hz(m) * np.arange(nn) / SR)) * env_ar(nn, 0.003, 0.02) * 0.25
            add(out, lp(sq, 3000), tt)
    return bp(out, 300, 5000)   # da altoparlantino del telefono


def organo_cartone():
    """L'organista sbaglia spartito: marcetta saltellante da cartone animato (originale)."""
    e = 0.15
    mel = [72, 76, 79, 84, 0, 79, 81, 79, 76, 0, 72, 74, 76, 74, 72, 0, 67, 71, 74, 77, 0, 76, 74, 71, 72, 0, 0, 0]
    out = np.zeros(int((len(mel) * e + 1.5) * SR))
    for k, m in enumerate(mel):
        if m:
            add(out, organo([m, m - 12], e * 0.9, 0.5, 0.01), k * e)
        if k % 2 == 0:
            add(out, organo([48 if (k // 8) % 2 == 0 else 43], e * 0.8, 0.35, 0.01), k * e)
    return reverb(out, 2.5, 0.35, 3500)


def applausi():
    n = int(2.6 * SR)
    out = np.zeros(n)
    r = np.random.default_rng(5)
    for k in range(700):
        tt = r.uniform(0, 2.3) * (1 - r.uniform(0, 0.3) * 0)
        m = int(0.02 * SR)
        c = bp(r.uniform(-1, 1, m), r.uniform(800, 2500), 6000) * np.exp(-np.arange(m) / SR * 220) * r.uniform(0.2, 0.5)
        add(out, c, tt)
    t = np.arange(n) / SR
    return reverb(out * np.minimum(1, t / 0.3) * np.clip((2.6 - t) / 0.8, 0, 1), 1.5, 0.3)


def pfff():
    """Risata trattenuta che scappa dal naso: 'pff' + mezzo sghignazzo."""
    out = np.zeros(int(1.0 * SR))
    for k, t0 in enumerate([0.0, 0.22, 0.36]):
        n = int(0.16 * SR)
        x = bp(rng.uniform(-1, 1, n), 500, 4000) * np.exp(-np.arange(n) / SR * 18) * (1.0 if k == 0 else 0.6)
        add(out, x, t0)
    for k in range(3):
        add(out, syllable(210 - k * 12, 0.09, "wah", lambda u: 1 + 0.1 * u, 1.0, 4000, 0.3) * 0.5, 0.5 + k * 0.13)
    return out


def risata():
    out = np.zeros(int(2.2 * SR))
    for k in range(11):
        f0 = 240 - k * 6 + rng.uniform(-10, 10)
        add(out, syllable(f0, 0.11, "wah", lambda u: 1.15 - 0.3 * u, 1.0, 5000, 0.25), k * 0.17)
    return reverb(out, 1.2, 0.3)


def mic(on):
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    f = 900 if on else 600
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 30) + (np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-(t - 0.05).clip(0) * 30) * (t > 0.05) if on else 0)
    return y * 0.5


def capo(seed):
    """Il capo che parla dal portatile: voce maschile bassa, impostata, 'gne gne' aziendale."""
    r = np.random.default_rng(seed)
    parts = []
    for i in range(int(r.integers(9, 14))):
        d = r.uniform(0.09, 0.17)
        f0 = 120 * r.uniform(0.9, 1.15)
        parts.append(syllable(f0, d, "wah" if r.random() < 0.6 else "gne", lambda u, a=r.uniform(-0.1, 0.1): 1 + a * u, 0.9, 3500, 0.03))
        parts.append(np.zeros(int(r.uniform(0.01, 0.05) * SR)))
    y = np.concatenate(parts)
    return bp(y, 250, 3800)   # audio da videochiamata


def errore_esame():
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    y = np.sign(np.sin(2 * np.pi * 180 * t)) * 0.3 + np.sign(np.sin(2 * np.pi * 186 * t)) * 0.3
    return lp(y, 2500) * env_ar(n, 0.005, 0.05)


def quack():
    out = np.zeros(int(0.7 * SR))
    for k in range(2):
        n = int(0.16 * SR)
        y = syllable(420, 0.16, "wah", lambda u: 1.1 - 0.35 * u, 1.3, 4000, 0.4)
        y = np.tanh(y / (np.max(np.abs(y)) + 1e-9) * 3) * 0.5
        add(out, bp(y, 500, 3500), k * 0.24)
    return out


def campanello():
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    y = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * dcy) * a for f, dcy, a in ((2100, 3.0, 0.6), (5300, 6.0, 0.25), (3150, 4.5, 0.3)))
    return y * env_ar(n, 0.001, 0.05)


def timbro():
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(150 * np.exp(-t * 30) + 60) / SR) * np.exp(-t * 25)
    slap = bp(rng.uniform(-1, 1, n), 600, 5000) * np.exp(-t * 60) * 0.6
    return reverb(thud + slap, 0.4, 0.15)


def tuono():
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    x = rng.uniform(-1, 1, n)
    crack = bp(x, 1000, 7000) * np.exp(-t * 12) * 0.6
    rumble = lp(x, 160, 2) * (np.exp(-t * 1.1) * (0.7 + 0.3 * np.sin(2 * np.pi * 3 * t))) * 3.0
    return reverb(crack + rumble, 2.5, 0.4, 2000)


def coro_decreto():
    out = np.zeros(int(3.0 * SR))
    add(out, coro_pad([65, 69, 72, 77], 2.6, 0.6, 99), 0.0)
    return reverb(out, 2.5, 0.4)


if __name__ == "__main__":
    import sys
    if len(sys.argv) < 2:
        save_ogg("musica_funambolo", musica_funambolo()); print("ok musica_funambolo")
        save_ogg("musica_funerale", musica_funerale()); print("ok musica_funerale")
        save_ogg("musica_call", musica_call()); print("ok musica_call")
        save_ogg("musica_patente", musica_patente()); print("ok musica_patente")
    if len(sys.argv) < 2 or sys.argv[1] == "aldila":
        save_ogg("musica_aldila", musica_aldila()); print("ok musica_aldila")
    save_loop("vento", vento(), 20.0)
    save_loop("chiesa", chiesa(), 24.0)
    save_ogg("motore", motore()); print("ok motore")
    save_loop("coro", coro(), 16.0)
    fx = {
        "aquila": aquila, "caduta": caduta, "ding": ding, "scricchiolio": scricchiolio, "suoneria": suoneria,
        "organo_cartone": organo_cartone, "applausi": applausi, "pfff": pfff, "risata": risata,
        "mic_on": lambda: mic(True), "mic_off": lambda: mic(False),
        "capo_parla_1": lambda: capo(1), "capo_parla_2": lambda: capo(2), "capo_parla_3": lambda: capo(3),
        "errore_esame": errore_esame, "quack": quack, "campanello": campanello, "timbro": timbro,
        "tuono": tuono, "coro_decreto": coro_decreto,
    }
    for name, fn in fx.items():
        save_wav(name, fn())
    print("ok effetti livelli 6-10")
