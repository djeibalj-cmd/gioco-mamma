extends RefCounted
# Fuoco realistico condiviso (Lucifero e arena):
#  - fiamme(): lingue di fuoco animate (flipbook 8x8 di assets/tex/fuoco_fb.png, fatto da tools/fuoco_flipbook.py)
#  - fumo(): fumo scuro che sale e si allarga (flipbook 4x4 fumo_fb.png)
#  - scintille(): braci che volano
#  - palla(): palla di fuoco VOLUMETRICA (ray-march di rumore 3D dentro una sfera: nucleo bianco-giallo,
#    turbolenza arancio, bordi rosso scuro che diventano fumo) + scia di fiamme, fumo e braci + luce che sfarfalla
#  - pelle_in_fiamme(): passata in piu' per un corpo che brucia (fiamme che risalgono sulla pelle)

const Forme := preload("res://forme.gd")

static var _mat_fiamme: StandardMaterial3D
static var _mat_fumo: StandardMaterial3D
static var _mat_brace: StandardMaterial3D
static var _sh_palla: Shader
static var _sh_pelle: Shader

const NOISE := """
float fh(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float fn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(fh(i), fh(i + vec3(1, 0, 0)), f.x), mix(fh(i + vec3(0, 1, 0)), fh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(fh(i + vec3(0, 0, 1)), fh(i + vec3(1, 0, 1)), f.x), mix(fh(i + vec3(0, 1, 1)), fh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float a = 0.5; float s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * fn(p); p = p * 2.03 + vec3(1.7, -2.3, 0.9); a *= 0.5; }
	return s;
}
// colore del fuoco dalla temperatura 0..1 (corpo nero: rosso scuro, arancio, giallo, bianco)
vec3 corpo_nero(float t) {
	vec3 c = mix(vec3(0.0), vec3(0.5, 0.05, 0.0), smoothstep(0.0, 0.2, t));
	c = mix(c, vec3(1.0, 0.25, 0.02), smoothstep(0.15, 0.4, t));
	c = mix(c, vec3(1.0, 0.55, 0.1), smoothstep(0.35, 0.6, t));
	c = mix(c, vec3(1.0, 0.82, 0.4), smoothstep(0.55, 0.8, t));
	c = mix(c, vec3(1.0, 0.97, 0.85), smoothstep(0.78, 1.0, t));
	return c;
}
"""


static func mat_fiamme() -> StandardMaterial3D:
	if _mat_fiamme == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true   # niente nebbia sui bagliori: col bordo nero facevano un quadrato
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.particles_anim_h_frames = 8
		m.particles_anim_v_frames = 8
		m.particles_anim_loop = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = Forme.tex("fuoco_fb.png")
		m.disable_receive_shadows = true
		_mat_fiamme = m
	return _mat_fiamme


static func mat_fumo() -> StandardMaterial3D:
	if _mat_fumo == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.particles_anim_h_frames = 4
		m.particles_anim_v_frames = 4
		m.particles_anim_loop = false
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = Forme.tex("fumo_fb.png")
		m.disable_receive_shadows = true
		_mat_fumo = m
	return _mat_fumo


static func mat_brace() -> StandardMaterial3D:
	if _mat_brace == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true   # niente nebbia sui bagliori: col bordo nero facevano un quadrato
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = Forme.tex("scintilla.png")
		_mat_brace = m
	return _mat_brace


static func _scala(a: float, b: float, c: float) -> Curve:
	var cv := Curve.new()
	cv.max_value = 2.0
	cv.add_point(Vector2(0.0, a))
	cv.add_point(Vector2(0.4, b))
	cv.add_point(Vector2(1.0, c))
	return cv


# lingue di fuoco: size = altezza di una fiamma (m)
static func fiamme(amount: int, size: float, lifetime := 0.7, raggio := 0.3) -> CPUParticles3D:
	var q := QuadMesh.new()
	q.size = Vector2(size * 0.5, size)
	q.center_offset = Vector3(0, size * 0.4, 0)
	q.material = mat_fiamme()
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raggio
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, size * 1.2, 0)
	p.initial_velocity_min = size * 0.3
	p.initial_velocity_max = size * 0.8
	p.angle_min = -12.0
	p.angle_max = 12.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	p.scale_amount_curve = _scala(0.5, 1.0, 0.35)
	p.anim_speed_min = 0.8
	p.anim_speed_max = 1.3
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0
	var cr := Gradient.new()
	cr.set_color(0, Color(1.0, 0.9, 0.75, 0.0))
	cr.add_point(0.12, Color(1.0, 0.92, 0.8, 1.0))
	cr.add_point(0.6, Color(1.0, 0.7, 0.45, 0.85))
	cr.set_color(cr.get_point_count() - 1, Color(0.8, 0.3, 0.1, 0.0))
	p.color_ramp = cr
	return p


static func fumo(amount: int, size: float, lifetime := 1.6) -> CPUParticles3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat_fumo()
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.25
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 0.8, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.damping_min = 0.3
	p.damping_max = 0.8
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -25.0
	p.angular_velocity_max = 25.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = _scala(0.4, 1.0, 1.8)
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	var cr := Gradient.new()
	cr.set_color(0, Color(0.55, 0.32, 0.2, 0.0))
	cr.add_point(0.15, Color(0.4, 0.3, 0.26, 0.75))
	cr.set_color(cr.get_point_count() - 1, Color(0.2, 0.18, 0.18, 0.0))
	p.color_ramp = cr
	return p


