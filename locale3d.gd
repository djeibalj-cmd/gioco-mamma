extends RefCounted
# Il ristorante/pub in 3D, costruito a "moduli" lunghi L metri che si ripetono:
# il cameriere cammina nel corridoio centrale e i moduli superati vengono
# spostati in fondo, cosi' la sala sembra infinita.
#
# Coordinate di un modulo: x = larghezza (muri a +/-HALF_W), y = altezza, z da 0 a -L.

const Forme := preload("res://forme.gd")
const Pub := preload("res://pub_asset.gd")   # modelli e texture CC0 (assets/pub, vedi CREDITI_ASSET.md)

const L := 4.8
const HALF_W := 2.7
const CEIL := 3.2
const TABLE_X := 1.75

static var M := {}


# ------------------------------------------------------------ materiali della sala

static func materials() -> void:
	if not M.is_empty():
		return
	M["pavimento"] = Forme.mat("pavimento", "pavimento", {"uv1_scale": Vector3(HALF_W * 2.0 / 1.2, L / 1.2, 1.0)})
	M["legno"] = Forme.mat("legno", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(1.6, 1.6, 1.6)})
	M["legno_scuro"] = Forme.mat("legno_scuro", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(1.3, 1.3, 1.3), "albedo_color": Color(0.5, 0.42, 0.38)})
	M["intonaco"] = Forme.mat("intonaco", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.9, 0.9, 0.9)})
	M["soffitto"] = Forme.mat("soffitto", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.45, 0.38, 0.32)})
	M["mattoni"] = Forme.mat("mattoni", "mattoni", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0)})
	M["pelle"] = Forme.mat("pelle", "pelle", {"uv1_triplanar": true, "uv1_scale": Vector3(1.6, 1.6, 1.6), "clearcoat_enabled": true, "clearcoat": 0.3, "clearcoat_roughness": 0.4})
	M["tovaglia"] = Forme.mat("tovaglia", "tovaglia", {"cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["porcellana"] = Forme.mat("porcellana", "", {"albedo_color": Color(0.93, 0.92, 0.89), "roughness": 0.12, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["vetro"] = Forme.mat("vetro", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.85, 0.92, 0.95, 0.16), "roughness": 0.04, "metallic_specular": 0.9, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["vino"] = Forme.mat("vino", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.35, 0.02, 0.05, 0.85), "roughness": 0.05})
	M["bottiglia"] = Forme.mat("bottiglia", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.1, 0.28, 0.14, 0.82), "roughness": 0.06, "metallic_specular": 0.9})
	M["cera"] = Forme.mat("cera", "", {"albedo_color": Color(0.95, 0.91, 0.82), "roughness": 0.5, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.5})
	M["fiamma"] = Forme.mat("fiamma", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.75, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.6, 0.2), "emission_energy_multiplier": 4.0})
	M["ferro"] = Forme.mat("ferro", "", {"albedo_color": Color(0.12, 0.12, 0.12), "metallic": 0.8, "roughness": 0.45})
	M["ottone"] = Forme.mat("ottone", "", {"albedo_color": Color(0.78, 0.6, 0.32), "metallic": 1.0, "roughness": 0.3})
	M["paralume"] = Forme.mat("paralume", "", {"albedo_color": Color(0.07, 0.2, 0.14), "metallic": 0.4, "roughness": 0.3, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["lampadina"] = Forme.mat("lampadina", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.85, 0.6), "emission_enabled": true, "emission": Color(1.0, 0.78, 0.5), "emission_energy_multiplier": 6.0})
	M["notte"] = Forme.mat("notte", "notte", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.9, 0.9, 0.9)})
	M["lavagna"] = Forme.mat("lavagna", "lavagna", {"roughness": 0.85})
	M["tovagliolo"] = Forme.mat("tovagliolo", "", {"albedo_color": Color(0.95, 0.94, 0.9), "roughness": 0.9})
	for i in 3:
		M["quadro%d" % (i + 1)] = Forme.mat("quadro%d" % (i + 1), "quadro%d" % (i + 1), {"roughness": 0.6})
	# --- texture vere CC0 (se mancano resta il materiale fatto a mano qui sopra)
	_sostituisci("pavimento", Pub.mat_ph("old_wood_floor", {"uv1_scale": Vector3(HALF_W * 2.0 / 2.0, L / 2.0, 1.0), "albedo_color": Color(1.0, 0.86, 0.72)}))
	_sostituisci("intonaco", Pub.mat_ph("plastered_wall", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(1.0, 0.82, 0.6)}))
	_sostituisci("soffitto", Pub.mat_ph("plastered_wall", {"uv1_triplanar": true, "uv1_scale": Vector3(0.45, 0.45, 0.45), "albedo_color": Color(0.5, 0.4, 0.32)}))
	_sostituisci("mattoni", Pub.mat_ph("red_brick", {"uv1_triplanar": true, "uv1_scale": Vector3(0.55, 0.55, 0.55)}))
	_sostituisci("pelle", Pub.mat_ph("fabric_leather_02", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2), "albedo_color": Color(1.0, 0.42, 0.36),
		"clearcoat_enabled": true, "clearcoat": 0.25, "clearcoat_roughness": 0.45}))
	_sostituisci("tovaglia", Pub.mat_acg("Fabric080", {"uv1_triplanar": true, "uv1_scale": Vector3(2.2, 2.2, 2.2), "cull_mode": BaseMaterial3D.CULL_DISABLED}))


