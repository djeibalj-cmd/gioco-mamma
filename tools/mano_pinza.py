#!/usr/bin/env python3
"""Mano che impugna una pinza / tronchesi (per la scena della bomba nella scelta livelli).

Come si tiene davvero una pinza: i manici attraversano il palmo IN DIAGONALE, dalla piega tra
pollice e indice fino alla base del palmo dal lato del mignolo. Un manico appoggia sul palmo,
l'altro e' avvolto dalle dita; l'indice e' piu' aperto (vicino al perno), anulare e mignolo si
chiudono di piu' (piu' in basso). Il pollice si appoggia sopra. Il perno e le ganasce escono
dalla piega tra pollice e indice.

Qui: per ogni dito si cerca la piega delle tre falangi che lo avvolge attorno al manico nel
punto dove lo incrocia (senza entrarci dentro). Scrive MANO_PINZA in giulia_dati.gd e stampa le
costanti della presa da usare nel gioco (spazio della mano DESTRA: +Y dita, +Z palmo, pollice +X).
Uso: python3 tools/mano_pinza.py [anteprima]
"""
import os, sys, math, itertools
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import genera_giulia as G

# manici (spazio della mano destra)
A0 = np.array([-0.030, 0.012, 0.0225])     # manico sul palmo: estremita' verso il mignolo/polso
A1 = np.array([0.040, 0.086, 0.0225])      # ... e verso la piega pollice-indice
T = (A1 - A0) / np.linalg.norm(A1 - A0)    # direzione dei manici verso le ganasce
SEP = 0.021                                 # distanza tra i due manici (lungo +Z)
HR = 0.0075                                 # raggio di un manico
PIVOT = A1 + T * 0.02 + np.array([0, 0, SEP * 0.5])     # perno, appena oltre la piega pollice-indice
JAWS = 0.035                                # dal perno alla punta delle ganasce


def handle_b_at(x):
    """centro del manico avvolto dalle dita (B) alla coordinata x del dito"""
    s = (x - A0[0]) / T[0]
    return A0 + T * s + np.array([0, 0, SEP])


def finger_points(base, lens, curls, ang):
    d = np.array([math.sin(ang), math.cos(ang), 0.0])
    pts = [base.copy()]
    p = base.copy()
    tot = 0.0
    for L, cu in zip(lens, curls):
        tot += cu
        p = p + G.rotx(tot) @ d * L
        pts.append(p.copy())
    return pts


def fit_finger(k):
    bx, lens, rad = G.FINGERS[k]
    base = np.array([bx, 0.088 - (0.006 if k == 3 else 0.0), 0.0])
    ang = (k - 1.5) * 0.03 * -0.5
    c = handle_b_at(bx)
    R = HR + rad * 0.95                     # il dito tocca la superficie del manico
    best, best_c = 1e9, None
    grid1 = np.linspace(0.2, 2.2, 41)
    grid2 = np.linspace(0.3, 2.0, 35)
    grid3 = np.linspace(0.2, 1.3, 23)
    for c1 in grid1:
        for c2 in grid2:
            for c3 in grid3:
                pts = finger_points(base, lens, (c1, c2, c3), ang)
                # campiona lungo le falangi
                samp = []
                for a, b in zip(pts[:-1], pts[1:]):
                    for u in (0.25, 0.5, 0.75, 1.0):
                        samp.append(a + (b - a) * u)
                samp = np.array(samp)
                # distanza dall'asse del manico (retta per c con direzione T)
                rel = samp - c
                rel -= np.outer(rel @ T, T)
                dist = np.linalg.norm(rel, axis=1)
                inside = np.clip(R - dist, 0, None)
                # le ultime due falangi devono stare a contatto; nessuna parte dentro il manico o nel palmo
                err = ((dist[4:] - R) ** 2).sum() + 40 * (inside ** 2).sum()
                low = samp[:, 1] < 0.09            # sotto le nocche le dita non devono entrare nel palmo
                err += 40 * (np.clip(0.016 - samp[low, 2], 0, None) ** 2).sum()
                if err < best:
                    best, best_c = err, (c1, c2, c3)
    return best_c


