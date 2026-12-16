extends "res://livello_base.gd"
# LIVELLO 13, SECONDA PARTE: IL BOSS LUCIFERO
# In fondo al pozzo dell'Inferno atterri su una piattaforma di roccia tonda, circondata da un mare di lava;
# oltre la lava solo nebbia rossa, arancione e nera. Al centro c'e' Lucifero (lucifero.gd).
#   W A S D / levetta sinistra      ti muovi (prima persona)
#   MOUSE / levetta destra          guardi e miri
#   SPAZIO / A                      rotoli (avanti, indietro, di lato: durante la rotolata non ti colpisce niente)
#   CLIC SINISTRO / F / RT          tiri una ciabatta
#   I / O / P (o 1 / 2 / 3)         rispondi alla mamma
# Ogni risposta giusta alla mamma fa cadere dal cielo una delle sue ciabatte: la raccogli passandoci sopra e
# la tiri addosso a Lucifero (in testa fa piu' male). Le ciabatte che mancano il bersaglio restano per terra.
# A meta' vita Lucifero si arrabbia: aura di fuoco, colpi piu' forti e veloci, e una mossa speciale (l'IRA).
# Hai 3 tentativi: finiti quelli si ricomincia dal pozzo dell'Inferno.

const BossCutscene := preload("res://boss_cutscene.gd")
const Commedia := preload("res://commedia.gd")
const Luc := preload("res://lucifero.gd")
const Fuoco := preload("res://fuoco.gd")
const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")
const A := preload("res://anatomia.gd")
const Corpo := preload("res://corpo.gd")

const ARENA_R := 14.5
const EYE := 1.7
const MOVE := 5.4
const ROLL_T := 0.6
const ROLL_SPEED := 9.5
const BOSS_HP := 100.0
const DMG_BODY := 7.0
const DMG_HEAD := 12.0
const MAX_CARRY := 5
const SWEEP_R := 6.8             # portata della spazzata: via di mezzo tra 9.2 (troppo lunga) e 4.6 (troppo corta)
const SLAM_LEN := 11.5           # fin dove arriva il colpo dritto col forcone (con la scia di fuoco a terra)
const SPRINT_MOVE := 8.6         # SHIFT: scatto (come nel livello 5, consuma il fiato)
const STAMINA_DRAIN := 32.0
const STAMINA_REGEN := 18.0
const STAMINA_LOCK := 35.0
const LUC_COL := Color(1.0, 0.45, 0.3)

const BATTUTE_INIZIO := [
	"Ah. Sei tu. Tua madre mi ha chiamato sette volte per sapere se eri arrivato.",
	"Benvenuto all'Inferno. Le scarpe si tolgono all'ingresso. Ah, le ciabatte te le porta lei.",
]
const BATTUTE_FASE2 := [
	"Basta! Nessuno mi tira le ciabatte! Nemmeno MIA madre!",
	"Ora mi hai fatto arrabbiare. E io non ho una mamma che mi calma.",
]
const BATTUTE_COLPO := [
	"Ahia! Ma con che le fa, col piombo?",
	"Questa e' pelle di drago, sai quanto costa?",
	"Mia madre aveva lo stesso modello!",
	"Non in faccia! Ho un appuntamento!",
]
const BATTUTE_FINE := "Va bene, va bene! Mi arrendo! Dille che ho mangiato tutto!"


