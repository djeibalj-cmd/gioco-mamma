extends Node3D
# SCHERMATA INIZIALE (home) in 3D
# Tramonto in montagna: a sinistra la mamma che urla dalla roccia, a destra il figlio
# al telefono in equilibrio su un cavo tra due vette. Al centro titolo e menu (mouse).

const Forme := preload("res://forme.gd")
const Persona := preload("res://persona.gd")
const Scantinato := preload("res://scantinato3d.gd")
const Spoiler := preload("res://spoiler3d.gd")

var QUALITY: int = Impostazioni.qualita_livelli()
const SAVE_PATH := "user://save.cfg"
# true = tutti i livelli giocabili subito (versione di prova). Metti false per il gioco normale.
const SBLOCCA_TUTTO := false
const Demo := preload("res://demo.gd")
const CAM_POS := Vector3(0, 3.0, 10.0)
const CAM_TARGET := Vector3(0, 3.3, -8.0)
const SON_X := 6.0
const Commedia := preload("res://commedia.gd")
const LEVELS := [
	["IL CAMERIERE", "Porta il panino al tavolo senza farlo cadere.", "3D"],
	["L'APPUNTAMENTO", "Cena con Giulia. Il telefono e' sotto il tavolo...", "3D"],
	["LA FUGA", "Scappa dai carabinieri. Lei vuole sapere se hai mangiato.", "3D"],
	["IL COLLOQUIO", "Non sudare davanti alla selezionatrice.", "3D"],
	["LA MAMMA IN PERSONA", "Il boss. Scappa per casa e schiva le ciabatte.", "3D"],
	["IL FUNAMBOLO", "Un cavo tra due montagne. Lei vuole sapere se ti sei coperto.", "3D"],
	["IL FUNERALE", "Lo zio Gino e' morto. Non ridere. Non ridere. NON RIDERE.", "3D"],
	["LA CALL DI LAVORO", "Riunione col capo, microfono acceso, mamma in linea.", "3D"],
	["L'ESAME DI GUIDA", "L'esaminatore ha bocciato anche sua madre.", "3D"],
	["L'EREDITA'", "Il boss: la zia Carmela. Arraffa l'eredita' prima di lei.", "3D"],
	["L'ALDILA'", "Sei morto. Lei chiama lo stesso.", "3D"],
	["IL DENTISTA", "Bocca aperta, trapano acceso. E lei chiama.", "3D"],
	["INFERNO", "La Divina Chiamata, I. Cadi nei gironi. Lei chiama.", "3D"],
	["PURGATORIO", "La Divina Chiamata, II. Parkour sulla montagna.", "3D"],
	["PARADISO", "La Divina Chiamata, III. Lassu' ti aspetta lei.", "3D"],
	["13 BIS - LUCIFERO", "Livello extra: il boss dell'Inferno, subito, senza rifare la caduta.", "3D"],
	["14 BIS - L'ARCHIVISTA", "Livello extra: il boss del Purgatorio, subito, senza rifare la salita.", "3D"],
	["15 BIS - LA MAMMA", "Livello extra: il boss finale. Lei. Di persona. Sulla Candida Rosa.", "3D"],
]
const BIS := 15                    # indice della scheda "13 bis" (Lucifero diretto): si sblocca col livello 13
const BIS2 := 16                   # indice della scheda "14 bis" (l'Archivista diretto): si sblocca col livello 14
const BIS3 := 17                   # indice della scheda "15 bis" (la mamma, boss finale): si sblocca col livello 15
const SCENES := ["res://cameriere3d.tscn", "res://appuntamento3d.tscn", "res://fuga3d.tscn", "res://colloquio3d.tscn", "res://mamma3d.tscn",
	"res://funambolo3d.tscn", "res://funerale3d.tscn", "res://call3d.tscn", "res://patente3d.tscn", "res://eredita3d.tscn",
	"res://aldila3d.tscn", "res://dentista3d.tscn", "res://inferno3d.tscn", "res://purgatorio3d.tscn", "res://paradiso3d.tscn", "res://lucifero3d.tscn", "res://archivista3d.tscn", "res://mamma_boss3d.tscn"]         # "" = livello segnaposto (scheda "IN ARRIVO")
const SHOUTS := ["RISPONDI!!!", "HAI MANGIATO?!", "PRONTO?!?", "TI SEI COPERTO?!", "CHIAMA LA ZIA!", "MADONNA MIA!"]
const ORANGE := Color(1.0, 0.6, 0.26)
const BOMB_O := Vector3(-500.0, 0.0, 0.0)
const QUIZ_O := Vector3(-500.0, 0.0, 40.0)     # pagina 2: lo studio del quiz
const AEREO_O := Vector3(-500.0, 0.0, 80.0)    # pagina 3: la cabina dell'aereo     # lo scantinato della scelta livelli, lontano dalle montagne

var t := 0.0
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var cam_off := Vector3.ZERO
var mounts: Array = []        # [centro, raggio, altezza, plateau, noise]
var wire_a := Vector3.ZERO
var wire_b := Vector3.ZERO
var wire_segs: Array[MeshInstance3D] = []
var son
var mom
var shout_label: Label3D
var shout_i := 0
var last_shout := 0.0
var rings: Array[MeshInstance3D] = []
var ring_mats: Array[StandardMaterial3D] = []

