extends RefCounted
# LIVELLO 3: la via del centro storico di notte, dopo la pioggia.
# Costruita a moduli lunghi L metri che si ripetono (come la sala del livello 1): chi corre va
# verso -Z e i moduli superati vengono spostati in fondo, cosi' la strada sembra infinita.
#   var m := Strada.build_module(k, quality)      (un modulo: z da 0 a -L)
#   var o := Strada.build_obstacle("vespa", rng)  (un ostacolo: meta "low" = si salta, "lights" = lampeggianti)
#   var car := Strada.build_police_car()          (l'auto che ti insegue)
# Coordinate: strada da x = -ROAD_HALF a +ROAD_HALF, corsie a LANES, facciate a x = +/-FACADE_X.

const Forme := preload("res://forme.gd")
const Pub := preload("res://pub_asset.gd")

const L := 10.0
const ROAD_HALF := 3.0
const LANES := [-1.7, 0.0, 1.7]
const FACADE_X := 4.3
const CURB_H := 0.15
const PLASTER_COLS := [Color(0.92, 0.72, 0.45), Color(0.86, 0.52, 0.38), Color(0.93, 0.68, 0.6), Color(0.96, 0.84, 0.58), Color(0.9, 0.86, 0.76), Color(0.78, 0.45, 0.34)]
const CLOTH_COLS := [Color(0.95, 0.95, 0.92), Color(0.75, 0.15, 0.18), Color(0.2, 0.35, 0.7), Color(0.95, 0.8, 0.3), Color(0.4, 0.6, 0.35), Color(0.9, 0.55, 0.65)]

static var M := {}


static func materials() -> void:
	if not M.is_empty():
		return
	M["strada"] = Forme.mat("sampietrini", "sampietrini", {"uv1_triplanar": true, "uv1_scale": Vector3(1, 1, 1)})
	M["marciapiede"] = Forme.mat("lastre", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(1, 1, 1)})
	M["cordolo"] = Forme.mat("cordolo", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(1.15, 1.12, 1.05)})
	M["pietra"] = Forme.mat("pietra_zoccolo", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(1.4, 1.4, 1.4), "albedo_color": Color(0.78, 0.74, 0.68)})
	M["cornice"] = Forme.mat("cornice_pietra", "intonaco_vecchio", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5), "albedo_color": Color(0.88, 0.85, 0.78)})
	M["persiana"] = Forme.mat("persiana", "persiana", {"cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["portone"] = Forme.mat("portone", "portone", {})
	M["saracinesca"] = Forme.mat("saracinesca", "saracinesca", {})
	M["vetro_buio"] = Forme.mat("vetro_buio", "", {"albedo_color": Color(0.03, 0.035, 0.045), "roughness": 0.05, "metallic": 0.3})
	M["finestra_luce"] = Forme.mat("finestra_luce", "finestra_luce", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.05, 1.0, 0.95)})
	M["vetrina"] = Forme.mat("vetrina_bar", "vetrina_bar", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.1, 1.05, 1.0)})
	M["ferro"] = Forme.mat("ferro_battuto", "", {"albedo_color": Color(0.06, 0.06, 0.065), "metallic": 1.0, "roughness": 0.5})
	M["tegole"] = Forme.mat("tegole", "mattoni", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.85, 0.5, 0.35)})
	M["legno"] = Forme.mat("legno_strada", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.75, 0.6, 0.45)})
	M["rame"] = Forme.mat("grondaia", "", {"albedo_color": Color(0.35, 0.3, 0.26), "metallic": 0.8, "roughness": 0.5})
	M["terracotta"] = Forme.mat("vaso_terracotta", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(0.8, 0.42, 0.28)})
	M["geranio"] = Forme.mat("geranio", "", {"albedo_color": Color(0.85, 0.08, 0.12), "roughness": 0.6})
	M["foglie"] = Forme.mat("foglie_vaso", "", {"albedo_color": Color(0.1, 0.28, 0.08), "roughness": 0.6})
	M["lampione_vetro"] = Forme.mat("lampione_vetro", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.82, 0.55), "emission_enabled": true, "emission": Color(1.0, 0.75, 0.45), "emission_energy_multiplier": 3.0})
	M["palo"] = Forme.mat("paletto", "", {"albedo_color": Color(0.12, 0.12, 0.13), "metallic": 0.5, "roughness": 0.4})
	M["filo"] = Forme.mat("filo_panni", "", {"albedo_color": Color(0.7, 0.7, 0.7), "roughness": 0.6})
	M["targa"] = Forme.mat("targa_marmo", "", {"albedo_color": Color(0.92, 0.9, 0.86), "roughness": 0.35})
	for i in PLASTER_COLS.size():
		M["intonaco%d" % i] = Forme.mat("intonaco_strada%d" % i, "intonaco_vecchio", {"uv1_triplanar": true, "uv1_scale": Vector3(0.45, 0.45, 0.45), "albedo_color": PLASTER_COLS[i]})
	# texture CC0 vere (Poly Haven, vedi CREDITI_ASSET.md): se mancano resta la versione di prima
	_sostituisci("strada", Pub.mat_ph("square_cobblestone", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.5, 0.5, 0.55)}, Pub.CC0))
	_sostituisci("marciapiede", Pub.mat_ph("stone_pavers", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(1.2, 1.2, 1.22)}, Pub.CC0))
	for i in PLASTER_COLS.size():
		_sostituisci("intonaco%d" % i, Pub.mat_ph("white_stucco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4), "albedo_color": PLASTER_COLS[i] * 1.12}, Pub.CC0))
	for i in CLOTH_COLS.size():
		M["panno%d" % i] = Forme.mat("panno%d" % i, "lino", {"albedo_color": CLOTH_COLS[i], "cull_mode": BaseMaterial3D.CULL_DISABLED, "uv1_scale": Vector3(2, 2, 2)})
	# ostacoli
	M["plastica_verde"] = Forme.mat("cassonetto", "", {"albedo_color": Color(0.1, 0.25, 0.14), "roughness": 0.55})
	M["sacco"] = Forme.mat("sacco_nero", "", {"albedo_color": Color(0.02, 0.02, 0.025), "roughness": 0.25, "metallic_specular": 0.6})
	M["gomma"] = Forme.mat("gomma", "", {"albedo_color": Color(0.03, 0.03, 0.03), "roughness": 0.8})
	M["cromo"] = Forme.mat("cromo_strada", "", {"albedo_color": Color(0.8, 0.8, 0.82), "metallic": 1.0, "roughness": 0.15})
	M["marmo"] = Forme.mat("marmo_tavolino", "", {"albedo_color": Color(0.9, 0.88, 0.84), "roughness": 0.2})
	M["arancia"] = Forme.mat("arancia", "", {"albedo_color": Color(0.95, 0.45, 0.05), "roughness": 0.5})
	M["rosso"] = Forme.mat("rosso_transenna", "", {"albedo_color": Color(0.8, 0.05, 0.05), "roughness": 0.5})
	M["bianco"] = Forme.mat("bianco_transenna", "", {"albedo_color": Color(0.9, 0.9, 0.88), "roughness": 0.5})
	M["catarifrangente"] = Forme.mat("catarifrangente", "", {"albedo_color": Color(1.0, 0.5, 0.05), "roughness": 0.3, "emission_enabled": true, "emission": Color(1.0, 0.4, 0.0), "emission_energy_multiplier": 0.6})
	M["auto_blu"] = Forme.mat("auto_polizia", "", {"albedo_color": Color(0.04, 0.08, 0.22), "metallic": 0.6, "roughness": 0.28, "clearcoat_enabled": true, "clearcoat": 0.8,
		"rim_enabled": true, "rim": 0.6, "rim_tint": 0.4})   # il riflesso sui contorni fa leggere l'auto in controluce
	M["auto_bianco"] = Forme.mat("auto_tetto", "", {"albedo_color": Color(0.85, 0.85, 0.86), "metallic": 0.4, "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.8})
	M["auto_rosso"] = Forme.mat("auto_striscia", "", {"albedo_color": Color(0.7, 0.03, 0.04), "roughness": 0.35})
	M["auto_vetro"] = Forme.mat("auto_vetro", "", {"albedo_color": Color(0.02, 0.025, 0.035), "roughness": 0.04, "metallic": 0.4, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["faro"] = Forme.mat("faro", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.97, 0.9), "emission_enabled": true, "emission": Color(1, 0.95, 0.85), "emission_energy_multiplier": 4.0})
	M["stop"] = Forme.mat("stop", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.9, 0.05, 0.05), "emission_enabled": true, "emission": Color(1, 0.05, 0.03), "emission_energy_multiplier": 2.0})
	M["lampeggiante"] = Forme.mat("lampeggiante", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.2, 0.35, 1.0), "emission_enabled": true, "emission": Color(0.15, 0.3, 1.0), "emission_energy_multiplier": 5.0})
	M["lampeggiante_spento"] = Forme.mat("lampeggiante_spento", "", {"albedo_color": Color(0.05, 0.08, 0.25), "roughness": 0.2})


