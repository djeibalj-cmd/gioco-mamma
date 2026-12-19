# RIPRENDI DA QUI — istruzioni per il Claude che continua il progetto

Leggi tutto questo file prima di fare qualsiasi cosa. Poi leggi `PASSAGGIO_CONSEGNE.md` (dettagli tecnici livello per livello).

## 1. Il progetto
- **Rispondi alla Mamma**: gioco meme/black humor in **Godot 4.3** (GDScript, renderer Forward+), da vendere su Steam a 2-5 euro.
- Concept: la mamma ti telefona mentre sei in una situazione impossibile. Rispondi con **I / O / P** e intanto gestisci la situazione.
- L'utente non sa programmare. **Claude fa tutto**: codice, grafica 3D procedurale, texture PBR (generate in Python), audio, trailer.
- Niente modelli o asset esterni: tutto è generato dal codice.
- Codice: repository GitHub `djeibalj-cmd/gioco-mamma`, branch di lavoro **`claude/zen-ptolemy-cx8qzw`**. Lavora e fai push solo lì. **Niente pull request** se l'utente non le chiede.

## 2. Regole dell'utente (OBBLIGATORIE)
1. **Rispondi sempre in italiano.**
2. **Alla fine di OGNI richiesta completata**:
   1. fai commit e push;
   2. crea lo zip **"rispondi alla mamma N"** con tutti i livelli sbloccati;
   3. **invialo all'utente**.
   L'utente lo ha ripetuto più volte e si arrabbia se lo dimentichi.
   - N cresce di 1 a ogni consegna. **L'ultimo consegnato è il 71 → il prossimo è il 72. (Da zip 70 si consegna in 2 parti: vedi sotto)**
   - Comando (dalla cartella del repository; sostituisci N):
     ```
     sed -i 's/^const SBLOCCA_TUTTO := false/const SBLOCCA_TUTTO := true/' home3d.gd main.gd; T=$(git stash create); git archive --format=zip --prefix="rispondi alla mamma N/" -o "consegna/rispondi alla mamma N.zip" $T; git checkout home3d.gd main.gd
     ```
     Così il repository resta con `SBLOCCA_TUTTO := false` e lo zip ha `true`. Controlla con `unzip -p ... home3d.gd | grep SBLOCCA_TUTTO`.
   - Lo zip contiene il progetto Godot, non un .exe. L'utente lo esporta da solo con Progetto → Esporta, preset "Windows Desktop".
3. **Leggi ogni richiesta punto per punto e fai ESATTAMENTE quello che chiede.** Frase dell'utente: "NON VOGLIO RIVEDERE QUESTI ERRORI IN FUTURO". Prima di consegnare, **guarda le immagini** delle cose che hai cambiato (vedi sezione 5).
4. Errori visivi da non ripetere mai:
   - mani o dita staccate dal corpo, polsi storti;
   - mani che entrano dentro il corpo di un altro personaggio;
   - oggetti sospesi nel vuoto;
   - porte, semafori e ostacoli poco leggibili;
   - buche poco profonde;
   - scenari che sembrano "nel vuoto".
   Gli oggetti devono staccarsi dallo sfondo (bordini neri).
5. **Difficoltà: si tara a sensazione, come dice l'utente, SENZA bot né test.** Frase dell'utente: "non usare bot o test ascolta me e basta". I bot si usano solo per fare schermate e trailer.
6. Limiti dell'umorismo: niente battute su vittime o persone reali, nazismo, disabilità, colore della pelle.
7. Stile grafico: **realistico "da gioco odierno"**, come il livello 1. A dicembre 2026 è stata fatta una passata di realismo su tutti i livelli (sezione 4); qualsiasi cosa nuova deve stare a quel livello.
8. L'utente si scalda in fretta ("FAI BENE"): niente scuse lunghe. Fai il lavoro, controllalo, consegna lo zip, scrivi un riassunto corto in italiano semplice.

## 3. Stato del gioco (tutto funzionante)
| Liv. | Scena | Cosa |
|---|---|---|
| 1 | `cameriere3d` | cameriere col vassoio e il panino (riferimento di qualità grafica) |
| 2 | `appuntamento3d` | appuntamento con Giulia, guardi il telefono di nascosto |
| 3 | `fuga3d` | fuga dai carabinieri, corsa a corsie |
| 4 | `colloquio3d` | colloquio di lavoro, sudore e fazzoletto |
| 5 | `mamma3d` | boss: la mamma in persona in casa, ciabatte |
| 6 | `funambolo3d` | sul cavo tra le montagne, equilibrio |
| 7 | `funerale3d` | funerale |
| 8 | `call3d` | call di lavoro sul portatile |
| 9 | `patente3d` | esame di guida: semafori, buche, anatre |
| 10 | `eredita3d` | BOSS: l'eredità, zia Carmela, movimento libero sul prato |
| 11 | `aldila3d` | sportello dell'aldilà: paradiso o inferno |
| 12 | `dentista3d` | il dentista |
| 13-15 | `inferno3d`, `purgatorio3d`, `paradiso3d` | "La Divina Chiamata", il 15 è il BOSS |

- **Home 3D** (`home3d.gd`): menu, impostazioni grafiche, lingua IT/EN, controller, obiettivi, crediti.
- **Scelta livelli** a 3 pagine. Ogni pagina ha uno sfondo 3D, che è anche un'anteprima dei futuri livelli speciali:
  - pagina 1: la scena della bomba;
  - pagina 2: "Il Quiz del Milione";
  - pagina 3: "Atterraggio d'emergenza", in cabina di pilotaggio.
  Gli sfondi delle pagine 2 e 3 sono in `spoiler3d.gd`.
- **Lingua inglese**: `tools/traduzioni_en.tsv` → `lingua_en.gd` (con `tools/genera_lingua.py`). Ogni testo nuovo va aggiunto lì.
- **Trailer**: generale da 67 s più 11 mini trailer, in `tools/trailer/` (`registra.sh`, `registra_tutti.sh`, `monta.py`).

## 4. Tecnica (cose da sapere subito)
- `forme.gd`: helper di tutto.
  - `Forme.mat(chiave, texture, proprietà)`: i materiali sono in cache per CHIAVE. Due materiali diversi devono avere chiavi diverse.
  - `Forme.mi`, `rbox`, `lathe`, `sfx`, `tex`. Le texture si caricano da `assets/tex/<nome>_a.jpg`, `_n.png` e `_o.png` (R = AO, G = ruvidità).
