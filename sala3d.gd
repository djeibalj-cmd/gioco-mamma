extends RefCounted
# Il ristorante elegante del livello 2 ("Amore Mio"): sala con carta da parati damascata,
# boiserie in noce con cornici, soffitto a travi, parquet a spina ungherese, finestre sulla
# citta' (con vetri), bancone del bar con bottiglie retroilluminate, piante, altri tavoli con
# coppie (sfocate dalla profondita' di campo) e il NOSTRO tavolo per due: tovaglia di lino che
# cade con le pieghe, candele, rosa, bottiglia, piatti, posate, pane e bicchieri.
#
#   var info := Sala.build(self, QUALITY)
#   info["fiamme"]: luci delle candele da far tremolare, info["teste"]: teste dei clienti da animare
#
# Coordinate: il giocatore e' seduto con gli occhi in (0, 1.22, 0) e guarda verso -Z.

const Forme := preload("res://forme.gd")
const Pub := preload("res://pub_asset.gd")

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

# luci (ribilanciate: niente zone bruciate su tovaglia e viso)
const CANDLE_E := 0.1
const CHANDELIER_E := 0.85

static var M := {}


static func materials() -> void:
	if not M.is_empty():
		return
	M["pavimento"] = Forme.mat("pav_ristorante2", "pavimento2", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6)})
	M["parati"] = Forme.mat("carta_parati", "carta_parati", {"uv1_triplanar": true, "uv1_scale": Vector3(1.1, 1.1, 1.1)})
	M["legno_scuro"] = Forme.mat("noce_sala", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2)})
	M["soffitto"] = Forme.mat("soffitto_sala", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.86, 0.74, 0.62)})
	M["lino"] = Forme.mat("lino", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(1.6, 1.6, 1.6), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["velluto"] = Forme.mat("velluto_sala", "velluto", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "albedo_color": Color(0.5, 0.07, 0.11), "rim_enabled": true, "rim": 0.6, "rim_tint": 0.8})
	M["ottone"] = Forme.mat("ottone", "", {"albedo_color": Color(0.78, 0.6, 0.32), "metallic": 1.0, "roughness": 0.3})
	M["porcellana"] = Forme.mat("porcellana", "", {"albedo_color": Color(0.82, 0.81, 0.78), "roughness": 0.12, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["oro_bordo"] = Forme.mat("oro_bordo", "", {"albedo_color": Color(0.85, 0.66, 0.3), "metallic": 1.0, "roughness": 0.25})
	M["vetro"] = Forme.mat("vetro", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.85, 0.92, 0.95, 0.16), "roughness": 0.04, "metallic_specular": 0.9, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["acqua"] = Forme.mat("acqua", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.8, 0.9, 0.95, 0.1), "roughness": 0.02, "metallic_specular": 1.0})
	M["vino"] = Forme.mat("vino", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.35, 0.02, 0.05, 0.85), "roughness": 0.05})
	M["bottiglia"] = Forme.mat("bottiglia_scura", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.12, 0.05, 0.05, 0.9), "roughness": 0.06, "metallic_specular": 0.9})
	M["etichetta"] = Forme.mat("etichetta", "", {"albedo_color": Color(0.9, 0.85, 0.72), "roughness": 0.7})
	# la cera lascia passare un po' della luce della fiamma: senza questo, sotto la fiamma sembrava nera
	M["cera"] = Forme.mat("cera_bianca", "cera", {"albedo_color": Color(0.8, 0.76, 0.68), "roughness": 0.5, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.6,
		"uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "normal_scale": 0.4,
		"emission_enabled": true, "emission": Color(1.0, 0.72, 0.45), "emission_energy_multiplier": 0.06})
	M["fiamma"] = Forme.mat("fiamma", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.75, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.6, 0.2), "emission_energy_multiplier": 3.0})
	M["lampadina"] = Forme.mat("lampadina_candela", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.82, 0.55), "emission_enabled": true, "emission": Color(1.0, 0.72, 0.42), "emission_energy_multiplier": 3.0})
	M["notte_sx"] = Forme.mat("notte_sx", "notte2", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.85, 0.85, 0.85), "uv1_scale": Vector3(0.5, 1, 1)})
	M["notte_dx"] = Forme.mat("notte_dx", "notte2", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.85, 0.85, 0.85), "uv1_scale": Vector3(0.5, 1, 1), "uv1_offset": Vector3(0.5, 0, 0)})
	M["vetro_finestra"] = Forme.mat("vetro_finestra", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.7, 0.75, 0.8, 0.07), "roughness": 0.12, "metallic_specular": 0.4})
	M["rosa"] = Forme.mat("rosa", "", {"albedo_color": Color(0.62, 0.03, 0.08), "roughness": 0.55, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.5, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["foglia"] = Forme.mat("foglia", "", {"albedo_color": Color(0.12, 0.3, 0.1), "roughness": 0.5, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["foglia_pianta"] = Forme.mat("foglia_pianta", "", {"albedo_color": Color(0.1, 0.24, 0.08), "roughness": 0.35, "cull_mode": BaseMaterial3D.CULL_DISABLED, "rim_enabled": true, "rim": 0.3})
	M["terracotta"] = Forme.mat("terracotta", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(0.75, 0.42, 0.28)})
	M["terra"] = Forme.mat("terra", "", {"albedo_color": Color(0.08, 0.05, 0.03), "roughness": 1.0})
	M["pasta"] = Forme.mat("pasta", "", {"albedo_color": Color(0.93, 0.78, 0.45), "roughness": 0.35})
	M["sugo"] = Forme.mat("sugo", "", {"albedo_color": Color(0.62, 0.1, 0.04), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["basilico"] = Forme.mat("basilico", "", {"albedo_color": Color(0.1, 0.4, 0.08), "roughness": 0.4})
	M["acciaio"] = Forme.mat("posate", "", {"albedo_color": Color(0.85, 0.85, 0.87), "metallic": 1.0, "roughness": 0.16})
	M["manico"] = Forme.mat("manico_posate", "", {"albedo_color": Color(0.12, 0.07, 0.05), "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.5})
	M["pane"] = Forme.mat("pane_sala", "pane", {"uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)})
	M["grissino"] = Forme.mat("grissino", "pane", {"uv1_triplanar": true, "uv1_scale": Vector3(10, 10, 10), "albedo_color": Color(1.1, 1.0, 0.85)})
	M["vimini"] = Forme.mat("vimini", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "albedo_color": Color(1.0, 0.8, 0.55)})
	M["specchio"] = Forme.mat("specchio", "", {"albedo_color": Color(0.42, 0.37, 0.32), "metallic": 1.0, "roughness": 0.32})   # specchio antico: non troppo lucido
	M["luce_bar"] = Forme.mat("luce_bar", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.7, 0.4), "emission_enabled": true, "emission": Color(1.0, 0.6, 0.3), "emission_energy_multiplier": 0.9})
	M["quadro"] = Forme.mat("quadro_ristorante", "quadro_ristorante", {})
	M["pelle"] = Forme.mat("pelle_clienti", "pelle_umana", {"rim_enabled": true, "rim": 0.3, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.3})
	M["camicia"] = Forme.mat("camicia_clienti", "camicia", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)})
	# texture CC0 vere (Poly Haven, vedi CREDITI_ASSET.md): se mancano resta la versione di prima
	_sostituisci("pavimento", Pub.mat_ph("herringbone_parquet", {"uv1_triplanar": true, "uv1_scale": Vector3(0.55, 0.55, 0.55), "albedo_color": Color(0.85, 0.72, 0.6)}, Pub.CC0))
	_sostituisci("velluto", Pub.mat_ph("velour_velvet", {"uv1_triplanar": true, "uv1_scale": Vector3(2.5, 2.5, 2.5), "albedo_color": Color(0.5, 0.35, 0.32),
		"rim_enabled": true, "rim": 0.6, "rim_tint": 0.8}, Pub.CC0))


static func _sostituisci(k: String, m: Material) -> void:
	if m != null:
		M[k] = m


# ------------------------------------------------------------ costruzione della sala

static func build(root: Node3D, quality: int) -> Dictionary:
	materials()
	var info := {"fiamme": [], "teste": []}
	var w := ROOM_X1 - ROOM_X0
	var d := ROOM_Z0 - ROOM_Z1
	var cx := (ROOM_X0 + ROOM_X1) * 0.5
	var cz := (ROOM_Z0 + ROOM_Z1) * 0.5
	Forme.mi(root, Forme.plane(w, d), M["pavimento"], Vector3(cx, 0, cz))
	# soffitto in intonaco con travi di noce
	Forme.mi(root, Forme.plane(w, d), M["soffitto"], Vector3(cx, CEIL, cz), Vector3(180, 0, 0), Vector3.ONE, false)
	for i in 5:
		Forme.mi(root, Forme.box(w, 0.24, 0.18), M["legno_scuro"], Vector3(cx, CEIL - 0.12, ROOM_Z1 + 0.8 + float(i) * 1.8), Vector3.ZERO, Vector3.ONE, false)
	for x in [ROOM_X0 + 0.9, cx, ROOM_X1 - 0.9]:
		var xx: float = x
		Forme.mi(root, Forme.box(0.12, 0.12, d), M["legno_scuro"], Vector3(xx, CEIL - 0.06, cz), Vector3.ZERO, Vector3.ONE, false)
	# pareti: boiserie in basso, carta da parati sopra, cornici
	_wall(root, Vector3(ROOM_X0, 0, cz), d, 90.0)
	_wall(root, Vector3(ROOM_X1, 0, cz), d, -90.0)
	_wall(root, Vector3(cx, 0, ROOM_Z1), w, 0.0)
	_wall(root, Vector3(cx, 0, ROOM_Z0), w, 180.0)
	# finestre a sinistra (citta' di notte): ognuna mostra un pezzo diverso del panorama
	_window(root, Vector3(ROOM_X0 + 0.04, 1.75, -0.9), M["notte_dx"])
	_window(root, Vector3(ROOM_X0 + 0.04, 1.75, -3.6), M["notte_sx"])
	# quadro e applique a destra
	_picture(root, Vector3(ROOM_X1 - 0.04, 1.85, -1.3))
	for z in [-0.2, -2.6]:
		var zz: float = z
		_sconce(root, info, Vector3(ROOM_X1 - 0.06, 1.95, zz))
	_bar(root, info)
	# piante negli angoli in fondo
	_plant(root, Vector3(ROOM_X0 + 0.45, 0, ROOM_Z1 + 0.45), 1.0, 7)
	_plant(root, Vector3(ROOM_X1 - 0.4, 0, -4.0), 0.85, 11)
	# lampadario sopra il nostro tavolo e sopra gli altri
	_chandelier(root, Vector3(0.0, 2.55, TABLE_Z - 0.1), quality >= 1, 1.0)
	_chandelier(root, Vector3(-1.7, 2.6, -3.3), false, 0.8)
	_chandelier(root, Vector3(1.6, 2.6, -3.6), false, 0.8)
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
	# riflessi realistici su vetri, metalli e porcellana (calcolati una volta sola)
	if quality >= 1:
		var probe := ReflectionProbe.new()
		probe.position = Vector3(cx, CEIL * 0.5, cz)
		probe.size = Vector3(w, CEIL, d)
		probe.box_projection = true
		probe.interior = true
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		root.add_child(probe)
	return info


static func _wall(root: Node3D, c: Vector3, length: float, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees.y = rot_y
	root.add_child(n)
	var wd: Material = M["legno_scuro"]
	# la parete guarda verso +Z locale (dentro la sala)
	Forme.mi(n, Forme.box(length, 1.05, 0.05), wd, Vector3(0, 0.525, 0.0))
	Forme.mi(n, Forme.box(length, 0.06, 0.09), wd, Vector3(0, 1.06, 0.02))          # cimasa
	Forme.mi(n, Forme.box(length, 0.025, 0.1), wd, Vector3(0, 1.02, 0.025))
	Forme.mi(n, Forme.box(length, 0.12, 0.07), wd, Vector3(0, 0.06, 0.02))          # battiscopa
	# pannelli della boiserie con la loro cornice
	for i in int(length / 0.9):
		var x := -length * 0.5 + 0.45 + float(i) * 0.9
		Forme.mi(n, Forme.box(0.6, 0.62, 0.02), wd, Vector3(x, 0.57, 0.03), Vector3.ZERO, Vector3.ONE, false)
		for s in [-1.0, 1.0]:
			var sd: float = s
			Forme.mi(n, Forme.box(0.7, 0.035, 0.04), wd, Vector3(x, 0.57 + sd * 0.33, 0.035), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(n, Forme.box(0.035, 0.7, 0.04), wd, Vector3(x + sd * 0.33, 0.57, 0.035), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.box(length, CEIL - 1.05, 0.04), M["parati"], Vector3(0, 1.05 + (CEIL - 1.05) * 0.5, -0.01))
	# cornice a soffitto (due gradini)
	Forme.mi(n, Forme.box(length, 0.16, 0.08), wd, Vector3(0, CEIL - 0.08, 0.03), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.box(length, 0.05, 0.13), wd, Vector3(0, CEIL - 0.18, 0.05), Vector3.ZERO, Vector3.ONE, false)


static func _window(root: Node3D, c: Vector3, view: Material) -> void:
	var w := 1.2
	var h := 1.5
	Forme.mi(root, Forme.quad(w, h), view, c + Vector3(0.01, 0, 0), Vector3(0, 90, 0), Vector3.ONE, false)
	Forme.mi(root, Forme.quad(w, h), M["vetro_finestra"], c + Vector3(0.05, 0, 0), Vector3(0, 90, 0), Vector3.ONE, false)
	var f := 0.08
	var wd: Material = M["legno_scuro"]
	Forme.mi(root, Forme.box(0.12, f, w + 2 * f), wd, c + Vector3(0, h * 0.5 + f * 0.5, 0))
	Forme.mi(root, Forme.box(0.22, 0.05, w + 2 * f + 0.12), wd, c + Vector3(0.05, -h * 0.5 - 0.025, 0))     # davanzale
	Forme.mi(root, Forme.box(0.12, h, f), wd, c + Vector3(0, 0, w * 0.5 + f * 0.5))
	Forme.mi(root, Forme.box(0.12, h, f), wd, c + Vector3(0, 0, -w * 0.5 - f * 0.5))
	Forme.mi(root, Forme.box(0.07, h, 0.04), wd, c + Vector3(0.02, 0, 0))
	Forme.mi(root, Forme.box(0.07, 0.04, w), wd, c + Vector3(0.02, h * 0.15, 0))
	# tende di velluto ai lati, con il bastone in ottone
	for s in [-1.0, 1.0]:
		var sd: float = s
		var prof := Forme.pts([[0.0, 0.0], [0.17, 0.0], [0.15, 0.4], [0.12, 1.2], [0.11, 2.2], [0.1, 2.4], [0.0, 2.41]])
		Forme.mi(root, Forme.lathe("tenda", prof, 24, 0.0, 0.14, 9), M["velluto"], Vector3(c.x + 0.12, 0.0, c.z + sd * (w * 0.5 + 0.22)), Vector3.ZERO, Vector3(0.45, 1.0, 1.0))
	Forme.mi(root, Forme.cyl(0.015, 0.015, w + 0.9), M["ottone"], Vector3(c.x + 0.14, 2.43, c.z), Vector3(90, 0, 0))


static func _picture(root: Node3D, c: Vector3) -> void:
	Forme.mi(root, Forme.box(0.05, 0.86, 0.66), M["oro_bordo"], c)
	Forme.mi(root, Forme.box(0.06, 0.78, 0.58), M["legno_scuro"], c - Vector3(0.006, 0, 0))
	Forme.mi(root, Forme.quad(0.5, 0.69), M["quadro"], c - Vector3(0.037, 0, 0), Vector3(0, -90, 0), Vector3.ONE, false)
	# lampada da quadro in ottone sopra la cornice
	Forme.mi(root, Forme.cyl(0.02, 0.02, 0.34), M["ottone"], c + Vector3(-0.09, 0.5, 0), Vector3(90, 0, 0), Vector3.ONE, false)
	var l := SpotLight3D.new()
	l.position = c + Vector3(-0.14, 0.5, 0)
	l.rotation_degrees = Vector3(-90, 0, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.8, 0.6), "light_energy": 0.8, "spot_range": 1.2, "spot_angle": 38.0, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	root.add_child(l)


static func _sconce(root: Node3D, info: Dictionary, c: Vector3) -> void:
	Forme.mi(root, Forme.box(0.04, 0.22, 0.1), M["ottone"], c)
	for s in [-1.0, 1.0]:
		var sd: float = s
		var p := c + Vector3(-0.12, 0.08, sd * 0.1)
		Forme.mi(root, Forme.cyl(0.006, 0.006, 0.16), M["ottone"], c + Vector3(-0.07, 0.03, sd * 0.06), Vector3(sd * 35.0, 0, 50))
		Forme.mi(root, Forme.cyl(0.012, 0.014, 0.07), M["cera"], p)
		Forme.mi(root, Forme.sphere(0.014, 10), M["lampadina"], p + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.8, 1.6, 0.8), false)
	var l := OmniLight3D.new()
	l.position = c + Vector3(-0.25, 0.1, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.7, 0.42), "light_energy": 0.6, "omni_range": 2.6, "shadow_enabled": false, "light_volumetric_fog_energy": 0.12})
	root.add_child(l)
	(info["fiamme"] as Array).append([l, 0.6])


static func _bar(root: Node3D, info: Dictionary) -> void:
	# bancone sulla parete di fondo, a destra
	var bx := 1.6
	var bz := ROOM_Z1 + 0.55
	Forme.mi(root, Forme.box(2.6, 1.05, 0.6), M["legno_scuro"], Vector3(bx, 0.525, bz))
	for i in 6:
		Forme.mi(root, Forme.box(0.36, 0.8, 0.02), M["legno_scuro"], Vector3(bx - 1.05 + float(i) * 0.42, 0.55, bz + 0.31), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(2.7, 0.05, 0.7), M["ottone"], Vector3(bx, 1.075, bz))
	Forme.mi(root, Forme.cyl(0.018, 0.018, 2.6), M["ottone"], Vector3(bx, 0.16, bz + 0.38), Vector3(0, 0, 90))   # poggiapiedi
	Forme.mi(root, Forme.box(2.6, 0.04, 0.04), M["luce_bar"], Vector3(bx, 0.07, bz + 0.31), Vector3.ZERO, Vector3.ONE, false)
	# specchio e mensole con bottiglie retroilluminate
	Forme.mi(root, Forme.box(2.6, 1.4, 0.02), M["specchio"], Vector3(bx, 1.9, ROOM_Z1 + 0.04))
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var cols := [Color(0.1, 0.35, 0.12, 0.85), Color(0.5, 0.25, 0.05, 0.8), Color(0.75, 0.75, 0.8, 0.55), Color(0.35, 0.04, 0.08, 0.85), Color(0.85, 0.6, 0.15, 0.75)]
	var mats: Array = []
	for i in cols.size():
		# riflessi contenuti: con la sfocatura ogni riflesso diventava una pallina bianca
		mats.append(Forme.mat("bott_bar%d" % i, "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": cols[i], "roughness": 0.14, "metallic_specular": 0.4}))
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
	# calici capovolti sul bancone
	for i in 5:
		var g := Forme.mi(root, _wine_glass_mesh(), M["vetro"], Vector3(bx + 0.5 + float(i) * 0.12, 1.1 + 0.22, bz + 0.1), Vector3(180, 0, 0), Vector3.ONE, false)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.position = Vector3(bx, 2.0, ROOM_Z1 + 0.8)
	# riflesso basso: nello specchio diventava un punto accecante che la sfocatura allargava in un disco bianco
	Forme.put(l, {"light_color": Color(1.0, 0.66, 0.38), "light_energy": 0.6, "light_specular": 0.15, "omni_range": 3.5, "shadow_enabled": false, "light_volumetric_fog_energy": 0.15})
	root.add_child(l)


static func _chandelier(root: Node3D, c: Vector3, shadows: bool, energy: float) -> void:
	Forme.mi(root, Forme.cyl(0.006, 0.006, CEIL - c.y), M["ottone"], Vector3(c.x, c.y + (CEIL - c.y) * 0.5, c.z), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.06, 0.09, 0.03), M["ottone"], Vector3(c.x, CEIL - 0.015, c.z), Vector3.ZERO, Vector3.ONE, false)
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
		# bracci curvi verso il centro
		Forme.mi(root, Forme.cyl(0.005, 0.005, 0.27), M["ottone"], c + Vector3(cos(a) * 0.14, -0.03, sin(a) * 0.14), Vector3(0, -rad_to_deg(a), 90 - 12), Vector3.ONE, false)
	var l := OmniLight3D.new()
	l.position = c + Vector3(0, 0.05, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.72, 0.45), "light_energy": CHANDELIER_E * energy, "omni_range": 4.5, "omni_attenuation": 1.3,
		"shadow_enabled": shadows, "shadow_blur": 2.0, "light_size": 0.3, "light_volumetric_fog_energy": 0.2})
	root.add_child(l)


