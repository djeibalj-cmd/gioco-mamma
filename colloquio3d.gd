extends Node3D
# LIVELLO 4 IN 3D: IL COLLOQUIO (prima persona, seduto davanti alla scrivania)
# Colloquio per il posto fisso al "Gruppo Vettori". Fa caldo, sei agitatissimo e sudi.
# La selezionatrice (Dott.ssa Ferraris) ti fa domande; intanto la mamma ti chiama nell'auricolare.
#   SPAZIO (tenuto premuto): ti asciughi la fronte col fazzoletto... ma NON mentre lei ti guarda
#   1 / 2 / 3: rispondi alla selezionatrice          I / O / P: rispondi alla mamma
# Si perde se il SUDORE arriva a 100, se l'IMPRESSIONE scende a 0 o se l'ansia della mamma arriva a 100.
#
# Il ritmo: lei alterna momenti in cui ti guarda (e ti fa una domanda) a momenti in cui e' distratta
# (legge il curriculum, scrive appunti, guarda il portatile o il telefono). Prima di rialzare gli occhi
# posa quello che ha in mano e solleva la testa a meta': quello e' il segnale per smettere di asciugarti.
# Piu' passa il tempo, piu' sudi in fretta, piu' le sue distrazioni sono brevi e piu' il segnale e' corto.

const Forme := preload("res://forme.gd")
const LuciCinema := preload("res://luci_cinema.gd")
const Ufficio := preload("res://ufficio3d.gd")
const Ragazza := preload("res://ragazza.gd")
const Hud := preload("res://hud3d.gd")
const IoColloquio := preload("res://io_colloquio.gd")
const MainScript := preload("res://main.gd")

# --- qualita' grafica: 0 = bassa (PC vecchi), 1 = media, 2 = alta
var QUALITY: int = Impostazioni.qualita_livelli()

const LEVEL_TIME := 60.0
const EYE := Vector3(0.0, 1.22, 0.0)
const PITCH := -6.0
const PITCH_WIPE := -10.0
var shake_look := 0.0
const FOV := 46.0
const SAVE_PATH := "user://save.cfg"
const BLUE := Color(0.72, 0.82, 1.0)

# --- taratura della difficolta' (vedi PASSAGGIO_CONSEGNE.md: provata con il bot)
const START_SWEAT := 20.0
const START_IMPRESSION := 50.0
const SWEAT_BASE := 7.0          # sudore al secondo all'inizio...
const SWEAT_RAMP := 8.0          # ...piu' questo alla fine
const SWEAT_ANSIA := 3.0         # in piu' con la mamma al 100% di ansia
const SWEAT_QUESTION := 1.8      # in piu' mentre una domanda aspetta risposta (ognuna)
const SWEAT_SPEED := 0.5        # il sudore cresce a META' velocita' (prima era impossibile, decisione dell'utente)
const WIPE_RATE := 36.0          # sudore tolto al secondo col fazzoletto sulla fronte
const CAUGHT_HIT := 17.0         # impressione persa quando ti becca col fazzoletto
const CAUGHT_DRAIN := 12.0       # ...e al secondo finche' continui
const GOOD_IMP := 5.0
const BAD_IMP := 16.0
const LATE_IMP := 18.0
const MOM_HEARD_IMP := 6.0
const WARN_EASY := 0.5          # durata del segnale "sta per guardarti" all'inizio...
const WARN_HARD := 0.3           # ...e alla fine
const DISTRACT_MIN := 2.1        # durata delle sue distrazioni (secondi, all'inizio)...
const DISTRACT_MAX := 2.8
const DISTRACT_SHRINK := 0.8     # ...quanto si accorciano alla fine
const DISTRACT_FLOOR := 1.9      # mai sotto (le pose hanno bisogno di ~0.5 s per arrivare)
const IQ_TIME0 := 5.2            # secondi per rispondere alla selezionatrice (inizio / fine)
const IQ_TIME1 := 3.6
const MQ_TIME0 := 6.5            # secondi per rispondere alla mamma (inizio / fine)
const MQ_TIME1 := 4.4
const MQ_GAP0 := 1.0             # pausa tra una domanda della mamma e la successiva
const MQ_GAP1 := 2.0
const CALM_GAIN := 0.2           # impressione guadagnata al secondo se ti guarda e sei composto

