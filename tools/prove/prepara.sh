#!/bin/bash
# Prepara la copia di PROVA del gioco (mai toccare il progetto vero): scarica Godot 4.3 se manca,
# copia il progetto in $LAB/proj e aggiunge gli autoload di prova (Shot, ProvaPad) solo nella copia.
# Uso: LAB=/una/cartella/di/lavoro bash tools/prove/prepara.sh
set -e
LAB=${LAB:?imposta LAB}
REPO=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p $LAB/proj
if [ ! -x $LAB/Godot_v4.3-stable_linux.x86_64 ]; then
  cd $LAB && curl -sL -o g.zip https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip && unzip -q g.zip && rm g.zip
fi
cd $REPO && tar --exclude=./.git --exclude=./consegna --exclude=./tools -cf - . | (cd $LAB/proj && tar xf -)
cp $REPO/tools/prove/*.gd $REPO/tools/prove/*.tscn $LAB/proj/
cd $LAB/proj
grep -q '^Shot=' project.godot || sed -i 's|^Shot=.*||; /^\[autoload\]/a Shot="*res://shot.gd"\nProvaPad="*res://prova_pad.gd"' project.godot
# prima volta: Godot importa texture e font (senza, i font risultano vuoti)
[ -d .godot/imported ] || timeout 900 ../Godot_v4.3-stable_linux.x86_64 --headless --path . --import > /dev/null 2>&1 || true
echo pronto: $LAB/proj
