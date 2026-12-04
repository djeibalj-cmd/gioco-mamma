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

const CORNICI := 7
const W := 3.8                 # larghezza della cornice (dal fianco della montagna verso il vuoto)
const EYE := 1.62
const WALK := 4.3
const RUN := 7.2
const JUMP_V := 7.0
const GRAV := 16.0
const HANG_DROP := 1.42        # piedi sotto il bordo quando sei appeso (gli occhi spuntano appena sopra il bordo)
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
	{"q": "Livello 13: cosa aveva infilzato Lucifero sul forchettone?", "a": ["Una polpetta", "Una salsiccia", "Un'anima"]},
	{"q": "Livello 13: cosa raccoglievi cadendo nel pozzo?", "a": ["I lumini", "Le monete", "Le anime"]},
	{"q": "Livello 13: cosa ti mandava la mamma per battere Lucifero?", "a": ["Le ciabatte", "Le lasagne", "Le preghiere"]},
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

	func _process(delta: float) -> void:
		t += delta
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
		# le 7 P sulla fronte
		var px := 478.0
		draw_string(font_m, Vector2(px - 6, 28), tr("LE P SULLA TUA FRONTE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.92, 1.0, 0.85))
		for i in CORNICI:
			var done: bool = i < int(L.p_tolte)
			var c := Color(0.8, 0.16, 0.12) if not done else Color(0.5, 0.55, 0.6, 0.35)
			var p := Vector2(px + float(i) * 34.0, 62)
			draw_string_outline(font_b, p, "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0, 0, 0, 0.5))
			draw_string(font_b, p, "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)
			if done:
				draw_line(p + Vector2(-3, -10), p + Vector2(24, -14), Color(1, 1, 1, 0.85), 3.0)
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
		draw_string(font_b, Vector2(bx - 2, by + bh + 22), tr("LUMINI x %d") % int(L.lumini), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.82, 0.45))
		# mirino
		if L.state == 1:
			var c0 := Vector2(Wd * 0.5, H * 0.5)
			draw_circle(c0, 3.0, Color(0, 0, 0, 0.5))
			draw_circle(c0, 2.0, Color(1, 1, 1, 0.8))
		# suggerimento d'azione (aggrappati / sali / lasciati)
		var hint: String = L.hint
		if hint != "":
			var a := 0.75 + 0.25 * sin(t * 6.0)
			draw_string_outline(font_b, Vector2(0, H * 0.5 - 70), hint, HORIZONTAL_ALIGNMENT_CENTER, Wd, 22, 7, Color(0, 0, 0, 0.7 * a))
			draw_string(font_b, Vector2(0, H * 0.5 - 70), hint, HORIZONTAL_ALIGNMENT_CENTER, Wd, 22, Color(1.0, 0.95, 0.7, a))
		# domanda del bivio
		var bq: Dictionary = L.bivio_ui
		if not bq.is_empty():
			var r := Rect2(Vector2(300, 520), Vector2(560, 118))
			_panel(r, Color(0.05, 0.06, 0.1, 0.84), Color(0.85, 0.9, 1.0, 0.75), 2)
			draw_string(font_b, r.position + Vector2(18, 28), tr(NOMI[int(bq["k"])]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.9, 0.6))
			draw_string(font_m, r.position + Vector2(r.size.x - 220, 28), tr("L'ANGELO CHIEDE"), HORIZONTAL_ALIGNMENT_RIGHT, 200, 13, Color(0.8, 0.85, 1.0, 0.7))
			draw_multiline_string(font_b, r.position + Vector2(18, 58), tr(str(bq["q"])), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36, 18, 2, Color(1, 1, 1))
			draw_string(font_m, r.position + Vector2(18, 106), tr("Aggrappati alla sporgenza con la risposta giusta"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36, 14, Color(0.75, 0.85, 1.0, 0.85))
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
var stun := 0.0
var push := Vector3.ZERO
var start_pos := Vector3.ZERO
var start_yaw := 0.0
var fade := 0.0
var sea_t := -1.0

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
	next_scene = "res://paradiso3d.tscn"
	music_file = "musica_purgatorio.ogg"
	music_db = -13.0
	q_slow = 8.0
	q_fast = 6.0
	gap_min = 4.0
	gap_max = 7.0
	call_enabled = true
	intro_text = "Sei uscito dall'Inferno ai piedi della montagna del Purgatorio.\nIn cima c'e' l'Eden. Ci si arriva a piedi. Saltando.\n\nW A S D  cammini      SHIFT  corri      SPAZIO  salti\nE  ti aggrappi a una sporgenza (in aria, davanti al bordo)   poi SPAZIO  sali\nQ  lumino: ai bivi ti indica la risposta giusta\nI / O / P  rispondi alla mamma\n\nFrane, pugni a molla, lastre che crollano. NESSUN CHECKPOINT:\nse cadi, cadi davvero. Arriva in cima prima del tramonto."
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
	# montagna scura e calda, percorso chiaro con contorno nero: si capisce subito dove si mette il piede
	mats["monte"] = Forme.mat("roccia_monte_purg", "roccia", {"albedo_color": Color(0.5, 0.45, 0.4), "uv1_triplanar": true, "uv1_scale": Vector3(0.18, 0.18, 0.18), "normal_scale": 1.8})
	mats["roccia"] = Forme.mat("muro_marmo_purg", "marmo", {"albedo_color": Color(0.86, 0.8, 0.72), "uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "roughness": 0.7})
	mats["lastra"] = Forme.mat("lastra_marmo_purg", "marmo", {"albedo_color": Color(0.96, 0.93, 0.88), "uv1_triplanar": true, "uv1_scale": Vector3(0.35, 0.35, 0.35), "roughness": 0.6})
	mats["crollo"] = Forme.mat("lastra_crepata", "lastre", {"albedo_color": Color(0.9, 0.7, 0.55), "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "normal_scale": 1.8})
	mats["masso"] = Forme.mat("masso_purgatorio", "roccia", {"albedo_color": Color(0.6, 0.55, 0.5), "uv1_triplanar": true, "uv1_scale": Vector3(0.9, 0.9, 0.9), "normal_scale": 2.0, "vertex_color_use_as_albedo": true})
	mats["sabbia"] = Forme.mat("sabbia_purgatorio", "lastre", {"albedo_color": Color(0.92, 0.82, 0.64), "uv1_triplanar": true, "uv1_scale": Vector3(0.12, 0.12, 0.12), "normal_scale": 0.6})
	mats["prato"] = Forme.mat("prato_eden", "fogliame", {"albedo_color": Color(0.4, 0.75, 0.3), "uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4)})
	mats["legno"] = Forme.mat("legno_pugno", "legno", {"albedo_color": Color(0.6, 0.42, 0.28), "uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	mats["ferro"] = Forme.mat("molla_ferro", "", {"albedo_color": Color(0.55, 0.56, 0.58), "metallic": 1.0, "roughness": 0.35})
	mats["guantone"] = Forme.mat("guantone_rosso2", "", {"albedo_color": Color(0.8, 0.06, 0.05), "roughness": 0.4, "clearcoat_enabled": true, "clearcoat": 0.6})
	mats["bianco"] = Forme.mat("guantone_bianco", "pelle", {"albedo_color": Color(0.95, 0.93, 0.88), "roughness": 0.5})
	# contorno nero (guscio rovesciato) su tutto quello che si tocca
	var ol := StandardMaterial3D.new()
	ol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ol.albedo_color = Color(0.03, 0.02, 0.02)
	ol.cull_mode = BaseMaterial3D.CULL_FRONT
	ol.grow = true
	ol.grow_amount = 0.028
	for k in ["roccia", "lastra", "crollo", "legno", "guantone"]:
		(mats[k] as StandardMaterial3D).next_pass = ol
	mats["contorno"] = ol


func _build_level() -> void:
	var c := Commedia.carica()
	lumini = int(c.get("lumini", 2))
	_mats()
	env = make_env({"ambient_light_energy": 1.0, "tonemap_exposure": 1.0, "adjustment_contrast": 1.1, "glow_intensity": 0.7, "glow_bloom": 0.06,
		"fog_enabled": true, "fog_light_color": Color(0.85, 0.78, 0.72), "fog_density": 0.0035, "fog_sky_affect": 0.15}, {
		"sky_top_color": Color(0.35, 0.55, 0.85), "sky_horizon_color": Color(1.0, 0.82, 0.62),
		"ground_bottom_color": Color(0.2, 0.3, 0.45), "ground_horizon_color": Color(0.9, 0.8, 0.7), "sun_angle_max": 30.0, "sun_curve": 0.1})
	sky_mat = env.sky.sky_material
	sun = DirectionalLight3D.new()
	Forme.put(sun, {"light_color": Color(1.0, 0.9, 0.76), "light_energy": 1.6, "shadow_enabled": true, "light_angular_distance": 0.6, "shadow_blur": 1.0,
		"directional_shadow_max_distance": 90.0})
	add_child(sun)
	# riempimento dal lato opposto: le pareti in ombra restano leggibili (niente muri neri)
	var fill := DirectionalLight3D.new()
	Forme.put(fill, {"light_color": Color(0.75, 0.82, 1.0), "light_energy": 0.55, "shadow_enabled": false})
	fill.rotation_degrees = Vector3(-30, 20, 0)
	add_child(fill)
	_build_path()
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
	pool = range(DOMANDE.size())
	pool.shuffle()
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


func _advance(th: float, y: float, L: float) -> float:
	return th + L / _rc(y)


func _piece(p: Array, k: int, th: float, y: float) -> Array:
	var kind: String = p[0]
	tappe.append([kind, th, y, k])
	match kind:
		"ripiano":
			var L: float = p[1]
			_slab(th, _advance(th, y, L), y, 1.4, W, mats["lastra"])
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
			_slab(th, t2, y + h, h + 1.2, W, mats["roccia"])
			return [t2, y + h]
		"frana":
			var L: float = p[1]
			var rise: float = p[2]
			var every: float = p[3]
			var segs := 3
			var t2 := th
			for i in segs:
				var ya := y + rise * float(i) / float(segs)
				var yb := y + rise * float(i + 1) / float(segs)
				var tb := _advance(t2, ya, L / float(segs))
				_ramp(t2, tb, ya, yb)
				t2 = tb
			frane.append({"th0": th, "th1": t2, "y0": y, "y1": y + rise, "every": every, "t": 1.5 + randf() * 1.5, "warn": false})
			# in cima alla rampa: il cumulo di sassi da cui partono
			for j in 4:
				var rr := _rm(y + rise) + 0.4 + float(j) * 0.4
				var s := Forme.mi(self, _rock_mesh(j), mats["masso"], _pt(t2 + 0.02 + 0.01 * float(j), rr, y + rise + 0.6 + float(j % 2) * 0.4), Vector3(j * 40, j * 70, 0), Vector3.ONE * (1.1 - float(j) * 0.12))
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			return [t2, y + rise]
		"pugni":
			var L: float = p[1]
			var n: int = p[2]
			var per: float = p[3]
			var t2 := _advance(th, y, L)
			_slab(th, t2, y, 1.4, W, mats["lastra"])
			for i in n:
				var tt: float = lerpf(th, t2, (float(i) + 0.5) / float(n))
				_pugno(tt, y, per, float(i) / float(n) * 0.85 + (0.12 if i % 2 == 1 else 0.0))
			return [t2, y]
		"bivio":
			return _bivio(k, th, y)
	return [th, y]


func _slab(t0: float, t1: float, ytop: float, thick: float, wid: float, mat: Material, crumble: bool = false) -> StaticBody3D:
	# lastra di roccia piantata nel fianco della montagna (non galleggia: entra nella roccia per un metro)
	var tm := (t0 + t1) * 0.5
	var L := (t1 - t0) * _rc(ytop) + 0.05
	var r_in := _rm(ytop) - 1.1
	var r_out := _rm(ytop) + wid
	var b := StaticBody3D.new()
	add_child(b)
	b.global_transform = Transform3D(_basis(tm), _pt(tm, (r_in + r_out) * 0.5, ytop - thick * 0.5))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(r_out - r_in, thick, L)
	cs.shape = bs
	b.add_child(cs)
	var m := MeshInstance3D.new()
	m.mesh = Forme.rbox(r_out - r_in, thick, L, minf(0.12, thick * 0.2), 3)
	m.material_override = mat
	b.add_child(m)
	# sotto: lo sperone di roccia che la regge, attaccato alla montagna
	if thick < 2.0 and not crumble:
		var lump := Forme.mi(b, _rock_mesh(int(absf(tm * 100.0)) % 6), mats["masso"], Vector3(-(r_out - r_in) * 0.18, -thick * 0.5 - 0.45, 0), Vector3(0, 0, 18), Vector3((r_out - r_in) * 0.42, 1.0, L * 0.45))
		lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if crumble:
		b.set_meta("crollo", true)
		# crepe chiare sopra (si capisce che e' fragile)
		var cr := Forme.mat("crepe_lastra", "", {"albedo_color": Color(0.25, 0.2, 0.17), "roughness": 1.0})
		for j in 3:
			Forme.mi(b, Forme.box(0.04, 0.02, L * 0.7), cr, Vector3(-0.6 + float(j) * 0.6, thick * 0.5 + 0.005, 0.1 * float(j)), Vector3(0, 15.0 * float(j - 1), 0), Vector3.ONE, false)
	return b


func _ramp(t0: float, t1: float, ya: float, yb: float) -> void:
	var tm := (t0 + t1) * 0.5
	var ym := (ya + yb) * 0.5
	var L := (t1 - t0) * _rc(ym)
	var tilt := atan2(yb - ya, L)
	var Ls := sqrt(L * L + (yb - ya) * (yb - ya)) + 0.6
	var thick := 1.4
	var r_in := _rm(ym) - 1.1
	var r_out := _rm(ym) + W
	var bas := _basis(tm, tilt)
	var b := StaticBody3D.new()
	add_child(b)
	b.global_transform = Transform3D(bas, _pt(tm, (r_in + r_out) * 0.5, ym) - bas.y * thick * 0.5)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(r_out - r_in, thick, Ls)
	cs.shape = bs
	b.add_child(cs)
	var m := MeshInstance3D.new()
	m.mesh = Forme.rbox(r_out - r_in, thick, Ls, 0.12, 3)
	m.material_override = mats["lastra"]
	b.add_child(m)
	Forme.mi(b, _rock_mesh(3), mats["masso"], Vector3(-(r_out - r_in) * 0.18, -thick * 0.5 - 0.5, 0), Vector3(0, 0, 18), Vector3((r_out - r_in) * 0.42, 1.1, Ls * 0.42))


func _pugno(th: float, y: float, per: float, ph: float) -> void:
	# pugno a molla: cassetta di legno piantata nella parete, molla d'acciaio, guantone rosso
	var root := Node3D.new()
	add_child(root)
	var yy := y + 1.15
	var r0 := _rm(yy) - 0.05
	root.global_transform = Transform3D(_basis(th), _pt(th, r0, yy))
	Forme.mi(root, Forme.rbox(0.7, 0.7, 0.7, 0.05), mats["legno"], Vector3(-0.2, 0, 0))
	Forme.mi(root, Forme.box(0.06, 0.5, 0.5), mats["ferro"], Vector3(0.16, 0, 0))
	# telaio di ferro attorno alla bocca della cassetta
	for s in [-1.0, 1.0]:
		Forme.mi(root, Forme.box(0.08, 0.72, 0.06), mats["ferro"], Vector3(0.16, 0, s * 0.33))
		Forme.mi(root, Forme.box(0.08, 0.06, 0.72), mats["ferro"], Vector3(0.16, s * 0.33, 0))
	var arm := Node3D.new()
	arm.position = Vector3(0.18, 0, 0)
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
	# pavimento del bivio (crolla se sbagli), poi il muro con tre sporgenze, una per risposta
	var wid := 6.0
	var t1 := _advance(th, y, 7.0)
	var fl := _slab(th, t1, y, 0.8, wid, mats["crollo"], true)
	fl.set_meta("bivio_floor", k)
	var h := 3.0
	var t2 := _advance(t1, y + h, 5.5)
	var up := _slab(t1, t2, y + h, h + 1.0, wid, mats["roccia"])
	up.set_meta("bivio", k)
	var r_in := _rm(y + h)
	var lane_w := wid / 3.0
	# costole di roccia tra le sporgenze (si vede che sono tre strade diverse)
	var face_th := t1 + 0.003
	for j in 2:
		var rr := r_in + lane_w * float(j + 1)
		var rib := Forme.mi(self, Forme.rbox(0.3, h + 0.9, 0.5, 0.08), mats["masso"], _pt(face_th - 0.006, rr, y + (h + 0.9) * 0.5), Vector3.ZERO, Vector3.ONE)
		rib.global_transform.basis = _basis(face_th)
	var labels := []
	var font := load("res://assets/font/Poppins-Bold.ttf")
	var sign_th := t1 + 0.55 / _rc(y + h)
	var bas := _basis(sign_th)
	for j in 3:
		var base := _pt(sign_th, r_in + lane_w * (float(j) + 0.5), y + h)
		# palo + targa di legno (la targa guarda chi arriva dal basso)
		Forme.mi(self, Forme.cyl(0.06, 0.07, 1.5, 8), mats["legno"], base + Vector3(0, 0.75, 0) + bas.z * 0.05)
		var plank := Forme.mi(self, Forme.rbox(lane_w - 0.16, 0.85, 0.07, 0.025, 2), mats["legno"], base + Vector3(0, 1.45, 0))
		plank.global_transform.basis = bas
		var l := Label3D.new()
		Forme.put(l, {"text": "", "font_size": 64, "pixel_size": 0.0036, "modulate": Color(1, 0.97, 0.88), "outline_size": 16, "outline_modulate": Color(0.12, 0.07, 0.03),
			"width": (lane_w - 0.3) / 0.0036, "autowrap_mode": TextServer.AUTOWRAP_WORD_SMART, "double_sided": false})
		l.font = font
		add_child(l)
		l.global_transform = Transform3D(Basis(-bas.x, bas.y, -bas.z), base + Vector3(0, 1.45, 0) - bas.z * 0.05)
		labels.append(l)
	var bv := {"k": k, "floor": fl, "th": th, "t1": t1, "y": y, "h": h, "r_in": r_in, "lane_w": lane_w, "labels": labels, "solved": false, "down_t": -1.0, "lit": false,
		"home": fl.global_transform}
	bivi.append(bv)
	_new_question(bv)
	return [t2, y + h]


func _new_question(bv: Dictionary) -> void:
	if pool.is_empty():
		pool = range(DOMANDE.size())
		pool.shuffle()
	var qi: int = pool.pop_back()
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
	# anima penitente seduta contro la roccia (non intralcia: sta nel metro vicino alla parete)
	var soul := Forme.mat("anima_purgatorio", "lino", {"albedo_color": Color(0.85, 0.82, 0.78), "roughness": 0.9})
	var s := Node3D.new()
	add_child(s)
	s.global_transform = Transform3D(_basis(th), _pt(th, _rm(y) + 0.35, y))
	s.rotate_object_local(Vector3.UP, -PI * 0.5)
	Forme.mi(s, Forme.capsule(0.22, 0.9), soul, Vector3(0, 0.42, 0), Vector3(-8, 0, 0))
	Forme.mi(s, Forme.sphere(0.15, 12), soul, Vector3(0, 0.98, 0.05))
	Forme.mi(s, Forme.capsule(0.09, 0.55), soul, Vector3(0.12, 0.12, 0.3), Vector3(90, 0, 0))
	Forme.mi(s, Forme.capsule(0.09, 0.55), soul, Vector3(-0.12, 0.12, 0.3), Vector3(90, 0, 0))
	if k == 0:
		Forme.mi(s, _rock_mesh(2), mats["masso"], Vector3(0.45, 0.3, 0.1), Vector3.ZERO, Vector3.ONE * 0.35)


func _build_mountain() -> void:
	# la montagna: un cono di roccia ruvida (fianchi quasi verticali), con collisione vera: se cadi ci scivoli contro
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.08
	nz.fractal_octaves = 4
	var NA := 120
	var rows: Array = []
	var yy := -2.0
	var ys := []
	while yy < top_y - 0.2:
		ys.append(yy)
		yy += 1.6
	ys.append(top_y - 0.15)
	for y in ys:
		var row := []
		for j in NA:
			var a := TAU * float(j) / float(NA)
			var d := Vector3(cos(a), 0, sin(a))
			var n := nz.get_noise_3d(d.x * 30.0, float(y) * 0.6, d.z * 30.0)
			var r := _rm(float(y)) - 0.15 - 0.55 * (0.5 + 0.5 * n)
			row.append(Vector3(d.x * r, float(y), d.z * r))
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		for j in NA:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][(j + 1) % NA]
			var c: Vector3 = rows[i + 1][j]
			var d: Vector3 = rows[i + 1][(j + 1) % NA]
			for v in [a, c, b, b, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats["monte"]
	body.add_child(mi)
	# speroni e massi sparsi sul fianco (solo da vedere)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 70:
		var y := r.randf_range(2.0, top_y - 4.0)
		var a := r.randf() * TAU
		var p := _pt(a, _rm(y) - 0.3, y)
		var s := Forme.mi(self, _rock_mesh(i % 6), mats["masso"], p, Vector3(r.randf() * 360, r.randf() * 360, 0), Vector3(r.randf_range(0.6, 1.5), r.randf_range(0.5, 1.2), r.randf_range(0.6, 1.5)))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_shore() -> void:
	# la spiaggia attorno alla montagna e il mare
	var b := StaticBody3D.new()
	add_child(b)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 48.0
	cy.height = 2.0
	cs.shape = cy
	cs.position = Vector3(0, -1.0, 0)
	b.add_child(cs)
	Forme.mi(b, Forme.cyl(48.0, 52.0, 2.0, 64), mats["sabbia"], Vector3(0, -1.0, 0))
	var sea := Forme.mat("mare_purgatorio", "", {"albedo_color": Color(0.1, 0.28, 0.42), "roughness": 0.06, "metallic": 0.3})
	Forme.mi(self, Forme.plane(900, 900), sea, Vector3(0, -1.6, 0), Vector3.ZERO, Vector3.ONE, false)
	# la barca dell'angelo nocchiero, tirata in secca (sei arrivato con quella)
	var boat := Node3D.new()
	add_child(boat)
	boat.global_position = start_pos + Vector3(0, 0, 0) + (start_pos.normalized() * 7.0)
	boat.global_position.y = 0.0
	boat.rotation.y = atan2(start_pos.x, start_pos.z) + 0.6
	var wood: Material = mats["legno"]
	var prof := Forme.pts([[0.0, 0.0], [0.5, 0.05], [0.75, 0.3], [0.8, 0.55], [0.0, 0.55]])
	Forme.mi(boat, Forme.lathe("barca_purg", prof, 20), wood, Vector3(0, 0.0, 0), Vector3(90, 0, 0), Vector3(1.0, 3.2, 0.9))


func _build_top() -> void:
	# la vetta: il prato dell'Eden con un albero, fiori, un cancelletto d'oro
	var r := _rm(top_y) + W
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
			for q in [grid[i][j], grid[i][j + 1], grid[i + 1][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]:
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
	# le tue mani: compaiono quando sei appeso a un bordo (pugni chiusi sulla roccia) e mentre sali
	var skin := Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var hoodie := Forme.mat("felpa", "velluto", {"albedo_color": Color(0.42, 0.43, 0.46), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "normal_scale": 0.5})
	for i in 2:
		var h := Node3D.new()
		add_child(h)
		var mi := MeshInstance3D.new()
		mi.mesh = Ragazza._mesh(GD.MANO_PRESA, i == 1)
		mi.material_override = skin
		mi.position = -Ragazza.GRIP * Vector3(-1.0 if i == 1 else 1.0, 1, 1)
		h.add_child(mi)
		var fore := Forme.mi(self, A.avambraccio(0.3, 0.049, 0.041, 0.9, 0.8), hoodie)
		h.visible = false
		fore.visible = false
		for n in [h, fore]:
			for g in (n as Node).find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fore.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hands.append([h, fore])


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
	hud.say("Nonno Virgilio", "Su, figliolo. Si sale. E se cadi... ricominci da dove atterri. Qui non si torna indietro col menu.", Commedia.VIRGILIO_COL)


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
		KEY_Q:
			_use_lumino()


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
	# in mare: Caronte... no, l'angelo nocchiero ti riporta sulla spiaggia
	if pl.global_position.y < -1.2 and sea_t < 0.0:
		sea_t = 0.0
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
	pitch = -0.12
	pl.velocity = Vector3.ZERO
	pl.global_position = Vector3(hang_edge.x, hang_top - HANG_DROP, hang_edge.z) + hang_n * 0.5
	yaw = atan2(hang_n.x, hang_n.z)
	land_dip = 0.12
	Forme.sfx(self, "fruscio.wav", -6.0, 0.8)
	Forme.sfx(self, "passo_bagnato.wav", -14.0, 0.7)
	# al bivio: la sporgenza giusta?
	var bk := _bivio_of(hang_body)
	if bk >= 0:
		var bv: Dictionary = bivi[bk]
		if not bool(bv["solved"]):
			var r := Vector2(hang_edge.x, hang_edge.z).length()
			var lane := clampi(int((r - float(bv["r_in"])) / float(bv["lane_w"])), 0, 2)
			if lane != int(bv["good"]):
				hang_bad = true
				_wrong_ledge(bv, lane)
	return true


func _bivio_of(body: Object) -> int:
	if body is Node and (body as Node).has_meta("bivio"):
		return int((body as Node).get_meta("bivio"))
	return -1


func _update_hang(delta: float) -> void:
	hang_t += delta
	pl.velocity = Vector3.ZERO
	hint = tr("SPAZIO  sali      S  ti lasci")
	if hang_body == null:
		_let_go()


func _start_climb() -> void:
	if hang_bad:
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
	var target_end := Vector3(hang_edge.x, hang_top + 0.06, hang_edge.z) - hang_n * 0.55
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
		var L := 0.25 + ext * 2.9
		var arm: Node3D = p["arm"]
		(p["spring"] as Node3D).scale = Vector3(L, 1, 1)
		var g: Node3D = p["glove"]
		g.position = Vector3(L, 0, 0) + Vector3(0, sin(t * 60.0), cos(t * 55.0)) * 0.025 * shake2
		arm.position = Vector3(0.18, 0, 0)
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
		if not bool(m["fall"]):
			m["s"] = float(m["s"]) - delta * float(m["v"]) / maxf(1.0, (float(fr["th1"]) - float(fr["th0"])) * _rc(float(fr["y0"])))
			var s: float = m["s"]
			if s <= 0.0:
				m["fall"] = true
				var tg := Vector3(sin(float(fr["th0"])), 0, -cos(float(fr["th0"])))
				m["vel"] = tg * float(m["v"]) + (n.global_position.normalized() * Vector3(1, 0, 1)) * 2.0
			else:
				var th: float = lerpf(float(fr["th0"]), float(fr["th1"]), s)
				var yy: float = lerpf(float(fr["y0"]), float(fr["y1"]), s)
				n.global_position = _pt(th, _rm(yy) + float(m["r"]), yy + 0.85)
				n.rotate(_basis(th).x, delta * float(m["v"]) / 0.85)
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
		if Vector2(d.x, d.z).length() < 1.15 and absf(d.y) < 1.5 and pstate != "sale":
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
	var rk := Forme.mi(n, _rock_mesh(rng.randi() % 6), mats["masso"], Vector3.ZERO, Vector3(rng.randf() * 360, rng.randf() * 360, 0), Vector3.ONE * 0.85)
	rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# due corsie: vicino alla parete o verso il vuoto (si schiva spostandosi)
	var lane := 0.9 if rng.randf() < 0.5 else W - 1.0
	massi.append({"n": n, "frana": f, "s": 1.0, "r": lane + rng.randf_range(-0.3, 0.3), "v": rng.randf_range(6.0, 8.0) * (1.0 + float(p_tolte) * 0.05), "fall": false})
	n.global_position = _pt(float(f["th1"]), _rm(float(f["y1"])) + lane, float(f["y1"]) + 0.85)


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
		if p.distance_to(c) < 7.5 and absf(p.y - float(bv["y"])) < 3.4:
			return bv
	return {}


func _wrong_ledge(bv: Dictionary, lane: int) -> void:
	errori += 1
	Forme.sfx(self, "sbagliato.wav", -4.0)
	Forme.sfx(self, "scricchiolio.wav", 0.0, 0.7)
	hud.notice(tr("SBAGLIATO! La sporgenza si stacca..."))
	var l: Label3D = bv["labels"][lane]
	l.modulate = Color(1.0, 0.35, 0.3)
	# un pezzo del bordo cade con te, e crolla anche il pavimento sotto
	var chunk := Forme.mi(self, _rock_mesh(lane), mats["masso"], hang_edge, Vector3.ZERO, Vector3(0.7, 0.4, 0.5))
	var tw := create_tween()
	tw.tween_property(chunk, "global_position", hang_edge + Vector3(0, -40.0, 0) + hang_n * 3.0, 2.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(chunk.queue_free)
	get_tree().create_timer(0.45, false).timeout.connect(func():
		if pstate == "appeso":
			_let_go()
			pl.velocity = hang_n * 2.5
		(bv["floor"].get_child(0) as CollisionShape3D).disabled = true
		bv["down_t"] = 0.0
		Forme.sfx(self, "urto.wav", 0.0, 0.5)
		shake = 1.0
		get_tree().create_timer(2.0, false).timeout.connect(func(): _new_question(bv)))


func _bivio_ok(bv: Dictionary) -> void:
	if bool(bv["solved"]):
		return
	bv["solved"] = true
	p_tolte = maxi(p_tolte, int(bv["k"]) + 1)
	(bv["labels"][int(bv["good"])] as Label3D).modulate = Color(0.55, 1.0, 0.55)
	Forme.sfx(self, "arpa_giusto.wav", -2.0)
	hud.notice(tr("GIUSTO! Una P si cancella dalla fronte"))
	if p_tolte < bivi.size():
		get_tree().create_timer(1.5, false).timeout.connect(_place_angel)


# ------------------------------------------------------------ ciclo

func _update_level(delta: float, _diff: float) -> void:
	_update_hazards(delta)
	_update_sun()
	var bv := _near_bivio()
	bivio_ui = {}
	if not bv.is_empty() and not bool(bv["solved"]):
		bivio_ui = {"k": bv["k"], "q": bv["q"]}
	if sea_t >= 0.0:
		sea_t += delta
		fade = clampf(sea_t * 2.0, 0.0, 1.0) if sea_t < 0.8 else clampf(1.0 - (sea_t - 1.2) * 2.0, 0.0, 1.0)
		if sea_t >= 0.8 and sea_t - delta < 0.8:
			pl.global_position = start_pos
			pl.velocity = Vector3.ZERO
			yaw = start_yaw
			pstate = "terra"
			hud.notice(tr("Ripescato dall'angelo nocchiero. Si riparte dalla spiaggia."))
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
	sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.45, 0.2), k)
	if sky_mat != null:
		sky_mat.sky_top_color = Color(0.35, 0.55, 0.85).lerp(Color(0.14, 0.12, 0.32), k)
		sky_mat.sky_horizon_color = Color(1.0, 0.85, 0.65).lerp(Color(1.0, 0.42, 0.2), k)


func _reach_top() -> void:
	if state != S.PLAY:
		return
	_begin_ending()
	win_t = 0.0
	quota = top_y
	best_y = top_y
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Forme.sfx(self, "campana_cielo.wav", -2.0)
	hud.say("Nonno Virgilio", "Ce l'hai fatta. Guarda giu'. Ora guarda su: lassu' c'e' lei.", Commedia.VIRGILIO_COL)


func _animate(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 1.6)
	land_dip = maxf(0.0, land_dip - delta * 1.4)
	_update_cam(delta)
	if win_t >= 0.0:
		win_t += delta
		pitch = lerpf(pitch, 0.35, delta * 1.5)
		if win_t > 3.5 and state == S.ENDING:
			var d := Commedia.carica()
			d["lumini"] = lumini
			d["p_rimaste"] = mini(errori, 5)
			d["sbagli"] = int(d.get("sbagli", 0)) + sbagli
			Commedia.salva(d)
			var extra := tr("Sporgenze sbagliate: %d") % errori
			if errori > 0:
				extra += "\n" + tr("Ogni errore lascia un'ombra: in Paradiso peserà (ti muoverai più lento).")
			_finish(true, tr(win_text) + "\n\n" + extra)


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
		var h: Node3D = hands[i][0]
		var fore: MeshInstance3D = hands[i][1]
		h.visible = show
		fore.visible = show
		if not show:
			continue
		var sx := -1.0 if i == 0 else 1.0
		var along := Vector3.UP.cross(hang_n).normalized()
		# il bordo fa da "sbarra": il pugno lo stringe con il palmo verso la roccia, le dita passano sopra.
		# polso dritto: dita e avambraccio nella stessa direzione (su, un po' verso la parete)
		var corner := hang_edge + along * sx * 0.2 + hang_n * 0.01
		var ya := (Vector3.UP * 0.92 - hang_n * 0.38).normalized()
		if pstate == "sale":
			# mentre sali le braccia spingono: l'avambraccio si inclina verso la parete e scende sotto la visuale
			var f := clampf(climb_t, 0.0, 1.0)
			ya = (Vector3.UP * lerpf(0.92, 0.5, smoothstep(0.2, 0.7, f)) - hang_n * lerpf(0.38, 0.86, smoothstep(0.2, 0.7, f))).normalized()
		var za := -hang_n
		za = (za - ya * za.dot(ya)).normalized()
		var xa := ya.cross(za).normalized()
		var hb := Basis(xa, ya, za)
		var mi: MeshInstance3D = h.get_child(0)
		h.global_transform = Transform3D(hb, corner)
		var wrist := h.to_global(mi.position)
		var elbow := wrist - ya * 0.27 + along * sx * 0.03
		_place_between(fore, elbow, wrist + ya * 0.015, 0.3)


func _time_up() -> void:
	_finish(false, "Il sole e' tramontato.\nIn Purgatorio, di notte, non si sale.\nLa mamma: \"Te l'avevo detto di partire presto.\"")


func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _finish(win: bool, msg: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	super._finish(win, msg)