const INTERVIEW := [
	{"q": "Mi parli un po' di lei.", "a": ["Sono preciso, curioso e lavoro bene in squadra", "Vivo con mia madre. Mi stira le camicie", "Cosa vuole sapere, il mio segno zodiacale?"], "good": 0},
	{"q": "Qual e' il suo piu' grande difetto?", "a": ["A volte sono troppo perfezionista", "Mia madre dice che non ne ho", "Arrivo sempre tardi. Anche oggi"], "good": 0},
	{"q": "Dove si vede tra cinque anni?", "a": ["Qui, a crescere con piu' responsabilita'", "Sulla sua sedia", "Da mamma, ma con la TV piu' grande"], "good": 0},
	{"q": "Perche' dovremmo scegliere proprio lei?", "a": ["Imparo in fretta e porto risultati", "Mia madre ha gia' detto a tutti che mi prendete", "Perche' gli altri candidati sono peggio"], "good": 0},
	{"q": "Come gestisce lo stress?", "a": ["Organizzo le priorita' e resto calmo", "Sudo. Tanto. Si vede?", "Chiamo la mamma"], "good": 0},
	{"q": "Che stipendio si aspetta?", "a": ["In linea col ruolo, sono aperto a parlarne", "Abbastanza per uscire di casa. Forse", "Quanto prende lei?"], "good": 0},
	{"q": "Ha esperienza di lavoro in team?", "a": ["Si', ho coordinato progetti all'universita'", "Gioco online con quattro amici ogni sera", "Il team e' sopravvalutato"], "good": 0},
	{"q": "Perche' ha lasciato il lavoro precedente?", "a": ["Cercavo nuove sfide e possibilita' di crescita", "Mia madre ha litigato col capo", "Mi hanno beccato a dormire in bagno"], "good": 0},
	{"q": "E' disponibile a fare trasferte?", "a": ["Si', nessun problema", "Solo se viene anche mia madre", "Quanto lontano da casa di mamma?"], "good": 0},
	{"q": "Come se la cava con l'inglese?", "a": ["Bene, ho un certificato B2", "Yes. Very. Tanto", "Guardo le serie coi sottotitoli"], "good": 0},
	{"q": "Cosa sa della nostra azienda?", "a": ["Leader nel settore, condivido i vostri valori", "Ho visto il parcheggio. Bello", "Niente, ma mamma dice che pagate bene"], "good": 0},
	{"q": "Lavorerebbe anche nel weekend?", "a": ["Se serve, certo", "La domenica c'e' il pranzo dalla nonna", "Il weekend e' sacro"], "good": 0},
	{"q": "Mi racconti un suo successo.", "a": ["Ho chiuso un progetto prima della scadenza", "Ho finito un videogioco in una notte", "Sono nato. Mamma dice che e' stato un successo"], "good": 0},
	{"q": "Ha qualche domanda per me?", "a": ["Quali sono i prossimi passi della selezione?", "Posso portare il pranzo da casa? Lo fa mamma", "Lei e' sposata?"], "good": 0},
	{"q": "Sa usare il foglio di calcolo?", "a": ["Si', anche formule e tabelle pivot", "Il che?", "Lo usa mia madre per la spesa"], "good": 0},
	{"q": "Come reagisce a una critica?", "a": ["Ascolto e ne faccio tesoro", "Lo dico alla mamma", "Piango un pochino"], "good": 0},
]
const GOOD_LINES := ["Ottima risposta.", "Mi piace, continui cosi'.", "Bene. Molto bene.", "Interessante, me lo segno.", "Questo e' quello che cerchiamo."]
const BAD_LINES := ["Ah. Capisco...", "Mmh. Me lo segno.", "Interessante... in un certo senso.", "Va bene. Andiamo avanti.", "...Prego?"]
const LATE_LINES := ["Mi ha sentito?", "Pronto? Le ho fatto una domanda.", "Devo ripetere?", "Tutto bene? E' pallido."]
const CAUGHT_LINES := ["Ehm... si sente bene?", "Fa cosi' caldo qui dentro?", "Vuole un bicchiere d'acqua?", "Ma lei sta sudando?!", "Si asciughi pure, eh..."]
const SWEATY_LINES := ["Lei... suda parecchio.", "Accendo l'aria condizionata?", "Le gocciola il naso."]
const MOM_HEARD := ["Ma... c'e' qualcuno che urla?", "Chi e' che grida? Sua madre?!", "Ha l'auricolare? Con chi parla?!", "Mi sembra di sentire una voce..."]
const DISTRACTIONS := ["menu", "scrive", "portatile", "telefono"]
const DISTRACT_TEXT := {
	"menu": "La Dott.ssa Ferraris rilegge il tuo curriculum",
	"scrive": "La Dott.ssa Ferraris prende appunti",
	"portatile": "La Dott.ssa Ferraris controlla il portatile",
	"telefono": "La Dott.ssa Ferraris legge un messaggio",
}

