extends "res://lucifero3d.gd"
# LIVELLO 14, SECONDA PARTE: IL BOSS DEL PURGATORIO, L'ARCHIVISTA DELLE COLPE
# In cima alla montagna, sopra il mare di nuvole al tramonto: una terrazza tonda di marmo con la balaustra.
# Al centro fluttua l'Archivista (archivista.gd): angelo-statua alto 8 metri, benda d'oro sugli occhi, ali di
# pagine, e davanti al petto il REGISTRO DELLE COLPE, con tutte le volte che non hai risposto alla mamma.
# Comandi come contro Lucifero (stessa base: lucifero3d.gd): muoviti, rotola, scatta, tira le ciabatte.
# Ogni risposta giusta alla mamma: un raggio di luce dal cielo e una ciabatta.
# Attacchi:
#   PAGINE      con la sinistra scaglia un ventaglio di pagine taglienti (in fase 2 di piu' e piu' veloci)
#   TIMBRO      alza il timbro e lo sbatte: dal cielo scende un timbro gigante di luce dove sei tu.
#               Lascia per terra la scritta "DELUSA". In fase 2 fa anche un'onda di luce
#   FALDONI     dal cielo cadono faldoni d'archivio: restano in piedi per un po' e fermano le pagine (riparo!)
#   CHIAMATE    (fase 2) legge ad alta voce le chiamate perse: ogni chiamata diventa un proiettile, a spirale
# A meta' vita il registro si accende di luce e la terrazza si stringe (muro di luce: fuori fa male).
# Quando la mamma chiama, ogni tanto si ferma educatamente e aspetta che rispondi.
# 3 tentativi: finiti quelli si riparte da META' della salita del Purgatorio.

const Arch := preload("res://archivista.gd")
const SOLE_DIR := Vector3(-0.86, 0.2, -0.47)    # verso il sole (basso, a sinistra-dietro del boss visto dalla partenza)

const ARCH_COL := Color(1.0, 0.85, 0.5)
const R_FASE2 := 10.5            # raggio della terrazza in fase 2 (il muro di luce si stringe fin qui)
const DMG_PAGINA := 12.0
const DMG_TIMBRO := 30.0
const DMG_FALDONE := 20.0
const DMG_CHIAMATA := 10.0
const TIMBRO_R := 2.6

const B_INIZIO := [
	"Ah, eccoti. Ti stavo aspettando. Anzi: ti stava aspettando TUA MADRE. Da marzo.",
	"Benvenuto. Sono l'Archivista. Ho qui tutto. TUTTO. Anche il messaggio visualizzato del 14 marzo.",
]
const B_FASE2 := [
	"Basta! Apriamo il registro. Pagina uno: chiamate perse.",
	"Ora leggo tutto ad alta voce. Anche quella volta che hai detto 'ti richiamo io'.",
]
const B_COLPO := [
	"Ahi! Questo e' marmo di Carrara!",
	"Ciabatta registrata. Verra' messa agli atti.",
	"Mi hai fatto perdere il segno!",
	"Anche questo finisce nel registro!",
]
const B_PAUSA := [
	"Prego, risponda pure. Aspetto.",
	"E' sua madre? Risponda, risponda. Io non ho fretta. Sono eterno.",
	"Facciamo una pausa. La mamma prima di tutto.",
]
const B_PAUSA_COLPITO := "Ma le pare il momento?! Stava parlando con sua madre!"
const B_FINE := "Va bene... chiudo il registro. Ah, c'e' un'ultima pagina. E' per te."
const CHIAMATE := [
	"14 marzo, ore 21:04. Chiamata persa.",
	"2 aprile, ore 13:00. Chiamata persa. Era pronto in tavola.",
	"Messaggio vocale di 7 minuti. Ascoltato a velocita' doppia.",
	"Natale. 'Ti richiamo io.' Mai richiamata.",
	"Visualizzato alle 18:32. Nessuna risposta.",
	"'Hai mangiato?' Risposta: pollice in su. Solo il pollice.",
	"Chiamata persa. Chiamata persa. Chiamata persa. Chiamata persa.",
]
const TESTI_TIMBRO := ["DELUSA", "COLPEVOLE", "VISUALIZZATO", "NON HA RICHIAMATO"]

var muro_forza := 0.0
var arch: Node3D
var arena_r := ARENA_R
var muro: MeshInstance3D
var muro_mat: ShaderMaterial
var sun: DirectionalLight3D
var pagine: Array = []           # {"n", "pos", "vel", "life"}
var timbri: Array = []           # {"n", "mark", "target", "t", "decal"}
var faldoni: Array = []          # {"n", "pos", "yaw", "t", "state", "mark", "y"}
var chiamate: Array = []         # {"n", "pos", "vel", "life"}
var onde: Array = []             # {"n", "c", "r", "hit", "m"}
var timbro_mat: StandardMaterial3D
var bconsiglio := 0.0
var faldoni_cd := 4.0
var pausa_cd := 12.0
var pausa_t := 0.0
var spiral_a := 0.0
var spiral_t := 0.0
var letto := 0
var libro_caduto: Node3D
var ultima_pagina: Node3D