var font_bold: Font
var font_med: Font
var font_reg: Font
var ui: CanvasLayer
var menu_root: Control
var levels_root: Control
var toast: Label
var toast_t := 0.0
var fade: ColorRect
var busy := false
var unlocked := 1
var music: AudioStreamPlayer
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var bomb := {}
var in_levels := false
var title_lbl: Label
var sub_lbl: Label
var bomb_off := Vector3.ZERO
var shout2d: Label
const PER_PAGE := 5
const CartaLivello := preload("res://carta_livello.gd")
const TEMI_LIVELLI := ["cameriere", "appuntamento", "fuga", "colloquio", "mamma", "funambolo", "funerale", "call", "patente", "eredita", "aldila", "dentista", "inferno", "purgatorio", "paradiso", "inferno", "purgatorio", "paradiso"]
var desc_lbl: Label
var level_pages: Array[Control] = []
var page_idx := 0
var arrow_next: Button
var arrow_prev: Button
var spoilers: Array = []         # sfondi 3D delle pagine 2 e 3 (anteprime dei livelli speciali)
var spoiler_roots: Array[Node3D] = []
var play_btn: Button
var back_btn: Button
var page_cards: Array = []      # per pagina: i pulsanti delle schede (navigazione col controller)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X if QUALITY >= 2 else Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, LEVELS.size())
	if SBLOCCA_TUTTO or Demo.ATTIVA:
		unlocked = LEVELS.size()
	_build_environment()
	_build_landscape()
	_build_characters()
	bomb = Scantinato.build(self, BOMB_O)
	for k in 2:
		var r := Node3D.new()
		add_child(r)
		spoiler_roots.append(r)
		spoilers.append(Spoiler.build_quiz(r, QUIZ_O) if k == 0 else Spoiler.build_aereo(r, AEREO_O))
		r.visible = false
	_build_ui()
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 1.4)
	# tarantella della home, entra in dissolvenza
	music = Forme.player(self, "musica_home.ogg", -40.0, true)
	music.play()
	create_tween().tween_property(music, "volume_db", -6.0, 1.8)


# ------------------------------------------------------------ cielo, sole, nebbia

func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	Forme.put(psm, {
		"sky_top_color": Color(0.16, 0.2, 0.42), "sky_horizon_color": Color(1.0, 0.55, 0.32), "sky_curve": 0.12,
		"ground_bottom_color": Color(0.12, 0.08, 0.1), "ground_horizon_color": Color(0.85, 0.45, 0.3), "ground_curve": 0.05,
		"sun_angle_max": 25.0, "sun_curve": 0.08, "sky_energy_multiplier": 1.0, "use_debanding": true,
	})
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	Forme.put(env, {
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY, "ambient_light_energy": 0.55,
		"tonemap_mode": Environment.TONE_MAPPER_ACES, "tonemap_exposure": 1.0,
		"glow_enabled": true, "glow_intensity": 0.9, "glow_strength": 1.1, "glow_bloom": 0.12, "glow_hdr_threshold": 0.9,
		"glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT,
		"fog_enabled": true, "fog_light_color": Color(0.82, 0.5, 0.42), "fog_density": 0.006,
		"fog_aerial_perspective": 0.5, "fog_sun_scatter": 0.35, "fog_sky_affect": 0.0,
		"adjustment_enabled": true, "adjustment_contrast": 1.08, "adjustment_saturation": 1.1,
	})
	if QUALITY >= 1:
		Forme.put(env, {"ssao_enabled": true, "ssao_radius": 1.5, "ssao_intensity": 1.6,
			"volumetric_fog_enabled": true, "volumetric_fog_density": 0.006, "volumetric_fog_albedo": Color(1.0, 0.85, 0.75),
			"volumetric_fog_anisotropy": 0.75, "volumetric_fog_length": 60.0})
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# sole basso, dietro le montagne: i personaggi sono in controluce
	sun = DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(0.12, -0.13, 1.0).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.62, 0.38), "light_energy": 1.6, "shadow_enabled": true,
		"directional_shadow_max_distance": 40.0, "light_volumetric_fog_energy": 1.5, "light_angular_distance": 1.0})
	add_child(sun)
	# luce fredda da davanti, per leggere le forme
	fill = DirectionalLight3D.new()
	fill.transform.basis = Basis.looking_at(Vector3(-0.3, -0.4, -1.0).normalized(), Vector3.UP)
	Forme.put(fill, {"light_color": Color(0.45, 0.55, 0.9), "light_energy": 0.35, "shadow_enabled": false, "sky_mode": DirectionalLight3D.SKY_MODE_LIGHT_ONLY})
	add_child(fill)
	cam = Camera3D.new()
	Forme.put(cam, {"fov": 48.0, "near": 0.05, "far": 400.0, "current": true})
	add_child(cam)
	cam.position = CAM_POS
	cam.look_at(CAM_TARGET, Vector3.UP)
	cam_attr = CameraAttributesPractical.new()
	Forme.put(cam_attr, {"dof_blur_far_enabled": QUALITY >= 1, "dof_blur_far_distance": 40.0, "dof_blur_far_transition": 60.0, "dof_blur_amount": 0.05})
	cam.attributes = cam_attr


# ------------------------------------------------------------ montagne, nuvole, cavo

func _height(m: Array, x: float, z: float) -> float:
	var c: Vector3 = m[0]
	var radius: float = m[1]
	var hgt: float = m[2]
	var plateau: float = m[3]
	var nz: FastNoiseLite = m[4]
	var d := Vector2(x, z).length() / radius
	var f := pow(clampf(1.0 - d, 0.0, 1.0), 1.35)
	var n := nz.get_noise_2d(x + c.x, z + c.z)
	return minf(hgt * f + n * hgt * 0.13 * (0.25 + f), plateau)


func _mountain(c: Vector3, radius: float, hgt: float, plateau: float, seed_v: int, res: int, mat: Material) -> Array:
	var nz := FastNoiseLite.new()
	nz.seed = seed_v
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 1.4 / radius
	nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	nz.fractal_octaves = 5
	var m: Array = [c, radius, hgt, plateau, nz]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in res + 1:
		for i in res + 1:
			var x := -radius + 2.0 * radius * float(i) / float(res)
			var z := -radius + 2.0 * radius * float(j) / float(res)
			st.set_uv(Vector2(x, z) * 0.2)
			st.add_vertex(Vector3(x, _height(m, x, z), z))
	for j in res:
		for i in res:
			var i00 := j * (res + 1) + i
			var i10 := i00 + 1
			var i01 := i00 + res + 1
			var i11 := i01 + 1
			st.add_index(i00)
			st.add_index(i10)
			st.add_index(i01)
			st.add_index(i10)
			st.add_index(i11)
			st.add_index(i01)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = c
	add_child(mi)
	mounts.append(m)
	return m


