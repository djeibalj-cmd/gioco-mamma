extends Node3D
# GIULIA, la ragazza dell'appuntamento (livello 2).
# Seduta al tavolo, guarda verso +Z (verso il giocatore). Il corpo, il viso e le mani
# sono scolpiti col codice in tools/genera_giulia.py (dati in giulia_dati.gd);
# braccia, sguardo, palpebre, bocca e oggetti sono animati qui.
#
# Uso dal livello:
#   var g := Ragazza.new();  add_child(g);  g.look_target = <posizione globale degli occhi del giocatore>
#   g.set_mode("parla")   modi: ascolta, parla, menu, beve, capelli, cameriere, telefono, offesa, ride, vino
#   g.talking = true      (muove la bocca)
# Coordinate locali: pavimento a y = 0, sedia sotto l'origine, tavolo davanti (z positivo).

const Forme := preload("res://forme.gd")
const D := preload("res://giulia_dati.gd")

const PELVIS := Vector3(0.0, 0.56, 0.0)
const UPPER := 0.27
const FORE := 0.245
const TABLE_Y := 0.772
# appoggi sul tavolo (coordinate locali)
const R_REST := Vector3(-0.22, 0.79, 0.4)
const L_REST := Vector3(0.22, 0.79, 0.4)
const GLASS_REST := Vector3(-0.2, TABLE_Y, 0.56)
const MENU_REST := Vector3(0.27, TABLE_Y + 0.003, 0.62)    # dorso del menu (aperto, sdraiato)
const PHONE_REST := Vector3(-0.355, TABLE_Y + 0.004, 0.5)
const AT_GLASS := Vector3(-0.266, 0.811, 0.517)   # polso quando la mano stringe il calice appoggiato
const AT_MOUTH := Vector3(-0.072, 1.013, 0.21)   # polso quando beve
const GRIP := Vector3(0.0, 0.074, 0.03)       # dove la mano stringe lo stelo (spazio della mano)

var t := 0.0
var variant := ""              # "" = Giulia; "figlio" / "mamma" (scena della bomba), "selezionatrice" (colloquio). Prima di add_child
var menu_rest := MENU_REST     # dove e' appoggiato il menu (la selezionatrice lo sposta: c'e' il portatile)
var laptop_local := Vector3(0.5, TABLE_Y, 0.36)   # posa "portatile": dove sta il computer
const NOTE_REST := Vector3(-0.17, TABLE_Y, 0.43)  # blocco degli appunti (solo selezionatrice)
var bomb_local := Vector3(0.0, 0.83, 0.42)   # dove sta la bomba (posa "bomba"), coordinate locali
var grab_local := Vector3.ZERO                # posa "urla": dove appoggia la mano (spalla del figlio), coordinate locali
var point_local := Vector3.ZERO               # posa "urla": dove punta il dito (la bomba)
var l_override: Array = []                    # posa "bomba": bersaglio esatto della mano sinistra [polso, dita, palmo, posa]
var bust_mi: MeshInstance3D
var dress_mi: MeshInstance3D
var necklace_mi: MeshInstance3D
var head_mi: MeshInstance3D
var hair_mi: MeshInstance3D
var run_phase := 0.0          # livello 5 (in piedi, corpo.gd): fase della corsa e quanto corre (0..1)
var run_amt := 0.0
var standing := false          # livello 5: personaggio in piedi intero (busto modellato fino alla vita)
var fast_arms := false         # braccia senza ritardo (la corsa e' piu' veloce dello smussamento)
var mode := "ascolta"
# aspetto dei personaggi maschili (variante "figlio"): "capelli" Color, "maglia" Color, "pelle" Color,
# "calvo" bool, "baffi" bool, "barba" bool, "occhiali" Color, "sudore" bool. Prima di add_child
var look := {}
var mode_t := 0.0
var talking := false
var look_target := Vector3(0.0, 1.22, 1.38)   # globale: occhi del giocatore
var attention := 1.0                            # 0..1 quanto ti sta guardando (lo legge il livello)

var torso: Node3D
var neck: Node3D
var head: Node3D
var eyes: Array[Node3D] = []
var lids_up: Array[Node3D] = []
var lids_dn: Array[Node3D] = []
var brows: Array[Node3D] = []
var brow_base: Array[Vector3] = []
var mouth_mi: MeshInstance3D
var mouth_mesh: ArrayMesh
var mouth_arr: Array = []
var mb_v := PackedVector3Array()
var mb_n := PackedVector3Array()
var md_v_open := PackedVector3Array()
var md_n_open := PackedVector3Array()
var md_v_smile := PackedVector3Array()
var md_n_smile := PackedVector3Array()
var mouth_last := Vector2(-1.0, -1.0)

var deltoid_in := 0.0          # blazer: la spalla imbottita rientra verso il busto
var arm_parts: Array = []        # per lato: [deltoide, braccio, gomito, avambraccio]
var hands: Array[Node3D] = []    # 0 = destra (x negativa), 1 = sinistra
var hand_meshes: Array = []      # per lato: {"PIATTA": mi, "RILASSATA": mi, "PRESA": mi}
var hand_pos: Array[Vector3] = [R_REST, L_REST]
var hand_rot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]

var glass: Node3D
var wine: MeshInstance3D
var menu: Node3D
var menu_leaves: Array[Node3D] = []
var phone: Node3D
var pen: Node3D            # solo selezionatrice: penna e blocco appunti
var notepad: Node3D

# valori animati (smussati)
var cur := {"lean": 0.08, "twist": 0.0, "tilt": 0.0, "look": 1.0, "hp": 0.0, "hy": 0.0, "hr": 0.05,
	"smile": 0.3, "brow": 0.0, "open": 0.0, "glass": 0.0, "menu": 0.0, "phone": 0.0, "gtilt": 0.0, "lid": 0.0, "pen": 0.0}
var eye_point := Vector3(0.0, 0.8, 0.6)
var blink_t := 2.0
var blink := 0.0