def build_grip_hand(curls, thumb_curl=0.75):
    m = G.Mesh()
    m.merge(G.ellipsoid_mesh((0.0, 0.052, 0.0), (0.038, 0.05, 0.0135), NS=18, NR=12))
    m.merge(G.ellipsoid_mesh((0.0, 0.012, -0.001), (0.026, 0.02, 0.0125), NS=14, NR=8))
    for k, (bx, lens, rad) in enumerate(G.FINGERS):
        p = np.array([bx, 0.088 - (0.006 if k == 3 else 0.0), 0.0])
        ang = (k - 1.5) * 0.03 * -0.5
        d = np.array([math.sin(ang), math.cos(ang), 0.0])
        rr = rad
        tot = 0.0
        for j, L in enumerate(lens):
            tot += curls[k][j]
            dj = G.rotx(tot) @ d
            q = p + dj * L
            r_end = rr * 0.9
            m.merge(G.capsule_mesh(p, q, rr, r_end))
            p, rr = q, r_end
    # pollice: si appoggia sopra il manico avvolto dalle dita, verso il perno
    tb = np.array([0.03, 0.026, 0.006])
    td = np.array([0.55, 0.62, 0.5])
    td /= np.linalg.norm(td)
    m.merge(G.ellipsoid_mesh(tb + td * 0.012, (0.014, 0.022, 0.012), NS=12, NR=8))
    p = tb + td * 0.022
    for j, L in enumerate((0.032, 0.027)):
        bend = thumb_curl * (0.6 + 0.4 * j)
        axis_rot = np.array([[math.cos(bend), -math.sin(bend), 0], [math.sin(bend), math.cos(bend), 0], [0, 0, 1]])
        td = axis_rot @ td
        td[2] += 0.25 * thumb_curl
        td /= np.linalg.norm(td)
        q = p + td * L
        m.merge(G.capsule_mesh(p, q, 0.0095 - j * 0.0012, 0.0085 - j * 0.0012))
        p = q
    return m


def pliers_mesh():
    """manici e ganasce nello spazio della mano (solo per l'anteprima)"""
    m = G.Mesh()
    for off in (0.0, SEP):
        a = A0 + np.array([0, 0, off]) - T * 0.03
        b = A1 + np.array([0, 0, off]) + T * 0.012
        m.merge(G.capsule_mesh(a, b, HR, HR, col=(0.8, 0.08, 0.06, 1)))
    jaw0 = PIVOT
    jaw1 = PIVOT + T * JAWS
    m.merge(G.capsule_mesh(jaw0 - T * 0.012, jaw1, 0.008, 0.003, col=(0.75, 0.75, 0.78, 1)))
    return m


def main():
    curls = [fit_finger(k) for k in range(4)]
    for k, cu in enumerate(curls):
        print("dito %d: piega %.2f %.2f %.2f" % (k, *cu))
    hand = build_grip_hand(curls)
    if "anteprima" in sys.argv[1:]:
        preview(hand)
        return
    data, _ = G.pack(hand.arrays())
    line = "const MANO_PINZA := %s" % G.gd_dict(data)
    txt = open(G.OUT_GD).read().rstrip("\n").split("\n")
    txt = [l for l in txt if not l.startswith("const MANO_PINZA ")]
    txt.append(line)
    open(G.OUT_GD, "w").write("\n".join(txt) + "\n")
    print("MANO_PINZA scritta in", G.OUT_GD)
    print("Costanti della presa (mano destra):")
    print("  T (verso le ganasce) =", np.round(T, 4))
    print("  PIVOT =", np.round(PIVOT, 4), " JAWS =", JAWS, " SEP =", SEP, " A0 =", np.round(A0, 4))


def preview(hand):
    from PIL import Image
    import anteprima_giulia as P
    sc = P.Scene()
    for mesh, base in ((hand, (0.92, 0.72, 0.62)), (pliers_mesh(), (1, 1, 1))):
        v, uv, col, t = mesh.arrays()
        n = G.normals_of(v, t)
        sc.add(v, n, uv, col, t, base=base, spec=0.2, rough=0.6)
    c = np.array([0.005, 0.06, 0.03])
    views = [(0.0, 0.05, 0.35), (0.35, 0.05, 0.05), (-0.3, 0.1, 0.2), (0.0, 0.0, -0.35), (0.25, 0.25, 0.25), (-0.05, 0.35, 0.05)]
    ims = [Image.fromarray(P.render(sc, c + np.array(e), c, W=360, H=360, fov=40)) for e in views]
    out = Image.new("RGB", (360 * 3, 360 * 2))
    for i, im in enumerate(ims):
        out.paste(im, ((i % 3) * 360, (i // 3) * 360))
    path = sys.argv[sys.argv.index("anteprima") + 1] if len(sys.argv) > sys.argv.index("anteprima") + 1 else "/tmp/mano_pinza.png"
    out.save(path)
    print("anteprima salvata in", path)


if __name__ == "__main__":
    main()
