extends Node3D
# L'ARCHIVISTA DELLE COLPE, il boss in cima al Purgatorio (livello 14, arena in archivista3d.gd).
# Un angelo-statua di marmo bianco alto quasi 8 metri, che fluttua: tunica lunga a pieghe, benda d'oro sugli
# occhi (come la Giustizia), corona d'alloro, aureola. Le ali sono fatte di PAGINE scritte. Davanti al petto
# galleggia il REGISTRO DELLE COLPE, aperto (ci sono scritte tutte le volte che non hai risposto alla mamma).
# Nella destra tiene il TIMBRO ("DELUSA"); con la sinistra lancia le pagine.
# Davanti = +Z. La sua destra e' verso -X.
# Il livello lo comanda come Lucifero: play(nome), prog(), done(), hurt(), look_at_pos, fase2.

const Forme := preload("res://forme.gd")

# durata delle animazioni (secondi)
const DUR := {"idle": 1.0, "pagine": 1.3, "timbro": 2.0, "faldoni": 1.7, "chiamate": 3.8, "ira": 2.6, "aspetta": 1.0, "morte": 5.0}
const HOVER := 0.8
const HEAD_Y := 6.35

var corpo: Node3D
var testa: Node3D
var registro: Node3D
var pagina_gira: Node3D
var spalla := {}               # "r"/"l" -> Node3D
var gomito := {}
var mano := {}
var timbro: Node3D
var ali := {}                  # "r"/"l" -> Node3D
var aureola: MeshInstance3D
var luce_libro: OmniLight3D
var aura: CPUParticles3D
var vortice: CPUParticles3D
var mats := {}

var anim := "idle"
var anim_t := 0.0
var anim_rate := 1.0
var look_at_pos := Vector3(0, 2, 10)
var fase2 := 0.0
var flash_t := 0.0
var hit_t := 0.0
var charge := 0.0              # il libro brilla (0..1)
var t := 0.0
var sink := 0.0                # morte: scende e si spegne
var libro_libero := false      # morte: il registro lo muove il livello (cade a terra)
var bagliore: MeshInstance3D

# pose correnti (si avvicinano a quelle volute)
var _sh := {"r": Vector3(-35, 0, -8), "l": Vector3(-30, 0, 8)}
var _el := {"r": -60.0, "l": -60.0}
var _lean := 0.0
var _ala := 0.0
var _libro_su := 0.0
var _head := Vector2.ZERO


func _ready() -> void:
	_materiali()
	corpo = Node3D.new()
	corpo.position = Vector3(0, HOVER, 0)
	add_child(corpo)
	_veste()
	_testa()
	_braccia()
	_ali()
	_registro()
	_base()
	_build_modello()
	_update_pose(0.0)


func play(n: String, rate: float = 1.0) -> void:
	anim = n
	anim_t = 0.0
	anim_rate = rate


func prog() -> float:
	return clampf(anim_t / float(DUR.get(anim, 1.0)), 0.0, 1.0)


func done() -> bool:
	return anim_t >= float(DUR.get(anim, 1.0))


func hurt() -> void:
	hit_t = 1.0
	flash_t = 1.0


func head_pos() -> Vector3:
	return testa.global_position


# il segmento a-b passa dentro il registro? (scatola sottile: il libro e' orizzontale, va preso bene)
func colpisce_libro(a: Vector3, b: Vector3) -> bool:
	var inv := registro.global_transform.affine_inverse()
	for i in 17:
		var lp := inv * a.lerp(b, float(i) / 16.0)
		if absf(lp.x) < 1.25 and absf(lp.y) < 0.85 and absf(lp.z) < 0.28:
			return true
	return false


func libro_pos() -> Vector3:
	return registro.global_position


func mano_l() -> Vector3:
	return (mano["l"] as Node3D).global_transform * Vector3(0, -0.25, 0)


# ------------------------------------------------------------ materiali

func _materiali() -> void:
	var marmo := Forme.mat("archivista_marmo", "statua", {"albedo_color": Color(1.0, 0.99, 0.97), "uv1_triplanar": true, "uv1_scale": Vector3(0.35, 0.35, 0.35),
		"roughness": 1.0, "rim_enabled": true, "rim": 0.25, "rim_tint": 0.6, "clearcoat_enabled": true, "clearcoat": 0.35, "clearcoat_roughness": 0.25,
		"emission_enabled": true, "emission": Color(1.0, 0.85, 0.5), "emission_energy_multiplier": 0.0})
	marmo.normal_scale = 0.6
	mats["marmo"] = marmo
	mats["oro"] = Forme.mat("archivista_oro", "", {"albedo_color": Color(1.0, 0.76, 0.33), "metallic": 1.0, "roughness": 0.28, "liscio": true,
		"emission_enabled": true, "emission": Color(1.0, 0.7, 0.3), "emission_energy_multiplier": 0.15})
	mats["benda"] = Forme.mat("archivista_benda", "raso", {"albedo_color": Color(1.0, 0.82, 0.42), "metallic": 0.6, "roughness": 0.35, "uv1_scale": Vector3(2, 1, 1),
		"emission_enabled": true, "emission": Color(1.0, 0.75, 0.35), "emission_energy_multiplier": 0.4})
	var carta := Forme.mat("archivista_carta", "", {"albedo_texture": Forme.tex("pagina_a.jpg"), "roughness": 0.92, "liscio": true,
		"cull_mode": BaseMaterial3D.CULL_DISABLED, "backlight_enabled": true, "backlight": Color(0.55, 0.42, 0.25)})
	mats["carta"] = carta
	mats["taglio"] = Forme.mat("archivista_taglio", "", {"albedo_color": Color(0.9, 0.84, 0.7), "roughness": 0.95})
	mats["cuoio"] = Forme.mat("archivista_cuoio", "pelle", {"albedo_color": Color(0.42, 0.06, 0.05), "roughness": 0.55, "uv1_triplanar": true})
	mats["legno"] = Forme.mat("archivista_legno", "noce", {"albedo_color": Color(0.7, 0.55, 0.45), "roughness": 0.4})
	mats["gomma"] = Forme.mat("archivista_gomma", "", {"albedo_color": Color(0.55, 0.04, 0.05), "roughness": 0.7})
	var luce := StandardMaterial3D.new()
	luce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luce.albedo_color = Color(1.0, 0.86, 0.5)
	luce.emission_enabled = true
	mats["luce"] = luce


