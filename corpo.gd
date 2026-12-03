extends Node3D
# Personaggio in piedi per il livello 5: il busto, la testa e le braccia sono quelli di Giulia
# (ragazza.gd, varianti "figlio" e "mamma"); qui aggiungo il bacino e le gambe, animate con
# la cinematica inversa: i piedi seguono un ciclo di corsa senza scivolare sul pavimento.
#   var c := Corpo.new("figlio")      c.speed = 3.2  (m/s, lo imposta il livello)
# Coordinate locali: piedi a y = 0, guarda verso +Z (il livello ruota il nodo).

const Forme := preload("res://forme.gd")
const Ragazza := preload("res://ragazza.gd")

const THIGH := 0.44
const SHIN := 0.43
const ANKLE := 0.075

var kind := "figlio"
var rag: Ragazza
var speed := 0.0            # velocita' a cui si sta muovendo (la imposta il livello)
var sit := 0.0              # 0 = in piedi, 1 = seduta per terra (finale della mamma)
var crouch := 0.0           # piegato sulle ginocchia (si infila nel nascondiglio)
var phase := 0.0
var run_amt := 0.0
var hip_y := 0.93
var hips: Node3D
var skirt: Node3D
var legs: Array = []        # per lato: [coscia, ginocchio, stinco, piede]
var feet_pos: Array[Vector3] = [Vector3(-0.095, 0, 0), Vector3(0.095, 0, 0)]
var hand_slipper: Node3D    # mamma: la ciabatta in mano (visibile quando sta per tirarla)


func _init(k: String = "figlio") -> void:
	kind = k


func _ready() -> void:
	var mamma := kind == "mamma"
	hip_y = 0.87 if mamma else 0.93
	rag = Ragazza.new()
	rag.variant = kind
	rag.standing = true
	rag.position = Vector3(0, hip_y - Ragazza.PELVIS.y, 0)
	add_child(rag)
	rag.set_mode("corsa")
	rag.fast_arms = true
	hips = Node3D.new()
	hips.position = Vector3(0, hip_y, 0)
	add_child(hips)
	var legs_m: Material
	var shoe_m: Material
	var sole_m := Forme.mat("suola", "", {"albedo_color": Color(0.85, 0.84, 0.8), "roughness": 0.7})
	if mamma:
		legs_m = Forme.mat("calze_mamma5", "", {"albedo_color": Color(0.8, 0.63, 0.55), "roughness": 0.5, "rim_enabled": true, "rim": 0.25})
		shoe_m = Forme.mat("ciabatta_pile", "pile", {"uv1_triplanar": true, "uv1_scale": Vector3(8, 8, 8)})
		sole_m = Forme.mat("suola_ciabatta", "", {"albedo_color": Color(0.35, 0.22, 0.25), "roughness": 0.8})
		# gonna svasata grigio scuro e grembiule a quadretti con la tasca piena di ciabatte
		var gonna := Forme.mat("gonna_mamma5", "velluto", {"albedo_color": Color(0.22, 0.2, 0.24), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "cull_mode": BaseMaterial3D.CULL_DISABLED})
		skirt = Node3D.new()
		hips.add_child(skirt)
		var prof := Forme.pts([[0.0, 0.1], [0.16, 0.1], [0.18, 0.02], [0.22, -0.15], [0.3, -0.42], [0.33, -0.49], [0.32, -0.495]])
		Forme.mi(skirt, Forme.lathe("gonna_corpo", prof, 32, 0.0, 0.018, 11), gonna, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.82))
		var vichy := Forme.mat("grembiule_vichy", "vichy", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "cull_mode": BaseMaterial3D.CULL_DISABLED})
		# grembiule: solo l'arco davanti della gonna, appena staccato
		var ap := _front_lathe(Forme.pts([[0.19, 0.06], [0.215, -0.1], [0.27, -0.33], [0.28, -0.36]]), 1.5)
		Forme.mi(skirt, ap, vichy, Vector3(0, 0, 0.012), Vector3.ZERO, Vector3(1.03, 1.0, 0.87))
		Forme.mi(skirt, Forme.box(0.15, 0.1, 0.02), vichy, Vector3(0.08, -0.17, 0.235), Vector3(-10, 0, 0))
		hand_slipper = slipper(null)
	else:
		legs_m = Forme.mat("jeans_figlio", "jeans", {"uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5)})
		shoe_m = Forme.mat("scarpe_ginnastica", "", {"albedo_color": Color(0.92, 0.92, 0.9), "roughness": 0.5})
		var prof := Forme.pts([[0.0, 0.1], [0.155, 0.1], [0.165, 0.0], [0.16, -0.1], [0.12, -0.16], [0.0, -0.17]])
		Forme.mi(hips, Forme.lathe("jeans_bacino", prof, 28), legs_m, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.72))
		Forme.mi(hips, Forme.cyl(0.158, 0.158, 0.03, 28), Forme.mat("cintura", "pelle", {"albedo_color": Color(0.25, 0.15, 0.1)}), Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.73))
	for side in 2:
		var thigh := Forme.mi(self, _taper(0.072 if mamma else 0.074, 0.052, THIGH), legs_m)
		var knee := Forme.mi(self, Forme.sphere(0.052, 14), legs_m)
		var shin := Forme.mi(self, _taper(0.05, 0.036, SHIN), legs_m)
		var foot := Node3D.new()
		add_child(foot)
		if mamma:
			Forme.mi(foot, Forme.box(0.095, 0.025, 0.25), sole_m, Vector3(0, -ANKLE + 0.0125, 0.05))
			Forme.mi(foot, Forme.sphere(1.0, 16), shoe_m, Vector3(0, -ANKLE + 0.045, 0.09), Vector3.ZERO, Vector3(0.055, 0.035, 0.09))
			Forme.mi(foot, Forme.sphere(1.0, 12), legs_m, Vector3(0, -ANKLE + 0.05, -0.02), Vector3.ZERO, Vector3(0.04, 0.035, 0.07))
		else:
			Forme.mi(foot, Forme.box(0.105, 0.03, 0.28), sole_m, Vector3(0, -ANKLE + 0.015, 0.055))
			Forme.mi(foot, Forme.sphere(1.0, 16), shoe_m, Vector3(0, -ANKLE + 0.055, 0.07), Vector3.ZERO, Vector3(0.052, 0.05, 0.135))
			Forme.mi(foot, Forme.cyl(0.048, 0.05, 0.07, 14), shoe_m, Vector3(0, -ANKLE + 0.07, -0.02))
			Forme.mi(foot, Forme.box(0.06, 0.012, 0.1), Forme.mat("lacci", "", {"albedo_color": Color(0.15, 0.2, 0.5)}), Vector3(0, -ANKLE + 0.1, 0.08), Vector3(-18, 0, 0))
		# la mamma: la coscia resta sotto la gonna (correndo spunterebbe davanti al grembiule)
		thigh.visible = not mamma
		legs.append([thigh, knee, shin, foot])
	_update(0.0)


