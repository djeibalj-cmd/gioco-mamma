extends Node3D
# LIVELLO 1 IN 3D: IL CAMERIERE (visuale in prima persona)
# Cammini tra i tavoli del ristorante reggendo il vassoio col panino
# mentre la mamma ti chiama.
#   A / D (o frecce): inclini il vassoio      I / O / P: rispondi alla mamma
#   ESC: torna al menu

const Forme := preload("res://forme.gd")
const Locale := preload("res://locale3d.gd")
const Pub := preload("res://pub_asset.gd")
const Viewmodel := preload("res://viewmodel.gd")
const Hud := preload("res://hud3d.gd")
const MainScript := preload("res://main.gd")

# --- qualita' grafica: 0 = bassa (PC vecchi), 1 = media, 2 = alta
var QUALITY: int = Impostazioni.qualita_livelli()

const LEVEL_TIME := 60.0
const MODULES := 8
const WALK_SPEED := 1.15       # metri al secondo
const STEP_LEN := 0.72         # lunghezza del passo (per il dondolio della testa)
const EYE_H := 1.62
const FOV := 70.0
const CAM_PITCH := -18.0       # testa un po' china a guardare il vassoio
const FALL_X := 0.19           # oltre questa distanza dal centro il panino cade (era 0.165: piu' margine, livello piu' facile)
const MAX_TILT := 22.0
const ACC := 0.75              # quanto scivola il panino quando inclini
const SAVE_PATH := "user://save.cfg"

enum S { INTRO, PLAY, FALLING, OVER }

var state: int = S.INTRO
var rng := RandomNumberGenerator.new()

var walker: Node3D
var cam: Camera3D
var view
var hud
var modules: Array[Node3D] = []
var dist := 0.0

var t_play := 0.0
var tilt := 0.0
var ball_x := 0.0
var ball_v := 0.0
var shock_timer := 3.0
var shake := 0.0
var won := false

var ansia := 0.0
var waiting := false
var q_timer := 0.0
var q_limit := 7.0
var gap_timer := 1.5
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []

var music: AudioStreamPlayer
var ambience: AudioStreamPlayer
var voice: AudioStreamPlayer
var ring: AudioStreamPlayer
var splat_done := false
var fall_t := 0.0
var fall_v := Vector3.ZERO
var fall_pos := Vector3.ZERO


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
	_build_world()
	_build_player()
	hud = Hud.new()
	add_child(hud)
	music = Forme.player(self, "musica_livello1.ogg", -9.0, true)
	ambience = Forme.player(self, "brusio_pub.ogg", -13.0, true)
	voice = Forme.player(self, "", 0.0)
	ring = Forme.player(self, "squillo.wav", -6.0)
	ambience.play()
	hud.set_ansia(0.0)
	hud.set_time(LEVEL_TIME, LEVEL_TIME)
	hud.show_overlay("IL CAMERIERE", "Il pub e' pieno e tu porti il panino al tavolo 12.\nProprio adesso... squilla il telefono. E' la mamma.\n\nA / D  oppure  ← →    inclini il vassoio\nI / O / P    rispondi alla mamma\n\nNon far cadere il panino.\nNon far preoccupare la mamma.\nResisti 60 secondi.", [["INIZIA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]])


# ------------------------------------------------------------ ambiente e luci

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, {
		"sky_top_color": Color(0.2, 0.14, 0.1), "sky_horizon_color": Color(0.42, 0.29, 0.18),
		"ground_bottom_color": Color(0.1, 0.07, 0.05), "ground_horizon_color": Color(0.36, 0.24, 0.15),
		"sky_energy_multiplier": 0.8,
	})
	sky.sky_material = psm
	# luce ambiente e riflessi da un HDRI vero di un pub (Poly Haven "Warm Bar", CC0); se manca resta il cielo finto
	var hdr := Pub.hdri()
	if hdr != null:
		var pan := PanoramaSkyMaterial.new()
		pan.panorama = hdr
		pan.energy_multiplier = 0.55
		sky.sky_material = pan
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY,
		"ambient_light_energy": 0.5,
		"reflected_light_source": Environment.REFLECTION_SOURCE_SKY,
		"tonemap_mode": Environment.TONE_MAPPER_ACES,
		"tonemap_exposure": 1.15,
		"glow_enabled": true,
		"glow_intensity": 0.7,
		"glow_strength": 1.0,
		"glow_bloom": 0.06,
		"glow_hdr_threshold": 1.0,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"fog_enabled": true,
		"fog_light_color": Color(0.16, 0.1, 0.07),
		"fog_light_energy": 1.0,
		"fog_density": 0.045,
		"fog_sky_affect": 1.0,
		"adjustment_enabled": true,
		"adjustment_contrast": 1.08,
		"adjustment_saturation": 1.06,
	})
	if QUALITY >= 1:
		Forme.put(env, {
			"ssao_enabled": true, "ssao_radius": 1.0, "ssao_intensity": 2.0, "ssao_power": 1.5,
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.015,
			"volumetric_fog_albedo": Color(1.0, 0.92, 0.82), "volumetric_fog_anisotropy": 0.5,
			"volumetric_fog_length": 22.0,
		})
	if QUALITY >= 2:
		Forme.put(env, {
			"ssil_enabled": true, "ssil_radius": 2.5, "ssil_intensity": 0.9,
			# niente ssr: rifletteva il panino sul vassoio (l'utente non lo vuole)
		})
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_world() -> void:
	for i in MODULES:
		var m: Node3D = Locale.build_module(i)
		m.position = Vector3(0, 0, -float(i - 1) * Locale.L)
		add_child(m)
		modules.append(m)


