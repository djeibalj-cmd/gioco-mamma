extends RefCounted
# VERSIONE DEMO (per Steam / Next Fest): solo questi livelli si giocano, gli altri sono "nel gioco completo".
# Per fare lo zip della demo si mette ATTIVA a true (come SBLOCCA_TUTTO).

const ATTIVA := false
# indici dei livelli (0 = livello 1): 5 = funambolo, 8 = scuola guida, 10 = lo Sportello Anime (aldila')
const LIVELLI := [5, 8, 10]


static func ok(i: int) -> bool:
	return not ATTIVA or LIVELLI.has(i)