# ------------------------------------------------------------ un modulo di strada

static func _sostituisci(k: String, m: Material) -> void:
	if m != null:
		M[k] = m


static func build_module(k: int, quality: int) -> Node3D:
	materials()
	var root := Node3D.new()
	root.name = "Strada%d" % k
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + k * 7919
	var mid := -L * 0.5
	var info := {"panni": [], "luci": []}
	# carreggiata in sampietrini, cordoli, marciapiedi
	Forme.mi(root, Forme.box(ROAD_HALF * 2.0, 0.1, L), M["strada"], Vector3(0, -0.05, mid))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.box(0.22, CURB_H + 0.05, L), M["cordolo"], Vector3(sd * (ROAD_HALF + 0.11), CURB_H * 0.5 - 0.025, mid))
		Forme.mi(root, Forme.box(FACADE_X - ROAD_HALF - 0.22, CURB_H, L), M["marciapiede"], Vector3(sd * (ROAD_HALF + 0.22 + (FACADE_X - ROAD_HALF - 0.22) * 0.5), CURB_H * 0.5, mid))
		# paletti lungo il bordo del marciapiede
		for i in 4:
			var z := -1.2 - float(i) * 2.5
			Forme.mi(root, Forme.cyl(0.05, 0.06, 0.9, 12), M["palo"], Vector3(sd * (ROAD_HALF + 0.45), CURB_H + 0.45, z))
			Forme.mi(root, Forme.sphere(0.06, 10), M["palo"], Vector3(sd * (ROAD_HALF + 0.45), CURB_H + 0.92, z))
		_facade_side(root, sd, rng, k, info)
	# due lampioni a braccio per modulo, sfalsati a destra e sinistra (ombre solo su uno)
	var lamp_side := 1.0 if k % 2 == 0 else -1.0
	_lamp(root, info, Vector3(lamp_side * FACADE_X, 4.6, -2.5 + rng.randf_range(-0.8, 0.8)), lamp_side, quality, true)
	_lamp(root, info, Vector3(-lamp_side * FACADE_X, 4.6, -7.5 + rng.randf_range(-0.8, 0.8)), -lamp_side, quality, false)
	# pozzanghere sparse (decal: macchie lucide che riflettono lampioni e lampeggianti)
	for i in rng.randi_range(2, 4):
		_puddle(root, Vector3(rng.randf_range(-2.6, 2.6), 0.0, rng.randf_range(-L + 0.5, -0.5)), rng)
	# panni stesi tra i palazzi
	if rng.randf() < 0.45:
		_laundry(root, info, rng, rng.randf_range(-8.5, -1.5), rng.randf_range(7.0, 9.0))
	# ogni tanto un voltone in pietra che scavalca la strada
	if k % 5 == 3:
		_arch(root, -L * 0.5)
	root.set_meta("info", info)
	return root