static func _candle(root: Node3D, info: Dictionary, base: Vector3, h: float, light: bool, shadows: bool) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.035, 0.0], [0.036, 0.008], [0.012, 0.025], [0.009, 0.09], [0.022, 0.12], [0.02, 0.135], [0.012, 0.137], [0.0, 0.137]])
	Forme.mi(root, Forme.lathe("candeliere", prof, 24), M["ottone"], base)
	Forme.mi(root, Forme.cyl(0.0105, 0.0105, h), M["cera"], base + Vector3(0, 0.135 + h * 0.5, 0))
	var top := base + Vector3(0, 0.135 + h, 0)
	Forme.mi(root, Forme.cyl(0.0008, 0.0008, 0.008, 6), M["manico"], top + Vector3(0, 0.003, 0), Vector3.ZERO, Vector3.ONE, false)   # stoppino
	var fl := Forme.mi(root, Forme.sphere(0.008, 8), M["fiamma"], top + Vector3(0, 0.016, 0), Vector3.ZERO, Vector3(0.75, 2.1, 0.75), false)
	if light:
		var l := OmniLight3D.new()
		l.position = top + Vector3(0, 0.04, 0)
		Forme.put(l, {"light_color": Color(1.0, 0.62, 0.3), "light_energy": CANDLE_E, "omni_range": 1.7, "omni_attenuation": 1.3,
			"shadow_enabled": shadows, "shadow_blur": 1.5, "light_size": 0.03, "light_volumetric_fog_energy": 0.0})
		root.add_child(l)
		(info["fiamme"] as Array).append([l, CANDLE_E, fl])