# ------------------------------------------------------------ corpo

# profilo della tunica: (raggio, altezza) dall'orlo in basso fino al collo
const VESTE := [[1.75, 0.0], [1.62, 0.45], [1.42, 1.3], [1.2, 2.3], [1.05, 3.15], [1.0, 3.35], [1.08, 3.75], [1.2, 4.35], [1.22, 4.8],
	[1.14, 5.1], [0.92, 5.35], [0.55, 5.52], [0.3, 5.6], [0.0, 5.62]]
const VESTE_Z := 0.74          # la tunica e' schiacciata davanti-dietro (spalle larghe, petto stretto)

func _raggio(y: float) -> float:
	for i in VESTE.size() - 1:
		var a: Array = VESTE[i]
		var b: Array = VESTE[i + 1]
		if y >= float(a[1]) and y <= float(b[1]):
			return lerpf(float(a[0]), float(b[0]), (y - float(a[1])) / maxf(0.001, float(b[1]) - float(a[1])))
	return 0.0


func _veste() -> void:
	var pr := PackedVector2Array()
	for p in VESTE:
		pr.append(Vector2(float(p[0]), float(p[1])))
	# pieghe verticali (ripple) che si aprono verso l'orlo
	var v := Forme.mi(corpo, Forme.lathe("archivista_veste", pr, 64, 0.0, 0.05, 26), mats["marmo"], Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, VESTE_Z))
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# pieghe grandi del panneggio: fasce morbide che scendono dal petto all'orlo
	for i in 14:
		var a := TAU * (float(i) + 0.3) / 14.0
		var path: Array = []
		for k in 9:
			var y := lerpf(4.3, 0.05, float(k) / 8.0)
			var r := _raggio(y) + 0.02
			var sway := sin(float(k) * 0.7 + float(i)) * 0.04
			path.append(Vector3(sin(a + sway) * r, y, cos(a + sway) * r * VESTE_Z))
		Forme.mi(corpo, Forme.tube("archivista_piega_%d" % i, path, 0.07 + 0.03 * float(i % 3), 8), mats["marmo"])
	# orlo, cintura e scollo d'oro
	for y in [0.06, 3.3]:
		var r := _raggio(y)
		Forme.mi(corpo, _anello(r + 0.04, 0.06), mats["oro"], Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 1, VESTE_Z))
	Forme.mi(corpo, _anello(0.42, 0.07), mats["oro"], Vector3(0, 5.5, 0), Vector3(-8, 0, 0), Vector3(1, 1, 0.85))
	# cordoni d'oro della stola, davanti, dalle spalle alla cintura e giu' fino all'orlo
	for sx in [-1.0, 1.0]:
		var path2: Array = []
		for k in 12:
			var y := lerpf(5.3, 0.4, float(k) / 11.0)
			var a: float = sx * lerpf(0.55, 0.22, smoothstep(5.3, 3.3, y))
			var r := _raggio(y) + 0.05
			path2.append(Vector3(sin(a) * r, y, cos(a) * r * VESTE_Z + 0.02))
		Forme.mi(corpo, Forme.tube("archivista_stola_%d" % int(sx), path2, 0.06, 8), mats["oro"])
	# collo
	Forme.mi(corpo, Forme.cyl(0.24, 0.3, 0.6, 20), mats["marmo"], Vector3(0, 5.75, 0.02))


func _anello(r: float, spess: float) -> Mesh:
	var tm := TorusMesh.new()
	tm.inner_radius = r - spess
	tm.outer_radius = r + spess
	tm.rings = 48
	tm.ring_segments = 10
	return tm


