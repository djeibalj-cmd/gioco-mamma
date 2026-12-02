extends RefCounted
# Il ristorante elegante del livello 2 ("Amore Mio"): sala con carta da parati damascata,
# boiserie, lampadari, finestre sulla citta', bancone del bar con bottiglie retroilluminate,
# altri tavoli con coppie (sfocate dalla profondita' di campo) e il NOSTRO tavolo per due:
# tovaglia di lino, candele, rosa, bottiglia, piatti.
#
#   var info := Sala.build(self, QUALITY)
#   info["fiamme"]: luci delle candele da far tremolare, info["teste"]: teste dei clienti da animare
#
# Coordinate: il giocatore e' seduto con gli occhi in (0, 1.22, 0) e guarda verso -Z.

const Forme := preload("res://forme.gd")

const TABLE_Z := -0.66        # centro del nostro tavolo
const TABLE_HALF := 0.4
const TABLE_Y := 0.76
const CLOTH_Y := 0.772        # piano della tovaglia
const GIULIA_Z := -1.38       # dove e' seduta lei
const ROOM_X0 := -3.0
const ROOM_X1 := 3.2
const ROOM_Z0 := 2.2
const ROOM_Z1 := -6.2
const CEIL := 3.4

static var M := {}


static func materials() -> void:
	if not M.is_empty():
		return
	M["pavimento"] = Forme.mat("pav_ristorante", "pavimento", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.62, 0.5, 0.44)})
	M["parati"] = Forme.mat("carta_parati", "carta_parati", {"uv1_triplanar": true, "uv1_scale": Vector3(1.1, 1.1, 1.1)})
	M["legno_scuro"] = Forme.mat("legno_scuro2", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(1.4, 1.4, 1.4), "albedo_color": Color(0.38, 0.27, 0.22), "roughness": 0.45})
	M["soffitto"] = Forme.mat("soffitto2", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.25, 0.17, 0.13)})
	M["lino"] = Forme.mat("lino", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(1.6, 1.6, 1.6), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["velluto"] = Forme.mat("velluto", "", {"albedo_color": Color(0.36, 0.05, 0.08), "roughness": 0.8, "rim_enabled": true, "rim": 0.6, "rim_tint": 0.8})
	M["ottone"] = Forme.mat("ottone", "", {"albedo_color": Color(0.78, 0.6, 0.32), "metallic": 1.0, "roughness": 0.3})
	M["porcellana"] = Forme.mat("porcellana", "", {"albedo_color": Color(0.93, 0.92, 0.89), "roughness": 0.12, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["oro_bordo"] = Forme.mat("oro_bordo", "", {"albedo_color": Color(0.85, 0.66, 0.3), "metallic": 1.0, "roughness": 0.25})
	M["vetro"] = Forme.mat("vetro", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.85, 0.92, 0.95, 0.16), "roughness": 0.04, "metallic_specular": 0.9, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["vino"] = Forme.mat("vino", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.35, 0.02, 0.05, 0.85), "roughness": 0.05})
	M["bottiglia"] = Forme.mat("bottiglia_scura", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.12, 0.05, 0.05, 0.9), "roughness": 0.06, "metallic_specular": 0.9})
	M["etichetta"] = Forme.mat("etichetta", "", {"albedo_color": Color(0.9, 0.85, 0.72), "roughness": 0.7})
	M["cera"] = Forme.mat("cera_bianca", "", {"albedo_color": Color(0.97, 0.94, 0.88), "roughness": 0.45, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.6})
	M["fiamma"] = Forme.mat("fiamma", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.75, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.6, 0.2), "emission_energy_multiplier": 4.0})
	M["lampadina"] = Forme.mat("lampadina_candela", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.82, 0.55), "emission_enabled": true, "emission": Color(1.0, 0.72, 0.42), "emission_energy_multiplier": 5.0})
	M["notte"] = Forme.mat("notte", "notte", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.9, 0.9, 0.9)})
	M["rosa"] = Forme.mat("rosa", "", {"albedo_color": Color(0.62, 0.03, 0.08), "roughness": 0.55, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.5, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["foglia"] = Forme.mat("foglia", "", {"albedo_color": Color(0.12, 0.3, 0.1), "roughness": 0.5, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["pasta"] = Forme.mat("pasta", "", {"albedo_color": Color(0.93, 0.78, 0.45), "roughness": 0.35})
	M["sugo"] = Forme.mat("sugo", "", {"albedo_color": Color(0.62, 0.1, 0.04), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["basilico"] = Forme.mat("basilico", "", {"albedo_color": Color(0.1, 0.4, 0.08), "roughness": 0.4})
	M["acciaio"] = Forme.mat("posate", "", {"albedo_color": Color(0.85, 0.85, 0.87), "metallic": 1.0, "roughness": 0.18})
	M["specchio"] = Forme.mat("specchio", "", {"albedo_color": Color(0.5, 0.45, 0.4), "metallic": 1.0, "roughness": 0.08})
	M["luce_bar"] = Forme.mat("luce_bar", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.7, 0.4), "emission_enabled": true, "emission": Color(1.0, 0.6, 0.3), "emission_energy_multiplier": 2.5})
	M["quadro"] = Forme.mat("quadro3", "quadro3", {"roughness": 0.6})


# ------------------------------------------------------------ costruzione della sala

static func build(root: Node3D, quality: int) -> Dictionary:
	materials()
	var info := {"fiamme": [], "teste": []}
	var w := ROOM_X1 - ROOM_X0
	var d := ROOM_Z0 - ROOM_Z1
	var cx := (ROOM_X0 + ROOM_X1) * 0.5
	var cz := (ROOM_Z0 + ROOM_Z1) * 0.5
	Forme.mi(root, Forme.plane(w, d), M["pavimento"], Vector3(cx, 0, cz))
	Forme.mi(root, Forme.plane(w, d), M["soffitto"], Vector3(cx, CEIL, cz), Vector3(180, 0, 0), Vector3.ONE, false)
	# travi del soffitto
	for i in 5:
		Forme.mi(root, Forme.box(w, 0.22, 0.18), M["legno_scuro"], Vector3(cx, CEIL - 0.11, ROOM_Z1 + 0.8 + float(i) * 1.8), Vector3.ZERO, Vector3.ONE, false)
	# pareti: boiserie in basso, carta da parati sopra, cornice
	_wall(root, Vector3(ROOM_X0, 0, cz), d, 90.0)
	_wall(root, Vector3(ROOM_X1, 0, cz), d, -90.0)
	_wall(root, Vector3(cx, 0, ROOM_Z1), w, 0.0)
	_wall(root, Vector3(cx, 0, ROOM_Z0), w, 180.0)
	# finestre a sinistra (citta' di notte)
	for z in [-0.9, -3.6]:
		var zz: float = z
		_window(root, Vector3(ROOM_X0 + 0.04, 1.75, zz))
	# quadri e applique a destra
	_picture(root, Vector3(ROOM_X1 - 0.04, 1.85, -1.3))
	for z in [-0.2, -2.6]:
		var zz: float = z
		_sconce(root, info, Vector3(ROOM_X1 - 0.06, 1.95, zz), quality)
	_bar(root, info)
	# lampadario sopra il nostro tavolo e sopra gli altri
	_chandelier(root, info, Vector3(0.0, 2.55, TABLE_Z - 0.1), quality >= 1, 1.0)
	_chandelier(root, info, Vector3(-1.7, 2.6, -3.3), false, 0.8)
	_chandelier(root, info, Vector3(1.6, 2.6, -3.6), false, 0.8)
	# il nostro tavolo
	_our_table(root, info, quality)
	_chair(root, Vector3(0, 0, GIULIA_Z - 0.06), 0.0)
	# gli altri clienti
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var tables := [Vector3(-1.75, 0, -2.6), Vector3(1.85, 0, -2.4), Vector3(-1.5, 0, -4.7), Vector3(1.2, 0, -4.9), Vector3(2.3, 0, -0.4)]
	for i in tables.size():
		var tp: Vector3 = tables[i]
		_other_table(root, info, tp, rng, i)
	return info


static func _wall(root: Node3D, c: Vector3, length: float, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees.y = rot_y
	root.add_child(n)
	# la parete guarda verso +Z locale (dentro la sala)
	Forme.mi(n, Forme.box(length, 1.05, 0.05), M["legno_scuro"], Vector3(0, 0.525, 0.0))
	Forme.mi(n, Forme.box(length, 0.06, 0.09), M["legno_scuro"], Vector3(0, 1.06, 0.02))
	Forme.mi(n, Forme.box(length, 0.1, 0.07), M["legno_scuro"], Vector3(0, 0.05, 0.02))
	for i in int(length / 0.9):
		var x := -length * 0.5 + 0.45 + float(i) * 0.9
		Forme.mi(n, Forme.box(0.6, 0.62, 0.02), M["legno_scuro"], Vector3(x, 0.55, 0.03))
	Forme.mi(n, Forme.box(length, CEIL - 1.05, 0.04), M["parati"], Vector3(0, 1.05 + (CEIL - 1.05) * 0.5, -0.01))
	Forme.mi(n, Forme.box(length, 0.14, 0.1), M["legno_scuro"], Vector3(0, CEIL - 0.07, 0.03), Vector3.ZERO, Vector3.ONE, false)


static func _window(root: Node3D, c: Vector3) -> void:
	var w := 1.2
	var h := 1.5
	Forme.mi(root, Forme.quad(w, h), M["notte"], c + Vector3(0.01, 0, 0), Vector3(0, 90, 0), Vector3.ONE, false)
	var f := 0.08
	Forme.mi(root, Forme.box(0.12, f, w + 2 * f), M["legno_scuro"], c + Vector3(0, h * 0.5 + f * 0.5, 0))
	Forme.mi(root, Forme.box(0.18, f, w + 2 * f + 0.08), M["legno_scuro"], c + Vector3(0.03, -h * 0.5 - f * 0.5, 0))
	Forme.mi(root, Forme.box(0.12, h, f), M["legno_scuro"], c + Vector3(0, 0, w * 0.5 + f * 0.5))
	Forme.mi(root, Forme.box(0.12, h, f), M["legno_scuro"], c + Vector3(0, 0, -w * 0.5 - f * 0.5))
	Forme.mi(root, Forme.box(0.06, h, 0.04), M["legno_scuro"], c)
	Forme.mi(root, Forme.box(0.06, 0.04, w), M["legno_scuro"], c + Vector3(0, h * 0.15, 0))
	# tende di velluto ai lati
	for s in [-1.0, 1.0]:
		var sd: float = s
		var prof := Forme.pts([[0.0, 0.0], [0.16, 0.0], [0.15, 0.4], [0.12, 1.2], [0.11, 2.2], [0.1, 2.4], [0.0, 2.41]])
		Forme.mi(root, Forme.lathe("tenda", prof, 24, 0.0, 0.12, 9), M["velluto"], Vector3(c.x + 0.12, 0.0, c.z + sd * (w * 0.5 + 0.22)), Vector3.ZERO, Vector3(0.45, 1.0, 1.0))


static func _picture(root: Node3D, c: Vector3) -> void:
	Forme.mi(root, Forme.box(0.05, 0.86, 0.66), M["oro_bordo"], c)
	Forme.mi(root, Forme.quad(0.5, 0.69), M["quadro"], c - Vector3(0.03, 0, 0), Vector3(0, -90, 0), Vector3.ONE, false)


static func _sconce(root: Node3D, info: Dictionary, c: Vector3, quality: int) -> void:
	Forme.mi(root, Forme.box(0.04, 0.22, 0.1), M["ottone"], c)
	for s in [-1.0, 1.0]:
		var sd: float = s
		var p := c + Vector3(-0.12, 0.08, sd * 0.1)
		Forme.mi(root, Forme.cyl(0.006, 0.006, 0.16), M["ottone"], c + Vector3(-0.07, 0.03, sd * 0.06), Vector3(sd * 35.0, 0, 50))
		Forme.mi(root, Forme.cyl(0.012, 0.014, 0.07), M["cera"], p)
		Forme.mi(root, Forme.sphere(0.014, 10), M["lampadina"], p + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.8, 1.6, 0.8), false)
	var l := OmniLight3D.new()
	l.position = c + Vector3(-0.25, 0.1, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.7, 0.42), "light_energy": 0.7, "omni_range": 2.6, "shadow_enabled": false, "light_volumetric_fog_energy": 0.4})
	root.add_child(l)
	(info["fiamme"] as Array).append([l, 0.7])


static func _bar(root: Node3D, info: Dictionary) -> void:
	# bancone sulla parete di fondo, a destra
	var bx := 1.6
	var bz := ROOM_Z1 + 0.55
	Forme.mi(root, Forme.box(2.6, 1.05, 0.6), M["legno_scuro"], Vector3(bx, 0.525, bz))
	Forme.mi(root, Forme.box(2.7, 0.05, 0.7), M["ottone"], Vector3(bx, 1.075, bz))
	Forme.mi(root, Forme.box(2.6, 0.04, 0.04), M["luce_bar"], Vector3(bx, 0.12, bz + 0.31), Vector3.ZERO, Vector3.ONE, false)
	# specchio e mensole con bottiglie retroilluminate
	Forme.mi(root, Forme.box(2.6, 1.4, 0.02), M["specchio"], Vector3(bx, 1.9, ROOM_Z1 + 0.04))
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var cols := [Color(0.1, 0.35, 0.12, 0.85), Color(0.5, 0.25, 0.05, 0.8), Color(0.75, 0.75, 0.8, 0.55), Color(0.35, 0.04, 0.08, 0.85), Color(0.85, 0.6, 0.15, 0.75)]
	var mats: Array = []
	for i in cols.size():
		mats.append(Forme.mat("bott_bar%d" % i, "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": cols[i], "roughness": 0.05, "metallic_specular": 0.9}))
	for row in 3:
		var y := 1.35 + float(row) * 0.42
		Forme.mi(root, Forme.box(2.5, 0.03, 0.22), M["legno_scuro"], Vector3(bx, y, ROOM_Z1 + 0.13))
		Forme.mi(root, Forme.box(2.5, 0.015, 0.02), M["luce_bar"], Vector3(bx, y - 0.025, ROOM_Z1 + 0.22), Vector3.ZERO, Vector3.ONE, false)
		var x := bx - 1.15
		while x < bx + 1.15:
			var sc := rng.randf_range(0.8, 1.2)
			Forme.mi(root, Forme.lathe("bottiglia", Forme.pts([[0.0, 0.0], [0.04, 0.0], [0.042, 0.01], [0.042, 0.15], [0.03, 0.19], [0.014, 0.21], [0.013, 0.25], [0.016, 0.255], [0.0, 0.256]]), 16),
				mats[rng.randi() % mats.size()], Vector3(x, y + 0.015, ROOM_Z1 + 0.13), Vector3.ZERO, Vector3(sc, sc * rng.randf_range(0.9, 1.25), sc), false)
			x += rng.randf_range(0.09, 0.14)
	var l := OmniLight3D.new()
	l.position = Vector3(bx, 2.0, ROOM_Z1 + 0.8)
	Forme.put(l, {"light_color": Color(1.0, 0.66, 0.38), "light_energy": 1.2, "omni_range": 3.5, "shadow_enabled": false, "light_volumetric_fog_energy": 0.8})
	root.add_child(l)


static func _chandelier(root: Node3D, info: Dictionary, c: Vector3, shadows: bool, energy: float) -> void:
	Forme.mi(root, Forme.cyl(0.006, 0.006, CEIL - c.y), M["ottone"], Vector3(c.x, c.y + (CEIL - c.y) * 0.5, c.z), Vector3.ZERO, Vector3.ONE, false)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.27
	ring.outer_radius = 0.295
	ring.rings = 40
	ring.ring_segments = 8
	Forme.mi(root, ring, M["ottone"], c, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.sphere(0.06, 14), M["ottone"], c + Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1.4, 1), false)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var p := c + Vector3(cos(a) * 0.28, 0.0, sin(a) * 0.28)
		Forme.mi(root, Forme.cyl(0.016, 0.022, 0.03), M["ottone"], p + Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.cyl(0.01, 0.01, 0.07), M["cera"], p + Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.sphere(0.012, 10), M["lampadina"], p + Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.8, 1.7, 0.8), false)
	var l := OmniLight3D.new()
	l.position = c + Vector3(0, 0.05, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.72, 0.45), "light_energy": 1.1 * energy, "omni_range": 4.5, "omni_attenuation": 1.3,
		"shadow_enabled": shadows, "shadow_blur": 2.0, "light_size": 0.3, "light_volumetric_fog_energy": 0.5})
	root.add_child(l)


