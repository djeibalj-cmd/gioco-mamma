extends Node
# arena di Lucifero senza HUD: pavimento da vicino e da lontano, massi e speroni attorno
var L
var f := 0
var out := OS.get_environment("OUT")
var c3: Camera3D
var views := [
	[Vector3(0, 1.7, 6), Vector3(0, 0, 3.5)],
	[Vector3(2, 0.9, 2), Vector3(2.6, 0, 3.0)],
	[Vector3(0, 1.7, 0), Vector3(0, 0.3, 12)],
	[Vector3(-6, 1.7, -6), Vector3(-13, 0.5, -13)],
	[Vector3(10, 2.5, 0), Vector3(20, 0, 0)],
	[Vector3(0, 2.5, -9), Vector3(0, 0.5, -20)],
	[Vector3(7, 1.7, 7), Vector3(14, 1.5, 12)],
	[Vector3(0, 9, 26), Vector3(0, 0, 0)],
]
func _ready():
	L = load("res://lucifero3d.tscn").instantiate()
	add_child(L)
	c3 = Camera3D.new()
	c3.fov = 70
	add_child(c3)
func _process(_d):
	f += 1
	if f == 3:
		L._start()
	if f == 8:
		for n in L.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		if L.luc:
			L.luc.position = Vector3(0, 0, -40)
		L.set_process(false)
	if f >= 30 and f < 30 + views.size() * 3:
		var k := (f - 30) / 3
		var v: Array = views[k]
		if (f - 30) % 3 == 0:
			c3.look_at_from_position(v[0], v[1])
			c3.make_current()
		if (f - 30) % 3 == 2:
			get_viewport().get_texture().get_image().save_png(out + "/a_%d.png" % k)
	if f == 30 + views.size() * 3 + 2:
		get_tree().quit()
