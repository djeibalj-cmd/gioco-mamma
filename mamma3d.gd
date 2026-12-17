extends Node3D
# LIVELLO 5 IN 3D: LA MAMMA IN PERSONA (boss finale, vista dall'alto in terza persona)
# Hai combinato un disastro e la mamma ti insegue per tutta casa con la ciabatta in mano.
#   WASD / frecce: corri        SHIFT: scatto (consuma il fiato)
#   E: nasconditi / esci        I / O / P: rispondi a quello che ti urla
#   T: "finale segreto": vicino al comodino prendi il telefono, poi chiami e digiti il codice
# Dopo una presa per l'orecchio hai GRAB_FREE secondi in cui non ti puo' riprendere.
#
# Tre modi per finire il livello:
#   - FINALE NORMALE: scappi finche' la mamma non e' stremata (STANCHEZZA al 100%)
#   - FINALE SEGRETO 1: prendi il telefono dal suo comodino e chiami CALL_NAME. Servono
#     qualche secondo di tranquillita': devi stare fermo, digitare il codice e aspettare gli squilli
#   - FINALE SEGRETO 2: il nascondiglio perfetto, l'unico posto in cui la mamma non guarda mai
# Si perde con tre colpi (ciabattate o prese per l'orecchio).

const BossCutscene := preload("res://boss_cutscene.gd")
const LuciCinema := preload("res://luci_cinema.gd")
const Forme := preload("res://forme.gd")
const Casa := preload("res://casa3d.gd")
const Corpo := preload("res://corpo.gd")
const Hud := preload("res://hud3d.gd")
const MainScript := preload("res://main.gd")

# --- qualita' grafica: 0 = bassa (PC vecchi), 1 = media, 2 = alta
var QUALITY: int = Impostazioni.qualita_livelli()

const SAVE_PATH := "user://save.cfg"
# Il numero che il figlio chiama (finale segreto). Solo il nome, niente logo ne' numero vero.
const CALL_NAME := "Telefono Azzurro"

const CAM_OFF := Vector3(0.0, 7.4, 4.7)
const CAM_FOV := 48.0
const CELL := 0.2
const GRID := Vector2i(70, 55)

# --- taratura della difficolta' (vedi PASSAGGIO_CONSEGNE.md: provata con il bot)
const ME_R := 0.24
const MOM_R := 0.26
const WALK := 3.2
const SPRINT := 4.8
const STAMINA_DRAIN := 30.0       # fiato consumato al secondo mentre scatti...
const STAMINA_REGEN := 15.0       # ...e recuperato quando non scatti
const STAMINA_LOCK := 35.0        # a fiato finito non scatti finche' non torna a questo valore
const HEARTS := 3
const STUN := 0.4
const INVULN := 1.3
const GRAB_FREE := 2.0             # dopo una presa: secondi in cui non ti puo' riprendere ne' colpire
const MOM_SPEED0 := 2.9          # velocita' della mamma (calma)...
const MOM_SPEED_ANGER := 0.6      # ...in piu' quando la rabbia e' al massimo
const MOM_SPEED_TIRED := 0.55     # ...in meno quando e' quasi stremata
const MOM_SEARCH := 2.5           # quando cerca nei nascondigli
const FAT_RUN := 1.2              # stanchezza al secondo mentre corre (era 1.7: si resiste ~40% in piu')
const FAT_WALK := 0.4             # ...mentre cammina cercandoti
const FAT_THROW := 1.15           # ...per ogni ciabatta tirata
const FAT_GOOD := 1.8             # ...per ogni risposta giusta (si commuove e si ferma)
const REST_FROM := 50.0           # da qui in poi ogni tanto deve fermarsi a riprendere fiato
const THROW_MIN := 2.2
const THROW_MAX := 8.5
const THROW_CD0 := 2.5            # pausa tra un lancio e l'altro (calma / furiosa)
const THROW_CD1 := 1.5
const SLIPPER_V := 9.5
const LEAD := 0.7                 # quanto anticipa dove andrai
const AMMO := 2
const AMMO_REGEN := 4.5           # secondi per tirare fuori un'altra ciabatta dalla tasca
const GRAB_DIST := 0.62
const Q_GAP0 := 4.0               # pausa tra una domanda urlata e l'altra
const Q_GAP1 := 7.0
const Q_TIME0 := 5.5              # tempo per rispondere (calma / furiosa)
const Q_TIME1 := 4.0
const SEEN_GRACE := 0.6           # se ti ha visto entrare nel nascondiglio da meno di cosi'...
const SEEN_DIST := 9.0            # ...e da piu' vicino di cosi', sa dove sei
const CHECK_TIME := 1.3           # tempo che passa a controllare un nascondiglio
const PERFECT_GIVEUP := 3         # col nascondiglio perfetto: dopo quanti controlli si arrende
const PIN_LEN := 3                # cifre del numero da digitare (erano 4: troppo difficile)
const RING_TIME := 1.6            # squilli prima che rispondano

const BOSS_QUESTIONS := [
	{"q": "CHI HA LASCIATO IL LETTO SFATTO?!", "a": ["Lo rifaccio subito, mamma", "Il letto si rifa' da solo", "E' stato papa'"], "good": 0},
	{"q": "E I COMPITI?! LI HAI FATTI?!", "a": ["Si', tutti, guarda il quaderno", "Quali compiti?", "Li fa l'intelligenza artificiale"], "good": 0},
	{"q": "PERCHE' SCAPPI?! FERMATI SUBITO!", "a": ["Faccio sport, come dici sempre tu", "Perche' hai la ciabatta in mano!", "Non scappo, corro"], "good": 0},
	{"q": "CHI HA FINITO LA NUTELLA?!", "a": ["Domani ne compro due barattoli", "Il gatto", "Era scaduta, ti ho salvata"], "good": 0},
	{"q": "I CALZINI SPORCHI SUL DIVANO?!", "a": ["Li porto subito in lavatrice", "Sono puliti, li ho annusati", "Non sono miei"], "good": 0},
	{"q": "QUANTE VOLTE TE LO DEVO DIRE?!", "a": ["Hai ragione tu, scusa mamma", "Boh, tre? Quattro?", "Nessuna, fai da sola"], "good": 0},
	{"q": "CHI HA ROTTO IL VASO DELLA NONNA?!", "a": ["Sono stato io, scusami", "Era gia' rotto", "Era brutto comunque"], "good": 0},
	{"q": "TI SEMBRA L'ORA DI ALZARSI?!", "a": ["Da domani sveglia alle sette", "E' domenica!", "Il sonno e' salute"], "good": 0},
	{"q": "HAI DETTO UNA PAROLACCIA A TUA ZIA?!", "a": ["Le chiedo scusa subito", "Ha cominciato lei", "Era un complimento"], "good": 0},
	{"q": "E IL PIATTO NEL LAVANDINO?!", "a": ["Lo lavo appena ti calmi", "Si sta ammorbidendo", "Lo lavera' qualcuno"], "good": 0},
]
const TAUNTS := ["VIENI QUA!", "DOVE CREDI DI ANDARE?!", "TANTO TI PRENDO!", "TORNA QUI, DISGRAZIATO!", "SE TI ACCHIAPPO...!", "NON CORRERE IN CASA!"]
const HIT_LINES := ["PRESO!", "CENTRO!", "E QUESTA E' PER IL LETTO!", "MIRA DI MAMMA!"]
const GRAB_LINES := ["TI HO PRESO!", "VIENI QUA, TU!", "ADESSO FACCIAMO I CONTI!"]
const SEARCH_LINES := ["Dove ti sei cacciato?!", "Esci fuori, ti ho sentito!", "Tanto ti trovo...", "Non fare lo spiritoso!"]
const CHECK_LINES := ["Sei qui?!", "Ah-ah! ...niente.", "Vediamo qui...", "Esci, disgraziato!"]
const FOUND_LINES := ["TROVATO!", "CREDEVI DI FREGARMI?!", "TI HO VISTO ENTRARE!"]
const TIRED_LINES := ["Aspetta... fammi... respirare...", "Ahi, la schiena...", "Non ho piu' vent'anni...", "Madonna... che fiatone..."]
const HINTS := {
	"tenda": "dietro la tenda", "tavolo": "sotto il tavolo", "armadio": "nell'armadio",
	"doccia": "dietro la tenda della doccia", "letto": "sotto il letto", "panni": "sotto la montagna di panni",
}