static func _candle(root: Node3D, info: Dictionary, base: Vector3, h: float, light: bool, shadows: bool) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.035, 0.0], [0.036, 0.008], [0.012, 0.025], [0.009, 0.09], [0.022, 0.12], [0.02, 0.135], [0.012, 0.137], [0.0, 0.137]])
	Forme.mi(root, Forme.lathe("candeliere", prof, 24), M["ottone"], base)
	Forme.mi(root, Forme.cyl(0.0105, 0.0105, h), M["cera"], base + Vector3(0, 0.135 + h * 0.5, 0))
	var top := base + Vector3(0, 0.135 + h, 0)
	var fl := Forme.mi(root, Forme.sphere(0.008, 8), M["fiamma"], top + Vector3(0, 0.016, 0), Vector3.ZERO, Vector3(0.75, 2.1, 0.75), false)
	if light:
		var l := OmniLight3D.new()
		l.position = top + Vector3(0, 0.04, 0)
		Forme.put(l, {"light_color": Color(1.0, 0.62, 0.3), "light_energy": 0.9, "omni_range": 2.2, "omni_attenuation": 1.6,
			"shadow_enabled": shadows, "shadow_blur": 1.5, "light_size": 0.03, "light_volumetric_fog_energy": 0.0})
		root.add_child(l)
		(info["fiamme"] as Array).append([l, 0.9, fl])