# ------------------------------------------------------------ tovaglia che cade con le pieghe

static var _cloth_cache := {}


# Tovaglia: piano con gli angoli arrotondati e bordo che scende, con pieghe che si aprono verso
# il basso e angoli che cadono un po' di piu'. near_drop: lato +Z piu' corto (il nostro lato,
# per non coprirmi le gambe). Stesso verso dei triangoli del tornio di forme.gd.
static func _cloth_mesh(half: float, drop: float, near_drop: float, seed_v: int) -> ArrayMesh:
	var key := "%.3f_%.3f_%.3f_%d" % [half, drop, near_drop, seed_v]
	if _cloth_cache.has(key):
		return _cloth_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var ph1 := rng.randf() * TAU
	var ph2 := rng.randf() * TAU
	var segs := 192
	var rings := 12
	var over := half + 0.02           # quanto sporge oltre il bordo del tavolo
	var grid: Array = []
	for k in rings + 1:
		var row: Array = []
		var tt := 1.0 - float(k) / float(rings)      # 0 = bordo in alto, 1 = orlo in basso
		for s in segs + 1:
			var a := TAU * float(s) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			var r := over / pow(pow(absf(ca), 10.0) + pow(absf(sa), 10.0), 0.1)
			var corner := pow(absf(sin(2.0 * a)), 6.0)
			var dd := drop * (1.0 + 0.16 * corner)
			if near_drop >= 0.0:
				dd = lerpf(dd, near_drop, clampf((sa - 0.5) / 0.4, 0.0, 1.0))
			var fold := (sin(a * 28.0 + ph1) * 0.65 + sin(a * 11.0 + ph2) * 0.35) * 0.011 * pow(tt, 1.4) * (0.35 + corner)
			var bulge := 0.006 * sin(clampf(tt * 6.0, 0.0, 1.0) * PI * 0.5)     # il lino gira morbido sul bordo
			var rr := r + bulge + fold
			row.append(Vector3(ca * rr, -dd * tt, sa * rr))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var per := over * 8.0
	for s in segs:
		var u0 := float(s) / float(segs) * per / 0.5
		var u1 := float(s + 1) / float(segs) * per / 0.5
		for k in rings:
			var p00: Vector3 = grid[k][s]
			var p10: Vector3 = grid[k][s + 1]
			var p01: Vector3 = grid[k + 1][s]
			var p11: Vector3 = grid[k + 1][s + 1]
			var v0 := -p00.y / 0.5
			var v1 := -p01.y / 0.5
			_cv(st, p11, Vector2(u1, v1))
			_cv(st, p01, Vector2(u0, v1))
			_cv(st, p00, Vector2(u0, v0))
			_cv(st, p11, Vector2(u1, v1))
			_cv(st, p00, Vector2(u0, v0))
			_cv(st, p10, Vector2(u1, v0))
		# piano superiore (ventaglio dal centro)
		var e0: Vector3 = grid[rings][s]
		var e1: Vector3 = grid[rings][s + 1]
		_cv(st, Vector3.ZERO, Vector2(0.5, 0.5))
		_cv(st, e0, Vector2(0.5 + e0.x, 0.5 + e0.z))
		_cv(st, e1, Vector2(0.5 + e1.x, 0.5 + e1.z))
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	_cloth_cache[key] = mesh
	return mesh


