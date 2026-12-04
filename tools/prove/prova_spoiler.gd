extends Node
# SOLO TEST: apre la home, va in "scegli il livello" e fotografa le 3 pagine
var h
var f := 0
var out := OS.get_environment("OUT")
var pages := OS.get_environment("PAGES")

func _ready():
	h = load("res://home3d.tscn").instantiate()
	add_child(h)

func _shot(n):
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])

func _process(_d):
	f += 1
	if f == 3:
		h._set_scene(true)
		h.menu_root.visible = false
		h.levels_root.visible = true
		h.levels_root.modulate.a = 1.0
		h.fade.color.a = 0.0
		h.page_idx = int(pages.split(",")[0])
		h._update_page_ui()
	var seq := pages.split(",")
	var k := (f - 3) / 40
	if f > 3 and (f - 3) % 40 == 30 and k < seq.size():
		_shot("pag%s_%d" % [seq[k], f])
	if f > 3 and (f - 3) % 40 == 39 and k + 1 < seq.size():
		h.page_idx = int(seq[k + 1])
		h._update_page_ui()
	if f > 3 + seq.size() * 40:
		get_tree().quit()
