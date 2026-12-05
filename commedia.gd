# LA DIVINA CHIAMATA (livelli 13-15): quello che si porta da un livello all'altro.
# Funziona come un checkpoint: finisci l'Inferno e si salva cosa hai raccolto; il Purgatorio parte da li'.
# Se un livello si gioca dal menu senza aver fatto il precedente, valgono i valori di partenza.
#   lumini       fiammelle raccolte all'Inferno: nel Purgatorio ognuna toglie una risposta sbagliata (tasto E)
#   p_rimaste    le "P" sulla fronte che non hai cancellato in Purgatorio: in Paradiso pesano (ti muovi piu' lento)
#   bruciature   quanto ti sei scottato all'Inferno (solo per il riepilogo finale)
#   sbagli       errori fatti col mondo intero (per il riepilogo della mamma alla fine)
#   tentativi    quante volte puoi ancora provare Lucifero (finiti: si riparte dal pozzo dell'Inferno)
#   tentativi    vale anche per l'Archivista (boss del Purgatorio)
#   bis          1 = Lucifero giocato dal menu come livello extra "13 bis" (finiti i tentativi si riprova Lucifero)
#                2 = l'Archivista dal menu, livello extra "14 bis"
#   meta         1 = finiti i tentativi contro l'Archivista: il Purgatorio riparte da META' salita

const SAVE_PATH := "user://save.cfg"
const DEFAULT := {"lumini": 2, "p_rimaste": 3, "bruciature": 0, "sbagli": 0, "tentativi": 3, "bis": 0, "meta": 0}


static func carica() -> Dictionary:
	var d := DEFAULT.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return d
	for k in DEFAULT:
		d[k] = int(cfg.get_value("commedia", k, DEFAULT[k]))
	return d


static func salva(valori: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	for k in valori:
		cfg.set_value("commedia", k, int(valori[k]))
	cfg.save(SAVE_PATH)


# Nonno Virgilio: la guida (parla nei sottotitoli in giallo antico)
const VIRGILIO_COL := Color(1.0, 0.86, 0.55)