static func _cv(st: SurfaceTool, p: Vector3, uv: Vector2) -> void:
	st.set_uv(uv)
	st.add_vertex(p)


static func _cloth(root: Node3D, c: Vector3, half: float, drop: float, near_drop: float = -1.0, seed_v: int = 1) -> void:
	Forme.mi(root, _cloth_mesh(half, drop, near_drop, seed_v), M["lino"], c + Vector3(0, -0.001, 0))


# ------------------------------------------------------------ oggetti sulla tavola

static func _plate(root: Node3D, c: Vector3, food: bool) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.09, 0.007], [0.14, 0.018], [0.145, 0.022], [0.139, 0.022], [0.09, 0.012], [0.0, 0.01]])
	Forme.mi(root, Forme.lathe("piatto_grande", prof, 48), M["porcellana"], c)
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


# Forchetta a sinistra e coltello a destra del piatto. facing = 1 per il mio posto, -1 per quello di fronte.
static func _cutlery(root: Node3D, c: Vector3, facing: float) -> void:
	var g := Node3D.new()
	g.position = c + Vector3(0, 0.0015, 0)
	g.rotation_degrees.y = 0.0 if facing > 0.0 else 180.0
	root.add_child(g)
	# forchetta (rebbi verso il centro del tavolo, cioe' -Z locale)
	var fx := -0.185
	Forme.mi(g, Forme.box(0.013, 0.004, 0.1), M["acciaio"], Vector3(fx, 0.001, 0.045), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.box(0.008, 0.003, 0.04), M["acciaio"], Vector3(fx, 0.001, -0.025), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.box(0.024, 0.003, 0.016), M["acciaio"], Vector3(fx, 0.0015, -0.05), Vector3.ZERO, Vector3.ONE, false)
	for i in 4:
		Forme.mi(g, Forme.box(0.0035, 0.0025, 0.04), M["acciaio"], Vector3(fx - 0.0095 + float(i) * 0.0063, 0.002, -0.077), Vector3(-6, 0, 0), Vector3.ONE, false)
	# coltello (manico scuro, lama con il filo verso il piatto)
	var kx := 0.185
	Forme.mi(g, Forme.box(0.014, 0.008, 0.095), M["manico"], Vector3(kx, 0.003, 0.05), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.box(0.004, 0.009, 0.006), M["acciaio"], Vector3(kx, 0.003, 0.0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.box(0.017, 0.0015, 0.11), M["acciaio"], Vector3(kx - 0.002, 0.001, -0.058), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.cyl(0.0001, 0.0085, 0.02, 8), M["acciaio"], Vector3(kx - 0.0025, 0.001, -0.119), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.18), false)
	# cucchiaino da dolce sopra il piatto
	Forme.mi(g, Forme.box(0.12, 0.003, 0.008), M["acciaio"], Vector3(0.0, 0.001, -0.18), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(g, Forme.sphere(1.0, 12), M["acciaio"], Vector3(0.075, 0.003, -0.18), Vector3.ZERO, Vector3(0.022, 0.004, 0.015), false)


static func _wine_glass_mesh() -> ArrayMesh:
	return Forme.lathe("calice_giulia", Forme.pts([[0.0, 0.0], [0.036, 0.0], [0.037, 0.003], [0.006, 0.008], [0.004, 0.1], [0.026, 0.12], [0.042, 0.165], [0.039, 0.215], [0.037, 0.215], [0.039, 0.165], [0.024, 0.122], [0.0, 0.11]]), 24)


static func _wine_glass(root: Node3D, p: Vector3, full: bool) -> void:
	var g := Forme.mi(root, _wine_glass_mesh(), M["vetro"], p, Vector3.ZERO, Vector3.ONE, false)
	if full:
		Forme.mi(g, Forme.lathe("vino_giulia", Forme.pts([[0.0, 0.111], [0.023, 0.123], [0.035, 0.15], [0.0, 0.15]]), 20), M["vino"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)


static func _water_glass(root: Node3D, p: Vector3) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.03, 0.0], [0.032, 0.006], [0.036, 0.1], [0.034, 0.1], [0.03, 0.008], [0.0, 0.008]])
	Forme.mi(root, Forme.lathe("bicchiere_acqua", prof, 28), M["vetro"], p, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.lathe("acqua_bicchiere", Forme.pts([[0.0, 0.009], [0.031, 0.009], [0.0335, 0.07], [0.0, 0.07]]), 24), M["acqua"], p, Vector3.ZERO, Vector3.ONE, false)


