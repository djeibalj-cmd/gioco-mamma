extends Node3D
# LIVELLO 2 IN 3D: L'APPUNTAMENTO (visuale in prima persona, seduto al tavolo)
# Prima cena con Giulia. La mamma chiama: hai l'auricolare, ma il telefono e' nascosto
# sotto il tavolo. Per leggere le risposte devi abbassare lo sguardo... ma quando Giulia
# ti guarda devi guardarla negli occhi, altrimenti si offende.
#   SPAZIO (o S / freccia giu', tenuto premuto): guardi il telefono
#   I / O / P: rispondi alla mamma          ESC: torna al menu

const Forme := preload("res://forme.gd")
const Sala := preload("res://sala3d.gd")
const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")
const Hud := preload("res://hud3d.gd")
const MainScript := preload("res://main.gd")

# --- qualita' grafica: 0 = bassa (PC vecchi), 1 = media, 2 = alta
const QUALITY := 2

const LEVEL_TIME := 60.0
const EYE := Vector3(0.0, 1.22, 0.0)
const FOV_UP := 44.0           # guardi lei (inquadratura stretta sul suo viso)
const FOV_DOWN := 58.0          # guardi il telefono
const PITCH_UP := -8.0
const PITCH_DOWN := -70.0       # il telefono e' in grembo, appena sotto il bordo del tavolo
const PHONE_POS := Vector3(0.0, 0.73, -0.15)
const SAVE_PATH := "user://save.cfg"
const START_INTEREST := 60.0
const PINK := Color(1.0, 0.82, 0.9)

const GIULIA_LINES := [
	"Allora... cosa fai nella vita?",
	"Io adoro viaggiare. Tu dove sei stato?",
	"Ho un gatto che si chiama Brad Pitt.",
	"Il mio ex chiamava sua madre ogni ora. Assurdo, no?",
	"Che bel posto! L'hai scelto tu?",
	"Mi piacciono gli uomini indipendenti.",
	"Ti piace il vino rosso? A me tantissimo.",
	"Sai che faccio yoga alle sei di mattina?",
	"Secondo te e' troppo presto per il dolce?",
	"Hai uno sguardo interessante, sai?",
	"Io e mia madre ci sentiamo una volta al mese. Tu?",
	"Quindi vivi da solo, giusto?",
]
const CAUGHT_LINES := [
	"Ehm... mi stai ascoltando?",
	"Il telefono e' piu' interessante di me?",
	"Pronto? Io sono qui!",
	"Stai scrivendo a un'altra?!",
	"Che c'e' di cosi' importante la' sotto?",
]
const MOM_HEARD := [
	"Ma... e' tua madre che urla?",
	"Chi e' che grida? Tua madre?!",
	"Tutto bene? Ti sento parlare da solo...",
	"Hai l'auricolare? Con chi parli?!",
]
const LAUGH_LINES := ["Ahah, sei proprio simpatico!", "Smettila, mi fai ridere!", "Ahahah! Ma dai!"]
const DISTRACTIONS := ["menu", "beve", "capelli", "cameriere", "telefono"]
const DISTRACT_TEXT := {
	"menu": "Giulia legge il menu dei dolci",
	"beve": "Giulia beve un sorso di vino",
	"capelli": "Giulia si sistema i capelli",
	"cameriere": "Giulia chiama il cameriere",
	"telefono": "Giulia guarda il suo telefono",
}

enum S { INTRO, PLAY, ENDING, OVER }

var state: int = S.INTRO
var rng := RandomNumberGenerator.new()
var t := 0.0
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var hud
var giulia
var sala := {}

var t_play := 0.0
var look_amt := 0.0            # 0 = guardi lei, 1 = guardi il telefono
var peek_was := false
var shake := 0.0
var won := false
var over_t := 0.0

# Giulia: "attenta" (ti guarda e parla) oppure "distratta"
var phase := "attenta"
var phase_t := 0.0
var phase_len := 3.0
var warned := false
var caught := false
var lines_deck: Array = []
var last_act := ""

var interest := START_INTEREST
var ansia := 0.0
var waiting := false
var q_timer := 0.0
var q_limit := 7.0
var gap_timer := 1.5
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []

var end_t := 0.0
var end_step := 0

