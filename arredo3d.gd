extends RefCounted
# Arredo 3D riusabile (livelli 6-11): alberi, palazzi italiani con negozi, finestre e balconi,
# lampioni, semafori, panchine, cipressi, siepi. Tutto modellato col codice con forme arrotondate.

const Forme := preload("res://forme.gd")

const SHOPS := [["BAR SPORT", Color(0.75, 0.1, 0.1)], ["FARMACIA", Color(0.1, 0.55, 0.25)], ["TABACCHI", Color(0.1, 0.12, 0.35)],
	["PARRUCCHIERA MARISA", Color(0.8, 0.3, 0.55)], ["COMPRO ORO", Color(0.85, 0.65, 0.1)], ["PIZZERIA DA GENNARO", Color(0.15, 0.45, 0.2)],
	["FERRAMENTA", Color(0.3, 0.3, 0.32)], ["AGENZIA FUNEBRE", Color(0.12, 0.12, 0.12)], ["SCUOLA GUIDA", Color(0.1, 0.3, 0.75)],
	["MACELLERIA", Color(0.7, 0.15, 0.15)], ["SALA SLOT", Color(0.5, 0.1, 0.6)], ["OTTICA", Color(0.2, 0.4, 0.6)]]
const WALLS := [Color(0.95, 0.8, 0.55), Color(0.93, 0.66, 0.56), Color(0.92, 0.88, 0.76), Color(0.84, 0.58, 0.42),
	Color(0.98, 0.9, 0.62), Color(0.78, 0.72, 0.62), Color(0.9, 0.75, 0.7)]