static func _bread_basket(root: Node3D, p: Vector3, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var prof := Forme.pts([[0.0, 0.0], [0.07, 0.0], [0.09, 0.03], [0.1, 0.055], [0.094, 0.056], [0.084, 0.03], [0.066, 0.006], [0.0, 0.006]])
	Forme.mi(root, Forme.lathe("cestino_pane", prof, 36, 0.0, 0.025, 18), M["vimini"], p)
	Forme.mi(root, Forme.box(0.15, 0.003, 0.15), M["lino"], p + Vector3(0, 0.03, 0), Vector3(8, 25, -6), Vector3.ONE, false)
	for i in 3:
		var a := float(i) * 2.1 + rng.randf() * 0.5
		Forme.mi(root, Forme.sphere(1.0, 14), M["pane"], p + Vector3(cos(a) * 0.035, 0.045, sin(a) * 0.035), Vector3(rng.randf_range(-15, 15), rng.randf() * 180, 0), Vector3(0.034, 0.024, 0.026))
	for i in 4:
		var a := float(i) * 1.6 + 0.4
		Forme.mi(root, Forme.cyl(0.0045, 0.0045, 0.2, 8), M["grissino"], p + Vector3(cos(a) * 0.02, 0.1, sin(a) * 0.02), Vector3(cos(a) * 14.0, 0, sin(a) * 14.0))


static func _rose(root: Node3D, base: Vector3) -> void:
	var vase := Forme.pts([[0.0, 0.0], [0.028, 0.0], [0.03, 0.01], [0.026, 0.06], [0.012, 0.13], [0.01, 0.17], [0.014, 0.18], [0.011, 0.18], [0.008, 0.17], [0.0, 0.17]])
	Forme.mi(root, Forme.lathe("vasetto", vase, 24), M["vetro"], base, Vector3.ZERO, Vector3.ONE, false)
	var stem_top := base + Vector3(0.006, 0.31, 0.0)
	Forme.mi(root, Forme.cyl(0.0025, 0.003, 0.3), M["foglia"], base + Vector3(0.003, 0.15, 0.0), Vector3(0, 0, -1.2))
	# corolla: petali (sfere schiacciate) a spirale
	for i in 13:
		var a := float(i) * 2.4
		var r := 0.003 + float(i) * 0.0016
		var h := 0.013 - float(i) * 0.0007
		Forme.mi(root, Forme.sphere(1.0, 10), M["rosa"], stem_top + Vector3(cos(a) * r, h, sin(a) * r), Vector3(0, -rad_to_deg(a), 16.0 + float(i) * 4.5), Vector3(0.011 + float(i) * 0.001, 0.016, 0.0055))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.sphere(1.0, 8), M["foglia"], base + Vector3(0.004 + sd * 0.018, 0.22, 0.0), Vector3(0, 0, sd * 50.0), Vector3(0.02, 0.003, 0.011))


