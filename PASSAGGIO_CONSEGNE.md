# Passaggio di consegne (per Claude in una nuova chat)

Progetto: **Rispondi Alla Mamma**, gioco meme in Godot 4.3+ (GDScript, Forward+) da vendere su Steam a 2-5 euro. L'utente non ha esperienza di sviluppo: Claude fa tutto (idea, codice, grafica, audio, poi vendita). Lingua: italiano.

## Concept
La mamma telefona durante una situazione impossibile. Il giocatore risponde alle sue domande (tasti **I / O / P**) mentre gestisce la situazione. La chiamata e' uguale in ogni livello, cambia la situazione.
Livelli: 1 cameriere col vassoio e il panino, 2 l'appuntamento, 3 la fuga dalla polizia, 4 il colloquio di lavoro, 5 il boss "la mamma in persona".

## Stato
- **Livello 1: finito** (3D, prima persona, grafica realistica da gioco moderno). Aspetta il feedback dell'utente dopo la prova in Godot. Nessuno ha ancora potuto eseguire il gioco in Godot (nel sandbox di Claude non c'e'): tutto e' verificato solo leggendo il codice e con anteprime.
- **Home 3D: fatta** (`home3d.gd`): mamma che urla su una roccia, figlio sul cavo tra due montagne, pulsanti GIOCA / IMPOSTAZIONI (in arrivo) / CREDITI (in arrivo) / ESCI, scelta livelli.
- **Livello 2 (l'appuntamento): fatto in 3D e rifinito** (`appuntamento3d.gd/.tscn`). Collegato dalla home e dalla vittoria del livello 1 (INVIO). Rifinitura grafica fatta guardando schermate vere di Godot 4.3 (renderer Forward+ su Vulkan software nel cloud di Claude): luci ed esposizione ribilanciate, texture nuove, tavola apparecchiata, clienti migliori, animazione del telefono rifatta. Partita completa provata in automatico (pausa, game over, riprova, vittoria).
- **Livello 3 (la fuga): fatto in 3D** (`fuga3d.gd/.tscn`), provato con schermate vere e partita automatica. Collegato dalla home, dal menu 2D e dalla vittoria del livello 2 (INVIO). Vinto il 3 si sblocca il 4 e INVIO apre `colloquio3d.tscn`.
- **Livello 4 (il colloquio): fatto in 3D** (`colloquio3d.gd/.tscn`), provato con schermate vere, primi piani e una partita automatica; difficolta' tarata con un bot. Collegato dalla home, dal menu 2D e dalla vittoria del livello 3. Vinto il 4 si sblocca il 5 e INVIO torna alla scelta livelli.
- **Livello 5: ancora vecchia versione 2D** in `main.gd` (tasti 1/2/3). Da convertire in 3D realistico, stesso stile, con tasti I/O/P.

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

## Architettura del livello 3
- `fuga3d.gd`: stati `INTRO, PLAY, CAUGHT, ESCAPED, OVER`. Corsa verso -Z (`dist`, `runner_z`), 3 corsie `Strada.LANES`, salto (`JUMP_T`, `JUMP_H`; si saltano solo gli ostacoli con meta `low`). Velocita' da `SPEED0` a `SPEED1`. `adv` = vantaggio 0..100 (urto -26, risposta sbagliata -12, nessuna risposta -15, recupero ~2.6/s). `police_gap` = distanza dell'auto che insegue (4.5 m con vantaggio 0, 30 m con 100); sirena piu' forte quando e' vicina. Domande: `QUESTIONS` + `LEVEL_QUESTIONS[2]` (due volte, escono piu' spesso).
- `strada3d.gd`: `build_module(k, quality)` modulo di 10 m (palazzi, finestre con persiane, balconi, porte, saracinesche, bar, 2 lampioni con una sola ombra, pozzanghere come Decal, panni stesi che ondeggiano, voltone ogni 5 moduli). `build_obstacle(kind, rng)`: meta `low`, `depth`, `lights`. `build_police_car()`: auto generica (niente scritte/stemmi dei Carabinieri veri, apposta), meta `lights` = [luce, mesh accesa, mesh spenta, lato].
- `corsa_mani.gd`: mani attaccate alla camera; `telefono3d.gd`: telefono condiviso con il livello 2 (`update_screen`, `set_glow`).
- Le pozzanghere NON stanno nella texture dei sampietrini (si ripeterebbero ogni metro): sono Decal con `pozzanghera_a.png` / `pozzanghera_o.png`.

## Architettura del livello 4
- `colloquio3d.gd`: stati `INTRO, PLAY, ENDING, OVER`. Seduto (occhi in (0, 1.22, 0)), `LEVEL_TIME` 60 s. Variabili: `sweat` 0..100 (sale con `SWEAT_BASE` + `SWEAT_RAMP`*progresso + ansia + domande in sospeso), `impression` 0..100, `wipe` 0..1 (SPAZIO, molla integrata a sotto-passi: con un passo solo esplodeva a pochi fps). Beccato = `wipe > 0.55` mentre `sel.attention > 0.6`. Fasi della selezionatrice: `attenta` (fa una domanda del colloquio, `INTERVIEW`, la risposta giusta e' sempre l'indice 0 prima del rimescolo, e resta finche' rispondi o scade), `reazione`, `distratta` (`DISTRACTIONS`) con avviso "rialza" (`WARN_EASY` -> `WARN_HARD`). La mamma come nel livello 2, mazzo `QUESTIONS` + `LEVEL_QUESTIONS[3]`. Finali: `vinto` (sorriso + stretta di mano, `_save_progress(5)`), `bocciato`, `sciolto`, `mamma` (la porta si spalanca, camera che si gira). Il meta `bot_wipe` serve solo alle prove automatiche.
- `ufficio3d.gd`: `Ufficio.build(root, quality)` restituisce `lancette` (ore, minuti, secondi), `porta` (cardine), `schermo`. Costanti della scrivania (`DESK_Z`, `TOP_Y`, `SEL_Z`) usate anche dal livello.
- `io_colloquio.gd`: corpo seduto in giacca antracite e cravatta blu; braccio destro attaccato alla camera (pugno con fazzoletto appallottolato e un lembo che pende per gravita') che va da `REST` a `WIPE` passando per `MID`; `shake_target` per la stretta di mano finale.
- `ragazza.gd` variante `selezionatrice`: blazer con revers a V (`_v_lathe`), camicetta, chignon, occhiali, perle, cartellina, blocco giallo e penna. Modi nuovi: `rialza, sorride, perplessa, scrive, portatile, stretta, porta`. `menu_rest` sposta il menu (qui e' la cartellina).
- HUD: `show_meter2/set_meter2`, `show_card2/show_question2/clear_question2/set_answer_timer2/mark_answer2` (scheda della selezionatrice a sinistra, tasti 1/2/3), `set_sweat` (shader delle gocce sulla vignetta).
- Taratura: bot con riflessi umani (tempo di reazione, precisione, margine di sicurezza) su 24 semi: bravo 19/24, buono 11/24, medio 0/24 (perde in media a ~41 s). Le costanti sono tutte in cima a `colloquio3d.gd`.

## Impostazioni e pausa (autoload)
- Nati come due moduli HTML/JS (`impostazioni.html`, `pausa.html`) fatti in un'altra chat e riscritti in GDScript con lo stesso comportamento: `impostazioni.gd` (autoload `Impostazioni`) e `pausa.gd` (autoload `Pausa`), registrati in `project.godot` (Impostazioni PRIMA di Pausa).
- `Impostazioni`: `open(as_pause=false)`, `close()`, `volume` (0..1, applicato al bus Master), `brightness` (0.4..1.5, filtro a tutto schermo su CanvasLayer 127 con BackBufferCopy), segnali `changed`, `closed`, `quit_requested`, `on_close` (Callable). Salva in `user://impostazioni.cfg`.
- `Pausa`: `start(pos, size)` quando la partita entra in gioco, `stop()` a fine partita e in `_exit_tree()` del livello. Usa `get_tree().paused`: tutto cio' che e' nel livello si ferma da solo. ESC durante la partita viene preso da `Pausa._input` prima dei livelli. Anche Alt+Tab mette in pausa.
- OGNI NUOVO LIVELLO deve: chiamare `Pausa.start()` quando passa a PLAY, `Pausa.stop()` in `_finish` e in `_exit_tree()`. Timer: usare `get_tree().create_timer(t, false)` (con `false`, altrimenti scattano anche in pausa). Pulsante pausa: di default a (864, 35), a sinistra della barra dell'ansia dell'HUD 3D; nei livelli 2D `main.gd` lo mette a (1196, 2) piu' piccolo.

## Cose da sapere
- **Interruttore per sbloccare tutto** (ora SPENTO, `false`): `const SBLOCCA_TUTTO` in `home3d.gd` e `main.gd` (forza `unlocked = 5` dopo aver letto il salvataggio; il salvataggio non viene toccato). Per l'uscita su Steam rimetterlo a `false` in entrambi.
- Godot importa gli asset al primo avvio: finche' non finisce, l'audio e' muto.
- Costanti da ritoccare se serve: `QUALITY` (0/1/2) in `cameriere3d.gd` e in `appuntamento3d.gd`.
- La cartella `tools/` ha un file `.gdignore`: Godot la ignora (script Python e anteprime).
- Per vendere su Steam, piu' avanti: preset di esportazione, pagina Steam, trailer.
- Dettagli e decisioni complete sono anche nella memoria dell'utente (file "gioco-meme-mamma").
