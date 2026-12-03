extends Node3D
# LIVELLO 4: il mio corpo seduto davanti alla scrivania (giacca, cravatta, mani) e il braccio destro
# con il fazzoletto. Il corpo sta nel mondo; il braccio che si asciuga la fronte e' agganciato alla
# camera (come le braccia dei giochi in prima persona), cosi' l'inquadratura e' sempre la stessa:
# il fazzoletto sale da in basso a destra, si preme sulla fronte (in alto, appena fuori campo) e
# strofina da una parte all'altra; si vedono il polso, il polsino e il fazzoletto che pende.
#
#   var io := IoColloquio.new();  add_child(io);  io.attach_arm(cam)
#   io.update(delta, quanto_mi_asciugo_0_1)
#   io.shake_target = <posizione globale della mano di lei>   (finale: stretta di mano)

const Forme := preload("res://forme.gd")
const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")

const SHOULDER_L := Vector3(-0.19, 1.03, 0.06)
const UPPER := 0.29
const FORE := 0.265
# braccio del fazzoletto, coordinate della camera (-Z avanti, +Y su)
const REST := Vector3(0.3, -0.58, -0.3)        # fuori campo, in basso a destra
const MID := Vector3(0.22, -0.22, -0.38)        # sale dal lato destro
const WIPE := Vector3(0.07, 0.03, -0.37)        # pugno col fazzoletto alzato davanti alla fronte, nella colonna libera tra le due schede
const SHOULDER_CAM := Vector3(0.22, -0.3, 0.06)
const ELBOW_REST := Vector3(0.3, -0.7, -0.1)    # verso dove sta il gomito: in basso a riposo...
const ELBOW_UP := Vector3(0.42, -0.12, -0.17)   # ...a destra e indietro col braccio alzato: l'avambraccio esce sotto la scheda della mamma

var t := 0.0
var cam: Camera3D
var arm: Node3D               # figlio della camera
var hand: Node3D
var cloth: Node3D
var flap: MeshInstance3D
var fore: MeshInstance3D
var upper: MeshInstance3D
var cuff: MeshInstance3D
var shirt: StandardMaterial3D
var jacket: StandardMaterial3D
var skin: StandardMaterial3D
var shake_target := Vector3.ZERO   # != ZERO: tendo la mano verso la sua
var shake_amt := 0.0
var rub := 0.0