# near_drop: quanto scende la tovaglia sul lato +Z (il nostro lato e' corto, per non tagliare le gambe)
static func _cloth(root: Node3D, c: Vector3, half: float, drop: float, near_drop: float = -1.0) -> void:
	Forme.mi(root, Forme.box(half * 2.0 + 0.04, 0.004, half * 2.0 + 0.04), M["lino"], c + Vector3(0, -0.002, 0))
	for s in [-1.0, 1.0]:
		var sd: float = s
		var dz := drop if sd < 0.0 or near_drop < 0.0 else near_drop
		Forme.mi(root, Forme.box(half * 2.0 + 0.04, dz, 0.004), M["lino"], c + Vector3(0, -dz * 0.5, sd * (half + 0.02)))
		Forme.mi(root, Forme.box(0.004, drop, half * 2.0 + 0.04), M["lino"], c + Vector3(sd * (half + 0.02), -drop * 0.5, 0))


static func _plate(root: Node3D, c: Vector3, food: bool) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.09, 0.007], [0.14, 0.018], [0.145, 0.022], [0.139, 0.022], [0.09, 0.012], [0.0, 0.01]])
	Forme.mi(root, Forme.lathe("piatto_grande", prof, 40), M["porcellana"], c)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.1405
	rim.outer_radius = 0.1435
	rim.rings = 48
	rim.ring_segments = 4
	Forme.mi(root, rim, M["oro_bordo"], c + Vector3(0, 0.021, 0), Vector3.ZERO, Vector3.ONE, false)
	if food:
		# nido di spaghetti al pomodoro con una foglia di basilico
		var nest := Forme.pts([[0.0, 0.0], [0.06, 0.0], [0.062, 0.012], [0.05, 0.03], [0.025, 0.042], [0.0, 0.045]])
		Forme.mi(root, Forme.lathe("spaghetti", nest, 40, 0.0, 0.08, 23), M["pasta"], c + Vector3(0, 0.01, 0))
		var sauce := Forme.pts([[0.0, 0.0], [0.035, 0.0], [0.03, 0.01], [0.0, 0.014]])
		Forme.mi(root, Forme.lathe("sugo", sauce, 24, 0.0, 0.12, 7), M["sugo"], c + Vector3(0.005, 0.045, 0.004))
		Forme.mi(root, Forme.sphere(1.0, 10), M["basilico"], c + Vector3(0.012, 0.06, -0.006), Vector3(0, 30, 10), Vector3(0.016, 0.003, 0.01))
	# posate ai lati
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.box(0.012, 0.004, 0.19), M["acciaio"], c + Vector3(sd * 0.18, 0.003, 0))