static func _bottle(root: Node3D, base: Vector3) -> void:
	var vini := Pub.modello("wine_bottles_01")
	if vini != null:
		# una sola bottiglia del gruppo, scelta dalla posizione (sempre la stessa)
		var keep := int(absf(base.x * 7.0 + base.z * 13.0)) % vini.get_child_count()
		for i in vini.get_child_count():
			var c := vini.get_child(i) as Node3D
			if i == keep:
				c.position = Vector3(0, c.position.y, 0)
			else:
				c.queue_free()
		vini.position = base
		root.add_child(vini)
		return
	var prof := Forme.pts([[0.0, 0.0], [0.037, 0.0], [0.039, 0.01], [0.039, 0.19], [0.03, 0.23], [0.014, 0.26], [0.013, 0.31], [0.016, 0.315], [0.0, 0.316]])
	Forme.mi(root, Forme.lathe("bottiglia_vino", prof, 24), M["bottiglia"], base)
	Forme.mi(root, Forme.cyl(0.0395, 0.0395, 0.08, 24), M["etichetta"], base + Vector3(0, 0.1, 0))
	Forme.mi(root, Forme.cyl(0.0145, 0.0145, 0.05, 16), M["oro_bordo"], base + Vector3(0, 0.29, 0))


static func _our_table(root: Node3D, info: Dictionary, quality: int) -> void:
	var c := Vector3(0, CLOTH_Y, TABLE_Z)
	Forme.mi(root, Forme.box(TABLE_HALF * 2.0, 0.03, TABLE_HALF * 2.0), M["legno_scuro"], Vector3(0, TABLE_Y - 0.015, TABLE_Z))
	_cloth(root, c, TABLE_HALF, 0.42, 0.06, 3)
	# due coperti
	_plate(root, Vector3(0, CLOTH_Y, TABLE_Z + 0.21), true)
	_plate(root, Vector3(0, CLOTH_Y, GIULIA_Z + 0.62), true)
	_cutlery(root, Vector3(0, CLOTH_Y, TABLE_Z + 0.21), 1.0)
	_cutlery(root, Vector3(0, CLOTH_Y, GIULIA_Z + 0.62), -1.0)
	# il mio calice e i bicchieri d'acqua
	_wine_glass(root, Vector3(0.22, CLOTH_Y, TABLE_Z + 0.24), true)
	_water_glass(root, Vector3(0.3, CLOTH_Y, TABLE_Z + 0.14))
	_water_glass(root, Vector3(0.26, CLOTH_Y, TABLE_Z - 0.2))
	_bottle(root, Vector3(-0.3, CLOTH_Y, TABLE_Z + 0.12))
	_rose(root, Vector3(-0.12, CLOTH_Y, TABLE_Z + 0.08))
	_bread_basket(root, Vector3(-0.27, CLOTH_Y, TABLE_Z - 0.06), 5)
	# due candele alte al centro: illuminano il viso di lei dal basso
	_candle(root, info, Vector3(0.2, CLOTH_Y, TABLE_Z + 0.04), 0.2, true, quality >= 1)
	_candle(root, info, Vector3(0.28, CLOTH_Y, TABLE_Z - 0.04), 0.13, true, false)