static func _facade_side(root: Node3D, sd: float, rng: RandomNumberGenerator, k: int, info: Dictionary) -> void:
	# il modulo e' diviso in uno o due palazzi di colori e altezze diverse
	var cuts: Array = [0.0, -L]
	if rng.randf() < 0.6:
		cuts = [0.0, -rng.randf_range(3.8, 6.2), -L]
	for b in cuts.size() - 1:
		var z0: float = cuts[b]
		var z1: float = cuts[b + 1]
		var len := z0 - z1
		var zc := (z0 + z1) * 0.5
		var h := rng.randf_range(11.0, 15.5)
		var mat: Material = M["intonaco%d" % (rng.randi() % PLASTER_COLS.size())]
		var wx := sd * (FACADE_X + 0.2)
		Forme.mi(root, Forme.box(0.4, h, len), mat, Vector3(wx, h * 0.5, zc))
		# zoccolo in pietra, cornici marcapiano, gronda con le tegole
		Forme.mi(root, Forme.box(0.1, 0.95, len), M["pietra"], Vector3(sd * (FACADE_X - 0.03), 0.475 + CURB_H * 0.5, zc))
		var floors := [4.2, 7.3, 10.4]
		for fy in floors:
			var y: float = fy
			if y < h - 1.0:
				Forme.mi(root, Forme.box(0.14, 0.14, len), M["cornice"], Vector3(sd * (FACADE_X - 0.05), y, zc), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.box(0.7, 0.25, len), M["cornice"], Vector3(sd * (FACADE_X - 0.2), h - 0.12, zc))
		Forme.mi(root, Forme.box(0.9, 0.12, len), M["tegole"], Vector3(sd * (FACADE_X - 0.3), h + 0.02, zc), Vector3(0, 0, -sd * 8.0))
		# grondaia verticale al confine del palazzo
		Forme.mi(root, Forme.cyl(0.05, 0.05, h, 10), M["rame"], Vector3(sd * (FACADE_X - 0.07), h * 0.5, z1 + 0.12), Vector3.ZERO, Vector3.ONE, false)
		# finestre ai piani
		var n := maxi(1, int(len / 2.4))
		var step := len / float(n)
		for fl in 3:
			var cy: float = [5.5, 8.6, 11.7][fl]
			if cy + 1.0 > h - 0.4:
				continue
			for i in n:
				var z := z0 - step * (float(i) + 0.5)
				var balcony := fl == 0 and rng.randf() < 0.35
				_window(root, sd, z, cy, rng, balcony)
		# piano terra: portone, saracinesca o bar
		var gz := zc + rng.randf_range(-len * 0.2, len * 0.2)
		var what := rng.randf()
		if what < 0.38:
			_door(root, sd, gz)
		elif what < 0.72:
			_shop(root, sd, gz, false)
		elif what < 0.88:
			_shop(root, sd, gz, true)
		# targa con il nome della via (inventato)
		if k % 3 == 1 and b == 0 and sd > 0.0:
			_plaque(root, sd, z0 - 0.8)


