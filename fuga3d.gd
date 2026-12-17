extends Node3D
# LIVELLO 3 IN 3D: LA FUGA (prima persona, di corsa)
# Di notte, dopo la pioggia, scappi dai carabinieri per le vie del centro storico.
# Proprio adesso ti chiama la mamma: vuole sapere se hai mangiato.
#   A / D (o frecce): cambi corsia      SPAZIO: salti (cassette, transenne)
#   I / O / P: rispondi alla mamma      ESC: pausa
# Barra "vantaggio": cala se urti qualcosa o se la mamma ti fa sobbalzare. A zero ti prendono.

const Forme := preload("res://forme.gd")
const LuciCinema := preload("res://luci_cinema.gd")
const Strada := preload("res://strada3d.gd")
const Hud := preload("res://hud3d.gd")
const MainScript := preload("res://main.gd")
const CorsaMani := preload("res://corsa_mani.gd")

# --- qualita' grafica: 0 = bassa (PC vecchi), 1 = media, 2 = alta
var QUALITY: int = Impostazioni.qualita_livelli()

const LEVEL_TIME := 50.0
const MODULES := 9
const EYE_H := 1.66
const FOV_BASE := 72.0
const SPEED0 := 8.4             # metri al secondo all'inizio (era 7.82)
const SPEED1 := 11.6            # alla fine (era 10.58)
const JUMP_T := 0.62
const JUMP_H := 0.62
const SPAWN_AHEAD := 58.0
const OBST_MORE := 1.65          # quanti ostacoli in piu' rispetto alla prima versione (1.65 = +65%, file piu' vicine)
const START_ADV := 48.0
const SAVE_PATH := "user://save.cfg"
const BLUE := Color(0.35, 0.55, 1.0)

const OBST_HIGH := ["cassonetto", "vespa", "tavolino", "cassonetto", "vespa", "tavolino", "polizia"]
const OBST_LOW := ["cassette", "transenna"]

enum S { INTRO, PLAY, CAUGHT, ESCAPED, OVER }

var state: int = S.INTRO
var rng := RandomNumberGenerator.new()
var t := 0.0
var cam: Camera3D
var mani
var hud
var modules: Array[Node3D] = []
var obstacles: Array[Node3D] = []
var chaser: Node3D
var chaser_lights: Array = []
var obst_lights: Array = []

var runner_z := 0.0
var dist := 0.0
var speed := 0.0
var lane := 1
var x_cur := 0.0
var jump_t := -1.0
var stumble := 0.0
var shake := 0.0
var step_ph := 0.0
var last_step := 0
var next_row := 14.4          # distanza (dalla partenza) della prima fila di ostacoli (era 18: file piu' fitte)
var prev_row := -100.0        # dove stava la fila precedente
var prev_free: Array = [0, 1, 2]   # corsie senza ostacoli alti nella fila precedente
var adv := START_ADV          # vantaggio sui carabinieri 0..100
var police_gap := 18.0        # metri tra me e l'auto che insegue
var end_t := 0.0
var won := false
var caught_view := false      # dopo la cattura la camera resta girata verso l'auto
var over_t := 0.0

var t_play := 0.0
var ansia := 0.0
var waiting := false
var q_timer := 0.0
var q_limit := 7.0
var gap_timer := 2.0
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []

var music: AudioStreamPlayer
var siren: AudioStreamPlayer
var breath: AudioStreamPlayer
var voice: AudioStreamPlayer
var ring: AudioStreamPlayer