func _init() -> void:
	level_num = 14
	level_name = "L'ARCHIVISTA"
	level_time = 300.0
	next_scene = "res://paradiso3d.tscn"
	music_file = "musica_purgatorio.ogg"
	music_db = -10.0
	q_slow = 7.5
	q_fast = 5.5
	gap_min = 1.6
	gap_max = 3.0
	good_drop = 14.0
	intro_text = "Sopra le nuvole ti aspetta l'ARCHIVISTA DELLE COLPE. Ha un registro. Ci sei tu dentro.\n\nW A S D  ti muovi      MOUSE  guardi e miri      SPAZIO  rotoli\nSHIFT  scatto      CLIC / F  tiri la ciabatta      I / O / P (1 / 2 / 3)  la mamma\n\nRisposta giusta = raggio di luce + CIABATTA. Testa e registro: piu' danno.\nI faldoni che cadono ti riparano dalle pagine."
	win_text = "L'Archivista ha chiuso il registro.\nL'ultima pagina diceva solo:\n\"Comunque ti vuole bene.\"\nVirgilio: \"Su, sali. Il Paradiso e' di la'. E lei pure.\""
	ansia_lose_text = "La mamma ha chiamato l'Archivista.\nHanno aperto un registro nuovo.\nSolo per te."
	mom_questions = [
		{"q": "Chi e' quella signora di marmo? Ti fa i complimenti?", "a": ["Si', mamma, e' molto gentile", "Mi sta lanciando dei faldoni", "E' un angelo con la benda"], "good": 0},
		{"q": "Hai firmato tutto? Non firmare niente senza leggere!", "a": ["Ho letto tutto, mamma", "Mi hanno timbrato", "Ho firmato col sangue"], "good": 0},
		{"q": "Che cos'e' questo registro? C'e' scritto qualcosa di me?", "a": ["Solo cose belle, mamma", "C'e' scritto tutto", "Ci sei tu in ogni pagina"], "good": 0},
		{"q": "Lo sai che io ti ho sempre chiamato. Sempre.", "a": ["Lo so, mamma, grazie", "Lo dice anche il registro", "Ottantamila volte"], "good": 0},
		{"q": "Mettiti la sciarpa, che lassu' tira vento.", "a": ["Ce l'ho, mamma", "Sono sopra le nuvole", "Me l'ha strappata una pagina"], "good": 0},
		{"q": "Hai ringraziato l'angelo? Educazione prima di tutto.", "a": ["Certo, mamma", "Gli tiro le ciabatte", "Non mi vede, ha la benda"], "good": 0},
		{"q": "Perche' non mi hai richiamato il 14 marzo?", "a": ["Scusa mamma, ero senza batteria", "Chi te l'ha detto?", "Me lo sta leggendo adesso"], "good": 0},
		{"q": "Lo sai che il figlio della Pina chiama tutti i giorni?", "a": ["Da domani anche io, mamma", "Il figlio della Pina e' nel registro", "La Pina esagera"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	var c := Commedia.carica()
	tries = clampi(int(c.get("tentativi", 3)), 1, 3)
	env = make_env({"ambient_light_energy": 0.42, "tonemap_exposure": 0.92, "glow_intensity": 0.55, "glow_bloom": 0.03, "glow_hdr_threshold": 1.1,
		"fog_enabled": true, "fog_light_color": Color(1.0, 0.62, 0.48), "fog_density": 0.0007, "fog_sky_affect": 0.0, "fog_sun_scatter": 0.25,
		"fog_aerial_perspective": 0.75, "adjustment_saturation": 1.05, "adjustment_contrast": 1.2}, {})
	env.sky.sky_material = _cielo()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	if QUALITY >= 2:
		# raggi di luce veri tra le colonne e la statua (nebbia volumetrica leggera, accesa dal sole basso)
		Forme.put(env, {"volumetric_fog_enabled": true, "volumetric_fog_density": 0.0022, "volumetric_fog_albedo": Color(1.0, 0.86, 0.75),
			"volumetric_fog_anisotropy": 0.5, "volumetric_fog_length": 48.0, "volumetric_fog_sky_affect": 0.0, "volumetric_fog_ambient_inject": 0.0})
	# sole basso del tramonto, di lato: ombre lunghe su tutta la terrazza
	sun = DirectionalLight3D.new()
	Forme.put(sun, {"light_color": Color(1.0, 0.7, 0.48), "light_energy": 2.3, "shadow_enabled": true, "directional_shadow_max_distance": 70.0,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "shadow_blur": 1.2, "light_angular_distance": 0.6,
		"light_volumetric_fog_energy": 0.9})
	add_child(sun)
	sun.look_at_from_position(SOLE_DIR, Vector3.ZERO)
	# prima il boss: crea i suoi materiali (carta, oro...) che usa anche l'arena
	arch = Arch.new()
	add_child(arch)
	luc = arch
	arch.position = bpos
	_build_terrazza()
	_build_nuvole()
	_build_colonne()
	_build_cielo_extra()
	cam = make_camera(74.0, 600.0)
	add_child(cam)
	_build_hand()
	tele_shader = Shader.new()
	tele_shader.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int kind = 0;
uniform vec4 dims = vec4(1.4, 3.5, 0.0, 0.0);
uniform float fill = 0.0;
uniform float forza = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float r = length(lp.xz);
	float edge = dims.x - r;
	if (edge < 0.0) discard;
	float inside = r / dims.x;
	// segnale di pericolo ROSSO (si legge sul marmo bianco e sotto il cielo scuro): bordo pieno, interno che si riempie
	float rim = 1.0 - smoothstep(0.0, 0.18, edge);
	float body = 0.14 + 0.06 * sin(TIME * 12.0);
	float f = step(inside, fill) * 0.32;
	float a = atan(lp.x, lp.z);
	float raggi = 0.08 * step(0.5, fract(a * 3.8197 + TIME * 0.6));
	ALBEDO = mix(vec3(1.0, 0.12, 0.05), vec3(1.0, 0.55, 0.15), rim) * 1.6;
	ALPHA = clamp((rim * 1.0 + body + f + raggi) * forza, 0.0, 0.95);
}
"""
	var dive := Forme.mi(self, Forme.plane(TIMBRO_R * 2.0 + 0.2, TIMBRO_R * 2.0 + 0.2), _tele(2, Vector4(TIMBRO_R, 0, 0, 0)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	dive.visible = false
	marks = {"dive": dive}
	timbro_mat = StandardMaterial3D.new()
	Forme.put(timbro_mat, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true,
		"albedo_color": Color(1.0, 0.75, 0.35, 0.75), "cull_mode": BaseMaterial3D.CULL_DISABLED, "no_depth_test": false})
	front_light = OmniLight3D.new()
	Forme.put(front_light, {"light_color": Color(1.0, 0.8, 0.6), "light_energy": 0.7, "omni_range": 14.0, "omni_attenuation": 0.8, "shadow_enabled": false})
	add_child(front_light)
	_place_camera(0.0)


func _build_terrazza() -> void:
	# terrazza tonda di marmo lucido, intarsi d'oro, balaustra con le colonnine; sotto, la roccia della vetta
	var pav := Forme.mat("archivista_pavimento", "pav_marmo", {"albedo_color": Color(1.0, 0.97, 0.94), "uv1_triplanar": true, "uv1_scale": Vector3(0.16, 0.16, 0.16),
		"roughness": 1.0, "clearcoat_enabled": true, "clearcoat": 0.6, "clearcoat_roughness": 0.1})
	var pav2 := Forme.mat("archivista_pavimento2", "statua", {"albedo_color": Color(0.82, 0.72, 0.68), "uv1_triplanar": true, "uv1_scale": Vector3(0.2, 0.2, 0.2),
		"roughness": 0.85, "clearcoat_enabled": true, "clearcoat": 0.5, "clearcoat_roughness": 0.15})
	var oro := Forme.mat("archivista_oro", "", {"albedo_color": Color(1.0, 0.76, 0.33), "metallic": 1.0, "roughness": 0.28, "liscio": true,
		"emission_enabled": true, "emission": Color(1.0, 0.7, 0.3), "emission_energy_multiplier": 0.15})
	var R := ARENA_R + 1.1
	Forme.mi(self, Forme.cyl(R, R, 1.0, 96), pav, Vector3(0, -0.5, 0))
	# disegno a terra: anelli di marmo rosato e stella a 12 punte (rosone)
	for rr in [[3.2, 3.8], [8.6, 9.2], [14.0, 14.6]]:
		var ring := Forme.lathe("archivista_rosone_%d" % int(rr[0]), PackedVector2Array([Vector2(rr[1], 0.0), Vector2(rr[1], 0.005), Vector2(rr[0], 0.005), Vector2(rr[0], 0.0)]), 96)
		Forme.mi(self, ring, pav2, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, false)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var p0 := Vector3(sin(a - 0.13) * 3.8, 0.006, cos(a - 0.13) * 3.8)
		var p1 := Vector3(sin(a) * 8.6, 0.006, cos(a) * 8.6)
		var p2 := Vector3(sin(a + 0.13) * 3.8, 0.006, cos(a + 0.13) * 3.8)
		for q in [p0, p2, p1]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q.x, q.z) * 0.2)
			st.add_vertex(q)
		Forme.mi(self, st.commit(), pav2, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	for rr in [3.8, 9.2, 14.6]:
		var tm := TorusMesh.new()
		tm.inner_radius = rr - 0.04
		tm.outer_radius = rr + 0.04
		tm.rings = 128
		tm.ring_segments = 6
		Forme.mi(self, tm, oro, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 0.15, 1), false)
	# cornice del bordo e roccia della vetta sotto (si stringe verso il basso)
	Forme.mi(self, Forme.cyl(R + 0.3, R + 0.3, 0.5, 96), pav2, Vector3(0, -1.2, 0))
	var roccia := Forme.mat("archivista_roccia", "roccia", {"albedo_color": Color(0.75, 0.68, 0.66), "uv1_triplanar": true, "uv1_scale": Vector3(0.15, 0.15, 0.15)})
	Forme.mi(self, Forme.lathe("archivista_vetta", PackedVector2Array([Vector2(3.0, -26.0), Vector2(9.0, -16.0), Vector2(13.5, -6.0), Vector2(R + 0.1, -1.4), Vector2(0.0, -1.3)]), 48, 0.0, 0.6, 9), roccia)
	# balaustra: base, colonnine a vaso, corrimano
	var bal := Forme.mat("archivista_balaustra", "statua", {"albedo_color": Color(0.96, 0.93, 0.9), "uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4), "roughness": 0.9})
	var RB := ARENA_R + 0.7
	Forme.mi(self, Forme.lathe("archivista_bal_base", PackedVector2Array([Vector2(RB + 0.28, 0.0), Vector2(RB + 0.28, 0.18), Vector2(RB - 0.28, 0.18), Vector2(RB - 0.28, 0.0)]), 128), bal)
	Forme.mi(self, Forme.lathe("archivista_bal_top", PackedVector2Array([Vector2(RB + 0.24, 0.98), Vector2(RB + 0.26, 1.06), Vector2(RB + 0.22, 1.12), Vector2(RB - 0.22, 1.12), Vector2(RB - 0.26, 1.06), Vector2(RB - 0.24, 0.98)]), 128), bal)
	var vaso := Forme.lathe("archivista_colonnina", PackedVector2Array([Vector2(0.11, 0.18), Vector2(0.09, 0.26), Vector2(0.07, 0.36), Vector2(0.13, 0.55), Vector2(0.14, 0.62),
		Vector2(0.08, 0.8), Vector2(0.06, 0.88), Vector2(0.1, 0.94), Vector2(0.1, 0.98), Vector2(0.0, 0.98)]), 14)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = vaso
	var n := 150
	mm.instance_count = n
	for i in n:
		var a := TAU * float(i) / float(n)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * RB, 0, cos(a) * RB)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = bal
	add_child(mmi)
	# pilastrini ogni tanto, con una lanterna d'oro sopra
	for i in 12:
		var a := TAU * (float(i) + 0.5) / 12.0
		var pp := Vector3(sin(a) * RB, 0, cos(a) * RB)
		Forme.mi(self, Forme.box(0.6, 1.3, 0.6), bal, pp + Vector3(0, 0.65, 0), Vector3(0, rad_to_deg(a), 0))
		Forme.mi(self, Forme.box(0.72, 0.1, 0.72), bal, pp + Vector3(0, 1.33, 0), Vector3(0, rad_to_deg(a), 0))
		Forme.mi(self, Forme.sphere(0.18, 12), oro, pp + Vector3(0, 1.55, 0))
	# il muro di luce della fase 2 (cilindro trasparente che si stringe)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	float a = atan(lp.x, lp.z);
	float y = UV.y;
	float strie = 0.6 + 0.4 * sin(a * 40.0 + TIME * 2.0) * sin(a * 17.0 - TIME * 1.3);
	float v = (1.0 - y) * (1.0 - y) * strie + exp(-pow((1.0 - y) * 30.0, 2.0)) * 1.5;
	ALBEDO = vec3(1.0, 0.8, 0.45) * v * forza;
}
"""
	muro_mat = ShaderMaterial.new()
	muro_mat.shader = sh
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 96
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	muro = Forme.mi(self, cm, muro_mat, Vector3(0, 2.0, 0), Vector3.ZERO, Vector3(ARENA_R, 4.0, ARENA_R), false)
	muro.visible = false


func _cielo() -> ShaderMaterial:
	# cielo del tramonto: azzurro-viola in alto, arancio-rosa all'orizzonte, sole con l'alone, cirri accesi dal sole
	var sh := Shader.new()
	sh.code = """
shader_type sky;
uniform float buio = 0.0;     // 0 tramonto, 1 temporale (durante lo scontro)
uniform float lampo = 0.0;
float hh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1, 0)), f.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 6; i++) { v += nn(p) * a; p = p * 2.02 + vec2(3.1, 7.7); a *= 0.5; } return v; }
void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 zen = vec3(0.09, 0.12, 0.3);
	vec3 mid = vec3(0.45, 0.38, 0.62);
	vec3 hor = vec3(1.0, 0.56, 0.36);
	vec3 col = mix(hor, mid, smoothstep(0.0, 0.22, h));
	col = mix(col, zen, smoothstep(0.18, 0.75, h));
	col = mix(col, vec3(0.72, 0.5, 0.52), smoothstep(0.0, -0.25, h));
	vec3 sd = LIGHT0_DIRECTION;
	float s = max(dot(d, sd), 0.0);
	// verso il sole l'orizzonte si accende di piu'
	col += vec3(1.0, 0.45, 0.15) * pow(s, 6.0) * 0.6 * (1.0 - smoothstep(0.0, 0.5, h));
	col += vec3(1.0, 0.7, 0.4) * pow(s, 60.0) * 1.2;
	if (AT_CUBEMAP_PASS == false) {
		col += vec3(6.0, 4.5, 3.0) * smoothstep(0.99955, 0.99975, s);
	}
	if (h > 0.0) {
		vec2 p = d.xz / (h + 0.06) * 1.4;
		float c = fbm(vec2(p.x * 0.5, p.y * 1.6) + vec2(TIME * 0.004, 0.0));
		float c2 = fbm(p * 3.0 - vec2(TIME * 0.006, 0.0));
		float dens = smoothstep(0.52, 0.85, c * 0.75 + c2 * 0.35) * smoothstep(0.0, 0.12, h) * (1.0 - smoothstep(0.5, 0.9, h));
		vec3 cc = mix(vec3(0.75, 0.4, 0.5), vec3(1.0, 0.75, 0.5), pow(s, 3.0) * 0.8 + 0.2);
		col = mix(col, cc, dens * 0.85);
	}
	// temporale: nuvoloni grigio-viola bassi e fitti, il sole quasi spento; i lampi li accendono da dentro
	if (buio > 0.0) {
		vec2 q = d.xz / (max(h, 0.0) + 0.12) * 0.9;
		float n1 = fbm(q * 0.8 + vec2(TIME * 0.02, TIME * 0.008));
		float n2 = fbm(q * 2.3 - vec2(TIME * 0.035, 0.0));
		float nube = smoothstep(0.3, 0.75, n1 * 0.7 + n2 * 0.4);
		vec3 st = mix(vec3(0.2, 0.19, 0.25), vec3(0.09, 0.085, 0.12), nube);
		st = mix(st, vec3(0.36, 0.3, 0.34), (1.0 - smoothstep(0.0, 0.25, abs(h))) * 0.5);
		st += vec3(0.75, 0.78, 1.0) * lampo * (0.4 + nube * 0.8);
		col = mix(col, st, buio);
	}
	COLOR = col;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _build_nuvole() -> void:
	# mare di nuvole sotto la vetta: superficie a cavolfiore che si muove piano, illuminata dal sole basso
	# (le gobbe verso il sole rosa-dorate, gli avvallamenti viola), che sfuma all'orizzonte
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 sole = vec3(-0.86, 0.2, -0.47);
varying vec3 wp;
varying vec3 wn;
float hh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1, 0)), f.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += nn(p) * a; p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; } return v; }
float alt(vec2 x) {
	vec2 p = x * 0.018 + vec2(TIME * 0.006, TIME * 0.003);
	float b = fbm(p);
	return pow(b, 1.6) * 26.0 + fbm(p * 3.1 + 4.0) * 4.0;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float e = 2.0;
	float h0 = alt(w.xz);
	float hx = alt(w.xz + vec2(e, 0.0));
	float hz = alt(w.xz + vec2(0.0, e));
	VERTEX.y += h0;
	wn = normalize(vec3(h0 - hx, e, h0 - hz));
	wp = w + vec3(0.0, h0, 0.0);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 sd = normalize(sole);
	float lam = clamp(dot(n, sd) * 0.9 + 0.3, 0.0, 1.0);
	// dettaglio fine: sbuffi
	float det = fbm(wp.xz * 0.15 + TIME * 0.02);
	lam = clamp(lam + (det - 0.5) * 0.25, 0.0, 1.0);
	vec3 ombra = vec3(0.24, 0.2, 0.36);
	vec3 lit = vec3(0.92, 0.68, 0.5);
	vec3 col = mix(ombra, lit, lam);
	// bordi illuminati in controluce (scattering)
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float back = pow(max(dot(-v, sd), 0.0), 4.0) * (1.0 - max(dot(n, v), 0.0));
	col += vec3(1.0, 0.6, 0.35) * back * 0.8;
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	col = mix(col, vec3(0.9, 0.55, 0.4), smoothstep(150.0, 520.0, dist) * 0.75);
	ALBEDO = col;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("sole", SOLE_DIR)
	var pm := PlaneMesh.new()
	pm.size = Vector2(1100, 1100)
	pm.subdivide_width = 260
	pm.subdivide_depth = 260
	var mi := Forme.mi(self, pm, m, Vector3(0, -24.0, 0), Vector3.ZERO, Vector3.ONE, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 40.0
	# sbuffi di nuvola che salgono lungo il bordo della terrazza
	var nm := StandardMaterial3D.new()
	Forme.put(nm, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES,
		"albedo_texture": Forme.tex("nebbia.png"), "vertex_color_use_as_albedo": true, "disable_receive_shadows": true})
	var q := QuadMesh.new()
	q.size = Vector2(9, 9)
	q.material = nm
	var pr := CPUParticles3D.new()
	pr.mesh = q
	Forme.put(pr, {"amount": 40, "lifetime": 14.0, "emission_shape": CPUParticles3D.EMISSION_SHAPE_RING, "emission_ring_axis": Vector3.UP,
		"emission_ring_radius": 26.0, "emission_ring_inner_radius": 18.0, "emission_ring_height": 2.0, "direction": Vector3(0, 1, 0), "spread": 20.0,
		"gravity": Vector3(0, 0.15, 0), "initial_velocity_min": 0.3, "initial_velocity_max": 0.8, "angle_min": -180.0, "angle_max": 180.0,
		"angular_velocity_min": -5.0, "angular_velocity_max": 5.0, "scale_amount_min": 1.0, "scale_amount_max": 2.2, "preprocess": 14.0})
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.8, 0.0))
	g.add_point(0.3, Color(1.0, 0.82, 0.75, 0.35))
	g.add_point(0.7, Color(0.9, 0.75, 0.8, 0.25))
	g.set_color(g.get_point_count() - 1, Color(0.85, 0.7, 0.8, 0.0))
	pr.color_ramp = g
	pr.position = Vector3(0, -10.0, 0)
	add_child(pr)


func _build_colonne() -> void:
	# colonne classiche spezzate attorno alla terrazza (fuori dalla balaustra) e altre vette lontane
	var col := Forme.mat("archivista_colonna", "statua", {"albedo_color": Color(0.96, 0.92, 0.88), "uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "roughness": 0.9})
	var fusto := Forme.lathe("archivista_fusto", PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.6, 4.0), Vector2(0.55, 8.0), Vector2(0.53, 11.0), Vector2(0.0, 11.0)]), 32, 0.0, 0.035, 20)
	var hs := [11.0, 6.5, 9.0, 4.0, 11.0, 7.5, 3.0, 10.0]
	for i in 8:
		var a := TAU * (float(i) + 0.25) / 8.0
		var p := Vector3(sin(a), 0, cos(a)) * (ARENA_R + 3.4)
		var h: float = hs[i]
		var base := Node3D.new()
		base.position = p + Vector3(0, -1.2, 0)
		add_child(base)
		Forme.mi(base, Forme.box(1.7, 0.6, 1.7), col, Vector3(0, 0.3, 0))
		Forme.mi(base, Forme.cyl(0.78, 0.82, 0.4, 32), col, Vector3(0, 0.8, 0))
		Forme.mi(base, fusto, col, Vector3(0, 1.0, 0), Vector3.ZERO, Vector3(1, h / 11.0, 1))
		if h >= 10.0:
			# capitello e pezzo di trabeazione
			Forme.mi(base, Forme.cyl(0.85, 0.6, 0.5, 32), col, Vector3(0, 1.0 + h + 0.25, 0))
			Forme.mi(base, Forme.box(1.9, 0.4, 1.9), col, Vector3(0, 1.0 + h + 0.7, 0))
		else:
			# spezzata: rocchio caduto a terra lì accanto
			Forme.mi(base, Forme.cyl(0.55, 0.57, 1.6, 24), col, Vector3(1.2, 1.55, 0.6), Vector3(90, rad_to_deg(a) + 30.0, 0))
	# altre vette che bucano le nuvole, lontane: roccia frastagliata con creste (rumore), neve in cima
	var rk := Forme.mat("archivista_vette", "roccia", {"albedo_color": Color(1.3, 1.15, 1.15), "uv1_triplanar": true, "uv1_scale": Vector3(0.05, 0.05, 0.05),
		"vertex_color_use_as_albedo": true})
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 4
	for i in 10:
		var a := TAU * (float(i) + rnd.randf() * 0.6) / 10.0
		var d := rnd.randf_range(130.0, 320.0)
		var hh := rnd.randf_range(35.0, 95.0)
		var v := MeshInstance3D.new()
		v.mesh = _montagna(hh, hh * rnd.randf_range(0.9, 1.4), i)
		v.material_override = rk
		v.position = Vector3(sin(a) * d, -26.0, cos(a) * d)
		v.rotation.y = rnd.randf() * TAU
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(v)


func _montagna(h: float, r: float, seme: int) -> ArrayMesh:
	# cono di roccia deformato: creste (rumore "ridged"), spalle, punta; neve sopra i 3/4
	var nz := FastNoiseLite.new()
	nz.seed = seme * 13 + 5
	nz.frequency = 0.035
	nz.fractal_octaves = 5
	nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nr := 40
	var na := 80
	var pts := []
	for j in nr + 1:
		var row := []
		var k := float(j) / float(nr)
		for i in na:
			var a := TAU * float(i) / float(na)
			var rr := r * (1.0 - k) * (0.75 + 0.5 * nz.get_noise_2d(cos(a) * 30.0, sin(a) * 30.0 + float(seme) * 50.0))
			var y := h * pow(k, 0.85)
			var p := Vector3(cos(a) * rr, y, sin(a) * rr)
			p += Vector3(nz.get_noise_3d(p.x, p.y, p.z), nz.get_noise_3d(p.y, p.z, p.x) * 0.5, nz.get_noise_3d(p.z, p.x, p.y)) * r * 0.22 * (1.0 - k * 0.6)
			row.append(p)
		pts.append(row)
	for j in nr:
		for i in na:
			var i2 := (i + 1) % na
			var q := [pts[j][i], pts[j][i2], pts[j + 1][i2], pts[j][i], pts[j + 1][i2], pts[j + 1][i]]
			for v in q:
				var pv: Vector3 = v
				var neve := smoothstep(h * 0.68, h * 0.8, pv.y + nz.get_noise_2d(pv.x, pv.z) * h * 0.1)
				st.set_color(Color(0.6, 0.52, 0.52).lerp(Color(1.0, 0.97, 1.0), neve))
				st.add_vertex(pv)
	st.generate_normals()
	return st.commit()


func _build_cielo_extra() -> void:
	# pagine che volano nel vento sopra la terrazza
	var fq := QuadMesh.new()
	fq.size = Vector2(0.3, 0.42)
	fq.material = Forme.mat("archivista_carta", "", {})
	var pr := CPUParticles3D.new()
	pr.mesh = fq
	Forme.put(pr, {"amount": 50, "lifetime": 9.0, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(16, 5, 16),
		"direction": Vector3(1, 0.1, 0.3), "spread": 30.0, "gravity": Vector3(0, -0.15, 0), "initial_velocity_min": 1.0, "initial_velocity_max": 2.5,
		"angular_velocity_min": -120.0, "angular_velocity_max": 120.0, "angle_min": -180.0, "angle_max": 180.0, "particle_flag_rotate_y": true,
		"scale_amount_min": 0.6, "scale_amount_max": 1.1, "preprocess": 9.0})
	pr.position = Vector3(-6, 6, 0)
	add_child(pr)


func _after_hud() -> void:
	hud.show_meter("SENSO DI COLPA", Color(1.0, 0.75, 0.35))
	hud.set_meter(0.0)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = BossUI.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font = load("res://assets/font/Poppins-Bold.ttf")
	ui.tries = tries
	ui.titolo = "L'ARCHIVISTA DELLE COLPE"
	ui.furia = "IL REGISTRO E' APERTO"
	ui.col_bar = Color(0.95, 0.72, 0.25)
	ui.col_bar2 = Color(1.0, 0.95, 0.7)
	ui.col_bar3 = Color(1.0, 0.7, 0.2)
	lay.add_child(ui)
	ui.stamina = 100.0
	arch.look_at_pos = cam.global_position


func _on_start() -> void:
	super._on_start()
	Forme.sfx(self, "campana_cielo.wav", -6.0, 0.8)


# ------------------------------------------------------------ gioco

var buio := 0.0
var lampo := 0.0
var lampo_cd := 6.0

# durante lo scontro il cielo si chiude in un mezzo temporale (raggi, sfere e onde si vedono meglio);
# quando l'Archivista cade torna il tramonto
func _meteo(delta: float) -> void:
	var want := 0.0
	if state == S.PLAY and bstate != "morto":
		want = 1.0
	buio = move_toward(buio, want, delta * (0.25 if want > 0.0 else 0.15))
	lampo = maxf(0.0, lampo - delta * 3.5)
	if buio > 0.6:
		lampo_cd -= delta
		if lampo_cd <= 0.0:
			lampo_cd = rng.randf_range(7.0, 14.0)
			lampo = 1.0
			Forme.sfx(self, "tuono.wav", -10.0, rng.randf_range(0.7, 0.9))
	var sm := env.sky.sky_material as ShaderMaterial
	sm.set_shader_parameter("buio", buio * 0.92)
	sm.set_shader_parameter("lampo", lampo)
	sun.light_energy = lerpf(2.3, 0.75, buio) + lampo * 1.5
	sun.light_color = Color(1.0, 0.7, 0.48).lerp(Color(0.75, 0.78, 0.95), buio)
	env.ambient_light_energy = lerpf(0.42, 0.34, buio)
	env.fog_light_color = Color(1.0, 0.62, 0.48).lerp(Color(0.32, 0.3, 0.38), buio)
	env.tonemap_exposure = lerpf(0.92, 1.05, buio)


func _update_level(delta: float, _diff: float) -> void:
	_meteo(delta)
	_update_player(delta)
	_update_boss(delta)
	_update_slippers(delta)
	_update_pagine(delta)
	_update_timbri(delta)
	_update_faldoni(delta)
	_update_chiamate(delta)
	_update_onde(delta)
	hud.set_meter(burn)
	ui.stamina = stamina
	ui.winded = winded
	if t_play > 14.0 and ui.hint != "":
		ui.hint = ""
	hud.set_stress(maxf(ansia / 100.0, clampf((burn - 50.0) / 50.0, 0.0, 1.0)))
	if burn >= 100.0:
		_finish(false, "Il senso di colpa ti ha schiacciato.\nL'Archivista ti ha messo agli atti.\nFaldone 4.313.")


func _bordo(delta: float) -> void:
	# la terrazza: la balaustra ti ferma (niente bruciature come sulla lava); in fase 2 il muro di luce si stringe
	var flat := Vector2(ppos.x, ppos.z)
	if flat.length() > arena_r:
		if arena_r < ARENA_R - 0.1:
			burn += 8.0 * delta
			colpito = true
			ui.flash = maxf(ui.flash, 0.3)
			if rng.randf() < delta * 2.0:
				hud.notice(tr("La luce ti respinge!"))
		flat = flat.normalized() * arena_r
		ppos.x = flat.x
		ppos.z = flat.y
	# i faldoni in piedi sono ostacoli
	for f in faldoni:
		if f["state"] != "su":
			continue
		var fp: Vector3 = f["pos"]
		var d := Vector2(ppos.x - fp.x, ppos.z - fp.z)
		if d.length() < 1.05 and d.length() > 0.001:
			d = d.normalized() * 1.05
			ppos.x = fp.x + d.x
			ppos.z = fp.z + d.y


func _hurt(amount: float, msg: String, from: Vector3 = Vector3.INF) -> void:
	if _invulnerable() or state != S.PLAY:
		return
	colpito = true
	burn += amount
	inv_t = 0.8
	shake = 0.9
	ui.flash = 1.0
	Forme.sfx(self, "urto.wav", -4.0, 1.2)
	Forme.sfx(self, "ahia.wav", -6.0)
	Pad.vibra(0.7, 1.0, 0.35)
	hud.notice(tr(msg))
	if from != Vector3.INF:
		var away := (ppos - from)
		away.y = 0.0
		if away.length() > 0.01:
			push = away.normalized() * 7.0


# La mamma chiama: ogni tanto l'Archivista si ferma educatamente e aspetta
func _ask(diff: float) -> void:
	super._ask(diff)
	if state == S.PLAY and bstate == "idle" and pausa_cd <= 0.0 and rng.randf() < 0.4 and hp > 0.0:
		pausa_cd = rng.randf_range(24.0, 32.0)
		bstate = "aspetta"
		arch.play("aspetta")
		pausa_t = 3.2
		hud.say("L'Archivista", B_PAUSA[rng.randi() % B_PAUSA.size()], ARCH_COL)


# ------------------------------------------------------------ boss

func _cine_cfg(c) -> void:
	c.boss = arch
	c.vicino = 1.35
	c.mira = 0.62
	c.nome = "L'ARCHIVISTA DELLE COLPE"
	c.titolo = "Ogni chiamata persa. Archiviata."
	c.battuta = "«Pratica numero 47: non ha risposto alla mamma. Sentenza: oggi.»"
	c.colore = Color(1.0, 0.8, 0.32)
	c.suono = "coro_decreto.wav"
	c.suono_db = -2.0
	c.suono_pitch = 0.8
	c.on_roar = func() -> void: arch.play("ira", 0.9)


func _boss_intro() -> void:
	bstate = "intro"
	arch.play("ira", 0.8)
	Forme.sfx(self, "coro_decreto.wav", -4.0, 0.9)
	hud.say("L'Archivista", B_INIZIO[rng.randi() % B_INIZIO.size()], ARCH_COL)
	ui.show_bar = true


func _update_boss(delta: float) -> void:
	var p: float = arch.prog()
	var dist := Vector2(ppos.x - bpos.x, ppos.z - bpos.z).length()
	var fast := 1.0 if phase == 1 else 1.25
	special_t -= delta
	taunt_t -= delta
	pausa_cd -= delta
	faldoni_cd -= delta
	arch.look_at_pos = cam.global_position
	arch.fase2 = move_toward(arch.fase2, 1.0 if phase == 2 and bstate != "morto" else 0.0, delta * 0.6)
	(marks["dive"] as Node3D).visible = false
	if bstate != "chiamate" and bstate != "faldoni":
		arch.charge = move_toward(arch.charge, 0.0, delta * 2.0)
	# arena in fase 2: il muro di luce si stringe
	if phase == 2:
		arena_r = move_toward(arena_r, R_FASE2, delta * 1.5)
		muro.visible = true
		muro.scale = Vector3(arena_r, 4.0, arena_r)
		muro_forza = move_toward(muro_forza, 0.9 if bstate != "morto" else 0.0, delta * 0.8)
		muro_mat.set_shader_parameter("forza", muro_forza)
	match bstate:
		"attesa":
			_face_player(delta, 2.0)
		"intro":
			_face_player(delta, 2.0)
			if arch.done():
				_to_idle(1.0)
		"idle":
			_face_player(delta, 2.0 * fast)
			_plana(delta, dist, fast)
			bcool -= delta
			if bcool <= 0.0:
				_choose_attack(dist)
		"aspetta":
			_face_player(delta, 2.0)
			pausa_t -= delta
			if pausa_t <= 0.0 or not waiting and pausa_t < 2.0:
				_to_idle(0.8)
		"pagine":
			_face_player(delta, 3.0 * fast)
			if _crossed(0.55):
				_lancia_pagine()
			if arch.done():
				_to_idle(1.2 / fast)
		"timbro":
			if p < 0.5:
				_face_player(delta, 3.0)
				# il bersaglio segue il giocatore fino a meta', poi resta fermo (si schiva)
				var tg := ppos + pvel * 0.35
				var fl := Vector2(tg.x, tg.z)
				if fl.length() > arena_r - 0.5:
					fl = fl.normalized() * (arena_r - 0.5)
				dive_to = Vector3(fl.x, 0, fl.y)
			_aggiorna_timbro_celeste(p)
			if arch.done():
				_to_idle(1.3 / fast)
		"faldoni":
			_face_player(delta, 2.0)
			arch.charge = clampf(p / 0.5, 0.0, 1.0)
			if _crossed(0.5):
				_chiama_faldoni(3 if phase == 1 else 5)
			if arch.done():
				_to_idle(1.0 / fast)
		"chiamate":
			_face_player(delta, 1.5)
			arch.charge = 1.0
			if p > 0.15 and p < 0.88:
				spiral_t -= delta
				if spiral_t <= 0.0:
					spiral_t = 0.13
					_spara_chiamate()
				if int(p * 4.0) > letto:
					letto = int(p * 4.0)
					hud.say("L'Archivista", CHIAMATE[rng.randi() % CHIAMATE.size()], ARCH_COL)
			if arch.done():
				_to_idle(1.4)
		"ira":
			if _crossed(0.35):
				shake = 1.2
				Forme.sfx(self, "tuono.wav", -2.0, 1.3)
				Forme.sfx(self, "coro_decreto.wav", 0.0, 0.8)
				var away := ppos - bpos
				away.y = 0.0
				push = away.normalized() * 12.0
				_onda_luce(bpos, false)
			if arch.done():
				_to_idle(0.8)
		"morto":
			dead_t += delta
			_morte(delta)
	prev_p = arch.prog()
	# resta sulla terrazza
	var fb := Vector2(bpos.x, bpos.z)
	var lim := (arena_r if phase == 2 else ARENA_R) - 3.0
	if fb.length() > lim:
		fb = fb.normalized() * lim
		bpos.x = fb.x
		bpos.z = fb.y
	arch.position = Vector3(bpos.x, 0, bpos.z)
	arch.rotation.y = byaw
	ui.hp = hp / BOSS_HP
	ui.fase2 = phase == 2


func _plana(delta: float, dist: float, fast: float) -> void:
	# fluttua: si avvicina se sei lontano, arretra (piano) se gli stai addosso
	var dir := Vector3(ppos.x - bpos.x, 0, ppos.z - bpos.z).normalized()
	if dist > 10.0:
		bpos += dir * 1.8 * fast * delta
	elif dist < 5.0:
		bpos -= dir * 1.3 * delta
	else:
		# gira attorno piano, cosi' non e' un bersaglio fermo
		bpos += dir.cross(Vector3.UP) * 0.6 * sin(t * 0.3) * delta


func _to_idle(cool: float) -> void:
	bstate = "idle"
	arch.play("idle")
	bcool = cool * rng.randf_range(0.8, 1.2)


func _choose_attack(dist: float) -> void:
	var rate := 1.0 if phase == 1 else 1.2
	if phase == 2 and special_t <= 0.0:
		special_t = rng.randf_range(15.0, 19.0)
		bstate = "chiamate"
		arch.play("chiamate")
		letto = 0
		spiral_t = 0.0
		spiral_a = rng.randf() * TAU
		hud.notice(tr("LE CHIAMATE PERSE!"))
		Forme.sfx(self, "suoneria.wav", -4.0, 0.9)
		return
	var r := rng.randf()
	var pick := "pagine"
	if faldoni_cd <= 0.0 and r < 0.22:
		pick = "faldoni"
		faldoni_cd = rng.randf_range(10.0, 14.0)
	elif dist < 12.5 and r < 0.6:
		pick = "timbro"
	bstate = pick
	arch.play(pick, rate)
	match pick:
		"timbro":
			Forme.sfx(self, "pfff.wav", -6.0, 0.5)
		"faldoni":
			hud.notice(tr("PIOVONO FALDONI!"))
	if taunt_t <= 0.0 and rng.randf() < 0.25:
		taunt_t = 10.0
		hud.say("L'Archivista", ["Fermo li', che ti archivio!", "Rispondi a tua madre, maleducato!", "Hai una pratica aperta dal 2019!", "Firma qui. E qui. E anche qui."][rng.randi() % 4], ARCH_COL)


# ---- pagine taglienti

func _lancia_pagine() -> void:
	var from: Vector3 = arch.mano_l()
	var n := 5 if phase == 1 else 7
	var speed := 14.0 if phase == 1 else 17.0
	var tgt := ppos + pvel * 0.3 + Vector3(0, 1.0, 0)
	var base_dir := (tgt - from).normalized()
	for i in n:
		var off := (float(i) - float(n - 1) * 0.5) * (0.2 if phase == 1 else 0.17)
		var d := base_dir.rotated(Vector3.UP, off)
		var pg := MeshInstance3D.new()
		pg.mesh = Forme.quad(0.5, 0.7)
		pg.material_override = Forme.mat("archivista_carta", "", {})
		pg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pg)
		pg.global_position = from
		var gl := OmniLight3D.new()
		Forme.put(gl, {"light_color": Color(1.0, 0.35, 0.2), "light_energy": 1.2, "omni_range": 2.5, "shadow_enabled": false})
		pg.add_child(gl)
		pg.add_child(_bagliore(1.3, Color(1.0, 0.3, 0.12, 0.9)))
		pagine.append({"n": pg, "pos": from, "vel": d * speed, "life": 2.6, "spin": rng.randf_range(14.0, 20.0)})
	Forme.sfx(self, "fruscio.wav", -2.0, 0.7)


func _update_pagine(delta: float) -> void:
	var keep: Array = []
	for o in pagine:
		var n: Node3D = o["n"]
		o["life"] = float(o["life"]) - delta
		var pos: Vector3 = o["pos"] + (o["vel"] as Vector3) * delta
		# scendono un poco verso l'altezza del petto
		pos.y = move_toward(pos.y, 1.1, delta * 2.5)
		o["pos"] = pos
		n.global_position = pos
		var v: Vector3 = o["vel"]
		n.look_at(pos + v, Vector3.UP)
		n.rotate_object_local(Vector3.FORWARD, t * float(o["spin"]))
		var gone := float(o["life"]) <= 0.0
		if not gone and _in_faldone(pos):
			gone = true
			_coriandoli(pos, 0.6)
		if not gone and pos.distance_to(ppos + Vector3(0, 1.0, 0)) < 0.75:
			gone = true
			_hurt(DMG_PAGINA, "Tagliato da una pagina!", pos)
		if gone:
			n.queue_free()
		else:
			keep.append(o)
	pagine = keep


func _coriandoli(p: Vector3, size: float) -> void:
	var pr := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.16) * (0.6 + size)
	q.material = Forme.mat("archivista_carta", "", {})
	pr.mesh = q
	Forme.put(pr, {"amount": int(12 * (1.0 + size)), "lifetime": 1.4, "one_shot": true, "explosiveness": 0.9, "direction": Vector3.UP, "spread": 120.0,
		"initial_velocity_min": 1.5, "initial_velocity_max": 4.0 * (0.5 + size), "gravity": Vector3(0, -3.0, 0), "angular_velocity_min": -300.0,
		"angular_velocity_max": 300.0, "particle_flag_rotate_y": true, "damping_min": 1.0, "damping_max": 2.0})
	add_child(pr)
	pr.global_position = p
	pr.emitting = true
	get_tree().create_timer(2.0, false).timeout.connect(pr.queue_free)


# ---- timbro celeste

func _timbro_gigante() -> Node3D:
	var n := Node3D.new()
	Forme.mi(n, Forme.rbox(TIMBRO_R * 1.6, 0.9, TIMBRO_R * 1.15, 0.12), timbro_mat, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.cyl(0.35, 0.45, 2.6, 16), timbro_mat, Vector3(0, 2.2, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.sphere(0.75, 16), timbro_mat, Vector3(0, 3.8, 0), Vector3.ZERO, Vector3.ONE, false)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1.0, 0.8, 0.45), "light_energy": 3.0, "omni_range": 7.0, "shadow_enabled": false})
	lt.position = Vector3(0, 0.5, 0)
	n.add_child(lt)
	add_child(n)
	return n


func _aggiorna_timbro_celeste(p: float) -> void:
	var dm: Node3D = marks["dive"]
	if p < 0.62:
		dm.visible = true
		dm.global_position = dive_to + Vector3(0, 0.04, 0)
		_tele_fill(dm, clampf(p / 0.6, 0.0, 1.0))
	if _crossed(0.25):
		var g := _timbro_gigante()
		g.global_position = dive_to + Vector3(0, 14.0, 0)
		g.rotation.y = byaw
		timbri.append({"n": g, "target": dive_to, "t": 0.0, "colpito": false})
	for o in timbri:
		if not o["colpito"]:
			o["target"] = dive_to


func _update_timbri(delta: float) -> void:
	var keep: Array = []
	for o in timbri:
		var n: Node3D = o["n"]
		o["t"] = float(o["t"]) + delta
		var tt: float = o["t"]
		var tg: Vector3 = o["target"]
		# 0..1.1 s: scende piano sopra di te; 1.1..1.25 s: giu' di colpo; poi resta un attimo e sparisce
		var y := 14.0
		if tt < 1.1:
			y = lerpf(14.0, 6.0, tt / 1.1)
		elif tt < 1.25:
			var f := (tt - 1.1) / 0.15
			y = lerpf(6.0, 0.0, f * f)
		else:
			y = 0.0
		n.global_position = Vector3(tg.x, y, tg.z)
		if tt >= 1.25 and not o["colpito"]:
			o["colpito"] = true
			_impatto_timbro(tg)
		if tt > 1.25:
			var f2 := clampf((tt - 1.25) / 0.7, 0.0, 1.0)
			n.scale = Vector3.ONE * (1.0 + f2 * 0.15)
			n.position.y = f2 * 1.5
			for c in n.get_children():
				if c is OmniLight3D:
					(c as OmniLight3D).light_energy = 3.0 * (1.0 - f2)
			n.visible = f2 < 0.99
		if tt > 2.0:
			n.queue_free()
		else:
			keep.append(o)
	timbri = keep


func _impatto_timbro(tg: Vector3) -> void:
	shake = maxf(shake, 1.1)
	Forme.sfx(self, "timbro.wav", 6.0, 0.55)
	Forme.sfx(self, "tuono.wav", -3.0, 1.2)
	Pad.vibra(0.8, 1.0, 0.35)
	_coriandoli(tg + Vector3(0, 0.3, 0), 1.6)
	if Vector2(ppos.x - tg.x, ppos.z - tg.z).length() < TIMBRO_R:
		_hurt(DMG_TIMBRO, "TIMBRATO! Pratica respinta.", tg)
	# resta la scritta per terra
	var m := StandardMaterial3D.new()
	Forme.put(m, {"albedo_texture": Forme.tex("timbro.png"), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.6, "albedo_color": Color(1, 1, 1, 0.9)})
	var dec := Forme.mi(self, Forme.plane(TIMBRO_R * 2.0, TIMBRO_R * 2.0), m, tg + Vector3(0, 0.012, 0), Vector3(0, rad_to_deg(byaw) + 180.0, 0), Vector3.ONE, false)
	var lab := Label3D.new()
	lab.text = tr(TESTI_TIMBRO[rng.randi() % TESTI_TIMBRO.size()])
	# la scritta dell'immagine e' DELUSA: per le altre parole copro con un'etichetta
	if lab.text != tr("DELUSA"):
		m.albedo_texture = null
		m.albedo_color = Color(0, 0, 0, 0)
		Forme.put(lab, {"font_size": 110, "pixel_size": 0.01, "modulate": Color(0.75, 0.06, 0.08, 0.9), "outline_size": 0, "double_sided": true,
			"font": load("res://assets/font/Poppins-Bold.ttf")})
		lab.rotation_degrees = Vector3(-90, rad_to_deg(byaw) + 180.0, 0)
		add_child(lab)
		lab.global_position = tg + Vector3(0, 0.02, 0)
		var w := minf(1.0, 4.6 / maxf(1.0, float(lab.text.length()) * 0.75))
		lab.scale = Vector3.ONE * w
		var tw0 := create_tween()
		tw0.tween_interval(6.0)
		tw0.tween_property(lab, "modulate:a", 0.0, 2.0)
		tw0.tween_callback(lab.queue_free)
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(m, "albedo_color:a", 0.0, 2.0)
	tw.tween_callback(dec.queue_free)
	if phase == 2:
		_onda_luce(tg, true)


# ---- faldoni

func _chiama_faldoni(n: int) -> void:
	for i in n:
		var p := ppos + pvel * 0.5 if i == 0 else ppos + Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(-6.0, 6.0))
		var fl := Vector2(p.x, p.z)
		if fl.length() > arena_r - 1.2:
			fl = fl.normalized() * (arena_r - 1.2)
		p = Vector3(fl.x, 0, fl.y)
		if p.distance_to(Vector3(bpos.x, 0, bpos.z)) < 3.2:
			p = Vector3(bpos.x, 0, bpos.z) + (p - Vector3(bpos.x, 0, bpos.z)).normalized() * 3.4
		var nd := _faldone()
		nd.global_position = p + Vector3(0, 20.0 + float(i) * 2.0, 0)
		var yaw0 := rng.randf() * TAU
		nd.rotation = Vector3(rng.randf_range(-0.6, 0.6), yaw0, rng.randf_range(-0.6, 0.6))
		var mk := Forme.mi(self, Forme.plane(2.6, 2.6), _tele(2, Vector4(1.25, 0, 0, 0)), p + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
		faldoni.append({"n": nd, "pos": p, "yaw": yaw0, "t": -0.15 * float(i), "state": "cade", "mark": mk, "life": rng.randf_range(14.0, 18.0)})
	# troppi faldoni: i piu' vecchi se ne vanno
	var su := 0
	for f in faldoni:
		if f["state"] == "su":
			su += 1
	while su > 6:
		for f in faldoni:
			if f["state"] == "su":
				f["life"] = 0.0
				break
		su -= 1


func _faldone() -> Node3D:
	# faldone d'archivio in piedi: cartone, etichetta "COLPE vol. 4.312" davanti e dietro, anello di metallo
	var n := Node3D.new()
	var cart := Forme.mat("archivista_cartone", "", {"albedo_color": Color(0.42, 0.36, 0.27), "roughness": 0.9})
	var fr := Forme.mat("archivista_faldone", "", {"albedo_texture": Forme.tex("faldone_a.jpg"), "roughness": 0.85, "liscio": true})
	Forme.mi(n, Forme.rbox(1.0, 2.0, 0.5, 0.03), cart, Vector3(0, 1.0, 0))
	for sz in [-1.0, 1.0]:
		var q := Forme.mi(n, Forme.quad(0.96, 1.92), fr, Vector3(0, 1.0, sz * 0.256), Vector3(0, 0 if sz > 0 else 180, 0))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# fogli che spuntano in cima
	Forme.mi(n, Forme.box(0.86, 0.06, 0.4), Forme.mat("archivista_taglio", "", {}), Vector3(0, 2.02, 0))
	add_child(n)
	return n


func _in_faldone(p: Vector3) -> bool:
	for f in faldoni:
		if f["state"] != "su":
			continue
		var fp: Vector3 = f["pos"]
		var l := Basis(Vector3.UP, -float(f["yaw"])) * (p - fp)
		if absf(l.x) < 0.6 and absf(l.z) < 0.4 and l.y > -0.1 and l.y < 2.1:
			return true
	return false


func _update_faldoni(delta: float) -> void:
	var keep: Array = []
	for f in faldoni:
		var n: Node3D = f["n"]
		f["t"] = float(f["t"]) + delta
		var tt: float = f["t"]
		var p: Vector3 = f["pos"]
		match f["state"]:
			"cade":
				var mk: Node3D = f["mark"]
				var k := clampf(tt / 1.1, 0.0, 1.0)
				_tele_fill(mk, k)
				if tt > 0.0:
					n.global_position = p + Vector3(0, 20.0 * (1.0 - k * k), 0)
					n.rotation = n.rotation.lerp(Vector3(0, float(f["yaw"]), 0), minf(1.0, delta * 3.0))
				if k >= 1.0:
					f["state"] = "su"
					n.global_position = p
					n.rotation = Vector3(0, float(f["yaw"]), 0)
					mk.queue_free()
					shake = maxf(shake, 0.4)
					Forme.sfx(self, "urto.wav", -2.0, 0.7)
					_dust(p, 1.4)
					_coriandoli(p + Vector3(0, 0.4, 0), 0.5)
					if Vector2(ppos.x - p.x, ppos.z - p.z).length() < 1.2:
						_hurt(DMG_FALDONE, "Ti e' caduto addosso un faldone!", p)
			"su":
				f["life"] = float(f["life"]) - delta
				if float(f["life"]) <= 0.0 or Vector2(p.x, p.z).length() > arena_r + 0.3:
					f["state"] = "via"
					f["t"] = 0.0
			"via":
				var k2 := clampf(tt / 0.6, 0.0, 1.0)
				n.scale = Vector3(1.0, 1.0 - k2, 1.0)
				if k2 >= 1.0:
					_coriandoli(p + Vector3(0, 0.5, 0), 0.4)
					n.queue_free()
					continue
		keep.append(f)
	faldoni = keep


# ---- chiamate perse (fase 2)

func _spara_chiamate() -> void:
	var c := Vector3(bpos.x, 1.15, bpos.z)
	spiral_a += 0.33
	for k in 3:
		var a := spiral_a + TAU * float(k) / 3.0
		var d := Vector3(sin(a), 0, cos(a))
		var n := Node3D.new()
		# sfera di energia: nucleo bianco caldo, guscio rosso trasparente col bordo acceso, alone che pulsa
		Forme.mi(n, Forme.sphere(0.12, 12), _orb_core(), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(n, Forme.sphere(0.3, 20), _orb_mat(), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		n.add_child(_bagliore(1.6, Color(1.0, 0.25, 0.1, 0.85)))
		var l := Label3D.new()
		Forme.put(l, {"text": tr("CHIAMATA PERSA"), "font_size": 40, "pixel_size": 0.006, "billboard": BaseMaterial3D.BILLBOARD_ENABLED,
			"modulate": Color(1.0, 0.85, 0.8), "outline_modulate": Color(0.6, 0.0, 0.0), "outline_size": 10, "no_depth_test": false,
			"font": load("res://assets/font/Poppins-Bold.ttf")})
		l.position = Vector3(0, 0.45, 0)
		l.visible = k == 0
		n.add_child(l)
		add_child(n)
		n.global_position = c + d * 1.8
		chiamate.append({"n": n, "pos": c + d * 1.8, "vel": d * 6.0, "life": 4.0})
	Forme.sfx(self, "tic.wav", -12.0, 1.6)


static var _orb_m: ShaderMaterial = null
static var _core_m: StandardMaterial3D = null

func _orb_mat() -> ShaderMaterial:
	if _orb_m != null:
		return _orb_m
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;
void fragment() {
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float swirl = 0.5 + 0.5 * sin(UV.x * 40.0 + UV.y * 12.0 - TIME * 9.0);
	vec3 c = mix(vec3(1.0, 0.18, 0.06), vec3(1.0, 0.7, 0.3), pow(fr, 3.0));
	ALBEDO = c * (0.35 + pow(fr, 2.0) * 2.2 + swirl * 0.25);
}
"""
	_orb_m = ShaderMaterial.new()
	_orb_m.shader = sh
	return _orb_m


func _orb_core() -> StandardMaterial3D:
	if _core_m == null:
		_core_m = StandardMaterial3D.new()
		Forme.put(_core_m, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.92, 0.8)})
	return _core_m