enum S { INTRO, PLAY, ENDING, OVER }

var state: int = S.INTRO
var rng := RandomNumberGenerator.new()
var t := 0.0
var t_play := 0.0
var cam: Camera3D
var cam_focus := Vector3(4.6, 0, 8.0)
var cam_zoom := 0.0
var shake := 0.0
var hud
var ui: CanvasLayer
var info := {}
var rects: Array = []             # [{r: Rect2, h}] ostacoli
var astar := AStarGrid2D.new()

# il figlio
var me: Node3D
var me_p := Vector2(4.6, 8.0)
var me_v := Vector2.ZERO
var me_dir := Vector2(0, 1)
var stamina := 100.0
var winded := false
var hearts := HEARTS
var stun := 0.0
var invuln := 0.0
var hidden := ""                  # id del nascondiglio in cui sei, "" se fuori
var hide_t := 0.0
var me_step := 0

# la mamma
var mom: Node3D
var cine: Node = null              # cutscene d'ingresso della mamma in corso
var mom_p := Vector2(0.6, 4.9)
var mom_dir := Vector2(1, 0)
var mom_v := Vector2.ZERO
var mom_state := "start"          # start, chase, throw, grab, rest, pause, seek, check, end
var mom_t := 0.0
var mom_len := 0.0
var mom_step := 0
var path := PackedVector2Array()
var path_i := 0
var path_t := 0.0
var path_goal := Vector2.ZERO
var fatigue := 0.0
var anger := 0.0
var ammo := AMMO
var ammo_t := 0.0
var throw_cd := 2.0
var thrown := false
var aimed := false
var throw_aim := Vector2.ZERO
var rest_cd := 8.0
var seen_t := 0.0                 # secondi da quando ti ha visto l'ultima volta
var knows_spot := ""
var seek_list: Array = []
var seek_done := 0
var taunt_cd := 3.0
var slippers: Array = []          # {node, p: Vector3, v: Vector3, flying}

# telefono
var phone_state := "none"         # none (sul comodino), have, dial, ring
var pin := ""
var typed := ""
var ring_t := 0.0

# domande urlate
var waiting := false
var q_timer := 0.0
var q_limit := 5.0
var gap_timer := 6.0
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []

var end_kind := ""
var end_t := 0.0
var end_step := 0
var won := false
var over_t := 0.0

var music: AudioStreamPlayer
var voice: AudioStreamPlayer
var pant: AudioStreamPlayer
var ring: AudioStreamPlayer

# interfaccia del livello
var hearts_nodes: Array[Polygon2D] = []
var prompt: Label
var phone_box: Panel
var phone_label: Label
var pin_box: Panel
var pin_title: Label
var pin_digits: Label
var pin_hint: Label


func _ready() -> void:
	rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var vp := get_viewport()
	if QUALITY >= 2:
		vp.msaa_3d = Viewport.MSAA_4X
	elif QUALITY == 1:
		vp.msaa_3d = Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_build_environment()
	info = Casa.build(self, QUALITY)
	rects = (info["rects"] as Array).duplicate()
	# la porta di casa e' chiusa (a chiave, ovviamente)
	rects.append({"r": Rect2(-0.4, Casa.Z_NORD, 0.46, Casa.Z_SUD - Casa.Z_NORD), "h": Casa.H})
	_build_grid()
	me = Corpo.new("figlio")
	me.modello = "figlio"
	add_child(me)
	mom = Corpo.new("mamma")
	mom.modello = "mamma"
	add_child(mom)
	_place(me, me_p, me_dir)
	_place(mom, mom_p, mom_dir)
	mom.rag.set_mode("minaccia")
	_build_camera()
	hud = Hud.new()
	hud.level_title = "STANCHEZZA DELLA MAMMA"
	hud.ansia_title = "RABBIA DELLA MAMMA"
	hud.status_text = "ti urla dietro"
	hud.notice_y = 120.0
	add_child(hud)
	hud.card.visible = false
	hud.show_meter("IL TUO FIATO", Color(0.45, 0.8, 1.0))
	hud.set_meter(stamina)
	_build_ui()
	music = Forme.player(self, "musica_mamma.ogg", -9.0, true)
	voice = Forme.player(self, "", 0.0)
	pant = Forme.player(self, "fiatone.ogg", -12.0, true)
	ring = Forme.player(self, "squillo.wav", -6.0)
	music.play()
	music.volume_db = -16.0
	_refresh_bars()
	hud.show_overlay("LA MAMMA IN PERSONA", tr("Hai combinato un disastro e lei ha la ciabatta in mano.\nScappa finche' non e' stremata. Tre colpi e sei finito.\n\nWASD   corri      SHIFT   scatto      I / O / P (1 / 2 / 3)   rispondi\nE   nasconditi      T   finale segreto\n\nNascondigli: tenda, tavolo, armadio, doccia, letto...\ne forse uno che lei non controlla mai.\n\n") + _endings_text(), [["INIZIA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]])


# ------------------------------------------------------------ ambiente e camera

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, {
		"sky_top_color": Color(0.42, 0.56, 0.78), "sky_horizon_color": Color(0.84, 0.8, 0.72),
		"ground_bottom_color": Color(0.25, 0.24, 0.22), "ground_horizon_color": Color(0.62, 0.6, 0.55),
		"sky_energy_multiplier": 0.7,
	})
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.11, 0.1)
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY,
		"ambient_light_energy": 0.32,
		"reflected_light_source": Environment.REFLECTION_SOURCE_SKY,
		"tonemap_mode": Environment.TONE_MAPPER_ACES,
		"tonemap_exposure": 1.0,
		"glow_enabled": true,
		"glow_intensity": 0.4,
		"glow_strength": 0.9,
		"glow_bloom": 0.03,
		"glow_hdr_threshold": 1.25,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"adjustment_enabled": true,
		"adjustment_contrast": 1.1,
		"adjustment_saturation": 1.06,
	})
	# nebbia leggera calda (come il livello 1): da' profondita' alla casa vista dall'alto
	Forme.put(env, {"fog_enabled": true, "fog_light_color": Color(0.16, 0.13, 0.1), "fog_density": 0.012, "fog_sky_affect": 0.0})
	if QUALITY >= 1:
		Forme.put(env, {"ssao_enabled": true, "ssao_radius": 0.9, "ssao_intensity": 2.2, "ssao_power": 1.6,
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.008, "volumetric_fog_albedo": Color(1.0, 0.93, 0.84),
			"volumetric_fog_anisotropy": 0.5, "volumetric_fog_length": 24.0})
	if QUALITY >= 2:
		Forme.put(env, {"ssil_enabled": true, "ssil_radius": 2.5, "ssil_intensity": 0.9,
			"ssr_enabled": true, "ssr_max_steps": 48, "ssr_fade_in": 0.15, "ssr_fade_out": 2.0})
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# sole del pomeriggio che entra dalle finestre (la casa non ha soffitto: la vediamo dall'alto)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -28.0, 0.0)
	Forme.put(sun, {"light_color": Color(1.0, 0.9, 0.76), "light_energy": 1.15, "shadow_enabled": QUALITY >= 1,
		"shadow_blur": 1.2, "directional_shadow_max_distance": 22.0, "light_angular_distance": 0.6})
	add_child(sun)
	(func() -> void: LuciCinema.applica(self, QUALITY, 0.0)).call_deferred()


func _build_camera() -> void:
	cam = Camera3D.new()
	Forme.put(cam, {"fov": CAM_FOV, "near": 0.1, "far": 60.0, "current": true})
	add_child(cam)
	Casa.contorni(cam)          # bordini neri attorno a mobili, oggetti e personaggi
	_update_camera(1.0, true)