static func _chair(root: Node3D, pos: Vector3, rot_y: float) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation_degrees.y = rot_y
	root.add_child(ch)
	var wd: Material = M["legno_scuro"]
	# seduta imbottita con il bordo arrotondato davanti
	Forme.mi(ch, Forme.box(0.46, 0.05, 0.44), wd, Vector3(0, 0.44, 0.02))
	Forme.mi(ch, Forme.box(0.44, 0.06, 0.42), M["velluto"], Vector3(0, 0.49, 0.02))
	Forme.mi(ch, Forme.cyl(0.03, 0.03, 0.44, 16), M["velluto"], Vector3(0, 0.49, 0.23), Vector3(0, 0, 90))
	# gambe anteriori tornite, posteriori dritte che salgono nello schienale
	var leg := Forme.lathe("gamba_sedia", Forme.pts([[0.0, 0.0], [0.016, 0.0], [0.018, 0.04], [0.014, 0.12], [0.02, 0.2], [0.024, 0.24], [0.018, 0.3], [0.02, 0.41], [0.0, 0.415]]), 14)
	for lx in [-0.2, 0.2]:
		var x: float = lx
		Forme.mi(ch, leg, wd, Vector3(x, 0, 0.2))
		Forme.mi(ch, Forme.box(0.036, 1.02, 0.036), wd, Vector3(x, 0.52, -0.19), Vector3(-6, 0, 0))
	Forme.mi(ch, Forme.box(0.4, 0.02, 0.02), wd, Vector3(0, 0.15, 0.0))
	# schienale imbottito con cornice di legno e cimasa arrotondata
	Forme.mi(ch, Forme.box(0.36, 0.42, 0.05), M["velluto"], Vector3(0, 0.79, -0.215), Vector3(-6, 0, 0))
	Forme.mi(ch, Forme.box(0.4, 0.03, 0.045), wd, Vector3(0, 0.565, -0.19), Vector3(-6, 0, 0))
	Forme.mi(ch, Forme.cyl(0.026, 0.026, 0.46, 16), wd, Vector3(0, 1.03, -0.24), Vector3(0, 0, 90))


static func _other_table(root: Node3D, info: Dictionary, p: Vector3, rng: RandomNumberGenerator, idx: int) -> void:
	var c := Vector3(p.x, CLOTH_Y, p.z)
	Forme.mi(root, Forme.box(0.7, 0.03, 0.7), M["legno_scuro"], Vector3(p.x, TABLE_Y - 0.015, p.z))
	_cloth(root, c, 0.35, 0.42, -1.0, 10 + idx)
	_candle(root, info, c, 0.12, idx < 2, false)
	if idx % 2 == 0:
		_bottle(root, c + Vector3(0.05, 0, -0.18))
	else:
		_bread_basket(root, c + Vector3(-0.02, 0, -0.18), 20 + idx)
	for s in [-1.0, 1.0]:
		var sd: float = s
		var pc := c + Vector3(sd * 0.16, 0, 0)
		Forme.mi(root, Forme.lathe("piatto_grande", Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.09, 0.007], [0.14, 0.018], [0.145, 0.022], [0.139, 0.022], [0.09, 0.012], [0.0, 0.01]]), 48), M["porcellana"], pc)
		_wine_glass(root, c + Vector3(sd * 0.2, 0, 0.17 * sd), rng.randf() < 0.7)
		var holds := rng.randf() < 0.35
		var head := _diner(root, Vector3(p.x + sd * 0.62, 0, p.z), -sd * 90.0, rng, (idx + int(s > 0.0)) % 2 == 0, holds)
		(info["teste"] as Array).append(head)


static func _plant(root: Node3D, p: Vector3, size: float, seed_v: int) -> void:
	var vera := Pub.modello_alto("potted_plant_01" if seed_v % 2 == 1 and size >= 1.0 else "potted_plant_02", 1.55 * size)
	if vera != null:
		vera.position = p
		vera.rotation.y = float(seed_v) * 0.9
		root.add_child(vera)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var pot := Forme.pts([[0.0, 0.0], [0.15, 0.0], [0.17, 0.05], [0.2, 0.4], [0.22, 0.42], [0.22, 0.45], [0.19, 0.45], [0.18, 0.42], [0.0, 0.42]])
	Forme.mi(root, Forme.lathe("vaso_pianta", pot, 32), M["terracotta"], p, Vector3.ZERO, Vector3(size, size, size))
	Forme.mi(root, Forme.cyl(0.18 * size, 0.18 * size, 0.01), M["terra"], p + Vector3(0, 0.425 * size, 0))
	var top := p + Vector3(0, 0.42 * size, 0)
	for b in 3:
		var lean := Vector3(rng.randf_range(-0.15, 0.15), 1.0, rng.randf_range(-0.15, 0.15)).normalized()
		var length := rng.randf_range(0.9, 1.4) * size
		Forme.mi(root, Forme.cyl(0.012, 0.02, length, 8), M["legno_scuro"], top + lean * length * 0.5, Vector3(rad_to_deg(asin(lean.z)), 0, -rad_to_deg(asin(lean.x))))
		# chioma: foglie ovali sparse attorno alla parte alta del ramo
		for i in 50:
			var tt := rng.randf_range(0.35, 1.05)
			var cpos := top + lean * length * tt
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.6), rng.randf_range(-1, 1)).normalized()
			var lp := cpos + dir * rng.randf_range(0.05, 0.28) * size * (1.2 - tt * 0.5)
			var lf := Forme.mi(root, Forme.sphere(1.0, 8), M["foglia_pianta"], lp, Vector3(rng.randf_range(-50, 50), rng.randf() * 360.0, rng.randf_range(-50, 50)), Vector3(0.05, 0.004, 0.026) * size, false)
			lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Cliente seduto, visto da lontano (sfocato): busto sagomato, collo, testa con naso e orecchie,