func _process(delta: float) -> void:
	_update(delta)


func _update(delta: float) -> void:
	var mamma := kind == "mamma"
	# passo e frequenza: la mamma fa passi corti e veloci
	var target_amt := clampf(speed / (4.0 if not mamma else 3.6), 0.0, 1.0)
	run_amt = lerpf(run_amt, target_amt, 1.0 - exp(-delta * 8.0)) if delta > 0.0 else target_amt
	var freq := lerpf(1.5, 2.7 if not mamma else 3.1, run_amt)
	if speed > 0.05:
		phase = fmod(phase + delta * freq * TAU, TAU * 64.0)
	var cyc_len := speed / freq if speed > 0.05 else 0.0
	var beta := lerpf(0.6, 0.38, run_amt)              # frazione d'appoggio: camminata 60%, corsa 38%
	var lift := lerpf(0.07, 0.2 if not mamma else 0.13, run_amt)
	# bacino: su e giu' due volte per ciclo, un po' piu' basso quando corre
	var bob := absf(cos(phase)) * 0.035 * run_amt
	var hy := hip_y - 0.03 * run_amt - bob * 0.5 + 0.012
	hy = lerpf(hy, hip_y - 0.22, crouch)
	hy = lerpf(hy, 0.13, sit)
	hips.position = Vector3(0, hy, lerpf(0.0, -0.08, sit))
	hips.rotation = Vector3(0, 0.1 * sin(phase) * run_amt, 0)
	rag.position = Vector3(0, hy - Ragazza.PELVIS.y, hips.position.z)
	rag.run_phase = phase
	rag.run_amt = run_amt
	if skirt != null:
		skirt.rotation.x = -0.05 * run_amt + 0.04 * sin(phase * 2.0) * run_amt
	for side in 2:
		var sgn := -1.0 if side == 0 else 1.0
		var hip := Vector3(sgn * 0.09, hy - 0.06, hips.position.z)
		var ph := phase + (PI if side == 1 else 0.0)
		var s := fmod(ph, TAU) / TAU
		var fz := 0.0
		var fy := 0.0
		var pitch := 0.0
		if cyc_len > 0.0:
			var reach := beta * cyc_len * 0.5
			if s < beta:
				fz = lerpf(reach, -reach, s / beta)           # piede piantato: scorre indietro rispetto al corpo
			else:
				var u := (s - beta) / (1.0 - beta)
				fz = lerpf(-reach, reach, smoothstep(0.0, 1.0, u))
				fy = lift * sin(PI * u) * (1.0 + 0.4 * run_amt * (1.0 - u))
				pitch = -0.6 * sin(PI * u) * run_amt + 0.25 * sin(PI * u * 2.0) * run_amt
		var foot := Vector3(sgn * 0.1, ANKLE + fy, fz)
		# seduta: gambe distese in avanti; accovacciato: piedi un po' larghi
		foot = foot.lerp(Vector3(sgn * 0.13, 0.07, 0.62), sit)
		foot.x += sgn * 0.06 * crouch
		feet_pos[side] = foot
		var pole := hip + Vector3(sgn * 0.04, 0.0, 1.0)
		if sit > 0.5:
			pole = hip + Vector3(sgn * 0.1, 1.0, 0.3)
		var r := _ik(hip, foot, THIGH, SHIN, pole)
		var knee: Vector3 = r[0]
		var ankle: Vector3 = r[1]
		var parts: Array = legs[side]
		_between(parts[0], hip, knee)
		(parts[1] as Node3D).position = knee
		_between(parts[2], knee, ankle)
		var f := parts[3] as Node3D
		f.position = ankle
		f.rotation = Vector3(pitch + (-0.9 * sit), 0.0, 0.0)
	# la ciabatta in mano segue la mano destra
	if hand_slipper != null:
		var h: Node3D = rag.hands[0]
		hand_slipper.transform = rag.transform * h.transform * Transform3D(Basis.from_euler(Vector3(1.3, 0.0, 0.2)), Vector3(0.0, 0.08, 0.03))