static func _rose(root: Node3D, base: Vector3) -> void:
	var vase := Forme.pts([[0.0, 0.0], [0.028, 0.0], [0.03, 0.01], [0.026, 0.06], [0.012, 0.13], [0.01, 0.17], [0.014, 0.18], [0.011, 0.18], [0.008, 0.17], [0.0, 0.17]])
	Forme.mi(root, Forme.lathe("vasetto", vase, 24), M["vetro"], base, Vector3.ZERO, Vector3.ONE, false)
	var stem_top := base + Vector3(0.006, 0.31, 0.0)
	Forme.mi(root, Forme.cyl(0.0025, 0.003, 0.3), M["foglia"], base + Vector3(0.003, 0.15, 0.0), Vector3(0, 0, -1.2))
	# corolla: petali (sfere schiacciate) a spirale
	for i in 9:
		var a := float(i) * 2.4
		var r := 0.004 + float(i) * 0.0019
		var h := 0.012 - float(i) * 0.0008
		Forme.mi(root, Forme.sphere(1.0, 10), M["rosa"], stem_top + Vector3(cos(a) * r, h, sin(a) * r), Vector3(0, -rad_to_deg(a), 18.0 + float(i) * 5.0), Vector3(0.012 + float(i) * 0.0012, 0.016, 0.006))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.sphere(1.0, 8), M["foglia"], base + Vector3(0.004 + sd * 0.018, 0.22, 0.0), Vector3(0, 0, sd * 50.0), Vector3(0.02, 0.003, 0.011))


