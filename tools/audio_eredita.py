#!/usr/bin/env python3
"""Audio del livello 10 (boss: L'EREDITA', la zia Carmela). Tutto sintetizzato, melodie originali.
  musica_eredita.ogg  tango drammatico (fisarmonica, violino, contrabbasso pizzicato, colpi di cassa)
  cassa.wav           registratore di cassa (oggetto messo nel baule)
  borsettata.wav      colpo di borsetta
  miao.wav            il gatto (fa parte dell'eredita')
  vetro.wav           bomboniera che si rompe
  zia_ride.wav        risata della zia (cartone, voce bassa)
Uso: python3 tools/audio_eredita.py
"""
import numpy as np
import genera_audio as A
from genera_audio import SR, hz, env_ar, bp, lp, hp, add, reverb, pan, pluck, additive, accordion, kick, tick
from genera_audio import syllable, save_wav, save_ogg, violin, snare
from audio_livelli6_10 import loopify

rng = np.random.default_rng(1010)

DM, A7, GM, BB, E7 = [62, 65, 69], [61, 64, 67, 69], [62, 67, 70], [62, 65, 70], [59, 62, 64, 68]
PROG = [DM, DM, A7, A7, DM, DM, GM, A7,
        BB, GM, DM, A7, DM, GM, A7, DM]
BASS = {id(DM): 38, id(A7): 33, id(GM): 43, id(BB): 46, id(E7): 40}
# melodia del violino (una nota per mezzo tempo, None = pausa), 16 battute
MEL = [
    [74, None, 73, 74, 77, None, 76, 74], [73, None, None, None, 69, None, None, None],
    [76, None, 75, 76, 79, None, 77, 76], [73, None, None, None, 69, 70, 71, 73],
    [74, None, 73, 74, 81, None, 79, 77], [77, 76, 74, None, 74, None, None, None],
    [79, None, 77, 79, 82, None, 81, 79], [76, None, None, 73, 76, 79, 81, 82],
    [82, None, 81, 79, 77, None, 76, 74], [79, None, 77, 76, 74, None, 70, 74],
    [77, None, None, 76, 74, None, 69, None], [73, None, 74, 76, 77, 76, 74, 73],
    [74, None, 73, 74, 77, None, 74, 77], [79, None, 81, 82, 79, None, 77, 76],
    [76, 77, 79, 81, 82, None, 81, 79], [74, None, None, None, None, None, None, None],
]


def musica_eredita():
    beat = 60.0 / 116.0
    bar = beat * 4
    n = int((bar * 16 + 2.0) * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    for b, ch in enumerate(PROG):
        t0 = b * bar
        root = BASS[id(ch)]
        # contrabbasso: ritmo di habanera (1, 2 e mezzo puntato, 3, 4)
        for off, m in [(0.0, root), (1.5, root + 7), (2.0, root + 12), (3.0, root + 7)]:
            s = pluck(hz(m), 0.6, 0.35, 0.993, 0.55)
            add(L, s, t0 + off * beat)
            add(R, s * 0.9, t0 + off * beat)
        # fisarmonica: accordi staccati e marcati (il "tchak" del tango)
        for off, ln, amp in [(0.0, 0.32, 0.34), (1.0, 0.18, 0.22), (1.5, 0.18, 0.26), (2.0, 0.32, 0.3), (3.0, 0.18, 0.22), (3.5, 0.18, 0.2)]:
            a = accordion([m - 12 for m in ch], ln * beat * 2, amp)
            add(L, a * 0.8, t0 + off * beat)
            add(R, a, t0 + off * beat)
        # cassa e spazzolata sul battere, colpo forte a fine giro
        add(L, kick(0.45), t0)
        add(R, kick(0.45), t0)
        sn = snare(0.12)
        add(R, sn, t0 + 1.5 * beat)
        add(L, sn * 0.7, t0 + 3.0 * beat)
        # violino: melodia drammatica, legato con le note lunghe
        notes = MEL[b]
        i = 0
        while i < 8:
            m = notes[i]
            if m is None:
                i += 1
                continue
            ln = 1
            while i + ln < 8 and notes[i + ln] is None:
                ln += 1
            d = ln * beat * 0.5
            v = violin(m, d * 0.98, 0.22, vib=0.008 if ln > 1 else 0.004, att=0.03 if ln == 1 else 0.07)
            add(L, v, t0 + i * beat * 0.5)
            add(R, v * 0.75, t0 + i * beat * 0.5)
            i += ln
    x = np.stack([L, R], axis=1)
    x = reverb(x, 1.4, 0.16, 4500)
    return loopify(x, bar * 16, 0.6)


def cassa():
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    # meccanica: due "clack" e il cassetto che scivola
    for k, at in enumerate([0.0, 0.07]):
        c = bp(rng.uniform(-1, 1, int(0.04 * SR)), 1500, 6000) * np.exp(-np.linspace(0, 8, int(0.04 * SR)))
        add(y, c * 0.7, at)
    slide = bp(rng.uniform(-1, 1, int(0.25 * SR)), 300, 2500) * np.linspace(1, 0, int(0.25 * SR)) * 0.25
    add(y, slide, 0.1)
    # campanello: "ka-ching"
    bell = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in [(2093, 4.0), (2637, 5.0), (3136, 6.0), (4186, 8.0)])
    bell = np.concatenate([np.zeros(int(0.16 * SR)), bell[:n - int(0.16 * SR)]])
    return y + bell * 0.25


def borsettata():
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(90 + 140 * np.exp(-t * 40)) / SR) * np.exp(-t * 18)
    leather = bp(rng.uniform(-1, 1, n), 600, 3500) * np.exp(-t * 30)
    jingle = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * 14) for f in (3300, 4100, 5200)) * 0.08   # le chiavi dentro
    return thud * 0.9 + leather * 0.6 + jingle


def miao():
    dur = 0.75
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = 520 + 260 * np.sin(np.pi * np.clip(t / dur, 0, 1)) - 120 * (t / dur)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    y = sum(np.sin(ph * k) / k ** 1.1 for k in range(1, 12))
    y = bp(y, 700, 1900, 2) * 0.8 + bp(y, 2400, 3400, 2) * 0.35
    return y * env_ar(n, 0.04, 0.2) * 0.6


def vetro():
    n = int(1.0 * SR)
    t = np.arange(n) / SR
    y = bp(rng.uniform(-1, 1, n), 2500, 11000) * np.exp(-t * 9) * 0.6
    for k in range(14):
        f = rng.uniform(2500, 7500)
        at = rng.uniform(0.0, 0.25)
        s = np.sin(2 * np.pi * f * t) * np.exp(-t * rng.uniform(15, 30)) * 0.12
        add(y, s[:int(0.5 * SR)], at)
    return y


def zia_ride():
    out = np.zeros(int(1.6 * SR))
    for i in range(5):
        s = syllable(170 - i * 6, 0.17, "wah", lambda u: 1.15 - 0.3 * u, fmul=0.82, breath=0.15)
        add(out, s * (1.0 - i * 0.1), i * 0.24)
    return reverb(out, 0.6, 0.12)


if __name__ == "__main__":
    save_ogg("musica_eredita", musica_eredita()); print("ok musica_eredita")
    for name, fn in {"cassa": cassa, "borsettata": borsettata, "miao": miao, "vetro": vetro, "zia_ride": zia_ride}.items():
        save_wav(name, fn())
    print("ok effetti eredita")