func _update_camera(delta: float, snap: bool = false) -> void:
	# guarda il figlio, un po' spostata verso la mamma perche' si vedano tutti e due
	var p := Vector3(me_p.x, 0, me_p.y)
	var m := Vector3(mom_p.x, 0, mom_p.y)
	var want := p + ((m - p) * 0.3).limit_length(1.8)
	if state == S.ENDING or state == S.OVER:
		want = _end_focus()
	want.x = clampf(want.x, 3.0, Casa.W - 3.0)
	want.z = clampf(want.z, 1.3, Casa.D - 2.2)
	cam_focus = want if snap else cam_focus.lerp(want, 1.0 - exp(-delta * 4.0))
	var zoom_target := 1.0 if state == S.ENDING or state == S.OVER else 0.0
	cam_zoom = lerpf(cam_zoom, zoom_target, 1.0 - exp(-delta * 1.5))
	var off := CAM_OFF * lerpf(1.0, 0.55, cam_zoom)
	shake = maxf(0.0, shake - delta * 2.5)
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 0.08
	cam.position = cam_focus + off + sh
	cam.look_at(cam_focus + Vector3(0, 0.5 * cam_zoom, 0) + sh * 0.5, Vector3.UP)


func _end_focus() -> Vector3:
	var p := Vector3(me_p.x, 0, me_p.y)
	var m := Vector3(mom_p.x, 0, mom_p.y)
	match end_kind:
		"stanca", "panni":
			return m
		"azzurro":
			return p.lerp(m, 0.25) if p.distance_to(m) < 4.0 else p
	return (p + m) * 0.5


# ------------------------------------------------------------ pianta: griglia per i percorsi della mamma

func _build_grid() -> void:
	astar.region = Rect2i(0, 0, GRID.x, GRID.y)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL * 0.5, CELL * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for x in GRID.x:
		for y in GRID.y:
			var c := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			for rr in rects:
				if (rr["r"] as Rect2).grow(MOM_R - 0.03).has_point(c):
					astar.set_point_solid(Vector2i(x, y), true)
					break


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / CELL), 0, GRID.x - 1), clampi(int(p.y / CELL), 0, GRID.y - 1))


func _free_cell(c: Vector2i) -> Vector2i:
	if not astar.is_point_solid(c):
		return c
	for r in range(1, 6):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(n) and not astar.is_point_solid(n):
					return n
	return c


# segmento contro rettangolo (Liang-Barsky)
static func seg_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	var ps := [-d.x, d.x, -d.y, d.y]
	var qs := [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y]
	for i in 4:
		var pp: float = ps[i]
		var qq: float = qs[i]
		if absf(pp) < 0.000001:
			if qq < 0.0:
				return false
		else:
			var tt := qq / pp
			if pp < 0.0:
				t0 = maxf(t0, tt)
			else:
				t1 = minf(t1, tt)
			if t0 > t1:
				return false
	return true


func clear_line(a: Vector2, b: Vector2, grow: float) -> bool:
	for rr in rects:
		if seg_rect(a, b, (rr["r"] as Rect2).grow(grow)):
			return false
	return true


# la mamma ti vede? (solo gli ostacoli alti coprono: muri, armadio, frigo...)
func sees(a: Vector2, b: Vector2) -> bool:
	for rr in rects:
		if float(rr["h"]) >= 1.3 and seg_rect(a, b, rr["r"]):
			return false
	return true


func _collide(p: Vector2, r: float) -> Vector2:
	for it in 2:
		for rr in rects:
			var rect: Rect2 = rr["r"]
			if p.x < rect.position.x - r or p.x > rect.end.x + r or p.y < rect.position.y - r or p.y > rect.end.y + r:
				continue
			var q := Vector2(clampf(p.x, rect.position.x, rect.end.x), clampf(p.y, rect.position.y, rect.end.y))
			var d := p - q
			var l := d.length()
			if l >= r:
				continue
			if l > 0.0001:
				p = q + d / l * r
			else:
				# centro dentro il rettangolo: esce dal lato piu' vicino
				var dl := p.x - rect.position.x
				var dr := rect.end.x - p.x
				var du := p.y - rect.position.y
				var dd := rect.end.y - p.y
				var mn := minf(minf(dl, dr), minf(du, dd))
				if mn == dl:
					p.x = rect.position.x - r
				elif mn == dr:
					p.x = rect.end.x + r
				elif mn == du:
					p.y = rect.position.y - r
				else:
					p.y = rect.end.y + r
	p.x = clampf(p.x, Casa.T + r, Casa.W - Casa.T - r)
	p.y = clampf(p.y, Casa.T + r, Casa.D - Casa.T - r)
	return p


func _place(c: Node3D, p: Vector2, dir: Vector2) -> void:
	c.position = Vector3(p.x, 0, p.y)
	if dir.length() > 0.01:
		c.rotation.y = atan2(dir.x, dir.y)


func _turn(c: Node3D, dir: Vector2, delta: float, rate: float) -> void:
	if dir.length() < 0.01:
		return
	var want := atan2(dir.x, dir.y)
	c.rotation.y = lerp_angle(c.rotation.y, want, 1.0 - exp(-delta * rate))


# ------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	if state == S.PLAY:
		t_play += delta
		_update_me(delta)
		_update_mom(delta)
		_update_slippers(delta)
		_update_questions(delta)
		_update_phone(delta)
		_update_prompt()
		if seen_t > 0.0 or hidden == "":
			seen_t += delta
		if sees(mom_p, me_p) and hidden == "":
			seen_t = 0.0
	elif state == S.ENDING:
		_update_slippers(delta)
		_update_ending(delta)
	elif state == S.OVER:
		over_t += delta
		_update_ending(delta)
	_update_walls(delta)
	_update_camera(delta)
	_animate_house(delta)
	_refresh_bars()
	hud.voice = voice.playing
	var danger := clampf((3.0 - me_p.distance_to(mom_p)) / 3.0, 0.0, 1.0) if state == S.PLAY and hidden == "" else 0.0
	hud.set_stress(maxf(danger * 0.7, 1.0 - float(hearts) / float(HEARTS) * 0.85 - 0.15) if state == S.PLAY else 0.0)
	if state == S.PLAY:
		music.volume_db = lerpf(music.volume_db, -9.0, minf(1.0, delta))
		music.pitch_scale = lerpf(music.pitch_scale, 1.0 + anger / 100.0 * 0.08 - fatigue / 100.0 * 0.06, minf(1.0, delta))


func _input_dir() -> Vector2:
	if has_meta("bot_move"):
		return get_meta("bot_move")
	if Pad.stick() != Vector2.ZERO:
		return Pad.stick().limit_length(1.0)
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y += 1.0
	return d.limit_length(1.0)


func _update_me(delta: float) -> void:
	stun = maxf(0.0, stun - delta)
	invuln = maxf(0.0, invuln - delta)
	# lampeggia quando e' invulnerabile
	if hidden == "":
		me.visible = invuln <= 0.0 or mom_state == "grab" or fmod(invuln, 0.16) > 0.07
	var dir := _input_dir()
	var calling := phone_state == "dial" or phone_state == "ring"
	if calling and dir.length() > 0.2:
		_hang_up("Hai riattaccato.")
		calling = false
	var frozen := stun > 0.0 or hidden != "" or calling or mom_state == "grab"
	var sprint := Input.is_key_pressed(KEY_SHIFT)
	if has_meta("bot_sprint"):
		sprint = bool(get_meta("bot_sprint"))
	var moving := dir.length() > 0.1 and not frozen
	var spd := 0.0
	if moving:
		var can_sprint := sprint and not winded and stamina > 0.0
		spd = SPRINT if can_sprint else WALK
		if can_sprint:
			stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
			if stamina <= 0.0:
				winded = true
				hud.notice("SENZA FIATO!")
		else:
			stamina = minf(100.0, stamina + STAMINA_REGEN * delta)
	else:
		stamina = minf(100.0, stamina + STAMINA_REGEN * 1.25 * delta)
	if winded and stamina >= STAMINA_LOCK:
		winded = false
	# accelera e frena in fretta ma non di colpo
	var want := dir.normalized() * spd if moving else Vector2.ZERO
	me_v = me_v.move_toward(want, delta * 30.0)
	if hidden == "":
		var np := _collide(me_p + me_v * delta, ME_R)
		me_v = (np - me_p) / maxf(delta, 0.0001)
		me_p = np
		if moving:
			me_dir = dir
		_place(me, me_p, Vector2.ZERO)
		_turn(me, me_dir, delta, 14.0)
	me.speed = me_v.length()
	var cur_mode: String = me.rag.mode
	if calling:
		me.rag.set_mode("guarda_tel" if phone_state == "dial" else "orecchio")
	elif stun > 0.0 or mom_state == "grab":
		me.rag.set_mode("colpito")
	elif cur_mode != "corsa":
		me.rag.set_mode("corsa")
	# passi
	var st := int(me.phase / PI)
	if st != me_step:
		me_step = st
		if me.speed > 0.5:
			Forme.sfx(self, "passo_%d.wav" % rng.randi_range(1, 3), -14.0 + me.run_amt * 3.0, rng.randf_range(1.05, 1.2))


