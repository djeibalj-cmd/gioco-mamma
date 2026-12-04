# Rispondi Alla Mamma

Gioco meme fatto con Godot 4. Tutti e cinque i livelli sono in 3D con grafica realistica: 1 ("Il cameriere"), 2 ("L'appuntamento"), 3 ("La fuga") e 4 ("Il colloquio") in prima persona, 5 ("La mamma in persona", il boss finale) con la casa vista dall'alto.

## Come provarlo
1. Scarica **Godot 4.3 o più recente**, versione *standard* (non .NET): https://godotengine.org/download
2. Apri Godot, premi **Importa** e scegli il file `project.godot` di questa cartella.
3. **Aspetta che finisca l'importazione** delle texture (barra in basso, pochi secondi la prima volta).
4. Premi **F5**. Si apre la schermata iniziale: clicca **GIOCA** e poi il livello.

Serve una scheda video che supporti Vulkan (quasi tutti i PC degli ultimi 8-10 anni).

## Schermata iniziale (home)
Tramonto in montagna, in 3D: a sinistra la mamma che urla dalla roccia col cucchiaio di legno e il telefono, a destra il figlio in equilibrio su un cavo tra due vette, al telefono. Il cavo si flette sotto il suo peso, le nuvole scorrono e la camera segue un po' il mouse.
- **GIOCA** apre la scelta dei livelli (schede cliccabili, quelli non ancora sbloccati sono grigi)
- **Scelta dei livelli** (sfondo diverso dalla home, `scantinato3d.gd`): primo piano su un banco da lavoro in uno scantinato. Al centro la bomba (candelotti di dinamite incartati, nastro isolante, scheda elettronica con chip, timer a display rosso che conta alla rovescia, batteria, fili colorati, detonatori). Il figlio, seduto al banco, sta per tagliare il filo rosso con le tronchesi mentre con l'altra mano tiene ferma la bomba; la mamma, mano sul fianco, gli urla nell'orecchio ("TAGLIA IL ROSSO!", "NO, IL BLU!!", "HAI MANGIATO?!"). I due personaggi sono Giulia del livello 2 nelle varianti "figlio" (capelli corti, felpa, senza trucco) e "mamma" (ricci con chignon e bigodini, occhiali rossi, golfino, perle): vedi `variant` in `ragazza.gd`. Texture della bomba: `python3 tools/texture_bomba.py`. Ogni scheda mostra solo il numero (1, 2, 3...) e il titolo. Un livello si sblocca vincendo il precedente; quelli ancora chiusi sono grigi, col lucchetto e la scritta BLOCCATO. Le schede vanno su righe da 5, quindi la pagina regge anche 10 o più livelli.
- **Per provare tutti i livelli subito**: metti `const SBLOCCA_TUTTO := true` in `home3d.gd` e in `main.gd` (ora è `false`, come nel gioco vero).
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
Prima cena con Giulia al ristorante "Amore Mio": candele, rose, vino, carta da parati damascata in oro, boiserie in noce, soffitto a travi, parquet a spina ungherese, finestre sulla città di notte, bar con lo specchio, piante e altre coppie ai tavoli (sfocate, come in una vera cena a lume di candela). La mamma ti chiama: hai l'auricolare, ma il telefono è nascosto in grembo, sotto il tavolo.

### Il telefono sotto il tavolo
Quando tieni premuto SPAZIO la testa si china davvero (ruota sul collo: gli occhi vanno avanti e giù) e la mano destra solleva il telefono dalla coscia fino a sotto il bordo del tavolo, con un piccolo assestamento naturale. Lo tieni come si fa davvero: dita che avvolgono il bordo, pollice sull'altro lato. Lo schermo è "vivo": foto della mamma, durata della chiamata che scorre e onde della voce quando parla. La sua luce illumina appena la mano. La mano sinistra resta appoggiata sul bordo del tavolo.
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
Tavola apparecchiata: tovaglia di lino che cade con le pieghe, piatti con bordo d'oro, forchette, coltelli e cucchiaini, calici, bicchieri d'acqua, cestino del pane con grissini, rosa, bottiglia e candele (la luce delle candele è tenue, così niente zone bruciate).

## Livello 3: la fuga (3D, prima persona, di corsa)
Di notte, dopo la pioggia, scappi dai carabinieri per le vie del centro storico: sampietrini bagnati che riflettono lampioni e lampeggianti, pozzanghere, palazzi d'intonaco colorato con persiane verdi, balconi con i gerani, panni stesi, voltoni in pietra, il bar ancora aperto, la targa di "Via della Mamma". Dietro di te l'auto della polizia (generica: blu con la striscia rossa, senza scritte né stemmi) con sirena e lampeggianti blu che si riflettono sui muri. Proprio adesso ti chiama la mamma.
- **A / D** oppure **frecce**: cambi corsia (3 corsie)
- **SPAZIO** (oppure **W** / **freccia su**): salti, solo cassette della frutta e transenne si possono saltare
- **I / O / P**: rispondi alla mamma
- **ESC**: pausa

