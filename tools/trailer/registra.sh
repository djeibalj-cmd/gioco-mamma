#!/bin/bash
# uso: registra.sh <scena> <num> <secondi_gioco> <win|lose|none> [skill]
SP=${SP:-$(cd "$(dirname "$0")/../../.." && pwd)/lavoro_trailer}  # cartella con Godot, proj/ (copia del gioco + shot.gd come autoload Shot) e trailer/
cd $SP
N=$2
RES=${RES:-1920x1080}
BOT_SKILL=${5:-0.85} SHOT_SEED=$N SHOT_SCENE=res://$1.tscn SHOT_MODE=regia SHOT_DIR=none REGIA_T=$3 REGIA_END=$4 \
 timeout 7000 xvfb-run -a -s "-screen 0 ${RES}x24" ./Godot_v4.3-stable_linux.x86_64 --path proj --rendering-driver vulkan \
 --resolution $RES --fixed-fps 30 --write-movie $SP/trailer/raw/lv$N.avi < /dev/null > $SP/trailer/raw/lv$N.log 2>&1
grep -E "REGIA_|SCRIPT ERROR" -A2 $SP/trailer/raw/lv$N.log
# in mp4 subito (l'avi e' enorme)
ffmpeg -nostdin -y -loglevel error -i $SP/trailer/raw/lv$N.avi -c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -c:a aac -b:a 192k $SP/trailer/raw/lv$N.mp4 && rm -f $SP/trailer/raw/lv$N.avi
echo "FATTO lv$N"