enum S { INTRO, PLAY, ENDING, OVER }

var state: int = S.INTRO
var rng := RandomNumberGenerator.new()
var t := 0.0
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var hud
var sel                         # la selezionatrice (Ragazza, variante "selezionatrice")
var me
var room := {}

var t_play := 0.0
var wipe := 0.0                 # 0 = mano giu', 1 = fazzoletto sulla fronte (molla)
var wipe_v := 0.0
var wipe_was := false
var shake := 0.0
var won := false
var over_t := 0.0
var cam_turn := 0.0             # finale: la testa si gira verso la porta

var sweat := START_SWEAT
var impression := START_IMPRESSION
var ansia := 0.0
var caught := false
var caught_count := 0
var sweaty_t := 0.0

# lei: "attenta" (ti guarda, ti fa una domanda) / "reazione" / "distratta"
var phase := "attenta"
var phase_t := 0.0
var phase_len := 2.0
var warned := false
var last_act := ""
var act_n := 0

# domande della selezionatrice (tasti 1/2/3)
var iq_waiting := false
var iq_timer := 0.0
var iq_limit := 6.0
var iq_cur: Dictionary = {}
var iq_order: Array = []
var iq_deck: Array = []

# telefonata della mamma (tasti I/O/P)
var waiting := false
var q_timer := 0.0
var q_limit := 7.0
var gap_timer := 1.5
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []

var end_t := 0.0
var end_step := 0
var end_kind := ""

