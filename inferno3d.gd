extends "res://livello_base.gd"
# LIVELLO 13: LA DIVINA CHIAMATA - I. INFERNO
# Prima parte della commedia (13 Inferno, 14 Purgatorio, 15 Paradiso). La mamma, come Beatrice, ti aspetta
# in cima al Paradiso: per arrivarci devi prima cadere fino in fondo all'Inferno. Ti guida Nonno Virgilio.
# Cadi a testa in giu' nell'imbuto dell'Inferno; vedi la sezione del pozzo e ti sposti dentro:
#   W A S D (o frecce / levetta)   sposti il corpo mentre cadi
#   I / O / P                      rispondi alla mamma (prende anche all'Inferno: ha un operatore suo)
# Ogni girone ha la sua pena (il contrappasso) per chi ha trattato male la mamma al telefono.
# Raccogli i LUMINI: nel Purgatorio ognuno ti suggerisce una risposta. Le BRUCIATURE piene = game over.

const Commedia := preload("res://commedia.gd")

const PLANE_Y := -1.2           # dove sta il tuo corpo: gli ostacoli ti colpiscono quando passano di qui
const R_MAX := 2.35             # quanto puoi allontanarti dal centro del pozzo
const R_TUNNEL := 3.7
const SEG_H := 12.0
const SEG_N := 8
const SPAWN_Y := -78.0
const MOVE := 5.2
const HIT_BURN := 22.0
const WALL_BURN := 14.0

# i gironi: [inizio (secondi), nome, cosa dice Virgilio]
const GIRONI := [
	[0.0, "I GIRONE - IL LIMBO", "Qui stanno quelli che non rispondevano mai. Ora i telefoni sono grandi come case. E squillano."],
	[14.0, "II GIRONE - LA BUFERA", "Quelli che uscivano la sera invece di richiamare. Il vento li sbatte di qua e di la'. Tieniti!"],
	[28.0, "III GIRONE - I GOLOSI", "Quelli che lasciavano il piatto a meta'. Ora piovono polpette. Per l'eternita'."],
	[42.0, "IV GIRONE - IL VISUALIZZATO", "Quelli che lasciavano la mamma con le due spunte blu. Le spunte ora girano. E tagliano."],
	[56.0, "V GIRONE - I BUGIARDI", "Quelli che dicevano \"sto arrivando\" ed erano ancora a letto. Le porte qui sono strette. Mira al buco!"],
]
const VIRGILIO_EXTRA := [
	"Figliolo, io sono morto nel 1987 e tua nonna mi chiama ancora.",
	"Non guardare in basso. Cioe', guarda in basso: stai cadendo li'.",
	"Tua madre, lassu', ha gia' chiamato tre volte il Paradiso per sapere se hai mangiato.",
	"Questo posto e' come il condominio di tua zia. Ma fa piu' fresco.",
]


class Lumini extends Control:
	var n := 0
	var flash := 0.0
	var font: Font
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta * 2.0)
		queue_redraw()

	func _draw() -> void:
		var p := Vector2(30, 205)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.02, 0.0, 0.75)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(1.0, 0.65, 0.2, 0.6 + flash * 0.4)
		sb.set_border_width_all(2)
		draw_style_box(sb, Rect2(p, Vector2(190, 56)))
		# la fiammella
		var c := p + Vector2(30, 30)
		var s := 1.0 + 0.08 * sin(t * 9.0) + flash * 0.4
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -20) * s, c + Vector2(11, 2) * s, c + Vector2(0, 12) * s, c + Vector2(-11, 2) * s]), Color(1.0, 0.55, 0.1))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9) * s, c + Vector2(6, 4) * s, c + Vector2(0, 10) * s, c + Vector2(-6, 4) * s]), Color(1.0, 0.95, 0.55))
		draw_string(font, p + Vector2(56, 37), tr("LUMINI  x %d") % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.9, 0.6))


var cam: Camera3D
var ui: Lumini
var segs: Array[Node3D] = []
var embers: Array[MeshInstance3D] = []
var obs: Array = []                     # {"n": Node3D, "kind": String, "y": float, ...}
var arms: Node3D
var lucifero: Node3D
var hole_shader: Shader
var env: Environment

