extends Node3D
# Vista in prima persona del cameriere: avambraccio con camicia arrotolata e orologio,
# mano sotto il vassoio con il pollice sul bordo, vassoio in acciaio e panino.
# Va aggiunto come figlio della Camera3D (coordinate della camera: -Z avanti, +Y su).

const Forme := preload("res://forme.gd")
const A := preload("res://anatomia.gd")

const GOOGLY_EYES := true            # occhietti sul panino (false = panino serio)
const TRAY_R := 0.216
const TRAY_TOP := 0.005              # altezza del piano del vassoio
const HAND_DIR := Vector3(0.67, 0.0, 0.74)          # direzione dal centro del vassoio verso il polso (lunghezza ~1)
const WRIST := Vector3(0.67, 0.0, 0.74) * 0.236 + Vector3(0, -0.03, 0)   # polso, nel sistema del vassoio (appena fuori dal palmo)
const ELBOW := Vector3(0.5, -0.44, -0.18)      # gomito, nel sistema della camera (fuori schermo)

var tray_pos := Vector3(0.05, -0.16, -0.52)   # centro del vassoio rispetto alla camera
var level_deg := 22.0                           # tiene il vassoio in piano anche se la testa guarda in basso
var tilt_deg := 0.0                            # + = lato destro giu'
var sway := Vector3.ZERO

var tray_rig: Node3D
var panino: Node3D
var forearm: MeshInstance3D
var sleeve: MeshInstance3D
var cuff: MeshInstance3D
var watch_band: MeshInstance3D
var watch_case: MeshInstance3D
var watch_dial: MeshInstance3D
var eyes: Array[Node3D] = []
var pupils: Array[MeshInstance3D] = []
var t := 0.0
var blink := 0.0


