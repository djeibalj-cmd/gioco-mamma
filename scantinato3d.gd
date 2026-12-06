extends RefCounted
# Sfondo della pagina "SCEGLI IL LIVELLO": inquadratura ravvicinata su un banco da lavoro in uno
# scantinato. Al centro la bomba (candelotti di dinamite, nastro isolante, scheda elettronica,
# timer a display rosso, batteria, fili colorati, detonatori). Il figlio, seduto al banco, sta per
# tagliare un filo con le tronchesi che tremano; la mamma, in piedi accanto, gli urla nell'orecchio.
# I personaggi sono Giulia del livello 2 nelle varianti "figlio" e "mamma" (ragazza.gd).
#   var info := Scantinato.build(root, origine)
#   Scantinato.animate(info, t, delta)

const Forme := preload("res://forme.gd")
const Ragazza := preload("res://ragazza.gd")

const SHOUTS := ["TAGLIA IL ROSSO!", "NO, IL BLU!!", "HAI MANGIATO?!", "TI SEI COPERTO?!", "SUDI! TI AMMALI!", "CHIAMA LA ZIA!", "IL VERDE! IL VERDE!"]
const TOP := 0.772          # piano del banco (come il tavolo di Giulia)
const BOMB := Vector3(0.0, TOP, 0.43)
const RED_WIRE := Vector3(0.15, 0.89, 0.51)      # punto dell'ansa del filo rosso (coordinate della scena)


