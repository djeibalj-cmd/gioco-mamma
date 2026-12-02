# Passaggio di consegne (per Claude in una nuova chat)

Progetto: **Rispondi Alla Mamma**, gioco meme in Godot 4.3+ (GDScript, Forward+) da vendere su Steam a 2-5 euro. L'utente non ha esperienza di sviluppo: Claude fa tutto (idea, codice, grafica, audio, poi vendita). Lingua: italiano.

## Concept
La mamma telefona durante una situazione impossibile. Il giocatore risponde alle sue domande (tasti **I / O / P**) mentre gestisce la situazione. La chiamata e' uguale in ogni livello, cambia la situazione.
Livelli: 1 cameriere col vassoio e il panino, 2 l'appuntamento, 3 la fuga dalla polizia, 4 il colloquio di lavoro, 5 il boss "la mamma in persona".

## Stato
- **Livello 1: finito** (3D, prima persona, grafica realistica da gioco moderno). Aspetta il feedback dell'utente dopo la prova in Godot. Nessuno ha ancora potuto eseguire il gioco in Godot (nel sandbox di Claude non c'e'): tutto e' verificato solo leggendo il codice e con anteprime.
- **Home 3D: fatta** (`home3d.gd`): mamma che urla su una roccia, figlio sul cavo tra due montagne, pulsanti GIOCA / IMPOSTAZIONI (in arrivo) / CREDITI (in arrivo) / ESCI, scelta livelli.
- **Livello 2 (l'appuntamento): fatto in 3D** (`appuntamento3d.gd/.tscn`). Collegato dalla home e dalla vittoria del livello 1 (INVIO). Anche questo non ancora provato in Godot dall'utente.
- **Livelli 3-5: ancora vecchia versione 2D** in `main.gd` (tasti 1/2/3). Da convertire uno alla volta in 3D realistico, stesso stile, con tasti I/O/P. Prossimo: livello 3 "La fuga" (dalla polizia).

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
- `appuntamento3d.gd`: stati `INTRO, PLAY, ENDING, OVER`. Il giocatore e' seduto (occhi in (0, 1.22, 0), guarda -Z). SPAZIO/S/giu' tenuto = guarda il telefono in grembo (`look_amt` 0..1, la camera scende a -70 gradi e cambia FOV). Le risposte nell'HUD si leggono solo guardando giu' (`hud.set_peek`).
- Giulia alterna fasi `attenta` (parla/ascolta, ti guarda: se guardi giu' perde interesse e si offende) e `distratta` (menu, beve, capelli, cameriere, telefono), con avviso 0.9 s prima di rigirarsi. Interesse 0 = finale "vino in faccia" (`hud.splash()`), poi sparisce. Domande: `QUESTIONS` + `LEVEL_QUESTIONS[1]` di `main.gd`.
- `ragazza.gd`: Giulia. API `set_mode(m)`, `talking`, `look_target`, `attention`. Modi: ascolta, parla, offesa, ride, menu, beve, capelli, cameriere, telefono, vino. Pose = bersagli per mani (IK a 2 ossa), testa, sguardo, sorriso, sopracciglia; tutto smussato.
- `giulia_dati.gd` e' GENERATO da `tools/genera_giulia.py` (mesh in base64). La bocca e' una zona del viso separata che si ricostruisce sulla CPU (aperta/sorriso): niente blend shape di proposito, per non dipendere dal loro formato. Mani: 3 pose (piatta, rilassata, presa), la sinistra e' specchiata nel codice.
- `tools/anteprima_giulia.py`: rasterizzatore software per controllare viso e inquadratura senza Godot (controlla anche il verso dei triangoli: Godot vuole il senso orario visto da fuori).
- `sala3d.gd`: sala (`Sala.build`), restituisce le luci delle candele (tremolano) e le teste dei clienti (si muovono).
- HUD (`hud3d.gd`) ha in piu': `level_title`, `notice_y` (da impostare prima di add_child), `show_meter/set_meter` (seconda barra), `set_peek`, `say(chi, frase)` (sottotitoli), `splash()`.

## Impostazioni e pausa (autoload)
- Nati come due moduli HTML/JS (`impostazioni.html`, `pausa.html`) fatti in un'altra chat e riscritti in GDScript con lo stesso comportamento: `impostazioni.gd` (autoload `Impostazioni`) e `pausa.gd` (autoload `Pausa`), registrati in `project.godot` (Impostazioni PRIMA di Pausa).
- `Impostazioni`: `open(as_pause=false)`, `close()`, `volume` (0..1, applicato al bus Master), `brightness` (0.4..1.5, filtro a tutto schermo su CanvasLayer 127 con BackBufferCopy), segnali `changed`, `closed`, `quit_requested`, `on_close` (Callable). Salva in `user://impostazioni.cfg`.
- `Pausa`: `start(pos, size)` quando la partita entra in gioco, `stop()` a fine partita e in `_exit_tree()` del livello. Usa `get_tree().paused`: tutto cio' che e' nel livello si ferma da solo. ESC durante la partita viene preso da `Pausa._input` prima dei livelli. Anche Alt+Tab mette in pausa.
- OGNI NUOVO LIVELLO deve: chiamare `Pausa.start()` quando passa a PLAY, `Pausa.stop()` in `_finish` e in `_exit_tree()`. Timer: usare `get_tree().create_timer(t, false)` (con `false`, altrimenti scattano anche in pausa). Pulsante pausa: di default a (864, 35), a sinistra della barra dell'ansia dell'HUD 3D; nei livelli 2D `main.gd` lo mette a (1196, 2) piu' piccolo.

## Cose da sapere
- **Versione con tutti i livelli sbloccati**: `const SBLOCCA_TUTTO := true` in `home3d.gd` e `main.gd` (forza `unlocked = 5` dopo aver letto il salvataggio; il salvataggio non viene toccato). Per l'uscita su Steam rimetterlo a `false` in entrambi.
- Godot importa gli asset al primo avvio: finche' non finisce, l'audio e' muto.
- Costanti da ritoccare se serve: `QUALITY` (0/1/2) in `cameriere3d.gd` e in `appuntamento3d.gd`.
- La cartella `tools/` ha un file `.gdignore`: Godot la ignora (script Python e anteprime).
- Per vendere su Steam, piu' avanti: preset di esportazione, pagina Steam, trailer.
- Dettagli e decisioni complete sono anche nella memoria dell'utente (file "gioco-meme-mamma").