static func _bottle(root: Node3D, base: Vector3) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.037, 0.0], [0.039, 0.01], [0.039, 0.19], [0.03, 0.23], [0.014, 0.26], [0.013, 0.31], [0.016, 0.315], [0.0, 0.316]])
	Forme.mi(root, Forme.lathe("bottiglia_vino", prof, 24), M["bottiglia"], base)
	Forme.mi(root, Forme.cyl(0.0395, 0.0395, 0.08, 24), M["etichetta"], base + Vector3(0, 0.1, 0))
	Forme.mi(root, Forme.cyl(0.0145, 0.0145, 0.05, 16), M["oro_bordo"], base + Vector3(0, 0.29, 0))


static func _our_table(root: Node3D, info: Dictionary, quality: int) -> void:
	var c := Vector3(0, CLOTH_Y, TABLE_Z)
	Forme.mi(root, Forme.box(TABLE_HALF * 2.0, 0.03, TABLE_HALF * 2.0), M["legno_scuro"], Vector3(0, TABLE_Y - 0.015, TABLE_Z))
	_cloth(root, c, TABLE_HALF, 0.42, 0.1)
	# due coperti
	_plate(root, Vector3(0, CLOTH_Y, TABLE_Z + 0.21), true)
	_plate(root, Vector3(0, CLOTH_Y, GIULIA_Z + 0.62), true)
	# il mio calice
	var g := Forme.mi(root, Forme.lathe("calice_giulia", Forme.pts([[0.0, 0.0], [0.036, 0.0], [0.037, 0.003], [0.006, 0.008], [0.004, 0.1], [0.026, 0.12], [0.042, 0.165], [0.039, 0.215], [0.037, 0.215], [0.039, 0.165], [0.024, 0.122], [0.0, 0.11]]), 24),
		M["vetro"], Vector3(0.22, CLOTH_Y, TABLE_Z + 0.24), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.lathe("vino_giulia", Forme.pts([[0.0, 0.111], [0.023, 0.123], [0.035, 0.15], [0.0, 0.15]]), 20), M["vino"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	_bottle(root, Vector3(-0.3, CLOTH_Y, TABLE_Z + 0.12))
	_rose(root, Vector3(-0.12, CLOTH_Y, TABLE_Z + 0.08))
	# due candele alte al centro: illuminano il viso di lei dal basso
	_candle(root, info, Vector3(0.2, CLOTH_Y, TABLE_Z + 0.04), 0.2, true, quality >= 1)
	_candle(root, info, Vector3(0.28, CLOTH_Y, TABLE_Z - 0.04), 0.13, true, false)
	# tovagliolo piegato sul mio lato
	Forme.mi(root, Forme.box(0.1, 0.02, 0.17), M["lino"], Vector3(-0.24, CLOTH_Y + 0.01, TABLE_Z + 0.24), Vector3(0, 8, 0))


static func _chair(root: Node3D, pos: Vector3, rot_y: float) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation_degrees.y = rot_y
	root.add_child(ch)
	var wd: Material = M["legno_scuro"]
	Forme.mi(ch, Forme.box(0.48, 0.08, 0.46), M["velluto"], Vector3(0, 0.47, 0.02))
	for lx in [-0.21, 0.21]:
		var x: float = lx
		Forme.mi(ch, Forme.cyl(0.018, 0.022, 0.44), wd, Vector3(x, 0.22, 0.21))
		Forme.mi(ch, Forme.box(0.04, 1.02, 0.04), wd, Vector3(x, 0.52, -0.2), Vector3(-6, 0, 0))
	# schienale imbottito con la cima arrotondata
	Forme.mi(ch, Forme.box(0.4, 0.46, 0.05), M["velluto"], Vector3(0, 0.78, -0.215), Vector3(-6, 0, 0))
	Forme.mi(ch, Forme.cyl(0.03, 0.03, 0.46, 16), wd, Vector3(0, 1.03, -0.24), Vector3(0, 0, 90))


static func _other_table(root: Node3D, info: Dictionary, p: Vector3, rng: RandomNumberGenerator, idx: int) -> void:
	var c := Vector3(p.x, CLOTH_Y, p.z)
	Forme.mi(root, Forme.box(0.7, 0.03, 0.7), M["legno_scuro"], Vector3(p.x, TABLE_Y - 0.015, p.z))
	_cloth(root, c, 0.35, 0.4)
	_candle(root, info, c + Vector3(0.0, 0, 0.0), 0.12, idx < 2, false)
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.lathe("piatto_grande", Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.09, 0.007], [0.14, 0.018], [0.145, 0.022], [0.139, 0.022], [0.09, 0.012], [0.0, 0.01]]), 40), M["porcellana"], c + Vector3(sd * 0.16, 0, 0))
		var head := _diner(root, Vector3(p.x + sd * 0.62, 0, p.z), -sd * 90.0, rng, (idx + int(s > 0.0)) % 2 == 0)
		(info["teste"] as Array).append(head)


