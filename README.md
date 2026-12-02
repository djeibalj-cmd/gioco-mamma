# Rispondi Alla Mamma

Gioco meme fatto con Godot 4. I livelli 1 ("Il cameriere") e 2 ("L'appuntamento") sono in 3D con grafica realistica e visuale in prima persona. I livelli 3-5 sono ancora nella vecchia versione 2D e verranno convertiti uno alla volta.

## Come provarlo
1. Scarica **Godot 4.3 o più recente**, versione *standard* (non .NET): https://godotengine.org/download
2. Apri Godot, premi **Importa** e scegli il file `project.godot` di questa cartella.
3. **Aspetta che finisca l'importazione** delle texture (barra in basso, pochi secondi la prima volta).
4. Premi **F5**. Si apre la schermata iniziale: clicca **GIOCA** e poi il livello.

Serve una scheda video che supporti Vulkan (quasi tutti i PC degli ultimi 8-10 anni).

## Schermata iniziale (home)
Tramonto in montagna, in 3D: a sinistra la mamma che urla dalla roccia col cucchiaio di legno e il telefono, a destra il figlio in equilibrio su un cavo tra due vette, al telefono. Il cavo si flette sotto il suo peso, le nuvole scorrono e la camera segue un po' il mouse.
- **GIOCA** apre la scelta dei livelli (schede cliccabili, quelli non ancora sbloccati sono grigi)
- **Tutti i livelli sbloccati**: in questa versione `const SBLOCCA_TUTTO := true` (in `home3d.gd` e in `main.gd`) rende giocabili subito tutti e 5 i livelli, senza doverli vincere in ordine. In basso a sinistra compare "tutti i livelli sbloccati". Per tornare al gioco normale metti `false` in entrambi i file.
- **IMPOSTAZIONI**: volume e luminosità (vedi sotto)
- **CREDITI**: in arrivo
- **ESCI** chiude il gioco

## Livello 1: il cameriere (3D, prima persona)
Cammini tra i tavoli di una trattoria-pub, di sera, con il vassoio in mano e il panino sopra. La mamma ti chiama.
- **A / D** oppure **frecce**: inclini il vassoio
- **I / O / P**: rispondi alla mamma (prima, seconda, terza risposta)
- **ESC** (o il pulsante **II** in alto): pausa, con le impostazioni e "Esci al menu"

Il panino scivola quando inclini il vassoio, i clienti ti urtano e la mamma, se sbagli, urla nel telefono e ti fa sobbalzare. Se il panino cade o l'ansia della mamma arriva a 100, perdi. Vinci resistendo 60 secondi.

### Cosa c'è nella scena
- Braccio in prima persona: camicia bianca arrotolata, orologio, mano sotto il vassoio con il pollice sul bordo.
- Vassoio in acciaio spazzolato e panino a strati: pane col sesamo, insalata, pomodoro, hamburger, formaggio. Ha due occhietti che si spaventano quando sta per cadere (si tolgono con `GOOGLY_EYES := false` in `viewmodel.gd`).
- Sala con pavimento in parquet, boiserie, intonaco, pilastri in mattoni, panche in pelle capitonné, tavoli apparecchiati (tovaglie a quadretti, piatti, calici, bottiglie con candela accesa), lampade a sospensione, finestre sulla città di notte, quadri e lavagna del menu.
- Luci calde con ombre, occlusione ambientale, riflessi sul pavimento, nebbia volumetrica, profondità di campo e bagliore delle lampade.
- La sala è fatta di moduli che si ripetono mentre cammini, quindi sembra non finire mai.

### Qualità grafica
In `cameriere3d.gd` c'è `const QUALITY := 2`: metti 1 (media) o 0 (bassa) se il gioco va a scatti.

### Foto della mamma
Nella chiamata, accanto al nome e alle onde della voce, c'è la foto profilo della mamma (stile WhatsApp), che cambia con l'umore: `assets/mamma/normale.png`, `felice.png`, `arrabbiata.png`, `scioccata.png`, `preoccupata.png`. Sono ritratti dipinti col codice (`tools/genera_mamma.py`). Per usare foto vere basta sostituire questi file con immagini quadrate con lo stesso nome.

## Livello 2: l'appuntamento (3D, prima persona, seduto)
Prima cena con Giulia al ristorante "Amore Mio": candele, rose, vino, carta da parati damascata, lampadari e altre coppie ai tavoli. La mamma ti chiama: hai l'auricolare, ma il telefono è nascosto in grembo, sotto il tavolo.
- **SPAZIO** (oppure **S** / **freccia giù**), tenuto premuto: abbassi lo sguardo sul telefono. Solo così leggi le risposte.
- **I / O / P**: rispondi alla mamma (anche senza guardare, ma a caso...)
- **ESC** (o il pulsante **II** in alto): pausa, con le impostazioni e "Esci al menu"

