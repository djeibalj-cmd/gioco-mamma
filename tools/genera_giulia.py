#!/usr/bin/env python3
"""Scolpisce col codice Giulia, la ragazza dell'appuntamento (livello 2):
testa con viso, bocca che si apre, occhi, palpebre, sopracciglia, capelli lunghi,
busto col vestito, mani. Salva tutto in giulia_dati.gd (stringhe base64 lette da ragazza.gd)
e un'anteprima in tools/anteprima_giulia.png.

Uso: python3 tools/genera_giulia.py

Convenzioni (come Godot): Y in alto, il personaggio guarda verso +Z,
triangoli in senso ORARIO visti da fuori. Misure in metri.
"""
import os, math, base64
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, ".."))
OUT_GD = os.path.join(ROOT, "giulia_dati.gd")
TAU = 2 * math.pi


# ---------------------------------------------------------------- utilita'

def smoothstep(e0, e1, x):
    t = np.clip((np.asarray(x, np.float64) - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def g2(x, y, cx, cy, sx, sy):
    return np.exp(-(((x - cx) / sx) ** 2 + ((y - cy) / sy) ** 2) * 0.5)


def catmull(ys, vals, y):
    """Interpolazione morbida (Catmull-Rom) di una tabella con ys decrescenti."""
    ys = np.asarray(ys, np.float64)
    vals = np.asarray(vals, np.float64)
    y = np.asarray(y, np.float64)
    order = np.argsort(ys)
    ys, vals = ys[order], vals[order]
    i = np.clip(np.searchsorted(ys, y) - 1, 0, len(ys) - 2)
    y0, y1 = ys[i], ys[i + 1]
    t = np.clip((y - y0) / (y1 - y0), 0, 1)
    p0 = vals[np.clip(i - 1, 0, len(ys) - 1)]
    p1 = vals[i]
    p2 = vals[i + 1]
    p3 = vals[np.clip(i + 2, 0, len(ys) - 1)]
    # tangenti scalate per intervalli non uniformi
    h = y1 - y0
    hm = ys[i] - ys[np.clip(i - 1, 0, len(ys) - 1)]
    hp = ys[np.clip(i + 2, 0, len(ys) - 1)] - ys[i + 1]
    m1 = np.where(hm > 0, (p2 - p0) / np.maximum(h + hm, 1e-9) * h, p2 - p1)
    m2 = np.where(hp > 0, (p3 - p1) / np.maximum(h + hp, 1e-9) * h, p2 - p1)
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * p1 + (t3 - 2 * t2 + t) * m1 + (-2 * t3 + 3 * t2) * p2 + (t3 - t2) * m2


class Mesh:
    def __init__(self):
        self.v = []
        self.uv = []
        self.c = []
        self.i = []

    def add_vertex(self, p, uv=(0, 0), col=(1, 1, 1, 1)):
        self.v.append(p)
        self.uv.append(uv)
        self.c.append(col)
        return len(self.v) - 1

    def tri(self, a, b, c):
        self.i += [a, b, c]

    def merge(self, other):
        off = len(self.v)
        self.v += list(other.v)
        self.uv += list(other.uv)
        self.c += list(other.c)
        self.i += [k + off for k in other.i]

    def arrays(self):
        v = np.array(self.v, np.float64).reshape(-1, 3)
        return v, np.array(self.uv, np.float64).reshape(-1, 2), np.array(self.c, np.float64).reshape(-1, 4), np.array(self.i, np.int64).reshape(-1, 3)


def normals_of(v, t):
    # i vertici nella stessa posizione (poli, cuciture, bordo della bocca) condividono la normale
    key = np.round(v / 1e-6).astype(np.int64)
    _, weld = np.unique(key, axis=0, return_inverse=True)
    weld = weld.reshape(-1)
    n = np.zeros((weld.max() + 1, 3))
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    # triangoli in senso orario visti da fuori -> la normale esterna e' (c-a)x(b-a)
    fn = np.cross(c - a, b - a)
    for k in range(3):
        np.add.at(n, weld[t[:, k]], fn)
    n = n[weld]
    ln = np.linalg.norm(n, axis=1, keepdims=True)
    bad = ln[:, 0] < 1e-12
    if bad.any():
        d = v[bad] - v.mean(0)
        n[bad] = d
        ln[bad] = np.linalg.norm(d, axis=1, keepdims=True)
    return n / np.maximum(ln, 1e-12)


def grid_tris(rows, cols, idx, mask=None, flip=False):
    """Triangoli di una griglia rows x cols (idx[r][c] = indice vertice). mask[r][c] False = quad saltato."""
    out = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            if mask is not None and not mask[r][c]:
                continue
            a, b = idx[r][c], idx[r][c + 1]
            d, e = idx[r + 1][c], idx[r + 1][c + 1]
            if flip:
                out += [(a, b, d), (b, e, d)]
            else:
                out += [(a, d, b), (b, d, e)]
    return out


# ---------------------------------------------------------------- la testa

MOUTH_Y = -0.062
SLIT = 0.0215
EYE_X = 0.0305
EYE_Y = 0.006
EYE_R = 0.0119

# y, mezza larghezza, profondita' davanti, profondita' dietro, centro z
HEAD_PROF = np.array([
    [0.118, 0.000, 0.000, 0.000, -0.005],
    [0.1165, 0.022, 0.021, 0.025, -0.005],
    [0.112, 0.038, 0.037, 0.045, -0.005],
    [0.103, 0.053, 0.053, 0.064, -0.005],
    [0.088, 0.064, 0.067, 0.081, -0.005],
    [0.068, 0.070, 0.077, 0.091, -0.005],
    [0.045, 0.073, 0.083, 0.096, -0.004],
    [0.022, 0.0735, 0.087, 0.098, -0.003],
    [0.000, 0.072, 0.089, 0.097, -0.002],
    [-0.025, 0.069, 0.089, 0.092, 0.000],
    [-0.048, 0.063, 0.086, 0.082, 0.003],
    [-0.068, 0.055, 0.080, 0.070, 0.008],
    [-0.084, 0.045, 0.071, 0.058, 0.014],
    [-0.096, 0.033, 0.059, 0.045, 0.020],
    [-0.105, 0.019, 0.044, 0.029, 0.026],
    [-0.1095, 0.009, 0.026, 0.016, 0.029],
    [-0.111, 0.000, 0.000, 0.000, 0.030],
])
HEAD_TOP, HEAD_BOT = 0.118, -0.111


def hp(y):
    ys = HEAD_PROF[:, 0]
    return [np.maximum(catmull(ys, HEAD_PROF[:, k], y), 0.0) if k < 4 else catmull(ys, HEAD_PROF[:, k], y) for k in range(1, 5)]


def front_shape(cphi):
    # davanti un po' piu' piatto di un'ellisse (guance piene)
    return np.sign(cphi) * np.abs(cphi) ** np.where(cphi > 0, 0.8, 1.0)


def features(x, y):
    """Spostamento (m) verso l'esterno dovuto ai lineamenti del viso. x,y in metri."""
    ax = np.abs(x)
    d = np.zeros_like(x)
    d += -0.0092 * g2(ax, y, EYE_X, EYE_Y, 0.0138, 0.0098)            # orbite
    d += 0.0034 * g2(ax, y, 0.029, 0.0235, 0.019, 0.0052)             # arcata delle sopracciglia
    d += 0.0045 * g2(ax, y, 0.044, -0.022, 0.016, 0.014)              # zigomi
    # naso: dorso che cresce verso la punta, poi la parte sotto rientra
    t = np.clip((0.012 - y) / 0.042, 0, 1)
    amp = (0.0022 + 0.0155 * t ** 1.35) * (1 - smoothstep(-0.0295, -0.0435, y)) * (y < 0.022)
    sig = 0.0047 + 0.0034 * t
    d += amp * np.exp(-0.5 * (x / sig) ** 2)
    d += 0.0042 * g2(x, y, 0, -0.0292, 0.0070, 0.0062)                 # punta
    d += 0.0030 * g2(ax, y, 0.0105, -0.0350, 0.0042, 0.0045)           # ali del naso
    d += 0.0012 * g2(x, y, 0, -0.047, 0.004, 0.006)                    # filtro (sopra il labbro)
    # labbra
    bow = 0.0011 * np.exp(-0.5 * ((ax - 0.0055) / 0.003) ** 2)
    d += 0.0050 * np.exp(-0.5 * (x / 0.0155) ** 2) * np.exp(-0.5 * ((y - (-0.0567 + bow)) / 0.0037) ** 2)
    d += 0.0058 * g2(x, y, 0, -0.0682, 0.0134, 0.0044)
    d += -0.0022 * g2(x, y, 0, MOUTH_Y, 0.0125, 0.0011)                # linea della bocca
    d += -0.0024 * g2(ax, y, 0.0245, MOUTH_Y - 0.001, 0.0035, 0.0055)  # angoli della bocca
    d += -0.0019 * g2(x, y, 0, -0.0775, 0.015, 0.0035)                 # solco sotto il labbro
    d += 0.0042 * g2(x, y, 0, -0.0905, 0.0145, 0.0080)                 # mento
    return d


def head_point(phi, y):
    W, F, B, Zc = hp(y)
    s, c = np.sin(phi), np.cos(phi)
    fs = front_shape(c)
    depth = np.where(c >= 0, F, B)
    x = W * s
    z = Zc + depth * fs
    # normale orizzontale approssimata della sezione
    nx = s / np.maximum(W, 1e-6)
    nz = c / np.maximum(depth, 1e-6)
    ln = np.sqrt(nx * nx + nz * nz) + 1e-12
    front = smoothstep(0.0, 0.35, c)
    d = features(x, y) * front
    return x + nx / ln * d, z + nz / ln * d


def head_z(x, y):
    """z della superficie del viso nel punto (x, y) davanti."""
    W, F, B, Zc = hp(y)
    phi = np.arcsin(np.clip(x / max(float(W), 1e-6), -1, 1))
    _, z = head_point(phi, y)
    return float(z)


def head_colors(x, y, cphi):
    front = smoothstep(0.1, 0.4, cphi)
    ax = np.abs(x)
    col = np.ones((len(x), 3))
    lips = g2(x, y, 0, -0.0567, 0.0168, 0.0043) + g2(x, y, 0, -0.0686, 0.0148, 0.0054)
    lips = smoothstep(0.32, 0.62, lips) * front
    col = col * (1 - lips[:, None]) + np.array([0.80, 0.34, 0.36]) * lips[:, None]
    blush = g2(ax, y, 0.043, -0.026, 0.017, 0.013) * 0.55 * front
    col *= (1 - blush[:, None] * np.array([0.0, 0.12, 0.13]))
    shadow = g2(ax, y, EYE_X + 0.002, 0.0135, 0.0135, 0.0068) * front
    col *= (1 - shadow[:, None] * np.array([0.22, 0.30, 0.26]))
    nost = g2(ax, y, 0.0078, -0.0402, 0.0026, 0.0017) * front
    col *= (1 - nost[:, None] * 0.25)
    line = g2(x, y, 0, MOUTH_Y, 0.0125, 0.0009) * front
    col *= (1 - line[:, None] * 0.5)
    return np.concatenate([col, np.ones((len(x), 1))], 1)


def head_rows():
    ys = list(np.linspace(HEAD_TOP, 0.03, 16))
    ys += list(np.linspace(0.03, MOUTH_Y, 34))[1:]
    ys += list(np.linspace(MOUTH_Y, -0.1, 16))[1:]
    ys += list(np.linspace(-0.1, HEAD_BOT, 5))[1:]
    return np.array(ys)


def build_head(NC=96):
    ys = head_rows()
    NR = len(ys)
    rm = int(np.argmin(np.abs(ys - MOUTH_Y)))
    phis = np.linspace(-math.pi, math.pi, NC + 1)       # phi=0 davanti
    V = np.zeros((NR, NC + 1, 3))
    for r, y in enumerate(ys):
        x, z = head_point(phis, y)
        V[r, :, 0], V[r, :, 1], V[r, :, 2] = x, y, z
    # vertici: griglia + duplicati sulla linea della bocca
    verts = V.reshape(-1, 3).copy()
    idx = np.arange(NR * (NC + 1)).reshape(NR, NC + 1)
    below = idx.copy()
    dup_cols = [cc for cc in range(NC + 1) if abs(V[rm, cc, 0]) < SLIT and math.cos(phis[cc]) > 0.5]
    extra = []
    for cc in dup_cols:
        below[rm, cc] = len(verts) + len(extra)
        extra.append(verts[idx[rm, cc]])
    verts = np.concatenate([verts, np.array(extra)], 0)
    tris = []
    for r in range(NR - 1):
        top = idx if r != rm else below
        for cc in range(NC):
            a, b = top[r, cc], top[r, cc + 1]
            d, e = idx[r + 1, cc], idx[r + 1, cc + 1]
            # visto da fuori: phi cresce verso destra di chi guarda? qui scegliamo l'ordine
            tris += [(a, b, d), (b, e, d)]
    tris = np.array(tris)
    # UV e colori
    phi_all = np.concatenate([np.tile(phis, NR), phis[dup_cols]])
    uv = np.stack([(phi_all + math.pi) / TAU * 2.0, (HEAD_TOP - verts[:, 1]) / 0.23], 1)
    col = head_colors(verts[:, 0], verts[:, 1], np.cos(phi_all))
    is_dup = np.zeros(len(verts), bool)
    is_dup[NR * (NC + 1):] = True
    return verts, uv, col, tris, phi_all, is_dup, ys, rm, phis, idx, below


def mouth_deltas(verts, phi_all, is_dup, row_y):
    """Spostamenti per bocca aperta e sorriso (0 ai bordi della zona che si muove)."""
    x, y = verts[:, 0], verts[:, 1]
    c = np.cos(phi_all)
    front = smoothstep(0.55, 0.85, c)
    lower = (y < MOUTH_Y - 1e-6) | is_dup
    upper = ~lower
    wx = np.exp(-0.5 * (x / 0.026) ** 2)
    taper = np.clip(np.cos(np.pi * 0.5 * np.clip(np.abs(x) / SLIT, 0, 1)), 0, 1) ** 0.8
    near = smoothstep(MOUTH_Y - 0.014, MOUTH_Y, y)
    shape = wx * (taper * near + (1 - near))
    fade_low = smoothstep(-0.112, -0.096, y)
    d_open = np.zeros_like(verts)
    d_open[:, 1] = np.where(lower, -0.0075 * shape * (0.55 + 0.45 * near) * fade_low, 0.0)
    d_open[:, 2] = np.where(lower, -0.0016 * shape * near, 0.0)
    up = 0.0013 * wx * taper * (1 - smoothstep(MOUTH_Y, MOUTH_Y + 0.011, y))
    d_open[:, 1] += np.where(upper, up, 0.0)
    d_open *= front[:, None]
    # sorriso: angoli in su e in fuori, guance su
    corner = g2(np.abs(x), y, 0.022, MOUTH_Y, 0.0085, 0.0075)
    cheek = g2(np.abs(x), y, 0.038, -0.036, 0.014, 0.012)
    d_smile = np.zeros_like(verts)
    d_smile[:, 1] = 0.0034 * corner + 0.0014 * cheek
    d_smile[:, 0] = np.sign(x) * 0.0022 * corner
    d_smile[:, 2] = 0.0012 * cheek - 0.0008 * corner
    d_smile *= front[:, None]
    return d_open, d_smile


# ---------------------------------------------------------------- occhi, palpebre, sopracciglia, bocca interna

def eye_center(side):
    x = side * EYE_X
    zs = head_z(x, EYE_Y)
    return np.array([x, EYE_Y, zs - EYE_R + 0.0030])


def build_eyeball(NS=28, NR=18):
    """Sfera con il polo davanti (+Z) e UV proiettate di fronte (l'iride al centro della texture)."""
    m = Mesh()
    idx = []
    for r in range(NR + 1):
        th = math.pi * r / NR             # 0 = davanti
        row = []
        for s in range(NS + 1):
            ph = TAU * s / NS
            p = (EYE_R * math.sin(th) * math.cos(ph), EYE_R * math.sin(th) * math.sin(ph), EYE_R * math.cos(th))
            u = 0.5 + p[0] / (2 * EYE_R)
            v = 0.5 - p[1] / (2 * EYE_R)
            row.append(m.add_vertex(p, (u, v)))
        idx.append(row)
    for a, b, c in grid_tris(NR + 1, NS + 1, idx, flip=True):
        m.tri(a, b, c)
    return m


def build_lid(upper=True, NS=36):
    """Palpebra: calotta sferica attorno all'occhio (asse +Y), bordo spesso e ciglia (sopra)."""
    m = Mesh()
    R1, R0 = EYE_R + 0.0006, EYE_R + 0.0002
    prof = []
    for k in range(13):
        th = math.radians(90.0 * k / 12)
        prof.append((R1, th, 1.0))
    prof.append((R1 - 0.0001, math.radians(93), 0.85))
    prof.append((R0, math.radians(94), 0.62))
    if upper:
        # ciglia: escono dal bordo verso fuori e un po' in su
        prof.append((R0 + 0.0012, math.radians(95), 0.12))
        prof.append((R1 + 0.0042, math.radians(84), 0.06))
    idx = []
    for k, (r, th, shade) in enumerate(prof):
        row = []
        for s in range(NS + 1):
            ph = TAU * s / NS
            p = (r * math.sin(th) * math.cos(ph), r * math.cos(th), r * math.sin(th) * math.sin(ph))
            col = (shade, shade * (0.93 if shade > 0.5 else 1), shade * (0.92 if shade > 0.5 else 1), 1)
            row.append(m.add_vertex(p, (s / NS, k / len(prof)), col))
        idx.append(row)
    for a, b, c in grid_tris(len(prof), NS + 1, idx, flip=False):
        m.tri(a, b, c)
    return m


def build_brow(side):
    m = Mesh()
    N = 16
    pts, widths = [], []
    for k in range(N + 1):
        t = k / N
        x = side * (0.0105 + 0.041 * t)
        if t < 0.62:
            y = 0.0215 + 0.0068 * math.sin(math.pi * 0.5 * t / 0.62)
        else:
            y = 0.0283 - 0.0082 * ((t - 0.62) / 0.38) ** 1.25
        z = head_z(x, y) + 0.0009
        pts.append(np.array([x, y, z]))
        widths.append(0.0036 * (1 - t) ** 0.7 + 0.0011)
    center = np.mean(pts, 0)
    rows = []
    for k, p in enumerate(pts):
        tang = pts[min(k + 1, N)] - pts[max(k - 1, 0)]
        tang /= np.linalg.norm(tang)
        nrm = np.array([p[0] * 0.6, 0.15, 1.0])
        nrm /= np.linalg.norm(nrm)
        up = np.cross(nrm, tang)
        if up[1] < 0:
            up = -up
        w = widths[k]
        row = [m.add_vertex(tuple(p - center - up * w * 0.5), (k / N, 1)), m.add_vertex(tuple(p - center + up * w * 0.5 + nrm * 0.0004), (k / N, 0))]
        rows.append(row)
    for k in range(N):
        a, b = rows[k]
        c, d = rows[k + 1]
        tri = [(a, b, c), (b, d, c)] if side > 0 else [(a, c, b), (b, c, d)]
        for t in tri:
            m.tri(*t)
    return m, center


def build_mouth_inside():
    m = Mesh()
    zf = head_z(0.0, MOUTH_Y)
    c = np.array([0.0, MOUTH_Y - 0.003, zf - 0.016])
    NS, NR = 24, 12
    idx = []
    for r in range(NR + 1):
        th = math.pi * r / NR
        row = []
        for s in range(NS + 1):
            ph = TAU * s / NS
            p = c + np.array([0.021 * math.sin(th) * math.cos(ph), 0.012 * math.sin(th) * math.sin(ph), 0.0105 * math.cos(th)])
            row.append(m.add_vertex(tuple(p), (0, 0), (0.32, 0.08, 0.09, 1)))
        idx.append(row)
    for a, b, cc in grid_tris(NR + 1, NS + 1, idx, flip=True):
        m.tri(a, b, cc)
    # denti superiori: striscia curva dietro il labbro di sopra
    N = 14
    rows = []
    for k in range(N + 1):
        x = -0.0155 + 0.031 * k / N
        z = head_z(x, MOUTH_Y + 0.002) - 0.0042 - 14.0 * x * x
        rows.append([m.add_vertex((x, MOUTH_Y - 0.0022, z), (0, 0), (0.95, 0.93, 0.88, 1)),
                     m.add_vertex((x, MOUTH_Y + 0.0045, z - 0.0008), (0, 0), (0.9, 0.88, 0.84, 1))])
    for k in range(N):
        a, b = rows[k]
        c2, d = rows[k + 1]
        m.tri(a, b, c2)
        m.tri(b, d, c2)
    return m


# ---------------------------------------------------------------- capelli

HAIR_C = np.array([0.0, 0.0, -0.003])


def ell_dist(d, infl):
    rx = 0.0835
    ry = np.where(d[..., 1] > 0, 0.1275, 0.107)
    rz = np.where(d[..., 2] > 0, 0.0945, 0.108)
    t = 1.0 / np.sqrt((d[..., 0] / rx) ** 2 + (d[..., 1] / ry) ** 2 + (d[..., 2] / rz) ** 2)
    return t * infl


def build_hair_cap(NB=96, NS=28):
    A = np.array([0.0, 0.42, -1.0])
    A /= np.linalg.norm(A)
    f = np.array([0.0, 0.6, 0.8])
    ef = f - f.dot(A) * A
    ef /= np.linalg.norm(ef)
    es = np.cross(A, ef)
    m = Mesh()
    idx = []
    for k in range(NS + 1):
        s = k / NS
        row = []
        for b in range(NB + 1):
            beta = TAU * b / NB
            bw = math.atan2(math.sin(beta), math.cos(beta))
            amax = 66.0 + 58.0 * ((1 + math.cos(beta)) / 2) ** 1.15
            amax -= 9.0 * math.exp(-(bw / 0.32) ** 2)                       # riga in mezzo: fronte scoperta al centro
            amax += 13.0 * math.exp(-((abs(bw) - 0.72) / 0.36) ** 2)          # ciocche che incorniciano il viso
            amax += 5.0 * math.exp(-((bw - 0.7) / 0.3) ** 2)                  # un po' piu' lunga da un lato
            al = math.radians(amax) * s
            d = math.cos(al) * A + math.sin(al) * (math.cos(beta) * ef + math.sin(beta) * es)
            edge = smoothstep(1.0, 0.8, s)
            infl = 1.012 + 0.058 * edge + 0.03 * (1 - s) ** 2
            infl += 0.006 * math.sin(beta * 11 + s * 4) * edge
            r = float(ell_dist(d, infl))
            p = HAIR_C + d * r
            row.append(m.add_vertex(tuple(p), (beta / TAU * 4.0, s * 1.6)))
        idx.append(row)
    for a, b, c in grid_tris(NS + 1, NB + 1, idx, flip=True):
        m.tri(a, b, c)
    return m, (A, ef, es)


CURT = np.array([
    # y, mezza larghezza, centro z, profondita'
    [0.062, 0.064, -0.004, 0.088],
    [0.030, 0.078, -0.005, 0.100],
    [0.000, 0.0845, -0.007, 0.106],
    [-0.040, 0.087, -0.012, 0.104],
    [-0.085, 0.091, -0.020, 0.097],
    [-0.130, 0.104, -0.036, 0.083],
    [-0.180, 0.128, -0.052, 0.072],
    [-0.250, 0.140, -0.064, 0.062],
    [-0.330, 0.136, -0.070, 0.056],
])


def build_hair_curtain(NC=72, NR=36):
    m = Mesh()
    ph0, ph1 = math.radians(74), math.radians(286)
    idx = []
    for r in range(NR + 1):
        t = r / NR
        row = []
        for k in range(NC + 1):
            u = k / NC
            ph = ph0 + (ph1 - ph0) * u
            ybot = -0.30 - 0.035 * math.sin(ph * 5.0 + 0.7) - 0.02 * math.sin(ph * 13.0)
            y = 0.062 + (ybot - 0.062) * t
            W = catmull(CURT[:, 0], CURT[:, 1], y)
            Zc = catmull(CURT[:, 0], CURT[:, 2], y)
            D = catmull(CURT[:, 0], CURT[:, 3], y)
            rip = 1.0 + 0.035 * math.sin(ph * 10.0 + t * 3.0) * min(1.0, t * 3) + 0.015 * math.sin(ph * 23.0)
            x = W * math.sin(ph) * rip
            z = Zc + D * math.cos(ph) * rip
            # le punte si assottigliano e si chiudono un poco verso il dentro
            if t > 0.85:
                k2 = (t - 0.85) / 0.15
                x *= 1.0 - 0.06 * k2
            row.append(m.add_vertex((x, y, z), (u * 5.0, t * 2.2)))
        idx.append(row)
    for a, b, c in grid_tris(NR + 1, NC + 1, idx, flip=True):
        m.tri(a, b, c)
    return m


def build_front_lock(side):
    """Ciocca che scende davanti alla spalla, accanto al viso."""
    m = Mesh()
    N, M = 26, 8
    idx = []
    for r in range(N + 1):
        t = r / N
        y = 0.05 - 0.31 * t
        cx = side * (0.072 + 0.03 * t + 0.012 * math.sin(t * 5))
        cz = 0.035 - 0.02 * t + 0.012 * math.sin(t * 3.2)
        w = 0.024 * (1 - 0.55 * t) + 0.006
        th = 0.008 * (1 - 0.7 * t) + 0.002
        row = []
        for k in range(M + 1):
            a = TAU * k / M
            x = cx + side * math.cos(a) * th
            z = cz + math.sin(a) * w
            row.append(m.add_vertex((x, y, z), (k / M, t * 2)))
        idx.append(row)
    for a, b, c in grid_tris(N + 1, M + 1, idx, flip=side < 0):
        m.tri(a, b, c)
    return m


# ---------------------------------------------------------------- busto e vestito (origine: bacino)

NECK_BASE = np.array([0.0, 0.52, -0.012])
HEAD_FROM_NECK = np.array([0.0, 0.163, 0.024])
SHOULDER = np.array([0.140, 0.455, -0.020])

TORSO = np.array([
    # y, mezza larghezza, davanti, dietro, centro z
    [-0.02, 0.000, 0.000, 0.000, 0.000],
    [0.000, 0.150, 0.095, 0.105, 0.000],
    [0.100, 0.138, 0.087, 0.092, 0.000],
    [0.200, 0.121, 0.080, 0.083, 0.000],
    [0.280, 0.128, 0.086, 0.084, 0.000],
    [0.360, 0.145, 0.090, 0.086, -0.004],
    [0.420, 0.148, 0.078, 0.082, -0.010],
    [0.458, 0.153, 0.064, 0.072, -0.016],
    [0.484, 0.136, 0.054, 0.062, -0.016],
    [0.504, 0.100, 0.048, 0.055, -0.014],
    [0.520, 0.066, 0.046, 0.050, -0.012],
    [0.540, 0.050, 0.044, 0.047, -0.010],
    [0.600, 0.046, 0.043, 0.046, -0.004],
    [0.660, 0.044, 0.040, 0.044, 0.004],
    [0.685, 0.000, 0.000, 0.000, 0.006],
])


def torso_point(phi, y, infl=0.0):
    W = catmull(TORSO[:, 0], TORSO[:, 1], y) + infl
    F = catmull(TORSO[:, 0], TORSO[:, 2], y) + infl
    B = catmull(TORSO[:, 0], TORSO[:, 3], y) + infl
    Zc = catmull(TORSO[:, 0], TORSO[:, 4], y)
    W, F, B = max(W, 0), max(F, 0), max(B, 0)
    s, c = math.sin(phi), math.cos(phi)
    depth = F if c >= 0 else B
    x = W * s
    z = Zc + depth * (abs(c) ** (0.85 if c > 0 else 1.0)) * (1 if c >= 0 else -1)
    # seno, scapole, clavicole
    bust = 0.034 * g2(abs(x), y, 0.054, 0.335, 0.034, 0.037) * smoothstep(0.2, 0.6, c)
    clav = 0.004 * g2(abs(x), y, 0.06, 0.47, 0.035, 0.006) * smoothstep(0.3, 0.7, c)
    z += bust + clav
    return x, z


def build_torso(NC=64):
    m = Mesh()
    ys = list(np.linspace(-0.02, 0.2, 6)) + list(np.linspace(0.2, 0.685, 44))[1:]
    idx = []
    for r, y in enumerate(ys):
        row = []
        for k in range(NC + 1):
            ph = -math.pi + TAU * k / NC
            x, z = torso_point(ph, y)
            row.append(m.add_vertex((x, y, z), (k / NC * 3, y * 4)))
        idx.append(row)
    for a, b, c in grid_tris(len(ys), NC + 1, idx, flip=False):
        m.tri(a, b, c)
    return m


def dress_top(ph):
    c = math.cos(ph)
    s = math.sin(ph)
    front = max(0.0, c)
    x = 0.12 * s
    # scollatura a cuore davanti, piu' alta dietro
    return 0.372 - 0.02 * math.exp(-0.5 * (x / 0.016) ** 2) * front + 0.012 * front * math.exp(-0.5 * ((abs(x) - 0.05) / 0.025) ** 2) - 0.01 * (1 - front)


def build_dress(NC=64, NR=26):
    m = Mesh()
    idx = []
    for r in range(NR + 1):
        t = r / NR
        row = []
        for k in range(NC + 1):
            ph = -math.pi + TAU * k / NC
            top = dress_top(ph)
            y = -0.01 + (top + 0.0 - (-0.01)) * t
            x, z = torso_point(ph, y, 0.0045)
            row.append(m.add_vertex((x, y, z), (k / NC * 3, t * 2)))
        idx.append(row)
    for a, b, c in grid_tris(NR + 1, NC + 1, idx, flip=False):
        m.tri(a, b, c)
    # bordo superiore ripiegato (spessore)
    rim = []
    for k in range(NC + 1):
        ph = -math.pi + TAU * k / NC
        top = dress_top(ph)
        x, z = torso_point(ph, top - 0.002, 0.0005)
        rim.append(m.add_vertex((x, top - 0.002, z), (k / NC * 3, 2.1)))
    for k in range(NC):
        a, b = idx[NR][k], idx[NR][k + 1]
        c, d = rim[k], rim[k + 1]
        m.tri(a, b, c)
        m.tri(b, d, c)
    # spalline sottili
    for side in (-1, 1):
        pts = []
        for k in range(15):
            t = k / 14
            ph = (1 - t) * math.radians(22) + t * math.radians(158)
            ph = side * ph
            y0 = dress_top(ph) - 0.004
            y = y0 + (0.49 - y0) * math.sin(math.pi * t) ** 0.6
            xx = side * (0.066 + 0.026 * math.sin(math.pi * t))
            # trova z sulla superficie a quella x (vicino davanti o dietro)
            phi = math.asin(max(-1.0, min(1.0, xx / max(catmull(TORSO[:, 0], TORSO[:, 1], y), 1e-6))))
            if t > 0.5:
                phi = side * math.pi - phi
            x, z = torso_point(phi, y, 0.004)
            pts.append(np.array([xx, y, z]))
        rows = []
        for k, p in enumerate(pts):
            tang = pts[min(k + 1, 14)] - pts[max(k - 1, 0)]
            tang /= np.linalg.norm(tang)
            side_v = np.array([1.0, 0, 0])
            rows.append([m.add_vertex(tuple(p - side_v * 0.0035), (0, k / 14)), m.add_vertex(tuple(p + side_v * 0.0035), (1, k / 14))])
        for k in range(14):
            a, b = rows[k]
            c, d = rows[k + 1]
            for tri in ((a, c, b), (b, c, d)):
                m.tri(*tri)
                m.tri(tri[0], tri[2], tri[1])   # visibile dai due lati
    return m


def build_necklace():
    m = Mesh()
    N, M = 64, 8
    c0 = np.array([0.0, 0.508, -0.006])
    idx = []
    for k in range(N + 1):
        a = TAU * k / N
        drop = 0.016 * max(0.0, math.cos(a)) ** 3
        p = c0 + np.array([0.06 * math.sin(a), -drop - 0.012 * max(0.0, math.cos(a)), 0.056 * math.cos(a)])
        cc = np.array([math.sin(a), 0, math.cos(a)])
        row = []
        for j in range(M + 1):
            b = TAU * j / M
            q = p + (cc * math.cos(b) + np.array([0, 1, 0]) * math.sin(b)) * 0.0011
            row.append(m.add_vertex(tuple(q), (0, 0)))
        idx.append(row)
    for a, b, c in grid_tris(N + 1, M + 1, idx, flip=True):
        m.tri(a, b, c)
    # ciondolo
    pc = c0 + np.array([0.0, -0.016 - 0.012 - 0.006, 0.058])
    NS, NR = 12, 8
    idx = []
    for r in range(NR + 1):
        th = math.pi * r / NR
        row = []
        for s in range(NS + 1):
            ph = TAU * s / NS
            row.append(m.add_vertex(tuple(pc + np.array([0.0045 * math.sin(th) * math.cos(ph), -0.006 * math.cos(th), 0.003 * math.sin(th) * math.sin(ph)])), (0, 0)))
        idx.append(row)
    for a, b, c in grid_tris(NR + 1, NS + 1, idx, flip=False):
        m.tri(a, b, c)
    return m


# ---------------------------------------------------------------- mani (destra; la sinistra e' specchiata)
# Origine al polso, +Y verso le dita, +Z = lato del palmo, pollice verso +X.

def capsule_mesh(a, b, r0, r1, NS=10, NR=4, col=(1, 1, 1, 1)):
    m = Mesh()
    a, b = np.array(a, float), np.array(b, float)
    ax = b - a
    L = np.linalg.norm(ax)
    y = ax / max(L, 1e-9)
    ref = np.array([0, 0, 1.0]) if abs(y[2]) < 0.9 else np.array([1.0, 0, 0])
    x = np.cross(y, ref)
    x /= np.linalg.norm(x)
    z = np.cross(x, y)
    rings = []
    for k in range(NR + 1):
        th = math.pi * 0.5 * (1 - k / NR)
        rings.append((a - y * r0 * math.sin(th), r0 * math.cos(th)))
    for k in range(NR + 1):
        th = math.pi * 0.5 * k / NR
        rings.append((b + y * r1 * math.sin(th), r1 * math.cos(th)))
    idx = []
    for c, r in rings:
        row = []
        for s in range(NS + 1):
            ph = TAU * s / NS
            p = c + (x * math.cos(ph) + z * math.sin(ph)) * r
            row.append(m.add_vertex(tuple(p), (0, 0), col))
        idx.append(row)
    for p, q, w in grid_tris(len(rings), NS + 1, idx, flip=True):
        m.tri(p, q, w)
    return m


def ellipsoid_mesh(c, radii, basis=None, NS=16, NR=10, col=(1, 1, 1, 1)):
    m = Mesh()
    c = np.array(c, float)
    Bm = np.eye(3) if basis is None else np.array(basis, float)
    idx = []
    for r in range(NR + 1):
        th = math.pi * r / NR
        row = []
        for s in range(NS + 1):
            ph = TAU * s / NS
            lp = np.array([radii[0] * math.sin(th) * math.cos(ph), radii[1] * math.cos(th), radii[2] * math.sin(th) * math.sin(ph)])
            row.append(m.add_vertex(tuple(c + Bm.T @ lp), (0, 0), col))
        idx.append(row)
    for a, b, cc in grid_tris(NR + 1, NS + 1, idx, flip=False):
        m.tri(a, b, cc)
    return m


def rotx(a):
    ca, sa = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, ca, -sa], [0, sa, ca]])


