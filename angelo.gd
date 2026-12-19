extends Node3D
# L'ANGELO DEL PURGATORIO: figura intera che fluttua a mezz'aria (niente scala sotto), le ali che battono piano.
# (era dentro purgatorio3d.gd; ora e' un pezzo a se', cosi' lo si mette dove serve)
# Il livello imposta look_target (dove guarda). Le ali respirano da sole.

const Forme := preload("res://forme.gd")
const Ragazza := preload("res://ragazza.gd")

var angel_root: Node3D
var angel
var wings: Array[Node3D] = []
var t := 0.0
var look_target := Vector3.ZERO
var figura: Node3D


func _ready() -> void:
	_build_angel()


func _process(delta: float) -> void:
	t += delta
	if _angel_props_pending:
		_angel_props()
	if angel != null:
		angel.look_target = look_target
	if figura != null:
		figura.position.y = STAIR_H + sin(t * 1.2) * 0.12
	# fluttua: le ali battono lente (lo tengono su)
	for i in wings.size():
		var sx := -1.0 if i == 0 else 1.0
		var fl := sin(t * 2.4)
		wings[i].rotation_degrees = Vector3(fl * 4.0, fl * 12.0 * sx, (fl * 14.0 + 4.0) * sx)


# L'ANGELO: figura intera in piedi sulla cornice. Tunica bianca lunga fino ai piedi (con le pieghe), cintura
# d'oro, sandali, capelli biondi, aureola che segue la testa, due grandi ali di piume vere (tre strati: remiganti
# lunghe, copritrici medie, copritrici piccole) attaccate alle scapole. Benedice con la destra e con la sinistra
# tiene la pergamena. Fermo sul posto: le ali respirano appena.
const ANGEL_HIP := 0.95
const STAIR_H := 0.8