var music: AudioStreamPlayer
var ambience: AudioStreamPlayer
var voice: AudioStreamPlayer       # la mamma nell'auricolare
var her_voice: AudioStreamPlayer   # la selezionatrice
var ring: AudioStreamPlayer
var heart: AudioStreamPlayer
var tick: AudioStreamPlayer
var heart_t := 0.0
var tick_t := 0.0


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
	room = Ufficio.build(self, QUALITY)
	sel = Ragazza.new()
	sel.variant = "selezionatrice"
	sel.position = Vector3(0, 0, Ufficio.SEL_Z)
	add_child(sel)
	sel.look_target = EYE
	sel.set_mode("ascolta")
	_build_camera()
	me = IoColloquio.new()
	me.name = "Io"
	add_child(me)
	me.attach_arm(cam)
	hud = Hud.new()
	hud.level_title = "LIVELLO 4  ·  IL COLLOQUIO"
	hud.notice_y = 112.0
	add_child(hud)
	hud.show_meter("IMPRESSIONE", Color(0.4, 0.85, 0.55))
	hud.set_meter(impression)
	hud.show_meter2("SUDORE", Color(0.45, 0.75, 1.0))
	hud.set_meter2(sweat)
	hud.show_card2(true)
	hud.clear_question2()
	music = Forme.player(self, "musica_colloquio.ogg", -9.5, true)
	ambience = Forme.player(self, "ufficio.ogg", -16.0, true)
	voice = Forme.player(self, "", 0.0)
	her_voice = Forme.player(self, "", -3.0)
	ring = Forme.player(self, "squillo.wav", -8.0)
	heart = Forme.player(self, "cuore.wav", -4.0)
	tick = Forme.player(self, "tic.wav", -17.0)
	ambience.play()
	music.play()
	music.volume_db = -18.0
	hud.set_ansia(0.0)
	hud.set_time(LEVEL_TIME, LEVEL_TIME)
	hud.show_overlay("IL COLLOQUIO", "Colloquio per il posto fisso al Gruppo Vettori.\nFa caldo, sei agitato... e la mamma ti chiama nell'auricolare.\n\nSPAZIO (tienilo premuto)    ti asciughi la fronte\n1 / 2 / 3    rispondi alla selezionatrice\nI / O / P    rispondi alla mamma\n\nNon farti vedere mentre ti asciughi!\nResisti 60 secondi.", [["INIZIA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]])


# ------------------------------------------------------------ ambiente e camera

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, {
		"sky_top_color": Color(0.45, 0.58, 0.78), "sky_horizon_color": Color(0.85, 0.78, 0.68),
		"ground_bottom_color": Color(0.3, 0.28, 0.26), "ground_horizon_color": Color(0.7, 0.64, 0.56),
		"sky_energy_multiplier": 0.6,
	})
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY,
		"ambient_light_energy": 0.35,
		"reflected_light_source": Environment.REFLECTION_SOURCE_SKY,
		"tonemap_mode": Environment.TONE_MAPPER_ACES,
		"tonemap_exposure": 0.92,
		"glow_enabled": true,
		"glow_intensity": 0.5,
		"glow_strength": 0.9,
		"glow_bloom": 0.04,
		"glow_hdr_threshold": 1.2,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"adjustment_enabled": true,
		"adjustment_contrast": 1.06,
		"adjustment_saturation": 1.05,
		# nebbia leggera come il livello 1 (l'ufficio aveva solo quella volumetrica)
		"fog_enabled": true,
		"fog_light_color": Color(0.14, 0.13, 0.12),
		"fog_density": 0.02,
		"fog_sky_affect": 0.5,
	})
	if QUALITY >= 1:
		Forme.put(env, {
			"ssao_enabled": true, "ssao_radius": 0.8, "ssao_intensity": 1.6, "ssao_power": 1.5,
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.008,
			"volumetric_fog_albedo": Color(1.0, 0.95, 0.88), "volumetric_fog_anisotropy": 0.6,
			"volumetric_fog_length": 12.0,
		})
	if QUALITY >= 2:
		Forme.put(env, {
			"ssil_enabled": true, "ssil_radius": 2.0, "ssil_intensity": 0.8,
			"ssr_enabled": true, "ssr_max_steps": 48, "ssr_fade_in": 0.15, "ssr_fade_out": 2.0,
		})
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# luce morbida sul suo viso (riempie l'ombra del sole che arriva da dietro)
	# luce dalla vetrata (sinistra, davanti a lei): modella il viso come una luce da finestra
	var key := SpotLight3D.new()
	key.position = Vector3(-1.5, 1.75, -0.35)
	key.look_at_from_position(key.position, Vector3(0.0, 1.15, Ufficio.SEL_Z), Vector3.UP)
	Forme.put(key, {"light_color": Color(0.96, 0.97, 1.0), "light_energy": 1.35, "spot_range": 3.5, "spot_angle": 30.0, "spot_angle_attenuation": 1.2,
		"shadow_enabled": QUALITY >= 1, "shadow_blur": 3.0, "light_size": 0.4, "light_specular": 0.08, "light_volumetric_fog_energy": 0.0})
	add_child(key)
	# riempimento caldo e debole dal lato opposto
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.6, 1.4, -0.7)
	Forme.put(fill, {"light_color": Color(1.0, 0.9, 0.8), "light_energy": 0.15, "omni_range": 1.6, "omni_attenuation": 1.3, "shadow_enabled": false, "light_specular": 0.1, "light_volumetric_fog_energy": 0.0})
	add_child(fill)
	(func() -> void: LuciCinema.applica(self, QUALITY, 0.0)).call_deferred()


func _build_camera() -> void:
	cam = Camera3D.new()
	Forme.put(cam, {"fov": FOV, "near": 0.02, "far": 60.0, "current": true})
	cam.position = EYE
	cam.rotation_degrees = Vector3(PITCH, 0, 0)
	add_child(cam)
	cam_attr = CameraAttributesPractical.new()
	Forme.put(cam_attr, {"dof_blur_far_enabled": QUALITY >= 1, "dof_blur_far_distance": 2.2, "dof_blur_far_transition": 1.8, "dof_blur_amount": 0.06,
		"dof_blur_near_enabled": false})
	cam.attributes = cam_attr


