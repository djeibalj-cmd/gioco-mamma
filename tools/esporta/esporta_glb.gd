extends Node3D
# Esporta i modelli 3D del gioco in .glb (per rifarli meglio con un'IA tipo Hyper3D, come Lucifero),
# con 4 foto di riferimento ciascuno (davanti, lato, dietro, 3/4).
# Avvio: OUT=<cartella> godot --path . res://tools/esporta/esporta_glb.tscn
const Corpo := preload("res://corpo.gd")
const Angelo := preload("res://angelo.gd")
const Auto := preload("res://auto3d.gd")
const L3 := preload("res://lucifero3d.gd")
var out := OS.get_environment("OUT")
var f := 0
var cur: Node3D
var idx := -1
var cam: Camera3D
# [nome, altezza del centro inquadratura, distanza camera]
var lista := [["giulia", 0.92, 4.2], ["mamma", 0.88, 4.0], ["figlio", 0.92, 4.2], ["zia_carmela", 0.88, 4.0], ["selezionatrice", 0.92, 4.2], ["angelo", 1.7, 7.5], ["ciabatta_mamma", 0.05, 0.75], ["auto", 0.7, 9.0]]

func _ready():
	var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation_degrees = Vector3(-40, 30, 0); sun.shadow_enabled = true
	var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0.85, 0.85, 0.88)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(1, 1, 1); en.ambient_light_energy = 0.7; e.environment = en; add_child(e)
	cam = Camera3D.new(); add_child(cam)

func _crea(n: String) -> Node3D:
	match n:
		"giulia":
			return Corpo.new("")
		"mamma", "figlio", "selezionatrice":
			return Corpo.new(n)
		"zia_carmela":
			return Corpo.new("zia")
		"angelo":
			return Angelo.new()
		"ciabatta_mamma":
			return L3.ciabatta()
		"auto":
			var r := Node3D.new()
			Auto.build(r, Color(0.6, 0.08, 0.06))
			return r
	return Node3D.new()

func _process(_d):
	f += 1
	var k := f % 40
	if k == 1:
		if cur:
			cur.queue_free()
		idx += 1
		if idx >= lista.size():
			get_tree().quit()
			return
		cur = _crea(lista[idx][0])
		add_child(cur)
	if cur == null:
		return
	var h: float = lista[idx][1]
	var d: float = lista[idx][2]
	cam.fov = 32.0
	var views := [Vector3(0, h, d), Vector3(d, h, 0), Vector3(0, h, -d), Vector3(d * 0.7, h + d * 0.3, d * 0.7)]
	if k >= 10 and k < 22:
		var v := (k - 10) / 3
		if (k - 10) % 3 == 0:
			cam.look_at_from_position(views[v], Vector3(0, h, 0))
		if (k - 10) % 3 == 2:
			get_viewport().get_texture().get_image().save_png(out + "/%s_vista_%d.png" % [lista[idx][0], v + 1])
	if k == 25:
		# il GLB vuole solo le forme: via particelle e luci
		for n in cur.find_children("*", "CPUParticles3D", true, false):
			n.free()
		for n in cur.find_children("*", "Light3D", true, false):
			n.free()
		cur.set_process(false)
		for n in cur.find_children("*", "", true, false):
			n.set_process(false)
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var err := doc.append_from_scene(cur, st)
		if err == OK:
			err = doc.write_to_filesystem(st, out + "/%s.glb" % lista[idx][0])
		print("GLB ", lista[idx][0], " -> ", err)