# capelli (corti o lunghi), braccia appoggiate al tavolo; qualcuno tiene il calice in mano.
static func _diner(root: Node3D, pos: Vector3, rot_y: float, rng: RandomNumberGenerator, woman: bool, holds_glass: bool) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	root.add_child(n)
	var dress_cols := [Color(0.35, 0.05, 0.08), Color(0.08, 0.12, 0.25), Color(0.05, 0.05, 0.06), Color(0.45, 0.32, 0.12), Color(0.1, 0.25, 0.2)]
	var suit_cols := [Color(0.06, 0.06, 0.08), Color(0.12, 0.13, 0.17), Color(0.2, 0.17, 0.14)]
	var cloth_col: Color = dress_cols[rng.randi() % dress_cols.size()] if woman else suit_cols[rng.randi() % suit_cols.size()]
	var cloth := Forme.mat("abito_%d" % int(cloth_col.r * 100.0 + cloth_col.g * 10.0 + cloth_col.b * 1000.0), "velluto",
		{"albedo_color": cloth_col, "uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5), "normal_scale": 0.4, "rim_enabled": true, "rim": 0.35})
	var skin: Material = M["pelle"]
	var hair_cols := [Color(0.07, 0.045, 0.03), Color(0.25, 0.15, 0.07), Color(0.55, 0.42, 0.24), Color(0.35, 0.34, 0.33), Color(0.15, 0.08, 0.05)]
	var hair_col: Color = hair_cols[rng.randi() % hair_cols.size()]
	var hair := Forme.mat("capelli_cl_%d" % int(hair_col.r * 100.0), "capelli", {"albedo_color": hair_col * 3.0, "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "metallic_specular": 0.25, "rim_enabled": true, "rim": 0.3})
	var legs := cloth if woman else Forme.mat("pantaloni_cl", "", {"albedo_color": Color(0.08, 0.08, 0.1), "roughness": 0.7})
	_chair(n, Vector3(0, 0, -0.05), 0.0)
	# gambe
	for s in [-1.0, 1.0]:
		var sd: float = s
		_limb(n, Vector3(sd * 0.09, 0.53, 0.0), Vector3(sd * 0.1, 0.55, 0.38), 0.065, legs)
		_limb(n, Vector3(sd * 0.1, 0.55, 0.38), Vector3(sd * 0.1, 0.06, 0.42), 0.045, legs if not woman else skin)
	# busto (leggermente in avanti verso il tavolo)
	var torso := Node3D.new()
	torso.position = Vector3(0, 0.5, 0.0)
	torso.rotation_degrees.x = 7.0
	n.add_child(torso)
	var prof := Forme.pts([[0.0, 0.0], [0.15, 0.0], [0.152, 0.12], [0.15, 0.24], [0.175, 0.36], [0.18, 0.41], [0.15, 0.45], [0.06, 0.47], [0.0, 0.472]])
	if woman:
		prof = Forme.pts([[0.0, 0.0], [0.16, 0.0], [0.14, 0.12], [0.125, 0.22], [0.15, 0.33], [0.155, 0.4], [0.125, 0.44], [0.05, 0.46], [0.0, 0.462]])
	Forme.mi(torso, Forme.lathe("busto_cliente_%s" % ("d" if woman else "u"), prof, 28), cloth, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.62))
	if not woman:
		Forme.mi(torso, Forme.box(0.09, 0.16, 0.02), M["camicia"], Vector3(0, 0.37, 0.085), Vector3(-8, 0, 0))     # colletto e camicia
	else:
		Forme.mi(torso, Forme.sphere(1.0, 14), skin, Vector3(0, 0.43, 0.035), Vector3.ZERO, Vector3(0.1, 0.05, 0.05))   # scollatura
	Forme.mi(torso, Forme.cyl(0.042, 0.048, 0.12), skin, Vector3(0, 0.5, 0.0))
	var head := Node3D.new()
	head.position = Vector3(0, 0.64, 0.02)
	torso.add_child(head)
	Forme.mi(head, Forme.sphere(1.0, 20), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.078, 0.1, 0.09))
	Forme.mi(head, Forme.sphere(1.0, 10), skin, Vector3(0, -0.01, 0.088), Vector3(-15, 0, 0), Vector3(0.014, 0.022, 0.02))        # naso
	Forme.mi(head, Forme.sphere(1.0, 12), skin, Vector3(0, -0.06, 0.05), Vector3.ZERO, Vector3(0.05, 0.035, 0.045))              # mento e mascella
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(head, Forme.sphere(1.0, 8), skin, Vector3(sd * 0.077, -0.005, 0.0), Vector3.ZERO, Vector3(0.012, 0.026, 0.018))  # orecchie
		Forme.mi(head, Forme.sphere(1.0, 8), M["manico"], Vector3(sd * 0.03, 0.012, 0.079), Vector3.ZERO, Vector3(0.011, 0.006, 0.006))  # occhi in ombra
	Forme.mi(head, Forme.sphere(1.0, 18), hair, Vector3(0, 0.025, -0.012), Vector3(-10, 0, 0), Vector3(0.085, 0.085, 0.092))
	if woman:
		if rng.randf() < 0.5:
			Forme.mi(head, Forme.capsule(0.08, 0.3), hair, Vector3(0, -0.07, -0.045), Vector3(8, 0, 0), Vector3(1.05, 1.0, 0.55))   # capelli lunghi
		else:
			Forme.mi(head, Forme.sphere(1.0, 14), hair, Vector3(0, 0.06, -0.08), Vector3.ZERO, Vector3(0.045, 0.045, 0.045))     # chignon
	# braccia appoggiate al tavolo (in coordinate del cliente)
	var arm_m := skin if woman else cloth
	for s in [-1.0, 1.0]:
		var sd: float = s
		var sh := Vector3(sd * 0.16, 0.93, 0.03)
		var elbow := Vector3(sd * 0.2, 0.8, 0.2)
		var hand := Vector3(sd * 0.11, 0.8, 0.4)
		if holds_glass and sd > 0.0:
			elbow = Vector3(0.2, 0.84, 0.16)
			hand = Vector3(0.13, 1.0, 0.3)
		_limb(n, sh, elbow, 0.042, cloth)
		_limb(n, elbow, hand, 0.034, arm_m)
		Forme.mi(n, Forme.sphere(1.0, 12), skin, hand + Vector3(0, -0.005, 0.03), Vector3(0, 0, 0), Vector3(0.035, 0.018, 0.05))
		if holds_glass and sd > 0.0:
			var gl := Forme.mi(n, _wine_glass_mesh(), M["vetro"], hand + Vector3(0, -0.08, 0.04), Vector3(-15, 0, 0), Vector3.ONE, false)
			Forme.mi(gl, Forme.lathe("vino_giulia", Forme.pts([[0.0, 0.111], [0.023, 0.123], [0.035, 0.15], [0.0, 0.15]]), 20), M["vino"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	head.set_meta("fase", rng.randf_range(0.0, TAU))
	return head


static func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := Forme.mi(parent, Forme.capsule(r, a.distance_to(b) + r * 2.0), mat)
	var y := (b - a).normalized()
	var ref := Vector3.BACK if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
