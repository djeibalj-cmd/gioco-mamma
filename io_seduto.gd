extends Node3D
# LIVELLO 2: il mio corpo seduto al tavolo e il telefono nella mano destra.
# Il telefono riposa sulla coscia destra (fuori dall'inquadratura quando guardo Giulia);
# quando abbasso lo sguardo la mano lo solleva davanti alla pancia, appena sotto il bordo del
# tavolo, girato verso i miei occhi. Il braccio si piega da solo (cinematica inversa a 2 ossa).
# Lo schermo e' "vivo": durata della chiamata e onde della voce della mamma in tempo reale.
#
#   var io := IoSeduto.new();  add_child(io)
#   io.update(delta, quanto_e_alzato_0_1, mamma_parla, secondi_di_chiamata)
#
# Coordinate: come il livello (occhi in (0, 1.22, 0), guardo verso -Z, la mia destra e' +X).

const Forme := preload("res://forme.gd")
const Ragazza := preload("res://ragazza.gd")
const Sala := preload("res://sala3d.gd")
const GD := preload("res://giulia_dati.gd")

const SHOULDER_R := Vector3(0.19, 1.03, 0.06)
const SHOULDER_L := Vector3(-0.19, 1.03, 0.06)
const UPPER := 0.29
const FORE := 0.265
const PHONE_REST := Vector3(0.115, 0.668, -0.26)    # sdraiato sulla coscia destra
const PHONE_UP := Vector3(0.035, 0.715, -0.17)      # sollevato, sotto il bordo del tavolo
const EYE_DOWN := Vector3(0.0, 1.117, -0.075)       # dove sono gli occhi quando chino la testa
const PHONE_W := 0.074
const PHONE_H := 0.156
const SCREEN_PX := Vector2i(384, 832)

var t := 0.0
var phone: Node3D
var hand_r: Node3D
var upper_r: MeshInstance3D
var fore_r: MeshInstance3D
var cuff_r: MeshInstance3D
var glow: OmniLight3D
var screen_vp: SubViewport
var time_label: Label
var wave: Array[ColorRect] = []
var wave_h: Array[float] = []
var shirt: StandardMaterial3D
var jacket: StandardMaterial3D
var skin: StandardMaterial3D