# ------------------------------------------------------------ la mamma

func _mom_speed() -> float:
	return MOM_SPEED0 + MOM_SPEED_ANGER * anger / 100.0 - MOM_SPEED_TIRED * fatigue / 100.0


func _set_mom(s: String, length: float = 0.0) -> void:
	# il fiatone (in loop) suona solo mentre riprende fiato: uscendo da "rest" in QUALSIASI modo si ferma
	if s != "rest" and pant != null:
		pant.stop()
	mom_state = s
	mom_t = 0.0
	mom_len = length
	path_t = 0.0


func _update_mom(delta: float) -> void:
	if fatigue >= 100.0:
		fatigue = 100.0
		_start_ending("stanca")
		return
	mom_t += delta
	throw_cd = maxf(0.0, throw_cd - delta)
	rest_cd -= delta
	taunt_cd -= delta
	anger = maxf(0.0, anger - delta * 0.6)
	if ammo < AMMO:
		ammo_t += delta
		if ammo_t >= AMMO_REGEN:
			ammo_t = 0.0
			ammo += 1
	var dist := mom_p.distance_to(me_p)
	var spd := 0.0
	var look := me_p - mom_p
	match mom_state:
		"start":
			# sulla porta di casa con la ciabatta alzata: "VIENI QUA!"
			mom.rag.set_mode("minaccia")
			if mom_t > 1.2:
				_set_mom("chase")
		"chase":
			if hidden != "":
				_start_seek()
				return
			mom.rag.set_mode("corsa")
			spd = _mom_speed()
			_follow(me_p, spd, delta)
			look = mom_v
			if dist < GRAB_DIST and invuln <= 0.0 and stun <= 0.0:
				_grab()
				return
			var can_see := sees(mom_p + Vector2(0, 0), me_p)
			if can_see and dist > THROW_MIN and dist < THROW_MAX and throw_cd <= 0.0 and ammo > 0:
				_set_mom("throw")
				thrown = false
				aimed = false
				mom.rag.set_mode("lancia")
				mom.rag.mode_t = 0.0
				return
			if fatigue >= REST_FROM and rest_cd <= 0.0 and dist > 1.6:
				_set_mom("rest", rng.randf_range(1.8, 2.6) + fatigue / 100.0 * 0.8)
				mom.rag.set_mode("fiatone")
				_mom_line(TIRED_LINES, "preoccupata", 2)
				pant.play()
				return
			if taunt_cd <= 0.0 and not waiting:
				taunt_cd = rng.randf_range(4.0, 7.0)
				_mom_line(TAUNTS, "arrabbiata", 3)
		"throw":
			# carica (0.45 s), lancia, accompagna; intanto si ferma.
			# prende la mira a meta' carica: se scarti DOPO, la ciabatta va dove eri diretto
			if not aimed:
				throw_aim = me_p + me_v * LEAD * (dist / SLIPPER_V)
				if mom.rag.mode_t >= 0.25:
					aimed = true
			look = throw_aim - mom_p
			if not thrown and mom.rag.mode_t >= 0.47:
				thrown = true
				_throw()
			if mom.rag.mode_t >= 0.78:
				_set_mom("chase")
		"grab":
			spd = 0.0
			if mom_t >= mom_len:
				# ti lascia andare (dopo la ramanzina): resta ferma un attimo e poi hai GRAB_FREE secondi
				# in cui non ti puo' riprendere (anche se eri bloccato contro un muro)
				invuln = 1.1 + GRAB_FREE
				_set_mom("pause", 1.1)
				me_v = _escape_dir() * 4.0
				hud.notice("SCAPPA!")
				if hearts <= 0:
					_start_ending("presa")
		"rest":
			spd = 0.0
			look = me_p - mom_p
			if dist < GRAB_DIST * 0.9 and invuln <= 0.0:
				pant.stop()
				_grab()
				return
			if mom_t >= mom_len:
				pant.stop()
				rest_cd = lerpf(11.0, 6.0, clampf((fatigue - REST_FROM) / (100.0 - REST_FROM), 0.0, 1.0)) + rng.randf_range(-1.0, 1.5)
				_set_mom("chase")
		"pause":
			spd = 0.0
			mom.rag.set_mode("sconvolta" if phone_state == "ring" else "corsa")
			if mom_t >= mom_len:
				_set_mom("chase")
		"seek":
			if hidden == "":
				_set_mom("chase")
				return
			mom.rag.set_mode("corsa")
			var spot := _spot(str(seek_list[0])) if not seek_list.is_empty() else {}
			if spot.is_empty():
				_give_up()
				return
			var goal: Vector2 = spot["stand"]
			spd = MOM_SEARCH if knows_spot == "" else _mom_speed()
			_follow(goal, spd, delta)
			look = mom_v
			if mom_p.distance_to(goal) < 0.35 or (mom_p.distance_to(goal) < 0.7 and mom_v.length() < 0.2):
				_set_mom("check", CHECK_TIME if knows_spot == "" else 0.4)
				mom.rag.set_mode("minaccia")
				if knows_spot == "":
					_mom_line(CHECK_LINES, "parla", 4)
		"check":
			var spot := _spot(str(seek_list[0]))
			look = (spot["inside"] as Vector2) - mom_p
			if mom_t >= mom_len:
				if str(spot["id"]) == hidden:
					_pull_out()
					return
				seek_list.pop_front()
				seek_done += 1
				if hidden == "panni" and seek_done >= PERFECT_GIVEUP:
					_give_up()
					return
				if seek_list.is_empty():
					_give_up()
					return
				_set_mom("seek")
				if rng.randf() < 0.5:
					_mom_line(SEARCH_LINES, "arrabbiata", 3)
	# fatica: corre = stanca, cammina = un po'
	# (anche quando e' stanca e va piu' piano, inseguirti di corsa la sfianca)
	var mv := mom_v.length()
	if mv > 0.8:
		fatigue += (FAT_RUN if mom_state == "chase" or knows_spot != "" else FAT_WALK) * delta
	if spd <= 0.0:
		mom_v = mom_v.move_toward(Vector2.ZERO, delta * 20.0)
	mom.speed = mom_v.length()
	_place(mom, mom_p, Vector2.ZERO)
	_turn(mom, look, delta, 10.0)
	mom.rag.look_target = me.global_position + Vector3(0, 1.45, 0)
	# finche' ha munizioni tiene una ciabatta in mano (si vede quante gliene restano)
	mom.hand_slipper.visible = ammo > 0 and not (mom_state == "throw" and thrown)
	var st := int(mom.phase / PI)
	if st != mom_step:
		mom_step = st
		if mom.speed > 0.5:
			Forme.sfx(self, "passo_%d.wav" % rng.randi_range(1, 3), -17.0, rng.randf_range(1.3, 1.45))


# insegue un punto lungo il percorso della griglia (accorciato dove la strada e' libera)
func _follow(goal: Vector2, spd: float, delta: float) -> void:
	path_t -= delta
	if path_t <= 0.0 or goal.distance_to(path_goal) > 0.6:
		path_t = 0.25
		path_goal = goal
		var a := _free_cell(_cell(mom_p))
		var b := _free_cell(_cell(goal))
		path = astar.get_point_path(a, b)
		path_i = 0
	var target := goal
	if not clear_line(mom_p, goal, MOM_R - 0.04):
		target = goal
		if path.size() > 0:
			# il punto piu' lontano del percorso che si raggiunge in linea retta
			var best := mini(path_i, path.size() - 1)
			for i in range(path_i, mini(path.size(), path_i + 12)):
				if clear_line(mom_p, path[i], MOM_R - 0.04):
					best = i
			path_i = best
			target = path[best]
			if mom_p.distance_to(target) < 0.12 and best + 1 < path.size():
				path_i = best + 1
				target = path[path_i]
	var d := target - mom_p
	var want := d.normalized() * spd if d.length() > 0.05 else Vector2.ZERO
	mom_v = mom_v.move_toward(want, delta * 18.0)
	var np := _collide(mom_p + mom_v * delta, MOM_R)
	mom_v = (np - mom_p) / maxf(delta, 0.0001)
	mom_p = np
	if mom_v.length() > 0.1:
		mom_dir = mom_v.normalized()


