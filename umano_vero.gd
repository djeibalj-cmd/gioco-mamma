extends Node3D
# Personaggio vero (modello GLB con scheletro: mamma, figlio, zia, giulia) al posto di quello fatto a mano.
# Il personaggio procedurale (ragazza.gd, e corpo.gd se e' in piedi) resta invisibile e fa da "regista":
# busto, testa, polsi, mani e piedi muovono le ossa del modello vero.
# Si attiva con   rag.modello = "mamma"   (oppure corpo.modello) prima di add_child.
# Tre casi:
#   - dentro un Corpo (in piedi, corre): bacino all'altezza dell'anca del Corpo, piedi sui suoi piedi
#   - Ragazza con modello_piedi = true: in piedi ferma (piedi a terra, gambe dritte)
#   - Ragazza seduta: cosce in avanti, piedi a terra

const A := preload("res://anatomia.gd")
const D := preload("res://giulia_dati.gd")
const DIR := "res://assets/modelli/"
const ALTEZZA := {"mamma": 1.62, "zia": 1.6, "figlio": 1.78, "giulia": 1.68}
const POLSO_MAX := deg_to_rad(42.0)   # piegatura massima del polso (dorso/palmo)
const MOD_H := 1.9                 # altezza dei modelli (tutti generati alti 1.9)
const PELVIS := Vector3(0.0, 0.56, 0.0)
const UPPER := 0.27
const FORE := 0.245
const CURL := {"PIATTA": 0.08, "RILASSATA": 0.45, "PRESA": 1.15, "PINZA": 0.85}

static var _mat_cache := {}
static var _ossa_cache := {}

var nome := "giulia"
var piedi := false
var rag: Node3D
var corpo: Node3D = null
var K := 1.0
var skel: Skeleton3D
var mi: MeshInstance3D
var _par: Array[int] = []
var _rest: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _bn := {}
var _fing_l: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # per lato (0 destra, 1 sinistra): dita e palmo nello spazio dell'osso della mano
var _palm_l: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _curl := [0.3, 0.3]
var _nascosti := 0
const LATI := ["Right", "Left"]
const DITA := ["Index", "Middle", "Ring", "Pinky", "Thumb"]


static func _xf(a: Array) -> Transform3D:
	return Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]), Vector3(a[9], a[10], a[11]))