func _top_y(m: Array, lx: float, lz: float) -> float:
	var c: Vector3 = m[0]
	return c.y + _height(m, lx, lz)


func _build_landscape() -> void:
	var rock := Forme.mat("roccia", "roccia", {"uv1_triplanar": true, "uv1_scale": Vector3(0.16, 0.16, 0.16), "normal_scale": 1.4})
	var rock_far := Forme.mat("roccia_lontana", "roccia", {"uv1_triplanar": true, "uv1_scale": Vector3(0.05, 0.05, 0.05), "albedo_color": Color(0.75, 0.72, 0.8)})
	# le due vette del cavo e la roccia della mamma
	var left := _mountain(Vector3(-9.6, -12.0, -4.0), 9.0, 18.5, 16.6, 11, 120, rock)
	var right := _mountain(Vector3(10.2, -12.0, -5.0), 9.0, 19.0, 16.9, 23, 120, rock)
	var ledge := _mountain(Vector3(-4.4, -8.0, 4.6), 4.2, 14.0, 9.0, 37, 90, rock)
	# catene lontane
	_mountain(Vector3(-30, -16, -55), 26.0, 34.0, 99.0, 51, 70, rock_far)
	_mountain(Vector3(18, -16, -70), 30.0, 40.0, 99.0, 52, 70, rock_far)
	_mountain(Vector3(-2, -18, -110), 40.0, 44.0, 99.0, 53, 60, rock_far)
	_mountain(Vector3(55, -16, -60), 26.0, 30.0, 99.0, 54, 60, rock_far)
	_build_clouds()
	# pali e cavo
	var wood := Forme.mat("palo", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.6, 0.5, 0.45)})
	var steel := Forme.mat("cavo", "", {"albedo_color": Color(0.15, 0.15, 0.16), "metallic": 0.9, "roughness": 0.35})
	var la := Vector3(-9.6 + 0.4, 0, -4.0)
	la.y = _top_y(left, 0.4, 0.0)
	var lb := Vector3(10.2 - 0.4, 0, -5.0)
	lb.y = _top_y(right, -0.4, 0.0)
	for p in [la, lb]:
		var base: Vector3 = p
		Forme.mi(self, Forme.cyl(0.07, 0.09, 1.5), wood, base + Vector3(0, 0.6, 0))
		Forme.mi(self, Forme.cyl(0.11, 0.11, 0.06), steel, base + Vector3(0, 1.32, 0))
	wire_a = la + Vector3(0, 1.28, 0)
	wire_b = lb + Vector3(0, 1.28, 0)
	var seg_mesh := Forme.cyl(0.011, 0.011, 1.0, 8)
	for i in 48:
		wire_segs.append(Forme.mi(self, seg_mesh, steel))
	# dove sta la mamma
	m_spot = Vector3(-3.5, _top_y(ledge, 0.9, -0.2), 4.4)


var m_spot := Vector3.ZERO


