#!/usr/bin/env python3
"""Audio dei livelli 12-15 (IL DENTISTA e LA DIVINA CHIAMATA). Tutto sintetizzato, melodie originali.
  musica_dentista.ogg     bossa da studio dentistico, troppo allegra per quello che succede
  trapano.ogg             il trapano del dentista (loop): fischio acuto modulato + motorino
  aspiratore.ogg          la cannuccia che aspira (loop): soffio gorgogliante
  nervo.wav               la scossa del nervo (zing elettrico)
  musica_inferno.ogg      discesa all'inferno: tamburi, organo basso, riff di tritoni
  musica_purgatorio.ogg   la montagna: arpa in arpeggi, coro sommesso, tempo lento (per pensare)
  musica_paradiso.ogg     i cieli: coro, campane, archi che salgono
  fiammella.wav           raccogli un lumino
  bruciatura.wav          ti scotti (sfrigolio)
  arpa_giusto.wav         risposta giusta all'angelo (glissando d'arpa)
  scivolone.wav           risposta sbagliata: scivoli giu' per la cornice
  campana_cielo.wav       passi un cielo del paradiso
  abbraccio.wav           il finale (accordo grande che si apre)
Uso: python3 tools/audio_livelli12_15.py
"""
import numpy as np
import genera_audio as A
from genera_audio import SR, hz, env_ar, bp, lp, hp, add, reverb, pluck, additive, kick, tick
from genera_audio import save_wav, save_ogg, epiano, vibrafono, spazzola, snare, strings_trem
from audio_livelli6_10 import loopify

rng = np.random.default_rng(1215)


def st(L, R):
    return np.stack([L, R], axis=1)


# ---------------------------------------------------------------- 12: dentista

def musica_dentista():
    """Bossa nova da sala d'attesa, accordi maj7 e un fischietto: allegra e fuori luogo."""
    beat = 60.0 / 128.0
    bar = beat * 4
    prog = [[60, 64, 67, 71], [57, 60, 64, 67], [62, 65, 69, 72], [55, 59, 62, 65],
            [60, 64, 67, 71], [53, 57, 60, 64], [62, 65, 69, 72], [55, 59, 62, 65]]
    roots = [36, 33, 38, 31, 36, 29, 38, 31]
    mel = [[76, None, 74, 76, 79, None, 76, None], [72, None, None, 71, 72, None, None, None],
           [74, None, 72, 74, 77, None, 74, None], [71, None, None, 69, 67, None, None, None],
           [76, None, 79, 81, 79, None, 76, 74], [72, None, 69, None, 72, None, None, None],
           [74, 76, 77, None, 76, 74, 72, None], [71, None, None, None, None, None, None, None]]
    reps = 2
    n = int((bar * 8 * reps + 2.0) * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    for rep in range(reps):
        for b, ch in enumerate(prog):
            t0 = (rep * 8 + b) * bar
            r = roots[b]
            for off, m in [(0.0, r), (1.5, r + 7), (2.0, r + 12), (3.5, r + 7)]:
                s = pluck(hz(m), 0.5, 0.3, 0.993, 0.5)
                add(L, s, t0 + off * beat)
                add(R, s * 0.9, t0 + off * beat)
            # comping del pianoforte elettrico sui sincopi della bossa
            for off in [0.0, 1.5, 2.5, 3.5]:
                for m in ch:
                    e = epiano(hz(m), 0.45, 0.07)
                    add(L, e * 0.9, t0 + off * beat)
                    add(R, e * 0.7, t0 + off * beat)
            for k in range(8):
                sp = spazzola(0.05 if k % 2 else 0.08)
                add(R if k % 2 else L, sp, t0 + k * beat * 0.5)
            add(L, tick(0.06, 3200), t0 + 1.0 * beat)
            add(R, tick(0.06, 3200), t0 + 3.0 * beat)
            # il fischietto (melodia) con un po' di vibrato, nella seconda ripresa il vibrafono
            for k, m in enumerate(mel[b]):
                if m is None:
                    continue
                d = beat * 0.5 * (2 if k + 1 < 8 and mel[b][k + 1] is None else 1)
                if rep == 0:
                    w = additive(hz(m + 12), d, harm=2, tilt=3.0, vib=0.012, vib_rate=6.0) * env_ar(int(d * SR), 0.03, 0.06) * 0.1
                else:
                    w = vibrafono(hz(m), d + 0.4, 0.16)
                add(L, w * 0.7, t0 + k * beat * 0.5)
                add(R, w, t0 + k * beat * 0.5)
    L = reverb(L, 1.0, 0.16)
    R = reverb(R, 1.1, 0.16)
    secs = bar * 8 * reps
    return loopify(st(L, R), secs, 0.6)


def trapano():
    secs = 6.0
    n = int((secs + 0.8) * SR)
    t = np.arange(n) / SR
    f = 3800 + 260 * np.sin(2 * np.pi * 0.7 * t) + 90 * np.sin(2 * np.pi * 7.3 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    whine = np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.2 * np.sin(3.01 * ph)
    whine *= 0.8 + 0.2 * np.sin(2 * np.pi * 31 * t)
    motor = bp(rng.uniform(-1, 1, n), 300, 1200) * 0.5 + np.sin(2 * np.pi * 240 * t) * 0.2
    air = bp(rng.uniform(-1, 1, n), 5000, 12000) * 0.25
    y = whine * 0.32 + motor * 0.4 + air
    return loopify(y, secs, 0.5)


def aspiratore():
    secs = 5.0
    n = int((secs + 0.8) * SR)
    t = np.arange(n) / SR
    y = bp(rng.uniform(-1, 1, n), 400, 3000) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.9 * t))
    # gorgoglii
    for k in range(26):
        at = rng.uniform(0, secs)
        m = int(0.08 * SR)
        tt = np.arange(m) / SR
        g = np.sin(2 * np.pi * rng.uniform(180, 420) * tt * (1 + tt * 6)) * np.exp(-tt * 40) * 0.6
        add(y, g, at)
    return loopify(y, secs, 0.5)