func _mom_line(lines: Array, style: String, count: int) -> void:
	var txt: String = lines[rng.randi() % lines.size()]
	hud.say("MAMMA", txt)
	_say(style, count)


# Voce cartoon della mamma ("gne gne gne").
func _say(style: String, count: int) -> void:
	var st := Forme.audio("mamma_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st == null:
		return
	voice.stop()
	voice.stream = st
	voice.pitch_scale = rng.randf_range(0.98, 1.1)
	voice.play()


# direzione di fuga dopo una presa: lontano dalla mamma, ma se dietro c'e' un muro
# sceglie la direzione libera piu' vicina (cosi' non resti incastrato contro la parete)
func _escape_dir() -> Vector2:
	var away := me_p - mom_p
	if away.length() < 0.01:
		away = Vector2(1, 0)
	away = away.normalized()
	var best := away
	var best_d := -1.0
	for i in 16:
		var d := away.rotated(float(i) / 16.0 * TAU)
		var probe := _collide(me_p + d * 0.8, ME_R)
		var free := probe.distance_to(me_p)
		var score := free + d.dot(away) * 0.35
		if score > best_d:
			best_d = score
			best = d
	return best


func _grab() -> void:
	_set_mom("grab", 1.3)
	mom.rag.set_mode("minaccia")
	me_v = Vector2.ZERO
	stun = 0.0
	# mentre ti tiene per l'orecchio niente ciabatte in arrivo
	invuln = 1.3 + 1.1 + GRAB_FREE
	hearts -= 1
	shake = 1.0
	anger = maxf(0.0, anger - 20.0)
	Forme.sfx(self, "ciabattata.wav", -3.0, 0.8)
	_mom_line(GRAB_LINES, "arrabbiata", 3)
	if phone_state != "none":
		_lose_phone()
	_update_hearts()


# ------------------------------------------------------------ ciabatte

func _throw() -> void:
	ammo -= 1
	ammo_t = 0.0
	throw_cd = lerpf(THROW_CD0, THROW_CD1, anger / 100.0) + rng.randf_range(-0.2, 0.3)
	fatigue += FAT_THROW
	var hand: Vector3 = mom.hand_slipper.global_position
	var aim := throw_aim
	aim += Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2))
	var dh := aim - Vector2(hand.x, hand.z)
	var flight := maxf(0.15, dh.length() / SLIPPER_V)
	var v := Vector3(dh.x / flight, 0.0, dh.y / flight)
	# parabola: arriva all'altezza del petto (0.95 m) dopo "flight" secondi
	v.y = (0.95 - hand.y) / flight + 0.5 * 9.8 * flight
	var n: Node3D = Corpo.make_slipper()
	add_child(n)
	n.position = hand
	n.scale = Vector3.ONE * 1.15
	# ombra sul pavimento: si legge dove sta andando a cadere
	var sh := Forme.mi(self, Forme.cyl(0.11, 0.11, 0.004, 20), _shadow_mat(), Vector3(hand.x, 0.012, hand.z), Vector3.ZERO, Vector3(1.0, 1.0, 1.4), false)
	slippers.append({"node": n, "p": hand, "v": v, "flying": true, "spin": rng.randf_range(14.0, 20.0), "shadow": sh})
	while slippers.size() > 7:
		var old: Dictionary = slippers.pop_front()
		(old["node"] as Node3D).queue_free()
		(old["shadow"] as Node3D).queue_free()
	Forme.sfx(self, "lancio.wav", -6.0, rng.randf_range(0.9, 1.1))
	if rng.randf() < 0.35:
		_mom_line(TAUNTS, "arrabbiata", 3)


func _update_slippers(delta: float) -> void:
	for s in slippers:
		var n: Node3D = s["node"]
		if not s["flying"]:
			# la mamma ci passa sopra e se la riprende
			if state == S.PLAY and ammo < AMMO and Vector2(n.position.x, n.position.z).distance_to(mom_p) < 0.55:
				ammo += 1
				n.visible = false
				s["gone"] = true
			continue
		var steps := 4
		var h := delta / float(steps)
		for k in steps:
			if not s["flying"]:
				break
			var v: Vector3 = s["v"]
			v.y -= 9.8 * h
			var p: Vector3 = s["p"] + v * h
			s["v"] = v
			# colpisce il figlio?
			var flat := Vector2(p.x, p.z)
			if state == S.PLAY and hidden == "" and invuln <= 0.0 and flat.distance_to(me_p) < ME_R + 0.07 and p.y > 0.15 and p.y < 1.85:
				_hit_me(Vector2(v.x, v.z))
				s["v"] = Vector3(-v.x * 0.15, 2.0, -v.z * 0.15)
				p = s["p"]
			# contro i mobili e i muri (se piu' alti di dove vola)
			for rr in rects:
				if float(rr["h"]) > p.y and (rr["r"] as Rect2).has_point(flat):
					var back: Vector3 = s["p"]
					p = back
					# gia' rimbalzata una volta (o incastrata nel mobile): niente piu' rimbalzi, cade dritta.
					# Prima una ciabatta incastrata suonava "urto" a ogni passo (240 volte al secondo) = ronzio fisso.
					if bool(s.get("urtata", false)):
						s["v"] = Vector3(0.0, minf(v.y, 0.0), 0.0)
					else:
						s["urtata"] = true
						s["v"] = Vector3(-v.x * 0.2, minf(v.y, 0.0), -v.z * 0.2)
						Forme.sfx(self, "urto.wav", -16.0, rng.randf_range(1.3, 1.6))
					break
			if p.y <= 0.02:
				p.y = 0.02
				s["flying"] = false
				var fp := _collide(Vector2(p.x, p.z), 0.08)
				p = Vector3(fp.x, 0.02, fp.y)
				n.rotation = Vector3(0, rng.randf() * TAU, 0)
				Forme.sfx(self, "urto.wav", -18.0, 1.8)
			s["p"] = p
		n.position = s["p"]
		var shd: MeshInstance3D = s["shadow"]
		shd.visible = s["flying"]
		shd.position = Vector3(n.position.x, 0.012, n.position.z)
		shd.rotation.y = n.rotation.y
		var hgt: float = clampf(n.position.y / 1.6, 0.0, 1.0)
		shd.scale = Vector3.ONE * lerpf(1.0, 1.8, hgt) * Vector3(1.0, 1.0, 1.4)
		shd.transparency = lerpf(0.25, 0.75, hgt)
		if s["flying"]:
			n.rotation.x += delta * float(s["spin"])
			n.rotation.y += delta * 3.0
	for s in slippers.duplicate():
		if s.get("gone", false):
			(s["node"] as Node3D).queue_free()
			(s["shadow"] as Node3D).queue_free()
			slippers.erase(s)


var _shadow_m: StandardMaterial3D
func _shadow_mat() -> StandardMaterial3D:
	if _shadow_m == null:
		_shadow_m = StandardMaterial3D.new()
		Forme.put(_shadow_m, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
			"albedo_color": Color(0.05, 0.02, 0.03, 0.55)})
	return _shadow_m


func _hit_me(from_v: Vector2) -> void:
	hearts -= 1
	stun = STUN
	invuln = INVULN
	shake = 1.2
	me_v = from_v.normalized() * 2.5
	Forme.sfx(self, "ciabattata.wav", -2.0, rng.randf_range(0.95, 1.08))
	Forme.sfx(self, "ahia.wav", -6.0, 1.15)
	hud.notice("CIABATTATA!")
	if rng.randf() < 0.7:
		_mom_line(HIT_LINES, "felice", 2)
	if phone_state == "dial" or phone_state == "ring":
		_hang_up("La ciabatta ti ha fatto cadere la chiamata!")
	_update_hearts()
	if hearts <= 0:
		_start_ending("ko")


# ------------------------------------------------------------ nascondigli

func _spot(id: String) -> Dictionary:
	for h in info["hides"]:
		if str(h["id"]) == id:
			return h
	return {}


func _near_spot() -> Dictionary:
	var best := {}
	var bd := 0.7
	for h in info["hides"]:
		var d := me_p.distance_to(h["stand"])
		if d < bd:
			bd = d
			best = h
	return best


