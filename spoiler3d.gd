extends RefCounted
# Sfondi delle pagine 2 e 3 di "SCEGLI IL LIVELLO", nello stile dello scantinato della pagina 1:
# primo piano, situazione ad alta tensione, la mamma accanto al figlio che gli urla nell'orecchio.
# Sono anche anteprime dei livelli speciali che arriveranno (come la bomba):
#   pagina 2  IL QUIZ DEL MILIONE      studio TV, ultima domanda, il dito sul pulsante
#   pagina 3  ATTERRAGGIO D'EMERGENZA  cabina di pilotaggio nella tempesta, il figlio ai comandi
# Ogni build restituisce un dizionario con le stesse chiavi di Scantinato.build (son, mom,
# cam_pos, cam_target, shout_text/alpha/pop/shake, mouth) piu' le regolazioni dell'ambiente.
#   var info := Spoiler.build_quiz(root, origine)      / build_aereo
#   Spoiler.animate(info, t, delta)

const Forme := preload("res://forme.gd")
const Ragazza := preload("res://ragazza.gd")

const TOP := 0.772
const SHOUTS_QUIZ := ["È LA B!", "PREMI! PREMI!", "NO, LA C!!", "HAI MANGIATO?!", "SALUTA LA ZIA!", "STAI DRITTO!", "LO SAPEVO IO!"]
const SHOUTS_AEREO := ["TIRA SU!!", "FRENA!", "TI SEI ALLACCIATO?!", "PIÙ A DESTRA!", "HAI MANGIATO?!", "CHIAMA TUO PADRE!", "VAI PIANO!!"]
const BUZZER := Vector3(0.21, TOP, 0.47)


static func _emit(key: String, col: Color, energy: float, extra: Dictionary = {}) -> StandardMaterial3D:
	var p := {"albedo_color": col * 0.4, "emission_enabled": true, "emission": col, "emission_energy_multiplier": energy, "roughness": 0.3}
	for k in extra:
		p[k] = extra[k]
	return Forme.mat(key, "", p)


static func _lab(parent: Node3D, txt: String, pos: Vector3, size: int, px: float, col: Color, outline: Color = Color(0, 0, 0, 0), osz: int = 0) -> Label3D:
	var l := Label3D.new()
	Forme.put(l, {"text": txt, "font": load("res://assets/font/Poppins-Bold.ttf"), "font_size": size, "pixel_size": px, "modulate": col, "shaded": false,
		"outline_size": osz, "outline_modulate": outline, "double_sided": false, "alpha_cut": Label3D.ALPHA_CUT_DISCARD})
	l.position = pos
	parent.add_child(l)
	return l