- **Passata di realismo**:
  - `Forme.mat` aggiunge da solo un micro-dettaglio (`_dettaglio`) ai materiali senza texture. Per escluderne uno: `"liscio": true`.
  - Texture nuove in `tools/texture_realismo.py` (`dettaglio`, `prato`, `alluminio_opaco`, `roccia_infernale`, `masso_lavico`).
  - Ambienti: luce ambiente bassa, contrasto ~1.1, ombre morbide, nebbia leggera. Ambiente alto con cielo chiaro = immagine piatta; nebbia volumetrica = effetto latte.
- `livello_base.gd`: base comune dei livelli 6-15 (`make_env`, HUD, domande della mamma). I livelli 1-5 hanno il loro ambiente.
- `ragazza.gd`: personaggi seduti o di busto (Giulia, la mamma, il figlio, la zia).
  - Pose con IK delle braccia (`set_mode`).
  - Mano sulla spalla di un altro personaggio: usa `shoulder_top_global()` e `grab_dir`. Esempio in `Spoiler._mano_sulla_spalla`.
- `corpo.gd`: personaggi in piedi. `anatomia.gd`: mesh lisce dei corpi. `hud3d.gd`: HUD comune.
- Salvataggi in `user://save.cfg`. `SBLOCCA_TUTTO` in `home3d.gd` e `main.gd` sblocca tutto (solo negli zip).

## 5. Come controllare la grafica (Godot gira anche nel cloud, lento: Vulkan software)
Il kit di prova è in `tools/prove/`. **Non mettere MAI gli autoload di prova nel progetto vero**: si usano solo nella copia.
```
LAB=<cartella di lavoro tua> bash tools/prove/prepara.sh
LAB=<...> FR=120 bash tools/prove/rendi.sh <uscita> call3d patente3d
```
- `prepara.sh`: scarica Godot 4.3, copia il progetto in `$LAB/proj` e importa gli asset. Dopo ogni modifica, ricopia i file `.gd` cambiati in `$LAB/proj`.
- `rendi.sh`: produce una schermata di gioco per livello, giocato da un bot (~5 minuti a livello).
  - Se esce la schermata di GAME OVER, abbassa `FR` (es. 100).
  - Senza `SHOT_MODE` l'autoload Shot prende il controllo della scena.
- Primi piani mirati: copia uno dei `prova_*.gd` + `.tscn` e lancialo con `SHOT_MODE=prova OUT=<cartella>`. Esempi:
  - `prova_sema2` (semaforo da vicino);
  - `prova_spalla` (mano sulla spalla, 3 angolazioni);
  - `prova_spoiler` (pagine della scelta livelli: `PAGES=0,1,2`).
  Comando:
  ```
  xvfb-run -a -s "-screen 0 960x540x24" ../Godot_v4.3-stable_linux.x86_64 --path . --rendering-driver vulkan --audio-driver Dummy --resolution 960x540 --fixed-fps 30 res://prova_X.tscn
  ```

## 6. Ultime consegne
- **Zip 10**: passata di realismo su tutti i livelli (micro-dettaglio, luci e ombre, prato vero nel 10, inferno con roccia vulcanica).
- **Zip 11**: aldilà (11) meno "lattiginoso".
- **Zip 12** (richiesto dall'utente punto per punto):
  - livello 6: tolti i cartelli sulla fune;
  - livello 9: buche più piccole del 20% e **semaforo 3D vero** (cassetta rettangolare, pannello bordato, 3 lenti a cupola con visiera; quando cambia colore si accende SOLO la cupola);
  - livello 8: portatile in **alluminio opaco** vero;
  - scelta livelli pagina 3: **cabina di pilotaggio completa** al posto del vuoto (pannello sopra le teste, interruttori, porta sul corridoio, finestrini, sedili veri, fusoliera attorno al parabrezza), e la **mano della mamma appoggiata sulla spalla** del figlio (prima ci entrava dentro). Sistemata anche la pagina 2.

- **Zip 13**: dentista e assistente interi in piedi (con le gambe, fermi, mani sugli attrezzi, niente più "volo"); angelo del purgatorio rifatto come un vero angelo (tunica, ali di piume, aureola, pergamena) in cima a una scaletta di pietra.

- **Zip 14**: inferno (13) con parete di roccia infernale grezza scavata (non piu' cilindro), massi di basalto con crepe di lava al posto dei telefoni (grandi all'inizio, tanti piccoli nel III girone), lumini piu' grandi.
- **Zip 15**:
  - BOSS LUCIFERO alla fine dell'inferno (`lucifero3d.gd`, scena `lucifero3d.tscn`): arena su piattaforma nella lava, prima persona, rotolata, la mamma manda ciabatte dal cielo a ogni risposta giusta, si tirano a Lucifero (in testa fa piu' male). Attacchi: schiacciata, spazzata, palla di fuoco, ruggito (fase 2), salto + meteore + picchiata. 3 tentativi (`Commedia.tentativi`), a 0 si rifà l'inferno.
  - PURGATORIO RIFATTO da zero: parkour in prima persona su una montagna a spirale (vedi PASSAGGIO_CONSEGNE).
- **Zip 16**: purgatorio sistemato dopo le critiche ("fa pena", "sembra fatto da un bambino dell'asilo"):
  - non si vede piu' dentro la montagna (facce girate verso fuori + collisione solida a cilindri che la roccia non supera mai);
  - salita sicura (`_free_at` prova piu' punti d'arrivo, se non c'e' posto non sale) + anti-incastro (dopo 0.25 s dentro qualcosa ti tira fuori); se l'appiglio crolla ti lasci;
  - bivio: riquadro grande con domanda e le 3 risposte SINISTRA/CENTRO/DESTRA (ordinate come le vedi); la risposta conta quando premi SPAZIO per salire (prima puoi cambiare); al bivio la mamma non chiama;
  - telefono (tutti i livelli): tra una domanda e l'altra le righe vuote I/O/P spariscono (l'utente le aveva prese per "una domanda senza domanda");
  - mani appese: palmo SOPRA la pietra (`MANO_PIATTA`), occhi 12 cm sopra il bordo;
  - grafica: montagna rugosa con colori, lastre con corpo di roccia + lastricato + speroni, anime vere in piedi che pregano (superbi col masso), cipressi e giunchi sulla spiaggia; dettagli piccoli spariscono da lontano (`_far`) per non appesantire;
  - livello extra **13 BIS - LUCIFERO** nel menu (pagina 4, si sblocca col 13): Lucifero subito, 3 tentativi, finiti si riprova Lucifero (`Commedia.bis`).