static func _tex(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			# 2048 solo con qualita' Ultra: a 1024 occupano 4 volte meno memoria video
			var imp = Engine.get_main_loop().root.get_node_or_null("Impostazioni") if Engine.get_main_loop() is SceneTree else null
			var lato := 2048 if imp != null and int(imp.gfx.get("qualita", 2)) >= 3 else 1024
			if img.get_width() > lato:
				img.resize(lato, lato * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	# nel gioco esportato i png/jpg originali non ci sono: c'e' la versione importata
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


# il modello vero dentro una ragazza (o null)
static func di(r: Node) -> Node:
	if r == null:
		return null
	for c in r.get_children():
		if c.get_script() == load("res://umano_vero.gd"):
			return c
	return null


# nodo che segue un osso del modello vero (per cappelli, oggetti in mano...). null se lo scheletro non c'e' ancora
func attacca(osso: String) -> Node3D:
	if skel == null or skel.find_bone(osso) < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = osso
	skel.add_child(ba)
	return ba


# la mano della mamma appoggiata SOPRA la spalla vera del figlio (lato sinistro, +x): polso appena fuori dalla
# spalla, palmo sul deltoide, dita verso il collo. Da chiamare a ogni fotogramma. false se il figlio non ha il modello vero
static func mano_su_spalla(son: Node3D, mom: Node3D) -> bool:
	var uv = di(son)
	if uv == null or uv.skel == null:
		return false
	var bi: int = uv.skel.find_bone("LeftArm")
	if bi < 0:
		return false
	var sx: Transform3D = uv.skel.global_transform
	var top: Vector3 = sx * (uv.skel.get_bone_global_pose(bi).origin + Vector3(0.0, 0.076, 0.0))   # pelle sopra l'articolazione
	var bx: Vector3 = (son.global_transform.basis.x as Vector3).normalized()
	var by: Vector3 = (son.global_transform.basis.y as Vector3).normalized()
	var bz: Vector3 = (son.global_transform.basis.z as Vector3).normalized()
	var wrist := top + bx * 0.1 + by * 0.03 - bz * 0.005
	var dir := (-bx - by * 0.12 + bz * 0.1).normalized()
	mom.set("grab_local", mom.to_local(wrist))
	mom.set("grab_dir", mom.global_transform.basis.inverse() * dir)
	return true


static func esiste(n: String) -> bool:
	return FileAccess.file_exists(DIR + n + "_ossa.json") and ResourceLoader.exists(DIR + n + "_rig.res")


static func materiale(n: String) -> StandardMaterial3D:
	if _mat_cache.has(n):
		return _mat_cache[n]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(DIR + n + "_a.jpg")
	var nt := _tex(DIR + n + "_n.png")
	if nt != null:
		m.normal_enabled = true
		m.normal_texture = nt
	var mr := _tex(DIR + n + "_mr.png")
	if mr != null:
		m.roughness_texture = mr
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = mr
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.metallic = 1.0
	m.metallic_specular = 0.4
	if n == "giulia":
		# la pelle sembrava cartapesta: rilievi piu' leggeri e un velo di lucido in piu'
		# (il reticolo su collo e petto lo facevano i riflessi SSR del livello 2, spenti li')
		m.normal_scale = 0.5
		m.roughness = 0.82                 # moltiplica la mappa: da ~0.68 a ~0.56
		m.metallic_specular = 0.5
	_mat_cache[n] = m
	return m


func _ready() -> void:
	rag = get_parent() as Node3D
	var data = _ossa_cache.get(nome)
	if data == null:
		data = JSON.parse_string(FileAccess.get_file_as_string(DIR + nome + "_ossa.json"))
		_ossa_cache[nome] = data
	if not (data is Array):
		return
	skel = Skeleton3D.new()
	add_child(skel)
	var sk := Skin.new()
	for i in data.size():
		var b: Dictionary = data[i]
		skel.add_bone(b["name"])
		_bn[b["name"]] = i
		_par.append(int(b["parent"]))
		_rest.append(_xf(b["rest"]))
		sk.add_bind(i, _xf(b["bind"]))
	for i in data.size():
		skel.set_bone_parent(i, _par[i])
		skel.set_bone_rest(i, _rest[i])
		skel.reset_bone_pose(i)
		_rest_g.append(_rest[i] if _par[i] < 0 else _rest_g[_par[i]] * _rest[i])
	# mano: verso delle dita e del palmo, nello spazio dell'osso (vale anche se il modello non e' in T)
	for s in 2:
		var lt: String = LATI[s]
		var h: Transform3D = _rest_g[_bn[lt + "Hand"]]
		var fing := _rest_g[_bn[lt + "HandMiddle1"]].origin - h.origin
		var side := _rest_g[_bn[lt + "HandIndex1"]].origin - _rest_g[_bn[lt + "HandPinky1"]].origin
		var palm := fing.cross(side) * (1.0 if s == 1 else -1.0)
		palm = (palm - fing.normalized() * palm.dot(fing.normalized())).normalized()
		var inv := h.basis.orthonormalized().inverse()
		_fing_l[s] = (inv * fing).normalized()
		_palm_l[s] = (inv * palm).normalized()
	mi = MeshInstance3D.new()
	mi.mesh = load(DIR + nome + "_rig.res")
	mi.material_override = materiale(nome)
	skel.add_child(mi)
	mi.skin = sk
	mi.skeleton = NodePath("..")
	var p := rag.get_parent()
	if p != null and "feet_pos" in p:
		corpo = p
	_scala()
	_posa(0.0)


func _scala() -> void:
	var hips: Vector3 = _rest_g[0].origin
	if corpo != null:
		K = float(corpo.hip_y) / hips.y
		skel.position = PELVIS - hips * K
	elif piedi:
		K = float(ALTEZZA.get(nome, 1.7)) / MOD_H
		skel.position = Vector3(-hips.x * K, 0.0, -hips.z * K)
	else:
		K = 1.0
		skel.position = PELVIS - hips * K
	skel.scale = Vector3.ONE * K


func _process(delta: float) -> void:
	if skel == null:
		return
	if _nascosti < 3:
		_nascondi_procedurale()
		_nascosti += 1
	_posa(delta)


func _nascondi_procedurale() -> void:
	rag.set("nascosto", true)
	_spegni(rag.get("torso"))
	for a in rag.get("arm_parts"):
		_spegni(a)
	for hm in rag.get("hand_meshes"):
		for k in hm:
			(hm[k] as GeometryInstance3D).visible = false
	if corpo != null:
		_spegni(corpo.get("hips"))
		_spegni(corpo.get("skirt"))
		for lg in corpo.get("legs"):
			_spegni(lg[0])
			_spegni(lg[1])


func _spegni(n) -> void:
	if n == null or not (n is Node):
		return
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).visible = false
	for c in (n as Node).get_children():
		_spegni(c)


# dallo spazio della ragazza a quello dello scheletro
func _s(p: Vector3) -> Vector3:
	return (p - skel.position) / K


static func _aim(bs: Basis, cur: Vector3, want: Vector3) -> Basis:
	var a := cur.normalized()
	var b := want.normalized()
	if a.dot(b) > 0.99999 or b.length() < 0.5:
		return bs
	if a.dot(b) < -0.9999:
		return Basis(a.cross(Vector3.UP).normalized() if absf(a.y) < 0.9 else Vector3.RIGHT, PI) * bs
	return Basis(Quaternion(a, b)) * bs


func _posa(delta: float) -> void:
	var n := _rest.size()
	var g: Array[Transform3D] = []
	g.resize(n)
	var torso: Node3D = rag.get("torso")
	var neck: Node3D = rag.get("neck")
	var hands: Array = rag.get("hands")
	var rt := Basis.from_euler(torso.rotation)
	var q_sp := Quaternion.IDENTITY.slerp(Quaternion(rt), 1.0 / 3.0)
	var hq := Quaternion(rt * Basis.from_euler(neck.rotation) * rt.inverse())
	var q_hd := Quaternion.IDENTITY.slerp(hq, 0.5)
	var sx_proc: float = rag.get("shoulder_x")
	var pose: Array = rag.get("hand_pose")
	var kc := 1.0 - exp(-delta * 10.0) if delta > 0.0 else 1.0
	for s in 2:
		_curl[s] = lerpf(_curl[s], float(CURL.get(pose[s], 0.4)), kc)
	var arm_j := {}
	var leg_j := {}
	var stretch := {}
	for i in n:
		var nm := skel.get_bone_name(i)
		if i == 0:
			g[0] = _rest[0]
			continue
		var r: Transform3D = _rest[i]
		if stretch.has(i):
			r.origin *= float(stretch[i])
		g[i] = g[_par[i]] * r
		match nm:
			"Spine", "Spine1", "Spine2":
				g[i].basis = Basis(q_sp) * g[i].basis
			"Neck", "Head":
				g[i].basis = Basis(q_hd) * g[i].basis
			"LeftArm", "RightArm":
				var s := 1 if nm == "LeftArm" else 0
				var sgn := 1.0 if s == 1 else -1.0
				var sh := g[i].origin
				var l1 := _rest[i + 1].origin.length()
				var l2 := _rest[i + 2].origin.length()
				var h: Node3D = hands[s]
				var tgt: Vector3
				if corpo != null:
					# corre: la stessa posa del braccio procedurale, in proporzione al braccio vero
					var psh := torso.transform * Vector3(sx_proc * sgn, D.SPALLA.y, D.SPALLA.z)
					tgt = sh + (h.position - psh) / K * ((l1 + l2) / (UPPER + FORE))
				else:
					tgt = _s(h.position)
				# se non ci arriva allunga un po' il braccio (al massimo del 16%)
				var st := clampf((tgt - sh).length() / (l1 + l2 - 0.002), 1.0, 1.16)
				stretch[i + 1] = st
				stretch[i + 2] = st
				var pole := sh + Vector3(sgn * 0.5, -0.4, -0.35)
				var j: Array = A.ik(sh, tgt, l1 * st, l2 * st, pole)
				arm_j[s] = j
				g[i].basis = _aim(g[i].basis, g[i].basis * _rest[i + 1].origin, j[0] - sh)
			"LeftForeArm", "RightForeArm":
				var j: Array = arm_j[1 if nm == "LeftForeArm" else 0]
				g[i].basis = _aim(g[i].basis, g[i].basis * _rest[i + 1].origin, j[1] - g[i].origin)
			"LeftHand", "RightHand":
				var s := 1 if nm == "LeftHand" else 0
				var hb: Basis = (hands[s] as Node3D).basis.orthonormalized()
				var want_f := hb.y
				var want_p := hb.z
				var ml := Basis(_fing_l[s], _palm_l[s], _fing_l[s].cross(_palm_l[s]).normalized())
				var mt := Basis(want_f, want_p, want_f.cross(want_p).normalized())
				var sc := g[i].basis.get_scale()
				g[i].basis = (mt * ml.inverse()).orthonormalized().scaled(sc)
				# polso non attorcigliato: l'avambraccio ruota sul suo asse insieme alla mano (come radio e ulna),
				# cosi' la pelle del polso non si arriccia e il dorso resta dalla parte del dorso
				var fa := _par[i]
				var ax_l := _rest[i].origin.normalized()
				var fb: Basis = g[fa].basis.orthonormalized()
				var rel := Quaternion(fb.inverse() * g[i].basis.orthonormalized() * _rest[i].basis.orthonormalized().inverse())
				var pr := ax_l * Vector3(rel.x, rel.y, rel.z).dot(ax_l)
				var tw := Quaternion(pr.x, pr.y, pr.z, rel.w)
				if tw.length() > 0.0001:
					tw = tw.normalized()
					var ang := 2.0 * atan2(Vector3(tw.x, tw.y, tw.z).dot(ax_l), tw.w)
					ang = wrapf(ang, -PI, PI)
					var ax_w := (g[fa].basis * ax_l).normalized()
					g[fa].basis = Basis(ax_w, ang * 0.65) * g[fa].basis
				# polso mai spezzato: la mano non si piega piu' di POLSO_MAX rispetto all'avambraccio
				var d_fa := (g[i].origin - g[fa].origin).normalized()
				var f_w := (g[i].basis.orthonormalized() * _fing_l[s]).normalized()
				var bend := acos(clampf(d_fa.dot(f_w), -1.0, 1.0))
				if bend > POLSO_MAX:
					var ax_b := f_w.cross(d_fa)
					if ax_b.length() > 0.0001:
						g[i].basis = Basis(ax_b.normalized(), bend - POLSO_MAX) * g[i].basis
			"LeftUpLeg", "RightUpLeg":
				var s := 1 if nm == "LeftUpLeg" else 0
				var sgn := 1.0 if s == 1 else -1.0
				var hip := g[i].origin
				var l1 := _rest[i + 1].origin.length()
				var l2 := _rest[i + 2].origin.length()
				var foot_rest: Vector3 = _rest_g[i + 2].origin
				var foot: Vector3
				var pole := hip + Vector3(sgn * 0.05, 0.0, 1.0)
				if corpo != null:
					var fp: Vector3 = (corpo.get("feet_pos") as Array)[s]
					var pf := fp - rag.position
					foot = foot_rest + Vector3(pf.x - sgn * 0.1, pf.y - 0.075, pf.z) / K
					if float(corpo.get("sit")) > 0.5:
						pole = hip + Vector3(sgn * 0.1, 1.0, 0.3)
				elif piedi:
					foot = foot_rest
				else:
					# seduta: coscia in avanti, stinco giu', piede a terra
					foot = hip + Vector3(sgn * 0.02, -l2 * 0.97, l1 * 1.02)
					pole = hip + Vector3(sgn * 0.05, 0.6, 1.0)
				var j: Array = A.ik(hip, foot, l1, l2, pole)
				leg_j[s] = j
				g[i].basis = _aim(g[i].basis, g[i].basis * _rest[i + 1].origin, j[0] - hip)
			"LeftLeg", "RightLeg":
				var j: Array = leg_j[1 if nm == "LeftLeg" else 0]
				g[i].basis = _aim(g[i].basis, g[i].basis * _rest[i + 1].origin, j[1] - g[i].origin)
			"LeftFoot", "RightFoot":
				var pitch := 0.0
				if corpo != null and (corpo.get("legs") as Array).size() == 2:
					var lg: Array = (corpo.get("legs") as Array)[1 if nm == "LeftFoot" else 0]
					pitch = (lg[1] as Node3D).rotation.x
				g[i].basis = Basis(Vector3.RIGHT, pitch) * _rest_g[i].basis
			_:
				# dita: si chiudono verso il palmo secondo la posa della mano
				if nm.contains("Hand") and nm.length() > 9:
					var s := 1 if nm.begins_with("Left") else 0
					var hand_b: Basis = g[_bn[LATI[s] + "Hand"]].basis
					var ax := (hand_b * _fing_l[s].cross(_palm_l[s])).normalized()
					var c: float = _curl[s]
					if nm.contains("Thumb"):
						c *= 0.4
					g[i].basis = Basis(ax, c * 0.75) * g[i].basis
	for i in n:
		var loc: Transform3D = g[i] if _par[i] < 0 else g[_par[i]].affine_inverse() * g[i]
		skel.set_bone_pose_position(i, loc.origin)
		skel.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())
	# le mani procedurali seguono quelle vere (oggetti in mano: ciabatta, borsetta)
	if corpo != null:
		for s in 2:
			var hg: Transform3D = g[_bn[LATI[s] + "Hand"]]
			var hp: Vector3 = skel.position + hg.origin * K
			var h: Node3D = hands[s]
			h.position = hp
