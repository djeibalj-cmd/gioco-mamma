extends RefCounted
# L'ufficio del colloquio (livello 4): ultimo piano di un palazzo direzionale del "Gruppo Vettori".
# Vetrata a sinistra con le veneziane (il sole del pomeriggio entra a strisce), moquette,
# controsoffitto con i pannelli luminosi, parete di fondo in noce con la libreria dei
# raccoglitori, gli attestati, il logo dell'azienda e l'orologio che va davvero.
# Scrivania direzionale in noce con il portatile, la cartellina dei candidati, il blocco,
# la caraffa, il portapenne, la targhetta e il MIO curriculum; poltrona di pelle nera.
#
#   var info := Ufficio.build(self, QUALITY)
#   info["lancette"]: [ore, minuti, secondi] da far girare;  info["porta"]: la porta (si spalanca)
#
# Stesse coordinate del ristorante: occhi del giocatore in (0, 1.22, 0), guardo verso -Z,
# la selezionatrice siede in (0, 0, SEL_Z) dietro la scrivania (stesso tavolo del livello 2,
# cosi' tutte le sue pose funzionano uguali).

const Forme := preload("res://forme.gd")
const Sala := preload("res://sala3d.gd")
const Pub := preload("res://pub_asset.gd")

const DESK_Z := -0.66
const DESK_HALF_Z := 0.4
const DESK_HALF_X := 0.92
const TOP_Y := 0.772           # piano della scrivania
const SEL_Z := -1.38           # dove siede lei
const ROOM_X0 := -2.7
const ROOM_X1 := 2.7
const ROOM_Z0 := 1.6
const ROOM_Z1 := -3.6
const CEIL := 2.8
const DOOR_Z := -0.85          # centro della porta, sulla parete di destra
const SUN_DIR := Vector3(0.82, -0.42, 0.38)    # il sole entra dalla vetrata (da sinistra, alle spalle di lei)

static var M := {}