func _ready() -> void:
	shirt = Forme.mat("camicia_io", "camicia", {"normal_scale": 0.6, "albedo_color": Color(0.8, 0.87, 1.0), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
	jacket = Forme.mat("giacca_io2", "velluto", {"albedo_color": Color(0.13, 0.15, 0.24), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "normal_scale": 0.3, "rim_enabled": true, "rim": 0.25})
	var trousers := Forme.mat("pantaloni_io2", "velluto", {"albedo_color": Color(0.22, 0.24, 0.33), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6), "normal_scale": 0.3, "rim_enabled": true, "rim": 0.3})
	var tie := Forme.mat("cravatta_io", "raso", {"albedo_color": Color(1.6, 0.25, 0.3), "uv1_triplanar": true, "uv1_scale": Vector3(8, 8, 8)})
	skin = Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var napkin := Forme.mat("tovagliolo_io", "lino", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3), "cull_mode": BaseMaterial3D.CULL_DISABLED, "albedo_color": Color(0.55, 0.1, 0.13)})
	var shoes := Forme.mat("scarpe_io", "", {"albedo_color": Color(0.03, 0.025, 0.02), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.6})

	# busto: giacca (tornio schiacciato), camicia e cravatta nell'apertura
	var prof := Forme.pts([[0.0, 0.0], [0.15, 0.0], [0.158, 0.12], [0.165, 0.27], [0.185, 0.38], [0.19, 0.42], [0.16, 0.465], [0.07, 0.48], [0.0, 0.482]])
	Forme.mi(self, Forme.lathe("busto_io", prof, 32), jacket, Vector3(0, 0.58, 0.1), Vector3(-3, 0, 0), Vector3(1.0, 1.0, 0.62))
	Forme.mi(self, Forme.box(0.11, 0.36, 0.01), shirt, Vector3(0, 0.86, 0.004), Vector3(-6, 0, 0))
	Forme.mi(self, Forme.box(0.045, 0.32, 0.008), tie, Vector3(0, 0.88, -0.003), Vector3(-6, 0, 0))
	for s in [-1.0, 1.0]:
		var sd: float = s
		# risvolti della giacca
		Forme.mi(self, Forme.box(0.05, 0.3, 0.012), jacket, Vector3(sd * 0.075, 0.9, 0.0), Vector3(-6, 0, sd * -12.0))
		# cosce (piu' larghe verso l'anca), ginocchia, gambe e scarpe (sotto il tavolo)
		var thigh := Forme.lathe("coscia_io", Forme.pts([[0.0, 0.0], [0.058, 0.0], [0.066, 0.03], [0.07, 0.15], [0.08, 0.32], [0.088, 0.44], [0.07, 0.5], [0.0, 0.51]]), 24)
		var th := Forme.mi(self, thigh, trousers)
		_place_between(th, Vector3(sd * 0.115, 0.6, -0.45), Vector3(sd * 0.1, 0.585, 0.06))
		th.scale = Vector3(1.0, 1.0, 0.85)
		Forme.mi(self, Forme.sphere(0.06, 16), trousers, Vector3(sd * 0.116, 0.598, -0.448))
		_limb(Vector3(sd * 0.116, 0.598, -0.45), Vector3(sd * 0.12, 0.1, -0.47), 0.052, trousers)
		Forme.mi(self, Forme.box(0.1, 0.07, 0.27), shoes, Vector3(sd * 0.12, 0.035, -0.53))
	# tovagliolo appoggiato sulle cosce: stesso drappeggio della tovaglia, in piccolo
	Forme.mi(self, Sala._cloth_mesh(0.15, 0.07, -1.0, 17), napkin, Vector3(0.0, 0.689, -0.25), Vector3(2.0, 6.0, 0.0))

	# mano sinistra appoggiata sul bordo del tavolo, con naturalezza (ferma)
	var lw := Vector3(-0.17, 0.793, -0.33)
	var lf := Vector3(0.32, -0.04, -1.0).normalized()
	var lp := Vector3(0.0, -1.0, 0.0)
	_hand(GD.MANO_RILASSATA, true, lw, lf, lp)
	var r := _ik(SHOULDER_L, lw - lf * 0.012, UPPER, FORE, SHOULDER_L + Vector3(-0.4, -0.35, 0.1))
	_seg(_arm_mesh(UPPER, 0.046), SHOULDER_L, r[0])
	_seg(_arm_mesh(FORE, 0.041), r[0], r[1])
	var cuff := Forme.mi(self, Forme.cyl(0.035, 0.035, 0.024, 20), shirt)
	_place_between(cuff, lw - lf * 0.03, lw - lf * 0.006)

	# mano destra, braccio e telefono (si muovono)
	hand_r = _hand(GD.MANO_RILASSATA, false, PHONE_REST, Vector3.FORWARD, Vector3.UP)
	upper_r = Forme.mi(self, _arm_mesh(UPPER, 0.046), jacket)
	fore_r = Forme.mi(self, _arm_mesh(FORE, 0.041), jacket)
	cuff_r = Forme.mi(self, Forme.cyl(0.035, 0.035, 0.024, 20), shirt)
	_build_phone()
	update(0.0, 0.0, false, 0.0)


# ------------------------------------------------------------ telefono con schermo vivo