func _build_clouds() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D n1 : repeat_enable, filter_linear_mipmap;
uniform sampler2D n2 : repeat_enable, filter_linear_mipmap;
uniform vec4 lit : source_color = vec4(1.0, 0.7, 0.5, 1.0);
uniform vec4 shade : source_color = vec4(0.36, 0.3, 0.45, 1.0);
void fragment() {
	vec2 uv = UV * 7.0;
	float a = texture(n1, uv + TIME * vec2(0.004, 0.0015)).r;
	float b = texture(n2, uv * 2.7 - TIME * vec2(0.0025, 0.004)).r;
	float d = a * 0.68 + b * 0.32;
	float edge = 1.0 - smoothstep(0.3, 0.5, length(UV - 0.5));
	ALBEDO = mix(shade.rgb, lit.rgb, smoothstep(0.35, 0.85, d)) * 1.15;
	ALPHA = smoothstep(0.3, 0.62, d) * edge * 0.97;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for k in 2:
		var nt := NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.seed = 300 + k
		fn.frequency = 0.008 if k == 0 else 0.02
		fn.fractal_octaves = 5
		nt.noise = fn
		nt.seamless = true
		nt.width = 512
		nt.height = 512
		nt.generate_mipmaps = true
		mat.set_shader_parameter("n1" if k == 0 else "n2", nt)
	for layer in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = Forme.plane(260.0, 260.0)
		mi.material_override = mat
		mi.position = Vector3(0, -0.6 - float(layer) * 1.6, -40.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _wire_y(x: float, load_x: float, dip: float) -> float:
	var u := (x - wire_a.x) / (wire_b.x - wire_a.x)
	var y := lerpf(wire_a.y, wire_b.y, u) - 0.35 * 4.0 * u * (1.0 - u)
	var lv := 0.0
	if x < load_x:
		lv = (x - wire_a.x) / (load_x - wire_a.x)
	else:
		lv = (wire_b.x - x) / (wire_b.x - load_x)
	return y - dip * clampf(lv, 0.0, 1.0)


func _update_wire(dip: float) -> void:
	var n := wire_segs.size()
	var prev := Vector3(wire_a.x, _wire_y(wire_a.x, SON_X, dip), wire_a.z)
	for i in n:
		var u := float(i + 1) / float(n)
		var x := lerpf(wire_a.x, wire_b.x, u)
		var p := Vector3(x, _wire_y(x, SON_X, dip), lerpf(wire_a.z, wire_b.z, u))
		var d := p - prev
		var y := d.normalized()
		var xa := y.cross(Vector3.BACK).normalized()
		var za := xa.cross(y)
		wire_segs[i].transform = Transform3D(Basis(xa, y * d.length(), za), (p + prev) * 0.5)
		prev = p


# ------------------------------------------------------------ personaggi

func _build_characters() -> void:
	son = Persona.new("figlio")
	add_child(son)
	mom = Persona.new("mamma")
	mom.position = m_spot
	mom.rotation.y = deg_to_rad(100.0)
	add_child(mom)
	shout_label = Label3D.new()
	Forme.put(shout_label, {"font": _font("Poppins-Bold.ttf"), "font_size": 96, "pixel_size": 0.0032, "outline_size": 24,
		"modulate": Color(1.0, 0.93, 0.85), "outline_modulate": Color(0.55, 0.08, 0.05), "billboard": BaseMaterial3D.BILLBOARD_ENABLED,
		"no_depth_test": true, "text": SHOUTS[0]})
	add_child(shout_label)
	# "onde" della voce che partono dalla mamma verso il figlio
	for i in 3:
		var m := StandardMaterial3D.new()
		Forme.put(m, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
			"albedo_color": Color(1.0, 0.8, 0.6, 0.0), "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true, "cull_mode": BaseMaterial3D.CULL_DISABLED})
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 48
		tm.ring_segments = 6
		var r := Forme.mi(self, tm, m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		rings.append(r)
		ring_mats.append(m)


func _process(delta: float) -> void:
	t += delta
	# figlio sul cavo: il cavo si abbassa e rimbalza sotto il suo peso
	var dip := 0.28 + sin(t * 2.3) * 0.03
	_update_wire(dip)
	son.position = Vector3(SON_X, _wire_y(SON_X, SON_X, dip) + 0.012, lerpf(wire_a.z, wire_b.z, (SON_X - wire_a.x) / (wire_b.x - wire_a.x)))
	son.animate(delta)
	mom.animate(delta)
	# urlo della mamma: scritta che salta fuori e onde verso il figlio
	var s: float = mom.shout
	if s > 0.5 and t - last_shout > 2.0:
		last_shout = t
		shout_i = (shout_i + 1) % SHOUTS.size()
		shout_label.text = SHOUTS[shout_i]
	var mouth: Vector3 = mom.head_world + Vector3(0.12, 0.0, 0.0)
	var age := t - last_shout
	var pop := clampf(age * 6.0, 0.0, 1.0)
	shout_label.position = mouth + Vector3(0.9, 0.75 + age * 0.12, -0.2) + Vector3(sin(t * 40.0), cos(t * 37.0), 0) * 0.02 * s
	shout_label.scale = Vector3.ONE * (0.6 + 0.4 * pop) * (1.0 + 0.06 * s)
	shout_label.modulate.a = clampf(2.2 - age, 0.0, 1.0)
	shout_label.outline_modulate.a = shout_label.modulate.a
	var target: Vector3 = son.position + Vector3(0, 1.6, 0)
	for i in rings.size():
		var ph := fmod(t * 0.45 + float(i) / 3.0, 1.0)
		var p := mouth.lerp(target, ph)
		var dir := (target - mouth).normalized()
		var x := dir.cross(Vector3.UP).normalized()
		var rad := 0.12 + ph * 1.1
		rings[i].transform = Transform3D(Basis(x * rad, dir * rad, x.cross(dir) * rad), p)
		ring_mats[i].albedo_color.a = (1.0 - ph) * ph * 1.4 * (0.35 + s)
	# camera: respiro lento + parallasse col mouse
	var vs := get_viewport().get_visible_rect().size
	var mp := get_viewport().get_mouse_position() / vs - Vector2(0.5, 0.5)
	cam_off = cam_off.lerp(Vector3(mp.x * 0.6, -mp.y * 0.3, 0), minf(1.0, delta * 2.0))
	if in_levels:
		# scantinato: la camera respira e segue appena il mouse
		var sc := _page_scene()
		if page_idx == 0:
			Scantinato.animate(bomb, t, delta)
		else:
			Spoiler.animate(sc, t, delta)
		bomb_off = bomb_off.lerp(Vector3(mp.x * 0.08, -mp.y * 0.05, 0), minf(1.0, delta * 2.0))
		var cp: Vector3 = sc["cam_pos"]
		var ct: Vector3 = sc["cam_target"]
		cam.position = cp + bomb_off + Vector3(sin(t * 0.4) * 0.008, sin(t * 0.55) * 0.006, 0)
		cam.look_at(ct + bomb_off * 0.2, Vector3.UP)
		_place_shout()
	else:
		cam.position = CAM_POS + cam_off + Vector3(sin(t * 0.21) * 0.15, sin(t * 0.33) * 0.08, 0)
		cam.look_at(CAM_TARGET + cam_off * 0.3, Vector3.UP)
	if toast_t > 0.0:
		toast_t -= delta
		toast.modulate.a = clampf(toast_t * 2.0, 0.0, 1.0)


# ------------------------------------------------------------ interfaccia

func _font(file: String) -> Font:
	var path := "res://assets/font/" + file
	if ResourceLoader.exists(path):
		var f = load(path)
		if f is Font:
			return f
	var ff := FontFile.new()
	if ff.load_dynamic_font(path) == OK:
		return ff
	return ThemeDB.fallback_font


func _style(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.anti_aliasing = true
	return s


func _label(parent: Node, txt: String, pos: Vector2, sz: Vector2, f: Font, fs: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = sz
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _button(parent: Node, txt: String, pos: Vector2, sz: Vector2, primary: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_ALL      # tastiera e controller: frecce + INVIO / A
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", 24 if primary else 20)
	if primary:
		b.add_theme_stylebox_override("normal", _style(Color(0.95, 0.47, 0.16, 0.95), 16, Color(1, 0.8, 0.55, 0.6), 1))
		b.add_theme_stylebox_override("hover", _style(Color(1.0, 0.58, 0.24, 1.0), 16, Color(1, 0.9, 0.7, 0.9), 2))
		b.add_theme_stylebox_override("pressed", _style(Color(0.8, 0.36, 0.1, 1.0), 16))
		b.add_theme_color_override("font_color", Color(1, 1, 1))
	else:
		b.add_theme_stylebox_override("normal", _style(Color(0.05, 0.05, 0.08, 0.62), 16, Color(1, 1, 1, 0.14), 1))
		b.add_theme_stylebox_override("hover", _style(Color(0.1, 0.08, 0.08, 0.82), 16, ORANGE, 2))
		b.add_theme_stylebox_override("pressed", _style(Color(0.03, 0.03, 0.05, 0.9), 16, ORANGE, 2))
		b.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	var ring := _style(Color(0, 0, 0, 0), 18, Color(1.0, 0.85, 0.45), 3)
	ring.draw_center = false
	ring.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", ring)
	b.add_theme_stylebox_override("disabled", _style(Color(0.05, 0.05, 0.07, 0.45), 16, Color(1, 1, 1, 0.05), 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.92, 0.8))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.mouse_entered.connect(func(): _hover(b, true))
	b.pressed.connect(func(): Forme.sfx(self, "click.wav", -4.0))
	b.mouse_exited.connect(func(): _hover(b, false))
	b.focus_entered.connect(func(): _hover(b, true))
	b.focus_exited.connect(func(): _hover(b, false))
	parent.add_child(b)
	return b


func _hover(b: Button, on: bool) -> void:
	if b.disabled:
		return
	if on:
		Forme.sfx(self, "hover.wav", -12.0)
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * (1.05 if on else 1.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_ui() -> void:
	font_bold = _font("Poppins-Bold.ttf")
	font_med = _font("Poppins-Medium.ttf")
	font_reg = _font("Poppins-Regular.ttf")
	ui = CanvasLayer.new()
	add_child(ui)
	# leggera sfumatura scura in basso e in alto, per far leggere testo e pulsanti
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.45))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 1.0)
	gt.fill_to = Vector2(0.5, 0.55)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.size = Vector2(1280, 720)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)

	# titolo
	var title := _label(ui, "RISPONDI", Vector2(0, 26), Vector2(1280, 120), font_bold, 92, Color(1, 0.98, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.03, 0.95))
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 6)
	var sub := _label(ui, "ALLA MAMMA", Vector2(0, 128), Vector2(1280, 70), font_bold, 46, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.03, 0.95))
	sub.add_theme_constant_override("outline_size", 10)
	title_lbl = title
	sub_lbl = sub

	# menu principale
	menu_root = Control.new()
	menu_root.size = Vector2(1280, 720)
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu_root)
	var bw := 340.0
	var bx := 640.0 - bw * 0.5
	var play := _button(menu_root, "GIOCA", Vector2(bx, 318), Vector2(bw, 68), true)
	play.pressed.connect(_show_levels)
	play_btn = play
	var obj := _button(menu_root, "OBIETTIVI", Vector2(bx, 400), Vector2(bw, 52), false)
	obj.pressed.connect(func(): Obiettivi.apri())
	var opt := _button(menu_root, "IMPOSTAZIONI", Vector2(bx, 462), Vector2(bw, 52), false)
	opt.pressed.connect(func(): Impostazioni.open())
	var cred := _button(menu_root, "CREDITI", Vector2(bx, 524), Vector2(bw, 52), false)
	cred.pressed.connect(_apri_crediti)
	var quit := _button(menu_root, "ESCI", Vector2(bx, 586), Vector2(bw, 52), false)
	quit.pressed.connect(func(): get_tree().quit())

	# scelta livelli
	levels_root = Control.new()
	levels_root.size = Vector2(1280, 720)
	levels_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levels_root.visible = false
	levels_root.modulate.a = 0.0
	ui.add_child(levels_root)
	var lt := _label(levels_root, "SCEGLI IL LIVELLO", Vector2(0, 26), Vector2(1280, 60), font_bold, 40, Color(1, 0.98, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	lt.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.03, 0.95))
	lt.add_theme_constant_override("outline_size", 10)
	# schede a pagine da 5 livelli: pagina 1 = livelli 1-5 (scena della bomba), pagina 2 = livelli 6-10 (sfondo neutro per ora)
	var cw := 200.0
	var ch := 200.0
	var gap := 18.0
	var top := 664.0 - (ch + gap) + gap        # schede in basso: sopra si vede la scena della bomba
	var n_pages := int(ceil(float(LEVELS.size()) / float(PER_PAGE)))
	for pg in n_pages:
		var page := Control.new()
		page.size = Vector2(1280, 720)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.visible = pg == 0
		levels_root.add_child(page)
		level_pages.append(page)
		var first := pg * PER_PAGE
		var in_row := mini(PER_PAGE, LEVELS.size() - first)
		var x0 := 640.0 - (cw * float(in_row) + gap * float(in_row - 1)) * 0.5
		for k in in_row:
			_level_card(first + k, Vector2(x0 + float(k) * (cw + gap), top), Vector2(cw, ch), page)
		var ptxt := tr("LIVELLI %d - %d") % [first + 1, first + in_row] if first < BIS else tr("LIVELLO EXTRA")
		var pl := _label(page, ptxt, Vector2(0, 84), Vector2(1280, 30), font_bold, 18, Color(1, 0.85, 0.7, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
		pl.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.03, 0.9))
		pl.add_theme_constant_override("outline_size", 6)
		# lo sfondo di ogni pagina e' l'anteprima di un livello speciale che arrivera' (bomba, quiz, aereo)
		var al := _label(page, tr("IN ARRIVO"), Vector2(0, 114), Vector2(1280, 26), font_bold, 16, Color(1.0, 0.72, 0.36, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
		al.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.02, 0.95))
		al.add_theme_constant_override("outline_size", 6)
	desc_lbl = _label(levels_root, "", Vector2(140, top - 44), Vector2(1000, 32), font_bold, 19, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	desc_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.02, 0.95))
	desc_lbl.add_theme_constant_override("outline_size", 8)
	# freccette per cambiare pagina (anche con le frecce della tastiera)
	arrow_next = _arrow_button(Vector2(1280 - 96, top + ch * 0.5 - 32), 1)
	arrow_prev = _arrow_button(Vector2(32, top + ch * 0.5 - 32), -1)
	_update_page_ui()
	# urlo della mamma: scritta 2D che segue la sua bocca ma resta sempre dentro lo schermo
	shout2d = _label(levels_root, "", Vector2.ZERO, Vector2(10, 10), font_bold, 30, Color(1.0, 0.95, 0.85))
	shout2d.autowrap_mode = TextServer.AUTOWRAP_OFF
	shout2d.add_theme_color_override("font_outline_color", Color(0.55, 0.08, 0.05))
	shout2d.add_theme_constant_override("outline_size", 12)
	var back := _button(levels_root, "INDIETRO", Vector2(640 - 90, top + ch + 8.0), Vector2(180, 40), false)
	back.pressed.connect(_show_menu)
	back_btn = back
	back.focus_entered.connect(func(): _show_desc(-1))
	# le frecce tonde si usano col mouse: con tastiera/controller si cambia pagina dalla scheda in fondo
	arrow_next.focus_mode = Control.FOCUS_NONE
	arrow_prev.focus_mode = Control.FOCUS_NONE

	# testi in basso
	_label(ui, "v" + str(ProjectSettings.get_setting("application/config/version", "1.0.0")) + (tr("  ·  DEMO") if Demo.ATTIVA else (tr("  ·  tutti i livelli sbloccati") if SBLOCCA_TUTTO else "")), Vector2(24, 684), Vector2(560, 24), font_reg, 14, Color(1, 1, 1, 0.55))
	toast = _label(ui, "", Vector2(0, 650), Vector2(1280, 30), font_med, 18, Color(1, 0.9, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	toast.add_theme_constant_override("outline_size", 6)

	fade = ColorRect.new()
	fade.size = Vector2(1280, 720)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)


func _level_card(i: int, pos: Vector2, sz: Vector2, parent: Control) -> void:
	var data: Array = LEVELS[i]
	var soon := str(SCENES[i]) == ""
	var locked := (i >= unlocked and not (i == BIS and unlocked >= 13) and not (i == BIS2 and unlocked >= 14) and not (i == BIS3 and unlocked >= 15)) or soon
	if Demo.ATTIVA:
		locked = soon or not Demo.ok(i)
	var b := _button(parent, "", pos, sz, false)
	b.disabled = locked
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var ring := _style(Color(0, 0, 0, 0), 22, Color(1.0, 0.85, 0.45), 4)
	ring.draw_center = false
	ring.set_expand_margin_all(6)
	b.add_theme_stylebox_override("focus", ring)
	var card: Control = CartaLivello.new()
	card.num = i + 1
	if i == BIS:
		card.etichetta = "13b"
	elif i == BIS2:
		card.etichetta = "14b"
	elif i == BIS3:
		card.etichetta = "15b"
	card.title = str(data[0])
	card.tema = TEMI_LIVELLI[i] if i < TEMI_LIVELLI.size() else ""
	card.boss = i == 4 or i == 9 or i == 14 or i == BIS or i == BIS2 or i == BIS3
	card.locked = locked
	card.soon = soon
	card.size = sz
	b.add_child(card)
	b.mouse_entered.connect(func(): _show_desc(i))
	b.focus_entered.connect(func(): _show_desc(i))
	var pg := i / PER_PAGE
	while page_cards.size() <= pg:
		page_cards.append([])
	page_cards[pg].append(b)
	b.mouse_exited.connect(func(): _show_desc(-1))
	b.pressed.connect(func(): _start_level(i))


# descrizione del livello sotto il mouse, sopra le schede
func _show_desc(i: int) -> void:
	if desc_lbl == null:
		return
	if i < 0:
		desc_lbl.text = ""
		return
	var soon := str(SCENES[i]) == ""
	if Demo.ATTIVA and not soon and not Demo.ok(i):
		desc_lbl.text = tr("Livello %d: solo nel gioco completo. Aggiungilo alla lista dei desideri su Steam!") % (i + 1)
	elif soon:
		desc_lbl.text = tr("Livello %d: in arrivo nei prossimi aggiornamenti.") % (i + 1)
	elif i == BIS and unlocked < 13:
		desc_lbl.text = tr("Livello extra: si sblocca arrivando all'Inferno (livello 13).")
	elif i == BIS2 and unlocked < 14:
		desc_lbl.text = tr("Livello extra: si sblocca arrivando al Purgatorio (livello 14).")
	elif i == BIS3 and unlocked < 15:
		desc_lbl.text = tr("Livello extra: si sblocca arrivando al Paradiso (livello 15).")
	elif i >= unlocked and i != BIS and i != BIS2 and i != BIS3:
		desc_lbl.text = tr("Livello %d: bloccato. Vinci il livello %d per sbloccarlo.") % [i + 1, i]
	else:
		desc_lbl.text = str(LEVELS[i][1])


# freccetta tonda per cambiare pagina (triangolo disegnato, non un carattere del font)
func _arrow_button(pos: Vector2, dir: int) -> Button:
	var b := _button(levels_root, "", pos, Vector2(64, 64), false)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.set_corner_radius_all(32)
		b.add_theme_stylebox_override(st, sb)
	var tri := Polygon2D.new()
	var d := float(dir)
	tri.polygon = PackedVector2Array([Vector2(32 + 11 * d, 32), Vector2(32 - 8 * d, 18), Vector2(32 - 8 * d, 46)])
	tri.color = ORANGE
	b.add_child(tri)
	b.pressed.connect(func(): _change_page(dir))
	return b


func _change_page(dir: int) -> void:
	var np := clampi(page_idx + dir, 0, level_pages.size() - 1)
	if np == page_idx or busy:
		return
	page_idx = np
	_update_page_ui()
	if get_viewport().gui_get_focus_owner() != null and page_idx < page_cards.size():
		var cards: Array = page_cards[page_idx]
		(cards[0 if dir > 0 else cards.size() - 1] as Button).grab_focus()
	var pg: Control = level_pages[page_idx]
	pg.modulate.a = 0.0
	pg.position.x = 60.0 * float(dir)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pg, "modulate:a", 1.0, 0.22)
	tw.tween_property(pg, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_page_ui() -> void:
	for k in level_pages.size():
		level_pages[k].visible = k == page_idx
	arrow_prev.visible = page_idx > 0
	arrow_next.visible = page_idx < level_pages.size() - 1
	_apply_page_scene()


func _unhandled_input(event: InputEvent) -> void:
	if crediti != null:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_chiudi_crediti()
		return
	if busy or Impostazioni.is_open or Obiettivi.is_open or not (event is InputEventKey) or not event.pressed:
		return
	var k: int = event.keycode
	var focus := get_viewport().gui_get_focus_owner()
	# primo tasto di navigazione (frecce, INVIO, A del controller): si accende il cursore sui pulsanti
	if focus == null and k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_focus_default()
		return
	if event.echo:
		return
	if in_levels and k == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_show_menu()
		return
	if not in_levels:
		return
	if k == KEY_RIGHT or k == KEY_D:
		_change_page(1)
	elif k == KEY_LEFT or k == KEY_A:
		_change_page(-1)


# pulsante da evidenziare quando si comincia a usare tastiera o controller
func _focus_default() -> void:
	if not in_levels:
		play_btn.grab_focus()
		return
	var cards: Array = page_cards[page_idx] if page_idx < page_cards.size() else []
	for c in cards:
		if not (c as Button).disabled:
			(c as Button).grab_focus()
			return
	if not cards.is_empty():
		(cards[0] as Button).grab_focus()
	else:
		back_btn.grab_focus()


# lucchetto disegnato con due rettangoli (non dipende dai caratteri del font)
func _lock_icon(parent: Control, pos: Vector2) -> void:
	var col := Color(0.72, 0.72, 0.75)
	var shackle := Panel.new()
	var ss := StyleBoxFlat.new()
	ss.draw_center = false
	ss.border_color = col
	ss.set_border_width_all(3)
	ss.corner_radius_top_left = 7
	ss.corner_radius_top_right = 7
	ss.anti_aliasing = true
	shackle.add_theme_stylebox_override("panel", ss)
	shackle.position = pos + Vector2(3, 0)
	shackle.size = Vector2(12, 14)
	shackle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shackle)
	var body := Panel.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = col
	bs.set_corner_radius_all(3)
	body.add_theme_stylebox_override("panel", bs)
	body.position = pos + Vector2(0, 9)
	body.size = Vector2(18, 13)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(body)