static func _window(root: Node3D, sd: float, z: float, cy: float, rng: RandomNumberGenerator, balcony: bool) -> void:
	var w := 1.0
	var h := 1.7 if not balcony else 2.3
	var y := cy if not balcony else cy - 0.3
	var fx := sd * (FACADE_X - 0.002)
	var lit := rng.randf() < 0.4
	var rot := Vector3(0, -90.0 * sd, 0)        # il quad guarda verso la strada
	Forme.mi(root, Forme.quad(w, h), M["finestra_luce"] if lit else M["vetro_buio"], Vector3(fx, y, z), rot, Vector3.ONE, false)
	# cornice in pietra e davanzale
	Forme.mi(root, Forme.box(0.08, 0.12, w + 0.3), M["cornice"], Vector3(sd * (FACADE_X - 0.04), y + h * 0.5 + 0.06, z), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.2, 0.08, w + 0.24), M["cornice"], Vector3(sd * (FACADE_X - 0.09), y - h * 0.5 - 0.04, z))
	for s in [-1.0, 1.0]:
		var ss: float = s
		Forme.mi(root, Forme.box(0.06, h, 0.1), M["cornice"], Vector3(sd * (FACADE_X - 0.03), y, z + ss * (w * 0.5 + 0.05)), Vector3.ZERO, Vector3.ONE, false)
	# persiane: aperte contro il muro, socchiuse o chiuse
	var state := rng.randf()
	for s in [-1.0, 1.0]:
		var ss: float = s
		var pw := w * 0.5
		if state < 0.62 or lit:
			Forme.mi(root, Forme.box(0.03, h, pw), M["persiana"], Vector3(sd * (FACADE_X - 0.03), y, z + ss * (w * 0.5 + 0.1 + pw * 0.5)), Vector3.ZERO, Vector3.ONE, false)
		elif state < 0.8:
			var a := deg_to_rad(55.0)
			var hinge := Vector3(sd * (FACADE_X - 0.03), y, z + ss * w * 0.5)
			var dir := Vector3(-sd * sin(a), 0, ss * cos(a))
			Forme.mi(root, Forme.box(0.03, h, pw), M["persiana"], hinge + dir * pw * 0.5, Vector3(0, rad_to_deg(atan2(dir.x, dir.z)), 0), Vector3.ONE, false)
		else:
			Forme.mi(root, Forme.box(0.03, h, pw), M["persiana"], Vector3(sd * (FACADE_X - 0.03), y, z + ss * pw * 0.5), Vector3.ZERO, Vector3.ONE, false)
	if balcony:
		var by := y - h * 0.5
		Forme.mi(root, Forme.box(0.75, 0.12, w + 0.8), M["cornice"], Vector3(sd * (FACADE_X - 0.38), by - 0.06, z))
		var rx := sd * (FACADE_X - 0.72)
		Forme.mi(root, Forme.box(0.04, 0.04, w + 0.8), M["ferro"], Vector3(rx, by + 1.0, z), Vector3.ZERO, Vector3.ONE, false)
		for s in [-1.0, 1.0]:
			var ss: float = s
			Forme.mi(root, Forme.box(0.7, 0.04, 0.04), M["ferro"], Vector3(sd * (FACADE_X - 0.38), by + 1.0, z + ss * (w * 0.5 + 0.38)), Vector3.ZERO, Vector3.ONE, false)
		for i in 13:
			var bz := z - (w + 0.8) * 0.5 + (w + 0.8) * float(i) / 12.0
			Forme.mi(root, Forme.cyl(0.012, 0.012, 1.0, 6), M["ferro"], Vector3(rx, by + 0.5, bz), Vector3.ZERO, Vector3.ONE, false)
		# vasi di gerani appoggiati alla ringhiera
		for i in rng.randi_range(1, 3):
			var pz := z + rng.randf_range(-0.6, 0.6)
			var pos := Vector3(sd * (FACADE_X - 0.6), by + 0.12, pz)
			Forme.mi(root, Forme.cyl(0.13, 0.1, 0.22, 14), M["terracotta"], pos)
			for j in 7:
				var o := Vector3(rng.randf_range(-0.12, 0.12), 0.2 + rng.randf() * 0.12, rng.randf_range(-0.12, 0.12))
				Forme.mi(root, Forme.sphere(0.06, 8), M["foglie"], pos + o * 0.9, Vector3.ZERO, Vector3(1.0, 0.6, 1.0), false)
				Forme.mi(root, Forme.sphere(0.035, 8), M["geranio"], pos + o + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)


static func _door(root: Node3D, sd: float, z: float) -> void:
	var w := 1.7
	var h := 3.0
	var y := CURB_H + h * 0.5
	Forme.mi(root, Forme.quad(w, h), M["portone"], Vector3(sd * (FACADE_X - 0.002), y, z), Vector3(0, -90.0 * sd, 0), Vector3.ONE, false)
	Forme.mi(root, Forme.box(0.14, 0.3, w + 0.6), M["pietra"], Vector3(sd * (FACADE_X - 0.07), y + h * 0.5 + 0.15, z))
	for s in [-1.0, 1.0]:
		var ss: float = s
		Forme.mi(root, Forme.box(0.14, h + 0.3, 0.3), M["pietra"], Vector3(sd * (FACADE_X - 0.07), y + 0.15, z + ss * (w * 0.5 + 0.15)))
	Forme.mi(root, Forme.box(0.5, 0.12, w + 0.4), M["pietra"], Vector3(sd * (FACADE_X - 0.25), CURB_H + 0.06, z))      # gradino
	# vaso con una pianta accanto al portone
	var pp := Vector3(sd * (FACADE_X - 0.35), CURB_H + 0.25, z + w * 0.5 + 0.55)
	Forme.mi(root, Forme.cyl(0.22, 0.17, 0.5, 16), M["terracotta"], pp)
	Forme.mi(root, Forme.sphere(0.3, 12), M["foglie"], pp + Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.0, 1.3, 1.0))