FINGERS = [
    # x alla base, lunghezze delle falangi, raggio
    (0.0245, (0.040, 0.024, 0.019), 0.0082),    # indice (verso il pollice)
    (0.0082, (0.044, 0.027, 0.020), 0.0084),    # medio
    (-0.0085, (0.041, 0.025, 0.019), 0.0080),   # anulare
    (-0.0240, (0.032, 0.020, 0.017), 0.0071),   # mignolo
]
NAIL = (0.86, 0.18, 0.22, 1)


def build_hand(curl, spread=0.06, thumb_curl=0.4):
    m = Mesh()
    # palmo
    m.merge(ellipsoid_mesh((0.0, 0.052, 0.0), (0.038, 0.05, 0.0135), NS=18, NR=12))
    m.merge(ellipsoid_mesh((0.0, 0.012, -0.001), (0.026, 0.02, 0.0125), NS=14, NR=8))
    for k, (bx, lens, rad) in enumerate(FINGERS):
        p = np.array([bx, 0.088 - (0.006 if k == 3 else 0.0), 0.0])
        ang = (k - 1.5) * spread * -0.5
        d = np.array([math.sin(ang), math.cos(ang), 0.0])
        rr = rad
        tot = 0.0
        for j, L in enumerate(lens):
            tot += curl[j]
            dj = rotx(tot) @ d
            q = p + dj * L
            r_end = rr * 0.9
            m.merge(capsule_mesh(p, q, rr, r_end))
            if j == 2:
                # unghia smaltata sul dorso dell'ultima falange (lato -Z)
                back = rotx(tot) @ np.array([0, 0, -1.0])
                nb = np.stack([np.cross(back, dj), dj, back])   # righe = assi x,y,z locali
                nc = q - dj * 0.006 + back * (r_end * 0.75)
                m.merge(ellipsoid_mesh(nc, (r_end * 0.85, 0.0065, 0.0022), basis=nb, NS=10, NR=6, col=NAIL))
            p, rr = q, r_end
    # pollice
    tb = np.array([0.03, 0.026, 0.006])
    td = np.array([0.55, 0.62, 0.5])
    td /= np.linalg.norm(td)
    m.merge(ellipsoid_mesh(tb + td * 0.012, (0.014, 0.022, 0.012), NS=12, NR=8))
    p = tb + td * 0.022
    for j, L in enumerate((0.032, 0.027)):
        bend = thumb_curl * (0.6 + 0.4 * j)
        axis_rot = np.array([[math.cos(bend), -math.sin(bend), 0], [math.sin(bend), math.cos(bend), 0], [0, 0, 1]])
        td = axis_rot @ td
        td[2] += 0.25 * thumb_curl
        td /= np.linalg.norm(td)
        q = p + td * L
        m.merge(capsule_mesh(p, q, 0.0095 - j * 0.0012, 0.0085 - j * 0.0012))
        if j == 1:
            back = np.cross(td, np.array([0, 0, 1.0]))
            back = np.array([-0.3, 0.0, -1.0])
            back -= back.dot(td) * td
            back /= np.linalg.norm(back)
            nb = np.stack([np.cross(back, td), td, back])
            m.merge(ellipsoid_mesh(q - td * 0.006 + back * 0.0062, (0.0068, 0.007, 0.0022), basis=nb, NS=10, NR=6, col=NAIL))
        p = q
    return m