func _enter_hide(h: Dictionary) -> void:
	hidden = str(h["id"])
	hide_t = 0.0
	me.visible = false
	me_v = Vector2.ZERO
	Forme.sfx(self, "fruscio.wav", -6.0, 0.9)
	if phone_state == "dial" or phone_state == "ring":
		_hang_up("")
	# ti ha visto entrare?
	knows_spot = hidden if seen_t < SEEN_GRACE and me_p.distance_to(mom_p) < SEEN_DIST and mom_state != "start" else ""
	hud.notice(tr("NASCOSTO ") + tr(str(h["label"])).to_upper())


func _exit_hide() -> void:
	var h := _spot(hidden)
	hidden = ""
	me.visible = true
	me_p = _collide(h["stand"], ME_R)
	_place(me, me_p, Vector2.ZERO)
	Forme.sfx(self, "fruscio.wav", -6.0, 1.1)
	if mom_state in ["seek", "check"]:
		_set_mom("chase")


func _start_seek() -> void:
	seek_done = 0
	if knows_spot != "":
		seek_list = [knows_spot]
		_set_mom("seek")
		_mom_line(FOUND_LINES, "arrabbiata", 3)
		return
	# controlla i nascondigli "normali" in ordine sparso (la montagna di panni non la guarda MAI)
	seek_list = []
	for h in info["hides"]:
		if not h["perfect"]:
			seek_list.append(h["id"])
	seek_list.shuffle()
	# prima i nascondigli della stanza in cui l'ha perso di vista
	var here := Casa.room_at(mom_p)
	seek_list.sort_custom(func(a, b): return Casa.room_at(_spot(a)["stand"]) == here and Casa.room_at(_spot(b)["stand"]) != here)
	_set_mom("seek")
	_mom_line(SEARCH_LINES, "arrabbiata", 3)


func _pull_out() -> void:
	var h := _spot(hidden)
	hidden = ""
	me.visible = true
	me_p = _collide(h["stand"], ME_R)
	_place(me, me_p, mom_p - me_p)
	knows_spot = ""
	_mom_line(FOUND_LINES, "arrabbiata", 3)
	_grab()


func _give_up() -> void:
	if hidden == "panni":
		_start_ending("panni")
		return
	# non ti trova (non dovrebbe succedere): ricomincia a cercare da capo
	_start_seek()


# ------------------------------------------------------------ il telefono (finale segreto)

func _update_phone(delta: float) -> void:
	var ph: Dictionary = info["phone"]
	var led: Node3D = ph["led"]
	var light: OmniLight3D = ph["light"]
	var blink := phone_state == "none" and fmod(t, 1.6) < 0.25
	led.visible = phone_state == "none"
	light.light_energy = 0.9 if blink else 0.0
	# protezione: lo squillo suona SOLO mentre la chiamata squilla, il fiatone solo mentre la mamma riprende fiato
	if phone_state != "ring" and ring.playing:
		ring.stop()
	if state == S.PLAY and mom_state != "rest" and pant.playing:
		pant.stop()
	if phone_state == "ring":
		ring_t += delta
		pin_digits.text = tr("Squilla") + ".".repeat(1 + int(ring_t * 2.0) % 3)
		if ring_t >= RING_TIME:
			ring.stop()
			_start_ending("azzurro")
	if phone_state == "have" or phone_state == "dial":
		phone_label.text = tr("TELEFONO DELLA MAMMA\nT  chiama ") + tr(CALL_NAME) if phone_state == "have" else tr("TELEFONO DELLA MAMMA\nmuoviti per riattaccare")
	phone_box.visible = phone_state != "none"


func _take_phone() -> void:
	phone_state = "have"
	(info["phone"] as Dictionary)["taken"] = true
	Forme.sfx(self, "cassetto.wav", -4.0)
	hud.notice("HAI IL TELEFONO DELLA MAMMA!")
	anger = minf(100.0, anger + 15.0)
	if mom_state != "start":
		hud.say("MAMMA", "IL MIO TELEFONO?! POSALO SUBITO!")
		_say("scioccata", 2)


func _start_call() -> void:
	phone_state = "dial"
	typed = ""
	pin = ""
	for i in PIN_LEN:
		pin += str(rng.randi_range(0, 9))
	pin_box.visible = true
	_refresh_pin()
	me_v = Vector2.ZERO


func _digit(d: int) -> void:
	if phone_state != "dial":
		return
	var want := int(pin[typed.length()])
	if d == want:
		typed += str(d)
		Forme.sfx(self, "tasto.wav", -13.0, 1.0 + d * 0.03)
		if typed.length() >= pin.length():
			phone_state = "ring"
			ring_t = 0.0
			pin_title.text = tr("CHIAMATA A ") + tr(CALL_NAME).to_upper()
			pin_hint.text = "Resisti! Non muoverti..."
			ring.play()
			# la mamma resta di sasso mentre squilla: niente ciabattate finche' non rispondono
			_set_mom("pause", RING_TIME + 1.0)
			mom.rag.set_mode("sconvolta")
			invuln = maxf(invuln, RING_TIME + 1.0)
			hud.say("MAMMA", "...CHI STAI CHIAMANDO?! METTI GIU' QUEL TELEFONO!")
			_say("scioccata", 2)
			return
	else:
		Forme.sfx(self, "sbagliato.wav", -9.0)
		hud.notice("NUMERO SBAGLIATO!")
		typed = ""
		pin = ""
		for i in PIN_LEN:
			pin += str(rng.randi_range(0, 9))
	_refresh_pin()


func _refresh_pin() -> void:
	pin_title.text = tr("CHIAMA ") + tr(CALL_NAME).to_upper()
	var s := ""
	for i in pin.length():
		s += ("[" + pin[i] + "]" if i >= typed.length() else " " + pin[i] + " ") + " "
	pin_digits.text = s
	pin_hint.text = "Digita il codice con i tasti numerici"


func _hang_up(msg: String) -> void:
	if phone_state == "dial" or phone_state == "ring":
		phone_state = "have"
	ring.stop()
	pin_box.visible = false
	if msg != "":
		hud.notice(msg)


func _lose_phone() -> void:
	_hang_up("")
	phone_state = "none"
	(info["phone"] as Dictionary)["taken"] = false
	hud.say("MAMMA", "E QUESTO LO RIPRENDO IO!")


# ------------------------------------------------------------ domande urlate (I / O / P)

func _update_questions(delta: float) -> void:
	if mom_state == "start":
		return
	if waiting:
		q_timer -= delta
		hud.set_answer_timer(q_timer / q_limit)
		if q_timer <= 0.0:
			waiting = false
			_mom_reacts(false, true, -1)
	else:
		gap_timer -= delta
		if gap_timer <= 0.0 and mom_state != "grab":
			_ask()


func _ask() -> void:
	if deck.is_empty():
		deck = BOSS_QUESTIONS.duplicate()
		deck.append_array(BOSS_QUESTIONS)
		deck.append_array(MainScript.QUESTIONS)
		deck.shuffle()
	cur_q = deck.pop_back()
	order = [0, 1, 2]
	order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(cur_q["a"][order[i]])
	hud.card.visible = true
	hud.show_question(str(cur_q["q"]), answers)
	hud.set_mood("arrabbiata" if anger > 50.0 else "preoccupata")
	q_limit = lerpf(Q_TIME0, Q_TIME1, anger / 100.0)
	q_timer = q_limit
	waiting = true
	_say("arrabbiata" if anger > 40.0 else "parla", 3 if anger > 40.0 else 4)


func _answer(slot: int) -> void:
	if not waiting:
		return
	waiting = false
	_mom_reacts(int(order[slot]) == int(cur_q["good"]), false, slot)


