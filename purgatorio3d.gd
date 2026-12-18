extends "res://livello_base.gd"
# LIVELLO 14: LA DIVINA CHIAMATA - II. PURGATORIO (parkour in prima persona)
# Sei uscito dall'Inferno sulla spiaggia ai piedi della montagna del Purgatorio. In cima c'e' l'Eden.
# Si sale a piedi lungo la cornice che gira attorno alla montagna: sporgenze di roccia, muri da scalare,
# frane di massi, pugni a molla piantati nella roccia, lastre che crollano appena ci metti piede.
# Alla fine di ogni cornice un muro con TRE sporgenze, una per ogni risposta a una domanda sui livelli
# passati: aggrappati a quella giusta. Quella sbagliata si stacca, crolla anche il pavimento e giu' si va.
# NIENTE CHECKPOINT: se cadi, cadi davvero (fino alla cornice di sotto, o alla spiaggia).
#   W A S D / levetta       cammini              SHIFT / RB       corri
#   SPAZIO / A              salti                E (o 9) / RT     ti aggrappi alla sporgenza (in aria, davanti a un bordo)
#   appeso: SPAZIO, W o E   sali                 appeso: S        ti lasci andare
#   Q / LB                  usi un LUMINO dell'Inferno: al bivio ti illumina la risposta giusta
#   MOUSE / levetta destra  guardi               I / O / P        rispondi alla mamma
# Al tramonto in Purgatorio non si sale piu': se il sole cala prima della cima, game over.

const Commedia := preload("res://commedia.gd")
const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")
const A := preload("res://anatomia.gd")
const Angelo := preload("res://angelo.gd")
const Pub := preload("res://pub_asset.gd")

const CORNICI := 7
const INCASSO := 2.7      # le lastre entrano nella roccia fino in fondo alle conche della parete (niente buchi dietro)
const PRATO_R := 62.0     # fin dove si puo' camminare sul prato (oltre c'e' solo nebbia)
const NEBBIA := Color(0.6, 0.62, 0.64)   # grigio della nebbia che chiude l'orizzonte
const FRANA_H := 3.0           # altezza del cumulo della frana appeso alla parete, sopra la cima della rampa
const W := 3.8                 # larghezza della cornice (dal fianco della montagna verso il vuoto)
const EYE := 1.62
const WALK := 4.3
const RUN := 7.2
const JUMP_V := 6.7           # salto un po' piu' basso (-8% di altezza): il parkour era troppo facile
const GRAV := 16.0
const HANG_DROP := 1.50        # piedi sotto il bordo quando sei appeso (gli occhi spuntano appena sopra il bordo)
const CLIMB_T := 0.8

const NOMI := [
	"I CORNICE - I SUPERBI", "II CORNICE - GLI INVIDIOSI", "III CORNICE - GLI IRACONDI", "IV CORNICE - GLI ACCIDIOSI",
	"V CORNICE - GLI AVARI", "VI CORNICE - I GOLOSI", "VII CORNICE - I DISTRATTI",
]

# domande dei bivi: sui livelli che hai gia' giocato (risposta giusta = indice 0, poi si mescolano)
const DOMANDE := [
	{"q": "Livello 1: cosa portavi sul vassoio tra i tavoli?", "a": ["Un panino", "Una torta", "Il caffe'"]},
	{"q": "Livello 2: come si chiamava la ragazza dell'appuntamento?", "a": ["Giulia", "Giorgia", "Martina"]},
	{"q": "Livello 3: da chi scappavi di notte?", "a": ["Dai carabinieri", "Dalla zia Carmela", "Da un cane"]},
	{"q": "Livello 4: con cosa ti asciugavi la fronte al colloquio?", "a": ["Il fazzoletto", "La cravatta", "Il curriculum"]},
	{"q": "Livello 5: cosa aveva in mano la mamma mentre ti inseguiva?", "a": ["La ciabatta", "Il mestolo", "Il telefono"]},
	{"q": "Livello 6: quanto vuoto c'era sotto il cavo del funambolo?", "a": ["800 metri", "80 metri", "8 metri"]},
	{"q": "Livello 7: di chi era il funerale?", "a": ["Dello zio Gino", "Della zia Pina", "Del gatto"]},
	{"q": "Livello 7: chi ha ereditato tutto alla fine?", "a": ["Il gatto", "La zia Carmela", "Tu"]},
	{"q": "Livello 8: quale tasto accendeva il microfono nella call?", "a": ["M", "C", "SPAZIO"]},
	{"q": "Livello 9: chi attraversava la strada all'esame di guida?", "a": ["Le anatre", "Le galline", "Una mucca"]},
	{"q": "Livello 10: con cosa ti picchiava la zia Carmela?", "a": ["La borsetta", "Il bastone", "Una ciabatta"]},
	{"q": "Livello 11: che lavoro facevi nell'aldila'?", "a": ["Smistavo le anime", "Il portinaio", "L'angelo custode"]},
	{"q": "Livello 12: quanto costava l'otturazione dal dentista?", "a": ["380 euro", "80 euro", "Gratis"]},
	{"q": "Livello 13: cosa ha tatuato Lucifero sul petto?", "a": ["MAMMA col cuore", "Un teschio", "Il suo nome"]},
	{"q": "Livello 13: cosa ti cadeva addosso nel pozzo?", "a": ["Massi infuocati", "Monete d'oro", "Lasagne"]},
	{"q": "Livello 13: cosa ti mandava la mamma per battere Lucifero?", "a": ["Le ciabatte", "Le lasagne", "Le preghiere"]},
	{"q": "Livello 2: come si chiamava il ristorante?", "a": ["Amore Mio", "Da Gino", "La Pergola"]},
	{"q": "Livello 2: quanto dovevi resistere alla cena?", "a": ["60 secondi", "10 minuti", "Tutta la sera"]},
	{"q": "Livello 5: quanti colpi di ciabatta e sei finito?", "a": ["Tre", "Uno", "Dieci"]},
	{"q": "Livello 5: come si chiamava la mamma sulla barra della vita?", "a": ["Distruttrice di Ciabatte", "Regina della Cucina", "Signora del Mestolo"]},
	{"q": "Livello 6: tra cosa era teso il cavo del funambolo?", "a": ["Due montagne", "Due grattacieli", "Due campanili"]},
	{"q": "Livello 6: cosa ti faceva cadere dal cavo, oltre alla mamma?", "a": ["Il vento e le aquile", "I piccioni", "La pioggia"]},
	{"q": "Livello 7: cosa NON dovevi fare in chiesa?", "a": ["Ridere", "Piangere", "Dormire"]},
	{"q": "Livello 8: quante persone erano collegate alla call?", "a": ["Quattordici", "Tre", "Cento"]},
	{"q": "Livello 9: chi aveva bocciato l'esaminatore prima di te?", "a": ["Tua madre", "Tuo padre", "Il notaio"]},
	{"q": "Livello 9: quanti errori e sei bocciato?", "a": ["Tre", "Uno", "Cinque"]},
	{"q": "Livello 10: a chi lo zio Gino ha lasciato tutto?", "a": ["A chi arriva prima", "Alla zia Carmela", "Al gatto"]},
	{"q": "Livello 10: quanti soldi dovevi mettere nel baule?", "a": ["150.000 euro", "15.000 euro", "1 milione"]},
	{"q": "Livello 10: chi arrivava alla fine del tempo?", "a": ["Il notaio", "La polizia", "Il prete"]},
	{"q": "Livello 11: come si chiamava il posto dove lavoravi?", "a": ["Sportello Anime", "Ufficio Paradiso", "Dogana Celeste"]},
	{"q": "Livello 11: cosa decideva chi andava all'inferno?", "a": ["Il Decreto Divino", "Il sorteggio", "La mamma"]},
	{"q": "Livello 12: cosa stringevi quando il trapano prendeva il nervo?", "a": ["Il bracciolo", "La mano del dentista", "Il telefono"]},
	{"q": "Livello 13: chi ti guidava giu' per l'inferno?", "a": ["Nonno Virgilio", "Zio Gino", "Lucifero"]},
]

# le cornici: pezzi di percorso uno dopo l'altro (sempre piu' difficili)
#   ripiano L | gradini n gap salita | crollo n gap salita | muro h | frana L salita ogni_s | pugni L n periodo | bivio
const PERCORSO := [
	[["ripiano", 9.0], ["gradini", 4, 1.9, 0.5], ["ripiano", 5.0], ["muro", 2.5], ["ripiano", 5.0], ["gradini", 3, 2.3, 0.6], ["ripiano", 5.0], ["bivio"]],
	[["ripiano", 6.0], ["pugni", 12.0, 3, 2.7], ["ripiano", 4.0], ["muro", 2.8], ["ripiano", 3.0], ["gradini", 4, 2.5, 0.5], ["ripiano", 5.0], ["bivio"]],
	[["ripiano", 6.0], ["frana", 15.0, 3.0, 3.2], ["ripiano", 4.0], ["crollo", 4, 2.2, 0.3], ["ripiano", 4.0], ["muro", 2.9], ["ripiano", 5.0], ["bivio"]],
	[["ripiano", 6.0], ["gradini", 4, 3.6, 0.3], ["ripiano", 4.0], ["pugni", 14.0, 4, 2.3], ["muro", 3.0], ["ripiano", 5.0], ["bivio"]],
	[["ripiano", 6.0], ["crollo", 5, 2.6, 0.4], ["ripiano", 4.0], ["frana", 16.0, 3.4, 2.5], ["ripiano", 4.0], ["gradini", 3, 3.8, 0.4], ["ripiano", 5.0], ["bivio"]],
	[["ripiano", 6.0], ["pugni", 14.0, 4, 2.0], ["ripiano", 3.0], ["muro", 3.0], ["crollo", 4, 2.8, 0.5], ["ripiano", 5.0], ["bivio"]],
	[["ripiano", 6.0], ["frana", 16.0, 3.6, 2.1], ["ripiano", 4.0], ["gradini", 4, 3.8, 0.4], ["pugni", 12.0, 3, 1.8], ["ripiano", 5.0], ["bivio"]],
]


class ParkourUI extends Control:
	var level
	var font_b: Font
	var font_m: Font
	var t := 0.0
	var ultimi := -1           # peccati mostrati l'ultima volta (per il "-1" che salta fuori)
	var pop_t := 9.0

	func _process(delta: float) -> void:
		t += delta
		pop_t += delta
		queue_redraw()

	func _panel(r: Rect2, bg: Color, border: Color, w: int = 2, rad: int = 16) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.set_corner_radius_all(rad)
		sb.border_color = border
		sb.set_border_width_all(w)
		draw_style_box(sb, r)

	func _draw() -> void:
		if level == null:
			return
		var L = level
		var Wd := size.x
		var H := size.y
		# PECCATI: si parte da 7, ogni risposta giusta fa -1
		var rimasti: int = maxi(0, CORNICI - int(L.p_tolte))
		if ultimi >= 0 and rimasti < ultimi:
			pop_t = 0.0
		ultimi = rimasti
		var titolo := tr("PECCATI")
		var tsz := font_b.get_string_size(titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26)
		var num := str(rimasti)
		var k := 1.0 + 0.35 * maxf(0.0, 1.0 - pop_t / 0.35)       # il numero si gonfia quando scende
		var nfs := int(38.0 * k)
		var nsz := font_b.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs)
		var tot := tsz.x + 16.0 + 60.0
		var pk_x := Wd * 0.5 - tot * 0.5 + 40.0
		_panel(Rect2(pk_x - 18, 14, tot + 36, 64), Color(0.04, 0.05, 0.08, 0.6), Color(0.8, 0.16, 0.12, 0.6), 2, 14)
		draw_string_outline(font_b, Vector2(pk_x, 58), titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.5))
		draw_string(font_b, Vector2(pk_x, 58), titolo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.92, 0.18, 0.13))
		var nx := pk_x + tsz.x + 16.0 + 30.0 - nsz.x * 0.5
		var col_n := Color(1.0, 0.95, 0.88) if rimasti > 0 else Color(0.45, 0.95, 0.5)
		draw_string_outline(font_b, Vector2(nx, 46 + nsz.y * 0.32), num, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, 8, Color(0, 0, 0, 0.6))
		draw_string(font_b, Vector2(nx, 46 + nsz.y * 0.32), num, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, col_n)
		# "-1" verde che sale e sparisce
		if pop_t < 1.6:
			var pk_a := clampf(1.6 - pop_t, 0.0, 1.0)
			var py := 52.0 - pop_t * 18.0
			draw_string_outline(font_b, Vector2(nx + nsz.x + 22.0, py), "-1", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 7, Color(0, 0, 0, 0.6 * pk_a))
			draw_string(font_b, Vector2(nx + nsz.x + 22.0, py), "-1", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.45, 1.0, 0.5, pk_a))
		# quota (barra verticale a sinistra)
		var bx := 34.0
		var by := 300.0
		var bh := 230.0
		_panel(Rect2(bx - 8, by - 34, 128, bh + 60), Color(0.04, 0.05, 0.08, 0.6), Color(1, 1, 1, 0.15), 1, 12)
		draw_string(font_m, Vector2(bx, by - 14), tr("QUOTA"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.92, 1.0, 0.85))
		draw_rect(Rect2(bx, by, 14, bh), Color(1, 1, 1, 0.12))
		var f: float = clampf(float(L.quota) / maxf(1.0, float(L.top_y)), 0.0, 1.0)
		var fb: float = clampf(float(L.best_y) / maxf(1.0, float(L.top_y)), 0.0, 1.0)
		draw_rect(Rect2(bx, by + bh * (1.0 - f), 14, bh * f), Color(0.55, 0.85, 1.0))
		draw_rect(Rect2(bx - 3, by + bh * (1.0 - fb) - 1, 20, 3), Color(1.0, 0.85, 0.35))
		draw_string(font_b, Vector2(bx + 24, by + bh * (1.0 - f) + 6), "%d m" % int(L.quota), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
		draw_string(font_m, Vector2(bx + 24, by + 10), tr("cima") + " %d" % int(L.top_y), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.85, 1.0, 0.7))
		# mirino
		if L.state == 1:
			var c0 := Vector2(Wd * 0.5, H * 0.5)
			draw_circle(c0, 3.0, Color(0, 0, 0, 0.5))
			draw_circle(c0, 2.0, Color(1, 1, 1, 0.8))
		# suggerimento d'azione (aggrappati / sali / lasciati)
		var hint: String = L.hint
		if hint != "":
			var a := 0.75 + 0.25 * sin(t * 6.0)
			var hy := H * 0.5 + 90.0
			draw_multiline_string_outline(font_b, Vector2(0, hy), hint, HORIZONTAL_ALIGNMENT_CENTER, Wd, 22, -1, 7, Color(0, 0, 0, 0.7 * a))
			draw_multiline_string(font_b, Vector2(0, hy), hint, HORIZONTAL_ALIGNMENT_CENTER, Wd, 22, -1, Color(1.0, 0.95, 0.7, a))
		# domanda del bivio
		var bq: Dictionary = L.bivio_ui
		if not bq.is_empty():
			# tra la barra della quota (sinistra) e il telefono della mamma (destra)
			var x0 := Wd * 0.135
			var pw := Wd * 0.67 - x0 - 10.0
			var r := Rect2(Vector2(x0, 84), Vector2(pw, 178))
			_panel(r, Color(0.04, 0.05, 0.1, 0.9), Color(1.0, 0.88, 0.55, 0.9), 3, 14)
			draw_string(font_b, r.position + Vector2(20, 30), tr("L'ANGELO CHIEDE") + "  -  " + tr(NOMI[int(bq["k"])]), HORIZONTAL_ALIGNMENT_LEFT, pw - 40, 15, Color(1.0, 0.85, 0.5))
			draw_multiline_string(font_b, r.position + Vector2(20, 62), tr(str(bq["q"])), HORIZONTAL_ALIGNMENT_LEFT, pw - 40, 21, 2, Color(1, 1, 1))
			# le tre risposte, nell'ordine in cui le vedi da sinistra a destra
			var ans: Array = bq["ans"]
			var cw := (pw - 40.0) / 3.0
			for j in ans.size():
				var bx2 := r.position.x + 20.0 + cw * float(j)
				var br := Rect2(Vector2(bx2 + 4, r.position.y + 104), Vector2(cw - 8, 44))
				_panel(br, Color(0.25, 0.17, 0.08, 0.9), Color(1, 0.9, 0.7, 0.6), 2, 8)
				draw_string(font_m, br.position + Vector2(0, -4), tr(["SINISTRA", "CENTRO", "DESTRA"][j]), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 11, Color(0.85, 0.85, 0.95, 0.8))
				draw_multiline_string(font_b, br.position + Vector2(8, 19), str(ans[j]), HORIZONTAL_ALIGNMENT_CENTER, br.size.x - 16, 14, 2, Color(1, 0.96, 0.85))
			draw_string(font_m, r.position + Vector2(20, 168), tr("Aggrappati al cartello con la risposta giusta, poi sali"), HORIZONTAL_ALIGNMENT_CENTER, pw - 40, 13, Color(0.75, 0.85, 1.0, 0.9))
		if L.fade > 0.0:
			draw_rect(Rect2(0, 0, Wd, H), Color(0, 0, 0, L.fade))


