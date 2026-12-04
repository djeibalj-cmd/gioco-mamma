extends "res://livello_base.gd"
# LIVELLO 15: LA DIVINA CHIAMATA - III. PARADISO (il finale del gioco)
# Dall'Eden voli verso l'alto attraverso i nove cieli. Passa dentro gli ANELLI DI LUCE: ti tengono su.
# Gli errori fatti nel Purgatorio ti pesano addosso (ti muovi piu' lento) e diventano nuvole nere da schivare.
# In cima, nell'Empireo, sulla Candida Rosa, ti aspetta lei: la mamma. Come Beatrice.
# E li', di persona, ti fa l'ultimo interrogatorio. A raffica.
#   W A S D (o frecce / levetta)   voli (prima parte)
#   I / O / P                      rispondi alla mamma
# LUCE a zero = ricadi giu'. Ansia della mamma piena = game over (anche in Paradiso).

const Commedia := preload("res://commedia.gd")
const Corpo := preload("res://corpo.gd")

const PLANE_Y := 1.2
const R_MAX := 2.6
const SPAWN_Y := 80.0
const EMPIREO_AT := 66.0
const RING_R := 0.95

# i nove cieli: [nome, colore del cielo, colore degli anelli, chi parla, cosa dice]
const CIELI := [
	["CIELO DELLA LUNA", Color(0.08, 0.1, 0.2), Color(0.85, 0.9, 1.0), "Un'anima", "Qui stanno quelli che avevano promesso di chiamare. E poi hanno chiamato. Tardi."],
	["CIELO DI MERCURIO", Color(0.12, 0.1, 0.22), Color(0.75, 0.85, 1.0), "Un'anima", "Io ho chiamato mia madre tutti i giorni per 40 anni. Ora la chiamo da qui. Prende benissimo."],
	["CIELO DI VENERE", Color(0.25, 0.08, 0.18), Color(1.0, 0.6, 0.8), "Zia Carmela", "Nipote! Ce l'hai fatta! Il gatto sta bene? E i miei soprammobili? Li hai spolverati?"],
	["CIELO DEL SOLE", Color(0.35, 0.22, 0.05), Color(1.0, 0.88, 0.4), "Un sapiente", "Ho scritto 40 libri. Mia madre ne ha letto uno. Ha detto: \"Carino. Ma mangi?\""],
	["CIELO DI MARTE", Color(0.3, 0.05, 0.04), Color(1.0, 0.45, 0.3), "Un guerriero", "Ho combattuto cento battaglie. Ma quando mamma diceva il mio nome con tutte e due i cognomi..."],
	["CIELO DI GIOVE", Color(0.12, 0.14, 0.22), Color(0.95, 0.95, 1.0), "Un re giusto", "La giustizia e' una cosa seria. Come il \"te l'avevo detto\" di una madre."],
	["CIELO DI SATURNO", Color(0.16, 0.08, 0.24), Color(1.0, 0.8, 0.45), "Un monaco", "Silenzio e preghiera. E il telefono in modalita' aereo. Tranne per la mamma."],
	["CIELO DELLE STELLE", Color(0.03, 0.03, 0.1), Color(0.9, 0.95, 1.0), "Nonno Virgilio (da lontano)", "Figliolo! Si vede tutto da quaggiu'! Salutala da parte mia! E dille che il bar lo pago io!"],
	["PRIMO MOBILE", Color(0.5, 0.55, 0.65), Color(1.0, 1.0, 1.0), "Un angelo", "Ancora un po'. Lei e' li'. Ha gia' preparato il discorso. E il ragu'."],
]