func _build_player() -> void:
	walker = Node3D.new()
	walker.position = Vector3(0, EYE_H, -0.6)
	add_child(walker)
	cam = Camera3D.new()
	Forme.put(cam, {"fov": FOV, "near": 0.02, "far": 60.0, "current": true})
	cam.rotation_degrees = Vector3(CAM_PITCH, 0, 0)
	walker.add_child(cam)
	if QUALITY >= 1:
		var attr := CameraAttributesPractical.new()
		Forme.put(attr, {"dof_blur_far_enabled": true, "dof_blur_far_distance": 5.0, "dof_blur_far_transition": 8.0, "dof_blur_amount": 0.06})
		cam.attributes = attr
	# luce principale: la lampada sopra il cameriere (da' le ombre al vassoio e al panino)
	var key := OmniLight3D.new()
	key.position = Vector3(0.35, 0.75, -0.75)
	Forme.put(key, {"light_color": Color(1.0, 0.8, 0.58), "light_energy": 1.3, "omni_range": 3.2, "omni_attenuation": 1.2,
		"shadow_enabled": QUALITY >= 1, "shadow_blur": 1.5, "light_volumetric_fog_energy": 0.0, "light_size": 0.15})
	walker.add_child(key)
	# luce fredda di riempimento da sinistra (finestre)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.4, 0.4, -0.6)
	Forme.put(fill, {"light_color": Color(0.55, 0.65, 1.0), "light_energy": 0.25, "omni_range": 2.5, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	walker.add_child(fill)
	view = Viewmodel.new()
	cam.add_child(view)


# ------------------------------------------------------------ loop

func _process(delta: float) -> void:
	if state == S.PLAY:
		_update_play(delta)
	_update_walk(delta)
	var fear := clampf((absf(ball_x) / FALL_X - 0.45) / 0.55, 0.0, 1.0)
	if state == S.FALLING:
		fear = 1.0
	view.tilt_deg = tilt
	hud.voice = voice.playing if voice.stream != null else hud.talking
	music.pitch_scale = lerpf(music.pitch_scale, 1.0 + clampf(ansia / 100.0, 0.0, 1.0) * 0.12, minf(1.0, delta * 2.0))
	if state != S.FALLING:
		view.update_view(ball_x, ball_v, fear, clampf(ball_v / 0.25, -1.0, 1.0), delta)
	else:
		view.update_view(fall_pos.x, 0.0, 1.0, signf(fall_pos.x), delta)
		_update_fall(delta)
	hud.set_stress(maxf(ansia / 100.0, fear) * (1.0 if state == S.PLAY or state == S.FALLING else 0.3))


func _update_walk(delta: float) -> void:
	var speed := WALK_SPEED if state == S.PLAY or state == S.FALLING else WALK_SPEED * 0.35
	if state == S.FALLING:
		speed *= maxf(0.0, 1.0 - fall_t * 2.0)
	dist += speed * delta
	walker.position.z = -0.6 - dist
	# moduli superati: vanno in fondo alla sala
	for m in modules:
		if m.position.z - Locale.L > walker.position.z + Locale.L:
			m.position.z -= float(MODULES) * Locale.L
	# dondolio della camminata + scossoni
	var ph := dist / STEP_LEN * PI
	shake = maxf(0.0, shake - delta * 2.5)
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.02
	cam.position = Vector3(sin(ph) * 0.014, absf(sin(ph)) * 0.022 - 0.011, 0) + sh
	cam.rotation = Vector3(deg_to_rad(CAM_PITCH) + absf(sin(ph)) * 0.006, sin(ph) * 0.006, sin(ph) * 0.005 + sh.x * 0.5)
	# il vassoio ondeggia un po' in ritardo rispetto alla testa
	view.sway = Vector3(-sin(ph - 0.6) * 0.008, -absf(sin(ph - 0.5)) * 0.01, 0) - sh * 0.5


func _update_play(delta: float) -> void:
	t_play += delta
	hud.set_time(LEVEL_TIME - t_play, LEVEL_TIME)
	if t_play >= LEVEL_TIME:
		_finish(true, "Panino consegnato al tavolo 12.\nLa mamma: \"Bravo! Almeno sai portare un piatto in tavola.\"")
		return
	var diff := clampf(t_play / LEVEL_TIME, 0.0, 1.0)
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	if Pad.asse_x() != 0.0:
		dir = Pad.asse_x()      # stick del controller: inclinazione analogica
	tilt = move_toward(tilt, dir * MAX_TILT, 100.0 * delta)
	ball_v += sin(deg_to_rad(tilt)) * ACC * delta
	ball_v *= (1.0 - 0.35 * delta)
	ball_x += ball_v * delta
	if absf(ball_x) > FALL_X:
		_start_fall()
		return
	shock_timer -= delta
	if shock_timer <= 0.0:
		_shock(rng.randf_range(0.08, 0.15) * (1.0 + diff * 0.4), "Un cliente ti urta!")
		shock_timer = rng.randf_range(3.6, 5.6) - 1.2 * diff
	_update_call(delta, diff)


func _shock(mag: float, txt: String) -> void:
	var d := 1.0 if rng.randf() < 0.5 else -1.0
	ball_v += d * mag
	shake = 1.0
	Forme.sfx(self, "urto.wav", -4.0, rng.randf_range(0.9, 1.1))
	hud.notice(txt + ("   >>>" if d > 0.0 else "   <<<"))


func _start_fall() -> void:
	state = S.FALLING
	fall_t = 0.0
	fall_pos = Vector3(ball_x, 0.0, 0.0)
	fall_v = Vector3(signf(ball_x) * maxf(0.35, absf(ball_v)), 0.25, 0.0)
	hud.notice("NOOO! IL PANINO!")
	hud.clear_question()


func _update_fall(delta: float) -> void:
	fall_t += delta
	if fall_t > 0.5 and not splat_done:
		splat_done = true
		Forme.sfx(self, "splat.wav", 0.0)
	fall_v.y -= 9.8 * delta
	fall_pos += fall_v * delta
	view.panino.position = Vector3(fall_pos.x, Viewmodel.TRAY_TOP + fall_pos.y, 0.0)
	view.panino.rotation = Vector3(fall_t * 2.0, 0.0, -signf(fall_pos.x) * 7.0 * fall_t)
	if fall_t > 1.3:
		view.panino.visible = false
		_finish(false, "Il panino e' finito per terra.\nLa mamma: \"Cos'e' stato quel rumore??\"")


# ------------------------------------------------------------ telefonata (stesse domande del gioco 2D)

func _update_call(delta: float, diff: float) -> void:
	if waiting:
		q_timer -= delta
		hud.set_answer_timer(q_timer / q_limit)
		if q_timer <= 0.0:
			waiting = false
			_mom_reacts(false, true, -1)
	else:
		gap_timer -= delta
		if gap_timer <= 0.0:
			_ask(diff)


func _ask(diff: float) -> void:
	if deck.is_empty():
		deck = MainScript.QUESTIONS.duplicate()
		deck.shuffle()
	cur_q = deck.pop_back()
	order = [0, 1, 2]
	order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(cur_q["a"][order[i]])
	hud.show_question(str(cur_q["q"]), answers)
	hud.set_mood("preoccupata" if ansia > 60.0 else "normale")
	q_limit = lerpf(7.0, 4.0, diff)
	q_timer = q_limit
	waiting = true
	ring.stop()
	if ansia > 60.0:
		_say("preoccupata", 2)
	else:
		_say("parla", 4)


func _answer(slot: int) -> void:
	if not waiting:
		return
	waiting = false
	_mom_reacts(int(order[slot]) == int(cur_q["good"]), false, slot)


func _mom_reacts(good: bool, timeout: bool, slot: int) -> void:
	hud.mark_answer(slot, good)
	if good:
		ansia = maxf(0.0, ansia - 15.0)
		hud.set_mood("felice")
		Forme.sfx(self, "giusto.wav", -5.0)
		_say("felice", 2)
		hud.react(MainScript.GOOD_REACTIONS[rng.randi() % MainScript.GOOD_REACTIONS.size()], true)
	else:
		if timeout:
			ansia += 25.0
			hud.set_mood("scioccata")
			_say("scioccata", 2)
			hud.react("PRONTO?? CI SEI?? MADONNA MIA...", false)
		else:
			ansia += 22.0
			hud.set_mood("arrabbiata")
			Forme.sfx(self, "sbagliato.wav", -7.0)
			_say("arrabbiata", 3)
			hud.react(MainScript.BAD_REACTIONS[rng.randi() % MainScript.BAD_REACTIONS.size()], false)
		_shock(0.15, "La mamma urla nel telefono!")
	hud.set_ansia(ansia)
	gap_timer = rng.randf_range(1.0, 1.8)
	get_tree().create_timer(0.6, false).timeout.connect(_after_answer)   # false: si ferma in pausa
	if ansia >= 100.0:
		_finish(false, "La mamma e' gia' sotto casa tua\ncon la parmigiana e il giubbotto.")


func _after_answer() -> void:
	if not waiting and state == S.PLAY:
		hud.clear_question()


# ------------------------------------------------------------ fine livello e menu

func _finish(win: bool, msg: String) -> void:
	state = S.OVER
	Pausa.stop()
	waiting = false
	won = win
	music.stop()
	ring.stop()
	voice.stop()
	Forme.sfx(self, "vittoria.wav" if win else "trombone_triste.wav", -2.0)
	if win:
		_save_progress(2, -1)
		hud.show_overlay("LIVELLO COMPLETATO!", msg, [["LIVELLO SUCCESSIVO", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "win")
	else:
		hud.show_overlay("GAME OVER", msg, [["RIPROVA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "lose")


func _save_progress(unlock: int, open_level: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var u := int(cfg.get_value("progress", "unlocked", 1))
	cfg.set_value("progress", "unlocked", maxi(u, unlock))
	cfg.set_value("flow", "open", open_level)
	cfg.save(SAVE_PATH)


func _exit_tree() -> void:
	Pausa.stop()   # si esce dalla scena (menu, riprova, livello dopo): niente pausa rimasta attiva


func _go_menu(open_level: int) -> void:
	_save_progress(1, open_level)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://main.tscn" if open_level >= 0 else "res://home3d.tscn")


func _unhandled_input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	if ev == null or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if k == KEY_ESCAPE:
		_go_menu(-1)
		return
	var enter := k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE
	if state == S.INTRO and enter:
		state = S.PLAY
		Pausa.start()
		hud.hide_overlay()
		Forme.sfx(self, "click.wav", -6.0)
		music.play()
		ring.play()
		gap_timer = 2.4
	elif state == S.PLAY:
		if k == KEY_I or k == KEY_1 or k == KEY_KP_1:
			_answer(0)
		elif k == KEY_O or k == KEY_2 or k == KEY_KP_2:
			_answer(1)
		elif k == KEY_P or k == KEY_3 or k == KEY_KP_3:
			_answer(2)
	elif state == S.OVER and enter:
		if won:
			# vinto il livello 1: si passa subito al livello 2 (l'appuntamento, in 3D)
			_save_progress(2, -1)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://appuntamento3d.tscn")
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().reload_current_scene()


# Voce cartoon della mamma ("gne gne gne"): sceglie a caso una delle registrazioni dell'umore.
func _say(style: String, count: int) -> void:
	var st := Forme.audio("mamma_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st == null:
		return
	voice.stop()
	voice.stream = st
	voice.pitch_scale = rng.randf_range(0.96, 1.06)
	voice.play()
