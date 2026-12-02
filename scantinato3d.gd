extends RefCounted
# Sfondo della pagina "SCEGLI IL LIVELLO": uno scantinato, una bomba su una cassa di legno.
# Il figlio, in ginocchio, prova a disinnescarla con le tronchesi che tremano;
# la mamma, piegata accanto a lui, gli urla nell'orecchio. Lampadina che oscilla, timer rosso.
#   var info := Scantinato.build(root, origine)   ->  dizionario con i pezzi da animare
#   Scantinato.animate(info, t, delta)

const Forme := preload("res://forme.gd")
const Persona := preload("res://persona.gd")

const SHOUTS := ["TAGLIA IL ROSSO!", "NO, IL BLU!!", "HAI MANGIATO?!", "TI SEI COPERTO?!", "SUDI! TI AMMALI!", "CHIAMA LA ZIA!", "IL VERDE! IL VERDE!"]


static func build(root: Node3D, o: Vector3) -> Dictionary:
	var info := {}
	var concrete := Forme.mat("cemento", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.5, 0.48, 0.46)})
	var brick := Forme.mat("mattoni_scantinato", "mattoni", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0), "albedo_color": Color(0.75, 0.68, 0.62)})
	var plaster := Forme.mat("muro_scantinato", "intonaco_vecchio", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.62, 0.6, 0.55)})
	var wood := Forme.mat("cassa_bomba", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(2.5, 2.5, 2.5), "albedo_color": Color(0.85, 0.7, 0.5)})
	var iron := Forme.mat("tubi_scantinato", "", {"albedo_color": Color(0.22, 0.2, 0.19), "metallic": 0.7, "roughness": 0.5})
	var dyn := Forme.mat("dinamite", "", {"albedo_color": Color(0.7, 0.07, 0.05), "roughness": 0.65})
	var tape := Forme.mat("nastro_nero", "", {"albedo_color": Color(0.03, 0.03, 0.03), "roughness": 0.4})
	var box := Forme.mat("scatola_timer", "", {"albedo_color": Color(0.05, 0.05, 0.06), "roughness": 0.35})
	var bulb_m := Forme.mat("lampadina_nuda", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.85, 0.6), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.5), "emission_energy_multiplier": 6.0})
	var led_m := Forme.mat("led_rosso", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.1, 0.05), "emission_enabled": true, "emission": Color(1, 0.05, 0.02), "emission_energy_multiplier": 6.0})
	# stanza
	Forme.mi(root, Forme.box(7.0, 0.2, 7.0), concrete, o + Vector3(0, -0.1, -0.5))
	Forme.mi(root, Forme.box(7.0, 0.2, 7.0), concrete, o + Vector3(0, 3.1, -0.5))
	Forme.mi(root, Forme.box(7.0, 3.2, 0.3), brick, o + Vector3(0, 1.5, -2.6))
	Forme.mi(root, Forme.box(0.3, 3.2, 7.0), brick, o + Vector3(-3.2, 1.5, -0.5))
	Forme.mi(root, Forme.box(0.3, 3.2, 7.0), plaster, o + Vector3(3.2, 1.5, -0.5))
	Forme.mi(root, Forme.box(7.0, 3.2, 0.3), plaster, o + Vector3(0, 1.5, 3.4))
	# tubi lungo il muro di fondo e una mensola con barattoli
	for i in 2:
		Forme.mi(root, Forme.cyl(0.05, 0.05, 6.4, 12), iron, o + Vector3(0, 2.55 + float(i) * 0.16, -2.38), Vector3(0, 0, 90))
	Forme.mi(root, Forme.box(1.4, 0.04, 0.3), wood, o + Vector3(-1.6, 1.5, -2.3))
	for i in 5:
		var jar := Forme.mat("barattolo%d" % i, "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": [Color(0.8, 0.4, 0.1, 0.7), Color(0.6, 0.1, 0.1, 0.8), Color(0.9, 0.8, 0.3, 0.7), Color(0.3, 0.5, 0.2, 0.75), Color(0.8, 0.5, 0.2, 0.7)][i], "roughness": 0.1})
		Forme.mi(root, Forme.cyl(0.07, 0.07, 0.2, 16), jar, o + Vector3(-2.15 + float(i) * 0.26, 1.62, -2.3))
	# cassa di legno con la bomba
	Forme.mi(root, Forme.box(0.95, 0.55, 0.6), wood, o + Vector3(0, 0.275, -0.3))
	for x in [-0.46, 0.46]:
		var xx: float = x
		Forme.mi(root, Forme.box(0.04, 0.57, 0.62), wood, o + Vector3(xx, 0.275, -0.3))
	var top := o + Vector3(0, 0.55, -0.3)
	for row in 2:
		for i in 3:
			var p := top + Vector3(-0.08 + float(i) * 0.075, 0.035 + float(row) * 0.065, float(row) * 0.03 - 0.02)
			Forme.mi(root, Forme.cyl(0.036, 0.036, 0.34, 16), dyn, p, Vector3(0, 0, 90))
	for x in [-0.12, 0.12]:
		var xx: float = x
		Forme.mi(root, Forme.cyl(0.1, 0.1, 0.03, 20), tape, top + Vector3(xx, 0.07, -0.005), Vector3(0, 0, 90), Vector3(1.0, 1.0, 0.82))
	var timer_pos := top + Vector3(0.0, 0.2, 0.06)
	Forme.mi(root, Forme.box(0.2, 0.08, 0.1), box, timer_pos, Vector3(-25, 0, 0))
	var tl := Label3D.new()
	Forme.put(tl, {"text": "00:59", "font_size": 64, "pixel_size": 0.0016, "modulate": Color(2.2, 0.15, 0.1), "shaded": false, "outline_size": 0, "double_sided": false})
	tl.position = timer_pos + Vector3(0, 0.022, 0.05)
	tl.rotation_degrees = Vector3(-25, 0, 0)
	root.add_child(tl)
	info["timer"] = tl
	info["led"] = Forme.mi(root, Forme.sphere(0.012, 8), led_m, timer_pos + Vector3(0.08, 0.04, 0.03), Vector3.ZERO, Vector3.ONE, false)
	# fili colorati dal timer ai candelotti
	var cols := [Color(0.85, 0.05, 0.05), Color(0.1, 0.3, 0.9), Color(0.1, 0.6, 0.15), Color(0.95, 0.8, 0.1)]
	for k in cols.size():
		var wm := Forme.mat("filo_bomba%d" % k, "", {"albedo_color": cols[k], "roughness": 0.45})
		var a := timer_pos + Vector3(-0.07 + float(k) * 0.045, -0.03, 0.03)
		var b := top + Vector3(-0.16 + float(k) * 0.1, 0.09, 0.09)
		var mid := (a + b) * 0.5 + Vector3(0, 0.05, 0.08 + float(k % 2) * 0.04)
		_wire(root, wm, [a, mid, b])
	var red := OmniLight3D.new()
	red.position = timer_pos + Vector3(0, 0.06, 0.1)
	Forme.put(red, {"light_color": Color(1, 0.1, 0.05), "light_energy": 0.0, "omni_range": 1.6, "shadow_enabled": false})
	root.add_child(red)
	info["red"] = red
	# lampadina nuda appesa al filo, che oscilla
	var piv := Node3D.new()
	piv.position = o + Vector3(0.1, 3.0, -0.25)
	root.add_child(piv)
	Forme.mi(piv, Forme.cyl(0.006, 0.006, 1.0, 6), tape, Vector3(0, -0.5, 0))
	Forme.mi(piv, Forme.cyl(0.03, 0.03, 0.06, 12), iron, Vector3(0, -1.02, 0))
	Forme.mi(piv, Forme.sphere(0.05, 14), bulb_m, Vector3(0, -1.09, 0), Vector3.ZERO, Vector3(1.0, 1.25, 1.0), false)
	var bl := OmniLight3D.new()
	bl.position = Vector3(0, -1.15, 0)
	Forme.put(bl, {"light_color": Color(1.0, 0.78, 0.5), "light_energy": 2.2, "omni_range": 6.5, "omni_attenuation": 1.2, "shadow_enabled": true, "shadow_blur": 1.2, "light_size": 0.05, "light_volumetric_fog_energy": 1.2})
	piv.add_child(bl)
	info["bulb"] = piv
	# luce fredda da una finestrella in alto (contrasto)
	var cold := OmniLight3D.new()
	cold.position = o + Vector3(-2.6, 2.6, 1.2)
	Forme.put(cold, {"light_color": Color(0.45, 0.55, 0.9), "light_energy": 0.6, "omni_range": 5.0, "shadow_enabled": false})
	root.add_child(cold)
	# il figlio in ginocchio davanti alla cassa, la mamma piegata accanto a lui
	var son = Persona.new("figlio", "bomba")
	son.position = o + Vector3(0.0, 0.0, 0.42)
	son.rotation.y = PI
	root.add_child(son)
	var mom = Persona.new("mamma", "orecchio")
	var mp := o + Vector3(0.62, 0.0, 0.85)
	mom.position = mp
	var target := o + Vector3(0.0, 1.0, 0.2)
	mom.rotation.y = atan2(target.x - mp.x, target.z - mp.z)
	root.add_child(mom)
	info["son"] = son
	info["mom"] = mom
	var shout := Label3D.new()
	Forme.put(shout, {"font": load("res://assets/font/Poppins-Bold.ttf"), "font_size": 96, "pixel_size": 0.0015, "outline_size": 22,
		"modulate": Color(1.0, 0.95, 0.85), "outline_modulate": Color(0.55, 0.08, 0.05), "billboard": BaseMaterial3D.BILLBOARD_ENABLED, "no_depth_test": true, "text": SHOUTS[0]})
	root.add_child(shout)
	info["shout"] = shout
	info["shout_i"] = 0
	info["last"] = -10.0
	# inquadratura di lato: bomba a sinistra, figlio di profilo, mamma dietro di lui che si sporge
	info["cam_pos"] = o + Vector3(-2.75, 1.75, 0.45)
	info["cam_target"] = o + Vector3(0.2, 0.62, 0.18)
	return info