static func materials() -> void:
	if not M.is_empty():
		return
	Sala.materials()
	M["noce"] = Forme.mat("noce_ufficio", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0), "clearcoat_enabled": true, "clearcoat": 0.35, "clearcoat_roughness": 0.3})
	M["noce_opaco"] = Forme.mat("noce_opaco", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.0, 1.0, 1.0), "roughness": 1.0, "metallic_specular": 0.3})   # boiserie, libreria, porta: cera opaca (niente scintillii)
	M["moquette"] = Forme.mat("moquette", "moquette", {"uv1_triplanar": true, "uv1_scale": Vector3(0.55, 0.55, 0.55)})
	M["soffitto"] = Forme.mat("controsoffitto", "controsoffitto", {"uv1_triplanar": true, "uv1_scale": Vector3(0.833, 0.833, 0.833)})
	# parati effetto tessuto, grigio caldo chiaro (gli uffici di direzione)
	M["muro"] = Forme.mat("muro_ufficio", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(2.2, 2.2, 2.2), "albedo_color": Color(0.84, 0.83, 0.8), "normal_scale": 0.35})
	M["citta"] = Forme.mat("citta_giorno", "citta_giorno", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.05, 1.03, 1.0)})
	M["vetro"] = Forme.mat("vetro_ufficio", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.75, 0.82, 0.86, 0.06), "roughness": 0.05, "metallic_specular": 0.6})
	M["alluminio"] = Forme.mat("alluminio", "", {"albedo_color": Color(0.62, 0.63, 0.65), "metallic": 1.0, "roughness": 0.35})
	M["lamella"] = Forme.mat("lamella", "lamella", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	M["pelle_nera"] = Forme.mat("pelle_nera", "pelle", {"uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5), "albedo_color": Color(0.16, 0.15, 0.15), "clearcoat_enabled": true, "clearcoat": 0.08, "clearcoat_roughness": 0.7, "roughness": 1.0, "metallic_specular": 0.25})
	M["cromo"] = Forme.mat("cromo_ufficio", "", {"albedo_color": Color(0.8, 0.8, 0.82), "metallic": 1.0, "roughness": 0.16})
	M["nero_opaco"] = Forme.mat("nero_opaco", "", {"albedo_color": Color(0.04, 0.04, 0.045), "roughness": 0.55})
	M["laptop"] = Forme.mat("laptop", "", {"albedo_color": Color(0.55, 0.56, 0.58), "metallic": 0.85, "roughness": 0.3})
	M["schermo_on"] = Forme.mat("laptop_schermo", "", {"albedo_color": Color(0.05, 0.06, 0.08), "emission_enabled": true, "emission": Color(0.55, 0.7, 0.9), "emission_energy_multiplier": 0.6, "roughness": 0.1})
	M["led"] = Forme.mat("pannello_led", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 0.98, 0.94)})
	M["carta"] = Forme.mat("carta_ufficio", "", {"albedo_color": Color(0.94, 0.93, 0.9), "roughness": 0.85})
	M["cv"] = Forme.mat("curriculum", "curriculum", {"roughness": 0.8})
	M["cartellina"] = Forme.mat("cartellina", "cartellina", {"roughness": 0.7})
	M["raccoglitori"] = Forme.mat("raccoglitori", "raccoglitori", {"roughness": 0.6})
	M["attestato"] = Forme.mat("attestato", "attestato", {"roughness": 0.4})
	M["oro"] = Forme.mat("oro_ufficio", "", {"albedo_color": Color(0.8, 0.62, 0.3), "metallic": 1.0, "roughness": 0.3})
	M["quadrante"] = Forme.mat("quadrante_ufficio", "", {"albedo_color": Color(0.95, 0.94, 0.9), "roughness": 0.3})
	M["lancetta"] = Forme.mat("lancetta", "", {"albedo_color": Color(0.05, 0.05, 0.06), "roughness": 0.4})
	M["lancetta_rossa"] = Forme.mat("lancetta_rossa", "", {"albedo_color": Color(0.8, 0.08, 0.06), "roughness": 0.4})
	M["acqua"] = Sala.M["acqua"]
	M["vetro_bicchiere"] = Sala.M["vetro"]
	M["vetro_satinato"] = Forme.mat("vetro_satinato", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.9, 0.93, 0.95, 0.55), "roughness": 0.5})
	M["blu_boccione"] = Forme.mat("boccione", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(0.55, 0.75, 0.95, 0.35), "roughness": 0.05, "metallic_specular": 0.7})
	M["plastica_bianca"] = Forme.mat("plastica_bianca", "", {"albedo_color": Color(0.88, 0.88, 0.86), "roughness": 0.4})
	M["ceramica"] = Forme.mat("ceramica_ufficio", "", {"albedo_color": Color(0.92, 0.92, 0.9), "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 0.6})
	# moquette vera (ambientCG, CC0, vedi CREDITI_ASSET.md): se manca resta quella di prima
	var mq := Pub.mat_acg("Carpet012", {"uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8), "albedo_color": Color(1.05, 1.05, 1.08)}, Pub.CC0)
	if mq != null:
		M["moquette"] = mq


# ------------------------------------------------------------ costruzione

static func build(root: Node3D, quality: int) -> Dictionary:
	materials()
	var info := {"lancette": [], "porta": null, "schermo": null}
	var w := ROOM_X1 - ROOM_X0
	var d := ROOM_Z0 - ROOM_Z1
	var cx := (ROOM_X0 + ROOM_X1) * 0.5
	var cz := (ROOM_Z0 + ROOM_Z1) * 0.5
	Forme.mi(root, Forme.plane(w, d), M["moquette"], Vector3(cx, 0, cz))
	Forme.mi(root, Forme.plane(w, d), M["soffitto"], Vector3(cx, CEIL, cz), Vector3(180, 0, 0), Vector3.ONE, false)
	_ceiling_lights(root, quality)
	_back_wall(root, info)
	_window_wall(root, quality)
	_right_wall(root, info)
	# parete alle mie spalle (non si vede quasi mai, ma chiude la stanza e i riflessi)
	Forme.mi(root, Forme.box(w, CEIL, 0.1), M["muro"], Vector3(cx, CEIL * 0.5, ROOM_Z0 + 0.05))
	_desk(root, info)
	_exec_chair(root, Vector3(0, 0, SEL_Z - 0.02))
	Sala._plant(root, Vector3(ROOM_X0 + 0.45, 0, ROOM_Z1 + 0.5), 1.05, 21)
	Sala._plant(root, Vector3(ROOM_X1 - 0.4, 0, -1.75), 0.9, 33)
	_water_cooler(root, Vector3(ROOM_X1 - 0.3, 0, -2.25))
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


static func _ceiling_lights(root: Node3D, quality: int) -> void:
	for z in [-0.7, -2.6]:
		var zz: float = z
		Forme.mi(root, Forme.box(0.6, 0.02, 0.6), M["alluminio"], Vector3(0.0, CEIL - 0.005, zz), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.box(0.56, 0.01, 0.56), M["led"], Vector3(0.0, CEIL - 0.012, zz), Vector3.ZERO, Vector3.ONE, false)
	# luce morbida dall'alto (pannello sopra la scrivania) + riempimento della stanza
	var l := SpotLight3D.new()
	l.position = Vector3(0.0, CEIL - 0.05, -0.75)
	l.rotation_degrees = Vector3(-90, 0, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.96, 0.9), "light_energy": 1.6, "spot_range": 4.0, "spot_angle": 62.0, "spot_angle_attenuation": 0.8,
		"shadow_enabled": quality >= 1, "shadow_blur": 2.5, "light_size": 0.5, "light_specular": 0.3, "light_volumetric_fog_energy": 0.0})
	root.add_child(l)
	var f := OmniLight3D.new()
	f.position = Vector3(0.6, CEIL - 0.3, -2.6)
	Forme.put(f, {"light_color": Color(1.0, 0.95, 0.88), "light_energy": 0.7, "omni_range": 4.5, "omni_attenuation": 1.2, "shadow_enabled": false, "light_specular": 0.2, "light_volumetric_fog_energy": 0.0})
	root.add_child(f)


# Parete di fondo: boiserie in noce, libreria con i raccoglitori, attestati, logo, orologio.
static func _back_wall(root: Node3D, info: Dictionary) -> void:
	var z := ROOM_Z1
	var w := ROOM_X1 - ROOM_X0
	Forme.mi(root, Forme.box(w, CEIL, 0.1), M["muro"], Vector3(0, CEIL * 0.5, z - 0.05))
	# boiserie: doghe verticali in noce fino a 1.1 m, cimasa e battiscopa
	var x := ROOM_X0 + 0.1
	while x < ROOM_X1 - 0.05:
		Forme.mi(root, Forme.box(0.19, 1.1, 0.025), M["noce_opaco"], Vector3(x + 0.1, 0.55, z + 0.012), Vector3.ZERO, Vector3.ONE, false)
		x += 0.2
	Forme.mi(root, Forme.box(w, 0.04, 0.05), M["noce_opaco"], Vector3(0, 1.12, z + 0.025))
	Forme.mi(root, Forme.box(w, 0.08, 0.035), M["nero_opaco"], Vector3(0, 0.04, z + 0.03), Vector3.ZERO, Vector3.ONE, false)
	_bookcase(root, Vector3(1.48, 0, z + 0.2))
	# due attestati incorniciati a sinistra
	for i in 2:
		var p := Vector3(-1.55 + float(i) * 0.62, 1.62, z + 0.02)
		Forme.mi(root, Forme.box(0.5, 0.38, 0.03), M["nero_opaco"], p)
		Forme.mi(root, Forme.box(0.47, 0.35, 0.002), M["oro"], p + Vector3(0, 0, 0.016), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.quad(0.44, 0.32), M["attestato"], p + Vector3(0, 0, 0.0175), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(root, Forme.quad(0.46, 0.34), M["vetro"], p + Vector3(0, 0, 0.022), Vector3.ZERO, Vector3.ONE, false)
	# logo dell'azienda (inventata): tre barre in acciaio spazzolato e la scritta
	var lp := Vector3(0.02, 1.97, z + 0.03)
	for i in 3:
		Forme.mi(root, Forme.box(0.05, 0.12 + float(i) * 0.06, 0.03), M["cromo"], lp + Vector3(-0.34 + float(i) * 0.07, (0.12 + float(i) * 0.06) * 0.5 - 0.06, 0))
	var lab := Label3D.new()
	Forme.put(lab, {"text": "GRUPPO VETTORI", "font_size": 64, "pixel_size": 0.0016, "modulate": Color(0.25, 0.27, 0.3), "outline_size": 0,
		"shaded": true, "double_sided": false, "horizontal_alignment": HORIZONTAL_ALIGNMENT_LEFT, "alpha_cut": Label3D.ALPHA_CUT_OPAQUE_PREPASS})
	lab.position = lp + Vector3(-0.22, 0.01, 0.02)
	root.add_child(lab)
	var sub := Label3D.new()
	Forme.put(sub, {"text": "S.p.A.  ·  dal 1962", "font_size": 32, "pixel_size": 0.0016, "modulate": Color(0.4, 0.42, 0.45), "outline_size": 0,
		"shaded": true, "horizontal_alignment": HORIZONTAL_ALIGNMENT_LEFT, "alpha_cut": Label3D.ALPHA_CUT_OPAQUE_PREPASS})
	sub.position = lp + Vector3(-0.22, -0.065, 0.02)
	root.add_child(sub)
	info["lancette"] = _clock(root, Vector3(-0.78, 1.9, z + 0.03))


static func _bookcase(root: Node3D, c: Vector3) -> void:
	var bw := 1.6
	var bh := 2.05
	var bd := 0.36
	var wd: Material = M["noce_opaco"]
	# fianchi, cielo, base e schienale
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.box(0.035, bh, bd), wd, c + Vector3(sd * (bw * 0.5 - 0.0175), bh * 0.5, 0))
	Forme.mi(root, Forme.box(0.035, bh - 0.12, bd - 0.02), wd, c + Vector3(0, bh * 0.5 + 0.03, -0.01))
	Forme.mi(root, Forme.box(bw, 0.04, bd + 0.02), wd, c + Vector3(0, bh - 0.02, 0.0))
	Forme.mi(root, Forme.box(bw, 0.1, bd), wd, c + Vector3(0, 0.05, 0))
	Forme.mi(root, Forme.box(bw - 0.04, bh, 0.012), M["nero_opaco"], c + Vector3(0, bh * 0.5, -bd * 0.5 + 0.006))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var shelves := [0.1, 0.56, 1.02, 1.48]
	for i in shelves.size():
		var y: float = shelves[i]
		Forme.mi(root, Forme.box(bw - 0.07, 0.03, bd - 0.03), wd, c + Vector3(0, y + 0.015, 0.0), Vector3.ZERO, Vector3.ONE, false)
		# raccoglitori: una striscia di dorsi per meta' scaffale, l'altra meta' oggetti
		for half in 2:
			var hx := -bw * 0.25 + float(half) * bw * 0.5
			var fill := (i + half) % 3 != 2
			if fill:
				var bh2 := 0.32 + rng.randf_range(-0.02, 0.02)
				var bk := Forme.mi(root, Forme.box(bw * 0.5 - 0.08, bh2, bd - 0.1), M["raccoglitori"], c + Vector3(hx, y + 0.03 + bh2 * 0.5, 0.0), Vector3.ZERO, Vector3.ONE, false)
				var bm := BoxMesh.new()
				bm.size = Vector3(bw * 0.5 - 0.08, bh2, bd - 0.1)
				bk.mesh = bm
				var mat := (M["raccoglitori"] as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.uv1_offset = Vector3(rng.randf(), 0, 0)
				mat.uv1_scale = Vector3(1.8, 1.0, 1.0)
				bk.material_override = mat
			else:
				# soprammobili: vaso in ceramica e due libri sdraiati
				Forme.mi(root, Forme.lathe("vaso_libreria", Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.075, 0.08], [0.06, 0.18], [0.035, 0.22], [0.04, 0.24], [0.0, 0.24]]), 24), M["ceramica"], c + Vector3(hx - 0.12, y + 0.03, 0.0))
				var libri := Pub.modello_alto("book_encyclopedia_set_01", 0.17)
				if libri != null:
					libri.position = c + Vector3(hx + 0.17, y + 0.03, 0.0)
					root.add_child(libri)
					continue
				for k in 2:
					var bc := Forme.mat("libro%d" % k, "", {"albedo_color": [Color(0.5, 0.12, 0.1), Color(0.12, 0.2, 0.35)][k], "roughness": 0.6})
					Forme.mi(root, Forme.box(0.24, 0.035, 0.17), bc, c + Vector3(hx + 0.12, y + 0.048 + float(k) * 0.036, 0.0), Vector3(0, 8.0 - float(k) * 14.0, 0), Vector3.ONE, false)