static func scintille(amount: int, vel := 3.0, lifetime := 1.1) -> CPUParticles3D:
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.material = mat_brace()
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP
	p.spread = 70.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.damping_min = 0.5
	p.damping_max = 1.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.scale_amount_curve = _scala(1.0, 0.8, 0.0)
	var cr := Gradient.new()
	cr.set_color(0, Color(1.0, 0.9, 0.6, 1.0))
	cr.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	p.color_ramp = cr
	return p


static func shader_palla() -> Shader:
	if _sh_palla == null:
		_sh_palla = Shader.new()
		_sh_palla.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_front, depth_draw_never, shadows_disabled;
uniform float forza = 1.0;     // luminosita'
uniform float calore = 1.0;    // 1 = fuoco vivo, 0 = solo fumo
uniform float seme = 0.0;
varying vec3 cam_o;
varying vec3 vp;
""" + NOISE + """
void vertex() {
	vp = VERTEX;
	cam_o = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec3 rd = normalize(vp - cam_o);
	float R = 1.0;
	float b = dot(cam_o, rd);
	float c = dot(cam_o, cam_o) - R * R;
	float h = b * b - c;
	if (h < 0.0) { discard; }
	h = sqrt(h);
	float t0 = max(-b - h, 0.0);
	float t1 = -b + h;
	const int N = 26;
	float dt = (t1 - t0) / float(N);
	vec3 acc = vec3(0.0);
	float tr = 1.0;
	float tm = TIME * 1.4 + seme;
	for (int i = 0; i < N; i++) {
		vec3 p = cam_o + rd * (t0 + dt * (float(i) + 0.5));
		float r = length(p);
		// turbolenza che ribolle verso l'esterno e sale
		vec3 q = p * 2.7 + vec3(sin(tm * 0.7) * 0.4, -tm * 1.5, cos(tm * 0.5) * 0.4);
		float n = fbm(q + fbm(q * 0.6 + seme) * 2.2);
		float n2 = fn(q * 4.0 + vec3(0.0, -tm * 3.0, 0.0));
		// lingue e buchi: la superficie non e' liscia, il fuoco si strappa
		float dens = clamp((1.0 - r) * 2.6 + (n - 0.5) * 3.4 + (n2 - 0.5) * 0.6 - 0.35, 0.0, 1.0) * (0.35 + 0.65 * calore);
		float temp = clamp((1.0 - r * 1.1) * 1.45 + (n - 0.5) * 1.9, 0.0, 1.0) * calore;
		float fumo_k = (1.0 - smoothstep(0.0, 0.18, temp)) * mix(smoothstep(0.7, 0.95, r), 1.0, 1.0 - calore);
		vec3 col = corpo_nero(temp) * (0.4 + 1.3 * temp * temp) + vec3(0.07, 0.055, 0.05) * fumo_k;
		float a = 1.0 - exp(-dens * dt * 8.0);
		acc += tr * col * a;
		tr *= 1.0 - a;
		if (tr < 0.02) { break; }
	}
	float al = 1.0 - tr;
	if (al < 0.003) { discard; }
	ALBEDO = acc / al * forza;
	// se la camera ci finisce dentro non acceca: sfuma
	ALPHA = clamp(al * min(forza * 1.5, 1.0) * smoothstep(0.35, 1.3, length(cam_o)), 0.0, 1.0);
}
"""
	return _sh_palla


# sfera di fuoco volumetrica di raggio r (solo il nucleo)
static func sfera(r: float, seme := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = shader_palla()
	m.set_shader_parameter("seme", seme)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * r
	return mi


# palla di fuoco completa (nucleo volumetrico + scia di fiamme, fumo, braci + luce)
static func palla(r: float, con_luce: bool) -> Node3D:
	var root := Node3D.new()
	root.add_child(sfera(r, randf() * 50.0))
	var fl := fiamme(26, r * 2.6, 0.45, r * 0.6)
	fl.gravity = Vector3(0, r * 2.0, 0)
	root.add_child(fl)
	var fm := fumo(14, r * 2.4, 1.3)
	fm.emission_sphere_radius = r * 0.5
	root.add_child(fm)
	root.add_child(scintille(16, 2.0, 0.8))
	if con_luce:
		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.5, 0.15)
		lt.light_energy = 4.5
		lt.omni_range = 8.0
		lt.shadow_enabled = false
		root.add_child(lt)
	return root


# passata in piu' sulla pelle: lingue di fuoco che risalgono sul corpo (forza 0..1)
static func pelle_in_fiamme() -> ShaderMaterial:
	if _sh_pelle == null:
		_sh_pelle = Shader.new()
		_sh_pelle.code = """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled;
uniform float forza = 0.0;
varying vec3 wp;
""" + NOISE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 q = wp * vec3(0.9, 0.45, 0.9) + vec3(0.0, -TIME * 2.2, 0.0);
	float n = fbm(q + fbm(q * 1.7 + vec3(0.0, -TIME, 0.0)) * 0.9);
	float f = smoothstep(0.55, 0.95, n * 0.9 + fr * 0.3);
	vec3 c = corpo_nero(clamp(0.25 + f * 0.6, 0.0, 1.0));
	ALBEDO = c * f * forza * 1.1;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _sh_pelle
	return m