# ------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	var want := false
	if state == S.PLAY:
		want = Input.is_key_pressed(KEY_SPACE)
		if has_meta("bot_wipe"):
			want = bool(get_meta("bot_wipe"))
		_update_play(delta)
	elif state == S.ENDING:
		_update_ending(delta)
	elif state == S.OVER:
		over_t += delta
	if want != wipe_was:
		wipe_was = want
		Forme.sfx(self, "fazzoletto.wav" if want else "fruscio.wav", -9.0, rng.randf_range(0.9, 1.1))
	# il braccio sale in ~0.3 s con un piccolo rimbalzo; scende piu' in fretta (paura di essere visto)
	var target := 1.0 if want else 0.0
	var kk := 210.0 if want else 330.0
	# a piccoli passi: stabile anche se il gioco gira a pochi fotogrammi al secondo
	var steps := maxi(1, ceili(delta / 0.004))
	var h := delta / float(steps)
	for i in steps:
		wipe_v += ((target - wipe) * kk - wipe_v * 2.0 * sqrt(kk) * 0.78) * h
		wipe = clampf(wipe + wipe_v * h, -0.05, 1.06)
	me.update(delta, wipe)
	_update_camera(delta)
	hud.voice = voice.playing if voice.stream != null else hud.talking
	if sel.mode == "parla" and not her_voice.playing and sel.mode_t > 0.5:
		sel.talking = false
		sel.set_mode("ascolta")
	if not her_voice.playing:
		sel.talking = false
	music.pitch_scale = lerpf(music.pitch_scale, 1.0 + clampf(ansia / 100.0, 0.0, 1.0) * 0.1, minf(1.0, delta * 2.0))
	if state == S.PLAY:
		music.volume_db = lerpf(music.volume_db, -11.0, minf(1.0, delta))
	var stress := maxf(maxf(ansia / 100.0, clampf((30.0 - impression) / 30.0, 0.0, 1.0)), clampf((sweat - 60.0) / 40.0, 0.0, 1.0))
	hud.set_stress(stress * (1.0 if state == S.PLAY else 0.3))
	hud.set_sweat(clampf((sweat - 35.0) / 65.0, 0.0, 1.0) if state != S.OVER or not won else 0.0)
	_animate_room(delta)


func _update_camera(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 2.5)
	var e := smoothstep(0.2, 1.0, clampf(wipe, 0.0, 1.0))
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.012
	var breath := sin(t * 1.4) * 0.004
	# sudando il respiro accelera un po'
	breath += sin(t * 3.1) * 0.0025 * clampf(sweat / 100.0, 0.0, 1.0)
	var pitch := lerpf(PITCH, PITCH_WIPE, e)
	if state == S.ENDING and end_kind == "vinto" and end_step >= 1:
		shake_look = minf(1.0, shake_look + delta * 1.2)
	pitch -= 5.0 * smoothstep(0.0, 1.0, shake_look)     # stretta di mano: abbassi un po' lo sguardo sulle mani
	var rub := sin(t * 9.5) * 0.012 * e
	cam.position = EYE + Vector3(0, breath - 0.02 * e, -0.015 * e) + sh
	var yaw := sin(t * 0.37) * 0.006 + rub * 0.5 - cam_turn
	cam.rotation = Vector3(deg_to_rad(pitch) + sh.y * 0.5, yaw, deg_to_rad(3.0) * e + rub + sh.x * 0.6)
	cam.fov = FOV


func _animate_room(_delta: float) -> void:
	# orologio: sono le 15:47 del pomeriggio, la lancetta dei secondi scatta
	var lh: Array = room.get("lancette", [])
	if lh.size() == 3:
		var secs: float = 15.0 * 3600.0 + 47.0 * 60.0 + 12.0 + floor(t)
		(lh[0] as Node3D).rotation.z = -TAU * fmod(secs / 43200.0, 1.0)
		(lh[1] as Node3D).rotation.z = -TAU * fmod(secs / 3600.0, 1.0)
		(lh[2] as Node3D).rotation.z = -TAU * fmod(secs / 60.0, 1.0)
	tick_t -= _delta
	if tick_t <= 0.0 and state != S.OVER:
		tick_t = 1.0 - fmod(t, 1.0)
		if tick.stream != null:
			tick.play()


func _update_play(delta: float) -> void:
	t_play += delta
	hud.set_time(LEVEL_TIME - t_play, LEVEL_TIME)
	if t_play >= LEVEL_TIME:
		_start_ending("vinto")
		return
	var diff := clampf(t_play / LEVEL_TIME, 0.0, 1.0)
	_update_sweat(delta, diff)
	_update_her(delta, diff)
	_update_interview(delta)
	_update_call(delta, diff)
	if state != S.PLAY:
		return
	impression = clampf(impression, 0.0, 100.0)
	hud.set_meter(impression)
	heart_t -= delta
	if (impression < 25.0 or sweat > 85.0) and heart_t <= 0.0:
		heart.play()
		heart_t = 0.5 + minf(impression, 100.0 - sweat) / 45.0
	if impression <= 0.0:
		_start_ending("bocciato")
	elif sweat >= 100.0:
		_start_ending("sciolto")


# ------------------------------------------------------------ sudore e fazzoletto