func _testa() -> void:
	testa = Node3D.new()
	testa.position = Vector3(0, HEAD_Y, 0.04)
	corpo.add_child(testa)
	var m: Material = mats["marmo"]
	# volto liscio da statua classica: ovale, mento, naso dritto, labbra chiuse
	Forme.mi(testa, Forme.sphere(0.5, 32), m, Vector3(0, 0, 0), Vector3.ZERO, Vector3(0.76, 1.0, 0.86))
	Forme.mi(testa, Forme.sphere(0.2, 16), m, Vector3(0, -0.36, 0.17), Vector3.ZERO, Vector3(1.0, 0.8, 0.9))
	Forme.mi(testa, Forme.sphere(0.36, 20), m, Vector3(0, -0.12, 0.08), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	var naso := Forme.mi(testa, Forme.rbox(0.09, 0.22, 0.1, 0.035), m, Vector3(0, -0.02, 0.43), Vector3(-12, 0, 0))
	naso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Forme.mi(testa, Forme.rbox(0.16, 0.035, 0.05, 0.015), m, Vector3(0, -0.24, 0.4), Vector3.ZERO)
	# capelli raccolti: calotta con le onde e chignon dietro
	var cap := PackedVector2Array([Vector2(0.4, -0.05), Vector2(0.43, 0.12), Vector2(0.38, 0.32), Vector2(0.24, 0.47), Vector2(0.0, 0.52)])
	Forme.mi(testa, Forme.lathe("archivista_capelli", cap, 40, 0.0, 0.025, 18), m, Vector3(0, 0.0, -0.05), Vector3(-14, 0, 0), Vector3(0.95, 1.0, 1.05))
	Forme.mi(testa, Forme.sphere(0.22, 18), m, Vector3(0, 0.05, -0.47), Vector3.ZERO, Vector3(1.1, 0.95, 0.9))
	# benda d'oro sugli occhi (come la Giustizia): la luce le passa attraverso
	var benda := Forme.mi(testa, Forme.cyl(1.0, 1.0, 0.15, 40), mats["benda"], Vector3(0, 0.08, 0.02), Vector3(-6, 0, 0), Vector3(0.395, 1.0, 0.445))
	benda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx in [-1.0, 1.0]:
		var nastro := Forme.mi(testa, Forme.box(0.1, 0.55, 0.02), mats["benda"], Vector3(sx * 0.08, -0.18, -0.48), Vector3(14, 0, sx * 12.0))
		nastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# corona d'alloro d'oro: anello con le foglie
	var cor := Node3D.new()
	cor.position = Vector3(0, 0.28, -0.03)
	cor.rotation_degrees = Vector3(-14, 0, 0)
	testa.add_child(cor)
	Forme.mi(cor, _anello(0.4, 0.018), mats["oro"], Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1, 1.1))
	for i in 26:
		var a: float = TAU * float(i) / 26.0
		if absf(wrapf(a, -PI, PI)) < 0.35:
			continue
		var f := Forme.mi(cor, Forme.sphere(0.06, 8), mats["oro"], Vector3(sin(a) * 0.39, 0.03 * float(i % 2), cos(a) * 0.43), Vector3(0, rad_to_deg(a) + 50.0 * (1.0 if i % 2 == 0 else -1.0), 30), Vector3(0.45, 0.3, 1.4))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# aureola dietro la testa
	aureola = Forme.mi(testa, _anello(0.95, 0.035), mats["luce"], Vector3(0, 0.25, -0.55), Vector3(90, 0, 0), Vector3.ONE, false)
	var alone := MeshInstance3D.new()
	alone.mesh = Forme.quad(2.8, 2.8)
	alone.material_override = _alone_mat()
	alone.position = Vector3(0, 0.25, -0.6)
	alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	testa.add_child(alone)


func _alone_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 1.0;
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);
	float anello = exp(-pow((r - 0.68) * 9.0, 2.0));
	float raggi = pow(0.5 + 0.5 * sin(a * 24.0 + TIME * 0.4), 6.0) * smoothstep(0.98, 0.6, r) * smoothstep(0.3, 0.7, r);
	float v = anello * 0.9 + raggi * 0.35 + exp(-r * r * 3.0) * 0.12;
	ALBEDO = vec3(1.0, 0.82, 0.45) * v * forza;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _braccia() -> void:
	for s in ["r", "l"]:
		var sx := -1.0 if s == "r" else 1.0
		var sp := Node3D.new()
		sp.position = Vector3(sx * 1.12, 5.12, 0.0)
		corpo.add_child(sp)
		spalla[s] = sp
		var m: Material = mats["marmo"]
		Forme.mi(sp, Forme.sphere(0.4, 20), m, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 0.9))
		# manica larga a pieghe: dalla spalla al gomito, poi si apre a campana sull'avambraccio
		var man1 := PackedVector2Array([Vector2(0.4, -1.35), Vector2(0.38, -0.7), Vector2(0.36, -0.1), Vector2(0.0, 0.05)])
		Forme.mi(sp, Forme.lathe("archivista_manica1", man1, 28, 0.0, 0.02, 9), m)
		var gm := Node3D.new()
		gm.position = Vector3(0, -1.3, 0)
		sp.add_child(gm)
		gomito[s] = gm
		Forme.mi(gm, Forme.sphere(0.34, 16), m)
		var man2 := PackedVector2Array([Vector2(0.62, -1.15), Vector2(0.5, -0.8), Vector2(0.36, -0.3), Vector2(0.32, 0.0), Vector2(0.0, 0.08)])
		Forme.mi(gm, Forme.lathe("archivista_manica2", man2, 28, 0.0, 0.035, 11), m)
		# bordo d'oro della manica e polso
		Forme.mi(gm, _anello(0.6, 0.02), mats["oro"], Vector3(0, -1.13, 0))
		Forme.mi(gm, Forme.cyl(0.15, 0.17, 0.5, 16), m, Vector3(0, -1.2, 0))
		var mn := Node3D.new()
		mn.position = Vector3(0, -1.42, 0)
		gm.add_child(mn)
		mano[s] = mn
		_mano(mn, sx)
	# il timbro nella destra: manico di noce col pomo d'oro, base d'ottone, gomma rossa sotto
	timbro = Node3D.new()
	(mano["r"] as Node3D).add_child(timbro)
	timbro.position = Vector3(0, -0.3, 0.05)
	timbro.rotation_degrees = Vector3(0, 0, 0)
	Forme.mi(timbro, Forme.sphere(0.2, 14), mats["oro"], Vector3(0, 0.3, 0))
	Forme.mi(timbro, Forme.cyl(0.11, 0.14, 0.7, 14), mats["legno"], Vector3(0, -0.05, 0))
	Forme.mi(timbro, Forme.rbox(1.1, 0.26, 0.7, 0.05), mats["oro"], Vector3(0, -0.5, 0))
	Forme.mi(timbro, Forme.box(1.02, 0.08, 0.62), mats["gomma"], Vector3(0, -0.67, 0))


