# Lucifero da GLB Hyper3D (con scheletro) -> gioco

1. `GLB=modello.glb OUT=rig godot --headless --path . -s tools/lucifero_glb/tool_dump.gd`
   (vertici, normali, uv, ossa/pesi, LOD, scheletro in rig/rig.bin + rig/rig.json)
2. in rig/: `python3 ../tools/lucifero_glb/load_rig.py` (prende il LOD1 ~190k triangoli, salva i .npy)
3. in rig/: `python3 ../tools/lucifero_glb/reweight.py`
   aggiunge le ossa AlaSinistra/AlaDestra, Coda1..5 e mette il tridente tutto sulla RightHand -> finale.bin
4. `RIG=rig GLB=modello.glb godot --headless --path . -s tools/lucifero_glb/tool_build.gd`
   scrive assets/lucifero/: lucifero_mesh.res, lucifero_ossa.json, lucifero_a/n/mr.png

In gioco (lucifero.gd, sezione "modello 3D vero") il corpo procedurale resta invisibile e fa da
regista: le sue pose muovono le ossa (IK braccia e gambe, busto, testa, ali, coda, tridente).
Se assets/lucifero/lucifero_mesh.res manca, torna il Lucifero procedurale.