func _update_sweat(delta: float, diff: float) -> void:
	var rate := SWEAT_BASE + SWEAT_RAMP * diff + SWEAT_ANSIA * clampf(ansia / 100.0, 0.0, 1.0)
	if iq_waiting:
		rate += SWEAT_QUESTION
	if waiting:
		rate += SWEAT_QUESTION
	if wipe > 0.85:
		sweat -= WIPE_RATE * delta
	else:
		sweat += rate * SWEAT_SPEED * delta
	sweat = clampf(sweat, 0.0, 100.0)
	hud.set_meter2(sweat)
	# beccato col fazzoletto in faccia mentre ti guarda
	var visible_wipe := wipe > 0.4          # ti becca anche a meta' gesto
	var looking: bool = sel.attention > 0.45   # ...e appena alza lo sguardo
	if visible_wipe and looking:
		impression -= CAUGHT_DRAIN * delta
		if not caught:
			caught = true
			caught_count += 1
			impression -= CAUGHT_HIT
			sweat = minf(100.0, sweat + 5.0)
			shake = maxf(shake, 0.5)
			hud.notice("TI HA VISTO!")
			Forme.sfx(self, "sbagliato.wav", -12.0, 0.9)
			if not iq_waiting:
				sel.set_mode("perplessa")
			_her_say("offesa", 2, CAUGHT_LINES[rng.randi() % CAUGHT_LINES.size()])
	elif wipe < 0.3:
		caught = false
	# se sudi tanto e lei ti guarda, se ne accorge anche senza fazzoletto
	sweaty_t -= delta
	if sweat > 78.0 and looking and not visible_wipe:
		impression -= 3.0 * delta
		if sweaty_t <= 0.0:
			sweaty_t = 6.0
			hud.notice("SI VEDE CHE SUDI!")
			if not her_voice.playing:
				_her_say("offesa", 2, SWEATY_LINES[rng.randi() % SWEATY_LINES.size()])
	elif looking and not visible_wipe and sweat < 60.0:
		impression += CALM_GAIN * delta


# ------------------------------------------------------------ lei: attenta / distratta

func _update_her(delta: float, diff: float) -> void:
	phase_t += delta
	match phase:
		"attenta":
			# resta a guardarti finche' non rispondi alla sua domanda
			if phase_t >= phase_len and not iq_waiting:
				_start_distraction(diff)
		"reazione":
			if phase_t >= phase_len:
				_start_distraction(diff)
		"distratta":
			var warn := lerpf(WARN_EASY, WARN_HARD, diff)
			if not warned and phase_t >= phase_len - warn:
				warned = true
				sel.set_mode("rialza")
				Forme.sfx(self, "fruscio.wav", -11.0, 1.2)
				hud.notice("STA ALZANDO LO SGUARDO!")
			if phase_t >= phase_len:
				_start_attention(diff)


func _start_attention(diff: float) -> void:
	phase = "attenta"
	phase_t = 0.0
	phase_len = rng.randf_range(2.0, 2.8)
	warned = false
	if not iq_waiting:
		_ask_interview(diff)
	else:
		sel.set_mode("ascolta")


func _start_distraction(diff: float) -> void:
	phase = "distratta"
	phase_t = 0.0
	var act: String = DISTRACTIONS[rng.randi() % DISTRACTIONS.size()]
	if act == last_act:
		act = DISTRACTIONS[(DISTRACTIONS.find(act) + 1) % DISTRACTIONS.size()]
	last_act = act
	act_n += 1
	# le pose hanno bisogno di ~0.5 s per arrivare: le distrazioni non scendono sotto i 2.2 s
	phase_len = maxf(DISTRACT_FLOOR, rng.randf_range(DISTRACT_MIN, DISTRACT_MAX) - diff * DISTRACT_SHRINK)
	warned = false
	sel.talking = false
	her_voice.stop()
	sel.set_mode(act)
	hud.say("", str(DISTRACT_TEXT[act]) + "...", Color(0.85, 0.9, 1.0, 0.9))


# Dopo una tua risposta (o un tuo errore) lei reagisce, poi torna alle sue carte.
func _her_react(mode: String, len_s: float) -> void:
	phase = "reazione"
	phase_t = 0.0
	phase_len = len_s
	warned = false
	sel.set_mode(mode)


