# Passaggio di consegne (per Claude in una nuova chat)

Progetto: **Rispondi Alla Mamma**, gioco meme in Godot 4.3+ (GDScript, Forward+) da vendere su Steam a 2-5 euro. L'utente non ha esperienza di sviluppo: Claude fa tutto (idea, codice, grafica, audio, poi vendita). Lingua: italiano.

## Concept
La mamma telefona durante una situazione impossibile. Il giocatore risponde alle sue domande (tasti **I / O / P**) mentre gestisce la situazione. La chiamata e' uguale in ogni livello, cambia la situazione.
Livelli: 1 cameriere col vassoio e il panino, 2 l'appuntamento, 3 la fuga dalla polizia, 4 il colloquio di lavoro, 5 il boss "la mamma in persona", 6 il funambolo, 7 il funerale, 8 la call di lavoro, 9 l'esame di guida, 10 BOSS l'eredita' (zia Carmela), 11 lo sportello dell'aldila', 12-15 segnaposto.

## Stato
- **Livello 1: finito** (3D, prima persona, grafica realistica da gioco moderno). Aspetta il feedback dell'utente dopo la prova in Godot. Nessuno ha ancora potuto eseguire il gioco in Godot (nel sandbox di Claude non c'e'): tutto e' verificato solo leggendo il codice e con anteprime.
- **Home 3D: fatta** (`home3d.gd`): mamma che urla su una roccia, figlio sul cavo tra due montagne, pulsanti GIOCA / IMPOSTAZIONI (in arrivo) / CREDITI (in arrivo) / ESCI, scelta livelli.
- **Livello 2 (l'appuntamento): fatto in 3D e rifinito** (`appuntamento3d.gd/.tscn`). Collegato dalla home e dalla vittoria del livello 1 (INVIO). Rifinitura grafica fatta guardando schermate vere di Godot 4.3 (renderer Forward+ su Vulkan software nel cloud di Claude): luci ed esposizione ribilanciate, texture nuove, tavola apparecchiata, clienti migliori, animazione del telefono rifatta. Partita completa provata in automatico (pausa, game over, riprova, vittoria).
- **Livello 3 (la fuga): fatto in 3D** (`fuga3d.gd/.tscn`), provato con schermate vere e partita automatica. Collegato dalla home, dal menu 2D e dalla vittoria del livello 2 (INVIO). Vinto il 3 si sblocca il 4 e INVIO apre `colloquio3d.tscn`.
- **Livello 4 (il colloquio): fatto in 3D** (`colloquio3d.gd/.tscn`), provato con schermate vere, primi piani e una partita automatica; difficolta' tarata con un bot. Collegato dalla home, dal menu 2D e dalla vittoria del livello 3. Vinto il 4 si sblocca il 5 e INVIO apre `mamma3d.tscn`.
- **Livello 5 (la mamma in persona): fatto in 3D** (`mamma3d.gd/.tscn`), boss fight in casa con vista dall'alto, richiesto dall'utente al posto del vecchio concept 2D: scappare e schivare le ciabatte finche' la mamma si stanca (finale normale), piu' due finali segreti (Telefono Azzurro con minigioco del codice, nascondiglio perfetto nella montagna di panni). Provato con schermate vere e con bot; collegato dalla home, dal menu 2D e dalla vittoria del livello 4. La vecchia versione 2D resta in `main.gd` ma non viene piu' aperta.
- **Livelli 6-10: fatti in 3D** (pacchetto black humor chiesto dall'utente: "spingi sull'ironia meme / black humor dei social"). Limite deciso da Claude e detto all'utente: niente battute su persone/vittime reali, nazismo, disabilita', colore della pelle (rischio store). Provati con partite automatiche (bot) e schermate vere. Il 5 vinto apre il 6.
- **Scelta livelli a schede** (`home3d.gd`, `PER_PAGE` = 5): scheda 1 livelli 1-5 sulla scena della bomba, schede 2 (6-10) e 3 (11-15) su sfondo neutro (`neutral_bg`, lo scenario vero e' da fare). Freccette tonde `_arrow_button`, `_change_page(dir)`, tasti freccia / A / D. Le schede dei livelli sono `carta_livello.gd` (estende `riquadro.gd` per riusare i disegni delle icone; `carta_icona.gd` disegna solo l'icona, scalata). `TEMI_LIVELLI` collega ogni livello al suo tema; in `SCENES` una stringa vuota = segnaposto "IN ARRIVO".
- **Livello 10 boss "L'EREDITA'"** (`eredita3d.gd`, chiesto dall'utente al posto dell'aldila' come 10: "un boss 3D a movimento libero, non come il 5"). Tutto in 2D sul prato (x, z) e disegnato in 3D, come il livello 5: ostacoli a cerchi (`obstacles`), `_collide`, `_steer` (aggira gli ostacoli). Zia: stati `fetch, deliver, chase, swing, throw, stun, end`, decide ogni 0,25 s (`_zia_decide`), tre fasi (`phase`). Oggetti in `ITEMS` (nome, valore in migliaia, peso, tipo), lanciati dalle finestre (`_update_spawns`), desiderio della mamma (`_update_wish`, x2). `GOAL` 150. Personaggio `Corpo.new("zia")` (variante "zia" in `corpo.gd` e `ragazza.gd`: lutto, cotonatura viola, perle, borsetta al posto della ciabatta) e posa nuova `porta` in `ragazza.gd`. Taratura col bot: perfetto vince in 55-75 s; al 60% vince circa 4 su 6 (perde per l'ansia della mamma). Il meta `bot_move` serve solo alle prove.
- L'aldila' ora e' il livello 11 (`level_num` 11), ultimo per ora; la patente porta al boss, il boss all'aldila'.

## Regole di stile decise dall'utente
- Grafica realistica "da gioco odierno", non da film e non pixel-art. Mantenere lo stesso livello del livello 1.
- Tutto generato col codice (mesh procedurali, texture PBR in `tools/genera_texture.py`, audio in `tools/genera_audio.py`, ritratti in `tools/genera_mamma.py`). Niente modelli esterni, niente diritti da pagare.
- Audio: voce della mamma NON reale, ma lamento da cartone "gne gne gne".
- Tasti risposte: **I, O, P**.

## Architettura del livello 1 (da riusare per i livelli successivi)
- `cameriere3d.gd/.tscn`: scena del livello. Stati `INTRO, PLAY, FALLING, OVER`. Domande/reazioni prese da `main.gd` (`QUESTIONS`, `GOOD_REACTIONS`, `BAD_REACTIONS`).
- `hud3d.gd`: HUD riusabile (barra tempo, barra ansia, chiamata stile smartphone con foto della mamma e onde della voce, overlay inizio/fine). API: `set_time, set_ansia, set_stress, set_mood, show_question, clear_question, set_answer_timer, mark_answer, react, notice, show_overlay, hide_overlay`, flag `voice`.
- `forme.gd`: helper statici per materiali PBR, primitive, tornio e audio (`Forme.mat/put/mi/lathe/player/sfx`).
- `viewmodel.gd`: braccio, vassoio e panino in prima persona. `locale3d.gd`: ristorante a moduli. `persona.gd`: personaggi umanoidi procedurali.
- Flusso scene: `ConfigFile user://save.cfg` (`progress/unlocked`, `flow/open`). Vinto il livello 1 si sblocca il 2 e INVIO apre `appuntamento3d.tscn`; vinto il 2 si sblocca il 3 e INVIO apre `main.tscn` (livello 3 in 2D). I livelli 3-5 oggi aprono `main.tscn`.
- Ogni nuovo livello 3D va fatto come nuova scena (es. `fuga3d.gd/.tscn`), collegata in `home3d.gd` (`_start_level`), in `main.gd` (`open_intro`) e dall'"INVIO dopo la vittoria" del livello prima.

## Architettura del livello 2
- `appuntamento3d.gd`: stati `INTRO, PLAY, ENDING, OVER`. Il giocatore e' seduto (occhi in (0, 1.22, 0), guarda -Z). SPAZIO/S/giu' tenuto = guarda il telefono (`look_amt` 0..1 = testa; la camera ruota sul collo `NECK` fino a -72 gradi, FOV 44->50, messa a fuoco sul telefono). `phone_amt` = mano col telefono, molla poco smorzata (sale, supera appena, si assesta). Le risposte nell'HUD si leggono solo guardando giu' (`hud.set_peek`).
- `io_seduto.gd`: corpo seduto (giacca, cosce, tovagliolo drappeggiato), mano sinistra sul bordo del tavolo, braccio destro con IK che porta il telefono da `PHONE_REST` (coscia) a `PHONE_UP` (sotto il bordo del tavolo, girato verso `EYE_DOWN`). Presa: mano in diagonale (dita verso l'angolo in alto a sinistra). Schermo = SubViewport 384x832 (sfondo `schermo_sfondo_a.jpg` + nome, durata, onde) aggiornato solo quando lo guardi. API: `update(delta, up, voice, call_time)`.
- Luci del livello 2: candele `CANDLE_E` 0.1, lampadari `CHANDELIER_E` 0.85, luce chiave sul viso di lei 0.16, esposizione 0.95, ambiente 0.32. ATTENZIONE: con la profondita' di campo ogni riflesso puntiforme fortissimo (specchio, vetri lucidi) diventa un disco bianco enorme: per questo specchio, vetri delle finestre e bottiglie del bar hanno riflessi attenuati.
- Giulia alterna fasi `attenta` (parla/ascolta, ti guarda: se guardi giu' perde interesse e si offende) e `distratta` (menu, beve, capelli, cameriere, telefono), con avviso 0.9 s prima di rigirarsi. Interesse 0 = finale "vino in faccia" (`hud.splash()`), poi sparisce. Domande: `QUESTIONS` + `LEVEL_QUESTIONS[1]` di `main.gd`.
- `ragazza.gd`: Giulia. API `set_mode(m)`, `talking`, `look_target`, `attention`. Modi: ascolta, parla, offesa, ride, menu, beve, capelli, cameriere, telefono, vino. Pose = bersagli per mani (IK a 2 ossa), testa, sguardo, sorriso, sopracciglia; tutto smussato.
- `giulia_dati.gd` e' GENERATO da `tools/genera_giulia.py` (mesh in base64). La bocca e' una zona del viso separata che si ricostruisce sulla CPU (aperta/sorriso): niente blend shape di proposito, per non dipendere dal loro formato. Mani: 3 pose (piatta, rilassata, presa), la sinistra e' specchiata nel codice.
- `tools/anteprima_giulia.py`: rasterizzatore software per controllare viso e inquadratura senza Godot (controlla anche il verso dei triangoli: Godot vuole il senso orario visto da fuori).
- `sala3d.gd`: sala (`Sala.build`), restituisce le luci delle candele (tremolano) e le teste dei clienti (si muovono). `_cloth_mesh(half, drop, near_drop, seed)` = tovaglia drappeggiata (usata anche per il tovagliolo). ReflectionProbe una tantum per i riflessi.
- Texture del ristorante in `tools/texture_ristorante.py` (nomi propri: pavimento2, noce, velluto, notte2, quadro_ristorante, schermo2, schermo_sfondo; rifatte: carta_parati, lino, capelli, raso). Il menu di Giulia (`menu_a.jpg`) NON va rigenerato senza il font Cardo.
- Prove automatiche: Claude scarica Godot 4.3 nel suo ambiente cloud, avvia il gioco con un autoload di prova SOLO nella copia di test (mai nel progetto) e salva schermate con `--fixed-fps 30`.
- HUD (`hud3d.gd`) ha in piu': `level_title`, `notice_y` (da impostare prima di add_child), `show_meter/set_meter` (seconda barra), `set_peek`, `say(chi, frase)` (sottotitoli), `splash()`.

## Difficolta' (ritocchi chiesti dall'utente)
- Livello 1: `FALL_X` da 0.15 a 0.165 in `cameriere3d.gd` (il panino cade il 10% meno facilmente: serve il 10% di spostamento in piu').
- Livello 3: velocita' +15% (`SPEED0` 6.8 -> 7.82, `SPEED1` 9.2 -> 10.58) e ostacoli +25% (`OBST_MORE` = 1.25 divide la distanza tra le file; prima fila a 14.4 m invece di 18).
- Livello 3, equita': se una fila con due corsie bloccate arriva meno di ~0.9 s dopo la precedente, la corsia libera e' sempre a uno spostamento da una corsia libera della fila prima (`prev_free` in `_spawn`). Senza questa regola, con i nuovi valori capitavano urti impossibili da evitare.
- Verifiche fatte: livello 3 giocato da un giocatore automatico con riflessi umani (vede ~1 s avanti): valori vecchi 0-1 urti in 50 s, valori nuovi 5 urti ma vince. Livello 1 simulato (fisica identica a `cameriere3d.gd`, 1500 partite, giocatore molto bravo): arriva alla fine nel 6% delle partite con `FALL_X` 0.15, nel 20% con 0.165. Nota: verso la fine del livello 1 alcuni urti dei clienti (fino a 0.32 m/s) non sono recuperabili nemmeno con riflessi perfetti; se serve renderlo ancora piu' facile, la leva giusta e' ridurre la forza degli urti in `_shock` (con -10% si arriva al 62%).

- RITOCCHI DEL 2026-12-04 (decisi dall'utente a sensazione, SENZA bot/test: non verificarli col bot salvo richiesta):
  - Livello 1 piu' facile (era il piu' difficile del gioco): `FALL_X` 0.165 -> 0.19; urti dei clienti 0.11-0.2 x(1+0.6 diff) -> 0.08-0.15 x(1+0.4 diff); intervallo tra urti 3.0-5.0 s -1.5 diff -> 3.6-5.6 s -1.2 diff.
  - Livello 2 ti becca piu' facilmente: basta guardare giu' al 35% (era 50%); avviso "sta per guardarti" 0.45 s prima (era 0.9); attenzione 3.2-4.4 s (era 2.6-3.8), distrazioni 2.4-3.2 s (era 3.0-3.8; "beve" e "capelli" invariate per le animazioni); interesse perso quando ti becca 24+14 diff al secondo (era 18+12), recupero 2.0/s (era 2.6).
  - Livello 3 piu' ostacoli e meno corsie vuote: `OBST_MORE` 1.25 -> 1.45; file con 1 corsia bloccata ~20% (in calo verso la fine), con 2 ~50%, FILE INTERE ~28-45% dove la corsia libera ha un ostacolo basso da SALTARE (cosi' il salto serve); ostacoli bassi nelle altre corsie 40% (era 30%). Regola di equita' estesa anche alle file intere.
  - Livello 4 ti becca piu' facilmente: fazzoletto visibile da 0.4 (era 0.55), lei se ne accorge da attenzione 0.45 (era 0.6); avviso 0.5 -> 0.3 s (era 0.8 -> 0.45); lei ti guarda 2.0-2.8 s (era 1.6-2.2), distrazioni 2.1-2.8 s (era 2.4-3.2); `CAUGHT_HIT` 13 -> 17, `CAUGHT_DRAIN` 9 -> 12.
  - Livello 5 dura di piu': stanchezza della mamma ~40% piu' lenta (`FAT_RUN` 1.7 -> 1.2, `FAT_WALK` 0.55 -> 0.4, `FAT_THROW` 1.6 -> 1.15, `FAT_GOOD` 2.5 -> 1.8).

- RITOCCHI DEL 2026-12-04, livelli 6-11 PIU' DIFFICILI (a sensazione, senza bot):
  - Comune (`livello_base.gd`): tempo per rispondere alla mamma 7.0 -> 4.0 s diventa 6.0 -> 3.4 s; ansia: risposta giusta -12 (era -15), sbagliata +26 (era +22), nessuna risposta +30 (era +25). Domande piu' ravvicinate nei livelli 7-11 (`gap_min/gap_max` circa -20%), `q_slow/q_fast` dei livelli 7, 8, 10 circa -15%.
  - 6 funambolo: `MAX_LEAN` 0.56 -> 0.5; raffiche piu' forti (1.0-1.4 x(1+0.55 diff), era 0.9-1.25 x(1+0.45 diff)), avviso 0.7 s (era 0.9), piu' frequenti (3.4-5.6 s, era 4.0-6.5); aquile ogni 8-12 s (era 10-14); oscillazione naturale 0.65+0.5 diff (era 0.55+0.4).
  - 7 funerale: tempo per il tasto 1.8 -> 1.05 s (era 2.1 -> 1.25); risata +30 se sbagli (era 26), +5 anche se riesci (era 4), +10 se la mamma fa una figuraccia (era 8); eventi ogni 2.2-3.4 s (era 2.6-4.0).
  - 8 call: tempo per rispondere al capo 6.5 -> 4.0 s (era 7.5 -> 4.8); risposta sbagliata +18 figuracce (era 15), nessuna risposta +24 (era 20); domande del capo ogni 2.0-3.2 s (era 2.4-4.0).
  - 9 patente: `CRUISE` 10.5 -> 11.5 m/s; ostacoli ogni 16-25 m (era 20-30).
  - 10 eredita': zia piu' veloce (4.55 + 0.5 per fase, era 4.25 + 0.45); lanci di bomboniere piu' frequenti (fase 2: 2.2-3.6 s, fase 3: 1.3-2.4 s; era 2.6-4.2 / 1.6-2.8).
  - 11 aldila': tempo per smistare 5.5 -> 3.0 s (era 6.5 -> 3.6); ira di Dio +19 se sbagli (era 16), +15 se l'anima aspetta troppo (era 12).

- TERZO GIRO DEL 2026-12-04 (richieste precise dell'utente, a sensazione, senza bot):
  - Livello 1: avambraccio con l'orologio ben visibile (gomito `ELBOW` alzato a (0.45, -0.37, -0.2)), polso e palmo appoggiati SOTTO il vassoio (`WRIST`, `PALM_C`), dita sotto il piano. Il POLLICE E' STATO TOLTO su richiesta dell'utente: non rimetterlo.
  - Livello 3: curva di difficolta' `_diff()`: a META' livello si arriva gia' alla difficolta' che prima c'era alla fine (1.0), poi sale fino a 1.4 alla fine (velocita' fino a ~12.9 m/s, distanza tra le file limitata a diff 1.15, recupero minimo 0.4/s).
  - Livello 3 ancora piu' difficile: `SPEED0` 8.4, `SPEED1` 11.6, `OBST_MORE` 1.65, vantaggio iniziale 48, recupero (1.9 - 1.0 diff)/s, urto -32, risposta sbagliata -16, nessuna risposta -20, tempo per rispondere 5.6 -> 3.6 s.
  - Livello 7 molto piu' difficile: `q_slow` 5.2, `q_fast` 3.0, gap 1.2-2.2 s; tempo per il tasto 1.3 -> 0.75 s; risata +8 se riesci, +38 se sbagli, +6 se ti agiti, +15 se la mamma fa figuracce; eventi ogni 1.6-2.6 s (-0.8 diff); la risata cala di 1.2/s.
  - Livello 9: semafori grandi (palo 5.6 m con braccio sopra la strada, due lanterne NERE opache); si illuminano SOLO le luci (sfere unshaded r 0.27, emissione 22, niente fog) con un alone additivo colorato attorno alla luce accesa (`_alone_shader`), nessuna luce che illumini la cassetta. Buche: disco con shader `_buca_mat()` che disegna un buco VERO profondo 45 cm (pareti e fondo calcolati dal raggio della camera), ellisse 0.95 x 1.38 m allungata nel senso di marcia, bordo d'asfalto rotto chiaro attorno. Dal posto di guida la strada si vede solo da ~25 m in avanti: le buche devono leggersi da lontano; mani riorientate OGNI frame lungo il bordo del volante con il polso allineato all'avambraccio (`_update_arms`).
  - Livello 11: 1 secondo di incipit (`INCIPIT`) con "Leggi il decreto: questi vanno all'INFERNO" prima della prima anima.

## Architettura del livello 3
- `fuga3d.gd`: stati `INTRO, PLAY, CAUGHT, ESCAPED, OVER`. Corsa verso -Z (`dist`, `runner_z`), 3 corsie `Strada.LANES`, salto (`JUMP_T`, `JUMP_H`; si saltano solo gli ostacoli con meta `low`). Velocita' da `SPEED0` a `SPEED1`. `adv` = vantaggio 0..100 (urto -26, risposta sbagliata -12, nessuna risposta -15, recupero ~2.6/s). `police_gap` = distanza dell'auto che insegue (4.5 m con vantaggio 0, 30 m con 100); sirena piu' forte quando e' vicina. Domande: `QUESTIONS` + `LEVEL_QUESTIONS[2]` (due volte, escono piu' spesso).
- `strada3d.gd`: `build_module(k, quality)` modulo di 10 m (palazzi, finestre con persiane, balconi, porte, saracinesche, bar, 2 lampioni con una sola ombra, pozzanghere come Decal, panni stesi che ondeggiano, voltone ogni 5 moduli). `build_obstacle(kind, rng)`: meta `low`, `depth`, `lights`. `build_police_car()`: auto generica (niente scritte/stemmi dei Carabinieri veri, apposta), meta `lights` = [luce, mesh accesa, mesh spenta, lato].
- `corsa_mani.gd`: mani attaccate alla camera; `telefono3d.gd`: telefono condiviso con il livello 2 (`update_screen`, `set_glow`).
- Le pozzanghere NON stanno nella texture dei sampietrini (si ripeterebbero ogni metro): sono Decal con `pozzanghera_a.png` / `pozzanghera_o.png`.

## Architettura del livello 4
- `colloquio3d.gd`: stati `INTRO, PLAY, ENDING, OVER`. Seduto (occhi in (0, 1.22, 0)), `LEVEL_TIME` 60 s. Variabili: `sweat` 0..100 (sale con `SWEAT_BASE` + `SWEAT_RAMP`*progresso + ansia + domande in sospeso), `impression` 0..100, `wipe` 0..1 (SPAZIO, molla integrata a sotto-passi: con un passo solo esplodeva a pochi fps). Beccato = `wipe > 0.55` mentre `sel.attention > 0.6`. Fasi della selezionatrice: `attenta` (fa una domanda del colloquio, `INTERVIEW`, la risposta giusta e' sempre l'indice 0 prima del rimescolo, e resta finche' rispondi o scade), `reazione`, `distratta` (`DISTRACTIONS`) con avviso "rialza" (`WARN_EASY` -> `WARN_HARD`). La mamma come nel livello 2, mazzo `QUESTIONS` + `LEVEL_QUESTIONS[3]`. Finali: `vinto` (sorriso + stretta di mano, `_save_progress(5)`), `bocciato`, `sciolto`, `mamma` (la porta si spalanca, camera che si gira). Il meta `bot_wipe` serve solo alle prove automatiche.
- `ufficio3d.gd`: `Ufficio.build(root, quality)` restituisce `lancette` (ore, minuti, secondi), `porta` (cardine), `schermo`. Costanti della scrivania (`DESK_Z`, `TOP_Y`, `SEL_Z`) usate anche dal livello.
- `io_colloquio.gd`: corpo seduto in giacca antracite e cravatta blu; braccio destro attaccato alla camera (pugno con fazzoletto appallottolato e un lembo che pende per gravita') che va da `REST` a `WIPE` passando per `MID`; `shake_target` per la stretta di mano finale.
- `ragazza.gd` variante `selezionatrice`: blazer con revers a V (`Anatomia.capo` piu' gonfio + `Anatomia.bordo`), camicetta, chignon, occhiali, perle, cartellina, blocco giallo e penna. Modi nuovi: `rialza, sorride, perplessa, scrive, portatile, stretta, porta`. `menu_rest` sposta il menu (qui e' la cartellina).
- HUD: `show_meter2/set_meter2`, `show_card2/show_question2/clear_question2/set_answer_timer2/mark_answer2` (scheda della selezionatrice a sinistra, tasti 1/2/3), `set_sweat` (shader delle gocce sulla vignetta).
- Taratura: bot con riflessi umani (tempo di reazione, precisione, margine di sicurezza) su 24 semi: bravo 19/24, buono 11/24, medio 0/24 (perde in media a ~41 s). Le costanti sono tutte in cima a `colloquio3d.gd`.

## Architettura del livello 5
- `mamma3d.gd`: stati `INTRO, PLAY, ENDING, OVER`. Tutto il gioco e' in 2D sul pavimento (x, z) e poi disegnato in 3D: collisioni cerchio-rettangolo (`_collide`, `rects` da `Casa.build`), griglia `AStarGrid2D` da 0,2 m (70x55, ostacoli gonfiati del raggio della mamma) per i percorsi della mamma (`_follow`: ricalcolo ogni 0,25 s e "string pulling" con `clear_line`), linea di vista (`sees`: coprono solo gli ostacoli alti >= 1,3 m). Stati della mamma (`mom_state`): `start, chase, throw, grab, rest, pause, seek, check`. Lancio: mira presa a 0,25 s della carica (`throw_aim`, anticipo `LEAD`), rilascio a 0,47 s, parabola fino al petto, la ciabatta rimbalza sui mobili piu' alti di lei e resta a terra (la mamma la raccoglie passandoci sopra; munizioni `AMMO` con ricarica dalla tasca). `fatigue` (finale `stanca`), `anger` (velocita' e frequenza dei lanci), `stamina` del figlio, `hearts` (3).
- Nascondigli (`info["hides"]` con `stand`, `inside`, `perfect`): se lei ti ha visto entrare da poco (`SEEN_GRACE`, `SEEN_DIST`) va dritta li'; se no controlla i nascondigli normali in ordine sparso (prima quelli della stanza dove si trova). Quello `perfect` (`panni`) non lo controlla mai: dopo `PERFECT_GIVEUP` controlli si arrende -> finale `panni`.
- Telefono: `phone_state` `none / have / dial / ring`; codice casuale di 4 cifre, poi `RING_TIME` di squilli -> finale `azzurro`. Il nome chiamato e' `CALL_NAME` (solo il nome del servizio, niente logo ne' numero vero; per Steam valutare se cambiarlo con un nome inventato). Finali trovati salvati in `user://save.cfg`, sezione `finali5`.
- Muri: `_update_walls` abbassa (fino a `Casa.STUB`) ogni muro attraversato dal raggio camera -> figlio o camera -> mamma; il muro sud di casa e' sempre basso.
- Cose appese (quadri, orologio, specchi, pensili, piastrelle, asciugamano): vanno registrate con `_hang(n)`; `_attach_to_walls` le fa figlie del muro piu' vicino, cosi' scendono con il muro e NON restano sospese in aria. Ogni nuova cosa appesa DEVE passare da `_hang`.
- Porte: cornici in legno scuro (`M["stipite"]`, larghe 0.12) con due monconi fissi che restano anche quando il muro si abbassa, e soglia scura a terra (`M["soglia"]`): le porte si capiscono subito.
- Bordini neri: `Casa.contorni(cam)` aggiunge alla camera un passaggio a schermo intero (`CONTORNI_SHADER`, legge profondita' e normali: serve Forward+) che disegna una linea scura dove la profondita' salta o lo spigolo cambia direzione. Prende tutti gli oggetti, i personaggi e la base dei mobili sul pavimento.
- `casa3d.gd`: `Casa.build(root, quality)` -> `rects`, `walls`, `hides`, `phone`, `tv`, `tv_light`, `lights`. Pianta in metri: casa 14 x 11, `Z_NORD` 4,2 e `Z_SUD` 5,6 (corridoio), `X_CUCINA` 8, `X_ALCOVA` 11,5.
- `corpo.gd`: corpo intero in piedi attorno a `Ragazza` (variante `figlio`/`mamma`, `standing = true` per il busto modellato fino alla vita): bacino, gambe con IK e ciclo di corsa senza scivolamento (piede piantato per la frazione d'appoggio), vestiti della mamma (pantaloni comodi e fianchi; il maglioncino è un guscio gonfiato dal busto di Giulia con scollo a V, `Ragazza._shell`), ciabatta in mano (`hand_slipper`). Il livello imposta `speed`, `sit`, `crouch`. Pose nuove in `ragazza.gd`: `corsa, fiatone, lancia, minaccia, colpito, orecchio, guarda_tel, sconvolta, seduta_terra, abbraccia`.
- Taratura: bot che calcola le distanze vere (Dijkstra sulla griglia) da se' e dalla mamma e corre nella zona ad anello (corridoio, soggiorno, cucina), schiva i lanci con un tempo di reazione e risponde al 75%: bravo 4/5, medio 2/5, scarso 0/5; la vittoria arriva in ~62 s. I meta `bot_move`, `bot_sprint` servono solo alle prove automatiche; `press_e()` e' pubblica.

## Architettura dei livelli 6-11
- `livello_base.gd` (extends Node3D): stati `S.INTRO, PLAY, ENDING, OVER`, telefonata della mamma con le card del HUD, timer, pausa, overlay e finali. Ogni livello imposta in `_init`: `level_num`, `level_name`, `level_time`, `next_scene` ("" = ultimo), `intro_text`, `win_text`, `ansia_lose_text`, `mom_questions`, `music_file`, `q_slow/q_fast`, `gap_min/gap_max`. Hook: `_build_level`, `_before_hud`, `_after_hud`, `_update_level(delta, diff)`, `_animate`, `_level_key(k)`, `_on_start`, `_on_mom_bad(timeout)`, `_on_mom_good`, `_time_up`; helper `_begin_ending()`, `_finish(win, msg)`, `make_env`, `make_camera`. `_answer(slot)` si puo' sovrascrivere (lo fa la call).
- HUD: `show_meter/set_meter` (barra del livello), `show_card2/show_question2/...` (seconda card, es. il capo nella call), `say`, `notice`. Il tema dell'overlay si ricava dal nome dello script (`TEMI` in `hud3d.gd`, pattern 8-11 nuovi); battute e disegni dei riquadri in `riquadro.gd`.
- Grafica 6-11 (rifatta su richiesta: "la macchina sembra fatta su minecraft"): niente piu' `box` per gli oggetti visibili. Helper nuovi in `forme.gd`: `rbox(sx, sy, sz, r, seg)` (cubo arrotondato), `loft(key, sections, closed, cap, uv_m, flip, smooth)` (superficie da sezioni con lo stesso numero di punti; `smooth=false` = normali piatte), `ring(n, w, h, y0, z, e, top_in, x0)` (sezione a superellisse), `tube(key, path, r, sides)` (tubo lungo una curva; key "" = senza cache). `auto3d.gd` (`Auto3D.build(parent, colore, opts)`, davanti verso -Z; opts `targa`, `frecce`, `interno`, `scuola`, `taglio` = taglia la carrozzeria per vederci dentro, `montanti`). `arredo3d.gd` (`tree`, `cypress`, `street_lamp`, `building`). `ragazza.gd`: dizionario `look` (capelli, maglia, `calvo`, `baffi`, `barba`, `occhiali`, `cravatta`, `sudore`, `velo`, `cappello`) e modi nuovi `grembo`, `piange`; usata per esaminatore, parenti e prete. Volante della patente: le mani sono figlie del volante (`wheel`), quindi girano con lui; gli avambracci si riallineano ogni frame in `_update_arms`.
- Prove: lo script `shot.gd` della cartella di prova di Claude (non nel repo) ha bot per ogni livello: funambolo bilancia con lean/lean_v, funerale preme il tasto del QTE, call gestisce microfono e capo, patente corsie/freno, aldila' legge `cur["hell"]`. Al 80% di bravura vincono 6, 7, 8, 10; il 9 si vince guidando bene.

## Impostazioni e pausa (autoload)
- Nati come due moduli HTML/JS (`impostazioni.html`, `pausa.html`) fatti in un'altra chat e riscritti in GDScript con lo stesso comportamento: `impostazioni.gd` (autoload `Impostazioni`) e `pausa.gd` (autoload `Pausa`), registrati in `project.godot` (Impostazioni PRIMA di Pausa).
- `Impostazioni`: `open(as_pause=false)`, `close()`, `volume` (0..1, applicato al bus Master), `brightness` (0.4..1.5, filtro a tutto schermo su CanvasLayer 127 con BackBufferCopy), segnali `changed`, `closed`, `quit_requested`, `on_close` (Callable). Salva in `user://impostazioni.cfg`.
- LINGUA (IT/EN): il gioco e' scritto in italiano e i testi italiani sono le chiavi di traduzione. `lingua.gd` e' una `Translation` (locale "en") registrata da `Impostazioni._ready()`; `Impostazioni.set_lang("it"|"en")` chiama `TranslationServer.set_locale()` e salva la chiave `lingua`. Label/Button/RichTextLabel/Label3D si traducono da sole (auto-translate); i testi composti (`"... %d" % x`, concatenazioni) e quelli disegnati con `draw_string` vanno passati da `tr()` pezzo per pezzo (vedi esempi in hud3d, livello_base, mamma3d, eredita3d, riquadro). Le traduzioni sono in `tools/traduzioni_en.tsv` (italiano<TAB>inglese, scritti come letterali GDScript con `\n` e `\"`); dopo ogni modifica: `python3 tools/genera_lingua.py` rigenera `lingua_en.gd` (non modificarlo a mano). Se manca la riga intera, `lingua.gd` prova a tradurre riga per riga i testi su piu' righe. Per trovare testi non tradotti: avviare con `LINGUA=en LINGUA_LOG=1` (variabili d'ambiente) e cercare `MANCA_EN:` nella console. `project.godot` ha `locale/fallback="it"`. OGNI NUOVO TESTO di un nuovo livello va aggiunto al TSV.
- `Pausa`: `start(pos, size)` quando la partita entra in gioco, `stop()` a fine partita e in `_exit_tree()` del livello. Usa `get_tree().paused`: tutto cio' che e' nel livello si ferma da solo. ESC durante la partita viene preso da `Pausa._input` prima dei livelli. Anche Alt+Tab mette in pausa.
- OGNI NUOVO LIVELLO deve: chiamare `Pausa.start()` quando passa a PLAY, `Pausa.stop()` in `_finish` e in `_exit_tree()`. Timer: usare `get_tree().create_timer(t, false)` (con `false`, altrimenti scattano anche in pausa). Pulsante pausa: di default a (864, 35), a sinistra della barra dell'ansia dell'HUD 3D; nei livelli 2D `main.gd` lo mette a (1196, 2) piu' piccolo.

## Controller, grafica, obiettivi (autoload)
- Ordine degli autoload in `project.godot`: `Pad`, `Impostazioni`, `Obiettivi`, `Pausa`.
- `pad.gd` (`Pad`): traduce joypad -> tasti finti (`Input.parse_input_event`, con meta "pad" per distinguerli dalla tastiera vera). Mappe: `MAPPA_MENU` (Impostazioni/Obiettivi aperti, nessun HUD, o overlay dell'HUD visibile), `MAPPA_GIOCO`, eccezioni per scena in `MAPPE`, legende in `LEGENDE`. Toglie gli eventi joypad dalle azioni `ui_*` (altrimenti doppio input). API: `in_uso`, `device_changed`, `stick()`, `asse_x()`, `vibra()`, `icona(nome)`, `legenda(scena, font)`, `connesso()`. L'HUD si mette nel gruppo `hud3d`. OGNI NUOVO LIVELLO: aggiungere in `MAPPE`/`LEGENDE` se usa tasti diversi da I/O/P, SPAZIO, frecce, SHIFT, E; per i movimenti analogici leggere `Pad.stick()`/`Pad.asse_x()`.
- Home: pulsanti focalizzabili (anello arancione + ingrandimento), `_focus_default()` al primo tasto di navigazione, `page_cards` per cambiare pagina col cursore.
- `Impostazioni`: volumi per bus (`BUS` = Master, Musica, Effetti, Voci; i bus li crea il modulo; `Forme.player` mette "musica*"/coro su Musica, gli stream vuoti (voci generate) su Voci, il resto su Effetti; `Forme.sfx` mette mamma_/lei_/capo_/zia_ su Voci). Grafica in `gfx` (schermo, risoluzione, vsync, qualita 0-3, fps, vibrazione, mostra_fps). `qualita_livelli()` = min(qualita, 2): i livelli ora hanno `var QUALITY: int = Impostazioni.qualita_livelli()` invece della costante. `_apply_graphics()` regola viewport (MSAA, FSR, atlanti ombre) e RenderingServer; ogni `WorldEnvironment` che entra nell'albero viene regolato da `_quality_env` (valori originali salvati nella meta `q_orig`). Variabile d'ambiente `QUALITA=0..3` per i test. Con `SHOT_MODE` impostata non tocca la finestra.
- `obiettivi.gd` (`Obiettivi`): `LISTA` (id = nome API Steam), `sblocca(id)`, `conta(nome)`, `risposta(giusta)` e `fine_livello(scena, vinto, errori, ansia)` chiamati dall'HUD (`mark_answer`, `show_overlay` win/lose), `finale5(kind)` da mamma3d. Con `SHOT_MODE` impostata non sblocca nulla (trailer, schermate), tranne i test del controller (`SHOT_MODE=pad...`). OGNI NUOVO LIVELLO: aggiungere la scena a `LIVELLI` e un obiettivo `ACH_LVn` (+ traduzioni nel TSV).

## Trailer (`tools/trailer/`)
- `cartelli.py` -> `cards/*.png` (cartelli 1920x1080: chiamata, frasi, logo, cartello di ogni livello, scritta meme, cartello finale).
- `registra.sh <scena> <NN> <secondi> <win|lose|none> [bravura]` registra una partita col Movie Maker di Godot (`--write-movie`, `--fixed-fps 30`) in `raw/lvNN.mp4`. Lavora su una COPIA del progetto (`$SP/proj`) che ha in piu' `shot.gd` come autoload `Shot` con `SHOT_MODE=regia`: aspetta l'intro, gioca col bot del livello, dopo N secondi forza vittoria (porta `t_play` a fine tempo) o sconfitta (`_finish(false, ...)`), stampa `REGIA_INIZIO`/`REGIA_FINE` (fotogrammi) e chiude.
- `registra_tutti.sh` fa gli 11 livelli (salta quelli gia' fatti), `monta.py` monta 11 mini trailer + quello principale in `video/` leggendo i tempi da `raw/lvNN.log`. Su una macchina senza GPU (llvmpipe) si va a ~1 fps: si registra a 1280x720 e si scala a 1080p; con una GPU vera si puo' mettere `RES=1920x1080`.
- Musica e suoni vengono da `assets/audio/` (suoneria, vittoria, `musica_home.ogg`).

## Cose da sapere
- RISOLUZIONE: `project.godot` ha viewport di base 1280x720 (tutte le coordinate dell'interfaccia sono pensate su questa base) e `window_width_override=1920` / `window_height_override=1080` con stretch `canvas_items`: la finestra parte a 1920x1080 e tutto viene disegnato alla risoluzione reale. NON cambiare viewport_width/height (sposterebbe tutta l'interfaccia).
- **Interruttore per sbloccare tutto** (ora SPENTO, `false`): `const SBLOCCA_TUTTO` in `home3d.gd` e `main.gd` (forza `unlocked` al massimo dopo aver letto il salvataggio; il salvataggio non viene toccato). Per l'uscita su Steam rimetterlo a `false` in entrambi.
- Godot importa gli asset al primo avvio: finche' non finisce, l'audio e' muto.
- Costanti da ritoccare se serve: `QUALITY` (0/1/2) in `cameriere3d.gd`, `appuntamento3d.gd`, `fuga3d.gd`, `colloquio3d.gd` e `mamma3d.gd`.
- La cartella `tools/` ha un file `.gdignore`: Godot la ignora (script Python e anteprime).
- Per vendere su Steam, piu' avanti: preset di esportazione, pagina Steam, trailer.
- Dettagli e decisioni complete sono anche nella memoria dell'utente (file "gioco-meme-mamma").

## Corpi anatomici (`anatomia.gd`)

Chiesto dall'utente: "rifai i corpi dei personaggi dei primi 11 livelli, belli, curve reali di persone reali, non omini della Wii".
Tutti i corpi ora escono da `anatomia.gd` (statico, cache delle mesh):
- `corporatura(tipo)`: tabelle del busto per `uomo`, `donna`, `mamma`, `zia` (righe `[y, semilarghezza, davanti, dietro, centro z, esponente]`, piu' `seno`/`petto`/`pancia`). Coordinate del nodo `torso` di `ragazza.gd` (y 0 = bacino, spalle a 0.455, collo a 0.52, davanti +Z). `punto_busto(c, y, angolo, infl, liscio)` da' il punto della superficie (usato anche per appoggiare cravatte, perle, bottoni).
- `busto(tipo)`: pelle di busto e collo. `capo(tipo, infl, y0, scollo, liscio, svasa)`: maglia/camicia/giacca che segue il busto; `scollo` = `{dietro, davanti, v, v_largo}`; restituisce `[mesh, anello dello scollo, anello dell'orlo]`. `bordo(anello, r)`: costine, colletto, revers. `bacino(tipo, infl)`: fianchi e glutei.
- Arti: `Arto` (Node3D con `Skeleton3D` a 2 ossa e mesh skinnata). `braccio(tipo, manica, l1, l2, pelle, stoffa)` (manica `""`, `maglia`, `camicia`, `giacca`, `corta`) e `gamba(tipo, vestito, l1, l2, stoffa, pelle)` (`jeans`, `comodi`, `eleganti`, `""`). Ogni frame: `arto.posa(spalla, gomito, polso, polo)` (gli stessi punti dell'IK; il polo e' dove punta il gomito / la rotula).
- `scarpa(tipo, lato, caviglia, materiali)`: `ginnastica`, `elegante`, `decollete`, `ciabatta`, nel sistema del piede (origine alla caviglia, punta +Z).
- Prima persona: `io_seduto(parent, materiali)` (busto, camicia, cravatta, gambe e scarpe del giocatore nei livelli 2 e 4), `avambraccio(...)` (pezzo da stirare tra due punti: cameriere, maniche della felpa in fuga e patente), `passante(...)` (ragazzo del monopattino), `polo_gomito`, `ik`.
- `ragazza.gd`: `arm_parts[lato]` e' un `Arto`; nelle varianti `body_type` e `shoulder_x` scelgono corporatura e larghezza delle spalle; Giulia (variante "") tiene il busto scolpito di `giulia_dati.gd` e ha solo le braccia nuove. `corpo.gd`: `legs[lato] = [Arto, piede]`. `persona.gd`: busto, braccia, gambe e scarpe anatomiche, testa a sagoma (`testa_sagoma`).

## Livelli 12-15 (gioco base completo a 15 livelli)

Richiesta dell'utente: 12 normale (non boss); 13-14-15 "come un livello unico in 3 fasi, il cambio livello e' un checkpoint", ispirato a Dante, gameplay diversi e collegati, uno di logica/indovinelli ma NON il 15.
Tutti estendono `livello_base.gd`. Audio sintetizzato in `tools/audio_livelli12_15.py` (musica_dentista/inferno/purgatorio/paradiso, trapano, aspiratore, nervo, fiammella, bruciatura, arpa_giusto, scivolone, campana_cielo, abbraccio).

- **12 `dentista3d.gd` IL DENTISTA**: prima persona sdraiato. W/S (frecce) = apertura bocca, da tenere nella fascia verde che si sposta (widget `Bocca`, a sinistra). Fuori fascia sale il DOLORE (pieno = svenuto). NERVO: compare un riquadro, A o D (sx/dx) entro `lerp(1.25, 0.62, diff)` s per stringere il bracciolo giusto. Rispondere alla mamma chiude la bocca di `TALK_CLOSE` e la risposta esce storpiata (`_garble`) nei sottotitoli. Dentista e assistente = `Ragazza` variante "figlio" chini sul giocatore (`_lean_over`), mascherina e cuffietta in `_mask`.
- **`commedia.gd`**: stato condiviso 13-15 in `user://save.cfg` sezione `commedia` (`lumini`, `p_rimaste`, `bruciature`, `sbagli`), `carica()`/`salva()`, `DEFAULT` se si parte dal menu. Il 13 azzera tutto all'inizio. Guida: "Nonno Virgilio" (`VIRGILIO_COL`).
- **13 `inferno3d.gd`**: caduta a testa in giu' nel pozzo (camera che guarda in basso, `pos` nel piano XZ, WASD/stick). 5 gironi a tempo (`GIRONI`): telefoni giganti, bufera (vento che spinge), polpette, spunte blu rotanti (pala), porte con un buco (shader `hole_shader` che fa discard). Ostacoli salgono verso `PLANE_Y` e si controlla la collisione al passaggio. LUMINI da raccogliere (si portano al 14). Bordo del pozzo = brucia. BRUCIATURE 100 = game over. A tempo scaduto arriva Lucifero ("SERVIZIO CLIENTI") e si salva il checkpoint. ATTENZIONE: i tubi del pozzo sono `CylinderMesh` SENZA tappi (`cap_top/cap_bottom=false`), altrimenti coprono tutto.
- **14 `purgatorio3d.gd`** (RIFATTO nello zip 15: PARKOUR in prima persona). Vedi la sezione "Purgatorio parkour" in fondo.
- **15 `paradiso3d.gd`** (FINALE, niente indovinelli): volo verso l'alto (camera che guarda in su) nei 9 cieli (`CIELI`, ognuno con colore e una battuta). Passare DENTRO gli anelli di luce ricarica la LUCE (cala sempre; 0 = game over). `p_rimaste` = meno agilita' + nuvole nere "DOPO TI RICHIAMO". A `EMPIREO_AT` (66 s) lampo bianco e si passa alla Candida Rosa con la mamma (`Corpo.new("mamma")` con aureola): interrogatorio finale a raffica con le domande `FINALI` (richiamano tutti i livelli, l'abbraccio per ultimo; `_next_question` sovrascritto). A fine tempo: abbraccio, "HAI FINITO IL GIOCO", riepilogo e la nota "arriveranno nuovi livelli. Gratis."
- Integrazione: `home3d.gd` (LEVELS, SCENES, TEMI_LIVELLI; il 15 e' segnato boss), `aldila3d.gd` -> 12, 12 -> 13 -> 14 -> 15; temi HUD `dentista/inferno/purgatorio/paradiso` in `hud3d.gd`; adesivi, icone (`_tooth`, `_flame`, `_big_p`, `_halo`) e frasi in `riquadro.gd`; `LEGENDE` in `pad.gd` (le frecce/croce bastano, non servono MAPPE); obiettivi `ACH_LV12..15`, `ACH_TUTTI` ora a 15; traduzioni nel TSV.

## Sfondi 3D della scelta livelli (pagine 2 e 3) — anteprime dei livelli speciali

Le pagine 2 e 3 di "SCEGLI IL LIVELLO" non hanno più lo sfondo neutro: hanno una scena 3D nello stile
dello scantinato della pagina 1 (primo piano, situazione ad alta tensione, la mamma che urla nell'orecchio).
Come la bomba, sono pensate come **anteprime di livelli speciali futuri**.

- `spoiler3d.gd`
  - `build_quiz(root, o)`, pagina 2, **IL QUIZ DEL MILIONE**. Studio TV con parete di LED, fasci di
    luce colorati e maxischermo con la domanda "CHI HA SEMPRE RAGIONE?". Le risposte sono A/B/C "LA MAMMA"
    e D "PAPÀ"; la D, cioè quella scelta da lui, lampeggia. Sullo schermo ci sono anche il montepremi
    € 1.000.000 e il timer. Lui è al bancone col nome "IL FIGLIO", la mano sospesa sul pulsante rosso
    che trema. Lei gli stringe la spalla e indica il pulsante ("È LA B!", "PREMI! PREMI!"...).
  - `build_aereo(root, o)`, pagina 3, **ATTERRAGGIO D'EMERGENZA**. Cabina di pilotaggio nella tempesta:
    pioggia che scorre sul parabrezza (`assets/tex/pioggia_vetro_a.png`), lampi, spia rossa
    d'allarme, maschere dell'ossigeno che ballano nel corridoio dietro. Lui ha il berretto da comandante
    e la cloche in mano, che balla. Lei è sul sedile del copilota e indica la pista ("TIRA SU!!",
    "TI SEI ALLACCIATO?!"...).
  - `animate(info, t, delta)` è comune alle due scene. Il dizionario ha le stesse chiavi di
    `Scantinato` (son, mom, cam_pos, cam_target, shout_*, mouth) più le regolazioni della pagina:
    fov, fog_col, ambient, dof_far, shout_dy.
- `ragazza.gd`
  - nuova posa **"cloche"**: due pugni sulla cloche, con `CLOCHE`, `CLOCHE_HALF` e `cloche_roll(mt)`.
    La scena usa la stessa formula per far girare la cloche con le mani.
  - `l_override` accetta un 4° elemento con la forma della mano (nel quiz "RILASSATA" sopra il pulsante).
- `home3d.gd`
  - le due scene sono a `QUIZ_O` / `AEREO_O`, ognuna sotto un suo nodo, e solo quella della pagina
    attuale è visibile, così le altre non costano niente;
  - `_page_scene()` restituisce lo scenario della pagina; `_apply_page_scene()` ne regola luce,
    nebbia e fuoco a ogni cambio pagina;
  - il fumetto dell'urlo segue la scena attiva.
- Per un nuovo livello speciale basato su una di queste scene, si può partire da `spoiler3d.gd`
  (stanza, luci, pose e battute sono già lì).

## Passata di realismo (livelli 2-15, stile del livello 1)
- `Forme.mat` aggiunge da solo un micro-dettaglio (`_dettaglio`) a ogni materiale "a tinta unita": albedo con macchie/usura, normal map fine, ruvidità variabile (texture `assets/tex/dettaglio_*`, triplanare, scala `dettaglio_scala`, default 1.7). Saltato per materiali con texture, unshaded, trasparenti, emissivi, specchi, e con qualità livelli bassa. Per escluderlo su un materiale: `"liscio": true`.
- `tools/texture_realismo.py` genera `dettaglio_*` e `prato_*` (erba vera, usata dal prato di Eredità, livello 10).
- `livello_base.make_env` in qualità alta aggiunge SSR e SSIL più forte. Ogni livello ha l'ambiente ritoccato: ambient più basso (le ombre si vedono), contrasto ~1.1, sole con ombre morbide (angular), nebbia leggera. Regola: ambient alto + cielo chiaro = immagine piatta; nebbia volumetrica solo a densità bassissime (sennò latte).
- Livello 13 (inferno, zip 14), rifatto su richiesta:
  - parete: texture `roccia_infernale_*` (roccia di montagna grezza bordeaux/cremisi, crepe storte, impurita', mappa `_e.png` con le vene di lava che brillano; `emission_operator = MULTIPLY` OBBLIGATORIO, sennò con ADD si illumina tutto di bianco).
  - pozzo NON cilindrico: `_tunnel_mesh(k)` con raggio `_r_wall(angolo, v)` = somma di onde con numeri interi (si ripete ogni giro e ogni 96 m: i pezzi combaciano). Speroni di roccia sporgenti, crepa di lava `_fessura_mesh`.
  - telefoni TOLTI: al loro posto massi (`_spawn_massi`): gironi I-II pochi massi enormi (r 1.0-1.4, mai sovrapposti), girone III tanti sassi piccoli (era la pioggia di polpette). Mesh `_rock_mesh` (8 varianti: sfera deformata + facce spaccate + ombra nelle conche nei colori dei vertici), texture `masso_lavico_*` (basalto scuro, chiazze ossidate, crepe di lava). ATTENZIONE all'ordine dei vertici: se e' girato i massi escono neri.
  - luci: faro caldo dall'alto (`cima`, SpotLight) che illumina i massi lungo la caduta + bagliore dal fondo; saturazione 0.85.
  - lumini x1.35 (raccolta entro 0.9). Porte del V girone: lastra con le vene di lava e scritta piu' vicina al centro.
- Livello 9: semaforo vero (cassetta rettangolare, pannello nero bordato di bianco, lenti a cupola con visiera a mezzo tubo `_visiera_mesh`); acceso si illumina SOLO la cupola (`_set_light`), bagliore piccolo. Buche ridotte del 20% (anche la collisione: 0.92).
- Livello 8: portatile in alluminio anodizzato opaco (`alluminio_opaco_*`, da `texture_realismo.py`), luce dello schermo debole e lontana dalla tastiera.
- Livello 6: tolti i cartelli appesi sotto la fune (`_build_signs` non viene più chiamata).
- Scelta livelli pagina 3: cabina di pilotaggio completa (pannello sopra le teste, interruttori automatici, porta sul corridoio, finestrini, sedili con braccioli e cinture, fusoliera attorno al parabrezza). Mano della mamma sulla spalla: `Ragazza.shoulder_top_global()` + `grab_dir`, ricalcolata ogni fotogramma in `Spoiler._mano_sulla_spalla` (altezza 0.05 aereo, 0.042 quiz).
- Livello 12 (dentista): dentista e assistente sono `Corpo` interi IN PIEDI (gambe, piedi a terra), fermi ai lati della poltrona (`_medico`), chini con `Ragazza.lean_extra`; le mani coi guanti reggono trapano e aspiratore tramite `r_hold`/`l_hold` (`_hold`, ogni fotogramma). Tolto l'accumulo su `position.y` che li faceva "volare". Vassoio degli attrezzi su un carrello a terra. `Corpo` ha ora `look` e `pantaloni` (pantaloni da camice).
- Livello 14 (purgatorio): l'angelo e' una figura intera (`_build_angel`): busto `Ragazza` in piedi, tunica a pieghe (lathe con ondulazione), cintura e orlo d'oro, sandali, aureola sulla testa, pergamena nella sinistra, benedizione con la destra, ali di piume vere (`_ala`, `_piuma_mesh`, tre strati). Sta in cima a una scaletta di pietra (`STAIR_H`), cosi' si vede sopra il pannello dell'indovinello. Niente piu' nuvola con la faccia.

## Boss Lucifero (zip 15)
- `lucifero3d.gd` (+ `lucifero3d.tscn`), si arriva dalla fine di `inferno3d.gd` (`change_scene_to_file`). Modello in `lucifero.gd` (con `palla_fuoco()` statica). Interfaccia `BossUI` (barra, tentativi, ciabatte, mirino).
- Ciclo: risposta giusta alla mamma = cade una ciabatta (`ciabatta()`), la raccogli, CLIC la tiri (rilascio a meta' frusta, `throw_pending`). Attacchi con telegrafo a terra (shader `tele_shader`). 3 tentativi in `Commedia["tentativi"]`; a 0 `retry_scene` = inferno (`livello_base.retry_scene`).
- Pad: `MAPPE["lucifero3d"]` RT/RB = tiro (F).

## Purgatorio parkour (zip 15)
- Montagna a cono (`_rm(y) = 26 - 0.2*y`, collisione trimesh) con il percorso a spirale fatto a pezzi (`PERCORSO`, 7 cornici): `ripiano`, `gradini` (salti), `crollo` (lastre arancio crepate: tremano 0.55 s, cadono, tornano dopo 4.2 s), `muro` (si sale con SALTO + E), `frana` (rampa, massi che rotolano su 2 corsie), `pugni` (cassetta + molla + guantone: trema, PUM, ti butta giu'), `bivio`. Ogni pezzo e' segnato in `tappe` [tipo, th, y, cornice] (serve alle prove).
- Giocatore: `CharacterBody3D` vero (si cade davvero, NESSUN CHECKPOINT; in mare l'angelo nocchiero ti riporta in spiaggia). Stati `terra/aria/appeso/sale`. Appiglio `_wall_probe()` (raggio avanti + raggio giu'), `_try_grab`: da terra bordi <= 1.35 m, in aria 0.9-2.6 m sopra i piedi. Appeso: occhi appena sopra il bordo (`HANG_DROP`), mani `MANO_PRESA` col palmo verso la roccia e polso DRITTO (dita e avambraccio nella stessa direzione: `_place_hands`).
- Tasti: WASD, SHIFT corre, SPAZIO salta/sale, E (o 9, o tasto destro) si aggrappa, S si lascia, Q lumino. Pad: `MAPPE["purgatorio3d"]` RT = E, RB = SHIFT, LB = Q.
- Bivi: pavimento crepato + muro alto 3 m con 3 corsie (costole di roccia) e 3 cartelli su pali; domande `DOMANDE` sui livelli 1-13 (risposta giusta = indice 0, verificate sul codice dei livelli). Ti aggrappi alla corsia sbagliata = il bordo si stacca, crolla il pavimento (torna dopo 6 s), domanda nuova. Giusta = P cancellata, l'angelo (`angelo.gd`, estratto dal vecchio purgatorio) va al bivio dopo.
- Materiali: percorso in marmo bianco (`marmo`), montagna scura, contorno nero (guscio rovesciato `next_pass`, grow 0.028) su tutto quello che si tocca. Luce di riempimento senza ombre (niente pareti nere).
- Vetta: prato dell'Eden con albero e mele SULLA chioma. Gli errori ai bivi diventano `p_rimaste` (max 5) per il 15. Tramonto a 330 s = game over.
- Prove: `tools/prove/prova_purg.gd` (muro, appeso da 4 angoli, pugni, frana, crollo, bivio sbagliato/giusto, vetta).

## Purgatorio zip 16 (correzioni)
- Montagna: `_build_mountain` con rumore + strati + canaloni, colori per vertice, facce verso fuori; collisione = pila di `CylinderShape3D` alti 0.5 m con raggio `_rm(y0) - 0.08` (la roccia vista sta sempre dentro).
- `_free_at(pos)` (query capsula del giocatore). `_start_climb` cerca `climb_end` libero; anti-incastro dopo `move_and_slide` (`stuck_t`, `last_free`).
- Bivio: la scelta si valuta in `_start_climb` (`_hang_lane`); hint "Hai scelto: ..."; `bivio_ui["ans"]` = risposte ordinate per x a schermo; cartelli 1.6 m dentro il ripiano con due pali; tolte le costole.
- `hud3d.clear_question`: righe risposte invisibili (alpha 0) tra le domande.
- Mani: `MANO_PIATTA`, `HANG_DROP` 1.50, pitch -0.32 quando ti aggrappi; polsino = corto tubo di felpa (niente toro nero).
- `_anima` usa `A.passante` (tunica di lino, mani giunte; cornice 1 col masso sulle spalle). `_build_vegetation`: giunchi (MultiMesh) e cipressi. `_far(nodo, distanza, ombra)` = visibility range per i dettagli.
- 13 bis: `home3d.BIS = 15`, carta con `etichetta` "13b"; `Commedia.bis` = 1 dal menu.

## Lucifero zip 17
- `lucifero3d.gd`: `_on_mom_good` fa scendere una ciabatta 3-6.5 m davanti al giocatore dentro `_divine_beam` (cilindri additivi bianchi + polvere dorata + luce); il fascio resta fino alla raccolta. Tiro: CLIC / F (pad RT). SHIFT (pad RB) = scatto (`SPRINT_MOVE`, `STAMINA_*`, barra FIATO in BossUI). Spazzata `SWEEP_R` = 4.6.
- Lava: shader con placche di Voronoi, crepe piu' larghe vicino alla riva, pozze, colore a corpo nero. Piattaforma: materiale `basalto_vulcanico` triplanare con emissione nelle crepe.
- `lucifero.gd`: `_build_fork` = forcone di ferro nero a 3 rebbi con punte a freccia (`_arrow_mesh`); `_place_tail` = coda che sale e si biforca, punte a freccia su una superficie separata (nella stessa SurfaceTool non si vedevano).
- Prove: `tools/prove/prova_luc.gd` (arena, fascio, forcone, coda, scatto), `tools/prove/prova_export.gd` (esporta lucifero.glb).

## Lucifero zip 18 (dalla foto)
- `lucifero.gd`: `torso_point(y, an)` = busto con muscoli come rilievi (TORSO_PROF + gaussiane); il tatuaggio si appoggia cercando l'angolo con la x giusta. Perizoma: cintura + `_cloth_panel` (frange casuali), `cloth_front/back` ruotano in `_place_legs` secondo le ginocchia. Ali: membrana a 8 spicchi per campata, artigli con `_cone_at`.
- `lucifero3d.gd`: `_floor_mat()` shader del pavimento (scoria a 2.4 m e 0.62 m, chiazze da un'immagine di rumore 128x128 ripetibile), piattaforma 192x18 con gobbette fini.
- Prova: `tools/prove/prova_ritratto.gd` (8 viste di Lucifero su sfondo neutro).

## Passata grafica livelli 2-15 (zip 67, in corso)
- Obiettivo: grafica dei livelli 2-15 al livello del livello 1 (`cameriere3d.gd` NON si tocca, ne' la logica di gioco).
- A) `livello_base.make_env`: nebbia di serie (colore = orizzonte del cielo * 0.55, densita' 0.006) + nebbia volumetrica solo con qualita' >= 1; le props del livello vengono applicate dopo e vincono. Nebbia aggiunta anche a `mamma3d.gd` e `colloquio3d.gd` (non usano la base).
- Livello 2 (`appuntamento3d.gd`): luce principale SpotLight3D sul viso di Giulia con ombre morbide (shadow_blur 2.5, light_size 0.25, ombre solo con qualita' >= 1) + controluce fredda senza ombre. `sala3d.gd`: candele con texture `cera` (generata da `tools/texture_cera.py`, 1024 px, triplanare).
- Metodo di verifica: `LAB=$SP FR=150 bash tools/prove/rendi.sh CARTELLA appuntamento3d` (Forward+ su lavapipe), confronto prima/dopo.
- Zip 68 (l'utente: "falli tutti senza chiedere"): `luci_cinema.gd` = per OGNI livello cerca la luce principale (la piu' forte, preferendo direzionali con ombre), le ammorbidisce le ombre (shadow_blur, light_angular_distance/light_size in Alta) e aggiunge 2 luci direzionali SENZA ombre e SENZA effetto sulla nebbia volumetrica (light_volumetric_fog_energy 0, altrimenti la nebbia davanti alla camera si accendeva tutta: fuga diventava giorno): RIEMPIMENTO dal lato opposto, colore opposto, 16% della principale; CONTROLUCE da dietro le cose verso la camera, radente, 42%. Se la principale e' una omni/spot la forza e' ridotta (0.25*energia, max 0.6). Chiamata da `livello_base._luci_cinema` (deferred, dopo _build_level) e a mano da fuga3d (forza 0.5), colloquio3d, mamma3d. Il livello 2 ha gia' le sue (non usa la base).
- Profondita' di campo: `dof_lontano` in livello_base, di serie 0 (nei livelli di movimento sfocava il percorso del purgatorio); il funerale 14 m; i livelli seduti 2/4/8/11 avevano gia' la loro.
- Materiali: metalli veri a metallic 1.0 (metallo_nero, metallo_lampada, ferro_battuto, rame, alluminio_moka, ferro_forcone, stendino_metallo, palo_semaforo, alluminio); pelle dei pazienti/anime/passanti con subsurface + rim. I materiali piatti avevano gia' il micro-dettaglio automatico (Forme._dettaglio). locale3d.gd NON toccato (e' del livello 1).
- Confronti prima/dopo: scratchpad gfx/prima, gfx/dopo*, foto unite in consegna/grafica_prima_dopo_*.png.

## Asset CC0 veri (zip 69 livello 1, zip 70 livelli 2-14)

- Livello 1: `assets/pub/`; livelli 2-14: `assets/cc0/` (texture in `texture/`, modelli in `modelli/<id>/<id>_2k.gltf`).
- Si scaricano con `python3 tools/scarica_cc0.py modello|texture|hdri|acg <id> <livello>` (serve l'ambiente cloud
  "gioco-mamma" con api.polyhaven.com, dl.polyhaven.org, ambientcg.com, acg-download.struffelproductions.com);
  ogni download finisce in `assets/cc0/elenco.tsv`. Crediti in `CREDITI_ASSET.md`.
- `pub_asset.gd`: `mat_ph(nome, props, Pub.CC0)`, `mat_acg(id, props, Pub.CC0)`, `modello(id, dove)`,
  `modello_alto(id, altezza)` (scala a un'altezza e appoggia a terra, centrato), `misura`, `ombre`.
  Restituiscono null se il file manca: chi li usa tiene la versione fatta a mano.
- Le piante (`Sala._plant`) sono condivise da livelli 2, 4, 5: cambiano tutte insieme.
- I `.gltf.import` vanno tenuti nel repo con `meshes/generate_lods=false` (con i LOD l'import della pianta non finisce).
- Nel progetto di prova: mettere `.gdignore` nelle cartelle di prove vecchie (meshy, exp) o l'import resta bloccato.

## Correzioni zip 71 (richieste dell'utente dopo aver provato lo zip 70)
- Livello 1: vassoio opaco (roughness 0.75, metallic 0.6) e SSR spento in cameriere3d: niente piu' riflesso del panino.
- Livello 5: tornato il parquet fatto a mano (tolto oak_wood_planks da casa3d.gd).
- Paradiso (e tutti i bagliori additivi: anime, angeli, fuoco, Lucifero, boss): `disable_fog = true`. Con la nebbia
  della passata grafica il bordo nero della texture scintilla.png diventava un quadrato colorato.
- Risposte alla mamma: 1 / 2 / 3 in TUTTI i livelli tranne colloquio3d e call3d (li' i numeri rispondono all'altra
  persona, vedi hud3d.SENZA_NUMERI). Sul tastino compare "1 I". Le risposte si CLICCANO col mouse (hud3d._cliccabile):
  nei livelli col mouse nascosto, muovendo il mouse compare il puntatore e sparisce dopo 2 s fermo; nei livelli dove
  il mouse gira la visuale (catturato) non cambia niente.
- Zia (eredita3d): con E l'oggetto cadeva a 0.8 m, dentro PICK_R 0.9, e si riprendeva subito. Ora cade a 1 m e non
  si riprende finche' non ti allontani (me_mollato).
- Giulia: normal_scale 0.5, roughness x0.82, metallic_specular 0.5 (umano_vero.materiale, solo "giulia"); SSR spento
  nel livello 2 e ombra della lampada piu' pulita. Provati e scartati: subsurface (sfocava gli occhi), rim (cera).
- Lucifero: il manico del forcone viene spostato ogni fotogramma per passare dal centro del pugno (_presa_ossa).
- Livello 3: mano col telefono piu' dietro e piu' verticale (corsa_mani.gd): le dita non escono piu' dal bordo.