def nervo():
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    f = 2400 * np.exp(-t * 2.5) + 500
    y = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.3
    y += bp(rng.uniform(-1, 1, n), 2000, 9000) * (np.sin(2 * np.pi * 60 * t) > 0.2) * 0.6
    y *= np.exp(-t * 4.5) * env_ar(n, 0.002, 0.08)
    return hp(y, 300)


# ---------------------------------------------------------------- 13: inferno

def musica_inferno():
    beat = 60.0 / 138.0
    bar = beat * 4
    bars = 16
    n = int((bar * bars + 2.5) * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    # riff: re, la bemolle (tritono), do, re bemolle
    riff = [38, 38, 44, 38, 43, 38, 44, 37]
    for b in range(bars):
        t0 = b * bar
        up = 0 if b < 8 else (3 if b % 4 < 2 else 0)
        # tamburi da guerra
        for k in range(8):
            if k in (0, 3, 4, 6):
                add(L, kick(0.7), t0 + k * beat * 0.5)
                add(R, kick(0.7), t0 + k * beat * 0.5)
        sn = snare(0.25)
        add(L, sn, t0 + 1.0 * beat)
        add(R, sn, t0 + 3.0 * beat)
        if b % 2 == 1:
            for k in range(4):
                add(R, snare(0.1), t0 + 3.0 * beat + k * beat * 0.25)
        # basso distorto sul riff
        for k, m in enumerate(riff):
            d = beat * 0.5
            s = additive(hz(m + up), d, harm=18, tilt=0.8) * env_ar(int(d * SR), 0.005, 0.05)
            s = np.tanh(s * 2.5) * 0.22
            add(L, s, t0 + k * d)
            add(R, s * 0.9, t0 + k * d)
        # organo: accordo cupo tenuto (re minore con sesta bemolle)
        ch = [50, 53, 58] if b % 4 < 2 else [49, 53, 56]
        org = sum(additive(hz(m + up), bar, harm=10, tilt=1.0) for m in ch) * env_ar(int(bar * SR), 0.2, 0.3) * 0.05
        add(L, org, t0)
        add(R, org, t0)
        # urla di coro nelle battute 8-15
        if b >= 8 and b % 2 == 0:
            for m in [62, 65, 68]:
                c = additive(hz(m), bar * 1.8, harm=8, tilt=1.6, vib=0.012) * env_ar(int(bar * 1.8 * SR), 0.3, 0.6)
                c = bp(c, 400, 2800) * 0.05
                add(L, c, t0)
                add(R, c, t0)
    L = reverb(L, 1.4, 0.2)
    R = reverb(R, 1.5, 0.2)
    return loopify(st(L, R), bar * bars, 0.8)


def fiammella():
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for k, m in enumerate([79, 84, 88]):
        s = vibrafono(hz(m), 0.35, 0.3)
        add(y, s, k * 0.05)
    y += bp(rng.uniform(-1, 1, n), 1500, 6000) * np.exp(-t * 18) * 0.2
    return y


def bruciatura():
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    y = hp(rng.uniform(-1, 1, n), 2500) * np.exp(-t * 3.5) * (0.6 + 0.4 * (rng.uniform(0, 1, n) > 0.92))
    y += np.sin(2 * np.pi * 110 * t * (1 - t * 0.4)) * np.exp(-t * 7) * 0.6
    return y * env_ar(n, 0.002, 0.15)


# ---------------------------------------------------------------- 14: purgatorio

def arpa(f, dur, amp=0.25):
    return pluck(f, dur, 0.6, 0.998, amp)


def musica_purgatorio():
    beat = 60.0 / 76.0
    bar = beat * 4
    prog = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62],
            [57, 60, 64], [50, 53, 57], [52, 56, 59], [52, 56, 59]]
    bars = len(prog) * 2
    n = int((bar * bars + 3.0) * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    for b in range(bars):
        ch = prog[b % len(prog)]
        t0 = b * bar
        # arpa che sale e scende
        seq = ch + [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[1] + 12, ch[0] + 12]
        for k, m in enumerate(seq):
            s = arpa(hz(m), 1.6, 0.22)
            add(L if k % 2 else R, s, t0 + k * beat * 0.5)
        # coro a bocca chiusa
        for m in ch:
            c = additive(hz(m), bar + 0.6, harm=6, tilt=1.8, vib=0.006) * env_ar(int((bar + 0.6) * SR), 0.6, 0.6)
            c = lp(c, 1800) * 0.06
            add(L, c, t0)
            add(R, c, t0)
        # basso lungo
        bs = additive(hz(ch[0] - 24), bar, harm=4, tilt=2.0) * env_ar(int(bar * SR), 0.2, 0.4) * 0.15
        add(L, bs, t0)
        add(R, bs, t0)
        # un tic d'orologio lento: il tempo per pensare passa
        for k in range(4):
            add(R if k % 2 else L, tick(0.05, 2200), t0 + k * beat)
    L = reverb(L, 2.2, 0.3)
    R = reverb(R, 2.4, 0.3)
    return loopify(st(L, R), bar * bars, 1.0)


def arpa_giusto():
    y = np.zeros(int(1.6 * SR))
    for k, m in enumerate([60, 64, 67, 72, 76, 79, 84]):
        add(y, arpa(hz(m), 1.2, 0.3), k * 0.045)
    return reverb(y, 1.2, 0.25)


def scivolone():
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    f = 900 * np.exp(-t * 2.2) + 80
    y = additive(1.0, 0.01) if False else np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5
    y += bp(rng.uniform(-1, 1, n), 300, 1800) * 0.5 * np.exp(-t * 1.5)
    y *= env_ar(n, 0.01, 0.2)
    add(y, kick(0.6)[:int(0.2 * SR)], 0.85)
    return y


# ---------------------------------------------------------------- 15: paradiso

def campana(f, dur=3.0, amp=0.3):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for r, a, d in [(0.5, 0.5, 1.2), (1.0, 1.0, 2.0), (1.19, 0.6, 2.8), (1.5, 0.4, 3.5), (2.0, 0.5, 4.0), (2.74, 0.25, 6.0), (3.76, 0.15, 8.0)]:
        y += np.sin(2 * np.pi * f * r * t) * a * np.exp(-t * d)
    return y * env_ar(n, 0.002, 0.2) * amp


def musica_paradiso():
    beat = 60.0 / 96.0
    bar = beat * 4
    prog = [[60, 64, 67], [65, 69, 72], [57, 60, 64], [67, 71, 74],
            [60, 64, 67], [65, 69, 72], [62, 65, 69], [67, 71, 74, 77]]
    bars = len(prog) * 2
    n = int((bar * bars + 3.0) * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    mel = [72, 74, 76, 79, 77, 76, 74, 79, 81, 79, 76, 72, 74, 76, 77, 79]
    for b in range(bars):
        ch = prog[b % len(prog)]
        t0 = b * bar
        for m in ch:
            c = additive(hz(m + 12), bar + 0.8, harm=7, tilt=1.5, vib=0.007) * env_ar(int((bar + 0.8) * SR), 0.4, 0.8)
            c = lp(c, 3000) * 0.06
            add(L, c, t0)
            add(R, c, t0)
        s = strings_trem([m for m in ch], bar, 0.18)
        add(L, s * 0.8, t0)
        add(R, s, t0)
        bs = additive(hz(ch[0] - 24), bar, harm=5, tilt=2.0) * env_ar(int(bar * SR), 0.1, 0.4) * 0.14
        add(L, bs, t0)
        add(R, bs, t0)
        # campane in alto sulla melodia, timpano piano
        cb = campana(hz(mel[b]), 2.5, 0.12)
        add(L, cb * 0.8, t0)
        add(R, cb, t0 + 0.02)
        cb2 = campana(hz(mel[b] + 7), 2.0, 0.06)
        add(R, cb2, t0 + beat * 2)
        if b % 2 == 0:
            add(L, kick(0.25), t0)
            add(R, kick(0.25), t0)
        for k in range(8):
            add(R if k % 2 else L, A.tamb(0.03), t0 + k * beat * 0.5)
    L = reverb(L, 2.8, 0.32)
    R = reverb(R, 3.0, 0.32)
    return loopify(st(L, R), bar * bars, 1.0)


def campana_cielo():
    y = np.zeros(int(3.2 * SR))
    add(y, campana(hz(72), 3.0, 0.5), 0)
    add(y, campana(hz(79), 2.8, 0.3), 0.12)
    return reverb(y, 1.6, 0.25)


def abbraccio():
    dur = 6.0
    n = int(dur * SR)
    y = np.zeros(n)
    for m in [48, 55, 60, 64, 67, 72, 76, 79]:
        s = additive(hz(m), dur, harm=8, tilt=1.4, vib=0.005) * env_ar(n, 1.2, 2.2) * 0.08
        add(y, lp(s, 4000), 0)
    for k, m in enumerate([72, 76, 79, 84]):
        add(y, campana(hz(m), 3.0, 0.15), 0.6 + k * 0.4)
    return reverb(y, 2.5, 0.3)


if __name__ == "__main__":
    save_ogg("musica_dentista", musica_dentista()); print("ok musica_dentista")
    save_ogg("trapano", trapano()); save_ogg("aspiratore", aspiratore()); print("ok loop dentista")
    save_wav("nervo", nervo())
    save_ogg("musica_inferno", musica_inferno()); print("ok musica_inferno")
    save_ogg("musica_purgatorio", musica_purgatorio()); print("ok musica_purgatorio")
    save_ogg("musica_paradiso", musica_paradiso()); print("ok musica_paradiso")
    for name, fn in {"fiammella": fiammella, "bruciatura": bruciatura, "arpa_giusto": arpa_giusto, "scivolone": scivolone,
                     "campana_cielo": campana_cielo, "abbraccio": abbraccio}.items():
        save_wav(name, fn())
    print("ok effetti 12-15")