var cam: Camera3D
var ui: ParkourUI
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var env: Environment
var pl: CharacterBody3D
var pl_shape: CollisionShape3D
var angelo: Node3D
var mats := {}
var hands: Array = []            # [Node3D (pugno), MeshInstance3D (avambraccio)] x2
var wind: AudioStreamPlayer

# giocatore
var yaw := 0.0
var pitch := 0.0
var pstate := "terra"            # "terra" | "aria" | "appeso" | "sale" | "crolla"
var air_top := 0.0
var step_t := 0.0
var step_snd := 0.0
var land_dip := 0.0
var shake := 0.0
var coyote := 0.0
var jump_buf := 0.0
var grab_buf := 0.0
var hang_edge := Vector3.ZERO
var hang_n := Vector3.ZERO
var hang_top := 0.0
var hang_body: Object = null
var hang_t := 0.0
var hang_bad := false
var climb_from := Vector3.ZERO
var climb_t := 0.0
var climb_end := Vector3.ZERO
var stuck_t := 0.0
var last_free := Vector3.ZERO
var stun := 0.0
var push := Vector3.ZERO
var start_pos := Vector3.ZERO
var start_yaw := 0.0
var fade := 0.0
var sea_t := -1.0
var sea_vel := 1.0              # 1 = caduta in mare; 2.2 = risposta sbagliata (nero veloce)
var sea_msg := ""

# progressi
var quota := 0.0
var best_y := 0.0
var top_y := 60.0
var p_tolte := 0
var errori := 0
var sbagli := 0
var lumini := 0
var hint := ""
var bivio_ui: Dictionary = {}
var win_t := -1.0
var da_meta := false              # si riparte da meta' salita (finiti i tentativi contro l'Archivista)
var al_boss := false

# mondo
var crolli: Array = []           # {"body", "mesh", "t", "home"}
var pugni: Array = []            # {"node", "arm", "spring", "glove", "per", "ph", "out_dir", "base", "y", "snd"}
var frane: Array = []            # {"th0", "th1", "y0", "y1", "every", "t", "warn"}
var massi: Array = []            # {"n", "f", "frana", "r", "v", "fall", "vel", "pos"}
var bivi: Array = []             # {"k", "floor", "floor_mesh", "th", "y", "r_in", "lane_w", "q", "order", "good", "labels", "solved", "down_t", "lit"}
var pool: Array = []
var _rock_cache := {}
var tappe: Array = []             # [tipo, th, y, cornice] di ogni pezzo (serve anche alle prove)


func _init() -> void:
	level_num = 14
	level_name = "PURGATORIO"
	level_time = 330.0
	next_scene = "res://archivista3d.tscn"
	music_file = "musica_purgatorio.ogg"
	music_db = -13.0
	q_slow = 8.0
	q_fast = 6.0
	gap_min = 4.0
	gap_max = 7.0
	call_enabled = true
	intro_text = "Sei uscito dall'Inferno ai piedi della montagna del Purgatorio.\nIn cima c'e' l'Eden. Ci si arriva a piedi. Saltando.\n\nW A S D  cammini      SHIFT  corri      SPAZIO  salti\nE  ti aggrappi a una sporgenza (in aria, davanti al bordo)   poi SPAZIO  sali\nI / O / P (1 / 2 / 3)  rispondi alla mamma\n\nFrane, pugni a molla, lastre che crollano. NESSUN CHECKPOINT:\nse cadi, cadi davvero. Arriva in cima prima del tramonto."
	win_text = "Sei in cima. Il giardino dell'Eden.\nVirgilio: \"Io qui mi fermo. Da qui in su ti accompagna tua madre.\nCioe', ti aspetta. Lassu'. Con le mani sui fianchi.\""
	ansia_lose_text = "La mamma ha chiamato l'angelo portinaio.\nTi hanno rimandato giu' con un biglietto:\n\"Prima richiama tua madre.\""
	mom_questions = [
		{"q": "Dove sei? Sento il vento.", "a": ["In montagna, mamma", "Appeso a una roccia", "Sto cadendo"], "good": 0},
		{"q": "Non sudare, che poi prendi freddo.", "a": ["Si', mamma, vado piano", "Sto facendo parkour", "Sudo come un maiale"], "good": 0},
		{"q": "Cos'e' questo parkour? E' pericoloso?", "a": ["E' una passeggiata, mamma", "Molto pericoloso", "Non lo so nemmeno io"], "good": 0},
		{"q": "Hai le scarpe buone? Quelle che ti ho comprato io?", "a": ["Si', proprio quelle", "Sono scalzo", "Le ho perse all'Inferno"], "good": 0},
		{"q": "Tua cugina e' salita in funivia. Perche' tu no?", "a": ["Era rotta, mamma", "Qui non c'e' la funivia", "Perche' sono scemo"], "good": 0},
		{"q": "Ti ho messo un panino nello zaino. Mangialo!", "a": ["Grazie mamma, dopo", "Non ho lo zaino", "L'ha preso un'anima"], "good": 0},
		{"q": "Quando arrivi in cima mandami una foto.", "a": ["Certo, mamma", "Non so se si puo' fotografare un angelo", "Non c'e' campo"], "good": 0},
		{"q": "Hai detto all'angelo che sei mio figlio? Magari ti fa lo sconto.", "a": ["Gliel'ho detto, mamma", "Qui non fanno sconti", "No, mi vergognavo"], "good": 0},
	]


func _ready() -> void:
	super._ready()
	set_physics_process(true)


# ------------------------------------------------------------ geometria

func _mat_bordino_nero() -> ShaderMaterial:
	# contorno a guscio: la roccia un filo piu' grande, nera, di cui si vede solo il retro (le facce dei massi
	# del purgatorio guardano verso fuori: cull_front)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, fog_disabled;