func _her_say(style: String, count: int, line: String) -> void:
	var st := Forme.audio("lei_%s_%d.wav" % [style, rng.randi_range(1, count)])
	if st != null:
		her_voice.stop()
		her_voice.stream = st
		her_voice.pitch_scale = rng.randf_range(0.8, 0.86)      # voce piu' matura di Giulia
		her_voice.play()
		sel.talking = true
	hud.say("Dott.ssa Ferraris", line, BLUE)


# ------------------------------------------------------------ domande della selezionatrice (1/2/3)

func _ask_interview(diff: float) -> void:
	if iq_deck.is_empty():
		iq_deck = INTERVIEW.duplicate()
		iq_deck.shuffle()
	iq_cur = iq_deck.pop_back()
	iq_order = [0, 1, 2]
	iq_order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(iq_cur["a"][iq_order[i]])
	hud.show_question2(str(iq_cur["q"]), answers)
	iq_limit = lerpf(IQ_TIME0, IQ_TIME1, diff)
	iq_timer = iq_limit
	iq_waiting = true
	sel.set_mode("parla")
	_her_say("parla", 4, str(iq_cur["q"]))


func _update_interview(delta: float) -> void:
	if not iq_waiting:
		return
	iq_timer -= delta
	hud.set_answer_timer2(iq_timer / iq_limit)
	if iq_timer <= 0.0:
		iq_waiting = false
		impression -= LATE_IMP
		_her_say("offesa", 2, LATE_LINES[rng.randi() % LATE_LINES.size()])
		hud.notice("NON HAI RISPOSTO!")
		_her_react("perplessa", 1.1)
		get_tree().create_timer(0.7, false).timeout.connect(_after_interview)


func _answer_interview(slot: int) -> void:
	if not iq_waiting:
		return
	iq_waiting = false
	var good := int(iq_order[slot]) == int(iq_cur["good"])
	hud.mark_answer2(slot, good)
	if good:
		impression += GOOD_IMP
		Forme.sfx(self, "giusto.wav", -10.0, 1.1)
		_her_say("ride", 2, GOOD_LINES[rng.randi() % GOOD_LINES.size()])
		_her_react("sorride", 1.0)
	else:
		impression -= BAD_IMP
		Forme.sfx(self, "sbagliato.wav", -10.0)
		_her_say("offesa", 2, BAD_LINES[rng.randi() % BAD_LINES.size()])
		_her_react("perplessa", 1.1)
	get_tree().create_timer(0.7, false).timeout.connect(_after_interview)


func _after_interview() -> void:
	if not iq_waiting and state == S.PLAY:
		hud.clear_question2()


# ------------------------------------------------------------ telefonata della mamma (I/O/P)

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
		deck.append_array(MainScript.LEVEL_QUESTIONS.get(3, []))
		deck.shuffle()
	cur_q = deck.pop_back()
	order = [0, 1, 2]
	order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(cur_q["a"][order[i]])
	hud.show_question(str(cur_q["q"]), answers)
	hud.set_mood("preoccupata" if ansia > 60.0 else "normale")
	q_limit = lerpf(MQ_TIME0, MQ_TIME1, diff)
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
		# la mamma urla cosi' forte che la sente anche la selezionatrice: alza subito lo sguardo
		shake = 1.0
		impression -= MOM_HEARD_IMP
		if state == S.PLAY:
			if phase == "distratta":
				phase = "reazione"
				phase_t = 0.0
				phase_len = 1.6
				warned = false
			sel.talking = false
			sel.set_mode("perplessa")
			if not iq_waiting:
				_her_say("offesa", 2, MOM_HEARD[rng.randi() % MOM_HEARD.size()])
	hud.set_ansia(ansia)
	gap_timer = rng.randf_range(MQ_GAP0, MQ_GAP1)
	get_tree().create_timer(0.6, false).timeout.connect(_after_answer)
	if ansia >= 100.0:
		_start_ending("mamma")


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


# ------------------------------------------------------------ finali

func _start_ending(kind: String) -> void:
	state = S.ENDING
	end_kind = kind
	end_t = 0.0
	end_step = 0
	waiting = false
	iq_waiting = false
	hud.clear_question()
	hud.clear_question2()
	set_meta("bot_wipe", false)
	match kind:
		"vinto":
			sel.set_mode("sorride")
			_her_say("ride", 2, "Complimenti. Benvenuto nel Gruppo Vettori!")
		"bocciato":
			sel.set_mode("offesa")
			_her_say("offesa", 2, "Bene. Le faremo sapere.")
		"sciolto":
			sel.set_mode("perplessa")
			_her_say("offesa", 2, "Ma... sta bene? Chiamo qualcuno?")
		"mamma":
			ring.stop()
			voice.stop()