static func build(root: Node3D, o: Vector3) -> Dictionary:
	var info := {}
	var M := _materials()
	# stanza: si intravede appena, sfocata (muro di mattoni, mensole, tubi, finestrella)
	Forme.mi(root, Forme.box(6.0, 0.2, 6.0), M["cemento"], o + Vector3(0, -0.1, 0.5))
	Forme.mi(root, Forme.box(6.0, 3.4, 0.3), M["mattoni"], o + Vector3(0, 1.6, -1.35))
	Forme.mi(root, Forme.box(0.3, 3.4, 6.0), M["mattoni"], o + Vector3(-2.2, 1.6, 0.5))
	Forme.mi(root, Forme.box(0.3, 3.4, 6.0), M["muro"], o + Vector3(2.2, 1.6, 0.5))
	for i in 2:
		Forme.mi(root, Forme.cyl(0.05, 0.05, 6.0, 14), M["ferro"], o + Vector3(0, 2.35 + float(i) * 0.15, -1.13), Vector3(0, 0, 90))
	for k in 2:
		Forme.mi(root, Forme.box(1.3, 0.04, 0.3), M["legno"], o + Vector3(-1.1 + float(k) * 2.1, 1.35 + float(k) * 0.25, -1.08))
		for i in 6:
			var jc: Color = [Color(0.8, 0.4, 0.1, 0.75), Color(0.6, 0.1, 0.1, 0.8), Color(0.9, 0.8, 0.3, 0.7), Color(0.3, 0.5, 0.2, 0.75)][(i + k) % 4]
			var jar := Forme.mat("barattolo_%d_%d" % [k, i], "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": jc, "roughness": 0.08, "metallic_specular": 0.8})
			Forme.mi(root, Forme.cyl(0.06, 0.06, 0.18 + 0.04 * float(i % 2), 18), jar, o + Vector3(-1.6 + float(k) * 2.1 + float(i) * 0.19, 1.47 + float(k) * 0.25, -1.08))
	Forme.mi(root, Forme.quad(0.7, 0.35), M["notte"], o + Vector3(1.2, 2.55, -1.19))
	var moon := OmniLight3D.new()
	moon.position = o + Vector3(1.2, 2.3, -0.8)
	Forme.put(moon, {"light_color": Color(0.45, 0.6, 1.0), "light_energy": 0.8, "omni_range": 3.0, "shadow_enabled": false, "light_volumetric_fog_energy": 1.5})
	root.add_child(moon)
	# banco da lavoro e qualche attrezzo
	Forme.mi(root, Forme.box(1.6, 0.06, 0.78), M["banco"], o + Vector3(0, TOP - 0.03, 0.5))
	Forme.mi(root, Forme.box(1.6, 0.6, 0.04), M["banco"], o + Vector3(0, TOP - 0.36, 0.88))
	Forme.mi(root, Forme.box(0.16, 0.02, 0.05), M["ferro"], o + Vector3(-0.52, TOP + 0.01, 0.6), Vector3(0, 25, 0))
	Forme.mi(root, Forme.cyl(0.012, 0.014, 0.1, 12), M["manico"], o + Vector3(-0.43, TOP + 0.012, 0.64), Vector3(0, 25, 90))
	Forme.mi(root, Forme.cyl(0.035, 0.035, 0.02, 20), M["nastro"], o + Vector3(0.5, TOP + 0.01, 0.62))
	Forme.mi(root, Forme.cyl(0.018, 0.018, 0.022, 16), M["legno"], o + Vector3(0.5, TOP + 0.011, 0.62))
	# --- la bomba
	_bomb(root, o + BOMB, M, info)
	# --- lampada da officina sopra la bomba, che oscilla
	var piv := Node3D.new()
	piv.position = o + Vector3(0.05, 2.6, 0.3)
	root.add_child(piv)
	Forme.mi(piv, Forme.cyl(0.005, 0.005, 0.65, 6), M["nastro"], Vector3(0, -0.325, 0))
	Forme.mi(piv, Forme.lathe("paralume_officina", Forme.pts([[0.02, 0.0], [0.03, -0.02], [0.17, -0.16], [0.175, -0.165], [0.165, -0.165], [0.025, -0.025], [0.0, -0.02]]), 32), M["paralume"], Vector3(0, -0.65, 0))
	Forme.mi(piv, Forme.sphere(0.04, 14), M["lampadina"], Vector3(0, -0.75, 0), Vector3.ZERO, Vector3(1.0, 1.2, 1.0), false)
	var key := SpotLight3D.new()
	key.position = Vector3(0, -0.75, 0)
	key.rotation_degrees = Vector3(-90, 0, 0)
	Forme.put(key, {"light_color": Color(1.0, 0.9, 0.76), "light_energy": 5.0, "spot_range": 3.5, "spot_angle": 50.0, "spot_attenuation": 0.8,
		"shadow_enabled": true, "shadow_blur": 1.0, "light_size": 0.05, "light_volumetric_fog_energy": 1.2})
	piv.add_child(key)
	info["lamp"] = piv
	# luce di contorno fredda da dietro (stacca le teste dallo sfondo) e un riempimento morbido davanti
	var rim := OmniLight3D.new()
	rim.position = o + Vector3(-0.6, 1.7, -0.6)
	Forme.put(rim, {"light_color": Color(0.5, 0.62, 1.0), "light_energy": 1.4, "omni_range": 2.2, "shadow_enabled": false, "light_volumetric_fog_energy": 0.4})
	root.add_child(rim)
	var fill := OmniLight3D.new()
	fill.position = o + Vector3(-0.3, 1.25, 1.4)
	Forme.put(fill, {"light_color": Color(0.95, 0.92, 1.0), "light_energy": 0.9, "omni_range": 2.8, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	root.add_child(fill)
	# --- il figlio seduto al banco, la mamma in piedi accanto che si sporge verso il suo orecchio
	var son = Ragazza.new()
	son.variant = "figlio"
	son.modello = "figlio"
	son.position = o
	son.bomb_local = BOMB + Vector3(0, 0.07, 0)
	root.add_child(son)
	son.set_mode("bomba")
	var mom = Ragazza.new()
	mom.variant = "mamma"
	mom.modello = "mamma"
	mom.modello_piedi = true
	var mp := o + Vector3(0.5, 0.03, 0.1)
	mom.position = mp
	mom.rotation.y = deg_to_rad(-36.0)       # girata verso di lui ma anche verso di noi: si vede la faccia
	root.add_child(mom)
	mom.grab_local = mom.to_local(son.to_global(Vector3(0.16, 1.0, 0.03)))      # mano sulla spalla vicina
	son.l_override = _left_grip()                                               # pugno sulle tronchesi, ganasce sul filo rosso
	mom.set_mode("urla")
	# gonna lunga della mamma (sotto il busto)
	if not Ragazza.UmanoVero.esiste("mamma"):
		Forme.mi(root, Forme.lathe("gonna_mamma_lunga", Forme.pts([[0.0, 0.0], [0.27, 0.0], [0.24, 0.35], [0.19, 0.6], [0.16, 0.72], [0.0, 0.73]]), 28, 0.0, 0.04, 9), M["gonna"], mp + Vector3(0, -0.13, 0))
	info["son"] = son
	info["mom"] = mom
	var shout := Label3D.new()
	Forme.put(shout, {"font": load("res://assets/font/Poppins-Bold.ttf"), "font_size": 96, "pixel_size": 0.0009, "outline_size": 22,
		"modulate": Color(1.0, 0.95, 0.85), "outline_modulate": Color(0.55, 0.08, 0.05), "billboard": BaseMaterial3D.BILLBOARD_ENABLED, "no_depth_test": false, "text": SHOUTS[0],
		"alpha_cut": Label3D.ALPHA_CUT_DISCARD})     # scrive la profondita': la sfocatura non la confonde col muro
	root.add_child(shout)
	info["shout"] = shout
	info["shout_i"] = 0
	info["last"] = -10.0
	info["cam_pos"] = o + Vector3(0.03, 1.45, 1.55)
	info["cam_target"] = o + Vector3(0.06, 0.97, 0.43)
	return info


static func _materials() -> Dictionary:
	var M := {}
	M["cemento"] = Forme.mat("cemento", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.7, 0.7, 0.7), "albedo_color": Color(0.45, 0.43, 0.41)})
	M["mattoni"] = Forme.mat("mattoni_scantinato", "mattoni", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2), "albedo_color": Color(0.7, 0.62, 0.56)})
	M["muro"] = Forme.mat("muro_scantinato", "intonaco_vecchio", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.6, 0.58, 0.53)})
	M["legno"] = Forme.mat("legno_scantinato", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(2.5, 2.5, 2.5), "albedo_color": Color(0.85, 0.7, 0.5)})
	M["banco"] = Forme.mat("banco_lavoro", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2), "albedo_color": Color(0.62, 0.5, 0.38)})
	M["ferro"] = Forme.mat("tubi_scantinato", "", {"albedo_color": Color(0.22, 0.2, 0.19), "metallic": 0.7, "roughness": 0.45})
	M["manico"] = Forme.mat("manico_cacciavite", "", {"albedo_color": Color(0.9, 0.7, 0.1), "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["nastro"] = Forme.mat("nastro_nero", "", {"albedo_color": Color(0.025, 0.025, 0.028), "roughness": 0.28, "metallic_specular": 0.6})
	M["notte"] = Forme.mat("finestrella_notte", "notte2", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.6, 0.65, 0.8), "uv1_scale": Vector3(0.4, 0.3, 1)})
	M["paralume"] = Forme.mat("paralume_officina", "", {"albedo_color": Color(0.12, 0.25, 0.18), "metallic": 0.6, "roughness": 0.35, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["lampadina"] = Forme.mat("lampadina_officina", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.85, 0.6), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.5), "emission_energy_multiplier": 5.0})
	M["gonna"] = Forme.mat("gonna_mamma_lunga", "velluto", {"albedo_color": Color(0.16, 0.1, 0.14), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["dinamite"] = Forme.mat("dinamite", "dinamite", {})
	M["carta_fondo"] = Forme.mat("fondo_candelotto", "", {"albedo_color": Color(0.85, 0.76, 0.6), "roughness": 0.9})
	M["tavoletta"] = Forme.mat("tavoletta_bomba", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(0.75, 0.6, 0.42)})
	M["scheda"] = Forme.mat("scheda", "scheda", {})
	M["plastica_nera"] = Forme.mat("plastica_timer", "", {"albedo_color": Color(0.035, 0.035, 0.04), "roughness": 0.35, "clearcoat_enabled": true, "clearcoat": 0.4})
	M["vetro_display"] = Forme.mat("vetro_display", "", {"albedo_color": Color(0.12, 0.0, 0.0), "roughness": 0.05, "metallic_specular": 1.0})
	M["chip"] = Forme.mat("chip", "", {"albedo_color": Color(0.04, 0.04, 0.045), "roughness": 0.4})
	M["piedino"] = Forme.mat("piedino", "", {"albedo_color": Color(0.8, 0.8, 0.82), "metallic": 1.0, "roughness": 0.2})
	M["condensatore"] = Forme.mat("condensatore", "", {"albedo_color": Color(0.1, 0.2, 0.55), "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.6})
	M["resistenza"] = Forme.mat("resistenza", "", {"albedo_color": Color(0.85, 0.75, 0.55), "roughness": 0.5})
	M["batteria_a"] = Forme.mat("batteria_nera", "", {"albedo_color": Color(0.05, 0.05, 0.06), "metallic": 0.3, "roughness": 0.3})
	M["batteria_b"] = Forme.mat("batteria_oro", "", {"albedo_color": Color(0.85, 0.6, 0.15), "metallic": 0.6, "roughness": 0.3})
	M["alluminio"] = Forme.mat("detonatore", "", {"albedo_color": Color(0.8, 0.8, 0.82), "metallic": 1.0, "roughness": 0.25})
	M["rame"] = Forme.mat("rame_filo", "", {"albedo_color": Color(0.95, 0.55, 0.3), "metallic": 1.0, "roughness": 0.25})
	M["led"] = Forme.mat("led_rosso", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.1, 0.05), "emission_enabled": true, "emission": Color(1, 0.05, 0.02), "emission_energy_multiplier": 6.0})
	M["led_spento"] = Forme.mat("led_spento", "", {"albedo_color": Color(0.3, 0.02, 0.02), "roughness": 0.1})
	M["manici"] = Forme.mat("manici_tronchesi", "", {"albedo_color": Color(0.75, 0.05, 0.05), "roughness": 0.45})
	M["acciaio"] = Forme.mat("acciaio_tronchesi", "", {"albedo_color": Color(0.72, 0.72, 0.75), "metallic": 1.0, "roughness": 0.22})
	return M


# Tubo liscio lungo una curva (per i fili elettrici).
static func _tube(pts: Array, r: float, seg: int = 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var tng: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var ref := Vector3.UP if absf(tng.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var nx := tng.cross(ref).normalized()
		var ny := tng.cross(nx).normalized()
		var ring: Array = []
		for k in seg:
			var a := TAU * float(k) / float(seg)
			var nrm := nx * cos(a) + ny * sin(a)
			ring.append([p + nrm * r, nrm])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in seg:
			var k1 := (k + 1) % seg
			for v in [rings[i][k], rings[i + 1][k], rings[i][k1], rings[i][k1], rings[i + 1][k], rings[i + 1][k1]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
	return st.commit()


static func _curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int = 24) -> Array:
	var out: Array = []
	for i in n + 1:
		var u := float(i) / float(n)
		var iu := 1.0 - u
		out.append(a * iu * iu * iu + b * 3.0 * iu * iu * u + c * 3.0 * iu * u * u + d * u * u * u)
	return out


static func _bomb(root: Node3D, b: Vector3, M: Dictionary, info: Dictionary) -> void:
	# tavoletta di legno di base
	Forme.mi(root, Forme.box(0.36, 0.014, 0.2), M["tavoletta"], b + Vector3(0, 0.007, 0))
	# 5 candelotti: 3 sotto, 2 sopra, sdraiati lungo X
	var sticks: Array = []
	for row in 2:
		var n := 3 if row == 0 else 2
		for i in n:
			var z := (-0.046 + float(i) * 0.046) if row == 0 else (-0.023 + float(i) * 0.046)
			var p := b + Vector3(0, 0.014 + 0.023 + float(row) * 0.04, z)
			Forme.mi(root, Forme.cyl(0.023, 0.023, 0.27, 28), M["dinamite"], p, Vector3(0, 0, 90))
			for s in [-1.0, 1.0]:
				var sd: float = s
				Forme.mi(root, Forme.cyl(0.0215, 0.0215, 0.004, 24), M["carta_fondo"], p + Vector3(sd * 0.1355, 0, 0), Vector3(0, 0, 90))
			sticks.append(p)
	# due giri di nastro isolante attorno al fascio
	for x in [-0.075, 0.075]:
		var xx: float = x
		Forme.mi(root, Forme.cyl(1.0, 1.0, 0.032, 40), M["nastro"], b + Vector3(xx, 0.06, 0.0), Vector3(0, 0, 90), Vector3(0.058, 1.0, 0.078))
	# detonatori argentati infilati nei candelotti di destra
	var dets: Array = []
	for k in 3:
		var sp: Vector3 = sticks[k]
		var dp := sp + Vector3(0.152, 0.0, 0.0)
		Forme.mi(root, Forme.cyl(0.0055, 0.0055, 0.04, 14), M["alluminio"], dp, Vector3(0, 0, 90))
		dets.append(dp + Vector3(0.02, 0, 0))
	# scheda elettronica sopra il fascio, con componenti
	var pcb := b + Vector3(-0.045, 0.118, 0.0)
	Forme.mi(root, Forme.box(0.15, 0.004, 0.1), M["scheda"], pcb)
	for i in 3:
		var cp := pcb + Vector3(-0.05 + float(i) * 0.035, 0.005, -0.028)
		Forme.mi(root, Forme.box(0.024, 0.005, 0.014), M["chip"], cp)
		for k in 4:
			for s in [-1.0, 1.0]:
				var sd: float = s
				Forme.mi(root, Forme.box(0.002, 0.002, 0.004), M["piedino"], cp + Vector3(-0.009 + float(k) * 0.006, -0.001, sd * 0.009), Vector3.ZERO, Vector3.ONE, false)
	for i in 2:
		Forme.mi(root, Forme.cyl(0.006, 0.006, 0.018, 14), M["condensatore"], pcb + Vector3(0.045 + float(i) * 0.016, 0.011, 0.03))
	for i in 3:
		Forme.mi(root, Forme.cyl(0.0022, 0.0022, 0.012, 8), M["resistenza"], pcb + Vector3(-0.055 + float(i) * 0.012, 0.004, 0.035), Vector3(0, 0, 90))
	# timer: scatola nera con display rosso, viti, LED
	var tp := b + Vector3(0.0, 0.142, 0.058)
	var timer := Node3D.new()
	timer.position = tp
	timer.rotation_degrees = Vector3(28, 0, 0)       # display girato verso chi guarda
	root.add_child(timer)
	Forme.mi(timer, Forme.box(0.13, 0.045, 0.05), M["plastica_nera"], Vector3.ZERO)
	Forme.mi(timer, Forme.box(0.1, 0.002, 0.03), M["vetro_display"], Vector3(0, 0.0235, 0.0))
	for sx in [-0.056, 0.056]:
		for sz in [-0.019, 0.019]:
			var sxx: float = sx
			var szz: float = sz
			Forme.mi(timer, Forme.cyl(0.003, 0.003, 0.002, 10), M["piedino"], Vector3(sxx, 0.0235, szz), Vector3.ZERO, Vector3.ONE, false)
	var tl := Label3D.new()
	Forme.put(tl, {"text": "00:59", "font": load("res://assets/font/Poppins-Bold.ttf"), "font_size": 64, "pixel_size": 0.00042, "modulate": Color(3.0, 0.2, 0.12), "shaded": false, "outline_size": 0, "double_sided": false})
	tl.position = Vector3(0, 0.0252, 0.0)
	tl.rotation_degrees = Vector3(-90, 0, 0)
	timer.add_child(tl)
	info["timer"] = tl
	info["led_on"] = Forme.mi(timer, Forme.sphere(0.0038, 10), M["led"], Vector3(0.05, 0.026, 0.0), Vector3.ZERO, Vector3.ONE, false)
	info["led_off"] = Forme.mi(timer, Forme.sphere(0.0038, 10), M["led_spento"], Vector3(0.05, 0.026, 0.0), Vector3.ZERO, Vector3.ONE, false)
	var red := OmniLight3D.new()
	red.position = tp + Vector3(0, 0.05, 0.05)
	Forme.put(red, {"light_color": Color(1, 0.1, 0.05), "light_energy": 0.0, "omni_range": 0.45, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	root.add_child(red)
	info["red"] = red
	# batteria da 9V legata accanto
	var bp := b + Vector3(-0.125, 0.112, -0.03)
	Forme.mi(root, Forme.box(0.026, 0.05, 0.017), M["batteria_a"], bp + Vector3(0, -0.006, 0), Vector3(0, 0, 90))
	Forme.mi(root, Forme.box(0.026, 0.012, 0.017), M["batteria_b"], bp + Vector3(0.025, -0.006, 0), Vector3(0, 0, 90))
	# fili: dal timer ai detonatori; il rosso fa un'ansa in avanti (e' quello sotto le tronchesi)
	var wcols := [["rosso", Color(0.85, 0.04, 0.04)], ["blu", Color(0.06, 0.25, 0.9)], ["giallo", Color(0.95, 0.8, 0.08)], ["verde", Color(0.08, 0.6, 0.15)]]
	for k in wcols.size():
		var wm := Forme.mat("filo_" + str(wcols[k][0]), "", {"albedo_color": wcols[k][1], "roughness": 0.35, "clearcoat_enabled": true, "clearcoat": 0.4})
		var a := tp + Vector3(0.04 + float(k) * 0.006, -0.01, 0.02 - float(k) * 0.012)
		var d: Vector3 = dets[k % 3] + Vector3(0.0, 0.004 * float(k / 3), 0.0)
		var forward := 0.11 if k == 0 else 0.03 + 0.025 * float(k)
		var pts := _curve(a, a + Vector3(0.05, 0.03, forward), d + Vector3(0.06, 0.05, forward * 0.6), d + Vector3(0.002, 0, 0))
		Forme.mi(root, _tube(pts, 0.0028), wm, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.cyl(0.0012, 0.0012, 0.008, 6), M["rame"], d + Vector3(-0.002, 0, 0), Vector3(0, 0, 90), Vector3.ONE, false)
	var wb := Forme.mat("filo_nero", "", {"albedo_color": Color(0.05, 0.05, 0.05), "roughness": 0.35})
	Forme.mi(root, _tube(_curve(bp + Vector3(0.03, 0, 0), bp + Vector3(0.05, 0.03, 0.02), pcb + Vector3(-0.08, 0.03, 0.0), pcb + Vector3(-0.06, 0.004, 0.0)), 0.0022), wb, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	info["tronchesi_m"] = [M["manici"], M["acciaio"]]


# Presa delle tronchesi con la mano sinistra (mano "PINZA", generata da tools/mano_pinza.py):
# i manici attraversano il palmo in diagonale, uno appoggiato sul palmo e uno avvolto dalle dita;
# il pollice sta sopra; perno e ganasce escono dalla piega tra pollice e indice.
# Costanti nello spazio della mano DESTRA (+Y dita, +Z palmo, pollice +X): per la sinistra si specchia X.
const GRIP_T := Vector3(0.6872, 0.7265, 0.0)       # direzione dei manici verso le ganasce
const GRIP_A0 := Vector3(-0.03, 0.012, 0.0225)     # manico sul palmo, lato mignolo
const GRIP_A1 := Vector3(0.04, 0.086, 0.0225)      # manico sul palmo, piega pollice-indice
const GRIP_SEP := 0.021                            # il secondo manico (sotto le dita) e' piu' avanti lungo +Z
const GRIP_HR := 0.0075
const GRIP_PIVOT := Vector3(0.0537, 0.1005, 0.033)
const GRIP_JAWS := 0.035
# orientamento della mano nella scena: dita in linea con l'avambraccio, pollice in alto, palmo verso il basso e l'interno
const HAND_FINGERS := Vector3(-0.25, -0.5, 0.83)
const HAND_PALM := Vector3(-0.6, -0.7, -0.3)


static func _mir(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


static func _grip_basis() -> Basis:
	var y := HAND_FINGERS.normalized()
	var z := (HAND_PALM - y * HAND_PALM.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


static func _left_grip() -> Array:
	var b := _grip_basis()
	var tip_local := _mir(GRIP_PIVOT + GRIP_T * GRIP_JAWS)
	var wrist := RED_WIRE - b * tip_local
	return [wrist, b.y, b.z]


# capsula tra due punti (asse Y della capsula da a a b)
static func _cap(parent: Node3D, a: Vector3, b: Vector3, r0: float, mat: Material) -> MeshInstance3D:
	var mi := Forme.mi(parent, Forme.capsule(r0, a.distance_to(b) + r0 * 2.0), mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var y := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + b) * 0.5)
	return mi


# le tronchesi sono figlie della mano sinistra: si muovono con lei e non la attraversano mai
static func _attach_cutters(son, info: Dictionary) -> void:
	var mats: Array = info["tronchesi_m"]
	var hand: Node3D = son.hands[1]
	var t := _mir(GRIP_T)
	for off in [0.0, GRIP_SEP]:
		var o := Vector3(0, 0, off)
		_cap(hand, _mir(GRIP_A0) + o - t * 0.03, _mir(GRIP_A1) + o + t * 0.012, GRIP_HR, mats[0])
	var pv := _mir(GRIP_PIVOT)
	for k in 2:
		var side := Vector3(0, 0, (float(k) - 0.5) * 0.007)
		_cap(hand, pv - t * 0.018 + side, pv + t * GRIP_JAWS + side * 0.3, 0.0045, mats[1])
	var bolt := Forme.mi(hand, Forme.sphere(0.0085, 14), mats[1], pv, Vector3.ZERO, Vector3(1.0, 1.0, 1.6), false)
	info["cutters"] = bolt


static func animate(info: Dictionary, t: float, delta: float) -> void:
	var son = info["son"]
	var mom = info["mom"]
	if not info.has("cutters"):
		_attach_cutters(son, info)
	# la mamma guarda l'orecchio del figlio
	mom.look_target = (son.head as Node3D).global_transform * Vector3(0.085, 0.0, -0.01)
	Ragazza.UmanoVero.mano_su_spalla(son, mom)      # col modello vero: mano sopra la spalla vera, non dentro
	(info["lamp"] as Node3D).rotation = Vector3(sin(t * 1.1) * 0.05, 0.0, sin(t * 0.8) * 0.06)
	# timer: da 59 a 0 e ricomincia, lampeggia negli ultimi secondi
	var left := 59 - int(fmod(t, 60.0))
	var tl: Label3D = info["timer"]
	tl.text = "00:%02d" % left
	var blink := fmod(t, 1.0) < 0.5
	tl.visible = blink or left > 10
	(info["led_on"] as Node3D).visible = blink
	(info["led_off"] as Node3D).visible = not blink
	(info["red"] as OmniLight3D).light_energy = 0.12 if blink else 0.02
	# fumetto dell'urlo accanto alla bocca della mamma (va col ritmo della bocca spalancata)
	var shout: Label3D = info["shout"]
	var cyc := fmod(t, 2.3) / 2.3
	var s := clampf(sin(cyc * TAU) * 1.8, 0.0, 1.0)
	if s > 0.5 and t - float(info["last"]) > 1.6:
		info["last"] = t
		info["shout_i"] = (int(info["shout_i"]) + 1) % SHOUTS.size()
		shout.text = SHOUTS[int(info["shout_i"])]
	var age := t - float(info["last"])
	var head: Vector3 = (mom.head as Node3D).global_position
	shout.visible = false
	info["shout_text"] = shout.text
	info["shout_alpha"] = clampf(1.8 - age, 0.0, 1.0)
	info["shout_pop"] = 0.7 + 0.3 * clampf(age * 6.0, 0.0, 1.0)
	info["shout_shake"] = s
	info["mouth"] = (mom.head as Node3D).global_transform * Vector3(0.0, -0.06, 0.1)