func _ready() -> void:
	rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X if QUALITY >= 2 else (Viewport.MSAA_2X if QUALITY == 1 else Viewport.MSAA_DISABLED)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_build_environment()
	for i in MODULES:
		var m: Node3D = Strada.build_module(i, QUALITY)
		m.position = Vector3(0, 0, 8.0 - float(i) * Strada.L)
		add_child(m)
		modules.append(m)
	_build_camera()
	chaser = Strada.build_police_car()
	chaser.rotation_degrees.y = 180.0          # il muso guarda verso di me (verso -Z)
	add_child(chaser)
	chaser_lights = chaser.get_meta("lights")
	hud = Hud.new()
	hud.level_title = "LIVELLO 3  ·  LA FUGA"
	hud.notice_y = 250.0
	add_child(hud)
	hud.show_meter("VANTAGGIO SUI CARABINIERI", BLUE)
	hud.set_meter(adv)
	hud.set_ansia(0.0)
	hud.set_time(LEVEL_TIME, LEVEL_TIME)
	music = Forme.player(self, "musica_fuga.ogg", -40.0, true)
	siren = Forme.player(self, "sirena.ogg", -14.0, true)
	breath = Forme.player(self, "fiatone.ogg", -40.0, true)
	voice = Forme.player(self, "", 0.0)
	ring = Forme.player(self, "squillo.wav", -8.0)
	siren.play()
	breath.play()
	_place_chaser(0.0)
	hud.show_overlay("LA FUGA", "Hai fatto una cosa. Non importa cosa.\nOra i carabinieri ti inseguono per i vicoli del centro.\nE proprio adesso... ti chiama la mamma.\n\nA / D  oppure  ← →    cambi corsia\nSPAZIO    salti cassette e transenne\nI / O / P (1 / 2 / 3)    rispondi alla mamma\n\nNon farti prendere. Non far preoccupare la mamma.\nResisti 50 secondi.", [["INIZIA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]])


# ------------------------------------------------------------ notte dopo la pioggia

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, {
		"sky_top_color": Color(0.03, 0.045, 0.1), "sky_horizon_color": Color(0.14, 0.13, 0.19),
		"ground_bottom_color": Color(0.02, 0.02, 0.03), "ground_horizon_color": Color(0.08, 0.07, 0.1),
		"sky_energy_multiplier": 0.6,
	})
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY, "ambient_light_energy": 0.7,
		"reflected_light_source": Environment.REFLECTION_SOURCE_SKY,
		"tonemap_mode": Environment.TONE_MAPPER_ACES, "tonemap_exposure": 1.05,
		"glow_enabled": true, "glow_intensity": 0.8, "glow_strength": 1.0, "glow_bloom": 0.06, "glow_hdr_threshold": 1.0,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"fog_enabled": true, "fog_light_color": Color(0.07, 0.085, 0.14), "fog_light_energy": 1.0, "fog_density": 0.022, "fog_sky_affect": 0.6,
		"adjustment_enabled": true, "adjustment_contrast": 1.08, "adjustment_saturation": 1.05,
	})
	if QUALITY >= 1:
		Forme.put(env, {"ssao_enabled": true, "ssao_radius": 1.2, "ssao_intensity": 1.8,
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.018, "volumetric_fog_albedo": Color(0.85, 0.88, 0.95),
			"volumetric_fog_anisotropy": 0.55, "volumetric_fog_length": 45.0})
	if QUALITY >= 2:
		# riflessi sui sampietrini bagnati
		Forme.put(env, {"ssr_enabled": true, "ssr_max_steps": 64, "ssr_fade_in": 0.1, "ssr_fade_out": 1.5, "ssr_depth_tolerance": 0.3,
			"ssil_enabled": true, "ssil_radius": 3.0, "ssil_intensity": 0.8})
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# luna: luce fredda e debole dall'alto, solo per staccare i contorni dei tetti
	var moon := DirectionalLight3D.new()
	moon.transform.basis = Basis.looking_at(Vector3(0.35, -0.8, -0.4).normalized(), Vector3.UP)
	Forme.put(moon, {"light_color": Color(0.55, 0.65, 1.0), "light_energy": 0.12, "shadow_enabled": QUALITY >= 1, "directional_shadow_max_distance": 40.0, "light_volumetric_fog_energy": 0.2})
	add_child(moon)
	(func() -> void: LuciCinema.applica(self, QUALITY, 0.0, 0.5)).call_deferred()


