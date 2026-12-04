extends Node3D
# Personaggio 3D costruito col codice (figlio o mamma), animato con cinematica inversa:
# mani e piedi vanno dove serve e gomiti/ginocchia si piegano da soli.
# Pensato per essere visto da lontano in controluce (tramonto), quindi niente volto.
#   var p := Persona.new("figlio")   oppure   Persona.new("mamma")
# Coordinate locali: piedi a y = 0, il personaggio guarda verso +Z.

const Forme := preload("res://forme.gd")
const A := preload("res://anatomia.gd")

const UPPER := 0.29
const FORE := 0.27
const THIGH := 0.45
const SHIN := 0.45

var kind := "figlio"
var pose := ""              # "" = home; "bomba" (figlio inginocchiato sulla bomba); "orecchio" (mamma che gli urla nell'orecchio)
var t := 0.0
var shout := 0.0            # mamma: intensita' dell'urlo 0..1
var head_world := Vector3.ZERO
var parts := {}


func _init(k: String = "figlio", p: String = "") -> void:
	kind = k
	pose = p


func _ready() -> void:
	var mamma := kind == "mamma"
	var skin := Forme.mat("pelle_persona", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4, "rim_enabled": true, "rim": 0.5, "rim_tint": 0.4})
	var hair := Forme.mat("capelli", "", {"albedo_color": Color(0.09, 0.06, 0.04), "roughness": 0.55, "rim_enabled": true, "rim": 0.6, "rim_tint": 0.3})
	var shoes := Forme.mat("scarpe", "", {"albedo_color": Color(0.03, 0.03, 0.03), "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.5})
	var top: Material
	var legs: Material
	if mamma:
		top = Forme.mat("vestito_mamma", "tovaglia", {"albedo_color": Color(0.75, 0.55, 0.55), "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "rim_enabled": true, "rim": 0.5})
		legs = Forme.mat("calze_mamma", "", {"albedo_color": Color(0.32, 0.22, 0.18), "roughness": 0.6, "rim_enabled": true, "rim": 0.4})
	else:
		top = Forme.mat("camicia_persona", "camicia", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "rim_enabled": true, "rim": 0.5})
		legs = Forme.mat("pantaloni", "", {"albedo_color": Color(0.05, 0.05, 0.06), "roughness": 0.7, "rim_enabled": true, "rim": 0.5})

	var sph := Forme.sphere(1.0, 20)
	# corpo anatomico (anatomia.gd): busto col collo, vestito che ne segue le forme, bacino coi glutei,
	# braccia e gambe in un pezzo che si piegano su due ossa, scarpe vere
	var bt := "zia" if mamma else "uomo"
	var torso := Node3D.new()
	add_child(torso)
	parts["torso"] = torso
	Forme.mi(torso, A.busto(bt), skin)
	var cp: Array
	if mamma:
		cp = A.capo(bt, 0.008, -0.1, {"dietro": 0.528, "davanti": 0.49}, 1.0, 0.01)
	else:
		# camicia infilata nei pantaloni, con la cintura
		cp = A.capo(bt, 0.006, 0.0, {"dietro": 0.545, "davanti": 0.528, "v": 0.47, "v_largo": 0.22}, 1.0, 0.0)
		Forme.mi(torso, A.bacino(bt, 0.0), legs, Vector3.ZERO, Vector3.ZERO, Vector3(1.04, 1.0, 1.06))
		var belt_ring := PackedVector3Array()
		for i in 40:
			belt_ring.append(A.punto_busto(A.corporatura(bt), 0.045, TAU * float(i) / 40.0, 0.012))
		Forme.mi(torso, A.bordo(belt_ring, 0.011), Forme.mat("cintura", "pelle", {"albedo_color": Color(0.25, 0.15, 0.1)}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	Forme.mi(torso, cp[0], top)
	Forme.mi(torso, A.bordo(cp[1], 0.006), top)
	Forme.mi(torso, A.bordo(cp[2], 0.007), top)
	_add("head", A.testa_sagoma(), skin)
	_add("hair", sph, hair)
	var smats := {"suola": shoes, "tomaia": shoes, "piede": legs}
	for s in ["l", "r"]:
		var arm := A.braccio(bt, "corta" if mamma else "camicia", UPPER, FORE, skin, top)
		add_child(arm)
		parts["arm_" + s] = arm
		_add("hand_" + s, Forme.capsule(0.028, 0.14), skin)
		var leg := A.gamba(bt, "" if mamma else "eleganti", THIGH, SHIN, legs, skin)
		add_child(leg)
		parts["leg_" + s] = leg
		var foot := A.scarpa("decollete" if mamma else "elegante", -1.0 if s == "l" else 1.0, 0.075, smats)
		add_child(foot)
		parts["foot_" + s] = foot
	var phone := Forme.mat("telefono", "", {"albedo_color": Color(0.02, 0.02, 0.025), "metallic": 0.6, "roughness": 0.15})
	_add("phone", Forme.box(0.012, 0.15, 0.074), phone)
	if mamma:
		var prof := Forme.pts([[0.31, -0.5], [0.29, -0.34], [0.23, -0.12], [0.19, 0.02], [0.17, 0.06], [0.0, 0.07]])
		var skirt_m := Forme.mat("gonna_mamma", "", {"albedo_color": Color(0.32, 0.05, 0.07), "roughness": 0.8, "cull_mode": BaseMaterial3D.CULL_DISABLED, "rim_enabled": true, "rim": 0.5})
		_add("skirt", Forme.lathe("gonna", prof, 40, 0.0, 0.05, 7), skirt_m)
		for i in 8:
			_add("curl%d" % i, sph, hair)
		_add("bun", sph, hair)
		var wood := Forme.mat("cucchiaio", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(1.2, 1.1, 0.9)})
		_add("spoon_stick", Forme.capsule(0.012, 0.34), wood)
		_add("spoon_bowl", sph, wood)
	if pose == "bomba":
		# tronchesi con i manici rossi
		var red := Forme.mat("manici_tronchesi", "", {"albedo_color": Color(0.75, 0.05, 0.05), "roughness": 0.4})
		var steel := Forme.mat("acciaio_tronchesi", "", {"albedo_color": Color(0.7, 0.7, 0.72), "metallic": 1.0, "roughness": 0.25})
		_add("cutter_a", Forme.capsule(0.011, 0.12), red)
		_add("cutter_b", Forme.capsule(0.011, 0.12), red)
		_add("cutter_jaw", Forme.box(0.018, 0.05, 0.012), steel)
	if pose != "":
		(parts["phone"] as Node3D).visible = false
	animate(0.0)


func _add(n: String, mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	add_child(mi)
	parts[n] = mi
	return mi


# ------------------------------------------------------------ geometria

func _ellip(n: String, c: Vector3, b: Basis, s: Vector3) -> void:
	(parts[n] as Node3D).transform = Transform3D(Basis(b.x * s.x, b.y * s.y, b.z * s.z), c)


# capsula (asse Y) da a a b
func _seg(n: String, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var y := d.normalized()
	var ref := Vector3.FORWARD
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	(parts[n] as Node3D).transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


# box orientata: asse Y lungo "up", asse Z lungo "fwd"
func _orient(n: String, c: Vector3, up: Vector3, fwd: Vector3) -> void:
	var y := up.normalized()
	var x := y.cross(fwd).normalized()
	var z := x.cross(y).normalized()
	(parts[n] as Node3D).transform = Transform3D(Basis(x, y, z), c)


func _ik(a: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := target - a
	var dist := clampf(d.length(), 0.02, l1 + l2 - 0.002)
	var dir := d.normalized()
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp := pole - a
	pp = pp - dir * pp.dot(dir)
	if pp.length() < 0.0001:
		pp = dir.cross(Vector3.RIGHT)
	pp = pp.normalized()
	var mid := a + dir * x + pp * h
	var end := a + dir * dist
	return [mid, end]


func _arm(s: String, shoulder: Vector3, hand: Vector3, pole: Vector3) -> Vector3:
	var r := _ik(shoulder, hand, UPPER, FORE, pole)
	var elbow: Vector3 = r[0]
	var wrist: Vector3 = r[1]
	parts["arm_" + s].posa(shoulder, elbow, wrist, pole)
	var dir := (wrist - elbow).normalized()
	_seg("hand_" + s, wrist, wrist + dir * 0.09)
	return wrist


func _leg(s: String, hip: Vector3, ankle: Vector3, fwd: Vector3) -> void:
	var pole := hip + fwd * 0.6 + Vector3(0, -0.3, 0)
	var r := _ik(hip, ankle, THIGH, SHIN, pole)
	var knee: Vector3 = r[0]
	var a: Vector3 = r[1]
	parts["leg_" + s].posa(hip, knee, a, pole)
	_orient("foot_" + s, a, Vector3.UP, fwd)


# Costruisce il tronco e restituisce [spalla_sx, spalla_dx, centro testa]
func _body(hips: Vector3, b: Basis, head_b: Basis, big: float) -> Array:
	(parts["torso"] as Node3D).transform = Transform3D(b, hips)
	var neck := hips + b * Vector3(0, 0.52, -0.012)
	var head := neck + head_b * Vector3(0, 0.165, 0.025)
	_ellip("head", head, head_b, Vector3(0.088, 0.115, 0.102))
	head_world = global_transform * head
	var sx := 0.147 if big > 1.1 else 0.152
	return [hips + b * Vector3(-sx, 0.455, -0.02), hips + b * Vector3(sx, 0.455, -0.02), head]


# ------------------------------------------------------------ animazioni

func animate(dt: float) -> void:
	t += dt
	if pose == "bomba":
		_pose_bomba()
	elif pose == "orecchio":
		_pose_orecchio()
	elif kind == "mamma":
		_pose_mamma()
	else:
		_pose_figlio()


func _pose_figlio() -> void:
	# in equilibrio sul cavo (che corre lungo X), al telefono con la mano destra
	var sway := sin(t * 1.15) * 0.13 + sin(t * 2.7) * 0.04
	var hips := Vector3(sway * 0.06, 0.93, 0.0)
	var b := Basis.from_euler(Vector3(0.06, 0.25 + sin(t * 0.6) * 0.06, sway))
	var head_b := b * Basis.from_euler(Vector3(0.12, 0.15, -0.18))
	var r := _body(hips, b, head_b, 1.0)
	var sl: Vector3 = r[0]
	var sr: Vector3 = r[1]
	var head: Vector3 = r[2]
	_ellip("hair", head + head_b * Vector3(0, 0.035, -0.01), head_b, Vector3(0.1, 0.095, 0.112))
	# braccio sinistro aperto per bilanciarsi
	var counter := -sway * 0.8
	_arm("l", sl, sl + b * Vector3(-0.54, 0.1 + counter * 0.6 + sin(t * 1.9) * 0.06, 0.06), sl + b * Vector3(0, -0.5, -0.3))
	# braccio destro: telefono all'orecchio
	_arm("r", sr, head + head_b * Vector3(0.13, -0.07, 0.03), sr + b * Vector3(0.6, -0.3, 0.1))
	_orient("phone", head + head_b * Vector3(0.115, -0.015, 0.035), head_b * Vector3(0, 1, 0.25), head_b * Vector3(0, 0, 1))
	# gambe: piedi sul cavo, uno si alza un poco
	var lift := maxf(0.0, sin(t * 1.15 + 0.6)) * 0.12
	var hb := Basis.from_euler(Vector3(0, 0.25, sway * 0.4))
	_leg("l", hips + hb * Vector3(-0.095, -0.03, 0), Vector3(-0.11, 0.075, 0.0), Vector3(0.25, 0, 1).normalized())
	_leg("r", hips + hb * Vector3(0.095, -0.03, 0), Vector3(0.16, 0.075 + lift, 0.0), Vector3(0.25, 0, 1).normalized())


func _pose_mamma() -> void:
	# sulla roccia, si sporge verso il figlio e urla: telefono in una mano, cucchiaio di legno nell'altra
	var cyc := fmod(t, 3.2) / 3.2
	shout = clampf(sin(cyc * TAU) * 1.8, 0.0, 1.0)
	var shake := sin(t * 17.0) * (0.25 + shout)
	var hips := Vector3(0, 0.9, 0)
	var b := Basis.from_euler(Vector3(0.12 + 0.22 * shout, 0.0, shake * 0.02))
	var head_b := b * Basis.from_euler(Vector3(-0.45 * shout, 0.0, shake * 0.04))
	var r := _body(hips, b, head_b, 1.22)
	var sl: Vector3 = r[0]
	var sr: Vector3 = r[1]
	var head: Vector3 = r[2]
	# capelli ricci con chignon
	_ellip("hair", head + head_b * Vector3(0, 0.04, -0.02), head_b, Vector3(0.115, 0.11, 0.125))
	for i in 8:
		var a := float(i) / 8.0 * TAU
		_ellip("curl%d" % i, head + head_b * Vector3(cos(a) * 0.1, 0.06 + sin(a * 2.0) * 0.02, sin(a) * 0.1 - 0.02), head_b, Vector3.ONE * 0.06)
	_ellip("bun", head + head_b * Vector3(0, 0.13, -0.07), head_b, Vector3(0.07, 0.065, 0.07))
	# gonna
	(parts["skirt"] as Node3D).transform = Transform3D(Basis.from_euler(Vector3(0.05 * shout, 0, 0)), hips + Vector3(0, 0.05, 0))
	# braccio destro alzato col cucchiaio, che si agita
	var raise: Vector3 = sr + b * Vector3(0.16 + shake * 0.06, 0.5 + shake * 0.05, 0.14 + 0.1 * shout)
	var wr := _arm("r", sr, raise, sr + b * Vector3(0.6, 0.1, -0.4))
	var up := (raise - sr).normalized().lerp(Vector3.UP, 0.5).normalized()
	_seg("spoon_stick", wr + up * 0.05, wr + up * 0.33)
	var bx := up.cross(Vector3.FORWARD).normalized()
	_ellip("spoon_bowl", wr + up * 0.37, Basis(bx, up, bx.cross(up).normalized()), Vector3(0.035, 0.05, 0.012))
	# braccio sinistro: telefono davanti alla bocca
	var mouth := head + head_b * Vector3(0.0, -0.06, 0.14)
	_arm("l", sl, mouth + head_b * Vector3(-0.02, -0.03, 0.07), sl + b * Vector3(-0.5, -0.4, 0.0))
	_orient("phone", mouth + head_b * Vector3(-0.01, -0.02, 0.06), head_b * Vector3(0, 0.3, 1), head_b * Vector3(1, 0, 0))
	# gambe ben piantate
	_leg("l", hips + Vector3(-0.11, -0.03, 0), Vector3(-0.16, 0.075, 0.12), Vector3(0, 0, 1))
	_leg("r", hips + Vector3(0.11, -0.03, 0), Vector3(0.17, 0.075, -0.14), Vector3(0.1, 0, 1).normalized())


func _pose_bomba() -> void:
	# in ginocchio davanti alla bomba, chino in avanti, le mani tremano con le tronchesi
	var tremble := Vector3(sin(t * 23.0), sin(t * 19.0), sin(t * 29.0)) * 0.005
	var breath := sin(t * 3.4) * 0.012
	var hips := Vector3(0, 0.55 + breath * 0.3, -0.05)
	var b := Basis.from_euler(Vector3(0.48 + breath, sin(t * 0.7) * 0.03, 0.0))
	# ogni tanto si gira di scatto verso la mamma che urla
	var look := clampf(sin(t * 0.9) * 2.5 - 1.6, 0.0, 1.0)
	var head_b := b * Basis.from_euler(Vector3(0.35 - 0.25 * look, -0.55 * look, 0.12 * look))
	var r := _body(hips, b, head_b, 1.0)
	var sl: Vector3 = r[0]
	var sr: Vector3 = r[1]
	var head: Vector3 = r[2]
	_ellip("hair", head + head_b * Vector3(0, 0.035, -0.01), head_b, Vector3(0.1, 0.095, 0.112))
	var lh := Vector3(-0.1, 0.64, 0.5) + tremble
	var rh := Vector3(0.09, 0.67, 0.48) + tremble * 1.4
	_arm("l", sl, lh, sl + b * Vector3(-0.4, -0.4, 0.0))
	var wr := _arm("r", sr, rh, sr + b * Vector3(0.4, -0.4, 0.0))
	var fwd := Vector3(-0.15, -0.25, 1.0).normalized()
	var open := 0.4 + 0.25 * sin(t * 6.0)
	var side := fwd.cross(Vector3.UP).normalized()
	_seg("cutter_a", wr - fwd * 0.02 + side * 0.012, wr + fwd * 0.1 + side * 0.006 * open)
	_seg("cutter_b", wr - fwd * 0.02 - side * 0.012, wr + fwd * 0.1 - side * 0.006 * open)
	_orient("cutter_jaw", wr + fwd * 0.15, fwd, Vector3.UP)
	# gambe: ginocchia a terra, piedi dietro
	_leg("l", hips + Vector3(-0.1, -0.03, 0), Vector3(-0.12, 0.07, -0.52), Vector3(0, -0.4, -1).normalized())
	_leg("r", hips + Vector3(0.1, -0.03, 0), Vector3(0.13, 0.07, -0.5), Vector3(0, -0.4, -1).normalized())


func _pose_orecchio() -> void:
	# piegata verso il figlio, gli urla nell'orecchio con la mano a coppa; col cucchiaio di legno minaccia
	var cyc := fmod(t, 2.3) / 2.3
	shout = clampf(sin(cyc * TAU) * 1.8, 0.0, 1.0)
	var shake := sin(t * 17.0) * (0.25 + shout)
	var hips := Vector3(0, 0.9, 0)
	var b := Basis.from_euler(Vector3(0.5 + 0.12 * shout, 0.0, shake * 0.02))
	var head_b := b * Basis.from_euler(Vector3(-0.55 - 0.15 * shout, 0.0, shake * 0.04))
	var r := _body(hips, b, head_b, 1.22)
	var sl: Vector3 = r[0]
	var sr: Vector3 = r[1]
	var head: Vector3 = r[2]
	_ellip("hair", head + head_b * Vector3(0, 0.04, -0.02), head_b, Vector3(0.115, 0.11, 0.125))
	for i in 8:
		var a := float(i) / 8.0 * TAU
		_ellip("curl%d" % i, head + head_b * Vector3(cos(a) * 0.1, 0.06 + sin(a * 2.0) * 0.02, sin(a) * 0.1 - 0.02), head_b, Vector3.ONE * 0.06)
	_ellip("bun", head + head_b * Vector3(0, 0.13, -0.07), head_b, Vector3(0.07, 0.065, 0.07))
	(parts["skirt"] as Node3D).transform = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), hips + Vector3(0, 0.05, 0))
	# mano sinistra a coppa davanti alla bocca
	var mouth := head + head_b * Vector3(0.0, -0.06, 0.14)
	_arm("l", sl, mouth + head_b * Vector3(-0.06, -0.01, 0.05), sl + b * Vector3(-0.5, -0.4, 0.0))
	# braccio destro col cucchiaio che si agita
	var raise: Vector3 = sr + b * Vector3(0.22 + shake * 0.06, 0.42 + shake * 0.05, 0.1 + 0.12 * shout)
	var wr := _arm("r", sr, raise, sr + b * Vector3(0.6, 0.1, -0.4))
	var up := (raise - sr).normalized().lerp(Vector3.UP, 0.5).normalized()
	_seg("spoon_stick", wr + up * 0.05, wr + up * 0.33)
	var bx := up.cross(Vector3.FORWARD).normalized()
	_ellip("spoon_bowl", wr + up * 0.37, Basis(bx, up, bx.cross(up).normalized()), Vector3(0.035, 0.05, 0.012))
	# gambe: una avanti e una dietro per sporgersi
	_leg("l", hips + Vector3(-0.11, -0.03, 0), Vector3(-0.14, 0.075, 0.25), Vector3(0, 0, 1))
	_leg("r", hips + Vector3(0.11, -0.03, 0), Vector3(0.16, 0.075, -0.3), Vector3(0.1, 0, 1).normalized())
