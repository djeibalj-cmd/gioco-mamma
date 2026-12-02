#!/usr/bin/env python3
"""Aggiunge (o aggiorna) in giulia_dati.gd la sola mano "MANO_PINZA", senza rigenerare tutto Giulia.
Uso: python3 tools/aggiungi_mano_pinza.py
"""
import os, sys, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import genera_giulia as G

curl, spread, tc = G.HAND_POSES["pinza"]
data, _ = G.pack(G.build_hand(curl, spread, tc).arrays())
line = "const MANO_PINZA := %s" % G.gd_dict(data)
path = G.OUT_GD
txt = open(path).read().rstrip("\n").split("\n")
txt = [l for l in txt if not l.startswith("const MANO_PINZA ")]
txt.append(line)
open(path, "w").write("\n".join(txt) + "\n")
print("MANO_PINZA scritta in", path)