# ------------------------------------------------------------ mesh

# La ciabatta di pile rosa (quella che vola): suola sagomata e fascia imbottita sul davanti.
# Se parent e' null la attacca a questo personaggio.
func slipper(parent: Node3D) -> Node3D:
	var n := make_slipper()
	if parent == null:
		add_child(n)
	else:
		parent.add_child(n)
	return n


static func make_slipper() -> Node3D:
	var n := Node3D.new()
	var pile := Forme.mat("ciabatta_pile", "pile", {"uv1_triplanar": true, "uv1_scale": Vector3(8, 8, 8)})
	var sole := Forme.mat("suola_ciabatta", "", {"albedo_color": Color(0.35, 0.22, 0.25), "roughness": 0.8})
	var prof := Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.052, 0.02], [0.0, 0.021]])
	Forme.mi(n, Forme.lathe("suola_ciabatta_volante", prof, 20), sole, Vector3(0, -0.01, 0), Vector3.ZERO, Vector3(1.0, 1.0, 2.5))
	Forme.mi(n, Forme.sphere(1.0, 16), pile, Vector3(0, 0.02, 0.05), Vector3.ZERO, Vector3(0.054, 0.035, 0.075))
	Forme.mi(n, Forme.sphere(1.0, 12), Forme.mat("pon_pon", "pile", {"albedo_color": Color(1.2, 1.1, 1.15)}), Vector3(0, 0.05, 0.08), Vector3.ZERO, Vector3(0.025, 0.022, 0.022))
	return n


# tornio aperto: solo l'arco davanti (grembiule), apertura in radianti
func _front_lathe(prof: PackedVector2Array, arc: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	for i in prof.size() - 1:
		for j in seg:
			var a0 := -arc * 0.5 + arc * float(j) / float(seg)
			var a1 := -arc * 0.5 + arc * float(j + 1) / float(seg)
			var p00 := Vector3(sin(a0) * prof[i].x, prof[i].y, cos(a0) * prof[i].x)
			var p01 := Vector3(sin(a1) * prof[i].x, prof[i].y, cos(a1) * prof[i].x)
			var p10 := Vector3(sin(a0) * prof[i + 1].x, prof[i + 1].y, cos(a0) * prof[i + 1].x)
			var p11 := Vector3(sin(a1) * prof[i + 1].x, prof[i + 1].y, cos(a1) * prof[i + 1].x)
			for v in [p00, p10, p01, p01, p10, p11]:
				st.set_uv(Vector2(v.x * 3.0, v.y * 3.0))
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# capsula affusolata (asse Y, centrata) lunga len tra i centri
func _taper(r0: float, r1: float, length: float) -> ArrayMesh:
	var pts: Array = []
	for k in 7:
		var a := PI * 0.5 * float(k) / 6.0
		pts.append([r0 * sin(a), -length * 0.5 - r0 * cos(a)])
	for k in 7:
		var a := PI * 0.5 * float(k) / 6.0
		pts.append([r1 * cos(a), length * 0.5 + r1 * sin(a)])
	return Forme.lathe("gamba_%.3f_%.3f_%.3f" % [r0, r1, length], Forme.pts(pts), 18)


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
	return [a + dir * x + pp * h, a + dir * dist]


func _between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var ref := Vector3.BACK
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	n.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