static func _sostituisci(k: String, m: Material) -> void:
	if m != null:
		M[k] = m


# ------------------------------------------------------------ un modulo della sala

static func build_module(k: int) -> Node3D:
	materials()
	var root := Node3D.new()
	root.name = "Modulo%d" % k
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + k * 7919
	var mid := -L * 0.5

	# pavimento e soffitto
	Forme.mi(root, Forme.plane(HALF_W * 2.0, L), M["pavimento"], Vector3(0, 0, mid))
	Forme.mi(root, Forme.plane(HALF_W * 2.0, L), M["soffitto"], Vector3(0, CEIL, mid), Vector3(180, 0, 0), Vector3.ONE, false)
	Forme.mi(root, Forme.box(HALF_W * 2.0, 0.26, 0.3), M["legno_scuro"], Vector3(0, CEIL - 0.13, 0))
	Forme.mi(root, Forme.box(0.22, 0.2, L), M["legno_scuro"], Vector3(-TABLE_X, CEIL - 0.1, mid))
	Forme.mi(root, Forme.box(0.22, 0.2, L), M["legno_scuro"], Vector3(TABLE_X, CEIL - 0.1, mid))

	for side in [-1.0, 1.0]:
		var sx: float = side
		var wx := sx * HALF_W
		# muro: boiserie in legno in basso, intonaco sopra, battiscopa e cornice
		Forme.mi(root, Forme.box(0.06, 1.1, L), M["legno_scuro"], Vector3(wx, 0.55, mid))
		Forme.mi(root, Forme.box(0.06, CEIL - 1.1, L), M["intonaco"], Vector3(wx + sx * 0.02, 1.1 + (CEIL - 1.1) * 0.5, mid))
		Forme.mi(root, Forme.box(0.1, 0.06, L), M["legno"], Vector3(wx - sx * 0.03, 1.12, mid))
		Forme.mi(root, Forme.box(0.08, 0.12, L), M["legno_scuro"], Vector3(wx - sx * 0.03, 0.06, mid))
		# pilastro in mattoni a inizio modulo
		Forme.mi(root, Forme.box(0.36, CEIL, 0.56), M["mattoni"], Vector3(wx - sx * 0.15, CEIL * 0.5, 0))
		# panca imbottita lungo il muro
		var blen := L - 0.62
		Forme.mi(root, Forme.box(0.5, 0.4, blen), M["legno_scuro"], Vector3(wx - sx * 0.28, 0.2, mid))
		Forme.mi(root, Forme.box(0.5, 0.11, blen), M["pelle"], Vector3(wx - sx * 0.28, 0.455, mid))
		Forme.mi(root, Forme.box(0.13, 0.52, blen), M["pelle"], Vector3(wx - sx * 0.1, 0.8, mid), Vector3(0, 0, sx * -6.0))
		# finestra con la citta' di notte
		build_window(root, sx, Vector3(wx - sx * 0.035, 2.05, mid))
		# quadri / lavagna del menu
		for j in 2:
			var qz := -0.95 - float(j) * 2.9
			var which := (k * 2 + j + (1 if sx > 0 else 0)) % 4
			build_picture(root, sx, Vector3(wx - sx * 0.04, 2.0, qz), which)
		# tavoli
		for j in 2:
			var tz := -1.2 - float(j) * 2.4
			build_table(root, Vector3(sx * TABLE_X, 0, tz), sx, (k + j + (1 if sx > 0 else 0)) % 2 == 0, rng)
	return root