func _show_levels() -> void:
	if busy:
		return
	busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	tw.tween_callback(func():
		var had := get_viewport().gui_get_focus_owner() != null or Pad.in_uso
		_set_scene(true)
		menu_root.visible = false
		levels_root.visible = true
		levels_root.modulate.a = 1.0
		if had:
			_focus_default())
	tw.tween_property(fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func(): busy = false)


func _show_menu() -> void:
	if busy:
		return
	busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	tw.tween_callback(func():
		var had := get_viewport().gui_get_focus_owner() != null or Pad.in_uso
		_set_scene(false)
		levels_root.visible = false
		menu_root.visible = true
		menu_root.modulate.a = 1.0
		if had:
			_focus_default())
	tw.tween_property(fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func(): busy = false)


# true = scantinato con la bomba (scelta livelli), false = montagne al tramonto (home)
func _set_scene(levels: bool) -> void:
	in_levels = levels
	title_lbl.visible = not levels
	sub_lbl.visible = not levels
	shout_label.visible = not levels
	for r in rings:
		r.visible = not levels
	# al chiuso: niente sole e niente cielo, solo la lampadina
	sun.light_energy = 0.0 if levels else 1.6
	fill.light_energy = 0.0 if levels else 0.35
	env.ambient_light_energy = 0.12 if levels else 0.55
	env.fog_density = 0.02 if levels else 0.006
	env.fog_light_color = Color(0.08, 0.06, 0.05) if levels else Color(0.82, 0.5, 0.42)
	if QUALITY >= 1:
		env.volumetric_fog_density = 0.035 if levels else 0.006
	cam.fov = 44.0 if levels else 48.0            # primo piano sul disinnesco
	cam_attr.dof_blur_far_distance = 1.85 if levels else 40.0
	cam_attr.dof_blur_far_transition = 1.2 if levels else 60.0
	cam_attr.dof_blur_amount = 0.09 if levels else 0.05
	_apply_page_scene()