static func _shop(root: Node3D, sd: float, z: float, bar: bool) -> void:
	var w := 2.8
	var h := 2.6
	var y := CURB_H + h * 0.5
	var fx := sd * (FACADE_X - 0.002)
	if bar:
		Forme.mi(root, Forme.quad(w, h), M["vetrina"], Vector3(fx, y, z), Vector3(0, -90.0 * sd, 0), Vector3.ONE, false)
		var l := OmniLight3D.new()
		l.position = Vector3(sd * (FACADE_X - 1.2), 1.6, z)
		Forme.put(l, {"light_color": Color(1.0, 0.72, 0.42), "light_energy": 1.2, "omni_range": 4.0, "shadow_enabled": false, "light_volumetric_fog_energy": 0.3})
		root.add_child(l)
		# insegna luminosa
		var sign := Label3D.new()
		Forme.put(sign, {"text": "BAR", "font_size": 120, "pixel_size": 0.004, "outline_size": 0, "modulate": Color(1.6, 0.4, 0.3), "shaded": false, "double_sided": false})
		sign.position = Vector3(sd * (FACADE_X - 0.06), y + h * 0.5 + 0.4, z)
		sign.rotation_degrees = Vector3(0, -90.0 * sd, 0)
		root.add_child(sign)
		# tenda da sole arrotolata
		Forme.mi(root, Forme.cyl(0.09, 0.09, w + 0.2, 16), M["rosso"], Vector3(sd * (FACADE_X - 0.15), y + h * 0.5 + 0.1, z), Vector3(90, 0, 0))
	else:
		Forme.mi(root, Forme.quad(w, h), M["saracinesca"], Vector3(fx, y, z), Vector3(0, -90.0 * sd, 0), Vector3.ONE, false)
		Forme.mi(root, Forme.box(0.3, 0.35, w + 0.1), M["saracinesca"], Vector3(sd * (FACADE_X - 0.15), y + h * 0.5 + 0.17, z))
	for s in [-1.0, 1.0]:
		var ss: float = s
		Forme.mi(root, Forme.box(0.12, h, 0.2), M["pietra"], Vector3(sd * (FACADE_X - 0.06), y, z + ss * (w * 0.5 + 0.1)))


static func _plaque(root: Node3D, sd: float, z: float) -> void:
	Forme.mi(root, Forme.box(0.04, 0.32, 0.8), M["targa"], Vector3(sd * (FACADE_X - 0.02), 3.2, z))
	var t := Label3D.new()
	Forme.put(t, {"text": "VIA DELLA MAMMA", "font_size": 48, "pixel_size": 0.0028, "modulate": Color(0.12, 0.1, 0.1), "outline_size": 0, "double_sided": false})
	t.position = Vector3(sd * (FACADE_X - 0.045), 3.2, z)
	t.rotation_degrees = Vector3(0, -90.0 * sd, 0)
	root.add_child(t)


static func _lamp(root: Node3D, info: Dictionary, wall: Vector3, sd: float, quality: int, shadows: bool) -> void:
	# staffa in ferro battuto con la lanterna appesa
	var tip := wall + Vector3(-sd * 0.85, 0.0, 0.0)
	Forme.mi(root, Forme.box(0.85, 0.05, 0.05), M["ferro"], (wall + tip) * 0.5)
	Forme.mi(root, Forme.cyl(0.02, 0.02, 0.6, 8), M["ferro"], wall + Vector3(-sd * 0.3, -0.25, 0), Vector3(0, 0, sd * 45.0))
	var lp := tip + Vector3(0, -0.35, 0)
	Forme.mi(root, Forme.cyl(0.13, 0.09, 0.32, 6), M["lampione_vetro"], lp, Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.02, 0.19, 0.12, 6), M["ferro"], lp + Vector3(0, 0.22, 0))
	Forme.mi(root, Forme.cyl(0.1, 0.06, 0.06, 6), M["ferro"], lp + Vector3(0, -0.19, 0))
	var l := OmniLight3D.new()
	l.position = lp + Vector3(0, -0.15, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.72, 0.42), "light_energy": 2.6, "omni_range": 10.0, "omni_attenuation": 1.0,
		"shadow_enabled": quality >= 2 and shadows, "shadow_blur": 1.5, "light_size": 0.12, "light_volumetric_fog_energy": 0.6})
	root.add_child(l)
	(info["luci"] as Array).append(l)


static var _puddle_tex := {}