# Albero da viale: tronco curvo, rami, chioma a ciuffi con foglie vere (texture)
static func tree(parent: Node3D, pos: Vector3, h: float, r: RandomNumberGenerator, leaf_tint: Color = Color(1, 1, 1)) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = r.randf() * TAU
	parent.add_child(root)
	var bark := Forme.mat("corteccia", "corteccia", {"uv1_scale": Vector3(2, 1, 1)})
	var leaf := Forme.mat("fogliame_%s" % leaf_tint.to_html(false), "fogliame", {"albedo_color": leaf_tint, "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "rim_enabled": true, "rim": 0.25})
	var lean := Vector3(r.randf_range(-0.15, 0.15), 0, r.randf_range(-0.15, 0.15))
	var trunk := [Vector3.ZERO, Vector3(0, h * 0.25, 0) + lean * 0.3, Vector3(0, h * 0.5, 0) + lean * 0.8, Vector3(0, h * 0.62, 0) + lean]
	var tk := "tronco_%d" % (r.randi() % 4)
	Forme.mi(root, Forme.tube(tk, trunk, 0.06 + h * 0.018, 10), bark)
	var top: Vector3 = trunk[3]
	for k in 3:
		var a := float(k) / 3.0 * TAU + r.randf() * 0.5
		var br := [top - Vector3(0, h * 0.1, 0), top + Vector3(cos(a) * h * 0.18, h * 0.12, sin(a) * h * 0.18)]
		Forme.mi(root, Forme.tube("ramo_%d_%d" % [k, int(h * 10)], br, 0.03 + h * 0.008, 6), bark)
	var blobs := 5 + r.randi() % 3
	for k in blobs:
		var a2 := float(k) / float(blobs) * TAU + r.randf()
		var rr := h * r.randf_range(0.16, 0.24)
		var off := Vector3(cos(a2) * h * 0.16, h * r.randf_range(0.12, 0.3), sin(a2) * h * 0.16)
		if k == 0:
			off = Vector3(0, h * 0.28, 0)
			rr = h * 0.27
		Forme.mi(root, Forme.sphere(1.0, 14), leaf, top + off, Vector3(r.randf() * 30, r.randf() * 90, 0), Vector3(rr, rr * 0.85, rr))
	return root


static func cypress(parent: Node3D, pos: Vector3, h: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var leaf := Forme.mat("fogliame_cipresso", "fogliame", {"albedo_color": Color(0.55, 0.72, 0.55), "uv1_triplanar": true, "uv1_scale": Vector3(0.9, 0.9, 0.9)})
	var prof := Forme.pts([[0.0, 0.0], [0.25, 0.02], [0.42, 0.18], [0.46, 0.4], [0.38, 0.66], [0.22, 0.88], [0.05, 1.0], [0.0, 1.0]])
	Forme.mi(root, Forme.lathe("cipresso", prof, 18, 0.0, 0.08, 7), leaf, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(h * 0.32, h, h * 0.32))
	return root


# Lampione stradale curvo con la lampada
static func street_lamp(parent: Node3D, pos: Vector3, dir: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var metal := Forme.mat("lampione", "", {"albedo_color": Color(0.16, 0.18, 0.18), "metallic": 0.7, "roughness": 0.4})
	var lampm := Forme.mat("lampada_strada", "", {"albedo_color": Color(1, 0.97, 0.9), "emission_enabled": true, "emission": Color(1, 0.9, 0.7), "emission_energy_multiplier": 0.4})
	var path := [Vector3(0, 0, 0), Vector3(0, 4.2, 0), Vector3(0, 5.0, 0), Vector3(dir * 0.35, 5.45, 0), Vector3(dir * 1.0, 5.5, 0)]
	Forme.mi(root, Forme.tube("lampione_%d" % int(dir), path, 0.06, 10), metal)
	Forme.mi(root, Forme.cyl(0.12, 0.16, 0.5, 14), metal, Vector3(0, 0.25, 0))
	Forme.mi(root, Forme.rbox(0.55, 0.12, 0.25, 0.05), metal, Vector3(dir * 1.15, 5.47, 0))
	Forme.mi(root, Forme.rbox(0.45, 0.03, 0.18, 0.01), lampm, Vector3(dir * 1.15, 5.4, 0), Vector3.ZERO, Vector3.ONE, false)
	return root


# Palazzo con negozio al piano terra. side = +1 o -1 (la facciata guarda verso -side lungo X)
# Restituisce l'altezza. Il palazzo occupa la profondita' dep verso l'esterno.
static func building(parent: Node3D, x_face: float, side: float, z0: float, w: float, r: RandomNumberGenerator, dep: float = 8.0) -> float:
	var floors := r.randi_range(3, 5)
	var fh := 3.0
	var h := 3.6 + float(floors) * fh + 0.4
	var wc: Color = WALLS[r.randi() % WALLS.size()]
	var wall := Forme.mat("facciata_%s" % wc.to_html(false), "facciata", {"albedo_color": wc, "uv1_triplanar": true, "uv1_scale": Vector3(0.12, 0.12, 0.12)})
	var stone := Forme.mat("pietra_cornici", "lastre", {"albedo_color": Color(0.88, 0.86, 0.82), "uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8)})
	var glass := Forme.mat("vetro_finestra", "", {"albedo_color": Color(0.08, 0.1, 0.13), "roughness": 0.05, "metallic": 0.7, "metallic_specular": 1.0})
	var frame := Forme.mat("telaio_finestra", "", {"albedo_color": Color(0.92, 0.92, 0.9), "roughness": 0.5})
	var shutter := Forme.mat("persiana_%d" % (r.randi() % 3), "persiana", {"albedo_color": [Color(0.32, 0.55, 0.38), Color(0.55, 0.38, 0.25), Color(0.7, 0.68, 0.62)][r.randi() % 3]})
	var rail := Forme.mat("ringhiera", "", {"albedo_color": Color(0.1, 0.1, 0.1), "metallic": 0.6, "roughness": 0.5})
	var cx := x_face + side * dep * 0.5
	var cz := z0 - w * 0.5
	var b := Node3D.new()
	parent.add_child(b)
	Forme.mi(b, Forme.box(dep, h, w - 0.2), wall, Vector3(cx, h * 0.5, cz))
	# zoccolo e piano terra con il negozio
	Forme.mi(b, Forme.rbox(0.12, 3.6, w - 0.2, 0.03), stone, Vector3(x_face - side * 0.04, 1.8, cz))
	var shop: Array = SHOPS[r.randi() % SHOPS.size()]
	var shop_w := minf(w - 1.6, 5.5)
	var sc: Color = shop[1]
	var signm := Forme.mat("insegna_%s" % sc.to_html(false), "", {"albedo_color": sc, "roughness": 0.3, "emission_enabled": true, "emission": sc, "emission_energy_multiplier": 0.25})
	var vetr := Forme.mat("vetrina", "vetrina", {"roughness": 0.08, "metallic_specular": 0.9, "emission_enabled": true, "emission": Color(0.25, 0.22, 0.18), "emission_energy_multiplier": 0.6})
	var closed := r.randf() < 0.3
	var sh_m := Forme.mat("saracinesca", "saracinesca", {"uv1_scale": Vector3(1, 1, 1)})
	Forme.mi(b, Forme.box(0.05, 2.5, shop_w), sh_m if closed else vetr, Vector3(x_face - side * 0.11, 1.45, cz), Vector3(0, 90 * side, 0) if false else Vector3.ZERO)
	Forme.mi(b, Forme.rbox(0.1, 0.08, shop_w + 0.1, 0.02), rail, Vector3(x_face - side * 0.14, 2.72, cz))
	Forme.mi(b, Forme.rbox(0.18, 0.55, shop_w + 0.4, 0.05), signm, Vector3(x_face - side * 0.2, 3.1, cz))
	var lab := Label3D.new()
	Forme.put(lab, {"text": shop[0], "font_size": 64, "pixel_size": 0.006, "modulate": Color(1, 1, 0.95), "outline_size": 0, "shaded": true, "double_sided": false})
	lab.width = 900
	lab.position = Vector3(x_face - side * 0.3, 3.1, cz)
	lab.rotation_degrees = Vector3(0, -90.0 * side, 0)
	b.add_child(lab)
	# tenda da sole
	if r.randf() < 0.5:
		var awn := Forme.mat("tenda_%d" % (r.randi() % 2), "tovaglia", {"albedo_color": [Color(1.0, 1.0, 1.0), Color(0.6, 0.9, 0.7)][r.randi() % 2], "uv1_scale": Vector3(2, 2, 2)})
		Forme.mi(b, Forme.rbox(1.3, 0.05, shop_w, 0.02), awn, Vector3(x_face - side * 0.7, 2.8, cz), Vector3(0, 0, side * 18.0))
	# fascia marcapiano
	Forme.mi(b, Forme.rbox(0.25, 0.22, w - 0.15, 0.05), stone, Vector3(x_face - side * 0.06, 3.6, cz))
	# piani con finestre
	var nwin := maxi(2, int((w - 1.0) / 2.6))
	var step := (w - 1.0) / float(nwin)
	for fy in floors:
		var y := 3.6 + float(fy) * fh + 1.5
		var balcony := fy == 0 or r.randf() < 0.3
		for wx in nwin:
			var z := z0 - 0.5 - step * (float(wx) + 0.5)
			var p := Vector3(x_face - side * 0.02, y, z)
			# cornice in pietra, davanzale, vetro, telaio a croce
			Forme.mi(b, Forme.rbox(0.1, 1.7, 1.15, 0.03), stone, p)
			Forme.mi(b, Forme.box(0.06, 1.5, 0.95), glass, p - Vector3(side * 0.04, 0, 0), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(b, Forme.box(0.08, 1.5, 0.04), frame, p - Vector3(side * 0.05, 0, 0), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(b, Forme.box(0.08, 0.04, 0.95), frame, p - Vector3(side * 0.05, -0.25, 0), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(b, Forme.rbox(0.22, 0.07, 1.3, 0.02), stone, p + Vector3(-side * 0.08, -0.88, 0))
			var st := r.randf()
			if st < 0.45:
				# persiane aperte
				for sz in [-1.0, 1.0]:
					Forme.mi(b, Forme.box(0.04, 1.55, 0.5), shutter, p + Vector3(-side * 0.32, 0, sz * 0.62), Vector3(0, side * sz * 60.0, 0), Vector3.ONE, false)
			elif st < 0.65:
				# persiane chiuse
				Forme.mi(b, Forme.box(0.04, 1.55, 0.98), shutter, p - Vector3(side * 0.1, 0, 0), Vector3.ZERO, Vector3.ONE, false)
			elif st < 0.75 and fy > 0:
				# condizionatore appeso sotto la finestra (classico)
				var ac := Forme.mat("condizionatore", "plastica_auto", {"albedo_color": Color(0.9, 0.9, 0.88), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
				Forme.mi(b, Forme.rbox(0.3, 0.55, 0.8, 0.04), ac, p + Vector3(-side * 0.2, -1.3, 0.1))
				Forme.mi(b, Forme.cyl(0.18, 0.18, 0.02, 20), rail, p + Vector3(-side * 0.36, -1.3, 0.1), Vector3(0, 0, 90), Vector3.ONE, false)
			if balcony:
				Forme.mi(b, Forme.rbox(0.9, 0.12, 1.6, 0.03), stone, p + Vector3(-side * 0.45, -0.85, 0))
				var rp := [p + Vector3(0, -0.2, -0.78), p + Vector3(-side * 0.86, -0.2, -0.78), p + Vector3(-side * 0.86, -0.2, 0.78), p + Vector3(0, -0.2, 0.78)]
				Forme.mi(b, Forme.tube("", rp, 0.025, 6), rail)
				for k in 9:
					var zz := -0.75 + float(k) * 0.1875
					Forme.mi(b, Forme.box(0.015, 0.6, 0.015), rail, p + Vector3(-side * 0.86, -0.5, zz), Vector3.ZERO, Vector3.ONE, false)
				if r.randf() < 0.4:
					var pot := Forme.mat("vaso_cotto", "", {"albedo_color": Color(0.7, 0.35, 0.2), "roughness": 0.8})
					var fl := Forme.mat("fogliame_geranio", "fogliame", {"albedo_color": Color(1.0, 0.6, 0.6)})
					Forme.mi(b, Forme.cyl(0.14, 0.1, 0.22, 10), pot, p + Vector3(-side * 0.6, -0.68, 0.5))
					Forme.mi(b, Forme.sphere(0.2, 10), fl, p + Vector3(-side * 0.6, -0.45, 0.5), Vector3.ZERO, Vector3(1, 0.7, 1))
	# panni stesi tra due finestre (a volte)
	if r.randf() < 0.45 and nwin >= 2:
		var cy := 3.6 + float(r.randi_range(0, floors - 1)) * fh + 0.4
		var za := z0 - 0.5 - step * 0.5
		var zb := z0 - 0.5 - step * 1.5
		Forme.mi(b, Forme.box(0.01, 0.01, absf(za - zb)), rail, Vector3(x_face - side * 0.5, cy, (za + zb) * 0.5), Vector3.ZERO, Vector3.ONE, false)
		var cols := [Color(0.9, 0.2, 0.2), Color(0.95, 0.95, 0.95), Color(0.2, 0.4, 0.9), Color(0.95, 0.85, 0.2), Color(0.95, 0.5, 0.7)]
		var k2 := 0
		var zz2 := za - 0.2
		while zz2 > zb + 0.2:
			var cm := Forme.mat("panno_%d" % (k2 % 5), "pile", {"albedo_color": cols[k2 % 5], "cull_mode": BaseMaterial3D.CULL_DISABLED})
			var pw := r.randf_range(0.25, 0.5)
			var ph := r.randf_range(0.35, 0.7)
			Forme.mi(b, Forme.box(0.01, ph, pw), cm, Vector3(x_face - side * 0.5, cy - ph * 0.5, zz2 - pw * 0.5), Vector3.ZERO, Vector3.ONE, false)
			zz2 -= pw + 0.12
			k2 += 1
	# cornicione e tetto
	Forme.mi(b, Forme.rbox(0.5, 0.35, w - 0.1, 0.08), stone, Vector3(x_face - side * 0.12, h - 0.1, cz))
	var tiles := Forme.mat("tegole", "mattoni", {"albedo_color": Color(0.85, 0.45, 0.32), "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6)})
	Forme.mi(b, Forme.box(dep, 0.5, w - 0.2), tiles, Vector3(cx, h + 0.2, cz), Vector3(0, 0, side * -8.0))
	if r.randf() < 0.6:
		var dish := Forme.mat("parabola", "", {"albedo_color": Color(0.85, 0.85, 0.85), "roughness": 0.4})
		Forme.mi(b, Forme.lathe("parabola", Forme.pts([[0.0, 0.0], [0.3, 0.08], [0.34, 0.1], [0.3, 0.09], [0.0, 0.02]]), 20), dish, Vector3(x_face + side * 0.8, h + 0.7, cz + 1.0), Vector3(0, 0, side * -60.0))
	return h