func _ready() -> void:
	var skin := Forme.mat("pelle_umana", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "rim_enabled": true, "rim": 0.15, "rim_tint": 0.6, "normal_scale": 0.6})
	var shirt := Forme.mat("camicia", "camicia", {"normal_scale": 0.8})
	var steel := Forme.mat("acciaio", "acciaio", {"albedo_color": Color(0.8, 0.81, 0.83), "metallic": 1.0})
	steel.metallic_texture = Forme.tex("acciaio_o.png")
	steel.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	var leather := Forme.mat("cinturino", "", {"albedo_color": Color(0.16, 0.09, 0.05), "roughness": 0.55})
	var chrome := Forme.mat("cromo", "", {"albedo_color": Color(0.85, 0.85, 0.87), "metallic": 1.0, "roughness": 0.18})
	var dial := Forme.mat("quadrante", "orologio", {"roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
	var nail := Forme.mat("unghia", "", {"albedo_color": Color(0.93, 0.75, 0.7), "roughness": 0.25})

	# --- vassoio
	tray_rig = Node3D.new()
	add_child(tray_rig)
	var prof := Forme.pts([[0.0, 0.0], [0.19, 0.0], [0.205, 0.004], [0.212, 0.015], [TRAY_R, 0.021], [0.21, 0.022], [0.2, 0.009], [0.19, TRAY_TOP], [0.0, TRAY_TOP]])
	Forme.mi(tray_rig, Forme.lathe("vassoio", prof, 64), steel)

	# --- mano: palmo sotto il bordo del vassoio, quattro dita sotto il piano,
	# pollice che parte dal lato del palmo e si chiude sopra il bordo. Tutti i pezzi
	# si toccano/compenetrano: nessuna parte staccata.
	var u := HAND_DIR                                   # dal centro del vassoio verso il braccio
	var v := u.cross(Vector3.UP).normalized() * -1.0    # lato del pollice (mano destra, palmo in su)
	var palm_c := u * 0.172 + Vector3(0, -0.026, 0)
	var palm := Forme.mi(tray_rig, Forme.sphere(1.0, 24), skin)
	_aim(palm, palm_c, u, Vector3(0.043, 0.019, 0.06))
	# dita: dal bordo anteriore del palmo verso il centro, appoggiate sotto il vassoio
	for i in 4:
		var off := -0.027 + 0.018 * i
		var fl: float = [0.05, 0.062, 0.066, 0.06][i]
		var r: float = [0.0085, 0.0095, 0.0098, 0.0095][i]
		var f0 := palm_c - u * 0.045 + v * off + Vector3(0, 0.008, 0)
		var f1 := f0 - u * fl + Vector3(0, 0.006, 0)
		f1.y = minf(f1.y, -r - 0.001)
		_segment(Forme.mi(tray_rig, Forme.capsule(r, 0.06), skin), f0, f1, r)
	# pollice: base dentro il palmo, gira attorno al bordo e finisce sopra il piano
	var th0 := palm_c + v * 0.03 + u * 0.012
	var rd := Vector3(th0.x, 0, th0.z).normalized()
	var th1 := rd * (TRAY_R + 0.014) + Vector3(0, -0.006, 0)
	var th2 := rd * (TRAY_R - 0.004) + Vector3(0, 0.036, 0)
	var th3 := rd * (TRAY_R - 0.04) + Vector3(0, 0.019, 0)
	_segment(Forme.mi(tray_rig, Forme.capsule(0.013, 0.06), skin), th0, th1, 0.013)
	_segment(Forme.mi(tray_rig, Forme.capsule(0.0125, 0.06), skin), th1, th2, 0.0125)
	_segment(Forme.mi(tray_rig, Forme.capsule(0.0112, 0.06), skin), th2, th3, 0.0112)
	var nail_n := Forme.mi(tray_rig, Forme.sphere(1.0, 12), nail)
	_aim(nail_n, th3 + (th2 - th3).normalized() * 0.006 + Vector3(0, 0.0095, 0), th3 - th2, Vector3(0.0075, 0.003, 0.009))

	# --- avambraccio (si allunga tra gomito fisso e polso che segue il vassoio)
	forearm = Forme.mi(self, A.avambraccio(1.0, 0.037, 0.0265, 0.76), skin)      # avambraccio vero: ventre muscolare, polso piatto
	sleeve = Forme.mi(self, Forme.cyl(0.05, 0.056, 1.0, 28), shirt)
	cuff = Forme.mi(self, _torus(0.036, 0.062), shirt)
	watch_band = Forme.mi(self, _torus(0.027, 0.034), leather)
	watch_case = Forme.mi(self, Forme.cyl(0.0195, 0.0195, 0.009, 32), chrome)
	watch_dial = Forme.mi(self, Forme.quad(0.031, 0.031), dial, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)

	# --- panino
	panino = Node3D.new()
	panino.position = Vector3(0, TRAY_TOP, 0)
	tray_rig.add_child(panino)
	_build_panino()
	update_view(0.0, 0.0, 0.0, 0.0, 0.0)


func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 12
	return m


# Posiziona una mesh "a cilindro" (asse Y, alta 1) tra i punti a e b.
func _between(n: Node3D, a: Vector3, b: Vector3, stretch: bool = true) -> void:
	var d := b - a
	var dl := maxf(d.length(), 0.0001)
	var y := d / dl
	var ref := Vector3.BACK
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	var ys := y * dl if stretch else y
	n.transform = Transform3D(Basis(x, ys, z), (a + b) * 0.5)


# Orienta n con l'asse Z lungo zdir (coordinate locali del genitore) e applica la scala.
func _aim(n: Node3D, pos: Vector3, zdir: Vector3, scl: Vector3) -> void:
	var z := zdir.normalized()
	var ref := Vector3.UP
	if absf(z.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := ref.cross(z).normalized()
	var y := z.cross(x).normalized()
	n.transform = Transform3D(Basis(x * scl.x, y * scl.y, z * scl.z), pos)


# Capsule del pollice: la capsula e' alta (len + 2r), la centriamo tra a e b.
func _segment(n: MeshInstance3D, a: Vector3, b: Vector3, r: float) -> void:
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = a.distance_to(b) + r * 2.0
	cm.radial_segments = 16
	cm.rings = 6
	n.mesh = cm
	_between(n, a, b, false)


func _build_panino() -> void:
	var bread := Forme.mat("pane", "pane", {"roughness": 0.75})
	var crumb := Forme.mat("mollica", "mollica", {})
	var lettuce := Forme.mat("insalata", "insalata", {"cull_mode": BaseMaterial3D.CULL_DISABLED, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.3, "roughness": 0.45})
	var tomato := Forme.mat("pomodoro", "", {"albedo_color": Color(0.78, 0.1, 0.06), "roughness": 0.22, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4, "clearcoat_enabled": true, "clearcoat": 0.5})
	var meat := Forme.mat("carne", "carne", {"uv1_scale": Vector3(2, 2, 2)})
	var cheese := Forme.mat("formaggio", "", {"albedo_color": Color(0.98, 0.66, 0.14), "roughness": 0.35, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4})
	var seed_m := Forme.mat("sesamo", "", {"albedo_color": Color(0.96, 0.9, 0.74), "roughness": 0.5})

	Forme.mi(panino, Forme.lathe("pane_sotto", Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.058, 0.006], [0.061, 0.016], [0.059, 0.022], [0.0, 0.023]]), 40), bread)
	Forme.mi(panino, Forme.cyl(0.057, 0.057, 0.003, 40), crumb, Vector3(0, 0.0235, 0))
	Forme.mi(panino, Forme.lathe("insalata", Forme.pts([[0.0, 0.0], [0.073, 0.004], [0.075, 0.009], [0.0, 0.007]]), 48, 0.0, 0.09, 11), lettuce, Vector3(0, 0.024, 0))
	Forme.mi(panino, Forme.cyl(0.052, 0.052, 0.007, 32), tomato, Vector3(0.006, 0.034, 0.004))
	Forme.mi(panino, Forme.lathe("hamburger", Forme.pts([[0.0, 0.0], [0.06, 0.0], [0.065, 0.008], [0.061, 0.017], [0.0, 0.017]]), 40), meat, Vector3(0, 0.037, 0))
	Forme.mi(panino, Forme.box(0.112, 0.003, 0.112), cheese, Vector3(0, 0.055, 0), Vector3(0, 45, 0))
	var top := Node3D.new()
	top.position = Vector3(0, 0.056, 0)
	panino.add_child(top)
	var tp := Forme.pts([[0.0, 0.0], [0.058, 0.0], [0.064, 0.008], [0.063, 0.02], [0.056, 0.035], [0.043, 0.046], [0.024, 0.053], [0.0, 0.055]])
	Forme.mi(top, Forme.lathe("pane_sopra", tp, 48), bread)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 22:
		var th := rng.randf_range(0.0, TAU)
		var ph := rng.randf_range(0.15, 1.1)
		var p := Vector3(0.061 * sin(ph) * cos(th), 0.055 * cos(ph), 0.061 * sin(ph) * sin(th))
		if p.z > 0.025 and absf(p.x) < 0.03 and ph > 0.6:
			continue   # lascia libera la "faccia" per gli occhi
		var s := Forme.mi(top, Forme.sphere(1.0, 8), seed_m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		_aim(s, p, p, Vector3(0.0035, 0.006, 0.0016))
	if GOOGLY_EYES:
		var white := Forme.mat("occhio", "", {"albedo_color": Color(0.97, 0.97, 0.95), "roughness": 0.08, "clearcoat_enabled": true, "clearcoat": 1.0})
		var black := Forme.mat("pupilla", "", {"albedo_color": Color(0.02, 0.02, 0.02), "roughness": 0.1})
		for sx in [-1.0, 1.0]:
			var th: float = PI * 0.5 - float(sx) * 0.36
			var ph := 0.95
			var p := Vector3(0.062 * sin(ph) * cos(th), 0.056 * cos(ph), 0.062 * sin(ph) * sin(th))
			var e := Node3D.new()
			e.position = p
			top.add_child(e)
			Forme.mi(e, Forme.sphere(0.014, 20), white)
			var pu := Forme.mi(e, Forme.sphere(0.0062, 14), black, Vector3(0, 0, 0.0105))
			eyes.append(e)
			pupils.append(pu)


# Chiamata ogni frame dal livello.
#   x: posizione del panino sul vassoio (m), v: velocita', fear 0..1, look -1..1
func update_view(x: float, v: float, fear: float, look: float, delta: float) -> void:
	t += delta
	# vassoio: posizione + piccolo ondeggiamento + inclinazione
	tray_rig.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-tilt_deg)) * Basis(Vector3(1, 0, 0), deg_to_rad(level_deg)), tray_pos + sway)
	panino.position = Vector3(x, TRAY_TOP, 0.0)
	panino.rotation = Vector3(0, -x * 1.5, clampf(-v * 0.9, -0.3, 0.3))
	# occhietti
	blink -= delta
	var open := 1.0
	if blink < 0.0:
		open = 0.1
		if blink < -0.12:
			blink = randf_range(2.0, 4.5)
	for i in eyes.size():
		var e: Node3D = eyes[i]
		var sc := (1.0 + 0.4 * fear) * (1.0 + 0.06 * sin(t * 40.0) * fear)
		e.scale = Vector3(sc, sc * open, sc)
		pupils[i].position = Vector3(clampf(look, -1.0, 1.0) * 0.0045, -0.002 * fear, 0.0105)
	# braccio: dal gomito (fisso) al polso (che segue il vassoio)
	var wrist := tray_rig.transform * WRIST
	var dir := (wrist - ELBOW).normalized()
	_between(forearm, ELBOW, wrist + dir * 0.02)
	var sleeve_end := ELBOW + dir * 0.2
	_between(sleeve, ELBOW - dir * 0.15, sleeve_end)
	_between(cuff, sleeve_end - dir * 0.012, sleeve_end + dir * 0.012, false)
	var wpos := wrist - dir * 0.045
	_between(watch_band, wpos - dir * 0.006, wpos + dir * 0.006, false)
	# quadrante sul lato dell'avambraccio rivolto verso chi guarda
	var to_cam := (-wpos).normalized()
	var up := (to_cam - dir * to_cam.dot(dir)).normalized()
	var case_pos := wpos + up * 0.031
	_between(watch_case, case_pos - up * 0.0045, case_pos + up * 0.0045, false)
	var zx := up
	var yx := dir
	var xx := yx.cross(zx).normalized()
	watch_dial.transform = Transform3D(Basis(xx, yx, zx), case_pos + up * 0.0047)
