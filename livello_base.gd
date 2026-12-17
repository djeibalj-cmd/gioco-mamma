extends Node3D
# BASE COMUNE DEI LIVELLI 6-10: tutto quello che hanno in comune.
#   - la telefonata con la mamma (domande, I / O / P, ansia, voce "gne gne")
#   - il tempo del livello, la schermata iniziale e quella di fine (vittoria / sconfitta)
#   - salvataggio dei progressi, menu, riprova, livello successivo, pausa
# Ogni livello estende questo script e scrive solo la sua sfida:
#   _build_level()              costruisce la scena 3D (luci, camera, oggetti)
#   _after_hud()                barre extra dell'HUD, musica (l'HUD c'e' gia')
#   _update_level(delta, diff)  la sfida, solo durante la partita (diff 0..1 = quanto manca)
#   _animate(delta)             animazioni sempre attive (anche sotto la schermata iniziale)
#   _level_key(k)               tasti propri del livello (oltre a I / O / P)
#   _on_mom_bad(timeout)        cosa succede quando rispondi male alla mamma
#   _time_up()                  tempo finito (di base: hai vinto)

const Demo := preload("res://demo.gd")
const Forme := preload("res://forme.gd")
const Hud := preload("res://hud3d.gd")
const LuciCinema := preload("res://luci_cinema.gd")
const MainScript := preload("res://main.gd")
const SAVE_PATH := "user://save.cfg"
var risposte_numeri := true      # 1 / 2 / 3 rispondono alla mamma come I / O / P (false dove i numeri servono ad altro)
var QUALITY: int = Impostazioni.qualita_livelli()                 # 0 = bassa (PC vecchi), 1 = media, 2 = alta

enum S { INTRO, PLAY, ENDING, OVER }

var state: int = S.INTRO
var rng := RandomNumberGenerator.new()
var hud
var music: AudioStreamPlayer
var voice: AudioStreamPlayer
var ring: AudioStreamPlayer
var t := 0.0
var t_play := 0.0
var won := false

# --- da impostare nel livello (in _init o prima di super._ready)
var level_num := 6
var level_name := "LIVELLO"
var level_time := 60.0
var next_scene := ""               # "" = ultimo livello: dopo la vittoria si torna al menu
var retry_scene := ""              # se non e' vuoto, "RIPROVA" dopo una sconfitta porta qui (invece di ricaricare il livello)
var intro_text := ""
var win_text := "Ce l'hai fatta."
var ansia_lose_text := "La mamma e' gia' sotto casa tua\ncon la parmigiana e il giubbotto."
var mom_questions: Array = []      # domande a tema del livello (si alternano a quelle classiche)
var music_file := ""
var music_db := -10.0
var call_enabled := true

# --- telefonata
var ansia := 0.0
var waiting := false
var q_timer := 0.0
var q_limit := 7.0
var q_slow := 6.0                  # tempo per rispondere all'inizio...
var q_fast := 3.4                  # ...e alla fine del livello
var gap_timer := 2.4
var gap_min := 1.2
var gap_max := 2.2
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []
var deck_lv: Array = []
var good_drop := 12.0
var bad_rise := 26.0
var timeout_rise := 30.0
# luci da cinema (luci_cinema.gd): sfocatura dello sfondo oltre questa distanza (0 = niente) e forza di riempimento/controluce
var dof_lontano := 0.0   # di serie spenta: nei livelli di movimento serve vedere lontano
var luci_forza := 1.0