class BossUI extends Control:
	var font: Font
	var hp := 1.0
	var hp_lag := 1.0
	var fase2 := false
	var carry := 0
	var tries := 3
	var stamina := 100.0
	var winded := false
	var flash := 0.0
	var fade := 0.0
	var show_bar := false
	var crosshair := false
	var t := 0.0
	var pop_txt := ""
	var pop_t := 0.0
	var hint := ""
	# testi e colori della barra del boss (l'Archivista del Purgatorio usa la stessa interfaccia)
	var titolo := "LUCIFERO, IMPERATORE DEL DOLOROSO REGNO"
	var furia := "FURIA"
	var col_bar := Color(0.75, 0.05, 0.02)
	var col_bar2 := Color(1.0, 0.35, 0.02)
	var col_bar3 := Color(1.0, 0.1, 0.0)

	func _process(delta: float) -> void:
		t += delta
		hp_lag = move_toward(hp_lag, hp, delta * 0.25)
		flash = maxf(0.0, flash - delta * 2.2)
		pop_t = maxf(0.0, pop_t - delta)
		queue_redraw()

	func _draw() -> void:
		var W := size.x
		var H := size.y
		if flash > 0.0:
			# vignetta rossa quando ti bruci
			for i in 6:
				var a := flash * 0.12 * float(6 - i) / 6.0
				var m := float(i) * 18.0
				draw_rect(Rect2(m, m, W - m * 2.0, H - m * 2.0), Color(0.8, 0.05, 0.0, a), false, 18.0)
		if show_bar:
			var bw := 450.0
			var x0 := 392.0
			var y0 := 40.0
			draw_string(font, Vector2(x0, y0 - 8), tr(titolo), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.85, 0.6))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.0, 0.0, 0.85)
			sb.border_color = Color(0.0, 0.0, 0.0)
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(4)
			draw_style_box(sb, Rect2(x0 - 3, y0 - 3, bw + 6, 22))
			draw_rect(Rect2(x0, y0, bw * hp_lag, 16), Color(1.0, 0.85, 0.5, 0.8))
			var c1 := col_bar if not fase2 else col_bar2.lerp(col_bar3, 0.5 + 0.5 * sin(t * 8.0))
			draw_rect(Rect2(x0, y0, bw * hp, 16), c1)
			draw_rect(Rect2(x0, y0, bw * hp, 5), Color(1, 1, 1, 0.18))
			# tacca a meta': da li' si arrabbia
			draw_rect(Rect2(x0 + bw * 0.5 - 1, y0 - 4, 3, 24), Color(1.0, 0.8, 0.3))
			if fase2:
				draw_string(font, Vector2(x0 + bw - 120, y0 + 40), tr(furia), HORIZONTAL_ALIGNMENT_RIGHT, 120, 17, Color(1.0, 0.5, 0.1))
		# tentativi
		var tx := 30.0
		var ty := 290.0
		draw_string(font, Vector2(tx, ty), tr("TENTATIVI"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.85, 0.6))
		for i in 3:
			var c := Color(1.0, 0.45, 0.1) if i < tries else Color(0.25, 0.1, 0.08)
			draw_circle(Vector2(tx + 12 + float(i) * 28.0, ty + 18), 10.0, Color(0, 0, 0, 0.8))
			draw_circle(Vector2(tx + 12 + float(i) * 28.0, ty + 18), 7.5, c)
		# ciabatte in mano
		var cx := 30.0
		var cy := 340.0
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = Color(0.1, 0.02, 0.04, 0.78)
		sb2.border_color = Color(1.0, 0.6, 0.75, 0.7)
		sb2.set_border_width_all(2)
		sb2.set_corner_radius_all(12)
		draw_style_box(sb2, Rect2(cx, cy, 210, 50))
		draw_colored_polygon(_slipper_poly(Vector2(cx + 30, cy + 25), 1.0), Color(0.95, 0.55, 0.7))
		draw_string(font, Vector2(cx + 56, cy + 33), tr("CIABATTE x %d") % carry, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.9, 0.95))
		# fiato (SHIFT = scatto)
		var fy := cy + 62.0
		draw_string(font, Vector2(cx, fy + 12), tr("FIATO") + ("  -  " + tr("SENZA FIATO!") if winded else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.85, 0.6) if not winded else Color(1.0, 0.4, 0.3))
		draw_rect(Rect2(cx - 2, fy + 18, 214, 14), Color(0, 0, 0, 0.75))
		var fc := Color(0.55, 0.9, 1.0) if not winded else Color(0.9, 0.3, 0.2)
		draw_rect(Rect2(cx, fy + 20, 210.0 * clampf(stamina / 100.0, 0.0, 1.0), 10), fc)
		if hint != "":
			draw_string(font, Vector2(0, H - 24), hint, HORIZONTAL_ALIGNMENT_CENTER, W, 17, Color(1, 0.9, 0.75, 0.85))
		# mirino
		if crosshair:
			var c0 := Vector2(W * 0.5, H * 0.5)
			var col := Color(1, 1, 1, 0.9) if carry > 0 else Color(1, 1, 1, 0.35)
			draw_arc(c0, 11.0, 0, TAU, 28, Color(0, 0, 0, 0.6), 4.0)
			draw_arc(c0, 11.0, 0, TAU, 28, col, 2.0)
			draw_circle(c0, 2.2, col)
		if pop_t > 0.0:
			var s := 1.0 + (1.0 - minf(1.0, (1.2 - pop_t) * 6.0)) * 0.4
			draw_string_outline(font, Vector2(0, H * 0.38), pop_txt, HORIZONTAL_ALIGNMENT_CENTER, W, int(34 * s), 8, Color(0, 0, 0, minf(1.0, pop_t * 2.0)))
			draw_string(font, Vector2(0, H * 0.38), pop_txt, HORIZONTAL_ALIGNMENT_CENTER, W, int(34 * s), Color(1.0, 0.8, 0.3, minf(1.0, pop_t * 2.0)))
		if fade > 0.0:
			draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, fade))

	func _slipper_poly(c: Vector2, s: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in 20:
			var a := TAU * float(i) / 20.0
			p.append(c + Vector2(cos(a) * 9.0, sin(a) * 17.0) * s)
		return p


var cam: Camera3D
var ui: BossUI
var env: Environment
var luc: Node3D
var cine: Node = null                # cutscene d'ingresso in corso
var lava_mat: ShaderMaterial
var fire_shader: Shader
const WAVE_H := 2.8              # altezza del muro di fuoco delle onde d'urto
var tele_shader: Shader
var hand: Node3D
var front_light: OmniLight3D
var hand_slipper: Node3D
var fore: MeshInstance3D
var cuff: MeshInstance3D

# giocatore
var ppos := Vector3(0, 0, 11)
var pvel := Vector3.ZERO
var colpito := false        # preso almeno un danno in questo scontro (obiettivi "senza danni")
var push := Vector3.ZERO
var yaw := 0.0
var pitch := -0.12
var roll_t := -1.0
var roll_dir := Vector3.ZERO
var roll_cd := 0.0
var inv_t := 0.0
var burn := 0.0
var carry := 0
var throw_t := -1.0
var throw_cd := 0.0
var throw_pending := false
var stamina := 100.0
var winded := false
var sprinting := false
var step_t := 0.0
var shake := 0.0
var land_t := -1.0
var tries := 3
var sbagli := 0

# boss
var hp := BOSS_HP
var bpos := Vector3(0, 0, -3)
var byaw := 0.0
var bstate := "attesa"
var bcool := 2.0
var special_t := 8.0
var phase := 1
var boss_y := 0.0
var prev_p := 0.0
var dive_to := Vector3.ZERO
var meteor_left := 0
var meteor_t := 0.0
var taunt_t := 0.0
var dead_t := -1.0

var slippers: Array = []        # {"n": Node3D, "pos": Vector3, "vel": Vector3, "state": "cade"/"terra"/"volo", "beam": Node3D}
var fireballs: Array = []       # {"n": Node3D, "pos": Vector3, "vel": Vector3, "target": Vector3}
var waves: Array = []           # {"n": MeshInstance3D, "c": Vector3, "r": float, "hit": bool}
var meteors: Array = []         # {"n", "mark", "pos", "target", "vel"}
var marks: Dictionary = {}      # telegrafi a terra del boss: "strip", "arc", "dive"


func _init() -> void:
	level_num = 13
	level_name = "LUCIFERO"
	level_time = 300.0
	next_scene = "res://purgatorio3d.tscn"
	music_file = "musica_inferno.ogg"
	music_db = -11.0
	q_slow = 7.5
	q_fast = 5.5
	gap_min = 1.6
	gap_max = 3.0
	good_drop = 14.0
	intro_text = "In fondo al pozzo c'e' LUI. E ti stava aspettando.\n\nW A S D  ti muovi      MOUSE  guardi e miri\nSPAZIO  rotoli (mentre rotoli niente ti colpisce)\nSHIFT  scatto (consuma il fiato)\nCLIC / F  tiri una ciabatta della mamma\nI / O / P  (o 1 / 2 / 3)  rispondi alla mamma\n\nOgni risposta giusta: un fascio di luce dal cielo e la mamma ti manda una CIABATTA.\nRaccoglila e tirala a Lucifero. In testa fa piu' male."
	win_text = "Lucifero si e' arreso.\nHa chiesto il numero di tua madre. Per scusarsi.\nVirgilio: \"Andiamo, prima che cambi idea.\""
	ansia_lose_text = "La mamma ha mandato TUTTE le ciabatte insieme.\nAnche quelle invernali.\nHanno colpito te."
	mom_questions = [
		{"q": "Chi e' quel signore che urla? Ti tratta male?", "a": ["E' un collega, mamma, e' fatto cosi'", "E' Lucifero", "Si', e ha un forcone"], "good": 0},
		{"q": "Ti arriva la ciabatta? L'ho tirata forte.", "a": ["Arrivata, grazie mamma!", "Mi hai preso in testa", "Quale ciabatta?"], "good": 0},
		{"q": "Hai detto grazie al signore con le corna?", "a": ["Certo, mamma", "Mamma, mi vuole uccidere", "Non ancora"], "good": 0},
		{"q": "Ma che ha in mano quello? Un rastrello? Ti fa sistemare il giardino?", "a": ["E' un forcone, mamma, sto bene", "Si', poi vengo a casa", "Mi sta pungendo"], "good": 0},
		{"q": "Perche' fa cosi' caldo? Hai acceso la stufa?", "a": ["No mamma, c'e' un po' di lava", "Sono all'Inferno", "Si', l'ho alzata io"], "good": 0},
		{"q": "Non rotolare per terra che ti sporchi!", "a": ["Va bene mamma, sto attento", "Devo schivare il fuoco", "Lo faccio per sport"], "good": 0},
		{"q": "Gli hai detto che sei mio figlio?", "a": ["Si', ora mi rispetta", "Peggio, ora mi odia", "Lo sa gia'"], "good": 0},
		{"q": "Mettiti la giacca, che quando esci dall'Inferno prendi freddo.", "a": ["Si' mamma, ce l'ho", "Fa 900 gradi, mamma", "Non esco, mi sa"], "good": 0},
		{"q": "Lo sai che il figlio della Pina non ha mai litigato col diavolo?", "a": ["Bravo lui, mamma", "Il figlio della Pina e' qui sotto", "Chi se ne frega della Pina"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	var c := Commedia.carica()
	tries = clampi(int(c.get("tentativi", 3)), 1, 3)
	env = make_env({"ambient_light_energy": 0.7, "tonemap_exposure": 1.05, "glow_intensity": 1.0, "glow_bloom": 0.12, "glow_hdr_threshold": 0.95,
		"fog_enabled": true, "fog_light_color": Color(0.3, 0.08, 0.03), "fog_density": 0.016, "fog_sky_affect": 1.0, "fog_light_energy": 1.0,
		"adjustment_saturation": 0.82, "adjustment_contrast": 1.12, "background_mode": Environment.BG_COLOR, "background_color": Color(0.06, 0.012, 0.005)}, {
		"sky_top_color": Color(0.12, 0.02, 0.0), "sky_horizon_color": Color(0.35, 0.08, 0.02), "ground_bottom_color": Color(0.1, 0.01, 0.0),
		"ground_horizon_color": Color(0.35, 0.08, 0.02)})
	_build_lava()
	_build_platform()
	_build_lights()
	_build_smoke()
	luc = Luc.new()
	add_child(luc)
	luc.position = bpos
	cam = make_camera(74.0, 160.0)
	add_child(cam)
	_build_hand()
	tele_shader = Shader.new()
	tele_shader.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int kind = 0;
uniform vec4 dims = vec4(1.4, 3.5, 0.0, 0.0);
uniform float fill = 0.0;
uniform float forza = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float edge;
	float inside;
	float band = 0.0;
	if (kind == 0) {
		vec2 d = dims.xy - abs(lp.xz);
		edge = min(d.x, d.y);
		inside = (lp.z + dims.y) / (2.0 * dims.y);
	} else if (kind == 1) {
		float r = length(lp.xz);
		float a = atan(lp.x, lp.z);
		edge = min(min(r - dims.x, dims.y - r), min(a - dims.z, dims.w - a) * r);
		inside = (a - dims.z) / (dims.w - dims.z);
		band = 1.0 - smoothstep(0.0, 0.1, abs(inside - fill));
	} else {
		float r = length(lp.xz);
		edge = dims.x - r;
		inside = r / dims.x;
	}
	if (edge < 0.0) discard;
	float rim = 1.0 - smoothstep(0.0, 0.16, edge);
	float body = 0.04 + 0.03 * sin(TIME * 14.0);
	float f = kind == 1 ? band * 0.4 : step(inside, fill) * 0.13;
	float stripes = 0.035 * step(0.5, fract((lp.x + lp.z) * 1.1 - TIME * 2.5));
	float a = (rim * 0.8 + body + f + stripes) * forza;
	ALBEDO = vec3(1.0, 0.42, 0.08) * 1.6;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
	fire_shader = Shader.new()
	fire_shader.code = """
shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
uniform float forza = 1.0;
uniform sampler2D fb : source_color, filter_linear_mipmap;
float hs(float x) { return fract(sin(x * 91.345) * 47453.21); }
// una lingua di fuoco del flipbook (8x8 fotogrammi), colonna u, altezza v
vec3 lingua(float u, float v, float tiles, float off, float hsc) {
	float x = u * tiles + off;
	float id = floor(x);
	float fx = fract(x);
	float fr = mod(floor(TIME * 28.0 + hs(id + off * 7.0) * 64.0), 64.0);
	float vv = v / (hsc * (0.8 + 0.4 * hs(id * 1.3 + off)));
	if (vv > 1.0) { return vec3(0.0); }
	vec2 uv = (vec2(mod(fr, 8.0), floor(fr / 8.0)) + vec2(fx, 1.0 - vv)) / 8.0;
	vec2 g = vec2(tiles / 8.0, 1.0 / (8.0 * hsc));
	return textureGrad(fb, uv, dFdx(vec2(u, v)) * g, dFdy(vec2(u, v)) * g).rgb;
}
void fragment() {
	if (UV.y > 1.5) {
		// bagliore a terra sotto l'onda: brace che sfuma verso l'interno
		float k = UV.y - 2.0;
		float fl = 0.75 + 0.25 * sin(UV.x * 300.0 + TIME * 11.0) * sin(UV.x * 77.0 - TIME * 6.0);
		ALBEDO = vec3(1.0, 0.32, 0.05) * k * k * fl * forza * 1.6;
	} else {
		vec3 c = lingua(UV.x, UV.y, 70.0, 0.0, 1.0) + lingua(UV.x, UV.y, 70.0, 0.5, 0.8) * 0.9 + lingua(UV.x, UV.y, 46.0, 0.23, 0.6) * 0.8;
		ALBEDO = c * forza * 1.7;
	}
}
"""
	_build_marks()
	front_light = OmniLight3D.new()
	Forme.put(front_light, {"light_color": Color(1.0, 0.55, 0.3), "light_energy": 1.6, "omni_range": 16.0, "omni_attenuation": 0.8, "shadow_enabled": false})
	add_child(front_light)
	_place_camera(0.0)


func _build_lava() -> void:
	# lava VERA da vulcano: lago di roccia fusa con le croste nere che galleggiano e si spaccano;
	# nelle crepe la lava e' gialla-bianca al centro, arancio e rosso ai bordi (colore del corpo nero).
	# Scorre lenta, le croste si muovono e si deformano, vicino alla piattaforma ribolle (piu' fusa).
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D n1 : repeat_enable, filter_linear_mipmap;
uniform sampler2D n2 : repeat_enable, filter_linear_mipmap;
uniform float shore = 15.4;
varying vec3 wp;
vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
// distanza dal bordo delle placche (F2 - F1) e id della placca
vec3 vor(vec2 x, float t) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float f1 = 8.0;
	float f2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g);
			o = 0.5 + 0.42 * sin(t * 0.25 + 6.2831 * o);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < f1) { f2 = f1; f1 = d; id = n + g; }
			else if (d < f2) { f2 = d; }
		}
	}
	return vec3(sqrt(f2) - sqrt(f1), hash2(id));
}
float heat_at(vec2 p, float t, out float plate) {
	// scorrimento + deformazione: la superficie si muove come un fluido denso
	vec2 flow = vec2(0.045, 0.03) * t;
	vec2 w = vec2(texture(n1, p * 0.011 + flow * 0.1).r, texture(n1, p * 0.011 + vec2(0.37, 0.71) - flow * 0.1).r) - 0.5;
	vec2 q = p * 0.32 + w * 2.6 + flow;
	vec3 v = vor(q, t);
	plate = v.y;
	float big = texture(n1, p * 0.016 + flow * 0.05).r;
	float det = texture(n2, p * 0.09 - flow * 0.3).r;
	// larghezza delle crepe: dove il lago e' piu' caldo le croste si aprono di piu'
	float r = length(p);
	float near = 1.0 - smoothstep(shore, shore + 7.0, r);
	float open = 0.035 + 0.11 * smoothstep(0.45, 0.75, big) + 0.09 * near;
	float crack = 1.0 - smoothstep(0.0, open, v.x + (det - 0.5) * 0.07);
	// "pozze" dove la crosta si e' sciolta del tutto
	float pool = smoothstep(0.7, 0.82, big + near * 0.08 + (det - 0.5) * 0.15);
	return clamp(max(crack, pool), 0.0, 1.0);
}
vec3 blackbody(float t) {
	// rosso scuro -> rosso -> arancio -> giallo -> bianco caldo
	vec3 c = mix(vec3(0.35, 0.015, 0.0), vec3(1.0, 0.12, 0.0), smoothstep(0.0, 0.35, t));
	c = mix(c, vec3(1.0, 0.42, 0.02), smoothstep(0.3, 0.6, t));
	c = mix(c, vec3(1.0, 0.75, 0.2), smoothstep(0.6, 0.88, t));
	c = mix(c, vec3(1.0, 0.95, 0.75), smoothstep(0.9, 1.0, t));
	return c;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.21 + TIME * 0.5) * 0.06 + cos(wp.z * 0.17 + TIME * 0.4) * 0.06;
}
void fragment() {
	vec2 p = wp.xz;
	float t = TIME;
	float plate;
	float h = heat_at(p, t, plate);
	// rilievo: le croste stanno piu' in alto della lava fusa (normale dalle differenze)
	float e = 0.06;
	float pdx;
	float pdz;
	float hx = heat_at(p + vec2(e, 0.0), t, pdx);
	float hz = heat_at(p + vec2(0.0, e), t, pdz);
	vec3 nrm = normalize(vec3((hx - h) / e * 0.18, 1.0, (hz - h) / e * 0.18));
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
	float det = texture(n2, p * 0.35).r;
	float det2 = texture(n2, p * 1.3 + vec2(0.3, 0.1)).r;
	// crosta: basalto nero-grigio, ruvido, un filo rossastro dove e' sottile (vicino alle crepe)
	vec3 crust = mix(vec3(0.018, 0.016, 0.015), vec3(0.075, 0.065, 0.06), det * 0.7 + det2 * 0.3);
	crust *= 0.75 + 0.5 * plate;
	float thin = smoothstep(0.0, 0.5, h);
	// temperatura: massima al centro della crepa, pulsa piano
	float temp = clamp(h * (0.82 + 0.18 * sin(t * 1.3 + plate * 6.28 + p.x * 0.15)) + (det2 - 0.5) * 0.15, 0.0, 1.0);
	vec3 molten = blackbody(temp);
	float m = smoothstep(0.35, 0.9, h);
	ALBEDO = mix(crust, molten * 0.25, m);
	ROUGHNESS = mix(0.92, 0.45, m);
	SPECULAR = 0.3;
	EMISSION = molten * (m * (1.3 + 3.2 * temp * temp)) + vec3(0.5, 0.05, 0.0) * thin * (1.0 - m) * 0.5;
}
"""
	lava_mat = ShaderMaterial.new()
	lava_mat.shader = sh
	for k in 2:
		var nt := NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.seed = 21 + k * 7
		fn.frequency = 0.012 if k == 0 else 0.03
		fn.fractal_octaves = 4
		nt.noise = fn
		nt.seamless = true
		nt.width = 512
		nt.height = 512
		lava_mat.set_shader_parameter("n1" if k == 0 else "n2", nt)
	var pm := PlaneMesh.new()
	pm.size = Vector2(220, 220)
	pm.subdivide_width = 80
	pm.subdivide_depth = 80
	var mi := Forme.mi(self, pm, lava_mat, Vector3(0, -1.4, 0), Vector3.ZERO, Vector3.ONE, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _r_plat(th: float) -> float:
	return ARENA_R + 0.9 + 0.45 * sin(th * 3.0 + 0.7) + 0.3 * sin(th * 7.0 + 2.1) + 0.15 * sin(th * 13.0)


func _build_platform() -> void:
	# piattaforma di roccia infernale: bordo irregolare, leggere gobbe, fianco che scende nella lava
	# scoria lavica vera (dalla foto dell'utente): bruno-nera a grumi e granuli, opaca, niente crepe accese
	var rock := _floor_mat()
	var nz := FastNoiseLite.new()
	nz.seed = 99
	nz.frequency = 0.15
	var NA := 192
	var rings := [0.0, 0.06, 0.12, 0.19, 0.26, 0.33, 0.4, 0.47, 0.54, 0.61, 0.68, 0.74, 0.8, 0.85, 0.9, 0.94, 0.97, 1.0]
	var nz2 := FastNoiseLite.new()
	nz2.seed = 7
	nz2.frequency = 0.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for ri in rings.size():
		var f: float = rings[ri]
		var row: Array = []
		for j in NA:
			var th := TAU * float(j) / float(NA)
			var r := _r_plat(th) * f
			var p := Vector3(cos(th) * r, 0.0, sin(th) * r)
			p.y = nz.get_noise_2d(p.x, p.z) * 0.12 * f + nz2.get_noise_2d(p.x, p.z) * 0.035 - 0.06 * smoothstep(0.85, 1.0, f)
			row.append(p)
		rows.append(row)
	# fianco: bordo arrotondato, poi parete ruvida fino sotto la lava
	for k in [[0.25, -0.25], [0.55, -0.8], [0.75, -1.6], [0.95, -3.0]]:
		var row: Array = []
		for j in NA:
			var th := TAU * float(j) / float(NA)
			var r := _r_plat(th) + float(k[0]) + nz.get_noise_2d(th * 20.0, float(k[1]) * 5.0) * 0.35
			row.append(Vector3(cos(th) * r, float(k[1]) + nz.get_noise_2d(th * 30.0, 3.0) * 0.15, sin(th) * r))
		rows.append(row)
	for row in rows:
		for p in row:
			st.add_vertex(p)
	for ri in rows.size() - 1:
		for j in NA:
			var a := ri * NA + j
			var b := ri * NA + (j + 1) % NA
			var cc := (ri + 1) * NA + j
			var d := (ri + 1) * NA + (j + 1) % NA
			st.add_index(a)
			st.add_index(cc)
			st.add_index(b)
			st.add_index(b)
			st.add_index(cc)
			st.add_index(d)
	st.generate_normals()
	var mi := Forme.mi(self, st.commit(), rock, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# speroni di roccia nella lava attorno alla piattaforma, e qualche masso sul bordo
	var pr := RandomNumberGenerator.new()
	pr.seed = 666
	for i in 11:
		var th := TAU * float(i) / 11.0 + pr.randf() * 0.3
		var r := _r_plat(th) + pr.randf_range(1.5, 4.5)
		var sc := Vector3(pr.randf_range(1.5, 2.3), pr.randf_range(2.2, 3.6), pr.randf_range(1.5, 2.3))
		var s := Forme.mi(self, _rock_mesh(i % 6), _rock_mat(), Vector3(cos(th) * r, -1.0, sin(th) * r), Vector3(pr.randf() * 20.0, pr.randf() * 360.0, pr.randf() * 15.0), sc, false)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 9:
		var th := TAU * float(i) / 9.0 + 0.35 + pr.randf() * 0.4
		var r := _r_plat(th) - pr.randf_range(0.2, 0.8)
		var sc := Vector3.ONE * pr.randf_range(0.35, 0.8)
		Forme.mi(self, _rock_mesh((i + 2) % 6), _rock_mat(), Vector3(cos(th) * r, sc.y * 0.3, sin(th) * r), Vector3(pr.randf() * 360.0, pr.randf() * 360.0, 0), sc, true)


# pavimento: la stessa scoria a due scale (grumi grossi + granuli fini), proiettata dall'alto in coordinate
# del mondo, con chiazze larghe di colore (piu' nera, piu' rossiccia, cenere) cosi' non si vede la ripetizione
func _floor_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hgt : filter_linear_mipmap, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float depth = 0.07;
varying vec3 wp;
varying vec3 wn;
const mat2 ROT = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec2 U1(vec2 xz) { return mat2(vec2(0.96, -0.28), vec2(0.28, 0.96)) * xz / 2.4; }
vec2 U2(vec2 xz) { return ROT * xz / 0.62 + vec2(0.37, 0.11); }
float H(vec2 xz, float fw) {
	return mix(texture(hgt, U1(xz)).r, 0.5 * texture(hgt, U1(xz)).r + 0.5 * texture(hgt, U2(xz)).r, fw);
}
vec2 unpack(vec4 t) { return t.xy * 2.0 - 1.0; }
void fragment() {
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float fine_w = 1.0 - smoothstep(9.0, 26.0, dist);
	float pom_w = 1.0 - smoothstep(10.0, 22.0, dist);
	// parallasse: i grumi hanno spessore vero (la superficie scende fino a depth metri nelle fessure)
	vec2 xz = wp.xz;
	float hit = 1.0;
	if (pom_w > 0.01) {
		vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
		vec2 shift = -V.xz / max(V.y, 0.25) * depth * pom_w;
		float n = mix(28.0, 10.0, V.y);
		float stp = 1.0 / n;
		float lay = 0.0;
		vec2 cur = xz;
		float h = H(cur, fine_w);
		vec2 prev = cur;
		float prev_h = h;
		float prev_lay = 0.0;
		for (int i = 0; i < 28; i++) {
			if (float(i) >= n || lay >= 1.0 - h) break;
			prev = cur; prev_h = h; prev_lay = lay;
			cur += shift * stp;
			lay += stp;
			h = H(cur, fine_w);
		}
		float a = (1.0 - h) - lay;
		float b = (1.0 - prev_h) - prev_lay;
		float t = clamp(b / max(b - a, 0.0001), 0.0, 1.0);
		xz = mix(prev, cur, t);
		hit = H(xz, fine_w);
	} else {
		hit = H(xz, fine_w);
	}
	vec2 u1 = U1(xz);
	vec2 u2 = U2(xz);
	vec2 u0 = xz / 9.0 + vec2(0.5, 0.2);
	vec3 a0 = texture(alb, u0).rgb;
	vec3 a1 = texture(alb, u1).rgb;
	vec3 a2 = texture(alb, u2).rgb;
	vec3 m = texture(macro, wp.xz / 40.0).rgb;
	vec3 a3 = texture(alb, xz / 3.7 + vec2(0.13, 0.71)).rgb;
	vec3 c = mix(a1, a3, smoothstep(0.35, 0.65, m.b)) * mix(vec3(1.0), a2 / 0.15, 0.5 * fine_w);
	c = mix(c, c * (a0 / 0.15), 0.25);
	c *= mix(0.82, 1.12, m.r);
	c = mix(c, c * vec3(1.12, 0.9, 0.8), smoothstep(0.55, 0.8, m.g) * 0.5);
	// cime dei grumi piu' chiare, fessure quasi nere
	c *= mix(0.55, 1.25, smoothstep(0.15, 0.85, hit));
	ALBEDO = clamp(c * 2.7, 0.0, 1.0);
	vec2 d = unpack(texture(nrm, u1)) * 1.4 + unpack(texture(nrm, u2)) * 1.1 * fine_w + unpack(texture(nrm, u0)) * 0.5;
	vec3 wN = normalize(wn + vec3(d.x, 0.0, -d.y) * 1.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(wN, 0.0)).xyz);
	vec3 o1 = texture(orm, u1).rgb;
	vec3 o2 = texture(orm, u2).rgb;
	AO = mix(o1.r, o1.r * o2.r, fine_w) * mix(0.45, 1.0, smoothstep(0.1, 0.7, hit));
	AO_LIGHT_AFFECT = 0.85;
	ROUGHNESS = clamp(min(o1.g, o2.g), 0.45, 1.0);
	SPECULAR = 0.4;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("alb", Forme.tex("scoria_vulcanica_a.jpg"))
	m.set_shader_parameter("nrm", Forme.tex("scoria_vulcanica_n.png"))
	m.set_shader_parameter("orm", Forme.tex("scoria_vulcanica_o.png"))
	m.set_shader_parameter("hgt", Forme.tex("scoria_vulcanica_h.png"))
	# chiazze larghe: tre rumori ripetibili (uno per canale) impacchettati in un'immagine piccola
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var ns: Array = []
	for k in 3:
		var f := FastNoiseLite.new()
		f.seed = 31 + k * 17
		f.frequency = 0.04
		f.fractal_octaves = 3
		ns.append(f)
	for y in 128:
		for x in 128:
			var cc := Color(0, 0, 0)
			var fx := float(x) / 128.0
			var fy := float(y) / 128.0
			for k in 3:
				var fnk: FastNoiseLite = ns[k]
				var v := fnk.get_noise_2d(x, y) * (1.0 - fx) * (1.0 - fy) + fnk.get_noise_2d(x - 128, y) * fx * (1.0 - fy) \
					+ fnk.get_noise_2d(x, y - 128) * (1.0 - fx) * fy + fnk.get_noise_2d(x - 128, y - 128) * fx * fy
				cc[k] = clampf(v * 0.9 + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, cc)
	img.generate_mipmaps()
	m.set_shader_parameter("macro", ImageTexture.create_from_image(img))
	return m


func _rock_mat() -> StandardMaterial3D:
	var m := Forme.mat("masso_arena2", "masso_lavico", {"albedo_color": Color(1.05, 1.0, 1.0), "uv1_triplanar": true, "uv1_scale": Vector3(1.1, 1.1, 1.1),
		"normal_scale": 2.0, "roughness": 1.0, "vertex_color_use_as_albedo": true})
	if not m.emission_enabled:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.15)
		m.emission_texture = Forme.tex("masso_lavico_e.png")
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier = 0.9
	return m


var _rock_cache := {}
func _rock_mesh(variant: int) -> ArrayMesh:
	# stesso metodo dei massi del pozzo (inferno3d.gd): sfera deformata, facce spaccate, ombra nelle conche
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
	var stretch := Vector3(r.randf_range(0.85, 1.2), r.randf_range(0.75, 1.0), r.randf_range(0.85, 1.2))
	var RN := 24
	var SG := 36
	var grid := []
	var acc := {}
	for i in RN + 1:
		var row := []
		var phi := PI * float(i) / float(RN)
		for j in SG + 1:
			var th := TAU * float(j) / float(SG)
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var h := 0.82 + 0.22 * nz.get_noise_3dv(d * 1.3) + 0.08 * (1.0 - absf(nz.get_noise_3dv(d * 3.1 + Vector3(9, 9, 9)))) + 0.045 * nz.get_noise_3dv(d * 7.5)
			var p := d * h * stretch
			for cd in cuts:
				var dd: float = p.dot(cd[0])
				if dd > float(cd[1]):
					p -= (cd[0] as Vector3) * (dd - float(cd[1])) * 0.62
			row.append(p)
			acc[_vk(p)] = Vector3.ZERO
		grid.append(row)
	for i in RN:
		for j in SG:
			for t3 in [[grid[i][j], grid[i + 1][j], grid[i][j + 1]], [grid[i][j + 1], grid[i + 1][j], grid[i + 1][j + 1]]]:
				var fn: Vector3 = (t3[1] - t3[0]).cross(t3[2] - t3[0])
				for q in t3:
					acc[_vk(q)] += fn
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RN:
		for j in SG:
			for tri in [[grid[i][j], grid[i][j + 1], grid[i + 1][j]], [grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]]:
				# verso giusto delle facce (Godot: davanti = senso orario visto da fuori), cosi' non si vede mai dentro
				var t0: Vector3 = tri[0]
				var t1: Vector3 = tri[1]
				var t2: Vector3 = tri[2]
				if (t1 - t0).cross(t2 - t0).dot(t0 + t1 + t2) > 0.0:
					tri = [t0, t2, t1]
				for q in tri:
					_rock_vert(st, acc, q)
	var m := st.commit()
	_rock_cache[variant] = m
	return m


func _rock_vert(st: SurfaceTool, acc: Dictionary, q: Vector3) -> void:
	var nn: Vector3 = acc[_vk(q)]
	if nn.dot(q) < 0.0:
		nn = -nn
	var cav := clampf((q.length() - 0.62) / 0.35, 0.0, 1.0)
	var k := lerpf(0.5, 1.0, cav)
	st.set_color(Color(k, k * 0.96, k * 0.95))
	st.set_normal(nn.normalized())
	st.add_vertex(q)


func _vk(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))


func _build_lights() -> void:
	# luce dall'alto, rossastra e debole (da' forma a Lucifero e fa le ombre)
	var key := DirectionalLight3D.new()
	Forme.put(key, {"light_color": Color(1.0, 0.84, 0.74), "light_energy": 1.8, "shadow_enabled": true, "light_angular_distance": 2.0})
	key.rotation_degrees = Vector3(-58, 35, 0)
	add_child(key)
	# bagliore della lava tutt'intorno (dal basso): la luce piu' forte della scena
	for i in 8:
		var a := TAU * float(i) / 8.0
		var l := OmniLight3D.new()
		Forme.put(l, {"light_color": Color(1.0, 0.4, 0.1), "light_energy": 1.7, "omni_range": 16.0, "omni_attenuation": 1.2, "shadow_enabled": false})
		l.position = Vector3(cos(a) * 18.5, -0.2, sin(a) * 18.5)
		add_child(l)
	var fill := OmniLight3D.new()
	Forme.put(fill, {"light_color": Color(1.0, 0.72, 0.55), "light_energy": 1.1, "omni_range": 34.0, "omni_attenuation": 0.6, "shadow_enabled": false})
	fill.position = Vector3(0, 9.0, 0)
	add_child(fill)


func _build_smoke() -> void:
	# la nebbiolina oltre la lava: due muri di foschia (rossa e arancio in basso, nera in alto) che ribollono
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float dens = 0.9;
uniform float vel = 1.0;
uniform float scala = 5.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * n3(p); p *= 2.03; a *= 0.5; } return s; }
void fragment() {
	vec2 dir = normalize(wp.xz);
	vec3 q = vec3(dir.x * scala, wp.y * 0.22 - TIME * 0.07 * vel, dir.y * scala + TIME * 0.02 * vel);
	float n = fbm(q + vec3(0.0, fbm(q * 0.7 + 3.0) * 1.6, 0.0));
	float y = wp.y;
	vec3 c = mix(vec3(1.0, 0.36, 0.07) * 1.3, vec3(0.16, 0.03, 0.012), smoothstep(-1.0, 5.0, y));
	c = mix(c, vec3(0.012, 0.004, 0.003), smoothstep(5.0, 16.0, y) * (1.0 - n * 0.6));
	c *= 0.45 + 1.0 * n;
	float a = dens * smoothstep(-1.6, 0.6, y) * clamp(0.45 + 0.75 * n, 0.0, 1.0);
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
	for k in 2:
		var cm := CylinderMesh.new()
		cm.top_radius = 26.0 if k == 0 else 21.5
		cm.bottom_radius = cm.top_radius
		cm.height = 34.0
		cm.radial_segments = 96
		cm.rings = 8
		cm.cap_top = false
		cm.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("dens", 1.0 if k == 0 else 0.55)
		m.set_shader_parameter("vel", 1.0 if k == 0 else -1.4)
		m.set_shader_parameter("scala", 5.0 if k == 0 else 3.4)
		m.render_priority = -1 if k == 0 else 0
		var w := Forme.mi(self, cm, m, Vector3(0, 15.0, 0), Vector3.ZERO, Vector3.ONE, false)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var em := Forme.mat("brace_arena", "", {"albedo_color": Color(1.0, 0.6, 0.2), "emission_enabled": true, "emission": Color(1.0, 0.5, 0.1),
		"emission_energy_multiplier": 6.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "billboard_mode": BaseMaterial3D.BILLBOARD_ENABLED})
	var eq := QuadMesh.new()
	eq.size = Vector2(0.05, 0.05)
	eq.material = em
	var e := CPUParticles3D.new()
	e.mesh = eq
	e.amount = 120
	e.lifetime = 7.0
	e.preprocess = 7.0
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = Vector3(28, 1, 28)
	e.position = Vector3(0, -1.0, 0)
	e.direction = Vector3.UP
	e.spread = 25.0
	e.gravity = Vector3(0.2, 0.6, 0)
	e.initial_velocity_min = 0.6
	e.initial_velocity_max = 1.8
	add_child(e)


func _build_hand() -> void:
	# la tua mano destra (prima persona): pugno chiuso sul tallone della ciabatta, come si impugna per tirarla
	var skin := Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var hoodie := Forme.mat("felpa", "velluto", {"albedo_color": Color(0.42, 0.43, 0.46), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "normal_scale": 0.5})
	var rib := Forme.mat("felpa_polsino", "persiana", {"albedo_color": Color(1.1, 1.1, 1.15) * 0.4, "uv1_scale": Vector3(1, 6, 1)})
	var rig := Node3D.new()
	cam.add_child(rig)
	hand = Node3D.new()                 # origine = punto di presa, Z = asse del pugno
	rig.add_child(hand)
	var mi := MeshInstance3D.new()
	mi.mesh = Ragazza._mesh(GD.MANO_PRESA, false)
	mi.material_override = skin
	mi.position = -Ragazza.GRIP
	hand.add_child(mi)
	hand_slipper = ciabatta()
	hand.add_child(hand_slipper)
	# la ciabatta esce dal pugno lungo l'asse della presa; il pugno stringe gli ultimi 4 cm del tallone
	hand_slipper.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)), Vector3(-0.015, 0, 0.13 - 0.045))
	fore = Forme.mi(rig, A.avambraccio(0.3, 0.049, 0.041, 0.9, 0.8), hoodie)
	cuff = Forme.mi(rig, Forme.cyl(0.042, 0.042, 0.04, 20), rib)
	_no_shadow(rig)


# La ciabatta della mamma: suola di gomma sagomata, plantare e tomaia chiusa di pile rosa, bordino e pon pon.
# Lunga 26 cm lungo +Z (punta in +Z, tallone in -Z), suola a y = 0.
static var _cb_mesh := {}
static func ciabatta() -> Node3D:
	var n := Node3D.new()
	var pile := Forme.mat("ciabatta_mamma_pile", "pile", {"albedo_color": Color(1.0, 0.62, 0.74), "uv1_triplanar": true, "uv1_scale": Vector3(14, 14, 14), "normal_scale": 1.2, "roughness": 1.0})
	var bordo := Forme.mat("ciabatta_mamma_bordo", "pile", {"albedo_color": Color(1.15, 0.9, 1.0), "uv1_triplanar": true, "uv1_scale": Vector3(20, 20, 20), "roughness": 1.0})
	var gomma := Forme.mat("ciabatta_mamma_suola", "", {"albedo_color": Color(0.24, 0.15, 0.17), "roughness": 0.75})
	if _cb_mesh.is_empty():
		_cb_mesh["suola"] = _cb_estrusa(0.0, 0.022, 1.0)
		_cb_mesh["plantare"] = _cb_estrusa(0.022, 0.03, 0.93)
		_cb_mesh["tomaia"] = _cb_tomaia()
		var path := []
		for i in 17:
			var a := PI * float(i) / 16.0
			var w := _cb_w(0.0) * 1.02
			path.append(Vector3(cos(a) * w, 0.03 + sin(a) * 0.052, 0.0))
		_cb_mesh["orlo"] = Forme.tube("", path, 0.0075, 8)
	Forme.mi(n, _cb_mesh["suola"], gomma)
	Forme.mi(n, _cb_mesh["plantare"], pile)
	Forme.mi(n, _cb_mesh["tomaia"], pile)
	Forme.mi(n, _cb_mesh["orlo"], bordo)
	Forme.mi(n, Forme.sphere(1.0, 14), Forme.mat("ciabatta_mamma_ponpon", "pile", {"albedo_color": Color(1.2, 1.05, 1.12), "uv1_triplanar": true, "uv1_scale": Vector3(30, 30, 30)}),
		Vector3(0, 0.082, 0.055), Vector3.ZERO, Vector3(0.026, 0.023, 0.024))
	return n


static func _cb_w(z: float) -> float:
	# mezza larghezza della pianta lungo la ciabatta: tallone, arco, pianta larga, punta tonda
	var zz := clampf(z, -0.13, 0.13)
	var w := 0.036 + 0.006 * cos((zz + 0.13) / 0.26 * TAU) + 0.012 * smoothstep(-0.02, 0.07, zz)
	var e := absf(zz) / 0.13
	return w * sqrt(maxf(0.0, 1.0 - pow(e, 6.0)))


static func _cb_estrusa(y0: float, y1: float, k: float) -> ArrayMesh:
	var NZ := 28
	var out := []
	for i in NZ + 1:
		var z := lerpf(-0.13, 0.13, float(i) / float(NZ)) * k
		out.append(Vector2(_cb_w(z / k) * k, z))
	var ring: Array = []
	for i in out.size():
		ring.append(Vector3(out[i].x, 0, out[i].y))
	for i in range(out.size() - 2, 0, -1):
		ring.append(Vector3(-out[i].x, 0, out[i].y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3.ZERO
	for p in ring:
		c += p
	c /= float(ring.size())
	var m := ring.size()
	for i in m:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % m]
		# sopra e sotto
		st.set_normal(Vector3.UP)
		st.add_vertex(c + Vector3(0, y1, 0))
		st.add_vertex(b + Vector3(0, y1, 0))
		st.add_vertex(a + Vector3(0, y1, 0))
		st.set_normal(Vector3.DOWN)
		st.add_vertex(c + Vector3(0, y0, 0))
		st.add_vertex(a + Vector3(0, y0, 0))
		st.add_vertex(b + Vector3(0, y0, 0))
		# fianco
		var nn := (b - a).cross(Vector3.UP).normalized()
		if nn.dot((a + b) * 0.5 - c) < 0.0:
			nn = -nn
		st.set_normal(nn)
		st.add_vertex(a + Vector3(0, y0, 0))
		st.add_vertex(a + Vector3(0, y1, 0))
		st.add_vertex(b + Vector3(0, y1, 0))
		st.add_vertex(a + Vector3(0, y0, 0))
		st.add_vertex(b + Vector3(0, y1, 0))
		st.add_vertex(b + Vector3(0, y0, 0))
	return st.commit()


static func _cb_tomaia() -> ArrayMesh:
	# la parte che copre le dita: un arco di pile dal centro della ciabatta fino alla punta, spesso 9 mm
	var NZ := 16
	var NA := 18
	var outer := []
	var inner := []
	for i in NZ + 1:
		var f := float(i) / float(NZ)
		var z := lerpf(0.0, 0.128, f)
		var w := _cb_w(z) * 1.02 + 0.002
		var h := 0.052 * sqrt(maxf(0.0, 1.0 - pow(f, 2.2))) + 0.004
		var ro := []
		var ri := []
		for j in NA + 1:
			var a := PI * float(j) / float(NA)
			var bump := 1.0 + 0.04 * sin(a * 5.0 + f * 9.0)
			ro.append(Vector3(cos(a) * w * bump, 0.03 + sin(a) * h * bump, z))
			ri.append(Vector3(cos(a) * maxf(w - 0.009, 0.001), 0.03 + sin(a) * maxf(h - 0.009, 0.0), z))
		outer.append(ro)
		inner.append(ri)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in NZ:
		for j in NA:
			for q in [[outer[i][j], outer[i + 1][j], outer[i][j + 1]], [outer[i][j + 1], outer[i + 1][j], outer[i + 1][j + 1]]]:
				for v in q:
					st.add_vertex(v)
			for q in [[inner[i][j], inner[i][j + 1], inner[i + 1][j]], [inner[i][j + 1], inner[i + 1][j + 1], inner[i + 1][j]]]:
				for v in q:
					st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()


func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_no_shadow(ch)


func _place_between(n: MeshInstance3D, a: Vector3, b: Vector3, base_len: float) -> void:
	var yv := (b - a)
	var len := yv.length()
	yv = yv.normalized()
	var ref := Vector3.BACK if absf(yv.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv).normalized()
	n.transform = Transform3D(Basis(xv, yv * (len / base_len), zv), (a + b) * 0.5)


func _build_marks() -> void:
	# avvisi a terra degli attacchi (rossi): striscia del colpo col forcone, arco della spazzata, cerchio della picchiata
	var strip := Forme.mi(self, Forme.plane(2.8, SLAM_LEN - 1.2), _tele(0, Vector4(1.4, (SLAM_LEN - 1.2) * 0.5, 0, 0)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var arc_st := SurfaceTool.new()
	arc_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a0 := lerpf(-1.75, 1.65, float(i) / 24.0)
		var a1 := lerpf(-1.75, 1.65, float(i + 1) / 24.0)
		for p in [Vector3(sin(a0) * 2.0, 0, cos(a0) * 2.0), Vector3(sin(a0) * SWEEP_R, 0, cos(a0) * SWEEP_R), Vector3(sin(a1) * SWEEP_R, 0, cos(a1) * SWEEP_R),
				Vector3(sin(a0) * 2.0, 0, cos(a0) * 2.0), Vector3(sin(a1) * SWEEP_R, 0, cos(a1) * SWEEP_R), Vector3(sin(a1) * 2.0, 0, cos(a1) * 2.0)]:
			arc_st.set_normal(Vector3.UP)
			arc_st.add_vertex(p)
	var arc := Forme.mi(self, arc_st.commit(), _tele(1, Vector4(2.0, SWEEP_R, -1.75, 1.65)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var dive := Forme.mi(self, Forme.plane(9.2, 9.2), _tele(2, Vector4(4.5, 0, 0, 0)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	marks = {"strip": strip, "arc": arc, "dive": dive}
	for k in marks:
		(marks[k] as Node3D).visible = false


func _tele(kind: int, dims: Vector4) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = tele_shader
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("dims", dims)
	return m


func _tele_fill(n: Node3D, v: float) -> void:
	((n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("fill", v)


func _after_hud() -> void:
	hud.show_meter("BRUCIATURE", Color(1.0, 0.45, 0.1))
	hud.set_meter(0.0)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = BossUI.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font = load("res://assets/font/Poppins-Bold.ttf")
	ui.tries = tries
	lay.add_child(ui)
	ui.stamina = 100.0
	luc.look_at_pos = cam.global_position


func _on_start() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# atterri dall'alto sulla piattaforma
	land_t = 0.0
	bstate = "attesa"
	ui.crosshair = true
	ui.hint = tr("SPAZIO rotola   ·   SHIFT scatto   ·   CLIC tira la ciabatta   ·   I / O / P (1 / 2 / 3) la mamma")
	Forme.sfx(self, "caduta.wav", -4.0)


# ------------------------------------------------------------ comandi

func _unhandled_input(event: InputEvent) -> void:
	if state == S.PLAY and cine != null and (event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	if state == S.PLAY and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			yaw -= mm.relative.x * 0.0028
			pitch = clampf(pitch - mm.relative.y * 0.0028, -1.2, 1.25)
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_throw()
			return
	super._unhandled_input(event)


func _level_key(k: int) -> void:
	if cine != null:
		return
	match k:
		KEY_SPACE:
			_roll()
		KEY_F:
			_throw()
		KEY_1:
			_answer(0)
		KEY_2:
			_answer(1)
		KEY_3:
			_answer(2)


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


func _world_dir(inp: Vector2) -> Vector3:
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	return right * inp.x - fwd * inp.y


func _roll() -> void:
	if roll_t >= 0.0 or roll_cd > 0.0 or land_t >= 0.0:
		return
	var inp := _move_input()
	# senza direzione: passo indietro (come in Dark Souls)
	roll_dir = _world_dir(inp).normalized() if inp.length() > 0.2 else _world_dir(Vector2(0, 1))
	roll_t = 0.0
	Forme.sfx(self, "fruscio.wav", -3.0, rng.randf_range(0.8, 0.95))


func _throw() -> void:
	if carry <= 0 or throw_cd > 0.0 or land_t >= 0.0:
		return
	carry -= 1
	ui.carry = carry
	throw_cd = 0.45
	throw_t = 0.0
	throw_pending = true
	Forme.sfx(self, "fruscio.wav", -8.0, 1.3)


func _release() -> void:
	# la ciabatta parte quando il braccio scatta in avanti (non al clic)
	throw_pending = false
	var dir := -cam.global_transform.basis.z
	var n := ciabatta()
	n.scale = Vector3.ONE * 1.3
	add_child(n)
	var start := cam.global_position + cam.global_transform.basis.x * 0.25 - cam.global_transform.basis.y * 0.15 + dir * 0.4
	n.global_position = start
	var o := {"n": n, "pos": start, "vel": dir * 30.0 + Vector3(0, 2.2, 0), "state": "volo", "spin": Vector3(rng.randf_range(10, 16), rng.randf_range(-3, 3), 0), "beam": null}
	slippers.append(o)
	Forme.sfx(self, "lancio.wav", -4.0)


# ------------------------------------------------------------ gioco

func _update_level(delta: float, _diff: float) -> void:
	_update_player(delta)
	_update_boss(delta)
	_update_slippers(delta)
	_update_fireballs(delta)
	_update_waves(delta)
	_update_meteors(delta)
	hud.set_meter(burn)
	ui.stamina = stamina
	ui.winded = winded
	if t_play > 14.0 and ui.hint != "":
		ui.hint = ""
	hud.set_stress(maxf(ansia / 100.0, clampf((burn - 50.0) / 50.0, 0.0, 1.0)))
	if burn >= 100.0:
		_finish(false, "Lucifero ti ha cotto a puntino.\nVirgilio ti ha raccolto con la paletta.")


func _update_player(delta: float) -> void:
	roll_cd = maxf(0.0, roll_cd - delta)
	inv_t = maxf(0.0, inv_t - delta)
	throw_cd = maxf(0.0, throw_cd - delta)
	shake = maxf(0.0, shake - delta * 1.8)
	var st2 := Pad.stick_dx() if Pad.has_method("stick_dx") else Vector2.ZERO
	if st2.length() > 0.15:
		yaw -= st2.x * delta * 2.8
		pitch = clampf(pitch - st2.y * delta * 2.0, -1.2, 1.25)
	if land_t >= 0.0:
		land_t += delta
		if land_t >= 1.3:
			land_t = -1.0
			shake = 1.0
			Forme.sfx(self, "atterraggio.wav", 0.0)
			Pad.vibra(0.6, 0.9, 0.4)
			_dust(ppos, 2.5)
			_avvia_cutscene()
		return
	var mv := Vector3.ZERO
	if roll_t >= 0.0:
		roll_t += delta
		var k := 1.0 - smoothstep(0.55, 1.0, roll_t / ROLL_T)
		mv = roll_dir * ROLL_SPEED * k
		if roll_t >= ROLL_T:
			roll_t = -1.0
			roll_cd = 0.15
	else:
		var inp := _move_input()
		var want_sprint := Input.is_key_pressed(KEY_SHIFT) and inp.length() > 0.2
		sprinting = want_sprint and not winded and stamina > 0.0
		if sprinting:
			stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
			if stamina <= 0.0:
				winded = true
				hud.notice(tr("SENZA FIATO!"))
		else:
			stamina = minf(100.0, stamina + STAMINA_REGEN * (1.25 if inp.length() < 0.2 else 1.0) * delta)
		if winded and stamina >= STAMINA_LOCK:
			winded = false
		mv = _world_dir(inp) * (SPRINT_MOVE if sprinting else MOVE)
		if inp.length() > 0.2:
			step_t += delta * (3.4 if sprinting else 2.2)
	pvel = pvel.lerp(mv, minf(1.0, delta * 12.0)) if roll_t < 0.0 else mv
	ppos += (pvel + push) * delta
	push = push.lerp(Vector3.ZERO, minf(1.0, delta * 4.0))
	# non si entra dentro Lucifero
	var bd := Vector2(ppos.x - bpos.x, ppos.z - bpos.z)
	if boss_y < 1.0 and bd.length() < 2.2 and bd.length() > 0.001:
		bd = bd.normalized() * 2.2
		ppos.x = bpos.x + bd.x
		ppos.z = bpos.z + bd.y
	_bordo(delta)
	ppos.y = 0.0


func _bordo(delta: float) -> void:
	# bordo della piattaforma: oltre c'e' la lava (scotta)
	var flat := Vector2(ppos.x, ppos.z)
	if flat.length() > ARENA_R:
		flat = flat.normalized() * ARENA_R
		ppos.x = flat.x
		ppos.z = flat.y
		burn += 9.0 * delta
		colpito = true
		ui.flash = maxf(ui.flash, 0.35)


func _hurt(amount: float, msg: String, from: Vector3 = Vector3.INF) -> void:
	if _invulnerable() or state != S.PLAY:
		return
	colpito = true
	burn += amount
	inv_t = 0.8
	shake = 0.9
	ui.flash = 1.0
	Forme.sfx(self, "bruciatura.wav", -2.0)
	Forme.sfx(self, "ahia.wav", -6.0)
	Pad.vibra(0.7, 1.0, 0.35)
	hud.notice(tr(msg))
	if from != Vector3.INF:
		var away := (ppos - from)
		away.y = 0.0
		if away.length() > 0.01:
			push = away.normalized() * 7.0


func _invulnerable() -> bool:
	# rotolata: invulnerabile quasi tutto il tempo (finestra generosa, come chiesto dal gioco "alla Dark Souls")
	if roll_t >= 0.03 and roll_t <= ROLL_T * 0.8:
		return true
	return inv_t > 0.0


func _dust(p: Vector3, size: float) -> void:
	var d := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_texture = Forme.tex("fumo.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6) * size * 0.5
	q.material = m
	d.mesh = q
	d.amount = 28
	d.lifetime = 1.4
	d.one_shot = true
	d.explosiveness = 0.95
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = size * 0.4
	d.direction = Vector3.UP
	d.spread = 80.0
	d.initial_velocity_min = 1.5
	d.initial_velocity_max = 4.0 * size * 0.5
	d.gravity = Vector3(0, -1.5, 0)
	var cr := Gradient.new()
	cr.set_color(0, Color(0.45, 0.25, 0.18, 0.7))
	cr.set_color(1, Color(0.1, 0.05, 0.04, 0.0))
	d.color_ramp = cr
	add_child(d)
	d.global_position = p + Vector3(0, 0.3, 0)
	d.emitting = true
	get_tree().create_timer(2.0, false).timeout.connect(d.queue_free)


# ------------------------------------------------------------ boss

# ------------------------------------------------------------ cutscene d'ingresso del boss (boss_cutscene.gd)
# Appena atterri: la camera vola sul boss, lui ruggisce, il nome sbatte sullo schermo. Poi si gioca.
# I livelli figli (archivista, mamma) cambiano solo _cine_cfg.

func _avvia_cutscene() -> void:
	var c := BossCutscene.new()
	c.from_cam = cam
	var nasc: Array = [hud]
	for k in ["ui", "mui"]:
		var u = get(k)
		if u != null and u is Node and (u as Node).get_parent() is CanvasLayer:
			nasc.append((u as Node).get_parent())
	c.nascondi = nasc
	_cine_cfg(c)
	c.on_done = _fine_cutscene
	cine = c
	add_child(c)


func _cine_cfg(c) -> void:
	c.boss = luc
	c.nome = "LUCIFERO"
	c.titolo = "Imperatore del Doloroso Regno"
	c.battuta = "«Tua madre ha prenotato per te. Tavolo per uno. Per sempre.»"
	c.colore = Color(1.0, 0.34, 0.16)
	c.suono = "risata.wav"
	c.suono_db = -1.0
	c.suono_pitch = 0.5
	c.on_roar = func() -> void: luc.play("roar")


func _fine_cutscene() -> void:
	cine = null
	_boss_intro()


# durante la cutscene il mondo si anima ma non si gioca: niente domande, niente attacchi, il tempo e' fermo
func _process(delta: float) -> void:
	if cine != null:
		t += delta
		_animate(delta)
		return
	super._process(delta)


func _boss_intro() -> void:
	bstate = "intro"
	luc.play("laugh")
	Forme.sfx(self, "risata.wav", -2.0, 0.6)
	hud.say("Lucifero", BATTUTE_INIZIO[rng.randi() % BATTUTE_INIZIO.size()], LUC_COL)
	ui.show_bar = true


func _face_player(delta: float, rate: float) -> void:
	var d := ppos - bpos
	var want := atan2(d.x, d.z)
	byaw = lerp_angle(byaw, want, minf(1.0, delta * rate))


func _boss_local(p: Vector3) -> Vector3:
	# posizione nel sistema di Lucifero (+Z davanti, +X il suo sinistro)
	var d := p - bpos
	return Vector3(d.x * cos(byaw) - d.z * sin(byaw), d.y, d.x * sin(byaw) + d.z * cos(byaw))


func _crossed(at: float) -> bool:
	var p: float = luc.prog()
	return prev_p < at and p >= at


func _update_boss(delta: float) -> void:
	var p: float = luc.prog()
	var dist := Vector2(ppos.x - bpos.x, ppos.z - bpos.z).length()
	var fast := 1.0 if phase == 1 else 1.3
	special_t -= delta
	taunt_t -= delta
	luc.look_at_pos = cam.global_position
	luc.fase2 = move_toward(luc.fase2, 1.0 if phase == 2 and bstate != "morto" else 0.0, delta * 0.6)
	for k in marks:
		(marks[k] as Node3D).visible = false
	if bstate != "fireball":
		luc.charge = 0.0
	match bstate:
		"attesa":
			_face_player(delta, 2.0)
		"intro":
			if luc.done():
				_to_idle(1.2)
		"idle", "walk":
			_face_player(delta, 2.2 * fast)
			bcool -= delta
			if dist > 7.5:
				bstate = "walk"
				if luc.anim != "walk":
					luc.play("walk")
				luc.walk = move_toward(luc.walk, 1.0, delta * 3.0)
				var dir := Vector3(sin(byaw), 0, cos(byaw))
				bpos += dir * (2.1 * fast) * delta * luc.walk
			else:
				bstate = "idle"
				luc.walk = move_toward(luc.walk, 0.0, delta * 4.0)
				if luc.anim != "idle" and luc.walk <= 0.01:
					luc.play("idle")
			if bcool <= 0.0:
				_choose_attack(dist)
		"slam":
			if p < 0.42:
				_face_player(delta, 2.6 * fast)
			_show_strip(p)
			if _crossed(0.55):
				_slam_impact()
			if luc.done():
				_to_idle(1.3 / fast)
		"sweep", "sweep2":
			if p < 0.25:
				_face_player(delta, 2.5 * fast)
			var arc: Node3D = marks["arc"]
			arc.visible = p < 0.75
			arc.global_position = bpos + Vector3(0, 0.04, 0)
			arc.rotation.y = byaw
			_tele_fill(arc, (_sweep_angle(p) + 1.75) / 3.4)
			_sweep_check(prev_p, p)
			if luc.done():
				_to_idle(1.2 / fast)
		"fireball":
			_face_player(delta, 3.0 * fast)
			luc.charge = clampf(p / 0.55, 0.0, 1.0) if p < 0.62 else 0.0
			if _crossed(0.62):
				_launch_fireballs()
			if luc.done():
				_to_idle(1.0 / fast)
		"roar":
			# passa alla seconda fase: onda d'urto che ti spinge via
			if _crossed(0.3):
				shake = 1.2
				Forme.sfx(self, "tuono.wav", 0.0, 0.7)
				var away := ppos - bpos
				away.y = 0.0
				push = away.normalized() * 14.0
				_wave(bpos, false)
			if luc.done():
				_to_idle(1.0)
		"jump":
			if _crossed(0.65):
				Forme.sfx(self, "salto.wav", 0.0, 0.5)
				_dust(bpos, 4.0)
			if p > 0.65:
				boss_y = lerpf(0.0, 9.0, _ease((p - 0.65) / 0.35))
			if luc.done():
				bstate = "fly"
				luc.play("fly")
				meteor_left = 10
				meteor_t = 0.3
		"fly":
			_face_player(delta, 3.0)
			boss_y = 9.0 + sin(t * 2.0) * 0.4
			meteor_t -= delta
			if meteor_t <= 0.0 and meteor_left > 0:
				meteor_left -= 1
				meteor_t = 0.28
				_meteor()
			if meteor_left <= 0 and meteors.is_empty():
				bstate = "dive_aim"
				dive_to = ppos
				luc.anim_t = 0.0
		"dive_aim":
			_face_player(delta, 3.0)
			boss_y = 9.0 + sin(t * 2.0) * 0.4
			var dm: Node3D = marks["dive"]
			dm.visible = true
			dm.global_position = dive_to + Vector3(0, 0.05, 0)
			_tele_fill(dm, clampf(luc.anim_t / 1.1, 0.0, 1.0))
			if luc.anim_t > 1.1:
				bstate = "dive"
				luc.anim_t = 0.0
		"dive":
			var dm2: Node3D = marks["dive"]
			dm2.visible = true
			var f := clampf(luc.anim_t / 0.45, 0.0, 1.0)
			bpos = bpos.lerp(dive_to, f)
			boss_y = lerpf(9.0, 0.0, f * f)
			if f >= 1.0:
				boss_y = 0.0
				bstate = "land"
				luc.play("land")
				shake = 1.4
				Forme.sfx(self, "tuono.wav", 2.0, 0.8)
				Forme.sfx(self, "atterraggio.wav", 0.0, 0.6)
				Pad.vibra(1.0, 1.0, 0.5)
				_dust(bpos, 6.0)
				var d2 := Vector2(ppos.x - bpos.x, ppos.z - bpos.z).length()
				if d2 < 4.6:
					_hurt(32.0, "Lucifero ti e' atterrato addosso!", bpos)
				_wave(bpos, true)
		"land":
			if luc.done():
				_to_idle(2.2)
		"morto":
			dead_t += delta
			luc.walk = 0.0
			if dead_t > 4.0 and state == S.ENDING:
				Commedia.salva({"tentativi": 3})
				if not colpito:
					Obiettivi.sblocca("ACH_INFERNO_INTATTO")
				_finish(true, win_text)
	prev_p = luc.prog()
	if bstate != "morto" and bstate not in ["jump", "fly", "dive_aim", "dive"]:
		boss_y = move_toward(boss_y, 0.0, delta * 20.0)
	# il boss resta sulla piattaforma
	var fb := Vector2(bpos.x, bpos.z)
	if fb.length() > ARENA_R - 2.5:
		fb = fb.normalized() * (ARENA_R - 2.5)
		bpos.x = fb.x
		bpos.z = fb.y
	luc.position = Vector3(bpos.x, boss_y, bpos.z)
	luc.rotation.y = byaw
	ui.hp = hp / BOSS_HP
	ui.fase2 = phase == 2


func _ease(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _to_idle(cool: float) -> void:
	bstate = "idle"
	luc.play("idle")
	luc.charge = 0.0
	bcool = cool * rng.randf_range(0.8, 1.2)


func _choose_attack(dist: float) -> void:
	var rate := 1.0 if phase == 1 else 1.3
	if phase == 2 and special_t <= 0.0:
		special_t = rng.randf_range(16.0, 20.0)
		bstate = "jump"
		luc.play("jump")
		hud.notice(tr("L'IRA DI LUCIFERO!"))
		Forme.sfx(self, "tuono.wav", -2.0, 0.6)
		return
	var r := rng.randf()
	var pick := "fireball"
	if dist < 9.0:
		pick = "sweep" if r < 0.42 else ("slam" if r < 0.85 else "fireball")
		if pick == "sweep" and phase == 2:
			pick = "sweep2"
	elif dist < 12.0:
		pick = "slam" if r < 0.45 else "fireball"
	bstate = pick
	luc.play(pick, rate)
	if pick == "slam" or pick.begins_with("sweep"):
		Forme.sfx(self, "pfff.wav", -6.0, 0.6)
	# ogni tanto una battuta
	if taunt_t <= 0.0 and rng.randf() < 0.25:
		taunt_t = 10.0
		hud.say("Lucifero", ["Vieni qui, figlio di mamma!", "Ti infilzo come uno spiedino!", "Rispondi a tua madre, maleducato!", "All'Inferno non c'e' campo. Tranne per lei."][rng.randi() % 4], LUC_COL)


func _fwd() -> Vector3:
	return Vector3(sin(byaw), 0, cos(byaw))


func _show_strip(p: float) -> void:
	if p > 0.6:
		return
	var s: Node3D = marks["strip"]
	s.visible = true
	s.global_position = bpos + _fwd() * ((SLAM_LEN + 1.2) * 0.5) + Vector3(0, 0.05, 0)
	s.rotation.y = byaw
	_tele_fill(s, clampf(p / 0.55, 0.0, 1.0))


func _slam_impact() -> void:
	shake = 1.1
	Forme.sfx(self, "tuono.wav", -1.0, 1.1)
	Forme.sfx(self, "urto.wav", 0.0, 0.6)
	Pad.vibra(0.8, 1.0, 0.35)
	var imp := bpos + _fwd() * 5.5
	_dust(imp, 3.5)
	# il colpo spacca il terreno: una fila di fiammate corre dritta in avanti fino in fondo alla striscia
	var k := 0
	var dd := 2.2
	while dd <= SLAM_LEN:
		get_tree().create_timer(0.035 * k, false).timeout.connect(_eruzione.bind(bpos + _fwd() * dd, 1.0 - 0.3 * dd / SLAM_LEN))
		dd += 1.3
		k += 1
	var l := _boss_local(ppos)
	if l.z > 1.2 and l.z < SLAM_LEN and absf(l.x) < 1.5:
		_hurt(28.0 if phase == 1 else 34.0, "Infilzato dal forcone!", imp)
	if phase == 2:
		_wave(imp, true)


func _sweep_check(p0: float, p1: float) -> void:
	# l'angolo del forcone segue la stessa curva di lucifero.gd: quando passa sopra di te, ti prende
	var l := _boss_local(ppos)
	var d := Vector2(l.x, l.z).length()
	if d > SWEEP_R or d < 0.5:
		return
	var a_p := atan2(l.x, l.z)
	var a0 := _sweep_angle(p0)
	var a1 := _sweep_angle(p1)
	if (a0 <= a_p and a1 >= a_p) or (a0 >= a_p and a1 <= a_p):
		if absf(a1 - a0) > 0.0001:
			_hurt(24.0 if phase == 1 else 28.0, "Spazzato via dal forcone!", bpos)


func _sweep_angle(p: float) -> float:
	var two := bstate == "sweep2"
	var wind := _ease(p / (0.3 if not two else 0.2))
	var sw := 0.0
	if two:
		sw = _ease((p - 0.22) / 0.18) - _ease((p - 0.55) / 0.2)
	else:
		sw = _ease((p - 0.34) / 0.22)
	return lerpf(-1.5, 1.4, sw) * wind + 0.15


func _launch_fireballs() -> void:
	var from: Vector3 = luc.palm_l()
	var n := 1 if phase == 1 else 3
	var lead := pvel * 0.35
	for i in n:
		var tgt := ppos + lead + Vector3(0, 0.6, 0)
		if n > 1:
			var off := float(i - 1) * 2.6
			var side := (tgt - from).cross(Vector3.UP).normalized()
			tgt += side * off
		var speed := 17.0 if phase == 1 else 21.0
		var fb: Node3D = Luc.palla_fuoco(0.5, true)
		add_child(fb)
		fb.global_position = from
		fireballs.append({"n": fb, "pos": from, "vel": (tgt - from).normalized() * speed, "life": 3.0})
	Forme.sfx(self, "lancio.wav", -2.0, 0.5)


func _flame_particles(size: float, amount: int) -> CPUParticles3D:
	# fiamme vere (flipbook animato, vedi fuoco.gd)
	return Fuoco.fiamme(amount, size * 1.6, 0.6, size * 0.35)


# fiammata che esce da terra (scia del colpo dritto)
func _eruzione(p: Vector3, f: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = Vector3(p.x, 0.0, p.z)
	var fl := Fuoco.fiamme(14, 2.6 * f, 0.55, 0.45)
	fl.one_shot = true
	fl.explosiveness = 0.75
	fl.initial_velocity_min = 2.0
	fl.initial_velocity_max = 4.5
	n.add_child(fl)
	var br := Fuoco.scintille(14, 5.0, 0.9)
	br.one_shot = true
	br.explosiveness = 0.9
	n.add_child(br)
	var fm := Fuoco.fumo(6, 2.2, 1.4)
	fm.one_shot = true
	fm.explosiveness = 0.6
	fm.position = Vector3(0, 1.2, 0)
	n.add_child(fm)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1.0, 0.5, 0.15), "light_energy": 3.0 * f, "omni_range": 5.0, "shadow_enabled": false})
	lt.position = Vector3(0, 1.0, 0)
	n.add_child(lt)
	create_tween().tween_property(lt, "light_energy", 0.0, 0.6)
	get_tree().create_timer(2.0, false).timeout.connect(n.queue_free)


func _update_fireballs(delta: float) -> void:
	var keep: Array = []
	for f in fireballs:
		f["life"] = float(f["life"]) - delta
		var pos: Vector3 = f["pos"] + (f["vel"] as Vector3) * delta
		f["pos"] = pos
		(f["n"] as Node3D).global_position = pos
		var me := ppos + Vector3(0, 1.0, 0)
		var boom := pos.y <= 0.15 or float(f["life"]) <= 0.0 or pos.distance_to(me) < 1.1
		if boom:
			var bp := Vector3(pos.x, maxf(pos.y, 0.0), pos.z)
			_explode(bp)
			if bp.distance_to(me) < 2.0:
				_hurt(20.0, "Palla di fuoco in faccia!", bp)
			(f["n"] as Node3D).queue_free()
		else:
			keep.append(f)
	fireballs = keep


func _explode(p: Vector3) -> void:
	# scoppio vero: palla di fuoco che si gonfia e si spegne in fumo, lingue di fiamma, braci, fumo nero che sale
	var n := Node3D.new()
	add_child(n)
	n.global_position = p + Vector3(0, 0.5, 0)
	var core := Fuoco.sfera(0.6, rng.randf() * 50.0)
	n.add_child(core)
	var cm := core.material_override as ShaderMaterial
	var tw := create_tween().set_parallel(true)
	tw.tween_property(core, "scale", Vector3.ONE * 2.4, 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "position", Vector3(0, 1.0, 0), 1.1)
	tw.tween_method(func(v: float): cm.set_shader_parameter("calore", v), 1.0, 0.0, 1.0)
	tw.tween_method(func(v: float): cm.set_shader_parameter("forza", v), 1.0, 0.0, 1.1).set_delay(0.3)
	var fl := Fuoco.fiamme(30, 3.0, 0.7, 1.0)
	fl.one_shot = true
	fl.explosiveness = 0.85
	fl.spread = 60.0
	fl.initial_velocity_min = 2.0
	fl.initial_velocity_max = 5.0
	n.add_child(fl)
	var br := Fuoco.scintille(40, 8.0, 1.3)
	br.one_shot = true
	br.explosiveness = 0.95
	br.spread = 180.0
	br.gravity = Vector3(0, -6.0, 0)
	n.add_child(br)
	var fm := Fuoco.fumo(14, 3.2, 2.2)
	fm.one_shot = true
	fm.explosiveness = 0.5
	fm.position = Vector3(0, 1.2, 0)
	n.add_child(fm)
	for e in [fl, br, fm]:
		(e as CPUParticles3D).emitting = true
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1.0, 0.5, 0.15), "light_energy": 7.0, "omni_range": 9.0, "shadow_enabled": false})
	n.add_child(lt)
	lt.position = Vector3(0, 0.6, 0)
	create_tween().tween_property(lt, "light_energy", 0.0, 0.7)
	get_tree().create_timer(2.6, false).timeout.connect(n.queue_free)
	Forme.sfx(self, "bruciatura.wav", -8.0, 0.6)


func _wave(c: Vector3, damaging: bool) -> void:
	# anello di fuoco che si allarga a terra: muro di lingue di fiamma (flipbook), bagliore a terra,
	# fiamme, braci e fumo lungo il bordo. Si salta rotolandoci attraverso
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 96
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		var u0 := float(i) / float(n)
		var u1 := float(i + 1) / float(n)
		for v in [[p0, u0, 0.0], [p1, u1, 0.0], [p1 + Vector3(0, WAVE_H, 0), u1, 1.0], [p0, u0, 0.0], [p1 + Vector3(0, WAVE_H, 0), u1, 1.0], [p0 + Vector3(0, WAVE_H, 0), u0, 1.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
		# bagliore a terra: corona piatta dentro il muro (uv.y 2..3)
		for v in [[p0 * 0.8, u0, 2.0], [p1 * 0.8, u1, 2.0], [p1, u1, 3.0], [p0 * 0.8, u0, 2.0], [p1, u1, 3.0], [p0, u0, 3.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0] + Vector3(0, 0.03, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = fire_shader
	m.set_shader_parameter("fb", Forme.tex("fuoco_fb.png"))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 30.0
	add_child(mi)
	mi.global_position = Vector3(c.x, 0.02, c.z)
	mi.scale = Vector3(0.5, 1.0, 0.5)
	# lungo il bordo: fiamme vere, braci, fumo (anello che si allarga con l'onda)
	var parts: Array = []
	for e in [Fuoco.fiamme(70, 2.8, 0.45, 0.1), Fuoco.scintille(60, 4.0, 0.9), Fuoco.fumo(24, 3.0, 1.6)]:
		var pe := e as CPUParticles3D
		pe.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		pe.emission_ring_axis = Vector3.UP
		pe.emission_ring_height = 0.1
		pe.emission_ring_radius = 0.5
		pe.emission_ring_inner_radius = 0.4
		add_child(pe)
		pe.global_position = Vector3(c.x, 0.1 if parts.size() < 2 else 1.6, c.z)
		parts.append(pe)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1.0, 0.5, 0.15), "light_energy": 5.0, "omni_range": 14.0, "omni_attenuation": 0.6, "shadow_enabled": false})
	add_child(lt)
	lt.global_position = Vector3(c.x, 1.5, c.z)
	waves.append({"n": mi, "c": Vector3(c.x, 0, c.z), "r": 0.5, "hit": not damaging, "m": m, "parts": parts, "luce": lt})


func _update_waves(delta: float) -> void:
	var keep: Array = []
	for w in waves:
		var r0: float = w["r"]
		var r1 := r0 + 10.0 * delta
		w["r"] = r1
		var mi: MeshInstance3D = w["n"]
		mi.scale = Vector3(r1, 1.0, r1)
		var fade := clampf(1.0 - (r1 - 12.0) / 6.0, 0.0, 1.0)
		(w["m"] as ShaderMaterial).set_shader_parameter("forza", fade)
		for pe in w["parts"]:
			(pe as CPUParticles3D).emission_ring_radius = r1
			(pe as CPUParticles3D).emission_ring_inner_radius = r1 - 0.15
			(pe as CPUParticles3D).emitting = fade > 0.15
		(w["luce"] as OmniLight3D).light_energy = 5.0 * fade
		(w["luce"] as OmniLight3D).omni_range = 8.0 + r1
		var d := Vector2(ppos.x - w["c"].x, ppos.z - w["c"].z).length()
		if not w["hit"] and r0 <= d + 0.4 and r1 >= d - 0.4:
			w["hit"] = true
			_hurt(18.0, "Bruciato dall'onda di fuoco!")
		if r1 > 19.0:
			mi.queue_free()
			(w["luce"] as Node).queue_free()
			for pe in w["parts"]:
				var pn := pe as Node
				get_tree().create_timer(1.8, false).timeout.connect(pn.queue_free)
		else:
			keep.append(w)
	waves = keep


func _meteor() -> void:
	var tgt := ppos + Vector3(rng.randf_range(-4.5, 4.5), 0, rng.randf_range(-4.5, 4.5))
	if rng.randf() < 0.35:
		tgt = ppos + pvel * 0.6
	var fl := Vector2(tgt.x, tgt.z)
	if fl.length() > ARENA_R:
		fl = fl.normalized() * ARENA_R
	tgt = Vector3(fl.x, 0, fl.y)
	var n := Node3D.new()
	add_child(n)
	var rk := Forme.mi(n, _rock_mesh(rng.randi() % 6), _rock_mat(), Vector3.ZERO, Vector3(rng.randf() * 360, rng.randf() * 360, 0), Vector3.ONE * 0.9, false)
	rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(_flame_particles(1.4, 30))
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1.0, 0.5, 0.15), "light_energy": 3.0, "omni_range": 6.0, "shadow_enabled": false})
	n.add_child(lt)
	var start := tgt + Vector3(rng.randf_range(-6, 6), 26.0, rng.randf_range(-6, 6))
	n.global_position = start
	var mk := Forme.mi(self, Forme.plane(4.0, 4.0), _tele(2, Vector4(1.95, 0, 0, 0)), tgt + Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, false)
	meteors.append({"n": n, "mark": mk, "start": start, "target": tgt, "t": 0.0})


func _update_meteors(delta: float) -> void:
	var keep: Array = []
	for m in meteors:
		m["t"] = float(m["t"]) + delta
		var f: float = float(m["t"]) / 1.25
		var n: Node3D = m["n"]
		n.global_position = (m["start"] as Vector3).lerp(m["target"], f * f)
		n.rotate_x(delta * 4.0)
		(m["mark"] as Node3D).visible = true
		_tele_fill(m["mark"], clampf(f, 0.0, 1.0))
		if f >= 1.0:
			var tp: Vector3 = m["target"]
			_explode(tp)
			_dust(tp, 2.0)
			shake = maxf(shake, 0.5)
			if Vector2(ppos.x - tp.x, ppos.z - tp.z).length() < 2.1:
				_hurt(22.0, "Ti e' caduto in testa un meteorite!", tp)
			n.queue_free()
			(m["mark"] as Node3D).queue_free()
		else:
			keep.append(m)
	meteors = keep


# ------------------------------------------------------------ ciabatte

func _on_mom_good() -> void:
	if state != S.PLAY or bstate == "morto":
		return
	# OGNI risposta giusta: un fascio di luce bianca dal cielo (luce del Paradiso) davanti a te,
	# e dentro il fascio scende la ciabatta della mamma. Il punto e' sempre sulla piattaforma, lontano da Lucifero
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var p := Vector3.ZERO
	var found := false
	for i in 40:
		var ang := rng.randf_range(-0.9, 0.9) if i < 30 else rng.randf() * TAU
		var dist := rng.randf_range(3.0, 6.5)
		var c := ppos + fwd.rotated(Vector3.UP, ang) * dist
		c.y = 0.0
		if Vector2(c.x, c.z).length() < ARENA_R - 1.2 and c.distance_to(bpos) > 4.5:
			p = c
			found = true
			break
	if not found:
		var a0 := atan2(ppos.z - bpos.z, ppos.x - bpos.x)
		p = Vector3(cos(a0), 0, sin(a0)) * (ARENA_R * 0.6)
	var n := ciabatta()
	n.scale = Vector3.ONE * 2.0
	add_child(n)
	var start := p + Vector3(0, 10, 0)
	n.global_position = start
	var beam := _divine_beam(p)
	slippers.append({"n": n, "pos": start, "vel": Vector3(0, -24.0, 0), "state": "cade", "spin": Vector3(0, 4.0, 0.0), "beam": beam})
	Forme.sfx(self, "arpa_giusto.wav", -6.0, 1.0)
	hud.notice(tr("La mamma ti manda una CIABATTA!"))


const SH_FASCIO := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 1.0;
uniform float velocita = 1.0;
uniform vec3 tinta : source_color = vec3(1.0, 0.95, 0.82);
varying vec3 lp;
float hh(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float nn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; }
void fragment() {
	// colonna di luce "volumetrica": piena al centro, sfuma morbida ai bordi (non un tubo)
	float fr = abs(dot(NORMAL, VIEW));
	float corpo = pow(fr, 2.2);
	// pulviscolo e veli di nebbia che scendono lungo il fascio (striature verticali)
	float an = atan(lp.z, lp.x);
	vec3 q = vec3(cos(an) * 2.0, lp.y * 0.08 + TIME * 0.35 * velocita, sin(an) * 2.0);
	float n = nn(q * 2.0) * 0.6 + nn(q * 5.0 + vec3(0.0, TIME * 0.5 * velocita, 0.0)) * 0.4;
	float strie = 0.55 + 0.75 * n;
	// in alto si perde nel cielo, in basso si appoggia a terra piu' intenso
	float h = lp.y;      // -0.5 (terra) .. 0.5 (cielo), cilindro alto 1
	float alto = 1.0 - smoothstep(0.1, 0.5, h);
	float basso = 1.0 + 0.8 * (1.0 - smoothstep(-0.5, -0.38, h));
	float tremolio = 0.92 + 0.08 * sin(TIME * 3.1 + lp.y * 9.0);
	ALBEDO = tinta * corpo * strie * alto * basso * tremolio * forza;
}
"""
const SH_ALONE_TERRA := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 1.0;
void fragment() {
	// pozza di luce a terra: centro caldo, raggi che girano piano, bordo morbido
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);
	float raggi = 0.75 + 0.25 * sin(a * 11.0 + TIME * 0.6) * sin(a * 7.0 - TIME * 0.4);
	float v = exp(-r * r * 5.0) * 0.9 + exp(-r * r * 40.0) * 0.8;
	v *= mix(1.0, raggi, smoothstep(0.1, 0.6, r));
	ALBEDO = vec3(1.0, 0.93, 0.75) * v * (1.0 - smoothstep(0.8, 1.0, r)) * forza;
}
"""


const BEAM_K := 0.85   # larghezza del raggio (1 = quello grande di prima)

func _divine_beam(p: Vector3) -> Node3D:
	# raggio del Paradiso: colonna di luce volumetrica con veli di nebbia e pulviscolo che scendono,
	# nucleo bianco, aloni dorati, pozza di luce a terra, nebbiolina paradisiaca che si apre alla base,
	# scintille d'oro che scendono piano. Luce calda vera che illumina il terreno.
	var beam := Node3D.new()
	add_child(beam)
	beam.global_position = p
	var sh := Shader.new()
	sh.code = SH_FASCIO
	var H := 44.0
	# [raggio in basso, raggio in alto, forza, velocita', tinta]
	for L in [[0.28, 0.36, 1.7, 1.0, Color(1.0, 1.0, 0.97)], [0.75, 1.0, 0.75, 0.8, Color(1.0, 0.96, 0.84)],
			[1.4, 2.1, 0.32, 0.6, Color(1.0, 0.92, 0.72)], [2.4, 3.6, 0.13, 0.45, Color(1.0, 0.9, 0.65)]]:
		var cm := CylinderMesh.new()
		cm.bottom_radius = L[0]
		cm.top_radius = L[1]
		cm.height = 1.0
		cm.radial_segments = 32
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("forza", L[2])
		m.set_shader_parameter("velocita", L[3])
		m.set_shader_parameter("tinta", L[4])
		var mi := Forme.mi(beam, cm, m, Vector3(0, H * 0.5, 0), Vector3.ZERO, Vector3(1, H, 1), false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
	# pozza di luce a terra
	var gm := ShaderMaterial.new()
	var gsh := Shader.new()
	gsh.code = SH_ALONE_TERRA
	gm.shader = gsh
	var pool := Forme.mi(beam, Forme.plane(3.4, 3.4), gm, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# nebbiolina paradisiaca: sbuffi chiari e lenti che si allargano attorno alla base e salgono un poco
	var nm := StandardMaterial3D.new()
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	nm.billboard_keep_scale = true
	nm.vertex_color_use_as_albedo = true
	nm.albedo_texture = Forme.tex("nebbia.png")
	nm.disable_receive_shadows = true
	var nq := QuadMesh.new()
	nq.size = Vector2(2.2, 2.2)
	nq.material = nm
	var neb := CPUParticles3D.new()
	Forme.put(neb, {"amount": 18, "lifetime": 3.6, "emission_shape": CPUParticles3D.EMISSION_SHAPE_RING, "emission_ring_axis": Vector3.UP,
		"emission_ring_radius": 0.75, "emission_ring_inner_radius": 0.15, "emission_ring_height": 0.4, "direction": Vector3(0, 1, 0), "spread": 80.0,
		"gravity": Vector3(0, 0.12, 0), "initial_velocity_min": 0.25, "initial_velocity_max": 0.7, "damping_min": 0.1, "damping_max": 0.3,
		"angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -12.0, "angular_velocity_max": 12.0, "scale_amount_min": 0.7, "scale_amount_max": 1.4,
		"local_coords": true, "preprocess": 2.0})
	neb.mesh = nq
	neb.scale_amount_curve = Fuoco._scala(0.5, 1.0, 1.7)
	var ng := Gradient.new()
	ng.set_color(0, Color(1.0, 0.97, 0.9, 0.0))
	ng.add_point(0.25, Color(1.0, 0.96, 0.86, 0.22))
	ng.add_point(0.7, Color(1.0, 0.93, 0.8, 0.14))
	ng.set_color(ng.get_point_count() - 1, Color(1.0, 0.92, 0.78, 0.0))
	neb.color_ramp = ng
	neb.position = Vector3(0, 0.4, 0)
	beam.add_child(neb)
	# veli di nebbia piu' in alto, dentro la luce
	var veli := neb.duplicate() as CPUParticles3D
	Forme.put(veli, {"amount": 8, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(0.6, 5.0, 0.6),
		"direction": Vector3(0, -1, 0), "spread": 10.0, "gravity": Vector3.ZERO, "initial_velocity_min": 0.5, "initial_velocity_max": 1.0, "lifetime": 4.0})
	veli.color_ramp = ng
	veli.position = Vector3(0, 6.0, 0)
	beam.add_child(veli)
	# pulviscolo d'oro che scende e brilla
	var sp := CPUParticles3D.new()
	Forme.put(sp, {"amount": 70, "lifetime": 3.0, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(0.9, 6.0, 0.9),
		"direction": Vector3(0, -1, 0), "spread": 15.0, "gravity": Vector3.ZERO, "initial_velocity_min": 0.6, "initial_velocity_max": 1.6,
		"scale_amount_min": 0.4, "scale_amount_max": 1.2, "local_coords": true, "preprocess": 1.0})
	var pq := QuadMesh.new()
	pq.size = Vector2(0.12, 0.12)
	var pm := Fuoco.mat_brace().duplicate() as StandardMaterial3D
	pq.material = pm
	sp.mesh = pq
	var pg := Gradient.new()
	pg.set_color(0, Color(1.0, 0.95, 0.7, 0.0))
	pg.add_point(0.2, Color(1.0, 0.97, 0.85, 1.0))
	pg.set_color(pg.get_point_count() - 1, Color(1.0, 0.85, 0.5, 0.0))
	sp.color_ramp = pg
	sp.position = Vector3(0, 6.0, 0)
	beam.add_child(sp)
	# luce vera: dall'alto (illumina il terreno) e vicino a terra
	var spot := SpotLight3D.new()
	Forme.put(spot, {"light_color": Color(1.0, 0.95, 0.85), "light_energy": 6.0, "spot_range": 16.0, "spot_angle": 7.0, "spot_attenuation": 0.5, "shadow_enabled": false})
	spot.position = Vector3(0, 12.0, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	beam.add_child(spot)
	var gl := OmniLight3D.new()
	Forme.put(gl, {"light_color": Color(1.0, 0.95, 0.85), "light_energy": 2.5, "omni_range": 3.5, "shadow_enabled": false})
	gl.position = Vector3(0, 1.2, 0)
	beam.add_child(gl)
	# compare con un lampo: si allarga in un attimo
	beam.scale = Vector3(0.05, 1.0, 0.05)
	create_tween().tween_property(beam, "scale", Vector3(BEAM_K, 1.0, BEAM_K), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return beam


func _update_slippers(delta: float) -> void:
	var keep: Array = []
	for o in slippers:
		if not is_instance_valid(o["n"]):
			continue        # gia' tolta (bruciata, finita nella lava)
		var n: Node3D = o["n"]
		var stt: String = o["state"]
		var keep_it := true
		match stt:
			"cade":
				var pos: Vector3 = o["pos"] + (o["vel"] as Vector3) * delta
				n.rotation += (o["spin"] as Vector3) * delta
				if pos.y <= 0.02:
					pos.y = 0.02
					o["state"] = "terra"
					n.rotation = Vector3(0, rng.randf() * TAU, 0)
					# il raggio si spegne subito; a terra resta il bagliore piccolo per ritrovarla
					var bn := o["beam"] as Node3D
					if bn != null and is_instance_valid(bn):
						var tw := create_tween()
						tw.tween_property(bn, "scale", Vector3(0.0, 1.0, 0.0), 0.7).set_ease(Tween.EASE_IN)
						tw.tween_callback(bn.queue_free)
					o["beam"] = null
					Forme.sfx(self, "splat.wav", -8.0, 1.4)
					_dust(pos, 1.0)
				o["pos"] = pos
				n.global_position = pos
				# si prende anche al volo, quando e' quasi a terra
				if pos.y < 1.6 and Vector2(ppos.x - pos.x, ppos.z - pos.z).length() < 1.6 and carry < MAX_CARRY:
					o["state"] = "terra"
			"volo":
				var pos0: Vector3 = o["pos"]
				var v: Vector3 = o["vel"]
				v.y -= 13.0 * delta
				o["vel"] = v
				var pos1 := pos0 + v * delta
				n.global_position = pos1
				n.rotation += (o["spin"] as Vector3) * delta
				o["pos"] = pos1
				var hit := _slipper_hit(pos0, pos1)
				if hit != "":
					_boss_hit(hit == "head", pos1)
					# rimbalza e cade ai piedi di Lucifero
					var back := (pos0 - pos1).normalized() * 5.0
					o["vel"] = Vector3(back.x, 3.0, back.z)
					o["state"] = "rimbalzo"
				elif pos1.y <= 0.1:
					if Vector2(pos1.x, pos1.z).length() > _r_plat(atan2(pos1.z, pos1.x)) + 0.2:
						keep_it = false      # finita nella lava
						Forme.sfx(self, "bruciatura.wav", -12.0, 1.5)
					else:
						o["state"] = "terra"
						o["pos"] = Vector3(pos1.x, 0.02, pos1.z)
						n.global_position = o["pos"]
						n.rotation = Vector3(0, n.rotation.y, 0)
			"rimbalzo":
				var v2: Vector3 = o["vel"]
				v2.y -= 13.0 * delta
				o["vel"] = v2
				var p2: Vector3 = o["pos"] + v2 * delta
				n.rotation += (o["spin"] as Vector3) * delta * 0.5
				if p2.y <= 0.02:
					p2.y = 0.02
					o["state"] = "terra"
					n.rotation = Vector3(0, n.rotation.y, 0)
				o["pos"] = p2
				n.global_position = p2
			"terra":
				var pp: Vector3 = o["pos"]
				n.rotation.y += delta * 0.8
				if o["beam"] == null:
					o["beam"] = _small_glow(pp)
				if Vector2(ppos.x - pp.x, ppos.z - pp.z).length() < 1.6 and carry < MAX_CARRY:
					carry += 1
					ui.carry = carry
					Forme.sfx(self, "fruscio.wav", -2.0, 1.4)
					Forme.sfx(self, "ding.wav", -10.0)
					hud.notice(tr("+1 CIABATTA"))
					keep_it = false
		if not keep_it:
			n.queue_free()
			if o["beam"] != null:
				(o["beam"] as Node3D).queue_free()
		else:
			keep.append(o)
	slippers = keep


# seconda fase: tutte le ciabatte rimaste per terra (o che stanno cadendo) prendono fuoco e spariscono
func _brucia_ciabatte_a_terra() -> void:
	var keep: Array = []
	for o in slippers:
		if not is_instance_valid(o["n"]):
			continue
		var stt: String = o["state"]
		if stt == "terra" or stt == "cade" or stt == "rimbalzo":
			var n: Node3D = o["n"]
			var p := n.global_position
			var fl := Fuoco.fiamme(10, 1.4, 0.5, 0.3)
			fl.one_shot = true
			fl.explosiveness = 0.7
			add_child(fl)
			fl.global_position = Vector3(p.x, 0.0, p.z)
			fl.emitting = true
			get_tree().create_timer(1.5, false).timeout.connect(fl.queue_free)
			n.queue_free()
			if is_instance_valid(o["beam"]):
				(o["beam"] as Node3D).queue_free()
		else:
			keep.append(o)
	slippers = keep


func _small_glow(p: Vector3) -> Node3D:
	# le ciabatte per terra brillano un po' (si ritrovano anche nel caos)
	var g := Node3D.new()
	add_child(g)
	g.global_position = p
	var gl := OmniLight3D.new()
	Forme.put(gl, {"light_color": Color(1.0, 0.55, 0.75), "light_energy": 1.2, "omni_range": 3.0, "shadow_enabled": false})
	gl.position = Vector3(0, 0.7, 0)
	g.add_child(gl)
	return g


func _slipper_hit(a: Vector3, b: Vector3) -> String:
	if bstate == "morto":
		return ""
	var hc: Vector3 = luc.head_pos()
	if _seg_dist(a, b, hc) < 0.95:
		return "head"
	# corpo: capsula verticale dai fianchi alle spalle
	var base := luc.global_position + Vector3(0, 1.2, 0)
	var top := luc.global_position + Vector3(0, 5.2, 0)
	for i in 6:
		var c := base.lerp(top, float(i) / 5.0)
		if _seg_dist(a, b, c) < 1.25:
			return "body"
	return ""


func _seg_dist(a: Vector3, b: Vector3, c: Vector3) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.000001:
		return a.distance_to(c)
	var f := clampf((c - a).dot(ab) / l2, 0.0, 1.0)
	return (a + ab * f).distance_to(c)


func _boss_hit(head: bool, at: Vector3) -> void:
	if state != S.PLAY or bstate == "morto":
		return
	var dmg := DMG_HEAD if head else DMG_BODY
	hp = maxf(0.0, hp - dmg)
	luc.hurt()
	Forme.sfx(self, "ciabattata.wav", 0.0, rng.randf_range(0.85, 1.0))
	Pad.vibra(0.3, 0.5, 0.15)
	ui.pop_txt = tr("CIABATTATA IN TESTA!") if head else tr("CIABATTATA!")
	ui.pop_t = 1.2
	if rng.randf() < 0.3 and taunt_t <= 0.0:
		taunt_t = 8.0
		hud.say("Lucifero", BATTUTE_COLPO[rng.randi() % BATTUTE_COLPO.size()], LUC_COL)
	if phase == 1 and hp <= BOSS_HP * 0.5:
		# seconda fase: si arrabbia
		phase = 2
		special_t = 5.0
		bstate = "roar"
		luc.play("roar")
		luc.charge = 0.0
		hud.notice(tr("LUCIFERO SI E' ARRABBIATO!"))
		# a fine fotogramma: puo' succedere mentre si sta scorrendo la lista delle ciabatte (ciabatta in volo che lo colpisce)
		_brucia_ciabatte_a_terra.call_deferred()
		hud.say("Lucifero", BATTUTE_FASE2[rng.randi() % BATTUTE_FASE2.size()], LUC_COL)
		for k in marks:
			(marks[k] as Node3D).visible = false
	if hp <= 0.0:
		_boss_dies()


func _boss_dies() -> void:
	bstate = "morto"
	dead_t = 0.0
	luc.play("death")
	luc.charge = 0.0
	boss_y = 0.0
	ui.show_bar = false
	for f in fireballs:
		(f["n"] as Node3D).queue_free()
	fireballs.clear()
	for m in meteors:
		(m["n"] as Node3D).queue_free()
		(m["mark"] as Node3D).queue_free()
	meteors.clear()
	_begin_ending()
	hud.say("Lucifero", BATTUTE_FINE, LUC_COL)
	Forme.sfx(self, "tuono.wav", 0.0, 0.5)
	shake = 1.0


# ------------------------------------------------------------ camera e mano

func _animate(delta: float) -> void:
	_place_camera(delta)
	if ui != null:
		ui.carry = carry
		ui.fade = clampf(1.0 - land_t * 3.0, 0.0, 1.0) if land_t >= 0.0 and land_t < 0.4 else 0.0
	if state == S.ENDING:
		_update_boss(delta)
		_update_slippers(delta)
		_update_waves(delta)


func _place_camera(delta: float) -> void:
	if cam == null:
		return
	var y := EYE
	var tilt := 0.0
	var pdip := 0.0
	if land_t >= 0.0:
		var f := clampf(land_t / 1.3, 0.0, 1.0)
		y = lerpf(26.0, EYE, f * f)
		pdip = lerpf(-0.6, 0.0, f)
	elif state == S.INTRO:
		y = 26.0
		pdip = -0.5
	if roll_t >= 0.0:
		# rotolata: la visuale scende e gira nel verso del movimento
		var f2 := clampf(roll_t / ROLL_T, 0.0, 1.0)
		var dip := sin(f2 * PI)
		y -= dip * 1.0
		var side := roll_dir.dot(Vector3(cos(yaw), 0, -sin(yaw)))
		var fwd := roll_dir.dot(Vector3(-sin(yaw), 0, -cos(yaw)))
		tilt = -side * dip * 0.55
		pdip = -fwd * sin(f2 * TAU) * 0.35 - dip * 0.25 * fwd
	var bob := sin(step_t * PI) * 0.035 if roll_t < 0.0 else 0.0
	var sh := Vector3(sin(t * 53.0), sin(t * 47.0), 0) * shake * 0.12
	cam.position = Vector3(ppos.x, y + bob, ppos.z) + sh
	if front_light != null:
		front_light.position = Vector3(ppos.x, 4.0, ppos.z) + (Vector3(ppos.x, 0, ppos.z) - Vector3(bpos.x, 0, bpos.z)).normalized() * 2.0
	cam.rotation = Vector3(pitch + pdip, yaw, tilt)
	_place_hand(delta)


func _place_hand(delta: float) -> void:
	# pugno in basso a destra, ciabatta che punta in avanti e in su. Lancio: carica all'indietro, poi frusta in avanti.
	var low := 0.0
	var swing := 0.0
	if throw_t >= 0.0:
		throw_t += delta / 0.42
		var f := clampf(throw_t, 0.0, 1.0)
		swing = -0.5 * sin(clampf(f / 0.3, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.3, 0.45, f)) + 1.3 * smoothstep(0.3, 0.5, f) * (1.0 - smoothstep(0.55, 1.0, f))
		if f > 0.5:
			low = smoothstep(0.5, 0.75, f) * 0.45 * (1.0 - smoothstep(0.8, 1.0, f) * (1.0 if carry > 0 else 0.0))
		if throw_pending and f >= 0.38:
			_release()
		if throw_t >= 1.0:
			throw_t = -1.0
	elif carry <= 0:
		low = 0.6
	if throw_t < 0.0 and carry <= 0:
		low = 0.6
	if roll_t >= 0.0:
		low = maxf(low, 0.35 * sin(clampf(roll_t / ROLL_T, 0.0, 1.0) * PI))
	var sw := sin(step_t * PI) * 0.6
	var g := Vector3(0.19, -0.2, -0.46) + Vector3(sw * 0.01, -absf(sw) * 0.012 - low, 0.0)
	# avambraccio che entra da destra (si vede il pugno), ciabatta dritta col tallone nel pugno
	var ya := Vector3(-0.6, 0.22, -0.75).normalized()
	var za := Vector3(-0.08, 1.0, -0.25)
	za = (za - ya * za.dot(ya)).normalized()
	var b := Basis(ya.cross(za).normalized(), ya, za)
	var wrist0 := g - ya * 0.085
	var elbow := wrist0 - ya * 0.3
	# rotazione del lancio attorno al gomito
	var rot := Basis(Vector3.RIGHT, -swing)
	g = elbow + rot * (g - elbow)
	b = rot * b
	ya = b.y
	hand.transform = Transform3D(b, g)
	hand_slipper.visible = throw_pending or (carry > 0 and (throw_t < 0.0 or throw_t > 0.8))
	var wrist := g - ya * 0.085 - b.x * 0.005
	_place_between(fore, elbow, wrist, 0.3)
	_place_between(cuff, wrist - ya * 0.02, wrist + ya * 0.015, 0.04)
	var vis := low < 0.55
	hand.visible = vis
	fore.visible = vis
	cuff.visible = vis


# ------------------------------------------------------------ fine

func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _time_up() -> void:
	_finish(false, "Ci hai messo troppo.\nLa pasta e' scotta e Lucifero si e' addormentato.\nLa mamma non te lo perdonera' mai.")


func _finish(win: bool, msg: String) -> void:
	if state == S.OVER:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.crosshair = false
	ui.hint = ""
	msg = tr(msg)
	if not win:
		tries -= 1
		ui.tries = tries
		if tries > 0:
			Commedia.salva({"tentativi": tries})
			msg += "\n\n" + (tr("Ti resta 1 tentativo contro Lucifero.") if tries == 1 else tr("Ti restano %d tentativi contro Lucifero.") % tries)
		elif int(Commedia.carica().get("bis", 0)) == 1:
			# livello extra 13 bis: si riprova direttamente Lucifero
			Commedia.salva({"tentativi": 3})
			tries = 3
			msg += "\n\n" + tr("Livello extra: si riprova subito Lucifero, con 3 tentativi.")
		else:
			# finiti i tentativi: si riparte dal pozzo dell'Inferno
			Commedia.salva({"tentativi": 3})
			retry_scene = "res://inferno3d.tscn"
			msg += "\n\n" + tr("Tentativi finiti: si ricomincia dall'Inferno.")
	else:
		var c := Commedia.carica()
		Commedia.salva({"sbagli": int(c.get("sbagli", 0)) + sbagli})
	super._finish(win, msg)


# il _finish del livello base (l'Archivista del Purgatorio lo usa saltando quello di Lucifero)
func _finish_base(win: bool, msg: String) -> void:
	super._finish(win, msg)