# scenario 3D della pagina attuale: pagina 1 lo scantinato, 2 il quiz, 3 l'aereo
func _page_scene() -> Dictionary:
	# la pagina 4 (livello extra 13 bis) usa lo scenario della pagina 3
	var pi := mini(page_idx, spoilers.size())
	if pi > 0:
		return spoilers[pi - 1]
	return bomb


# accende solo lo scenario della pagina attuale (gli altri non costano niente) e ne regola luce, nebbia, fuoco
func _apply_page_scene() -> void:
	for k in spoiler_roots.size():
		spoiler_roots[k].visible = in_levels and mini(page_idx, spoilers.size()) == k + 1
	if not in_levels:
		return
	var sc := _page_scene()
	env.fog_light_color = sc.get("fog_col", Color(0.08, 0.06, 0.05))
	env.ambient_light_energy = float(sc.get("ambient", 0.12))
	cam.fov = float(sc.get("fov", 44.0))
	cam_attr.dof_blur_far_distance = float(sc.get("dof_far", 1.85))
	if shout2d:
		shout2d.modulate.a = 0.0


func _place_shout() -> void:
	var bomb := _page_scene()
	if not bomb.has("mouth"):
		return
	shout2d.text = str(bomb["shout_text"])
	shout2d.size = shout2d.get_minimum_size()
	var sp := cam.unproject_position(bomb["mouth"])
	var w := shout2d.size.x
	var sh: float = bomb["shout_shake"]
	# a destra della sua faccia, sullo sfondo scuro (mai sopra il viso, mai fuori dallo schermo)
	var x := clampf(sp.x + 130.0, 24.0, 1256.0 - w) + sin(t * 40.0) * 2.0 * sh
	var y := clampf(sp.y - 30.0 + float(bomb.get("shout_dy", 0.0)), 96.0, 420.0) + cos(t * 37.0) * 2.0 * sh
	shout2d.position = Vector2(x, y)
	shout2d.pivot_offset = Vector2(0, shout2d.size.y)
	shout2d.scale = Vector2.ONE * float(bomb["shout_pop"])
	shout2d.modulate.a = float(bomb["shout_alpha"])