# Orologio da parete: le lancette sono restituite per animarle (ore, minuti, secondi).
static func _clock(root: Node3D, c: Vector3) -> Array:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.165
	ring.outer_radius = 0.185
	ring.rings = 48
	ring.ring_segments = 10
	Forme.mi(root, ring, M["cromo"], c + Vector3(0, 0, 0.02), Vector3(90, 0, 0))
	Forme.mi(root, Forme.cyl(0.168, 0.168, 0.02, 48), M["quadrante"], c + Vector3(0, 0, 0.012), Vector3(90, 0, 0))
	for i in 12:
		var a := TAU * float(i) / 12.0
		var big := i % 3 == 0
		Forme.mi(root, Forme.box(0.008 if big else 0.004, 0.03 if big else 0.018, 0.003), M["lancetta"], c + Vector3(sin(a) * 0.14, cos(a) * 0.14, 0.023), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, false)
	var hands: Array = []
	var specs := [[0.08, 0.012, M["lancetta"], 0.025], [0.125, 0.008, M["lancetta"], 0.027], [0.135, 0.003, M["lancetta_rossa"], 0.029]]
	for sp in specs:
		var pivot := Node3D.new()
		pivot.position = c + Vector3(0, 0, float(sp[3]))
		root.add_child(pivot)
		var length: float = sp[0]
		Forme.mi(pivot, Forme.box(float(sp[1]), length + 0.03, 0.002), sp[2], Vector3(0, length * 0.5 - 0.015, 0), Vector3.ZERO, Vector3.ONE, false)
		hands.append(pivot)
	Forme.mi(root, Forme.cyl(0.008, 0.008, 0.008, 12), M["lancetta_rossa"], c + Vector3(0, 0, 0.031), Vector3(90, 0, 0), Vector3.ONE, false)
	Forme.mi(root, Forme.cyl(0.17, 0.17, 0.003, 48), M["vetro"], c + Vector3(0, 0, 0.036), Vector3(90, 0, 0), Vector3.ONE, false)
	return hands


