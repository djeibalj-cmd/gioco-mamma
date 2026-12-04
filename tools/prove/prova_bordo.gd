extends Node3D
const Casa := preload("res://casa3d.gd")
const Forme := preload("res://forme.gd")
var f := 0
func _ready():
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 30, 0); add_child(l)
	var c := Camera3D.new(); add_child(c); c.look_at_from_position(Vector3(0, 3, 3), Vector3.ZERO)
	var floor_m := StandardMaterial3D.new(); floor_m.albedo_color = Color(0.8, 0.7, 0.5)
	Forme.mi(self, Forme.box(6, 0.04, 6), floor_m, Vector3(0, -0.02, 0))
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.6, 0.3)
	Forme.mi(self, Forme.box(0.8, 0.6, 0.5), m, Vector3(-0.7, 0.3, 0))
	Forme.mi(self, Forme.sphere(0.4, 24), m, Vector3(0.7, 0.4, 0))
	Casa.contorni(c)
	var cnt := 0
	for ch in get_children():
		if ch is MeshInstance3D and ch.material_overlay != null:
			cnt += 1
	print("CON BORDO ", cnt)
func _process(_d):
	f += 1
	if f == 10:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/bordo.png")
		get_tree().quit()