func _mom_reacts(good: bool, timeout: bool, slot: int) -> void:
	hud.mark_answer(slot, good)
	if good:
		anger = maxf(0.0, anger - 12.0)
		fatigue += FAT_GOOD
		hud.set_mood("felice")
		Forme.sfx(self, "giusto.wav", -9.0)
		_say("felice", 2)
		hud.react(MainScript.GOOD_REACTIONS[rng.randi() % MainScript.GOOD_REACTIONS.size()], true)
		# si commuove un attimo e si ferma
		if mom_state == "chase":
			_set_mom("pause", 0.7)
	else:
		anger = minf(100.0, anger + (25.0 if timeout else 20.0))
		hud.set_mood("arrabbiata" if not timeout else "scioccata")
		Forme.sfx(self, "sbagliato.wav", -9.0)
		_say("scioccata" if timeout else "arrabbiata", 2 if timeout else 3)
		hud.react("E NON MI RISPONDI PURE?!" if timeout else MainScript.BAD_REACTIONS[rng.randi() % MainScript.BAD_REACTIONS.size()], false)
		# ancora piu' arrabbiata: la prossima ciabatta parte subito
		throw_cd = minf(throw_cd, 0.3)
	gap_timer = rng.randf_range(Q_GAP0, Q_GAP1)
	get_tree().create_timer(0.8, false).timeout.connect(_after_answer)


func _after_answer() -> void:
	if not waiting:
		hud.clear_question()
		hud.card.visible = false


# ------------------------------------------------------------ casa: muri che si abbassano, TV, ecc.

func _update_walls(delta: float) -> void:
	var targets: Array[Vector3] = []
	if hidden == "" or state != S.PLAY:
		targets.append(Vector3(me_p.x, 0.3, me_p.y))
		targets.append(Vector3(me_p.x, 1.5, me_p.y))
	targets.append(Vector3(mom_p.x, 0.3, mom_p.y))
	targets.append(Vector3(mom_p.x, 1.5, mom_p.y))
	var cp := cam.global_position
	for w in info["walls"]:
		var node: Node3D = w["node"]
		var want := 1.0 if w["always"] else 0.0
		if not w["always"]:
			for tp in targets:
				for side in [-0.35, 0.0, 0.35]:
					var p: Vector3 = tp + Vector3(side, 0, 0)
					if _ray_hits_wall(cp, p, w):
						want = 1.0
						break
				if want > 0.5:
					break
		var cur: float = w["cur"]
		cur = move_toward(cur, want, delta * (3.5 if want > cur else 2.0))
		w["cur"] = cur
		node.position.y = -(Casa.H - Casa.STUB) * smoothstep(0.0, 1.0, cur)


func _ray_hits_wall(a: Vector3, b: Vector3, w: Dictionary) -> bool:
	var horiz: bool = w["horiz"]
	var c: float = w["c"]
	var ca := a.z if horiz else a.x
	var cb := b.z if horiz else b.x
	if (ca - c) * (cb - c) >= 0.0:
		return false
	var f := (c - ca) / (cb - ca)
	var hit := a.lerp(b, f)
	if hit.y > Casa.H + 0.05:
		return false
	var along := hit.x if horiz else hit.z
	return along > float(w["a0"]) - 0.1 and along < float(w["a1"]) + 0.1


func _animate_house(_delta: float) -> void:
	var tvl: OmniLight3D = info.get("tv_light")
	if tvl != null:
		tvl.light_energy = 0.3 + 0.12 * sin(t * 7.0) * sin(t * 2.3 + 1.0) + (0.15 if fmod(t, 3.7) < 0.1 else 0.0)


# ------------------------------------------------------------ interfaccia

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 4
	add_child(ui)
	# cuori
	var hp := Panel.new()
	hp.position = Vector2(24, 194)
	hp.size = Vector2(340, 64)
	hp.add_theme_stylebox_override("panel", _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	ui.add_child(hp)
	var lab := _label(hp, "VITE", Vector2(18, 10), Vector2(120, 24), 15, Color(1, 1, 1, 0.75))
	lab.position = Vector2(18, 20)
	var shape := PackedVector2Array()
	for i in 40:
		var a := float(i) / 40.0 * TAU
		shape.append(Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * 1.15)
	for i in HEARTS:
		var shadow := Polygon2D.new()
		shadow.polygon = shape
		shadow.color = Color(0, 0, 0, 0.35)
		shadow.position = Vector2(120 + i * 52 + 2, 34)
		hp.add_child(shadow)
		var hrt := Polygon2D.new()
		hrt.polygon = shape
		hrt.position = Vector2(120 + i * 52, 32)
		hp.add_child(hrt)
		hearts_nodes.append(hrt)
	_update_hearts()
	# telefono in mano
	phone_box = Panel.new()
	phone_box.position = Vector2(24, 270)
	phone_box.size = Vector2(340, 70)
	phone_box.add_theme_stylebox_override("panel", _style(Color(0.08, 0.16, 0.32, 0.8), 16, Color(0.45, 0.7, 1.0, 0.6), 2))
	ui.add_child(phone_box)
	var ic := Panel.new()
	ic.position = Vector2(16, 10)
	ic.size = Vector2(28, 50)
	ic.add_theme_stylebox_override("panel", _style(Color(0.1, 0.1, 0.12), 6, Color(0.8, 0.85, 0.95), 2))
	phone_box.add_child(ic)
	var scr := ColorRect.new()
	scr.position = Vector2(5, 7)
	scr.size = Vector2(18, 32)
	scr.color = Color(0.35, 0.65, 1.0)
	ic.add_child(scr)
	phone_label = _label(phone_box, "", Vector2(58, 8), Vector2(270, 56), 16, Color(0.85, 0.92, 1.0))
	phone_box.visible = false
	# riquadro della chiamata
	pin_box = Panel.new()
	pin_box.position = Vector2(640 - 210, 470)
	pin_box.size = Vector2(420, 150)
	pin_box.add_theme_stylebox_override("panel", _style(Color(0.05, 0.1, 0.2, 0.9), 22, Color(0.45, 0.7, 1.0, 0.8), 2))
	ui.add_child(pin_box)
	pin_title = _label(pin_box, "", Vector2(10, 12), Vector2(400, 30), 19, Color(0.7, 0.85, 1.0))
	pin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin_digits = _label(pin_box, "", Vector2(10, 46), Vector2(400, 50), 38, Color.WHITE)
	pin_digits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin_hint = _label(pin_box, "", Vector2(10, 108), Vector2(400, 26), 15, Color(1, 1, 1, 0.65))
	pin_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin_box.visible = false
	# suggerimento dell'azione (E)
	prompt = _label(ui, "", Vector2(340, 640), Vector2(600, 40), 22, Color(1, 0.95, 0.8))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_constant_override("outline_size", 8)
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))