# Vetrata a tutta altezza sulla parete di sinistra, con le veneziane abbassate a meta'.
static func _window_wall(root: Node3D, quality: int) -> void:
	var x := ROOM_X0
	var z0 := ROOM_Z1
	var z1 := ROOM_Z0
	var len := z1 - z0
	var cz := (z0 + z1) * 0.5
	# panorama della citta' lontano (non riceve luce: e' "fuori")
	Forme.mi(root, Forme.quad(44.0, 22.0), M["citta"], Vector3(x - 14.0, 2.2, cz - 2.0), Vector3(0, 90, 0), Vector3.ONE, false)
	# davanzale basso, traverso alto e montanti in alluminio
	Forme.mi(root, Forme.box(0.12, 0.32, len), M["muro"], Vector3(x - 0.02, 0.16, cz))
	Forme.mi(root, Forme.box(0.2, 0.03, len), M["alluminio"], Vector3(x + 0.04, 0.335, cz))
	Forme.mi(root, Forme.box(0.12, 0.2, len), M["muro"], Vector3(x - 0.02, CEIL - 0.1, cz))
	Forme.mi(root, Forme.quad(len, CEIL - 0.52), M["vetro"], Vector3(x, (CEIL - 0.52) * 0.5 + 0.32, cz), Vector3(0, 90, 0), Vector3.ONE, false)
	var panes := 4
	var pw := len / float(panes)
	for i in panes + 1:
		Forme.mi(root, Forme.box(0.08, CEIL - 0.5, 0.05), M["alluminio"], Vector3(x + 0.02, (CEIL - 0.5) * 0.5 + 0.32, z0 + float(i) * pw))
	# veneziane: lamelle inclinate (fanno le strisce di sole sulla scrivania e su di lei)
	var top := CEIL - 0.24
	var bottom := 1.32
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var slat := BoxMesh.new()
	slat.size = Vector3(0.05, 0.0025, pw - 0.06)
	mm.mesh = slat
	var spacing := 0.045
	var n_slats := int((top - bottom) / spacing)
	mm.instance_count = n_slats * panes
	var k := 0
	for p in panes:
		var zc := z0 + (float(p) + 0.5) * pw
		for s in n_slats:
			var b := Basis(Vector3(0, 0, 1), deg_to_rad(-32.0))
			mm.set_instance_transform(k, Transform3D(b, Vector3(x + 0.1, top - float(s) * spacing, zc)))
			k += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = M["lamella"]
	root.add_child(mmi)
	for p in panes:
		var zc := z0 + (float(p) + 0.5) * pw
		# cassonetto in alto, barra di fondo e i due cordini
		Forme.mi(root, Forme.box(0.07, 0.06, pw - 0.04), M["alluminio"], Vector3(x + 0.1, top + 0.05, zc))
		Forme.mi(root, Forme.box(0.055, 0.012, pw - 0.05), M["alluminio"], Vector3(x + 0.1, bottom - 0.03, zc))
		for s in [-1.0, 1.0]:
			var sd: float = s
			Forme.mi(root, Forme.cyl(0.0015, 0.0015, top - bottom + 0.06, 4), M["plastica_bianca"], Vector3(x + 0.1, (top + bottom) * 0.5, zc + sd * pw * 0.3), Vector3.ZERO, Vector3.ONE, false)
	# il sole del pomeriggio
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(SUN_DIR.normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.86, 0.68), "light_energy": 1.9, "shadow_enabled": true, "shadow_blur": 1.2, "light_angular_distance": 0.6,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL, "directional_shadow_max_distance": 9.0, "light_volumetric_fog_energy": 1.2 if quality >= 1 else 0.0,
		"light_specular": 0.5})
	root.add_child(sun)