# ================================================================ crediti

# nome di chi firma il gioco (vuoto = la riga non compare)
const AUTORE := "FIGLIO UNICO STUDIOS"
var crediti: Control = null
var crediti_testo: Label = null


func _apri_crediti() -> void:
	if crediti != null:
		return
	crediti = Control.new()
	crediti.size = Vector2(1280, 720)
	crediti.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(crediti)
	var fondo := ColorRect.new()
	fondo.color = Color(0.04, 0.02, 0.02, 0.97)
	fondo.size = Vector2(1280, 720)
	crediti.add_child(fondo)
	var clip := Control.new()
	clip.position = Vector2(240, 70)
	clip.size = Vector2(800, 540)
	clip.clip_contents = true
	crediti.add_child(clip)
	var righe: Array = [
		"[T]RISPONDI ALLA MAMMA",
		"",
		"[S]UN GIOCO DI" if AUTORE != "" else "",
		AUTORE,
		"",
		"[S]IDEA, STORIE E DIREZIONE",
		AUTORE if AUTORE != "" else tr("Chi ha una mamma che chiama sempre"),
		"",
		"[S]PROGRAMMAZIONE, GRAFICA 3D, TEXTURE, MUSICHE E SUONI",
		tr("Tutto generato col codice, pezzo per pezzo"),
		"",
		"[S]LA MAMMA",
		tr("Interpretata da tutte le mamme del mondo"),
		"",
		"[S]RINGRAZIAMENTI",
		tr("A tutte le mamme che chiamano nel momento sbagliato"),
		tr("e a tutti i figli che rispondono lo stesso"),
		"",
		"",
		"[S]REALIZZATO CON",
		"Godot Engine 4.3 - godotengine.org",
		"Copyright (c) 2014-present Godot Engine contributors",
		"Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur",
		tr("Licenza MIT"),
		"",
		"[S]CARATTERI",
		"Poppins - Copyright 2020 The Poppins Project Authors",
		"SIL Open Font License 1.1",
		"",
		"[S]MODELLI 3D",
		tr("Personaggi e auto: Hyper3D Rodin"),
		"",
		"[S]ICONE DEGLI OBIETTIVI",
		"Noto Color Emoji - Copyright 2013 Google LLC",
		"SIL Open Font License 1.1",
		"",
		"",
		tr("Nessuna mamma e' stata maltrattata durante lo sviluppo."),
		tr("Ha solo chiamato. Tanto."),
		"",
		"",
		"[T]" + tr("ORA CHIAMALA."),
	]
	var testo := ""
	for r in righe:
		var riga := String(r).replace("[T]", "").replace("[S]", "")
		testo += (tr(riga) if riga != "" else "") + "\n"
	crediti_testo = _label(clip, testo, Vector2(0, 560), Vector2(800, 10), font_bold, 22, Color(1, 0.95, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	crediti_testo.add_theme_constant_override("line_spacing", 6)
	crediti_testo.size = Vector2(800, crediti_testo.get_minimum_size().y)
	var tw := create_tween().set_loops()
	var durata := (crediti_testo.size.y + 560.0) / 46.0
	tw.tween_property(crediti_testo, "position:y", -crediti_testo.size.y, durata).from(560.0)
	var chiudi := _button(crediti, "CHIUDI", Vector2(640 - 90, 640), Vector2(180, 44), false)
	chiudi.pressed.connect(_chiudi_crediti)
	chiudi.grab_focus()
	crediti.modulate.a = 0.0
	create_tween().tween_property(crediti, "modulate:a", 1.0, 0.25)
	for n in [menu_root, title_lbl, sub_lbl]:
		n.visible = false


func _chiudi_crediti() -> void:
	if crediti == null:
		return
	crediti.queue_free()
	crediti = null
	for n in [menu_root, title_lbl, sub_lbl]:
		n.visible = true
	play_btn.grab_focus()


func _toast(txt: String) -> void:
	toast.text = txt
	toast_t = 2.2


func _start_level(i: int) -> void:
	if busy:
		return
	if not Demo.ok(i):
		return
	busy = true
	var scene: String = SCENES[clampi(i, 0, SCENES.size() - 1)]
	if i == BIS:
		# Lucifero diretto: si parte con 3 tentativi; finiti quelli si riprova Lucifero (non si torna al pozzo)
		Commedia.salva({"tentativi": 3, "bis": 1})
	elif i == BIS2:
		# l'Archivista diretto: finiti i tentativi si riprova lui (non si torna a meta' salita)
		Commedia.salva({"tentativi": 3, "bis": 2})
	elif i == BIS3:
		Commedia.salva({"tentativi": 3, "bis": 3})
	elif i >= 12 and i <= 14:
		Commedia.salva({"bis": 0, "meta": 0})
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(fade, "color:a", 1.0, 0.5)
	tw.tween_property(music, "volume_db", -40.0, 0.5)
	tw.chain().tween_callback(func(): get_tree().change_scene_to_file(scene))