static func build_window(root: Node3D, sx: float, c: Vector3) -> void:
	var rot := Vector3(0, -90.0 * sx, 0)
	var w := 1.15
	var h := 1.2
	Forme.mi(root, Forme.quad(w, h), M["notte"], c - Vector3(sx * 0.01, 0, 0), rot, Vector3.ONE, false)
	var f := 0.08
	Forme.mi(root, Forme.box(0.1, f, w + f * 2.0), M["legno_scuro"], c + Vector3(0, h * 0.5 + f * 0.5, 0))
	Forme.mi(root, Forme.box(0.16, f, w + f * 2.0 + 0.06), M["legno_scuro"], c + Vector3(-sx * 0.03, -h * 0.5 - f * 0.5, 0))
	Forme.mi(root, Forme.box(0.1, h, f), M["legno_scuro"], c + Vector3(0, 0, w * 0.5 + f * 0.5))
	Forme.mi(root, Forme.box(0.1, h, f), M["legno_scuro"], c + Vector3(0, 0, -w * 0.5 - f * 0.5))
	Forme.mi(root, Forme.box(0.05, h, 0.035), M["legno_scuro"], c)
	Forme.mi(root, Forme.box(0.05, 0.035, w), M["legno_scuro"], c + Vector3(0, h * 0.12, 0))


static func build_picture(root: Node3D, sx: float, c: Vector3, which: int) -> void:
	var rot := Vector3(0, -90.0 * sx, 0)
	if which == 3:
		Forme.mi(root, Forme.box(0.05, 1.0, 0.78), M["legno_scuro"], c + Vector3(sx * 0.01, 0, 0))
		Forme.mi(root, Forme.quad(0.68, 0.9), M["lavagna"], c - Vector3(sx * 0.02, 0, 0), rot, Vector3.ONE, false)
	else:
		Forme.mi(root, Forme.box(0.04, 0.78, 0.58), M["ottone"], c + Vector3(sx * 0.01, 0, 0))
		Forme.mi(root, Forme.quad(0.5, 0.69), M["quadro%d" % (which + 1)], c - Vector3(sx * 0.015, 0, 0), rot, Vector3.ONE, false)


# ------------------------------------------------------------ tavolo apparecchiato

