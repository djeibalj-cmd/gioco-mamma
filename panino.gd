extends Control
# Il panino (al posto della pallina): ha due occhietti che si spaventano
# quando sta per cadere dal vassoio. Area di disegno: 64 x 40.
#
#   panino.fear = 0.0 .. 1.0    quanto e' spaventato
#   panino.look = -1.0 .. 1.0   dove guardano le pupille

var fear := 0.0
var look := 0.0
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var shake := 0.0
	if fear > 0.6:
		shake = sin(t * 50.0) * 1.5
	draw_set_transform(Vector2(shake, 0.0), 0.0, Vector2.ONE)
	# pane sotto
	var bun := Color("d9a05b")
	draw_circle(Vector2(8, 35), 5.0, bun)
	draw_circle(Vector2(56, 35), 5.0, bun)
	draw_rect(Rect2(8, 30, 48, 10), bun)
	# hamburger
	var meat := Color("5c3317")
	draw_circle(Vector2(5, 27), 3.5, meat)
	draw_circle(Vector2(59, 27), 3.5, meat)
	draw_rect(Rect2(5, 23.5, 54, 7), meat)
	# insalata
	var pts := PackedVector2Array()
	for i in 14:
		var y := 20.0
		if i % 2 == 1:
			y = 24.0
		pts.append(Vector2(2.0 + float(i) * 4.6, y))
	draw_polyline(pts, Color("57cc55"), 4.0)
	# formaggio
	var cheese := Color("f4c430")
	draw_rect(Rect2(6, 17, 52, 5), cheese)
	draw_colored_polygon(PackedVector2Array([Vector2(38, 22), Vector2(52, 22), Vector2(45, 30)]), cheese)
	# pane sopra (cupola)
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + float(i) * PI / 12.0
		dome.append(Vector2(32.0 + cos(a) * 30.0, 17.0 + sin(a) * 17.0))
	draw_colored_polygon(dome, Color("e0a458"))
	for s in [Vector2(12, 10), Vector2(52, 10), Vector2(32, 3.5), Vector2(47, 4.5), Vector2(17, 5)]:
		draw_circle(s, 1.3, Color("fff3d6"))
	# occhietti
	var r := 5.5 + 2.0 * fear
	eye_at(Vector2(24, 9), r)
	eye_at(Vector2(40, 9), r)
	# bocca
	var ink := Color("5a1a14")
	if fear > 0.3:
		draw_circle(Vector2(32, 15), 1.5 + 3.0 * fear, ink)
	else:
		draw_arc(Vector2(32, 11), 4.5, deg_to_rad(20.0), deg_to_rad(160.0), 8, ink, 1.8)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func eye_at(c: Vector2, r: float) -> void:
	var ink := Color("2b1b17")
	draw_circle(c, r, Color.WHITE)
	draw_arc(c, r, 0.0, TAU, 16, ink, 1.2)
	draw_circle(c + Vector2(look * 2.2, 0.8 * fear), 2.4, ink)
