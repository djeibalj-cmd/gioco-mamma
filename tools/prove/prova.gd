extends Node3D
# SOLO TEST: mostra un oggetto da piu' angolazioni e salva le schermate
const Forme := preload("res://forme.gd")
var cam: Camera3D
var f := 0
var target := Vector3(0, 0.7, 0)
var views := []
var out := OS.get_environment("SHOT_DIR")
var what := OS.get_environment("PROVA")

func _ready():
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	sky.sky_material = psm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(-0.5, -0.7, -0.4).normalized(), Vector3.UP)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	add_child(sun)
	Forme.mi(self, Forme.plane(30, 30), Forme.mat("prova_terra", "asfalto", {"uv1_scale": Vector3(8, 8, 8)}))
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	match what:
		"auto":
			var A = load("res://auto3d.gd")
			A.build(self, Color(0.75, 0.08, 0.07), {"targa": "AB 123 CD", "scuola": true})
			views = [Vector3(4, 1.6, -4), Vector3(-5, 1.2, 0.5), Vector3(3, 2.5, 5), Vector3(0, 1.0, -6)]
		"forme":
			Forme.mi(self, Forme.rbox(1, 0.5, 0.8, 0.12), Forme.mat("p1", "", {"albedo_color": Color(0.8, 0.3, 0.2)}), Vector3(-1.2, 0.3, 0))
			Forme.mi(self, Forme.tube("pt", [Vector3(0, 0.2, 0), Vector3(0.5, 0.8, 0), Vector3(1, 0.6, 0.5), Vector3(1.5, 1.2, 0.2)], 0.08), Forme.mat("p2", "", {"albedo_color": Color(0.2, 0.5, 0.8)}))
			views = [Vector3(3, 2, 3), Vector3(-3, 1, -3)]
		_:
			var sc = load(what).new()
			add_child(sc)
			target = Vector3(OS.get_environment("PT").split_floats(",")[0], OS.get_environment("PT").split_floats(",")[1], OS.get_environment("PT").split_floats(",")[2])
			for v in OS.get_environment("PV").split(";"):
				var a := v.split_floats(",")
				views.append(Vector3(a[0], a[1], a[2]))

func _process(_d):
	f += 1
	var i := (f - 10) / 8
	if f >= 10 and i < views.size():
		cam.position = target + views[i]
		cam.look_at(target, Vector3.UP)
		if (f - 10) % 8 == 7:
			get_viewport().get_texture().get_image().save_png("%s/v%d.png" % [out, i])
	if f > 12 + views.size() * 8:
		get_tree().quit()
