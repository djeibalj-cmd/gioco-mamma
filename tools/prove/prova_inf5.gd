extends Node
var f := 0
var sc
func _ready():
	sc = load("res://inferno3d.tscn").instantiate()
	add_child(sc)
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
func _process(_d):
	f += 1
	if f == 20: _key(KEY_ENTER, true)
	if f == 21: _key(KEY_ENTER, false)
	if f > 21:
		sc.burn = 0; sc.spawn_t = 999.0; sc.lume_t = 999.0
		for n in sc.find_children("*","CanvasLayer",true,false): n.visible=false
	if f == 30:
		for o in sc.obs: o["n"].queue_free()
		sc.obs.clear()
		sc._spawn_lumino()
		sc.obs[-1]["n"].position.x = 0.5; sc.obs[-1]["c"] = Vector2(0.5, 0.3); sc.obs[-1]["n"].position.z = 0.3
	if f == 141: _shot("l_141")
	if f == 150: sc._spawn_porta(1.0)
	if f in [240, 255]: _shot("p_%d" % f)
	if f == 258: get_tree().quit()