# alone luminoso (sprite che guarda sempre la camera)
func _bagliore(size: float, col: Color) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = Forme.quad(size, size)
	var m := StandardMaterial3D.new()
	Forme.put(m, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"billboard_mode": BaseMaterial3D.BILLBOARD_ENABLED, "albedo_texture": Forme.tex("scintilla.png"), "albedo_color": col, "no_depth_test": false,
		"cull_mode": BaseMaterial3D.CULL_DISABLED})
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return q


func _update_chiamate(delta: float) -> void:
	var keep: Array = []
	for o in chiamate:
		var n: Node3D = o["n"]
		o["life"] = float(o["life"]) - delta
		var pos: Vector3 = o["pos"] + (o["vel"] as Vector3) * delta
		o["pos"] = pos
		n.global_position = pos
		var gone := float(o["life"]) <= 0.0 or Vector2(pos.x, pos.z).length() > arena_r + 1.0
		if not gone and _in_faldone(pos):
			gone = true
		if not gone and Vector2(pos.x - ppos.x, pos.z - ppos.z).length() < 0.55:
			gone = true
			_hurt(DMG_CHIAMATA, "Colpito da una chiamata persa!", pos)
		if gone:
			n.queue_free()
		else:
			keep.append(o)
	chiamate = keep


# ---- onda di luce (timbro in fase 2, passaggio di fase)

