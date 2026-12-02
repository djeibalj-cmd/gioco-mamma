#!/usr/bin/env python3
"""Anteprima di controllo di Giulia (senza Godot): piccolo rasterizzatore software.
Controlla anche il verso dei triangoli (devono essere in senso orario visti da fuori).
Uso: python3 tools/anteprima_giulia.py [bocca] [sorriso] [blink]  -> tools/anteprima_giulia.png
"""
import os, sys, math
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import genera_giulia as G

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "..", "assets", "tex")


def rot(axis, a):
    axis = np.asarray(axis, float) / np.linalg.norm(axis)
    x, y, z = axis
    c, s = math.cos(a), math.sin(a)
    C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def look_basis(fwd, up=(0, 1, 0)):
    z = np.asarray(fwd, float)
    z /= np.linalg.norm(z)
    x = np.cross(up, z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    return np.stack([x, y, z], 1)      # colonne = assi locali


class Scene:
    def __init__(self):
        self.items = []

    def add(self, v, n, uv, col, t, M=np.eye(3), T=(0, 0, 0), base=(1, 1, 1), tex=None, spec=0.3, rough=0.5, double=False):
        v = v @ M.T + np.asarray(T)
        n = n @ M.T
        self.items.append(dict(v=v, n=n, uv=uv, col=col, t=t, base=np.array(base), tex=tex, spec=spec, rough=rough, double=double))


def check_winding(name, v, t, center=None, expect=None):
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    fn = np.cross(c - a, b - a)
    fc = (a + b + c) / 3
    if expect is not None:
        s = np.sign(fn @ np.asarray(expect, float))
    else:
        cc = v.mean(0) if center is None else np.asarray(center)
        s = np.sign(np.einsum("ij,ij->i", fn, fc - cc))
    good = (s > 0).mean()
    print("  verso triangoli %-14s: %5.1f%% verso fuori" % (name, good * 100))
    return good


def render(scene, eye, target, W=640, H=800, fov=24.0, light=(-0.4, 0.6, 1.0)):
    fwd = np.asarray(target, float) - eye
    B = look_basis(-fwd)                 # la camera guarda verso -Z locale
    f = 0.5 * H / math.tan(math.radians(fov) * 0.5)
    img = np.zeros((H, W, 3))
    yy = np.linspace(0, 1, H)[:, None]
    img[:] = (np.array([0.16, 0.05, 0.06]) * (1 - yy) + np.array([0.08, 0.03, 0.03]) * yy)[:, :, None].transpose(0, 2, 1)
    zbuf = np.full((H, W), np.inf)
    L = np.asarray(light, float)
    L /= np.linalg.norm(L)
    for it in scene.items:
        vc = (it["v"] - eye) @ B                # coordinate camera
        z = -vc[:, 2]
        sx = W * 0.5 + vc[:, 0] / np.maximum(z, 1e-6) * f
        sy = H * 0.5 - vc[:, 1] / np.maximum(z, 1e-6) * f
        t = it["t"]
        tex = it["tex"]
        for tri in t:
            if (z[tri] < 0.01).any():
                continue
            x0, y0 = sx[tri], sy[tri]
            # senso orario visto da fuori = in senso orario sullo schermo (y verso il basso -> antiorario numerico)
            area = (x0[1] - x0[0]) * (y0[2] - y0[0]) - (x0[2] - x0[0]) * (y0[1] - y0[0])
            if area <= 0 and not it["double"]:
                continue
            if abs(area) < 1e-9:
                continue
            xmin, xmax = int(max(0, np.floor(x0.min()))), int(min(W - 1, np.ceil(x0.max())))
            ymin, ymax = int(max(0, np.floor(y0.min()))), int(min(H - 1, np.ceil(y0.max())))
            if xmin > xmax or ymin > ymax:
                continue
            px, py = np.meshgrid(np.arange(xmin, xmax + 1) + 0.5, np.arange(ymin, ymax + 1) + 0.5)
            w0 = ((x0[1] - px) * (y0[2] - py) - (x0[2] - px) * (y0[1] - py)) / area
            w1 = ((x0[2] - px) * (y0[0] - py) - (x0[0] - px) * (y0[2] - py)) / area
            w2 = 1 - w0 - w1
            inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
            if not inside.any():
                continue
            iz = w0 / z[tri[0]] + w1 / z[tri[1]] + w2 / z[tri[2]]
            zz = 1 / iz
            sub = zbuf[ymin:ymax + 1, xmin:xmax + 1]
            m = inside & (zz < sub)
            if not m.any():
                continue
            pw = np.stack([w0 / z[tri[0]], w1 / z[tri[1]], w2 / z[tri[2]]], -1) * zz[..., None]
            nrm = pw @ it["n"][tri]
            nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True) + 1e-9
            if area < 0:
                nrm = -nrm
            col = pw @ it["col"][tri][:, :3]
            basec = it["base"]
            if tex is not None:
                uvp = pw @ it["uv"][tri]
                ui = np.clip((uvp[..., 0] % 1.0) * tex.shape[1], 0, tex.shape[1] - 1).astype(int)
                vi = np.clip((uvp[..., 1] % 1.0) * tex.shape[0], 0, tex.shape[0] - 1).astype(int)
                basec = tex[vi, ui]
            albedo = col * basec
            pos = pw @ it["v"][tri]
            view = eye - pos
            view /= np.linalg.norm(view, axis=-1, keepdims=True)
            dif = np.clip(nrm @ L, 0, 1)
            fill = np.clip(nrm @ np.array([0.0, -0.6, 0.8]), 0, 1) * 0.45
            rim = (1 - np.clip(np.einsum("...i,...i", nrm, view), 0, 1)) ** 3 * 0.25
            hv = (L + view)
            hv /= np.linalg.norm(hv, axis=-1, keepdims=True)
            sp = np.clip(np.einsum("...i,...i", nrm, hv), 0, 1) ** (8 + 120 * (1 - it["rough"])) * it["spec"]
            shade = albedo * (0.25 + 0.75 * dif[..., None] + fill[..., None]) + (sp + rim)[..., None] * np.array([1.0, 0.85, 0.7])
            sub[m] = zz[m]
            img[ymin:ymax + 1, xmin:xmax + 1][m] = shade[m]
    img = img / (1 + img * 0.3)
    return (np.clip(img, 0, 1) ** (1 / 1.6) * 255).astype(np.uint8)


