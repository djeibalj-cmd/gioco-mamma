extends RefCounted
# La casa della mamma (livello 5): appartamento visto dall'alto, stile "casa di bambola".
# Coordinate: X verso destra (0..14), Z verso la camera (0..11), pavimento a y = 0.
#
#   z 0 ┌─────────┬──────┬────────┬──────┐
#       │ CAMERA  │BAGNO │CAMERETTA│RIPOST│
#       │ GENITORI│      │        │(panni)│
#   4.2 ├──  ─────┴─  ───┴───  ───┴─  ───┤
#       │ ingresso   CORRIDOIO       │cuc.│
#   5.6 ├──  ──────────  ──┬── ───── │    │
#       │   SOGGIORNO      │   CUCINA     │
#       │   (divano, TV)   ║   (tavolo)   │
#   11  └──────────────────┴──────────────┘
#
# Oltre alla grafica costruisce la PIANTA 2D usata dal livello: rettangoli di collisione
# (con l'altezza, per la vista e per le ciabatte), i muri che si abbassano quando coprono
# qualcuno (come nei giochi di case viste dall'alto), i nascondigli e il telefono nel comodino.

const Forme := preload("res://forme.gd")
const Sala := preload("res://sala3d.gd")
const Pub := preload("res://pub_asset.gd")

const W := 14.0
const D := 11.0
const H := 2.7              # altezza dei muri
const T := 0.12             # spessore dei muri
const STUB := 0.32          # quanto resta del muro quando si abbassa
const Z_NORD := 4.2         # muro tra le stanze in alto e il corridoio
const Z_SUD := 5.6          # muro tra il corridoio e soggiorno/cucina
const X_CUCINA := 8.0       # muro tra soggiorno e cucina
const X_ALCOVA := 11.5      # il corridoio finisce qui e si apre sulla cucina

# stanze: nome, rettangolo (x0, z0, x1, z1), pavimento, muri
const ROOMS := [
	["genitori", Rect2(0.0, 0.0, 5.0, Z_NORD), "rovere", "pittura_rosa"],
	["bagno", Rect2(5.0, 0.0, 3.0, Z_NORD), "bagno", "piastrelle"],
	["cameretta", Rect2(8.0, 0.0, 3.5, Z_NORD), "rovere", "pittura_azzurra"],
	["ripostiglio", Rect2(11.5, 0.0, 2.5, Z_NORD), "gres", "pittura"],
	["corridoio", Rect2(0.0, Z_NORD, 11.5, Z_SUD - Z_NORD), "rovere", "pittura"],
	["soggiorno", Rect2(0.0, Z_SUD, 8.0, D - Z_SUD), "rovere", "parati"],
	["cucina", Rect2(8.0, Z_SUD, 6.0, D - Z_SUD), "gres", "cucina"],
	["cucina", Rect2(11.5, Z_NORD, 2.5, Z_SUD - Z_NORD), "gres", "cucina"],
]

static var M := {}
static var APPESI: Array[Node3D] = []     # oggetti appesi ai muri (scendono col muro)


