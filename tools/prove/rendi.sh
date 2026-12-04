#!/bin/bash
# Una schermata di gioco per livello, con un bot che gioca (SOLO per vedere la grafica, mai per tarare la difficolta').
# Uso: LAB=... FR=120 bash tools/prove/rendi.sh CARTELLA_USCITA cameriere3d fuga3d ...
# Esce CARTELLA/<scena>/_f<FR>.png. Se esce GAME OVER, abbassa FR (es. 100). ~5 minuti a livello.
LAB=${LAB:?imposta LAB}
D=$1; shift
mkdir -p $D
cd $LAB/proj
for s in "$@"; do
  mkdir -p $D/$s
  SHOT_MODE=gioca SHOT_SCENE=res://$s.tscn SHOT_FRAMES=${FR:-150} SHOT_DIR=$D/$s BOT_SKILL=1.0 timeout 900 xvfb-run -a -s "-screen 0 960x540x24" ../Godot_v4.3-stable_linux.x86_64 --path . --rendering-driver vulkan --audio-driver Dummy --resolution 960x540 --fixed-fps 30 > $D/$s.log 2>&1
  echo "fatto $s $(ls $D/$s | tr '\n' ' ')"
done
echo TUTTO
