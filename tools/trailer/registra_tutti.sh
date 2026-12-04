#!/bin/bash
# registra le 11 scene di gioco per i trailer, una dopo l'altra
cd "$(dirname "$0")"
export RES=1280x720
while read n scena t fine skill; do
  [ -z "$n" ] && continue
  [ -f raw/lv$n.mp4 ] && { echo "gia' fatto lv$n"; continue; }
  ./registra.sh $scena $n $t $fine $skill < /dev/null
done <<LISTA
01 cameriere3d 13 win 0.9
02 appuntamento3d 13 lose 0.75
03 fuga3d 13 lose 0.9
04 colloquio3d 13 win 0.9
05 mamma3d 15 none 1.0
06 funambolo3d 13 lose 0.85
07 funerale3d 13 win 0.85
08 call3d 13 lose 0.8
09 patente3d 13 lose 0.85
10 eredita3d 15 none 1.0
11 aldila3d 13 win 0.85
LISTA
echo TUTTI_FATTI