HAND_POSES = {
    "rilassata": ((0.28, 0.32, 0.22), 0.07, 0.35),
    "presa": ((1.15, 1.05, 0.55), 0.02, 0.85),
    "piatta": ((0.10, 0.12, 0.08), 0.09, 0.15),
    # impugnatura di una pinza: dita chiuse a meta' attorno a un manico (~2 cm), pollice appoggiato sopra
    "pinza": ((0.95, 0.9, 0.6), 0.03, 0.55),
}


# ---------------------------------------------------------------- esportazione

def b64(arr, dtype):
    return base64.b64encode(np.ascontiguousarray(arr, dtype=dtype).tobytes()).decode("ascii")


def pack(mesh_or_arrays, colors=True):
    if isinstance(mesh_or_arrays, Mesh):
        v, uv, c, t = mesh_or_arrays.arrays()
    else:
        v, uv, c, t = mesh_or_arrays
    n = normals_of(v, t)
    d = {"v": b64(v, "<f4"), "n": b64(n, "<f4"), "uv": b64(uv, "<f4"), "i": b64(t.reshape(-1), "<i4")}
    if colors:
        d["c"] = b64(c, "<f4")
    return d, (v, n, uv, c, t)


def gd_dict(d):
    parts = []
    for k, val in d.items():
        parts.append('"%s": "%s"' % (k, val))
    return "{" + ", ".join(parts) + "}"