Ostacoli: cassonetti, Vespe parcheggiate, tavolini del bar, cassette della frutta, transenne, auto della polizia ferme coi lampeggianti. La barra **vantaggio sui carabinieri** sale piano mentre corri e cala se urti qualcosa (-26) o se la mamma ti urla nell'orecchio e perdi il passo (-12, -15 se non rispondi). A zero ti prendono: ti giri e l'auto inchioda davanti a te. Se l'ansia della mamma arriva a 100 perdi anche qui. Resisti 50 secondi e li semini. Si corre sempre più veloci e gli ostacoli si fanno più fitti.
In `fuga3d.gd` c'è `const QUALITY := 2` (come negli altri livelli).

## Livello 4: il colloquio (3D, prima persona, seduto)
Colloquio di lavoro all'ultimo piano di un palazzo di uffici, alle 15:47 di un pomeriggio caldo: moquette, controsoffitto con i pannelli LED, boiserie in noce con il logo "GRUPPO VETTORI" (azienda inventata), libreria coi raccoglitori, attestati incorniciati, orologio a muro che ticchetta davvero, piante, distributore d'acqua, porta sul corridoio. A sinistra la vetrata con le veneziane e il panorama della citta' col sole basso che entra a fette sulla scrivania. Davanti a te la selezionatrice, la **Dott.ssa R. Ferraris** (Risorse Umane): blazer blu, camicetta, chignon, occhiali sottili, orecchini di perle. Sulla scrivania il tuo curriculum, la cartellina dei candidati, il blocco giallo, il portatile, la lampada, la caraffa. E proprio adesso ti chiama la mamma.
- **SPAZIO tenuto**: ti asciughi la fronte col fazzoletto (la mano sale col fazzoletto appallottolato)
- **1 / 2 / 3**: rispondi alle domande della selezionatrice (scheda a sinistra)
- **I / O / P**: rispondi alla mamma (chiamata a destra)
- **ESC**: pausa