var music: AudioStreamPlayer
var ambience: AudioStreamPlayer
var voice: AudioStreamPlayer       # la mamma nell'auricolare
var her_voice: AudioStreamPlayer   # Giulia
var ring: AudioStreamPlayer
var heart: AudioStreamPlayer
var heart_t := 0.0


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
	sala = Sala.build(self, QUALITY)
	_build_me()
	giulia = Ragazza.new()
	giulia.position = Vector3(0, 0, Sala.GIULIA_Z)
	add_child(giulia)
	giulia.look_target = EYE
	giulia.set_mode("ascolta")
	_build_camera()
	hud = Hud.new()
	hud.level_title = "LIVELLO 2  ·  L'APPUNTAMENTO"
	hud.notice_y = 455.0
	add_child(hud)
	hud.show_meter("INTERESSE DI GIULIA", Color(0.95, 0.35, 0.55))
	hud.set_meter(interest)
	music = Forme.player(self, "musica_livello2.ogg", -9.0, true)
	ambience = Forme.player(self, "brusio_ristorante.ogg", -14.0, true)
	voice = Forme.player(self, "", 0.0)
	her_voice = Forme.player(self, "", -3.0)
	ring = Forme.player(self, "squillo.wav", -8.0)
	heart = Forme.player(self, "cuore.wav", -4.0)
	ambience.play()
	music.play()
	music.volume_db = -16.0
	hud.set_ansia(0.0)
	hud.set_time(LEVEL_TIME, LEVEL_TIME)
	hud.show_overlay("L'APPUNTAMENTO", "Prima cena con Giulia, al ristorante \"Amore Mio\".\nProprio adesso... ti chiama la mamma.\nHai l'auricolare, ma il telefono e' in grembo.\n\nSPAZIO (tienilo premuto)    guardi il telefono\nI / O / P    rispondi alla mamma\n\nQuando Giulia ti guarda, guardala negli occhi!\nNon far preoccupare la mamma. Resisti 60 secondi.\n\nINVIO per iniziare   ·   ESC menu")