static func _puddle(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	if _puddle_tex.is_empty():
		_puddle_tex["a"] = Forme.tex("pozzanghera_a.png")
		_puddle_tex["o"] = Forme.tex("pozzanghera_o.png")
	var d := Decal.new()
	d.texture_albedo = _puddle_tex["a"]
	d.texture_orm = _puddle_tex["o"]
	d.size = Vector3(rng.randf_range(1.2, 2.6), 0.3, rng.randf_range(1.0, 2.4))
	d.position = p
	d.rotation.y = rng.randf() * TAU
	d.albedo_mix = 0.75
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.cull_mask = 1
	root.add_child(d)


static func _laundry(root: Node3D, info: Dictionary, rng: RandomNumberGenerator, z: float, y: float) -> void:
	Forme.mi(root, Forme.cyl(0.006, 0.006, FACADE_X * 2.0, 6), M["filo"], Vector3(0, y, z), Vector3(0, 0, 90), Vector3.ONE, false)
	var x := -FACADE_X + 0.6
	while x < FACADE_X - 0.8:
		var w := rng.randf_range(0.35, 0.9)
		var h := rng.randf_range(0.4, 1.0)
		var piv := Node3D.new()
		piv.position = Vector3(x + w * 0.5, y, z)
		root.add_child(piv)
		var sag := -0.3 * (1.0 - pow(x / FACADE_X, 2.0))      # il filo si abbassa al centro
		piv.position.y += sag
		Forme.mi(piv, Forme.quad(w, h), M["panno%d" % (rng.randi() % CLOTH_COLS.size())], Vector3(0, -h * 0.5, 0), Vector3.ZERO, Vector3.ONE, true)
		piv.set_meta("fase", rng.randf() * TAU)
		(info["panni"] as Array).append(piv)
		x += w + rng.randf_range(0.15, 0.8)


static func _arch(root: Node3D, z: float) -> void:
	# arco a tutto sesto in conci di pietra, con il "ponte" del palazzo sopra
	var r := FACADE_X
	var spring := 4.2
	var depth := 2.2
	for i in 14:
		var a0 := PI * float(i) / 14.0
		var a1 := PI * float(i + 1) / 14.0
		var am := (a0 + a1) * 0.5
		var p := Vector3(cos(am) * r, spring + sin(am) * r, z)
		var seg := r * (a1 - a0) + 0.02
		Forme.mi(root, Forme.box(seg, 0.45, depth), M["pietra"], p + Vector3(cos(am), sin(am), 0) * 0.2, Vector3(0, 0, rad_to_deg(am) + 90.0))
	Forme.mi(root, Forme.box(FACADE_X * 2.0 + 0.8, 5.0, depth), M["intonaco1"], Vector3(0, spring + r + 2.6, z))
	for s in [-1.0, 1.0]:
		var sd: float = s
		# riempimento tra arco e ponte (pennacchi)
		Forme.mi(root, Forme.box(1.6, 3.2, depth), M["intonaco1"], Vector3(sd * (FACADE_X - 0.7), spring + r - 1.2, z))


# ------------------------------------------------------------ ostacoli

static func build_obstacle(kind: String, rng: RandomNumberGenerator) -> Node3D:
	materials()
	var o := Node3D.new()
	o.set_meta("kind", kind)
	o.set_meta("low", kind == "cassette" or kind == "transenna")
	o.set_meta("lights", [])
	o.set_meta("depth", {"cassonetto": 1.0, "vespa": 1.5, "tavolino": 1.2, "cassette": 0.6, "transenna": 0.4, "polizia": 4.3}.get(kind, 0.8))
	match kind:
		"cassonetto":
			Forme.mi(o, Forme.box(1.25, 1.1, 0.9), M["plastica_verde"], Vector3(0, 0.67, 0))
			Forme.mi(o, Forme.box(1.3, 0.08, 0.98), M["plastica_verde"], Vector3(0, 1.26, -0.02), Vector3(-6, 0, 0))
			Forme.mi(o, Forme.box(1.05, 0.04, 0.06), M["gomma"], Vector3(0, 1.0, 0.47))
			for s in [-1.0, 1.0]:
				for t in [-1.0, 1.0]:
					var sd: float = s
					var td: float = t
					Forme.mi(o, Forme.cyl(0.06, 0.06, 0.05, 12), M["gomma"], Vector3(sd * 0.5, 0.06, td * 0.35), Vector3(0, 0, 90))
			for i in 3:
				var bag := Pub.modello_alto("trashbag", rng.randf_range(0.42, 0.55))
				if bag != null:
					bag.position = Vector3(rng.randf_range(-0.45, 0.45), 0, 0.62 + rng.randf() * 0.15)
					bag.rotation_degrees.y = rng.randf() * 360.0
					o.add_child(bag)
				else:
					Forme.mi(o, Forme.sphere(0.28, 12), M["sacco"], Vector3(rng.randf_range(-0.5, 0.5), 0.22, 0.6 + rng.randf() * 0.2), Vector3(0, rng.randf() * 90, 0), Vector3(1.0, 0.8, 0.9))
		"vespa":
			_scooter(o, rng)
		"tavolino":
			Forme.mi(o, Forme.cyl(0.36, 0.36, 0.03, 28), M["marmo"], Vector3(0, 0.74, 0))
			Forme.mi(o, Forme.cyl(0.025, 0.03, 0.72, 10), M["ferro"], Vector3(0, 0.37, 0))
			Forme.mi(o, Forme.cyl(0.25, 0.28, 0.03, 20), M["ferro"], Vector3(0, 0.015, 0))
			Forme.mi(o, Forme.cyl(0.04, 0.04, 0.09, 10), M["cromo"], Vector3(0.1, 0.8, 0.05))
			for s in [-1.0, 1.0]:
				var sd: float = s
				var ch := Node3D.new()
				ch.position = Vector3(sd * 0.58, 0, rng.randf_range(-0.15, 0.15))
				ch.rotation_degrees.y = sd * 90.0 + rng.randf_range(-20, 20)
				o.add_child(ch)
				Forme.mi(ch, Forme.box(0.42, 0.04, 0.42), M["legno"], Vector3(0, 0.46, 0))
				for lx in [-0.18, 0.18]:
					for lz in [-0.18, 0.18]:
						var lxx: float = lx
						var lzz: float = lz
						Forme.mi(ch, Forme.cyl(0.012, 0.012, 0.46, 6), M["ferro"], Vector3(lxx, 0.23, lzz))
				Forme.mi(ch, Forme.box(0.42, 0.4, 0.03), M["legno"], Vector3(0, 0.7, -0.2), Vector3(-8, 0, 0))
		"cassette":
			for i in 3:
				var p: Vector3 = [Vector3(-0.3, 0.0, 0.0), Vector3(0.3, 0.0, 0.05), Vector3(0.0, 0.26, 0.02)][i]
				var cr := Node3D.new()
				cr.position = p
				cr.rotation_degrees.y = rng.randf_range(-8, 8)
				o.add_child(cr)
				var cassa := Pub.modello_alto("wooden_crate_01", 0.26)
				if cassa != null:
					cassa.scale = Vector3(0.92, 1.0, 1.2)
					cr.add_child(cassa)
					continue
				for s in [-1.0, 1.0]:
					var sd: float = s
					Forme.mi(cr, Forme.box(0.56, 0.24, 0.02), M["legno"], Vector3(0, 0.13, sd * 0.19))
					Forme.mi(cr, Forme.box(0.02, 0.24, 0.38), M["legno"], Vector3(sd * 0.27, 0.13, 0))
				Forme.mi(cr, Forme.box(0.56, 0.02, 0.38), M["legno"], Vector3(0, 0.02, 0))
				for j in 6:
					Forme.mi(cr, Forme.sphere(0.055, 10), M["arancia"], Vector3(-0.18 + float(j % 3) * 0.18, 0.22, -0.08 + float(j / 3) * 0.16))
		"transenna":
			for s in [-1.0, 1.0]:
				var sd: float = s
				Forme.mi(o, Forme.box(0.05, 0.62, 0.05), M["bianco"], Vector3(sd * 0.7, 0.31, 0), Vector3(-10, 0, 0))
				Forme.mi(o, Forme.box(0.05, 0.62, 0.05), M["bianco"], Vector3(sd * 0.7, 0.31, 0.1), Vector3(10, 0, 0))
			for i in 7:
				Forme.mi(o, Forme.box(0.22, 0.2, 0.03), M["rosso"] if i % 2 == 0 else M["bianco"], Vector3(-0.66 + float(i) * 0.22, 0.52, 0.05))
			Forme.mi(o, Forme.cyl(0.04, 0.04, 0.05, 10), M["catarifrangente"], Vector3(0.6, 0.66, 0.05))
		"polizia":
			var car := build_police_car()
			car.rotation_degrees.y = rng.randf_range(-6.0, 6.0)      # fari puntati verso chi arriva
			car.scale = Vector3(0.92, 0.92, 0.92)
			o.add_child(car)
			o.set_meta("lights", car.get_meta("lights"))
	return o


static func _scooter(o: Node3D, rng: RandomNumberGenerator) -> void:
	var cols := [Color(0.55, 0.78, 0.7), Color(0.75, 0.08, 0.1), Color(0.9, 0.86, 0.75), Color(0.15, 0.3, 0.55)]
	var c: Color = cols[rng.randi() % cols.size()]
	var paint := Forme.mat("vespa_%d" % int(c.r * 100 + c.g * 10), "", {"albedo_color": c, "metallic": 0.3, "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.9})
	var v := Node3D.new()
	v.rotation_degrees.y = rng.randf_range(-15, 15)
	o.add_child(v)
	# ruote piccole
	for z in [-0.62, 0.62]:
		var zz: float = z
		Forme.mi(v, Forme.cyl(0.2, 0.2, 0.1, 20), M["gomma"], Vector3(0, 0.2, zz), Vector3(0, 0, 90))
		Forme.mi(v, Forme.cyl(0.11, 0.11, 0.11, 16), M["cromo"], Vector3(0, 0.2, zz), Vector3(0, 0, 90))
	# scocca posteriore tondeggiante, pedana, scudo anteriore, parafango
	Forme.mi(v, Forme.sphere(1.0, 20), paint, Vector3(0, 0.48, -0.45), Vector3(0, 0, 0), Vector3(0.3, 0.28, 0.45))
	Forme.mi(v, Forme.box(0.34, 0.06, 0.7), M["gomma"], Vector3(0, 0.3, 0.1))
	Forme.mi(v, Forme.box(0.44, 0.75, 0.05), paint, Vector3(0, 0.66, 0.42), Vector3(-12, 0, 0))
	Forme.mi(v, Forme.sphere(1.0, 16), paint, Vector3(0, 0.36, 0.62), Vector3.ZERO, Vector3(0.12, 0.12, 0.22))
	# sella, manubrio, faro
	Forme.mi(v, Forme.capsule(0.12, 0.6), M["gomma"], Vector3(0, 0.78, -0.35), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.5))
	Forme.mi(v, Forme.cyl(0.03, 0.03, 0.5, 10), paint, Vector3(0, 0.95, 0.46), Vector3(-15, 0, 0))
	Forme.mi(v, Forme.box(0.6, 0.06, 0.08), paint, Vector3(0, 1.2, 0.5))
	Forme.mi(v, Forme.cyl(0.07, 0.07, 0.06, 16), M["cromo"], Vector3(0, 1.12, 0.56), Vector3(90, 0, 0))
	Forme.mi(v, Forme.sphere(0.05, 10), M["marmo"], Vector3(0, 1.12, 0.59), Vector3.ZERO, Vector3(1, 1, 0.4))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(v, Forme.cyl(0.018, 0.018, 0.12, 8), M["gomma"], Vector3(sd * 0.34, 1.2, 0.5), Vector3(0, 0, 90))


# Auto della polizia (generica: blu scuro con la striscia rossa, nessuna scritta o stemma).
# Il davanti guarda verso +Z. meta "lights": [luce, mesh accesa, mesh spenta, ...] per i lampeggianti.
static func build_police_car() -> Node3D:
	materials()
	var car := Node3D.new()
	var body: Material = M["auto_blu"]
	Forme.mi(car, Forme.box(1.78, 0.5, 4.4), body, Vector3(0, 0.5, 0))
	# spigoli arrotondati: "spalle" lungo i fianchi e paraurti tondi
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(car, Forme.capsule(0.13, 4.3), body, Vector3(sd * 0.76, 0.76, 0), Vector3(90, 0, 0))
	Forme.mi(car, Forme.capsule(0.15, 1.8), body, Vector3(0, 0.6, 2.1), Vector3(0, 0, 90))
	Forme.mi(car, Forme.capsule(0.15, 1.8), body, Vector3(0, 0.6, -2.1), Vector3(0, 0, 90))
	Forme.mi(car, Forme.box(1.5, 0.25, 4.25), body, Vector3(0, 0.78, 0))
	Forme.mi(car, Forme.box(1.72, 0.2, 1.2), body, Vector3(0, 0.9, 1.45), Vector3(-6, 0, 0))     # cofano
	Forme.mi(car, Forme.box(1.74, 0.22, 0.8), body, Vector3(0, 0.88, -1.75), Vector3(4, 0, 0))   # baule
	Forme.mi(car, _cabin_mesh(), M["auto_vetro"], Vector3(0, 0.86, -0.25))
	Forme.mi(car, Forme.box(1.36, 0.06, 1.55), M["auto_bianco"], Vector3(0, 1.43, -0.3))         # tetto
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(car, Forme.box(0.02, 0.1, 4.0), M["auto_rosso"], Vector3(sd * 0.9, 0.62, 0))       # striscia
		Forme.mi(car, Forme.box(0.06, 0.04, 3.6), M["cromo"], Vector3(sd * 0.89, 0.33, 0))
		for z in [-1.35, 1.35]:
			var zz: float = z
			Forme.mi(car, Forme.cyl(0.33, 0.33, 0.24, 22), M["gomma"], Vector3(sd * 0.8, 0.33, zz), Vector3(0, 0, 90))
			Forme.mi(car, Forme.cyl(0.2, 0.2, 0.25, 18), M["cromo"], Vector3(sd * 0.8, 0.33, zz), Vector3(0, 0, 90))
		Forme.mi(car, Forme.box(0.4, 0.12, 0.04), M["faro"], Vector3(sd * 0.58, 0.68, 2.2))
		Forme.mi(car, Forme.box(0.38, 0.12, 0.04), M["stop"], Vector3(sd * 0.6, 0.72, -2.2))
		Forme.mi(car, Forme.box(0.06, 0.08, 0.14), body, Vector3(sd * 0.95, 1.05, 0.5))           # specchietti
	# fari accesi che illuminano la strada davanti (e chi scappa...)
	var head := SpotLight3D.new()
	head.position = Vector3(0, 0.75, 2.3)
	Forme.put(head, {"light_color": Color(1.0, 0.95, 0.85), "light_energy": 9.0, "spot_range": 20.0, "spot_angle": 34.0, "spot_attenuation": 1.0,
		"shadow_enabled": false, "light_volumetric_fog_energy": 0.35})
	head.rotation_degrees = Vector3(-4, 180, 0)       # lo spot punta verso -Z locale: girato verso il muso (+Z)
	car.add_child(head)
	Forme.mi(car, Forme.box(1.8, 0.2, 0.12), M["gomma"], Vector3(0, 0.38, 2.22))
	Forme.mi(car, Forme.box(1.8, 0.2, 0.12), M["gomma"], Vector3(0, 0.38, -2.22))
	# barra dei lampeggianti sul tetto
	Forme.mi(car, Forme.box(1.1, 0.08, 0.26), M["gomma"], Vector3(0, 1.5, -0.1))
	var lights: Array = []
	for s in [-1.0, 1.0]:
		var sd: float = s
		var on := Forme.mi(car, Forme.box(0.42, 0.11, 0.22), M["lampeggiante"], Vector3(sd * 0.3, 1.58, -0.1), Vector3.ZERO, Vector3.ONE, false)
		var off := Forme.mi(car, Forme.box(0.42, 0.11, 0.22), M["lampeggiante_spento"], Vector3(sd * 0.3, 1.58, -0.1), Vector3.ZERO, Vector3.ONE, false)
		var l := OmniLight3D.new()
		l.position = Vector3(sd * 0.3, 1.75, -0.1)
		Forme.put(l, {"light_color": Color(0.2, 0.35, 1.0), "light_energy": 0.0, "omni_range": 9.0, "omni_attenuation": 1.2, "shadow_enabled": false, "light_volumetric_fog_energy": 1.0})
		car.add_child(l)
		lights.append([l, on, off, sd])
	car.set_meta("lights", lights)
	return car


# Abitacolo: tronco di piramide (vetri), piu' stretto in alto.
static func _cabin_mesh() -> ArrayMesh:
	var key := "abitacolo_auto"
	if Forme._mesh.has(key):
		return Forme._mesh[key]
	var b := [Vector3(-0.86, 0, 1.0), Vector3(0.86, 0, 1.0), Vector3(0.86, 0, -1.3), Vector3(-0.86, 0, -1.3)]
	var t := [Vector3(-0.68, 0.56, 0.45), Vector3(0.68, 0.56, 0.45), Vector3(0.68, 0.56, -1.05), Vector3(-0.68, 0.56, -1.05)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var j := (i + 1) % 4
		for p in [b[i], b[j], t[j], b[i], t[j], t[i]]:
			st.add_vertex(p)
	for p in [t[0], t[1], t[2], t[0], t[2], t[3]]:
		st.add_vertex(p)
	st.generate_normals()
	var m := st.commit()
	Forme._mesh[key] = m
	return m