func _update_ending(delta: float) -> void:
	end_t += delta
	match end_kind:
		"vinto":
			if end_step == 0 and end_t > 1.0:
				end_step = 1
				sel.set_mode("stretta")
			if end_step == 1 and end_t > 1.6:
				end_step = 2
				me.shake_target = sel.to_global(Vector3(-0.05, 0.99, 0.68)) + Vector3(0.035, -0.005, 0.1)   # palmo contro palmo: la mia mano accanto alla sua, le dita sopra il suo palmo
			if end_step == 2 and end_t > 3.4:
				end_step = 3
				_finish(true, "Arriva la stretta di mano: sei assunto!\nLa mamma: \"Posto fisso! Chiamo subito la zia Pina!\"")
		"bocciato":
			if end_step == 0 and end_t > 1.2:
				end_step = 1
				sel.set_mode("menu")
			if end_step == 1 and end_t > 2.8:
				end_step = 2
				_finish(false, "La Dott.ssa Ferraris chiude la cartellina.\n\"Le faremo sapere.\" (Non ti faranno sapere.)\nLa mamma: \"Tanto quel posto non ti meritava.\"")
		"sciolto":
			# il sudore ti cola negli occhi: la vista si annebbia del tutto
			hud.set_sweat(1.0)
			sweat = 100.0
			if end_step == 0 and end_t > 2.6:
				end_step = 1
				_finish(false, "Hai sudato sul curriculum, sulla scrivania e sulla moquette.\nTi hanno portato via con il secchio.\nLa mamma: \"Te l'avevo detto, la maglietta della salute!\"")
		"mamma":
			# la porta si spalanca: e' arrivata la mamma
			var hinge := room.get("porta") as Node3D
			if end_step == 0 and end_t > 0.4:
				end_step = 1
				Forme.sfx(self, "porta.wav", 0.0)
				Forme.sfx(self, "urto.wav", -4.0, 0.8)
				_say("arrabbiata", 3)
				voice.volume_db = 6.0
				sel.set_mode("porta")
				shake = 1.0
			if end_step >= 1 and hinge != null:
				hinge.rotation.y = lerpf(hinge.rotation.y, deg_to_rad(-105.0), minf(1.0, delta * 9.0))
				cam_turn = lerpf(cam_turn, deg_to_rad(58.0), minf(1.0, delta * 4.0))
			if end_step == 1 and end_t > 1.6:
				end_step = 2
				_say("arrabbiata", 3)
			if end_step == 2 and end_t > 3.0:
				end_step = 3
				_finish(false, "La mamma ha sfondato la porta dell'ufficio:\n\"MIO FIGLIO NON RISPONDE AL TELEFONO!\"\nHa chiesto alla selezionatrice se ha mangiato.")


func _finish(win: bool, msg: String) -> void:
	state = S.OVER
	Pausa.stop()
	over_t = 0.0
	waiting = false
	iq_waiting = false
	won = win
	music.stop()
	ring.stop()
	heart.stop()
	Forme.sfx(self, "vittoria.wav" if win else "trombone_triste.wav", -2.0)
	if win:
		_save_progress(5, -1)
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
	Pausa.stop()


func _go_menu(open_level: int) -> void:
	_save_progress(1, open_level)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://main.tscn" if open_level >= 0 else "res://home3d.tscn")


func start_play() -> void:
	state = S.PLAY
	Pausa.start()
	hud.hide_overlay()
	Forme.sfx(self, "click.wav", -6.0)
	ring.play()
	gap_timer = 2.6
	# si comincia con lei che ti guarda e ti fa la prima domanda
	_start_attention(0.0)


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
			KEY_I:
				_answer(0)
			KEY_O:
				_answer(1)
			KEY_P:
				_answer(2)
			KEY_1, KEY_KP_1:
				_answer_interview(0)
			KEY_2, KEY_KP_2:
				_answer_interview(1)
			KEY_3, KEY_KP_3:
				_answer_interview(2)
	elif state == S.OVER and enter and over_t > 0.6:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if won:
			# vinto il livello 4: si passa al livello 5 (la mamma in persona)
			_save_progress(5, -1)
			Pausa.stop()
			get_tree().change_scene_to_file("res://mamma3d.tscn")
		else:
			get_tree().reload_current_scene()
