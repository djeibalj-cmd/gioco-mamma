# Crediti degli asset esterni

Tutti gli asset qui sotto hanno licenza **CC0 1.0 (pubblico dominio)**: si possono usare anche in un gioco
commerciale, senza obbligo di citazione (li citiamo lo stesso per correttezza).
Licenza: https://creativecommons.org/publicdomain/zero/1.0/
Le texture sono tutte a 2K (2048 px).

## Livello 1 - il pub (`res://assets/pub/`)

| Cosa nel gioco | Nome | Sito | Link | Licenza |
|---|---|---|---|---|
| Tavoli rotondi | Round Wooden Table 01 | Poly Haven | https://polyhaven.com/a/round_wooden_table_01 | CC0 |
| Sedie imbottite | Dining Chair 02 | Poly Haven | https://polyhaven.com/a/dining_chair_02 | CC0 |
| Lampade a sospensione | Hanging Industrial Lamp | Poly Haven | https://polyhaven.com/a/hanging_industrial_lamp | CC0 |
| Bottiglie di vino sui tavoli | Wine Bottles 01 | Poly Haven | https://polyhaven.com/a/wine_bottles_01 | CC0 |
| Pavimento in legno | Old Wood Floor | Poly Haven | https://polyhaven.com/a/old_wood_floor | CC0 |
| Muri e soffitto (intonaco) | Plastered Wall | Poly Haven | https://polyhaven.com/a/plastered_wall | CC0 |
| Pilastri in mattoni | Red Brick | Poly Haven | https://polyhaven.com/a/red_brick | CC0 |
| Panche (pelle) | Fabric Leather 02 | Poly Haven | https://polyhaven.com/a/fabric_leather_02 | CC0 |
| Luce ambiente (HDRI) | Warm Bar | Poly Haven | https://polyhaven.com/a/warm_bar | CC0 |
| Tovaglie a quadri | Fabric 080 | ambientCG | https://ambientcg.com/view?id=Fabric080 | CC0 |
| Vassoio (acciaio spazzolato) | Metal 012 | ambientCG | https://ambientcg.com/view?id=Metal012 | CC0 |

Codice che li usa: `pub_asset.gd` (caricamento, con ripiego sulla versione fatta a mano se un file manca),
`locale3d.gd` (sala), `viewmodel.gd` (vassoio), `cameriere3d.gd` (HDRI).

## Livelli 2-15 (`res://assets/cc0/`)

Scaricati con `tools/scarica_cc0.py` (elenco completo con peso in `assets/cc0/elenco.tsv`).
I modelli hanno il file `.import` con i LOD spenti: senza, Godot impiega moltissimo a importare le piante.

| Livello | Cosa nel gioco | Nome | Sito | Link | Licenza |
|---|---|---|---|---|---|
| 2 | Pavimento a spina di pesce | Herringbone Parquet | Poly Haven | https://polyhaven.com/a/herringbone_parquet | CC0 |
| 2 | Velluto di sedie e poltroncine | Velour Velvet | Poly Haven | https://polyhaven.com/a/velour_velvet | CC0 |
| 2 | Bottiglia di vino sui tavoli | Wine Bottles 01 (da `assets/pub/`) | Poly Haven | https://polyhaven.com/a/wine_bottles_01 | CC0 |
| 2, 4, 5 | Piante in vaso grandi | Potted Plant 01, Potted Plant 02 | Poly Haven | https://polyhaven.com/a/potted_plant_01 - https://polyhaven.com/a/potted_plant_02 | CC0 |
| 3, 9 | Sampietrini (strada / marciapiede) | Square Cobblestone | Poly Haven | https://polyhaven.com/a/square_cobblestone | CC0 |
| 3 | Marciapiede in pietra | Stone Pavers | Poly Haven | https://polyhaven.com/a/stone_pavers | CC0 |
| 3, 7, 10 | Intonaco (palazzi, chiesa, villa) | White Stucco | Poly Haven | https://polyhaven.com/a/white_stucco | CC0 |
| 3 | Sacchi della spazzatura | Trashbag | Poly Haven | https://polyhaven.com/a/trashbag | CC0 |
| 3 | Cassette di legno (ostacolo) | Wooden Crate 01 | Poly Haven | https://polyhaven.com/a/wooden_crate_01 | CC0 |
| 4 | Moquette dell'ufficio | Carpet 012 | ambientCG | https://ambientcg.com/view?id=Carpet012 | CC0 |
| 4, 8 | Piantina grassa sulla scrivania | Potted Plant 04 | Poly Haven | https://polyhaven.com/a/potted_plant_04 | CC0 |
| 4 | Libri sugli scaffali | Book Encyclopedia Set 01 | Poly Haven | https://polyhaven.com/a/book_encyclopedia_set_01 | CC0 |
| 4 | Lampada da scrivania | Desk Lamp Arm 01 | Poly Haven | https://polyhaven.com/a/desk_lamp_arm_01 | CC0 |
| 5 | Divano del soggiorno | Sofa 02 | Poly Haven | https://polyhaven.com/a/sofa_02 | CC0 |
| 8 | Parquet di rovere (nel 5 tolto: l'utente preferisce quello di prima) | Oak Wood Planks | Poly Haven | https://polyhaven.com/a/oak_wood_planks | CC0 |
| 6 | Pareti di roccia delle montagne | Rock Face 03 | Poly Haven | https://polyhaven.com/a/rock_face_03 | CC0 |
| 6 | Prato alpino | Rocky Terrain 02 | Poly Haven | https://polyhaven.com/a/rocky_terrain_02 | CC0 |
| 7 | Pavimento a scacchi della chiesa | Checkered Pavement Tiles | Poly Haven | https://polyhaven.com/a/checkered_pavement_tiles | CC0 |
| 7, 10 | Pietra (zoccoli, cornici, fontana) | Marble 01 | Poly Haven | https://polyhaven.com/a/marble_01 | CC0 |
| 9 | Asfalto | Asphalt 02 | Poly Haven | https://polyhaven.com/a/asphalt_02 | CC0 |
| 10 | Vialetto di ghiaia | Gravel Floor | Poly Haven | https://polyhaven.com/a/gravel_floor | CC0 |
| 11, 12 | Marmo bianco (bancone, ripiano) | Marble 021 | ambientCG | https://ambientcg.com/view?id=Marble021 | CC0 |
| 11 | Marmo grigio-azzurro (sportello) | Marble 012 | ambientCG | https://ambientcg.com/view?id=Marble012 | CC0 |
| 14 | Cemento dei muri del purgatorio | Concrete Wall 008 | Poly Haven | https://polyhaven.com/a/concrete_wall_008 | CC0 |

Non trovati / non usati (resta la versione fatta a mano):
- lampione a muro (Street Lamp 02): la lanterna non si accende, di notte sembrava finta;
- piastrelle da studio medico (livello 12): niente di adatto su Poly Haven / ambientCG;
- livelli 13 (inferno) e 15 (paradiso): sono mondi disegnati/stilizzati, roba realistica sembrava incollata;
- arena dell'Archivista e di Lucifero: lasciate come sono per non cambiare la leggibilita' dei colpi.

Codice: ogni livello carica gli asset con `pub_asset.gd` (`mat_ph`, `mat_acg`, `modello`, `modello_alto`) e,
se un file manca, tiene la versione fatta a mano.