Giulia alterna momenti in cui ti parla e ti guarda negli occhi (devi guardarla!) e momenti in cui è distratta: legge il menu, beve un sorso di vino, si sistema i capelli, chiama il cameriere, guarda il suo telefono. Un attimo prima di rigirarsi compare l'avviso "GIULIA STA PER GUARDARTI!". Se ti becca col naso nel telefono l'**interesse di Giulia** scende in fretta. Se sbagli una risposta la mamma urla così forte che la sente anche lei ("Ma... è tua madre?!").
Perdi se l'interesse arriva a 0 (ti tira il vino in faccia e se ne va) o se l'ansia della mamma arriva a 100. Vinci resistendo 60 secondi: arriva il tiramisù e lei ti lascia il numero.

### Giulia
Viso, capelli, busto, vestito di raso e mani sono scolpiti col codice (`tools/genera_giulia.py`), con occhi che ti seguono, palpebre che sbattono, sopracciglia, bocca che si apre quando parla e sorride. Le braccia si muovono da sole (cinematica inversa) per prendere il calice, il menu o il telefono.
Per controllare com'è venuta senza Godot: `python3 tools/anteprima_giulia.py viso` (primo piano) oppure `python3 tools/anteprima_giulia.py scena` (inquadratura del livello).

### Qualità grafica
In `appuntamento3d.gd` c'è `const QUALITY := 2` (come nel livello 1).

## Impostazioni e pausa
- **Impostazioni** (dalla home o dalla pausa): **Volume** (0-100%, predefinito 70%, si sente un "bip" di prova) e **Luminosità** (40-150%, predefinito 100%). Si salvano da sole in `user://impostazioni.cfg` e restano anche dopo aver chiuso il gioco. "Ripristina predefiniti" rimette i valori iniziali. **Indietro** o **ESC** chiude.
- **Pausa** (in tutti i livelli, solo durante la partita): **ESC** o il pulsante tondo **II** in alto ferma tutto (tempo, mamma, musica, effetti) e apre le impostazioni con il titolo "Pausa". **Riprendi** o **ESC** fa ripartire il gioco da dove era; **Esci al menu** torna alla schermata iniziale. Se passi a un'altra finestra (Alt+Tab) il gioco va in pausa da solo.
- Prima e dopo la partita (schermata iniziale del livello, vittoria, game over) **ESC** torna al menu come prima.
- File: `impostazioni.gd` e `pausa.gd`, caricati automaticamente (autoload `Impostazioni` e `Pausa` in `project.godot`).

## Audio
Tutto composto e sintetizzato col codice (`tools/genera_audio.py`), quindi nessun diritto da pagare:
- home: tarantella con mandolino, fisarmonica e tamburello
- livello 1: musica comica e ansiosa (orologio che ticchetta, pizzicato, archi in tremolo); accelera quando sale l'ansia della mamma
- brusio del pub con bicchieri, squillo del telefono all'inizio
- voce della mamma stile cartone animato ("gne gne gne", filtrata come al telefono): normale, arrabbiata, felice, scioccata, preoccupata
- effetti: risposta giusta/sbagliata, urto, panino che cade, vittoria, trombone triste, click dei pulsanti
- livello 2: valzer romantico da ristorante (violino, arpa, contrabbasso) con un orologio che ticchetta, brusio elegante con posate e bicchieri, voce cartoon di Giulia (parla, ride, si offende), sedia che striscia, fruscio, battito del cuore

Per rigenerare solo l'audio del livello 2: `python3 tools/genera_audio.py livello2` (stessa cosa per le texture: `python3 tools/genera_texture.py livello2`).

## File principali
- `home3d.gd`: schermata iniziale e scelta livelli
- `impostazioni.gd`: schermata impostazioni (volume, luminosità), sempre disponibile
- `pausa.gd`: pausa durante la partita (ESC / pulsante II)
- `persona.gd`: personaggi 3D (figlio e mamma) animati
- `assets/audio/`: musica, voci ed effetti
- `assets/mamma/`: foto profilo della mamma
- `assets/font/`: font Poppins (licenza OFL, uso commerciale consentito)
- `cameriere3d.gd`: il livello 3D (camminata, fisica del vassoio, telefonata, luci, ambiente)
- `viewmodel.gd`: braccio, vassoio e panino in prima persona
- `locale3d.gd`: il ristorante (muri, tavoli, sedie, lampade, finestre)
- `hud3d.gd`: interfaccia (chiamata stile smartphone, ansia, tempo, effetti)
- `forme.gd`: materiali PBR e forme 3D generate col codice
- `assets/tex/`: texture (legno, intonaco, mattoni, pelle, tovaglia, pane...). Si rigenerano con `python3 tools/genera_texture.py`
- `appuntamento3d.gd`: il livello 2 (camera seduta, telefono in grembo, Giulia attenta/distratta, telefonata, finali)
- `ragazza.gd`: Giulia (carica le mesh da `giulia_dati.gd` e la anima)
- `giulia_dati.gd`: dati delle mesh di Giulia, generati da `tools/genera_giulia.py` (non modificarlo a mano)
- `sala3d.gd`: il ristorante elegante del livello 2
- `main.gd`: livelli 3-5 (2D), con domande e risposte della mamma (`QUESTIONS`, `LEVEL_QUESTIONS`)