static func build_table(root: Node3D, pos: Vector3, sx: float, cloth: bool, rng: RandomNumberGenerator) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation_degrees.y = rng.randf_range(0, 360)
	root.add_child(t)
	var top := 0.76
	# tavolo vero (Poly Haven "Round Wooden Table 01": raggio 0.7, alto 1.0) portato a raggio 0.43 e piano a 0.76 m
	var vero := Pub.modello("round_wooden_table_01")
	if vero != null:
		vero.scale = Vector3(0.43 / 0.7, top / 1.004, 0.43 / 0.7)
		t.add_child(vero)
	else:
		Forme.mi(t, Forme.cyl(0.26, 0.3, 0.04), M["ferro"], Vector3(0, 0.02, 0))
		Forme.mi(t, Forme.cyl(0.04, 0.05, 0.7), M["ferro"], Vector3(0, 0.38, 0))
	if cloth:
		if vero == null:
			Forme.mi(t, Forme.cyl(0.43, 0.43, 0.03), M["legno"], Vector3(0, top - 0.015, 0))
		var prof := Forme.pts([[0.47, 0.5], [0.468, 0.56], [0.458, 0.68], [0.445, 0.75], [0.436, 0.768], [0.3, 0.771], [0.0, 0.772]])
		Forme.mi(t, Forme.lathe("tovaglia", prof, 40, 0.32, 0.03, 9), M["tovaglia"], Vector3.ZERO)
		top = 0.772
	elif vero == null:
		Forme.mi(t, Forme.cyl(0.43, 0.43, 0.04), M["legno"], Vector3(0, top - 0.02, 0))
	# apparecchiatura: due coperti, bicchieri, bottiglia con candela
	for s in [-1.0, 1.0]:
		var px: float = s * 0.24
		Forme.mi(t, plate_mesh(), M["porcellana"], Vector3(px, top, 0))
		Forme.mi(t, Forme.box(0.05, 0.012, 0.16), M["tovagliolo"], Vector3(px * 1.0, top + 0.006, -0.17))
		Forme.mi(t, Forme.box(0.012, 0.004, 0.19), M["ottone"], Vector3(px * 1.0 + 0.04 * s, top + 0.014, -0.17), Vector3(0, 4.0, 0))
		var g := Forme.mi(t, glass_mesh(), M["vetro"], Vector3(px * 0.7, top, 0.17), Vector3.ZERO, Vector3.ONE, false)
		if rng.randf() < 0.6:
			Forme.mi(g, wine_mesh(), M["vino"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(t, bottle_mesh(), M["bottiglia"], Vector3(0, top, 0.02))
	# bottiglia di vino vera (Poly Haven "Wine Bottles 01": 4 bottiglie, se ne tiene una a caso)
	var vini := Pub.modello("wine_bottles_01")
	if vini != null:
		var keep := rng.randi() % vini.get_child_count()
		for i in vini.get_child_count():
			var c := vini.get_child(i) as Node3D
			if i == keep:
				c.position = Vector3(0.11, top, -0.07)
			else:
				c.queue_free()
		t.add_child(vini)
	Forme.mi(t, Forme.cyl(0.011, 0.012, 0.09), M["cera"], Vector3(0, top + 0.27, 0.02), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(t, Forme.sphere(0.008, 8), M["fiamma"], Vector3(0, top + 0.327, 0.02), Vector3.ZERO, Vector3(0.8, 1.9, 0.8), false)
	var candle := OmniLight3D.new()
	candle.position = Vector3(0, top + 0.36, 0.02)
	Forme.put(candle, {"light_color": Color(1.0, 0.62, 0.3), "light_energy": 0.35, "omni_range": 1.3, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	t.add_child(candle)
	# sedia lato corridoio, un po' scostata (come se il cliente si fosse appena alzato)
	var chair_pos := pos + Vector3(-sx * rng.randf_range(0.62, 0.75), 0, rng.randf_range(-0.12, 0.12))
	var to_table := (pos - chair_pos)
	var ang := atan2(-to_table.x, -to_table.z) + deg_to_rad(rng.randf_range(-22, 22))
	build_chair(root, chair_pos, ang)
	# lampada a sospensione sopra il tavolo
	build_lamp(root, Vector3(pos.x, 0, pos.z))


static func build_chair(root: Node3D, pos: Vector3, ang: float) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = ang
	root.add_child(ch)
	# sedia vera (Poly Haven "Dining Chair 02": imbottita, alta 0.97 m, schienale verso -z: girata di 180 gradi
	# perche' le sedie fatte a mano avevano lo schienale verso +z)
	var vera := Pub.modello("dining_chair_02")
	if vera != null:
		vera.rotation.y = PI
		ch.add_child(vera)
		return
	var w: Material = M["legno"]
	Forme.mi(ch, Forme.box(0.42, 0.04, 0.42), w, Vector3(0, 0.46, 0))
	for lx in [-0.18, 0.18]:
		Forme.mi(ch, Forme.cyl(0.016, 0.02, 0.45), w, Vector3(lx, 0.225, -0.18))
		Forme.mi(ch, Forme.box(0.036, 0.94, 0.036), w, Vector3(lx, 0.47, 0.19), Vector3(-5, 0, 0))
	for sy in [0.64, 0.76, 0.88]:
		Forme.mi(ch, Forme.box(0.36, 0.055, 0.022), w, Vector3(0, sy, 0.2 + (sy - 0.47) * 0.09))
	Forme.mi(ch, Forme.box(0.34, 0.025, 0.025), w, Vector3(0, 0.16, -0.18))
	Forme.mi(ch, Forme.box(0.025, 0.025, 0.34), w, Vector3(-0.18, 0.16, 0))
	Forme.mi(ch, Forme.box(0.025, 0.025, 0.34), w, Vector3(0.18, 0.16, 0))


static func build_lamp(root: Node3D, pos: Vector3) -> void:
	var y := 1.95
	# lampada vera (Poly Haven "Hanging Industrial Lamp": appesa da y=0 fino a -1.34, catena compresa)
	var vera := Pub.modello("hanging_industrial_lamp")
	if vera != null:
		vera.position = Vector3(pos.x, CEIL, pos.z)
		root.add_child(vera)
		var lv := OmniLight3D.new()
		lv.position = Vector3(pos.x, CEIL - 1.26, pos.z)
		Forme.put(lv, {"light_color": Color(1.0, 0.74, 0.46), "light_energy": 1.6, "omni_range": 3.6, "omni_attenuation": 1.4, "shadow_enabled": false, "light_volumetric_fog_energy": 0.6})
		root.add_child(lv)
		return
	Forme.mi(root, Forme.cyl(0.004, 0.004, CEIL - y), M["ferro"], Vector3(pos.x, y + (CEIL - y) * 0.5, pos.z), Vector3.ZERO, Vector3.ONE, false)
	var prof := Forme.pts([[0.22, 0.0], [0.205, 0.05], [0.16, 0.12], [0.09, 0.17], [0.035, 0.19], [0.0, 0.192]])
	Forme.mi(root, Forme.lathe("paralume", prof, 32), M["paralume"], Vector3(pos.x, y - 0.17, pos.z))
	Forme.mi(root, Forme.sphere(0.045, 12), M["lampadina"], Vector3(pos.x, y - 0.12, pos.z), Vector3.ZERO, Vector3.ONE, false)
	var l := OmniLight3D.new()
	l.position = Vector3(pos.x, y - 0.2, pos.z)
	Forme.put(l, {"light_color": Color(1.0, 0.74, 0.46), "light_energy": 1.6, "omni_range": 3.6, "omni_attenuation": 1.4, "shadow_enabled": false, "light_volumetric_fog_energy": 0.6})
	root.add_child(l)


# ------------------------------------------------------------ oggetti torniti

static func plate_mesh() -> ArrayMesh:
	return Forme.lathe("piatto", Forme.pts([[0.0, 0.0], [0.07, 0.0], [0.08, 0.006], [0.125, 0.016], [0.13, 0.02], [0.124, 0.02], [0.08, 0.011], [0.0, 0.009]]), 36)


static func glass_mesh() -> ArrayMesh:
	return Forme.lathe("calice", Forme.pts([[0.0, 0.0], [0.035, 0.0], [0.036, 0.003], [0.006, 0.008], [0.004, 0.09], [0.025, 0.11], [0.04, 0.15], [0.037, 0.2], [0.035, 0.2], [0.037, 0.15], [0.023, 0.112], [0.0, 0.1]]), 24)


static func wine_mesh() -> ArrayMesh:
	return Forme.lathe("vino", Forme.pts([[0.0, 0.101], [0.022, 0.113], [0.033, 0.135], [0.0, 0.135]]), 20)


static func bottle_mesh() -> ArrayMesh:
	return Forme.lathe("bottiglia", Forme.pts([[0.0, 0.0], [0.04, 0.0], [0.042, 0.01], [0.042, 0.15], [0.03, 0.19], [0.014, 0.21], [0.013, 0.25], [0.016, 0.255], [0.0, 0.256]]), 24)
