extends Node3D
# LUCIFERO, il boss in fondo all'Inferno (livello 13, arena in lucifero3d.gd).
# Tutto costruito col codice: torso muscoloso con la pelle da demone, gambe da caprone (ginocchio in
# avanti, garretto, zoccoli), corna di montone, ali da pipistrello, coda con la punta a picca.
# Il FORCONE da diavolo (tre rebbi con le punte a freccia) e la coda biforcuta. Dettagli ironici: sul petto ha il
# tatuaggio "MAMMA" col cuore, e all'orecchio un auricolare bluetooth (e' sempre in attesa col servizio clienti).
#
# Coordinate del corpo (prima della scala BODY_SCALE): piedi a y = 0, guarda verso +Z.
# Il SUO lato destro e' -X (la mano destra tiene il forchettone).
# Il livello imposta: anim (play()), walk (0..1), look_at_pos (dove guardare), fase2 (aura di fuoco).

const Forme := preload("res://forme.gd")
const A := preload("res://anatomia.gd")
const Fuoco := preload("res://fuoco.gd")

const BODY_SCALE := 3.0
const PELVIS_Y := 0.98
const UPPER := 0.32
const FORE := 0.3
const THIGH := 0.4
const SHIN := 0.38
const META := 0.3
const TORSO_SCALE := Vector3(1.32, 1.1, 1.26)
const FORK_LEN := 2.0          # lunghezza del manico
const FORK_GRIP := 0.92        # dove lo impugna, dal fondo

# durata (s) delle animazioni a velocita' 1
const DUR := {"idle": 1.0, "walk": 1.0, "slam": 1.7, "sweep": 1.5, "sweep2": 2.3, "fireball": 1.4, "roar": 2.6,
	"jump": 1.0, "fly": 1.0, "land": 1.1, "hit": 0.45, "death": 3.2, "laugh": 2.0}

var body: Node3D
var pelvis: Node3D
var torso: Node3D
var head: Node3D
var mats := {}
var arm_mi := {}               # "r"/"l" -> [braccio, avambraccio, spalla, gomito]
var hands := {}                # "r"/"l" -> Node3D della mano
var fingers := {}              # "r"/"l" -> Array di [nodo_base, nodo_medio]
var legs := {}                 # "r"/"l" -> [coscia, stinco, metatarso, ginocchio, garretto, zoccolo]
var fork: Node3D
var fork_glow: StandardMaterial3D
var tines_tip := Vector3.ZERO
var wings := {}                # "r"/"l" -> {"bones": [...], "mem": MeshInstance3D}
var tail_mi: MeshInstance3D
var tail_tip: MeshInstance3D
var mouth_glow: MeshInstance3D
var eyes: Array = []
var led: MeshInstance3D
var aura: CPUParticles3D
var aura_light: OmniLight3D
var fireball_hand: Node3D

var anim := "idle"
var anim_t := 0.0              # secondi nell'animazione
var anim_rate := 1.0
var walk := 0.0                # 0 = fermo, 1 = cammina
var walk_ph := 0.0
var look_at_pos := Vector3.ZERO
var fase2 := 0.0               # 0 -> 1: aura di fuoco
var hit_t := 0.0
var flash_t := 0.0
var charge := 0.0              # palla di fuoco nella mano sinistra (0..1)
var air := 0.0                 # 0 = a terra (lo gestisce il livello per il salto)
var t := 0.0

# posa calcolata a ogni fotogramma
var _wr := Vector3.ZERO
var _wl := Vector3.ZERO
var _fork_dir := Vector3.UP
var _palm_l := Vector3.FORWARD
var _l_curl := 0.4
var _pitch := 0.0
var _yaw := 0.0
var _roll := 0.0
var _crouch := 0.0
var _head_pitch := 0.0
var _wing := 0.15
var _flap := 0.0
var _mouth := 0.0


# ------------------------------------------------------------ costruzione

func _ready() -> void:
	body = Node3D.new()
	body.scale = Vector3.ONE * BODY_SCALE
	add_child(body)
	_materials()
	pelvis = Node3D.new()
	pelvis.position = Vector3(0, PELVIS_Y, 0)
	body.add_child(pelvis)
	torso = Node3D.new()
	pelvis.add_child(torso)
	_build_torso()
	_build_head()
	_build_arms()
	_build_legs()
	_build_fork()
	_build_wings()
	tail_mi = MeshInstance3D.new()
	tail_mi.material_override = mats["pelle"]
	body.add_child(tail_mi)
	tail_tip = MeshInstance3D.new()
	tail_tip.material_override = mats["pelle"]
	body.add_child(tail_tip)
	_build_aura()
	if ResourceLoader.exists(MODELLO):
		_build_modello()
	look_at_pos = global_position + Vector3(0, 2, 10)
	_update_pose(0.0)