const FINALI := [
	{"q": "Finalmente! Fatti guardare. Sei dimagrito? Hai mangiato almeno all'Inferno?", "a": ["Polpette, mamma. Tante.", "Mi sono bruciato tutto", "Non avevano il tuo ragù"], "good": 0},
	{"q": "E quella ragazza dell'appuntamento? La sposi o no?", "a": ["Ti faccio sapere, mamma", "Mi ha bloccato ovunque", "Sposo te"], "good": 0},
	{"q": "Il colloquio di lavoro: ti hanno preso?", "a": ["Mi richiamano, mamma", "Ho sudato sul curriculum", "Mi hanno preso in giro"], "good": 0},
	{"q": "La patente l'hai presa o hai investito altre anatre?", "a": ["L'ho presa, mamma", "Solo due anatre", "Guido senza"], "good": 0},
	{"q": "Al funerale dello zio hai riso. Lo so. Me l'hanno detto.", "a": ["Ero commosso, mamma", "Rideva anche il prete", "Lo zio era simpatico"], "good": 0},
	{"q": "La zia Carmela cosa ti ha lasciato? Dimmelo che tanto lo so.", "a": ["Il gatto, mamma", "I debiti", "Una borsettata in testa"], "good": 0},
	{"q": "Dal dentista gli hai detto che ti mandavo io?", "a": ["Sì, ti saluta tanto", "Mi ha trapanato di più", "Non potevo parlare"], "good": 0},
	{"q": "Sei sceso all'Inferno senza la maglietta della salute?", "a": ["Ce l'avevo sotto, mamma", "Si è sciolta", "Era rossa, non si vedeva"], "good": 0},
	{"q": "Quante volte ti ho chiamato in tutto il gioco? Lo sai?", "a": ["Troppe poche, mamma", "Mille", "Ho smesso di contare"], "good": 0},
	{"q": "Mi vuoi bene?", "a": ["Tantissimo, mamma", "Dipende dal giorno", "Sì, sì, sì"], "good": 0},
	{"q": "Allora? Mi abbracci o devo chiamarti un'altra volta?", "a": ["Ti abbraccio, mamma", "Prima finisco la telefonata", "Ti richiamo io"], "good": 0},
]


class Luce extends Control:
	var cielo := ""
	var cielo_t := 0.0
	var white := 0.0
	var font: Font

	func _process(delta: float) -> void:
		cielo_t = maxf(0.0, cielo_t - delta)
		queue_redraw()

	func _draw() -> void:
		if cielo_t > 0.0:
			var a := clampf(cielo_t, 0.0, 1.0)
			draw_string(font, Vector2(0, 170), tr(cielo), HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, Color(1, 0.97, 0.85, a))
		if white > 0.0:
			draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(1, 1, 0.97, clampf(white, 0.0, 1.0)))


var cam: Camera3D
var ui: Luce
var env: Environment
var stars: Array[MeshInstance3D] = []
var choirs: Array[Node3D] = []
var obs: Array = []
var planet: MeshInstance3D
var planet_mat: StandardMaterial3D
var rose: Node3D
var mamma: Node3D
var ring_mats := {}

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var luce := 60.0
var peso := 0                    # errori del Purgatorio: ti rallentano e portano nuvole nere
var cielo := -1
var spawn_t := 1.2
var rise := 16.0
var empireo := false
var emp_t := 0.0
var end_t := -1.0
var final_deck: Array = []
var hurt := 0.0
var glow := 0.0
var d_commedia := {}
var sbagli := 0