func _build_angel() -> void:
	angel_root = self
	# niente scala: l'angelo fluttua (sale e scende piano), con un alone di luce sotto i piedi
	var fig := Node3D.new()
	fig.position = Vector3(0, STAIR_H, -0.2)
	figura = fig
	angel_root.add_child(fig)
	angel = Ragazza.new()
	angel.variant = "figlio"
	angel.standing = true
	angel.look = {"capelli": Color(0.92, 0.72, 0.32), "maglia": Color(0.97, 0.96, 0.93), "pelle": Color(0.97, 0.84, 0.74), "calvo": false, "baffi": false, "sudore": false}
	angel.position = Vector3(0, ANGEL_HIP - Ragazza.PELVIS.y, 0)
	fig.add_child(angel)
	angel.set_mode("ascolta")
	# benedice con la destra (palmo in avanti, dita in su), con la sinistra stringe la pergamena davanti al petto
	angel.r_hold = [Vector3(-0.27, 1.13, 0.2), Vector3(0.05, 1.0, 0.15), Vector3(0.0, 0.0, 1.0), "PIATTA"]
	angel.l_hold = [Vector3(0.12, 0.83, 0.3), Vector3(-0.85, 0.15, 0.4), Vector3(-0.2, 0.0, -1.0), "PRESA"]
	var robe := Forme.mat("tunica_angelo", "lino", {"albedo_color": Color(0.9, 0.89, 0.86), "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3),
		"roughness": 0.85, "rim_enabled": true, "rim": 0.35, "rim_tint": 0.3})
	var gold := Forme.mat("oro_angelo", "", {"albedo_color": Color(1.0, 0.78, 0.32), "metallic": 1.0, "roughness": 0.25})
	var skin := Forme.mat("piedi_angelo", "pelle_umana", {"albedo_color": Color(0.97, 0.84, 0.74)})
	var leather := Forme.mat("sandali_angelo", "", {"albedo_color": Color(0.5, 0.33, 0.18), "roughness": 0.6})
	# tunica: dalla vita fino a terra, svasata, con le pieghe (lathe con l'ondulazione), un po' schiacciata davanti-dietro
	var prof := Forme.pts([[0.34, 0.03], [0.32, 0.2], [0.27, 0.48], [0.21, 0.75], [0.175, ANGEL_HIP - 0.02], [0.165, ANGEL_HIP + 0.04], [0.0, ANGEL_HIP + 0.04]])
	Forme.mi(fig, Forme.lathe("tunica_angelo", prof, 48, 0.0, 0.06, 15), robe, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.8))
	# orlo d'oro e cintura di cordone d'oro coi due capi che pendono
	var hem := TorusMesh.new()
	Forme.put(hem, {"inner_radius": 0.33, "outer_radius": 0.35, "rings": 48, "ring_segments": 6})
	Forme.mi(fig, hem, gold, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.8), false)
	var belt := TorusMesh.new()
	Forme.put(belt, {"inner_radius": 0.16, "outer_radius": 0.185, "rings": 36, "ring_segments": 8})
	Forme.mi(fig, belt, gold, Vector3(0, ANGEL_HIP - 0.02, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.82), false)
	for k in 2:
		Forme.mi(fig, Forme.capsule(0.012, 0.34 - float(k) * 0.06), gold, Vector3(0.05 + float(k) * 0.035, ANGEL_HIP - 0.2 + float(k) * 0.03, 0.15), Vector3(4, 0, 6.0 - float(k) * 8.0), Vector3.ONE, false)
	# piedi nei sandali che spuntano dall'orlo
	for sx in [-1.0, 1.0]:
		Forme.mi(fig, Forme.capsule(0.04, 0.22), skin, Vector3(sx * 0.09, 0.035, 0.22), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.7))
		Forme.mi(fig, Forme.rbox(0.09, 0.015, 0.24, 0.006), leather, Vector3(sx * 0.09, 0.008, 0.22))
		for z in [0.16, 0.26]:
			Forme.mi(fig, Forme.box(0.085, 0.012, 0.018), leather, Vector3(sx * 0.09, 0.055, z), Vector3.ZERO, Vector3.ONE, false)
	# ali
	for sx in [-1.0, 1.0]:
		var w := _ala(sx)
		w.position = Vector3(sx * 0.07, ANGEL_HIP + 0.4, -0.14)
		fig.add_child(w)
		wings.append(w)
	# piedi a punta in giu' (non poggia su niente) e un alone di luce sotto
	var alone := MeshInstance3D.new()
	alone.mesh = Forme.quad(1.3, 1.3)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	am.disable_fog = true   # niente nebbia sui bagliori: col bordo nero facevano un quadrato
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.albedo_texture = Forme.tex("scintilla.png")
	am.albedo_color = Color(1.0, 0.9, 0.6, 0.7)
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	alone.material_override = am
	alone.rotation_degrees = Vector3(-90, 0, 0)
	alone.position = Vector3(0, -0.12, 0)
	alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fig.add_child(alone)
	# luce calda propria (si stacca dal cielo chiaro)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.6, 0.9)
	Forme.put(glow, {"light_color": Color(1.0, 0.92, 0.75), "light_energy": 0.3, "omni_range": 3.0, "shadow_enabled": false})
	fig.add_child(glow)
	_angel_props_pending = true


var _angel_props_pending := false