func _build_camera() -> void:
	cam = Camera3D.new()
	Forme.put(cam, {"fov": FOV_BASE, "near": 0.03, "far": 120.0, "current": true})
	add_child(cam)
	mani = CorsaMani.new()
	cam.add_child(mani)


# ------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	match state:
		S.PLAY:
			_update_play(delta)
		S.CAUGHT:
			_update_caught(delta)
		S.ESCAPED:
			_update_escaped(delta)
		S.OVER:
			over_t += delta
	_update_run(delta)
	_update_lights()
	_animate_street()
	hud.voice = voice.playing if voice.stream != null else hud.talking
	var stress := maxf(ansia / 100.0, clampf((40.0 - adv) / 40.0, 0.0, 1.0))
	hud.set_stress(stress * (1.0 if state == S.PLAY else 0.3))
	music.pitch_scale = lerpf(music.pitch_scale, 1.0 + clampf(ansia / 100.0, 0.0, 1.0) * 0.08, minf(1.0, delta * 2.0))


func _update_run(delta: float) -> void:
	var target := 0.0
	if state == S.PLAY:
		target = lerpf(SPEED0, SPEED1, _diff()) * (1.0 - 0.55 * clampf(stumble / 0.7, 0.0, 1.0))
	elif state == S.INTRO:
		target = 0.0
	speed = move_toward(speed, target, delta * (9.0 if target > speed else 6.0))
	stumble = maxf(0.0, stumble - delta)
	dist += speed * delta
	runner_z = -dist
	# moduli superati: in fondo alla strada
	for m in modules:
		if m.position.z - Strada.L > runner_z + 12.0:
			m.position.z -= float(MODULES) * Strada.L
	# corsia e salto
	x_cur = lerpf(x_cur, Strada.LANES[lane], minf(1.0, delta * 11.0))
	var jh := 0.0
	if jump_t >= 0.0:
		jump_t += delta
		jh = JUMP_H * sin(PI * clampf(jump_t / JUMP_T, 0.0, 1.0))
		if jump_t >= JUMP_T:
			jump_t = -1.0
			Forme.sfx(self, "atterraggio.wav", -6.0)
			shake = maxf(shake, 0.25)
	# passi: un passo ogni ~1/2.9 s alla velocita' piena
	var run := clampf(speed / SPEED0, 0.0, 1.0)
	step_ph += delta * speed / 2.35 * PI
	var step_i := int(step_ph / PI)
	if step_i != last_step:
		last_step = step_i
		if jump_t < 0.0 and speed > 1.0:
			Forme.sfx(self, "passo_bagnato.wav" if rng.randf() < 0.3 else "passo_%d.wav" % rng.randi_range(1, 3), -11.0, rng.randf_range(0.9, 1.1))
	# camera: dondolio della corsa, rollio quando cambio corsia, scossoni
	shake = maxf(0.0, shake - delta * 2.2)
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.03
	var bob := Vector3(sin(step_ph) * 0.03, absf(sin(step_ph)) * 0.055 - 0.03, 0.0) * run
	if state != S.CAUGHT and not caught_view:
		cam.position = Vector3(x_cur, EYE_H + jh, runner_z) + bob + sh
		var roll: float = (x_cur - float(Strada.LANES[lane])) * 0.06 + sin(step_ph) * 0.008 * run
		cam.rotation = Vector3(deg_to_rad(-3.0) + absf(cos(step_ph)) * 0.01 * run - jh * 0.08, sh.x * 0.3, roll + sh.y * 0.3)
		cam.fov = lerpf(cam.fov, FOV_BASE + (speed - SPEED0) * 2.2 + (6.0 if stumble > 0.0 else 0.0), minf(1.0, delta * 3.0))
	mani.update(delta, step_ph, run, hud.voice, hud.call_time)
	breath.volume_db = lerpf(breath.volume_db, -16.0 + 6.0 * run if speed > 0.5 or state == S.ESCAPED else -40.0, minf(1.0, delta * 2.0))
	if state == S.PLAY:
		music.volume_db = lerpf(music.volume_db, -10.0, minf(1.0, delta * 1.5))