func _mano(mn: Node3D, sx: float) -> void:
	# mano da statua: palmo, quattro dita leggermente piegate, pollice
	var m: Material = mats["marmo"]
	Forme.mi(mn, Forme.rbox(0.36, 0.42, 0.15, 0.06), m, Vector3(0, -0.15, 0))
	for i in 4:
		var x := lerpf(-0.13, 0.13, float(i) / 3.0)
		var l: float = [0.3, 0.34, 0.33, 0.26][i]
		var d := Forme.mi(mn, Forme.capsule(0.045, l), m, Vector3(x, -0.36 - l * 0.4, 0.03), Vector3(18, 0, 0))
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var po := Forme.mi(mn, Forme.capsule(0.05, 0.26), m, Vector3(-sx * 0.2, -0.2, 0.06), Vector3(10, 0, sx * 40.0))
	po.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ali() -> void:
	# ali di PAGINE: tre file di fogli scritti attaccati a un'ossatura di marmo
	for s in ["r", "l"]:
		var sx := -1.0 if s == "r" else 1.0
		var ala := Node3D.new()
		ala.position = Vector3(sx * 0.45, 5.05, -0.62)
		corpo.add_child(ala)
		ali[s] = ala
		var osso := [Vector3(0, 0, 0), Vector3(sx * 1.4, 1.7, -0.3), Vector3(sx * 3.3, 3.0, -0.55), Vector3(sx * 5.0, 2.3, -0.75)]
		var path: Array = []
		for i in 13:
			path.append(_bez(osso, float(i) / 12.0))
		Forme.mi(ala, Forme.tube("archivista_osso_%s" % s, path, 0.12, 10), mats["marmo"])
		# fila esterna (remiganti, lunghe), media, interna (copritrici, corte e davanti)
		for fila in 3:
			var n := 15 - fila * 3
			for i in n:
				var u := (float(i) + 0.5) / float(n)
				var p := _bez(osso, u * (1.0 - float(fila) * 0.12))
				var l := lerpf(1.7, 3.1, u) * (1.0 - float(fila) * 0.3)
				var w := 0.62 - float(fila) * 0.1
				var d := Vector2(sx * lerpf(0.05, 0.95, pow(u, 1.5)), -1.0).normalized()
				d = d.rotated(sx * (float(fila) * 0.12))
				var q := MeshInstance3D.new()
				q.mesh = _foglio(w, l)
				q.material_override = mats["carta"]
				q.position = p + Vector3(d.x, d.y, 0) * l * 0.45 + Vector3(0, 0, 0.06 * float(fila) + 0.012 * float(i % 2))
				q.rotation = Vector3(0.12 * float(fila) - 0.05, sx * 0.25 * float(i % 3) * 0.3, atan2(-d.x, d.y))
				ala.add_child(q)


func _bez(c: Array, u: float) -> Vector3:
	var a: Vector3 = c[0].lerp(c[1], u)
	var b: Vector3 = c[1].lerp(c[2], u)
	var d: Vector3 = c[2].lerp(c[3], u)
	return a.lerp(b, u).lerp(b.lerp(d, u), u)