# ------------------------------------------------------------ ambiente, camera, il mio corpo

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, {
		"sky_top_color": Color(0.16, 0.09, 0.08), "sky_horizon_color": Color(0.32, 0.18, 0.12),
		"ground_bottom_color": Color(0.08, 0.05, 0.04), "ground_horizon_color": Color(0.28, 0.16, 0.1),
		"sky_energy_multiplier": 0.7,
	})
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY,
		"ambient_light_energy": 0.45,
		"reflected_light_source": Environment.REFLECTION_SOURCE_SKY,
		"tonemap_mode": Environment.TONE_MAPPER_ACES,
		"tonemap_exposure": 1.1,
		"glow_enabled": true,
		"glow_intensity": 0.8,
		"glow_strength": 1.0,
		"glow_bloom": 0.08,
		"glow_hdr_threshold": 0.95,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"fog_enabled": true,
		"fog_light_color": Color(0.14, 0.07, 0.05),
		"fog_light_energy": 1.0,
		"fog_density": 0.035,
		"fog_sky_affect": 1.0,
		"adjustment_enabled": true,
		"adjustment_contrast": 1.08,
		"adjustment_saturation": 1.08,
	})
	if QUALITY >= 1:
		Forme.put(env, {
			"ssao_enabled": true, "ssao_radius": 0.8, "ssao_intensity": 1.8, "ssao_power": 1.5,
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.012,
			"volumetric_fog_albedo": Color(1.0, 0.9, 0.8), "volumetric_fog_anisotropy": 0.5,
			"volumetric_fog_length": 18.0,
		})
	if QUALITY >= 2:
		Forme.put(env, {
			"ssil_enabled": true, "ssil_radius": 2.0, "ssil_intensity": 0.9,
			"ssr_enabled": true, "ssr_max_steps": 48, "ssr_fade_in": 0.15, "ssr_fade_out": 2.0,
		})
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# luce calda morbida sul viso di lei (come il riflesso delle candele sulla tovaglia)
	var key := OmniLight3D.new()
	key.position = Vector3(0.25, 0.95, -0.95)
	Forme.put(key, {"light_color": Color(1.0, 0.7, 0.5), "light_energy": 0.55, "omni_range": 1.4, "omni_attenuation": 1.5, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	add_child(key)
	# luce fredda dalle finestre (contrasto)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.6, 1.7, -1.2)
	Forme.put(fill, {"light_color": Color(0.5, 0.6, 1.0), "light_energy": 0.35, "omni_range": 3.0, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	add_child(fill)


func _build_camera() -> void:
	cam = Camera3D.new()
	Forme.put(cam, {"fov": FOV_UP, "near": 0.02, "far": 40.0, "current": true})
	cam.position = EYE
	cam.rotation_degrees = Vector3(PITCH_UP, 0, 0)
	add_child(cam)
	cam_attr = CameraAttributesPractical.new()
	Forme.put(cam_attr, {"dof_blur_far_enabled": QUALITY >= 1, "dof_blur_far_distance": 2.3, "dof_blur_far_transition": 3.0, "dof_blur_amount": 0.07,
		"dof_blur_near_enabled": false})
	cam.attributes = cam_attr


# Il mio corpo seduto: busto con camicia, cravatta e giacca, gambe, tovagliolo, mani col telefono.
func _build_me() -> void:
	var shirt := Forme.mat("camicia_io", "camicia", {"normal_scale": 0.6, "albedo_color": Color(0.78, 0.86, 1.0)})
	var jacket := Forme.mat("giacca_io", "", {"albedo_color": Color(0.07, 0.08, 0.11), "roughness": 0.75, "rim_enabled": true, "rim": 0.2})
	var trousers := Forme.mat("pantaloni_io", "", {"albedo_color": Color(0.1, 0.1, 0.12), "roughness": 0.8})
	var tie := Forme.mat("cravatta_io", "", {"albedo_color": Color(0.45, 0.04, 0.08), "roughness": 0.4})
	var skin := Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var napkin := Forme.mat("tovagliolo_io", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)})
	var me := Node3D.new()
	me.name = "Io"
	add_child(me)
	Forme.mi(me, Forme.capsule(0.17, 0.52), shirt, Vector3(0, 0.82, 0.08), Vector3(-4, 0, 0), Vector3(1.0, 1.0, 0.62))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(me, Forme.capsule(0.085, 0.52), jacket, Vector3(sd * 0.125, 0.82, 0.07), Vector3(-4, 0, sd * 4.0), Vector3(1.0, 1.0, 0.85))
		_limb(me, Vector3(sd * 0.1, 0.57, 0.06), Vector3(sd * 0.115, 0.6, -0.44), 0.078, trousers)
	Forme.mi(me, Forme.box(0.05, 0.34, 0.012), tie, Vector3(0, 0.95, -0.03), Vector3(-6, 0, 0))
	Forme.mi(me, Forme.box(0.36, 0.008, 0.3), napkin, Vector3(0, 0.665, -0.23), Vector3(0, 3, 0))
	# telefono in mano, schermo verso gli occhi
	var n := (EYE - PHONE_POS).normalized()
	var bx := Vector3.RIGHT
	var by := n.cross(bx).normalized()
	var phone := Node3D.new()
	phone.transform = Transform3D(Basis(bx, by, n), PHONE_POS)
	me.add_child(phone)
	var body := Forme.mat("telefono_io", "", {"albedo_color": Color(0.03, 0.03, 0.035), "metallic": 0.6, "roughness": 0.15})
	Forme.mi(phone, Forme.box(0.074, 0.156, 0.008), body)
	var scr_m := StandardMaterial3D.new()
	scr_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_m.albedo_texture = Forme.tex("schermo_a.jpg")
	scr_m.albedo_color = Color(1.1, 1.1, 1.1)
	Forme.mi(phone, Forme.quad(0.068, 0.148), scr_m, Vector3(0, 0, 0.0042), Vector3.ZERO, Vector3.ONE, false)
	var glow := OmniLight3D.new()
	glow.position = PHONE_POS + n * 0.08
	Forme.put(glow, {"light_color": Color(0.55, 0.8, 0.7), "light_energy": 0.25, "omni_range": 0.45, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	me.add_child(glow)
	# mani (le stesse mani scolpite di Giulia, un po' piu' grandi e senza smalto):
	# la destra regge il telefono da dietro (si vedono il palmo sotto e il pollice), la sinistra e' sul tovagliolo
	var hands := [
		[Ragazza._mesh(GD.MANO_PIATTA, false), PHONE_POS - by * 0.12 - n * 0.016 + bx * 0.008, by, n, Vector3(0.21, 0.79, 0.03)],
		[Ragazza._mesh(GD.MANO_PIATTA, true), Vector3(-0.15, 0.69, -0.13), Vector3(0.25, 0.0, -1.0), Vector3(0.0, -1.0, 0.0), Vector3(-0.21, 0.79, 0.03)],
	]
	for hd in hands:
		var wrist: Vector3 = hd[1]
		var fwd: Vector3 = (hd[2] as Vector3).normalized()
		var palm: Vector3 = hd[3]
		palm = (palm - fwd * palm.dot(fwd)).normalized()
		var hx := fwd.cross(palm).normalized()
		var h := MeshInstance3D.new()
		h.mesh = hd[0]
		h.material_override = skin
		h.transform = Transform3D(Basis(hx, fwd, palm).scaled(Vector3(1.12, 1.12, 1.12)), wrist)
		me.add_child(h)
		var elbow: Vector3 = hd[4]
		_limb(me, elbow, wrist - fwd * 0.012, 0.042, jacket)
		var cuff := Forme.mi(me, Forme.cyl(0.036, 0.036, 0.025, 20), shirt)
		_place_between(cuff, wrist - fwd * 0.03, wrist - fwd * 0.005)


func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = a.distance_to(b) + r * 2.0
	m.radial_segments = 20
	m.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	parent.add_child(mi)
	_place_between(mi, a, b)


func _place_between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var ref := Vector3.BACK
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	n.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


# ------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	var want_down := false
	if state == S.PLAY:
		want_down = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
		_update_play(delta)
	elif state == S.ENDING:
		_update_ending(delta)
	elif state == S.OVER:
		over_t += delta
		if over_t > 2.6 and giulia.mode == "ride":
			giulia.set_mode("ascolta")
	if want_down != peek_was:
		peek_was = want_down
		Forme.sfx(self, "fruscio.wav", -10.0, rng.randf_range(0.9, 1.1))
	look_amt = move_toward(look_amt, 1.0 if want_down else 0.0, delta * 4.5)
	hud.set_peek(look_amt > 0.65 or state == S.INTRO)
	_update_camera(delta)
	hud.voice = voice.playing if voice.stream != null else hud.talking
	if giulia.mode == "parla" and not her_voice.playing and phase_t > 0.4:
		giulia.talking = false
		giulia.set_mode("ascolta")
	if state != S.PLAY:
		giulia.talking = giulia.talking and her_voice.playing
	music.pitch_scale = lerpf(music.pitch_scale, 1.0 + clampf(ansia / 100.0, 0.0, 1.0) * 0.12, minf(1.0, delta * 2.0))
	if state == S.PLAY:
		music.volume_db = lerpf(music.volume_db, -9.0, minf(1.0, delta))
	var stress := maxf(ansia / 100.0, clampf((35.0 - interest) / 35.0, 0.0, 1.0))
	hud.set_stress(stress * (1.0 if state == S.PLAY else 0.3))
	_animate_room(delta)


func _update_camera(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 2.5)
	var e := look_amt * look_amt * (3.0 - 2.0 * look_amt)
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.012
	var breath := sin(t * 1.3) * 0.004
	cam.position = EYE + Vector3(0, breath - 0.04 * e, -0.03 * e) + sh
	var pitch := lerpf(PITCH_UP, PITCH_DOWN, e)
	cam.fov = lerpf(FOV_UP, FOV_DOWN, e)
	cam.rotation = Vector3(deg_to_rad(pitch) + sh.y * 0.5, sin(t * 0.37) * 0.006 * (1.0 - e), sh.x * 0.6)
	# messa a fuoco: su di lei (1.4 m) oppure sul telefono vicino
	if cam_attr.dof_blur_far_enabled:
		cam_attr.dof_blur_far_distance = lerpf(2.3, 0.9, e)


func _animate_room(_delta: float) -> void:
	for f in sala["fiamme"]:
		var arr: Array = f
		var l := arr[0] as OmniLight3D
		var base: float = arr[1]
		var flick := 0.88 + 0.08 * sin(t * 11.0 + base * 7.0) + 0.05 * sin(t * 23.0 + base * 3.0)
		l.light_energy = base * flick
		if arr.size() > 2:
			var fl := arr[2] as Node3D
			fl.scale = Vector3(0.75, 2.1 * (0.9 + 0.1 * flick), 0.75)
	for h in sala["teste"]:
		var hn := h as Node3D
		var ph: float = hn.get_meta("fase", 0.0)
		hn.rotation = Vector3(sin(t * 0.8 + ph) * 0.08, sin(t * 0.5 + ph * 2.0) * 0.25, sin(t * 0.6 + ph) * 0.04)


func _update_play(delta: float) -> void:
	t_play += delta
	hud.set_time(LEVEL_TIME - t_play, LEVEL_TIME)
	if t_play >= LEVEL_TIME:
		giulia.set_mode("ride")
		_her_say("ride", 2, "Sei strano... ma mi piaci. Ecco il mio numero!")
		_finish(true, "Arriva il tiramisu'. Giulia ti scrive il numero sul tovagliolo.\nLa mamma: \"Quando me la presenti?!\"")
		return
	var diff := clampf(t_play / LEVEL_TIME, 0.0, 1.0)
	_update_giulia(delta, diff)
	_update_call(delta, diff)
	if state != S.PLAY:
		return      # la mamma ha appena fatto perdere la partita
	interest = clampf(interest, 0.0, 100.0)
	hud.set_meter(interest)
	# battito del cuore quando lei sta per andarsene
	heart_t -= delta
	if interest < 25.0 and heart_t <= 0.0:
		heart.play()
		heart_t = 0.55 + interest / 40.0
	if interest <= 0.0:
		_start_ending()


# ------------------------------------------------------------ Giulia: attenta / distratta

func _update_giulia(delta: float, diff: float) -> void:
	phase_t += delta
	var down := look_amt > 0.5
	if phase == "attenta":
		if down:
			interest -= (18.0 + 12.0 * diff) * delta
			if not caught:
				caught = true
				giulia.talking = false
				her_voice.stop()
				giulia.set_mode("offesa")
				_her_say("offesa", 2, CAUGHT_LINES[rng.randi() % CAUGHT_LINES.size()])
				hud.notice("TI HA BECCATO!")
				shake = maxf(shake, 0.4)
		else:
			interest += 2.6 * delta
		if phase_t >= phase_len:
			_start_distraction(diff)
	else:
		interest -= 0.5 * delta
		if not warned and phase_t >= phase_len - 0.9:
			warned = true
			giulia.set_mode("ascolta")
			hud.notice("GIULIA STA PER GUARDARTI!")
		if phase_t >= phase_len:
			_start_attention(diff)


func _start_attention(diff: float) -> void:
	phase = "attenta"
	phase_t = 0.0
	phase_len = rng.randf_range(2.6, 3.8) + diff * 0.8
	caught = false
	warned = false
	if look_amt > 0.5:
		# ti trova gia' col naso nel telefono
		return
	if interest > 72.0 and rng.randf() < 0.3:
		giulia.set_mode("ride")
		_her_say("ride", 2, LAUGH_LINES[rng.randi() % LAUGH_LINES.size()])
		return
	if lines_deck.is_empty():
		lines_deck = GIULIA_LINES.duplicate()
		lines_deck.shuffle()
	giulia.set_mode("parla")
	giulia.talking = true
	_her_say("parla", 4, str(lines_deck.pop_back()))


func _start_distraction(diff: float) -> void:
	phase = "distratta"
	phase_t = 0.0
	var act: String = DISTRACTIONS[rng.randi() % DISTRACTIONS.size()]
	if act == last_act:
		act = DISTRACTIONS[(DISTRACTIONS.find(act) + 1) % DISTRACTIONS.size()]
	last_act = act
	# durate pensate sulle animazioni: il bicchiere deve essere gia' sul tavolo quando lei si rigira
	match act:
		"beve":
			phase_len = rng.randf_range(3.6, 3.9)
		"capelli":
			phase_len = 2.9 - diff * 0.3
		_:
			phase_len = rng.randf_range(3.0, 3.8) - diff * 0.6
	warned = false
	giulia.talking = false
	her_voice.stop()
	giulia.set_mode(act)
	hud.say("", str(DISTRACT_TEXT[act]) + "...", Color(0.85, 0.9, 1.0, 0.9))


func _her_say(style: String, count: int, line: String) -> void:
	var st := Forme.audio("lei_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st != null:
		her_voice.stop()
		her_voice.stream = st
		her_voice.pitch_scale = rng.randf_range(0.97, 1.04)
		her_voice.play()
	hud.say("Giulia", line, PINK)


# ------------------------------------------------------------ telefonata (stesse domande del gioco, piu' quelle dell'appuntamento)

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
		deck.append_array(MainScript.LEVEL_QUESTIONS.get(1, []))
		deck.shuffle()
	cur_q = deck.pop_back()
	order = [0, 1, 2]
	order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(cur_q["a"][order[i]])
	hud.show_question(str(cur_q["q"]), answers)
	hud.set_mood("preoccupata" if ansia > 60.0 else "normale")
	q_limit = lerpf(7.5, 5.0, diff)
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
		Forme.sfx(self, "giusto.wav", -8.0)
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
			Forme.sfx(self, "sbagliato.wav", -9.0)
			_say("arrabbiata", 3)
			hud.react(MainScript.BAD_REACTIONS[rng.randi() % MainScript.BAD_REACTIONS.size()], false)
		# la mamma urla cosi' forte che la sente anche Giulia: si gira a guardarti
		shake = 1.0
		interest -= 10.0
		if state == S.PLAY:
			_her_say("offesa", 2, MOM_HEARD[rng.randi() % MOM_HEARD.size()])
			phase = "attenta"
			phase_t = 0.0
			phase_len = 2.4
			caught = look_amt > 0.5
			warned = false
			giulia.talking = false
			giulia.set_mode("offesa")
	hud.set_ansia(ansia)
	gap_timer = rng.randf_range(1.2, 2.2)
	get_tree().create_timer(0.6, false).timeout.connect(_after_answer)   # false: si ferma in pausa
	if ansia >= 100.0:
		giulia.set_mode("offesa")
		_finish(false, "La mamma e' entrata nel ristorante\ncol cappotto sopra la vestaglia.\nSi e' seduta al vostro tavolo e ha ordinato per tutti.")


func _after_answer() -> void:
	if not waiting and state == S.PLAY:
		hud.clear_question()


# Voce cartoon della mamma ("gne gne gne") nell'auricolare.
func _say(style: String, count: int) -> void:
	var st := Forme.audio("mamma_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st == null:
		return
	voice.stop()
	voice.stream = st
	voice.pitch_scale = rng.randf_range(0.96, 1.06)
	voice.play()


# ------------------------------------------------------------ fine: vino in faccia, vittoria, sconfitta

func _start_ending() -> void:
	state = S.ENDING
	end_t = 0.0
	end_step = 0
	waiting = false
	hud.clear_question()
	giulia.talking = false
	giulia.set_mode("vino")
	_her_say("offesa", 2, "Sai cosa? Goditi la tua telefonata!")


func _update_ending(delta: float) -> void:
	end_t += delta
	if end_step == 0 and end_t > 0.62:
		end_step = 1
		hud.splash()
		Forme.sfx(self, "splat.wav", -2.0, 1.3)
		shake = 1.0
	if end_step == 1 and end_t > 1.7:
		end_step = 2
		giulia.visible = false
		Forme.sfx(self, "sedia.wav", -3.0)
	if end_step == 2 and end_t > 2.9:
		end_step = 3
		_finish(false, "Giulia ti ha tirato il vino in faccia e se n'e' andata.\nIl conto lo paghi tu.\nLa mamma: \"Meglio cosi', non era quella giusta.\"")


func _finish(win: bool, msg: String) -> void:
	state = S.OVER
	Pausa.stop()
	over_t = 0.0
	waiting = false
	won = win
	music.stop()
	ring.stop()
	voice.stop()
	heart.stop()
	Forme.sfx(self, "vittoria.wav" if win else "trombone_triste.wav", -2.0)
	if win:
		_save_progress(3, -1)
		hud.show_overlay("LIVELLO COMPLETATO!", msg + "\n\nINVIO  livello successivo\nESC  menu")
	else:
		hud.show_overlay("GAME OVER", msg + "\n\nINVIO  riprova\nESC  menu")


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
		ring.play()
		gap_timer = 3.2
		_start_attention(0.0)
		phase_len = 2.2      # la prima domanda della mamma arriva mentre lei e' distratta
	elif state == S.PLAY:
		if k == KEY_I:
			_answer(0)
		elif k == KEY_O:
			_answer(1)
		elif k == KEY_P:
			_answer(2)
	elif state == S.OVER and enter and over_t > 0.6:
		if won:
			# il livello 3 e' ancora nella versione 2D (main.tscn)
			_go_menu(2)
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().reload_current_scene()