static func _right_wall(root: Node3D, info: Dictionary) -> void:
	var x := ROOM_X1
	var len := ROOM_Z0 - ROOM_Z1
	var cz := (ROOM_Z0 + ROOM_Z1) * 0.5
	var dw := 0.92
	var dh := 2.12
	var dz0 := DOOR_Z - dw * 0.5
	var dz1 := DOOR_Z + dw * 0.5
	# muro a pezzi attorno al vano della porta
	var back_len := dz0 - ROOM_Z1
	Forme.mi(root, Forme.box(0.1, CEIL, back_len), M["muro"], Vector3(x + 0.05, CEIL * 0.5, ROOM_Z1 + back_len * 0.5))
	var front_len := ROOM_Z0 - dz1
	Forme.mi(root, Forme.box(0.1, CEIL, front_len), M["muro"], Vector3(x + 0.05, CEIL * 0.5, dz1 + front_len * 0.5))
	Forme.mi(root, Forme.box(0.1, CEIL - dh, dw), M["muro"], Vector3(x + 0.05, dh + (CEIL - dh) * 0.5, DOOR_Z))
	# corridoio dietro la porta (si vede quando si spalanca)
	Forme.mi(root, Forme.box(0.1, CEIL, 3.0), M["muro"], Vector3(x + 1.6, CEIL * 0.5, DOOR_Z))
	Forme.mi(root, Forme.plane(1.6, 3.0), M["moquette"], Vector3(x + 0.8, 0.0, DOOR_Z))
	var hall := OmniLight3D.new()
	hall.position = Vector3(x + 0.8, 2.3, DOOR_Z)
	Forme.put(hall, {"light_color": Color(0.9, 0.95, 1.0), "light_energy": 0.8, "omni_range": 2.5, "shadow_enabled": false})
	root.add_child(hall)
	# battiscopa
	Forme.mi(root, Forme.box(0.035, 0.08, len), M["nero_opaco"], Vector3(x - 0.017, 0.04, cz), Vector3.ZERO, Vector3.ONE, false)
	# stipite in noce
	Forme.mi(root, Forme.box(0.14, 0.06, dw + 0.12), M["noce_opaco"], Vector3(x - 0.01, dh + 0.03, DOOR_Z))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.box(0.14, dh, 0.06), M["noce_opaco"], Vector3(x - 0.01, dh * 0.5, DOOR_Z + sd * (dw * 0.5 + 0.03)))
	# la porta: cerniera sul lato verso il fondo, si apre verso l'interno
	var hinge := Node3D.new()
	hinge.position = Vector3(x - 0.02, 0, dz0)
	root.add_child(hinge)
	Forme.mi(hinge, Forme.box(0.045, dh - 0.01, dw - 0.01), M["noce_opaco"], Vector3(0, dh * 0.5, dw * 0.5))
	Forme.mi(hinge, Forme.box(0.05, dh * 0.55, 0.14), M["vetro_satinato"], Vector3(0, dh * 0.6, dw * 0.5), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(hinge, Forme.cyl(0.011, 0.011, 0.14, 12), M["cromo"], Vector3(-0.06, 1.02, dw - 0.09), Vector3(0, 0, 90))
	Forme.mi(hinge, Forme.cyl(0.02, 0.02, 0.01, 16), M["cromo"], Vector3(-0.03, 1.02, dw - 0.09), Vector3(0, 0, 90))
	info["porta"] = hinge
	# attaccapanni vicino alla porta, con un impermeabile
	var cp := Vector3(x - 0.3, 0, DOOR_Z + 0.95)
	Forme.mi(root, Forme.cyl(0.015, 0.015, 1.75, 12), M["nero_opaco"], cp + Vector3(0, 0.875, 0))
	Forme.mi(root, Forme.cyl(0.18, 0.2, 0.02, 24), M["nero_opaco"], cp + Vector3(0, 0.01, 0))
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.4
		Forme.mi(root, Forme.cyl(0.007, 0.007, 0.13, 8), M["nero_opaco"], cp + Vector3(cos(a) * 0.055, 1.68, sin(a) * 0.055), Vector3(sin(a) * 55.0, 0, -cos(a) * 55.0), Vector3.ONE, false)
	var coat := Forme.mat("impermeabile", "velluto", {"albedo_color": Color(0.55, 0.46, 0.33), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "normal_scale": 0.4})
	var cprof := Forme.pts([[0.0, 0.0], [0.2, 0.0], [0.18, 0.4], [0.15, 0.8], [0.12, 0.95], [0.06, 1.0], [0.0, 1.0]])
	Forme.mi(root, Forme.lathe("impermeabile", cprof, 24, 0.0, 0.02, 7), coat, cp + Vector3(-0.07, 0.62, 0.02), Vector3(0, 0, 4), Vector3(0.75, 1.0, 0.6))


static func _water_cooler(root: Node3D, p: Vector3) -> void:
	Forme.mi(root, Forme.box(0.3, 0.95, 0.3), M["plastica_bianca"], p + Vector3(0, 0.475, 0))
	Forme.mi(root, Forme.box(0.12, 0.08, 0.04), M["nero_opaco"], p + Vector3(-0.15, 0.75, 0), Vector3(0, 90, 0))
	Forme.mi(root, Forme.lathe("boccione", Forme.pts([[0.0, 0.0], [0.03, 0.0], [0.03, 0.04], [0.13, 0.09], [0.135, 0.36], [0.12, 0.4], [0.0, 0.41]]), 28), M["blu_boccione"], p + Vector3(0, 1.36, 0), Vector3(180, 0, 0), Vector3.ONE, false)


# ------------------------------------------------------------ la scrivania e quello che c'e' sopra

static func _desk(root: Node3D, info: Dictionary) -> void:
	var c := Vector3(0, 0, DESK_Z)
	var wd: Material = M["noce"]
	var hx := DESK_HALF_X
	var hz := DESK_HALF_Z
	# piano spesso con il bordo smussato (due lastre)
	Forme.mi(root, Forme.box(hx * 2.0, 0.035, hz * 2.0), wd, c + Vector3(0, TOP_Y - 0.0175, 0))
	Forme.mi(root, Forme.box(hx * 2.0 - 0.02, 0.012, hz * 2.0 - 0.02), wd, c + Vector3(0, TOP_Y - 0.041, 0), Vector3.ZERO, Vector3.ONE, false)
	# fianchi pieni e pannello frontale verso di me (rientrato)
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(root, Forme.box(0.05, TOP_Y - 0.035, hz * 2.0 - 0.04), wd, c + Vector3(sd * (hx - 0.04), (TOP_Y - 0.035) * 0.5, 0))
	Forme.mi(root, Forme.box(hx * 2.0 - 0.12, 0.5, 0.025), wd, c + Vector3(0, TOP_Y - 0.3, hz - 0.08))
	Forme.mi(root, Forme.box(hx * 2.0 - 0.12, 0.012, 0.03), M["cromo"], c + Vector3(0, TOP_Y - 0.06, hz - 0.07), Vector3.ZERO, Vector3.ONE, false)
	# cassettiera dal suo lato
	Forme.mi(root, Forme.box(0.42, 0.62, 0.55), wd, c + Vector3(0.62, 0.31 + 0.06, -0.08))

	# --- dal mio lato: il mio curriculum (una copia) e un bicchiere d'acqua
	Forme.mi(root, Forme.box(0.21, 0.0012, 0.297), M["carta"], Vector3(0.18, TOP_Y + 0.0006, -0.42), Vector3(0, -8, 0), Vector3.ONE, false)
	Forme.mi(root, Forme.quad(0.205, 0.292), M["cv"], Vector3(0.18, TOP_Y + 0.0013, -0.42), Vector3(-90, -8, 0), Vector3.ONE, false)
	_glass(root, Vector3(0.48, TOP_Y, -0.38), 0.6)
	# targhetta girata verso di me
	var np := Vector3(-0.28, TOP_Y, -0.42)
	Forme.mi(root, Forme.box(0.26, 0.012, 0.05), M["nero_opaco"], np + Vector3(0, 0.006, 0))
	var plate := Forme.mi(root, Forme.box(0.25, 0.058, 0.004), M["oro"], np + Vector3(0, 0.038, 0.004), Vector3(-14, 0, 0))
	plate.name = "Targhetta"
	var tl := Label3D.new()
	Forme.put(tl, {"text": "Dott.ssa R. FERRARIS\nRisorse Umane", "font_size": 34, "pixel_size": 0.00055, "modulate": Color(0.08, 0.06, 0.04), "outline_size": 0,
		"shaded": true, "line_spacing": -4.0, "alpha_cut": Label3D.ALPHA_CUT_OPAQUE_PREPASS})
	tl.position = np + Vector3(0, 0.038, 0.0068)
	tl.rotation_degrees = Vector3(-14, 0, 0)
	root.add_child(tl)

	# --- dal suo lato: portatile girato verso di lei (vedo il retro dello schermo)
	var lp := Vector3(0.6, TOP_Y, SEL_Z + 0.42)
	var lap := Node3D.new()
	lap.position = lp
	lap.rotation_degrees.y = 180.0 + 18.0
	root.add_child(lap)
	Forme.mi(lap, Forme.box(0.32, 0.014, 0.22), M["laptop"], Vector3(0, 0.007, 0))
	Forme.mi(lap, Forme.box(0.28, 0.002, 0.1), M["nero_opaco"], Vector3(0, 0.0145, -0.02), Vector3.ZERO, Vector3.ONE, false)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.014, -0.11)
	lid.rotation_degrees.x = 108.0 - 90.0
	lap.add_child(lid)
	Forme.mi(lid, Forme.box(0.32, 0.21, 0.006), M["laptop"], Vector3(0, 0.105, -0.003))
	info["schermo"] = Forme.mi(lid, Forme.quad(0.29, 0.18), M["schermo_on"], Vector3(0, 0.105, 0.0005), Vector3(0, 0, 0), Vector3.ONE, false)
	# la mela? no: logo inventato (tre barrette come sul muro)
	for i in 3:
		Forme.mi(lid, Forme.box(0.008, 0.02 + float(i) * 0.008, 0.001), M["cromo"], Vector3(-0.012 + float(i) * 0.012, 0.105, -0.0065), Vector3.ZERO, Vector3.ONE, false)
	# luce dello schermo sul suo viso (tenue)
	var sl := OmniLight3D.new()
	sl.position = lp + Vector3(-0.05, 0.15, -0.05)
	Forme.put(sl, {"light_color": Color(0.6, 0.75, 1.0), "light_energy": 0.06, "omni_range": 0.7, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	root.add_child(sl)
	# portapenne, caraffa, pianta grassa, telefono fisso
	var pp := Vector3(-0.72, TOP_Y, -0.95)
	Forme.mi(root, Forme.cyl(0.035, 0.035, 0.1, 24), M["nero_opaco"], pp + Vector3(0, 0.05, 0))
	var pen_cols := [Color(0.1, 0.2, 0.6), Color(0.05, 0.05, 0.05), Color(0.7, 0.1, 0.1), Color(0.85, 0.85, 0.85)]
	for i in 4:
		var a := float(i) * 1.6
		var pm := Forme.mat("penna%d" % i, "", {"albedo_color": pen_cols[i], "roughness": 0.3})
		Forme.mi(root, Forme.cyl(0.0045, 0.0045, 0.14, 8), pm, pp + Vector3(cos(a) * 0.015, 0.12, sin(a) * 0.015), Vector3(sin(a) * 8.0, 0, cos(a) * 8.0), Vector3.ONE, false)
	_carafe(root, Vector3(-0.7, TOP_Y, -0.62))
	_glass(root, Vector3(-0.58, TOP_Y, -0.72), 0.0)
	var sp := Vector3(0.83, TOP_Y, -0.43)
	var grassa := Pub.modello_alto("potted_plant_04", 0.17)
	if grassa != null:
		grassa.position = sp
		root.add_child(grassa)
	else:
		_succulent(root, sp)
	# lampada da scrivania vera (spenta: c'e' il sole); se manca, quella fatta a mano
	var dl := Vector3(-0.8, TOP_Y, -1.0)
	var lampada := Pub.modello_alto("desk_lamp_arm_01", 0.5)
	if lampada != null:
		lampada.position = dl
		lampada.rotation_degrees.y = 200.0
		root.add_child(lampada)
	else:
		_desk_lamp(root, dl)


static func _succulent(root: Node3D, sp: Vector3) -> void:
	Forme.mi(root, Forme.cyl(0.04, 0.032, 0.07, 20), M["ceramica"], sp + Vector3(0, 0.035, 0))
	var green := Forme.mat("grassa", "", {"albedo_color": Color(0.25, 0.42, 0.22), "roughness": 0.5})
	for i in 7:
		var a := float(i) * TAU / 7.0
		Forme.mi(root, Forme.sphere(1.0, 10), green, sp + Vector3(cos(a) * 0.018, 0.085 + float(i % 2) * 0.01, sin(a) * 0.018), Vector3(cos(a) * 35.0, 0, -sin(a) * 35.0), Vector3(0.012, 0.03, 0.012), false)


static func _desk_lamp(root: Node3D, dl: Vector3) -> void:
	# lampada da scrivania in metallo nero sul lato sinistro (spenta: c'e' il sole)
	Forme.mi(root, Forme.cyl(0.07, 0.075, 0.015, 24), M["nero_opaco"], dl + Vector3(0, 0.0075, 0))
	Forme.mi(root, Forme.cyl(0.008, 0.008, 0.42, 10), M["nero_opaco"], dl + Vector3(0.0, 0.22, 0.0), Vector3(0, 0, -8))
	Forme.mi(root, Forme.cyl(0.006, 0.006, 0.3, 10), M["nero_opaco"], dl + Vector3(0.12, 0.45, 0.0), Vector3(0, 0, -70))
	Forme.mi(root, Forme.cyl(0.03, 0.065, 0.1, 20), M["nero_opaco"], dl + Vector3(0.26, 0.42, 0.0), Vector3(0, 0, 25))


static func _glass(root: Node3D, p: Vector3, water: float) -> void:
	var g := Forme.mi(root, Forme.lathe("bicchiere_ufficio", Forme.pts([[0.0, 0.0], [0.03, 0.0], [0.034, 0.1], [0.032, 0.1], [0.028, 0.006], [0.0, 0.006]]), 24), M["vetro_bicchiere"], p, Vector3.ZERO, Vector3.ONE, false)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if water > 0.0:
		Forme.mi(root, Forme.cyl(0.03, 0.028, 0.1 * water - 0.006, 20), M["acqua"], p + Vector3(0, 0.006 + (0.1 * water - 0.006) * 0.5, 0), Vector3.ZERO, Vector3.ONE, false)


static func _carafe(root: Node3D, p: Vector3) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.06, 0.05], [0.06, 0.14], [0.035, 0.2], [0.032, 0.25], [0.038, 0.26], [0.035, 0.26], [0.029, 0.25], [0.032, 0.2], [0.056, 0.14], [0.056, 0.05], [0.046, 0.005], [0.0, 0.005]])
	var g := Forme.mi(root, Forme.lathe("caraffa", prof, 28), M["vetro_bicchiere"], p, Vector3.ZERO, Vector3.ONE, false)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Forme.mi(root, Forme.lathe("acqua_caraffa", Forme.pts([[0.0, 0.005], [0.046, 0.006], [0.055, 0.05], [0.055, 0.13], [0.0, 0.13]]), 24), M["acqua"], p, Vector3.ZERO, Vector3.ONE, false)