def load_tex(name):
    p = os.path.join(TEX, name)
    return np.asarray(Image.open(p).convert("RGB"), float) / 255.0 ** 1 if os.path.exists(p) else None


def build_scene(prev, open_m=0.0, smile=0.0, blink=0.0, gaze=(0, 0, 1.0), hand_pose="PIATTA"):
    sc = Scene()
    pelvis = np.array([0.0, 0.56, 0.0])
    head_c = pelvis + G.NECK_BASE + G.HEAD_FROM_NECK
    skin = (0.9, 0.7, 0.6)
    verts, n_full, col, tris, d_open, d_smile = prev["testa"]
    vv = verts + d_open * open_m + d_smile * smile
    nn = G.normals_of(vv, tris)
    print("controlli:")
    check_winding("testa", vv, tris, center=(0, 0, 0))
    sc.add(vv, nn, np.zeros((len(vv), 2)), col, tris, T=head_c, base=skin, spec=0.25, rough=0.45)
    for name in ("BOCCA_DENTRO",):
        v, n, uv, c, t = prev[name]
        sc.add(v, n, uv, c, t, T=head_c, base=(1, 1, 1), spec=0.1)
    eye_tex = load_tex("occhio_a.jpg")
    for side in (1, -1):
        ec = G.eye_center(side)
        v, n, uv, c, t = prev["OCCHIO"]
        if side == 1:
            check_winding("occhio", v, t, center=(0, 0, 0))
        Bm = look_basis(np.asarray(gaze, float))
        sc.add(v, n, uv, c, t, M=Bm, T=head_c + ec, base=(1, 1, 1), tex=eye_tex, spec=1.2, rough=0.05)
        for lid, a in (("PALPEBRA_SU", math.radians(-20 + 58 * blink)), ("PALPEBRA_GIU", math.pi + math.radians(25))):
            v, n, uv, c, t = prev[lid]
            if side == 1:
                check_winding(lid.lower(), v, t, center=(0, 0, 0))
            sc.add(v, n, uv, c, t, M=rot((1, 0, 0), a), T=head_c + ec, base=skin, spec=0.2)
    for name in ("CIGLIO_SX", "CIGLIO_DX"):
        v, n, uv, c, t = prev[name]
        check_winding(name.lower(), v, t, expect=(0, 0, 1))
        side = 1 if name.endswith("SX") else -1
        bc = G.build_brow(side)[1]
        sc.add(v, n, uv, np.ones((len(v), 4)), t, T=head_c + bc, base=(0.12, 0.07, 0.05), spec=0.05)
    v, n, uv, c, t = prev["CAPELLI"]
    check_winding("capelli", v, t, center=(0, 0.0, -0.02))
    sc.add(v, n, uv, np.ones((len(v), 4)), t, T=head_c, base=(1, 1, 1), tex=load_tex("capelli_a.jpg"), spec=0.5, rough=0.35, double=True)
    v, n, uv, c, t = prev["BUSTO"]
    check_winding("busto", v, t, center=(0, 0.3, 0))
    sc.add(v, n, uv, np.ones((len(v), 4)), t, T=pelvis, base=skin, spec=0.2, rough=0.5)
    v, n, uv, c, t = prev["VESTITO"]
    check_winding("vestito", v, t, center=(0, 0.2, 0))
    sc.add(v, n, uv, np.ones((len(v), 4)), t, T=pelvis, base=(1, 1, 1), tex=load_tex("raso_a.jpg"), spec=0.6, rough=0.3, double=True)
    v, n, uv, c, t = prev["COLLANA"]
    sc.add(v, n, uv, np.ones((len(v), 4)), t, T=pelvis, base=(0.95, 0.75, 0.4), spec=1.5, rough=0.2)
    # braccia appoggiate al tavolo (capsule) + mani
    v, n, uv, c, t = prev["MANO_" + hand_pose]
    check_winding("mano", v, t, center=(0, 0.06, 0))
    for side in (1, -1):
        sh = pelvis + G.SHOULDER * np.array([side, 1, 1])
        wrist = np.array([side * 0.11, 0.8, 0.27])
        elbow = np.array([side * 0.19, 0.84, 0.06])
        for a, b, r0, r1 in ((sh, elbow, 0.032, 0.027), (elbow, wrist, 0.026, 0.021)):
            cm = G.capsule_mesh(a, b, r0, r1, NS=16, NR=6)
            cv, cuv, cc, ct = cm.arrays()
            sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=skin, spec=0.2)
        fwd = np.array([-side * 0.25, 0.0, 1.0])
        fwd /= np.linalg.norm(fwd)
        palm = np.array([0, -1.0, 0])
        M = np.stack([np.cross(fwd, palm), fwd, palm], 1)
        hv, hn, ht = v.copy(), n.copy(), t.copy()
        if side == 1:     # la sua sinistra: mano specchiata
            hv[:, 0] *= -1
            hn[:, 0] *= -1
            ht = ht[:, [0, 2, 1]]
        sc.add(hv, hn, uv, c, ht, M=M, T=wrist, base=skin, spec=0.2)
    # tavolo (piano) per riferimento
    tv = np.array([[-0.5, 0.76, -0.1], [0.5, 0.76, -0.1], [-0.5, 0.76, 0.9], [0.5, 0.76, 0.9]])
    sc.add(tv, np.tile([0, 1.0, 0], (4, 1)), np.zeros((4, 2)), np.ones((4, 4)), np.array([[0, 2, 1], [1, 2, 3]]), base=(0.85, 0.83, 0.8), spec=0.05)
    return sc, head_c