Due barre: **sudore** (sale sempre, sempre piu' in fretta, e di piu' se la mamma e' in ansia o se ci sono domande in sospeso; lo schermo si riempie di gocce che colano e sfocano la vista) e **impressione** sulla selezionatrice. Il fazzoletto toglie il sudore, ma se lei ti vede asciugarti perdi impressione. Lei alterna momenti in cui ti guarda e ti fa domande a momenti in cui si distrae (legge il CV, scrive sul blocco, guarda il portatile, controlla il telefono): quando sta per rialzare lo sguardo si sente un fruscio e compare "STA ALZANDO LO SGUARDO!", con sempre meno preavviso. Risposte sbagliate o in ritardo, e la mamma che urla troppo forte, fanno calare l'impressione.
Si perde con l'impressione a 0 (ti boccia), con il sudore a 100 (ti sciogli) o con l'ansia della mamma a 100 (la mamma spalanca la porta dell'ufficio). Resisti **60 secondi** e lei sorride e ti stringe la mano: assunto. La difficolta' e' alta di proposito: provata con un giocatore automatico dai riflessi umani su 24 partite, uno bravo vince circa 4 volte su 5, uno buono circa 1 su 2, uno medio perde (in media dopo ~40 s).
In `colloquio3d.gd` c'e' `const QUALITY := 2` e tutte le costanti della difficolta' in alto (commentate).

## Livello 5: la mamma in persona (3D, boss finale, vista dall'alto)
L'ultimo livello e' una boss fight dentro casa. Hai combinato un disastro (letto sfatto, Nutella finita, vaso della nonna...) e la mamma ti insegue per tutto l'appartamento con la ciabatta di pile rosa in mano. La casa si vede dall'alto, senza soffitto, e i muri davanti a te si abbassano da soli quando ti coprirebbero. Ci sono il soggiorno (divano, TV accesa sul quiz, tappeto, poltrona, credenza col servizio buono), la cucina (piano di lavoro, fornelli con la moka, frigo con le calamite, tavolo con la tovaglia a quadretti), la camera dei genitori, il bagno, la tua cameretta, il ripostiglio e il corridoio.
- **WASD** o **frecce**: corri. **SHIFT**: scatto (consuma il fiato; a fiato finito devi aspettare che torni)
- **E**: nasconditi / esci dal nascondiglio
- **I / O / P**: rispondi a quello che la mamma ti urla dietro
- **T**: "finale segreto" (nel gioco non si dice a cosa serve): vicino al comodino della mamma prendi il telefono, premuto di nuovo chiami e poi digiti il codice con i **tasti numerici**
- **ESC**: pausa

La mamma ti insegue trovando sempre la strada piu' corta e ti tira le ciabatte quando ti vede: si ferma, carica il braccio e lancia mirando dove stai andando (l'ombra a terra mostra dove cade la ciabatta). Se scarti di lato DOPO che ha preso la mira, la schivi. Se ti tocca ti prende per un orecchio; quando ti lascia andare resta ferma un attimo e poi hai 2 secondi in cui non puo' riprenderti ne' colpirti (lampeggi), cosi' anche se eri bloccato contro un muro riesci a scappare (`GRAB_FREE`). Tre colpi (ciabattate o orecchie) e hai perso. Le risposte giuste la commuovono un attimo (si ferma); quelle sbagliate o mancate la fanno arrabbiare (barra **RABBIA**): corre di piu' e tira piu' spesso.
Tre finali:
- **Finale normale**: scappa finche' la sua **STANCHEZZA** arriva al 100%. Da meta' in poi ogni tanto si ferma col fiatone. Alla fine si siede per terra: "Vieni qua, va'...". Una partita dura circa un minuto.
- **Finale segreto 1: Telefono Azzurro.** Il telefono della mamma lampeggia sul suo comodino. Prendilo (T, o E), poi premi T: devi stare fermo, digitare un codice di 4 cifre e aspettare gli squilli. Se ti muovi riattacchi, se ti arriva una ciabatta cade la linea, se ti prende ti riprende il telefono. Servono qualche secondo di tranquillita'.
- **Finale segreto 2: il nascondiglio perfetto.** Ci sono sei nascondigli (dietro la tenda, sotto il tavolo, nell'armadio, nella doccia, sotto il tuo letto, e uno speciale). Se la mamma ti vede entrare ti tira fuori subito; altrimenti controlla i nascondigli uno alla volta e prima o poi ti trova... tranne che in uno, l'unico posto della casa che non guarda mai (si scopre giocando).
I finali trovati restano salvati ("Finali trovati: x / 3").
La difficolta' e' alta di proposito: provata con un giocatore automatico che scappa in modo intelligente, uno bravo vince circa 4 volte su 5, uno medio circa 2 su 5, uno scarso perde (in genere entro 30-40 secondi).
Nella schermata iniziale del livello ci sono i comandi e l'elenco dei nascondigli (tenda, tavolo, armadio, doccia, letto... "e forse uno che lei non controlla mai").
In `mamma3d.gd` c'e' `const QUALITY := 2` e tutte le costanti della difficolta' in alto (commentate). Il nome chiamato nel finale segreto e' nella costante `CALL_NAME`.

## Livelli 6-11: il pacchetto "black humor"
Stesso concept (la mamma chiama, rispondi con **I / O / P**), sfide diverse, ironia nera da social: morte, funerali, eredita', lavoro precario, burocrazia. Niente battute su persone reali, vittime, disabilita' o colore della pelle (rischio rimozione dagli store). Tutti usano la base comune `livello_base.gd`.
- **Livello 6 - Il funambolo** (`funambolo3d.gd`): prima persona su un cavo d'acciaio tra due montagne, come nello sfondo della home. **A / D** (o frecce) per restare in equilibrio con l'asta; raffiche di vento annunciate ("RAFFICA DI VENTO >>>"), aquila che ti scambia per una carcassa, cartelli appesi ("QUI E' CADUTO MARIO", "ARRIVO (forse)"). Barra **EQUILIBRIO**: se arriva in fondo cadi per 800 metri. Le domande della mamma: assicurazione sulla vita, testamento, mutande pulite per l'obitorio.
- **Livello 7 - Il funerale dello zio Gino** (`funerale3d.gd`): chiesa con vetrate, bara, foto dello zio sul cavalletto, parenti di spalle. Succedono cose assurde ("Lo zio Gino ha appena visualizzato il gruppo di famiglia", piccioni, gatto, palloncini): premi in tempo il tasto **W/A/S/D** che compare per trattenere la risata. Barra **RISATA TRATTENUTA**: a 100 scoppi a ridere e tutti si girano.
- **Livello 8 - La call di lavoro** (`call3d.gd`): scrivania in camera, portatile con la call (il capo Dott. Capone, Gianni con la cam spenta da 3 mesi, Sara con la spiaggia finta, lo stagista non retribuito bloccato). **M** accende/spegne il microfono; al capo rispondi con **1 / 2 / 3** (solo a microfono acceso), alla mamma con I/O/P (solo a microfono spento, se no tutti sentono). Barra **FIGURACCE IN CALL**.
- **Livello 9 - L'esame di guida** (`patente3d.gd`): in auto per la citta' con l'esaminatore accanto. **A / D** sterzi, **S / SPAZIO / giu'** freni. Semafori, buche "protette dalla Soprintendenza", anatre sulle strisce, doppia fila "TORNO SUBITO", auto contromano, monopattini. Tre errori e sei bocciato.
- **Livello 10 - L'EREDITA' (BOSS)** (`eredita3d.gd`): lo zio Gino ha lasciato tutto "a chi arriva prima". Giardino della villa visto dall'alto, movimento libero. Il cugino butta l'eredita' dalle finestre (dentiera d'oro, Rolex forse falso, servizio buono, TV a tubo, il gatto che scappa, grappa del '74...): prendila (basta passarci sopra) e portala nel TUO baule prima della **zia Carmela**, che porta le cose nel suo e ti prende a borsettate (se ti colpisce ti cade quello che porti, e se e' vicina se lo prende lei). **WASD / frecce** corri, **SHIFT / SPAZIO** spintone (se la colpisci mentre porta qualcosa lo molla), **E** molla l'oggetto. Tre fasi: dalla 2 si toglie le scarpe e tira le bomboniere del '87 (l'ombra a terra mostra dove cadono), dalla 3 corre come una ventenne. Ogni tanto la mamma vuole un oggetto preciso (alone dorato, vale il doppio; se lo prende la zia la mamma si arrabbia). Vinci a 150.000 euro, o se allo scadere (arriva il notaio, 110 secondi) ne hai piu' di lei. Barra del boss in alto al centro: TU contro ZIA.
- **Livello 11 - Lo sportello dell'aldila'** (`aldila3d.gd`): sei l'impiegato dello SPORTELLO ANIME (orario 12:00-12:15). Leggi la pratica di ogni anima e il DECRETO DIVINO (che cambia durante il turno) e premi **A** paradiso o **D** inferno ("Wi-Fi gratis ma non funziona"). Tornano personaggi dei livelli prima (lo zio Gino, Mario caduto dal cavo, il Dott. Capone, l'esaminatore, la zia Carmela). Barra **IRA DI DIO**. Per ora e' l'ultimo livello.
- **Livelli 12-15**: segnaposto ("IN ARRIVO").
Nella scelta livelli i livelli sono divisi in tre schede: **1-5** (scena della bomba), **6-10** e **11-15** (per ora sfondo neutro). Si cambia scheda con le freccette a destra / a sinistra (o con le frecce della tastiera, A / D). Ogni scheda livello e' disegnata col codice (`carta_livello.gd`): colori del tema del livello, l'oggetto simbolo al centro, numero, nastro BOSS sui livelli 5 e 10, titolo che si rimpicciolisce e va a capo da solo; passando col mouse sopra compare la descrizione del livello.
### Grafica dei livelli 6-11
Tutti i modelli sono fatti col codice ma con forme arrotondate e materiali PBR veri, non a blocchi:
- **auto vera** (`auto3d.gd`): utilitaria a 5 porte con carrozzeria a sezioni (fiancate bombate, cofano che scende), vetri, montanti, tetto, passaruota, cerchi a 5 razze con gomme, fari, fanali, paraurti, griglia, maniglie, specchietti e targa. La usano la patente (l'auto della scuola guida, le auto in strada e parcheggiate) e l'eredita' (le due auto col portellone aperto e la roba del trasloco sul portapacchi).
- **arredo urbano** (`arredo3d.gd`): alberi con tronco curvo e chioma a ciuffi di foglie, cipressi, lampioni, palazzi italiani con negozio al piano terra, cornici di pietra, persiane, balconi con ringhiera e vasi, panni stesi, condizionatori, parabole.
- **patente**: abitacolo completo (cruscotto con il quadro strumenti e le lancette che si muovono, radio, bocchette, leva del cambio, pannelli delle porte, sedili, specchietto con i dadi), volante in pelle che gira davvero con le mani attaccate (gli avambracci seguono), esaminatore calvo con baffi, occhiali, cravatta e cartellina che ti guarda.
- **funerale**: chiesa con pavimento di marmo a scacchi, colonne, abside stellata con l'arco dorato, altare di marmo, croce con i raggi, panche con l'inginocchiatoio di velluto, candelabri, lampadari, bara esagonale con le maniglie d'oro, corone di fiori, parenti veri (variante della ragazza) che si girano offesi, la zia che piange, il prete.
- **funambolo**: montagne con roccia, erba e neve che dipendono dalla pendenza e dall'altezza, pali con i massi, guanti sull'asta, aquila modellata (ali a penne, testa bianca, becco).
- **call**: portatile con i tasti veri, touchpad, cerniera, webcam con il led; scrivania con gambe di metallo e tappetino, tazza con il manico, quaderno, piantina grassa, lampada da scrivania, cavo del caricatore, libreria, poster motivazionale, finestra con telaio, tende e termosifone.
- **eredita'**: siepi e bossi arrotondati, cipressi, alberi veri, fontana con il putto e il getto d'acqua, divano con i cuscini e il centrino, armadio con l'anta aperta, nani da giardino; villa con zoccolo, cantonali, cornici delle finestre con il timpano, persiane, tende, tetto di tegole, comignoli, grondaia, portale con colonne, balcone con la balaustra, limoni in vaso, lanterne.
- **aldila'**: sportello di marmo con le cornici dorate, foro per parlare, display, campanello, tampone, la mano del timbro; cancello del paradiso con i ricci, i pilastri e i raggi di luce; portale dell'inferno di massi con le corna e il magma animato; colonnine con il cordone di velluto per la coda.
Le texture nuove (plastica dell'auto, gomma, tessuto dei sedili, pelle del volante, quadro strumenti, radio, facciate, foglie, corteccia, vetrine, marmo a scacchi, cielo stellato) si rigenerano con `python3 tools/texture_grafica6_11.py` (oppure solo alcune: `python3 tools/texture_grafica6_11.py fogliame corteccia`).

Ogni livello ha il suo riquadro iniziale/finale con meme disegnati (NO SAVE POINT, NON RIDERE, SEI MUTATO!, FOGLIO ROSA, POSTO FISSO) e il suo sfondo animato. Il livello 5 vinto apre il 6, e cosi' via fino all'11.

## Impostazioni e pausa
- **Risoluzione**: la finestra si apre a **1920x1080**. Il gioco è disegnato su una base 1280x720 e Godot lo ridisegna alla risoluzione vera della finestra (modalità `canvas_items`): 3D, testi e interfaccia sono nitidi a 1920x1080 e si adattano se ridimensioni la finestra.
- **Impostazioni** (dalla home o dalla pausa), su due colonne:
  - **Audio**: **Volume generale** (predefinito 70%), **Musica**, **Effetti**, **Voci** (bus audio separati, ognuno con il suo "bip" di prova).
  - **Schermo**: **Luminosità** (40-150%) e **Lingua**.
  - **Grafica**: **Modalità** (Finestra / Schermo intero / Senza bordi), **Risoluzione** (1280x720 ... 3840x2160: in finestra è la grandezza della finestra, a schermo intero è la risoluzione del 3D, scalata con AMD FSR se più bassa dello schermo), **Qualità grafica** (Bassa / Media / Alta / Ultra), **V-Sync**, **Limite FPS** (30 ... 240 o nessuno), **Mostra FPS** (contatore in alto a sinistra).
  - **Controller**: **Vibrazione** sì/no.
  - Le righe con le freccette si cambiano col mouse (click), con ← → della tastiera o con la croce/stick del controller. Tutto si salva in `user://impostazioni.cfg`. "Ripristina predefiniti" rimette i valori iniziali. **Indietro**, **ESC** o **B** chiude.
  - **Qualità**: *Bassa* = niente MSAA, 3D all'80% con FSR, ombre dure e piccole, niente SSAO / nebbia volumetrica / riflessi / GI, e i livelli si costruiscono con meno luci e ombre; *Media* = MSAA 2x, ombre morbide basse, SSAO leggera, nebbia volumetrica; *Alta* = com'era il gioco finora (MSAA 4x, tutto acceso); *Ultra* = MSAA 8x, ombre 8192 morbide alte, SSAO alta qualità, nebbia volumetrica più fine. Cambiandola in pausa si vede subito, ma luci e oggetti del livello si ricostruiscono dal livello successivo.
- **Pausa** (in tutti i livelli, solo durante la partita): **ESC** o il pulsante tondo **II** in alto ferma tutto (tempo, mamma, musica, effetti) e apre le impostazioni con il titolo "Pausa". **Riprendi** o **ESC** fa ripartire il gioco da dove era; **Esci al menu** torna alla schermata iniziale. Se passi a un'altra finestra (Alt+Tab) il gioco va in pausa da solo.
- Prima e dopo la partita c'e' un riquadro diverso per ogni livello, con meme disegnati col codice (`riquadro.gd`, niente immagini o emoji esterne): **cameriere** lavagna del pub con cornice di legno, adesivo "POV: la mamma chiama mentre servi 40 tavoli", panino che dondola, telefono "MAMMA" che squilla; **appuntamento** velluto bordeaux damascato, "Giulia: chi e'? / Io: ...nessuno", candela, bandiera "RED FLAG?", cuoricini; **fuga** muro di mattoni con nastro giallo-nero, lampeggianti blu e rossi, manifesto RICERCATO (taglia: 1 merendina), 5 stelle "livello ricercato"; **colloquio** carta millimetrata blu, "Requisiti: 25 anni, 30 di esperienza", "Stipendio: visibilita'", caffe' n.7, gocce di sudore; **mamma** lava con la tovaglia a quadretti, barra del boss "HP 9999/9999", ciabatta che vola, "Speedrun any%", timbro NESSUNA PIETA'. **Vittoria**: tutto verde con i raggi, coppa d'oro che luccica, coriandoli, "GG EZ", "la mamma approva" e una battuta del livello. **Sconfitta**: tutto rosso, faccina che piange a fontana, pioggia di lacrime, tasto "F per rendere omaggio", timbro SKILL ISSUE e una battuta del livello. I due bottoni (**INIZIA / RIPROVA / LIVELLO SUCCESSIVO** e **MENU**) prendono il colore del tema e si premono col mouse o col tasto disegnato (**INVIO**, **ESC**; nel livello 5 vinto **R**). API: `show_overlay(titolo, testo, bottoni, "intro"|"win"|"lose")` in `hud3d.gd`; il tema si ricava dal livello che ha creato l'HUD.
- **Lingua** (nelle impostazioni): **Italiano** o **English**. Cambia subito tutto il gioco, anche a partita in corso dalla pausa: menu, schede dei livelli, HUD, domande e risposte della mamma, dialoghi, cartelli, insegne, riquadri meme, finali. La scelta si salva insieme a volume e luminosità. Restano in italiano solo le scritte dipinte dentro le texture (es. alcune immagini) e i nomi propri (Gino, Carmela, Giulia...).
- File: `impostazioni.gd` e `pausa.gd`, caricati automaticamente (autoload `Impostazioni` e `Pausa` in `project.godot`).

## Controller (joypad)
Tutto il gioco si gioca col controller (Xbox, PlayStation, Switch Pro, Steam Deck... qualunque joypad che Godot riconosce), senza toccare la tastiera:
- **Menu, impostazioni, obiettivi, schermate di inizio/fine livello**: croce o stick = muovi il cursore (tenendo premuto si ripete), **A** = conferma (INVIO), **B** = indietro / menu (ESC), **X** = rigioca (tasto R del livello 5). Nella scelta dei livelli, a destra/sinistra dalla scheda in fondo si cambia pagina. Il cursore compare al primo tasto premuto (anche con le frecce della tastiera).
- **In partita**: **X / Y / B** = le tre risposte alla mamma (I / O / P), **A** = l'azione del livello (salto, guardare il telefono, asciugarsi, freno...), **START** = pausa, croce/stick = movimento. **RB** = scatto/spintone, **LB** = nasconditi / molla l'oggetto, **LT** = finale segreto del livello 5. Eccezioni: nel colloquio e nella call la croce (← ↑ →) sceglie la risposta per la selezionatrice / il capo e nella call **A** accende/spegne il microfono; nel funerale la croce sono i tasti W A S D da premere al volo; nella patente anche i grilletti frenano.
- Lo **stick è analogico** dove serve: vassoio del cameriere, equilibrio del funambolo, volante della patente, corsa nella casa della mamma e nell'eredità.
- **Icone dei tasti**: appena usi il controller, le risposte della mamma mostrano i tasti colorati **X Y B** al posto di I O P, le risposte alla selezionatrice/capo mostrano ← ↑ →, e i bottoni delle schermate mostrano **A / B / X** disegnati. Se torni alla tastiera o al mouse tornano le lettere. Nella schermata d'inizio di ogni livello, se c'è un controller collegato, sotto al riquadro compare la legenda dei comandi del joypad per quel livello.
- **Vibrazione**: quando sbagli una risposta, quando arriva la "secchiata" della mamma, al game over, alla vittoria e allo sblocco di un obiettivo (si spegne nelle impostazioni).
- Come funziona: `pad.gd` (autoload `Pad`) traduce i tasti del joypad in tasti della tastiera "finti", diversi a seconda del momento (menu o partita) e del livello: per questo ogni livello funziona col controller senza modifiche alla sua logica. Se scolleghi il controller, i tasti premuti vengono rilasciati.

## Obiettivi (achievement)
- 27 obiettivi, dal menu **OBIETTIVI** (lista scorrevole, coppa d'oro se sbloccato, data di sblocco, contatori tipo 37/50, barra del totale). Alcuni sono **segreti** ("???") finché non li trovi.
- Quando ne sblocchi uno compare in alto a destra la notifica "OBIETTIVO SBLOCCATO" con la coppa e un suono.
- Elenco: uno per ogni livello completato (11), "Rispondi alla mamma" (tutti gli 11), 50 e 200 risposte giuste, 25 sbagliate, prima sconfitta, stesso livello perso 5 volte, livello vinto senza errori, con l'ansia sotto il 25% o sopra l'85%, i 3 finali del livello 5, il finale segreto, un livello vinto col controller, un'ora in chiamata con la mamma, giocare tra mezzanotte e le 5, volume generale a zero.
- Salvati in `user://obiettivi.cfg`. **Steam**: gli id (`ACH_LV1`, `ACH_RISPOSTE_50`...) sono pronti per essere usati come nomi API degli achievement di Steam; se il gioco gira con il plugin GodotSteam, ogni sblocco viene mandato anche a Steam (`obiettivi.gd`, funzione `_steam`).

## Esportare l'eseguibile
- `export_presets.cfg` ha già i preset **Windows Desktop**, **Linux** e **macOS** (in Godot: Progetto → Esporta). Includono a mano le cartelle `assets/tex` e `assets/mamma`, perché le texture vengono lette come file (con mipmap migliori) e altrimenti non finirebbero nel pacchetto. Il gioco funziona lo stesso anche senza, ma con le texture importate da Godot.

## Trailer
- Nella cartella di consegna ci sono il **trailer principale** (circa 1 minuto) e **11 mini trailer**, uno per livello, in 1920x1080 a 30 fps. Sono registrati dal gioco vero (Movie Maker di Godot, con un "bot" che gioca) e montati con ffmpeg: cartelli con il logo, scritte meme sopra al gioco, schermate di vittoria/game over, suoneria della mamma e tarantella della home.
- Per rifarli: `tools/trailer/` (`cartelli.py` disegna cartelli e scritte meme, `registra_tutti.sh` registra le 11 partite, `monta.py` monta i video). Serve una copia del progetto con `tools/trailer/shot.gd` aggiunto come autoload `Shot`; i dettagli sono nel passaggio di consegne.

## Audio
Tutto composto e sintetizzato col codice (`tools/genera_audio.py`), quindi nessun diritto da pagare:
- home: tarantella con mandolino, fisarmonica e tamburello
- livello 1: musica comica e ansiosa (orologio che ticchetta, pizzicato, archi in tremolo); accelera quando sale l'ansia della mamma
- brusio del pub con bicchieri, squillo del telefono all'inizio
- voce della mamma stile cartone animato ("gne gne gne", filtrata come al telefono): normale, arrabbiata, felice, scioccata, preoccupata. È una voce femminile e acuta (nota circa 1,6 volte più alta della prima versione, risonanze da voce di donna e un filo di soffio) e un po' più bassa di volume. Per rigenerare solo lei: `python3 tools/genera_audio.py mamma` (le costanti `MAMMA_FORMANTI`, `MAMMA_SOFFIO` e `MAMMA_RMS_DB` regolano timbro e volume)
- effetti: risposta giusta/sbagliata, urto, panino che cade, vittoria, trombone triste, click dei pulsanti
- livello 3: galoppo comico da inseguimento (clarinetto, mandolino, basso "zum-pa", rullante), sirena bitonale, passi sui sampietrini (anche nelle pozzanghere), fiatone, salto, atterraggio, "ahia!" quando urti, frenata dell'auto. Si rigenera con `python3 tools/genera_audio.py livello3`
- livello 4: bossa nova d'attesa (piano elettrico, vibrafono, spazzole) con l'orologio, ronzio d'ufficio con aria condizionata e tastiere lontane, ticchettio dell'orologio, fazzoletto, porta che si spalanca. Si rigenera con `python3 tools/genera_audio.py livello4`
- livello 5: tarantella in minore "da boss" (fisarmonica, timpani, archi in tremolo, ottoni nella ripresa), fruscio della ciabatta che vola, ciabattata, cassetto del comodino, tasti del telefono. Si rigenera con `python3 tools/genera_audio.py livello5`
- livello 2: valzer romantico da ristorante (violino, arpa, contrabbasso) con un orologio che ticchetta, brusio elegante con posate e bicchieri, voce cartoon di Giulia (parla, ride, si offende), sedia che striscia, fruscio, battito del cuore

- livello 10 (boss): tango drammatico (fisarmonica, violino, contrabbasso), registratore di cassa, borsettata, miao, bomboniera che si rompe, risata della zia. Si rigenera con `python3 tools/audio_eredita.py`
- livelli 6-10: valzer da circo (funambolo), corale d'organo (funerale), bossa aziendale (call), musica da quiz (patente), arpa e coro (aldila'), piu' vento, chiesa, motore, coro, aquila, caduta, pernacchia trattenuta, risata, suonerie, applausi, quack, timbro, tuono. Si rigenerano con `python3 tools/audio_livelli6_10.py`

Per rigenerare solo l'audio del livello 2: `python3 tools/genera_audio.py livello2`. Le texture del ristorante si rigenerano con `python3 tools/texture_ristorante.py` (oppure una sola, es. `python3 tools/texture_ristorante.py capelli`).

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
- `anatomia.gd`: corpi anatomici lisci per tutti i personaggi: busto e collo (uomo, donna, mamma, zia: petto o seno, vita, fianchi, scapole, trapezi), vestiti che seguono il corpo (maglie, camicette, giacche con lo scollo), bacino coi glutei, braccia e gambe in un pezzo su due ossa (gomiti e ginocchia si piegano senza giunture a palla), scarpe vere (da ginnastica, eleganti, decollete, ciabatte)
- `assets/tex/`: texture (legno, intonaco, mattoni, pelle, tovaglia, pane...). Si rigenerano con `python3 tools/genera_texture.py`
- `appuntamento3d.gd`: il livello 2 (camera seduta, sguardo sul telefono, Giulia attenta/distratta, telefonata, finali)
- `io_seduto.gd`: il mio corpo seduto al tavolo e le mani (livello 2)
- `telefono3d.gd`: il telefono con lo schermo vivo della chiamata (usato nei livelli 2 e 3)
- `fuga3d.gd`: il livello 3 (corsa, corsie, salto, ostacoli, polizia che insegue, telefonata, finali)
- `strada3d.gd`: la via del centro storico a moduli che si ripetono, gli ostacoli e l'auto della polizia
- `corsa_mani.gd`: le mani mentre corri (telefono nella destra, pugno sinistro)
- `tools/texture_strada.py`: texture della strada (sampietrini, lastre, intonaco vecchio, persiane, portone, saracinesca, finestre accese, vetrina del bar, pozzanghere)
- `ragazza.gd`: Giulia (carica le mesh da `giulia_dati.gd` e la anima)
- `giulia_dati.gd`: dati delle mesh di Giulia, generati da `tools/genera_giulia.py` (non modificarlo a mano)
- `sala3d.gd`: il ristorante elegante del livello 2 (tovaglie con le pieghe, clienti, bar, piante, luci)
- `tools/texture_ristorante.py`: texture del ristorante (carta da parati damascata, lino, capelli, raso, parquet a spina, noce, velluto, città di notte, quadro a olio, schermo del telefono)
- `colloquio3d.gd`: il livello 4 (sudore, fazzoletto, selezionatrice attenta/distratta, domande del colloquio, telefonata, finali)
- `ufficio3d.gd`: l'ufficio del colloquio (stanza, vetrata con veneziane e citta', scrivania, libreria, orologio, porta)
- `io_colloquio.gd`: il mio corpo seduto in giacca e cravatta e il braccio col fazzoletto
- `tools/texture_ufficio.py`: texture dell'ufficio (moquette, controsoffitto, citta' di giorno, curriculum, cartellina, raccoglitori, attestato, lamelle)
- `mamma3d.gd`: il livello 5 (inseguimento, percorsi della mamma, ciabatte, stanchezza, nascondigli, telefono, finali)
- `casa3d.gd`: la casa del livello 5 (stanze, muri che si abbassano, mobili, nascondigli, pianta per le collisioni)
- `corpo.gd`: figlio e mamma in piedi interi (gambe che corrono senza scivolare; la mamma in maglioncino lilla con scollo a V, pantaloni comodi, capelli lunghi, occhiali e ciabatte di pile)
- `tools/texture_casa.py`: texture della casa (rovere, gres, piastrelle, tessuto del divano, jeans, tappeto, copriletto, carta da parati, schermo della TV, pile delle ciabatte, panni, quadretti)
- `main.gd`: vecchia versione 2D dei livelli (non piu' usata per giocare), con le domande e risposte della mamma (`QUESTIONS`, `LEVEL_QUESTIONS`) usate da tutti i livelli
- `livello_base.gd`: base comune dei livelli 6-10 (stati, telefonata della mamma, HUD, pausa, finali)
- `funambolo3d.gd`, `funerale3d.gd`, `call3d.gd`, `patente3d.gd`, `aldila3d.gd`: i livelli 6-10
- `tools/texture_livelli6_10.py`: foto dello zio Gino, asfalto, marmo
- `tools/audio_livelli6_10.py`: musiche ed effetti dei livelli 6-10
- `eredita3d.gd`: il livello 10, boss "l'eredita'" (giardino, oggetti, zia Carmela, bomboniere, barra del boss)
- `carta_livello.gd`, `carta_icona.gd`: le schede disegnate della scelta livelli
- `tools/audio_eredita.py`: musica ed effetti del livello 10
- `auto3d.gd`: l'automobile modellata col codice (patente, eredita')
- `arredo3d.gd`: alberi, cipressi, lampioni e palazzi con negozi
- `tools/texture_grafica6_11.py`: texture della grafica nuova dei livelli 6-11