func _foglio(w: float, l: float) -> Mesh:
	# foglio un po' incurvato (non una lastra piatta)
	var key := "archivista_foglio_%d_%d" % [int(w * 100), int(l * 100)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 4
	var ny := 6
	var pts := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			var u := float(i) / float(nx)
			var v := float(j) / float(ny)
			var x := (u - 0.5) * w
			var y := (v - 0.5) * l
			var z := -0.06 * pow((u - 0.5) * 2.0, 2.0) * w + 0.05 * sin(v * PI)
			row.append([Vector3(x, y, z), Vector2(u, 1.0 - v)])
		pts.append(row)
	for j in ny:
		for i in nx:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var e: Array = pts[j + q[1]][i + q[0]]
				st.set_uv(e[1])
				st.add_vertex(e[0])
	st.generate_normals()
	return st.commit()


func _registro() -> void:
	# il REGISTRO DELLE COLPE: grosso libro aperto che galleggia davanti al petto, le pagine verso di te
	registro = Node3D.new()
	add_child(registro)
	for sx in [-1.0, 1.0]:
		var meta := Node3D.new()
		meta.rotation_degrees = Vector3(0, 0, 0)
		meta.rotation.y = sx * deg_to_rad(-12.0)
		registro.add_child(meta)
		Forme.mi(meta, Forme.box(1.2, 1.65, 0.07), mats["cuoio"], Vector3(sx * 0.62, 0, -0.08))
		Forme.mi(meta, Forme.box(1.12, 1.55, 0.16), mats["taglio"], Vector3(sx * 0.58, 0, 0.04))
		var pg := MeshInstance3D.new()
		pg.mesh = Forme.quad(1.1, 1.52)
		pg.material_override = mats["carta"]
		pg.position = Vector3(sx * 0.58, 0, 0.125)
		meta.add_child(pg)
		# angoli d'oro della copertina
		for sy in [-1.0, 1.0]:
			Forme.mi(meta, Forme.box(0.18, 0.18, 0.09), mats["oro"], Vector3(sx * 1.13, sy * 0.73, -0.08))
	Forme.mi(registro, Forme.cyl(0.07, 0.07, 1.65, 12), mats["cuoio"], Vector3(0, 0, -0.06))
	# pagina che si gira da sola
	pagina_gira = Node3D.new()
	pagina_gira.position = Vector3(0, 0, 0.14)
	registro.add_child(pagina_gira)
	var pg2 := MeshInstance3D.new()
	pg2.mesh = Forme.quad(1.1, 1.52)
	pg2.material_override = mats["carta"]
	pg2.position = Vector3(0.56, 0, 0)
	pagina_gira.add_child(pg2)
	luce_libro = OmniLight3D.new()
	Forme.put(luce_libro, {"light_color": Color(1.0, 0.85, 0.55), "light_energy": 1.2, "omni_range": 6.0, "shadow_enabled": false})
	luce_libro.position = Vector3(0, 0, 0.8)
	registro.add_child(luce_libro)
	var al := MeshInstance3D.new()
	al.mesh = Forme.quad(4.0, 3.4)
	al.material_override = _alone_mat()
	(al.material_override as ShaderMaterial).set_shader_parameter("forza", 0.4)
	al.position = Vector3(0, 0, -0.2)
	al.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	registro.add_child(al)


func _base() -> void:
	# sotto la tunica: niente piedi, solo luce e pagine che girano in tondo
	var gl := MeshInstance3D.new()
	gl.mesh = Forme.quad(4.5, 4.5)
	gl.material_override = _alone_mat()
	(gl.material_override as ShaderMaterial).set_shader_parameter("forza", 0.5)
	gl.rotation_degrees = Vector3(-90, 0, 0)
	gl.position = Vector3(0, 0.05, 0)
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gl)
	bagliore = gl
	vortice = CPUParticles3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.32, 0.44)
	fq.material = mats["carta"]
	vortice.mesh = fq
	Forme.put(vortice, {"amount": 40, "lifetime": 3.5, "emission_shape": CPUParticles3D.EMISSION_SHAPE_RING, "emission_ring_axis": Vector3.UP,
		"emission_ring_radius": 2.0, "emission_ring_inner_radius": 1.5, "emission_ring_height": 0.3, "direction": Vector3(0, 1, 0), "spread": 25.0,
		"gravity": Vector3(0, 0.2, 0), "initial_velocity_min": 0.4, "initial_velocity_max": 1.0, "orbit_velocity_min": 0.12, "orbit_velocity_max": 0.22,
		"angular_velocity_min": -90.0, "angular_velocity_max": 90.0, "angle_min": -180.0, "angle_max": 180.0, "scale_amount_min": 0.7, "scale_amount_max": 1.2,
		"local_coords": true, "preprocess": 3.0, "particle_flag_rotate_y": true})
	vortice.position = Vector3(0, 0.3, 0)
	add_child(vortice)
	# aura di fase 2: scintille di luce dorata che salgono dal corpo
	aura = CPUParticles3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(0.16, 0.16)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	am.disable_fog = true   # niente nebbia sui bagliori: col bordo nero facevano un quadrato
	am.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	am.albedo_texture = Forme.tex("scintilla.png")
	am.vertex_color_use_as_albedo = true
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aq.material = am
	aura.mesh = aq
	Forme.put(aura, {"amount": 90, "lifetime": 2.2, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(1.3, 3.0, 0.9),
		"direction": Vector3(0, 1, 0), "spread": 15.0, "gravity": Vector3(0, 1.2, 0), "initial_velocity_min": 0.3, "initial_velocity_max": 1.0,
		"scale_amount_min": 0.6, "scale_amount_max": 1.6, "local_coords": true, "emitting": false})
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.6, 0.0))
	g.add_point(0.2, Color(1.0, 0.85, 0.5, 1.0))
	g.set_color(g.get_point_count() - 1, Color(1.0, 0.6, 0.2, 0.0))
	aura.color_ramp = g
	aura.position = Vector3(0, 3.5, 0)
	corpo.add_child(aura)


# ------------------------------------------------------------ animazione

