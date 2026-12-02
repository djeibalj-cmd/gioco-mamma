extends Node3D
# Il mio telefono durante la chiamata con la mamma (livelli 2 e 3): scocca, bordo metallico,
# vetro e schermo "vivo" disegnato in un SubViewport (foto, nome, durata che scorre, onde della voce).
#   var tel := Telefono3D.new();  add_child(tel)
#   tel.update_screen(delta, visibile, mamma_parla, secondi_di_chiamata)   (ogni fotogramma)
#   tel.set_glow(energia)   luce fredda dello schermo su mani e dintorni
# Asse locale: X a destra, Y verso l'alto del telefono, +Z = lato dello schermo.

const Forme := preload("res://forme.gd")

const W := 0.074
const H := 0.156
const SCREEN_PX := Vector2i(384, 832)

var t := 0.0
var screen_vp: SubViewport
var time_label: Label
var wave: Array[ColorRect] = []
var wave_h: Array[float] = []
var glow: OmniLight3D


func _ready() -> void:
	var body := Forme.mat("telefono_io2", "", {"albedo_color": Color(0.05, 0.05, 0.06), "metallic": 0.8, "roughness": 0.22})
	var frame := Forme.mat("telefono_bordo", "", {"albedo_color": Color(0.55, 0.56, 0.6), "metallic": 1.0, "roughness": 0.18})
	Forme.mi(self, Forme.box(W, H, 0.0075), body)
	Forme.mi(self, Forme.box(W + 0.0016, H + 0.0016, 0.0045), frame)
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
	var name_l := _label("Mamma", _font("Poppins-Bold.ttf"), 44, Color.WHITE, 342)
	name_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	time_label = _label("00:00", _font("Poppins-Regular.ttf"), 23, Color(0.75, 0.87, 0.79), 396)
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
	Forme.mi(self, Forme.quad(W - 0.005, H - 0.006), scr, Vector3(0, 0, 0.00385), Vector3.ZERO, Vector3.ONE, false)
	var glass := Forme.mat("vetro_schermo", "", {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "albedo_color": Color(1, 1, 1, 0.03), "roughness": 0.03, "metallic_specular": 1.0})
	Forme.mi(self, Forme.quad(W - 0.002, H - 0.002), glass, Vector3(0, 0, 0.0040), Vector3.ZERO, Vector3.ONE, false)
	glow = OmniLight3D.new()
	glow.position = Vector3(0, 0, 0.07)
	Forme.put(glow, {"light_color": Color(0.6, 0.78, 0.95), "light_energy": 0.0, "omni_range": 0.35, "omni_attenuation": 1.2, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	add_child(glow)


func set_glow(e: float) -> void:
	glow.light_energy = e
	glow.visible = e > 0.001


# visible = false: lo schermo non si ridisegna (non lo sto guardando)
func update_screen(delta: float, visible_now: bool, voice: bool, call_time: float) -> void:
	t += delta
	if not visible_now:
		screen_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	screen_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	time_label.text = "%02d:%02d" % [int(call_time) / 60, int(call_time) % 60]
	for i in wave.size():
		var target := 8.0
		if voice:
			target = 8.0 + absf(sin(t * 9.0 + float(i) * 0.7) * cos(t * 3.3 + float(i) * 1.3)) * 70.0
		wave_h[i] = lerpf(wave_h[i], target, minf(1.0, delta * 14.0))
		wave[i].size.y = wave_h[i]
		wave[i].position.y = 510.0 - wave_h[i] * 0.5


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