func _update_play(delta: float) -> void:
	t_play += delta
	hud.set_time(LEVEL_TIME - t_play, LEVEL_TIME)
	if t_play >= LEVEL_TIME:
		_start_escape()
		return
	var diff := _diff()
	adv = minf(100.0, adv + maxf(0.4, 1.9 - 1.0 * diff) * delta)
	_spawn(diff)
	_check_obstacles()
	if state != S.PLAY:
		return
	_place_chaser(delta)
	hud.set_meter(adv)
	_update_call(delta, diff)
	if state == S.PLAY and adv <= 0.0:
		_start_caught()


# ------------------------------------------------------------ ostacoli

# curva di difficolta': a META' livello si arriva gia' alla difficolta' che prima c'era alla fine (1.0),
# poi continua a salire fino a 1.4 alla fine (piu' veloce, file piu' fitte, piu' file intere da saltare)
func _diff() -> float:
	var x := clampf(t_play / LEVEL_TIME, 0.0, 1.0)
	return minf(x * 2.0, 1.0) + maxf(0.0, x - 0.5) * 0.8


func _spawn(diff: float) -> void:
	while next_row < dist + SPAWN_AHEAD:
		var z := -next_row
		var lanes := [0, 1, 2]
		lanes.shuffle()
		# meno corsie vuote: spesso due corsie bloccate, e file intere da SALTARE (una corsia ha un ostacolo basso)
		var r := rng.randf()
		var blocked := 2
		if r < 0.2 - diff * 0.12:
			blocked = 1
		elif r > 0.72 - diff * 0.17:
			blocked = 3
		# equita': se questa fila arriva subito dopo la precedente (meno di ~0.9 s di corsa), la corsia
		# libera (o quella da saltare) deve essere raggiungibile con un solo spostamento da quella della fila prima
		if blocked >= 2:
			var ok: Array = [0, 1, 2]
			if next_row - prev_row < lerpf(SPEED0, SPEED1, diff) * 0.9:
				ok = []
				for l in 3:
					for pf in prev_free:
						if absi(l - int(pf)) <= 1 and not ok.has(l):
							ok.append(l)
			var keep: int = ok[rng.randi() % ok.size()]
			lanes.erase(keep)
			lanes.append(keep)          # le prime due vengono bloccate, l'ultima resta libera
		var free_now: Array = [0, 1, 2]
		for i in blocked:
			# fila intera: la corsia "keep" ha sempre un ostacolo basso da saltare
			var low := (blocked == 3 and i == 2) or (i < 2 and rng.randf() < 0.4)
			# con due corsie bloccate, una delle due e' sempre saltabile oppure resta una corsia libera
			var kind: String = OBST_LOW[rng.randi() % OBST_LOW.size()] if low else OBST_HIGH[rng.randi() % OBST_HIGH.size()]
			var o: Node3D = Strada.build_obstacle(kind, rng)
			o.position = Vector3(Strada.LANES[lanes[i]], 0.0, z - rng.randf_range(-0.6, 0.6))
			o.set_meta("lane", lanes[i])
			o.set_meta("hit", false)
			if not low:
				free_now.erase(lanes[i])
			add_child(o)
			obstacles.append(o)
			for l in o.get_meta("lights"):
				obst_lights.append(l)
		prev_free = free_now if not free_now.is_empty() else [lanes[2]]
		prev_row = next_row
		# distanza tra le file: divisa per OBST_MORE rispetto all'inizio (era 17 -> 12)
		# verso la fine le file si allargano fino al +15% (prima a velocita' massima era impossibile saltarne piu' di fila)
		next_row += (lerpf(17.0, 12.0, minf(diff, 1.15)) + rng.randf_range(-1.5, 2.0)) / OBST_MORE * (1.0 + 0.15 * clampf(diff, 0.0, 1.0))