def vec(p):
    return "Vector3(%.5f, %.5f, %.5f)" % tuple(p)


def main():
    out = {}
    preview = {}
    # testa: divisa in parte fissa e zona della bocca (che si deforma)
    verts, uv, col, tris, phi_all, is_dup, ys, rm, phis, idx, below = build_head()
    n_full = normals_of(verts, tris)
    d_open, d_smile = mouth_deltas(verts, phi_all, is_dup, ys)
    moving = np.linalg.norm(d_open, axis=1) + np.linalg.norm(d_smile, axis=1) > 1e-7
    tri_moving = moving[tris].any(1)
    # zona bocca: tutti i triangoli che toccano un vertice che si muove (con i loro vertici)
    mt = tris[tri_moving]
    used = np.unique(mt)
    remap = -np.ones(len(verts), np.int64)
    remap[used] = np.arange(len(used))
    mv, mn = verts[used], n_full[used]
    mtris = remap[mt]
    n_open = normals_of(verts + d_open, tris)[used]
    n_smile = normals_of(verts + d_smile, tris)[used]
    out["BOCCA"] = {"v": b64(mv, "<f4"), "n": b64(mn, "<f4"), "uv": b64(uv[used], "<f4"), "c": b64(col[used], "<f4"),
                    "i": b64(mtris.reshape(-1), "<i4"),
                    "dv_open": b64(d_open[used], "<f4"), "dn_open": b64(n_open - mn, "<f4"),
                    "dv_smile": b64(d_smile[used], "<f4"), "dn_smile": b64(n_smile - mn, "<f4")}
    st = tris[~tri_moving]
    used_s = np.unique(st)
    remap_s = -np.ones(len(verts), np.int64)
    remap_s[used_s] = np.arange(len(used_s))
    out["TESTA"] = {"v": b64(verts[used_s], "<f4"), "n": b64(n_full[used_s], "<f4"), "uv": b64(uv[used_s], "<f4"),
                    "c": b64(col[used_s], "<f4"), "i": b64(remap_s[st].reshape(-1), "<i4")}
    preview["testa"] = (verts, n_full, col, tris, d_open, d_smile)
    print("testa: %d vertici (%d nella zona bocca)" % (len(verts), len(used)))

    for name, mesh in (("OCCHIO", build_eyeball()), ("PALPEBRA_SU", build_lid(True)), ("PALPEBRA_GIU", build_lid(False)),
                       ("BOCCA_DENTRO", build_mouth_inside())):
        out[name], preview[name] = pack(mesh)
    for side, name in ((1, "CIGLIO_SX"), (-1, "CIGLIO_DX")):
        bm, center = build_brow(side)
        out[name], preview[name] = pack(bm, False)
        out[name + "_POS"] = center
    cap, _ = build_hair_cap()
    hair = Mesh()
    hair.merge(cap)
    hair.merge(build_hair_curtain())
    hair.merge(build_front_lock(1))
    out["CAPELLI"], preview["CAPELLI"] = pack(hair, False)
    out["BUSTO"], preview["BUSTO"] = pack(build_torso(), False)
    out["VESTITO"], preview["VESTITO"] = pack(build_dress(), False)
    out["COLLANA"], preview["COLLANA"] = pack(build_necklace(), False)
    for pose, (curl, spread, tc) in HAND_POSES.items():
        v, uvh, ch, th = build_hand(curl, spread, tc).arrays()
        out["MANO_" + pose.upper()], preview["MANO_" + pose.upper()] = pack((v, uvh, ch, th))
        # la mano sinistra si ottiene in ragazza.gd specchiando questa (x -> -x, triangoli invertiti)

    lines = ["extends RefCounted",
             "# DATI GENERATI DA tools/genera_giulia.py: non modificare a mano (rigenera con lo script).",
             "# Mesh di Giulia (livello 2) in base64: posizioni, normali, UV, colori, indici.",
             "",
             "const EYE_R := %.5f" % EYE_R,
             "const OCCHIO_SX := " + vec(eye_center(1)),
             "const OCCHIO_DX := " + vec(eye_center(-1)),
             "const COLLO := " + vec(NECK_BASE),
             "const TESTA_DAL_COLLO := " + vec(HEAD_FROM_NECK),
             "const SPALLA := " + vec(SHOULDER),
             "const BOCCA_Y := %.5f" % MOUTH_Y,
             ""]
    for k, val in out.items():
        if isinstance(val, dict):
            lines.append("const %s := %s" % (k, gd_dict(val)))
        else:
            lines.append("const %s := %s" % (k, vec(val)))
    open(OUT_GD, "w").write("\n".join(lines) + "\n")
    print("scritto", OUT_GD, "%.0f KB" % (os.path.getsize(OUT_GD) / 1024))
    return preview


if __name__ == "__main__":
    main()