var pos := Vector2.ZERO                 # posizione nel pozzo (x, z)
var vel := Vector2.ZERO
var wind := Vector2.ZERO
var wind_t := 0.0
var wind_cool := 3.0
var burn := 0.0
var lumini := 0
var spawn_t := 1.5
var lume_t := 1.0
var girone := -1
var hurt := 0.0
var fall_speed := 22.0
var ending_t := -1.0
var virgilio_t := 9.0
var sbagli := 0
var sizzle: AudioStreamPlayer


func _init() -> void:
	level_num = 13
	level_name = "INFERNO"
	level_time = 70.0
	next_scene = "res://purgatorio3d.tscn"
	music_file = "musica_inferno.ogg"
	music_db = -13.0
	q_slow = 5.6
	q_fast = 3.6
	gap_min = 1.8
	gap_max = 3.0
	intro_text = "Nel mezzo del cammin di nostra vita, la mamma ti chiamo'.\nE tu non rispondesti.\n\nOra lei ti aspetta in cima al Paradiso, come Beatrice.\nMa prima si scende. Fino in fondo. Ti guida Nonno Virgilio.\n\nW A S D    ti sposti mentre cadi (schiva le pene dei gironi)\nI / O / P    rispondi alla mamma\nRaccogli i LUMINI: nel Purgatorio ti aiuteranno.\n\nArriva vivo fino a Lucifero (70 secondi)."
	win_text = "Sei passato in mezzo a Lucifero\ne sei uscito dall'altra parte della Terra.\nVirgilio: \"Lui ha detto che salutava tua madre.\nSi conoscono. Non chiedere.\""
	ansia_lose_text = "La mamma e' scesa all'Inferno a prenderti.\nCon la ciabatta.\nAnche Lucifero si e' nascosto."
	mom_questions = [
		{"q": "Dove sei? Si sente un caldo da qui!", "a": ["In un posto caldo, mamma. Tranquilla.", "All'Inferno", "In sauna con gli amici"], "good": 0},
		{"q": "Ti sei messo la maglietta della salute?", "a": ["Sì mamma, anche qui", "Mamma, è l'Inferno", "Sto bruciando, non serve"], "good": 0},
		{"q": "Chi è quel signore che parla? Ti fai accompagnare dagli sconosciuti?", "a": ["È il nonno di un amico, mamma", "È Virgilio, un poeta morto", "Non lo so, mi ha preso per mano"], "good": 0},
		{"q": "Hai mangiato? Lì sotto si mangia?", "a": ["Ho mangiato prima di cadere", "Piovono polpette, mamma", "No"], "good": 0},
		{"q": "Perché urli? Cos'è questo rumore?", "a": ["È la TV, mamma", "Sto cadendo in un pozzo infinito", "Stanno torturando uno"], "good": 0},
		{"q": "Ti ho visto online e non mi hai risposto. Spiegami.", "a": ["Ti stavo per chiamare io", "Ero impegnato a cadere", "Non ero io, era il telefono"], "good": 0},
		{"q": "A che ora torni? Così butto la pasta.", "a": ["Tra un'oretta, mamma", "Dipende da quanto è profondo", "Mai, probabilmente"], "good": 0},
		{"q": "Lo sai che la zia Carmela è in Paradiso? Almeno lei.", "a": ["Bene, la saluto quando arrivo", "Ne dubito fortemente", "Qui sotto c'è il suo gatto"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	env = make_env({"ambient_light_energy": 0.5, "tonemap_exposure": 1.0, "glow_intensity": 1.1, "glow_bloom": 0.15, "glow_hdr_threshold": 0.9,
		"fog_enabled": true, "fog_light_color": Color(0.25, 0.045, 0.0), "fog_density": 0.016, "fog_sky_affect": 1.0,
		"adjustment_saturation": 1.05, "adjustment_contrast": 1.12, "background_mode": Environment.BG_COLOR, "background_color": Color(0.12, 0.01, 0.0)}, {
		"sky_top_color": Color(0.3, 0.03, 0.0), "sky_horizon_color": Color(0.5, 0.1, 0.0), "ground_bottom_color": Color(0.2, 0.02, 0.0),
		"ground_horizon_color": Color(0.5, 0.1, 0.0)})
	hole_shader = Shader.new()
	hole_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec2 buco = vec2(0.0, 0.0);
uniform float raggio = 1.0;
uniform float bordo = 3.7;
uniform sampler2D roccia : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float d = distance(p, buco);
	if (d < raggio || length(p) > bordo) discard;
	float e = smoothstep(raggio + 0.25, raggio, d);
	vec3 r = texture(roccia, p * 0.35).rgb * vec3(0.55, 0.32, 0.25);
	ALBEDO = mix(r, vec3(1.0, 0.45, 0.05), e);
	EMISSION = vec3(1.0, 0.35, 0.02) * e * 4.0;
	ROUGHNESS = 0.9;
}
"""
	# roccia vulcanica scura e ruvida: la luce rossa viene dalle braci e dalla lava, non dalla roccia stessa
	var rock := Forme.mat("roccia_inferno", "roccia", {"albedo_color": Color(0.5, 0.36, 0.31), "uv1_triplanar": true, "uv1_scale": Vector3(0.35, 0.35, 0.35),
		"cull_mode": BaseMaterial3D.CULL_FRONT, "emission_enabled": true, "emission": Color(0.25, 0.04, 0.0), "emission_energy_multiplier": 0.22,
		"normal_scale": 1.6, "roughness": 0.85})
	var lava := Forme.mat("lava_anello", "", {"albedo_color": Color(1.0, 0.4, 0.05), "emission_enabled": true, "emission": Color(1.0, 0.35, 0.03),
		"emission_energy_multiplier": 4.0, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	var ledge := Forme.mat("cornice_inferno", "roccia", {"albedo_color": Color(0.35, 0.2, 0.17), "uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4)})
	# tubi aperti (senza tappi: sennò il fondo di ogni pezzo copre tutto)
	var tubo := CylinderMesh.new()
	Forme.put(tubo, {"top_radius": R_TUNNEL, "bottom_radius": R_TUNNEL, "height": SEG_H, "radial_segments": 28, "rings": 2, "cap_top": false, "cap_bottom": false})
	var anello := CylinderMesh.new()
	Forme.put(anello, {"top_radius": R_TUNNEL - 0.04, "bottom_radius": R_TUNNEL - 0.04, "height": 0.25, "radial_segments": 28, "rings": 1, "cap_top": false, "cap_bottom": false})
	for k in SEG_N:
		var s := Node3D.new()
		s.position.y = -float(k) * SEG_H
		add_child(s)
		Forme.mi(s, tubo, rock, Vector3(0, -SEG_H * 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
		# una cornice di roccia con una crepa di lava, e qualche anima seduta sul bordo
		Forme.mi(s, anello, lava, Vector3(0, -2.0, 0), Vector3.ZERO, Vector3.ONE, false)
		for j in 5:
			var a := float(j) / 5.0 * TAU + float(k) * 0.7
			Forme.mi(s, Forme.rbox(1.2, 0.3, 0.6, 0.1), ledge, Vector3(cos(a), 0, sin(a)) * (R_TUNNEL - 0.25) + Vector3(0, -6.0, 0), Vector3(0, -rad_to_deg(a) + 90.0, 0), Vector3.ONE, false)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, -2.0, 0)
		Forme.put(lamp, {"light_color": Color(1.0, 0.4, 0.1), "light_energy": 3.5, "omni_range": 8.0, "shadow_enabled": false})
		s.add_child(lamp)
		segs.append(s)
	# braci che salgono
	var ember := Forme.mat("brace", "", {"albedo_color": Color(1.0, 0.6, 0.2), "emission_enabled": true, "emission": Color(1.0, 0.5, 0.1),
		"emission_energy_multiplier": 6.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	for k in 40:
		var e := Forme.mi(self, Forme.sphere(0.03, 6), ember, Vector3(rng.randf_range(-3, 3), rng.randf_range(-40, 0), rng.randf_range(-3, 3)), Vector3.ZERO, Vector3.ONE, false)
		embers.append(e)
	cam = make_camera(78.0, 80.0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	add_child(cam)
	_build_arms()
	_build_lucifero()


func _build_arms() -> void:
	# le tue braccia allargate (stai cadendo a testa in giu', vedi le mani ai lati)
	arms = Node3D.new()
	cam.add_child(arms)
	var skin := Forme.mat("pelle_paziente", "pelle_umana", {"albedo_color": Color(0.95, 0.78, 0.68)})
	var sleeve := Forme.mat("maglia_inferno", "lino", {"albedo_color": Color(0.85, 0.85, 0.82)})
	for sx in [-1.0, 1.0]:
		Forme.mi(arms, Forme.capsule(0.07, 0.6), sleeve, Vector3(sx * 0.52, -0.42, -0.35), Vector3(-20, 0, sx * 70.0), Vector3.ONE, false)
		Forme.mi(arms, Forme.sphere(1.0, 12), skin, Vector3(sx * 0.8, -0.33, -0.5), Vector3.ZERO, Vector3(0.07, 0.05, 0.09), false)


func _build_lucifero() -> void:
	# in fondo al pozzo: Lucifero, enorme, a bocca aperta. Ci passi dentro.
	lucifero = Node3D.new()
	lucifero.position = Vector3(0, -120, 0)
	lucifero.visible = false
	add_child(lucifero)
	var red := Forme.mat("pelle_lucifero", "pelle", {"albedo_color": Color(0.75, 0.08, 0.05), "emission_enabled": true, "emission": Color(0.3, 0.0, 0.0), "emission_energy_multiplier": 0.5})
	var black := Forme.mat("bocca_lucifero", "", {"albedo_color": Color(0.0, 0.0, 0.0), "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	var eye := Forme.mat("occhio_lucifero", "", {"albedo_color": Color(1, 0.9, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.2), "emission_energy_multiplier": 8.0})
	var horn := Forme.mat("corno_lucifero", "", {"albedo_color": Color(0.9, 0.85, 0.75), "roughness": 0.4})
	# la faccia guarda in alto (verso di te)
	Forme.mi(lucifero, Forme.sphere(1.0, 24), red, Vector3.ZERO, Vector3.ZERO, Vector3(6.0, 3.0, 6.5))
	Forme.mi(lucifero, Forme.sphere(1.0, 20), black, Vector3(0, 2.4, 1.6), Vector3.ZERO, Vector3(2.4, 1.0, 1.7), false)
	for sx in [-1.0, 1.0]:
		Forme.mi(lucifero, Forme.sphere(1.0, 14), eye, Vector3(sx * 2.0, 2.5, -2.2), Vector3.ZERO, Vector3(0.8, 0.4, 0.5), false)
		Forme.mi(lucifero, Forme.cyl(0.0, 0.7, 3.5, 12), horn, Vector3(sx * 3.2, 3.0, -3.6), Vector3(-35, 0, sx * -25.0))
	var l := Label3D.new()
	Forme.put(l, {"text": "SERVIZIO CLIENTI\nATTENDERE PREGO", "font_size": 96, "pixel_size": 0.012, "modulate": Color(1, 0.85, 0.3), "outline_size": 16, "outline_modulate": Color(0.2, 0, 0)})
	l.position = Vector3(0, 3.3, -4.6)
	l.rotation_degrees = Vector3(-90, 0, 0)
	lucifero.add_child(l)


func _after_hud() -> void:
	hud.show_meter("BRUCIATURE", Color(1.0, 0.45, 0.1))
	hud.set_meter(0.0)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = Lumini.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font = load("res://assets/font/Poppins-Bold.ttf")
	lay.add_child(ui)
	sizzle = Forme.player(self, "vento.ogg", -40.0, true)
	# all'inizio della commedia si riparte da zero
	Commedia.salva(Commedia.DEFAULT)


func _on_start() -> void:
	sizzle.play()


# ------------------------------------------------------------ gioco

func _update_level(delta: float, diff: float) -> void:
	# girone attuale
	var g := 0
	for i in GIRONI.size():
		if t_play >= float(GIRONI[i][0]):
			g = i
	if g != girone:
		girone = g
		hud.notice(tr(GIRONI[g][1]))
		hud.say("Nonno Virgilio", GIRONI[g][2], Commedia.VIRGILIO_COL)
		virgilio_t = 8.0
	virgilio_t -= delta
	if virgilio_t <= 0.0:
		virgilio_t = rng.randf_range(10.0, 14.0)
		hud.say("Nonno Virgilio", VIRGILIO_EXTRA[rng.randi() % VIRGILIO_EXTRA.size()], Commedia.VIRGILIO_COL)
	fall_speed = lerpf(20.0, 30.0, diff)
	# movimento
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
	if inp.length() > 1.0:
		inp = inp.normalized()
	vel = vel.lerp(inp * MOVE, minf(1.0, delta * 7.0))
	# la bufera del II girone (e un po' anche dopo)
	if g >= 1:
		wind_cool -= delta
		if wind_cool <= 0.0 and wind_t <= 0.0:
			var a := rng.randf() * TAU
			wind = Vector2(cos(a), sin(a)) * (3.4 if g == 1 else 2.2)
			wind_t = 1.6
			wind_cool = rng.randf_range(2.5, 4.0) if g == 1 else rng.randf_range(6.0, 9.0)
			hud.notice(tr("BUFERA!  ") + _arrow(wind))
	if wind_t > 0.0:
		wind_t -= delta
		vel += wind * delta * 3.0
	pos += vel * delta
	if pos.length() > R_MAX:
		pos = pos.normalized() * R_MAX
		burn += WALL_BURN * delta
		sizzle.volume_db = lerpf(sizzle.volume_db, -8.0, minf(1.0, delta * 8.0))
	else:
		sizzle.volume_db = lerpf(sizzle.volume_db, -40.0, minf(1.0, delta * 4.0))
	# ostacoli
	spawn_t -= delta
	if spawn_t <= 0.0:
		_spawn(g, diff)
	lume_t -= delta
	if lume_t <= 0.0:
		lume_t = rng.randf_range(2.2, 3.4)
		_spawn_lumino()
	_move_obstacles(delta)
	hud.set_meter(burn)
	hud.set_stress(maxf(ansia / 100.0, clampf((burn - 50.0) / 50.0, 0.0, 1.0)))
	if burn >= 100.0:
		_finish(false, "Ti sei scottato troppo.\nVirgilio ti ha riportato su con l'ascensore di servizio.\nLa mamma ti aspetta con la crema per le scottature. E con la ciabatta.")


func _arrow(v: Vector2) -> String:
	var a := fposmod(rad_to_deg(v.angle()), 360.0)
	var dirs := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	return dirs[int(round(a / 45.0)) % 8]


func _spawn(g: int, diff: float) -> void:
	var gap := lerpf(1.6, 0.95, diff)
	match g:
		0:
			_spawn_phone()
			if diff > 0.08 and rng.randf() < 0.4:
				_spawn_phone()
		1:
			_spawn_phone()
			gap *= 1.2
		2:
			_spawn_polpette(4 + int(diff * 4.0))
			gap *= 0.85
		3:
			_spawn_spunte()
			gap *= 1.25
		_:
			if rng.randf() < 0.75:
				_spawn_porta(lerpf(1.15, 0.85, diff))
			else:
				_spawn_spunte()
			gap *= 1.1
	spawn_t = gap


func _add_obs(n: Node3D, kind: String, extra: Dictionary) -> void:
	n.position.y = SPAWN_Y
	add_child(n)
	var o := {"n": n, "kind": kind, "y": SPAWN_Y, "done": false}
	o.merge(extra)
	obs.append(o)


func _spawn_phone() -> void:
	var n := Node3D.new()
	var c := Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
	var yaw := rng.randf() * PI
	n.position = Vector3(c.x, 0, c.y)
	n.rotation.y = yaw
	var body := Forme.mat("telefono_gigante", "", {"albedo_color": Color(0.06, 0.06, 0.07), "roughness": 0.3, "metallic": 0.5})
	var scr := Forme.mat("schermo_gigante", "", {"albedo_color": Color(0.1, 0.6, 0.25), "emission_enabled": true, "emission": Color(0.2, 0.9, 0.4), "emission_energy_multiplier": 2.5})
	Forme.mi(n, Forme.rbox(1.35, 0.2, 2.5, 0.15), body, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.box(1.15, 0.02, 2.1), scr, Vector3(0, 0.11, 0), Vector3.ZERO, Vector3.ONE, false)
	var l := Label3D.new()
	Forme.put(l, {"text": "MAMMA\n☎ 47 chiamate perse", "font_size": 64, "pixel_size": 0.006, "modulate": Color(1, 1, 1), "outline_size": 8, "outline_modulate": Color(0, 0.2, 0.05)})
	l.position = Vector3(0, 0.13, 0)
	l.rotation_degrees = Vector3(-90, 0, 0)
	n.add_child(l)
	_add_obs(n, "phone", {"c": c, "yaw": yaw})


func _spawn_polpette(k: int) -> void:
	var meat := Forme.mat("polpetta_inferno", "carne", {"albedo_color": Color(0.55, 0.28, 0.16), "roughness": 0.8, "uv1_triplanar": true})
	var sauce := Forme.mat("sugo_inferno", "", {"albedo_color": Color(0.75, 0.08, 0.03), "roughness": 0.25})
	var balls: Array = []
	var n := Node3D.new()
	var dy := 0.0
	for i in k:
		var p := Vector2(rng.randf_range(-2.1, 2.1), rng.randf_range(-2.1, 2.1))
		var r := rng.randf_range(0.4, 0.62)
		Forme.mi(n, Forme.sphere(r, 14), meat, Vector3(p.x, dy, p.y), Vector3(rng.randf() * 90, rng.randf() * 90, 0), Vector3.ONE, false)
		Forme.mi(n, Forme.sphere(r * 0.75, 10), sauce, Vector3(p.x, dy + r * 0.45, p.y), Vector3.ZERO, Vector3(1, 0.35, 1), false)
		balls.append([p, r, dy])
		dy -= 2.2
	_add_obs(n, "polpette", {"balls": balls, "hit": []})


func _spawn_spunte() -> void:
	var n := Node3D.new()
	var blue := Forme.mat("spunta_blu", "", {"albedo_color": Color(0.2, 0.6, 1.0), "emission_enabled": true, "emission": Color(0.2, 0.6, 1.0), "emission_energy_multiplier": 3.0})
	var spin := rng.randf_range(0.9, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0)
	# due spunte blu enormi che fanno da pala rotante (ognuna e' una "V")
	for off in [-0.42, 0.42]:
		var v := Node3D.new()
		v.position = Vector3(0, 0, off)
		n.add_child(v)
		Forme.mi(v, Forme.box(2.6, 0.22, 0.32), blue, Vector3(-1.0, 0, 0.55), Vector3(0, 30, 0), Vector3.ONE, false)
		Forme.mi(v, Forme.box(5.2, 0.22, 0.32), blue, Vector3(1.0, 0, -0.3), Vector3(0, -20, 0), Vector3.ONE, false)
	_add_obs(n, "spunte", {"ang": rng.randf() * TAU, "spin": spin})


func _spawn_porta(r: float) -> void:
	var n := Node3D.new()
	var a := rng.randf() * TAU
	var hc := Vector2(cos(a), sin(a)) * rng.randf_range(0.3, 1.5)
	var m := ShaderMaterial.new()
	m.shader = hole_shader
	m.set_shader_parameter("buco", hc)
	m.set_shader_parameter("raggio", r)
	m.set_shader_parameter("bordo", R_TUNNEL + 0.1)
	m.set_shader_parameter("roccia", Forme.tex("roccia_a.jpg"))
	Forme.mi(n, Forme.plane(R_TUNNEL * 2.2, R_TUNNEL * 2.2), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var l := Label3D.new()
	Forme.put(l, {"text": "\"STO ARRIVANDO\"", "font_size": 72, "pixel_size": 0.008, "modulate": Color(1, 0.85, 0.4), "outline_size": 12, "outline_modulate": Color(0.2, 0, 0)})
	var lp := -hc.normalized() * 2.4 if hc.length() > 0.1 else Vector2(0, 2.4)
	l.position = Vector3(lp.x, 0.05, lp.y)
	l.rotation_degrees = Vector3(-90, 0, 0)
	n.add_child(l)
	_add_obs(n, "porta", {"hc": hc, "r": r})


func _spawn_lumino() -> void:
	var n := Node3D.new()
	var p := Vector2(rng.randf_range(-1.9, 1.9), rng.randf_range(-1.9, 1.9))
	n.position = Vector3(p.x, 0, p.y)
	var fl := Forme.mat("lumino_fiamma", "", {"albedo_color": Color(1, 0.75, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.7, 0.2),
		"emission_energy_multiplier": 9.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	var cup := Forme.mat("lumino_vaso", "", {"albedo_color": Color(0.85, 0.1, 0.1), "roughness": 0.3, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA})
	Forme.mi(n, Forme.cyl(0.16, 0.13, 0.22, 12), cup, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.sphere(0.12, 10), fl, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1, 1.6, 1), false)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1, 0.7, 0.3), "light_energy": 1.5, "omni_range": 2.5, "shadow_enabled": false})
	n.add_child(lt)
	_add_obs(n, "lumino", {"c": p})


func _move_obstacles(delta: float) -> void:
	var keep: Array = []
	for o in obs:
		var y0: float = o["y"]
		var y1 := y0 + fall_speed * delta
		o["y"] = y1
		var n: Node3D = o["n"]
		n.position.y = y1
		match String(o["kind"]):
			"spunte":
				o["ang"] = float(o["ang"]) + float(o["spin"]) * delta
				n.rotation.y = float(o["ang"])
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y:
					o["done"] = true
					# distanza dalla retta della pala (che passa per il centro)
					var a: float = -float(o["ang"])
					var d := absf(pos.x * sin(a) - pos.y * cos(a))
					if d < 0.75:
						_hit("Visualizzato e tagliato!")
			"phone":
				n.position.x = o["c"].x + sin(t * 40.0) * 0.03
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y:
					o["done"] = true
					var dd: Vector2 = (pos - o["c"]).rotated(float(o["yaw"]))
					if absf(dd.x) < 0.9 and absf(dd.y) < 1.5:
						_hit("Ti ha preso in pieno un telefono!")
			"porta":
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y:
					o["done"] = true
					if pos.distance_to(o["hc"]) > float(o["r"]) - 0.25:
						_hit("Bugiardo! Hai sbattuto contro la porta!")
					else:
						Forme.sfx(self, "fruscio.wav", -6.0)
			"polpette":
				for b in o["balls"]:
					var by := y1 + float(b[2])
					var by0 := y0 + float(b[2])
					if by0 < PLANE_Y and by >= PLANE_Y and pos.distance_to(b[0]) < float(b[1]) + 0.3:
						_hit("Polpetta in faccia!")
			"lumino":
				n.rotation.y += delta * 2.0
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y and pos.distance_to(o["c"]) < 0.8:
					o["done"] = true
					lumini += 1
					ui.n = lumini
					ui.flash = 1.0
					Forme.sfx(self, "fiammella.wav", -4.0)
					hud.notice(tr("+1 LUMINO"))
					n.visible = false
		var top: float = y1 + (-8.0 if o["kind"] == "polpette" else 0.0)
		if top > 6.0:
			n.queue_free()
		else:
			keep.append(o)
	obs = keep


func _hit(msg: String) -> void:
	if hurt > 0.3:
		return
	burn += HIT_BURN
	hurt = 1.0
	Forme.sfx(self, "bruciatura.wav", -2.0)
	Forme.sfx(self, "ahia.wav", -6.0)
	hud.notice(msg)
	Pad.vibra(0.6, 0.8, 0.3)


func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _time_up() -> void:
	# fine del pozzo: arriva Lucifero, ci passi in mezzo
	_begin_ending()
	ending_t = 0.0
	lucifero.visible = true
	lucifero.position.y = -70.0
	hud.say("Nonno Virgilio", "Eccolo. Lucifero. Non salutarlo, sennò ti chiede il numero di tua madre.", Commedia.VIRGILIO_COL)


func _animate(delta: float) -> void:
	hurt = maxf(0.0, hurt - delta * 1.5)
	var speed := fall_speed if state == S.PLAY or state == S.ENDING else 4.0
	for s in segs:
		s.position.y += speed * delta
		if s.position.y > SEG_H:
			s.position.y -= SEG_H * SEG_N
	for e in embers:
		e.position.y += (speed + 3.0) * delta
		if e.position.y > 2.0:
			e.position = Vector3(rng.randf_range(-3, 3), -40.0, rng.randf_range(-3, 3))
	var shake := Vector3(sin(t * 47.0), 0, cos(t * 41.0)) * (0.06 * hurt + (0.03 if wind_t > 0.0 else 0.0))
	cam.position = Vector3(pos.x, 0.0, pos.y) + shake
	cam.rotation_degrees = Vector3(-90 + vel.y * 2.0, 0, -vel.x * 2.5)
	arms.rotation_degrees.z = sin(t * 5.0) * 4.0
	arms.position.y = sin(t * 7.0) * 0.015
	if env != null:
		env.adjustment_brightness = 1.0 + hurt * 0.5
	if ending_t >= 0.0:
		ending_t += delta
		lucifero.position.y = minf(lucifero.position.y + delta * 28.0, -2.0)
		if ending_t > 2.6 and state != S.OVER:
			Commedia.salva({"lumini": lumini, "bruciature": int(burn), "sbagli": sbagli, "p_rimaste": 7})
			_finish(true, tr(win_text) + "\n\n" + tr("Lumini raccolti: %d  (nel Purgatorio, tasto E = un aiuto)") % lumini)