func _materials() -> void:
	var skin := Forme.mat("pelle_lucifero2", "pelle_demone", {"albedo_color": Color(0.7, 0.52, 0.5), "uv1_triplanar": true, "uv1_scale": Vector3(5.5, 5.5, 5.5), "normal_scale": 1.7,
		"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.15, "subsurf_scatter_skin_mode": true,
		"rim_enabled": true, "rim": 0.2, "rim_tint": 0.7})
	skin.emission_enabled = true
	skin.emission = Color(1.0, 0.45, 0.1)
	skin.emission_texture = Forme.tex("pelle_demone_e.png")
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission_energy_multiplier = 0.0
	mats["pelle"] = skin
	mats["pelo"] = Forme.mat("pelo_lucifero4", "pelo_capra", {"albedo_color": Color(0.72, 0.52, 0.4), "uv1_scale": Vector3(4, 2, 1), "normal_scale": 2.0, "rim_enabled": true, "rim": 0.5, "rim_tint": 0.3})
	mats["pelo_tri"] = Forme.mat("pelo_lucifero_tri4", "pelo_capra", {"albedo_color": Color(0.66, 0.48, 0.37), "uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5), "normal_scale": 1.4})
	mats["corno"] = Forme.mat("corno_lucifero3", "corno", {"albedo_color": Color(0.36, 0.31, 0.28), "uv1_scale": Vector3(1, 3, 1), "normal_scale": 1.8, "roughness": 0.72})
	mats["artiglio"] = Forme.mat("artiglio_lucifero", "", {"albedo_color": Color(0.05, 0.04, 0.04), "roughness": 0.25, "metallic_specular": 0.8, "liscio": true})
	mats["zoccolo"] = Forme.mat("zoccolo_lucifero2", "corno", {"albedo_color": Color(0.07, 0.06, 0.06), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "roughness": 0.32, "clearcoat_enabled": true, "clearcoat": 0.4})
	mats["occhio"] = Forme.mat("occhio_lucifero2", "", {"albedo_color": Color(1.0, 0.85, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.75, 0.15),
		"emission_energy_multiplier": 6.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	mats["nero"] = Forme.mat("pupilla_lucifero", "", {"albedo_color": Color(0.0, 0.0, 0.0), "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	mats["bocca"] = Forme.mat("bocca_lucifero2", "", {"albedo_color": Color(0.06, 0.0, 0.0), "emission_enabled": true, "emission": Color(1.0, 0.35, 0.05),
		"emission_energy_multiplier": 0.0})
	mats["dente"] = Forme.mat("dente_lucifero", "", {"albedo_color": Color(0.9, 0.85, 0.7), "roughness": 0.3, "liscio": true})
	var mem := Forme.mat("membrana_ali", "pelle_demone", {"albedo_color": Color(0.32, 0.17, 0.15), "metallic_specular": 0.15, "uv1_triplanar": true, "uv1_scale": Vector3(2.5, 2.5, 2.5),
		"cull_mode": BaseMaterial3D.CULL_DISABLED, "backlight_enabled": true, "backlight": Color(0.45, 0.08, 0.02), "roughness": 0.7})
	mats["membrana"] = mem
	mats["ferro"] = Forme.mat("ferro_forchettone", "acciaio", {"albedo_color": Color(0.22, 0.2, 0.2), "metallic": 0.9, "roughness": 0.45, "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)})
	mats["cuoio"] = Forme.mat("perizoma_lucifero2", "pelle_demone", {"albedo_color": Color(0.42, 0.3, 0.24), "roughness": 0.8, "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3),
		"normal_scale": 1.2, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	mats["oro"] = Forme.mat("oro_forchettone", "", {"albedo_color": Color(0.85, 0.62, 0.25), "metallic": 1.0, "roughness": 0.28})


# arto muscoloso lungo Y, centrato: prof = [[t (0 = fondo, 1 = cima), raggio x, raggio z], ...]
func _limb(key: String, length: float, prof: Array, sides: int = 22, shag: float = 0.0) -> ArrayMesh:
	var secs: Array = []
	var rows := 26
	for j in rows + 1:
		var u := float(j) / float(rows)
		var rx := 0.0
		var rz := 0.0
		for k in prof.size() - 1:
			var a: Array = prof[k]
			var b: Array = prof[k + 1]
			if u >= float(a[0]) and u <= float(b[0]):
				var f := smoothstep(float(a[0]), float(b[0]), u)
				rx = lerpf(float(a[1]), float(b[1]), f)
				rz = lerpf(float(a[2]), float(b[2]), f)
		var endk := lerpf(0.6, 1.0, sqrt(clampf(minf(u, 1.0 - u) / 0.04, 0.0, 1.0)))
		var ring := PackedVector3Array()
		for i in sides:
			var an := TAU * float(i) / float(sides)
			var sh := 1.0
			if shag > 0.0:
				sh += shag * (0.6 * sin(an * 7.0 + u * 13.0) + 0.4 * sin(an * 13.0 - u * 29.0 + 1.3))
			ring.append(Vector3(cos(an) * rx * endk * sh, (u - 0.5) * length, sin(an) * rz * endk * sh))
		secs.append(ring)
	return Forme.loft(key, secs, true, true, 0.25, true)


# tubo che si assottiglia lungo un percorso (corna, coda, ossa delle ali)
func _sweep(key: String, path: Array, radii: Array, sides: int = 14, ridges: float = 0.0) -> ArrayMesh:
	var secs: Array = []
	var prev_n := Vector3.ZERO
	for i in path.size():
		var p: Vector3 = path[i]
		var tng: Vector3
		if i == 0:
			tng = (path[1] - path[0]).normalized()
		elif i == path.size() - 1:
			tng = (path[i] - path[i - 1]).normalized()
		else:
			tng = (path[i + 1] - path[i - 1]).normalized()
		var nrm := prev_n
		if nrm == Vector3.ZERO or absf(nrm.dot(tng)) > 0.99:
			nrm = Vector3.UP if absf(tng.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		nrm = (nrm - tng * nrm.dot(tng)).normalized()
		prev_n = nrm
		var bin := tng.cross(nrm)
		var r: float = radii[i]
		if ridges > 0.0:
			r *= 1.0 + ridges * pow(0.5 + 0.5 * sin(float(i) * 1.9), 3.0)
		var ring := PackedVector3Array()
		for k in sides:
			var an := TAU * float(k) / float(sides)
			ring.append(p + (nrm * cos(an) + bin * sin(an)) * r)
		secs.append(ring)
	return Forme.loft(key, secs, true, true, 1.0, false)


func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	return Forme.mi(parent, mesh, mat, pos, rot, scl, true)


func _build_torso() -> void:
	var skin: Material = mats["pelle"]
	var tb := Node3D.new()
	tb.scale = TORSO_SCALE
	torso.add_child(tb)
	# busto da culturista in un pezzo solo: i muscoli sono rilievi della stessa pelle (niente palline appiccicate)
	_mi(tb, _torso_mesh(), skin)
	# tatuaggio "MAMMA" sul pettorale sinistro (il suo sinistro: +X)
	var tat := StandardMaterial3D.new()
	tat.albedo_texture = Forme.tex("tatuaggio_mamma.png")
	tat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tat.roughness = 0.6
	tat.render_priority = 1
	_mi(tb, _tattoo_mesh(), tat)
	# gonnellino di pelo da caprone attorno ai fianchi (copre l'attacco delle gambe), sotto il perizoma
	var fur_prof := Forme.pts([[0.17, 0.08], [0.2, 0.0], [0.225, -0.08], [0.225, -0.13], [0.18, -0.17], [0.0, -0.18]])
	_mi(pelvis, Forme.lathe("pelo_fianchi_luc2", fur_prof, 48, 1.0, 0.14, 19), mats["pelo"], Vector3(0, 0.0, -0.01), Vector3.ZERO, Vector3(1.0, 1.0, 0.85))
	_build_loincloth()


# profilo del busto: [y, mezza larghezza, mezza profondita']
const TORSO_PROF := [[-0.14, 0.15, 0.11], [0.0, 0.152, 0.108], [0.11, 0.132, 0.098], [0.24, 0.148, 0.108], [0.36, 0.178, 0.122],
	[0.45, 0.185, 0.118], [0.51, 0.16, 0.105], [0.56, 0.118, 0.09], [0.61, 0.082, 0.078], [0.67, 0.07, 0.07], [0.76, 0.064, 0.066]]


static func _g2(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float:
	return exp(-(pow((x - cx) / sx, 2.0) + pow((y - cy) / sy, 2.0)))


# punto della pelle del busto all'altezza y e angolo an (an = PI/2 davanti, +Z)
static func torso_point(y: float, an: float) -> Vector3:
	var rx := 0.0
	var rz := 0.0
	for k in TORSO_PROF.size() - 1:
		var a: Array = TORSO_PROF[k]
		var b: Array = TORSO_PROF[k + 1]
		if y >= float(a[0]) and y <= float(b[0]):
			var f := smoothstep(float(a[0]), float(b[0]), y)
			rx = lerpf(float(a[1]), float(b[1]), f)
			rz = lerpf(float(a[2]), float(b[2]), f)
	var c := cos(an)
	var sn := sin(an)
	# sezione un po' squadrata (petto piatto e largo, schiena larga)
	var sq := 0.82
	var px := signf(c) * pow(absf(c), sq) * rx
	var pz := signf(sn) * pow(absf(sn), sq) * rz
	var x := px
	var ax := absf(x)
	var front := clampf(sn * 1.4, 0.0, 1.0)
	var back := clampf(-sn * 1.4, 0.0, 1.0)
	var side := 1.0 - absf(sn)
	var bump := 0.0
	# pettorali: pieni in alto, bordo inferiore netto
	var pec_sy := 0.06 if y > 0.39 else 0.032
	bump += 0.038 * _g2(ax, y, 0.078, 0.39, 0.07, pec_sy) * front
	bump -= 0.01 * _g2(ax, y, 0.0, 0.39, 0.012, 0.08) * front              # solco tra i pettorali
	# addominali: 3 file per lato, con la linea alba in mezzo
	for r in 3:
		bump += 0.013 * _g2(ax, y, 0.034, 0.275 - float(r) * 0.065, 0.022, 0.024) * front
	bump += 0.009 * _g2(ax, y, 0.03, 0.08, 0.025, 0.04) * front
	bump -= 0.006 * _g2(ax, y, 0.0, 0.18, 0.008, 0.16) * front
	# obliqui e dentato sul fianco
	bump += 0.01 * _g2(absf(pz), y, 0.03, 0.12, 0.06, 0.06) * side
	for r in 3:
		bump += 0.006 * _g2(absf(pz), y, 0.05, 0.25 + float(r) * 0.04, 0.02, 0.014) * side * float(sn > 0.0)
	# schiena: trapezi gonfi, scapole, dorsali, solco della colonna
	bump += 0.03 * _g2(ax, y, 0.07, 0.55, 0.07, 0.05) * clampf(1.0 - front, 0.0, 1.0)
	bump += 0.02 * _g2(ax, y, 0.085, 0.44, 0.05, 0.05) * back
	bump += 0.022 * _g2(ax, y, 0.13, 0.33, 0.05, 0.09) * back
	bump -= 0.012 * _g2(ax, y, 0.0, 0.3, 0.012, 0.25) * back
	# trapezio che sale verso il collo anche davanti (collo taurino)
	bump += 0.012 * _g2(ax, y, 0.07, 0.6, 0.04, 0.03) * front
	# clavicole
	bump += 0.006 * _g2(ax, y - 0.07 * ax, 0.07, 0.49, 0.05, 0.008) * front
	var nrm := Vector3(px / maxf(rx, 0.001), 0.0, pz / maxf(rz, 0.001)).normalized()
	return Vector3(px, y, pz) + nrm * bump


func _torso_mesh() -> ArrayMesh:
	var secs: Array = []
	var y0 := -0.14
	var y1 := 0.76
	var rows := 80
	var n := 56
	for j in rows + 1:
		var y := lerpf(y0, y1, float(j) / float(rows))
		var ring := PackedVector3Array()
		for i in n:
			ring.append(torso_point(y, TAU * float(i) / float(n)))
		secs.append(ring)
	return Forme.loft("busto_lucifero2", secs, true, true, 0.25, true)


# pellicola del tatuaggio adagiata sulla pelle del pettorale sinistro
func _tattoo_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var grid: Array = []
	for j in n + 1:
		var row: Array = []
		for i in n + 1:
			var u := float(i) / float(n)
			var v := float(j) / float(n)
			var x := 0.072 + (u - 0.5) * 0.12
			var y := 0.4 + (0.5 - v) * 0.1
			# cerco l'angolo davanti con quella x
			var lo := 0.0
			var hi := PI * 0.5
			for it in 22:
				var mid := (lo + hi) * 0.5
				if torso_point(y, mid).x > x:
					lo = mid
				else:
					hi = mid
			var an := (lo + hi) * 0.5
			var p := torso_point(y, an)
			var p2 := torso_point(y, an + 0.01)
			var p3 := torso_point(y + 0.005, an)
			var nr := (p3 - p).cross(p2 - p).normalized()
			if nr.z < 0.0:
				nr = -nr
			row.append([p + nr * 0.0025, Vector2(u, v), nr])
		grid.append(row)
	for j in n:
		for i in n:
			for q in [grid[j][i], grid[j][i + 1], grid[j + 1][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]:
				st.set_uv(q[1])
				st.set_normal(q[2])
				st.add_vertex(q[0])
	return st.commit()


# perizoma di cuoio strappato: cintura, due pannelli (davanti e dietro) e qualche striscia sui fianchi
var cloth_front: Node3D
var cloth_back: Node3D


func _cloth_panel(key: String, w: float, l: float, seed_: int, wrap: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var nx := 10
	var ny := 8
	# fondo sfrangiato: ogni colonna ha la sua lunghezza
	var lens: Array = []
	for i in nx + 1:
		var u := float(i) / float(nx)
		var tooth := 0.75 + 0.25 * float(i % 2) + rng.randf_range(-0.12, 0.12)
		lens.append(l * (1.0 - 0.18 * pow(absf(u - 0.5) * 2.0, 2.0)) * tooth)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g: Array = []
	for j in ny + 1:
		var row: Array = []
		var v := float(j) / float(ny)
		for i in nx + 1:
			var u := float(i) / float(nx)
			var x := (u - 0.5) * w * (1.0 + 0.25 * v)
			var y := -v * float(lens[i])
			var z := -wrap * x * x + 0.04 * v * v + 0.006 * sin(u * 17.0 + float(seed_)) * v
			row.append([Vector3(x, y, z), Vector2(u * w * 4.0, v * l * 4.0)])
		g.append(row)
	for j in ny:
		for i in nx:
			for q in [g[j][i], g[j][i + 1], g[j + 1][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]:
				st.set_uv(q[1])
				st.add_vertex(q[0])
	st.generate_normals()
	return st.commit()


func _build_loincloth() -> void:
	var cu: Material = mats["cuoio"]
	# cintura di cuoio con la fibbia a teschio di capra (osso)
	var belt_prof := Forme.pts([[0.2, 0.035], [0.205, 0.0], [0.2, -0.035]])
	_mi(pelvis, Forme.lathe("cintura_luc", belt_prof, 48, 1.0), cu, Vector3(0, 0.07, -0.01), Vector3.ZERO, Vector3(1.0, 1.0, 0.92))
	_mi(pelvis, Forme.sphere(1.0, 14), mats["dente"], Vector3(0, 0.07, 0.18), Vector3.ZERO, Vector3(0.035, 0.04, 0.018))
	for sx in [-1.0, 1.0]:
		_mi(pelvis, Forme.sphere(1.0, 8), mats["nero"], Vector3(sx * 0.012, 0.078, 0.195), Vector3.ZERO, Vector3(0.008, 0.009, 0.004))
	cloth_front = Node3D.new()
	cloth_front.position = Vector3(0, 0.05, 0.2)
	pelvis.add_child(cloth_front)
	_mi(cloth_front, _cloth_panel("perizoma_davanti", 0.2, 0.34, 7, 1.2), cu)
	cloth_back = Node3D.new()
	cloth_back.position = Vector3(0, 0.05, -0.2)
	cloth_back.rotation.y = PI
	pelvis.add_child(cloth_back)
	_mi(cloth_back, _cloth_panel("perizoma_dietro", 0.24, 0.36, 3, 1.0), cu)
	# strisce sui fianchi
	for sx in [-1.0, 1.0]:
		var sd := Node3D.new()
		sd.position = Vector3(sx * 0.215, 0.05, 0.03)
		sd.rotation = Vector3(0, sx * 1.25, sx * 0.08)
		pelvis.add_child(sd)
		_mi(sd, _cloth_panel("perizoma_lato_%d" % int(sx), 0.1, 0.22, 11 + int(sx), 0.0), cu)


func _head_mesh() -> ArrayMesh:
	var secs: Array = []
	var rows := 30
	var n := 40
	for j in rows + 1:
		var lat := lerpf(-1.45, 1.45, float(j) / float(rows))
		var y := sin(lat)
		var rr := cos(lat)
		var ring := PackedVector3Array()
		for i in n:
			var an := TAU * float(i) / float(n)
			var d := Vector3(cos(an) * rr, y, sin(an) * rr)
			var fr := clampf(d.z, 0.0, 1.0)
			var fr2 := fr * fr
			var bump := 0.0
			# arcata sopraccigliare pesante, a V (sguardo cattivo): piu' bassa verso il naso
			bump += 0.036 * exp(-pow((d.y - 0.2 + 0.09 * (0.5 - absf(d.x))) / 0.07, 2.0)) * fr2 * (1.0 - 0.4 * absf(d.x))
			bump -= 0.02 * exp(-(pow((absf(d.x) - 0.36) / 0.13, 2.0) + pow((d.y - 0.08) / 0.09, 2.0))) * fr   # orbite
			bump += 0.042 * exp(-(pow(d.x / 0.1, 2.0) + pow((d.y + 0.04) / 0.13, 2.0))) * fr2        # naso
			bump += 0.026 * exp(-(pow((absf(d.x) - 0.55) / 0.14, 2.0) + pow((d.y + 0.02) / 0.09, 2.0))) # zigomi alti
			bump -= 0.014 * exp(-(pow((absf(d.x) - 0.5) / 0.14, 2.0) + pow((d.y + 0.25) / 0.1, 2.0))) * fr  # guance scavate
			bump += 0.02 * exp(-(pow((absf(d.x) - 0.62) / 0.12, 2.0) + pow((d.y + 0.55) / 0.12, 2.0)))   # angolo della mascella
			bump -= 0.008 * exp(-(pow(d.x / 0.35, 2.0) + pow((d.y + 0.33) / 0.035, 2.0))) * fr        # bocca
			var p := Vector3(d.x * 0.108, d.y * 0.124, d.z * 0.112)
			# cranio meno a uovo: la calotta e la nuca piu' basse
			if d.y > 0.0:
				p.y *= lerpf(1.0, 0.86, d.y)
			p.z *= lerpf(1.0, 0.9, clampf(-d.z, 0.0, 1.0))
			# mascella larga e mento lungo e appuntito
			var low := smoothstep(-0.05, -0.75, d.y)
			p.x *= lerpf(1.0, 0.97, low) * (1.0 + 0.1 * smoothstep(0.1, -0.35, d.y) * (1.0 - low))
			p.z += 0.03 * low * fr
			p.y -= 0.03 * smoothstep(-0.6, -1.0, d.y) * fr
			p += d * bump
			ring.append(p)
		secs.append(ring)
	return Forme.loft("testa_lucifero3", secs, true, true, 0.3, true)


func _build_head() -> void:
	var skin: Material = mats["pelle"]
	head = Node3D.new()
	head.position = Vector3(0, 0.0, 0)
	torso.add_child(head)
	var hh := Node3D.new()
	hh.position = Vector3(0, 0.15, 0.015)
	hh.scale = Vector3.ONE * 1.24
	head.add_child(hh)
	_mi(hh, _head_mesh(), skin)
	for sx in [-1.0, 1.0]:
		# occhi gialli con la pupilla a fessura, incavati sotto l'arcata
		var e := _mi(hh, Forme.sphere(1.0, 14), mats["occhio"], Vector3(sx * 0.036, 0.013, 0.094), Vector3(0, 0, sx * -18.0), Vector3(0.02, 0.0105, 0.008))
		eyes.append(e)
		_mi(hh, Forme.box(0.0035, 0.017, 0.004), mats["nero"], Vector3(sx * 0.036, 0.013, 0.1))
		# orecchie a punta, all'indietro
		var ear := Node3D.new()
		ear.position = Vector3(sx * 0.098, 0.005, -0.01)
		ear.rotation_degrees = Vector3(-35, sx * 30.0, sx * -40.0)
		hh.add_child(ear)
		_mi(ear, Forme.cyl(0.0, 0.022, 0.1, 12), skin, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.35))
		# zanne
		_mi(hh, Forme.cyl(0.0, 0.006, 0.03, 8), mats["dente"], Vector3(sx * 0.022, -0.048, 0.098), Vector3(180, 0, sx * 6.0))
		# corna da caprone: escono dalla fronte, salgono e piegano all'indietro aprendosi, punta che torna un po' su
		var path: Array = []
		var radii: Array = []
		var hp := Vector3(0.042, 0.085, 0.035)
		var steps := 34
		for i in steps + 1:
			var u := float(i) / float(steps)
			path.append(Vector3((hp.x + 0.1 * u + 0.05 * u * u) * sx, hp.y, hp.z))
			radii.append(lerpf(0.038, 0.004, pow(u, 1.1)))
			var th := lerpf(-0.2, 2.15, pow(u, 0.9)) - 0.5 * smoothstep(0.75, 1.0, u)
			hp += Vector3(0, cos(th), -sin(th)) * (0.5 / float(steps))
		_mi(hh, _sweep("corno_luc2_%d" % int(sx), path, radii, 16, 0.12), mats["corno"])
	# auricolare bluetooth all'orecchio sinistro (+X), con la lucina blu
	var ear_piece := Node3D.new()
	ear_piece.position = Vector3(0.1, -0.005, 0.01)
	hh.add_child(ear_piece)
	_mi(ear_piece, Forme.capsule(0.009, 0.045), Forme.mat("auricolare", "", {"albedo_color": Color(0.05, 0.05, 0.06), "roughness": 0.2, "liscio": true}), Vector3(0.004, -0.01, 0.012), Vector3(70, 0, 0))
	led = _mi(ear_piece, Forme.sphere(0.0035, 8), Forme.mat("led_auricolare", "", {"albedo_color": Color(0.2, 0.5, 1.0), "emission_enabled": true,
		"emission": Color(0.2, 0.5, 1.0), "emission_energy_multiplier": 8.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED}), Vector3(0.014, -0.008, 0.03))
	# bocca (si accende di fuoco quando ruggisce), pizzetto nero
	mouth_glow = _mi(hh, Forme.sphere(1.0, 18), mats["bocca"], Vector3(0, -0.046, 0.1), Vector3.ZERO, Vector3(0.04, 0.007, 0.02))
	# ghigno: fila di denti aguzzi lungo la bocca, pieghe delle guance, solco tra le sopracciglia
	for i in 9:
		var u := float(i) / 8.0 * 2.0 - 1.0
		var tp := Vector3(u * 0.03, -0.041 + u * u * 0.006, 0.113 - u * u * 0.012)
		_mi(hh, Forme.cyl(0.0, 0.0045, 0.012, 6), mats["dente"], tp, Vector3(180, 0, 0))
	for sx in [-1.0, 1.0]:
		_mi(hh, Forme.capsule(0.0055, 0.055), skin, Vector3(sx * 0.03, -0.022, 0.1), Vector3(-15, 0, sx * -32.0))
	_mi(hh, Forme.cyl(0.0, 0.022, 0.1, 12), mats["pelo_tri"], Vector3(0, -0.13, 0.085), Vector3(160, 0, 0), Vector3(1.0, 1.0, 0.7))


func _build_arms() -> void:
	var skin: Material = mats["pelle"]
	for s in ["r", "l"]:
		var up := _mi(torso, _limb("braccio_luc2", UPPER, [[0.0, 0.055, 0.05], [0.3, 0.068, 0.072], [0.55, 0.074, 0.084], [0.85, 0.078, 0.08], [1.0, 0.075, 0.075]]), skin)
		var fo := _mi(torso, _limb("avambraccio_luc2", FORE, [[0.0, 0.036, 0.03], [0.5, 0.055, 0.046], [0.78, 0.064, 0.054], [1.0, 0.056, 0.05]]), skin)
		var sh := _mi(torso, Forme.sphere(1.0, 22), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.07, 0.072, 0.07))
		var el := _mi(torso, Forme.sphere(1.0, 14), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.056, 0.056, 0.056))
		arm_mi[s] = [up, fo, sh, el]
		hands[s] = _build_hand(s)


# mano a quattro dita con gli artigli: Y = verso le dita, +Z = palmo
func _build_hand(s: String) -> Node3D:
	var skin: Material = mats["pelle"]
	var h := Node3D.new()
	torso.add_child(h)
	_mi(h, Forme.sphere(1.0, 16), skin, Vector3(0, 0.05, 0.0), Vector3.ZERO, Vector3(0.05, 0.062, 0.026))
	var fl: Array = []
	var sx := -1.0 if s == "r" else 1.0
	for i in 4:
		var x := lerpf(-0.034, 0.034, float(i) / 3.0)
		var root := Node3D.new()
		root.position = Vector3(x, 0.098 - absf(x) * 0.35, 0.004)
		h.add_child(root)
		var l1 := 0.05 - absf(x) * 0.25
		_mi(root, Forme.capsule(0.0125, l1 + 0.025), skin, Vector3(0, l1 * 0.5, 0))
		var mid := Node3D.new()
		mid.position = Vector3(0, l1, 0)
		root.add_child(mid)
		_mi(mid, Forme.capsule(0.011, 0.05), skin, Vector3(0, 0.017, 0))
		_mi(mid, Forme.cyl(0.0, 0.009, 0.045, 8), mats["artiglio"], Vector3(0, 0.05, 0.003), Vector3(12, 0, 0))
		fl.append([root, mid])
	# pollice sul lato verso il corpo
	var th := Node3D.new()
	th.position = Vector3(-0.045 * sx, 0.035, 0.012)
	th.rotation_degrees = Vector3(35, 0, 35.0 * sx)
	h.add_child(th)
	_mi(th, Forme.capsule(0.014, 0.065), skin, Vector3(0, 0.025, 0))
	_mi(th, Forme.cyl(0.0, 0.009, 0.04, 8), mats["artiglio"], Vector3(0, 0.068, 0.004), Vector3(10, 0, 0))
	fl.append([th, null])
	fingers[s] = fl
	h.scale = Vector3.ONE * 1.25
	return h


func _build_legs() -> void:
	for s in ["r", "l"]:
		var th := _mi(body, _limb("coscia_luc", THIGH, [[0.0, 0.065, 0.07], [0.3, 0.095, 0.11], [0.75, 0.14, 0.15], [1.0, 0.12, 0.125]], 28, 0.16), mats["pelo"])
		var sh := _mi(body, _limb("stinco_luc", SHIN, [[0.0, 0.04, 0.045], [0.5, 0.05, 0.06], [0.85, 0.068, 0.075], [1.0, 0.06, 0.06]], 24, 0.16), mats["pelo"])
		var me := _mi(body, _limb("metatarso_luc", META, [[0.0, 0.034, 0.036], [0.7, 0.03, 0.032], [1.0, 0.04, 0.04]], 20, 0.12), mats["pelo"])
		var kn := _mi(body, Forme.sphere(1.0, 14), mats["pelo"], Vector3.ZERO, Vector3.ZERO, Vector3(0.07, 0.07, 0.075))
		var hk := _mi(body, Forme.sphere(1.0, 12), mats["pelo"], Vector3.ZERO, Vector3.ZERO, Vector3(0.042, 0.042, 0.042))
		# zoccolo diviso in due, con il ciuffo di pelo sopra
		var hoof := Node3D.new()
		body.add_child(hoof)
		for side in [-1.0, 1.0]:
			_mi(hoof, Forme.sphere(1.0, 14), mats["zoccolo"], Vector3(side * 0.033, 0.03, 0.04), Vector3(0, 0, 0), Vector3(0.033, 0.035, 0.075))
		_mi(hoof, Forme.sphere(1.0, 14), mats["pelo_tri"], Vector3(0, 0.07, 0.0), Vector3.ZERO, Vector3(0.075, 0.05, 0.075))
		legs[s] = [th, sh, me, kn, hk, hoof]


func _build_fork() -> void:
	# il FORCONE del diavolo: asta di ferro nero con l'impugnatura fasciata, tre rebbi (quello centrale dritto,
	# i due laterali che si aprono e risalgono) con le punte a freccia, e uno spuntone in fondo all'asta
	fork = Node3D.new()
	torso.add_child(fork)
	_fork_geo(fork, FORK_GRIP)


func _fork_geo(root: Node3D, grip: float) -> void:
	var nero := Forme.mat("ferro_forcone", "", {"albedo_color": Color(0.09, 0.08, 0.08), "metallic": 1.0, "roughness": 0.38})
	var cuoio := Forme.mat("cuoio_forcone", "pelle", {"albedo_color": Color(0.32, 0.05, 0.03), "roughness": 0.7, "uv1_triplanar": true, "uv1_scale": Vector3(30, 30, 30)})
	_mi(root, Forme.cyl(0.02, 0.024, FORK_LEN, 14), nero, Vector3(0, FORK_LEN * 0.5, 0))
	# fascia di cuoio dove la impugna, con gli anelli d'oro ai bordi
	_mi(root, Forme.cyl(0.03, 0.03, 0.3, 14), cuoio, Vector3(0, grip, 0))
	for y in [grip - 0.16, grip + 0.16, FORK_LEN - 0.04]:
		_mi(root, Forme.cyl(0.034, 0.034, 0.03, 14), mats["oro"], Vector3(0, y, 0))
	# spuntone in fondo
	_mi(root, Forme.cyl(0.0, 0.026, 0.12, 10), nero, Vector3(0, -0.06, 0), Vector3(180, 0, 0))
	var h := FORK_LEN
	fork_glow = Forme.mat("rebbi_forcone", "", {"albedo_color": Color(0.14, 0.12, 0.12), "metallic": 0.9, "roughness": 0.3,
		"emission_enabled": true, "emission": Color(1.0, 0.3, 0.05), "emission_energy_multiplier": 0.0})
	# collare che regge i rebbi
	_mi(root, Forme.sphere(0.045, 14), nero, Vector3(0, h + 0.01, 0), Vector3.ZERO, Vector3(1.0, 0.8, 0.7))
	# rebbio centrale dritto
	_mi(root, Forme.cyl(0.013, 0.018, 0.36, 10), fork_glow, Vector3(0, h + 0.18, 0))
	# rebbi laterali: si aprono a "U" e risalgono paralleli
	for sd in [-1.0, 1.0]:
		var path := [Vector3(0, h + 0.0, 0), Vector3(sd * 0.05, h + 0.012, 0), Vector3(sd * 0.11, h + 0.045, 0), Vector3(sd * 0.15, h + 0.11, 0),
			Vector3(sd * 0.165, h + 0.2, 0), Vector3(sd * 0.165, h + 0.3, 0)]
		_mi(root, _sweep("rebbio_forcone_%d" % int(sd), path, [0.02, 0.019, 0.017, 0.015, 0.014, 0.012], 10), fork_glow)
	# punte a freccia (rombo piatto con le alette): sono quelle "da diavolo"
	for x in [-0.165, 0.0, 0.165]:
		var top := 0.3 if x != 0.0 else 0.36
		_mi(root, _arrow_mesh(0.11, 0.05, 0.016), fork_glow, Vector3(x, h + top - 0.01, 0))
	tines_tip = Vector3(0, h + 0.47, 0)


static func _arrow_mesh(length: float, half_w: float, thick: float) -> ArrayMesh:
	# punta a freccia: rombo piatto (base con le alette rivolte indietro), spessore al centro
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0, length, 0)
	var l := Vector3(-half_w, length * 0.12, 0)
	var r := Vector3(half_w, length * 0.12, 0)
	var notch := Vector3(0, length * 0.3, 0)
	var bl := Vector3(-half_w * 0.75, -length * 0.08, 0)
	var br := Vector3(half_w * 0.75, -length * 0.08, 0)
	var base := Vector3(0, 0, 0)
	var f := Vector3(0, 0, thick)
	var bk := Vector3(0, 0, -thick)
	var ctr := Vector3(0, length * 0.35, 0)
	# contorno: tip -> r -> br -> base -> bl -> l -> tip ; il centro e' rialzato (davanti) e incavato (dietro)
	var rim := [tip, r, br, base, bl, l]
	for i in rim.size():
		var a0: Vector3 = rim[i]
		var a1: Vector3 = rim[(i + 1) % rim.size()]
		st.add_vertex(ctr + f)
		st.add_vertex(a0)
		st.add_vertex(a1)
		st.add_vertex(ctr + bk)
		st.add_vertex(a1)
		st.add_vertex(a0)
	st.generate_normals()
	return st.commit()


func _build_wings() -> void:
	for s in ["r", "l"]:
		var bones: Array = []
		for i in 5:
			var len: float = [0.55, 0.68, 0.9, 1.05, 0.8][i]
			var r0: float = [0.03, 0.024, 0.014, 0.014, 0.013][i]
			var mi := _mi(torso, _limb("osso_ala_%d" % i, len, [[0.0, r0 * 0.5, r0 * 0.5], [0.15, r0 * 0.7, r0 * 0.7], [1.0, r0, r0]], 10), mats["pelle"])
			bones.append([mi, len])
		var mem := MeshInstance3D.new()
		mem.material_override = mats["membrana"]
		torso.add_child(mem)
		# artigli: il "pollice" grosso sul polso dell'ala e uno piccolo in punta a ogni dito
		var claws: Array = []
		for i in 4:
			var c := MeshInstance3D.new()
			c.mesh = Forme.cyl(0.0, 0.03 if i == 0 else 0.016, 0.13 if i == 0 else 0.07, 10)
			c.material_override = mats["artiglio"]
			torso.add_child(c)
			claws.append(c)
		var knuckle := _mi(torso, Forme.sphere(1.0, 12), mats["pelle"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.032)
		wings[s] = {"bones": bones, "mem": mem, "claws": claws, "knuckle": knuckle}


func _build_aura() -> void:
	# seconda fase: fiamme che salgono dal corpo
	var gt := Forme.tex("fiamma.png")
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.disable_fog = true   # niente nebbia sui bagliori: col bordo nero facevano un quadrato
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.vertex_color_use_as_albedo = true
	fm.albedo_texture = gt
	fm.no_depth_test = false
	var q := QuadMesh.new()
	q.size = Vector2(0.65, 1.1)
	q.material = fm
	aura = CPUParticles3D.new()
	aura.mesh = q
	aura.amount = 85
	aura.lifetime = 0.9
	aura.local_coords = false
	# le fiamme nascono attorno alla sagoma (anello), non davanti al corpo: lui si vede ancora
	aura.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	aura.emission_ring_axis = Vector3.UP
	aura.emission_ring_radius = 1.35
	aura.emission_ring_inner_radius = 1.0
	aura.emission_ring_height = 4.6
	aura.position = Vector3(0, 3.4, 0)
	aura.direction = Vector3(0, 1, 0)
	aura.spread = 12.0
	aura.gravity = Vector3(0, 3.0, 0)
	aura.initial_velocity_min = 1.0
	aura.initial_velocity_max = 2.6
	aura.scale_amount_min = 0.6
	aura.scale_amount_max = 1.4
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.1))
	aura.scale_amount_curve = sc
	var cr := Gradient.new()
	cr.set_color(0, Color(1.0, 0.8, 0.5, 0.0))
	cr.set_color(1, Color(0.5, 0.05, 0.0, 0.0))
	cr.add_point(0.15, Color(1.0, 0.7, 0.4, 0.6))
	cr.add_point(0.6, Color(0.9, 0.32, 0.08, 0.35))
	aura.color_ramp = cr
	aura.emitting = false
	add_child(aura)
	aura_light = OmniLight3D.new()
	Forme.put(aura_light, {"light_color": Color(1.0, 0.45, 0.1), "light_energy": 0.0, "omni_range": 12.0, "shadow_enabled": false})
	aura_light.position = Vector3(0, 4.0, 1.0)
	add_child(aura_light)
	fireball_hand = palla_fuoco(0.42, false)
	fireball_hand.visible = false
	add_child(fireball_hand)


static var _fuoco_sh: Shader


# palla di fuoco: nucleo che ribolle (shader) + lingue di fiamma (particelle). La usa anche il livello per i lanci.
static func palla_fuoco(r: float, con_luce: bool) -> Node3D:
	# fuoco vero (fuoco.gd): nucleo volumetrico che ribolle, lingue di fiamma, fumo e braci
	return Fuoco.palla(r * 1.25, con_luce)


# ------------------------------------------------------------ comandi dal livello

func play(n: String, rate: float = 1.0) -> void:
	anim = n
	anim_t = 0.0
	anim_rate = rate


# 0..1: a che punto e' l'animazione
func prog() -> float:
	return clampf(anim_t / float(DUR.get(anim, 1.0)), 0.0, 1.0)


func done() -> bool:
	return anim_t >= float(DUR.get(anim, 1.0))


func hurt() -> void:
	hit_t = 1.0
	flash_t = 1.0


func head_pos() -> Vector3:
	if skel:
		return _bone_point(B_HEAD, Vector3(0, 0.09, 0.03), false)
	return head.global_transform * Vector3(0, 0.15, 0.015)


func palm_l() -> Vector3:
	if skel:
		return _bone_point(B_LHAND, Vector3(0, 0.085, 0.03), false)
	var h: Node3D = hands["l"]
	return h.global_transform * Vector3(0, 0.07, 0.06)


func fork_tip() -> Vector3:
	if skel:
		return _bone_point(B_RHAND, FORK_TOP_REST, true)
	return fork.global_transform * tines_tip


func fork_base() -> Vector3:
	if skel:
		return _bone_point(B_RHAND, FORK_BOT_REST, true)
	return fork.global_transform * Vector3.ZERO


# ------------------------------------------------------------ animazione

func _process(delta: float) -> void:
	t += delta
	anim_t += delta * anim_rate
	hit_t = maxf(0.0, hit_t - delta * 2.5)
	flash_t = maxf(0.0, flash_t - delta * 4.0)
	walk_ph += delta * walk * 5.2
	_update_pose(delta)


func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


func _pose_for(an: String, p: float) -> void:
	var br := sin(t * 1.6)
	# posa di riposo: forchettone dritto nella destra, sinistra ad artiglio lungo il fianco
	_wr = Vector3(-0.3, 1.2 + br * 0.008, 0.3)
	_fork_dir = Vector3(-0.08, 1.0, 0.1).normalized()
	_wl = Vector3(0.34, 1.0 + br * 0.01, 0.1)
	_palm_l = Vector3(-0.6, 0.0, 0.8)
	_l_curl = 0.45
	_pitch = 0.04 + br * 0.01
	_yaw = 0.0
	_roll = 0.0
	_crouch = 0.0
	_head_pitch = 0.0
	_wing = 0.15 + br * 0.03
	_flap = 0.0
	_mouth = 0.0
	match an:
		"walk":
			var s := sin(walk_ph)
			_wr += Vector3(0, absf(s) * 0.02, -s * 0.06)
			_wl += Vector3(0, 0, s * 0.12)
			_yaw = s * 0.06
		"slam":
			# carica il colpo sopra la testa con due mani, poi lo pianta a terra davanti
			var up := _ease(clampf(p / 0.45, 0.0, 1.0))
			var dn := _ease(clampf((p - 0.48) / 0.12, 0.0, 1.0))
			var back := _ease(clampf((p - 0.75) / 0.25, 0.0, 1.0))
			var raised := Vector3(-0.1, 1.95, -0.02)
			var struck := Vector3(-0.08, 1.0, 0.78)     # braccio tutto teso in avanti: colpo lungo
			var w := _wr.lerp(raised, up).lerp(struck, dn)
			_wr = w.lerp(_wr, back)
			var fd := _fork_dir.lerp(Vector3(0, 0.3, -1).normalized(), up).lerp(Vector3(0, -0.4, 1).normalized(), dn)
			_fork_dir = fd.lerp(_fork_dir, back).normalized()
			_wl = _wl.lerp(_wr + Vector3(0.1, -0.12, -0.08), clampf(up * 1.2 - back, 0.0, 1.0))
			_palm_l = Vector3(-1, 0, 0)
			_l_curl = lerpf(_l_curl, 0.85, up)
			_pitch = lerpf(lerpf(0.04, -0.22, up), 0.42, dn) * (1.0 - back) + 0.04 * back
			_crouch = 0.1 * dn * (1.0 - back)
			_head_pitch = -0.15 * up * (1.0 - dn)
			_wing = lerpf(0.15, 0.55, up) * (1.0 - back) + 0.15 * back
			_mouth = up * (1.0 - back)
		"sweep", "sweep2":
			# spazzata orizzontale col forchettone (sweep2: andata e ritorno)
			var two := an == "sweep2"
			var wind := _ease(clampf(p / (0.3 if not two else 0.2), 0.0, 1.0))
			var sw_a := 0.0
			if two:
				sw_a = _ease(clampf((p - 0.22) / 0.18, 0.0, 1.0)) - _ease(clampf((p - 0.55) / 0.2, 0.0, 1.0))
			else:
				sw_a = _ease(clampf((p - 0.34) / 0.22, 0.0, 1.0))
			var back := _ease(clampf((p - 0.82) / 0.18, 0.0, 1.0))
			var ang := lerpf(-1.5, 1.4, sw_a) * wind
			var reach := Vector3(sin(ang) * 0.55, 1.28, cos(ang) * 0.55) + Vector3(-0.1, 0, 0)
			_wr = _wr.lerp(reach, wind * (1.0 - back))
			var fdh := Vector3(sin(ang + 0.15), -0.05, cos(ang + 0.15)).normalized()
			_fork_dir = _fork_dir.lerp(fdh, wind * (1.0 - back)).normalized()
			_yaw = lerpf(-0.5, 0.45, sw_a) * wind * (1.0 - back)
			_crouch = 0.08 * wind * (1.0 - back)
			_wl = _wl + Vector3(0.1, 0.15, -0.1) * wind
			_wing = 0.3 * wind + 0.15
			_mouth = 0.6 * wind * (1.0 - back)
		"fireball":
			# carica il fuoco nella sinistra alzata dietro la spalla, poi lo scaglia
			var up := _ease(clampf(p / 0.5, 0.0, 1.0))
			var th := _ease(clampf((p - 0.55) / 0.12, 0.0, 1.0))
			var back := _ease(clampf((p - 0.75) / 0.25, 0.0, 1.0))
			var w := _wl.lerp(Vector3(0.36, 1.78, -0.12), up).lerp(Vector3(0.15, 1.5, 0.62), th)
			_wl = w.lerp(_wl, back)
			_palm_l = Vector3(0, 0.2, 1).normalized()
			_l_curl = lerpf(0.2, 0.0, th)
			_yaw = lerpf(0.0, 0.35, up) * (1.0 - th) - 0.25 * th * (1.0 - back)
			_pitch = 0.04 + 0.15 * th * (1.0 - back)
			_mouth = up * (1.0 - back)
		"roar", "laugh":
			var on := _ease(clampf(p / 0.25, 0.0, 1.0)) * (1.0 - _ease(clampf((p - 0.82) / 0.18, 0.0, 1.0)))
			if an == "roar":
				_wr = _wr.lerp(Vector3(-0.6, 1.45, 0.25), on)
				_fork_dir = _fork_dir.lerp(Vector3(-0.4, 1, 0.2).normalized(), on).normalized()
				_wl = _wl.lerp(Vector3(0.62, 1.48, 0.25), on)
				_palm_l = Vector3(0, 0, 1)
				_l_curl = lerpf(0.45, 0.9, on)
				_pitch = -0.25 * on
				_head_pitch = -0.45 * on
				_wing = lerpf(0.15, 1.0, on)
				_flap = sin(t * 7.0) * 0.15 * on
				_mouth = on * (0.8 + 0.2 * sin(t * 30.0))
				_crouch = 0.05 * on
			else:
				var hh := absf(sin(t * 9.0))
				_wl = _wl.lerp(Vector3(0.15, 1.2, 0.3), on)
				_palm_l = Vector3(0, 0, -1)
				_pitch = -0.12 * on + hh * 0.03 * on
				_head_pitch = -0.3 * on - hh * 0.06 * on
				_mouth = on * 0.5
		"jump":
			# si accuccia e spicca il volo con le ali
			_crouch = 0.25 * sin(clampf(p / 0.7, 0.0, 1.0) * PI)
			_wing = lerpf(0.15, 1.0, p)
			_flap = sin(p * 9.0) * 0.4 * p
			_wr = _wr.lerp(Vector3(-0.45, 1.6, 0.2), p)
			_wl = _wl.lerp(Vector3(0.5, 1.5, 0.15), p)
			_pitch = 0.2 * sin(p * PI)
		"fly":
			_wing = 1.0
			_flap = sin(t * 7.5) * 0.55
			_wr = Vector3(-0.5, 1.55, 0.25)
			_fork_dir = Vector3(0, -0.3, 1).normalized()
			_wl = Vector3(0.55, 1.45, 0.25)
			_l_curl = 0.9
			_pitch = 0.25
			_head_pitch = 0.3
			_mouth = 0.5
		"land":
			var imp := 1.0 - _ease(clampf((p - 0.15) / 0.85, 0.0, 1.0))
			_crouch = 0.3 * imp
			_wr = _wr.lerp(Vector3(-0.15, 0.75, 0.55), imp)
			_fork_dir = _fork_dir.lerp(Vector3(0, -0.6, 1).normalized(), imp).normalized()
			_wl = _wl.lerp(Vector3(0.3, 0.5, 0.45), imp)
			_palm_l = Vector3(0, -1, 0)
			_pitch = 0.45 * imp
			_wing = lerpf(0.15, 0.9, imp)
			_mouth = imp
		"death":
			# cade in ginocchio, poi si accascia in avanti appoggiandosi al forchettone
			var k := _ease(clampf(p / 0.35, 0.0, 1.0))
			var f := _ease(clampf((p - 0.45) / 0.5, 0.0, 1.0))
			_crouch = 0.42 * k
			_pitch = lerpf(0.1, 0.75, f) * k
			_head_pitch = 0.4 * f
			_wr = _wr.lerp(Vector3(-0.35, 0.55, 0.55), k)
			_fork_dir = _fork_dir.lerp(Vector3(-0.3, 1, 0.5).normalized(), k).normalized()
			_wl = _wl.lerp(Vector3(0.3, 0.35, 0.5), f)
			_palm_l = Vector3(0, -1, 0)
			_wing = lerpf(0.15, 0.6, f)
			_mouth = 0.4 * (1.0 - f)
	if hit_t > 0.0:
		_pitch -= 0.12 * hit_t
		_head_pitch -= 0.25 * hit_t
		_yaw += 0.08 * sin(t * 40.0) * hit_t


func _update_pose(delta: float) -> void:
	_pose_for(anim, prog())
	# bacino: oscilla camminando, si abbassa quando si accuccia
	var bob := absf(sin(walk_ph)) * 0.025 * walk if anim == "walk" else 0.0
	pelvis.position = Vector3(0, PELVIS_Y - _crouch + bob, -_crouch * 0.12)
	torso.rotation = Vector3(_pitch, _yaw, _roll)
	# testa: guarda il giocatore (entro certi limiti)
	var hp := torso.global_transform * Vector3(0, 0.7 * TORSO_SCALE.y, 0)
	var dir_w := (look_at_pos - hp)
	var dir_l := (torso.global_transform.basis.inverse() * dir_w).normalized()
	var hy := clampf(atan2(dir_l.x, dir_l.z), -0.9, 0.9)
	var hpch := clampf(-asin(clampf(dir_l.y, -1.0, 1.0)), -0.6, 0.6) + _head_pitch
	head.position = Vector3(0, 0.71 * TORSO_SCALE.y, 0.0)
	head.rotation = Vector3(hpch, hy, 0)
	_hrot = Vector3(hpch, hy, 0)
	_place_arms()
	_place_legs()
	_place_wings()
	_place_tail()
	if skel:
		_place_modello()
	# effetti: occhi, bocca, lucina dell'auricolare, pelle che si accende, colpo subito
	var skin: StandardMaterial3D = mats["pelle"]
	skin.emission_energy_multiplier = fase2 * (2.2 + 0.6 * sin(t * 6.0)) + flash_t * 3.0
	(mats["bocca"] as StandardMaterial3D).emission_energy_multiplier = _mouth * 5.0 + fase2 * 1.0
	mouth_glow.scale = Vector3(0.04, 0.007 + _mouth * 0.02, 0.02)
	(mats["occhio"] as StandardMaterial3D).emission_energy_multiplier = 6.0 + fase2 * 8.0
	(mats["occhio"] as StandardMaterial3D).albedo_color = Color(1.0, 0.85, 0.3).lerp(Color(1.0, 0.3, 0.1), fase2)
	led.visible = fmod(t, 1.4) < 0.12
	fork_glow.emission_energy_multiplier = fase2 * 4.0
	aura.emitting = fase2 > 0.3 and skel == null
	aura_light.light_energy = fase2 * (3.0 + sin(t * 13.0) * 0.8)
	fireball_hand.visible = charge > 0.01
	if fireball_hand.visible:
		fireball_hand.global_position = palm_l() + Vector3(0, 0.15, 0)
		fireball_hand.scale = Vector3.ONE * (0.4 + charge * 0.9) * (1.0 + 0.08 * sin(t * 25.0))


func _shoulder(s: String) -> Vector3:
	var sx := -1.0 if s == "r" else 1.0
	return Vector3(sx * 0.163 * TORSO_SCALE.x, 0.455 * TORSO_SCALE.y, -0.02)


func _to_torso(p_body: Vector3) -> Vector3:
	# i bersagli delle mani sono nel sistema del corpo: li porto in quello del torso
	return (pelvis.transform * torso.transform).affine_inverse() * p_body


func _seg(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var ref := Vector3.BACK if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


func _place_arms() -> void:
	for s in ["r", "l"]:
		var sx := -1.0 if s == "r" else 1.0
		var sh := _shoulder(s)
		var target := _to_torso(_wr if s == "r" else _wl)
		var pole := sh + Vector3(sx * 0.5, -0.5, -0.45)
		var j: Array = A.ik(sh, target, UPPER, FORE, pole)
		var el: Vector3 = j[0]
		var wr: Vector3 = j[1]
		var parts: Array = arm_mi[s]
		_seg(parts[0], sh, el)
		_seg(parts[1], el, wr)
		# deltoide: cappuccio allungato lungo il braccio che parte dalla spalla
		var ad := (el - sh).normalized()
		var dx := ad.cross(Vector3.BACK).normalized()
		if dx.length() < 0.1:
			dx = Vector3.RIGHT
		var dz := dx.cross(ad).normalized()
		(parts[2] as MeshInstance3D).transform = Transform3D(Basis(dx * 0.088, ad * 0.12, dz * 0.088), sh + ad * 0.06 + Vector3(sx * 0.008, 0.012, 0))
		(parts[3] as MeshInstance3D).position = el
		# mano: polso dritto (Y = direzione dell'avambraccio)
		var y := (wr - el).normalized()
		var h: Node3D = hands[s]
		var z: Vector3
		if s == "r":
			# il manico del forchettone passa nel palmo lungo X della mano
			var fd := (pelvis.transform * torso.transform).basis.inverse() * _fork_dir
			var x := (fd - y * fd.dot(y))
			if x.length() < 0.05:
				x = y.cross(Vector3.FORWARD)
			x = x.normalized()
			z = x.cross(y).normalized()
			h.transform = Transform3D(Basis(x, y, z).scaled(Vector3.ONE * 1.25), wr)
			fork.transform = Transform3D(Basis(y, x, -z), h.transform * Vector3(0, 0.07, 0.032)) * Transform3D(Basis.IDENTITY, Vector3(0, -FORK_GRIP, 0))
			_curl(s, 0.95)
		else:
			var pn := (pelvis.transform * torso.transform).basis.inverse() * _palm_l
			z = (pn - y * pn.dot(y))
			if z.length() < 0.05:
				z = y.cross(Vector3.RIGHT)
			z = z.normalized()
			var x := y.cross(z).normalized()
			h.transform = Transform3D(Basis(x, y, z).scaled(Vector3.ONE * 1.25), wr)
			_curl(s, _l_curl)


func _curl(s: String, c: float) -> void:
	var fl: Array = fingers[s]
	for i in fl.size():
		var f: Array = fl[i]
		if f[1] == null:
			continue
		(f[0] as Node3D).rotation.x = c * 1.35
		(f[1] as Node3D).rotation.x = c * 1.5


func _place_legs() -> void:
	var fwd := 0.0
	var bwd := 0.0
	for s in ["r", "l"]:
		var sx := -1.0 if s == "r" else 1.0
		var ph := walk_ph + (0.0 if s == "r" else PI)
		var stride := sin(ph) * 0.2 * walk if anim == "walk" else 0.0
		var lift := maxf(0.0, cos(ph)) * 0.12 * walk if anim == "walk" else 0.0
		var spread := 0.22 + _crouch * 0.25
		var hoof := Vector3(sx * spread, lift, 0.06 + stride)
		var hip := pelvis.position + Vector3(sx * 0.13, -0.06, 0.0)
		var hock := hoof + Vector3(0, META * 0.93, -0.1)
		var j: Array = A.ik(hip, hock, THIGH, SHIN, hip + Vector3(sx * 0.05, -0.2, 0.8))
		var knee: Vector3 = j[0]
		var hk: Vector3 = j[1]
		var p: Array = legs[s]
		_seg(p[0], hip, knee)
		_seg(p[1], knee, hk)
		_seg(p[2], hk, hoof + Vector3(0, 0.04, 0))
		(p[3] as MeshInstance3D).position = knee
		(p[4] as MeshInstance3D).position = hk
		(p[5] as Node3D).position = hoof
		(p[5] as Node3D).rotation.y = sx * -0.15
		fwd = maxf(fwd, knee.z - hip.z)
		bwd = maxf(bwd, hip.z - knee.z)
	# il perizoma segue le ginocchia (non le attraversa)
	if cloth_front:
		cloth_front.rotation.x = -clampf((fwd - 0.08) * 2.2, 0.0, 1.1) - 0.05
		cloth_back.rotation.x = -clampf((bwd + 0.02) * 2.2, 0.0, 1.1) - 0.05


func _place_wings() -> void:
	var s_ := clampf(_wing, 0.0, 1.0)
	for s in ["r", "l"]:
		var sx := -1.0 if s == "r" else 1.0
		var root := Vector3(sx * 0.07, 0.47, -0.12)
		var fl := _flap * sx
		var d_up := Vector3(sx * 0.2, 0.85, -0.5).lerp(Vector3(sx * 0.92, 0.32 + fl * 0.3, -0.25), s_).normalized()
		var elbow := root + d_up * 0.55
		var d_fo := Vector3(sx * 0.1, -0.55, -0.5).lerp(Vector3(sx * 0.8, 0.55 + fl * 0.6, -0.05), s_).normalized()
		var wrist := elbow + d_fo * 0.68
		var dirs := [
			Vector3(sx * 0.15, -0.9, -0.35).lerp(Vector3(sx * 0.5, 0.85 + fl * 0.3, -0.05), s_).normalized(),
			Vector3(sx * 0.1, -0.95, -0.3).lerp(Vector3(sx * 0.98, 0.0 + fl * 0.3, -0.1), s_).normalized(),
			Vector3(sx * 0.05, -0.97, -0.2).lerp(Vector3(sx * 0.55, -0.8 + fl * 0.2, -0.15), s_).normalized()]
		var tips: Array = []
		var w: Dictionary = wings[s]
		var bones: Array = w["bones"]
		_seg(bones[0][0], root, elbow)
		_seg(bones[1][0], elbow, wrist)
		for i in 3:
			var tip: Vector3 = wrist + dirs[i] * float(bones[i + 2][1])
			tips.append(tip)
			_seg(bones[i + 2][0], wrist, tip)
		var base := root + Vector3(sx * 0.02, -0.4, 0.03)
		var m12: Vector3 = (tips[0] + tips[1]) * 0.5
		m12 = m12.lerp(wrist, 0.28)
		var m23: Vector3 = (tips[1] + tips[2]) * 0.5
		m23 = m23.lerp(wrist, 0.28)
		var m3b: Vector3 = (tips[2] + base) * 0.5
		m3b = m3b.lerp(wrist, 0.25)
		# membrana a ventaglio dal polso; il bordo tra un dito e l'altro e' smerlato (curva verso il polso)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wn: Vector3 = (tips[0] - wrist).cross(tips[2] - wrist).normalized()
		var spans := [[tips[0], tips[1], 0.3], [tips[1], tips[2], 0.3], [tips[2], base, 0.26]]
		for sp in spans:
			var a: Vector3 = sp[0]
			var b: Vector3 = sp[1]
			var k := 8
			for q in k:
				var u0 := float(q) / float(k)
				var u1 := float(q + 1) / float(k)
				var e0 := a.lerp(b, u0).lerp(wrist, float(sp[2]) * sin(PI * u0))
				var e1 := a.lerp(b, u1).lerp(wrist, float(sp[2]) * sin(PI * u1))
				# membrana un po' gonfia dal vento tra le dita
				var mid0: Vector3 = wrist.lerp(e0, 0.55) - wn * 0.035 * sin(PI * u0)
				var mid1: Vector3 = wrist.lerp(e1, 0.55) - wn * 0.035 * sin(PI * u1)
				for tri in [[wrist, mid0, mid1], [mid0, e0, e1], [mid0, e1, mid1]]:
					for v in tri:
						st.add_vertex(v)
		for tri in [[wrist, base, elbow], [elbow, base, root]]:
			for v in tri:
				st.add_vertex(v)
		st.generate_normals()
		(w["mem"] as MeshInstance3D).mesh = st.commit()
		# artigli
		var claws: Array = w["claws"]
		var thumb_dir := (d_up * -0.3 + Vector3(0, 1, 0) + d_fo * 0.5).normalized()
		_cone_at(claws[0], wrist + thumb_dir * 0.02, thumb_dir, 0.13)
		for i in 3:
			_cone_at(claws[i + 1], tips[i], dirs[i], 0.07)
		(w["knuckle"] as MeshInstance3D).position = wrist


# mette un cono (Forme.cyl, asse Y, centrato) con la base in p e la punta verso dir
func _cone_at(mi: MeshInstance3D, p: Vector3, dir: Vector3, length: float) -> void:
	var y := dir.normalized()
	var ref := Vector3.BACK if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, z), p + y * length * 0.5)


func _place_tail() -> void:
	var pts: Array = []
	var radii: Array = []
	var p := Vector3(0, PELVIS_Y - 0.08 - _crouch, -0.17)
	var d := Vector3(0, -0.35, -1).normalized()
	for i in 14:
		pts.append(p)
		var u := float(i) / 13.0
		radii.append(lerpf(0.035, 0.008, u))
		var sway := sin(t * 1.7 - u * 3.0) * 0.22 + sin(t * 0.7) * 0.1
		# la coda scende verso terra e poi la punta si rialza (si vedono bene le due picche)
		d = (d + Vector3(sway * 0.35, -0.05 + u * u * 0.7, 0.0)).normalized()
		p += d * 0.085
	var m := _sweep("", pts, radii, 9)
	# coda BIFORCUTA: in fondo si divide in due punte, ognuna con la sua piccola picca
	var tip: Vector3 = pts[pts.size() - 1]
	var td: Vector3 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
	var side := td.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var nrm := side.cross(td).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sp := SurfaceTool.new()
	sp.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sdv in [-1.0, 1.0]:
		var sd := float(sdv)
		var pd := (td + side * sd * 0.75).normalized()
		var p0 := tip - td * 0.01
		var p1 := p0 + pd * 0.07 + td * 0.015
		var p2 := p1 + (pd * 0.6 + td * 0.4).normalized() * 0.07
		var prong := _sweep("", [p0, p1, p2], [0.011, 0.01, 0.008], 7)
		st.append_from(prong, 0, Transform3D.IDENTITY)
		# piccola picca in punta, piatta nel piano della biforcazione
		var dir := (p2 - p1).normalized()
		# la picca sta nel piano della forcella (si vede di fronte e da dietro)
		var sx := (pd - dir * pd.dot(dir)).normalized() * sd
		if sx.length() < 0.1:
			sx = side
		var pn := dir.cross(sx).normalized()
		var a := p2 + dir * 0.12
		var l := p2 + dir * 0.01 + sx * 0.055
		var r := p2 + dir * 0.01 - sx * 0.055
		var b := p2 - dir * 0.006
		var th := pn * 0.014
		for tri in [[a, l, b], [a, b, r]]:
			sp.add_vertex(tri[0] + th)
			sp.add_vertex(tri[1])
			sp.add_vertex(tri[2])
			sp.add_vertex(tri[0] - th)
			sp.add_vertex(tri[2])
			sp.add_vertex(tri[1])
	sp.generate_normals()
	var tm := st.commit()
	sp.commit(tm)
	tail_tip.mesh = tm
	tail_mi.mesh = m


# ------------------------------------------------------------ modello 3D vero (Hyper3D, con scheletro)
# Se c'e' il modello, il corpo procedurale resta invisibile e fa solo da "regista":
# le sue pose (polsi, busto, testa, ali, passo) muovono le ossa dello scheletro vero.

const MODELLO := "res://assets/lucifero/lucifero_mesh.res"
const MOD_DIR := "res://assets/lucifero/"
const MOD_K := 1.5                         # unita' del modello -> unita' del corpo
const MOD_OFF := Vector3(-0.142, 0.0, -0.17)  # il modello e' centrato in x 0.142, z 0.17
const B_HEAD := 5
const B_LHAND := 9
const B_RHAND := 28
const FORK_TOP_REST := Vector3(-0.6, 1.84, 0.13)    # punte del tridente (posa di riposo)
const FORK_BOT_REST := Vector3(-0.1, 0.03, 0.265)   # fondo del manico
var skel: Skeleton3D
var mod_mi: MeshInstance3D
var mod_mat: StandardMaterial3D
var _hrot := Vector3.ZERO
var _par: Array[int] = []
var _rest: Array[Transform3D] = []
var _bind: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _glob: Array[Transform3D] = []
var _bn := {}
var _fork_ax := Vector3.UP
var fork_mod: Node3D
var _fork_rest := Transform3D.IDENTITY
var _presa_ossa: Array[int] = []   # nocche e ultime falangi della mano destra: il loro centro e' dove passa il manico
var _pelle_fuoco: ShaderMaterial
var _aura_em: Array = []          # [CPUParticles3D, osso, osso figlio]
var _aura_braci: CPUParticles3D
var _aura_fumo: CPUParticles3D
# dove escono le fiamme in seconda fase: [osso, osso verso cui sta il punto, grandezza]
const AURA_OSSA := [["Hips", "Spine", 1.3], ["Spine1", "Spine2", 1.4], ["Spine2", "Neck", 1.3], ["Neck", "Head", 1.0], ["Head", "Head", 0.9],
	["LeftArm", "LeftForeArm", 0.9], ["LeftForeArm", "LeftHand", 0.8], ["RightArm", "RightForeArm", 0.9], ["RightForeArm", "RightHand", 0.8],
	["LeftUpLeg", "LeftLeg", 1.0], ["LeftLeg", "LeftFoot", 0.85], ["RightUpLeg", "RightLeg", 1.0], ["RightLeg", "RightFoot", 0.85],
	["AlaSinistra", "AlaSinistra", 1.1], ["AlaDestra", "AlaDestra", 1.1], ["Coda2", "Coda3", 0.7]]


static func _tex_mod(file: String) -> Texture2D:
	var path := MOD_DIR + file
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func _xf(a: Array) -> Transform3D:
	return Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]), Vector3(a[9], a[10], a[11]))


func _build_modello() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(MOD_DIR + "lucifero_ossa.json"))
	if not (data is Array):
		return
	skel = Skeleton3D.new()
	skel.transform = Transform3D(Basis.from_scale(Vector3.ONE * MOD_K), MOD_OFF * MOD_K)
	body.add_child(skel)
	var sk := Skin.new()
	for i in data.size():
		var b: Dictionary = data[i]
		skel.add_bone(b["name"])
		_bn[b["name"]] = i
		_par.append(int(b["parent"]))
		_rest.append(_xf(b["rest"]))
		_bind.append(_xf(b["bind"]))
		sk.add_bind(i, _bind[i])
	for i in data.size():
		skel.set_bone_parent(i, _par[i])
		skel.set_bone_rest(i, _rest[i])
		skel.reset_bone_pose(i)
		var g: Transform3D = _rest[i] if _par[i] < 0 else _rest_g[_par[i]] * _rest[i]
		_rest_g.append(g)
	_glob = _rest_g.duplicate()
	# asse del tridente visto dalla mano destra (dal fondo verso le punte)
	_fork_ax = (_rest_g[B_RHAND].basis.inverse() * (FORK_TOP_REST - FORK_BOT_REST)).normalized()
	mod_mat = StandardMaterial3D.new()
	mod_mat.albedo_texture = _tex_mod("lucifero_a.png")
	mod_mat.normal_enabled = true
	mod_mat.normal_texture = _tex_mod("lucifero_n.png")
	mod_mat.normal_scale = 1.3
	var mr := _tex_mod("lucifero_mr.png")
	mod_mat.roughness_texture = mr
	mod_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mod_mat.metallic_texture = mr
	mod_mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mod_mat.metallic = 1.0
	mod_mat.rim_enabled = true
	mod_mat.rim = 0.25
	mod_mat.rim_tint = 0.6
	mod_mat.emission_enabled = true
	mod_mat.emission = Color(1.0, 0.4, 0.1)
	mod_mat.emission_texture = mod_mat.albedo_texture
	mod_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mod_mat.emission_energy_multiplier = 0.0
	mod_mi = MeshInstance3D.new()
	mod_mi.mesh = load(MODELLO)
	mod_mi.material_override = mod_mat
	skel.add_child(mod_mi)
	mod_mi.skin = sk
	mod_mi.skeleton = NodePath("..")
	# il tridente del modello era rovinato (triangoli lunghi e sparsi): e' stato tolto dalla mesh e qui
	# c'e' quello fatto a mano, attaccato all'osso della mano destra lungo l'asse del vecchio manico
	fork_mod = Node3D.new()
	skel.add_child(fork_mod)
	var asse := FORK_TOP_REST - FORK_BOT_REST
	var k := asse.length() / (FORK_LEN + 0.47)
	_fork_geo(fork_mod, 0.5 * (FORK_LEN + 0.47))
	var ya := asse.normalized()
	var xa := (Vector3.RIGHT - ya * ya.x).normalized()
	var za := xa.cross(ya).normalized()
	_fork_rest = Transform3D(Basis(xa, ya, za).scaled(Vector3.ONE * k), FORK_BOT_REST)
	for dn in ["Index", "Middle", "Ring", "Pinky"]:
		for j in [1, 3]:
			var bi: int = _bn.get("RightHand%s%d" % [dn, j], -1)
			if bi >= 0:
				_presa_ossa.append(bi)
	# seconda fase: fiamme vere che escono dal corpo (seguono le ossa) e lingue di fuoco sulla pelle
	_pelle_fuoco = Fuoco.pelle_in_fiamme()
	mod_mat.next_pass = _pelle_fuoco
	for bn in AURA_OSSA:
		var b: int = _bn.get(bn[0], -1)
		var c: int = _bn.get(bn[1], -1)
		if b < 0 or c < 0:
			continue
		var big: float = bn[2]
		var em := Fuoco.fiamme(int(12 * big), 2.6 * big, 0.7, 0.35 * big)
		em.emitting = false
		add_child(em)
		_aura_em.append([em, b, c])
	_aura_braci = Fuoco.scintille(40, 4.0, 1.4)
	_aura_braci.emission_sphere_radius = 1.4
	_aura_braci.emitting = false
	add_child(_aura_braci)
	_aura_fumo = Fuoco.fumo(16, 3.2, 2.2)
	_aura_fumo.emitting = false
	add_child(_aura_fumo)
	# il corpo fatto a mano non si vede piu'
	_nascondi(body)


func _nascondi(n: Node) -> void:
	for c in n.get_children():
		if c == skel:
			continue
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visible = false
		_nascondi(c)


func _bone_point(b: int, p_rest: Vector3, skinned: bool) -> Vector3:
	var g: Transform3D = _glob[b]
	var lp := (g * _bind[b]) * p_rest if skinned else g * p_rest
	return skel.global_transform * lp


static func _aim(bs: Basis, cur: Vector3, want: Vector3) -> Basis:
	var a := cur.normalized()
	var b := want.normalized()
	if a.dot(b) > 0.99999 or b.length() < 0.5:
		return bs
	if a.dot(b) < -0.9999:
		return Basis(a.cross(Vector3.UP).normalized() if absf(a.y) < 0.9 else Vector3.RIGHT, PI) * bs
	return Basis(Quaternion(a, b)) * bs


func _place_modello() -> void:
	var n := _rest.size()
	var g: Array[Transform3D] = []
	g.resize(n)
	var rt := Basis.from_euler(Vector3(_pitch, _yaw, _roll))
	var q_sp := Quaternion.IDENTITY.slerp(Quaternion(rt), 1.0 / 3.0)
	var hq := Quaternion(rt * Basis.from_euler(_hrot) * rt.inverse())
	var q_hd := Quaternion.IDENTITY.slerp(hq, 0.5)
	var arm_j := {}
	var leg_j := {}
	var open_ := clampf(_wing, 0.0, 1.0)
	for i in n:
		var nm := skel.get_bone_name(i)
		if i == 0:
			var off := (pelvis.position - Vector3(0, PELVIS_Y, 0)) / MOD_K
			g[0] = Transform3D(_rest[0].basis, _rest[0].origin + off)
			continue
		g[i] = g[_par[i]] * _rest[i]
		match nm:
			"Spine", "Spine1", "Spine2":
				g[i].basis = Basis(q_sp) * g[i].basis
			"Neck", "Head":
				g[i].basis = Basis(q_hd) * g[i].basis
			"LeftArm", "RightArm":
				var s := "l" if nm == "LeftArm" else "r"
				var sx := 1.0 if s == "l" else -1.0
				var sh := g[i].origin
				var l1 := _rest[i + 1].origin.length()
				var l2 := _rest[i + 2].origin.length()
				var off := _to_torso(_wl if s == "l" else _wr) - _shoulder(s)
				var tgt := sh + rt * off * ((l1 + l2) / (UPPER + FORE))
				var pole := sh + rt * Vector3(sx * 0.5, -0.5, -0.45)
				var j: Array = A.ik(sh, tgt, l1, l2, pole)
				arm_j[s] = j
				g[i].basis = _aim(g[i].basis, g[i].basis.y, j[0] - sh)
			"LeftForeArm", "RightForeArm":
				var j: Array = arm_j["l" if nm == "LeftForeArm" else "r"]
				g[i].basis = _aim(g[i].basis, g[i].basis.y, j[1] - g[i].origin)
			"RightHand":
				g[i].basis = _aim(g[i].basis, g[i].basis * _fork_ax, _fork_dir)
			"LeftUpLeg", "RightUpLeg":
				var s := "l" if nm == "LeftUpLeg" else "r"
				var sx := 1.0 if s == "l" else -1.0
				var ph := walk_ph + (PI if s == "l" else 0.0)
				var stride := sin(ph) * 0.2 * walk if anim == "walk" else 0.0
				var lift := maxf(0.0, cos(ph)) * 0.12 * walk if anim == "walk" else 0.0
				var hip := g[i].origin
				var l1 := _rest[i + 1].origin.length()
				var l2 := _rest[i + 2].origin.length()
				var foot := _rest_g[i + 2].origin + Vector3(sx * _crouch * 0.12, lift, stride) / MOD_K
				var j: Array = A.ik(hip, foot, l1, l2, hip + Vector3(sx * 0.05, -0.2, 0.8))
				leg_j[s] = j
				g[i].basis = _aim(g[i].basis, g[i].basis.y, j[0] - hip)
			"LeftLeg", "RightLeg":
				var j: Array = leg_j["l" if nm == "LeftLeg" else "r"]
				g[i].basis = _aim(g[i].basis, g[i].basis.y, j[1] - g[i].origin)
			"LeftFoot", "RightFoot":
				g[i].basis = _rest_g[i].basis
			"AlaSinistra", "AlaDestra":
				var sx := 1.0 if nm == "AlaSinistra" else -1.0
				var spread := (open_ - 0.15) * 0.9
				var flap := _flap * 0.9
				# si aprono di lato e in alto (ruggito, volo), e battono attorno all'asse avanti-dietro
				var r := Basis.from_euler(Vector3(-spread * 0.15, -sx * spread * 0.5, sx * (flap + spread * 0.35)))
				g[i].basis = r * g[i].basis
			"Coda1", "Coda2", "Coda3", "Coda4", "Coda5":
				var k := float(nm.substr(4).to_int())
				var sw := sin(t * 1.5 - k * 0.7) * 0.11 + sin(t * 0.6 + k) * 0.04
				g[i].basis = Basis.from_euler(Vector3(sin(t * 1.1 - k * 0.5) * 0.04, sw, 0)) * g[i].basis
	for i in n:
		var loc: Transform3D = g[i] if _par[i] < 0 else g[_par[i]].affine_inverse() * g[i]
		skel.set_bone_pose_position(i, loc.origin)
		skel.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())
	_glob = g
	if fork_mod != null:
		var fx: Transform3D = g[B_RHAND] * _bind[B_RHAND] * _fork_rest
		# il manico deve passare DENTRO il pugno: si sposta di lato finche' l'asse attraversa
		# il centro della presa (media delle nocche e delle ultime falangi), non piu' accanto alle dita
		if not _presa_ossa.is_empty():
			var c := Vector3.ZERO
			for b in _presa_ossa:
				c += g[b].origin
			c /= float(_presa_ossa.size())
			var ax := fx.basis.y.normalized()
			var dv := c - fx.origin
			fx.origin += dv - ax * dv.dot(ax)
		fork_mod.transform = fx
	var on := fase2 > 0.3
	var sg := skel.global_transform
	for e in _aura_em:
		var em: CPUParticles3D = e[0]
		em.emitting = on
		if on:
			em.global_position = sg * ((g[e[1]].origin + g[e[2]].origin) * 0.5)
	if _aura_braci:
		_aura_braci.emitting = on
		_aura_fumo.emitting = on
		_aura_braci.global_position = sg * g[2].origin
		_aura_fumo.global_position = sg * g[4].origin + Vector3(0, 1.5, 0)
	_pelle_fuoco.set_shader_parameter("forza", fase2 * (0.85 + 0.15 * sin(t * 9.0)))
	mod_mat.emission_energy_multiplier = fase2 * (0.22 + 0.08 * sin(t * 6.0)) + flash_t * 1.2
