extends Node
# livello 5: avvia la partita e porta il giocatore in vari punti (muri che si abbassano), salva schermate
var f := 0
var sc
var punti := [Vector2(6.5, 4.9), Vector2(9.0, 4.9), Vector2(4.6, 8.0), Vector2(10.5, 2.0), Vector2(3.0, 2.5)]
func _ready():
	sc = load("res://mamma3d.tscn").instantiate()
	add_child(sc)
func _process(_d):
	f += 1
	if f == 30:
		var e := InputEventKey.new(); e.keycode = KEY_ENTER; e.pressed = true; Input.parse_input_event(e)
	if f == 31:
		var e := InputEventKey.new(); e.keycode = KEY_ENTER; e.pressed = false; Input.parse_input_event(e)
	var k := (f - 60) / 45
	if f >= 60 and k < punti.size():
		sc.me_p = punti[k]
		sc.mom_p = punti[k] + Vector2(-2.5, 0.0)
		if (f - 60) % 45 == 44:
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/casa_%d.png" % k)
			print("SALVATA ", k, " stato ", sc.state)
	if f > 60 + 45 * punti.size():
		get_tree().quit()