func _ready() -> void:
	rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X if QUALITY >= 2 else (Viewport.MSAA_2X if QUALITY == 1 else Viewport.MSAA_DISABLED)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_build_level()
	call_deferred("_luci_cinema")
	hud = Hud.new()
	hud.level_title = tr("LIVELLO %d  ·  %s") % [level_num, tr(level_name)]
	_before_hud(hud)
	add_child(hud)
	voice = Forme.player(self, "", 0.0)
	ring = Forme.player(self, "squillo.wav", -7.0)
	if music_file != "":
		music = Forme.player(self, music_file, music_db, true)
	hud.set_ansia(0.0)
	hud.set_time(level_time, level_time)
	_after_hud()
	hud.show_overlay(level_name, intro_text, [["INIZIA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]])


func _luci_cinema() -> void:
	LuciCinema.applica(self, QUALITY, dof_lontano, luci_forza)


# ------------------------------------------------------------ da sovrascrivere

func _build_level() -> void:
	pass


func _before_hud(_h) -> void:
	pass


func _after_hud() -> void:
	pass


func _update_level(_delta: float, _diff: float) -> void:
	pass


func _animate(_delta: float) -> void:
	pass


func _level_key(_k: int) -> void:
	pass


func _on_start() -> void:
	pass


func _on_mom_bad(_timeout: bool) -> void:
	pass


func _on_mom_good() -> void:
	pass


func _time_up() -> void:
	_finish(true, win_text)


# ------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	if state == S.PLAY:
		t_play += delta
		hud.set_time(maxf(0.0, level_time - t_play), level_time)
		var diff := clampf(t_play / level_time, 0.0, 1.0)
		if call_enabled:
			_update_call(delta, diff)
		if state == S.PLAY:
			_update_level(delta, diff)
		if state == S.PLAY and t_play >= level_time:
			_time_up()
	_animate(delta)
	hud.voice = voice.playing if voice.stream != null else hud.talking
	if music != null:
		music.pitch_scale = lerpf(music.pitch_scale, 1.0 + clampf(ansia / 100.0, 0.0, 1.0) * 0.1, minf(1.0, delta * 2.0))


# ------------------------------------------------------------ telefonata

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


func _next_question() -> Dictionary:
	# 2 volte su 3 una domanda a tema del livello, altrimenti una delle classiche
	if not mom_questions.is_empty() and rng.randf() < 0.66:
		if deck_lv.is_empty():
			deck_lv = mom_questions.duplicate()
			deck_lv.shuffle()
		return deck_lv.pop_back()
	if deck.is_empty():
		deck = MainScript.QUESTIONS.duplicate()
		deck.shuffle()
	return deck.pop_back()


func _ask(diff: float) -> void:
	cur_q = _next_question()
	order = [0, 1, 2]
	order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(cur_q["a"][order[i]])
	hud.show_question(str(cur_q["q"]), answers)
	hud.set_mood("preoccupata" if ansia > 60.0 else "normale")
	q_limit = lerpf(q_slow, q_fast, diff)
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
		ansia = maxf(0.0, ansia - good_drop)
		hud.set_mood("felice")
		Forme.sfx(self, "giusto.wav", -6.0)
		_say("felice", 2)
		hud.react(MainScript.GOOD_REACTIONS[rng.randi() % MainScript.GOOD_REACTIONS.size()], true)
		_on_mom_good()
	else:
		if timeout:
			ansia += timeout_rise
			hud.set_mood("scioccata")
			_say("scioccata", 2)
			hud.react("PRONTO?? CI SEI?? MADONNA MIA...", false)
		else:
			ansia += bad_rise
			hud.set_mood("arrabbiata")
			Forme.sfx(self, "sbagliato.wav", -8.0)
			_say("arrabbiata", 3)
			hud.react(MainScript.BAD_REACTIONS[rng.randi() % MainScript.BAD_REACTIONS.size()], false)
		_on_mom_bad(timeout)
	hud.set_ansia(ansia)
	gap_timer = rng.randf_range(gap_min, gap_max)
	get_tree().create_timer(0.6, false).timeout.connect(_after_answer)
	if ansia >= 100.0 and state == S.PLAY:
		_finish(false, ansia_lose_text)


func _after_answer() -> void:
	if not waiting and state == S.PLAY:
		hud.clear_question()


# Voce cartoon della mamma ("gne gne gne"): una delle registrazioni dell'umore, a caso
func _say(style: String, count: int) -> void:
	var st := Forme.audio("mamma_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st == null:
		return
	voice.stop()
	voice.stream = st
	voice.pitch_scale = rng.randf_range(0.96, 1.06)
	voice.play()


# ------------------------------------------------------------ inizio e fine

func _start() -> void:
	state = S.PLAY
	Pausa.start()
	hud.hide_overlay()
	Forme.sfx(self, "click.wav", -6.0)
	if music != null and not music.playing:
		music.play()
	ring.play()
	gap_timer = 2.4
	_on_start()


# il livello sta finendo (animazione di caduta, ecc.): niente piu' domande ne' comandi
func _begin_ending() -> void:
	state = S.ENDING
	waiting = false
	hud.clear_question()


func _finish(win: bool, msg: String) -> void:
	if state == S.OVER:
		return
	state = S.OVER
	Pausa.stop()
	waiting = false
	won = win
	if music != null:
		music.stop()
	ring.stop()
	voice.stop()
	hud.clear_question()
	Forme.sfx(self, "vittoria.wav" if win else "trombone_triste.wav", -2.0)
	if win and Demo.ATTIVA:
		# demo: niente livello successivo, invito alla lista dei desideri
		next_scene = ""
		hud.show_overlay(tr("FINE DELLA DEMO"), msg + "\n\n" + tr("Ti è piaciuto? Il gioco completo ha 15 livelli e tutti i boss.\nE in arrivo tanti nuovi livelli, aggiornamenti e DLC GRATUITI!\nAggiungi RISPONDI ALLA MAMMA alla lista dei desideri su Steam!"), [["MENU", KEY_ENTER, true]], "win")
	elif win:
		_save_progress(level_num + 1, -1)
		if next_scene != "":
			hud.show_overlay("LIVELLO COMPLETATO!", msg, [["LIVELLO SUCCESSIVO", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "win")
		else:
			hud.show_overlay("HAI FINITO IL GIOCO!", msg, [["MENU", KEY_ENTER, true]], "win")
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
	Pausa.stop()


func _go_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://home3d.tscn")


func _unhandled_input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	if ev == null or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if k == KEY_ESCAPE:
		_go_menu()
		return
	var enter := k == KEY_ENTER or k == KEY_KP_ENTER
	if state == S.INTRO and enter:
		_start()
	elif state == S.PLAY:
		match k:
			KEY_I:
				_answer(0)
			KEY_O:
				_answer(1)
			KEY_P:
				_answer(2)
			KEY_1, KEY_KP_1, KEY_2, KEY_KP_2, KEY_3, KEY_KP_3:
				# nei livelli dove si cammina con WASD si risponde anche con 1 / 2 / 3
				if risposte_numeri:
					_answer({KEY_1: 0, KEY_KP_1: 0, KEY_2: 1, KEY_KP_2: 1, KEY_3: 2, KEY_KP_3: 2}[k])
				else:
					_level_key(k)
			_:
				_level_key(k)
	elif state == S.OVER and enter:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if won:
			if next_scene != "":
				get_tree().change_scene_to_file(next_scene)
			else:
				_go_menu()
		elif retry_scene != "":
			get_tree().change_scene_to_file(retry_scene)
		else:
			get_tree().reload_current_scene()


# ------------------------------------------------------------ aiuti per costruire le scene

func make_env(props: Dictionary, sky_props: Dictionary) -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, sky_props)
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY, "ambient_light_energy": 0.5,
		"reflected_light_source": Environment.REFLECTION_SOURCE_SKY,
		"tonemap_mode": Environment.TONE_MAPPER_ACES, "tonemap_exposure": 1.0,
		"glow_enabled": true, "glow_intensity": 0.7, "glow_strength": 1.0, "glow_bloom": 0.06, "glow_hdr_threshold": 1.0,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"adjustment_enabled": true, "adjustment_contrast": 1.08, "adjustment_saturation": 1.06,
	})
	# NEBBIA come il livello 1 (prima la base non la metteva: livelli piatti, senza profondita').
	# Il colore parte dall'orizzonte del cielo del livello; ogni livello puo' cambiare tutto passando
	# in props: fog_light_color, fog_density, fog_sky_affect, volumetric_fog_density / _albedo / _length,
	# tonemap_exposure, adjustment_contrast, adjustment_saturation (props vince sempre).
	var orizz: Color = sky_props.get("sky_horizon_color", Color(0.5, 0.5, 0.55))
	Forme.put(env, {
		"fog_enabled": true, "fog_light_color": orizz * 0.55, "fog_light_energy": 1.0,
		"fog_density": 0.006, "fog_sky_affect": 0.35, "fog_aerial_perspective": 0.25,
	})
	if QUALITY >= 1:
		Forme.put(env, {"ssao_enabled": true, "ssao_radius": 1.0, "ssao_intensity": 1.8, "ssao_power": 1.5})
		# foschia volumetrica leggera: i raggi delle luci si vedono nell'aria (in qualita' Bassa resta spenta)
		Forme.put(env, {
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.01,
			"volumetric_fog_albedo": orizz.lerp(Color(1, 1, 1), 0.7), "volumetric_fog_anisotropy": 0.5,
			"volumetric_fog_length": 24.0, "volumetric_fog_sky_affect": 0.3,
		})
	if QUALITY >= 2:
		# come il livello 1: luce che rimbalza tra le superfici e riflessi veri su pavimenti e oggetti lucidi
		Forme.put(env, {"ssil_enabled": true, "ssil_radius": 2.5, "ssil_intensity": 0.9,
			"ssr_enabled": true, "ssr_max_steps": 48, "ssr_fade_in": 0.15, "ssr_fade_out": 2.0})
	Forme.put(env, props)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	return env


func make_camera(fov: float, far: float = 120.0) -> Camera3D:
	var cam := Camera3D.new()
	Forme.put(cam, {"fov": fov, "near": 0.02, "far": far, "current": true})
	return cam