func _build_phone() -> void:
	phone = Node3D.new()
	add_child(phone)
	var body := Forme.mat("telefono_io2", "", {"albedo_color": Color(0.05, 0.05, 0.06), "metallic": 0.8, "roughness": 0.22})
	var frame := Forme.mat("telefono_bordo", "", {"albedo_color": Color(0.55, 0.56, 0.6), "metallic": 1.0, "roughness": 0.18})
	Forme.mi(phone, Forme.box(PHONE_W, PHONE_H, 0.0075), body)
	Forme.mi(phone, Forme.box(PHONE_W + 0.0016, PHONE_H + 0.0016, 0.0045), frame)    # bordo metallico
	# schermo: una piccola interfaccia 2D disegnata in un SubViewport
	screen_vp = SubViewport.new()
	screen_vp.size = SCREEN_PX
	screen_vp.disable_3d = true
	screen_vp.transparent_bg = false
	screen_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(screen_vp)
	var bg := TextureRect.new()
	bg.texture = Forme.tex("schermo_sfondo_a.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE     # prima di size: altrimenti resta grande quanto l'immagine
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(SCREEN_PX)
	screen_vp.add_child(bg)
	var bold := _font("Poppins-Bold.ttf")
	var reg := _font("Poppins-Regular.ttf")
	var name_l := _label("Mamma", bold, 44, Color.WHITE, 342)
	time_label = _label("00:00", reg, 23, Color(0.75, 0.87, 0.79), 396)
	name_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	for i in 22:
		var b := ColorRect.new()
		b.color = Color(0.32, 0.9, 0.55)
		b.size = Vector2(6, 8)
		b.position = Vector2(65 + i * 12, 500)
		screen_vp.add_child(b)
		wave.append(b)
		wave_h.append(8.0)
	var scr := StandardMaterial3D.new()
	scr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr.albedo_texture = screen_vp.get_texture()
	scr.albedo_color = Color(1.12, 1.12, 1.12)
	scr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Forme.mi(phone, Forme.quad(PHONE_W - 0.005, PHONE_H - 0.006), scr, Vector3(0, 0, 0.00385), Vector3.ZERO, Vector3.ONE, false)
	# vetro dello schermo (riflesso leggero delle luci)
	var glass := Forme.mat("vetro_schermo", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(1, 1, 1, 0.03), "roughness": 0.03, "metallic_specular": 1.0})
	Forme.mi(phone, Forme.quad(PHONE_W - 0.002, PHONE_H - 0.002), glass, Vector3(0, 0, 0.0040), Vector3.ZERO, Vector3.ONE, false)
	# luce fredda dello schermo: illumina mano e tovagliolo quando lo guardo
	glow = OmniLight3D.new()
	Forme.put(glow, {"light_color": Color(0.6, 0.78, 0.95), "light_energy": 0.0, "omni_range": 0.35, "omni_attenuation": 1.2, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	add_child(glow)


func _label(txt: String, f: Font, fs: int, col: Color, y: float) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = Vector2(0, y)
	l.size = Vector2(SCREEN_PX.x, fs * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	screen_vp.add_child(l)
	return l


func _font(file: String) -> Font:
	var p := "res://assets/font/" + file
	if ResourceLoader.exists(p):
		var f = load(p)
		if f is Font:
			return f
	return ThemeDB.fallback_font


# ------------------------------------------------------------ aggiornamento (ogni fotogramma)

# up: 0 = telefono sulla coscia, 1 = sollevato davanti agli occhi (puo' superare 1 di poco: rimbalzo)
func update(delta: float, up: float, voice: bool, call_time: float) -> void:
	t += delta
	var k := clampf(up, 0.0, 1.0)
	var over := up - k                                       # piccolo rimbalzo oltre l'arrivo
	var pos := PHONE_REST.lerp(PHONE_UP, k) + Vector3(0, over * 0.03, 0)
	# mentre lo tengo in mano: respiro e un filo di tremolio
	pos += Vector3(sin(t * 1.7) * 0.0015, sin(t * 1.3) * 0.002 + sin(t * 9.0) * 0.0004, 0.0) * k
	var n_rest := Vector3(0.0, 0.94, 0.34).normalized()
	var n_up := (EYE_DOWN - PHONE_UP).normalized()
	var n := n_rest.slerp(n_up, k)
	var y := Vector3.FORWARD - n * n.dot(Vector3.FORWARD)
	y = y.normalized()
	# lo giro leggermente verso il centro (lo tengo con la destra)
	y = y.rotated(n, deg_to_rad(-8.0) * k + deg_to_rad(-12.0) * (1.0 - k))
	var x := y.cross(n).normalized()
	var b := Basis(x, y, n)
	phone.transform = Transform3D(b, pos)
	# la mano destra tiene il telefono come si fa davvero: palmo dietro, dita che avvolgono il
	# bordo sinistro, pollice lungo il bordo destro verso l'alto (asse mano: Y dita, Z palmo, X pollice)
	var hf := (-x * 0.72 + y * 0.69).normalized()          # dita in diagonale verso l'angolo in alto a sinistra
	var hb := Basis(hf.cross(n).normalized(), hf, n)
	var wrist := pos + x * 0.058 - y * 0.082 - n * 0.019
	hand_r.transform = Transform3D(hb.scaled(Vector3(1.05, 1.05, 1.05)), wrist)
	var pole := SHOULDER_R + Vector3(0.38, -0.25, 0.3)
	var r := _ik(SHOULDER_R, wrist - hf * 0.012, UPPER, FORE, pole)
	_place_between(upper_r, SHOULDER_R, r[0])
	_place_between(fore_r, r[0], r[1])
	_place_between(cuff_r, wrist - hf * 0.032, wrist - hf * 0.008)
	glow.position = pos + n * 0.07
	glow.light_energy = 0.035 * k
	# schermo: si aggiorna solo quando lo guardo
	if k > 0.02:
		screen_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		time_label.text = "%02d:%02d" % [int(call_time) / 60, int(call_time) % 60]
		for i in wave.size():
			var target := 8.0
			if voice:
				target = 8.0 + absf(sin(t * 9.0 + float(i) * 0.7) * cos(t * 3.3 + float(i) * 1.3)) * 70.0
			wave_h[i] = lerpf(wave_h[i], target, minf(1.0, delta * 14.0))
			wave[i].size.y = wave_h[i]
			wave[i].position.y = 510.0 - wave_h[i] * 0.5
	else:
		screen_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ------------------------------------------------------------ utilita'

func _hand(data: Dictionary, mirror: bool, wrist: Vector3, fwd: Vector3, palm: Vector3) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	var mi := MeshInstance3D.new()
	mi.mesh = Ragazza._mesh(data, mirror)
	mi.material_override = skin
	h.add_child(mi)
	fwd = fwd.normalized()
	palm = (palm - fwd * palm.dot(fwd)).normalized()
	var hx := fwd.cross(palm).normalized()
	h.transform = Transform3D(Basis(hx, fwd, palm).scaled(Vector3(1.12, 1.12, 1.12)), wrist)
	return h


func _arm_mesh(length: float, r: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = length + r * 2.0
	m.radial_segments = 20
	m.rings = 6
	return m


func _seg(mesh: Mesh, a: Vector3, b: Vector3) -> void:
	var mi := Forme.mi(self, mesh, jacket)
	_place_between(mi, a, b)


func _limb(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := Forme.mi(self, _arm_mesh(a.distance_to(b), r), mat)
	_place_between(mi, a, b)


func _place_between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var yv := (b - a).normalized()
	var ref := Vector3.BACK
	if absf(yv.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv).normalized()
	n.transform = Transform3D(Basis(xv, yv, zv), (a + b) * 0.5)


func _ik(a: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := target - a
	var dist := clampf(d.length(), 0.02, l1 + l2 - 0.002)
	var dir := d.normalized()
	var xx := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - xx * xx, 0.0))
	var pp := pole - a
	pp = pp - dir * pp.dot(dir)
	if pp.length() < 0.0001:
		pp = dir.cross(Vector3.RIGHT)
	pp = pp.normalized()
	return [a + dir * xx + pp * h, a + dir * dist]