uniform float spessore = 0.075;
void vertex() {
	VERTEX += normalize(VERTEX) * spessore;
}
void fragment() {
	ALBEDO = vec3(0.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _rm(y: float) -> float:
	# raggio della montagna a quell'altezza (si stringe salendo)
	return 26.0 - 0.2 * y


func _rc(y: float) -> float:
	return _rm(y) + W * 0.5


func _pt(th: float, r: float, y: float) -> Vector3:
	return Vector3(cos(th) * r, y, sin(th) * r)


func _basis(th: float, tilt: float = 0.0) -> Basis:
	var x := Vector3(cos(th), 0, sin(th))
	var tg := Vector3(-sin(th), 0, cos(th))
	var z := tg * cos(tilt) + Vector3.UP * sin(tilt)
	var y := z.cross(x)
	return Basis(x, y, z)


func _mats() -> void:
	# REALISMO: parete di roccia vera (shader triplanare a due scale + cavita'), lastre di cemento, prato
	mats["monte"] = _roccia_mat()
	var cem := {"uv1_triplanar": true, "uv1_scale": Vector3(0.42, 0.42, 0.42), "normal_scale": 1.4, "roughness": 1.0}
	mats["lastra"] = Forme.mat("cemento_lastra_purg", "cemento", cem.merged({"albedo_color": Color(1.0, 0.98, 0.95)}))
	mats["roccia"] = Forme.mat("cemento_muro_purg", "cemento", cem.merged({"albedo_color": Color(0.9, 0.88, 0.84)}))
	mats["corpo"] = Forme.mat("cemento_corpo_purg", "cemento", cem.merged({"albedo_color": Color(0.78, 0.76, 0.72), "uv1_scale": Vector3(0.33, 0.33, 0.33)}))
	mats["crollo"] = Forme.mat("cemento_crepato_purg", "cemento", cem.merged({"albedo_color": Color(0.74, 0.66, 0.58), "normal_scale": 2.0}))
	# cemento a cassaforma vero (Poly Haven, CC0, vedi CREDITI_ASSET.md) per muri e corpi: se manca resta quello di prima
	var cv := Pub.mat_ph("concrete_wall_008", cem.merged({"albedo_color": Color(0.86, 0.88, 0.98)}), Pub.CC0)
	if cv != null:
		mats["roccia"] = cv
		mats["corpo"] = Pub.mat_ph("concrete_wall_008", cem.merged({"albedo_color": Color(0.74, 0.76, 0.84), "uv1_scale": Vector3(0.33, 0.33, 0.33)}), Pub.CC0)
	mats["roccia_viva"] = mats["corpo"]
	mats["crollo_corpo"] = Forme.mat("cemento_crollo_corpo_purg", "cemento", cem.merged({"albedo_color": Color(0.6, 0.52, 0.45)}))
	mats["ghiaia"] = Forme.mat("ghiaia_frana_purg", "lastre", {"albedo_color": Color(0.8, 0.72, 0.62), "uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8), "normal_scale": 1.4})
	mats["masso"] = Forme.mat("masso_purg2", "rupe", {"albedo_color": Color(0.95, 0.92, 0.88), "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "normal_scale": 1.6, "vertex_color_use_as_albedo": true})
	# massi della frana (e il cumulo da cui partono): bordino nero sottile per vederli subito
	mats["masso_frana"] = mats["masso"].duplicate()
	mats["masso_frana"].next_pass = _mat_bordino_nero()
	mats["prato"] = _prato_mat()
	mats["legno"] = Forme.mat("legno_pugno", "legno", {"albedo_color": Color(0.6, 0.42, 0.28), "uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	mats["ferro"] = Forme.mat("molla_ferro", "", {"albedo_color": Color(0.55, 0.56, 0.58), "metallic": 1.0, "roughness": 0.35})
	mats["guantone"] = Forme.mat("guantone_rosso2", "", {"albedo_color": Color(0.8, 0.06, 0.05), "roughness": 0.4, "clearcoat_enabled": true, "clearcoat": 0.6})
	mats["bianco"] = Forme.mat("guantone_bianco", "pelle", {"albedo_color": Color(0.95, 0.93, 0.88), "roughness": 0.5})
	# righe dipinte sulla parete dei bivi (dividono le tre risposte)
	mats["riga"] = Forme.mat("riga_bivio_purg", "", {"albedo_color": Color(0.95, 0.92, 0.84), "roughness": 0.9, "emission_enabled": true,
		"emission": Color(1.0, 0.95, 0.85), "emission_energy_multiplier": 0.25})


func _prato_mat() -> ShaderMaterial:
	# prato senza quadrettoni: due scale della stessa texture (una ruotata) + macchie grandi di colore
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec3 a1 = texture(ta, p * 0.31).rgb;
	vec3 a2 = texture(ta, rot * p * 0.13 + 0.37).rgb;
	float m = textureLod(ta, p * 0.011, 8.0).g;
	vec3 c = mix(a1, a2, 0.45);
	c *= mix(vec3(0.82, 0.86, 0.78), vec3(1.08, 1.04, 0.92), smoothstep(0.25, 0.45, m));
	ALBEDO = c * 0.92;
	ROUGHNESS = 0.92;
	NORMAL_MAP = texture(tn, p * 0.31).rgb;
	NORMAL_MAP_DEPTH = 0.8;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ta", Forme.tex("erba_a.jpg"))
	m.set_shader_parameter("tn", Forme.tex("erba_n.png"))
	return m


func _roccia_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back;
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D to : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tg : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sc1 = 0.21;
uniform float sc2 = 0.055;
// "struttura" (come il filtro delle app foto): contrasto locale dei dettagli e rilievo piu' marcato
uniform float struttura = 0.9;
uniform float rilievo = 1.7;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec3 pesi(vec3 n) {
	vec3 w = pow(abs(n), vec3(5.0));
	return w / (w.x + w.y + w.z);
}
vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec3 trin(sampler2D t, vec3 p, vec3 n, vec3 w) {
	vec3 tx = texture(t, p.zy).xyz * 2.0 - 1.0;
	vec3 ty = texture(t, p.xz).xyz * 2.0 - 1.0;
	vec3 tz = texture(t, p.xy).xyz * 2.0 - 1.0;
	tx.xy *= rilievo; ty.xy *= rilievo; tz.xy *= rilievo;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pesi(n);
	vec3 p1 = wp * sc1;
	vec3 p2 = wp * sc2 + vec3(0.37, 0.11, 0.73);
	vec3 a1 = mix(tri(ta, p1, w).rgb, tri(ta, p1 * 1.73 + vec3(0.5, 0.21, 0.9), w).rgb, 0.4);
	// scala grande: solo variazione di colore (sfocata, niente reticolo di crepe enormi)
	vec3 a2 = (textureLod(ta, p2.zy, 6.0) * w.x + textureLod(ta, p2.xz, 6.0) * w.y + textureLod(ta, p2.xy, 6.0) * w.z).rgb;
	// struttura: ogni dettaglio staccato dalla sua media vicina (versione sfocata della stessa texture)
	vec3 sf = (textureLod(ta, p1.zy, 4.0) * w.x + textureLod(ta, p1.xz, 4.0) * w.y + textureLod(ta, p1.xy, 4.0) * w.z).rgb;
	a1 = max(a1 + (a1 - sf) * struttura * 1.6, vec3(0.0));
	vec3 alb = a1 * mix(vec3(1.0), a2 * 1.65, 0.55);
	vec3 n1 = trin(tn, p1, n, w);
	// grana fine sopra: si vede da vicino, la roccia non e' mai liscia
	vec3 n2 = trin(tn, p1 * 3.3 + vec3(0.13, 0.57, 0.29), n, w);
	vec3 nf = normalize(n1 + (n2 - n) * 0.45 * struttura);
	vec4 o = tri(to, p1, w);
	// cavita' della geometria (colore dei vertici): ombra nelle fessure e nei canaloni
	float cav = COLOR.r;
	alb *= mix(mix(0.45, 0.3, struttura), 1.0, cav);
	// sui ripiani naturali (facce rivolte in su) cresce un po' d'erba e si posa la terra
	float su = smoothstep(0.55, 0.85, nf.y) * smoothstep(0.35, 0.6, tri(ta, wp * 0.09, w).r);
	vec3 erba = tri(tg, wp * 0.35, w).rgb * 0.8;
	alb = mix(alb, erba, su * 0.85);
	ALBEDO = alb;
	ROUGHNESS = mix(o.g, 0.95, su);
	AO = o.r * mix(0.55, 1.0, cav);
	AO_LIGHT_AFFECT = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(nf, 0.0)).xyz);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ta", Forme.tex("rupe_a.jpg"))
	m.set_shader_parameter("tn", Forme.tex("rupe_n.png"))
	m.set_shader_parameter("to", Forme.tex("rupe_o.png"))
	m.set_shader_parameter("tg", Forme.tex("erba_a.jpg"))
	return m


func _build_level() -> void:
	var c := Commedia.carica()
	lumini = int(c.get("lumini", 2))
	_mats()
	# nebbia grigia fitta: oltre qualche decina di metri non si vede niente (solo la montagna che sale nel grigio)
	env = make_env({"ambient_light_energy": 0.75, "tonemap_exposure": 1.0, "adjustment_contrast": 1.12, "glow_intensity": 0.4, "glow_bloom": 0.02,
		"fog_enabled": true, "fog_mode": Environment.FOG_MODE_DEPTH, "fog_depth_begin": 18.0, "fog_depth_end": 85.0, "fog_depth_curve": 1.4,
		"fog_light_color": NEBBIA, "fog_density": 1.0, "fog_sky_affect": 1.0, "fog_sun_scatter": 0.05}, {
		"sky_top_color": NEBBIA * 0.92, "sky_horizon_color": NEBBIA,
		"ground_bottom_color": NEBBIA * 0.8, "ground_horizon_color": NEBBIA, "sun_angle_max": 30.0, "sun_curve": 0.1})
	if QUALITY >= 2:
		Forme.put(env, {"volumetric_fog_enabled": true, "volumetric_fog_density": 0.004, "volumetric_fog_albedo": Color(0.85, 0.86, 0.88),
			"volumetric_fog_anisotropy": 0.4, "volumetric_fog_length": 40.0, "volumetric_fog_sky_affect": 0.0})
	sky_mat = env.sky.sky_material
	sun = DirectionalLight3D.new()
	Forme.put(sun, {"light_color": Color(1.0, 0.94, 0.84), "light_energy": 1.7, "shadow_enabled": true, "light_angular_distance": 0.5, "shadow_blur": 1.0,
		"directional_shadow_max_distance": 60.0, "directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "shadow_normal_bias": 1.2,
		"light_volumetric_fog_energy": 0.6})
	add_child(sun)
	# riempimento dal lato opposto: le pareti in ombra restano leggibili (niente muri neri)
	var fill := DirectionalLight3D.new()
	Forme.put(fill, {"light_color": Color(0.8, 0.84, 0.92), "light_energy": 0.35, "shadow_enabled": false})
	fill.rotation_degrees = Vector3(-30, 20, 0)
	add_child(fill)
	_build_path()
	_punto_meta(c)
	_build_mountain()
	_build_shore()
	_build_top()
	# il giocatore (un corpo fisico: si cade davvero)
	pl = CharacterBody3D.new()
	pl_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	pl_shape.shape = cap
	pl_shape.position = Vector3(0, 0.875, 0)
	pl.add_child(pl_shape)
	pl.floor_max_angle = deg_to_rad(46.0)
	pl.floor_snap_length = 0.35
	pl.safe_margin = 0.02
	add_child(pl)
	pl.global_position = start_pos
	last_free = start_pos
	yaw = start_yaw
	cam = make_camera(74.0, 600.0)
	cam.near = 0.04
	add_child(cam)
	_build_hands()
	angelo = Angelo.new()
	add_child(angelo)
	_place_angel()
	_update_cam(0.0)


func _build_path() -> void:
	var th := 0.25
	var y := 0.05
	_nuovo_pool()
	for k in CORNICI:
		for piece in PERCORSO[k]:
			var res: Array = _piece(piece, k, th, y)
			th = res[0]
			y = res[1]
	# ultima rampa fino alla vetta
	var r2: Array = _piece(["ripiano", 4.0], CORNICI - 1, th, y)
	th = r2[0]
	y = r2[1]
	top_y = y
	# partenza: sulla spiaggia, davanti al primo ripiano
	var t0 := 0.25
	var rr := _rc(0.0) + 1.0
	start_pos = _pt(t0 - 3.0 / rr, rr + 2.0, 0.05)
	var look := _pt(t0 + 0.12, _rc(0.0), 0.0) - start_pos
	start_yaw = atan2(-look.x, -look.z)


# Finiti i 3 tentativi contro l'Archivista non si rifà tutta la salita: si riparte dal primo ripiano
# oltre meta' altezza (anche le cadute nel mare riportano li').
func _punto_meta(c: Dictionary) -> void:
	if int(c.get("meta", 0)) != 1:
		return
	for tp in tappe:
		if str(tp[0]) == "ripiano" and float(tp[2]) >= top_y * 0.45:
			var th0: float = tp[1]
			var y0: float = tp[2]
			var rr := _rc(y0)
			start_pos = _pt(th0 + 1.2 / rr, rr, y0 + 0.1)
			var look := _pt(th0 + 4.0 / rr, rr, y0) - start_pos
			start_yaw = atan2(-look.x, -look.z)
			da_meta = true
			intro_text = "Si riparte da META' SALITA.\nL'Archivista ti aspetta ancora in cima. Con il registro aperto.\n\nW A S D  cammini      SHIFT  corri      SPAZIO  salti\nE  ti aggrappi   poi SPAZIO  sali\nI / O / P (1 / 2 / 3)  rispondi alla mamma"
			return


func _advance(th: float, y: float, L: float) -> float:
	return th + L / _rc(y)


func _piece(p: Array, k: int, th: float, y: float) -> Array:
	var kind: String = p[0]
	tappe.append([kind, th, y, k])
	match kind:
		"ripiano":
			var L: float = p[1]
			_slab_giro(th, _advance(th, y, L), y, 1.4, mats["lastra"])
			# ogni tanto un'anima penitente appoggiata alla parete
			if L >= 5.0 and randf() < 0.7:
				_anima(_advance(th, y, L * 0.6), y, k)
			return [_advance(th, y, L), y]
		"gradini", "crollo":
			var n: int = p[1]
			var gap: float = p[2]
			var up: float = p[3]
			var t2 := th
			var y2 := y
			for i in n:
				t2 = _advance(t2, y2, gap)
				y2 += up
				var L2 := 2.0 if kind == "gradini" else 2.2
				var wi := 2.6 if kind == "gradini" else 3.0
				var t3 := _advance(t2, y2, L2)
				var b := _slab(t2, t3, y2, 1.0 if kind == "gradini" else 0.6, wi, mats["lastra"] if kind == "gradini" else mats["crollo"], kind == "crollo")
				if kind == "crollo":
					crolli.append({"body": b, "t": -1.0, "home": b.global_transform, "down": 0.0})
				t2 = t3
			t2 = _advance(t2, y2, gap)
			return [t2, y2]
		"muro":
			var h: float = p[1]
			# il prossimo ripiano e' piu' alto: la sua faccia e' un muro di roccia da scalare
			var t2 := _advance(th, y + h, 4.5)
			_slab_giro(th, t2, y + h, h + 1.2, mats["roccia"])
			return [t2, y + h]
		"frana":
			var L: float = p[1]
			var rise: float = p[2]
			var every: float = p[3]
			var segs := 3
			var t2 := th
			for i in segs:
				var ya := y + rise * float(i) / float(segs)
				t2 = _advance(t2, ya, L / float(segs))
			_ramp_liscia(th, t2, y, y + rise)
			frane.append({"th0": th, "th1": t2, "y0": y, "y1": y + rise, "every": every, "t": 1.5 + randf() * 1.5, "warn": false})
			# in cima alla rampa, APPESO ALLA PARETE sopra la testa: il cumulo di sassi da cui partono
			# (non sta piu' sul sentiero: non si inciampa in un mucchio senza collisione)
			var yc := y + rise + FRANA_H
			var tc := t2 - 0.6 / _rc(y + rise)
			var men := Forme.mi(self, Forme.box(1.7, 0.5, 2.4), mats["roccia_viva"], Vector3.ZERO)
			men.transform = Transform3D(_basis(tc), _pt(tc, _rm(yc) + 0.3, yc - 0.55))
			for j in 4:
				var rr := _rm(yc) + 0.15 + float(j % 2) * 0.45
				var s := Forme.mi(self, _rock_mesh(j), mats["masso_frana"], _pt(tc + (float(j) - 1.5) * 0.35 / _rc(yc), rr, yc + float(j / 2) * 0.45), Vector3(j * 40, j * 70, 0), Vector3.ONE * (0.62 - float(j) * 0.05))
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			return [t2, y + rise]
		"pugni":
			var L: float = p[1]
			var n: int = p[2]
			var per: float = p[3]
			var t2 := _advance(th, y, L)
			_slab_giro(th, t2, y, 1.4, mats["lastra"])
			for i in n:
				var tt: float = lerpf(th, t2, (float(i) + 0.5) / float(n))
				_pugno(tt, y, per, float(i) / float(n) * 0.85 + (0.12 if i % 2 == 1 else 0.0))
			return [t2, y]
		"bivio":
			return _bivio(k, th, y)
	return [th, y]


func _slab(t0: float, t1: float, ytop: float, thick: float, wid: float, mat: Material, crumble: bool = false) -> StaticBody3D:
	# sporgenza di roccia che esce dal fianco della montagna (entra nella roccia per un metro: non galleggia).
	# Sopra: lastricato di pietra con il bordo nero (si vede dove mettere i piedi). Sotto: roccia viva che si
	# stringe verso la parete, come un vero sperone.
	var tm := (t0 + t1) * 0.5
	var L := (t1 - t0) * _rc(ytop) + 0.05
	var r_in := _rm(ytop) - INCASSO
	var r_out := _rm(ytop) + wid
	var D := r_out - r_in
	var b := StaticBody3D.new()
	add_child(b)
	b.global_transform = Transform3D(_basis(tm), _pt(tm, (r_in + r_out) * 0.5, ytop - thick * 0.5))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(D, thick, L)
	cs.shape = bs
	b.add_child(cs)
	var pave := 0.16
	# corpo di roccia (sotto il lastricato)
	var body := MeshInstance3D.new()
	body.mesh = Forme.rbox(D - 0.04, thick - pave + 0.02, L - 0.04, minf(0.1, thick * 0.2), 3)
	body.material_override = mats["roccia_viva"] if not crumble else mats["crollo_corpo"]
	body.position = Vector3(-0.02, -pave * 0.5, 0)
	b.add_child(body)
	# lastricato
	var top := MeshInstance3D.new()
	top.mesh = Forme.rbox(D, pave, L, 0.05, 2)
	top.material_override = mat
	top.position = Vector3(0, thick * 0.5 - pave * 0.5, 0)
	b.add_child(top)
	# mensola di roccia sotto: esce dalla parete e regge la lastra (stessa roccia della montagna)
	if not crumble:
		_mensola(b, D, thick, L)
	if crumble:
		b.set_meta("crollo", true)
		# crepe scure sul lastricato (si capisce che e' fragile)
		var cr := Forme.mat("crepe_lastra", "", {"albedo_color": Color(0.12, 0.08, 0.06), "roughness": 1.0})
		for j in 4:
			Forme.mi(b, Forme.box(0.035, 0.02, L * (0.45 + 0.1 * float(j % 2))), cr, Vector3(-D * 0.35 + float(j) * D * 0.23, thick * 0.5 + 0.004, 0.12 * float(j - 1)), Vector3(0, 18.0 * float(j - 1), 0), Vector3.ONE, false)
	return b


func _mensola(b: Node3D, D: float, thick: float, L: float) -> void:
	# cuneo di roccia: un blocco inclinato che parte dalla parete e finisce sotto la lastra
	var h := 1.6 + thick * 0.3
	var m := MeshInstance3D.new()
	m.mesh = Forme.rbox(D * 0.62, h, L * 0.92, 0.12, 2)
	m.material_override = mats["monte"]
	m.position = Vector3(-D * 0.15, -thick * 0.5 - h * 0.6, 0)
	m.rotation = Vector3(0, 0, deg_to_rad(38.0))
	b.add_child(m)


# rampa delle frane: una sola superficie liscia a spirale (prima erano tre lastre dritte e ai giunti ci si
# piantava). Collisione = la stessa superficie, niente spigoli.
func _ramp_liscia(t0: float, t1: float, ya: float, yb: float) -> void:
	var thick := 1.4
	var L := (t1 - t0) * _rc((ya + yb) * 0.5)
	var n := maxi(8, int(ceil(L / 0.4)))
	var top_v := PackedVector3Array()
	var top_n := PackedVector3Array()
	var top_uv := PackedVector2Array()
	var top_i := PackedInt32Array()
	var side_v := PackedVector3Array()
	var side_n := PackedVector3Array()
	var side_uv := PackedVector2Array()
	var side_i := PackedInt32Array()
	var faces := PackedVector3Array()
	var dist := 0.0
	# punti: un pezzetto dentro la lastra di prima, la rampa vera da t0 a t1, un pezzetto dentro quella dopo.
	# Agli estremi t0 / t1 la rampa e' ESATTAMENTE all'altezza delle lastre (prima a t1 restava 10 cm sotto:
	# lo spigolo della lastra dopo bloccava chi camminava); i pezzetti di raccordo scendono di 4 mm, nascosti.
	var ths: Array = [t0 - 0.02]
	var ys: Array = [ya - 0.004]
	for i in n + 1:
		var u := float(i) / float(n)
		ths.append(lerpf(t0, t1, u))
		ys.append(lerpf(ya, yb, u))
	ths.append(t1 + 0.02)
	ys.append(yb - 0.004)
	for i in ths.size():
		var th: float = ths[i]
		var y: float = ys[i]
		var ri := _rm(y) - INCASSO
		var ro := _rm(y) + W
		var a := _pt(th, ri, y)
		var b := _pt(th, ro, y)
		if i > 0:
			dist += absf(th - float(ths[i - 1])) * _rc(y)
		top_v.append_array([a, b])
		top_n.append_array([Vector3.UP, Vector3.UP])
		top_uv.append_array([Vector2(0, dist * 0.5), Vector2(ro - ri, dist * 0.5) * Vector2(0.5, 1)])
		var bd := b - Vector3(0, thick, 0)
		var out := Vector3(cos(th), 0, sin(th))
		side_v.append_array([b, bd])
		side_n.append_array([out, out])
		side_uv.append_array([Vector2(dist * 0.5, 0), Vector2(dist * 0.5, thick * 0.5)])
		if i > 0:
			var k := (i - 1) * 2
			var tri := [k, k + 1, k + 2, k + 1, k + 3, k + 2]
			top_i.append_array(tri)
			side_i.append_array(tri)
			for q in tri:
				faces.append(top_v[q])
			for q in tri:
				faces.append(side_v[q])
	var b2 := StaticBody3D.new()
	add_child(b2)
	var cs := CollisionShape3D.new()
	var cp := ConcavePolygonShape3D.new()
	cp.backface_collision = true
	cp.set_faces(faces)
	cs.shape = cp
	b2.add_child(cs)
	for part in [[top_v, top_n, top_uv, top_i, mats["ghiaia"]], [side_v, side_n, side_uv, side_i, mats["roccia_viva"]]]:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = part[0]
		arr[Mesh.ARRAY_NORMAL] = part[1]
		arr[Mesh.ARRAY_TEX_UV] = part[2]
		arr[Mesh.ARRAY_INDEX] = part[3]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = part[4]
		b2.add_child(mi)
	# speroni di roccia sotto (reggono la rampa)
	for j in 3:
		var u := (float(j) + 0.5) / 3.0
		var th := lerpf(t0, t1, u)
		var y := lerpf(ya, yb, u)
		var m := MeshInstance3D.new()
		var D := INCASSO + W
		m.mesh = Forme.rbox(D * 0.62, 1.6 + thick * 0.3, L / 3.0 * 0.9, 0.12, 2)
		m.material_override = mats["monte"]
		b2.add_child(m)
		m.global_transform = Transform3D(_basis(th, atan2(yb - ya, L)), _pt(th, _rm(y) - INCASSO + D * 0.35, y - thick - 0.9))
		m.rotate_object_local(Vector3.FORWARD, deg_to_rad(-38.0))


func _pugno(th: float, y: float, per: float, ph: float) -> void:
	# pugno a molla INCASSATO nella parete: un blocco di roccia murato nel monte con una nicchia buia;
	# il guantone rosso sta dentro la nicchia (si vede appena) e scatta fuori sulla molla
	var root := Node3D.new()
	add_child(root)
	var yy := y + 1.15
	var r0 := _rm(yy) + 0.05
	root.global_transform = Transform3D(_basis(th), _pt(th, r0, yy))
	# blocco di roccia (entra 2.6 m nella montagna: copre le conche della parete)
	Forme.mi(root, Forme.rbox(2.3, 1.5, 1.5, 0.12, 2), mats["monte"], Vector3(-1.47, 0, 0))
	# la bocca: quattro pezzi di roccia attorno al buco (la nicchia e' vuota davvero)
	for sd in [-1.0, 1.0]:
		Forme.mi(root, Forme.rbox(0.4, 0.37, 1.5, 0.06, 2), mats["monte"], Vector3(-0.2, sd * 0.565, 0))
		Forme.mi(root, Forme.rbox(0.4, 0.78, 0.37, 0.06, 2), mats["monte"], Vector3(-0.2, 0, sd * 0.565))
	# nicchia: fondo nero e pareti scure appena dentro la faccia del blocco
	var buio := Forme.mat("nicchia_pugno", "", {"albedo_color": Color(0.03, 0.025, 0.02), "roughness": 1.0})
	Forme.mi(root, Forme.box(0.02, 0.72, 0.72), buio, Vector3(-0.32, 0, 0))
	for sd in [-1.0, 1.0]:
		Forme.mi(root, Forme.box(0.36, 0.04, 0.76), buio, Vector3(-0.14, sd * 0.38, 0))
		Forme.mi(root, Forme.box(0.36, 0.76, 0.04), buio, Vector3(-0.14, 0, sd * 0.38))
	# cornice di ferro sulla bocca della nicchia
	for sd in [-1.0, 1.0]:
		Forme.mi(root, Forme.box(0.06, 0.86, 0.07), mats["ferro"], Vector3(0.03, 0, sd * 0.4))
		Forme.mi(root, Forme.box(0.06, 0.07, 0.86), mats["ferro"], Vector3(0.03, sd * 0.4, 0))
	var arm := Node3D.new()
	arm.position = Vector3(-0.32, 0, 0)
	root.add_child(arm)
	var path := []
	for i in 61:
		var a := float(i) / 60.0 * TAU * 8.0
		path.append(Vector3(float(i) / 60.0, cos(a) * 0.11, sin(a) * 0.11))
	var spring := Forme.mi(arm, Forme.tube("molla_pugno", path, 0.018, 6), mats["ferro"])
	var glove := Node3D.new()
	arm.add_child(glove)
	Forme.mi(glove, Forme.sphere(1.0, 20), mats["guantone"], Vector3(0.2, 0, 0), Vector3.ZERO, Vector3(0.22, 0.2, 0.2))
	Forme.mi(glove, Forme.sphere(1.0, 14), mats["guantone"], Vector3(0.17, -0.05, 0.16), Vector3(0, 0, 0), Vector3(0.11, 0.08, 0.08))
	Forme.mi(glove, Forme.cyl(0.13, 0.15, 0.14, 18), mats["bianco"], Vector3(0.02, 0, 0), Vector3(0, 0, 90))
	Forme.mi(glove, Forme.box(0.01, 0.16, 0.02), mats["bianco"], Vector3(0.38, 0.02, 0.0))
	pugni.append({"node": root, "arm": arm, "spring": spring, "glove": glove, "per": per, "ph": ph, "th": th, "y": y, "snd": false, "ext": 0.0})


func _bivio(k: int, th: float, y: float) -> Array:
	# pavimento del bivio, poi il muro con tre sporgenze, una per risposta.
	# Tutti e due CURVI come la montagna (settori di anello): il pavimento finisce esattamente dove
	# comincia la parete, senza spigoli dritti ne' buchi sul lato verso il vuoto.
	var wid := 6.0
	var t1 := _advance(th, y, 7.0)
	var h := 3.0
	var t2 := _advance(t1, y + h, 5.5)
	var ri_fl := _rm(y) - INCASSO
	var ro_fl := _rm(y + h) + wid      # bordo esterno allineato a quello del muro (righe dritte da terra al muro)
	# il pavimento parte largo come la cornice (W) e si allarga dolcemente fino a wid
	var fl := _slab_curva(th - 0.35 / _rc(y), t1, y - 0.004, 0.8, ri_fl, ro_fl, mats["lastra"], mats["corpo"], _rm(y) + W, 3.0 / _rc(y))
	fl.set_meta("bivio_floor", k)
	var r_in := _rm(y + h)
	# in cima al muro si torna stretti come la cornice dopo (niente spigolo che sporge)
	var up := _slab_curva(t1, t2 + 0.35 / _rc(y + h), y + h - 0.004, h + 1.0, r_in - INCASSO, r_in + wid, mats["roccia"], mats["corpo"], -1.0, 0.0, _rm(y + h) + W, 3.0 / _rc(y + h))
	up.set_meta("bivio", k)
	var lane_w := wid / 3.0
	var labels := []
	var font := load("res://assets/font/Poppins-Bold.ttf")
	# la parete del bivio e' divisa in tre corsie da righe dipinte (sinistra, centro, destra): le righe
	# scendono lungo la parete, continuano sul bordo dove ti aggrappi e sul pavimento dove prendi la rincorsa.
	# Le risposte sono scritte direttamente sulla parete, una per corsia (niente cartelli).
	var tg1 := Vector3(-sin(t1), 0, cos(t1))
	for e in 4:
		var rx := r_in + lane_w * float(e)
		var wl := 0.1 if e in [1, 2] else 0.05
		# sulla faccia della parete (alta h) ...
		var rw := Forme.mi(up, Forme.box(wl, h + 0.02, 0.025), mats["riga"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		rw.transform = Transform3D(_basis(t1), _pt(t1, rx, y + h * 0.5) - tg1 * 0.004)
		# ... sul bordo in cima (dove si aggrappano le mani) ...
		_riga_arco(up, t1 + 0.02 / rx, t1 + 1.4 / rx, rx, y + h + 0.003, wl)
		# ... e sul pavimento davanti (si capisce da che corsia saltare)
		# stesso raggio delle righe sul muro (la montagna sotto e' un po' piu' larga: la riga deve continuare dritta)
		_riga_arco(fl, th + 3.0 / _rc(y), t1 - 0.02 / _rc(y), rx, y + 0.003, wl)
	var face_bas := _basis(t1) * Basis(Vector3.UP, PI)
	for j in 3:
		var l := Label3D.new()
		Forme.put(l, {"text": "", "font_size": 92, "pixel_size": 0.0034, "modulate": Color(1, 0.97, 0.88), "outline_size": 18, "outline_modulate": Color(0.08, 0.05, 0.03),
			"width": (lane_w - 0.3) / 0.0034, "autowrap_mode": TextServer.AUTOWRAP_WORD_SMART, "double_sided": false, "shaded": false})
		l.font = font
		up.add_child(l)
		var rx := r_in + lane_w * (float(j) + 0.5)
		l.transform = Transform3D(face_bas, _pt(t1, rx, y + h * 0.58) - tg1 * 0.03)
		labels.append(l)
	var bv := {"k": k, "floor": fl, "th": th, "t1": t1, "y": y, "h": h, "r_in": r_in, "lane_w": lane_w, "labels": labels, "solved": false, "down_t": -1.0, "lit": false,
		"home": fl.global_transform}
	bivi.append(bv)
	_new_question(bv)
	return [t2, y + h]


# cornice normale curva (segue la montagna, i pezzi si toccano senza spigoli), con la mensola di roccia sotto
func _slab_giro(t0: float, t1: float, ytop: float, thick: float, mat: Material) -> StaticBody3D:
	var ri := _rm(ytop) - INCASSO
	var ro := _rm(ytop) + W
	var b := _slab_curva(t0, t1, ytop, thick, ri, ro, mat, mats["roccia_viva"])
	var tm := (t0 + t1) * 0.5
	var sotto := Node3D.new()
	b.add_child(sotto)
	sotto.transform = Transform3D(_basis(tm), _pt(tm, (ri + ro) * 0.5, ytop - thick * 0.5))
	_mensola(sotto, ro - ri, thick, (t1 - t0) * _rc(ytop) * 0.9)
	return b


# Lastra curva: settore di anello tra gli angoli t0..t1 e i raggi ri..ro, con il lastricato sopra
# (spesso 0.16) e la roccia sotto. Il corpo sta all'origine: le coordinate dei figli sono quelle del mondo.
func _slab_curva(t0: float, t1: float, ytop: float, thick: float, ri: float, ro: float, mat_top: Material, mat_body: Material, ro_a: float = -1.0, fa: float = 0.0, ro_b: float = -1.0, fb: float = 0.0) -> StaticBody3D:
	# ro_a / ro_b: raggio esterno all'inizio / alla fine, raccordato in fa / fb radianti (il bivio si allarga
	# e si restringe dolcemente invece di fare un gradino sul bordo)
	var b := StaticBody3D.new()
	add_child(b)
	var n := maxi(4, int(ceil((t1 - t0) * ro / 0.6)))
	var pave := 0.16
	var corpo := _settore(t0, t1, ri, ro - 0.03, ytop - thick, ytop - pave + 0.01, n, ro_a - 0.03, fa, ro_b - 0.03, fb)
	var lastra := _settore(t0, t1, ri, ro, ytop - pave, ytop, n, ro_a, fa, ro_b, fb)
	Forme.mi(b, corpo, mat_body, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, true)
	Forme.mi(b, lastra, mat_top, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, true)
	var cs := CollisionShape3D.new()
	var tutto := _settore(t0, t1, ri, ro, ytop - thick, ytop, n, ro_a, fa, ro_b, fb)
	cs.shape = tutto.create_trimesh_shape()
	b.add_child(cs)
	return b


func _settore(t0: float, t1: float, ri: float, ro: float, y0: float, y1: float, n: int, ro_a: float = -1.0, fa: float = 0.0, ro_b: float = -1.0, fb: float = 0.0) -> ArrayMesh:
	var raggio := func(t: float) -> float:
		var r := ro
		if ro_a > 0.0 and fa > 0.0 and t < t0 + fa:
			r = lerpf(ro_a, ro, smoothstep(0.0, 1.0, (t - t0) / fa))
		if ro_b > 0.0 and fb > 0.0 and t > t1 - fb:
			r = lerpf(ro, ro_b, smoothstep(0.0, 1.0, (t - (t1 - fb)) / fb))
		return r
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b2: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
		# a-b-c-d in senso antiorario visti da fuori (Godot vuole a-b-c per la faccia davanti)
		for v in [[a, na], [b2, nb], [c, nc], [a, na], [c, nc], [d, nd]]:
			st.set_normal(v[1])
			st.add_vertex(v[0])
	for i in n:
		var ta := lerpf(t0, t1, float(i) / float(n))
		var tb := lerpf(t0, t1, float(i + 1) / float(n))
		var ra := Vector3(cos(ta), 0, sin(ta))
		var rb := Vector3(cos(tb), 0, sin(tb))
		var oa: float = raggio.call(ta)
		var ob: float = raggio.call(tb)
		# sopra
		quad.call(_pt(ta, ri, y1), _pt(ta, oa, y1), _pt(tb, ob, y1), _pt(tb, ri, y1), Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP)
		# sotto
		quad.call(_pt(ta, ri, y0), _pt(tb, ri, y0), _pt(tb, ob, y0), _pt(ta, oa, y0), Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
		# fianco verso il vuoto (normali lisce: si vede curvo)
		quad.call(_pt(ta, oa, y1), _pt(ta, oa, y0), _pt(tb, ob, y0), _pt(tb, ob, y1), ra, ra, rb, rb)
		# fianco dentro la montagna
		quad.call(_pt(ta, ri, y1), _pt(tb, ri, y1), _pt(tb, ri, y0), _pt(ta, ri, y0), -ra, -rb, -rb, -ra)
	# le due teste (piani radiali)
	var n0 := -Vector3(-sin(t0), 0, cos(t0))
	var n1 := Vector3(-sin(t1), 0, cos(t1))
	var r0: float = raggio.call(t0)
	var r1: float = raggio.call(t1)
	quad.call(_pt(t0, ri, y1), _pt(t0, ri, y0), _pt(t0, r0, y0), _pt(t0, r0, y1), n0, n0, n0, n0)
	quad.call(_pt(t1, ri, y1), _pt(t1, r1, y1), _pt(t1, r1, y0), _pt(t1, ri, y0), n1, n1, n1, n1)
	return st.commit()


func _riga_arco(parent: Node3D, ta: float, tb: float, r: float, y: float, wl: float) -> void:
	# riga dipinta che segue la curva (pezzi corti)
	var n := maxi(1, int(ceil((tb - ta) * r / 1.2)))
	for i in n:
		var a := lerpf(ta, tb, float(i) / float(n))
		var c := lerpf(ta, tb, float(i + 1) / float(n))
		var L := (c - a) * r + 0.02
		var m := Forme.mi(parent, Forme.box(wl, 0.02, L), mats["riga"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		m.transform = Transform3D(_basis((a + c) * 0.5), _pt((a + c) * 0.5, r, y))


# le domande gia' viste nelle partite prima non tornano finche' non sono uscite tutte (salvate su disco)
func _viste() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(Commedia.SAVE_PATH)
	return Array(cfg.get_value("purgatorio", "domande_viste", []))


func _segna_vista(qi: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(Commedia.SAVE_PATH)
	var v := Array(cfg.get_value("purgatorio", "domande_viste", []))
	if not v.has(qi):
		v.append(qi)
	if v.size() >= DOMANDE.size():
		v = [qi]
	cfg.set_value("purgatorio", "domande_viste", v)
	cfg.save(Commedia.SAVE_PATH)


func _nuovo_pool(azzera: bool = false) -> void:
	# in fondo (escono per prime) quelle mai viste, poi le altre
	var viste := [] if azzera else _viste()
	var nuove := []
	var vecchie := []
	for i in DOMANDE.size():
		if viste.has(i):
			vecchie.append(i)
		else:
			nuove.append(i)
	nuove.shuffle()
	vecchie.shuffle()
	pool = vecchie + nuove


func _new_question(bv: Dictionary) -> void:
	if pool.is_empty():
		_nuovo_pool(true)
	var qi: int = pool.pop_back()
	_segna_vista(qi)
	var order := [0, 1, 2]
	order.shuffle()
	bv["q"] = DOMANDE[qi]["q"]
	bv["order"] = order
	bv["good"] = order.find(0)
	bv["lit"] = false
	for j in 3:
		var l: Label3D = bv["labels"][j]
		l.text = tr(str(DOMANDE[qi]["a"][order[j]]))
		l.modulate = Color(1, 0.97, 0.88)


func _anima(th: float, y: float, k: int) -> void:
	# anima penitente in piedi contro la roccia, guarda il mare e prega (non intralcia: sta nel metro vicino alla parete).
	# Prima cornice (superbi): curva sotto un masso portato sulle spalle, come in Dante
	var tunica := Forme.mat("tunica_anima_purg", "lino", {"albedo_color": Color(0.86, 0.83, 0.76), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "roughness": 0.95})
	var skin := Forme.mat("pelle_anima_purg", "pelle_umana", {"albedo_color": Color(0.95, 0.88, 0.82), "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "rim_enabled": true, "rim": 0.3, "rim_tint": 0.5})
	var hair := Forme.mat("capelli_anima_purg", "", {"albedo_color": Color(0.55, 0.52, 0.5), "roughness": 0.85})
	var feet := Forme.mat("piedi_anima_purg", "lino", {"albedo_color": Color(0.6, 0.55, 0.48)})
	var s := Node3D.new()
	add_child(s)
	s.global_transform = Transform3D(_basis(th), _pt(th, _rm(y) + 0.45, y))
	s.rotate_object_local(Vector3.UP, -PI * 0.5)
	var mani := [Vector3(0.035, 1.22, 0.24), Vector3(-0.035, 1.22, 0.24)]
	if k == 0:
		mani = [Vector3(0.22, 1.5, -0.05), Vector3(-0.22, 1.5, -0.05)]
	var body := A.passante(s, {"felpa": tunica, "pelle": skin, "pantaloni": tunica, "capelli": hair, "scarpe": feet}, 0.0, mani)
	body.rotation.y = randf_range(-0.25, 0.25)
	if k == 0:
		body.rotation.x = 0.18
		Forme.mi(body, _rock_mesh(2), mats["masso"], Vector3(0, 1.72, -0.12), Vector3.ZERO, Vector3(0.55, 0.42, 0.45))
	_far(s, 26.0, true)


func _build_mountain() -> void:
	# la montagna: parete di roccia VERA in 3D. Contrafforti e canaloni, strati che sporgono a gradoni,
	# blocchi spaccati con fratture, grana fine. La roccia rientra fino a 2.4 m (profondita', ombre vere) ma non
	# sporge mai oltre il cilindro di collisione: niente telecamera dentro la montagna.
	var nz := FastNoiseLite.new()        # contrafforti e canaloni (grandi)
	nz.seed = 77
	nz.frequency = 0.045
	nz.fractal_octaves = 3
	var nb := FastNoiseLite.new()        # blocchi spaccati (cellulare: facce piane e spigoli)
	nb.seed = 21
	nb.noise_type = FastNoiseLite.TYPE_CELLULAR
	nb.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	nb.frequency = 0.32
	nb.fractal_type = FastNoiseLite.FRACTAL_NONE
	var nr := FastNoiseLite.new()        # fratture (ridged)
	nr.seed = 5
	nr.frequency = 0.12
	nr.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	nr.fractal_octaves = 3
	var nf := FastNoiseLite.new()        # grana
	nf.seed = 9
	nf.frequency = 1.1
	nf.fractal_octaves = 2
	var NA := 340
	var ys := []
	var yy := -2.0
	while yy < top_y - 0.2:
		ys.append(yy)
		yy += 0.34
	ys.append(top_y - 0.15)
	var NR := ys.size()
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(NR * NA)
	cols.resize(NR * NA)
	var deps := PackedFloat32Array()
	deps.resize(NR * NA)
	for i in NR:
		var y: float = ys[i]
		var rm := _rm(y)
		for j in NA:
			var a := TAU * float(j) / float(NA)
			var d := Vector3(cos(a), 0, sin(a))
			var q := d * rm
			var big := 0.5 + 0.5 * nz.get_noise_3d(q.x, y * 0.6, q.z)
			# strati: gradoni orizzontali che sporgono (spigolo netto sopra, rientro sotto)
			var sw: float = y / 1.9 + nz.get_noise_2d(a * 40.0, 3.0) * 0.6
			var fr: float = sw - floorf(sw)
			var strato: float = smoothstep(0.0, 0.18, fr) * 0.45 + fr * 0.25
			var blk := clampf(nb.get_noise_3d(q.x, y * 1.3, q.z) + 0.5, 0.0, 1.0)
			var frat := pow(clampf(nr.get_noise_3d(q.x, y, q.z) * 0.5 + 0.5, 0.0, 1.0), 6.0)
			var gr := nf.get_noise_3d(q.x, y, q.z)
			var dep: float = 0.1 + big * 1.15 + strato * 0.55 + (1.0 - blk) * 0.35 + frat * 0.45 + gr * 0.06
			dep = maxf(dep, 0.09)
			deps[i * NA + j] = dep
			verts[i * NA + j] = d * (rm - dep) + Vector3(0, y, 0)
	# cavita' (ombra nelle conche): quanto il punto e' piu' dentro dei vicini
	for i in NR:
		for j in NA:
			var c := deps[i * NA + j]
			var s0 := 0.0
			for o in [[-2, 0], [2, 0], [0, -3], [0, 3], [-1, -1], [1, 1]]:
				var ii := clampi(i + int(o[0]), 0, NR - 1)
				var jj := (j + int(o[1]) + NA) % NA
				s0 += deps[ii * NA + jj]
			var cav := clampf(1.0 - (c - s0 / 6.0) * 2.2, 0.0, 1.0)
			cav *= clampf(1.25 - c * 0.22, 0.55, 1.0)
			cols[i * NA + j] = Color(cav, cav, cav)
	var norms := PackedVector3Array()
	norms.resize(NR * NA)
	for i in NR:
		for j in NA:
			var up := verts[mini(i + 1, NR - 1) * NA + j] - verts[maxi(i - 1, 0) * NA + j]
			var side := verts[i * NA + (j + 1) % NA] - verts[i * NA + (j - 1 + NA) % NA]
			norms[i * NA + j] = up.cross(side).normalized()
	var idx := PackedInt32Array()
	for i in NR - 1:
		for j in NA:
			var j2 := (j + 1) % NA
			idx.append_array([i * NA + j, i * NA + j2, (i + 1) * NA + j, i * NA + j2, (i + 1) * NA + j2, (i + 1) * NA + j])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var body := StaticBody3D.new()
	add_child(body)
	# collisione: un cono LISCIO (prima erano cilindri impilati con un bordino di 10 cm ogni 50 cm:
	# erano gradini e si riusciva a salire un po' sulla parete). La roccia vista non sporge mai oltre.
	var ya := -2.0
	var yb := top_y - 1.4            # sopra c'e' il pianoro della cima (niente gradino che sporge oltre)
	var NS := 160
	var NY := maxi(2, int(ceil((yb - ya) / 4.0)))
	var facce := PackedVector3Array()
	for i in NY:
		var y_lo: float = lerpf(ya, yb, float(i) / float(NY))
		var y_hi: float = lerpf(ya, yb, float(i + 1) / float(NY))
		for j in NS:
			var a0 := TAU * float(j) / float(NS)
			var a1 := TAU * float(j + 1) / float(NS)
			var p00 := _pt(a0, _rm(y_lo) - 0.08, y_lo)
			var p10 := _pt(a1, _rm(y_lo) - 0.08, y_lo)
			var p01 := _pt(a0, _rm(y_hi) - 0.08, y_hi)
			var p11 := _pt(a1, _rm(y_hi) - 0.08, y_hi)
			facce.append_array([p00, p01, p10, p10, p01, p11])
	var cono := ConcavePolygonShape3D.new()
	cono.backface_collision = true
	cono.set_faces(facce)
	var cs := CollisionShape3D.new()
	cs.shape = cono
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats["monte"]
	body.add_child(mi)


func _build_shore() -> void:
	# ai piedi della montagna: un prato che sparisce nella nebbia (niente mare, niente orizzonte)
	var b := StaticBody3D.new()
	add_child(b)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = PRATO_R + 20.0
	cy.height = 2.0
	cs.shape = cy
	cs.position = Vector3(0, -1.0, 0)
	b.add_child(cs)
	var g := MeshInstance3D.new()
	g.mesh = Forme.plane(700, 700)
	g.material_override = mats["prato"]
	b.add_child(g)
	_build_vegetation()


func _build_vegetation() -> void:
	# erba alta: ciuffi veri (fili con trasparenza), fitti vicino alla montagna e lungo il sentiero di partenza
	var rr := RandomNumberGenerator.new()
	rr.seed = 1314
	var gm := StandardMaterial3D.new()
	Forme.put(gm, {"albedo_texture": Forme.tex("ciuffo_erba.png"), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "alpha_scissor_threshold": 0.45,
		"cull_mode": BaseMaterial3D.CULL_DISABLED, "roughness": 0.85, "backlight_enabled": true, "backlight": Color(0.35, 0.45, 0.15),
		"vertex_color_use_as_albedo": true, "texture_filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC})
	# ciuffo = tre quadrati incrociati, con la normale verso l'alto (luce come il prato, niente facce nere)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var ang := float(k) * PI / 3.0
		var dx := Vector3(cos(ang), 0, sin(ang)) * 0.5
		var c := [-dx, dx, dx + Vector3(0, 1, 0), -dx + Vector3(0, 1, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for t in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3(0, 1, 0))
			st.set_uv(uv[t])
			st.add_vertex(c[t])
	var ciuffo := st.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ciuffo
	var n := 9000
	mm.instance_count = n
	var r0m := _rm(0.0)
	for i in n:
		var a0 := rr.randf() * TAU
		# piu' fitti vicino alla parete, poi si diradano
		var r0 := r0m + 0.2 + pow(rr.randf(), 1.6) * (PRATO_R - r0m)
		var p := Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var h := rr.randf_range(0.35, 0.85) * (1.2 if r0 < r0m + 2.0 else 1.0)
		var w := rr.randf_range(0.6, 1.1)
		var bs := Basis(Vector3.UP, rr.randf() * TAU) * Basis().scaled(Vector3(w, h, w))
		mm.set_instance_transform(i, Transform3D(bs, p))
		var tcol := rr.randf_range(0.75, 1.1)
		mm.set_instance_color(i, Color(tcol, tcol * rr.randf_range(0.95, 1.05), tcol * 0.9))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = gm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# cipressi
	var leaf := Forme.mat("cipresso_purg", "", {"albedo_color": Color(0.12, 0.26, 0.14), "roughness": 0.9})
	var bark := Forme.mat("corteccia_cipresso_purg", "", {"albedo_color": Color(0.3, 0.22, 0.16)})
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 400:
		tries += 1
		var a1 := rr.randf() * TAU
		var r1 := rr.randf_range(31.0, 42.0)
		var p := Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
		if p.distance_to(Vector3(start_pos.x, 0, start_pos.z)) < 9.0:
			continue
		var h := rr.randf_range(5.0, 8.5)
		var t := Node3D.new()
		add_child(t)
		t.position = p
		Forme.mi(t, Forme.cyl(0.12, 0.18, 1.2, 8), bark, Vector3(0, 0.6, 0))
		# chioma a fuso: tre ellissoidi sovrapposti, un filo storti
		for j in 3:
			var f := float(j) / 2.0
			var w := lerpf(0.95, 0.45, f) * h / 7.0
			Forme.mi(t, Forme.sphere(1.0, 14), leaf, Vector3(rr.randf_range(-0.08, 0.08), 0.9 + h * (0.28 + 0.25 * f), rr.randf_range(-0.08, 0.08)), Vector3.ZERO, Vector3(w, h * 0.36, w))
		_far(t, 110.0, true)
		placed += 1


func _build_top() -> void:
	# la vetta: il prato dell'Eden con un albero, fiori, un cancelletto d'oro
	# il pianoro copre solo la cima della montagna (non sporge sopra le cornici di sotto: ci si sbatteva la testa)
	var r := _rm(top_y) + 0.2
	var b := StaticBody3D.new()
	add_child(b)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = 1.4
	cs.shape = cy
	cs.position = Vector3(0, top_y - 0.7, 0)
	b.add_child(cs)
	Forme.mi(b, Forme.cyl(r, r + 0.3, 1.4, 64), mats["prato"], Vector3(0, top_y - 0.7, 0))
	var bark := Forme.mat("corteccia_eden", "corteccia", {"uv1_triplanar": true})
	var leaves := Forme.mat("chioma_eden", "fogliame", {"albedo_color": Color(0.5, 0.85, 0.4), "uv1_triplanar": true})
	Forme.mi(self, Forme.cyl(0.4, 0.6, 5.0, 14), bark, Vector3(0, top_y + 2.5, 0))
	for k in 7:
		Forme.mi(self, Forme.sphere(2.0, 16), leaves, Vector3(cos(k * 0.9) * 1.6, top_y + 5.2 + float(k % 3) * 0.6, sin(k * 0.9) * 1.6))
	var apple := Forme.mat("mela_eden", "", {"albedo_color": Color(0.85, 0.1, 0.08), "roughness": 0.3, "clearcoat_enabled": true})
	# le mele stanno sulla superficie della chioma (non nell'aria)
	for k in 7:
		var c := Vector3(cos(k * 0.9) * 1.6, top_y + 5.2 + float(k % 3) * 0.6, sin(k * 0.9) * 1.6)
		var d := Vector3(cos(k * 0.9 + 0.4), -0.55, sin(k * 0.9 + 0.4)).normalized()
		Forme.mi(self, Forme.sphere(0.13, 10), apple, c + d * 2.02)
	var fl := Forme.mat("fiori_eden", "", {"albedo_color": Color(1.0, 0.9, 0.95), "emission_enabled": true, "emission": Color(1, 0.8, 0.9), "emission_energy_multiplier": 0.3})
	var rg := RandomNumberGenerator.new()
	rg.seed = 9
	for k in 60:
		var a := rg.randf() * TAU
		var d := rg.randf_range(3.0, r - 1.0)
		Forme.mi(self, Forme.sphere(0.07, 6), fl, Vector3(cos(a) * d, top_y + 0.06, sin(a) * d), Vector3.ZERO, Vector3.ONE, false)
	var l := OmniLight3D.new()
	Forme.put(l, {"light_color": Color(1.0, 0.95, 0.8), "light_energy": 1.2, "omni_range": 14.0, "shadow_enabled": false})
	l.position = Vector3(0, top_y + 4.0, 0)
	add_child(l)


func _far(n: Node, dist: float, shadow: bool) -> void:
	# dettagli piccoli: spariscono da lontano (non si notano) e, se serve, senza ombra. Il gioco resta fluido
	var all: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		all.append(n)
	for g in all:
		var gi := g as GeometryInstance3D
		gi.visibility_range_end = dist
		gi.visibility_range_end_margin = 4.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if not shadow:
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _rock_mesh(variant: int) -> ArrayMesh:
	# masso: sfera deformata con facce spaccate e ombra nelle conche (come nel pozzo dell'Inferno)
	if _rock_cache.has(variant):
		return _rock_cache[variant]
	var nz := FastNoiseLite.new()
	nz.seed = 31 + variant * 17
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.9
	nz.fractal_octaves = 4
	var r := RandomNumberGenerator.new()
	r.seed = 500 + variant
	var cuts := []
	for i in 4:
		cuts.append([Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.62, 0.85)])
	var RN := 16
	var SG := 24
	var grid := []
	for i in RN + 1:
		var row := []
		var phi := PI * float(i) / float(RN)
		for j in SG + 1:
			var th := TAU * float(j) / float(SG)
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var h := 0.82 + 0.22 * nz.get_noise_3dv(d * 1.3) + 0.06 * nz.get_noise_3dv(d * 6.0)
			var p := d * h
			for cd in cuts:
				var dd: float = p.dot(cd[0])
				if dd > float(cd[1]):
					p -= (cd[0] as Vector3) * (dd - float(cd[1])) * 0.92
			row.append(p)
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RN:
		for j in SG:
			# ordine dei vertici: facce verso FUORI (prima erano girate e si vedeva l'interno del masso)
			for q in [grid[i][j], grid[i + 1][j], grid[i][j + 1], grid[i][j + 1], grid[i + 1][j], grid[i + 1][j + 1]]:
				var cav := clampf(((q as Vector3).length() - 0.62) / 0.35, 0.0, 1.0)
				var kk := lerpf(0.55, 1.0, cav)
				st.set_color(Color(kk, kk * 0.97, kk * 0.95))
				st.add_vertex(q)
	st.index()
	st.generate_normals()
	var m := st.commit()
	_rock_cache[variant] = m
	return m


func _build_hands() -> void:
	# le tue mani: compaiono quando sei appeso a un bordo (pugni chiusi sulla roccia) e mentre sali.
	# braccio vero: polso e avambraccio di pelle, manica della felpa tirata su con il polsino a coste
	var skin := Forme.mat("pelle_umana", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "rim_enabled": true, "rim": 0.15, "rim_tint": 0.6, "normal_scale": 0.6})
	var hoodie := Forme.mat("felpa", "velluto", {"albedo_color": Color(0.42, 0.43, 0.46), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "normal_scale": 0.5})
	var rib := TorusMesh.new()
	rib.inner_radius = 0.045
	rib.outer_radius = 0.058
	rib.rings = 24
	rib.ring_segments = 10
	for i in 2:
		var h := Node3D.new()
		add_child(h)
		var mi := MeshInstance3D.new()
		# i == 0 e' la mano sinistra (a sinistra dello schermo): mesh specchiata, come in Ragazza
		mi.mesh = Ragazza._mesh(GD.MANO_PIATTA, i == 0)
		mi.material_override = skin
		h.add_child(mi)
		var arm := Forme.mi(self, A.avambraccio(0.3, 0.041, 0.027, 0.76), skin)
		var sleeve := Forme.mi(self, A.avambraccio(0.3, 0.06, 0.05, 0.92, 0.8), hoodie)
		var cuff := Forme.mi(self, A.avambraccio(0.05, 0.063, 0.062, 0.92), hoodie)
		var parts := [h, arm, sleeve, cuff]
		for n in parts:
			(n as Node3D).visible = false
			for g in (n as Node).find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if n is GeometryInstance3D:
				(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hands.append(parts)


func _place_between(n: MeshInstance3D, a: Vector3, b: Vector3, base_len: float) -> void:
	var yv := b - a
	var len := yv.length()
	yv = yv.normalized()
	var ref := Vector3.UP if absf(yv.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv).normalized()
	n.global_transform = Transform3D(Basis(xv, yv * (len / base_len), zv), (a + b) * 0.5)


func _place_angel() -> void:
	# l'angelo aspetta al prossimo bivio, sul ripiano di sopra, vicino alla parete
	var k := clampi(p_tolte, 0, bivi.size() - 1)
	var bv: Dictionary = bivi[k]
	var th: float = float(bv["t1"]) + 2.6 / _rc(float(bv["y"]) + float(bv["h"]))
	var yy: float = float(bv["y"]) + float(bv["h"])
	angelo.global_position = _pt(th, _rm(yy) + 0.9, yy)
	var back := _pt(float(bv["th"]), _rc(float(bv["y"])), float(bv["y"])) - angelo.global_position
	angelo.rotation = Vector3(0, atan2(back.x, back.z), 0)
	angelo.look_target = _pt(float(bv["th"]) + 0.08, _rc(float(bv["y"])), float(bv["y"]) + 1.6)


func _after_hud() -> void:
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = ParkourUI.new()
	ui.level = self
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font_b = load("res://assets/font/Poppins-Bold.ttf")
	ui.font_m = load("res://assets/font/Poppins-Medium.ttf")
	lay.add_child(ui)


func _on_start() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	wind = Forme.player(self, "vento.ogg", -30.0, true)
	wind.play()
	if da_meta:
		hud.say("Nonno Virgilio", "Almeno meta' strada l'hai gia' fatta. Su, che lassu' ti aspetta ancora.", Commedia.VIRGILIO_COL)
	else:
		hud.say("Nonno Virgilio", "7 peccati. Ogni risposta giusta, uno in meno. Arriva a zero.", Commedia.VIRGILIO_COL)


# ------------------------------------------------------------ comandi

func _unhandled_input(event: InputEvent) -> void:
	if state == S.PLAY and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.0026
		pitch = clampf(pitch - mm.relative.y * 0.0026, -1.35, 1.35)
		return
	if state == S.PLAY and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		grab_buf = 0.25
		return
	super._unhandled_input(event)


func _level_key(k: int) -> void:
	match k:
		KEY_SPACE:
			if pstate == "appeso":
				_start_climb()
			else:
				jump_buf = 0.15
		KEY_E, KEY_9:
			if pstate == "appeso":
				_start_climb()
			else:
				grab_buf = 0.3
		KEY_W, KEY_UP:
			if pstate == "appeso":
				_start_climb()
		KEY_S, KEY_DOWN, KEY_C:
			if pstate == "appeso":
				_let_go()


func _move_input() -> Vector2:
	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		inp.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		inp.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		inp.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		inp.y += 1.0
	var st := Pad.stick()
	if st.length() > 0.2:
		inp = st
	return inp.limit_length(1.0)


func _use_lumino() -> void:
	var bv := _near_bivio()
	if bv.is_empty() or bool(bv["solved"]):
		hud.notice(tr("Il lumino serve ai bivi"))
		return
	if bool(bv["lit"]):
		return
	if lumini <= 0:
		hud.notice(tr("Non hai lumini: li raccoglievi all'Inferno"))
		return
	lumini -= 1
	bv["lit"] = true
	var l: Label3D = bv["labels"][int(bv["good"])]
	l.modulate = Color(0.55, 1.0, 0.55)
	Forme.sfx(self, "fiammella.wav", -4.0)
	hud.notice(tr("Il lumino illumina la risposta giusta"))


# ------------------------------------------------------------ movimento (fisica)

func _physics_process(delta: float) -> void:
	if pl == null or state != S.PLAY:
		return
	jump_buf = maxf(0.0, jump_buf - delta)
	grab_buf = maxf(0.0, grab_buf - delta)
	coyote = maxf(0.0, coyote - delta)
	stun = maxf(0.0, stun - delta)
	var st2: Vector2 = Pad.stick_dx() if Pad.has_method("stick_dx") else Vector2.ZERO
	if st2.length() > 0.15:
		yaw -= st2.x * delta * 2.6
		pitch = clampf(pitch - st2.y * delta * 1.9, -1.35, 1.35)
	match pstate:
		"appeso":
			_update_hang(delta)
			return
		"sale":
			_update_climb(delta)
			return
	var inp := _move_input() if stun <= 0.0 else Vector2.ZERO
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var wish := (right * inp.x - fwd * inp.y)
	var run := Input.is_key_pressed(KEY_SHIFT)
	var speed := RUN if run else WALK
	var on_floor := pl.is_on_floor()
	var v := pl.velocity
	var hv := Vector3(v.x, 0, v.z)
	var acc := 18.0 if on_floor else 5.5
	hv = hv.move_toward(wish * speed, acc * delta * speed * (1.0 if on_floor else 0.45))
	if not on_floor:
		v.y -= GRAV * delta
	if on_floor:
		coyote = 0.12
	if jump_buf > 0.0 and coyote > 0.0:
		v.y = JUMP_V
		jump_buf = 0.0
		coyote = 0.0
		Forme.sfx(self, "salto.wav", -12.0, rng.randf_range(0.95, 1.1))
	v.x = hv.x + push.x
	v.z = hv.z + push.z
	if push.y > 0.0:
		v.y = maxf(v.y, push.y)
	push = Vector3.ZERO
	pl.velocity = v
	pl.move_and_slide()
	# anti-incastro: se il corpo e' dentro qualcosa per piu' di un attimo, lo tiro fuori (su o all'ultimo punto libero)
	if _free_at(pl.global_position):
		stuck_t = 0.0
		if pl.is_on_floor():
			last_free = pl.global_position
	else:
		stuck_t += delta
		if stuck_t > 0.25:
			var out := pl.global_position
			var ok := false
			for k in 12:
				var c := out + Vector3(0, 0.25 * float(k + 1), 0)
				if _free_at(c):
					pl.global_position = c
					ok = true
					break
			if not ok and last_free != Vector3.ZERO:
				pl.global_position = last_free
			pl.velocity = Vector3.ZERO
			stuck_t = 0.0
	var now_floor := pl.is_on_floor()
	if not now_floor:
		if pstate != "aria":
			pstate = "aria"
			air_top = pl.global_position.y
		air_top = maxf(air_top, pl.global_position.y)
	else:
		if pstate == "aria":
			_landed(air_top - pl.global_position.y)
		pstate = "terra"
		if hv.length() > 0.5:
			step_t += delta * hv.length() * 0.42
			step_snd -= delta * hv.length()
			if step_snd <= 0.0:
				step_snd = 2.1
				Forme.sfx(self, "passo_%d.wav" % (rng.randi() % 3 + 1), -16.0, rng.randf_range(0.9, 1.1))
		# lastre che crollano: sotto i piedi?
		for i in pl.get_slide_collision_count():
			var col := pl.get_slide_collision(i).get_collider()
			if col is Node and (col as Node).has_meta("crollo"):
				_touch_crollo(col)
	# appiglio: con E in aria (o davanti a un bordo alto) ti aggrappi
	if grab_buf > 0.0:
		if _try_grab(now_floor):
			grab_buf = 0.0
	hint = ""
	if not now_floor and pstate == "aria" and _can_grab(false):
		hint = tr("E  aggrappati")
	elif now_floor and _can_grab(true):
		hint = tr("SALTA + E  per aggrapparti")
	# confine invisibile nel prato: oltre c'e' solo nebbia
	var hp := Vector2(pl.global_position.x, pl.global_position.z)
	if hp.length() > PRATO_R:
		hp = hp.normalized() * PRATO_R
		pl.global_position.x = hp.x
		pl.global_position.z = hp.y
	if pl.global_position.y < -1.2 and sea_t < 0.0:
		sea_t = 0.0
		sea_vel = 1.0
		sea_msg = "Ripescato dall'angelo nocchiero. Si riparte dalla spiaggia."
	quota = maxf(0.0, pl.global_position.y)
	best_y = maxf(best_y, quota)


func _landed(h: float) -> void:
	if h > 1.2:
		land_dip = clampf(h * 0.04, 0.05, 0.4)
		Forme.sfx(self, "atterraggio.wav", -14.0 + minf(h, 10.0), rng.randf_range(0.9, 1.1))
	if h > 6.0:
		stun = clampf(h * 0.05, 0.3, 1.2)
		shake = 0.6
		Pad.vibra(0.6, 0.9, 0.3)
		Forme.sfx(self, "ahia.wav", -6.0)
		hud.notice(tr("Che volo! %d metri piu' giu'") % int(h))


func _wall_probe() -> Dictionary:
	# davanti a te c'e' un bordo? raggio orizzontale contro il muro, poi raggio verticale che trova il piano di sopra
	var space := get_world_3d().direct_space_state
	var feet := pl.global_position
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	for hh in [1.2, 1.6, 2.0, 0.8]:
		var from: Vector3 = feet + Vector3(0, hh, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 0.95)
		q.exclude = [pl.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		if absf(n.y) > 0.35:
			continue
		n.y = 0.0
		n = n.normalized()
		var p: Vector3 = hit["position"]
		var q2 := PhysicsRayQueryParameters3D.create(p - n * 0.25 + Vector3(0, 3.2 - hh, 0), p - n * 0.25 + Vector3(0, 0.3 - hh, 0))
		q2.exclude = [pl.get_rid()]
		var top := space.intersect_ray(q2)
		if top.is_empty() or (top["normal"] as Vector3).y < 0.7:
			continue
		var ty: float = (top["position"] as Vector3).y
		var rel := ty - feet.y
		return {"edge": Vector3(p.x, ty, p.z), "n": n, "top": ty, "rel": rel, "body": top["collider"]}
	return {}


func _can_grab(on_floor: bool) -> bool:
	var w := _wall_probe()
	if w.is_empty():
		return false
	var rel: float = w["rel"]
	if on_floor:
		return rel > 1.3 and rel < 3.3
	return rel > 0.9 and rel < 2.6


func _try_grab(on_floor: bool) -> bool:
	var w := _wall_probe()
	if w.is_empty():
		return false
	var rel: float = w["rel"]
	if on_floor:
		# da terra ti tiri su solo se il bordo e' basso (altrimenti serve il salto)
		if rel > 0.5 and rel <= 1.35:
			hang_edge = w["edge"]
			hang_n = w["n"]
			hang_top = w["top"]
			hang_body = w["body"]
			hang_bad = false
			_start_climb()
			return true
		return false
	if rel < 0.9 or rel > 2.6:
		return false
	hang_edge = w["edge"]
	hang_n = w["n"]
	hang_top = w["top"]
	hang_body = w["body"]
	pstate = "appeso"
	hang_t = 0.0
	hang_bad = false
	pitch = -0.32
	pl.velocity = Vector3.ZERO
	pl.global_position = Vector3(hang_edge.x, hang_top - HANG_DROP, hang_edge.z) + hang_n * 0.5
	yaw = atan2(hang_n.x, hang_n.z)
	land_dip = 0.12
	Forme.sfx(self, "fruscio.wav", -6.0, 0.8)
	Forme.sfx(self, "passo_bagnato.wav", -14.0, 0.7)
	return true


func _hang_lane() -> int:
	# a quale delle tre sporgenze del bivio sei appeso (-1 se non e' un bivio)
	var bk := _bivio_of(hang_body)
	if bk < 0:
		return -1
	var bv: Dictionary = bivi[bk]
	var r := Vector2(hang_edge.x, hang_edge.z).length()
	return clampi(int((r - float(bv["r_in"])) / float(bv["lane_w"])), 0, 2)


func _bivio_of(body: Object) -> int:
	if body is Node and (body as Node).has_meta("bivio"):
		return int((body as Node).get_meta("bivio"))
	return -1


func _update_hang(delta: float) -> void:
	hang_t += delta
	pl.velocity = Vector3.ZERO
	hint = tr("SPAZIO  sali      S  ti lasci")
	var bk := _bivio_of(hang_body)
	if bk >= 0 and not bool(bivi[bk]["solved"]) and not hang_bad:
		var l: Label3D = bivi[bk]["labels"][_hang_lane()]
		hint = tr("Hai scelto: %s") % l.text + "\n" + tr("SPAZIO  confermi e sali      S  ti lasci e cambi")
	if hang_body == null or not is_instance_valid(hang_body):
		_let_go()
		return
	var hb := hang_body as Node
	if hb != null and hb.get_child_count() > 0 and hb.get_child(0) is CollisionShape3D and (hb.get_child(0) as CollisionShape3D).disabled:
		_let_go()


func _free_at(pos: Vector3) -> bool:
	# il corpo ci sta in quel punto senza entrare nella roccia?
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = pl_shape.shape
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.895, 0))
	q.exclude = [pl.get_rid()]
	q.margin = 0.0
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _start_climb() -> void:
	if hang_bad:
		return
	# al bivio la risposta conta quando sali (prima puoi cambiare sporgenza)
	var bk := _bivio_of(hang_body)
	if bk >= 0 and not bool(bivi[bk]["solved"]):
		var lane := _hang_lane()
		if lane != int(bivi[bk]["good"]):
			hang_bad = true
			_wrong_ledge(bivi[bk], lane)
			return
	# dove arrivi: sopra il bordo, un po' dentro. Se li' non c'e' posto (roccia, palo, muro) provo piu' in la' o piu' in qua
	var base := Vector3(hang_edge.x, hang_top + 0.04, hang_edge.z)
	var found := false
	for d in [0.55, 0.8, 1.1, 0.4, 1.5]:
		for side in [0.0, 0.35, -0.35]:
			var c: Vector3 = base - hang_n * float(d) + Vector3.UP.cross(hang_n).normalized() * float(side)
			if _free_at(c):
				climb_end = c
				found = true
				break
		if found:
			break
	if not found:
		hud.notice(tr("Qui sopra non c'e' posto: spostati"))
		return
	pstate = "sale"
	climb_t = 0.0
	climb_from = pl.global_position
	pl_shape.disabled = true
	hint = ""
	Forme.sfx(self, "fruscio.wav", -4.0, 1.1)
	Forme.sfx(self, "fiatone.ogg", -16.0, 1.2)


func _update_climb(delta: float) -> void:
	climb_t += delta / CLIMB_T
	var f := clampf(climb_t, 0.0, 1.0)
	var up := smoothstep(0.0, 0.62, f)
	var over := smoothstep(0.5, 1.0, f)
	var target_hi := Vector3(climb_from.x, hang_top + 0.06, climb_from.z) + hang_n * 0.2
	var target_end := climb_end
	var p := climb_from.lerp(target_hi, up)
	p = p.lerp(target_end, over)
	pl.global_position = p
	if f >= 1.0:
		pl_shape.disabled = false
		pstate = "terra"
		pl.velocity = Vector3.ZERO
		air_top = pl.global_position.y
		var bk := _bivio_of(hang_body)
		if bk >= 0:
			_bivio_ok(bivi[bk])
		hang_body = null


func _let_go() -> void:
	hang_bad = false
	pstate = "aria"
	air_top = pl.global_position.y
	pl.velocity = hang_n * 1.5
	hang_body = null


# ------------------------------------------------------------ pericoli

func _touch_crollo(b: Object) -> void:
	for c in crolli:
		if c["body"] == b and float(c["t"]) < 0.0 and float(c["down"]) <= 0.0:
			c["t"] = 0.0
			Forme.sfx(self, "scricchiolio.wav", -6.0, rng.randf_range(0.8, 1.1))


func _update_hazards(delta: float) -> void:
	# lastre che crollano: tremano, cadono, poi tornano al loro posto
	for c in crolli:
		var b: StaticBody3D = c["body"]
		if float(c["t"]) >= 0.0:
			c["t"] = float(c["t"]) + delta
			var tt: float = c["t"]
			var home: Transform3D = c["home"]
			if tt < 0.55:
				b.global_transform = Transform3D(home.basis, home.origin + Vector3(sin(t * 70.0), 0, cos(t * 60.0)) * 0.03)
			else:
				if tt - delta < 0.55:
					Forme.sfx(self, "urto.wav", -8.0, 0.6)
					(b.get_child(0) as CollisionShape3D).disabled = true
				var ff := tt - 0.55
				b.global_transform = Transform3D(home.basis.rotated(home.basis.z.normalized(), ff * 0.8), home.origin - Vector3(0, 0.5 * GRAV * ff * ff * 0.6, 0))
				if tt > 4.2:
					c["t"] = -1.0
					b.global_transform = home
					(b.get_child(0) as CollisionShape3D).disabled = false
	# pugni a molla: riposo, tremano (avviso), PUM, tornano indietro
	var me := pl.global_position + Vector3(0, 1.0, 0)
	for p in pugni:
		var per: float = p["per"]
		var ph := fmod(t / per + float(p["ph"]), 1.0)
		var ext := 0.0
		var shake2 := 0.0
		if ph > 0.55 and ph < 0.8:
			shake2 = (ph - 0.55) / 0.25
			if not bool(p["snd"]):
				p["snd"] = true
				if pl.global_position.distance_to((p["node"] as Node3D).global_position) < 16.0:
					Forme.sfx(self, "scricchiolio.wav", -10.0, 1.6)
		elif ph >= 0.8 and ph < 0.86:
			ext = (ph - 0.8) / 0.06
			if bool(p["snd"]):
				p["snd"] = false
				if pl.global_position.distance_to((p["node"] as Node3D).global_position) < 16.0:
					Forme.sfx(self, "urto.wav", -6.0, 1.5)
		elif ph >= 0.86:
			ext = 1.0 - smoothstep(0.86, 1.0, ph)
		var L := 0.12 + ext * 3.1
		var arm: Node3D = p["arm"]
		(p["spring"] as Node3D).scale = Vector3(L, 1, 1)
		var g: Node3D = p["glove"]
		g.position = Vector3(L, 0, 0) + Vector3(0, sin(t * 60.0), cos(t * 55.0)) * 0.025 * shake2
		# colpito?
		if ext > 0.2 and ph < 0.9 and pstate != "sale":
			var gp := g.global_position + (p["node"] as Node3D).global_transform.basis.x * 0.25
			if gp.distance_to(me) < 0.85 or (pstate == "appeso" and gp.distance_to(pl.global_position + Vector3(0, 1.6, 0)) < 0.8):
				var out := (p["node"] as Node3D).global_transform.basis.x
				_knock(out * 11.0 + Vector3(0, 4.5, 0), "PUM! Pugno a molla!")
	# frane: ogni tanto un masso rotola giu' dalla rampa
	for f in frane:
		f["t"] = float(f["t"]) - delta
		var top := _pt(float(f["th1"]), _rc(float(f["y1"])), float(f["y1"]))
		var near := pl.global_position.distance_to(top) < 30.0
		if float(f["t"]) < 0.9 and not bool(f["warn"]) and near:
			f["warn"] = true
			Forme.sfx(self, "tuono.wav", -16.0, 1.8)
		if float(f["t"]) <= 0.0:
			f["t"] = float(f["every"]) * rng.randf_range(0.85, 1.15)
			f["warn"] = false
			if near:
				_spawn_masso(f)
	var keep: Array = []
	for m in massi:
		var n: Node3D = m["n"]
		var fr: Dictionary = m["frana"]
		if float(m["drop"]) < 1.0:
			# si stacca dal cumulo appeso alla parete e cade sulla rampa
			m["drop"] = minf(1.0, float(m["drop"]) + delta / 0.45)
			var dk: float = m["drop"]
			var y1: float = fr["y1"]
			var rr: float = lerpf(0.5, float(m["r"]), dk)
			n.global_position = _pt(float(fr["th1"]), _rm(y1) + rr, y1 + 0.7 + (FRANA_H - 0.7) * (1.0 - dk * dk))
			n.rotate_x(delta * 3.0)
		elif not bool(m["fall"]):
			m["s"] = float(m["s"]) - delta * float(m["v"]) / maxf(1.0, (float(fr["th1"]) - float(fr["th0"])) * _rc(float(fr["y0"])))
			var s: float = m["s"]
			if s <= 0.0:
				m["fall"] = true
				var tg := Vector3(sin(float(fr["th0"])), 0, -cos(float(fr["th0"])))
				m["vel"] = tg * float(m["v"]) + (n.global_position.normalized() * Vector3(1, 0, 1)) * 2.0
			else:
				var th: float = lerpf(float(fr["th0"]), float(fr["th1"]), s)
				var yy: float = lerpf(float(fr["y0"]), float(fr["y1"]), s)
				n.global_position = _pt(th, _rm(yy) + float(m["r"]), yy + 0.7)
				n.rotate(_basis(th).x, delta * float(m["v"]) / 0.7)
		else:
			var vel: Vector3 = m["vel"]
			vel.y -= GRAV * delta
			m["vel"] = vel
			n.global_position += vel * delta
			n.rotate_x(delta * 5.0)
			if n.global_position.y < -6.0:
				n.queue_free()
				continue
		# colpito?
		var d := n.global_position - (pl.global_position + Vector3(0, 0.9, 0))
		if Vector2(d.x, d.z).length() < 0.85 and absf(d.y) < 1.3 and pstate != "sale":
			var away := -d
			away.y = 0.0
			var down := Vector3(sin(float(fr["th0"])), 0, -cos(float(fr["th0"])))
			_knock(down * 7.0 + away.normalized() * 4.0 + Vector3(0, 5.0, 0), "Frana! Ti ha travolto un masso!")
		keep.append(m)
	massi = keep
	# bivio: il pavimento crollato torna dopo un po'
	for bv in bivi:
		if float(bv["down_t"]) >= 0.0:
			bv["down_t"] = float(bv["down_t"]) + delta
			var fl: StaticBody3D = bv["floor"]
			var home: Transform3D = bv["home"]
			var ff: float = bv["down_t"]
			fl.global_transform = Transform3D(home.basis, home.origin - Vector3(0, 0.5 * GRAV * ff * ff * 0.5, 0))
			if ff > 6.0:
				bv["down_t"] = -1.0
				fl.global_transform = home
				(fl.get_child(0) as CollisionShape3D).disabled = false


func _spawn_masso(f: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	var rk := Forme.mi(n, _rock_mesh(rng.randi() % 6), mats["masso_frana"], Vector3.ZERO, Vector3(rng.randf() * 360, rng.randf() * 360, 0), Vector3.ONE * 0.7)
	rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# due corsie: vicino alla parete o verso il vuoto, con un varco libero in mezzo (si schiva spostandosi)
	var lane := 0.75 if rng.randf() < 0.5 else W - 0.8
	massi.append({"n": n, "frana": f, "s": 1.0, "r": lane + rng.randf_range(-0.15, 0.15), "v": rng.randf_range(6.0, 8.0) * (1.0 + float(p_tolte) * 0.05), "fall": false, "drop": 0.0})
	n.global_position = _pt(float(f["th1"]), _rm(float(f["y1"])) + 0.5, float(f["y1"]) + FRANA_H)


func _knock(v: Vector3, msg: String) -> void:
	if stun > 0.4 and pstate == "aria":
		return
	if pstate == "appeso":
		_let_go()
	pstate = "aria"
	air_top = pl.global_position.y
	pl.velocity = v
	push = Vector3(v.x, 0, v.z) * 0.0
	stun = 0.5
	shake = 0.8
	Forme.sfx(self, "urto.wav", -2.0, rng.randf_range(0.9, 1.1))
	Forme.sfx(self, "ahia.wav", -6.0)
	Pad.vibra(0.7, 1.0, 0.3)
	hud.notice(tr(msg))


# ------------------------------------------------------------ bivi

func _near_bivio() -> Dictionary:
	var p := pl.global_position
	for bv in bivi:
		var c := _pt((float(bv["th"]) + float(bv["t1"])) * 0.5, _rc(float(bv["y"])), float(bv["y"]))
		if p.distance_to(c) < 11.0 and p.y - float(bv["y"]) > -3.0 and p.y - float(bv["y"]) < 3.6:
			return bv
	return {}


func _wrong_ledge(bv: Dictionary, lane: int) -> void:
	errori += 1
	Forme.sfx(self, "sbagliato.wav", -4.0)
	Forme.sfx(self, "scricchiolio.wav", 0.0, 0.7)
	hud.notice(tr("SBAGLIATO! La sporgenza si stacca..."))
	var l: Label3D = bv["labels"][lane]
	l.modulate = Color(1.0, 0.35, 0.3)
	# niente caduta: schermo nero veloce e si riparte dall'inizio
	get_tree().create_timer(0.35, false).timeout.connect(func():
		if sea_t < 0.0:
			sea_t = 0.0
			sea_vel = 2.2
			sea_msg = "SBAGLIATO! Si riparte dall'inizio."
		get_tree().create_timer(1.0, false).timeout.connect(func(): _new_question(bv)))


func _bivio_ok(bv: Dictionary) -> void:
	if bool(bv["solved"]):
		return
	bv["solved"] = true
	p_tolte = maxi(p_tolte, int(bv["k"]) + 1)
	(bv["labels"][int(bv["good"])] as Label3D).modulate = Color(0.55, 1.0, 0.55)
	Forme.sfx(self, "arpa_giusto.wav", -2.0)
	if p_tolte < bivi.size():
		get_tree().create_timer(1.5, false).timeout.connect(_place_angel)


# ------------------------------------------------------------ ciclo

func _update_level(delta: float, _diff: float) -> void:
	_update_hazards(delta)
	_update_sun()
	var bv := _near_bivio()
	bivio_ui = {}
	if not bv.is_empty() and not bool(bv["solved"]):
		# al bivio la mamma non chiama: una domanda alla volta
		if not waiting:
			gap_timer = maxf(gap_timer, 2.5)
		# risposte ordinate come appaiono sullo schermo (sinistra -> destra)
		var ls: Array = []
		for l in bv["labels"]:
			var lp: Vector3 = (l as Label3D).global_position
			var sx := cam.unproject_position(lp).x if not cam.is_position_behind(lp) else 0.0
			ls.append([sx, (l as Label3D).text])
		ls.sort_custom(func(a, b): return a[0] < b[0])
		bivio_ui = {"k": bv["k"], "q": bv["q"], "ans": ls.map(func(e): return e[1])}
	if sea_t >= 0.0:
		sea_t += delta * sea_vel
		fade = clampf(sea_t * 2.0, 0.0, 1.0) if sea_t < 0.8 else clampf(1.0 - (sea_t - 1.2) * 2.0, 0.0, 1.0)
		if sea_t >= 0.8 and sea_t - delta * sea_vel < 0.8:
			pl.global_position = start_pos
			last_free = start_pos
			pl.velocity = Vector3.ZERO
			yaw = start_yaw
			pstate = "terra"
			hang_body = null
			hang_bad = false
			hud.notice(tr(sea_msg))
			if sea_vel <= 1.0:
				Forme.sfx(self, "splat.wav", -4.0, 0.6)
		if sea_t > 1.8:
			sea_t = -1.0
			fade = 0.0
	if wind != null:
		wind.volume_db = lerpf(-30.0, -12.0, clampf(quota / maxf(1.0, top_y), 0.0, 1.0))
	# in cima!
	if pstate == "terra" and pl.global_position.y > top_y - 0.4 and Vector2(pl.global_position.x, pl.global_position.z).length() < _rm(top_y) + 0.5:
		_reach_top()
	hud.set_stress(maxf(ansia / 100.0, clampf(1.0 - (level_time - t_play) / 45.0, 0.0, 1.0) * 0.6))


func _update_sun() -> void:
	# il sole scende col tempo: mattina -> tramonto -> sera
	var k := clampf(t_play / level_time, 0.0, 1.0)
	sun.rotation_degrees = Vector3(lerpf(-55.0, -4.0, k), 200.0, 0)
	sun.light_energy = lerpf(1.6, 0.45, k * k)
	sun.light_color = Color(1.0, 0.94, 0.84).lerp(Color(1.0, 0.6, 0.4), k)
	if sky_mat != null:
		# il grigio della nebbia si scurisce verso sera (resta grigio: oltre non si vede niente)
		var g := NEBBIA.lerp(Color(0.33, 0.32, 0.36), k)
		sky_mat.sky_top_color = g * 0.92
		sky_mat.sky_horizon_color = g
		sky_mat.ground_horizon_color = g
		env.fog_light_color = g


func _reach_top() -> void:
	if state != S.PLAY:
		return
	_begin_ending()
	win_t = 0.0
	quota = top_y
	best_y = top_y
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Forme.sfx(self, "campana_cielo.wav", -2.0)
	hud.say("Nonno Virgilio", "Ce l'hai fatta. Ma guarda la', sulla terrazza: qualcuno ti aspetta. Con un registro.", Commedia.VIRGILIO_COL)


func _animate(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 1.6)
	land_dip = maxf(0.0, land_dip - delta * 1.4)
	_update_cam(delta)
	if win_t >= 0.0:
		win_t += delta
		pitch = lerpf(pitch, 0.35, delta * 1.5)
		# in cima: si fa buio e si passa alla terrazza dell'Archivista (il boss del Purgatorio)
		if win_t > 3.5:
			fade = clampf((win_t - 3.5) / 0.8, 0.0, 1.0)
		if win_t > 4.4 and state == S.ENDING and not al_boss:
			al_boss = true
			var d := Commedia.carica()
			d["lumini"] = lumini
			d["p_rimaste"] = mini(errori, 5)
			d["sbagli"] = int(d.get("sbagli", 0)) + sbagli
			d["tentativi"] = 3
			d["meta"] = 0
			Commedia.salva(d)
			state = S.OVER
			if music != null:
				music.stop()
			get_tree().change_scene_to_file("res://archivista3d.tscn")


func _update_cam(_delta: float) -> void:
	if cam == null or pl == null:
		return
	var p := pl.global_position
	var bob := 0.0
	var roll := 0.0
	if pstate == "terra":
		bob = sin(step_t * PI * 2.0) * 0.045
		roll = sin(step_t * PI) * 0.008
	var dip := land_dip * 0.6
	var sh := Vector3(sin(t * 53.0), sin(t * 47.0), 0) * shake * 0.08
	var climb_tilt := 0.0
	if pstate == "sale":
		climb_tilt = sin(clampf(climb_t, 0.0, 1.0) * PI) * 0.25
	cam.global_position = p + Vector3(0, EYE + bob - dip, 0) + sh
	cam.rotation = Vector3(pitch - climb_tilt * 0.6, yaw, roll)
	_place_hands()


func _place_hands() -> void:
	# appeso: i due pugni stretti sul bordo; mentre sali le mani spingono sul piano e scendono sotto la visuale
	var show := pstate == "appeso" or (pstate == "sale" and climb_t < 0.85)
	for i in 2:
		var parts: Array = hands[i]
		for n in parts:
			(n as Node3D).visible = show
		if not show:
			continue
		var h: Node3D = parts[0]
		var sx := -1.0 if i == 0 else 1.0
		var along := Vector3.UP.cross(hang_n).normalized()
		# il bordo fa da "sbarra": il pugno lo stringe con il palmo verso la roccia, le dita passano sopra.
		# polso dritto: dita e avambraccio nella stessa direzione (su, un po' verso la parete).
		# le due mani non sono identiche: la destra un filo piu' in basso e piu' larga (sembra una persona, non un pupazzo)
		# presa vera da appeso: palmo appoggiato SOPRA il bordo, dita in avanti sulla pietra,
		# il polso sta sullo spigolo e l'avambraccio scende lungo la parete
		# lo spigolo della lastra e' arrotondato (raggio 12 cm): il polso sta sulla curva, il palmo la segue e le dita
		# finiscono appoggiate sul piano. Avambraccio inclinato (non verticale): il polso si piega poco
		# palmo appoggiato SOPRA la pietra, dita in avanti (un po' aperte verso l'esterno), polso sullo spigolo.
		# le due mani non sono identiche (sembra una persona, non un pupazzo)
		var wrist := hang_edge + along * sx * (0.21 if i == 0 else 0.24) - hang_n * 0.09 + Vector3(0, 0.012 + 0.003 * float(i), 0)
		var fwd := (-hang_n + along * sx * (0.16 if i == 0 else 0.2)).normalized()
		var arm_up := 0.0
		if pstate == "sale":
			# mentre sali spingi sui palmi: il gomito sale e l'avambraccio si piega sopra il bordo
			arm_up = smoothstep(0.15, 0.75, clampf(climb_t, 0.0, 1.0))
		var palm := Vector3.DOWN
		palm = (palm - fwd * palm.dot(fwd)).normalized()
		var xa := fwd.cross(palm).normalized()
		var hb := Basis(xa, fwd, palm).scaled(Vector3.ONE * 1.15)
		h.global_transform = Transform3D(hb, wrist)
		var elbow := wrist + Vector3(0, lerpf(-0.21, -0.06, arm_up), 0) + hang_n * lerpf(0.3, 0.36, arm_up) + along * sx * 0.04
		var adir := (wrist - elbow).normalized()
		# avambraccio di pelle fin sotto il palmo (niente fessura al polso)
		_place_between(parts[1], elbow, wrist + adir * 0.015, 0.3)
		# manica tirata su: finisce 9 cm prima del polso, con il polsino a coste
		var s_end := wrist - adir * 0.09
		_place_between(parts[2], elbow - adir * 0.06, s_end, 0.3)
		var cuff: MeshInstance3D = parts[3]
		_place_between(cuff, s_end - adir * 0.035, s_end + adir * 0.012, 0.05)


func _time_up() -> void:
	_finish(false, "Il sole e' tramontato.\nIn Purgatorio, di notte, non si sale.\nLa mamma: \"Te l'avevo detto di partire presto.\"")


func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _finish(win: bool, msg: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	super._finish(win, msg)