func _init() -> void:
	level_num = 15
	level_name = "PARADISO"
	level_time = 96.0
	next_scene = ""
	music_file = "musica_paradiso.ogg"
	music_db = -12.0
	q_slow = 5.8
	q_fast = 4.2
	gap_min = 2.0
	gap_max = 3.2
	intro_text = "Dall'Eden si sale. Attraverso i nove cieli, fino all'Empireo.\nLassù, sulla Candida Rosa, ti aspetta la mamma. Come Beatrice.\n\nW A S D    voli: passa DENTRO gli anelli di luce (ti tengono su)\nGli errori del Purgatorio ti pesano: nuvole nere da schivare.\nI / O / P    rispondi alla mamma\n\nIn cima, l'ultimo interrogatorio. Di persona. A raffica."
	win_text = "La mamma ti abbraccia.\nDopo tutto: il cameriere, l'appuntamento, la fuga, il colloquio,\nla ciabatta, il filo, il funerale, la call, la patente,\nl'eredità, l'aldilà, il dentista, l'Inferno, il Purgatorio...\n\n\"Era così difficile? Bastava rispondere.\""
	ansia_lose_text = "Anche in Paradiso, la mamma si è arrabbiata.\nGli angeli hanno fatto finta di niente.\nSan Pietro ti ha restituito il telefono: \"Richiamala.\""
	mom_questions = [
		{"q": "Sei per strada? Sento delle campane.", "a": ["Sto arrivando, mamma. Davvero.", "Sono in cielo", "È la chiesa sotto casa"], "good": 0},
		{"q": "Vola piano! Lo so che stai volando, ti conosco.", "a": ["Vado piano, mamma", "Come lo sai?", "Sto andando a mille"], "good": 0},
		{"q": "Chi c'è lì con te? Sento la voce di tua zia.", "a": ["La zia Carmela ti saluta", "Nessuno", "Una tipa"], "good": 0},
		{"q": "Hai le mani pulite? Qui è tutto bianco, non sporcare.", "a": ["Pulitissime, mamma", "Ho toccato Lucifero", "Più o meno"], "good": 0},
		{"q": "Quanto ti manca? Si fredda tutto.", "a": ["Pochissimo, mamma", "Nove cieli", "Non lo so"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	env = make_env({"ambient_light_energy": 0.9, "tonemap_exposure": 1.05, "glow_intensity": 1.2, "glow_bloom": 0.2, "glow_hdr_threshold": 0.85,
		"background_mode": Environment.BG_COLOR, "background_color": Color(0.08, 0.1, 0.2),
		"fog_enabled": true, "fog_light_color": Color(0.9, 0.85, 0.7), "fog_density": 0.008}, {})
	var star := Forme.mat("stella_paradiso", "", {"albedo_color": Color(1, 1, 0.9), "emission_enabled": true, "emission": Color(1.0, 0.95, 0.8),
		"emission_energy_multiplier": 5.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	for k in 70:
		var e := Forme.mi(self, Forme.sphere(0.04, 6), star, Vector3(rng.randf_range(-9, 9), rng.randf_range(0, 80), rng.randf_range(-9, 9)), Vector3.ZERO, Vector3.ONE, false)
		stars.append(e)
	# i cori degli angeli: grandi anelli di luce che girano attorno a te
	for k in 3:
		var c := Node3D.new()
		c.position.y = 30.0 + float(k) * 25.0
		add_child(c)
		var tm := TorusMesh.new()
		Forme.put(tm, {"inner_radius": 7.0 + float(k), "outer_radius": 7.25 + float(k), "rings": 48, "ring_segments": 6})
		Forme.mi(c, tm, star, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		for j in 12:
			var a := float(j) / 12.0 * TAU
			Forme.mi(c, Forme.sphere(0.22, 8), star, Vector3(cos(a), 0, sin(a)) * (7.1 + float(k)))
		choirs.append(c)
	# il pianeta del cielo attuale, lassu'
	planet_mat = Forme.mat("pianeta_paradiso", "", {"albedo_color": Color(0.9, 0.9, 1.0), "emission_enabled": true, "emission": Color(0.9, 0.9, 1.0), "emission_energy_multiplier": 1.5})
	planet = Forme.mi(self, Forme.sphere(1.0, 32), planet_mat, Vector3(4, 70, 6), Vector3.ZERO, Vector3.ONE * 9.0, false)
	var lt := DirectionalLight3D.new()
	lt.rotation_degrees = Vector3(60, 30, 0)
	Forme.put(lt, {"light_color": Color(1, 0.97, 0.9), "light_energy": 1.2})
	add_child(lt)
	cam = make_camera(80.0, 160.0)
	cam.rotation_degrees = Vector3(90, 0, 0)
	add_child(cam)
	_build_rose()


func _build_rose() -> void:
	# l'Empireo: la Candida Rosa (petali bianchi a gradoni) e la mamma al centro, su una nuvola, con l'aureola
	rose = Node3D.new()
	rose.position = Vector3(0, 500, 0)
	rose.visible = false
	add_child(rose)
	var petal := Forme.mat("petalo_rosa", "raso", {"albedo_color": Color(1.0, 0.97, 0.95), "emission_enabled": true, "emission": Color(1.0, 0.95, 0.9),
		"emission_energy_multiplier": 0.4, "roughness": 0.5})
	for row in 4:
		var n := 10 + row * 4
		var r := 3.5 + float(row) * 2.6
		for j in n:
			var a := float(j) / float(n) * TAU + float(row) * 0.2
			Forme.mi(rose, Forme.sphere(1.0, 14), petal, Vector3(cos(a) * r, float(row) * 1.2 - 0.3, sin(a) * r), Vector3(0, -rad_to_deg(a), 25.0 + float(row) * 8.0),
				Vector3(1.4, 0.18, 0.9 + float(row) * 0.15))
	var cloud := Forme.mat("nuvola_angelo", "", {"albedo_color": Color(1, 1, 1), "roughness": 1.0, "emission_enabled": true, "emission": Color(0.9, 0.92, 1.0), "emission_energy_multiplier": 0.35})
	for k in 8:
		var a := float(k) / 8.0 * TAU
		Forme.mi(rose, Forme.sphere(0.6, 12), cloud, Vector3(cos(a) * 0.9, -0.1, sin(a) * 0.9))
	mamma = Corpo.new("mamma")
	mamma.position = Vector3(0, 0.15, 0)
	rose.add_child(mamma)
	var gold := Forme.mat("aureola", "", {"albedo_color": Color(1, 0.85, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.3), "emission_energy_multiplier": 3.0})
	var halo := TorusMesh.new()
	Forme.put(halo, {"inner_radius": 0.16, "outer_radius": 0.2, "rings": 24, "ring_segments": 8})
	Forme.mi(rose, halo, gold, Vector3(0, 1.98, -0.02), Vector3(15, 0, 0), Vector3.ONE, false)
	var glow_l := OmniLight3D.new()
	glow_l.position = Vector3(0, 3.0, 2.0)
	Forme.put(glow_l, {"light_color": Color(1.0, 0.95, 0.8), "light_energy": 2.5, "omni_range": 12.0})
	rose.add_child(glow_l)


func _after_hud() -> void:
	hud.show_meter("LUCE", Color(1.0, 0.9, 0.45))
	hud.set_meter(luce)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = Luce.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font = load("res://assets/font/Poppins-Bold.ttf")
	lay.add_child(ui)
	d_commedia = Commedia.carica()
	peso = clampi(int(d_commedia["p_rimaste"]), 0, 5)
	final_deck = FINALI.duplicate()
	final_deck.reverse()          # si pescano dalla fine: l'ordine resta quello scritto (l'abbraccio per ultimo)


func _on_start() -> void:
	if peso > 0:
		hud.notice(tr("Errori del Purgatorio: %d. Pesano.") % peso)


# ------------------------------------------------------------ gioco

func _update_level(delta: float, diff: float) -> void:
	if empireo:
		_update_empireo(delta)
		return
	var c := clampi(int(t_play / (EMPIREO_AT / 9.0)), 0, 8)
	if c != cielo:
		cielo = c
		ui.cielo = CIELI[c][0]
		ui.cielo_t = 2.5
		hud.say(tr(CIELI[c][3]), CIELI[c][4], Commedia.VIRGILIO_COL)
		Forme.sfx(self, "campana_cielo.wav", -6.0)
		planet_mat.albedo_color = CIELI[c][2]
		planet_mat.emission = CIELI[c][2]
		planet.position = Vector3(rng.randf_range(-8, 8), 75.0, rng.randf_range(-8, 8))
	env.background_color = env.background_color.lerp(CIELI[c][1], minf(1.0, delta * 1.5))
	rise = lerpf(15.0, 24.0, diff)
	# volo: piu' errori nel Purgatorio = piu' inerzia
	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		inp.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		inp.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		inp.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		inp.y -= 1.0
	var st := Pad.stick()
	if st.length() > 0.2:
		inp = Vector2(st.x, -st.y)
	if inp.length() > 1.0:
		inp = inp.normalized()
	var agility := lerpf(7.0, 2.6, float(peso) / 5.0)
	vel = vel.lerp(inp * 5.0, minf(1.0, delta * agility))
	pos += vel * delta
	if pos.length() > R_MAX:
		pos = pos.normalized() * R_MAX
		vel *= 0.5
	spawn_t -= delta
	if spawn_t <= 0.0:
		_spawn_ring(diff)
		if peso > 0 and rng.randf() < 0.18 + 0.1 * float(peso):
			_spawn_cloud()
		spawn_t = lerpf(1.25, 0.85, diff)
	_move(delta)
	luce -= delta * 1.6
	hud.set_meter(luce)
	hud.set_stress(maxf(ansia / 100.0, clampf((30.0 - luce) / 30.0, 0.0, 1.0)))
	if luce <= 0.0:
		_finish(false, "La luce si è spenta e sei ricaduto giù,\ndritto in Purgatorio, sulla cornice dei distratti.\nLa mamma: \"Ti aspetto. Tanto ho tempo. L'eternità.\"")
	if t_play >= EMPIREO_AT:
		_start_empireo()


func _ring_mat(col: Color) -> StandardMaterial3D:
	var k := col.to_html(false)
	if not ring_mats.has(k):
		ring_mats[k] = Forme.mat("anello_luce_" + k, "", {"albedo_color": col, "emission_enabled": true, "emission": col, "emission_energy_multiplier": 3.5,
			"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	return ring_mats[k]


func _spawn_ring(diff: float) -> void:
	var n := Node3D.new()
	var prev: Vector2 = Vector2.ZERO
	for o in obs:
		if o["kind"] == "ring":
			prev = o["c"]
	var c := prev + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6)) * (0.7 + diff * 0.6)
	if c.length() > R_MAX - 0.4:
		c = c.normalized() * (R_MAX - 0.4)
	n.position = Vector3(c.x, SPAWN_Y, c.y)
	var tm := TorusMesh.new()
	Forme.put(tm, {"inner_radius": RING_R, "outer_radius": RING_R + 0.12, "rings": 32, "ring_segments": 8})
	Forme.mi(n, tm, _ring_mat(CIELI[maxi(cielo, 0)][2]), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	add_child(n)
	obs.append({"n": n, "kind": "ring", "c": c, "y": SPAWN_Y, "done": false})


func _spawn_cloud() -> void:
	var n := Node3D.new()
	var c := Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))
	n.position = Vector3(c.x, SPAWN_Y + 4.0, c.y)
	var dark := Forme.mat("nuvola_nera", "", {"albedo_color": Color(0.12, 0.1, 0.14), "roughness": 1.0})
	for k in 5:
		var a := float(k) / 5.0 * TAU
		Forme.mi(n, Forme.sphere(0.5, 10), dark, Vector3(cos(a) * 0.45, rng.randf_range(-0.2, 0.2), sin(a) * 0.45), Vector3.ZERO, Vector3.ONE, false)
	var l := Label3D.new()
	Forme.put(l, {"text": "\"DOPO TI RICHIAMO\"", "font_size": 56, "pixel_size": 0.006, "modulate": Color(0.8, 0.75, 0.9), "outline_size": 10, "outline_modulate": Color(0, 0, 0)})
	l.position = Vector3(0, -0.6, 0)
	l.rotation_degrees = Vector3(90, 0, 0)
	n.add_child(l)
	add_child(n)
	obs.append({"n": n, "kind": "cloud", "c": c, "y": SPAWN_Y + 4.0, "done": false})


func _move(delta: float) -> void:
	var keep: Array = []
	for o in obs:
		var y0: float = o["y"]
		var y1 := y0 - rise * delta
		o["y"] = y1
		var n: Node3D = o["n"]
		n.position.y = y1
		if o["kind"] == "ring":
			n.rotation.y += delta * 0.8
		if not o["done"] and y0 > PLANE_Y and y1 <= PLANE_Y:
			o["done"] = true
			var d := pos.distance_to(o["c"])
			if o["kind"] == "ring":
				if d < RING_R - 0.15:
					luce = minf(100.0, luce + 9.0)
					glow = 1.0
					Forme.sfx(self, "fiammella.wav", -6.0, 1.0 + rng.randf_range(-0.1, 0.2))
				else:
					luce -= 7.0
					hud.notice(tr("Anello mancato!"))
			elif d < 0.85:
				luce -= 14.0
				hurt = 1.0
				Forme.sfx(self, "tuono.wav", -8.0)
				hud.notice(tr("Una nuvola nera: \"Dopo ti richiamo\"..."))
		if y1 < -6.0:
			n.queue_free()
		else:
			keep.append(o)
	obs = keep


# ------------------------------------------------------------ l'Empireo: la mamma, di persona

func _start_empireo() -> void:
	empireo = true
	emp_t = 0.0
	for o in obs:
		(o["n"] as Node3D).queue_free()
	obs.clear()
	ui.white = 1.4
	Forme.sfx(self, "campana_cielo.wav", -2.0)
	rose.visible = true
	env.background_color = Color(0.95, 0.88, 0.65)
	env.fog_light_color = Color(1.0, 0.95, 0.85)
	var p := rose.position + Vector3(0, 1.75, 3.2)
	cam.transform = Transform3D(Basis.looking_at(rose.position + Vector3(0, 1.45, 0) - p, Vector3.UP), p)
	ui.cielo = "L'EMPIREO"
	ui.cielo_t = 3.0
	# l'interrogatorio finale: solo domande sue, piu' veloci
	waiting = false
	hud.clear_question()
	gap_timer = 2.5
	q_slow = 4.2
	q_fast = 3.0
	gap_min = 0.7
	gap_max = 1.2
	hud.say("Mamma", "Eccoti. Finalmente. Siediti. No, stai in piedi. Rispondimi.", Color(1, 0.82, 0.9))


func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _next_question() -> Dictionary:
	if empireo and not final_deck.is_empty():
		return final_deck.pop_back()
	return super._next_question()


func _update_empireo(delta: float) -> void:
	emp_t += delta
	luce = minf(100.0, luce + delta * 20.0)
	hud.set_meter(luce)
	hud.set_stress(ansia / 100.0)


func _time_up() -> void:
	_begin_ending()
	end_t = 0.0
	Forme.sfx(self, "abbraccio.wav", 0.0)
	hud.say("Mamma", "Vieni qua.", Color(1, 0.82, 0.9))


func _animate(delta: float) -> void:
	hurt = maxf(0.0, hurt - delta * 1.5)
	glow = maxf(0.0, glow - delta * 2.0)
	if ui != null:
		ui.white = maxf(0.0, ui.white - delta * 0.8) if end_t < 0.0 else minf(1.0, end_t / 3.5)
	if env != null:
		env.adjustment_brightness = 1.0 + glow * 0.25 - hurt * 0.3
	if not empireo:
		for s in stars:
			s.position.y -= (rise + 4.0) * delta
			if s.position.y < -4.0:
				s.position = Vector3(rng.randf_range(-9, 9), 80.0, rng.randf_range(-9, 9))
		for i in choirs.size():
			var c := choirs[i]
			c.rotation.y += delta * (0.3 if i % 2 == 0 else -0.25)
			c.position.y -= rise * 0.5 * delta
			if c.position.y < -10.0:
				c.position.y += 80.0
		var shake := Vector3(sin(t * 47.0), 0, cos(t * 41.0)) * 0.05 * hurt
		cam.position = Vector3(pos.x, 0.0, pos.y) + shake
		cam.rotation_degrees = Vector3(90 - vel.y * 2.0, 0, -vel.x * 2.5)
	else:
		# la mamma respira, la camera si avvicina piano
		var p := rose.position + Vector3(sin(t * 0.3) * 0.2, 1.75, 3.2 - minf(emp_t, 30.0) * 0.03)
		if end_t >= 0.0:
			end_t += delta
			p = rose.position + Vector3(0, 1.6, maxf(0.45, 2.3 - end_t * 0.6))
		cam.position = cam.position.lerp(p, minf(1.0, delta * 2.0))
		cam.look_at(rose.position + Vector3(0, 1.5, 0), Vector3.UP)
		if end_t > 4.2 and state != S.OVER:
			_the_end()


func _the_end() -> void:
	var d := Commedia.carica()
	var stats := tr("Bruciature all'Inferno: %d%%") % int(d["bruciature"]) + "\n" + tr("Errori sulla montagna: %d") % int(d["p_rimaste"]) + "\n" + tr("Risposte sbagliate alla mamma (13-15): %d") % (int(d["sbagli"]) + sbagli)
	var nota := tr("Grazie per aver giocato!\nSe il gioco vi piace, arriveranno nuovi livelli. Gratis.")
	_finish(true, tr(win_text) + "\n\n" + stats + "\n\n" + nota)