func _check_obstacles() -> void:
	var jh := JUMP_H * sin(PI * clampf(jump_t / JUMP_T, 0.0, 1.0)) if jump_t >= 0.0 else 0.0
	var i := obstacles.size() - 1
	while i >= 0:
		var o := obstacles[i]
		var dz := o.position.z - runner_z
		if dz > 6.0:
			for l in o.get_meta("lights"):
				obst_lights.erase(l)
			o.queue_free()
			obstacles.remove_at(i)
		elif not o.get_meta("hit"):
			var half: float = float(o.get_meta("depth")) * 0.5 + 0.25
			if absf(dz) < half and absf(o.position.x - x_cur) < 0.85:
				var cleared: bool = o.get_meta("low") and jh > 0.34
				if not cleared:
					_hit(o)
		i -= 1


func _hit(o: Node3D) -> void:
	o.set_meta("hit", true)
	adv -= 32.0
	stumble = 0.7
	shake = 1.0
	Forme.sfx(self, "ahia.wav", -3.0, rng.randf_range(0.95, 1.08))
	Forme.sfx(self, "urto.wav", -3.0)
	var names := {"cassonetto": "il cassonetto", "vespa": "la Vespa", "tavolino": "il tavolino del bar", "cassette": "le cassette della frutta", "transenna": "la transenna", "polizia": "l'auto della polizia"}
	hud.notice(tr("AHIA! Hai preso %s!") % tr(str(names.get(str(o.get_meta("kind")), "qualcosa"))))
	# l'ostacolo viene spinto via e si ribalta
	var tw := create_tween().set_parallel(true)
	tw.tween_property(o, "position", o.position + Vector3(rng.randf_range(-0.6, 0.6), 0.0, -1.2), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(o, "rotation", Vector3(rng.randf_range(-0.6, -0.3), rng.randf_range(-0.8, 0.8), rng.randf_range(-0.3, 0.3)), 0.45).set_ease(Tween.EASE_OUT)
	hud.set_meter(maxf(adv, 0.0))


# ------------------------------------------------------------ polizia che insegue

func _place_chaser(delta: float) -> void:
	var gap := lerpf(4.5, 30.0, clampf(adv / 100.0, 0.0, 1.0))
	police_gap = lerpf(police_gap, gap, minf(1.0, delta * 1.5)) if delta > 0.0 else gap
	chaser.position = Vector3(lerpf(chaser.position.x, x_cur * 0.6, minf(1.0, delta * 1.2)), 0.0, runner_z + police_gap + 2.2)
	siren.volume_db = lerpf(-6.0, -20.0, clampf((police_gap - 4.0) / 26.0, 0.0, 1.0))


func _update_lights() -> void:
	# lampeggianti blu alternati (doppio lampo), sull'auto che insegue e su quelle ferme
	var cyc := fmod(t * 2.2, 1.0)
	for group in [chaser_lights, obst_lights]:
		for entry in group:
			var arr: Array = entry
			var sd: float = arr[3]
			var ph := cyc if sd < 0.0 else fmod(cyc + 0.5, 1.0)
			var on := (ph < 0.12) or (ph > 0.2 and ph < 0.32)
			var l := arr[0] as OmniLight3D
			if not is_instance_valid(l):
				continue
			l.light_energy = 3.2 if on else 0.0
			(arr[1] as Node3D).visible = on
			(arr[2] as Node3D).visible = not on


func _animate_street() -> void:
	for m in modules:
		var info: Dictionary = m.get_meta("info")
		for p in info["panni"]:
			var pn := p as Node3D
			var ph: float = pn.get_meta("fase")
			pn.rotation.x = sin(t * 1.6 + ph) * 0.12 + sin(t * 3.7 + ph * 2.0) * 0.04


# ------------------------------------------------------------ finali

func _start_caught() -> void:
	state = S.CAUGHT
	caught_view = true
	end_t = 0.0
	waiting = false
	hud.clear_question()
	hud.notice("TI HANNO PRESO!")
	Forme.sfx(self, "frenata.wav", 0.0)
	music.stop()
	Pausa.stop()


func _update_caught(delta: float) -> void:
	end_t += delta
	speed = move_toward(speed, 0.0, delta * 12.0)
	# mi giro: l'auto inchioda a pochi metri, con i lampeggianti in faccia
	var k := clampf(end_t / 0.9, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	cam.position = Vector3(x_cur, EYE_H - 0.12 * e, runner_z)
	cam.rotation = Vector3(deg_to_rad(-2.0), PI * e, 0.0)
	cam.fov = lerpf(cam.fov, 62.0, minf(1.0, delta * 3.0))
	police_gap = lerpf(police_gap, 3.2, minf(1.0, delta * 2.5))
	chaser.position = Vector3(lerpf(chaser.position.x, x_cur, minf(1.0, delta * 2.0)), 0.0, runner_z + police_gap + 2.2)
	mani.visible = end_t < 0.4
	if end_t > 2.6 and state == S.CAUGHT:
		_finish(false, "I carabinieri ti hanno preso.\nLa mamma, sentendo le sirene: \"Dove sei?! Hai almeno mangiato?!\"")


func _start_escape() -> void:
	state = S.ESCAPED
	end_t = 0.0
	waiting = false
	hud.clear_question()
	hud.notice("LI HAI SEMINATI!")
	Pausa.stop()


func _update_escaped(delta: float) -> void:
	end_t += delta
	speed = move_toward(speed, 0.0, delta * 4.5)
	police_gap += delta * 18.0
	chaser.position.z = runner_z + police_gap + 2.2
	siren.volume_db = lerpf(siren.volume_db, -40.0, minf(1.0, delta * 0.8))
	music.volume_db = lerpf(music.volume_db, -22.0, minf(1.0, delta))
	if end_t > 2.4 and state == S.ESCAPED:
		_finish(true, "Ti sei infilato in un portone e i carabinieri sono passati oltre.\nLa mamma: \"Hai il fiatone... hai mangiato, almeno?\"")


func _finish(win: bool, msg: String) -> void:
	state = S.OVER
	over_t = 0.0
	waiting = false
	won = win
	music.stop()
	ring.stop()
	voice.stop()
	Pausa.stop()
	Forme.sfx(self, "vittoria.wav" if win else "trombone_triste.wav", -2.0)
	if win:
		_save_progress(4, -1)
		siren.stop()
		hud.show_overlay("LIVELLO COMPLETATO!", msg, [["LIVELLO SUCCESSIVO", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "win")
	else:
		hud.show_overlay("GAME OVER", msg, [["RIPROVA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "lose")


# ------------------------------------------------------------ telefonata (domande del gioco + quelle della fuga)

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
		deck.append_array(MainScript.LEVEL_QUESTIONS.get(2, []))
		deck.append_array(MainScript.LEVEL_QUESTIONS.get(2, []))     # quelle della fuga escono piu' spesso
		deck.shuffle()
	cur_q = deck.pop_back()
	order = [0, 1, 2]
	order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(cur_q["a"][order[i]])
	hud.show_question(str(cur_q["q"]), answers)
	hud.set_mood("preoccupata" if ansia > 60.0 else "normale")
	q_limit = lerpf(5.6, 3.6, diff)
	q_timer = q_limit
	waiting = true
	ring.stop()
	_say("preoccupata" if ansia > 60.0 else "parla", 2 if ansia > 60.0 else 4)


func _answer(slot: int) -> void:
	if not waiting:
		return
	waiting = false
	_mom_reacts(int(order[slot]) == int(cur_q["good"]), false, slot)


func _mom_reacts(good: bool, timeout: bool, slot: int) -> void:
	hud.mark_answer(slot, good)
	if good:
		ansia = maxf(0.0, ansia - 12.0)
		hud.set_mood("felice")
		Forme.sfx(self, "giusto.wav", -7.0)
		_say("felice", 2)
		hud.react(MainScript.GOOD_REACTIONS[rng.randi() % MainScript.GOOD_REACTIONS.size()], true)
	else:
		if timeout:
			ansia += 30.0
			hud.set_mood("scioccata")
			_say("scioccata", 2)
			hud.react("PRONTO?? CI SEI?? MADONNA MIA...", false)
		else:
			ansia += 27.0
			hud.set_mood("arrabbiata")
			Forme.sfx(self, "sbagliato.wav", -8.0)
			_say("arrabbiata", 3)
			hud.react(MainScript.BAD_REACTIONS[rng.randi() % MainScript.BAD_REACTIONS.size()], false)
		# l'urlo nell'orecchio ti fa sobbalzare: rallenti e la polizia guadagna terreno
		adv -= 16.0 if not timeout else 20.0
		stumble = maxf(stumble, 0.45)
		shake = maxf(shake, 0.7)
		hud.notice("La mamma urla: perdi il passo!")
	hud.set_ansia(ansia)
	hud.set_meter(maxf(adv, 0.0))
	gap_timer = rng.randf_range(1.2, 2.0)
	get_tree().create_timer(0.6, false).timeout.connect(_after_answer)   # false: si ferma in pausa
	if ansia >= 100.0 and state == S.PLAY:
		_finish(false, "La mamma ha chiamato lei i carabinieri\nper sapere dove sei.\nOra ti cercano in due.")


func _after_answer() -> void:
	if not waiting and state == S.PLAY:
		hud.clear_question()


func _say(style: String, count: int) -> void:
	var st := Forme.audio("mamma_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st == null:
		return
	voice.stop()
	voice.stream = st
	voice.pitch_scale = rng.randf_range(0.97, 1.04)
	voice.play()


# ------------------------------------------------------------ input, salvataggio, menu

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


func _unhandled_input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	if ev == null or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if k == KEY_ESCAPE:
		_go_menu(-1)
		return
	var enter := k == KEY_ENTER or k == KEY_KP_ENTER
	if state == S.INTRO and (enter or k == KEY_SPACE):
		state = S.PLAY
		Pausa.start()
		hud.hide_overlay()
		Forme.sfx(self, "click.wav", -6.0)
		music.play()
		ring.play()
		gap_timer = 2.6
	elif state == S.PLAY:
		if k == KEY_I:
			_answer(0)
		elif k == KEY_O:
			_answer(1)
		elif k == KEY_P:
			_answer(2)
		elif k == KEY_1 or k == KEY_KP_1:
			_answer(0)
		elif k == KEY_2 or k == KEY_KP_2:
			_answer(1)
		elif k == KEY_3 or k == KEY_KP_3:
			_answer(2)
		elif k == KEY_A or k == KEY_LEFT:
			lane = maxi(0, lane - 1)
		elif k == KEY_D or k == KEY_RIGHT:
			lane = mini(2, lane + 1)
		elif (k == KEY_SPACE or k == KEY_W or k == KEY_UP) and jump_t < 0.0:
			jump_t = 0.0
			Forme.sfx(self, "salto.wav", -6.0, rng.randf_range(0.95, 1.05))
	elif state == S.OVER and enter and over_t > 0.6:
		if won:
			# vinto il livello 3: si passa subito al livello 4 (il colloquio, in 3D)
			_save_progress(4, -1)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://colloquio3d.tscn")
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().reload_current_scene()