func _process(delta: float) -> void:
	t += delta
	anim_t += delta * anim_rate
	flash_t = maxf(0.0, flash_t - delta * 3.0)
	hit_t = maxf(0.0, hit_t - delta * 2.5)
	_update_pose(delta)


func _ease(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _update_pose(delta: float) -> void:
	var p := prog()
	# pose di riposo: la destra tiene il timbro davanti al fianco, la sinistra sotto il libro
	var sr := Vector3(-30, 0, -10)
	var er := -55.0
	var sl := Vector3(-28, 0, 10)
	var el := -62.0
	var lean := 0.0
	var ala := 0.0
	var su := 0.0
	var gira_v := 0.35
	match anim:
		"pagine":
			# carica la sinistra dietro la testa, poi la scaglia in avanti (le pagine partono a 0.55)
			var c := _ease(p / 0.45)
			var s := _ease((p - 0.45) / 0.12)
			var r := _ease((p - 0.75) / 0.25)
			sl = sl.lerp(Vector3(-150, 0, 40), c).lerp(Vector3(-80, 0, 12), s).lerp(Vector3(-28, 0, 10), r)
			el = lerpf(lerpf(lerpf(-62.0, -95.0, c), -8.0, s), -62.0, r)
			lean = -6.0 * c + 14.0 * s * (1.0 - r)
			gira_v = 2.0
		"timbro":
			# alza il timbro sopra la testa, poi lo sbatte giu' (0.6)
			var c := _ease(p / 0.5)
			var s := _ease((p - 0.55) / 0.08)
			var r := _ease((p - 0.8) / 0.2)
			sr = sr.lerp(Vector3(-175, 0, -18), c).lerp(Vector3(-55, 0, -8), s).lerp(Vector3(-30, 0, -10), r)
			er = lerpf(lerpf(lerpf(-55.0, -25.0, c), -5.0, s), -55.0, r)
			lean = -8.0 * c * (1.0 - s) + 22.0 * s * (1.0 - r)
			ala = 0.5 * c * (1.0 - r)
		"faldoni":
			# tutte e due le braccia al cielo: dal cielo cadono i faldoni (0.5)
			var c := _ease(p / 0.4)
			var r := _ease((p - 0.75) / 0.25)
			sr = sr.lerp(Vector3(-160, 0, -28), c * (1.0 - r))
			sl = sl.lerp(Vector3(-160, 0, 28), c * (1.0 - r))
			er = lerpf(er, -12.0, c * (1.0 - r))
			el = lerpf(el, -12.0, c * (1.0 - r))
			lean = -10.0 * c * (1.0 - r)
			ala = 0.8 * c * (1.0 - r)
			su = 0.6 * c * (1.0 - r)
			gira_v = 3.0
		"chiamate":
			# braccia aperte, il registro sale e si sfoglia da solo: legge le chiamate perse
			var c := _ease(p / 0.15)
			var r := _ease((p - 0.88) / 0.12)
			var k := c * (1.0 - r)
			sr = sr.lerp(Vector3(-55, 0, -72), k)
			sl = sl.lerp(Vector3(-55, 0, 72), k)
			er = lerpf(er, -12.0, k)
			el = lerpf(el, -12.0, k)
			ala = 1.0 * k
			su = 1.0 * k
			lean = -6.0 * k
			gira_v = 6.0
		"ira":
			var c := _ease(p / 0.3)
			var r := _ease((p - 0.8) / 0.2)
			var k := c * (1.0 - r)
			sr = sr.lerp(Vector3(-120, 0, -60), k)
			sl = sl.lerp(Vector3(-120, 0, 60), k)
			er = lerpf(er, -10.0, k)
			el = lerpf(el, -10.0, k)
			lean = -16.0 * k
			ala = 1.2 * k
			su = 0.8 * k
			gira_v = 8.0
		"aspetta":
			# si ferma educatamente: mani giunte davanti, testa un po' china ("prego, risponda pure")
			sr = Vector3(-42, 0, 4)
			sl = Vector3(-42, 0, -4)
			er = -98.0
			el = -98.0
			lean = 6.0
			gira_v = 0.0
		"morte":
			var c := _ease(p / 0.4)
			sr = sr.lerp(Vector3(-5, 0, -6), c)
			sl = sl.lerp(Vector3(-5, 0, 6), c)
			er = lerpf(er, -5.0, c)
			el = lerpf(el, -5.0, c)
			lean = 18.0 * c
			ala = -0.6 * c
			gira_v = 0.0
	if hit_t > 0.0:
		lean -= 10.0 * sin(hit_t * PI)
	var k2 := minf(1.0, delta * 9.0) if delta > 0.0 else 1.0
	_sh["r"] = (_sh["r"] as Vector3).lerp(sr, k2)
	_sh["l"] = (_sh["l"] as Vector3).lerp(sl, k2)
	_el["r"] = lerpf(_el["r"], er, k2)
	_el["l"] = lerpf(_el["l"], el, k2)
	_lean = lerpf(_lean, lean, k2)
	_ala = lerpf(_ala, ala, minf(1.0, delta * 4.0) if delta > 0.0 else 1.0)
	_libro_su = lerpf(_libro_su, su, minf(1.0, delta * 3.0) if delta > 0.0 else 1.0)
	# fluttua: sale e scende piano, il corpo ondeggia appena
	var bob := sin(t * 1.1) * 0.15
	corpo.position = Vector3(0, HOVER + bob - sink, 0)
	corpo.rotation_degrees = Vector3(_lean, 0, sin(t * 0.7) * 1.5)
	for s in ["r", "l"]:
		var sx := -1.0 if s == "r" else 1.0
		var b := _sh[s] as Vector3
		(spalla[s] as Node3D).rotation_degrees = Vector3(b.x, b.y + sin(t * 0.9 + sx) * 2.0, b.z)
		(gomito[s] as Node3D).rotation_degrees = Vector3(_el[s], 0, 0)
		(mano[s] as Node3D).rotation_degrees = Vector3(-10, sx * -20.0, 0)
		var ala_n := ali[s] as Node3D
		var fl := sin(t * (1.6 + fase2 * 1.5)) * (4.0 + fase2 * 4.0)
		ala_n.rotation_degrees = Vector3(0, sx * (-20.0 + _ala * 22.0 + fl * 0.4), sx * (8.0 + _ala * 18.0 + fl))
	# la testa guarda il giocatore (entro i limiti del collo)
	var lp := corpo.global_transform.affine_inverse() * look_at_pos - testa.position
	var yaw := clampf(atan2(lp.x, lp.z), -0.6, 0.6)
	var pit := clampf(atan2(lp.y, Vector2(lp.x, lp.z).length()), -0.5, 0.3)
	if anim == "aspetta":
		pit = -0.25
	_head = _head.lerp(Vector2(yaw, pit), minf(1.0, delta * 4.0) if delta > 0.0 else 1.0)
	testa.rotation = Vector3(-_head.y, _head.x, 0)
	# il registro: davanti al petto, aperto verso il giocatore; sale e brilla quando legge
	if not libro_libero:
		var gp := corpo.global_transform * Vector3(0, 4.1 + _libro_su * 1.4 + sin(t * 1.7) * 0.08, 1.75 + _libro_su * 0.6)
		registro.global_position = gp
		var to := look_at_pos - gp
		var ry := atan2(to.x, to.z)
		# aperto in orizzontale (come su un leggio invisibile): da sotto se ne vede solo il taglio sottile
		registro.global_rotation = Vector3(-PI * 0.5 + 0.12, ry, sin(t * 1.3) * 0.04)
	pagina_gira.rotation.y = -PI * fmod(t * gira_v * 0.5, 1.0) if gira_v > 0.0 else pagina_gira.rotation.y
	luce_libro.light_energy = 1.2 + charge * 5.0 + fase2 * 2.0 + _libro_su * 2.0
	# fase 2: l'aura di luce, il marmo si accende d'oro, le pagine girano veloci
	aura.emitting = fase2 > 0.3 and sink < 0.5
	(mats["marmo"] as StandardMaterial3D).emission_energy_multiplier = fase2 * (0.12 + 0.05 * sin(t * 4.0)) + flash_t * 1.4
	(mats["benda"] as StandardMaterial3D).emission_energy_multiplier = 0.4 + fase2 * 2.0 + charge * 2.0
	vortice.speed_scale = 1.0 + fase2 * 1.5
	if skel != null:
		_place_modello()
		mod_mat.emission_energy_multiplier = (mats["marmo"] as StandardMaterial3D).emission_energy_multiplier * 1.4


# ------------------------------------------------------------ modello 3D vero (con scheletro)
# Se c'e' il modello, la statua fatta a mano resta invisibile e fa solo da "regista": spalle, gomiti,
# polsi, busto e testa muovono le ossa del modello. Registro, timbro, aureola e luci restano quelli di qui.

const UmanoVero := preload("res://umano_vero.gd")
const MOD_NOME := "archivista"
const MOD_K := 3.75                 # il modello e' alto 1.9: diventa una statua di 7 metri
var skel: Skeleton3D
var mod_mat: StandardMaterial3D
var _par: Array[int] = []
var _rest: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _bn := {}
var _fing_l := {}
var _palm_l := {}


func _build_modello() -> void:
	if not UmanoVero.esiste(MOD_NOME):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(UmanoVero.DIR + MOD_NOME + "_ossa.json"))
	if not (data is Array):
		return
	skel = Skeleton3D.new()
	corpo.add_child(skel)
	var sk := Skin.new()
	for i in data.size():
		var b: Dictionary = data[i]
		skel.add_bone(b["name"])
		_bn[b["name"]] = i
		_par.append(int(b["parent"]))
		_rest.append(UmanoVero._xf(b["rest"]))
		sk.add_bind(i, UmanoVero._xf(b["bind"]))
	for i in data.size():
		skel.set_bone_parent(i, _par[i])
		skel.set_bone_rest(i, _rest[i])
		skel.reset_bone_pose(i)
		_rest_g.append(_rest[i] if _par[i] < 0 else _rest_g[_par[i]] * _rest[i])
	var hips: Vector3 = _rest_g[0].origin
	skel.scale = Vector3.ONE * MOD_K
	skel.position = Vector3(-hips.x, 0.0, -hips.z) * MOD_K
	for s in ["r", "l"]:
		var lt := "Right" if s == "r" else "Left"
		var h: Transform3D = _rest_g[_bn[lt + "Hand"]]
		var fing := _rest_g[_bn[lt + "HandMiddle1"]].origin - h.origin
		var side := _rest_g[_bn[lt + "HandIndex1"]].origin - _rest_g[_bn[lt + "HandPinky1"]].origin
		var palm := fing.cross(side) * (1.0 if s == "l" else -1.0)
		palm = (palm - fing.normalized() * palm.dot(fing.normalized())).normalized()
		var inv := h.basis.orthonormalized().inverse()
		_fing_l[s] = (inv * fing).normalized()
		_palm_l[s] = (inv * palm).normalized()
	mod_mat = UmanoVero.materiale(MOD_NOME).duplicate()
	mod_mat.emission_enabled = true
	mod_mat.emission = Color(1.0, 0.82, 0.5)
	mod_mat.emission_texture = mod_mat.albedo_texture
	mod_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mod_mat.emission_energy_multiplier = 0.0
	mod_mat.rim_enabled = true
	mod_mat.rim = 0.2
	mod_mat.rim_tint = 0.6
	var mi := MeshInstance3D.new()
	mi.mesh = load(UmanoVero.DIR + MOD_NOME + "_rig.res")
	mi.material_override = mod_mat
	skel.add_child(mi)
	mi.skin = sk
	mi.skeleton = NodePath("..")
	# la statua fatta a mano non si vede piu' (restano timbro, aureola, aura)
	_nascondi(corpo, [skel, timbro, aureola, aura, testa.get_child(testa.get_child_count() - 1)])