# Cliente seduto, visto da lontano (sfocato): busto, testa, capelli, braccia sul tavolo.
static func _diner(root: Node3D, pos: Vector3, rot_y: float, rng: RandomNumberGenerator, woman: bool) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	root.add_child(n)
	var cloth_col: Color = [Color(0.08, 0.08, 0.1), Color(0.35, 0.05, 0.08), Color(0.1, 0.18, 0.3), Color(0.55, 0.5, 0.45), Color(0.05, 0.2, 0.15)][rng.randi() % 5]
	var cloth := Forme.mat("abito_%d" % int(cloth_col.r * 100.0 + cloth_col.g * 10.0 + cloth_col.b * 1000.0), "", {"albedo_color": cloth_col, "roughness": 0.7, "rim_enabled": true, "rim": 0.3})
	var skin := Forme.mat("pelle_clienti", "pelle_umana", {"rim_enabled": true, "rim": 0.3})
	var hair_col: Color = [Color(0.08, 0.05, 0.03), Color(0.3, 0.18, 0.08), Color(0.6, 0.45, 0.25), Color(0.3, 0.3, 0.3)][rng.randi() % 4]
	var hair := Forme.mat("capelli_%d" % int(hair_col.r * 100.0), "", {"albedo_color": hair_col, "roughness": 0.5})
	_chair(n, Vector3(0, 0, -0.05), 0.0)
	Forme.mi(n, Forme.capsule(0.16, 0.62), cloth, Vector3(0, 0.88, 0.0), Vector3(8, 0, 0), Vector3(1.0, 1.0, 0.7))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(n, Forme.capsule(0.045, 0.42), cloth, Vector3(sd * 0.17, 0.93, 0.15), Vector3(-60, 0, sd * -10.0))
	var head := Node3D.new()
	head.position = Vector3(0, 1.3, 0.04)
	n.add_child(head)
	Forme.mi(head, Forme.sphere(0.1, 18), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.82, 1.08, 0.92))
	Forme.mi(head, Forme.sphere(0.1, 18), hair, Vector3(0, 0.03, -0.02), Vector3.ZERO, Vector3(0.88, 0.95 if not woman else 1.0, 0.95))
	if woman:
		Forme.mi(head, Forme.capsule(0.09, 0.3), hair, Vector3(0, -0.08, -0.04), Vector3.ZERO, Vector3(1.0, 1.0, 0.6))
	head.set_meta("fase", rng.randf_range(0.0, TAU))
	return head
