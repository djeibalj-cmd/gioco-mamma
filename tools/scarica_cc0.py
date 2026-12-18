#!/usr/bin/env python3
"""Scarica asset CC0 (2K) da Poly Haven e ambientCG in assets/cc0/ e li segna in assets/cc0/elenco.tsv.

Uso (dalla cartella del progetto):
  python3 tools/scarica_cc0.py modello <id_polyhaven> [livello]
  python3 tools/scarica_cc0.py texture <id_polyhaven> [livello]   (diff, nor_gl, arm)
  python3 tools/scarica_cc0.py hdri    <id_polyhaven> [livello]
  python3 tools/scarica_cc0.py acg     <ID_ambientcg> [livello]   (Color, NormalGL, Roughness, Metalness)
Il livello serve solo per CREDITI_ASSET.md (colonna "dove").
"""
import io
import json
import os
import subprocess
import sys
import zipfile

BASE = os.path.join("assets", "cc0")


def get(url):
    r = subprocess.run(["curl", "-s", "--fail", "-L", "--max-time", "600", url], capture_output=True)
    if r.returncode != 0:
        raise SystemExit("download fallito: " + url)
    return r.stdout


def salva(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def segna(tipo, nome, sito, link, livello, peso):
    p = os.path.join(BASE, "elenco.tsv")
    righe = open(p).read().splitlines() if os.path.exists(p) else []
    righe = [r for r in righe if r.split("\t")[1:2] != [nome]]
    righe.append("\t".join([tipo, nome, sito, link, "CC0", livello, "%.1f MB" % (peso / 1e6)]))
    os.makedirs(BASE, exist_ok=True)
    open(p, "w").write("\n".join(righe) + "\n")


def main():
    tipo, ident = sys.argv[1], sys.argv[2]
    livello = sys.argv[3] if len(sys.argv) > 3 else ""
    peso = 0
    if tipo == "acg":
        data = get("https://ambientcg.com/get?file=%s_2K-JPG.zip" % ident)
        z = zipfile.ZipFile(io.BytesIO(data))
        for n in z.namelist():
            for k in ("Color", "NormalGL", "Roughness", "Metalness", "Opacity"):
                if n.endswith("_%s.jpg" % k):
                    b = z.read(n)
                    salva(os.path.join(BASE, "texture", os.path.basename(n)), b)
                    peso += len(b)
        segna("texture", ident, "ambientCG", "https://ambientcg.com/view?id=" + ident, livello, peso)
    else:
        files = json.loads(get("https://api.polyhaven.com/files/" + ident))
        info = json.loads(get("https://api.polyhaven.com/info/" + ident) or b"{}")
        nome = info.get("name", ident)
        if tipo == "modello":
            g = files["gltf"]["2k"]["gltf"]
            d = os.path.join(BASE, "modelli", ident)
            b = get(g["url"])
            salva(os.path.join(d, os.path.basename(g["url"])), b)
            peso += len(b)
            for rel, v in g.get("include", {}).items():
                b = get(v["url"])
                salva(os.path.join(d, rel), b)
                peso += len(b)
        elif tipo == "texture":
            for k in ("Diffuse", "nor_gl", "arm"):
                if k in files and "2k" in files[k]:
                    f = files[k]["2k"].get("jpg") or files[k]["2k"].get("png")
                    b = get(f["url"])
                    salva(os.path.join(BASE, "texture", os.path.basename(f["url"])), b)
                    peso += len(b)
        elif tipo == "hdri":
            f = files["hdri"]["2k"]["hdr"]
            b = get(f["url"])
            salva(os.path.join(BASE, "hdri", os.path.basename(f["url"])), b)
            peso += len(b)
        else:
            raise SystemExit("tipo sconosciuto: " + tipo)
        segna(tipo, nome + " (" + ident + ")", "Poly Haven", "https://polyhaven.com/a/" + ident, livello, peso)
    print("ok", tipo, ident, "%.1f MB" % (peso / 1e6))


if __name__ == "__main__":
    main()