# aureola sulla testa e pergamena in mano: si attaccano quando testa e mani esistono (primo fotogramma)
func _angel_props() -> void:
	if angel.head == null or angel.hands.size() < 2:
		return
	_angel_props_pending = false
	var gold := Forme.mat("aureola", "", {"albedo_color": Color(1, 0.85, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.3), "emission_energy_multiplier": 3.0})
	var halo := TorusMesh.new()
	Forme.put(halo, {"inner_radius": 0.11, "outer_radius": 0.13, "rings": 32, "ring_segments": 8})
	Forme.mi(angel.head, halo, gold, Vector3(0, 0.2, -0.04), Vector3(14, 0, 0), Vector3.ONE, false)
	# pergamena arrotolata stretta nella sinistra, con i due rotoli alle estremita'
	var paper := Forme.mat("pergamena", "", {"albedo_color": Color(0.93, 0.85, 0.66), "roughness": 0.8})
	var hand: Node3D = angel.hands[1]
	var sc := Node3D.new()
	sc.position = Vector3(0.0, 0.06, 0.035)
	hand.add_child(sc)
	Forme.mi(sc, Forme.cyl(0.022, 0.022, 0.3, 14), paper, Vector3.ZERO, Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		Forme.mi(sc, Forme.cyl(0.028, 0.028, 0.02, 14), Forme.mat("oro_angelo", "", {}), Vector3(sx * 0.15, 0, 0), Vector3(0, 0, 90))


static var _piuma: ArrayMesh = null

# una piuma: lama piatta affusolata lunga 1 lungo +Y, col rachide in rilievo, incurvata all'indietro
static func _piuma_mesh() -> ArrayMesh:
	if _piuma != null:
		return _piuma
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var rows: Array = []
	for i in n + 1:
		var t := float(i) / n
		var w := 0.13 * pow(sin(PI * clampf(t * 0.95 + 0.04, 0.0, 1.0)), 0.55)
		var z := -0.06 * t * t
		rows.append([Vector3(-w, t, z - 0.01), Vector3(0, t, z + 0.008), Vector3(w * 0.8, t, z - 0.01)])
	for i in n:
		for j in 2:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][j + 1]
			var c2: Vector3 = rows[i + 1][j]
			var d: Vector3 = rows[i + 1][j + 1]
			for v in [a, c2, b, b, c2, d]:
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(Vector2(v.x + 0.5, v.y))
				st.add_vertex(v)
	st.generate_normals()
	_piuma = st.commit()
	return _piuma


# un'ala (sx = -1 destra, +1 sinistra): l'osso sale verso l'esterno e indietro; le piume pendono dall'osso,
# corte verso la spalla, lunghissime verso la punta, aperte a ventaglio
func _ala(sx: float) -> Node3D:
	var w := Node3D.new()
	var feather := Forme.mat("piume_angelo", "", {"albedo_color": Color(0.9, 0.89, 0.86), "roughness": 0.75, "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"rim_enabled": true, "rim": 0.4, "rim_tint": 0.2, "liscio": true})
	var feather2 := Forme.mat("piume_angelo_copritrici", "", {"albedo_color": Color(0.84, 0.82, 0.78), "roughness": 0.8, "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"rim_enabled": true, "rim": 0.35, "rim_tint": 0.2, "liscio": true})
	var bone := [Vector3(0, 0, 0), Vector3(0.22, 0.2, -0.1), Vector3(0.42, 0.46, -0.2), Vector3(0.56, 0.78, -0.26)]
	var pm := _piuma_mesh()
	var N := 20
	for i in N:
		var s := float(i) / float(N - 1)
		var f := s * 3.0
		var seg := mini(int(f), 2)
		var pos: Vector3 = (bone[seg] as Vector3).lerp(bone[seg + 1], f - float(seg))
		pos.x *= sx
		# angolo nel piano dell'ala: da "giu' verso l'esterno" (spalla) a "fuori e in su" (punta)
		var th := deg_to_rad(lerpf(-100.0, 28.0, pow(s, 1.25)))
		var dir := Vector3(cos(th) * sx, sin(th), -0.12).normalized()
		var L := lerpf(0.42, 1.0, pow(s, 0.8))
		for layer in 3:
			var ll: float = [1.0, 0.58, 0.3][layer] * L
			var wsc: float = [1.0, 1.25, 1.4][layer]
			var zoff: float = [0.0, 0.025, 0.05][layer]
			var x := dir.cross(Vector3(0, 0, 1)).normalized()
			var zz := x.cross(dir).normalized()
			var b := Basis(x * wsc * ll * 0.9, dir * ll, zz * ll)
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = feather if layer == 0 else feather2
			mi.transform = Transform3D(b, pos + Vector3(0, 0, zoff) - dir * 0.04)
			w.add_child(mi)
	# il "braccio" dell'ala coperto di piumino
	Forme.mi(w, Forme.tube("osso_ala_%d" % int(sx), [bone[0] * Vector3(sx, 1, 1), bone[1] * Vector3(sx, 1, 1), bone[2] * Vector3(sx, 1, 1), bone[3] * Vector3(sx, 1, 1)], 0.045, 8), feather2)
	return w