func _ready() -> void:
	var skin := Forme.mat("pelle_giulia", "pelle_viso", {"normal_enabled": false, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true,
		"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.3, "subsurf_scatter_skin_mode": true, "rim_enabled": true, "rim": 0.12, "rim_tint": 0.6, "metallic_specular": 0.4})
	var eye_m := Forme.mat("occhio_giulia", "occhio", {"normal_enabled": false, "clearcoat_enabled": true, "clearcoat": 1.0, "clearcoat_roughness": 0.03})
	var brow_m := Forme.mat("sopracciglia", "", {"albedo_color": Color(0.13, 0.08, 0.05), "roughness": 0.85})
	var hair_m := Forme.mat("capelli_giulia", "capelli", {"normal_enabled": false, "cull_mode": BaseMaterial3D.CULL_DISABLED, "rim_enabled": true, "rim": 0.35, "rim_tint": 0.6, "metallic_specular": 0.32})
	var dress_m := Forme.mat("raso_giulia", "raso", {"normal_enabled": false, "cull_mode": BaseMaterial3D.CULL_DISABLED, "rim_enabled": true, "rim": 0.3, "rim_tint": 0.3, "metallic_specular": 0.55})
	var gold := Forme.mat("oro_giulia", "", {"albedo_color": Color(0.95, 0.74, 0.4), "metallic": 1.0, "roughness": 0.22, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	var inside := Forme.mat("bocca_dentro", "", {"vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true, "roughness": 0.45})

	torso = Node3D.new()
	torso.position = PELVIS
	add_child(torso)
	bust_mi = _mi(torso, _mesh(D.BUSTO), skin)
	dress_mi = _mi(torso, _mesh(D.VESTITO), dress_m)
	necklace_mi = _mi(torso, _mesh(D.COLLANA), gold)
	neck = Node3D.new()
	neck.position = D.COLLO
	torso.add_child(neck)
	head = Node3D.new()
	head.position = D.TESTA_DAL_COLLO
	neck.add_child(head)
	head_mi = _mi(head, _mesh(D.TESTA), skin)
	_mi(head, _mesh(D.BOCCA_DENTRO), inside)
	hair_mi = _mi(head, _mesh(D.CAPELLI), hair_m)
	# bocca: zona del viso che si deforma (aperta / sorriso), ricostruita quando cambia
	var bd: Dictionary = D.BOCCA
	mb_v = _v3(bd["v"])
	mb_n = _v3(bd["n"])
	md_v_open = _v3(bd["dv_open"])
	md_n_open = _v3(bd["dn_open"])
	md_v_smile = _v3(bd["dv_smile"])
	md_n_smile = _v3(bd["dn_smile"])
	mouth_arr = []
	mouth_arr.resize(Mesh.ARRAY_MAX)
	mouth_arr[Mesh.ARRAY_VERTEX] = mb_v
	mouth_arr[Mesh.ARRAY_NORMAL] = mb_n
	mouth_arr[Mesh.ARRAY_TEX_UV] = _v2(bd["uv"])
	mouth_arr[Mesh.ARRAY_COLOR] = _col(bd["c"])
	mouth_arr[Mesh.ARRAY_INDEX] = Marshalls.base64_to_raw(bd["i"]).to_int32_array()
	mouth_mesh = ArrayMesh.new()
	mouth_mi = _mi(head, mouth_mesh, skin)
	_update_mouth(0.0, 0.3)
	# occhi, palpebre, sopracciglia
	var eye_mesh := _mesh(D.OCCHIO)
	var lid_up := _mesh(D.PALPEBRA_SU)
	var lid_dn := _mesh(D.PALPEBRA_GIU)
	for c in [D.OCCHIO_SX, D.OCCHIO_DX]:
		var socket := Node3D.new()
		socket.position = c
		head.add_child(socket)
		var e := Node3D.new()
		socket.add_child(e)
		_mi(e, eye_mesh, eye_m)
		eyes.append(e)
		var lu := Node3D.new()
		socket.add_child(lu)
		_mi(lu, lid_up, skin)
		lids_up.append(lu)
		var ld := Node3D.new()
		ld.rotation.x = PI + deg_to_rad(25.0)
		socket.add_child(ld)
		_mi(ld, lid_dn, skin)
		lids_dn.append(ld)
	for pair in [[D.CIGLIO_SX, D.CIGLIO_SX_POS], [D.CIGLIO_DX, D.CIGLIO_DX_POS]]:
		var b := Node3D.new()
		b.position = pair[1]
		head.add_child(b)
		_mi(b, _mesh(pair[0]), brow_m)
		brows.append(b)
		brow_base.append(b.position)
	_build_arms(skin)
	_build_props()
	if variant != "":
		_apply_variant(skin)
	_apply(0.0)


# ------------------------------------------------------------ dati delle mesh (giulia_dati.gd)

static func _f32(s: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(s).to_float32_array()


static func _v3(s: String) -> PackedVector3Array:
	var f := _f32(s)
	var n := f.size() / 3
	var out := PackedVector3Array()
	out.resize(n)
	for i in n:
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out


static func _v2(s: String) -> PackedVector2Array:
	var f := _f32(s)
	var n := f.size() / 2
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		out[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return out


static func _col(s: String) -> PackedColorArray:
	var f := _f32(s)
	var n := f.size() / 4
	var out := PackedColorArray()
	out.resize(n)
	for i in n:
		out[i] = Color(f[i * 4], f[i * 4 + 1], f[i * 4 + 2], f[i * 4 + 3])
	return out


# mirror = true: mano sinistra (specchiata sull'asse X, triangoli invertiti)
static func _mesh(d: Dictionary, mirror: bool = false) -> ArrayMesh:
	var v := _v3(d["v"])
	var n := _v3(d["n"])
	var idx := Marshalls.base64_to_raw(d["i"]).to_int32_array()
	if mirror:
		for i in v.size():
			var p := v[i]
			v[i] = Vector3(-p.x, p.y, p.z)
			var q := n[i]
			n[i] = Vector3(-q.x, q.y, q.z)
		for k in idx.size() / 3:
			var a := idx[k * 3 + 1]
			idx[k * 3 + 1] = idx[k * 3 + 2]
			idx[k * 3 + 2] = a
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = _v2(d["uv"])
	if d.has("c"):
		arr[Mesh.ARRAY_COLOR] = _col(d["c"])
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _mi(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _update_mouth(open: float, smile: float) -> void:
	if absf(open - mouth_last.x) < 0.015 and absf(smile - mouth_last.y) < 0.015:
		return
	mouth_last = Vector2(open, smile)
	var n := mb_v.size()
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	v.resize(n)
	nn.resize(n)
	for i in n:
		v[i] = mb_v[i] + md_v_open[i] * open + md_v_smile[i] * smile
		nn[i] = (mb_n[i] + md_n_open[i] * open + md_n_smile[i] * smile).normalized()
	mouth_arr[Mesh.ARRAY_VERTEX] = v
	mouth_arr[Mesh.ARRAY_NORMAL] = nn
	mouth_mesh.clear_surfaces()
	mouth_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mouth_arr)


# ------------------------------------------------------------ braccia, mani, oggetti

func _build_arms(skin: Material) -> void:
	var data := {"PIATTA": D.MANO_PIATTA, "RILASSATA": D.MANO_RILASSATA, "PRESA": D.MANO_PRESA, "PINZA": D.MANO_PINZA}
	var meshes := {}
	for pose in data:
		var d: Dictionary = data[pose]
		meshes[pose] = [_mesh(d, false), _mesh(d, true)]
	for side in 2:
		var parts: Array = []
		parts.append(_mi(self, Forme.sphere(0.036, 16), skin))                     # spalla (deltoide)
		parts.append(_mi(self, _capsule(0.031, 0.027, UPPER), skin))                # braccio
		parts.append(_mi(self, Forme.sphere(0.027, 14), skin))                     # gomito
		parts.append(_mi(self, _capsule(0.026, 0.02, FORE), skin))                  # avambraccio
		arm_parts.append(parts)
		var h := Node3D.new()
		add_child(h)
		hands.append(h)
		var hm := {}
		for pose in meshes:
			var mi := _mi(h, meshes[pose][side], skin)
			mi.visible = pose == "PIATTA"
			hm[pose] = mi
		hand_meshes.append(hm)


# capsula che si assottiglia (tornio), alta len tra i centri delle due estremita', asse Y
func _capsule(r0: float, r1: float, length: float) -> ArrayMesh:
	var pts: Array = []
	for k in 7:
		var a := PI * 0.5 * float(k) / 6.0
		pts.append([r0 * sin(a), -length * 0.5 - r0 * cos(a)])
	for k in 7:
		var a := PI * 0.5 * float(k) / 6.0
		pts.append([r1 * cos(a), length * 0.5 + r1 * sin(a)])
	return Forme.lathe("braccio_%.3f_%.3f_%.3f" % [r0, r1, length], Forme.pts(pts), 20)


func _build_props() -> void:
	var glass_m := Forme.mat("vetro_giulia", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.85, 0.92, 0.95, 0.18), "roughness": 0.04, "metallic_specular": 0.9, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	var wine_m := Forme.mat("vino_giulia", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.38, 0.02, 0.06, 0.88), "roughness": 0.05})
	glass = Node3D.new()
	add_child(glass)
	_mi(glass, Forme.lathe("calice_giulia", Forme.pts([[0.0, 0.0], [0.036, 0.0], [0.037, 0.003], [0.006, 0.008], [0.004, 0.1], [0.026, 0.12], [0.042, 0.165], [0.039, 0.215], [0.037, 0.215], [0.039, 0.165], [0.024, 0.122], [0.0, 0.11]]), 24), glass_m)
	wine = _mi(glass, Forme.lathe("vino_giulia", Forme.pts([[0.0, 0.111], [0.023, 0.123], [0.035, 0.15], [0.0, 0.15]]), 20), wine_m)
	# menu: libretto aperto a V, copertina bordeaux verso il giocatore
	menu = Node3D.new()
	add_child(menu)
	var cover := Forme.mat("menu_copertina", "menu", {"roughness": 0.6})
	var paper := Forme.mat("menu_carta", "", {"albedo_color": Color(0.93, 0.9, 0.82), "roughness": 0.85})
	for s in [-1.0, 1.0]:
		var sd: float = s
		var leaf := Node3D.new()
		menu.add_child(leaf)
		menu_leaves.append(leaf)
		var page := MeshInstance3D.new()
		page.mesh = Forme.box(0.13, 0.2, 0.004)
		page.material_override = paper
		page.position = Vector3(sd * 0.065, 0.1, 0.0)
		leaf.add_child(page)
		var front := MeshInstance3D.new()
		front.mesh = Forme.quad(0.13, 0.2)
		front.material_override = cover
		front.position = Vector3(sd * 0.065, 0.1, 0.0025)
		leaf.add_child(front)
	# il suo telefono
	phone = Node3D.new()
	add_child(phone)
	var body := Forme.mat("telefono_giulia", "", {"albedo_color": Color(0.85, 0.75, 0.7), "metallic": 0.7, "roughness": 0.25})
	var screen := Forme.mat("schermo_giulia", "", {"albedo_color": Color(0.02, 0.02, 0.03), "roughness": 0.05, "emission_enabled": true, "emission": Color(0.3, 0.45, 0.7), "emission_energy_multiplier": 0.0})
	_mi(phone, Forme.box(0.072, 0.008, 0.15), body)
	var scr := _mi(phone, Forme.box(0.066, 0.002, 0.142), screen)
	scr.position = Vector3(0, 0.0045, 0)


# ------------------------------------------------------------ API

func set_mode(m: String) -> void:
	if m == mode:
		return
	mode = m
	mode_t = 0.0


func is_looking() -> bool:
	return attention > 0.6


# ------------------------------------------------------------ pose (bersagli in coordinate locali)

func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


# Restituisce i bersagli per il modo attuale.
func _targets(m: String, mt: float) -> Dictionary:
	var p := {"lean": 0.08, "twist": 0.0, "tilt": 0.0, "look": 1.0, "hp": 0.0, "hy": 0.0, "hr": 0.05,
		"smile": 0.35, "brow": 0.0, "open": 0.0, "glass": 0.0, "menu": 0.0, "phone": 0.0, "gtilt": 0.0, "lid": 0.0, "pen": 0.0,
		"eye": Vector3(0.0, 0.8, 0.6),
		"r": [R_REST, Vector3(0.35, 0.0, 1.0), Vector3(0, -1, 0), "PIATTA"],
		"l": [L_REST, Vector3(-0.35, 0.0, 1.0), Vector3(0, -1, 0), "PIATTA"]}
	match m:
		"ascolta":
			p["hr"] = 0.07 + 0.03 * sin(mt * 0.7)
			p["smile"] = 0.4
		"parla":
			p["lean"] = 0.12
			p["smile"] = 0.45 + 0.15 * sin(mt * 1.3)
			p["brow"] = 0.35 * maxf(0.0, sin(mt * 2.1))
			p["hr"] = 0.04 * sin(mt * 1.7)
			p["hy"] = 0.06 * sin(mt * 1.1)
			p["r"] = [Vector3(-0.12 + 0.02 * sin(mt * 2.1), 0.9 + 0.035 * sin(mt * 3.3), 0.44), Vector3(0.25, 0.6, 0.75), Vector3(0.55, 0.5, -0.2), "RILASSATA"]
		"offesa":
			p["lean"] = -0.04
			p["smile"] = 0.0
			p["brow"] = -1.0
			p["hp"] = -0.06
			p["hr"] = -0.09
			p["lid"] = 0.25
		"grembo":
			# seduta composta (in chiesa): mani giunte in grembo, sguardo avanti
			p["lean"] = 0.04
			p["smile"] = 0.05
			p["brow"] = 0.3
			p["hr"] = 0.03 * sin(mt * 0.5)
			p["r"] = [Vector3(-0.07, 0.66, 0.24), Vector3(0.6, -0.1, 0.8), Vector3(0.2, -1, 0), "RILASSATA"]
			p["l"] = [Vector3(0.07, 0.66, 0.24), Vector3(-0.6, -0.1, 0.8), Vector3(-0.2, -1, 0), "RILASSATA"]
		"piange":
			p["lean"] = 0.16 + 0.02 * absf(sin(mt * 9.0))
			p["smile"] = 0.0
			p["brow"] = 0.9
			p["lid"] = 0.55
			p["hp"] = 0.22 + 0.03 * absf(sin(mt * 9.0))
			p["open"] = 0.15 * absf(sin(mt * 9.0))
			p["r"] = [Vector3(-0.04, 1.06, 0.22), Vector3(0.3, 1.0, 0.15), Vector3(0.1, -0.1, -1.0), "RILASSATA"]
			p["l"] = [Vector3(0.07, 0.66, 0.24), Vector3(-0.6, -0.1, 0.8), Vector3(-0.2, -1, 0), "RILASSATA"]
		"ride":
			p["lean"] = 0.02
			p["smile"] = 1.0
			p["open"] = 0.45 + 0.35 * absf(sin(mt * 11.0))
			p["hp"] = -0.12 - 0.04 * absf(sin(mt * 11.0))
			p["hr"] = 0.1
			p["brow"] = 0.5
			p["lid"] = 0.45
			p["r"] = [Vector3(-0.045, 1.12, 0.2), Vector3(0.3, 1.0, 0.15), Vector3(0.1, -0.1, -1.0), "RILASSATA"]
		"menu":
			var k := _ss(0.35, 0.95, mt)
			p["menu"] = k
			p["look"] = 1.0 - _ss(0.2, 0.6, mt)
			p["hp"] = 0.36 * k
			p["eye"] = Vector3(0.0, 0.95, 0.36)
			p["smile"] = 0.15
			var reach := _ss(0.0, 0.35, mt)
			var held_r := Vector3(-0.135, 0.89, 0.31)
			var held_l := Vector3(0.135, 0.89, 0.31)
			var mx := menu_rest.x - MENU_REST.x
			var grab_r := Vector3(0.16 + mx, 0.8, 0.47)
			var grab_l := Vector3(0.39 + mx, 0.8, 0.47)
			p["lean"] = 0.08 + 0.18 * reach * (1.0 - k)
			var pr := R_REST.lerp(grab_r, reach).lerp(held_r, k)
			var pl := L_REST.lerp(grab_l, reach).lerp(held_l, k)
			p["r"] = [pr, Vector3(0.1, 0.4, 1.0).lerp(Vector3(0.15, 1.0, 0.1), k), Vector3(0, -1, 0).lerp(Vector3(1, 0, 0), k), "PRESA" if reach > 0.8 else "RILASSATA"]
			p["l"] = [pl, Vector3(-0.1, 0.4, 1.0).lerp(Vector3(-0.15, 1.0, 0.1), k), Vector3(0, -1, 0).lerp(Vector3(-1, 0, 0), k), "PRESA" if reach > 0.8 else "RILASSATA"]
		"telefono":
			var k := _ss(0.35, 0.9, mt)
			p["phone"] = k
			p["look"] = 1.0 - _ss(0.2, 0.6, mt)
			p["hp"] = 0.42 * k
			p["eye"] = Vector3(0.0, 0.86, 0.36)
			p["smile"] = 0.25 + 0.2 * sin(mt * 2.0)
			var reach := _ss(0.0, 0.35, mt)
			var hold := Vector3(-0.045, 0.85, 0.36)
			p["r"] = [R_REST.lerp(PHONE_REST + Vector3(0.02, 0.02, -0.07), reach).lerp(hold, k), Vector3(0.6, 0.3, 0.7), Vector3(0.4, -0.2, -0.3).lerp(Vector3(0.7, 0.7, 0.0), k), "RILASSATA"]
			p["l"] = [L_REST.lerp(hold + Vector3(0.09, 0.0, 0.0), k), Vector3(-0.6, 0.3, 0.7), Vector3(-0.7, 0.7, 0.0), "RILASSATA"]
		"beve":
			var reach := _ss(0.0, 0.5, mt)
			var lift := _ss(0.55, 1.1, mt) * (1.0 - _ss(2.0, 2.6, mt))
			var back := _ss(2.6, 3.0, mt)
			var holding := mt > 0.45 and mt < 2.65
			p["glass"] = 1.0 if holding else 0.0
			p["lean"] = 0.08 + 0.14 * reach * (1.0 - lift) * (1.0 - back)
			var pr := R_REST.lerp(AT_GLASS, reach).lerp(AT_MOUTH, lift).lerp(R_REST, back)
			p["r"] = [pr, Vector3(0.55, 0.15, 0.8).lerp(Vector3(0.7, 0.45, 0.4), lift), Vector3(0.8, 0.0, -0.4).lerp(Vector3(0.6, -0.3, -0.7), lift), "PRESA" if holding else "RILASSATA"]
			p["gtilt"] = deg_to_rad(-38.0) * _ss(1.0, 1.4, mt) * (1.0 - _ss(1.9, 2.2, mt))
			p["hp"] = -0.14 * _ss(1.0, 1.4, mt) * (1.0 - _ss(1.9, 2.2, mt))
			p["look"] = 1.0 - _ss(0.8, 1.1, mt) * (1.0 - _ss(1.9, 2.3, mt))
			p["lid"] = 0.5 * _ss(1.1, 1.3, mt) * (1.0 - _ss(1.8, 2.0, mt))
			p["smile"] = 0.2
		"capelli":
			var a := _ss(0.0, 0.6, mt)
			var slide := _ss(0.6, 1.7, mt)
			var ret := _ss(1.9, 2.5, mt)
			var top := Vector3(-0.1, 1.27, 0.02)
			var low := Vector3(-0.115, 1.1, 0.0)
			p["r"] = [R_REST.lerp(top, a).lerp(low, slide).lerp(R_REST, ret), Vector3(0.2, 1.0, -0.2).lerp(Vector3(0.1, -1.0, 0.1), slide), Vector3(1.0, 0.0, 0.0), "RILASSATA"]
			var k := a * (1.0 - ret)
			p["look"] = 1.0 - k
			p["hr"] = 0.05 - 0.16 * k
			p["hy"] = -0.35 * k
			p["hp"] = 0.12 * k
			p["eye"] = Vector3(-0.4, 0.9, 0.9)
			p["smile"] = 0.6
		"cameriere":
			var a := _ss(0.0, 0.5, mt)
			var k := a * (1.0 - _ss(2.2, 2.7, mt))
			p["look"] = 1.0 - k
			p["hy"] = 0.95 * k
			p["twist"] = 0.18 * k
			p["eye"] = Vector3(2.0, 1.4, 0.6)
			p["l"] = [L_REST.lerp(Vector3(0.25 + 0.025 * sin(mt * 9.0), 1.2, 0.3), k), Vector3(0.0, 1.0, 0.25), Vector3(-0.2, 0.0, 1.0), "PIATTA"]
			p["open"] = 0.35 * k * absf(sin(mt * 7.0))
			p["smile"] = 0.3
		"bomba":
			# chino sulla bomba: sguardo fisso sui fili, sopracciglia in su (paura), mani che tremano
			var tr := Vector3(sin(mt * 23.0), sin(mt * 19.0), sin(mt * 29.0)) * 0.004
			var glance := clampf(sin(mt * 0.8) * 3.0 - 2.2, 0.0, 1.0)     # ogni tanto occhiata verso la mamma
			p["lean"] = 0.24
			p["hp"] = 0.38 - 0.12 * glance
			p["hy"] = -0.45 * glance
			p["hr"] = 0.04
			p["look"] = 0.0
			p["eye"] = bomb_local.lerp(Vector3(-0.6, 1.3, 0.1), glance)
			p["brow"] = 0.9
			p["smile"] = 0.0
			p["open"] = 0.12 + 0.05 * sin(mt * 3.1)
			p["lid"] = 0.18
			# sinistra: pugno chiuso sui manici delle tronchesi (orientamento calcolato dalla scena);
			# destra: piatta sul banco, la punta delle dita contro i candelotti per tenere ferma la bomba
			if not l_override.is_empty():
				p["l"] = [(l_override[0] as Vector3) + tr * 1.2, l_override[1], l_override[2], "PINZA"]
			p["r"] = [Vector3(-0.31, TABLE_Y + 0.018, bomb_local.z - 0.02) + tr * 0.6, Vector3(1.0, -0.06, 0.12), Vector3(0.0, -1.0, 0.0), "PIATTA"]
		"corsa":
			# in piedi (livello 5): corre, le braccia piegate oscillano in opposizione alle gambe.
			# run_amt 0 = fermo in piedi, braccia lungo i fianchi
			var a := run_amt
			var sw := sin(run_phase)
			p["look"] = 0.0
			p["lean"] = 0.05 + 0.22 * a
			p["twist"] = -0.12 * sw * a
			p["hp"] = -0.1 * a
			p["hr"] = 0.0
			p["eye"] = Vector3(0.0, 1.0, 3.0)
			p["smile"] = 0.1
			p["open"] = 0.25 * a
			var hang_r := Vector3(-0.22, 0.6, 0.04)
			var hang_l := Vector3(0.22, 0.6, 0.04)
			var run_r := Vector3(-0.2, 0.72 + 0.06 * maxf(sw, 0.0), 0.12 + 0.22 * sw)
			var run_l := Vector3(0.2, 0.72 + 0.06 * maxf(-sw, 0.0), 0.12 - 0.22 * sw)
			p["r"] = [hang_r.lerp(run_r, a), Vector3(0.1, -1.0, 0.15).lerp(Vector3(0.15, 0.35, 1.0), a), Vector3(1.0, 0.0, 0.0), "PRESA" if a > 0.3 else "RILASSATA"]
			p["l"] = [hang_l.lerp(run_l, a), Vector3(-0.1, -1.0, 0.15).lerp(Vector3(-0.15, 0.35, 1.0), a), Vector3(-1.0, 0.0, 0.0), "PRESA" if a > 0.3 else "RILASSATA"]
		"fiatone":
			# non ce la fa piu': mani sui fianchi, piegata in avanti, bocca aperta che ansima
			var pant := absf(sin(mt * 5.5))
			p["look"] = 0.0
			p["lean"] = 0.32 + 0.04 * pant
			p["hp"] = 0.15
			p["eye"] = Vector3(0.0, 0.2, 1.5)
			p["open"] = 0.4 + 0.45 * pant
			p["brow"] = 0.4
			p["lid"] = 0.25
			p["smile"] = 0.0
			p["r"] = [Vector3(-0.21, 0.62, 0.0), Vector3(0.6, -0.6, 0.4), Vector3(1.0, 0.0, -0.2), "PIATTA"]
			p["l"] = [Vector3(0.21, 0.62, 0.0), Vector3(-0.6, -0.6, 0.4), Vector3(-1.0, 0.0, -0.2), "PIATTA"]
		"lancia":
			# tira la ciabatta: carica dietro la testa, scatta in avanti, accompagna verso il basso
			var wind := _ss(0.0, 0.3, mt)
			var rel := _ss(0.42, 0.56, mt)
			var fol := _ss(0.56, 0.85, mt)
			p["look"] = 0.0
			p["eye"] = Vector3(0.0, 1.0, 3.0)
			p["brow"] = -1.0
			p["open"] = 0.3 + 0.6 * rel
			p["smile"] = 0.0
			p["twist"] = 0.38 * wind - 0.7 * rel + 0.2 * fol
			p["lean"] = 0.05 - 0.08 * wind + 0.3 * rel
			var up := Vector3(-0.3, 1.32, -0.18)
			var out := Vector3(-0.08, 1.05, 0.6)
			var down := Vector3(0.02, 0.8, 0.45)
			var rp := Vector3(-0.22, 0.75, 0.2).lerp(up, wind).lerp(out, rel).lerp(down, fol)
			p["r"] = [rp, Vector3(0.0, 1.0, 0.2).lerp(Vector3(0.0, 0.3, 1.0), rel), Vector3(1.0, 0.0, 0.0), "PRESA"]
			p["l"] = [Vector3(0.24, 0.85, 0.3).lerp(Vector3(0.28, 0.95, 0.45), wind), Vector3(-0.2, 0.4, 1.0), Vector3(-0.6, -0.6, 0.0), "PIATTA"]
		"minaccia":
			# la ciabatta alzata in aria, l'altra mano sul fianco: "VIENI QUA!"
			var shake := sin(mt * 9.0)
			p["look"] = 1.0
			p["brow"] = -1.0
			p["open"] = 0.35 + 0.4 * absf(sin(mt * 6.0))
			p["smile"] = 0.0
			p["lean"] = 0.1
			p["r"] = [Vector3(-0.27 + 0.03 * shake, 1.34, 0.12), Vector3(0.1, 1.0, 0.2), Vector3(1.0, 0.0, 0.0), "PRESA"]
			p["l"] = [Vector3(0.21, 0.62, 0.0), Vector3(-0.6, -0.6, 0.4), Vector3(-1.0, 0.0, -0.2), "PIATTA"]
		"colpito":
			# ciabattata in testa: si tocca la nuca, testa giu'
			p["look"] = 0.0
			p["lean"] = 0.2
			p["hp"] = 0.35
			p["eye"] = Vector3(0.0, 0.3, 1.5)
			p["brow"] = 0.8
			p["lid"] = 0.6
			p["open"] = 0.5
			p["smile"] = 0.0
			p["r"] = [Vector3(-0.1, 1.12, -0.08), Vector3(0.6, 0.5, 0.3), Vector3(0.3, -0.6, -0.6), "PIATTA"]
			p["l"] = [Vector3(0.22, 0.65, 0.12), Vector3(-0.2, -0.6, 0.6), Vector3(-1.0, 0.0, 0.0), "RILASSATA"]
		"orecchio":
			# telefono all'orecchio (la destra), l'altra mano tappa l'altro orecchio dalle urla
			p["look"] = 0.0
			p["eye"] = Vector3(0.0, 1.0, 2.0)
			p["hp"] = 0.08
			p["hr"] = 0.12
			p["smile"] = 0.0
			p["brow"] = 0.6
			p["r"] = [Vector3(-0.13, 1.08, 0.05), Vector3(0.15, 1.0, 0.0), Vector3(1.0, 0.0, 0.0), "PRESA"]
			p["l"] = [Vector3(0.12, 1.1, 0.02), Vector3(-0.1, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0), "PIATTA"]
		"guarda_tel":
			# il telefono in mano davanti a se', digita col pollice
			p["look"] = 0.0
			p["hp"] = 0.4
			p["eye"] = Vector3(0.0, 0.85, 0.35)
			p["lean"] = 0.12
			p["smile"] = 0.0
			p["brow"] = 0.5
			var tap := 0.01 * sin(mt * 18.0)
			p["r"] = [Vector3(-0.06, 0.86 + tap, 0.3), Vector3(0.1, 0.7, 0.7), Vector3(0.0, 0.7, -0.7), "PRESA"]
			p["l"] = [Vector3(0.08, 0.84, 0.3), Vector3(-0.3, 0.7, 0.6), Vector3(-0.3, 0.6, -0.6), "RILASSATA"]
		"sconvolta":
			# mani sulle guance, bocca spalancata
			p["look"] = 1.0
			p["brow"] = 1.0
			p["open"] = 0.9
			p["smile"] = 0.0
			p["lean"] = -0.05
			p["r"] = [Vector3(-0.09, 1.12, 0.12), Vector3(0.2, 1.0, 0.0), Vector3(1.0, 0.0, -0.3), "PIATTA"]
			p["l"] = [Vector3(0.09, 1.12, 0.12), Vector3(-0.2, 1.0, 0.0), Vector3(-1.0, 0.0, -0.3), "PIATTA"]
		"seduta_terra":
			# seduta per terra stremata: braccia appoggiate dietro, testa all'indietro
			var pant := absf(sin(mt * 3.5))
			p["look"] = 0.0
			p["lean"] = -0.25
			p["hp"] = -0.25
			p["eye"] = Vector3(0.0, 2.0, 1.0)
			p["open"] = 0.3 + 0.4 * pant
			p["lid"] = 0.45
			p["smile"] = 0.2
			p["r"] = [Vector3(-0.28, 0.42, -0.25), Vector3(-0.2, -1.0, -0.3), Vector3(0.0, -1.0, 0.0), "PIATTA"]
			p["l"] = [Vector3(0.28, 0.42, -0.25), Vector3(0.2, -1.0, -0.3), Vector3(0.0, -1.0, 0.0), "PIATTA"]
		"porta":
			# porta qualcosa davanti al petto con tutte e due le mani (livello 10: l'eredita'), mentre corre
			var bob := 0.015 * sin(run_phase * 2.0) * run_amt
			p["look"] = 0.0
			p["lean"] = 0.06 + 0.12 * run_amt
			p["eye"] = Vector3(0.0, 1.0, 3.0)
			p["smile"] = 0.2
			p["open"] = 0.15 * run_amt
			p["r"] = [Vector3(-0.17, 0.9 + bob, 0.34), Vector3(0.15, 0.1, 1.0), Vector3(1.0, 0.0, 0.0), "PRESA"]
			p["l"] = [Vector3(0.17, 0.9 + bob, 0.34), Vector3(-0.15, 0.1, 1.0), Vector3(-1.0, 0.0, 0.0), "PRESA"]
		"abbraccia":
			# braccia aperte: "vieni qua"
			var w := 0.5 + 0.5 * sin(mt * 2.0)
			p["look"] = 1.0
			p["smile"] = 0.9
			p["brow"] = 0.5
			p["r"] = [Vector3(-0.42, 0.95 + 0.04 * w, 0.3), Vector3(-0.6, 0.6, 0.6), Vector3(0.6, 0.0, 0.6), "PIATTA"]
			p["l"] = [Vector3(0.42, 0.95 + 0.04 * w, 0.3), Vector3(0.6, 0.6, 0.6), Vector3(-0.6, 0.0, 0.6), "PIATTA"]
		"urla":
			# gli urla nell'orecchio: bocca spalancata, sopracciglia aggrottate, mano a coppa, dito puntato
			var cyc := fmod(mt, 2.3) / 2.3
			var sh := clampf(sin(cyc * TAU) * 1.8, 0.0, 1.0)
			p["lean"] = 0.3 + 0.06 * sh
			p["hp"] = -0.05 - 0.05 * sh
			p["hr"] = 0.06 * sin(mt * 17.0) * sh
			p["look"] = 1.0
			p["brow"] = -1.0
			p["smile"] = 0.0
			p["open"] = 0.35 + 0.65 * sh
			p["lid"] = 0.0
			if grab_local != Vector3.ZERO:
				p["r"] = [grab_local + Vector3(0, 0.01 * sin(mt * 8.0) * sh, 0), Vector3(0.0, -0.3, 1.0), Vector3(0.0, -1.0, 0.0), "RILASSATA"]
			else:
				p["r"] = [Vector3(-0.085, 1.09, 0.2), Vector3(0.15, 1.0, 0.2), Vector3(0.9, 0.0, 0.3), "RILASSATA"]
			if point_local != Vector3.ZERO:
				var pdir := (point_local - Vector3(0.2, 1.05, 0.1)).normalized()
				p["l"] = [Vector3(0.2, 1.05, 0.1) + pdir * 0.42 + Vector3(0, 0.012 * sin(mt * 9.0) * sh, 0), pdir, Vector3(0.0, -1.0, 0.0), "PIATTA"]
			else:
				# mano sul fianco: la posa della mamma severa
				p["l"] = [Vector3(0.2, 0.68, 0.06), Vector3(-0.2, -1.0, 0.3), Vector3(-1.0, 0.0, 0.2), "RILASSATA"]
		"rialza":
			# sta per alzare lo sguardo: ha posato quello che aveva in mano, la testa sale a meta'
			p["look"] = 0.42
			p["hp"] = 0.16
			p["smile"] = 0.2
			p["eye"] = Vector3(0.0, 0.95, 0.7)
		"sorride":
			p["smile"] = 0.95
			p["brow"] = 0.35
			p["hp"] = 0.07 * sin(mt * 7.0) * (1.0 - _ss(0.8, 1.3, mt))     # annuisce
			p["hr"] = 0.06
		"perplessa":
			p["smile"] = 0.05
			p["brow"] = 0.6
			p["hr"] = 0.13
			p["hp"] = -0.03
			p["lid"] = 0.22
			p["lean"] = 0.02
		"scrive":
			# prende appunti sul blocco: testa giu', la destra scrive a piccoli tratti, la sinistra tiene fermo il foglio
			var k := _ss(0.0, 0.45, mt)
			p["look"] = 1.0 - _ss(0.1, 0.45, mt)
			p["hp"] = 0.4 * k
			p["hy"] = -0.08 * k
			p["eye"] = NOTE_REST + Vector3(0.0, 0.0, 0.02)
			p["smile"] = 0.15
			p["lean"] = 0.12
			p["pen"] = 1.0 if mt > 0.3 else 0.0
			var stroke := Vector3(0.022 * sin(mt * 5.0) + fmod(mt, 1.6) * 0.012 - 0.01, 0.003 * absf(sin(mt * 11.0)), -0.006 * sin(mt * 2.5))
			var wr := NOTE_REST + Vector3(0.0, 0.045, -0.075) + stroke
			p["r"] = [R_REST.lerp(wr, k), Vector3(0.35, -0.25, 1.0), Vector3(0.45, -0.85, 0.15), "RILASSATA"]
			p["l"] = [L_REST.lerp(NOTE_REST + Vector3(0.12, 0.02, 0.0), k), Vector3(-0.45, 0.0, 1.0), Vector3(0, -1, 0), "PIATTA"]
		"portatile":
			# guarda lo schermo del portatile e scorre col touchpad (mano sinistra)
			var k := _ss(0.0, 0.45, mt)
			p["look"] = 1.0 - _ss(0.05, 0.4, mt)
			p["twist"] = 0.14 * k
			p["hy"] = 0.42 * k
			p["hp"] = 0.24 * k
			p["eye"] = laptop_local + Vector3(0.02, 0.14, 0.12)
			p["smile"] = 0.1
			p["brow"] = 0.15
			var scroll := 0.012 * sin(mt * 3.2) * _ss(0.6, 1.0, mt)
			p["l"] = [L_REST.lerp(laptop_local + Vector3(-0.07, 0.03, -0.12 + scroll), k), Vector3(0.25, -0.12, 1.0), Vector3(0, -1, 0), "RILASSATA"]
		"stretta":
			# si sporge sulla scrivania e ti tende la mano: pollice in su
			var k := _ss(0.0, 0.7, mt)
			p["lean"] = 0.08 + 0.22 * k
			p["smile"] = 0.95
			p["brow"] = 0.3
			p["r"] = [R_REST.lerp(Vector3(-0.05, 0.99, 0.68), k), Vector3(0.05, 0.08, 1.0), Vector3(1.0, 0.0, 0.0), "RILASSATA"]
		"porta":
			# qualcuno spalanca la porta: si gira di scatto, a bocca aperta
			var k := _ss(0.0, 0.3, mt)
			p["look"] = 1.0 - k
			p["hy"] = 0.85 * k
			p["twist"] = 0.12 * k
			p["eye"] = Vector3(3.0, 1.3, 0.5)
			p["brow"] = 1.0
			p["open"] = 0.35 * k
			p["smile"] = 0.0
		"vino":
			var reach := _ss(0.0, 0.35, mt)
			var swing := _ss(0.45, 0.7, mt)
			p["glass"] = 1.0 if mt > 0.3 else 0.0
			p["lean"] = 0.08 + 0.14 * reach
			p["r"] = [R_REST.lerp(AT_GLASS, reach).lerp(Vector3(-0.06, 1.0, 0.78), swing), Vector3(0.55, 0.15, 0.8), Vector3(0.8, 0.0, -0.4), "PRESA" if mt > 0.3 else "RILASSATA"]
			p["gtilt"] = deg_to_rad(115.0) * _ss(0.55, 0.75, mt)
			p["lean"] = 0.08 + 0.14 * reach + 0.1 * swing
			p["brow"] = -1.0
			p["smile"] = 0.0
			p["open"] = 0.3 * swing
	return p


# ------------------------------------------------------------ aggiornamento

func _process(delta: float) -> void:
	_apply(delta)


func _apply(delta: float) -> void:
	t += delta
	mode_t += delta
	var tg := _targets(mode, mode_t)
	var k := 1.0 - exp(-delta * 7.0) if delta > 0.0 else 1.0
	for key in cur:
		cur[key] = lerpf(float(cur[key]), float(tg[key]), k)
	# la bocca che parla: sillabe finte
	var open := float(cur["open"])
	if talking:
		open = maxf(open, (0.5 + 0.5 * sin(t * 17.0)) * (0.55 + 0.45 * sin(t * 5.3 + 1.0)) * 0.85)
	var smile := clampf(float(cur["smile"]), 0.0, 1.0)
	_update_mouth(open, smile)
	eye_point = eye_point.lerp(tg["eye"], k)
	# busto
	var breath := sin(t * 1.6) * 0.012
	torso.rotation = Vector3(float(cur["lean"]) + breath, float(cur["twist"]), float(cur["tilt"]))
	torso.position = PELVIS + Vector3(0, breath * 0.3, 0)
	# testa: guarda il giocatore (look = 1) oppure segue l'azione
	var lt := look_target
	var target_local := to_local(lt)
	var neck_inv := (torso.transform * Transform3D(Basis.IDENTITY, D.COLLO)).affine_inverse()
	var d := neck_inv * target_local - D.TESTA_DAL_COLLO
	var yaw := clampf(atan2(d.x, d.z), -0.9, 0.9)
	var pitch_up := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5)
	var lk := float(cur["look"])
	neck.rotation = Vector3(-pitch_up * 0.75 * lk + float(cur["hp"]), yaw * 0.8 * lk + float(cur["hy"]), float(cur["hr"]) + sin(t * 0.9) * 0.015)
	attention = lk * clampf(1.0 - absf(float(cur["hy"])) * 1.5, 0.0, 1.0)
	# occhi
	var eye_glob: Vector3 = lt if lk > 0.5 else to_global(eye_point)
	var head_inv := head.global_transform.affine_inverse()
	var eye_pitch := 0.0
	for i in eyes.size():
		var socket := eyes[i].get_parent() as Node3D
		var de := head_inv * eye_glob - socket.position
		var ey := clampf(atan2(de.x, de.z), -0.45, 0.45)
		var ep := clampf(atan2(de.y, Vector2(de.x, de.z).length()), -0.35, 0.3)
		eyes[i].rotation = Vector3(-ep, ey, 0.0)
		eye_pitch = ep
	# palpebre: battito ogni tanto, seguono lo sguardo
	blink_t -= delta
	if blink_t < 0.0:
		blink = 1.0
		blink_t = randf_range(2.2, 5.0)
	blink = maxf(0.0, blink - delta * 7.0)
	var close := clampf(maxf(blink * 1.2, float(cur["lid"])), 0.0, 1.0)
	for i in lids_up.size():
		lids_up[i].rotation.x = deg_to_rad(-20.0 + 58.0 * close) - eye_pitch * 0.6
		lids_dn[i].rotation.x = PI + deg_to_rad(25.0) - maxf(0.0, -eye_pitch) * 0.3
	# sopracciglia: su = sorpresa/simpatia, giu' e verso il centro = arrabbiata
	var bw := float(cur["brow"])
	for i in brows.size():
		var inner := 1.0 if i == 0 else -1.0
		brows[i].position = brow_base[i] + Vector3(0, 0.0028 * bw, 0)
		brows[i].rotation.z = inner * 0.2 * maxf(-bw, 0.0) - inner * 0.05 * maxf(bw, 0.0)
	# braccia e mani
	_arm(0, tg["r"], delta)
	_arm(1, tg["l"], delta)
	_place_props(delta)


func _arm(side: int, target: Array, delta: float) -> void:
	var k := 1.0 - exp(-delta * (30.0 if fast_arms else 9.0)) if delta > 0.0 else 1.0
	var pos: Vector3 = target[0]
	hand_pos[side] = hand_pos[side].lerp(pos, k)
	var fwd: Vector3 = (target[1] as Vector3).normalized()
	var palm: Vector3 = target[2]
	palm = (palm - fwd * palm.dot(fwd))
	if palm.length() < 0.01:
		palm = Vector3(0, -1, 0)
	palm = palm.normalized()
	var x := fwd.cross(palm).normalized()
	var q := Basis(x, fwd, palm).orthonormalized().get_rotation_quaternion()
	hand_rot[side] = hand_rot[side].slerp(q, k)
	var sgn := -1.0 if side == 0 else 1.0
	var sh := torso.transform * Vector3(D.SPALLA.x * sgn, D.SPALLA.y, D.SPALLA.z)
	var wrist: Vector3 = hand_pos[side]
	var pole := sh + Vector3(sgn * 0.5, -0.4, -0.35)
	var r := _ik(sh, wrist, UPPER, FORE, pole)
	var elbow: Vector3 = r[0]
	var w: Vector3 = r[1]
	var parts: Array = arm_parts[side]
	(parts[0] as Node3D).position = sh + Vector3(sgn * (0.004 - deltoid_in), 0.006 - deltoid_in * 0.6, 0.0)
	_between(parts[1], sh, elbow)
	(parts[2] as Node3D).position = elbow
	_between(parts[3], elbow, w)
	hands[side].transform = Transform3D(Basis(hand_rot[side]), w)
	var pose: String = target[3]
	var hm: Dictionary = hand_meshes[side]
	for key in hm:
		(hm[key] as Node3D).visible = key == pose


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


# Orienta una mesh con asse Y (centrata) tra a e b, senza stirarla.
func _between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var ref := Vector3.BACK
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	n.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


func _place_props(_delta: float) -> void:
	var hold := float(cur["glass"]) > 0.5
	var tilt := float(cur["gtilt"])
	if hold:
		var grip_pos: Vector3 = hands[0].transform * GRIP
		var b := Basis(Vector3(1, 0, 0), tilt)
		glass.transform = Transform3D(b, grip_pos - b * Vector3(0, 0.05, 0))
	else:
		glass.transform = Transform3D(Basis.IDENTITY, GLASS_REST)
	wine.visible = not (mode == "vino" and mode_t > 0.7)
	# menu: da sdraiato sul tavolo a tenuto in mano davanti al petto
	var mk := float(cur["menu"])
	var rest_b := Basis(Vector3(1, 0, 0), -PI * 0.5) * Basis(Vector3(0, 1, 0), 0.0)
	var held_b := Basis(Vector3(1, 0, 0), -0.42)
	var mb := rest_b.slerp(held_b, mk)
	var mp := menu_rest.lerp(Vector3(0.0, 0.83, 0.34), mk)
	menu.transform = Transform3D(mb, mp)
	for i in menu_leaves.size():
		menu_leaves[i].rotation.y = (-1.0 if i == 0 else 1.0) * deg_to_rad(20.0) * mk
	# il suo telefono
	var pk := float(cur["phone"])
	var pb := Basis.IDENTITY.slerp(Basis(Vector3(1, 0, 0), deg_to_rad(-70.0)) * Basis(Vector3(0, 1, 0), PI), pk)
	phone.transform = Transform3D(pb, PHONE_REST.lerp(Vector3(0.0, 0.86, 0.38), pk))
	var scr := phone.get_child(1) as MeshInstance3D
	(scr.material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 * pk
	# penna: in mano mentre scrive (punta sul foglio sotto le dita), altrimenti sul blocco
	if pen != null:
		if float(cur["pen"]) > 0.5:
			var ht := hands[0].transform
			var tip := ht * Vector3(0.012, 0.085, 0.022)
			tip.y = maxf(tip.y, TABLE_Y + 0.009)
			# penna inclinata come quando si scrive: la coda va verso la sua spalla destra
			var yv := Vector3(-0.6, 0.66, -0.42).normalized()
			var xv := yv.cross(Vector3.FORWARD).normalized()
			pen.transform = Transform3D(Basis(xv, yv, xv.cross(yv)), tip)
		else:
			var ry := Vector3(1.0, 0.0, -0.45).normalized()     # di traverso sul blocco (si legge che e' una penna)
			var rx := ry.cross(Vector3.UP).normalized()
			pen.transform = Transform3D(Basis(rx, ry, rx.cross(ry)), NOTE_REST + Vector3(0.05, 0.011, 0.07))


# ------------------------------------------------------------ varianti: il figlio e la mamma (scena della bomba)

func _apply_variant(skin: Material) -> void:
	var hair_col := Color(0.09, 0.06, 0.04)
	var top_col := Color(0.32, 0.36, 0.44)       # felpa del figlio
	var tint := Color(0.96, 0.86, 0.8)
	if variant == "mamma":
		hair_col = Color(0.06, 0.04, 0.035)
		top_col = Color(0.42, 0.1, 0.17)         # golfino bordeaux della mamma
		tint = Color(1.0, 0.9, 0.86)
		if standing:
			hair_col = Color(0.2, 0.115, 0.065)  # castano caldo, capelli lunghi e curati
			top_col = Color(0.56, 0.38, 0.55)    # maglioncino lilla con lo scollo a V
	elif variant == "zia":
		hair_col = Color(0.3, 0.2, 0.34)         # cotonatura con la tinta viola "riflessi melanzana"
		top_col = Color(0.07, 0.065, 0.075)      # lutto stretto (ma con le perle)
		tint = Color(1.0, 0.88, 0.82)
	elif variant == "selezionatrice":
		hair_col = Color(0.2, 0.13, 0.08)        # castano chiaro, raccolto
		top_col = Color(0.95, 0.94, 0.92)        # camicetta di seta bianca (sotto il blazer)
		tint = Color(0.99, 0.91, 0.87)
	hair_col = look.get("capelli", hair_col)
	top_col = look.get("maglia", top_col)
	var my_skin := (skin as StandardMaterial3D).duplicate() as StandardMaterial3D
	my_skin.albedo_color = tint
	if variant == "figlio":
		# niente rossetto ne' trucco di Giulia (sono nei colori dei vertici): pelle uniforme
		my_skin.vertex_color_use_as_albedo = false
		my_skin.albedo_color = look.get("pelle", Color(0.86, 0.71, 0.63))
	var hair := Forme.mat("capelli_" + variant + hair_col.to_html(false), "capelli", {"albedo_color": hair_col * 4.0, "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "roughness": 0.9, "metallic_specular": 0.25, "rim_enabled": true, "rim": 0.3})
	var knit := Forme.mat("maglia_" + variant + top_col.to_html(false) + ("_piedi" if standing else ""), "velluto", {"albedo_color": top_col, "uv1_triplanar": true, "uv1_scale": Vector3(14, 14, 14), "normal_scale": 0.6, "rim_enabled": true, "rim": 0.35, "rim_tint": 0.5})
	var blazer: StandardMaterial3D = null
	if variant == "selezionatrice":
		knit = Forme.mat("camicetta_sel", "camicia", {"albedo_color": top_col, "uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5), "normal_scale": 0.3, "rim_enabled": true, "rim": 0.2, "metallic_specular": 0.45, "roughness": 0.55})
		blazer = Forme.mat("blazer_sel", "velluto", {"albedo_color": Color(0.11, 0.13, 0.22), "uv1_triplanar": true, "uv1_scale": Vector3(16, 16, 16), "normal_scale": 0.35, "rim_enabled": true, "rim": 0.25, "rim_tint": 0.4, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	for mi in _all_meshes(self):
		if mi.material_override == skin:
			mi.material_override = my_skin
	# niente vestito di raso, collana, capelli lunghi e oggetti di Giulia (calice, menu, telefono)
	glass.visible = false
	menu.visible = false
	phone.visible = false
	dress_mi.visible = false
	necklace_mi.visible = false
	hair_mi.visible = false
	# busto: maglia a girocollo modellata sulle misure del busto
	var bb := bust_mi.mesh.get_aabb()
	var r := bb.size.x * 0.5 * 1.05
	var yb := bb.position.y
	var yt := D.COLLO.y - 0.005
	var h := yt - yb
	var prof := Forme.pts([[0.0, yb], [r * 0.9, yb], [r * 0.93, yb + h * 0.35], [r * 1.0, yb + h * 0.72], [r * 0.93, yb + h * 0.88], [r * 0.55, yb + h * 0.97], [r * 0.3, yt], [0.0, yt]])
	var depth := (bb.size.z / bb.size.x) * 1.08
	if standing:
		# in piedi (livello 5) si vede tutto il busto: vita stretta, petto, spalle che scendono
		var k := r / 0.173
		prof = Forme.pts([[0.0, yb], [0.15 * k, yb], [0.15 * k, yb + 0.07], [0.136 * k, yb + 0.17], [0.143 * k, yb + 0.26], [0.162 * k, yb + 0.35],
			[0.168 * k, yb + 0.42], [0.166 * k, yb + 0.47], [0.142 * k, yb + 0.505], [0.08 * k, yt - 0.004], [0.0, yt]])
		depth = (bb.size.z / bb.size.x) * 1.05
		if variant != "mamma" and variant != "zia":
			# il busto di Giulia sotto la maglia sporgerebbe: al suo posto solo il collo
			bust_mi.visible = false
			Forme.mi(torso, Forme.cyl(0.046, 0.05, 0.13, 20), my_skin, Vector3(0.0, yt + 0.03, D.COLLO.z), Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	var top: MeshInstance3D
	if standing and (variant == "mamma" or variant == "zia"):
		# la mamma in piedi: il maglioncino segue la forma vera del busto (seno, vita, fianchi),
		# appena staccato dalla pelle, con lo scollo a V che lascia vedere il decollete'
		bust_mi.mesh = _bosom(bust_mi.mesh, 0.034)
		top = _mi(torso, _shell(bust_mi.mesh, yt - 0.012, 0.0075, 0.13, 0.55), knit)
		var rib := _shell(bust_mi.mesh, yb + 0.045, 0.011, 0.0, 0.0)
		_mi(torso, rib, knit)
	else:
		top = Forme.mi(torso, Forme.lathe("maglia_busto_" + variant + ("_piedi" if standing else ""), prof, 40), knit, Vector3(bb.get_center().x, 0.0, bb.get_center().z), Vector3.ZERO, Vector3(1.0, 1.0, depth))
	top.name = "Maglia"
	for side in arm_parts:
		for part in side:
			(part as MeshInstance3D).material_override = knit if blazer == null else blazer
	if variant == "selezionatrice":
		_dress_interviewer(top, blazer, hair, r, yb, yt, bb)
		return
	var hb := head_mi.mesh.get_aabb()
	var hc := hb.get_center()
	if look.get("velo", false):
		# velo nero di pizzo sui capelli (funerale)
		var veil := Forme.mat("velo_pizzo", "pile", {"albedo_color": Color(0.03, 0.03, 0.035), "uv1_scale": Vector3(6, 6, 6), "roughness": 0.7, "rim_enabled": true, "rim": 0.4})
		Forme.mi(head, Forme.lathe("velo", Forme.pts([[0.0, 1.0], [0.55, 0.95], [0.95, 0.6], [1.08, 0.1], [1.15, -0.5], [1.25, -0.9], [1.2, -0.95], [1.05, -0.5], [0.98, 0.1], [0.88, 0.55], [0.5, 0.88], [0.0, 0.93]]), 28), veil,
			hc + Vector3(0, hb.size.y * 0.12, -hb.size.z * 0.1), Vector3(-8, 0, 0), Vector3(hb.size.x * 0.6, hb.size.y * 0.55, hb.size.z * 0.62))
	if look.get("cappello", false):
		var hat := Forme.mat("cappello_feltro", "velluto", {"albedo_color": Color(0.07, 0.07, 0.08), "uv1_triplanar": true, "uv1_scale": Vector3(12, 12, 12)})
		var hp := hc + Vector3(0, hb.size.y * 0.42, -hb.size.z * 0.06)
		Forme.mi(head, Forme.lathe("cappello", Forme.pts([[0.0, -0.005], [0.16, -0.005], [0.165, 0.004], [0.15, 0.008], [0.1, 0.012], [0.1, 0.09], [0.06, 0.11], [0.0, 0.1]]), 32), hat, hp, Vector3(-6, 0, 0), Vector3(0.95, 1, 1.05))
		var bandm := Forme.mat("nastro_cappello", "raso", {"albedo_color": Color(0.02, 0.02, 0.02)})
		Forme.mi(head, Forme.cyl(0.102, 0.102, 0.025, 32), bandm, hp + Vector3(0, 0.028, 0), Vector3(-6, 0, 0), Vector3(0.95, 1, 1.05))
	if variant == "figlio":
		if look.get("calvo", false):
			# pelata con la corona di capelli dietro e sopra le orecchie
			var crown := TorusMesh.new()
			crown.inner_radius = 0.06
			crown.outer_radius = 0.085
			crown.rings = 40
			Forme.mi(head, crown, hair, hc + Vector3(0, hb.size.y * 0.02, -hb.size.z * 0.12), Vector3(-14, 0, 0), Vector3(hb.size.x / 0.15, 0.9, hb.size.z / 0.17))
		else:
			# capelli corti: un guscio spostato indietro e in alto (il viso sporge davanti e resta scoperto)
			Forme.mi(head, Forme.sphere(1.0, 40), hair, hc + Vector3(0, hb.size.y * 0.15, -hb.size.z * 0.18), Vector3.ZERO, Vector3(hb.size.x * 0.565, hb.size.y * 0.5, hb.size.z * 0.57))
			# ciuffo sulla fronte
			Forme.mi(head, Forme.sphere(1.0, 20), hair, hc + Vector3(hb.size.x * 0.06, hb.size.y * 0.42, hb.size.z * 0.18), Vector3(12, 15, -8), Vector3(hb.size.x * 0.34, hb.size.y * 0.1, hb.size.z * 0.24))
		if look.get("baffi", false):
			Forme.mi(head, Forme.sphere(1.0, 16), hair, Vector3(0, -0.031, 0.074), Vector3(8, 0, 0), Vector3(0.03, 0.009, 0.013))
		if look.get("barba", false):
			Forme.mi(head, Forme.sphere(1.0, 24), hair, hc + Vector3(0, -hb.size.y * 0.22, hb.size.z * 0.12), Vector3.ZERO, Vector3(hb.size.x * 0.47, hb.size.y * 0.3, hb.size.z * 0.4))
		if look.has("occhiali"):
			_mom_glasses(head, hb, look["occhiali"])
		for b in brows:
			b.scale = Vector3(1.15, 1.9, 1.2)       # sopracciglia piu' folte
		if look.has("cravatta"):
			# giacca con camicia bianca e cravatta
			var shirt := Forme.mat("camicia_colletto", "camicia", {"albedo_color": Color(0.95, 0.95, 0.93)})
			var tie := Forme.mat("cravatta_" + (look["cravatta"] as Color).to_html(false), "raso", {"albedo_color": look["cravatta"], "uv1_scale": Vector3(4, 4, 4)})
			var fz := bb.get_center().z + r * depth * 0.93
			var collar := TorusMesh.new()
			collar.inner_radius = 0.045
			collar.outer_radius = 0.062
			Forme.mi(torso, collar, shirt, Vector3(0, yt - 0.01, -0.01), Vector3(-14, 0, 0), Vector3(1.05, 0.9, 1.0))
			Forme.mi(torso, Forme.rbox(0.07, 0.2, 0.012, 0.005), shirt, Vector3(0, yt - 0.11, fz - 0.012), Vector3(-10, 0, 0))
			Forme.mi(torso, Forme.rbox(0.032, 0.035, 0.016, 0.006), tie, Vector3(0, yt - 0.035, fz - 0.002), Vector3(-10, 0, 0))
			Forme.mi(torso, Forme.rbox(0.044, 0.19, 0.008, 0.004), tie, Vector3(0, yt - 0.14, fz + 0.003), Vector3(-10, 0, 0))
			for sx in [-1.0, 1.0]:
				Forme.mi(torso, Forme.rbox(0.05, 0.26, 0.012, 0.005), knit, Vector3(sx * 0.05, yt - 0.13, fz + 0.006), Vector3(-10, 0, sx * -14.0))
		else:
			var hood := TorusMesh.new()
			hood.inner_radius = 0.055
			hood.outer_radius = 0.1
			Forme.mi(torso, hood, knit, Vector3(0, yt - 0.01, -0.03), Vector3(-12, 0, 0), Vector3(1.15, 0.8, 1.0))
		# gocce di sudore sulla fronte
		var drop := Forme.mat("sudore", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.9, 0.95, 1.0, 0.35), "roughness": 0.02, "metallic_specular": 1.0})
		for i in (0 if standing or not look.get("sudore", true) else 4):
			var x := (-0.03 + float(i) * 0.022) * hb.size.x * 6.0
			Forme.mi(head, Forme.sphere(0.0045, 8), drop, hc + Vector3(x * 0.1, hb.size.y * 0.2 - float(i % 2) * 0.012, hb.size.z * 0.47), Vector3.ZERO, Vector3(1.0, 1.4, 0.7), false)
	elif variant == "zia":
		# la zia Carmela: cotonatura alta e riccia (tinta viola), occhiali, perle, orecchini d'oro
		for i in 22:
			var a := float(i) / 22.0 * TAU * 2.0
			var el := 0.25 + 0.5 * float(i % 4) / 3.0
			var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
			if d.z > 0.5 and d.y < 0.62:
				continue        # la fronte resta libera
			var p := hc + Vector3(d.x * hb.size.x * 0.55, d.y * hb.size.y * 0.55 + hb.size.y * 0.1, d.z * hb.size.z * 0.52 - hb.size.z * 0.05)
			Forme.mi(head, Forme.sphere(1.0, 12), hair, p, Vector3.ZERO, Vector3.ONE * hb.size.x * 0.24)
		Forme.mi(head, Forme.sphere(1.0, 24), hair, hc + Vector3(0, hb.size.y * 0.3, -hb.size.z * 0.06), Vector3.ZERO, Vector3(hb.size.x * 0.6, hb.size.y * 0.48, hb.size.z * 0.56))
		_mom_glasses(head, hb)
		var gold := Forme.mat("orecchini_zia", "", {"albedo_color": Color(0.95, 0.75, 0.3), "metallic": 1.0, "roughness": 0.25})
		for sx in [-1.0, 1.0]:
			var ex: float = sx * hb.size.x * 0.5
			Forme.mi(head, Forme.sphere(0.012, 10), gold, hc + Vector3(ex, -hb.size.y * 0.12, -hb.size.z * 0.02))
		var pearl := Forme.mat("perle", "", {"albedo_color": Color(0.95, 0.93, 0.88), "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
		for i in 17:
			var a := PI * (0.12 + 0.76 * float(i) / 16.0)
			Forme.mi(torso, Forme.sphere(0.0095, 8), pearl, Vector3(cos(a) * r * 0.55, yt - 0.035 - sin(a) * 0.06, bb.get_center().z + sin(a) * r * 0.55 * (bb.size.z / bb.size.x) * 1.15 + 0.012), Vector3.ZERO, Vector3.ONE, false)
	elif standing:
		# in piedi (livello 5): capelli lunghi sciolti, castani, con la riga di lato
		hair_mi.visible = true
		hair_mi.material_override = Forme.mat("capelli_mamma_lunghi", "capelli", {"albedo_color": hair_col * 4.0, "normal_enabled": false,
			"cull_mode": BaseMaterial3D.CULL_DISABLED, "rim_enabled": true, "rim": 0.35, "rim_tint": 0.6, "metallic_specular": 0.32, "roughness": 0.75})
		_mom_glasses(head, hb)
	else:
		# capelli ricci scuri con lo chignon, e i bigodini colorati in cima (come nella sua foto)
		for i in 16:
			var a := float(i) / 16.0 * TAU
			var el := 0.35 + 0.25 * float(i % 3) / 2.0
			var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
			if d.z > 0.55 and d.y < 0.6:
				continue        # la fronte resta libera
			var p := hc + Vector3(d.x * hb.size.x * 0.52, d.y * hb.size.y * 0.5 + hb.size.y * 0.06, d.z * hb.size.z * 0.5 - hb.size.z * 0.04)
			Forme.mi(head, Forme.sphere(1.0, 12), hair, p, Vector3.ZERO, Vector3.ONE * hb.size.x * 0.2)
		Forme.mi(head, Forme.sphere(1.0, 20), hair, hc + Vector3(0, hb.size.y * 0.2, -hb.size.z * 0.06), Vector3.ZERO, Vector3(hb.size.x * 0.52, hb.size.y * 0.36, hb.size.z * 0.5))
		Forme.mi(head, Forme.sphere(1.0, 16), hair, hc + Vector3(0, hb.size.y * 0.42, -hb.size.z * 0.42), Vector3.ZERO, Vector3.ONE * hb.size.x * 0.25)
		var cols := [Color(0.95, 0.45, 0.65), Color(0.4, 0.65, 0.95), Color(0.95, 0.8, 0.3)]
		for i in 3:
			var cm := Forme.mat("bigodino%d" % i, "", {"albedo_color": cols[i], "roughness": 0.45})
			Forme.mi(head, Forme.cyl(0.018, 0.018, hb.size.x * 0.32, 16), cm, hc + Vector3((-0.33 + float(i) * 0.33) * hb.size.x * 0.5, hb.size.y * 0.53, hb.size.z * (0.12 - float(i % 2) * 0.12)), Vector3(0, 0, 90))
		_mom_glasses(head, hb)
		# collana di perle sopra il golfino
		var pearl := Forme.mat("perle", "", {"albedo_color": Color(0.95, 0.93, 0.88), "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
		for i in 15:
			var a := PI * (0.15 + 0.7 * float(i) / 14.0)
			Forme.mi(torso, Forme.sphere(0.008, 8), pearl, Vector3(cos(a) * r * 0.5, yt - 0.03 - sin(a) * 0.05, bb.get_center().z + sin(a) * r * 0.5 * (bb.size.z / bb.size.x) * 1.1 + 0.01), Vector3.ZERO, Vector3.ONE, false)


# occhiali rossi della mamma (montatura tonda, stanghette, ponte)
func _mom_glasses(head: Node3D, hb: AABB, fcol: Color = Color(0.6, 0.05, 0.08)) -> void:
	# occhiali rossi con la catenella
	var frame := Forme.mat("occhiali_" + fcol.to_html(false), "", {"albedo_color": fcol, "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.8})
	var lens := Forme.mat("lenti_mamma", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.9, 0.95, 1.0, 0.08), "roughness": 0.02, "metallic_specular": 1.0})
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0175
	ring.outer_radius = 0.021
	ring.rings = 32
	ring.ring_segments = 8
	var eyes_p := [D.OCCHIO_SX, D.OCCHIO_DX]
	for ep in eyes_p:
		var e: Vector3 = ep
		var c := e + Vector3(0, 0.0, 0.019)
		Forme.mi(head, ring, frame, c, Vector3(90, 0, 0))
		Forme.mi(head, Forme.cyl(0.018, 0.018, 0.001, 24), lens, c, Vector3(90, 0, 0), Vector3.ONE, false)
		var side := signf(e.x)
		Forme.mi(head, Forme.box(0.003, 0.003, hb.size.z * 0.5), frame, Vector3(e.x + side * 0.02, e.y + 0.004, c.z - hb.size.z * 0.25), Vector3.ZERO, Vector3.ONE, false)
	var e0: Vector3 = eyes_p[0]
	var e1: Vector3 = eyes_p[1]
	Forme.mi(head, Forme.cyl(0.0025, 0.0025, absf(e0.x - e1.x) - 0.04, 8), frame, (e0 + e1) * 0.5 + Vector3(0, 0.006, 0.021), Vector3(0, 0, 90), Vector3.ONE, false)


# Busto piu' formoso: due rigonfiamenti morbidi sul petto (centrati sul punto piu' avanzato del seno
# della mesh, a specchio), che spingono in avanti e un po' in fuori; la valle in mezzo resta.
static func _bosom(src: Mesh, amt: float) -> ArrayMesh:
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var tip := Vector3(0.06, 0.38, -10.0)
	for p in v:
		if p.y > 0.3 and p.y < 0.48 and absf(p.x) > 0.035 and p.z > tip.z:
			tip = Vector3(absf(p.x), p.y, p.z)
	var nv := PackedVector3Array()
	nv.resize(v.size())
	for i in v.size():
		var p := v[i]
		var w := 0.0
		if n[i].z > -0.2:
			var d := Vector2(absf(p.x) - tip.x, (p.y - tip.y) * 0.9)
			w = exp(-d.length_squared() / (2.0 * 0.052 * 0.052)) * clampf(n[i].z + 0.4, 0.0, 1.0)
		var dir := Vector3(signf(p.x) * 0.25, -0.15, 1.0).normalized()
		nv[i] = p + dir * amt * w
	arr[Mesh.ARRAY_VERTEX] = nv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if src.get_surface_count() > 0 and src.surface_get_material(0) != null:
		mesh.surface_set_material(0, src.surface_get_material(0))
	return mesh


# Guscio di stoffa ricavato da una mesh (il busto): tiene i triangoli sotto y_max, li gonfia lungo
# la normale di "inflate" e toglie lo scollo a V davanti (profondo v_depth, largo v_width per metro).
static func _shell(src: Mesh, y_max: float, inflate: float, v_depth: float, v_width: float) -> ArrayMesh:
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var zc := 0.0
	for p in v:
		zc += p.z
	zc /= float(maxi(1, v.size()))
	var out := PackedInt32Array()
	for k in idx.size() / 3:
		var a := v[idx[k * 3]]
		var b := v[idx[k * 3 + 1]]
		var c := v[idx[k * 3 + 2]]
		if a.y > y_max or b.y > y_max or c.y > y_max:
			continue
		var m := (a + b + c) / 3.0
		if v_depth > 0.0 and m.z > zc and m.y > y_max - v_depth and absf(m.x) < (m.y - (y_max - v_depth)) * v_width + 0.004:
			continue
		out.append(idx[k * 3])
		out.append(idx[k * 3 + 1])
		out.append(idx[k * 3 + 2])
	var nv := PackedVector3Array()
	nv.resize(v.size())
	for i in v.size():
		nv[i] = v[i] + n[i] * inflate
	var na := []
	na.resize(Mesh.ARRAY_MAX)
	na[Mesh.ARRAY_VERTEX] = nv
	na[Mesh.ARRAY_NORMAL] = n
	na[Mesh.ARRAY_TEX_UV] = arr[Mesh.ARRAY_TEX_UV]
	na[Mesh.ARRAY_INDEX] = out
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
	return mesh


func _all_meshes(n: Node) -> Array:
	var out: Array = []
	for ch in n.get_children():
		if ch is MeshInstance3D:
			out.append(ch)
		out.append_array(_all_meshes(ch))
	return out


# ------------------------------------------------------------ variante: la selezionatrice (livello 4)

# Blazer blu con lo scollo a V (si vede la camicetta), revers, chignon, occhiali sottili, orecchini di perla.
# Riprende la cartellina dei candidati (al posto del menu), il suo telefono, e aggiunge penna e blocco.
func _dress_interviewer(top: MeshInstance3D, blazer: StandardMaterial3D, hair: Material, r: float, yb: float, yt: float, bb: AABB) -> void:
	menu.visible = true
	phone.visible = true
	menu_rest = Vector3(0.12, TABLE_Y + 0.003, 0.64)
	laptop_local = Vector3(0.5, TABLE_Y, 0.36)
	var h := yt - yb
	var sz := (bb.size.z / bb.size.x) * 1.08
	var prof := [[r * 0.93, yb], [r * 0.96, yb + h * 0.35], [r * 1.03, yb + h * 0.72], [r * 0.96, yb + h * 0.88], [r * 0.6, yb + h * 0.97], [r * 0.36, yt + 0.004]]
	var jacket := _v_lathe(prof, 1.04, yb + h * 0.6, 0.55, 0.0, 0.0)
	# spalle imbottite del blazer: la sfera della spalla diventa una spallina larga che unisce busto e manica
	deltoid_in = 0.014
	for side_parts in arm_parts:
		(side_parts[0] as Node3D).scale = Vector3(1.5, 1.0, 1.3)
	var pos := Vector3(bb.get_center().x, 0.0, bb.get_center().z)
	Forme.mi(torso, jacket, blazer, pos, Vector3.ZERO, Vector3(1.0, 1.0, sz)).name = "Blazer"
	# revers: una fascia appena sollevata lungo i bordi della V, larga a meta' petto
	var lapel := _v_lathe(prof, 1.08, yb + h * 0.6, 0.55, 0.3, 1.0)
	Forme.mi(torso, lapel, blazer, pos, Vector3.ZERO, Vector3(1.0, 1.0, sz)).name = "Revers"
	# bottone del blazer alla base della V
	var btn := Forme.mat("bottone_sel", "", {"albedo_color": Color(0.05, 0.05, 0.07), "roughness": 0.2, "clearcoat_enabled": true, "clearcoat": 0.8})
	Forme.mi(torso, Forme.cyl(0.009, 0.009, 0.004, 16), btn, pos + Vector3(0, yb + h * 0.55, r * 0.99 * sz + 0.004), Vector3(90, 0, 0), Vector3.ONE, false)
	# capelli castani tirati indietro, riga di lato, chignon basso
	var hb := head_mi.mesh.get_aabb()
	var hc := hb.get_center()
	Forme.mi(head, Forme.sphere(1.0, 40), hair, hc + Vector3(0, hb.size.y * 0.14, -hb.size.z * 0.16), Vector3.ZERO, Vector3(hb.size.x * 0.58, hb.size.y * 0.52, hb.size.z * 0.58))
	Forme.mi(head, Forme.sphere(1.0, 24), hair, hc + Vector3(-hb.size.x * 0.1, hb.size.y * 0.43, hb.size.z * 0.12), Vector3(8, 0, 10), Vector3(hb.size.x * 0.42, hb.size.y * 0.09, hb.size.z * 0.3))
	Forme.mi(head, Forme.sphere(1.0, 24), hair, hc + Vector3(0, -hb.size.y * 0.02, -hb.size.z * 0.62), Vector3.ZERO, Vector3.ONE * hb.size.x * 0.27)
	var band := TorusMesh.new()
	band.inner_radius = hb.size.x * 0.12
	band.outer_radius = hb.size.x * 0.15
	Forme.mi(head, band, Forme.mat("elastico_sel", "", {"albedo_color": Color(0.05, 0.04, 0.04), "roughness": 0.4}), hc + Vector3(0, -hb.size.y * 0.02, -hb.size.z * 0.48), Vector3(90, 0, 0))
	# occhiali: montatura sottile nera, rettangolare
	var frame := Forme.mat("occhiali_sel", "", {"albedo_color": Color(0.03, 0.03, 0.035), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.8})
	var lens := Forme.mat("lenti_sel", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.9, 0.95, 1.0, 0.03), "roughness": 0.25, "metallic_specular": 0.12})   # lenti antiriflesso: gli occhi si vedono
	var eyes_p := [D.OCCHIO_SX, D.OCCHIO_DX]
	for ep in eyes_p:
		var e: Vector3 = ep
		var c := e + Vector3(0, -0.001, 0.02)
		Forme.mi(head, Forme.box(0.044, 0.0035, 0.003), frame, c + Vector3(0, 0.0125, 0), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(head, Forme.box(0.044, 0.0018, 0.002), frame, c + Vector3(0, -0.0115, 0), Vector3.ZERO, Vector3.ONE, false)
		for sx in [-1.0, 1.0]:
			var sd: float = sx
			Forme.mi(head, Forme.box(0.0022, 0.025, 0.0025), frame, c + Vector3(sd * 0.022, 0.0005, 0), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(head, Forme.box(0.042, 0.022, 0.0008), lens, c, Vector3.ZERO, Vector3.ONE, false)
		var side := signf(e.x)
		Forme.mi(head, Forme.box(0.0025, 0.003, hb.size.z * 0.5), frame, Vector3(e.x + side * 0.0225, c.y + 0.011, c.z - hb.size.z * 0.25), Vector3.ZERO, Vector3.ONE, false)
	var e0: Vector3 = eyes_p[0]
	var e1: Vector3 = eyes_p[1]
	Forme.mi(head, Forme.box(absf(e0.x - e1.x) - 0.044, 0.003, 0.003), frame, (e0 + e1) * 0.5 + Vector3(0, 0.008, 0.021), Vector3.ZERO, Vector3.ONE, false)
	# orecchini di perla sotto i lobi
	var pearl := Forme.mat("perle", "", {"albedo_color": Color(0.95, 0.93, 0.88), "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
	for sx in [-1.0, 1.0]:
		var sd: float = sx
		Forme.mi(head, Forme.sphere(0.0055, 10), pearl, Vector3(hc.x + sd * hb.size.x * 0.47, e0.y - 0.05, hc.z - hb.size.z * 0.06), Vector3.ZERO, Vector3.ONE, false)
	# cartellina dei candidati (al posto del menu): azzurra fuori, curriculum dentro, un po' piu' grande
	var cover := Forme.mat("cartellina", "cartellina", {"roughness": 0.7})
	var cv := Forme.mat("curriculum", "curriculum", {"roughness": 0.8})
	for leaf in menu_leaves:
		leaf.scale = Vector3(1.12, 1.12, 1.12)
		var page := leaf.get_child(0) as MeshInstance3D
		var front := leaf.get_child(1) as MeshInstance3D
		front.material_override = cover
		page.material_override = cv
	# blocco degli appunti (giallo, a righe) e penna
	notepad = Node3D.new()
	add_child(notepad)
	notepad.position = NOTE_REST
	notepad.rotation.y = 0.12
	var pad := Forme.mat("blocco_sel", "", {"albedo_color": Color(0.98, 0.93, 0.62), "roughness": 0.85})
	var line_m := Forme.mat("righe_sel", "", {"albedo_color": Color(0.55, 0.65, 0.85), "roughness": 0.9})
	Forme.mi(notepad, Forme.box(0.15, 0.007, 0.21), pad, Vector3(0, 0.0035, 0))
	Forme.mi(notepad, Forme.box(0.152, 0.009, 0.02), Forme.mat("rilegatura_sel", "", {"albedo_color": Color(0.5, 0.12, 0.1), "roughness": 0.5}), Vector3(0, 0.0045, -0.095))
	for i in 12:
		Forme.mi(notepad, Forme.box(0.13, 0.0004, 0.0012), line_m, Vector3(0, 0.0072, -0.07 + float(i) * 0.014), Vector3.ZERO, Vector3.ONE, false)
	pen = Node3D.new()
	add_child(pen)
	var pen_m := Forme.mat("penna_sel", "", {"albedo_color": Color(0.05, 0.05, 0.07), "roughness": 0.2, "clearcoat_enabled": true, "clearcoat": 0.8})
	var gold := Forme.mat("oro_giulia", "", {})
	Forme.mi(pen, Forme.cyl(0.0042, 0.0012, 0.018, 10), gold, Vector3(0, 0.009, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(pen, Forme.cyl(0.0045, 0.0045, 0.12, 12), pen_m, Vector3(0, 0.078, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(pen, Forme.box(0.002, 0.04, 0.004), gold, Vector3(0, 0.115, 0.005), Vector3.ZERO, Vector3.ONE, false)


# Tornio con lo scollo a V davanti (+Z): sotto y_v e' chiuso, sopra si apre fino a open_top radianti.
# lapel > 0: invece del capo intero costruisce solo la fascia dei revers, larga "lapel" radianti a meta' altezza.
static func _v_lathe(prof: Array, scale_r: float, y_v: float, open_top: float, lapel: float, _unused: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 30
	var cols := 48
	var y0: float = prof[0][1]
	var y1: float = prof[prof.size() - 1][1]
	var ring_n := 0
	for i in rows + 1:
		var y := lerpf(y0, y1, float(i) / float(rows))
		# raggio dal profilo (interpolazione lineare)
		var rr: float = prof[0][0]
		for k in prof.size() - 1:
			var ya: float = prof[k][1]
			var yb: float = prof[k + 1][1]
			if y >= ya and y <= yb:
				rr = lerpf(float(prof[k][0]), float(prof[k + 1][0]), (y - ya) / maxf(yb - ya, 0.0001))
		rr *= scale_r
		var u := clampf((y - y_v) / (y1 - y_v), 0.0, 1.0)
		var a0 := open_top * u
		var a_from := a0
		var a_to := TAU - a0
		if lapel > 0.0:
			var wdt := lapel * sin(PI * clampf(u * 1.05, 0.0, 1.0)) * (1.0 if u > 0.0 else 0.0) + 0.001
			# due fasce (sinistra e destra): la costruisco come un solo anello che va da a0 a a0+w,
			# e l'altra simmetrica; qui uso cols/2 colonne per lato
			for side in 2:
				for j in cols / 2 + 1:
					var f := float(j) / float(cols / 2)
					var a := a0 + wdt * f
					if side == 1:
						a = TAU - a
					st.set_uv(Vector2(f, float(i) / float(rows)))
					st.add_vertex(Vector3(sin(a) * rr, y, cos(a) * rr))
			ring_n = (cols / 2 + 1) * 2
			continue
		for j in cols + 1:
			var a := lerpf(a_from, a_to, float(j) / float(cols))
			st.set_uv(Vector2(float(j) / float(cols), float(i) / float(rows)))
			st.add_vertex(Vector3(sin(a) * rr, y, cos(a) * rr))
		ring_n = cols + 1
	if lapel > 0.0:
		var half := cols / 2 + 1
		for i in rows:
			for side in 2:
				for j in cols / 2:
					var a := i * ring_n + side * half + j
					var b := a + ring_n
					if side == 0:
						st.add_index(a); st.add_index(b); st.add_index(a + 1)
						st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
					else:
						st.add_index(a); st.add_index(a + 1); st.add_index(b)
						st.add_index(a + 1); st.add_index(b + 1); st.add_index(b)
	else:
		for i in rows:
			for j in cols:
				var a := i * ring_n + j
				var b := a + ring_n
				st.add_index(a); st.add_index(b); st.add_index(a + 1)
				st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
	st.generate_normals()
	return st.commit()
