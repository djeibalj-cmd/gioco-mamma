extends "res://livello_base.gd"
# LIVELLO 15: LA DIVINA CHIAMATA - III. PARADISO (il finale del gioco)
# I cieli di Dante sono PIANETI VERI, ognuno con la sua gravita': ci cammini tutto intorno, anche a testa in giu'.
# Su ogni pianeta tocchi le TRE ANIME (le luci) e si accende la STELLA DI LANCIO: ci sali sopra, SPAZIO, e voli
# al pianeta dopo. Ogni cielo ha la sua regola:
#   Luna       gravita' bassa: salti lunghissimi
#   Mercurio   il sole gli gira intorno: la parte illuminata BRUCIA, si cammina nell'ombra
#   Venere     coppie di anime innamorate volano basse: se le urti ti spingono via
#   Sole       ci cammini sopra (!): le macchie che si accendono ERUTTANO
#   Marte      piovono meteore (cerchio rosso a terra = sta arrivando)
#   Giove      gravita' fortissima (salti poco), vento a fasce, fulmini
#   Saturno    schegge di ghiaccio degli anelli che sfrecciano basse
# Da Saturno parte la Scala di Giacobbe: volo finale tra le Stelle Fisse e il Primo Mobile, fino all'Empireo.
# Li', sulla Candida Rosa, ti aspetta la mamma. Come Beatrice. L'ultimo interrogatorio, di persona.
# Gli errori del Purgatorio pesano: piu' gravita' (salti meno).
#   W A S D / levetta    cammini        SHIFT / RB   corri       SPAZIO / A   salti (sulla stella: lancio)
#   MOUSE / levetta dx   guardi         I / O / P    rispondi alla mamma
# LUCE a zero (bruciature, colpi) = ricadi in Purgatorio. Tempo finito = la mamma si stanca di aspettare.

const Commedia := preload("res://commedia.gd")
const Corpo := preload("res://corpo.gd")
const Fuoco := preload("res://fuoco.gd")

const EYE := 1.6
const WALK := 4.6
const RUN := 7.2
const JUMP_V := 6.0
const TOCCO := 1.7            # quanto vicino devi passare a un'anima per prenderla
const ANIME := 3
const ALTEZZA_EMPIREO := 330.0

# i cieli: nome, raggio, gravita', tipo (regola), texture, colore, colore dell'atmosfera, chi parla, cosa dice, la regola
const PIANETI := [
	{"nome": "CIELO DELLA LUNA", "r": 9.0, "g": 4.0, "tipo": 0, "tex": "rupe", "tint": Color(0.86, 0.86, 0.9), "atm": Color(0.55, 0.62, 0.85),
		"chi": "Un'anima", "dice": "Qui stanno quelli che avevano promesso di chiamare. E poi hanno chiamato. Tardi.",
		"regola": "Gravità bassa: i salti sono lunghissimi"},
	{"nome": "CIELO DI MERCURIO", "r": 8.0, "g": 8.5, "tipo": 1, "tex": "rupe", "tint": Color(0.8, 0.7, 0.6), "atm": Color(1.0, 0.6, 0.3),
		"chi": "Un'anima", "dice": "Io ho chiamato mia madre tutti i giorni per 40 anni. Ora la chiamo da qui. Prende benissimo.",
		"regola": "Il sole gira intorno al pianeta: la parte illuminata BRUCIA. Cammina nell'ombra"},
	{"nome": "CIELO DI VENERE", "r": 10.0, "g": 8.5, "tipo": 2, "tex": "marmo", "tint": Color(1.0, 0.8, 0.84), "atm": Color(1.0, 0.55, 0.75),
		"chi": "Zia Carmela", "dice": "Nipote! Ce l'hai fatta! Il gatto sta bene? E i miei soprammobili? Li hai spolverati?",
		"regola": "Le coppie di innamorati volano basse: non disturbarle"},
	{"nome": "CIELO DEL SOLE", "r": 14.0, "g": 9.5, "tipo": 3, "tex": "masso_lavico", "tint": Color(1.0, 0.85, 0.7), "atm": Color(1.0, 0.7, 0.25),
		"chi": "Un sapiente", "dice": "Ho scritto 40 libri. Mia madre ne ha letto uno. Ha detto: \"Carino. Ma mangi?\"",
		"regola": "Cammini sul Sole. Le macchie che si accendono ERUTTANO"},
	{"nome": "CIELO DI MARTE", "r": 10.0, "g": 9.0, "tipo": 4, "tex": "roccia", "tint": Color(0.95, 0.55, 0.4), "atm": Color(1.0, 0.4, 0.3),
		"chi": "Un guerriero", "dice": "Ho combattuto cento battaglie. Ma quando mamma diceva il mio nome con tutti e due i cognomi...",
		"regola": "Piovono meteore: il cerchio rosso a terra è dove cadono"},
	{"nome": "CIELO DI GIOVE", "r": 13.0, "g": 15.0, "tipo": 5, "tex": "rupe", "tint": Color(1.0, 0.9, 0.8), "atm": Color(0.95, 0.8, 0.6),
		"chi": "Un re giusto", "dice": "La giustizia è una cosa seria. Come il \"te l'avevo detto\" di una madre.",
		"regola": "Gravità fortissima, vento a fasce e fulmini"},
	{"nome": "CIELO DI SATURNO", "r": 10.0, "g": 8.0, "tipo": 6, "tex": "rupe", "tint": Color(1.0, 0.92, 0.75), "atm": Color(1.0, 0.88, 0.6),
		"chi": "Un monaco", "dice": "Silenzio e preghiera. E il telefono in modalità aereo. Tranne per la mamma.",
		"regola": "Le schegge di ghiaccio degli anelli sfrecciano basse"},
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
	{"q": "Hai camminato sul Sole? Senza cappello?", "a": ["Col cappello, mamma", "Scalzo", "Mi sono abbronzato"], "good": 0},
	{"q": "Quante volte ti ho chiamato in tutto il gioco? Lo sai?", "a": ["Troppe poche, mamma", "Mille", "Ho smesso di contare"], "good": 0},
	{"q": "Mi vuoi bene?", "a": ["Tantissimo, mamma", "Dipende dal giorno", "Sì, sì, sì"], "good": 0},
	{"q": "Allora? Mi abbracci o devo chiamarti un'altra volta?", "a": ["Ti abbraccio, mamma", "Prima finisco la telefonata", "Ti richiamo io"], "good": 0},
]


class Cielo extends Control:
	var banner := ""
	var banner_sub := ""
	var banner_t := 0.0
	var white := 0.0
	var burn := 0.0
	var hurt := 0.0
	var anime := 0
	var anime_on := false
	var stella := false
	var hint := ""
	var arrow_on := false
	var arrow_ang := 0.0
	var arrow_txt := ""
	var t := 0.0
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		banner_t = maxf(0.0, banner_t - delta)
		queue_redraw()

	func _draw() -> void:
		var W := 1280.0
		# bruciatura (Mercurio, Sole): bordi arancio che pulsano; colpo: bordi rossi
		if burn > 0.01:
			_vignetta(Color(1.0, 0.45, 0.1, 0.55 * burn * (0.8 + 0.2 * sin(t * 12.0))))
		if hurt > 0.01:
			_vignetta(Color(0.8, 0.05, 0.05, 0.6 * hurt))
		if banner_t > 0.0:
			var a := clampf(banner_t, 0.0, 1.0) * clampf((5.0 - banner_t) * 2.0, 0.0, 1.0)
			draw_string_outline(font_b, Vector2(0, 238), tr(banner), HORIZONTAL_ALIGNMENT_CENTER, W, 46, 5, Color(0.08, 0.04, 0.12, a * 0.4))
			draw_string(font_b, Vector2(0, 238), tr(banner), HORIZONTAL_ALIGNMENT_CENTER, W, 46, Color(1, 0.96, 0.82, a))
			if banner_sub != "":
				draw_multiline_string_outline(font_m, Vector2(300, 274), tr(banner_sub), HORIZONTAL_ALIGNMENT_CENTER, 570, 22, -1, 4, Color(0.08, 0.04, 0.12, a * 0.4))
				draw_multiline_string(font_m, Vector2(300, 274), tr(banner_sub), HORIZONTAL_ALIGNMENT_CENTER, 570, 22, -1, Color(1, 0.9, 0.7, a * 0.95))
		if anime_on:
			# le tre anime del pianeta: tre luci (piene = prese), poi la stella
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.05, 0.12, 0.6)
			sb.set_corner_radius_all(14)
			sb.border_color = Color(1.0, 0.9, 0.55, 0.55)
			sb.set_border_width_all(2)
			draw_style_box(sb, Rect2(Vector2(30, 205), Vector2(230, 56)))
			for i in 3:
				var c := Vector2(58 + i * 40, 233)
				var on := i < anime
				draw_circle(c, 13.0, Color(1.0, 0.92, 0.6, 0.25 if on else 0.08))
				draw_circle(c, 7.0 if on else 5.0, Color(1, 0.97, 0.85) if on else Color(0.6, 0.6, 0.7, 0.6))
			var sc := Vector2(200, 233)
			_stella(sc, 16.0 + (sin(t * 6.0) * 2.0 if stella else 0.0), Color(1.0, 0.82, 0.25) if stella else Color(0.4, 0.4, 0.48))
		if arrow_on:
			# bussola: da che parte e' il prossimo obiettivo (sul pianeta "avanti" e' l'orizzonte)
			var c := Vector2(640, 108)
			var d := Vector2(sin(arrow_ang), -cos(arrow_ang))
			var s := Vector2(d.y, -d.x)
			var tip := c + d * 26.0
			draw_circle(c, 30.0, Color(0.05, 0.05, 0.12, 0.45))
			draw_colored_polygon(PackedVector2Array([tip, c - d * 10.0 + s * 13.0, c - d * 4.0, c - d * 10.0 - s * 13.0]), Color(1.0, 0.9, 0.5, 0.95))
			draw_string(font_m, Vector2(0, 160), arrow_txt, HORIZONTAL_ALIGNMENT_CENTER, W, 18, Color(1, 0.95, 0.8, 0.9))
		if hint != "":
			draw_string(font_b, Vector2(0, 520), hint, HORIZONTAL_ALIGNMENT_CENTER, W, 28, Color(1, 0.95, 0.7, 0.75 + 0.25 * sin(t * 6.0)))
		if white > 0.0:
			draw_rect(Rect2(Vector2.ZERO, Vector2(W, 720)), Color(1, 1, 0.97, clampf(white, 0.0, 1.0)))

	func _vignetta(c: Color) -> void:
		var W := 1280.0
		var H := 720.0
		for k in 6:
			var w := 18.0 + float(k) * 14.0
			var cc := Color(c.r, c.g, c.b, c.a * (1.0 - float(k) / 6.0) * 0.4)
			draw_rect(Rect2(0, 0, W, w), cc)
			draw_rect(Rect2(0, H - w, W, w), cc)
			draw_rect(Rect2(0, 0, w, H), cc)
			draw_rect(Rect2(W - w, 0, w, H), cc)

	func _stella(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := float(i) / 10.0 * TAU - PI * 0.5
			var rr := r if i % 2 == 0 else r * 0.45
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, col)