- **Zip 17**: Lucifero migliorato:
  - ciabatta a OGNI risposta giusta alla mamma: fascio di luce bianca divina (`_divine_beam`) davanti al giocatore, la ciabatta scende dal cielo; il fascio resta finche' non la raccogli. Prima SHIFT tirava la ciabatta (sprecata): ora si tira con CLIC o F;
  - spazzata: sempre 180 gradi ma corta (`SWEEP_R` 4.6, attacco ravvicinato);
  - SHIFT = scatto con barra FIATO come il livello 5;
  - forcone vero a 3 punte con punte a freccia (niente piu' polpetta), coda biforcuta con 2 punte a freccia;
  - lava nuova (croste di basalto e crepe incandescenti, shader in `_build_lava`), pavimento di basalto vulcanico (`basalto_vulcanico_*` da `tools/texture_realismo.py`);
  - export GLB di Lucifero per Meshy: `tools/prove/prova_export.gd` (l'utente vuole farsi fare un modello migliore da un'altra IA; se manda un .glb, importarlo e attaccarci forcone/attacchi).
- **Zip 18**: Lucifero rifatto dalla FOTO dell'utente (diavolo realistico: culturista rosso, corna da caprone scure, ali da pipistrello con artigli, perizoma di cuoio strappato, gambe da capra brune, zoccoli neri):
  - busto in un pezzo solo con i muscoli scolpiti (`torso_point`, pettorali, addominali, trapezi, dorsali); deltoidi allungati lungo il braccio; braccia piu' grosse;
  - testa piu' cattiva (arcata a V, zigomi, mascella), corna nuove all'indietro; perizoma (`_build_loincloth`, i pannelli seguono le ginocchia);
  - ali: membrana smerlata e un po' gonfia, artiglio sul polso e in punta alle dita;
  - pavimento dell'arena: scoria vulcanica dalla foto dell'utente (`scoria_vulcanica_*`, shader `_floor_mat` a due scale + chiazze), niente crepe accese; la lava l'utente la vuole COSI'.
  - L'utente forse prova a farsi un .glb da Meshy con la stessa foto: se lo manda, importarlo.
- **Zip 19**: l'utente: "non ci siamo ancora" sul pavimento. Ora:
  - pavimento con PARALLASSE vera (`_floor_mat`: ray-march sulla mappa `scoria_vulcanica_h.png`, grumi profondi 7 cm, entro 22 m), piu' chiaro, tre scale + chiazze, luce principale meno arancione;
  - massi attorno: facce sempre girate verso fuori (prima uno si vedeva vuoto dentro), tagli meno piatti, speroni meno schiacciati/allungati, crepe meno accese.
  - Prova: `tools/prove/prova_arena.gd` (arena senza HUD, 8 viste).
- **Zip 20**: Lucifero e' il MODELLO 3D VERO dell'utente (fatto con Hyper3D, NON Meshy, con scheletro):
  - file in `assets/lucifero/` (mesh 190k triangoli con pelle animata, ossa in JSON, texture albedo/normal/metal-rough); rifarli con `tools/lucifero_glb/` (vedi LEGGIMI.md);
  - ossa aggiunte da me: AlaSinistra/AlaDestra, Coda1..5; il tridente e' tutto sulla mano destra (via i triangoli che lo cucivano al piede);
  - in `lucifero.gd` (sezione "modello 3D vero") il corpo procedurale e' invisibile e fa da regista: braccia e gambe con IK, busto, testa che guarda il giocatore, ali, coda, tridente che segue `_fork_dir`. Stessi attacchi e stesse funzioni (`head_pos`, `palm_l`, `fork_tip`...);
  - la mesh NON va compressa (`ARRAY_FLAG_COMPRESS_ATTRIBUTES` + pelle animata = mesh esplosa);
  - Hyper3D non da' animazioni: le pose sono le mie. Se l'utente manda un glb con animazioni, si possono usare quelle.
- **Zip 21**: FUOCO VERO (parole chiave dell'utente: REALISMO 3D, QUALITA', TEXTURE):
  - `fuoco.gd`: fiamme animate (flipbook 8x8 `fuoco_fb.png`), fumo (`fumo_fb.png`), braci (`scintilla.png`) da `tools/fuoco_flipbook.py`;
    palla di fuoco VOLUMETRICA (shader che ray-marcia rumore 3D dentro una sfera), passata "pelle in fiamme" per Lucifero;
  - palle di fuoco, esplosioni (palla che si gonfia e diventa fumo), meteoriti: tutto con fuoco vero;
  - onde d'urto: muro di fiamme alto 2.8 m (`WAVE_H`, shader con le lingue del flipbook) + bagliore a terra + fiamme/braci/fumo lungo il bordo;
  - aura fase 2: fiamme che escono dalle ossa del modello (`AURA_OSSA`), braci, fumo, lingue di fuoco sulla pelle;
  - spazzata `SWEEP_R` 6.8 (via di mezzo tra 9.2 e 4.6); colpo dritto lungo `SLAM_LEN` 11.5 con fila di fiammate a terra (`_eruzione`);
  - inizio fase 2: tutte le ciabatte per terra prendono fuoco e spariscono (`_brucia_ciabatte_a_terra`).
- **Zip 22** (ultimo):
  - CRASH a meta' scontro risolto: entrando in fase 2 da una ciabatta lanciata, `_brucia_ciabatte_a_terra` liberava ciabatte mentre `_update_slippers` le scorreva. Ora e' `call_deferred` + controlli `is_instance_valid`. Provato con bot: 3 semi x 15000 fotogrammi, 0 errori;
  - RAGGIO DIVINO rifatto (`_divine_beam` in lucifero3d.gd): 4 strati di luce con bordi morbidi e striature, pozza di luce a terra, nebbiolina paradisiaca (`assets/tex/nebbia.png`), veli che scendono, polvere d'oro, faro + luce;
  - `tools/esporta/esporta_glb.tscn`: esporta in .glb i modelli (giulia, mamma, figlio, zia_carmela, selezionatrice, angelo, ciabatta_mamma, auto) con 4 foto ciascuno, per farli rifare all'utente con Hyper3D come Lucifero. Dentista, prete, esaminatore ecc. sono gli stessi corpi con altri colori.
  - **Zip 23**: raggio divino piu' stretto (`BEAM_K` 0.55), ciabatta che cade in ~0.4 s (da 10 m a 24 m/s), il raggio si spegne appena tocca terra (resta il bagliore piccolo), si prende anche quando e' quasi a terra.
  - **Zip 24**: raggio di nuovo 'nebuloso' come piaceva all'utente (`BEAM_K` 0.85) ma impatto a terra piccolo (pozza 3.4 m, nebbiolina con anello 0.75 m), si spegne in 0.7 s dopo l'atterraggio.
  - **Zip 25**: BOSS DEL PURGATORIO "L'ARCHIVISTA DELLE COLPE" (epico fuori, meme dentro; scelto con l'utente):
    - `archivista.gd` = modello SEGNAPOSTO (statua di marmo fluttuante, benda d'oro, ali di pagine, registro volante, timbro). L'utente lo rifara' con Meshy/Hyper3D (rig in T-pose: braccia, testa, ali) e va agganciato come Lucifero (zip 20). API: `play`, `head_pos`, `libro_pos`, `mano_l`, `hurt`.
    - `archivista3d.gd` (estende lucifero3d.gd): terrazza di marmo sopra un mare di nuvole al tramonto, montagne innevate, colonne spezzate, ombre lunghe (PSSM 4), nebbia volumetrica leggera. Mosse: raffiche di pagine, TIMBRO celeste (lascia "DELUSA"), faldoni che cadono (fanno da riparo), fase 2 al 50%: muro di luce, onde di luce, CHIAMATE PERSE a spirale. Meme: si ferma educato quando la mamma chiama, frasi da archivio. Morte: si dissolve, l'ultima pagina dice "Comunque ti vuole bene".
    - flusso: in cima al purgatorio -> archivista3d (3 tentativi). Finiti: si riparte da META' SALITA (`Commedia` "meta"=1, `purgatorio3d._punto_meta`). Il paradiso si sblocca battendo il boss.
    - menu: scheda "14 BIS - L'ARCHIVISTA" (`BIS2` 16). Testi EN aggiunti. Texture da `tools/archivista_tex.py`.
    - l'utente vuole: REALISMO dell'arena (texture, ombre, luci, profondita') e mosse; il modello conta poco (lo fa lui).
    - SALITA DEL PURGATORIO rifatta (richiesta utente: realismo massimo, niente "palle di natale"):
      parete di roccia vera (mesh 340x~180 con contrafforti, strati a gradoni, blocchi, fratture; shader triplanare
      `_roccia_mat` con texture `rupe_*`), via i massi tondi sul fianco (i massi rimasti hanno le facce girate giuste);
      lastre di CEMENTO (`cemento_*`), mensole di roccia sotto (`_mensola`), via il contorno nero; ai piedi PRATO
      (`_prato_mat` + 9000 ciuffi d'erba `ciuffo_erba.png`), niente mare/barca; NEBBIA GRIGIA a distanza
      (fog depth 18-85 m), confine invisibile `PRATO_R`. Texture da `tools/purgatorio_tex.py`.
      BIVI: niente cartelli; parete divisa in 3 corsie da righe dipinte (parete + bordo + pavimento), risposte
      scritte sulla parete (Label3D figli della lastra).
  - MODELLI GLB DELL'UTENTE (`tools/modelli_glb/tool_statico.gd`, file in `assets/modelli/`):
    - `auto_*` (Hyper3D, ~150k triangoli + LOD): usata in patente3d per auto parcheggiate e ferme
      (`Auto3D.build_vera`, vernice ricolorata via shader). L'auto del giocatore e quelle dell'eredita' restano procedurali.
  - zip 26: PERSONAGGI VERI CON SCHELETRO (GLB Hyper3D, 52 ossa tipo Mixamo, texture PBR):
    - `tools/modelli_glb/tool_rig.gd` (GLB NOME TRIS TEX) -> `assets/modelli/NOME_rig.res` (pelle non compressa),
      `NOME_ossa.json`, `NOME_a.jpg/_n.png/_mr.png`. Fatti: mamma, figlio, zia (non in T-pose, va bene), giulia, archivista.
    - `umano_vero.gd`: il personaggio procedurale (ragazza.gd/corpo.gd) diventa invisibile e muove lo scheletro
      (busto e testa ripartiti sulle ossa, braccia IK verso i polsi, mano orientata dita+palmo, dita chiuse secondo la
      posa, gambe IK verso i piedi del Corpo; seduta: cosce avanti). Si attiva con `rag.modello = "mamma"` o
      `corpo.modello = ...` prima di add_child; `rag.modello_piedi = true` = in piedi senza Corpo.
      Attivo in: appuntamento (giulia), mamma3d (figlio+mamma), eredita (figlio+zia), paradiso (mamma),
      scantinato e spoiler (figlio seduto + mamma in piedi). NON per angelo, prete, esaminatore, dentista (stessa variante "figlio").
    - ARCHIVISTA: modello vero in `archivista.gd` (`_build_modello`, `_place_modello`, scala 3.75); registro, timbro,
      aureola e aura restano procedurali; le mani procedurali seguono quelle vere.
  - zip 26, richieste dopo i test dell'utente:
    - purgatorio: pianoro della cima solo sopra la vetta (prima ci si sbatteva la testa), rampe delle frane = una superficie
      liscia unica (`_ramp_liscia`, collisione trimesh), salto -8% (JUMP_V 6.7), pugni a molla incassati in un blocco di
      roccia con la nicchia, angeli che fluttuano (niente scala), 33 domande e quelle gia' viste non tornano
      (salvate in user://save.cfg, sezione purgatorio).
    - boss: segnali a terra ROSSI (blend mix), onde d'urto alte rosse, sfere "chiamata persa" con nucleo, guscio e alone,
      pagine con alone rosso, cielo che si chiude in TEMPORALE durante lo scontro con lampi (`_meteo`, uniform buio/lampo),
      registro ORIZZONTALE con colpo preciso (`colpisce_libro`, scatola sottile).
  - zip 27: i personaggi erano "storpiati": riduzione dei poligoni troppo forte (500k -> 50k) rompeva faccia e
    cuciture delle texture. Rifatti con `TRIS=170000` (= LOD da ~93-136k triangoli, identico all'originale a vista).
    NON scendere sotto ~90k triangoli con questi modelli. Sorgenti GLB: chiedere all'utente (non sono nel repo).
  - zip 28: PARADISO RIFATTO (paradiso3d.gd). Niente piu' cerchi: i 7 cieli sono PIANETI veri con la loro gravita'
    (prima persona, cammini tutto intorno anche a testa in giu'). Su ogni pianeta tocchi 3 anime -> si accende la
    stella di lancio -> ci sali e premi SPAZIO -> voli (curva di bezier) al pianeta dopo. Regole: Luna gravita' bassa,
    Mercurio sole che gira (la parte illuminata brucia), Venere coppie che volano basse, Sole eruzioni, Marte meteore
    (cerchio rosso = dove cade), Giove gravita' forte + vento + fulmini, Saturno schegge di ghiaccio dagli anelli.
    Da Saturno: scala d'oro e volo finale (Stelle Fisse, Primo Mobile) fino all'Empireo con la mamma (interrogatorio).
    Test visivi: $SP/proj/t_par.gd, t_par2.gd, t_par3.gd (copiare paradiso3d.gd in $SP/proj prima).
  - **IL PROSSIMO ZIP E' IL 72 (71: correzioni dopo la prova dello zip 70 — vassoio opaco senza riflesso del panino, parquet del livello 5 come prima, quadrati attorno ai bagliori del paradiso tolti (disable_fog), risposte 1/2/3 e clic col mouse in tutti i livelli (tranne i numeri in colloquio e call), tasto E della zia, pelle di Giulia, forcone di Lucifero dentro il pugno, dita del telefono nel livello 3; dettagli in PASSAGGIO_CONSEGNE.md; DA ORA LO ZIP SUPERA 400 MB, IL LIMITE DI INVIO: farlo in 2 parti con git archive, 'parte 1 di 2' = tutto tranne assets/cc0 (pathspec ':(exclude)assets/cc0'), 'parte 2 di 2' = solo assets/cc0, stesso prefisso cosi' si estraggono nella stessa cartella; 70: ASSET VERI CC0 NEI LIVELLI 2-14 (fatto di notte da solo, come chiesto dall'utente): file in assets/cc0/ (scaricati con tools/scarica_cc0.py, elenco con peso in assets/cc0/elenco.tsv, crediti in CREDITI_ASSET.md), caricati da pub_asset.gd (mat_ph/mat_acg/modello/modello_alto con dove=Pub.CC0) con ripiego sulla versione fatta a mano. Liv.2 parquet spina di pesce, velluto, piante, bottiglia; liv.3 sampietrini, marciapiede, intonaco palazzi, cassette, sacchi; liv.4 moquette Carpet012, libri, piantina, lampada da scrivania; liv.5 parquet rovere, divano Sofa 02, piante; liv.6 roccia e prato nello shader delle montagne; liv.7 pavimento a scacchi, intonaco, pietra; liv.8 parquet, piantina; liv.9 asfalto, sampietrini; liv.10 ghiaia, fontana, intonaco villa; liv.11-12 marmi ambientCG; liv.14 cemento a cassaforma. NON fatti: 13 inferno e 15 paradiso (stilizzati), arene boss, lampione a muro (lanterna spenta). I .gltf.import dei modelli sono nel repo con meshes/generate_lods=false: con i LOD accesi l'import di potted_plant_01 non finisce mai. Confronti prima/dopo in consegna/cc0/ (cartella ignorata da git). 69: PUB DEL LIVELLO 1 CON ASSET VERI CC0 (Poly Haven + ambientCG, in assets/pub, elenco in CREDITI_ASSET.md, caricati da pub_asset.gd con ripiego sulla versione fatta a mano): tavoli Round Wooden Table 01, sedie Dining Chair 02 (la Wooden Chair 01 e' un trono gotico: scartata), lampade Hanging Industrial Lamp, bottiglie Wine Bottles 01, pavimento/muri/mattoni/pelle Poly Haven, tovaglie Fabric080 e vassoio Metal012 (satinato, roughness 0.32: a specchio sembrava un disco scuro) di ambientCG, HDRI Warm Bar per luce ambiente; esposizione 1.15. Non trovati CC0: bancone (nel livello non c'e'), vassoio come modello, panino intero (c'e' solo Hamburger Buns): restano quelli fatti a mano. I .gltf vengono importati da Godot all'apertura (nel progetto di prova: --headless --import, lento). Ambiente cloud 'gioco-mamma' con api.polyhaven.com, dl.polyhaven.org, ambientcg.com, acg-download.struffelproductions.com. L'utente (notte 18/12): fare poi LO STESSO per gli altri 14 livelli da solo, scaricando senza chiedere; 68: passata grafica su TUTTI i livelli 3-15 (l'utente: 'falli tutti senza chiedere') con luci_cinema.gd: riempimento di colore opposto + controluce senza ombre e senza nebbia volumetrica, ombre morbide sulla luce principale; profondita' di campo solo nei livelli seduti (dof_lontano in livello_base, di serie 0); metalli a metallic 1, pelle con subsurface; confronto in consegna/grafica_prima_dopo_livelli.jpg; dettagli in PASSAGGIO_CONSEGNE.md; 67: PASSATA GRAFICA livelli 2-15 (richiesta dell'utente: portarli al livello del livello 1, cameriere3d.gd intoccabile; un livello alla volta e MOSTRARE il risultato prima di andare avanti) — A fatto: livello_base.make_env mette nebbia (colore dall'orizzonte del cielo) + volumetrica se qualita' >= 1, i livelli possono sovrascriverla; nebbia aggiunta anche a mamma3d e colloquio3d; livello 2 fatto: luce principale spot con ombre morbide sul viso di Giulia + controluce fredda, candele con texture 'cera' (tools/texture_cera.py); confronto in scratchpad gfx/l2_pd.png; ASPETTARE l'ok dell'utente prima dei livelli 3-15; 66: dentista nervo 1.6->1.1 s e meno frequente, tasto A/D vero e grande che pulsa (Bocca._tasto_grande); livello 7 funerale qte 1.3->1.05; mamma livello 5: ragazza.presa_bottiglia = pugno girato in avanti in 'minaccia', ciabatta lungo l'asse del pugno (corpo.gd: tallone nel pugno, punta dalla parte del pollice); 65: ronzio del livello 5 = ciabatta incastrata nei mobili che suonava urto.wav a ogni passo (ora rimbalza una volta sola) + Forme.sfx non ripete lo stesso effetto entro 50 ms; risoluzione solo 1080p (selettore tolto); cutscene boss saltabile con ESC; dialoghi (scenette) a OGNI tentativo; Telefono Azzurro a 3 cifre (PIN_LEN), squillo 1.6 s e la mamma resta di sasso mentre squilla; ciabatta in mano alla mamma presa per il tallone (corpo.slipper_grip, slipper_shift); livello 3 file finali +15% distanti; livello 4 sudore a meta' (SWEAT_SPEED); livello 6 raffiche finali max ~1.6; ICONA dell'.exe: Godot senza rcedit non la mette, quindi template Windows con icona e dati versione fatto con npm resedit (scratchpad res/icona.cjs) e usato come custom_template/release nella copia di esportazione; 64: cutscene della zia modificata dall'utente (on_roar: borsetta appesa lungo il fianco con r_hold, posa urla; reset in _dopo_cutscene); 63: schermo intero di serie (gfx schermo 2, salvataggi vecchi migrati con chiave grafica/versione 2), F11 e ALT+INVIO per finestra/schermo intero, in Finestra una risoluzione grande come lo schermo passa a schermo intero, ripiego finestra senza bordi; livello 5: fiatone e squillo si spengono da soli (in _set_mom e _update_phone), suono fisso segnalato dall'utente non riprodotto qui; unito il commit delle cutscene dei boss dall'altra chat; 61: steam/RIASSUNTO_GIOCO_PER_ALTRE_CHAT.md = riassunto da incollare in altre chat (l'utente fa le cutscene per Steam in un'altra chat); 60: press kit, idee TikTok, testi Steam con demo/DLC/requisiti, company_name nel preset Windows, Archivista fase 2 verificato; 59: prova di esportazione fatta, .exe Windows consegnato; 58: fine demo con 'in arrivo tanti nuovi livelli, aggiornamenti e DLC GRATUITI'; 57: DEMO — demo.gd (const ATTIVA, LIVELLI [5, 8, 10] = funambolo, scuola guida, Sportello Anime; scelti dall'utente), menu con lucchetto 'solo nel gioco completo', fine livello = 'FINE DELLA DEMO' + invito alla lista dei desideri; lo zip demo si fa con ATTIVA true (e SBLOCCA_TUTTO false) e si chiama 'rispondi alla mamma N - demo'; livello esclusivo per la demo: rimandato a dopo l'uscita come bonus gratis; crediti con Hyper3D Rodin e emoji Noto; 56: aggiornata la lista COSA MANCA (sezione 8) con passi Steam e marketing organico; 55: purgatorio — la rampa della frana (_ramp_liscia) arriva ESATTAMENTE all'altezza dei ripiani in t0/t1 (prima a t1 restava 10 cm sotto e lo spigolo bloccava chi camminava; verificato camminando), bordino nero dei massi 0.075; Archivista: in fase 2 le ciabatte a terra spariscono con _brucia_ciabatte_a_terra come Lucifero (_rientra_ciabatte non piu' usata); 54: inferno: a fine pozzo niente sagoma provvisoria di Lucifero, le pene spariscono e lo schermo si sfoca fino al nero (shader su CanvasLayer 95), poi lucifero3d; purgatorio: cumulo della frana APPESO alla parete su una mensola (FRANA_H 3 m sopra la cima della rampa), i massi cadono da li' sulla rampa, piu' piccoli (0.7), bordino nero (_mat_bordino_nero, cull_front perche' le facce dei massi del purgatorio guardano fuori), hitbox 0.85 e corsie 0.75 / W-0.8 con varco in mezzo; collisione della montagna = cono liscio trimesh (i cilindri impilati facevano gradini e ci si saliva); parete con effetto STRUTTURA nello shader _roccia_mat (uniform struttura 0.9, rilievo 1.7, grana fine), forma della parete invariata; tolto 'Q lumino' dalle intro; 53: tolti i lumini (inferno e purgatorio); massi dell'inferno con bordino arancione sottilissimo (next_pass _mat_bordino, spessore 0.009, approvato); inferno un po' piu' facile (62 s, gap 1.75-1.08, pioggia 3+diff*3); PECCATI rossi con -1 accanto al numero; ESC dentro un livello apre la pausa sulla scheda COMANDI di quel livello (Impostazioni.open(true, scena)) con accanto IMPOSTAZIONI; 52: purgatorio, il bivio si allarga/restringe dolcemente (ro_a/ro_b in _slab_curva), niente gradino sul bordo; 51: scenette a fumetto prima dei livelli (scenette.gd: BATTUTE per livello, una volta per partita via Engine meta 'scenette_viste'; hud3d._input le avvia all'INVIO dell'intro; i test con SHOT_MODE le saltano tranne SHOT_MODE=scenetta) — impostazione 'Pausa per i dialoghi' (gfx 'dialoghi' in impostazioni.gd): Si' = livello fermo, INVIO/clic avanti, ESC salta; No = vignette piu' piccole in basso che vanno avanti da sole mentre si gioca; fumetti nella parte bassa dello schermo (voluto dall'utente). Un livello NUOVO va aggiunto sia in Comandi.TASTI sia in Scenette.BATTUTE. Patente: razza centrale del volante verso il basso. Purgatorio: risposta sbagliata = schermo nero veloce e si riparte da start_pos (niente caduta); bivi, ripiani, muri e tratti dei pugni ora sono settori curvi (_slab_curva/_slab_giro, collisione trimesh) attaccati senza buchi; 50: schermata di inizio livello nuova (comandi.gd + hud3d._layout_intro): storia in vignetta crema 'LA SITUAZIONE', comandi a schede con tasti/mouse disegnati; le righe dei comandi si tolgono in automatico dal testo intro (Comandi.solo_storia), i tasti di ogni livello stanno in Comandi.TASTI — un livello NUOVO va aggiunto li'; approvata dall'utente; 49: screenshot Steam rivisti dall'utente: fuga, mamma in casa, funambolo, patente, dentista, Lucifero, paradiso (tolti funerale e discesa nel pozzo dell'inferno); 48: steam/brief_ai/PROMPT_PRONTI.md = prompt in inglese per Gemini (immagine) e Kling/Hailuo (5 clip video), gratis al posto di ChatGPT; 47: screenshot Steam scelti dall'utente (7: fuga col telefono, mamma in casa, funambolo, inferno, Lucifero, paradiso, funerale) + steam/brief_ai/ = testo e foto da dare a un'altra AI (ChatGPT/Sora) per key art e teaser 10-15 s; Claude non genera video: l'utente portera' le clip e il montaggio lo fa Claude; 46: steam/esempio/ = finta pagina Steam (sopra uno screenshot di Jibbers mandato dall'utente) per fargli capire dove vanno copertina, screenshot, descrizione e tag; 45: grafica Steam: copertine meme gialle con tools/genera_capsule_steam.py -> steam/capsule/ (header, small, main, vertical, library, hero, logo) e 10 screenshot 1920x1080 in steam/screenshot/ (fatti con SHOT_MODE=gioca a 1920x1080); 44: sfondo icona a tinta unita (SFONDO in genera_icona_foto.py, giallo 255,196,0 = colore del gioco; provati anche verde acqua, blu, grigio scuro); 43: icona con la ciabatta che quasi sfiora il bordo di sopra (OFFY 10, voluto dall'utente); 42: icona abbassata (OFFY 90); 41: icona piu' zoomata (SCALA 1.35, OFFX -250, OFFY 40 in genera_icona_foto.py; la mano tesa esce a sinistra, testa e ciabatta dentro); 40: ICONA FINALE approvata dall'utente: la sua foto fatta con ChatGPT (steam/icona_sorgente.png), scontornata, specchiata, cucina sfocata dietro, tutto dentro il riquadro -> tools/genera_icona_foto.py (icon.png, icon.ico, steam/icona_1024.png). genera_foto_mamma.py ora fa solo le foto delle chiamate; 39: steam/mamma_riferimento.png = foto della mamma ferma da dare a ChatGPT; l'utente fa generare li' l'icona (mamma che urla con la ciabatta alzata, posa specchiata di una foto trovata online che NON si puo' usare direttamente). Il tentativo di aprire la bocca al modello 3D e' venuto male: non riprovarlo. Quando arriva l'immagine: metterla nel riquadro arrotondato (tools/genera_foto_mamma.py, parte ICONA) e niente cornetta verde (all'utente non piace); 38: icona nuova e foto delle chiamate con la mamma vera (tools/genera_foto_mamma.py), crediti 'FIGLIO UNICO STUDIOS', ripiego load() in umano_vero._tex per il gioco esportato; 37: icone degli obiettivi (tools/genera_icone_obiettivi.py -> assets/obiettivi + steam/obiettivi), usate nel menu obiettivi e nel popup; bozza testi pagina Steam in steam/PAGINA_STEAM.md; 36: pagine scelta livelli con scritta solo 'IN ARRIVO'; 3 obiettivi boss senza danni (variabile colpito in lucifero3d.gd, messa a true in _hurt e nel danno dei bordi): ACH_INFERNO_INTATTO 'Ciabatta d'oro', ACH_PURGATORIO_INTATTO 'Zero tracce', ACH_PARADISO_INTATTO 'Riflessi effimeri' (all'utente piace l'idea di un futuro boss ambientato in sogno); 35: verso Steam — versione 1.0.0, icona (tools/genera_icona.py -> icon.png/icon.ico), schermata CREDITI vera (home3d._apri_crediti, costante AUTORE vuota: l'utente non ha ancora scelto il nome), scritta 'ANTEPRIMA · IN ARRIVO CON UN AGGIORNAMENTO GRATUITO' sulle pagine della scelta livelli (bomba/quiz/aereo restano anteprime, decisione dell'utente), schermo intero robusto su monitor non 1080p (impostazioni._schermo_intero), obiettivo ACH_POLLO; l'utente NON ha ancora l'account Steamworks: GodotSteam resta opzionale (obiettivi._steam); 34: Lucifero — il tridente del modello (triangoli lunghi e sparsi, schegge nere / pezzi invisibili) tolto da lucifero_mesh.res e sostituito dal forcone fatto a mano attaccato all'osso RightHand (_fork_geo, _fork_rest); boss mamma: niente salto, onda d'urto scura, frigoriferi dal cielo al posto del mestolo, eventi solo asciugamano/palla+vaso/scarpe infangate+tappeto/stendino del bucato (+pollo), mazzi di mosse per fase (F1 boomerang+aspirapolvere; F2 raffica 3 ciabatte dritte, scopa che ti investe con striscia a terra, pentola a pressione, frighi), posa 'spazza' in ragazza.gd, telefono che dopo il colpo rimbalza e cade a caso a 2.2-5 m dal figlio, pollo di gomma classico giallo, lancio laterale a braccio teso, vapore grigio-azzurro; 33: Paradiso — la stella non si accendeva se prendevi le anime in un ordine diverso da quello della lista (controllo fatto a meta' ciclo, ora dopo); boss: mano col telefono nel palmo (MANO_RILASSATA, non piu' pugno), lancio della mamma senza braccio dietro la testa e con meno torsione (ragazza.gd "lancia"), arena arredata (quadri, bucato, moka/ferro/mestolo/scolapasta volanti, petali a terra), frigo/porta fattibili (APRI_T 3.2 s, la mamma reagisce dopo 1.3 s e cammina), POLLO DI GOMMA che strilla (quack.wav acuto), raggi che spariscono da vicino, mosse nuove boomerang/giravolta/salto, pause piu' corte, onda d'urto di polvere opaca con particelle e petali; 32: BOSS FINALE `mamma_boss3d.gd` — la mamma gigante sulla Candida Rosa, 3 fasi, arma = telefono, 7 fastidi da mamma + pollo d'oro, finale col risveglio a letto; il Paradiso ora finisce nell'Empireo e passa al boss; scheda menu 15 BIS; modello fase 3 opzionale `mamma_mostro` da importare con tools/modelli_glb/tool_rig.gd; 31: 1/2/3 rispondono alla mamma nei livelli WASD).**

## 7. Punti aperti / da proporre
- Livello 11: il riflesso del sole sul bancone di marmo (in basso a sinistra) è un po' forte. Abbassarlo se l'utente lo chiede.
- L'utente controlla tutto fotogramma per fotogramma. Ogni modifica visiva va guardata da più angolazioni prima di consegnare.

## 8. LISTA "COSA MANCA" (verso Steam) — quando l'utente chiede "cosa manca da fare", leggi questa
- [ ] (segnalato dall'utente il 18/12) Livello 10, boss zia: il tasto E non funziona.
- [ ] (segnalato dall'utente il 18/12) Paradiso: si vedono dei quadrati intorno ai lumini / alle sfere da cercare.
- [ ] (segnalato dall'utente il 18/12) Livello 2: la pelle di Giulia sembra cartapesta, va migliorata.
- [x] **Icona/logo**: FINALE alla 40 = foto dell'utente (tools/genera_icona_foto.py). Prima, alla 38, con la mamma VERA (modello 3D) come voleva l'utente, tutto DENTRO il riquadro (niente che esce dal bordo). `tools/genera_foto_mamma.py` fa icon.png/icon.ico/steam/icona_1024.png E le 5 foto della mamma nel riquadro delle chiamate (assets/mamma/*.png) dai render in tools/render_mamma (scena con tools/render_mamma/ritratto_mamma.gd). Il modello ha la faccia fissa (sempre imbronciata): gli umori si vedono da posa/mani.
- [x] Nome nei crediti: "FIGLIO UNICO STUDIOS" (scelto dall'utente, costante AUTORE in home3d.gd).
- [ ] Monitor 2K: alla 63 schermo intero DI SERIE + F11/ALT+INVIO, nuovo .exe dato all'utente: aspetto la sua prova. Se resta con bande nere ai lati, chiedere se il monitor e' ultrawide (21:9).
- [ ] Livello 5: suono fisso dopo la chiamata al Telefono Azzurro (segnalato dall'utente, non riprodotto qui): alla 63 squillo e fiatone si spengono da soli; aspetto conferma.
- [x] Cutscene d'ingresso dei boss (zip 62-64, la zia rifatta dall'utente).
- [x] Grafica per la pagina Steam (zip 45, steam/capsule + steam/screenshot, script tools/genera_capsule_steam.py): capsule (header 920x430, small 462x174, main 1232x706, verticale 748x896), libreria (600x900, hero 3840x1240, logo), 5+ screenshot 1920x1080, icone obiettivi 256x256.
- [x] Testi della pagina Steam IT/EN (breve + lunga, demo, requisiti), tag: `steam/PAGINA_STEAM.md`. Titolo inglese "Answer Your Mom".
- [x] Icone obiettivi 256x256 (sbloccato + bloccato): `tools/genera_icone_obiettivi.py` -> `assets/obiettivi/*.png` (usate nel menu obiettivi e nel toast) e `steam/obiettivi/*.jpg` (per Steamworks). Emoji Noto Color Emoji (OFL). Ogni obiettivo NUOVO va aggiunto al dizionario ICONE dello script. La cartella `steam/` ha `.gdignore` ed e' esclusa dall'export.
- [x] Prova di esportazione (zip 59): template Godot 4.3 in ~/.local/share/godot/export_templates/4.3.stable (scaricati da GitHub, il file .tpz e' 1 GB), copia pulita del progetto (git archive + .godot del progetto di prova), `--headless --import` poi `--export-release "Windows Desktop"` e `"Linux"`. Il build Linux parte fuori da Godot: menu, funambolo, Lucifero e mamma in casa si caricano, nessun errore di texture (solo l'audio manca nel contenitore). Il .exe Windows (280 MB, pck dentro) e' stato dato all'utente in 'consegna/Rispondi alla Mamma - Windows.zip' da provare sul suo schermo 2K.
- [ ] Steam vero (GodotSteam, App ID): solo dopo che l'utente ha aperto l'account Steamworks.
- [x] Archivista fase 2: provato (zip 60), 3 ciabatte a terra prima, 0 dopo.
- [x] Press kit (steam/PRESS_KIT.md) e 20 idee per TikTok (steam/IDEE_TIKTOK.md); requisiti di sistema e demo in steam/PAGINA_STEAM.md.
- [x] Trailer per la pagina Steam: fatto dall'utente (11 secondi, gli piace).
- [ ] Prezzo (consiglio 4,99-7,99 EUR), sconto di lancio, data di uscita.
- [ ] Questionario contenuti/eta' su Steamworks (c'e' fumo/inferno/violenza cartoon, niente sangue).
- [ ] Steamworks chiede di DICHIARARE i contenuti fatti con l'IA (sezione 'AI Generated Content Disclosure'): qui ci sono personaggi 3D Hyper3D, icona fatta con ChatGPT, codice/musiche/texture generati con l'aiuto di un'IA. Va dichiarato, altrimenti Valve puo' bloccare la pagina.
- [x] Licenze controllate (zip 57): musiche, suoni e voci = sintetizzati dagli script in tools/ (genera_audio.py, audio_*.py); texture = generate dagli script tools/texture_*.py ecc. (fiamma.png, tatuaggio_mamma.png, pioggia_vetro fatte a mano col codice); font Poppins OFL; emoji Noto OFL (solo icone obiettivi); Godot MIT; personaggi e auto = Hyper3D Rodin dell'utente (VERIFICARE che il suo piano Hyper3D permetta l'uso commerciale); icona = foto fatta dall'utente con ChatGPT (ok uso commerciale). Tutto nei crediti.
- Titolo inglese: "Answer Your Mom" (gia' nel gioco in inglese).
- [ ] Salvataggi: Steam Cloud (cartella user://) + prova Steam Deck (controller c'e' gia').
- [x] Demo fatta (zip 57-58): funambolo, scuola guida, Sportello Anime.
### Passi Steam (in ordine)
1. Account Steamworks + 100 $ (Steam Direct, rimborsati dopo 1000 $ di incassi) + dati fiscali/banca.
2. Pagina "In arrivo" pubblicata il prima possibile (deve restare su almeno 2 settimane prima dell'uscita; Valve la controlla in qualche giorno) -> si raccolgono le wishlist.
3. GodotSteam + App ID + obiettivi caricati, build caricato e approvato da Valve.
4. Next Fest con la demo, poi uscita.
### Marketing organico (gratis)
- [ ] TikTok / Instagram Reels / YouTube Shorts: clip verticali di 10-20 s, una al giorno se si riesce, ogni clip = una battuta della mamma o una morte buffa. Il gioco e' un meme: e' il canale piu' importante. Link alla pagina Steam in bio ("aggiungi alla wishlist").
- [ ] Account social con lo stesso nome (FIGLIO UNICO STUDIOS) ovunque.
- [ ] Reddit: r/IndieGaming, r/indiegames, r/italygames ecc. (leggere le regole: niente spam, post con gif e storia dello sviluppo).
- [ ] Mandare chiavi/demo a YouTuber e streamer italiani di giochi indie/demenziali + press kit (logo, screenshot, gif, testo breve IT/EN).
- [ ] Curatori Steam e siti italiani di videogiochi.
- [ ] Discord del gioco (anche piccolo) per chi prova la demo.
- [ ] Devlog / "dietro le quinte" corti.
- **Zip 62**: CUTSCENE D'INGRESSO DEI BOSS (`boss_cutscene.gd`, una sola per tutti), circa 3 secondi, si salta con INVIO / SPAZIO / clic:
  la camera parte da dove guarda il giocatore, vola sul boss, lo inquadra dal basso mentre lui guarda dritto in camera;
  bande nere, flash, scossa, vignetta rossa, etichetta BOSS + nome che "sbatte" + soprannome + battuta a macchina da scrivere.
  - 5 mamma (dopo INIZIA, si gira verso il figlio e alza la ciabatta), 10 zia Carmela (alza la borsetta),
    13 Lucifero (ruggito, dopo l'atterraggio), 14 Archivista (ira), 15 mamma gigante (ciabatta alzata).
  - Nei livelli 13-15 la cutscene parte quando atterri (`_avvia_cutscene` in `lucifero3d.gd`, i figli cambiano solo `_cine_cfg`);
    durante la cutscene il tempo e le domande della mamma sono fermi. Nei livelli 5 e 10 parte dopo INIZIA (`start_play` / `_start`).
  - Testi in `tools/traduzioni_en.tsv` (sezione "cutscene d'ingresso dei boss").