static func materials() -> void:
	if not M.is_empty():
		return
	Sala.materials()
	for k in ["legno_scuro", "velluto", "ottone", "porcellana", "vetro", "acqua", "vetro_finestra", "foglia_pianta", "terracotta", "terra", "acciaio", "lino", "pane"]:
		M[k] = Sala.M[k]
	M["rovere"] = Forme.mat("rovere_casa", "rovere", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5)})
	M["gres"] = Forme.mat("gres_casa", "gres", {"uv1_triplanar": true, "uv1_scale": Vector3(0.833, 0.833, 0.833)})
	M["bagno"] = Forme.mat("pav_bagno", "piastrelle_bagno", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0), "albedo_color": Color(0.82, 0.86, 0.88)})
	M["piastrelle"] = Forme.mat("muro_bagno", "piastrelle_bagno", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0)})
	M["cucina"] = Forme.mat("muro_cucina", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.98, 0.93, 0.8), "normal_scale": 0.3})
	M["pittura"] = Forme.mat("pittura_casa", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.95, 0.92, 0.86), "normal_scale": 0.3})
	M["pittura_rosa"] = Forme.mat("pittura_rosa", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.98, 0.86, 0.82), "normal_scale": 0.3})
	M["pittura_azzurra"] = Forme.mat("pittura_azzurra", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.74, 0.84, 0.94), "normal_scale": 0.3})
	M["parati"] = Forme.mat("parati_casa", "parati_casa", {"uv1_triplanar": true, "uv1_scale": Vector3(0.9, 0.9, 0.9)})
	M["muro_nudo"] = Forme.mat("muro_nudo", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.9, 0.88, 0.84), "normal_scale": 0.3})
	M["subway"] = Forme.mat("piastrelle_cucina", "piastrelle_cucina", {"uv1_triplanar": true, "uv1_scale": Vector3(1.6, 1.6, 1.6)})
	M["battiscopa"] = Forme.mat("battiscopa", "", {"albedo_color": Color(0.93, 0.92, 0.88), "roughness": 0.4})
	M["noce"] = Forme.mat("noce_casa", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2), "clearcoat_enabled": true, "clearcoat": 0.3, "clearcoat_roughness": 0.4})
	M["rovere_mobile"] = Forme.mat("rovere_mobile", "rovere", {"uv1_triplanar": true, "uv1_scale": Vector3(1.4, 1.4, 1.4), "albedo_color": Color(1.05, 1.0, 0.95)})
	M["laccato"] = Forme.mat("laccato_bianco", "", {"albedo_color": Color(0.93, 0.92, 0.89), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.4})
	M["stipite"] = Forme.mat("stipite_scuro", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.42, 0.26, 0.15), "roughness": 0.45})
	M["soglia"] = Forme.mat("soglia_scura", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "albedo_color": Color(0.32, 0.19, 0.1), "roughness": 0.4})
	M["laccato_verde"] = Forme.mat("laccato_verde", "", {"albedo_color": Color(0.5, 0.62, 0.55), "roughness": 0.35})
	M["divano"] = Forme.mat("divano", "tessuto_divano", {"uv1_triplanar": true, "uv1_scale": Vector3(2.2, 2.2, 2.2)})
	M["poltrona"] = Forme.mat("poltrona", "velluto", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "albedo_color": Color(0.55, 0.32, 0.18)})
	M["tappeto"] = Forme.mat("tappeto", "tappeto", {})
	M["copriletto"] = Forme.mat("copriletto", "copriletto", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6)})
	M["lenzuola_blu"] = Forme.mat("lenzuola_blu", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5), "albedo_color": Color(0.35, 0.48, 0.72)})
	M["cuscino"] = Forme.mat("cuscino", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.97, 0.96, 0.92)})
	M["vichy"] = Forme.mat("tovaglia_vichy", "vichy", {"uv1_triplanar": true, "uv1_scale": Vector3(1.3, 1.3, 1.3), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["panni"] = Forme.mat("panni", "panni", {"uv1_triplanar": true, "uv1_scale": Vector3(1.6, 1.6, 1.6)})
	M["tv"] = Forme.mat("tv_quiz", "tv_quiz", {"emission_enabled": true, "emission_texture": Forme.tex("tv_quiz_a.jpg"), "emission_energy_multiplier": 0.9, "albedo_color": Color(0.2, 0.2, 0.2), "roughness": 0.15})
	M["nero_lucido"] = Forme.mat("nero_lucido", "", {"albedo_color": Color(0.03, 0.03, 0.035), "roughness": 0.2, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["nero_opaco"] = Forme.mat("nero_opaco_casa", "", {"albedo_color": Color(0.05, 0.05, 0.055), "roughness": 0.6})
	M["inox"] = Forme.mat("inox", "acciaio", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "metallic": 0.9, "roughness": 0.3})
	M["ceramica"] = Forme.mat("ceramica_bagno", "", {"albedo_color": Color(0.96, 0.96, 0.95), "roughness": 0.08, "clearcoat_enabled": true, "clearcoat": 0.8})
	M["specchio"] = Forme.mat("specchio_casa", "", {"albedo_color": Color(0.55, 0.58, 0.6), "metallic": 1.0, "roughness": 0.08})
	M["tenda_doccia"] = Forme.mat("tenda_doccia", "", {"albedo_color": Color(0.9, 0.95, 0.98, 0.75), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.3, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["tenda"] = Forme.mat("tenda_casa", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5), "albedo_color": Color(0.92, 0.85, 0.7), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["citta"] = Forme.mat("citta_finestra", "citta_giorno", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 1.0, 1.0)})
	M["porta"] = Forme.mat("porta_casa", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0), "albedo_color": Color(0.9, 0.8, 0.7)})
	M["esterno"] = Forme.mat("terrazzo", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.75, 0.72, 0.68)})
	M["siepe"] = Forme.mat("siepe", "", {"albedo_color": Color(0.12, 0.25, 0.1), "roughness": 0.85})
	M["luce_calda"] = Forme.mat("lampada_casa", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.92, 0.75), "emission_enabled": true, "emission": Color(1.0, 0.85, 0.6), "emission_energy_multiplier": 1.5})
	M["paralume"] = Forme.mat("paralume", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "albedo_color": Color(0.95, 0.88, 0.72), "cull_mode": BaseMaterial3D.CULL_DISABLED, "emission_enabled": true, "emission": Color(1.0, 0.8, 0.55), "emission_energy_multiplier": 0.25})
	M["plastica_rossa"] = Forme.mat("plastica_rossa", "", {"albedo_color": Color(0.75, 0.1, 0.1), "roughness": 0.35})
	M["plastica_blu"] = Forme.mat("plastica_blu", "", {"albedo_color": Color(0.15, 0.35, 0.75), "roughness": 0.35})
	M["plastica_gialla"] = Forme.mat("plastica_gialla", "", {"albedo_color": Color(0.95, 0.78, 0.2), "roughness": 0.35})
	M["pelle_nera"] = Forme.mat("pelle_poltrona_gaming", "pelle", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(0.12, 0.12, 0.13)})
	M["poster1"] = Forme.mat("poster1", "quadro1", {})
	M["poster2"] = Forme.mat("poster2", "quadro2", {})
	M["quadro"] = Forme.mat("quadro_casa", "quadro_ristorante", {})
	M["quadro3"] = Forme.mat("quadro3_casa", "quadro3", {})
	M["schermo_pc"] = Forme.mat("schermo_pc", "schermo2", {"emission_enabled": true, "emission_texture": Forme.tex("schermo2_a.jpg"), "emission_energy_multiplier": 0.6})
	M["led_blu"] = Forme.mat("led_telefono", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.3, 0.65, 1.0), "emission_enabled": true, "emission": Color(0.3, 0.6, 1.0), "emission_energy_multiplier": 3.0})
	M["frutta_arancia"] = Forme.mat("arancia", "", {"albedo_color": Color(0.95, 0.5, 0.08), "roughness": 0.55})
	M["frutta_mela"] = Forme.mat("mela", "", {"albedo_color": Color(0.7, 0.08, 0.06), "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.5})
	# parquet di rovere vero (Poly Haven, CC0, vedi CREDITI_ASSET.md): se manca resta quello di prima
	var rv := Pub.mat_ph("oak_wood_planks", {"uv1_triplanar": true, "uv1_scale": Vector3(0.45, 0.45, 0.45), "albedo_color": Color(1.08, 1.02, 0.95)}, Pub.CC0)
	if rv != null:
		M["rovere"] = rv


# ------------------------------------------------------------ pianta per il gioco

# info: rects (collisioni), walls (muri che si abbassano), hides (nascondigli), phone, tv
static func build(root: Node3D, quality: int) -> Dictionary:
	materials()
	APPESI.clear()
	var info := {"rects": [], "walls": [], "hides": [], "lights": []}
	_floors(root)
	_outside(root)
	_walls(root, info)
	_living(root, info)
	_kitchen(root, info)
	_bedroom(root, info)
	_bathroom(root, info)
	_kid_room(root, info)
	_storage(root, info)
	_hall(root, info)
	_lights(root, info, quality)
	_attach_to_walls(root, info)
	return info


# ------------------------------------------------------------ contorni neri

# Bordini neri attorno a TUTTI gli oggetti della casa (stile fumetto), per staccarli dal pavimento e
# tra loro. E' un passaggio a schermo intero sulla camera: dove la profondita' salta (bordo di un
# oggetto davanti a un altro) o dove l'orientamento della superficie cambia di colpo (spigoli, base
# di un mobile sul pavimento) disegna una linea scura. Prende anche i personaggi e gli spigoli dei muri.
# Le texture (venature, piastrelle) non fanno linee: conta solo la forma. Spessore costante in pixel.
const CONTORNI_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform float px = 2.0;            // spessore (pixel a 720p; scala con la risoluzione)
uniform float depth_k = 0.045;     // salto di profondita' relativo che fa linea
uniform float normal_k = 0.72;     // sotto questo coseno tra normali vicine fa linea
uniform vec4 col : source_color = vec4(0.03, 0.02, 0.015, 0.6);     // bordino scuro ma non pieno: separa senza fare fumetto

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float lin(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 o = px * (VIEWPORT_SIZE.y / 720.0) / VIEWPORT_SIZE;
	float z = lin(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 n = texture(normal_tex, SCREEN_UV).xyz * 2.0 - 1.0;
	float e = 0.0;
	vec2 offs[4] = vec2[](vec2(o.x, 0.0), vec2(-o.x, 0.0), vec2(0.0, o.y), vec2(0.0, -o.y));
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + offs[i];
		float zn = lin(uv, INV_PROJECTION_MATRIX);
		// solo il lato piu' lontano dello spigolo diventa nero: la linea sta FUORI dall'oggetto davanti
		if (z - zn > depth_k * zn + 0.015) e = 1.0;
		vec3 nn = texture(normal_tex, uv).xyz * 2.0 - 1.0;
		if (dot(n, nn) < normal_k && abs(z - zn) < 0.5) e = max(e, 0.85);
	}
	if (z > 55.0) e = 0.0;
	ALBEDO = col.rgb;
	ALPHA = e * col.a;
}
"""


# da chiamare sulla camera del livello (mamma3d): aggiunge il passaggio dei contorni
static func contorni(cam: Camera3D) -> void:
	var sh := Shader.new()
	sh.code = CONTORNI_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0, -1.0)
	cam.add_child(mi)


# Quadri, orologi, specchi, pensili, piastrelle: le cose APPESE (registrate con _hang) diventano figlie
# del muro piu' vicino: quando il muro si abbassa per far vedere il giocatore, scendono con lui e non
# restano sospese in aria. I mobili appoggiati a terra (credenza, attaccapanni, piante) restano dove sono.
static func _attach_to_walls(root: Node3D, info: Dictionary) -> void:
	var walls: Array = info["walls"]
	for n in APPESI:
		var p: Vector3 = n.position
		var best: Dictionary = {}
		var best_d := T * 0.5 + 0.4     # le maniglie dei pensili sporgono di ~0.4 m dal muro
		for w in walls:
			var horiz: bool = w["horiz"]
			var d := absf((p.z if horiz else p.x) - float(w["c"]))
			var along := p.x if horiz else p.z
			if d < best_d and along >= float(w["a0"]) - 0.05 and along <= float(w["a1"]) + 0.05:
				best_d = d
				best = w
		if best.is_empty():
			push_warning("casa3d: oggetto appeso lontano dai muri " + str(p))
			continue
		var wn: Node3D = best["node"]
		root.remove_child(n)
		wn.add_child(n)
		n.position = p - wn.position
		n.set_meta("appeso", true)
	APPESI.clear()


# segna un oggetto come appeso al muro (vedi _attach_to_walls)
static func _hang(n: Node3D) -> Node3D:
	APPESI.append(n)
	return n


static func room_at(p: Vector2) -> String:
	for r in ROOMS:
		var rr: Rect2 = r[1]
		if rr.has_point(p):
			return r[0]
	return ""


# ostacolo: rettangolo sul pavimento (x, z, larghezza, profondita') con la sua altezza
static func _block(info: Dictionary, x0: float, z0: float, x1: float, z1: float, h: float) -> void:
	(info["rects"] as Array).append({"r": Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0)), "h": h})


# ------------------------------------------------------------ pavimenti ed esterno

static func _floors(root: Node3D) -> void:
	for r in ROOMS:
		var rr: Rect2 = r[1]
		var m: Material = M[r[2]]
		Forme.mi(root, Forme.box(rr.size.x, 0.04, rr.size.y), m, Vector3(rr.position.x + rr.size.x * 0.5, -0.02, rr.position.y + rr.size.y * 0.5), Vector3.ZERO, Vector3.ONE, false)


static func _outside(root: Node3D) -> void:
	# terrazzo tutto intorno (si vede solo ai bordi), siepe e qualche vaso
	Forme.mi(root, Forme.box(W + 16.0, 0.04, D + 16.0), M["esterno"], Vector3(W * 0.5, -0.07, D * 0.5), Vector3.ZERO, Vector3.ONE, false)
	for s in [[-1.4, D * 0.5, 0.6, D + 4.0], [W + 1.4, D * 0.5, 0.6, D + 4.0], [W * 0.5, -1.4, W + 3.4, 0.6], [W * 0.5, D + 1.6, W + 3.4, 0.6]]:
		Forme.mi(root, Forme.box(s[2], 0.9, s[3]), M["siepe"], Vector3(s[0], 0.4, s[1]))
	Sala._plant(root, Vector3(-0.7, -0.05, 2.0), 1.2, 41)
	Sala._plant(root, Vector3(W + 0.7, -0.05, 8.0), 1.3, 42)


# ------------------------------------------------------------ muri

# Ogni linea di muro e' un nodo che puo' abbassarsi (sprofonda nel pavimento lasciando lo zoccolo).
# Le linee sono spezzate alle porte e ai confini delle stanze: ogni pezzo prende la finitura
# della stanza che sta da quel lato (piastrelle in bagno, carta da parati in soggiorno...).
static func _walls(root: Node3D, info: Dictionary) -> void:
	# [orizzontale?, coordinata fissa, da, a, porte [[da, a]], esterno?]
	var lines := [
		[true, 0.0, 0.0, W, [], true, [[1.8, 3.0, 0.85, 2.15, true], [7.05, 7.55, 1.45, 2.05, false], [9.2, 10.2, 0.85, 2.15, false]]],
		[true, Z_NORD, 0.0, W, [[3.6, 4.5], [5.8, 6.6], [9.4, 10.3], [12.25, 13.15]], false],
		[true, Z_SUD, 0.0, X_ALCOVA, [[1.0, 2.2], [5.9, 7.5], [9.0, 10.2]], false],
		[true, D, 0.0, W, [], true],
		[false, 0.0, 0.0, D, [[Z_NORD + 0.15, Z_SUD - 0.15]], true, [[6.0, 7.0, 0.7, 2.2, true]]],
		[false, W, 0.0, D, [], true],
		[false, 5.0, 0.0, Z_NORD, [], false],
		[false, 8.0, 0.0, Z_NORD, [], false],
		[false, X_ALCOVA, 0.0, Z_NORD, [], false],
		[false, X_CUCINA, Z_SUD, D, [[7.5, 9.1]], false],
	]
	var breaks := [5.0, 8.0, X_ALCOVA, Z_NORD, Z_SUD]
	for ln in lines:
		var horiz: bool = ln[0]
		var fixed: float = ln[1]
		var a0: float = ln[2]
		var a1: float = ln[3]
		var doors: Array = ln[4]
		var wins: Array = ln[6] if ln.size() > 6 else []
		var node := Node3D.new()
		root.add_child(node)
		# il muro di casa davanti alla camera (sud) e' sempre abbassato
		var always_low: bool = horiz and fixed >= D - 0.01
		var entry := {"node": node, "horiz": horiz, "c": fixed, "a0": a0, "a1": a1, "cur": 0.0, "always": always_low}
		(info["walls"] as Array).append(entry)
		# pezzi pieni: tra le porte; tagli ai confini delle stanze
		var cuts: Array = [a0, a1]
		for dd in doors:
			cuts.append(dd[0])
			cuts.append(dd[1])
		for b in breaks:
			if b > a0 and b < a1:
				cuts.append(b)
		for wd in wins:
			cuts.append(wd[0])
			cuts.append(wd[1])
		cuts.sort()
		for i in cuts.size() - 1:
			var s0: float = cuts[i]
			var s1: float = cuts[i + 1]
			if s1 - s0 < 0.01:
				continue
			var mid := (s0 + s1) * 0.5
			var in_door := false
			for dd in doors:
				if mid > dd[0] and mid < dd[1]:
					in_door = true
			if in_door:
				_door_frame(node, horiz, fixed, s0, s1, ln[5])
				continue
			var win: Array = []
			for wd in wins:
				if mid > wd[0] and mid < wd[1]:
					win = wd
			if not win.is_empty():
				# sotto il davanzale e sopra la finestra c'e' muro; in mezzo il vetro
				_wall_piece(node, horiz, fixed, s0, s1, ln[5], 0.0, win[2])
				_wall_piece(node, horiz, fixed, s0, s1, ln[5], win[3], H)
				var wc := Vector3(mid, (win[2] + win[3]) * 0.5, fixed) if horiz else Vector3(fixed, (win[2] + win[3]) * 0.5, mid)
				_window(node, wc, horiz, s1 - s0, win[3] - win[2], win[4])
			else:
				_wall_piece(node, horiz, fixed, s0, s1, ln[5])
			if horiz:
				_block(info, s0, fixed - T * 0.5, s1, fixed + T * 0.5, H)
			else:
				_block(info, fixed - T * 0.5, s0, fixed + T * 0.5, s1, H)
		if always_low:
			node.position.y = -(H - STUB)
			entry["cur"] = 1.0


static func _wall_piece(node: Node3D, horiz: bool, fixed: float, s0: float, s1: float, outer: bool, ya: float = 0.0, yb: float = H) -> void:
	var length := s1 - s0
	var mid := (s0 + s1) * 0.5
	var hh := yb - ya
	var c := Vector3(mid, ya + hh * 0.5, fixed) if horiz else Vector3(fixed, ya + hh * 0.5, mid)
	var size := Vector3(length, hh, T) if horiz else Vector3(T, hh, length)
	Forme.mi(node, Forme.box(size.x, size.y, size.z), M["muro_nudo"], c)
	# finitura e battiscopa per ogni lato, secondo la stanza
	for sd in [-1.0, 1.0]:
		var side: float = sd
		var probe := Vector2(mid, fixed + side * 0.3) if horiz else Vector2(fixed + side * 0.3, mid)
		var room := room_at(probe)
		if room == "":
			continue
		var fin := "pittura"
		for r in ROOMS:
			if r[0] == room:
				fin = r[3]
		var off := side * (T * 0.5 + 0.004)
		var pc := Vector3(mid, ya + hh * 0.5, fixed + off) if horiz else Vector3(fixed + off, ya + hh * 0.5, mid)
		var ps := Vector3(length, hh, 0.006) if horiz else Vector3(0.006, hh, length)
		if fin == "piastrelle":
			# piastrelle fino a 2 m, sopra pittura
			var t0 := ya
			var t1 := minf(yb, 2.0)
			if t1 > t0:
				Forme.mi(node, Forme.box(ps.x, t1 - t0, ps.z), M["piastrelle"], Vector3(pc.x, (t0 + t1) * 0.5, pc.z), Vector3.ZERO, Vector3.ONE, false)
			var p0 := maxf(ya, 2.0)
			if yb > p0:
				Forme.mi(node, Forme.box(ps.x, yb - p0, ps.z), M["pittura"], Vector3(pc.x, (p0 + yb) * 0.5, pc.z), Vector3.ZERO, Vector3.ONE, false)
			continue
		Forme.mi(node, Forme.box(ps.x, ps.y, ps.z), M[fin], pc, Vector3.ZERO, Vector3.ONE, false)
		if ya > 0.0:
			continue
		var bc := Vector3(mid, 0.045, fixed + side * (T * 0.5 + 0.012)) if horiz else Vector3(fixed + side * (T * 0.5 + 0.012), 0.045, mid)
		var bs := Vector3(length, 0.09, 0.016) if horiz else Vector3(0.016, 0.09, length)
		Forme.mi(node, Forme.box(bs.x, bs.y, bs.z), M["battiscopa"], bc, Vector3.ZERO, Vector3.ONE, false)


# vano porta senza anta: architrave sopra e stipiti di legno
static func _door_frame(node: Node3D, horiz: bool, fixed: float, s0: float, s1: float, outer: bool) -> void:
	var dh := 2.15
	var length := s1 - s0
	var mid := (s0 + s1) * 0.5
	if outer:
		# porta d'ingresso (chiusa): anta blindata in legno con la maniglia d'ottone
		var c := Vector3(fixed, dh * 0.5, mid)
		Forme.mi(node, Forme.box(0.07, dh, length), M["porta"], c)
		Forme.mi(node, Forme.sphere(0.03, 12), M["ottone"], c + Vector3(0.06, -0.05, length * 0.36))
		Forme.mi(node, Forme.box(0.01, 0.9, length * 0.7), M["noce"], c + Vector3(0.04, 0.3, 0.0), Vector3.ZERO, Vector3.ONE, false)
	var lc := Vector3(mid, dh + (H - dh) * 0.5, fixed) if horiz else Vector3(fixed, dh + (H - dh) * 0.5, mid)
	var ls := Vector3(length, H - dh, T) if horiz else Vector3(T, H - dh, length)
	Forme.mi(node, Forme.box(ls.x, ls.y, ls.z), M["muro_nudo"], lc)
	# CORNICE DELLA PORTA ben visibile: stipiti e traverso in legno scuro, larghi, che sporgono dal muro.
	# Gli stipiti hanno anche un pezzo basso FISSO (non scende col muro): quando il muro si abbassa
	# per far vedere il giocatore, la porta resta segnata da due pilastrini scuri e dalla soglia.
	var cw := 0.12
	var fixed_root := node.get_parent() as Node3D
	for e in [s0, s1]:
		var ed: float = e
		var sc := Vector3(ed, dh * 0.5, fixed) if horiz else Vector3(fixed, dh * 0.5, ed)
		var ss := Vector3(cw, dh, T + 0.08) if horiz else Vector3(T + 0.08, dh, cw)
		Forme.mi(node, Forme.box(ss.x, ss.y, ss.z), M["stipite"], sc)
		if not outer and fixed_root != null:
			var ph := STUB + 0.04
			var pc := Vector3(ed, ph * 0.5, fixed) if horiz else Vector3(fixed, ph * 0.5, ed)
			Forme.mi(fixed_root, Forme.box(ss.x + 0.006, ph, ss.z + 0.006), M["stipite"], pc)
	var tc := Vector3(mid, dh + 0.05, fixed) if horiz else Vector3(fixed, dh + 0.05, mid)
	var ts := Vector3(length + cw, 0.1, T + 0.08) if horiz else Vector3(T + 0.08, 0.1, length + cw)
	Forme.mi(node, Forme.box(ts.x, ts.y, ts.z), M["stipite"], tc)
	# soglia scura sul pavimento: si capisce subito dove si passa
	if not outer and fixed_root != null:
		var gc := Vector3(mid, 0.008, fixed) if horiz else Vector3(fixed, 0.008, mid)
		var gs := Vector3(length - cw * 0.5, 0.016, T + 0.22) if horiz else Vector3(T + 0.22, 0.016, length - cw * 0.5)
		Forme.mi(fixed_root, Forme.box(gs.x, gs.y, gs.z), M["soglia"], gc, Vector3.ZERO, Vector3.ONE, false)


# finestra su un muro esterno: vetro, telaio, davanzale, panorama dietro
static func _window(root: Node3D, c: Vector3, along_x: bool, w: float, h: float, curtains: bool) -> void:
	# il lato interno e' +Z per i muri a nord, +X per quello a ovest
	var rot := Vector3(0, 0, 0) if along_x else Vector3(0, 90, 0)
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees = rot
	root.add_child(n)
	var inward := 1.0
	Forme.mi(n, Forme.quad(w * 1.6, h * 1.4), M["citta"], Vector3(0, 0.1, -0.5), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.quad(w, h), M["vetro_finestra"], Vector3(0, 0, 0.0), Vector3.ZERO, Vector3.ONE, false)
	var f := 0.06
	for y in [-h * 0.5 - f * 0.5, h * 0.5 + f * 0.5]:
		Forme.mi(n, Forme.box(w + 2 * f, f, T + 0.04), M["laccato"], Vector3(0, y, 0))
	for x in [-w * 0.5 - f * 0.5, w * 0.5 + f * 0.5, 0.0]:
		Forme.mi(n, Forme.box(f if x != 0.0 else 0.04, h, T + 0.03), M["laccato"], Vector3(x, 0, 0))
	Forme.mi(n, Forme.box(w + 0.3, 0.04, 0.22), M["noce"], Vector3(0, -h * 0.5 - 0.06, inward * 0.1))
	if curtains:
		for s in [-1.0, 1.0]:
			var sd: float = s
			var prof := Forme.pts([[0.0, 0.0], [0.16, 0.0], [0.14, 0.6], [0.12, 1.6], [0.11, 2.25], [0.0, 2.26]])
			Forme.mi(n, Forme.lathe("tenda_casa", prof, 24, 0.0, 0.12, 9), M["tenda"], Vector3(sd * (w * 0.5 + 0.12), -c.y, 0.18), Vector3.ZERO, Vector3(1.0, 1.0, 0.45))
		Forme.mi(n, Forme.cyl(0.012, 0.012, w + 0.8), M["ottone"], Vector3(0, 2.3 - c.y, 0.2), Vector3(0, 0, 90))


# ------------------------------------------------------------ soggiorno

static func _living(root: Node3D, info: Dictionary) -> void:
	# tappeto persiano sotto divano e tavolino
	Forme.mi(root, Forme.box(2.4, 0.012, 3.0), M["tappeto"], Vector3(2.3, 0.006, 8.2), Vector3(0, 90, 0), Vector3.ONE, false)
	# divano a tre posti girato verso la TV (muro ovest)
	_sofa(root, Vector3(3.15, 0, 8.2), 90.0, 2.2)
	_block(info, 2.7, 7.08, 3.6, 9.32, 0.85)
	# tavolino basso di noce con il piano di vetro, telecomando e rivista
	var tb := Vector3(1.75, 0, 8.2)
	Forme.mi(root, Forme.box(0.5, 0.03, 0.95), M["noce"], tb + Vector3(0, 0.4, 0))
	Forme.mi(root, Forme.box(0.46, 0.012, 0.9), M["vetro"], tb + Vector3(0, 0.42, 0), Vector3.ZERO, Vector3.ONE, false)
	for lx in [-0.21, 0.21]:
		for lz in [-0.43, 0.43]:
			Forme.mi(root, Forme.box(0.035, 0.4, 0.035), M["noce"], tb + Vector3(lx, 0.2, lz))
	Forme.mi(root, Forme.box(0.46, 0.02, 0.9), M["noce"], tb + Vector3(0, 0.1, 0))
	Forme.mi(root, Forme.box(0.05, 0.02, 0.17), M["nero_opaco"], tb + Vector3(0.08, 0.437, -0.2), Vector3(0, 12, 0))
	Forme.mi(root, Forme.box(0.21, 0.008, 0.28), Forme.mat("rivista", "copriletto", {}), tb + Vector3(-0.05, 0.43, 0.18), Vector3(0, -8, 0))
	_block(info, 1.5, 7.72, 2.0, 8.68, 0.45)
	# mobile TV basso e televisore sul muro ovest
	var tv := Vector3(0.3, 0, 8.2)
	Forme.mi(root, Forme.box(0.45, 0.5, 1.8), M["rovere_mobile"], tv + Vector3(0, 0.25, 0))
	for k in 3:
		Forme.mi(root, Forme.box(0.01, 0.4, 0.56), M["laccato"], tv + Vector3(0.23, 0.26, -0.6 + k * 0.6), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.06, 0.04, 0.3), M["nero_lucido"], tv + Vector3(0, 0.52, 0))
	Forme.mi(root, Forme.box(0.04, 0.3, 0.06), M["nero_lucido"], tv + Vector3(0, 0.67, 0))
	Forme.mi(root, Forme.box(0.05, 0.72, 1.24), M["nero_lucido"], tv + Vector3(0, 1.12, 0))
	var scr := Forme.mi(root, Forme.quad(1.18, 0.66), M["tv"], tv + Vector3(0.027, 1.12, 0), Vector3(0, 90, 0), Vector3.ONE, false)
	info["tv"] = scr
	var tvl := OmniLight3D.new()
	tvl.position = tv + Vector3(0.5, 1.1, 0)
	Forme.put(tvl, {"light_color": Color(0.5, 0.65, 1.0), "light_energy": 0.35, "omni_range": 2.5, "shadow_enabled": false})
	root.add_child(tvl)
	info["tv_light"] = tvl
	Forme.mi(root, Forme.cyl(0.07, 0.09, 0.22, 16), M["porcellana"], tv + Vector3(0, 0.61, 0.72))
	_block(info, 0.06, 7.3, 0.53, 9.1, 1.5)
	# poltrona di velluto e lampada da terra
	_armchair(root, Vector3(2.2, 0, 10.2), 135.0)
	_block(info, 1.8, 9.8, 2.6, 10.6, 0.8)
	_floor_lamp(root, info, Vector3(1.2, 0, 10.5))
	_block(info, 1.05, 10.35, 1.35, 10.65, 1.6)
	# credenza con il servizio buono (muro nord del soggiorno)
	_credenza(root, Vector3(3.9, 0, Z_SUD + 0.3))
	_block(info, 2.95, Z_SUD + 0.06, 4.85, Z_SUD + 0.56, 1.8)
	# finestra con le tende sul muro ovest (dietro la tenda ci si nasconde... ma i piedi si vedono)
	_hide(info, "tenda", Vector2(0.55, 6.5), Vector2(0.28, 6.5), "dietro la tenda", false)
	# piante, quadri, cuscino sul pavimento
	Sala._plant(root, Vector3(7.5, 0, 10.5), 1.1, 7)
	_block(info, 7.25, 10.25, 7.75, 10.75, 1.4)
	Sala._plant(root, Vector3(0.45, 0, 10.55), 0.8, 8)
	_block(info, 0.25, 10.35, 0.65, 10.75, 1.0)
	_picture_on(root, Vector3(4.0, 1.75, Z_SUD + 0.075), 0.0, M["quadro"], Vector2(0.8, 0.6))


static func _sofa(root: Node3D, p: Vector3, rot: float, length: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot
	root.add_child(n)
	# divano vero (Poly Haven, CC0): portato alla lunghezza del posto, se manca resta quello fatto a mano
	var vero := Pub.modello("sofa_02", Pub.CC0)
	if vero != null:
		var bb := Pub.misura(vero)
		var k := length * 0.95 / bb.size.x
		vero.scale = Vector3.ONE * k
		vero.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * k
		n.add_child(vero)
		return
	var m: Material = M["divano"]
	var d := 0.9
	Forme.mi(n, Forme.box(length, 0.22, d), m, Vector3(0, 0.2, 0))
	var seats := 3
	var sw := (length - 0.3) / float(seats)
	for i in seats:
		var x := -length * 0.5 + 0.15 + sw * (float(i) + 0.5)
		# cuscini della seduta, un po' gonfi
		Forme.mi(n, Forme.box(sw - 0.02, 0.14, d - 0.26), m, Vector3(x, 0.38, 0.09), Vector3(0, 0, 0), Vector3.ONE)
		Forme.mi(n, Forme.sphere(1.0, 16), m, Vector3(x, 0.43, 0.09), Vector3.ZERO, Vector3(sw * 0.48, 0.045, (d - 0.28) * 0.5))
		# cuscini dello schienale inclinati
		Forme.mi(n, Forme.box(sw - 0.04, 0.42, 0.18), m, Vector3(x, 0.64, -d * 0.5 + 0.2), Vector3(-10, 0, 0))
	Forme.mi(n, Forme.box(length, 0.52, 0.16), m, Vector3(0, 0.55, -d * 0.5 + 0.08))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(n, Forme.box(0.16, 0.42, d), m, Vector3(sd * (length * 0.5 - 0.08), 0.42, 0))
		Forme.mi(n, Forme.cyl(0.085, 0.085, d, 20), m, Vector3(sd * (length * 0.5 - 0.08), 0.63, 0), Vector3(90, 0, 0))
		for lz in [-0.35, 0.35]:
			Forme.mi(n, Forme.cyl(0.02, 0.015, 0.09, 10), M["noce"], Vector3(sd * (length * 0.5 - 0.1), 0.045, lz))
	# un cuscino decorativo e il plaid
	Forme.mi(n, Forme.sphere(1.0, 16), Forme.mat("cuscino_senape", "velluto", {"albedo_color": Color(0.8, 0.55, 0.15), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)}), Vector3(-length * 0.5 + 0.35, 0.58, -0.12), Vector3(-15, 20, 0), Vector3(0.2, 0.2, 0.07))
	Forme.mi(n, Forme.box(0.6, 0.03, 0.75), M["vichy"], Vector3(length * 0.5 - 0.45, 0.47, 0.08), Vector3(0, 8, 2))


static func _armchair(root: Node3D, p: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot
	root.add_child(n)
	var m: Material = M["poltrona"]
	Forme.mi(n, Forme.box(0.75, 0.26, 0.75), m, Vector3(0, 0.25, 0))
	Forme.mi(n, Forme.box(0.5, 0.12, 0.55), m, Vector3(0, 0.43, 0.06))
	Forme.mi(n, Forme.box(0.75, 0.55, 0.16), m, Vector3(0, 0.62, -0.3), Vector3(-8, 0, 0))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(n, Forme.box(0.13, 0.28, 0.72), m, Vector3(sd * 0.31, 0.5, 0))
		Forme.mi(n, Forme.cyl(0.07, 0.07, 0.72, 16), m, Vector3(sd * 0.31, 0.64, 0), Vector3(90, 0, 0))
	for lx in [-0.3, 0.3]:
		for lz in [-0.3, 0.3]:
			Forme.mi(n, Forme.cyl(0.02, 0.014, 0.12, 8), M["noce"], Vector3(lx, 0.06, lz))


static func _floor_lamp(root: Node3D, info: Dictionary, p: Vector3) -> void:
	Forme.mi(root, Forme.cyl(0.14, 0.15, 0.03, 24), M["ottone"], p + Vector3(0, 0.015, 0))
	Forme.mi(root, Forme.cyl(0.012, 0.012, 1.5, 10), M["ottone"], p + Vector3(0, 0.76, 0))
	Forme.mi(root, Forme.lathe("paralume_terra", Forme.pts([[0.24, 0.0], [0.15, 0.3], [0.0, 0.3]]), 28), M["paralume"], p + Vector3(0, 1.38, 0), Vector3.ZERO, Vector3.ONE, false)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 1.45, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.8, 0.55), "light_energy": 0.6, "omni_range": 3.0, "shadow_enabled": false})
	root.add_child(l)


static func _credenza(root: Node3D, p: Vector3) -> void:
	# mobile basso con vetrina sopra: dentro i piatti del servizio buono
	Forme.mi(root, Forme.box(1.9, 0.85, 0.48), M["noce"], p + Vector3(0, 0.425, 0))
	for k in 4:
		Forme.mi(root, Forme.box(0.44, 0.7, 0.01), M["noce"], p + Vector3(-0.71 + k * 0.475, 0.42, 0.245), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.sphere(0.014, 8), M["ottone"], p + Vector3(-0.53 + k * 0.475, 0.5, 0.255), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(1.8, 0.95, 0.32), M["noce"], p + Vector3(0, 1.33, -0.07))
	Forme.mi(root, Forme.box(1.7, 0.85, 0.01), M["vetro"], p + Vector3(0, 1.33, 0.095), Vector3.ZERO, Vector3.ONE, false)
	for row in 2:
		Forme.mi(root, Forme.box(1.7, 0.02, 0.28), M["vetro"], p + Vector3(0, 1.12 + row * 0.38, -0.07), Vector3.ZERO, Vector3.ONE, false)
		for k in 6:
			var pc := p + Vector3(-0.7 + k * 0.28, 1.27 + row * 0.38, -0.12)
			Forme.mi(root, Forme.cyl(0.11, 0.11, 0.012, 24), M["porcellana"], pc, Vector3(80, 0, 0), Vector3.ONE, false)
			Forme.mi(root, Forme.cyl(0.08, 0.08, 0.014, 24), Forme.mat("bordo_oro_piatto", "", {"albedo_color": Color(0.85, 0.66, 0.3), "metallic": 1.0, "roughness": 0.3}), pc + Vector3(0, 0, 0.006), Vector3(80, 0, 0), Vector3.ONE, false)
	Forme.mi(root, Forme.lathe("vaso_cristallo", Forme.pts([[0.0, 0.0], [0.06, 0.0], [0.09, 0.1], [0.05, 0.25], [0.07, 0.3], [0.0, 0.3]]), 20), M["vetro"], p + Vector3(0.6, 0.85, 0.05))
	Forme.mi(root, Forme.box(0.18, 0.24, 0.03), M["ottone"], p + Vector3(-0.55, 0.97, 0.05), Vector3(-10, 0, 0))
	Forme.mi(root, Forme.box(0.14, 0.19, 0.01), Forme.mat("foto_famiglia", "quadro2", {}), p + Vector3(-0.55, 0.97, 0.068), Vector3(-10, 0, 0), Vector3.ONE, false)


static func _picture_on(root: Node3D, c: Vector3, rot_y: float, m: Material, size: Vector2) -> void:
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees.y = rot_y
	root.add_child(n)
	_hang(n)
	Forme.mi(n, Forme.box(size.x + 0.08, size.y + 0.08, 0.03), M["noce"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.quad(size.x, size.y), m, Vector3(0, 0, 0.017), Vector3.ZERO, Vector3.ONE, false)


# ------------------------------------------------------------ cucina

static func _kitchen(root: Node3D, info: Dictionary) -> void:
	# cucina lineare sul muro est: basi, piano, lavello, fornelli, pensili, piastrelle diamantate
	var x := W - 0.31
	var z0 := 6.0
	var z1 := 10.6
	var len_k := z1 - z0
	var zc := (z0 + z1) * 0.5
	Forme.mi(root, Forme.box(0.6, 0.86, len_k), M["laccato_verde"], Vector3(x, 0.43, zc))
	Forme.mi(root, Forme.box(0.58, 0.08, len_k - 0.02), M["nero_opaco"], Vector3(x + 0.03, 0.04, zc), Vector3.ZERO, Vector3.ONE, false)
	var nd := int(len_k / 0.6)
	for k in nd:
		var zz := z0 + 0.3 + float(k) * (len_k / float(nd))
		Forme.mi(root, Forme.box(0.012, 0.7, len_k / float(nd) - 0.02), M["laccato_verde"], Vector3(x - 0.305, 0.47, zz), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.box(0.02, 0.016, 0.14), M["inox"], Vector3(x - 0.32, 0.78, zz), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.64, 0.04, len_k + 0.02), Forme.mat("piano_cucina", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5), "albedo_color": Color(0.55, 0.52, 0.5), "roughness": 0.25}), Vector3(x - 0.02, 0.88, zc))
	_hang(Forme.mi(root, Forme.box(0.02, 0.62, len_k), M["subway"], Vector3(W - T * 0.5 - 0.012, 1.21, zc), Vector3.ZERO, Vector3.ONE, false))
	# lavello in acciaio con il rubinetto, piatti da lavare
	var sk := Vector3(x - 0.02, 0.9, 7.2)
	Forme.mi(root, Forme.box(0.46, 0.01, 0.75), M["inox"], sk, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.4, 0.012, 0.36), M["nero_opaco"], sk + Vector3(0, 0.004, -0.17), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.015, 0.015, 0.3, 10), M["inox"], sk + Vector3(0.18, 0.15, -0.17))
	Forme.mi(root, Forme.cyl(0.012, 0.012, 0.2, 10), M["inox"], sk + Vector3(0.09, 0.3, -0.17), Vector3(0, 0, 90))
	for k in 3:
		Forme.mi(root, Forme.cyl(0.11, 0.11, 0.012, 24), M["porcellana"], sk + Vector3(-0.02, 0.05 + k * 0.014, 0.2), Vector3.ZERO, Vector3.ONE, false)
	# fornelli a gas con la moka e la pentola del sugo
	var st := Vector3(x - 0.02, 0.905, 8.9)
	Forme.mi(root, Forme.box(0.52, 0.012, 0.6), M["inox"], st, Vector3.ZERO, Vector3.ONE, false)
	for bx in [-0.12, 0.12]:
		for bz in [-0.15, 0.15]:
			Forme.mi(root, Forme.cyl(0.06, 0.06, 0.02, 16), M["nero_opaco"], st + Vector3(bx, 0.015, bz), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.13, 0.13, 0.2, 24), M["inox"], st + Vector3(0.1, 0.12, -0.14))
	Forme.mi(root, Forme.cyl(0.125, 0.125, 0.012, 24), Sala.M["sugo"], st + Vector3(0.1, 0.21, -0.14), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.lathe("moka", Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.04, 0.08], [0.05, 0.16], [0.03, 0.2], [0.0, 0.2]]), 8), M["inox"], st + Vector3(-0.12, 0.02, 0.15))
	# pensili
	_hang(Forme.mi(root, Forme.box(0.35, 0.7, len_k), M["laccato"], Vector3(W - 0.24, 1.9, zc)))
	for k in nd:
		var zz := z0 + 0.3 + float(k) * (len_k / float(nd))
		_hang(Forme.mi(root, Forme.box(0.02, 0.012, 0.14), M["inox"], Vector3(W - 0.42, 1.62, zz), Vector3.ZERO, Vector3.ONE, false))
	_block(info, W - 0.65, z0, W, z1, 0.9)
	# frigorifero alto nell'alcova accanto alla porta del ripostiglio
	var fr := Vector3(W - 0.4, 0, Z_NORD + 0.45)
	Forme.mi(root, Forme.box(0.68, 1.95, 0.7), M["laccato"], fr + Vector3(0, 0.975, 0))
	Forme.mi(root, Forme.box(0.01, 0.01, 0.62), M["nero_opaco"], fr + Vector3(-0.345, 1.25, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.03, 0.5, 0.03), M["inox"], fr + Vector3(-0.36, 1.55, 0.27))
	Forme.mi(root, Forme.box(0.03, 0.35, 0.03), M["inox"], fr + Vector3(-0.36, 0.95, 0.27))
	# calamite e il disegno di quando eri piccolo
	Forme.mi(root, Forme.quad(0.2, 0.26), Forme.mat("disegno_bimbo", "quadro3", {}), fr + Vector3(-0.347, 1.5, -0.1), Vector3(0, -90, 0), Vector3.ONE, false)
	for k in 4:
		var mm: Material = [M["plastica_rossa"], M["plastica_blu"], M["plastica_gialla"], M["frutta_arancia"]][k]
		Forme.mi(root, Forme.cyl(0.018, 0.018, 0.012, 12), mm, fr + Vector3(-0.35, 1.7 - k * 0.11, 0.05 + (k % 2) * 0.12), Vector3(0, 0, 90), Vector3.ONE, false)
	_block(info, W - 0.76, Z_NORD + 0.08, W, Z_NORD + 0.82, 2.0)
	# tavolo da pranzo con la tovaglia a quadretti, sedie e il cesto della frutta (ci si nasconde sotto)
	var tbl := Vector3(10.8, 0, 8.3)
	for lx in [-0.72, 0.72]:
		for lz in [-0.38, 0.38]:
			Forme.mi(root, Forme.box(0.05, 0.74, 0.05), M["rovere_mobile"], tbl + Vector3(lx, 0.37, lz))
	Forme.mi(root, Forme.box(1.6, 0.04, 0.9), M["rovere_mobile"], tbl + Vector3(0, 0.76, 0))
	Forme.mi(root, Sala._cloth_mesh(0.62, 0.45, 0.45, 5), M["vichy"], tbl + Vector3(0, 0.785, 0), Vector3.ZERO, Vector3(1.45, 1.0, 0.82))
	Forme.mi(root, Forme.lathe("cesto_frutta", Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.15, 0.08], [0.16, 0.09], [0.0, 0.09]]), 24), Sala.M["vimini"], tbl + Vector3(0, 0.79, 0))
	for k in 5:
		var a := float(k) * TAU / 5.0
		var fm: Material = M["frutta_arancia"] if k % 2 == 0 else M["frutta_mela"]
		Forme.mi(root, Forme.sphere(0.04, 12), fm, tbl + Vector3(cos(a) * 0.07, 0.86 + (0.02 if k == 4 else 0.0), sin(a) * 0.07))
	for cfg in [[Vector3(-0.35, 0, -0.62), 0.0], [Vector3(0.35, 0, -0.62), 0.0], [Vector3(-0.35, 0, 0.62), 180.0], [Vector3(0.35, 0, 0.62), 180.0], [Vector3(-1.05, 0, 0), 90.0]]:
		_kitchen_chair(root, tbl + cfg[0], cfg[1])
	_block(info, 10.0, 7.85, 11.6, 8.75, 0.78)
	_block(info, 9.55, 8.05, 9.95, 8.55, 0.9)
	_hide(info, "tavolo", Vector2(10.8, 9.25), Vector2(10.8, 8.3), "sotto il tavolo", false)
	# orologio da cucina e calendario
	_hang(Forme.mi(root, Forme.cyl(0.16, 0.16, 0.03, 32), M["laccato"], Vector3(X_CUCINA + 0.08, 1.95, 9.8), Vector3(0, 0, 90)))
	_hang(Forme.mi(root, Forme.cyl(0.14, 0.14, 0.01, 32), Forme.mat("quadrante_cucina", "orologio", {}), Vector3(X_CUCINA + 0.1, 1.95, 9.8), Vector3(0, 0, -90), Vector3.ONE, false))
	_picture_on(root, Vector3(X_CUCINA + 0.075, 1.5, 6.6), 90.0, Forme.mat("calendario", "menu", {}), Vector2(0.3, 0.45))
	Sala._plant(root, Vector3(8.45, 0, 10.55), 0.75, 9)
	_block(info, 8.25, 10.35, 8.65, 10.75, 1.0)


static func _kitchen_chair(root: Node3D, p: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot
	root.add_child(n)
	var wd: Material = M["rovere_mobile"]
	Forme.mi(n, Forme.box(0.42, 0.04, 0.4), wd, Vector3(0, 0.46, 0))
	Forme.mi(n, Forme.box(0.36, 0.03, 0.34), Forme.mat("cuscino_sedia", "vichy", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)}), Vector3(0, 0.495, 0.01), Vector3.ZERO, Vector3.ONE, false)
	for lx in [-0.18, 0.18]:
		Forme.mi(n, Forme.box(0.035, 0.46, 0.035), wd, Vector3(lx, 0.23, 0.17))
		Forme.mi(n, Forme.box(0.035, 0.92, 0.035), wd, Vector3(lx, 0.46, -0.18))
	for k in 3:
		Forme.mi(n, Forme.box(0.36, 0.04, 0.02), wd, Vector3(0, 0.66 + k * 0.1, -0.18))


# ------------------------------------------------------------ camera dei genitori

static func _bedroom(root: Node3D, info: Dictionary) -> void:
	# letto matrimoniale con la testiera imbottita, copriletto a fiori e cuscini
	var b := Vector3(2.4, 0, 1.15)
	Forme.mi(root, Forme.box(1.7, 0.3, 2.0), M["noce"], b + Vector3(0, 0.2, 0))
	Forme.mi(root, Forme.box(1.62, 0.2, 1.94), M["cuscino"], b + Vector3(0, 0.45, 0.0))
	Forme.mi(root, Sala._cloth_mesh(0.5, 0.25, 0.25, 11), M["copriletto"], b + Vector3(0, 0.55, 0.18), Vector3.ZERO, Vector3(1.7, 1.0, 1.65))
	for s in [-0.42, 0.42]:
		Forme.mi(root, Forme.sphere(1.0, 20), M["cuscino"], b + Vector3(s, 0.62, -0.75), Vector3(-20, 0, 0), Vector3(0.33, 0.07, 0.17))
	Forme.mi(root, Forme.box(1.8, 1.05, 0.08), M["velluto"], b + Vector3(0, 0.53, -1.03))
	Forme.mi(root, Forme.cyl(0.05, 0.05, 1.8, 16), M["velluto"], b + Vector3(0, 1.05, -1.03), Vector3(0, 0, 90))
	_block(info, 1.5, 0.06, 3.3, 2.15, 0.6)
	# comodini con le abat-jour: in quello della mamma c'e' il TUO telefono (confiscato)
	for s in [-1.0, 1.0]:
		var sd: float = s
		var c := b + Vector3(sd * 1.15, 0, -0.75)
		Forme.mi(root, Forme.box(0.45, 0.5, 0.4), M["noce"], c + Vector3(0, 0.25, 0))
		Forme.mi(root, Forme.box(0.41, 0.16, 0.01), M["noce"], c + Vector3(0, 0.38, 0.2), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.sphere(0.012, 8), M["ottone"], c + Vector3(0, 0.38, 0.21), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.lathe("base_abatjour", Forme.pts([[0.0, 0.0], [0.07, 0.0], [0.08, 0.06], [0.05, 0.2], [0.02, 0.28], [0.0, 0.28]]), 20), M["porcellana"], c + Vector3(0, 0.5, -0.05))
		Forme.mi(root, Forme.lathe("paralume_abatjour", Forme.pts([[0.14, 0.0], [0.1, 0.18], [0.0, 0.18]]), 24), M["paralume"], c + Vector3(0, 0.74, -0.05), Vector3.ZERO, Vector3.ONE, false)
		_block(info, c.x - 0.23, c.z - 0.2, c.x + 0.23, c.z + 0.2, 0.95)
	var ns := b + Vector3(-1.15, 0, -0.75)
	# rosario e occhiali sul comodino della mamma, il LED del telefono che lampeggia dal cassetto
	Forme.mi(root, Forme.cyl(0.04, 0.04, 0.004, 16), M["legno_scuro"], ns + Vector3(0.12, 0.505, 0.08), Vector3.ZERO, Vector3.ONE, false)
	var led := Forme.mi(root, Forme.box(0.06, 0.006, 0.006), M["led_blu"], ns + Vector3(0.0, 0.305, 0.205), Vector3.ZERO, Vector3.ONE, false)
	var ledl := OmniLight3D.new()
	ledl.position = ns + Vector3(0, 0.32, 0.3)
	Forme.put(ledl, {"light_color": Color(0.3, 0.6, 1.0), "light_energy": 0.0, "omni_range": 0.7, "shadow_enabled": false})
	root.add_child(ledl)
	info["phone"] = {"pos": Vector2(ns.x + 0.05, ns.z + 0.62), "led": led, "light": ledl, "taken": false}
	# armadio a quattro ante sul muro ovest (ci si nasconde dentro)
	var wr := Vector3(0.36, 0, 3.0)
	Forme.mi(root, Forme.box(0.62, 2.3, 2.0), M["noce"], wr + Vector3(0, 1.15, 0))
	for k in 4:
		Forme.mi(root, Forme.box(0.01, 2.1, 0.47), M["noce"], wr + Vector3(0.315, 1.13, -0.74 + k * 0.495), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.box(0.02, 0.22, 0.02), M["ottone"], wr + Vector3(0.33, 1.15, -0.53 + k * 0.495 - (0.0 if k % 2 == 0 else 0.42)), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.4, 0.3, 0.5), Forme.mat("scatola_scarpe", "", {"albedo_color": Color(0.78, 0.62, 0.45), "roughness": 0.8}), wr + Vector3(0, 2.45, 0.4))
	_block(info, 0.06, 2.0, 0.68, 4.0, 2.3)
	_hide(info, "armadio", Vector2(1.0, 3.0), Vector2(0.36, 3.0), "nell'armadio", false)
	# cassettiera con lo specchio e il santino, sedia con i vestiti
	var dr := Vector3(4.55, 0, 2.3)
	Forme.mi(root, Forme.box(0.5, 0.85, 1.1), M["noce"], dr + Vector3(0, 0.425, 0))
	for k in 3:
		Forme.mi(root, Forme.box(0.01, 0.22, 1.02), M["noce"], dr + Vector3(-0.255, 0.18 + k * 0.25, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.03, 0.8, 0.6), M["noce"], dr + Vector3(0.18, 1.3, 0))
	Forme.mi(root, Forme.box(0.01, 0.7, 0.5), M["specchio"], dr + Vector3(0.16, 1.3, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.035, 0.04, 0.12, 12), Forme.mat("profumo", "", {"albedo_color": Color(0.9, 0.7, 0.8, 0.6), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05}), dr + Vector3(-0.05, 0.91, 0.3))
	_block(info, 4.28, 1.73, 4.88, 2.87, 1.7)
	_picture_on(root, Vector3(2.4, 1.85, 0.075), 0.0, M["quadro3"], Vector2(0.5, 0.65))


# ------------------------------------------------------------ bagno

static func _bathroom(root: Node3D, info: Dictionary) -> void:
	# vasca con la tenda della doccia (ci si nasconde dietro)
	var v := Vector3(5.9, 0, 0.45)
	Forme.mi(root, Forme.box(1.6, 0.55, 0.72), M["ceramica"], v + Vector3(0, 0.275, 0))
	Forme.mi(root, Forme.box(1.45, 0.06, 0.58), Forme.mat("vasca_dentro", "", {"albedo_color": Color(0.85, 0.88, 0.9), "roughness": 0.08}), v + Vector3(0, 0.53, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.012, 0.012, 1.6, 8), M["inox"], v + Vector3(0, 2.0, 0.36), Vector3(0, 0, 90))
	var curtain := Forme.lathe("tenda_doccia", Forme.pts([[0.0, 0.0], [0.4, 0.0], [0.38, 1.4], [0.36, 1.45], [0.0, 1.46]]), 28, 0.0, 0.05, 14)
	Forme.mi(root, curtain, M["tenda_doccia"], v + Vector3(-0.35, 0.55, 0.36), Vector3.ZERO, Vector3(1.0, 1.0, 0.12))
	Forme.mi(root, Forme.cyl(0.03, 0.03, 0.08, 12), M["inox"], v + Vector3(0.7, 1.9, -0.3), Vector3(30, 0, 0))
	_block(info, 5.1, 0.06, 6.7, 0.84, 0.6)
	_hide(info, "doccia", Vector2(5.9, 1.25), Vector2(5.9, 0.45), "dietro la tenda della doccia", false)
	# water e bidet (siamo in Italia), lavabo con lo specchio
	for k in 2:
		var p := Vector3(7.62, 0, 1.4 + k * 0.7)
		Forme.mi(root, Forme.lathe("sanitario", Forme.pts([[0.0, 0.0], [0.14, 0.0], [0.17, 0.2], [0.2, 0.38], [0.18, 0.4], [0.0, 0.4]]), 24), M["ceramica"], p, Vector3.ZERO, Vector3(1.0, 1.0, 1.3))
		if k == 0:
			Forme.mi(root, Forme.box(0.18, 0.42, 0.4), M["ceramica"], p + Vector3(0.14, 0.6, 0))
			Forme.mi(root, Forme.cyl(0.2, 0.2, 0.03, 24), M["laccato"], p + Vector3(-0.02, 0.42, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.25))
		_block(info, p.x - 0.22, p.z - 0.25, 7.94, p.z + 0.25, 0.5)
	var lav := Vector3(7.7, 0, 3.4)
	Forme.mi(root, Forme.box(0.45, 0.16, 0.6), M["ceramica"], lav + Vector3(0, 0.82, 0))
	Forme.mi(root, Forme.box(0.4, 0.7, 0.55), M["laccato"], lav + Vector3(0, 0.4, 0))
	_hang(Forme.mi(root, Forme.box(0.02, 0.8, 0.6), M["specchio"], lav + Vector3(0.18, 1.55, 0), Vector3.ZERO, Vector3.ONE, false))
	Forme.mi(root, Forme.cyl(0.03, 0.03, 0.12, 10), Forme.mat("sapone", "", {"albedo_color": Color(0.9, 0.5, 0.6), "roughness": 0.3}), lav + Vector3(-0.05, 0.96, 0.2))
	_block(info, 7.45, 3.1, 7.94, 3.7, 0.9)
	# cesto dei panni e lavatrice? no: tappetino e asciugamani
	Forme.mi(root, Forme.box(0.6, 0.012, 0.4), Forme.mat("tappetino_bagno", "velluto", {"albedo_color": Color(0.3, 0.5, 0.7), "uv1_triplanar": true, "uv1_scale": Vector3(8, 8, 8)}), Vector3(5.9, 0.006, 1.15), Vector3.ZERO, Vector3.ONE, false)
	_hang(Forme.mi(root, Forme.box(0.05, 0.5, 0.35), Forme.mat("asciugamano", "lino", {"albedo_color": Color(0.95, 0.75, 0.8), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)}), Vector3(5.1, 1.2, 2.6)))


# ------------------------------------------------------------ cameretta

static func _kid_room(root: Node3D, info: Dictionary) -> void:
	# letto singolo con le lenzuola blu (sotto ci si nasconde)
	var b := Vector3(X_ALCOVA - 0.55, 0, 1.15)
	Forme.mi(root, Forme.box(0.95, 0.3, 2.0), M["rovere_mobile"], b + Vector3(0, 0.25, 0))
	Forme.mi(root, Forme.box(0.9, 0.18, 1.95), M["cuscino"], b + Vector3(0, 0.48, 0))
	Forme.mi(root, Sala._cloth_mesh(0.5, 0.24, 0.24, 13), M["lenzuola_blu"], b + Vector3(0, 0.57, 0.25), Vector3(0, 0, 6), Vector3(0.95, 1.0, 1.5))
	Forme.mi(root, Forme.sphere(1.0, 20), M["cuscino"], b + Vector3(0, 0.64, -0.75), Vector3(-15, 0, 0), Vector3(0.32, 0.07, 0.16))
	for k in 4:
		Forme.mi(root, Forme.box(0.05, 0.14, 0.05), M["rovere_mobile"], b + Vector3(-0.44 + (k % 2) * 0.88, 0.07, -0.95 + (k / 2) * 1.9))
	_block(info, b.x - 0.48, 0.12, b.x + 0.48, 2.15, 0.6)
	_hide(info, "letto", Vector2(b.x - 0.85, 1.4), Vector2(b.x, 1.4), "sotto il letto", false)
	# scrivania con il PC, la sedia da gaming e i poster
	var dk := Vector3(8.85, 0, 0.45)
	Forme.mi(root, Forme.box(1.4, 0.04, 0.65), M["laccato"], dk + Vector3(0.3, 0.74, 0))
	for lx in [-0.36, 0.96]:
		Forme.mi(root, Forme.box(0.04, 0.72, 0.6), M["laccato"], dk + Vector3(lx, 0.36, 0))
	Forme.mi(root, Forme.box(0.6, 0.36, 0.03), M["nero_lucido"], dk + Vector3(0.3, 1.0, -0.15))
	Forme.mi(root, Forme.quad(0.56, 0.32), M["schermo_pc"], dk + Vector3(0.3, 1.0, -0.134), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.08, 0.2, 0.08), M["nero_lucido"], dk + Vector3(0.3, 0.84, -0.17))
	Forme.mi(root, Forme.box(0.45, 0.02, 0.15), M["nero_opaco"], dk + Vector3(0.3, 0.77, 0.08))
	Forme.mi(root, Forme.cyl(0.04, 0.045, 0.1, 12), M["plastica_rossa"], dk + Vector3(0.82, 0.81, 0.1))
	Forme.mi(root, Forme.box(0.21, 0.03, 0.3), Forme.mat("libro_mate", "", {"albedo_color": Color(0.2, 0.35, 0.65), "roughness": 0.6}), dk + Vector3(-0.15, 0.775, 0.1), Vector3(0, 20, 0))
	_block(info, 8.06, 0.1, 9.85, 0.8, 0.8)
	var gc := Vector3(9.15, 0, 1.15)
	Forme.mi(root, Forme.cyl(0.25, 0.25, 0.04, 5), M["nero_opaco"], gc + Vector3(0, 0.06, 0))
	Forme.mi(root, Forme.cyl(0.03, 0.03, 0.4, 10), M["inox"], gc + Vector3(0, 0.26, 0))
	Forme.mi(root, Forme.box(0.5, 0.1, 0.48), M["pelle_nera"], gc + Vector3(0, 0.5, 0))
	Forme.mi(root, Forme.box(0.5, 0.75, 0.1), M["pelle_nera"], gc + Vector3(0, 0.92, 0.25), Vector3(12, 0, 0))
	Forme.mi(root, Forme.box(0.12, 0.55, 0.11), M["plastica_rossa"], gc + Vector3(0, 0.95, 0.24), Vector3(12, 0, 0), Vector3.ONE, false)
	_block(info, gc.x - 0.28, gc.z - 0.28, gc.x + 0.28, gc.z + 0.32, 1.3)
	_picture_on(root, Vector3(8.075, 1.7, 2.2), 90.0, M["poster1"], Vector2(0.6, 0.85))
	_picture_on(root, Vector3(8.075, 1.7, 3.2), 90.0, M["poster2"], Vector2(0.6, 0.85))
	# vestiti per terra, pallone, zaino
	for k in 3:
		Forme.mi(root, Forme.sphere(1.0, 10), M["panni"], Vector3(9.0 + k * 0.5, 0.04, 2.9 + (k % 2) * 0.35), Vector3(0, k * 50, 0), Vector3(0.22, 0.05, 0.16), false)
	Forme.mi(root, Forme.sphere(0.11, 16), Forme.mat("pallone", "", {"albedo_color": Color(0.95, 0.95, 0.95), "roughness": 0.4}), Vector3(10.6, 0.11, 3.6))
	Forme.mi(root, Forme.box(0.32, 0.42, 0.18), M["plastica_blu"], Vector3(8.35, 0.21, 3.75), Vector3(0, 20, 0))


# ------------------------------------------------------------ ripostiglio / lavanderia

static func _storage(root: Node3D, info: Dictionary) -> void:
	# lavatrice, scaffale coi detersivi, asse da stiro col ferro
	var lv := Vector3(W - 0.38, 0, 0.42)
	Forme.mi(root, Forme.box(0.6, 0.85, 0.6), M["laccato"], lv + Vector3(0, 0.425, 0))
	Forme.mi(root, Forme.cyl(0.2, 0.2, 0.02, 32), M["vetro"], lv + Vector3(-0.3, 0.45, 0), Vector3(0, 0, 90), Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.22, 0.22, 0.03, 32), M["inox"], lv + Vector3(-0.3, 0.45, 0), Vector3(0, 0, 90), Vector3(1.0, 0.5, 1.0), false)
	_block(info, lv.x - 0.3, 0.1, W, lv.z + 0.31, 0.9)
	var sh := Vector3(W - 0.2, 0, 1.6)
	for k in 4:
		Forme.mi(root, Forme.box(0.34, 0.02, 0.9), M["rovere_mobile"], sh + Vector3(0, 0.3 + k * 0.45, 0))
		for j in 4:
			var mm: Material = [M["plastica_blu"], M["plastica_gialla"], M["plastica_rossa"], M["laccato"]][(k + j) % 4]
			Forme.mi(root, Forme.box(0.12, 0.22, 0.1), mm, sh + Vector3(-0.02, 0.42 + k * 0.45, -0.3 + j * 0.2), Vector3.ZERO, Vector3.ONE, false)
	_block(info, W - 0.38, 1.13, W, 2.07, 1.9)
	var ab := Vector3(12.35, 0, 1.0)
	Forme.mi(root, Forme.box(0.36, 0.03, 1.2), M["laccato"], ab + Vector3(0, 0.88, 0), Vector3(0, 8, 0))
	Forme.mi(root, Forme.box(0.02, 0.9, 0.02), M["inox"], ab + Vector3(0, 0.44, 0.25), Vector3(18, 8, 0))
	Forme.mi(root, Forme.box(0.02, 0.9, 0.02), M["inox"], ab + Vector3(0, 0.44, -0.25), Vector3(-18, 8, 0))
	Forme.mi(root, Forme.box(0.12, 0.08, 0.24), M["inox"], ab + Vector3(0.02, 0.93, 0.35), Vector3(0, 8, 0))
	_block(info, 12.15, 0.4, 12.55, 1.6, 0.9)
	# LA MONTAGNA DI PANNI DA STIRARE: la mamma non la guarda mai (le viene l'ansia solo a vederla)
	var mp := Vector3(12.3, 0, 3.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	Forme.mi(root, Forme.box(0.5, 0.42, 0.5), M["rovere_mobile"], mp + Vector3(0, 0.21, 0))
	for i in 46:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.55) * (1.0 - float(i) / 70.0)
		var y := rng.randf_range(0.1, 1.15) * (1.0 - r * 0.9)
		var pc := mp + Vector3(cos(a) * r, y, sin(a) * r * 0.85)
		Forme.mi(root, Forme.sphere(1.0, 10), M["panni"], pc, Vector3(rng.randf_range(-40, 40), rng.randf() * 360.0, rng.randf_range(-40, 40)), Vector3(rng.randf_range(0.16, 0.3), rng.randf_range(0.05, 0.1), rng.randf_range(0.12, 0.24)))
	# una camicia appesa e un calzino in cima, per farla riconoscere
	Forme.mi(root, Forme.box(0.35, 0.02, 0.5), M["panni"], mp + Vector3(0.1, 1.18, 0.05), Vector3(10, 30, -20), Vector3.ONE, false)
	Forme.mi(root, Forme.capsule(0.03, 0.18), Forme.mat("calzino", "", {"albedo_color": Color(0.9, 0.2, 0.25), "roughness": 0.9}), mp + Vector3(-0.05, 1.24, -0.05), Vector3(70, 20, 0), Vector3.ONE, false)
	_block(info, mp.x - 0.45, mp.z - 0.42, mp.x + 0.45, mp.z + 0.42, 1.2)
	_hide(info, "panni", Vector2(mp.x + 0.55, mp.z - 0.5), mp_v2(mp), "sotto la montagna di panni da stirare", true)
	# scopa, secchio e aspirapolvere
	Forme.mi(root, Forme.cyl(0.012, 0.012, 1.3, 8), M["rovere_mobile"], Vector3(11.7, 0.65, 2.5), Vector3(8, 0, 6))
	Forme.mi(root, Forme.box(0.28, 0.08, 0.06), M["plastica_rossa"], Vector3(11.75, 0.04, 2.48))
	Forme.mi(root, Forme.cyl(0.13, 0.11, 0.26, 20), M["plastica_blu"], Vector3(11.85, 0.13, 3.85))


static func mp_v2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


# ------------------------------------------------------------ ingresso e corridoio

static func _hall(root: Node3D, info: Dictionary) -> void:
	# passatoia lungo il corridoio
	Forme.mi(root, Forme.box(6.0, 0.01, 0.8), Forme.mat("passatoia", "tappeto", {"uv1_scale": Vector3(1, 3, 1)}), Vector3(5.0, 0.005, (Z_NORD + Z_SUD) * 0.5), Vector3.ZERO, Vector3.ONE, false)
	# appendiabiti con i cappotti, scarpiera, consolle col telefono di casa e le chiavi
	var ap := Vector3(0.3, 0, Z_SUD - 0.25)
	Forme.mi(root, Forme.cyl(0.02, 0.02, 1.75, 10), M["legno_scuro"], ap + Vector3(0, 0.875, 0))
	Forme.mi(root, Forme.cyl(0.18, 0.2, 0.03, 16), M["legno_scuro"], ap + Vector3(0, 0.015, 0))
	Forme.mi(root, Forme.capsule(0.13, 0.9), Forme.mat("cappotto", "velluto", {"albedo_color": Color(0.22, 0.2, 0.25), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)}), ap + Vector3(0.08, 1.3, 0.05), Vector3(0, 0, 4))
	Forme.mi(root, Forme.capsule(0.11, 0.8), Forme.mat("giacca_rossa", "velluto", {"albedo_color": Color(0.55, 0.12, 0.1), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)}), ap + Vector3(-0.06, 1.35, -0.08), Vector3(0, 0, -5))
	_block(info, 0.1, Z_SUD - 0.45, 0.5, Z_SUD - 0.06, 1.8)
	var con := Vector3(2.8, 0, Z_NORD + 0.22)
	Forme.mi(root, Forme.box(1.0, 0.04, 0.32), M["noce"], con + Vector3(0, 0.8, 0))
	for lx in [-0.45, 0.45]:
		Forme.mi(root, Forme.box(0.04, 0.8, 0.04), M["noce"], con + Vector3(lx, 0.4, 0.12))
	Forme.mi(root, Forme.box(0.12, 0.05, 0.18), M["laccato"], con + Vector3(-0.2, 0.845, 0))
	Forme.mi(root, Forme.box(0.05, 0.05, 0.17), M["laccato"], con + Vector3(-0.2, 0.88, 0), Vector3(0, 0, 20))
	Forme.mi(root, Forme.lathe("ciotola_chiavi", Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.1, 0.05], [0.0, 0.05]]), 20), M["porcellana"], con + Vector3(0.25, 0.82, 0))
	_hang(Forme.mi(root, Forme.box(0.03, 0.8, 0.6), M["specchio"], Vector3(2.8, 1.5, Z_NORD + 0.08), Vector3(0, 90, 0), Vector3.ONE, false))
	_block(info, 2.28, Z_NORD + 0.06, 3.32, Z_NORD + 0.4, 0.85)
	for k in 3:
		_picture_on(root, Vector3(5.8 + k * 1.3, 1.65, Z_SUD - 0.075), 180.0, [M["quadro3"], M["poster2"], M["quadro"]][k], Vector2(0.4, 0.5))


# ------------------------------------------------------------ luci

static func _lights(root: Node3D, info: Dictionary, quality: int) -> void:
	# lampadario in ogni stanza (luce calda dal soffitto che non c'e')
	var spots := [[Vector3(2.4, 2.4, 2.6), 1.6, 5.0], [Vector3(6.5, 2.4, 2.0), 1.2, 3.5], [Vector3(9.8, 2.4, 2.0), 1.3, 4.0],
		[Vector3(12.8, 2.4, 2.0), 1.0, 3.5], [Vector3(3.0, 2.4, 4.9), 1.0, 4.0], [Vector3(8.0, 2.4, 4.9), 1.0, 4.0],
		[Vector3(3.6, 2.5, 8.3), 1.6, 6.0], [Vector3(11.0, 2.5, 8.2), 1.6, 6.0]]
	for s in spots:
		var l := OmniLight3D.new()
		l.position = s[0]
		Forme.put(l, {"light_color": Color(1.0, 0.86, 0.66), "light_energy": s[1], "omni_range": s[2], "omni_attenuation": 1.1,
			"shadow_enabled": false, "light_specular": 0.3})
		root.add_child(l)
		(info["lights"] as Array).append(l)


# nascondiglio: dove ti metti per entrare (stand), dove sparisci (inside), come si chiama
static func _hide(info: Dictionary, id: String, stand: Vector2, inside: Vector2, label: String, perfect: bool) -> void:
	(info["hides"] as Array).append({"id": id, "stand": stand, "inside": inside, "label": label, "perfect": perfect})