func _onda_luce(c: Vector3, damaging: bool) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 1.0;
void fragment() {
	// muro d'urto: pieno e rosso in basso (dove fa male), sfuma in arancio verso l'alto, fiammelle che corrono
	float h = 1.0 - UV.y;
	float strisce = 0.8 + 0.2 * sin(UV.x * 300.0 + TIME * 10.0);
	float v = (pow(h, 1.4) * 0.9 + smoothstep(0.82, 1.0, h) * 0.6) * strisce;
	ALBEDO = mix(vec3(1.0, 0.6, 0.15), vec3(1.0, 0.1, 0.03), h) * 1.5;
	ALPHA = clamp(v * forza, 0.0, 0.92);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 72
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var mi := Forme.mi(self, cm, m, Vector3(c.x, 1.1, c.z), Vector3.ZERO, Vector3(0.5, 2.2, 0.5), false)
	mi.extra_cull_margin = 30.0
	onde.append({"n": mi, "c": Vector3(c.x, 0, c.z), "r": 0.5, "hit": not damaging, "m": m})


func _update_onde(delta: float) -> void:
	var keep: Array = []
	for w in onde:
		var r0: float = w["r"]
		var r1 := r0 + 9.0 * delta
		w["r"] = r1
		var mi: MeshInstance3D = w["n"]
		mi.scale = Vector3(r1, 2.2, r1)
		(w["m"] as ShaderMaterial).set_shader_parameter("forza", clampf(1.0 - (r1 - 9.0) / 6.0, 0.0, 1.0))
		var d := Vector2(ppos.x - w["c"].x, ppos.z - w["c"].z).length()
		if not w["hit"] and r0 <= d + 0.4 and r1 >= d - 0.4:
			w["hit"] = true
			_hurt(15.0, "Travolto dall'onda di luce!")
		if r1 > 16.0:
			mi.queue_free()
		else:
			keep.append(w)
	onde = keep


# ------------------------------------------------------------ ciabatte e colpi

func _r_plat(_th: float) -> float:
	return ARENA_R + 0.6


func _slipper_hit(a: Vector3, b: Vector3) -> String:
	if bstate == "morto":
		return ""
	if _seg_dist(a, b, arch.head_pos()) < 0.85:
		return "head"
	if arch.colpisce_libro(a, b):
		return "head"
	var base := arch.global_position + Vector3(0, 1.0, 0)
	var top := arch.global_position + Vector3(0, 6.2, 0)
	for i in 7:
		var c := base.lerp(top, float(i) / 6.0)
		if _seg_dist(a, b, c) < 1.35:
			return "body"
	return ""


func _boss_hit(head: bool, _at: Vector3) -> void:
	if state != S.PLAY or bstate == "morto":
		return
	var dmg := DMG_HEAD if head else DMG_BODY
	hp = maxf(0.0, hp - dmg)
	arch.hurt()
	Forme.sfx(self, "ciabattata.wav", 0.0, rng.randf_range(0.85, 1.0))
	Pad.vibra(0.3, 0.5, 0.15)
	ui.pop_txt = tr("CIABATTATA SUL REGISTRO!") if head else tr("CIABATTATA!")
	ui.pop_t = 1.2
	if bstate == "aspetta":
		hud.say("L'Archivista", B_PAUSA_COLPITO, ARCH_COL)
		taunt_t = 8.0
		_to_idle(0.3)
	elif rng.randf() < 0.3 and taunt_t <= 0.0:
		taunt_t = 8.0
		hud.say("L'Archivista", B_COLPO[rng.randi() % B_COLPO.size()], ARCH_COL)
	if phase == 1 and hp <= BOSS_HP * 0.5:
		phase = 2
		special_t = 6.0
		bstate = "ira"
		arch.play("ira")
		hud.notice(tr("IL REGISTRO SI E' APERTO!"))
		hud.say("L'Archivista", B_FASE2[rng.randi() % B_FASE2.size()], ARCH_COL)
		(marks["dive"] as Node3D).visible = false
		# come Lucifero: le ciabatte rimaste per terra spariscono (a fine fotogramma)
		_brucia_ciabatte_a_terra.call_deferred()
	if hp <= 0.0:
		_boss_dies()


func _rientra_ciabatte() -> void:
	# la terrazza si stringe: le ciabatte per terra fuori dal muro di luce rotolano dentro
	for o in slippers:
		if not is_instance_valid(o["n"]) or o["state"] != "terra":
			continue
		var pp: Vector3 = o["pos"]
		var fl := Vector2(pp.x, pp.z)
		if fl.length() > R_FASE2 - 1.0:
			fl = fl.normalized() * (R_FASE2 - 1.5)
			o["pos"] = Vector3(fl.x, pp.y, fl.y)
			(o["n"] as Node3D).global_position = o["pos"]
			if is_instance_valid(o["beam"]):
				(o["beam"] as Node3D).global_position = Vector3(fl.x, 0, fl.y)


func _boss_dies() -> void:
	bstate = "morto"
	dead_t = 0.0
	arch.play("morte")
	arch.charge = 0.0
	ui.show_bar = false
	for arr in [pagine, chiamate]:
		for o in arr:
			(o["n"] as Node3D).queue_free()
		arr.clear()
	for o in timbri:
		(o["n"] as Node3D).queue_free()
	timbri.clear()
	_begin_ending()
	hud.say("L'Archivista", B_FINE, ARCH_COL)
	Forme.sfx(self, "coro_decreto.wav", 0.0, 0.7)
	shake = 0.8


func _morte(delta: float) -> void:
	# 0-1.5 s: si accascia, il registro gli scivola e cade a terra; 2-3.5 s: la statua si scioglie in luce;
	# 3-5 s: dal registro si stacca l'ultima pagina e vola davanti a te. "Comunque ti vuole bene."
	if libro_caduto == null and dead_t > 0.6:
		arch.libro_libero = true
		libro_caduto = arch.registro
		libro_caduto.set_meta("da", libro_caduto.global_position)
	if libro_caduto != null:
		var f := clampf((dead_t - 0.6) / 0.7, 0.0, 1.0)
		var da: Vector3 = libro_caduto.get_meta("da")
		var a := Vector3(bpos.x, 0.12, bpos.z) + Vector3(sin(byaw), 0, cos(byaw)) * 2.6
		libro_caduto.global_position = da.lerp(a, f * f)
		libro_caduto.global_rotation = Vector3(lerpf(-0.3, -PI * 0.5, f), byaw, 0)
		if f >= 1.0 and not libro_caduto.has_meta("tonfo"):
			libro_caduto.set_meta("tonfo", true)
			Forme.sfx(self, "atterraggio.wav", -2.0, 0.9)
			_dust(a, 1.6)
			shake = 0.5
	if dead_t > 2.0:
		var k := clampf((dead_t - 2.0) / 1.5, 0.0, 1.0)
		arch.sink = k * 3.0
		arch.flash_t = 1.0 - absf(k * 2.0 - 1.0)
		arch.corpo.scale = Vector3.ONE * (1.0 - k * 0.35)
		if k >= 1.0 and arch.corpo.visible:
			arch.corpo.visible = false
			arch.bagliore.visible = false
			arch.vortice.emitting = false
			_coriandoli(bpos + Vector3(0, 3.0, 0), 3.0)
			Forme.sfx(self, "campana_cielo.wav", 0.0, 1.0)
	if dead_t > 3.0 and ultima_pagina == null:
		ultima_pagina = MeshInstance3D.new()
		(ultima_pagina as MeshInstance3D).mesh = Forme.quad(0.5, 0.7)
		(ultima_pagina as MeshInstance3D).material_override = Forme.mat("archivista_carta", "", {})
		add_child(ultima_pagina)
		ultima_pagina.global_position = libro_caduto.global_position + Vector3(0, 0.3, 0) if libro_caduto != null else bpos + Vector3(0, 1, 0)
		ultima_pagina.set_meta("da", ultima_pagina.global_position)
	if ultima_pagina != null:
		var f2 := clampf((dead_t - 3.0) / 1.6, 0.0, 1.0)
		var da2: Vector3 = ultima_pagina.get_meta("da")
		var dove := cam.global_position - cam.global_transform.basis.z * 1.1 - cam.global_transform.basis.y * 0.05
		var arco := Vector3(0, sin(f2 * PI) * 1.5, 0)
		ultima_pagina.global_position = da2.lerp(dove, _ease(f2)) + arco
		ultima_pagina.look_at(cam.global_position, Vector3.UP)
		ultima_pagina.rotate_object_local(Vector3.UP, PI)
		ultima_pagina.rotate_object_local(Vector3.FORWARD, sin(t * 3.0) * 0.1 * (1.0 - f2))
		if f2 >= 1.0 and ui.pop_t <= 0.0 and dead_t < 7.5:
			ui.pop_txt = tr("\"Comunque ti vuole bene.\"")
			ui.pop_t = 3.0
	if dead_t > 7.0 and state == S.ENDING:
		Commedia.salva({"tentativi": 3, "meta": 0})
		if not colpito:
			Obiettivi.sblocca("ACH_PURGATORIO_INTATTO")
		_finish(true, win_text)


# ------------------------------------------------------------ fine

func _animate(delta: float) -> void:
	_place_camera(delta)
	if ui != null:
		ui.carry = carry
		ui.fade = clampf(1.0 - land_t * 3.0, 0.0, 1.0) if land_t >= 0.0 and land_t < 0.4 else 0.0
	if state == S.ENDING:
		_update_boss(delta)
		_update_slippers(delta)
		_update_faldoni(delta)
		_update_onde(delta)


func _time_up() -> void:
	_finish(false, "Il sole e' tramontato.\nL'ufficio dell'Archivista chiude alle 18.\nRipassi domani. Con la marca da bollo.")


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
			msg += "\n\n" + (tr("Ti resta 1 tentativo contro l'Archivista.") if tries == 1 else tr("Ti restano %d tentativi contro l'Archivista.") % tries)
		elif int(Commedia.carica().get("bis", 0)) == 2:
			# livello extra 14 bis: si riprova direttamente l'Archivista
			Commedia.salva({"tentativi": 3})
			tries = 3
			msg += "\n\n" + tr("Livello extra: si riprova subito l'Archivista, con 3 tentativi.")
		else:
			# finiti i tentativi: si riparte da META' della salita del Purgatorio
			Commedia.salva({"tentativi": 3, "meta": 1})
			retry_scene = "res://purgatorio3d.tscn"
			msg += "\n\n" + tr("Tentativi finiti: si riparte da meta' della salita del Purgatorio.")
	else:
		var c := Commedia.carica()
		Commedia.salva({"sbagli": int(c.get("sbagli", 0)) + sbagli})
	# salto il _finish di Lucifero (che parla di Lucifero): direttamente quello del livello base
	_finish_base(win, msg)