static func _wire(root: Node3D, m: Material, pts: Array) -> void:
	# curva morbida (Catmull-Rom) fatta di tanti pezzetti
	var prev: Vector3 = pts[0]
	for i in 12:
		var u := float(i + 1) / 12.0
		var p := _bez(pts[0], pts[1], pts[2], u)
		var mi := Forme.mi(root, Forme.cyl(0.005, 0.005, 1.0, 6), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		var y := (p - prev)
		var ref := Vector3.FORWARD if absf(y.normalized().dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
		var x := y.normalized().cross(ref).normalized()
		var z := x.cross(y.normalized()).normalized()
		mi.transform = Transform3D(Basis(x, y, z), (p + prev) * 0.5)
		prev = p


static func _bez(a: Vector3, b: Vector3, c: Vector3, u: float) -> Vector3:
	return a * (1.0 - u) * (1.0 - u) + b * 2.0 * u * (1.0 - u) + c * u * u


static func animate(info: Dictionary, t: float, delta: float) -> void:
	(info["son"] as Node3D).call("animate", delta)
	var mom: Node3D = info["mom"]
	mom.call("animate", delta)
	# lampadina che oscilla
	(info["bulb"] as Node3D).rotation = Vector3(sin(t * 1.3) * 0.08, 0.0, sin(t * 0.9) * 0.1)
	# timer che scende da 59 a 0 e ricomincia (lampeggia negli ultimi secondi)
	var left := 59 - int(fmod(t, 60.0))
	var tl: Label3D = info["timer"]
	tl.text = "00:%02d" % left
	var blink := fmod(t, 1.0) < 0.5
	tl.visible = blink or left > 10
	(info["led"] as Node3D).visible = blink
	(info["red"] as OmniLight3D).light_energy = 0.6 if blink else 0.05
	# fumetto dell'urlo vicino alla bocca della mamma
	var shout: Label3D = info["shout"]
	var s: float = mom.get("shout")
	if s > 0.5 and t - float(info["last"]) > 1.6:
		info["last"] = t
		info["shout_i"] = (int(info["shout_i"]) + 1) % SHOUTS.size()
		shout.text = SHOUTS[int(info["shout_i"])]
	var age := t - float(info["last"])
	var head: Vector3 = mom.get("head_world")
	# a destra della sua testa, sotto il titolo, con un tremolio quando urla
	shout.position = head + Vector3(-0.2, 0.02 + age * 0.06, 0.95) + Vector3(sin(t * 40.0), cos(t * 37.0), 0) * 0.01 * s
	shout.scale = Vector3.ONE * (0.6 + 0.4 * clampf(age * 6.0, 0.0, 1.0))
	shout.modulate.a = clampf(1.8 - age, 0.0, 1.0)
	shout.outline_modulate.a = shout.modulate.a