if __name__ == "__main__" and "scena" not in sys.argv[1:]:
    prev = G.main()
    args = sys.argv[1:]
    om = 1.0 if "bocca" in args else 0.0
    sm = 1.0 if "sorriso" in args else 0.0
    bl = 1.0 if "blink" in args else 0.0
    sc, hc = build_scene(prev, om, sm, bl)
    eye = np.array([0.0, 1.22, 1.35])
    a = render(sc, eye, hc + np.array([0, -0.18, 0]), W=560, H=700, fov=32)
    b = render(sc, hc + np.array([0.0, 0.0, 0.42]), hc + np.array([0, -0.005, 0]), W=420, H=520, fov=36)
    if "viso" in args:
        Image.fromarray(render(sc, hc + np.array([0.0, 0.0, 0.33]), hc + np.array([0, -0.02, 0]), W=700, H=700, fov=30)).save(os.path.join(HERE, "anteprima_viso.png"))
    c = render(sc, hc + np.array([0.36, 0.03, 0.22]), hc + np.array([0, -0.01, 0]), W=420, H=520, fov=36)
    out = Image.new("RGB", (560 + 420 + 420, 700), (30, 30, 30))
    out.paste(Image.fromarray(a), (0, 0))
    out.paste(Image.fromarray(b), (560, 0))
    out.paste(Image.fromarray(c), (980, 0))
    out.save(os.path.join(HERE, "anteprima_giulia.png"))
    print("anteprima salvata")