static func _omni(root: Node3D, pos: Vector3, col: Color, energy: float, rng: float, fog: float = 0.0, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	Forme.put(l, {"light_color": col, "light_energy": energy, "omni_range": rng, "shadow_enabled": shadow, "light_volumetric_fog_energy": fog})
	root.add_child(l)
	return l


# la coppia figlio + mamma, disposta come nello scantinato (lei alla sinistra di lui, girata verso di lui)
static func _coppia(root: Node3D, o: Vector3, info: Dictionary, mom_off: Vector3, mom_yaw: float, look: Dictionary = {}) -> void:
	var son = Ragazza.new()
	son.variant = "figlio"
	son.modello = "figlio"
	son.position = o
	for k in look:
		son.look[k] = look[k]
	root.add_child(son)
	var mom = Ragazza.new()
	mom.variant = "mamma"
	mom.modello = "mamma"
	mom.modello_piedi = true
	mom.position = o + mom_off
	mom.rotation.y = deg_to_rad(mom_yaw)
	root.add_child(mom)
	mom.grab_local = mom.to_local(son.to_global(Vector3(0.16, 1.0, 0.03)))
	info["son"] = son
	info["mom"] = mom


# ================================================================ PAGINA 2: IL QUIZ DEL MILIONE

static func build_quiz(root: Node3D, o: Vector3) -> Dictionary:
	var info := {"kind": "quiz", "shouts": SHOUTS_QUIZ, "shout_i": 0, "last": -10.0}
	# studio: pavimento nero lucido, parete di LED blu, file di lampadine, maxischermo con la domanda
	var floor_m := Forme.mat("quiz_pavimento", "", {"albedo_color": Color(0.02, 0.025, 0.06), "roughness": 0.08, "metallic": 0.5})
	Forme.mi(root, Forme.box(14.0, 0.2, 14.0), floor_m, o + Vector3(0, -0.1, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 1.25
	ring.outer_radius = 1.3
	Forme.mi(root, ring, _emit("quiz_anello", Color(0.2, 0.7, 1.0), 3.0), o + Vector3(0.1, 0.0, 0.35), Vector3.ZERO, Vector3(1.0, 0.15, 1.0), false)
	var wall_m := Forme.mat("quiz_parete", "", {"albedo_color": Color(0.01, 0.015, 0.05), "emission_enabled": true, "emission": Color(0.02, 0.05, 0.22), "emission_energy_multiplier": 1.0, "roughness": 0.6})
	Forme.mi(root, Forme.box(14.0, 6.0, 0.2), wall_m, o + Vector3(0, 2.5, -2.6))
	var bar_m := _emit("quiz_barre", Color(0.35, 0.45, 1.0), 2.2)
	for i in 11:
		var x := -3.0 + float(i) * 0.6
		Forme.mi(root, Forme.box(0.05, 4.2, 0.03), bar_m, o + Vector3(x, 2.1, -2.48), Vector3(0, 0, (x - 0.1) * 4.0), Vector3.ONE, false)
	var bulb_m := _emit("quiz_lampadine", Color(1.0, 0.95, 0.85), 6.0)
	for i in 16:
		Forme.mi(root, Forme.sphere(0.045, 10), bulb_m, o + Vector3(-3.0 + float(i) * 0.4, 2.85, -2.42), Vector3.ZERO, Vector3.ONE, false)
	# maxischermo
	var scr := Node3D.new()
	scr.position = o + Vector3(0.12, 1.12, -2.3)
	root.add_child(scr)
	Forme.mi(scr, Forme.box(4.9, 1.6, 0.08), Forme.mat("quiz_cornice", "", {"albedo_color": Color(0.05, 0.05, 0.07), "metallic": 0.6, "roughness": 0.3}), Vector3.ZERO)
	Forme.mi(scr, Forme.box(4.8, 1.51, 0.02), Forme.mat("quiz_schermo", "", {"albedo_color": Color(0.0, 0.0, 0.02), "emission_enabled": true, "emission": Color(0.02, 0.03, 0.16), "emission_energy_multiplier": 1.4}), Vector3(0, 0, 0.045))
	var gold := _emit("quiz_oro", Color(1.0, 0.72, 0.2), 2.4)
	var navy := Forme.mat("quiz_casella", "", {"albedo_color": Color(0.02, 0.03, 0.12), "emission_enabled": true, "emission": Color(0.04, 0.08, 0.35), "emission_energy_multiplier": 1.2, "roughness": 0.3})
	Forme.mi(scr, Forme.box(3.06, 0.3, 0.02), gold, Vector3(0, 0.5, 0.06))
	Forme.mi(scr, Forme.box(3.0, 0.25, 0.03), navy, Vector3(0, 0.5, 0.065))
	_lab(scr, "CHI HA SEMPRE RAGIONE?", Vector3(0, 0.5, 0.085), 104, 0.0011, Color(1, 1, 1))
	var answers := ["A  ·  LA MAMMA", "B  ·  LA MAMMA", "C  ·  LA MAMMA", "D  ·  PAPÀ"]
	var boxes: Array = []
	for k in 4:
		var c := Vector3(-1.7 + float(k % 2) * 3.4, 0.12 - float(k / 2) * 0.3, 0.06)
		Forme.mi(scr, Forme.box(1.36, 0.22, 0.02), gold, c)
		var inner := Forme.mat("quiz_risposta_%d" % k, "", {"albedo_color": Color(0.02, 0.03, 0.12), "emission_enabled": true, "emission": Color(0.04, 0.08, 0.35), "emission_energy_multiplier": 1.2, "roughness": 0.3})
		Forme.mi(scr, Forme.box(1.31, 0.18, 0.03), inner, c + Vector3(0, 0, 0.005))
		_lab(scr, answers[k], c + Vector3(-0.6, 0, 0.026), 72, 0.0011, Color(1, 1, 1)).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		boxes.append(inner)
	info["answers"] = boxes
	var prize := _lab(scr, "€ 1.000.000", Vector3(-1.7, -0.5, 0.07), 120, 0.0012, Color(1.0, 0.82, 0.3), Color(0.4, 0.2, 0.0), 10)
	info["prize"] = prize
	var live := _lab(scr, "IN DIRETTA", Vector3(-2.3, 0.68, 0.07), 48, 0.0009, Color(1, 1, 1))
	live.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Forme.mi(scr, Forme.box(0.27, 0.07, 0.01), _emit("quiz_diretta", Color(0.9, 0.08, 0.08), 2.0), Vector3(-2.17, 0.68, 0.06))
	var clock := _lab(scr, "0:15", Vector3(2.15, 0.68, 0.07), 64, 0.0011, Color(1.0, 0.85, 0.3))
	info["clock"] = clock
	# il bancone del concorrente: bianco lucido con la striscia luminosa e il pulsante rosso
	var desk_m := Forme.mat("quiz_bancone", "", {"albedo_color": Color(0.85, 0.87, 0.92), "roughness": 0.18, "clearcoat_enabled": true, "clearcoat": 0.8})
	Forme.mi(root, Forme.rbox(1.25, 0.06, 0.62, 0.025), desk_m, o + Vector3(0.05, TOP - 0.03, 0.55))
	Forme.mi(root, Forme.box(1.2, 0.72, 0.5), Forme.mat("quiz_bancone_scuro", "", {"albedo_color": Color(0.06, 0.07, 0.12), "roughness": 0.3, "metallic": 0.4}), o + Vector3(0.05, 0.38, 0.58))
	Forme.mi(root, Forme.box(1.22, 0.05, 0.02), _emit("quiz_striscia", Color(0.25, 0.75, 1.0), 4.0), o + Vector3(0.05, 0.62, 0.835), Vector3.ZERO, Vector3.ONE, false)
	var plate := _lab(root, "IL FIGLIO", o + Vector3(0.05, 0.47, 0.836), 72, 0.0011, Color(0.9, 0.95, 1.0))
	plate.outline_size = 0
	Forme.mi(root, Forme.cyl(0.075, 0.085, 0.03, 28), Forme.mat("quiz_base_pulsante", "", {"albedo_color": Color(0.1, 0.1, 0.12), "metallic": 0.7, "roughness": 0.25}), o + BUZZER + Vector3(0, 0.015, 0))
	var bm := _emit("quiz_pulsante", Color(1.0, 0.08, 0.05), 2.5, {"clearcoat_enabled": true, "clearcoat": 1.0})
	Forme.mi(root, Forme.sphere(0.06, 20), bm, o + BUZZER + Vector3(0, 0.032, 0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	info["buzzer_m"] = bm
	# piccolo monitor inclinato sul bancone (la domanda ripetuta per lui)
	Forme.mi(root, Forme.box(0.28, 0.17, 0.015), Forme.mat("quiz_monitor", "", {"albedo_color": Color(0.02, 0.04, 0.15), "emission_enabled": true, "emission": Color(0.1, 0.2, 0.6), "emission_energy_multiplier": 1.0}), o + Vector3(-0.2, TOP + 0.09, 0.62), Vector3(-60, 0, 0))
	# luci: occhio di bue caldo sulla coppia, due fasci colorati che spazzano, controluce blu
	var key := SpotLight3D.new()
	key.position = o + Vector3(0.3, 3.2, 1.4)
	root.add_child(key)
	key.look_at(o + Vector3(0.2, 1.0, 0.2), Vector3.UP)
	Forme.put(key, {"light_color": Color(1.0, 0.93, 0.85), "light_energy": 2.6, "spot_range": 6.0, "spot_angle": 22.0, "spot_attenuation": 0.6, "shadow_enabled": true, "shadow_blur": 1.5, "light_volumetric_fog_energy": 0.6})
	var beams: Array = []
	for k in 2:
		var b := SpotLight3D.new()
		b.position = o + Vector3(-1.8 + float(k) * 3.8, 3.4, -1.8)
		Forme.put(b, {"light_color": [Color(0.3, 0.4, 1.0), Color(1.0, 0.25, 0.8)][k], "light_energy": 6.0, "spot_range": 7.0, "spot_angle": 9.0, "shadow_enabled": false, "light_volumetric_fog_energy": 4.0})
		root.add_child(b)
		beams.append(b)
	info["beams"] = beams
	_omni(root, o + Vector3(-0.4, 1.8, -0.9), Color(0.35, 0.5, 1.0), 2.2, 2.6, 0.3)
	_omni(root, o + Vector3(0.2, 1.2, 1.5), Color(0.9, 0.92, 1.0), 0.7, 2.8)
	info["buzz_light"] = _omni(root, o + BUZZER + Vector3(0, 0.15, 0.05), Color(1.0, 0.1, 0.05), 0.3, 0.6)
	# i personaggi: lui fissa il pulsante, la mano sinistra sospesa sopra che trema; lei gli indica il pulsante
	_coppia(root, o, info, Vector3(0.52, 0.03, 0.1), -36.0, {"maglia": Color(0.1, 0.14, 0.32)})
	var son = info["son"]
	var mom = info["mom"]
	son.bomb_local = BUZZER + Vector3(0, 0.04, 0)
	son.l_override = [BUZZER + Vector3(-0.01, 0.13, -0.08), Vector3(0.0, -0.55, 1.0).normalized(), Vector3(0.0, -1.0, -0.5).normalized(), "RILASSATA"]
	son.set_mode("bomba")
	mom.point_local = mom.to_local(o + BUZZER)
	mom.set_mode("urla")
	Forme.mi(root, Forme.lathe("gonna_mamma_quiz", Forme.pts([[0.0, 0.0], [0.27, 0.0], [0.24, 0.35], [0.19, 0.6], [0.16, 0.72], [0.0, 0.73]]), 28, 0.0, 0.04, 9),
		Forme.mat("gonna_mamma_quiz", "velluto", {"albedo_color": Color(0.35, 0.06, 0.12), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "cull_mode": BaseMaterial3D.CULL_DISABLED}), o + Vector3(0.52, -0.1, 0.1))
	info["cam_pos"] = o + Vector3(0.1, 1.36, 1.7)
	info["cam_target"] = o + Vector3(0.12, 1.12, 0.3)
	info["shout_dy"] = 80.0      # il fumetto sotto la risposta D, non sopra
	info["fov"] = 46.0
	info["fog_col"] = Color(0.02, 0.03, 0.1)
	info["ambient"] = 0.15
	info["dof_far"] = 3.6
	return info


# ================================================================ PAGINA 3: ATTERRAGGIO D'EMERGENZA

static func build_aereo(root: Node3D, o: Vector3) -> Dictionary:
	var info := {"kind": "aereo", "shouts": SHOUTS_AEREO, "shout_i": 0, "last": -10.0, "flash": 0.0, "next_flash": 1.5}
	# CABINA DI PILOTAGGIO VERA (vista da fuori, attraverso il parabrezza): pannelli grigio chiaro come negli
	# aerei di linea, pannello di interruttori sopra le teste, parete con gli interruttori automatici, porta aperta
	# sul corridoio, finestrini laterali, sedili da pilota con poggiatesta, braccioli e cinture. Plafoniera calda.
	var dark := Forme.mat("aereo_scocca", "", {"albedo_color": Color(0.14, 0.15, 0.17), "roughness": 0.55})
	var grey := Forme.mat("aereo_pannelli", "", {"albedo_color": Color(0.46, 0.48, 0.5), "roughness": 0.6})
	var grey_d := Forme.mat("aereo_pannelli_scuri", "", {"albedo_color": Color(0.2, 0.21, 0.23), "roughness": 0.5})
	var black := Forme.mat("aereo_nero", "", {"albedo_color": Color(0.03, 0.03, 0.035), "roughness": 0.4})
	var white := Forme.mat("aereo_tappi_bianchi", "", {"albedo_color": Color(0.85, 0.85, 0.82), "roughness": 0.4})
	var skin_m := Forme.mat("aereo_fusoliera", "", {"albedo_color": Color(0.82, 0.84, 0.86), "metallic": 0.35, "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.6})
	# pavimento con la moquette, pareti, soffitto
	Forme.mi(root, Forme.box(3.0, 0.1, 3.0), Forme.mat("aereo_moquette_cabina", "moquette", {"albedo_color": Color(0.22, 0.23, 0.26), "uv1_triplanar": true}), o + Vector3(0.3, -0.05, 0.2))
	Forme.mi(root, Forme.box(3.0, 0.1, 3.0), grey, o + Vector3(0.3, 2.2, 0.2))
	for sd in [-1.0, 1.0]:
		var wx: float = 0.3 + sd * 1.27
		# parete laterale: pannello basso, finestrino col telaio, pannello alto curvo verso il soffitto
		Forme.mi(root, Forme.box(0.1, 0.95, 3.0), grey, o + Vector3(wx, 0.47, 0.2))
		Forme.mi(root, Forme.box(0.1, 0.5, 2.0), grey, o + Vector3(wx, 1.85, -0.3), Vector3(0, 0, -sd * 18.0))
		Forme.mi(root, Forme.box(0.1, 0.9, 0.9), grey, o + Vector3(wx, 1.4, -0.9))
		Forme.mi(root, Forme.rbox(0.06, 0.62, 1.0, 0.08), black, o + Vector3(wx - sd * 0.03, 1.34, 0.32))
		# console laterale con il volantino di sterzo a terra e il portacarte
		Forme.mi(root, Forme.rbox(0.28, 0.12, 0.9, 0.03), grey_d, o + Vector3(wx - sd * 0.18, 0.78, 0.2))
		var tiller := TorusMesh.new()
		tiller.inner_radius = 0.035
		tiller.outer_radius = 0.05
		Forme.mi(root, tiller, black, o + Vector3(wx - sd * 0.18, 0.86, 0.4))
		Forme.mi(root, Forme.box(0.2, 0.22, 0.04), grey_d, o + Vector3(wx - sd * 0.18, 0.62, -0.2))
	# pannello degli interruttori sopra le teste, inclinato, con pulsanti accesi e levette
	var ov := Node3D.new()
	ov.position = o + Vector3(0.3, 2.05, 0.05)
	ov.rotation_degrees = Vector3(28, 0, 0)
	root.add_child(ov)
	Forme.mi(ov, Forme.box(0.95, 0.05, 0.9), grey_d, Vector3.ZERO)
	var amber := _emit("aereo_tasti_ambra", Color(1.0, 0.6, 0.12), 2.2)
	var wht := _emit("aereo_tasti_bianchi", Color(0.9, 0.95, 1.0), 1.4)
	var grn := _emit("aereo_tasti_verdi", Color(0.3, 1.0, 0.45), 1.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 9:
		for j in 11:
			var px := -0.4 + float(j) * 0.08
			var pz := -0.38 + float(i) * 0.09
			var r := rng.randf()
			if r < 0.55:
				var m: StandardMaterial3D = amber if r < 0.12 else (grn if r < 0.2 else (wht if r < 0.3 else black))
				Forme.mi(ov, Forme.box(0.04, 0.014, 0.03), m, Vector3(px, -0.03, pz), Vector3.ZERO, Vector3.ONE, false)
			elif r < 0.8:
				Forme.mi(ov, Forme.cyl(0.004, 0.004, 0.03, 6), white, Vector3(px, -0.04, pz), Vector3(20, 0, 0), Vector3.ONE, false)
	# parete di fondo: a sinistra la porta aperta sul corridoio, a destra gli interruttori automatici
	Forme.mi(root, Forme.box(0.55, 2.2, 0.08), grey, o + Vector3(-0.7, 1.1, -0.75))
	Forme.mi(root, Forme.box(1.45, 2.2, 0.08), grey, o + Vector3(0.88, 1.1, -0.75))
	Forme.mi(root, Forme.box(0.6, 0.45, 0.08), grey, o + Vector3(-0.15, 1.98, -0.75))
	# telaio della porta
	for dx in [-0.45, 0.15]:
		Forme.mi(root, Forme.box(0.04, 1.75, 0.12), grey_d, o + Vector3(dx, 0.88, -0.75))
	Forme.mi(root, Forme.box(0.64, 0.04, 0.12), grey_d, o + Vector3(-0.15, 1.76, -0.75))
	# pannello degli interruttori automatici (file di tappini bianchi)
	Forme.mi(root, Forme.box(0.95, 0.7, 0.02), grey_d, o + Vector3(0.95, 1.4, -0.7))
	for i in 7:
		for j in 16:
			Forme.mi(root, Forme.cyl(0.008, 0.008, 0.012, 8), white, o + Vector3(0.53 + float(j) * 0.056, 1.13 + float(i) * 0.08, -0.687), Vector3(90, 0, 0), Vector3.ONE, false)
	# estintore rosso e torcia sulla parete
	Forme.mi(root, Forme.capsule(0.05, 0.38), Forme.mat("aereo_estintore", "", {"albedo_color": Color(0.75, 0.06, 0.04), "roughness": 0.3, "clearcoat_enabled": true}), o + Vector3(1.38, 0.45, -0.62))
	Forme.mi(root, Forme.cyl(0.025, 0.025, 0.2, 10), Forme.mat("aereo_torcia", "", {"albedo_color": Color(0.85, 0.65, 0.1), "roughness": 0.4}), o + Vector3(0.6, 0.95, -0.68))
	var aisle := Forme.mat("aereo_corridoio", "moquette", {"albedo_color": Color(0.3, 0.12, 0.12), "uv1_triplanar": true})
	Forme.mi(root, Forme.box(0.6, 0.05, 3.0), aisle, o + Vector3(-0.15, 0.0, -2.3))
	Forme.mi(root, Forme.box(2.4, 2.1, 0.1), grey, o + Vector3(-0.15, 1.0, -3.8))
	Forme.mi(root, Forme.box(0.1, 2.1, 3.0), grey, o + Vector3(-0.5, 1.0, -2.3))
	Forme.mi(root, Forme.box(0.1, 2.1, 3.0), grey, o + Vector3(0.2, 1.0, -2.3))
	# maschere dell'ossigeno cadute dal soffitto del corridoio
	var mask_m := Forme.mat("aereo_maschera", "", {"albedo_color": Color(0.95, 0.75, 0.1), "roughness": 0.4})
	var tube_m := Forme.mat("aereo_tubicino", "", {"albedo_color": Color(0.85, 0.85, 0.8), "roughness": 0.4})
	var masks: Array = []
	for k in 4:
		var piv := Node3D.new()
		piv.position = o + Vector3(-0.3 + float(k % 2) * 0.3, 1.95, -1.3 - float(k / 2) * 0.9)
		root.add_child(piv)
		var L := 0.45 + 0.1 * float(k % 3)
		Forme.mi(piv, Forme.cyl(0.004, 0.004, L, 6), tube_m, Vector3(0, -L * 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(piv, Forme.cyl(0.045, 0.03, 0.06, 14), mask_m, Vector3(0, -L - 0.03, 0), Vector3.ZERO, Vector3.ONE, false)
		masks.append(piv)
	info["masks"] = masks
	_omni(root, o + Vector3(-0.15, 1.8, -2.0), Color(1.0, 0.75, 0.5), 0.8, 3.0, 0.5)
	# plafoniera calda della cabina: si leggono pareti, sedili e personaggi
	Forme.mi(root, Forme.rbox(0.3, 0.02, 0.12, 0.01), _emit("aereo_plafoniera", Color(1.0, 0.88, 0.7), 2.0), o + Vector3(0.3, 2.14, -0.55), Vector3.ZERO, Vector3.ONE, false)
	_omni(root, o + Vector3(0.3, 2.0, -0.45), Color(1.0, 0.84, 0.66), 1.1, 2.8, 0.0, true)
	# fusoliera bianca attorno al parabrezza (si capisce che e' il muso di un aereo)
	Forme.mi(root, Forme.box(1.4, 3.2, 0.06), skin_m, o + Vector3(-1.5, 1.4, 1.1), Vector3(0, 0, -16))
	Forme.mi(root, Forme.box(1.4, 3.2, 0.06), skin_m, o + Vector3(2.1, 1.4, 1.1), Vector3(0, 0, 16))
	Forme.mi(root, Forme.box(4.4, 1.2, 0.06), skin_m, o + Vector3(0.3, 2.62, 1.08))
	Forme.mi(root, Forme.box(4.4, 0.9, 0.06), skin_m, o + Vector3(0.3, 0.38, 1.12))
	# sedili da pilota: schienale sagomato, poggiatesta, braccioli, cinture a bretella
	var seat_m := Forme.mat("aereo_sedile", "tessuto_sedile", {"albedo_color": Color(0.5, 0.47, 0.43), "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)})
	var belt := Forme.mat("aereo_cintura", "", {"albedo_color": Color(0.55, 0.5, 0.38), "roughness": 0.8})
	for x in [0.0, 0.6]:
		var sx: float = x
		Forme.mi(root, Forme.rbox(0.52, 0.78, 0.14, 0.06), seat_m, o + Vector3(sx, 0.95, -0.29), Vector3(-8, 0, 0))
		for sd in [-1.0, 1.0]:
			Forme.mi(root, Forme.rbox(0.07, 0.55, 0.16, 0.03), seat_m, o + Vector3(sx + sd * 0.25, 0.92, -0.24), Vector3(-8, sd * 12.0, 0))
			Forme.mi(root, Forme.rbox(0.06, 0.06, 0.38, 0.02), grey_d, o + Vector3(sx + sd * 0.29, 0.72, 0.0))
			Forme.mi(root, Forme.box(0.05, 0.6, 0.01), belt, o + Vector3(sx + sd * 0.12, 1.08, -0.21), Vector3(-8, 0, sd * -4.0), Vector3.ONE, false)
		Forme.mi(root, Forme.rbox(0.32, 0.2, 0.13, 0.05), seat_m, o + Vector3(sx, 1.46, -0.33), Vector3(-8, 0, 0))
		Forme.mi(root, Forme.rbox(0.52, 0.1, 0.52, 0.04), seat_m, o + Vector3(sx, 0.5, -0.02))
		Forme.mi(root, Forme.cyl(0.05, 0.07, 0.45, 12), grey_d, o + Vector3(sx, 0.23, -0.05))
	# cruscotto: il davanti (quello che vediamo noi) e' la scocca scura del muso; sopra, la palpebra antiriflesso
	Forme.mi(root, Forme.box(1.9, 0.55, 0.35), black, o + Vector3(0.3, 0.55, 0.78))
	Forme.mi(root, Forme.rbox(1.9, 0.05, 0.42, 0.02), black, o + Vector3(0.3, 0.83, 0.74))
	# console centrale con le manette del gas
	Forme.mi(root, Forme.box(0.18, 0.2, 0.55), dark, o + Vector3(0.3, 0.62, 0.4))
	var lev_m := Forme.mat("aereo_manetta", "", {"albedo_color": Color(0.85, 0.85, 0.88), "metallic": 0.6, "roughness": 0.3})
	for k in 2:
		Forme.mi(root, Forme.box(0.015, 0.14, 0.015), lev_m, o + Vector3(0.27 + float(k) * 0.06, 0.78, 0.42), Vector3(-25, 0, 0))
		Forme.mi(root, Forme.box(0.045, 0.025, 0.025), black, o + Vector3(0.27 + float(k) * 0.06, 0.85, 0.39))
	# cloche davanti al figlio: colonna dal cruscotto, corna a U (gira con le sue mani)
	var col_m := Forme.mat("aereo_cloche", "", {"albedo_color": Color(0.08, 0.08, 0.09), "roughness": 0.35, "clearcoat_enabled": true, "clearcoat": 0.5})
	var c := Ragazza.CLOCHE
	Forme.mi(root, Forme.cyl(0.022, 0.022, 0.28, 12), col_m, o + Vector3(c.x, c.y - 0.03, c.z + 0.16), Vector3(90, 0, 0))
	var yoke := Node3D.new()
	yoke.position = o + c
	root.add_child(yoke)
	Forme.mi(yoke, Forme.box(2.0 * Ragazza.CLOCHE_HALF, 0.035, 0.03), col_m, Vector3(0, -0.06, 0))
	for s in [-1.0, 1.0]:
		var sd: float = s
		Forme.mi(yoke, Forme.capsule(0.019, 0.13), col_m, Vector3(sd * Ragazza.CLOCHE_HALF, -0.01, 0))
	Forme.mi(yoke, Forme.box(0.05, 0.04, 0.012), _emit("aereo_cloche_logo", Color(0.2, 0.6, 1.0), 1.5), Vector3(0, -0.06, 0.018))
	info["yoke"] = yoke
	# allarmi: la spia rossa "MASTER WARNING" e il cartello lampeggiante sopra il parabrezza
	var warn_m := _emit("aereo_allarme", Color(1.0, 0.08, 0.04), 4.0)
	info["warn_m"] = warn_m
	for x in [-0.12, 0.72]:
		var wx: float = x
		Forme.mi(root, Forme.box(0.09, 0.035, 0.02), warn_m, o + Vector3(wx, 0.87, 0.6), Vector3(-30, 0, 0), Vector3.ONE, false)
	var pull := _lab(root, "PULL UP", o + Vector3(0.3, 1.78, 0.62), 96, 0.0012, Color(3.0, 0.25, 0.15), Color(0.2, 0, 0), 8)
	pull.rotation_degrees = Vector3(0, 0, 0)
	info["pull"] = pull
	info["warn"] = _omni(root, o + Vector3(0.3, 1.5, 0.4), Color(1.0, 0.1, 0.05), 0.0, 2.6, 0.5)
	# bagliore degli strumenti dal basso (verde-azzurro) sui visi
	_omni(root, o + Vector3(0.3, 0.95, 0.7), Color(0.45, 0.75, 1.0), 0.55, 1.3)
	# telaio del parabrezza (montanti spessi ai lati, tra noi e loro) e il vetro bagnato dalla pioggia
	Forme.mi(root, Forme.box(0.16, 1.4, 0.12), black, o + Vector3(-0.78, 1.45, 1.02), Vector3(0, 0, -16))
	Forme.mi(root, Forme.box(0.16, 1.4, 0.12), black, o + Vector3(1.38, 1.45, 1.02), Vector3(0, 0, 16))
	Forme.mi(root, Forme.box(2.4, 0.12, 0.12), black, o + Vector3(0.3, 1.98, 1.0))
	Forme.mi(root, Forme.box(2.4, 0.08, 0.1), black, o + Vector3(0.3, 0.86, 1.0))
	var rain := Forme.mat("aereo_pioggia", "", {"albedo_texture": Forme.tex("pioggia_vetro_a.png"), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"albedo_color": Color(0.92, 0.95, 1.0, 0.2), "roughness": 0.05, "metallic_specular": 1.0, "uv1_scale": Vector3(10.0, 5.6, 1.0), "cull_mode": BaseMaterial3D.CULL_DISABLED})
	Forme.mi(root, Forme.quad(2.1, 1.1), rain, o + Vector3(0.3, 1.42, 1.0), Vector3(0, 180, 0), Vector3.ONE, false)
	info["rain_m"] = rain
	# finestrini laterali: fuori e' notte di tempesta, coi lampi
	var storm := Forme.mat("aereo_tempesta", "notte", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(0.25, 0.3, 0.42)})
	Forme.mi(root, Forme.quad(0.9, 0.5), storm, o + Vector3(-0.9, 1.34, 0.32), Vector3(0, 90, 0))
	Forme.mi(root, Forme.quad(0.9, 0.5), storm, o + Vector3(1.5, 1.34, 0.32), Vector3(0, -90, 0))
	info["storm_m"] = storm
	info["bolt"] = _omni(root, o + Vector3(0.6, 2.6, 2.4), Color(0.75, 0.85, 1.0), 0.0, 6.0, 0.0, true)
	_omni(root, o + Vector3(-0.3, 1.3, 1.5), Color(0.75, 0.8, 1.0), 0.8, 2.5)
	# i personaggi: lui ai comandi, lei sul sedile del copilota che gli stringe la spalla e indica la pista
	_coppia(root, o, info, Vector3(0.58, 0.0, 0.08), -38.0, {"maglia": Color(0.72, 0.8, 0.92)})
	var son = info["son"]
	var mom = info["mom"]
	son.set_mode("cloche")
	mom.point_local = mom.to_local(o + Vector3(0.2, 1.25, 1.8))
	mom.set_mode("urla")
	# berretto da comandante e cuffia del figlio (piccolo tocco: si capisce subito chi pilota)
	info["need_cap"] = true
	info["cam_pos"] = o + Vector3(0.08, 1.4, 1.62)
	info["cam_target"] = o + Vector3(0.12, 1.02, 0.36)
	info["fov"] = 46.0
	info["fog_col"] = Color(0.03, 0.035, 0.05)
	info["ambient"] = 0.16
	info["dof_far"] = 2.4
	return info


# ================================================================ animazione (comune)

static func animate(info: Dictionary, t: float, delta: float) -> void:
	var son = info["son"]
	var mom = info["mom"]
	mom.look_target = (son.head as Node3D).global_transform * Vector3(0.085, 0.0, -0.01)
	_mano_sulla_spalla(son, mom, 0.042 if info["kind"] == "quiz" else 0.05)
	if info["kind"] == "quiz":
		_anim_quiz(info, t)
	else:
		_anim_aereo(info, t, delta)
	_shout(info, t)


# la mano della mamma APPOGGIATA sopra la spalla del figlio (non dentro): il polso sta appena fuori dalla spalla,
# dalla parte della mamma, il palmo poggia sul deltoide e le dita vanno verso il collo. Ricalcolata a ogni
# fotogramma, cosi' segue la spalla quando lui si muove.
static func _mano_sulla_spalla(son, mom, up: float) -> void:
	if mom.grab_local == Vector3.ZERO or son.torso == null:
		return
	if Ragazza.UmanoVero.mano_su_spalla(son, mom):
		return
	var top: Vector3 = son.shoulder_top_global(1, up)
	var bx: Vector3 = (son.global_transform.basis.x as Vector3).normalized()
	var bz: Vector3 = (son.global_transform.basis.z as Vector3).normalized()
	var wrist := top + bx * 0.08 + Vector3(0.0, -0.006, 0.0) - bz * 0.01
	var dir := (-bx + Vector3(0.0, 0.02, 0.0) + bz * 0.12).normalized()
	mom.grab_local = mom.to_local(wrist)
	mom.grab_dir = mom.global_transform.basis.inverse() * dir


static func _anim_quiz(info: Dictionary, t: float) -> void:
	# la risposta D (la sua) lampeggia arancione: "accendiamo la D?"; le altre restano blu
	var boxes: Array = info["answers"]
	var blink := fmod(t, 0.8) < 0.4
	for k in boxes.size():
		var m: StandardMaterial3D = boxes[k]
		if k == 3:
			m.emission = Color(1.0, 0.32, 0.0) if blink else Color(0.45, 0.12, 0.0)
			m.emission_energy_multiplier = 2.0
		else:
			m.emission = Color(0.04, 0.08, 0.35)
	var left := 15 - int(fmod(t, 16.0))
	var clock: Label3D = info["clock"]
	clock.text = "0:%02d" % left
	clock.modulate = Color(1.0, 0.2, 0.15) if left <= 5 else Color(1.0, 0.85, 0.3)
	(info["prize"] as Label3D).modulate = Color(1.0, 0.82, 0.3) * (1.0 + 0.25 * sin(t * 3.0))
	var bm: StandardMaterial3D = info["buzzer_m"]
	bm.emission_energy_multiplier = 1.5 + 1.5 * absf(sin(t * 4.0))
	(info["buzz_light"] as OmniLight3D).light_energy = 0.2 + 0.3 * absf(sin(t * 4.0))
	var beams: Array = info["beams"]
	for k in beams.size():
		var b: SpotLight3D = beams[k]
		var sw := sin(t * 0.6 + float(k) * 2.0)
		b.rotation = Vector3(deg_to_rad(-55.0 + 10.0 * cos(t * 0.45 + float(k))), deg_to_rad((1.0 - 2.0 * float(k)) * -20.0 + 25.0 * sw), 0.0)


static func _anim_aereo(info: Dictionary, t: float, delta: float) -> void:
	var son = info["son"]
	if info.get("need_cap", false) and son.head != null:
		# col modello vero il berretto va sull'osso della testa vera (non su quella fatta a mano, che e' nascosta)
		var testa: Node3D = son.head
		var pos := CAP_POS
		var uv = Ragazza.UmanoVero.di(son)
		if uv != null:
			testa = uv.attacca("Head")
			pos = CAP_POS_VERO
		if testa != null:
			info["need_cap"] = false
			_cap(testa, pos, 1.15 if uv != null else 1.0)
	# la cloche segue le mani (stessa formula della posa)
	(info["yoke"] as Node3D).rotation = Vector3(0.0, 0.0, Ragazza.cloche_roll(son.mode_t))
	# allarme rosso a scatti
	var on := fmod(t, 0.7) < 0.35
	(info["warn_m"] as StandardMaterial3D).emission_energy_multiplier = 5.0 if on else 0.4
	(info["pull"] as Label3D).visible = on
	(info["warn"] as OmniLight3D).light_energy = 0.45 if on else 0.05
	# pioggia che scorre giu' per il vetro
	var rm: StandardMaterial3D = info["rain_m"]
	rm.uv1_offset = Vector3(fmod(t * 0.05, 1.0), fmod(-t * 0.35, 1.0), 0.0)
	# lampi: un doppio flash ogni pochi secondi
	info["flash"] = maxf(0.0, float(info["flash"]) - delta * 4.0)
	if t > float(info["next_flash"]):
		info["flash"] = 1.0
		info["next_flash"] = t + (0.15 if randf() < 0.4 else 2.5 + randf() * 3.0)
	var f: float = info["flash"]
	(info["bolt"] as OmniLight3D).light_energy = 9.0 * f
	(info["storm_m"] as StandardMaterial3D).albedo_color = Color(0.25, 0.3, 0.42).lerp(Color(1.6, 1.7, 2.0), f)
	# turbolenza: le maschere dell'ossigeno ballano
	var masks: Array = info["masks"]
	for k in masks.size():
		(masks[k] as Node3D).rotation = Vector3(0.25 * sin(t * 2.1 + float(k)), 0.0, 0.3 * sin(t * 1.7 + float(k) * 1.3))


# berretto da comandante sulla testa del figlio
static func _cap(head: Node3D, pos: Vector3 = CAP_POS, sc: float = 1.0) -> void:
	var navy := Forme.mat("berretto_comandante", "", {"albedo_color": Color(0.05, 0.07, 0.16), "roughness": 0.55})
	var gold := Forme.mat("berretto_oro", "", {"albedo_color": Color(0.9, 0.68, 0.2), "metallic": 0.9, "roughness": 0.3})
	var visor := Forme.mat("berretto_visiera", "", {"albedo_color": Color(0.02, 0.02, 0.02), "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
	var cap := Node3D.new()
	cap.name = "Berretto"
	cap.position = pos
	cap.scale = Vector3.ONE * sc
	cap.rotation_degrees = Vector3(-6, 0, 0)
	head.add_child(cap)
	Forme.mi(cap, Forme.cyl(0.118, 0.105, 0.07, 28), navy, Vector3(0, 0.0, 0))
	Forme.mi(cap, Forme.cyl(0.135, 0.12, 0.025, 28), navy, Vector3(0, 0.045, 0.005), Vector3.ZERO, Vector3(1.0, 1.0, 1.06))
	Forme.mi(cap, Forme.cyl(0.107, 0.107, 0.012, 28), gold, Vector3(0, -0.02, 0))
	Forme.mi(cap, Forme.cyl(0.11, 0.11, 0.008, 28), visor, Vector3(0, -0.035, 0.07), Vector3(18, 0, 0), Vector3(0.85, 1.0, 0.55))
	Forme.mi(cap, Forme.sphere(0.018, 10), gold, Vector3(0, 0.005, 0.112), Vector3.ZERO, Vector3(1.4, 1.0, 0.4))

const CAP_POS := Vector3(0.0, 0.095, -0.005)
const CAP_POS_VERO := Vector3(-0.005, 0.172, 0.03)   # sull'osso Head del modello vero del figlio (sopra la fronte, copre i capelli)


static func _shout(info: Dictionary, t: float) -> void:
	var mom = info["mom"]
	var shouts: Array = info["shouts"]
	var cyc := fmod(t, 2.3) / 2.3
	var s := clampf(sin(cyc * TAU) * 1.8, 0.0, 1.0)
	if s > 0.5 and t - float(info["last"]) > 1.6:
		info["last"] = t
		info["shout_i"] = (int(info["shout_i"]) + 1) % shouts.size()
	var age := t - float(info["last"])
	info["shout_text"] = shouts[int(info["shout_i"])]
	info["shout_alpha"] = clampf(1.8 - age, 0.0, 1.0)
	info["shout_pop"] = 0.7 + 0.3 * clampf(age * 6.0, 0.0, 1.0)
	info["shout_shake"] = s
	info["mouth"] = (mom.head as Node3D).global_transform * Vector3(0.0, -0.06, 0.1)