var cam: Camera3D
var ui: Cielo
var env: Environment
var sky_mat: ShaderMaterial
var luce_dir: DirectionalLight3D
var atm_mats: Array = []
var _rocce: Array = []
var pl: CharacterBody3D
var pb := Basis.IDENTITY          # il corpo: y = testa (verso fuori dal pianeta), -z = avanti
var pitch := -0.28
var yaw_in := 0.0
var pianeti: Array = []           # {"c", "r", "g", "tipo", "node", "mat", "anime": [{"n", "p", "nrm", "preso"}], "stella", "stella_p", "stella_n", "on", "land"}
var cur := 0
var luce := 100.0
var peso := 0
var gmul := 1.0
var jump_buf := 0.0
var coyote := 0.0
var knock_t := 0.0
var air := false
var air_top := 0.0
var step_t := 0.0
var step_snd := 0.0
var shake := 0.0
var burn_snd := 0.0
var last_ground := Vector3.ZERO
var wind_prev := Vector3.ZERO
var wind_snd: AudioStreamPlayer
var volo: Dictionary = {}         # volo con la stella di lancio: {"p0".."p3", "T", "t", "to", "u0", "u1"}
var movers: Array = []            # coppie di Venere, schegge di Saturno: {"n", "axis", "base", "w", "ph", "h", "rad", "dmg", "msg"}
var eventi: Array = []            # eruzioni, meteore, fulmini: {"k", "p", "n", "t", "warn", "mark", "mmat", "fx", "done", "r"}
var ev_t := 2.0
var hit_cd := 0.0
var sun_ang := 0.0
var scala: Node3D
var ladder_base := Vector3.ZERO
var emp_pos := Vector3.ZERO

var rose: Node3D
var mamma: Node3D
var empireo := false
var emp_t := 0.0
var end_t := -1.0
var final_deck: Array = []
var sbagli := 0
var _mark_sh: Shader
var _pill_sh: Shader


func _init() -> void:
	level_num = 15
	level_name = "PARADISO"
	level_time = 420.0
	next_scene = ""
	music_file = "musica_paradiso.ogg"
	music_db = -12.0
	q_slow = 8.0
	q_fast = 6.5
	gap_min = 5.0
	gap_max = 8.0
	intro_text = "I cieli del Paradiso sono pianeti. Veri. Con la loro gravità.\nCammini tutto intorno, anche a testa in giù.\n\nSu ogni pianeta tocca le TRE ANIME: si accende la STELLA DI LANCIO.\nSali sulla stella e premi SPAZIO: voli al cielo dopo.\nOgni cielo ha la sua regola. In cima, la mamma. Di persona.\n\nW A S D  cammini      SHIFT  corri      SPAZIO  salti      MOUSE  guardi\nI / O / P (1 / 2 / 3)  rispondi alla mamma"
	win_text = "La mamma ti abbraccia. Dopo tutto quello che hai passato.\n\"Era così difficile? Bastava rispondere.\""
	ansia_lose_text = "Anche in Paradiso, la mamma si è arrabbiata.\nGli angeli hanno fatto finta di niente.\nSan Pietro ti ha restituito il telefono: \"Richiamala.\""
	mom_questions = [
		{"q": "Sei a testa in giù? Ti va il sangue alla testa!", "a": ["No mamma, è la gravità", "Sì, vedo tutto rosso", "Sono un pipistrello"], "good": 0},
		{"q": "Hai messo la crema? Lassù il sole picchia.", "a": ["Protezione 50, mamma", "Mi sto cuocendo", "Che crema?"], "good": 0},
		{"q": "Su Venere ci sono le ragazze? Non distrarti.", "a": ["Penso solo a te, mamma", "Tantissime", "Si baciano tutti"], "good": 0},
		{"q": "Non toccare il Sole che scotta!", "a": ["Non lo tocco, mamma", "Ci sto camminando sopra", "Troppo tardi"], "good": 0},
		{"q": "Marte? Ma non era il pianeta della guerra? Torna subito!", "a": ["Sono di passaggio, mamma", "Mi tirano i meteoriti", "Ho fatto amicizia"], "good": 0},
		{"q": "Su Giove pesi tre volte tanto. Te l'avevo detto di non mangiare schifezze.", "a": ["Ho mangiato sano, mamma", "Peso duecento chili", "È colpa della gravità"], "good": 0},
		{"q": "Gli anelli di Saturno: me ne porti uno?", "a": ["Te ne porto due, mamma", "Sono di ghiaccio", "Non entrano in valigia"], "good": 0},
		{"q": "Con chi stai volando? Non salire sulle stelle degli sconosciuti.", "a": ["È una stella per bene, mamma", "Con un angelo", "Da solo, senza cintura"], "good": 0},
		{"q": "Quanto ti manca? Si fredda tutto.", "a": ["Pochissimo, mamma", "Sette pianeti", "Non lo so"], "good": 0},
	]


# ------------------------------------------------------------ geometria

static func _frame(up: Vector3, fwd_hint := Vector3.ZERO) -> Basis:
	var y := up.normalized()
	var f := fwd_hint - y * fwd_hint.dot(y)
	if f.length() < 0.05:
		f = Vector3.FORWARD - y * Vector3.FORWARD.dot(y)
		if f.length() < 0.05:
			f = Vector3.RIGHT - y * Vector3.RIGHT.dot(y)
	var z := -f.normalized()
	var x := y.cross(z).normalized()
	return Basis(x, y, z)


# direzione a caso sulla sfera, lontana almeno "min_ang" (radianti) da tutte quelle date
func _dir_lontana(evita: Array, min_ang: float) -> Vector3:
	var best := Vector3.UP
	var best_m := -1.0
	for k in 300:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if d.length() < 0.1 or d.length() > 1.0:
			continue
		d = d.normalized()
		var m := PI
		for e in evita:
			m = minf(m, d.angle_to(e))
		if m >= min_ang:
			return d
		if m > best_m:
			best_m = m
			best = d
	return best


# ------------------------------------------------------------ scena