func _nascondi(n: Node, tieni: Array) -> void:
	for c in n.get_children():
		if c in tieni:
			continue
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visible = false
		_nascondi(c, tieni)


func _place_modello() -> void:
	var n := _rest.size()
	var g: Array[Transform3D] = []
	g.resize(n)
	var hq := Quaternion(Basis.from_euler(testa.rotation))
	var q_hd := Quaternion.IDENTITY.slerp(hq, 0.5)
	var arm_j := {}
	var inv_k := 1.0 / MOD_K
	for i in n:
		var nm := skel.get_bone_name(i)
		if i == 0:
			g[0] = _rest[0]
			continue
		g[i] = g[_par[i]] * _rest[i]
		match nm:
			"Neck", "Head":
				g[i].basis = Basis(q_hd) * g[i].basis
			"LeftArm", "RightArm":
				var s := "l" if nm == "LeftArm" else "r"
				var sx := 1.0 if s == "l" else -1.0
				var sh := g[i].origin
				var l1 := _rest[i + 1].origin.length()
				var l2 := _rest[i + 2].origin.length()
				# polso della statua fatta a mano, in proporzione al braccio vero
				var sp := spalla[s] as Node3D
				var gm := gomito[s] as Node3D
				var wrist := sp.transform * (gm.transform * Vector3(0, -1.42, 0))
				var tgt := sh + (wrist - sp.position) * inv_k * ((l1 + l2) / 2.72)
				var pole := sh + Vector3(sx * 0.5, -0.5, -0.5)
				var j: Array = A_ik(sh, tgt, l1, l2, pole)
				arm_j[s] = j
				g[i].basis = UmanoVero._aim(g[i].basis, g[i].basis * _rest[i + 1].origin, j[0] - sh)
			"LeftForeArm", "RightForeArm":
				var j: Array = arm_j["l" if nm == "LeftForeArm" else "r"]
				g[i].basis = UmanoVero._aim(g[i].basis, g[i].basis * _rest[i + 1].origin, j[1] - g[i].origin)
			"LeftHand", "RightHand":
				var s := "l" if nm == "LeftHand" else "r"
				var sp := spalla[s] as Node3D
				var gm := gomito[s] as Node3D
				var mb: Basis = (sp.basis * gm.basis * Basis.from_euler((mano[s] as Node3D).rotation)).orthonormalized()
				var want_f := -mb.y
				var want_p := -mb.z
				var fl: Vector3 = _fing_l[s]
				var pl: Vector3 = _palm_l[s]
				var ml := Basis(fl, pl, fl.cross(pl).normalized())
				var mt := Basis(want_f, want_p, want_f.cross(want_p).normalized())
				g[i].basis = (mt * ml.inverse()).orthonormalized()
			_:
				# la destra stringe il timbro
				if nm.begins_with("RightHand") and nm.length() > 9:
					var hb: Basis = g[_bn["RightHand"]].basis
					var ax: Vector3 = (hb * (_fing_l["r"] as Vector3).cross(_palm_l["r"])).normalized()
					var c := 1.0 if not nm.contains("Thumb") else 0.45
					g[i].basis = Basis(ax, c * 0.8) * g[i].basis
	for i in n:
		var loc: Transform3D = g[i] if _par[i] < 0 else g[_par[i]].affine_inverse() * g[i]
		skel.set_bone_pose_position(i, loc.origin)
		skel.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())
	# le mani fatte a mano (col timbro e da dove partono le pagine) seguono quelle vere
	for s in ["r", "l"]:
		var hg: Transform3D = g[_bn["RightHand" if s == "r" else "LeftHand"]]
		var mn := mano[s] as Node3D
		mn.global_position = corpo.global_transform * (skel.position + hg.origin * MOD_K)


static func A_ik(a: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	return UmanoVero.A.ik(a, target, l1, l2, pole)