# Poltrona direzionale in pelle nera con lo schienale alto (dietro di lei).
static func _exec_chair(root: Node3D, pos: Vector3) -> void:
	var ch := Node3D.new()
	ch.position = pos
	root.add_child(ch)
	var lt: Material = M["pelle_nera"]
	# base a stella cromata con le ruote
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.3
		Forme.mi(ch, Forme.box(0.04, 0.03, 0.32), M["cromo"], Vector3(sin(a) * 0.16, 0.07, cos(a) * 0.16), Vector3(0, rad_to_deg(a), 0))
		Forme.mi(ch, Forme.sphere(0.025, 10), M["nero_opaco"], Vector3(sin(a) * 0.31, 0.03, cos(a) * 0.31))
	Forme.mi(ch, Forme.cyl(0.03, 0.03, 0.35, 16), M["cromo"], Vector3(0, 0.25, 0))
	# seduta imbottita (sotto di lei), schienale alto e poggiatesta, cuciture
	Forme.mi(ch, Forme.box(0.52, 0.1, 0.5), lt, Vector3(0, 0.47, 0.03))
	var back := Node3D.new()
	back.position = Vector3(0, 0.5, -0.26)
	back.rotation_degrees.x = -8.0
	ch.add_child(back)
	var prof := Forme.pts([[0.0, 0.0], [0.24, 0.0], [0.27, 0.1], [0.28, 0.45], [0.26, 0.7], [0.2, 0.86], [0.12, 0.92], [0.0, 0.93]])
	Forme.mi(back, Forme.lathe("schienale_direzionale", prof, 32), lt, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.24))
	for k in 3:
		Forme.mi(back, Forme.box(0.46, 0.008, 0.02), lt, Vector3(0, 0.25 + float(k) * 0.18, 0.062), Vector3.ZERO, Vector3(1.0 - float(k) * 0.05, 1, 1), false)
	# braccioli
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(ch, Forme.box(0.06, 0.04, 0.38), lt, Vector3(sd * 0.29, 0.68, 0.02))
		Forme.mi(ch, Forme.box(0.03, 0.18, 0.03), M["cromo"], Vector3(sd * 0.29, 0.58, 0.02))