func _build_level() -> void:
	var d := Commedia.carica()
	peso = clampi(int(d["p_rimaste"]), 0, 5)
	gmul = 1.0 + 0.07 * float(peso)
	env = make_env({"ambient_light_source": Environment.AMBIENT_SOURCE_COLOR, "ambient_light_color": Color(0.42, 0.42, 0.58), "ambient_light_energy": 0.45,
		"reflected_light_source": Environment.REFLECTION_SOURCE_DISABLED,
		"tonemap_exposure": 1.0, "glow_intensity": 1.0, "glow_bloom": 0.12, "glow_hdr_threshold": 0.9, "adjustment_contrast": 1.1, "adjustment_saturation": 1.1}, {})
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = _sky_shader()
	env.sky.sky_material = sky_mat
	luce_dir = DirectionalLight3D.new()
	luce_dir.rotation_degrees = Vector3(-50, 35, 0)
	Forme.put(luce_dir, {"light_color": Color(1.0, 0.95, 0.86), "light_energy": 1.35, "shadow_enabled": true,
		"directional_shadow_max_distance": 70.0, "directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		"light_angular_distance": 0.6, "shadow_blur": 1.4, "shadow_bias": 0.04, "shadow_normal_bias": 1.2})
	add_child(luce_dir)
	# riempimento: la luce che rimbalza dalle nebulose, fredda e senza ombre (il lato notte non e' piatto)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(40, 35 + 180, 0)
	Forme.put(fill, {"light_color": Color(0.5, 0.55, 0.9), "light_energy": 0.22, "shadow_enabled": false, "light_specular": 0.2})
	luce_dir.add_child(fill)
	_mark_sh = _marker_shader()
	_pill_sh = _pillar_shader()
	# i pianeti salgono a spirale: da ognuno si vede il prossimo, grande, nel cielo
	var c := Vector3.ZERO
	var a := 0.4
	for k in PIANETI.size():
		var P: Dictionary = PIANETI[k]
		if k > 0:
			var pr: float = PIANETI[k - 1]["r"]
			var dir := Vector3(cos(a), 0.42, sin(a)).normalized()
			c += dir * (pr + float(P["r"]) + 34.0)
			a += 0.95
		pianeti.append({"c": c, "r": float(P["r"]), "g": float(P["g"]), "tipo": int(P["tipo"]), "anime": [], "on": false})
	for k in pianeti.size():
		var Q: Dictionary = pianeti[k]
		if k == 0:
			Q["land"] = Vector3(0.25, 1.0, 0.3).normalized()
		else:
			Q["land"] = ((pianeti[k - 1]["c"] as Vector3) - (Q["c"] as Vector3)).normalized()
		# la stella: dall'altra parte del pianeta (su Saturno in cima: da li' parte la scala)
		if k == pianeti.size() - 1:
			Q["stella_n"] = Vector3.UP
		else:
			var nx: Vector3 = pianeti[k + 1]["c"]
			var verso := (nx - (Q["c"] as Vector3)).normalized()
			Q["stella_n"] = (verso + _dir_lontana([], 0.0) * 0.45 - (Q["land"] as Vector3) * 0.6).normalized()
		_build_pianeta(k)
	emp_pos = (pianeti[pianeti.size() - 1]["c"] as Vector3) + Vector3(0, ALTEZZA_EMPIREO, 0)
	_build_scala()
	_build_player()
	cam = make_camera(75.0, 5000.0)
	add_child(cam)
	_build_rose()
	_update_cam()


func _build_pianeta(k: int) -> void:
	var Q: Dictionary = pianeti[k]
	var P: Dictionary = PIANETI[k]
	var r: float = Q["r"]
	var tipo: int = Q["tipo"]
	var n := Node3D.new()
	n.position = Q["c"]
	add_child(n)
	Q["node"] = n
	var sm := SphereMesh.new()
	Forme.put(sm, {"radius": r, "height": r * 2.0, "radial_segments": 128, "rings": 64})
	var m := ShaderMaterial.new()
	m.shader = _planet_shader()
	m.set_shader_parameter("ta", Forme.tex(str(P["tex"]) + "_a.jpg"))
	m.set_shader_parameter("tn", Forme.tex(str(P["tex"]) + "_n.png"))
	m.set_shader_parameter("tint", P["tint"])
	m.set_shader_parameter("tipo", tipo)
	m.set_shader_parameter("sc", 0.2 if tipo != 3 else 0.12)
	Q["mat"] = m
	var mi := Forme.mi(n, sm, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r
	cs.shape = sh
	body.add_child(cs)
	n.add_child(body)
	# atmosfera: alone che sfuma sul bordo
	var am := ShaderMaterial.new()
	am.shader = _atm_shader()
	am.set_shader_parameter("col", P["atm"])
	am.set_shader_parameter("forza", 1.5 if tipo == 3 else (0.8 if tipo == 2 else 1.3))
	am.set_shader_parameter("sempre", 1.0 if tipo == 3 else 0.0)
	am.set_shader_parameter("rr", r * (1.35 if tipo == 3 else 1.08))
	atm_mats.append(am)
	var asm := SphereMesh.new()
	var ar := r * (1.35 if tipo == 3 else 1.08)
	Forme.put(asm, {"radius": ar, "height": ar * 2.0, "radial_segments": 64, "rings": 32})
	var atm := Forme.mi(n, asm, am, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	atm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tipo == 3:
		var sl := OmniLight3D.new()
		Forme.put(sl, {"light_color": Color(1.0, 0.72, 0.4), "light_energy": 3.0, "omni_range": r * 6.0, "omni_attenuation": 1.2})
		n.add_child(sl)
	if tipo == 6:
		_anelli(n, r)
	# le cose da evitare quando metto anime, sassi e stella
	var land: Vector3 = Q["land"]
	var sn: Vector3 = Q["stella_n"]
	var evita: Array = [land, sn]
	# le tre anime: lontane dall'arrivo, dalla stella e tra loro
	for i in ANIME:
		var dn := _dir_lontana(evita, 0.85 if tipo != 1 else 0.7)
		evita.append(dn)
		Q["anime"].append(_anima(n, dn, r))
	# sassi, cristalli: un po' di paesaggio (e qualche riparo)
	if tipo in [0, 1, 2, 4, 6]:
		var mat := Forme.mat("masso_" + str(P["tex"]) + "_par", str(P["tex"]), {"albedo_color": (P["tint"] as Color) * 0.95, "uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "normal_scale": 1.4})
		var nsassi := int(r * 1.4)
		for i in nsassi:
			var dn := _dir_lontana(evita, 0.32)
			var s := rng.randf_range(0.5, 1.4) * (1.0 if tipo != 2 else 0.8)
			var b := _frame(dn, Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
			var rk := Node3D.new()
			n.add_child(rk)
			rk.transform = Transform3D(b, dn * (r - s * 0.25))
			if tipo == 2:
				# Venere: cristalli rosa
				var cr := Forme.mat("cristallo_venere", "", {"albedo_color": Color(1.0, 0.7, 0.85, 0.85), "roughness": 0.08, "metallic": 0.2,
					"emission_enabled": true, "emission": Color(1.0, 0.45, 0.7), "emission_energy_multiplier": 0.6, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA})
				for j in 3:
					Forme.mi(rk, Forme.cyl(0.0, 0.22 * s, 1.6 * s, 6), cr, Vector3(rng.randf_range(-0.3, 0.3) * s, 0.7 * s, rng.randf_range(-0.3, 0.3) * s),
						Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 60), rng.randf_range(-20, 20)))
			else:
				var rmi := Forme.mi(rk, _rock_mesh(i % 5), mat, Vector3.ZERO, Vector3(0, rng.randf() * 360.0, 0), Vector3(s * rng.randf_range(0.9, 1.4), s * 0.75, s))
				rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				# sassolini attorno
				for q in 3:
					var ang := rng.randf() * TAU
					Forme.mi(rk, _rock_mesh((i + q + 2) % 5), mat, Vector3(cos(ang), 0.0, sin(ang)) * s * rng.randf_range(1.3, 2.0), Vector3(0, rng.randf() * 360.0, 0), Vector3.ONE * s * rng.randf_range(0.12, 0.25))
			var rb := StaticBody3D.new()
			var rc := CollisionShape3D.new()
			var rs := SphereShape3D.new()
			rs.radius = s * 0.7
			rc.shape = rs
			rb.add_child(rc)
			rk.add_child(rb)
	if tipo == 5:
		# Giove: nuvole che corrono sopra le bande
		# nuvole morbide: il bordo sfuma (niente palloncini di plastica)
		var nsh := Shader.new()
		nsh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 col : source_color = vec3(0.95, 0.88, 0.78);
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) { vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float e = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float n = n3(wp * 0.9 + vec3(TIME * 0.2, 0.0, 0.0)) * 0.6 + n3(wp * 2.3) * 0.4;
	ALBEDO = col * mix(0.85, 1.05, n);
	ALPHA = smoothstep(0.05, 0.75, e) * smoothstep(0.25, 0.6, n + e * 0.4) * 0.7;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.35);
}
"""
		var nm := ShaderMaterial.new()
		nm.shader = nsh
		for i in 26:
			var dn := _dir_lontana([], 0.0)
			# ogni nuvola: 3 sbuffi schiacciati PARALLELI alla superficie (non all'asse Y del mondo)
			var fb := _frame(dn, Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5))
			var hc := dn * (r + rng.randf_range(4.5, 8.0))
			for j in 3:
				var off := fb.x * (float(j) - 1.0) * rng.randf_range(1.2, 1.8) + fb.z * rng.randf_range(-0.6, 0.6)
				var pf := Forme.mi(n, Forme.sphere(1.0, 18), nm, hc + off, Vector3.ZERO, Vector3.ONE, false)
				pf.basis = fb * Basis.from_scale(Vector3(rng.randf_range(1.3, 2.0), rng.randf_range(0.45, 0.7), rng.randf_range(1.0, 1.5)))
	# la stella di lancio
	var st := Node3D.new()
	n.add_child(st)
	st.transform = Transform3D(_frame(sn), sn * (r + 0.35))
	var smat := StandardMaterial3D.new()
	Forme.put(smat, {"albedo_color": Color(0.45, 0.45, 0.5), "metallic": 0.8, "roughness": 0.3, "emission_enabled": true, "emission": Color(0.5, 0.5, 0.6), "emission_energy_multiplier": 0.2})
	var star := Forme.mi(st, _star_mesh(1.1, 0.48, 0.3), smat, Vector3(0, 0.15, 0))
	var beam := MeshInstance3D.new()
	var bm := ShaderMaterial.new()
	bm.shader = _pill_sh
	bm.set_shader_parameter("col", Color(1.0, 0.85, 0.4))
	bm.set_shader_parameter("forza", 1.4)
	beam.mesh = Forme.cyl(0.9, 0.9, 30.0, 24)
	beam.material_override = bm
	beam.position = Vector3(0, 15.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	st.add_child(beam)
	Q["stella"] = st
	Q["stella_mesh"] = star
	Q["stella_mat"] = smat
	Q["beam"] = beam


func _rock_mesh(v: int) -> Mesh:
	# una roccia: sfera schiacciata sotto e deformata dal rumore, normali ricalcolate (5 varianti in cache)
	while _rocce.size() <= v:
		_rocce.append(null)
	if _rocce[v] != null:
		return _rocce[v]
	var sm := SphereMesh.new()
	Forme.put(sm, {"radius": 1.0, "height": 2.0, "radial_segments": 32, "rings": 16})
	var arr := sm.get_mesh_arrays()
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nz := FastNoiseLite.new()
	nz.seed = 71 + v * 13
	nz.frequency = 0.9
	nz.fractal_octaves = 4
	var nz2 := FastNoiseLite.new()
	nz2.seed = 5 + v
	nz2.noise_type = FastNoiseLite.TYPE_CELLULAR
	nz2.frequency = 1.4
	for i in vv.size():
		var p: Vector3 = vv[i]
		var d := 1.0 + 0.32 * nz.get_noise_3dv(p * 1.3) - 0.12 * absf(nz2.get_noise_3dv(p * 1.1))
		p *= d
		if p.y < -0.25:
			p.y = lerpf(p.y, -0.25, 0.75)
		vv[i] = p
	arr[Mesh.ARRAY_VERTEX] = vv
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	_rocce[v] = m
	return m


func _anima(parent: Node3D, dn: Vector3, r: float) -> Dictionary:
	var n := Node3D.new()
	parent.add_child(n)
	n.transform = Transform3D(_frame(dn), dn * (r + 1.3))
	var core := Forme.mat("anima_paradiso", "", {"albedo_color": Color(1, 0.97, 0.88), "emission_enabled": true, "emission": Color(1.0, 0.92, 0.7),
		"emission_energy_multiplier": 6.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	Forme.mi(n, Forme.sphere(0.2, 12), core, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 2.2)
	halo.mesh = q
	var hm := StandardMaterial3D.new()
	Forme.put(hm, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true,
		"billboard_mode": BaseMaterial3D.BILLBOARD_ENABLED, "albedo_texture": Forme.tex("scintilla.png"), "albedo_color": Color(1.0, 0.85, 0.5, 0.9), "disable_receive_shadows": true})
	halo.material_override = hm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(halo)
	# scintille che salgono dall'anima (in coordinate locali: "su" e' la normale del pianeta)
	var pt := CPUParticles3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(0.16, 0.16)
	pt.mesh = pq
	var pm := StandardMaterial3D.new()
	Forme.put(pm, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("scintilla.png"), "albedo_color": Color(1.0, 0.9, 0.6), "vertex_color_use_as_albedo": true})
	pt.material_override = pm
	Forme.put(pt, {"amount": 16, "lifetime": 1.8, "local_coords": true, "emission_shape": CPUParticles3D.EMISSION_SHAPE_SPHERE, "emission_sphere_radius": 0.35,
		"direction": Vector3.UP, "spread": 25.0, "initial_velocity_min": 0.3, "initial_velocity_max": 0.8, "gravity": Vector3.ZERO,
		"scale_amount_min": 0.5, "scale_amount_max": 1.2})
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.95, 0.75, 1))
	grad.set_color(1, Color(1, 0.7, 0.3, 0))
	pt.color_ramp = grad
	pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(pt)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1.0, 0.88, 0.6), "light_energy": 1.4, "omni_range": 5.0})
	n.add_child(lt)
	return {"n": n, "nrm": dn, "r": r, "preso": false, "ph": rng.randf() * TAU}


func _star_mesh(ro: float, ri: float, th: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for i in 10:
		var a := float(i) / 10.0 * TAU
		var rr := ro if i % 2 == 0 else ri
		pts.append(Vector3(cos(a) * rr, 0, sin(a) * rr))
	var top := Vector3(0, th * 0.5, 0)
	var bot := Vector3(0, -th * 0.5, 0)
	for i in 10:
		var p0 := pts[i]
		var p1 := pts[(i + 1) % 10]
		# in Godot (v1-v0)x(v2-v0) punta al contrario della faccia davanti
		var nu := -((p0 - top).cross(p1 - top)).normalized()
		for v in [top, p0, p1]:
			st.set_normal(nu)
			st.add_vertex(v)
		var nd := -((p1 - bot).cross(p0 - bot)).normalized()
		for v in [bot, p1, p0]:
			st.set_normal(nd)
			st.add_vertex(v)
	return st.commit()


func _anelli(n: Node3D, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r0 := r * 1.55
	var r1 := r * 2.7
	var seg := 128
	for i in seg:
		var a0 := float(i) / float(seg) * TAU
		var a1 := float(i + 1) / float(seg) * TAU
		var v := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r1, 0, sin(a0) * r1), Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[idx])
			st.add_vertex(v[idx])
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	float u = UV.x;
	float b = 0.0;
	for (int i = 0; i < 6; i++) { float f = 9.0 + float(i) * 13.0; b += sin(u * f + h(float(i)) * 6.0) * (0.5 / (1.0 + float(i))); }
	float a = smoothstep(-0.4, 0.6, b) * smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.85, u);
	a *= 1.0 - smoothstep(0.42, 0.45, u) * smoothstep(0.5, 0.47, u);
	ALBEDO = mix(vec3(0.85, 0.75, 0.58), vec3(1.0, 0.96, 0.88), smoothstep(0.0, 1.0, b * 0.5 + 0.5));
	ALPHA = a * 0.85;
	ROUGHNESS = 0.8;
}
"""
	m.shader = sh
	var ring := Forme.mi(n, st.commit(), m, Vector3.ZERO, Vector3(16, 0, 9), Vector3.ONE, false)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _build_scala() -> void:
	# la Scala di Giacobbe: d'oro, dalla cima di Saturno fin dentro la luce dell'Empireo
	var Q: Dictionary = pianeti[pianeti.size() - 1]
	ladder_base = (Q["c"] as Vector3) + Vector3.UP * (float(Q["r"]) + 1.6)
	scala = Node3D.new()
	scala.position = ladder_base + Vector3(2.6, 0, 0)
	add_child(scala)
	var gold := Forme.mat("oro_scala", "", {"albedo_color": Color(1.0, 0.82, 0.4), "metallic": 1.0, "roughness": 0.25, "emission_enabled": true,
		"emission": Color(1.0, 0.8, 0.35), "emission_energy_multiplier": 0.8})
	var h := ALTEZZA_EMPIREO - float(Q["r"]) - 4.0
	for sx in [-0.7, 0.7]:
		Forme.mi(scala, Forme.cyl(0.07, 0.07, h, 10), gold, Vector3(sx, h * 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Forme.cyl(0.045, 0.045, 1.4, 8)
	var nr := int(h / 0.9)
	mm.instance_count = nr
	for i in nr:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.6 + float(i) * 0.9, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = gold
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scala.add_child(mmi)


func _build_player() -> void:
	pl = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	pl.add_child(cs)
	Forme.put(pl, {"floor_max_angle": deg_to_rad(55.0), "floor_snap_length": 0.45, "safe_margin": 0.02})
	add_child(pl)
	var Q: Dictionary = pianeti[0]
	var land: Vector3 = Q["land"]
	var verso: Vector3 = (pianeti[1]["c"] as Vector3) - (Q["c"] as Vector3)
	pb = _frame(land, verso)
	pl.global_transform = Transform3D(pb, (Q["c"] as Vector3) + land * (float(Q["r"]) + 0.05))
	pl.up_direction = land
	last_ground = pl.global_position


func _build_rose() -> void:
	# l'Empireo: la Candida Rosa (petali bianchi a gradoni) e la mamma al centro, su una nuvola, con l'aureola
	rose = Node3D.new()
	rose.position = emp_pos
	rose.visible = false
	add_child(rose)
	for row in 5:
		# dal centro (oro caldo) al bordo (bianco rosato): la rosa ha profondita'
		var tr_ := float(row) / 4.0
		var petal := Forme.mat("petalo_rosa_r%d" % row, "", {"albedo_color": Color(0.95, 0.84, 0.62).lerp(Color(0.95, 0.92, 0.94), sqrt(tr_)),
			"roughness": 0.65, "rim_enabled": true, "rim": 0.25, "rim_tint": 0.5})
		var n := 10 + row * 4
		var r := 3.5 + float(row) * 2.6
		for j in n:
			var a := float(j) / float(n) * TAU + float(row) * 0.2
			Forme.mi(rose, Forme.sphere(1.0, 32), petal, Vector3(cos(a) * r, float(row) * 1.2 - 0.3, sin(a) * r), Vector3(0, -rad_to_deg(a), 25.0 + float(row) * 8.0),
				Vector3(1.7 + float(row) * 0.25, 0.14, 0.8 + float(row) * 0.06))
	var cloud := Forme.mat("nuvola_angelo", "", {"albedo_color": Color(1, 1, 1), "roughness": 1.0, "emission_enabled": true, "emission": Color(0.9, 0.92, 1.0), "emission_energy_multiplier": 0.35})
	for k in 8:
		var a := float(k) / 8.0 * TAU
		Forme.mi(rose, Forme.sphere(0.6, 24), cloud, Vector3(cos(a) * 0.9, -0.1, sin(a) * 0.9))
	mamma = Corpo.new("mamma")
	mamma.modello = "mamma"
	mamma.position = Vector3(0, 0.15, 0)
	rose.add_child(mamma)
	var gold := Forme.mat("aureola", "", {"albedo_color": Color(1, 0.85, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.3), "emission_energy_multiplier": 3.0})
	var halo := TorusMesh.new()
	Forme.put(halo, {"inner_radius": 0.16, "outer_radius": 0.2, "rings": 24, "ring_segments": 8})
	Forme.mi(rose, halo, gold, Vector3(0, 1.85, -0.02), Vector3(15, 0, 0), Vector3.ONE, false)
	var glow_l := OmniLight3D.new()
	glow_l.position = Vector3(0, 3.0, 2.0)
	Forme.put(glow_l, {"light_color": Color(1.0, 0.95, 0.8), "light_energy": 1.1, "omni_range": 12.0, "shadow_enabled": true})
	rose.add_child(glow_l)


# ------------------------------------------------------------ shader

func _sky_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type sky;
uniform float luce = 0.0;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * n3(p); p = p * 2.03 + vec3(1.7, -2.3, 0.9); a *= 0.5; } return s; }
float stelle(vec3 d, float sc, float soglia) {
	vec3 q = d * sc; vec3 i = floor(q); vec3 f = fract(q) - 0.5;
	float h = h3(i);
	vec3 o = vec3(h3(i + 1.3), h3(i + 2.7), h3(i + 5.1)) - 0.5;
	float r = length(f - o * 0.6);
	return step(soglia, h) * smoothstep(0.09, 0.0, r) * (1.0 + 6.0 * h3(i + 9.0));
}
void sky() {
	vec3 d = EYEDIR;
	float n = fbm(d * 2.2);
	float n2 = fbm(d * 4.5 + vec3(5.0, 1.0, 3.0));
	vec3 base = mix(vec3(0.008, 0.01, 0.035), vec3(0.05, 0.03, 0.11), smoothstep(0.3, 0.8, n));
	// nebulose: oro e azzurro (la luce dell'Empireo che filtra)
	vec3 neb = vec3(1.0, 0.62, 0.3) * pow(smoothstep(0.48, 0.9, n2), 2.0) * 0.55 + vec3(0.35, 0.45, 1.0) * pow(smoothstep(0.5, 0.92, n), 3.0) * 0.5;
	// la Via Lattea: una fascia di stelle fitte
	float band = exp(-pow(dot(d, normalize(vec3(0.3, 0.2, 1.0))) * 3.2, 2.0));
	vec3 col = base + neb + vec3(0.45, 0.42, 0.55) * band * fbm(d * 8.0) * 0.35;
	col += vec3(stelle(d, 160.0, 0.982)) + vec3(1.0, 0.9, 0.8) * stelle(d, 420.0, 0.965) * 0.5 * (0.6 + band);
	// in alto, lontanissima, la luce dell'Empireo: cresce salendo
	float emp = pow(max(d.y, 0.0), 5.0);
	col += vec3(1.0, 0.88, 0.6) * emp * (0.25 + luce * 1.2);
	col = mix(col, vec3(1.0, 0.95, 0.85), luce * luce * 0.6 * smoothstep(-0.2, 0.6, d.y));
	COLOR = col;
}
"""
	return s


func _planet_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform int tipo = 0;
uniform float sc = 0.2;
uniform vec3 sole_dir = vec3(1.0, 0.0, 0.0);
varying vec3 op;
varying vec3 onr;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * n3(p); p = p * 2.03 + vec3(1.7, -2.3, 0.9); a *= 0.5; } return s; }
// crateri: per ogni cella una conca col bordo rialzato (scuro dentro, chiaro sul bordo)
float crateri(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); float res = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 o = vec3(h3(i + g), h3(i + g + 11.1), h3(i + g + 27.3));
		float rr = 0.18 + 0.22 * h3(i + g + 5.0);
		float d = length(g + o - f) / rr;
		if (d < 1.0) res -= (1.0 - d * d) * 0.55;
		res += exp(-pow((d - 1.0) * 7.0, 2.0)) * 0.3;
	}
	return res;
}
void vertex() { op = VERTEX; onr = NORMAL; }
void fragment() {
	vec3 n = normalize(onr);
	vec3 w = pow(abs(n), vec3(4.0)); w /= (w.x + w.y + w.z);
	vec3 p = op * sc;
	vec3 a = (texture(ta, p.zy) * w.x + texture(ta, p.xz) * w.y + texture(ta, p.xy) * w.z).rgb;
	vec3 a2 = (texture(ta, p.zy * 0.31) * w.x + texture(ta, p.xz * 0.31) * w.y + texture(ta, p.xy * 0.31) * w.z).rgb;
	vec3 nm = (texture(tn, p.zy) * w.x + texture(tn, p.xz) * w.y + texture(tn, p.xy) * w.z).rgb;
	// dettaglio fine: si vede solo da vicino (sotto i piedi), da lontano sparisce
	vec3 p3 = p * 4.3;
	vec3 a3 = (texture(ta, p3.zy) * w.x + texture(ta, p3.xz) * w.y + texture(ta, p3.xy) * w.z).rgb;
	vec3 n3 = (texture(tn, p3.zy) * w.x + texture(tn, p3.xz) * w.y + texture(tn, p3.xy) * w.z).rgb;
	float vic = 1.0 - smoothstep(4.0, 22.0, length(VERTEX));
	nm = normalize(mix(nm, n3, 0.45 * vic) * 2.0 - 1.0) * 0.5 + 0.5;
	vec3 dir = normalize(op);
	float big = fbm(dir * 3.0);
	vec3 col = mix(a, a2, 0.4) * tint * mix(0.72, 1.18, big);
	col *= mix(1.0, mix(0.8, 1.22, dot(a3, vec3(0.333))), 0.55 * vic);
	float occ = 1.0;
	vec3 emc = vec3(0.0);
	float rough = 0.92;
	if (tipo == 0) {
		float c = crateri(dir * 5.0) + 0.6 * crateri(dir * 11.0 + 3.0);
		col *= clamp(1.0 + c, 0.35, 1.45);
		occ = clamp(1.0 + c * 0.8, 0.45, 1.0);
		col *= mix(1.0, 0.55, smoothstep(0.52, 0.62, fbm(dir * 1.7 + 7.0)));
	} else if (tipo == 1) {
		float c = crateri(dir * 6.0);
		col *= clamp(1.0 + c * 0.7, 0.5, 1.3);
		float d = dot(dir, normalize(sole_dir));
		float day = smoothstep(0.05, 0.25, d);
		col = mix(col * 0.6, col * 1.25 + vec3(0.25, 0.12, 0.02), day);
		emc += (a * 0.35 + vec3(0.05)) * vec3(0.5, 0.55, 0.85) * (1.0 - day);
		emc = vec3(1.0, 0.45, 0.12) * day * (0.35 + 0.25 * fbm(dir * 9.0 + TIME * 0.3));
		emc += vec3(1.0, 0.75, 0.35) * exp(-pow((d - 0.12) * 16.0, 2.0)) * 1.4;
	} else if (tipo == 2) {
		float sw = fbm(dir * 3.5 + vec3(TIME * 0.02, 0.0, TIME * 0.015));
		col = mix(col, vec3(1.0, 0.72, 0.82), 0.3 * sw) * 0.85;
		emc = vec3(1.0, 0.4, 0.65) * 0.03;
		rough = 0.8;
	} else if (tipo == 3) {
		float s1 = fbm(dir * 4.0 + vec3(0.0, TIME * 0.06, 0.0));
		float g2 = fbm(dir * 13.0 - vec3(TIME * 0.12));
		vec3 hot = mix(vec3(1.0, 0.32, 0.04), vec3(1.0, 0.86, 0.45), s1);
		// crosta piu' scura dove si cammina (granuli), plasma acceso nelle crepe
		float crosta = smoothstep(0.42, 0.62, fbm(dir * 6.0 + 2.0));
		col = mix(hot * 0.35, a * vec3(0.26, 0.14, 0.08), crosta);
		emc = hot * (0.55 + 1.1 * g2) * mix(1.0, 0.08, crosta);
	} else if (tipo == 4) {
		float c = crateri(dir * 4.0);
		col *= clamp(1.0 + c * 0.6, 0.5, 1.3);
		occ = clamp(1.0 + c * 0.7, 0.5, 1.0);
		col *= mix(vec3(1.0), vec3(1.15, 0.72, 0.55), 0.5);
		col = mix(col, vec3(0.95, 0.9, 0.88), smoothstep(0.82, 0.9, abs(dir.y)));
	} else if (tipo == 5) {
		float turb = fbm(dir * 5.0 + vec3(TIME * 0.015, 0.0, 0.0));
		float b = sin(dir.y * 17.0 + turb * 3.5);
		vec3 c1 = vec3(0.88, 0.74, 0.56); vec3 c2 = vec3(0.6, 0.4, 0.28); vec3 c3 = vec3(0.96, 0.92, 0.84);
		col = mix(mix(c1, c2, b * 0.5 + 0.5), c3, smoothstep(0.62, 0.9, turb)) * mix(0.85, 1.12, a.r);
		vec3 sp = normalize(vec3(0.8, -0.35, 0.5));
		col = mix(col, vec3(0.78, 0.3, 0.17), smoothstep(0.32, 0.16, distance(dir, sp) + turb * 0.1));
	} else if (tipo == 6) {
		col = mix(col, vec3(0.96, 0.86, 0.62), 0.45) * (0.88 + 0.12 * sin(dir.y * 11.0 + fbm(dir * 4.0) * 2.5));
	}
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = clamp(rough + (dot(a3, vec3(0.333)) - 0.5) * 0.2, 0.05, 1.0);
	EMISSION = emc;
	AO = occ;
	AO_LIGHT_AFFECT = 0.35;
	SPECULAR = 0.35;
}
"""
	return s


func _atm_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0);
uniform float forza = 1.0;
uniform vec3 sole = vec3(0.0, 1.0, 0.0);
uniform float sempre = 0.0;
uniform float rr = 10.0;
void fragment() {
	// da vicino (in piedi sul pianeta) il guscio sarebbe una fascia bianca sull'orizzonte: lo lascio appena accennato
	float dc = distance(INV_VIEW_MATRIX[3].xyz, MODEL_MATRIX[3].xyz);
	float vic = mix(0.12, 1.0, smoothstep(rr * 1.25, rr * 2.4, dc));
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// diffusione: il bordo dalla parte del sole si accende, quello in ombra quasi sparisce
	float lit = mix(smoothstep(-0.35, 0.6, dot(nw, normalize(sole))), 1.0, sempre);
	float k = (pow(f, 2.6) * (0.12 + 1.1 * lit) + pow(f, 7.0) * 0.6 * lit) * forza * vic;
	vec3 c = mix(col, vec3(1.0, 0.82, 0.62), pow(f, 6.0) * 0.35 * lit);
	ALBEDO = c * k;
	ALPHA = clamp(k, 0.0, 1.0);
}
"""
	return s


func _marker_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.3, 0.1);
uniform float prog = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	if (d > 1.0) discard;
	float fill = (1.0 - d * 0.6) * (0.25 + 0.55 * prog);
	float edge = smoothstep(0.86, 0.97, d) * 1.4;
	float ring = smoothstep(0.07, 0.0, abs(d - (1.0 - prog))) * 1.6;
	float pulse = 0.7 + 0.3 * sin(TIME * (10.0 + prog * 20.0));
	float k = (fill + edge + ring) * pulse;
	ALBEDO = col * k;
	ALPHA = clamp(k, 0.0, 1.0);
}
"""
	return s


func _pillar_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.6, 0.2);
uniform float forza = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	float core = pow(1.0 - edge, 1.5);
	float v = UV.y;
	float fl = n2(vec2(UV.x * 12.0, v * 6.0 + TIME * 3.0)) * 0.6 + 0.4;
	float k = core * fl * smoothstep(0.0, 0.15, 1.0 - v) * smoothstep(1.0, 0.35, 1.0 - v) * forza;
	ALBEDO = col * k * 1.6;
	ALPHA = clamp(k, 0.0, 1.0);
}
"""
	return s


# ------------------------------------------------------------ HUD

func _after_hud() -> void:
	hud.show_meter("LUCE", Color(1.0, 0.9, 0.45))
	hud.set_meter(luce)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = Cielo.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font_b = load("res://assets/font/Poppins-Bold.ttf")
	ui.font_m = load("res://assets/font/Poppins-Medium.ttf")
	lay.add_child(ui)
	final_deck = FINALI.duplicate()
	final_deck.reverse()          # si pescano dalla fine: l'ordine resta quello scritto (l'abbraccio per ultimo)


func _on_start() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	wind_snd = Forme.player(self, "vento.ogg", -40.0, true)
	wind_snd.play()
	_arrivo(0)
	if peso > 0:
		get_tree().create_timer(4.5, false).timeout.connect(func():
			hud.notice(tr("Errori del Purgatorio: %d. Pesano: salti meno.") % peso))


func _arrivo(k: int) -> void:
	cur = k
	var P: Dictionary = PIANETI[k]
	ui.banner = P["nome"]
	ui.banner_sub = P["regola"]
	ui.banner_t = 5.0
	ui.anime_on = true
	ui.anime = 0
	ui.stella = false
	hud.say(tr(str(P["chi"])), P["dice"], Commedia.VIRGILIO_COL)
	Forme.sfx(self, "campana_cielo.wav", -6.0)
	ev_t = 2.5
	_pulisci_pericoli()
	var Q: Dictionary = pianeti[k]
	var tipo: int = Q["tipo"]
	if tipo == 1:
		# il sole parte dalla parte opposta all'arrivo: si atterra al buio
		var land: Vector3 = Q["land"]
		sun_ang = atan2(-land.z, -land.x)
	elif tipo == 2:
		for i in 5:
			_mover(Q, "coppia", 0.32 + rng.randf() * 0.12, 1.05, 1.25, 10.0, "Pomiciano! Non disturbare gli innamorati")
	elif tipo == 6:
		for i in 9:
			_mover(Q, "scheggia", 0.7 + rng.randf() * 0.35, 0.95, 0.9, 9.0, "Scheggia di ghiaccio dagli anelli!", true)


func _pulisci_pericoli() -> void:
	for m in movers:
		(m["n"] as Node3D).queue_free()
	movers.clear()
	for e in eventi:
		for key in ["mark", "fx"]:
			if e.get(key) != null and is_instance_valid(e[key]):
				(e[key] as Node3D).queue_free()
	eventi.clear()


func _mover(Q: Dictionary, kind: String, w: float, h: float, rad: float, dmg: float, msg: String, equatore := false) -> void:
	var n := Node3D.new()
	(Q["node"] as Node3D).add_child(n)
	var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	if equatore:
		# le schegge corrono parallele agli anelli (attorno all'asse inclinato del pianeta)
		axis = (Basis.from_euler(Vector3(deg_to_rad(16.0), 0, deg_to_rad(9.0))) * Vector3.UP).normalized()
	var base := axis.cross(Vector3(0.3, 0.8, 0.5)).normalized()
	if equatore:
		# su un parallelo vicino all'equatore (sopra o sotto)
		var lat := rng.randf_range(-0.55, 0.55)
		base = (base * cos(lat) + axis * sin(lat)).normalized()
	if kind == "coppia":
		var pink := Forme.mat("anima_innamorata", "", {"albedo_color": Color(1, 0.8, 0.9), "emission_enabled": true, "emission": Color(1.0, 0.45, 0.7),
			"emission_energy_multiplier": 5.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
		var spin := Node3D.new()
		n.add_child(spin)
		for sx in [-1.0, 1.0]:
			Forme.mi(spin, Forme.sphere(0.24, 12), pink, Vector3(sx * 0.32, 0, 0), Vector3.ZERO, Vector3.ONE, false)
		var lt := OmniLight3D.new()
		Forme.put(lt, {"light_color": Color(1.0, 0.5, 0.75), "light_energy": 1.6, "omni_range": 4.0})
		n.add_child(lt)
		var hm := StandardMaterial3D.new()
		Forme.put(hm, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true,
			"billboard_mode": BaseMaterial3D.BILLBOARD_ENABLED, "albedo_texture": Forme.tex("scintilla.png"), "albedo_color": Color(1.0, 0.5, 0.75, 0.9)})
		var q := QuadMesh.new()
		q.size = Vector2(2.6, 2.6)
		var halo := MeshInstance3D.new()
		halo.mesh = q
		halo.material_override = hm
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(halo)
	else:
		var ice := Forme.mat("ghiaccio_saturno", "", {"albedo_color": Color(0.8, 0.9, 1.0, 0.9), "roughness": 0.1, "metallic": 0.1,
			"emission_enabled": true, "emission": Color(0.6, 0.8, 1.0), "emission_energy_multiplier": 0.6, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA})
		Forme.mi(n, Forme.sphere(0.45, 8), ice, Vector3.ZERO, Vector3(rng.randf() * 90, rng.randf() * 90, 0), Vector3(1.6, 0.7, 0.9))
		var tr2 := MeshInstance3D.new()
		var tm := ShaderMaterial.new()
		tm.shader = _pill_sh
		tm.set_shader_parameter("col", Color(0.6, 0.8, 1.0))
		tm.set_shader_parameter("forza", 0.6)
		tr2.mesh = Forme.cyl(0.25, 0.02, 3.5, 10)
		tr2.material_override = tm
		tr2.rotation_degrees = Vector3(0, 0, 90)
		tr2.position = Vector3(1.8, 0, 0)
		tr2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(tr2)
	movers.append({"n": n, "axis": axis, "base": base, "w": w * (1.0 if rng.randf() < 0.5 else -1.0), "ph": rng.randf() * TAU, "h": h, "rad": rad, "dmg": dmg, "msg": msg, "r": Q["r"]})


# ------------------------------------------------------------ comandi

func _unhandled_input(event: InputEvent) -> void:
	if state == S.PLAY and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		yaw_in -= mm.relative.x * 0.0026
		pitch = clampf(pitch - mm.relative.y * 0.0026, -1.4, 1.4)
		return
	super._unhandled_input(event)


func _level_key(k: int) -> void:
	if k == KEY_SPACE:
		jump_buf = 0.18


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


# ------------------------------------------------------------ camminare su una sfera

func _physics_process(delta: float) -> void:
	if pl == null or state != S.PLAY or empireo or not volo.is_empty():
		return
	jump_buf = maxf(0.0, jump_buf - delta)
	coyote = maxf(0.0, coyote - delta)
	knock_t = maxf(0.0, knock_t - delta)
	var Q: Dictionary = pianeti[cur]
	var c: Vector3 = Q["c"]
	var r: float = Q["r"]
	var up := (pl.global_position - c).normalized()
	# il corpo si raddrizza: testa verso fuori dal pianeta (conserva la direzione in cui guardi)
	if pb.y.dot(up) < 0.9999:
		var ax := pb.y.cross(up)
		if ax.length() > 0.00001:
			pb = Basis(ax.normalized(), pb.y.angle_to(up)) * pb
	var st2: Vector2 = Pad.stick_dx()
	if st2.length() > 0.15:
		yaw_in -= st2.x * delta * 2.6
		pitch = clampf(pitch - st2.y * delta * 1.9, -1.4, 1.4)
	if yaw_in != 0.0:
		pb = Basis(up, yaw_in) * pb
		yaw_in = 0.0
	pb = pb.orthonormalized()
	pl.global_transform = Transform3D(pb, pl.global_position)
	pl.up_direction = up
	var g: float = float(Q["g"]) * gmul
	var v := pl.velocity - wind_prev
	var vu := v.dot(up)
	var vh := v - up * vu
	var inp := _move_input() if knock_t <= 0.2 else Vector2.ZERO
	var wish := pb.x * inp.x + pb.z * inp.y
	var speed := RUN if Input.is_key_pressed(KEY_SHIFT) else WALK
	var on_floor := pl.is_on_floor()
	if on_floor and knock_t <= 0.0:
		vh = vh.move_toward(wish * speed, 34.0 * delta)
		coyote = 0.12
		vu = minf(vu, 0.0)
	else:
		vh = vh.move_toward(wish * speed, 7.0 * delta) if vh.length() < speed + 0.5 else vh.move_toward(vh.normalized() * speed, 3.0 * delta)
		vu -= g * delta
	# sulla stella accesa: SPAZIO = lancio
	var sp: Vector3 = (Q["stella"] as Node3D).global_position
	var sulla_stella := pl.global_position.distance_to(sp) < 1.5
	if jump_buf > 0.0 and sulla_stella and bool(Q["on"]):
		jump_buf = 0.0
		_lancia()
		return
	if jump_buf > 0.0 and coyote > 0.0:
		vu = JUMP_V
		jump_buf = 0.0
		coyote = 0.0
		Forme.sfx(self, "salto.wav", -12.0, rng.randf_range(0.95, 1.1))
	var wind := _vento(up) if int(Q["tipo"]) == 5 else Vector3.ZERO
	wind_prev = wind
	pl.velocity = vh + up * vu + wind
	pl.move_and_slide()
	# sicurezza: mai dentro il pianeta, mai sparati via nello spazio
	var dist := pl.global_position.distance_to(c)
	if dist < r - 0.25:
		pl.global_position = c + up * (r + 0.05)
		pl.velocity = Vector3.ZERO
	elif dist > r + 45.0:
		pl.global_position = last_ground
		pl.velocity = Vector3.ZERO
	var now_floor := pl.is_on_floor()
	var h := dist - r
	if not now_floor:
		if not air:
			air = true
			air_top = h
		air_top = maxf(air_top, h)
	else:
		if air:
			air = false
			if air_top - h > 1.0:
				Forme.sfx(self, "atterraggio.wav", -16.0 + minf(air_top - h, 8.0), rng.randf_range(0.9, 1.1))
				shake = maxf(shake, clampf((air_top - h) * 0.05, 0.0, 0.3))
		last_ground = pl.global_position
		if vh.length() > 0.5:
			step_t += delta * vh.length() * 0.42
			step_snd -= delta * vh.length()
			if step_snd <= 0.0:
				step_snd = 2.1
				Forme.sfx(self, "passo_%d.wav" % (rng.randi() % 3 + 1), -17.0, rng.randf_range(0.85, 1.05))


func _vento(up: Vector3) -> Vector3:
	# Giove: fasce di vento che soffiano verso est o verso ovest a seconda della latitudine
	var est := Vector3.UP.cross(up)
	if est.length() < 0.05:
		return Vector3.ZERO
	est = est.normalized()
	var lat := asin(clampf(up.y, -1.0, 1.0))
	return est * 3.4 * sin(lat * 6.0 + t * 0.2)


func _knock(from: Vector3, forza: float, dmg: float, msg: String) -> void:
	if hit_cd > 0.0:
		return
	hit_cd = 0.9
	var Q: Dictionary = pianeti[cur]
	var up := (pl.global_position - (Q["c"] as Vector3)).normalized()
	var away := pl.global_position - from
	away -= up * away.dot(up)
	if away.length() < 0.05:
		away = pb.z
	pl.velocity = away.normalized() * forza + up * 5.0
	knock_t = 0.5
	luce -= dmg
	ui.hurt = 1.0
	shake = 0.8
	Forme.sfx(self, "urto.wav", -3.0, rng.randf_range(0.9, 1.1))
	Forme.sfx(self, "ahia.wav", -6.0)
	Pad.vibra(0.6, 0.9, 0.3)
	hud.notice(tr(msg))


# ------------------------------------------------------------ il lancio: da una stella al pianeta dopo

func _lancia() -> void:
	var Q: Dictionary = pianeti[cur]
	var sn: Vector3 = Q["stella_n"]
	var p0 := (Q["stella"] as Node3D).global_position + sn * 0.3
	var last := cur == pianeti.size() - 1
	Forme.sfx(self, "lancio.wav", 0.0)
	Forme.sfx(self, "campana_cielo.wav", -6.0, 1.2)
	Forme.sfx(self, "vento.ogg", -6.0)
	ui.anime_on = false
	ui.hint = ""
	ui.arrow_on = false
	_pulisci_pericoli()
	burn_zero()
	if last:
		# la Scala di Giacobbe: si sale dritti fino all'Empireo
		var top := emp_pos + Vector3(0, 1.65, 2.6)
		volo = {"p0": p0, "p1": ladder_base + Vector3(0, 70, 0), "p2": top + Vector3(0, -90, 6), "p3": top, "T": 11.0, "t": 0.0, "to": -1,
			"u0": sn, "u1": Vector3.UP, "fov": 80.0}
	else:
		var N: Dictionary = pianeti[cur + 1]
		var land: Vector3 = N["land"]
		var p3 := (N["c"] as Vector3) + land * (float(N["r"]) + 0.1)
		var L := p0.distance_to(p3)
		volo = {"p0": p0, "p1": p0 + sn * L * 0.55, "p2": p3 + land * L * 0.45, "p3": p3, "T": clampf(L / 22.0, 2.6, 4.2), "t": 0.0, "to": cur + 1,
			"u0": sn, "u1": land, "fov": 92.0}
	shake = 0.5


func burn_zero() -> void:
	ui.burn = 0.0


func _bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, s: float) -> Vector3:
	var u := 1.0 - s
	return a * u * u * u + b * 3.0 * u * u * s + c * 3.0 * u * s * s + d * s * s * s


func _update_volo(delta: float) -> void:
	volo["t"] = float(volo["t"]) + delta
	var T: float = volo["T"]
	var k := clampf(float(volo["t"]) / T, 0.0, 1.0)
	var s := k * k * (3.0 - 2.0 * k)
	var p := _bez(volo["p0"], volo["p1"], volo["p2"], volo["p3"], s)
	var p2 := _bez(volo["p0"], volo["p1"], volo["p2"], volo["p3"], minf(1.0, s + 0.02))
	var tg := p2 - p
	var u0: Vector3 = volo["u0"]
	var u1: Vector3 = volo["u1"]
	var upv := u0.slerp(u1, smoothstep(0.2, 0.95, s)) if u0.dot(u1) > -0.99 else u1
	var to: int = volo["to"]
	cam.fov = lerpf(75.0, float(volo["fov"]), sin(k * PI))
	if to < 0:
		# le Stelle Fisse, il Primo Mobile, poi la luce
		sky_mat.set_shader_parameter("luce", pow(smoothstep(0.3, 1.0, k), 2.0))
		if k > 0.28 and ui.banner != "CIELO DELLE STELLE" and k < 0.6:
			ui.banner = "CIELO DELLE STELLE"
			ui.banner_sub = "Nonno Virgilio, da lontano: \"Salutala da parte mia!\""
			ui.banner_t = 3.5
			Forme.sfx(self, "campana_cielo.wav", -4.0, 0.9)
		if k > 0.6 and ui.banner != "PRIMO MOBILE":
			ui.banner = "PRIMO MOBILE"
			ui.banner_sub = "Un angelo: \"Ancora un po'. Ha già preparato il discorso. E il ragù.\""
			ui.banner_t = 3.5
			Forme.sfx(self, "campana_cielo.wav", -4.0, 1.1)
		ui.white = smoothstep(0.82, 1.0, k) * 1.3
	var look := tg if tg.length() > 0.001 else -pb.z
	if to >= 0 and s > 0.7:
		# verso la fine si guarda il punto d'arrivo, gia' in piedi sul pianeta nuovo
		var N: Dictionary = pianeti[to]
		var land: Vector3 = N["land"]
		var verso: Vector3 = (pianeti[to + 1]["c"] as Vector3) - (N["c"] as Vector3) if to + 1 < pianeti.size() else -land
		var fb := _frame(land, verso)
		var a := smoothstep(0.7, 1.0, s)
		look = look.normalized().slerp(-fb.z, a) if look.normalized().dot(-fb.z) > -0.98 else -fb.z
	# la "testa" della camera: la parte di upv perpendicolare a dove guardi (se sono paralleli, tengo quella di prima)
	var ln := look.normalized()
	var upr := upv - ln * upv.dot(ln)
	if upr.length() < 0.2:
		upr = cam.global_transform.basis.y - ln * cam.global_transform.basis.y.dot(ln)
		if upr.length() < 0.05:
			upr = Vector3.BACK - ln * Vector3.BACK.dot(ln)
	var b := Basis.looking_at(ln, upr.normalized())
	var sh := Vector3(sin(t * 41.0), sin(t * 37.0), 0) * 0.04 * sin(k * PI)
	cam.global_transform = Transform3D(b, p + upv * 0.4 + b * sh)
	if k >= 1.0:
		cam.fov = 75.0
		if to < 0:
			volo = {}
			_start_empireo()
		else:
			var N: Dictionary = pianeti[to]
			var land: Vector3 = N["land"]
			var verso: Vector3 = (pianeti[to + 1]["c"] as Vector3) - (N["c"] as Vector3) if to + 1 < pianeti.size() else -land
			pb = _frame(land, verso)
			pitch = -0.28
			pl.global_transform = Transform3D(pb, (N["c"] as Vector3) + land * (float(N["r"]) + 0.15))
			pl.velocity = Vector3.ZERO
			pl.up_direction = land
			last_ground = pl.global_position
			volo = {}
			shake = 0.5
			Forme.sfx(self, "atterraggio.wav", -6.0)
			_arrivo(to)


# ------------------------------------------------------------ gioco

func _update_level(delta: float, diff: float) -> void:
	hit_cd = maxf(0.0, hit_cd - delta)
	if empireo:
		_update_empireo(delta)
		return
	if not volo.is_empty():
		return
	var Q: Dictionary = pianeti[cur]
	var c: Vector3 = Q["c"]
	var me := pl.global_position + pb.y * 0.9
	var up := (pl.global_position - c).normalized()
	# le anime
	var prese := 0
	var nuova := false
	for a in Q["anime"]:
		if bool(a["preso"]):
			prese += 1
			continue
		var n: Node3D = a["n"]
		if n.global_position.distance_to(me) < TOCCO:
			a["preso"] = true
			prese += 1
			luce = minf(100.0, luce + 12.0)
			Forme.sfx(self, "arpa_giusto.wav", -3.0, 1.0 + 0.12 * float(prese))
			var tw := create_tween()
			tw.tween_property(n, "global_position", cam.global_position + (-cam.global_transform.basis.z) * 0.6, 0.35).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.1, 0.35)
			tw.tween_callback(n.queue_free)
			nuova = true
	# la stella si controlla DOPO aver contato tutte le anime (si possono prendere in qualsiasi ordine)
	if nuova:
		if prese >= ANIME:
			if not bool(Q["on"]):
				_accendi_stella(Q)
		else:
			hud.notice(tr("Anima %d di 3") % prese)
	ui.anime = prese
	# la stella
	var sp: Vector3 = (Q["stella"] as Node3D).global_position
	ui.hint = ""
	if pl.global_position.distance_to(sp) < 1.5:
		if bool(Q["on"]):
			ui.hint = tr("SPAZIO   lancio!")
		else:
			ui.hint = tr("La stella è spenta: prima tocca le 3 anime")
	# bussola: verso l'anima piu' vicina, poi verso la stella
	var target := Vector3.INF
	var best := INF
	for a in Q["anime"]:
		if not bool(a["preso"]):
			var dd := (a["n"] as Node3D).global_position.distance_to(me)
			if dd < best:
				best = dd
				target = (a["n"] as Node3D).global_position
	if target == Vector3.INF and bool(Q["on"]):
		target = sp
	ui.arrow_on = target != Vector3.INF
	if ui.arrow_on:
		var dv := target - pl.global_position
		dv -= up * dv.dot(up)
		var cb := cam.global_transform.basis
		var fwd := (-cb.z - up * (-cb.z).dot(up))
		if fwd.length() < 0.1:
			fwd = -pb.z
		fwd = fwd.normalized()
		var rgt := up.cross(-fwd).normalized()
		ui.arrow_ang = atan2(dv.dot(rgt), dv.dot(fwd))
		var arco := float(Q["r"]) * (target - c).normalized().angle_to(up)
		ui.arrow_txt = "%d m" % int(round(arco))
	# la regola del pianeta
	_pericoli(Q, delta, up, me, diff)
	# luce: cala piano da sola (si ricarica con le anime)
	luce -= delta * 0.35
	hud.set_meter(luce)
	hud.set_stress(maxf(ansia / 100.0, clampf((30.0 - luce) / 30.0, 0.0, 1.0)))
	if wind_snd != null:
		var wv := 0.0
		if int(Q["tipo"]) == 5:
			wv = wind_prev.length() / 3.4
		wind_snd.volume_db = lerpf(-40.0, -10.0, clampf(wv, 0.0, 1.0))
	if luce <= 0.0:
		_finish(false, "La luce si è spenta e sei ricaduto giù,\ndritto in Purgatorio, sulla cornice dei distratti.\nLa mamma: \"Ti aspetto. Tanto ho tempo. L'eternità.\"")


func _accendi_stella(Q: Dictionary) -> void:
	Q["on"] = true
	ui.stella = true
	var m: StandardMaterial3D = Q["stella_mat"]
	Forme.put(m, {"albedo_color": Color(1.0, 0.82, 0.35), "metallic": 1.0, "roughness": 0.2, "emission": Color(1.0, 0.75, 0.25), "emission_energy_multiplier": 4.0})
	(Q["beam"] as Node3D).visible = true
	Forme.sfx(self, "campana_cielo.wav", -2.0, 1.3)
	Forme.sfx(self, "coro_decreto.wav", -8.0)
	hud.notice(tr("La stella di lancio si è accesa!"))


func _pericoli(Q: Dictionary, delta: float, up: Vector3, me: Vector3, diff: float) -> void:
	var tipo: int = Q["tipo"]
	ui.burn = maxf(0.0, ui.burn - delta * 1.5)
	if tipo == 1:
		# Mercurio: il sole gira intorno; dove batte, brucia
		sun_ang += delta * (0.2 + diff * 0.06)
		var sd := Vector3(cos(sun_ang), 0.22, sin(sun_ang)).normalized()
		(Q["mat"] as ShaderMaterial).set_shader_parameter("sole_dir", sd)
		luce_dir.global_transform = Transform3D(Basis.looking_at(-sd, Vector3.UP if absf(sd.y) < 0.95 else Vector3.FORWARD), luce_dir.global_position)
		if up.dot(sd) > 0.1:
			luce -= delta * 11.0
			ui.burn = minf(1.0, ui.burn + delta * 4.0)
			burn_snd -= delta
			if burn_snd <= 0.0:
				burn_snd = 0.9
				Forme.sfx(self, "bruciatura.wav", -10.0, rng.randf_range(0.9, 1.1))
				hud.notice(tr("Brucia! Torna nell'ombra"))
	else:
		luce_dir.rotation_degrees = luce_dir.rotation_degrees.lerp(Vector3(-50, 35, 0), minf(1.0, delta))
	# coppie e schegge che girano attorno
	for m in movers:
		var n: Node3D = m["n"]
		m["ph"] = float(m["ph"]) + float(m["w"]) * delta
		var pos: Vector3 = (m["base"] as Vector3).rotated(m["axis"], float(m["ph"])) * (float(m["r"]) + float(m["h"]))
		var prev := n.position
		n.position = pos
		var mv := pos - prev
		if mv.length() > 0.0001:
			var nu := pos.normalized()
			n.basis = _frame(nu, mv) * Basis(Vector3.UP, -PI * 0.5)
		if n.get_child_count() > 0 and n.get_child(0).get_child_count() > 0:
			(n.get_child(0) as Node3D).rotate_y(delta * 6.0)
		if n.global_position.distance_to(me) < float(m["rad"]):
			_knock(n.global_position, 8.0, float(m["dmg"]), str(m["msg"]))
	# eventi a terra (eruzioni, meteore, fulmini): cerchio d'avviso, poi il colpo
	if tipo in [3, 4, 5]:
		ev_t -= delta
		if ev_t <= 0.0:
			var gap := {3: [1.2, 1.7], 4: [0.9, 1.4], 5: [1.4, 2.1]}[tipo] as Array
			ev_t = lerpf(float(gap[1]), float(gap[0]), diff) * rng.randf_range(0.85, 1.15)
			_spawn_evento(Q, tipo, up)
	var keep: Array = []
	for e in eventi:
		e["t"] = float(e["t"]) + delta
		var tt: float = e["t"]
		var warn: float = e["warn"]
		var p: Vector3 = e["p"]
		var nn: Vector3 = e["n"]
		if tt < warn:
			(e["mmat"] as ShaderMaterial).set_shader_parameter("prog", tt / warn)
			if e["k"] == "meteora" and e["fx"] != null:
				var f := tt / warn
				(e["fx"] as Node3D).global_position = p + nn * lerpf(34.0, 0.5, f * f)
		elif not bool(e["done"]):
			e["done"] = true
			_colpo(e)
		else:
			var fx = e.get("fx")
			if e["k"] != "meteora" and fx != null and is_instance_valid(fx):
				var pm = (fx as Node3D).get_meta("mat", null)
				if pm != null:
					(pm as ShaderMaterial).set_shader_parameter("forza", maxf(0.0, 1.0 - (tt - warn) / float(e["dur"])) * float(e["fz"]))
			if tt - warn < 0.35 and me.distance_to(p + nn * 0.9) < float(e["r"]) + 0.6:
				_knock(p, 9.0, float(e["dmg"]), str(e["msg"]))
		if tt > warn + float(e["dur"]):
			for key in ["mark", "fx"]:
				if e.get(key) != null and is_instance_valid(e[key]):
					(e[key] as Node3D).queue_free()
			continue
		keep.append(e)
	eventi = keep


func _spawn_evento(Q: Dictionary, tipo: int, up: Vector3) -> void:
	var c: Vector3 = Q["c"]
	var r: float = Q["r"]
	# spesso proprio dove sei (o dove stai andando), a volte poco piu' in la'
	var d := up
	var vel := pl.velocity - up * pl.velocity.dot(up)
	if rng.randf() < 0.55:
		d = (pl.global_position + vel * 0.8 - c).normalized()
	else:
		var ax := up.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		d = up.rotated(ax, rng.randf_range(2.0, 6.0) / r)
	var p := c + d * r
	var kind := ["eruzione", "meteora", "fulmine"][tipo - 3] as String
	var col := {3: Color(1.0, 0.45, 0.08), 4: Color(1.0, 0.12, 0.05), 5: Color(0.55, 0.75, 1.0)}[tipo] as Color
	var rad := {3: 1.9, 4: 2.1, 5: 1.6}[tipo] as float
	var warn := {3: 1.3, 4: 1.25, 5: 1.0}[tipo] as float
	var mark := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(rad * 2.0, rad * 2.0)
	mark.mesh = pm
	var mm := ShaderMaterial.new()
	mm.shader = _mark_sh
	mm.set_shader_parameter("col", col)
	mark.material_override = mm
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.global_transform = Transform3D(_frame(d), p + d * 0.06)
	var e := {"k": kind, "p": p, "n": d, "t": 0.0, "warn": warn, "mark": mark, "mmat": mm, "fx": null, "done": false, "r": rad, "dur": 1.0, "fz": 1.0,
		"dmg": {3: 14.0, 4: 15.0, 5: 12.0}[tipo], "msg": {3: "Eruzione solare! Scotta!", 4: "Meteora di Marte! In pieno!", 5: "Fulmine di Giove! Ti ha preso!"}[tipo]}
	if kind == "meteora":
		var ball := Fuoco.palla(0.7, true)
		add_child(ball)
		ball.global_position = p + d * 34.0
		e["fx"] = ball
		e["dur"] = 0.6
		Forme.sfx(self, "fruscio.wav", -10.0, 0.6)
	eventi.append(e)


func _colpo(e: Dictionary) -> void:
	var p: Vector3 = e["p"]
	var d: Vector3 = e["n"]
	var near := pl.global_position.distance_to(p) < 14.0
	if e["k"] == "meteora":
		if e["fx"] != null and is_instance_valid(e["fx"]):
			(e["fx"] as Node3D).queue_free()
		var boom := Node3D.new()
		add_child(boom)
		boom.global_transform = Transform3D(_frame(d), p)
		var fl := Fuoco.fiamme(30, 2.2, 0.6, 0.8)
		fl.gravity = d * 3.0
		fl.one_shot = true
		fl.explosiveness = 0.8
		boom.add_child(fl)
		var sc := Fuoco.scintille(30, 6.0, 0.9)
		sc.one_shot = true
		sc.explosiveness = 0.9
		boom.add_child(sc)
		var fm := Fuoco.fumo(14, 2.4, 1.6)
		fm.one_shot = true
		fm.explosiveness = 0.7
		fm.gravity = d * 1.2
		boom.add_child(fm)
		e["fx"] = boom
		e["dur"] = 1.8
		Forme.sfx(self, "urto.wav", -2.0 if near else -12.0, 0.6)
		if near:
			shake = maxf(shake, 0.6)
		return
	# eruzione (fuoco) o fulmine (luce): colonna che parte da terra
	var col := MeshInstance3D.new()
	var lm := ShaderMaterial.new()
	lm.shader = _pill_sh
	var fulmine: bool = e["k"] == "fulmine"
	var hgt := 38.0 if fulmine else 9.0
	var rr := 0.35 if fulmine else 1.5
	lm.set_shader_parameter("col", Color(0.75, 0.85, 1.0) if fulmine else Color(1.0, 0.5, 0.12))
	lm.set_shader_parameter("forza", 2.5 if fulmine else 1.6)
	col.mesh = Forme.cyl(rr, rr * (0.6 if fulmine else 1.2), hgt, 16)
	col.material_override = lm
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.set_meta("mat", lm)
	add_child(col)
	col.global_transform = Transform3D(_frame(d), p + d * hgt * 0.5)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(0.7, 0.8, 1.0) if fulmine else Color(1.0, 0.55, 0.2), "light_energy": 8.0 if fulmine else 5.0, "omni_range": 12.0})
	lt.position = Vector3(0, -hgt * 0.5 + 1.5, 0)
	col.add_child(lt)
	if not fulmine:
		var fl := Fuoco.fiamme(36, 2.6, 0.8, 0.9)
		fl.gravity = d * 6.0
		fl.position = Vector3(0, -hgt * 0.5, 0)
		col.add_child(fl)
		var sc := Fuoco.scintille(24, 7.0, 1.0)
		sc.position = Vector3(0, -hgt * 0.5, 0)
		col.add_child(sc)
		e["dur"] = 1.1
		e["fz"] = 1.6
		Forme.sfx(self, "bruciatura.wav", -2.0 if near else -12.0, 0.7)
	else:
		e["dur"] = 0.35
		e["fz"] = 2.5
		env.adjustment_brightness = 1.6
		Forme.sfx(self, "tuono.wav", -2.0 if near else -9.0, rng.randf_range(0.9, 1.15))
	e["fx"] = col
	if near:
		shake = maxf(shake, 0.4)


# ------------------------------------------------------------ l'Empireo: la mamma, di persona

func _start_empireo() -> void:
	empireo = true
	emp_t = 0.0
	level_time = t_play + 150.0
	rose.visible = true
	ui.white = 1.4
	ui.banner = "L'EMPIREO"
	ui.banner_sub = ""
	ui.banner_t = 4.0
	ui.anime_on = false
	ui.arrow_on = false
	ui.hint = ""
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Forme.sfx(self, "campana_cielo.wav", -2.0)
	sky_mat.set_shader_parameter("luce", 0.55)
	env.ambient_light_color = Color(1.0, 0.92, 0.8)
	env.ambient_light_energy = 0.35
	env.glow_hdr_threshold = 1.3
	# luce da dietro le spalle del figlio, alta: il viso della mamma si legge, la rosa fa ombre
	luce_dir.global_transform = Transform3D(Basis.looking_at(Vector3(-0.35, -0.8, -0.6), Vector3.UP), luce_dir.global_position)
	luce_dir.light_energy = 1.15
	cam.fov = 50.0
	var p := rose.position + Vector3(0, 1.65, 2.6)
	cam.global_transform = Transform3D(Basis.looking_at(rose.position + Vector3(0, 1.45, 0) - p, Vector3.UP), p)
	# niente piu' telefonate: la mamma e' li', di persona. Due parole e poi... lo scontro finale (mamma_boss3d)
	waiting = false
	hud.clear_question()
	gap_timer = 999.0
	call_enabled = false
	hud.say("Mamma", "Eccoti. Finalmente. Novecento chiamate. Adesso facciamo i conti. DI PERSONA.", Color(1, 0.82, 0.9))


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
	# dopo il saluto: bianco e si passa al boss finale (la mamma sulla Candida Rosa)
	if emp_t > 4.5 and ui != null:
		ui.white = minf(1.0, (emp_t - 4.5) / 1.5)
	if emp_t > 6.2 and state == S.PLAY and Demo.ATTIVA:
		# demo: il boss finale resta una sorpresa per il gioco completo
		if ui != null:
			ui.white = 0.0
		_finish(true, tr("Sei arrivato nell'Empireo. La mamma ti aspetta lassù..."))
		return
	if emp_t > 6.2 and state == S.PLAY:
		state = S.OVER
		var c := Commedia.carica()
		Commedia.salva({"sbagli": int(c.get("sbagli", 0)) + sbagli, "tentativi": 3})
		if music != null:
			music.stop()
		get_tree().change_scene_to_file("res://mamma_boss3d.tscn")


func _time_up() -> void:
	if empireo:
		return
	_finish(false, "La mamma ha aspettato. Ha aspettato tanto.\nPoi ha chiuso la Candida Rosa e se n'è andata a messa.\n\"Ti ho lasciato il piatto nel forno. Dell'Empireo.\"")


func _animate(delta: float) -> void:
	if luce_dir != null:
		var sd := luce_dir.global_basis.z
		for am in atm_mats:
			(am as ShaderMaterial).set_shader_parameter("sole", sd)
	shake = maxf(0.0, shake - delta * 1.8)
	if ui != null:
		ui.hurt = maxf(0.0, ui.hurt - delta * 1.6)
		if end_t >= 0.0:
			ui.white = minf(1.0, end_t / 3.5)
		elif empireo and emp_t > 4.5:
			pass
		elif volo.is_empty() or int(volo.get("to", 0)) >= 0:
			ui.white = maxf(0.0, ui.white - delta * 0.8)
	if env != null:
		env.adjustment_brightness = lerpf(env.adjustment_brightness, 1.0 - (ui.hurt * 0.25 if ui != null else 0.0), minf(1.0, delta * 6.0))
	# le anime ondeggiano, le stelle accese girano
	for Q in pianeti:
		for a in Q["anime"]:
			if not bool(a["preso"]) and is_instance_valid(a["n"]):
				var dn: Vector3 = a["nrm"]
				(a["n"] as Node3D).position = dn * (float(a["r"]) + 1.3 + sin(t * 2.0 + float(a["ph"])) * 0.18)
		if bool(Q["on"]):
			(Q["stella_mesh"] as Node3D).rotate_y(delta * 2.4)
			(Q["stella_mesh"] as Node3D).position.y = 0.15 + sin(t * 3.0) * 0.08
			# il fascio si spegne quando ci sei dentro, sennò acceca
			var bmn := Q["beam"] as MeshInstance3D
			var dd := cam.global_position.distance_to(bmn.get_parent().global_position) if cam != null else 99.0
			(bmn.material_override as ShaderMaterial).set_shader_parameter("forza", 1.4 * smoothstep(2.0, 7.0, dd))
	if empireo:
		var p := rose.position + Vector3(sin(t * 0.3) * 0.15, 1.65, 2.6 - minf(emp_t, 30.0) * 0.025)
		if end_t >= 0.0:
			end_t += delta
			p = rose.position + Vector3(0, 1.6, maxf(0.45, 2.3 - end_t * 0.6))
		cam.global_position = cam.global_position.lerp(p, minf(1.0, delta * 2.0))
		cam.look_at(rose.position + Vector3(0, 1.5, 0), Vector3.UP)
		if end_t > 4.2 and state != S.OVER:
			_the_end()
		return
	if not volo.is_empty():
		_update_volo(delta)
		return
	# salendo il cielo si schiarisce verso l'Empireo
	sky_mat.set_shader_parameter("luce", float(cur) / float(pianeti.size()) * 0.18)
	_update_cam()


func _update_cam() -> void:
	if cam == null or pl == null:
		return
	var bob := 0.0
	if pl.is_on_floor() and pl.velocity.length() > 0.5:
		bob = sin(step_t * PI * 2.0) * 0.04
	var sh := Vector3(sin(t * 53.0), sin(t * 47.0), 0) * shake * 0.07
	var b := pb * Basis(Vector3.RIGHT, pitch)
	cam.global_transform = Transform3D(b, pl.global_position + pb.y * (EYE + bob) + pb * sh)


func _the_end() -> void:
	var d := Commedia.carica()
	var stats := tr("Bruciature %d%%  ·  errori sulla montagna %d  ·  risposte sbagliate %d") % [int(d["bruciature"]), int(d["p_rimaste"]), int(d["sbagli"]) + sbagli]
	var nota := tr("Grazie per aver giocato!\nSe il gioco vi piace, arriveranno nuovi livelli. Gratis.")
	_finish(true, tr(win_text) + "\n\n" + stats + "\n" + nota)


func _finish(win: bool, msg: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	super._finish(win, msg)