# ---------------------------------------------------------------- anteprima della scena del livello 2 (inquadratura)

def ik(a, target, l1, l2, pole):
    d = target - a
    dist = min(max(np.linalg.norm(d), 0.02), l1 + l2 - 0.002)
    dr = d / np.linalg.norm(d)
    x = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(l1 * l1 - x * x, 0))
    pp = pole - a
    pp = pp - dr * pp.dot(dr)
    pp /= np.linalg.norm(pp)
    return a + dr * x + pp * h, a + dr * dist


def scene_level(prev, down=False):
    sc = Scene()
    root = np.array([0, 0, -1.38])
    lean = rot((1, 0, 0), 0.08)
    pelvis = root + np.array([0, 0.56, 0])
    skin = (0.9, 0.7, 0.6)
    # testa: girata verso il giocatore
    neck = pelvis + lean @ G.NECK_BASE
    eye = np.array([0, 1.22, 0.0])
    hc0 = neck + lean @ G.HEAD_FROM_NECK
    dvec = eye - hc0
    yaw = math.atan2(dvec[0], dvec[2])
    pitch = math.atan2(dvec[1], math.hypot(dvec[0], dvec[2]))
    Rh = lean @ rot((0, 1, 0), yaw * 0.8) @ rot((1, 0, 0), -pitch * 0.75 - 0.0)
    hc = neck + Rh @ G.HEAD_FROM_NECK
    verts, n_full, col, tris, d_open, d_smile = prev["testa"]
    vv = verts + d_smile * 0.35
    sc.add(vv, G.normals_of(vv, tris), np.zeros((len(vv), 2)), col, tris, M=Rh, T=hc, base=skin, spec=0.25, rough=0.45)
    eye_tex = load_tex("occhio_a.jpg")
    for side in (1, -1):
        ec = G.eye_center(side)
        v, n, uv, c, t = prev["OCCHIO"]
        sc.add(v, n, uv, c, t, M=Rh, T=hc + Rh @ ec, base=(1, 1, 1), tex=eye_tex, spec=1.2, rough=0.05)
        for lid, a in (("PALPEBRA_SU", math.radians(-20)), ("PALPEBRA_GIU", math.pi + math.radians(25))):
            v, n, uv, c, t = prev[lid]
            sc.add(v, n, uv, c, t, M=Rh @ rot((1, 0, 0), a), T=hc + Rh @ ec, base=skin, spec=0.2)
    for name in ("CIGLIO_SX", "CIGLIO_DX"):
        v, n, uv, c, t = prev[name]
        side = 1 if name.endswith("SX") else -1
        bc = G.build_brow(side)[1]
        sc.add(v, n, uv, np.ones((len(v), 4)), t, M=Rh, T=hc + Rh @ bc, base=(0.12, 0.07, 0.05), spec=0.05)
    v, n, uv, c, t = prev["CAPELLI"]
    sc.add(v, n, uv, np.ones((len(v), 4)), t, M=Rh, T=hc, base=(1, 1, 1), tex=load_tex("capelli_a.jpg"), spec=0.5, rough=0.35, double=True)
    for name, base, tex in (("BUSTO", skin, None), ("VESTITO", (1, 1, 1), "raso_a.jpg"), ("COLLANA", (0.95, 0.75, 0.4), None)):
        v, n, uv, c, t = prev[name]
        sc.add(v, n, uv, np.ones((len(v), 4)), t, M=lean, T=pelvis, base=base, tex=load_tex(tex) if tex else None, spec=0.4, double=name != "BUSTO")
    # braccia a riposo (stesse costanti di ragazza.gd)
    hv0, hn0, huv, hc_, ht0 = prev["MANO_PIATTA"]
    for side in (-1, 1):
        sh = pelvis + lean @ (G.SHOULDER * np.array([side, 1, 1]))
        wrist = root + np.array([side * 0.22, 0.79, 0.4])
        el, w = ik(sh, wrist, 0.27, 0.245, sh + np.array([side * 0.5, -0.4, -0.35]))
        for a, b, r0, r1 in ((sh, el, 0.031, 0.027), (el, w, 0.026, 0.02)):
            cv, cuv, cc, ct = G.capsule_mesh(a, b, r0, r1, NS=16, NR=6).arrays()
            sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=skin, spec=0.2)
        cv, cuv, cc, ct = G.ellipsoid_mesh(sh, (0.036, 0.036, 0.036)).arrays()
        sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=skin)
        fwd = np.array([-side * 0.35, 0, 1.0])
        fwd /= np.linalg.norm(fwd)
        palm = np.array([0, -1.0, 0])
        Mh = np.stack([np.cross(fwd, palm), fwd, palm], 1)
        hv, hn, ht = hv0.copy(), hn0.copy(), ht0.copy()
        if side == 1:
            hv[:, 0] *= -1
            hn[:, 0] *= -1
            ht = ht[:, [0, 2, 1]]
        sc.add(hv, hn, huv, hc_, ht, M=Mh, T=w, base=skin, spec=0.2)
    # tavolo con tovaglia, piatti, candele, calice
    def box(c, s, base, spec=0.1):
        c = np.asarray(c, float)
        hx, hy, hz = np.asarray(s, float) / 2
        corners = np.array([[x, y, z] for x in (-hx, hx) for y in (-hy, hy) for z in (-hz, hz)]) + c
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        vs, ts = [], []
        for f in faces:
            k = len(vs)
            for q in f:
                vs.append(corners[q])
            ts += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
        vs = np.array(vs)
        ts = np.array(ts)
        sc.add(vs, G.normals_of(vs, ts), np.zeros((len(vs), 2)), np.ones((len(vs), 4)), ts, base=base, spec=spec, double=True)
    box((0, 0.77, -0.66), (0.84, 0.004, 0.84), (0.92, 0.9, 0.86))
    box((0, 0.72, -0.24), (0.84, 0.1, 0.004), (0.92, 0.9, 0.86))
    box((0, 0.56, -1.08), (0.84, 0.42, 0.004), (0.92, 0.9, 0.86))
    for z in (-0.45, -0.76):
        cv, cuv, cc, ct = G.ellipsoid_mesh((0, 0.78, z), (0.145, 0.012, 0.145)).arrays()
        sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=(0.95, 0.95, 0.93), spec=0.5)
    for (x, z, h) in ((0.2, -0.62, 0.2), (0.28, -0.7, 0.13)):
        cv, cuv, cc, ct = G.capsule_mesh((x, 0.772, z), (x, 0.772 + 0.135 + h, z), 0.011, 0.011).arrays()
        sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=(1, 0.95, 0.85))
    cv, cuv, cc, ct = G.capsule_mesh((-0.2, 0.772, -0.82), (-0.2, 0.98, -0.82), 0.03, 0.04).arrays()
    sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=(0.5, 0.1, 0.15), spec=0.8)
    # sedia di lei
    box((0, 0.78, -1.64), (0.4, 0.46, 0.05), (0.36, 0.05, 0.08))
    box((0, 1.03, -1.66), (0.46, 0.06, 0.06), (0.3, 0.2, 0.15))
    # io: busto, gambe, telefono, mani
    shirt, jacket = (0.78, 0.86, 1.0), (0.1, 0.11, 0.14)
    cv, cuv, cc, ct = G.ellipsoid_mesh((0, 0.82, 0.08), (0.17, 0.26, 0.105)).arrays()
    sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=shirt)
    for s in (-1, 1):
        cv, cuv, cc, ct = G.ellipsoid_mesh((s * 0.125, 0.82, 0.07), (0.085, 0.26, 0.072)).arrays()
        sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=jacket)
        cv, cuv, cc, ct = G.capsule_mesh((s * 0.1, 0.57, 0.06), (s * 0.115, 0.6, -0.44), 0.078, 0.078).arrays()
        sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=(0.12, 0.12, 0.14))
    box((0, 0.665, -0.23), (0.36, 0.008, 0.3), (0.95, 0.95, 0.92))
    PP = np.array([0.0, 0.73, -0.15])
    nn = (eye - PP) / np.linalg.norm(eye - PP)
    bx = np.array([1.0, 0, 0])
    by = np.cross(nn, bx)
    by /= np.linalg.norm(by)
    corners = [PP + bx * sx * 0.037 + by * sy * 0.078 + nn * 0.0045 for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    pv = np.array(corners)
    pt = np.array([[0, 2, 1], [0, 3, 2]])
    sc.add(pv, np.tile(nn, (4, 1)), np.zeros((4, 2)), np.ones((4, 4)), pt, base=(0.3, 0.8, 0.5), spec=0.0, double=True)
    hv0, hn0, huv, hc_, ht0 = prev["MANO_PIATTA"]
    for (wrist, fwd, palm, el, mirror) in ((PP - by * 0.12 - nn * 0.016 + bx * 0.008, by, nn, np.array([0.21, 0.79, 0.03]), False),
                                          (np.array([-0.15, 0.69, -0.13]), np.array([0.25, 0, -1.0]), np.array([0, -1.0, 0]), np.array([-0.21, 0.79, 0.03]), True)):
        fwd = fwd / np.linalg.norm(fwd)
        palm = palm - fwd * palm.dot(fwd)
        palm /= np.linalg.norm(palm)
        Mh = np.stack([np.cross(fwd, palm), fwd, palm], 1) * 1.12
        hv, hn, ht = hv0.copy(), hn0.copy(), ht0.copy()
        if mirror:
            hv[:, 0] *= -1
            hn[:, 0] *= -1
            ht = ht[:, [0, 2, 1]]
        sc.add(hv, hn, huv, np.ones((len(hv), 4)), ht, M=Mh, T=wrist, base=(0.85, 0.65, 0.52))
        cv, cuv, cc, ct = G.capsule_mesh(el, wrist - fwd * 0.012, 0.042, 0.042).arrays()
        sc.add(cv, G.normals_of(cv, ct), cuv, cc, ct, base=jacket)
    return sc


def cam_view(sc, pitch_deg, W=640, H=360, fov=55.0):
    eye = np.array([0, 1.22, 0.0])
    p = math.radians(pitch_deg)
    target = eye + np.array([0, math.sin(p), -math.cos(p)])
    return render(sc, eye, target, W=W, H=H, fov=fov, light=(0.2, -0.3, 1.0))


if __name__ == "__main__" and "scena" in sys.argv[1:]:
    prev = G.main()
    sc = scene_level(prev)
    a = cam_view(sc, -8.0, fov=44.0)
    b = cam_view(sc, -70.0, fov=58.0)
    out = Image.new("RGB", (640, 720))
    out.paste(Image.fromarray(a), (0, 0))
    out.paste(Image.fromarray(b), (0, 360))
    out.save(os.path.join(HERE, "anteprima_scena.png"))
    print("scena salvata")
