extends Node3D
# LIVELLO 3: le mie mani mentre corro (attaccate alla camera, spazio della camera: -Z davanti).
# La destra tiene il telefono con la chiamata della mamma e dondola con la corsa;
# la sinistra, chiusa a pugno, entra in vista a ogni falcata. Maniche della felpa.
#   var mani := CorsaMani.new();  cam.add_child(mani)
#   mani.update(delta, fase_del_passo, quanto_corro_0_1, mamma_parla, secondi_di_chiamata)

const Forme := preload("res://forme.gd")
const A := preload("res://anatomia.gd")
const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")
const Telefono3D := preload("res://telefono3d.gd")

const PHONE_BASE := Vector3(0.155, -0.165, -0.43)
const ELBOW_R := Vector3(0.3, -0.5, -0.12)
const ELBOW_L := Vector3(-0.32, -0.56, -0.08)

var phone
var hand_r: Node3D
var hand_l: Node3D
var fore_r: MeshInstance3D
var fore_l: MeshInstance3D
var cuff_r: MeshInstance3D
var cuff_l: MeshInstance3D
var t := 0.0


func _ready() -> void:
	var skin := Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var hoodie := Forme.mat("felpa", "velluto", {"albedo_color": Color(0.42, 0.43, 0.46), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "normal_scale": 0.5})
	var rib := Forme.mat("felpa_polsino", "persiana", {"albedo_color": Color(1.1, 1.1, 1.15) * 0.4, "uv1_scale": Vector3(1, 6, 1)})
	phone = Telefono3D.new()
	add_child(phone)
	hand_r = _hand(GD.MANO_RILASSATA, false, skin)
	hand_l = _hand(GD.MANO_PRESA, true, skin)
	# maniche della felpa: morbide, piu' larghe al gomito, con le grinze
	fore_r = Forme.mi(self, A.avambraccio(0.3, 0.049, 0.041, 0.9, 0.8), hoodie)
	fore_l = Forme.mi(self, A.avambraccio(0.3, 0.049, 0.041, 0.9, 0.8), hoodie)
	cuff_r = Forme.mi(self, Forme.cyl(0.042, 0.042, 0.04, 20), rib)
	cuff_l = Forme.mi(self, Forme.cyl(0.042, 0.042, 0.04, 20), rib)
	for n in [phone, hand_r, hand_l, fore_r, fore_l, cuff_r, cuff_l]:
		_no_shadow(n)
	update(0.0, 0.0, 1.0, false, 0.0)


# ph: fase della corsa (radianti, un passo = PI); run: 0 = fermo, 1 = corsa piena
func update(delta: float, ph: float, run: float, voice: bool, call_time: float) -> void:
	t += delta
	# telefono: oscilla con il passo, un po' in ritardo rispetto alla testa
	var sw := sin(ph - 0.5)
	var pos := PHONE_BASE + Vector3(sw * 0.014, -absf(cos(ph - 0.5)) * 0.022 + 0.011, sw * 0.02) * run
	pos += Vector3(0, -0.06, 0.05) * (1.0 - run)
	var n := (-pos).normalized()
	n = (n + Vector3(-0.1, 0.05, 0.0)).normalized()
	var y := Vector3.UP - n * n.dot(Vector3.UP)
	y = y.normalized().rotated(n, deg_to_rad(10.0 + sw * 4.0 * run))
	var x := y.cross(n).normalized()
	var b := Basis(x, y, n)
	phone.transform = Transform3D(b, pos)
	phone.update_screen(delta, true, voice, call_time)
	# presa come nel livello 2: dita in diagonale che avvolgono il bordo sinistro, pollice a destra
	# dita piu' in verticale e la mano piu' dietro: prima le dita uscivano dritte dal bordo come se lo trapassassero
	var hf := (-x * 0.42 + y * 0.91).normalized()
	var hb := Basis(hf.cross(n).normalized(), hf, n)
	var wrist := pos + x * 0.046 - y * 0.088 - n * 0.03
	hand_r.transform = Transform3D(hb.scaled(Vector3(1.05, 1.05, 1.05)), wrist)
	_place_between(fore_r, ELBOW_R + Vector3(0, sw * 0.03, sw * 0.04) * run, wrist - hf * 0.03)
	_place_between(cuff_r, wrist - hf * 0.05, wrist - hf * 0.012)
	# pugno sinistro: avanti e in alto quando il braccio va avanti (fase opposta)
	var fw := maxf(0.0, sin(ph + PI))
	var lp := Vector3(-0.23 + fw * 0.03, -0.46 + fw * 0.17, -0.3 - fw * 0.12) * Vector3(1, 1, 1)
	lp = lp.lerp(Vector3(-0.26, -0.6, -0.3), 1.0 - run)
	var lf := Vector3(0.25, 0.55, -0.8).normalized()
	var lpalm := Vector3(0.9, -0.1, 0.3)
	lpalm = (lpalm - lf * lpalm.dot(lf)).normalized()
	hand_l.transform = Transform3D(Basis(lf.cross(lpalm).normalized(), lf, lpalm).scaled(Vector3(1.08, 1.08, 1.08)), lp)
	_place_between(fore_l, ELBOW_L + Vector3(0, fw * 0.06, -fw * 0.05), lp - lf * 0.03)
	_place_between(cuff_l, lp - lf * 0.05, lp - lf * 0.012)


func _hand(data: Dictionary, mirror: bool, skin: Material) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	var mi := MeshInstance3D.new()
	mi.mesh = Ragazza._mesh(data, mirror)
	mi.material_override = skin
	h.add_child(mi)
	return h


func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_no_shadow(ch)


# capsula con asse Y messa tra a e b (la lunghezza segue la distanza)
func _place_between(n: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var yv := (b - a)
	var len := yv.length()
	yv = yv.normalized()
	var ref := Vector3.BACK if absf(yv.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv).normalized()
	var mesh := n.mesh
	var base_len := 0.3
	if mesh is CapsuleMesh:
		base_len = (mesh as CapsuleMesh).height - (mesh as CapsuleMesh).radius * 2.0
	elif mesh is CylinderMesh:
		base_len = (mesh as CylinderMesh).height
	var sy := len / maxf(base_len, 0.001)
	n.transform = Transform3D(Basis(xv, yv * sy, zv), (a + b) * 0.5)