func _ready() -> void:
	shirt = Forme.mat("camicia_io_coll", "camicia", {"normal_scale": 0.6, "albedo_color": Color(0.93, 0.95, 1.0), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
	jacket = Forme.mat("giacca_io_coll", "velluto", {"albedo_color": Color(0.17, 0.18, 0.2), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "normal_scale": 0.3, "rim_enabled": true, "rim": 0.25})
	var trousers := Forme.mat("pantaloni_io_coll", "velluto", {"albedo_color": Color(0.2, 0.21, 0.23), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "normal_scale": 0.3})
	var tie := Forme.mat("cravatta_io_coll", "raso", {"albedo_color": Color(0.25, 0.35, 0.9), "uv1_triplanar": true, "uv1_scale": Vector3(8, 8, 8)})
	skin = Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var shoes := Forme.mat("scarpe_io", "", {"albedo_color": Color(0.03, 0.025, 0.02), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.6})

	# busto (giacca), camicia, cravatta, risvolti, gambe: come al ristorante, ma in grigio antracite
	var prof := Forme.pts([[0.0, 0.0], [0.15, 0.0], [0.158, 0.12], [0.165, 0.27], [0.185, 0.38], [0.19, 0.42], [0.16, 0.465], [0.07, 0.48], [0.0, 0.482]])
	Forme.mi(self, Forme.lathe("busto_io", prof, 32), jacket, Vector3(0, 0.58, 0.1), Vector3(-3, 0, 0), Vector3(1.0, 1.0, 0.62))
	Forme.mi(self, Forme.box(0.11, 0.36, 0.01), shirt, Vector3(0, 0.86, 0.004), Vector3(-6, 0, 0))
	Forme.mi(self, Forme.box(0.045, 0.32, 0.008), tie, Vector3(0, 0.88, -0.003), Vector3(-6, 0, 0))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(self, Forme.box(0.05, 0.3, 0.012), jacket, Vector3(sd * 0.075, 0.9, 0.0), Vector3(-6, 0, sd * -12.0))
		var thigh := Forme.lathe("coscia_io", Forme.pts([[0.0, 0.0], [0.058, 0.0], [0.066, 0.03], [0.07, 0.15], [0.08, 0.32], [0.088, 0.44], [0.07, 0.5], [0.0, 0.51]]), 24)
		var th := Forme.mi(self, thigh, trousers)
		_place_between(th, Vector3(sd * 0.115, 0.6, -0.45), Vector3(sd * 0.1, 0.585, 0.06))
		th.scale = Vector3(1.0, 1.0, 0.85)
		Forme.mi(self, Forme.sphere(0.06, 16), trousers, Vector3(sd * 0.116, 0.598, -0.448))
		_limb(Vector3(sd * 0.116, 0.598, -0.45), Vector3(sd * 0.12, 0.1, -0.47), 0.052, trousers)
		Forme.mi(self, Forme.box(0.1, 0.07, 0.27), shoes, Vector3(sd * 0.12, 0.035, -0.53))
	# mano sinistra appoggiata sul bordo della scrivania
	var lw := Vector3(-0.17, 0.793, -0.33)
	var lf := Vector3(0.32, -0.04, -1.0).normalized()
	_hand_world(GD.MANO_RILASSATA, true, lw, lf, Vector3(0.0, -1.0, 0.0))
	var r := _ik(SHOULDER_L, lw - lf * 0.012, UPPER, FORE, SHOULDER_L + Vector3(-0.4, -0.35, 0.1))
	_limb(SHOULDER_L, r[0], 0.046, jacket)
	_limb(r[0], r[1], 0.041, jacket)
	var c := Forme.mi(self, Forme.cyl(0.035, 0.035, 0.024, 20), shirt)
	_place_between(c, lw - lf * 0.03, lw - lf * 0.006)


# Braccio destro col fazzoletto, agganciato alla camera.
func attach_arm(camera: Camera3D) -> void:
	cam = camera
	arm = Node3D.new()
	arm.name = "BraccioFazzoletto"
	cam.add_child(arm)
	hand = Node3D.new()
	arm.add_child(hand)
	var hm := MeshInstance3D.new()
	hm.mesh = Ragazza._mesh(GD.MANO_PRESA, false)      # pugno chiuso sul fazzoletto
	hm.material_override = skin
	hand.add_child(hm)
	hand.scale = Vector3(1.12, 1.12, 1.12)
	# fazzoletto bianco di cotone: un batuffolo stropicciato nel palmo e un lembo che pende
	var linen := Forme.mat("fazzoletto", "lino", {"albedo_color": Color(1.0, 1.0, 0.98), "uv1_triplanar": true, "uv1_scale": Vector3(10, 10, 10), "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.3, "roughness": 0.9,
		"emission_enabled": true, "emission": Color(1.0, 0.98, 0.95), "emission_energy_multiplier": 0.12})
	cloth = Node3D.new()
	hand.add_child(cloth)
	cloth.position = Ragazza.GRIP
	Forme.mi(cloth, _crumpled(0.042, 5), linen, Vector3.ZERO, Vector3(10, 30, 0), Vector3(1.35, 1.1, 1.0), false)
	flap = Forme.mi(cloth, _flap_mesh(), linen, Vector3(0.012, -0.02, -0.012), Vector3.ZERO, Vector3.ONE, false)
	fore = Forme.mi(arm, _arm_mesh(FORE + 0.02, 0.043), jacket, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	upper = Forme.mi(arm, _arm_mesh(UPPER, 0.048), jacket, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	cuff = Forme.mi(arm, Forme.cyl(0.036, 0.036, 0.028, 20), shirt, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	for n in [fore, upper, cuff, hm]:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update(0.0, 0.0)


# w: 0 = mano giu' (fuori campo), 1 = fazzoletto sulla fronte (puo' superare 1 di poco: molla)
func update(delta: float, w: float) -> void:
	t += delta
	if arm == null:
		return
	var k := clampf(w, 0.0, 1.0)
	var over := w - k
	# strofina da un lato all'altro solo quando e' arrivato (e un po' su e giu')
	var at := smoothstep(0.75, 1.0, k)
	rub += delta * (9.5 if at > 0.5 else 0.0)
	var side := sin(rub) * 0.018 * at
	var bob := absf(cos(rub)) * 0.01 * at
	var a := smoothstep(0.0, 0.55, k)
	var b := smoothstep(0.45, 1.0, k)
	var wrist := REST.lerp(MID, a).lerp(WIPE + Vector3(side, bob + over * 0.02, 0.0), b)
	# orientamento: a riposo dita in avanti; sulla fronte dita in su e verso sinistra, palmo verso la fronte
	var fwd := Vector3(-0.1, 0.3, -1.0).normalized().slerp(Vector3(-0.4 - side * 2.0, 0.9, 0.05).normalized(), b)
	var palm := Vector3(-0.6, -0.2, -0.2).slerp(Vector3(0.15, -0.1, 1.0), b)     # palmo verso di me: si vede il fazzoletto stretto nel pugno
	if shake_target != Vector3.ZERO and cam != null:
		shake_amt = minf(1.0, shake_amt + delta * 1.6)
		var e := smoothstep(0.0, 1.0, shake_amt)
		var tgt := cam.to_local(shake_target)
		wrist = REST.lerp(tgt, e)
		fwd = Vector3(-0.1, 0.3, -1.0).normalized().slerp(cam.global_transform.basis.inverse() * Vector3(0.0, 0.08, -1.0).normalized(), e)
		palm = Vector3(-0.6, -0.2, -0.2).slerp(cam.global_transform.basis.inverse() * Vector3(-1.0, 0.0, 0.0), e)
		cloth.visible = false      # il fazzoletto l'ho messo in tasca
	fwd = fwd.normalized()
	palm = (palm - fwd * palm.dot(fwd)).normalized()
	var hx := fwd.cross(palm).normalized()
	hand.transform = Transform3D(Basis(hx, fwd, palm).scaled(Vector3(1.12, 1.12, 1.12)), wrist)
	# il lembo del fazzoletto pende sempre verso il basso (gravita' nello spazio della camera, quasi)
	if flap != null and cloth.visible:
		var down_local := (hand.global_transform.basis.inverse() * Vector3.DOWN).normalized()
		var ref := Vector3.FORWARD if absf(down_local.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
		var fx := down_local.cross(ref).normalized()
		var fz := fx.cross(down_local).normalized()
		var sway := sin(t * 3.0 + rub) * 0.15
		flap.transform = Transform3D(Basis(fx, -down_local, fz).rotated(fx, sway).scaled(Vector3(1.2 / 1.12, 1.3 / 1.12, 1.2 / 1.12)), Vector3(0.0, -0.01, -0.01))
	# avambraccio verso il gomito (fuori campo), poi braccio verso la spalla
	var elbow_dir := ELBOW_REST.lerp(ELBOW_UP, a)
	if shake_amt > 0.0:
		elbow_dir = elbow_dir.lerp(Vector3(0.36, -0.5, -0.15), smoothstep(0.0, 1.0, shake_amt))   # stretta: il braccio arriva dal basso a destra
	var elbow := wrist + (elbow_dir - wrist).normalized() * FORE
	_place_between(fore, wrist - fwd * 0.01, elbow)
	_place_between(upper, elbow, elbow + (SHOULDER_CAM - elbow).normalized() * UPPER)
	_place_between(cuff, wrist - fwd * 0.035, wrist - fwd * 0.008)
	arm.visible = k > 0.01 or shake_amt > 0.01


# ------------------------------------------------------------ mesh del fazzoletto

# Sfera stropicciata: pieghe casuali (onde in direzioni diverse) e schiacciature.
func _crumpled(r: float, seed_v: int) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 40
	sm.rings = 20
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var waves: Array = []
	for i in 9:
		waves.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(18.0, 45.0) / r * 0.04, rng.randf() * TAU, rng.randf_range(0.04, 0.1)])
	for i in v.size():
		var p := v[i]
		var d := p.normalized()
		var disp := 0.0
		for wv in waves:
			var dir: Vector3 = wv[0]
			disp += absf(sin(d.dot(dir) * float(wv[1]) + float(wv[2]))) * float(wv[3]) - float(wv[3]) * 0.5
		v[i] = d * r * (1.0 + disp)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(tmp, 0)
	st.generate_normals()
	return st.commit()


# Lembo che pende: una striscia che si allarga verso il basso, piegata a onde (asse -Y = giu').
func _flap_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 10
	var cols := 8
	for i in rows + 1:
		var v := float(i) / float(rows)
		var wdt := lerpf(0.035, 0.06, v) * (1.0 - 0.75 * v * v)     # l'angolo del fazzoletto: si stringe in punta
		for j in cols + 1:
			var u := float(j) / float(cols) - 0.5
			var x := u * wdt + sin(v * 5.0) * 0.008
			var z := sin(u * 11.0 + v * 6.0) * 0.009 * (0.4 + v) + cos(u * 5.0 - v * 3.0) * 0.004 + v * v * 0.015
			st.set_uv(Vector2(u + 0.5, v))
			st.add_vertex(Vector3(x, -v * 0.085, z))
	for i in rows:
		for j in cols:
			var a := i * (cols + 1) + j
			var b := a + cols + 1
			st.add_index(a); st.add_index(a + 1); st.add_index(b)
			st.add_index(a + 1); st.add_index(b + 1); st.add_index(b)
	st.generate_normals()
	return st.commit()


# ------------------------------------------------------------ utilita'

func _hand_world(data: Dictionary, mirror: bool, wrist: Vector3, fwd: Vector3, palm: Vector3) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	var mi := MeshInstance3D.new()
	mi.mesh = Ragazza._mesh(data, mirror)
	mi.material_override = skin
	h.add_child(mi)
	fwd = fwd.normalized()
	palm = (palm - fwd * palm.dot(fwd)).normalized()
	var hx := fwd.cross(palm).normalized()
	h.transform = Transform3D(Basis(hx, fwd, palm).scaled(Vector3(1.12, 1.12, 1.12)), wrist)
	return h


func _arm_mesh(length: float, r: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = length + r * 2.0
	m.radial_segments = 20
	m.rings = 6
	return m


func _limb(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := Forme.mi(self, _arm_mesh(a.distance_to(b), r), mat)
	_place_between(mi, a, b)


func _place_between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var yv := (b - a).normalized()
	var ref := Vector3.BACK
	if absf(yv.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv).normalized()
	n.transform = Transform3D(Basis(xv, yv, zv), (a + b) * 0.5)


func _ik(a: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := target - a
	var dist := clampf(d.length(), 0.02, l1 + l2 - 0.002)
	var dir := d.normalized()
	var xx := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - xx * xx, 0.0))
	var pp := pole - a
	pp = pp - dir * pp.dot(dir)
	if pp.length() < 0.0001:
		pp = dir.cross(Vector3.RIGHT)
	pp = pp.normalized()
	return [a + dir * xx + pp * h, a + dir * dist]
