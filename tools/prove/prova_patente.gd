extends Node
# livello 9: vista del guidatore (mani sul volante, semafori, buche)
var f := 0
var sc
func _ready():
	sc = load("res://patente3d.tscn").instantiate()
	add_child(sc)
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _process(_d):
	f += 1
	if f == 30: _key(KEY_ENTER, true)
	if f == 31: _key(KEY_ENTER, false)
	if f == 70: _shot("pat_dritto")
	if f == 72: _key(KEY_A, true)
	if f == 88: _shot("pat_sinistra")
	if f == 90: _key(KEY_A, false)
	if f == 92: _key(KEY_D, true)
	if f == 118: _shot("pat_destra")
	if f == 120: _key(KEY_D, false)
	# mette subito davanti un semaforo e una buca
	if f == 40:
		sc.spawn_deck = ["semaforo", "buca"]
		sc._spawn()
		sc._spawn()
	if f == 170: _shot("pat_avanti1")
	if f == 230: _shot("pat_avanti2")
	if f == 290: _shot("pat_avanti3")
	if f == 350: _shot("pat_avanti4")
	if f == 360: get_tree().quit()