func _style(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	return s


func _label(parent: Node, txt: String, pos: Vector2, size: Vector2, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _update_hearts() -> void:
	for i in hearts_nodes.size():
		hearts_nodes[i].color = Color(0.95, 0.2, 0.3) if i < hearts else Color(0.3, 0.3, 0.34, 0.8)


func _update_prompt() -> void:
	var txt := ""
	if hidden != "":
		txt = "E   esci dal nascondiglio"
	elif phone_state == "none" and me_p.distance_to((info["phone"] as Dictionary)["pos"]) < 0.75:
		txt = "T   finale segreto"
	else:
		var h := _near_spot()
		if not h.is_empty():
			txt = tr("E   nasconditi ") + tr(str(h["label"]))
	prompt.text = txt


func _refresh_bars() -> void:
	hud.set_time(fatigue, 100.0)
	hud.time_label.text = "%d%%" % int(fatigue)
	hud.set_ansia(anger)
	hud.set_meter(stamina)
	hud.meter_fill.bg_color = Color(0.45, 0.8, 1.0) if not winded else Color(0.55, 0.55, 0.6)


# ------------------------------------------------------------ finali

func _start_ending(kind: String) -> void:
	if state != S.PLAY:
		return
	state = S.ENDING
	end_kind = kind
	end_t = 0.0
	end_step = 0
	waiting = false
	hud.clear_question()
	hud.card.visible = false
	prompt.text = ""
	pin_box.visible = false
	ring.stop()
	pant.stop()
	me_v = Vector2.ZERO
	me.speed = 0.0
	mom.speed = 0.0
	mom_v = Vector2.ZERO
	Pausa.stop()


func _update_ending(delta: float) -> void:
	end_t += delta
	mom.speed = 0.0
	me.speed = 0.0
	mom.rag.look_target = me.global_position + Vector3(0, 1.45, 0)
	me.rag.look_target = mom.global_position + Vector3(0, 1.4, 0)
	match end_kind:
		"stanca":
			_turn(mom, me_p - mom_p, delta, 4.0)
			if end_step == 0:
				end_step = 1
				mom.rag.set_mode("fiatone")
				pant.play()
				music.stop()
				hud.say("MAMMA", "Basta... non ce la faccio piu'...")
				_say("preoccupata", 2)
			if end_t > 1.6:
				mom.sit = minf(1.0, mom.sit + delta * 1.2)
				mom.rag.set_mode("seduta_terra" if end_t < 3.6 else "abbraccia")
			if end_step == 1 and end_t > 3.6:
				end_step = 2
				pant.stop()
				hud.say("MAMMA", "Vieni qua, va'... ti voglio bene lo stesso.")
				_say("felice", 2)
			if end_step == 2 and end_t > 6.0:
				end_step = 3
				_finish(true, "FINALE: LA MAMMA SI ARRENDE", "La mamma e' stremata e si siede per terra.\n\"Vieni qua, va'... Pero' il letto lo rifai.\"")
		"panni":
			if end_step == 0:
				end_step = 1
				mom.rag.set_mode("fiatone")
				music.stop()
				hud.say("MAMMA", "Ma dove si e' cacciato?! E' sparito...")
				_say("preoccupata", 2)
			if end_step == 1 and end_t > 2.6:
				end_step = 2
				mom.sit = 0.0
				mom.rag.set_mode("sconvolta")
				hud.say("MAMMA", "Va bene, HAI VINTO! Esci fuori, non ti faccio niente!")
				_say("scioccata", 2)
			if end_step == 2 and end_t > 5.2:
				end_step = 3
				_save_ending("panni")
				_finish(true, "FINALE SEGRETO: I PANNI DA STIRARE", "L'unico posto della casa che la mamma non guarda mai:\nla montagna di panni da stirare.\nCi sei rimasto sotto fino a sera. Profumavi di ammorbidente.")
		"azzurro":
			if end_step == 0:
				end_step = 1
				music.stop()
				me.rag.set_mode("orecchio")
				hud.say("TELEFONO", tr("Pronto, ") + tr(CALL_NAME) + tr("... dimmi pure, ti ascoltiamo."), Color(0.7, 0.85, 1.0))
			if end_step == 1 and end_t > 2.4:
				end_step = 2
				mom.rag.set_mode("sconvolta")
				_turn(mom, me_p - mom_p, 1.0, 50.0)
				hud.say("MAMMA", "...MA CHI HAI CHIAMATO?! Metti giu', metti giu'! Facciamo pace!")
				_say("scioccata", 2)
			if end_step == 2 and end_t > 5.4:
				end_step = 3
				_save_ending("azzurro")
				_finish(true, tr("FINALE SEGRETO: ") + tr(CALL_NAME).to_upper(), tr("Hai chiamato ") + tr(CALL_NAME) + tr(".\nLa mamma ha posato la ciabatta e ti ha fatto la pasta al forno.\n(Mai vista cosi' gentile.)"))
		"presa", "ko":
			if end_step == 0:
				end_step = 1
				music.stop()
				me.rag.set_mode("colpito")
				mom.rag.set_mode("minaccia")
				hud.say("MAMMA", "ADESSO FILA IN CAMERA TUA! E SENZA TELEFONO!" if end_kind == "presa" else "COSI' IMPARI! TUTTI I GIORNI LA STESSA STORIA!")
				_say("arrabbiata", 3)
			if end_step == 1 and end_t > 2.6:
				end_step = 2
				_finish(false, "GAME OVER", "La mamma ti ha preso per un orecchio." if end_kind == "presa" else "Tre ciabattate in pieno. La mamma ha una mira infallibile.")


func _finish(win: bool, title: String, msg: String) -> void:
	state = S.OVER
	over_t = 0.0
	won = win
	Forme.sfx(self, "vittoria.wav" if win else "trombone_triste.wav", -2.0)
	if win:
		if end_kind == "stanca":
			_save_ending("stanca")
		_save_progress(6, -1)
		hud.show_overlay(tr(title), tr(msg) + "\n\n" + _endings_text() + tr("\n(R per rigiocare e cercare gli altri finali)"), [["LIVELLO SUCCESSIVO", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "win")
	else:
		hud.show_overlay(title, msg, [["RIPROVA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "lose")


func _endings_text() -> String:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var n := 0
	for k in ["stanca", "azzurro", "panni"]:
		if bool(cfg.get_value("finali5", k, false)):
			n += 1
	return tr("Finali trovati: %d / 3") % n


func _save_ending(kind: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("finali5", kind, true)
	cfg.save(SAVE_PATH)
	Obiettivi.finale5(kind)


func _save_progress(unlock: int, open_level: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var u := int(cfg.get_value("progress", "unlocked", 1))
	cfg.set_value("progress", "unlocked", maxi(u, unlock))
	cfg.set_value("flow", "open", open_level)
	cfg.save(SAVE_PATH)


func _exit_tree() -> void:
	Pausa.stop()


func _go_menu(open_level: int) -> void:
	_save_progress(1, open_level)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://main.tscn" if open_level >= 0 else "res://home3d.tscn")


# cutscene d'ingresso (boss_cutscene.gd): dopo INIZIA la camera scende in casa davanti alla mamma,
# lei alza la ciabatta e urla, il nome sbatte sullo schermo. Poi si gioca.
func start_play() -> void:
	if cine != null:
		return
	hud.hide_overlay()
	Forme.sfx(self, "click.wav", -6.0)
	# si gira verso il figlio: la camera le va davanti, dalla parte di lui
	mom_dir = (me_p - mom_p).normalized()
	_place(mom, mom_p, mom_dir)
	var c := BossCutscene.new()
	c.boss = mom
	c.from_cam = cam
	c.altezza = 1.65
	c.quota = 1.6
	c.fronte = true
	c.nascondi = [hud, ui]
	c.nome = "LA MAMMA"
	c.titolo = "Ciabatta di pile. Zero pieta'."
	c.battuta = "«Conto fino a tre. UNO...»"
	c.colore = Color(1.0, 0.5, 0.72)
	c.suono = "mamma_arrabbiata_1.wav"
	c.suono_db = 0.0
	c.on_roar = func() -> void: mom.rag.set_mode("minaccia")
	c.on_done = _dopo_cutscene
	cine = c
	add_child(c)


func _dopo_cutscene() -> void:
	cine = null
	state = S.PLAY
	Pausa.start()
	hud.say("MAMMA", "VIENI QUA SUBITO!")
	_say("arrabbiata", 3)
	gap_timer = 5.0
	throw_cd = 2.2
	rest_cd = 9.0
	_set_mom("start")


func _unhandled_input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	if ev == null or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if k == KEY_ESCAPE:
		_go_menu(-1)
		return
	var enter := k == KEY_ENTER or k == KEY_KP_ENTER
	if state == S.INTRO and enter:
		start_play()
	elif state == S.PLAY:
		match k:
			KEY_I, KEY_1, KEY_KP_1:
				_answer(0)
			KEY_O, KEY_2, KEY_KP_2:
				_answer(1)
			KEY_P, KEY_3, KEY_KP_3:
				_answer(2)
			KEY_E:
				press_e()
			KEY_T:
				if phone_state == "none" and hidden == "" and stun <= 0.0 and mom_state != "grab" \
						and me_p.distance_to((info["phone"] as Dictionary)["pos"]) < 0.75:
					_take_phone()
				elif phone_state == "have" and hidden == "" and stun <= 0.0 and mom_state != "grab":
					_start_call()
				elif phone_state == "dial" or phone_state == "ring":
					_hang_up("Hai riattaccato.")
		if k >= KEY_0 and k <= KEY_9:
			_digit(k - KEY_0)
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			_digit(k - KEY_KP_0)
	elif state == S.OVER and over_t > 0.6:
		if enter:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			if won:
				get_tree().change_scene_to_file("res://funambolo3d.tscn")
			else:
				get_tree().reload_current_scene()
		elif k == KEY_R and won:
			get_tree().reload_current_scene()


# E: nasconditi / esci / prendi il telefono (pubblica anche per il bot)
func press_e() -> void:
	if state != S.PLAY or stun > 0.0 or mom_state == "grab":
		return
	if hidden != "":
		_exit_hide()
		return
	if phone_state == "none" and me_p.distance_to((info["phone"] as Dictionary)["pos"]) < 0.75:
		_take_phone()
		return
	var h := _near_spot()
	if not h.is_empty():
		_enter_hide(h)
