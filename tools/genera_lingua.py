#!/usr/bin/env python3
"""Genera lingua_en.gd da tools/traduzioni_en.tsv.

Formato TSV: testo_italiano<TAB>testo_inglese, scritti come letterali GDScript
(\\n e \\" come nel sorgente). Righe vuote o che iniziano con # ignorate.
Uso:  python3 tools/genera_lingua.py
"""
import os, sys

QUI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(QUI, "traduzioni_en.tsv")
OUT = os.path.join(QUI, "..", "lingua_en.gd")

def main():
    righe, visti = [], {}
    with open(SRC, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            line = line.rstrip("\n")
            if not line.strip() or line.startswith("#"):
                continue
            if "\t" not in line:
                sys.exit("riga %d senza TAB: %r" % (n, line))
            it, en = line.split("\t", 1)
            if it in visti:
                if visti[it] != en:
                    print("attenzione: chiave duplicata riga %d: %r" % (n, it))
                continue
            visti[it] = en
            righe.append('\t"%s": "%s",' % (it, en))
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("# FILE GENERATO da tools/genera_lingua.py: non modificare a mano.\n")
        f.write("# Modifica tools/traduzioni_en.tsv e rilancia lo script.\n")
        f.write("extends RefCounted\n\nconst EN := {\n")
        f.write("\n".join(righe))
        f.write("\n}\n")
    print("scritte %d traduzioni in lingua_en.gd" % len(righe))

if __name__ == "__main__":
    main()
