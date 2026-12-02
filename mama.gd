extends Control
# La mamma: disegnata con forme semplici di Godot (nessuna immagine esterna).
# Personaggio originale: ricci scuri con chignon, orecchini, perle e grembiule.
#
# Uso da fuori:
#   mama.set_mood(Mood.HAPPY)   # cambia espressione
#   mama.talking = true         # muove la bocca mentre parla

enum Mood { IDLE, HAPPY, ANGRY, SHOCK, WORRIED }

const SKIN := Color("f9c9a0")
const SKIN_SHADE := Color("e8b189")
const HAIR := Color("3b2417")
const SHIRT := Color("e07a5f")
const APRON := Color("f4f1de")
const GOLD := Color("e9c46a")
const INK := Color("2b1b17")
const LIPS := Color("a4161a")

var mood: int = Mood.IDLE
var talking := false
var t := 0.0


func _ready() -> void:
	clip_contents = true


func set_mood(m: int) -> void:
	mood = m
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_body()
	# la testa si muove in base all'umore
	var off := Vector2.ZERO
	if mood == Mood.ANGRY:
		off.x = sin(t * 45.0) * 2.5
	elif mood == Mood.HAPPY:
		off.y = -absf(sin(t * 8.0)) * 5.0
	elif mood == Mood.SHOCK:
		off.y = sin(t * 30.0) * 1.5
	draw_set_transform(off, 0.0, Vector2.ONE)
	draw_head()
	draw_face()
	draw_phone()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if mood == Mood.HAPPY:
		draw_heart(Vector2(26, 70 + sin(t * 3.0) * 4.0), 7.0, Color("ff4d6d"))
		draw_heart(Vector2(174, 52 + sin(t * 3.0 + 1.0) * 4.0), 6.0, Color("ff8fa3"))


func draw_body() -> void:
	draw_circle(Vector2(100, 265), 96.0, SHIRT)
	draw_rect(Rect2(86, 160, 28, 34), SKIN_SHADE)
	draw_colored_polygon(PackedVector2Array([Vector2(74, 190), Vector2(126, 190), Vector2(152, 256), Vector2(48, 256)]), APRON)
	draw_rect(Rect2(82, 222, 36, 22), Color("e6dfc3"))
	# collana di perle
	for i in 7:
		var a := deg_to_rad(20.0 + float(i) * 23.3)
		draw_circle(Vector2(100.0 + cos(a) * 28.0, 176.0 + sin(a) * 14.0), 3.5, Color.WHITE)


func draw_head() -> void:
	# capelli dietro la testa, chignon e ricci
	draw_circle(Vector2(100, 108), 70.0, HAIR)
	draw_circle(Vector2(100, 36), 22.0, HAIR)
	draw_circle(Vector2(100, 36), 8.0, GOLD)
	for i in range(-1, 12):
		var ang := PI + float(i) * PI / 10.0
		draw_circle(Vector2(100.0 + cos(ang) * 66.0, 112.0 + sin(ang) * 66.0), 16.0, HAIR)
	# orecchie e orecchini
	draw_circle(Vector2(42, 118), 9.0, SKIN)
	draw_circle(Vector2(158, 118), 9.0, SKIN)
	draw_circle(Vector2(42, 134), 5.0, GOLD)
	draw_circle(Vector2(158, 134), 5.0, GOLD)
	# viso
	draw_circle(Vector2(100, 114), 58.0, SKIN)
	# frangia riccia
	for i in 5:
		draw_circle(Vector2(66.0 + float(i) * 17.0, 62.0 + absf(float(i) - 2.0) * 3.0), 14.0, HAIR)


func eye(p: Vector2, r: float) -> void:
	draw_circle(p, r, INK)
	draw_circle(p + Vector2(-2, -2), 2.0, Color.WHITE)


func brow(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, HAIR, 5.0)


func draw_face() -> void:
	var le := Vector2(78, 114)
	var re := Vector2(122, 114)
	var cheek := Color(1.0, 0.45, 0.5, 0.55)
	if mood == Mood.HAPPY:
		cheek = Color(1.0, 0.35, 0.45, 0.8)
	draw_circle(Vector2(66, 136), 11.0, cheek)
	draw_circle(Vector2(134, 136), 11.0, cheek)
	draw_circle(Vector2(100, 128), 3.5, SKIN_SHADE)

	if mood == Mood.HAPPY:
		draw_arc(le + Vector2(0, 4), 9.0, PI, TAU, 14, INK, 4.0)
		draw_arc(re + Vector2(0, 4), 9.0, PI, TAU, 14, INK, 4.0)
		brow(Vector2(66, 94), Vector2(90, 90))
		brow(Vector2(110, 90), Vector2(134, 94))
		var pts := PackedVector2Array()
		for i in 13:
			var a := deg_to_rad(10.0 + float(i) * 13.0)
			pts.append(Vector2(100.0 + cos(a) * 22.0, 140.0 + sin(a) * 20.0))
		draw_colored_polygon(pts, LIPS)
	elif mood == Mood.ANGRY:
		draw_circle(Vector2(100, 114), 58.0, Color(1.0, 0.15, 0.1, 0.22))
		eye(le, 6.0)
		eye(re, 6.0)
		brow(Vector2(64, 92), Vector2(92, 104))
		brow(Vector2(108, 104), Vector2(136, 92))
		draw_arc(Vector2(100, 160), 14.0, deg_to_rad(200.0), deg_to_rad(340.0), 14, LIPS, 4.0)
		var v := Color("d00000")
		draw_line(Vector2(138, 62), Vector2(138, 80), v, 3.0)
		draw_line(Vector2(146, 62), Vector2(146, 80), v, 3.0)
		draw_line(Vector2(132, 68), Vector2(152, 68), v, 3.0)
		draw_line(Vector2(132, 75), Vector2(152, 75), v, 3.0)
	elif mood == Mood.SHOCK:
		for e in [le, re]:
			draw_circle(e, 11.0, Color.WHITE)
			draw_arc(e, 11.0, 0.0, TAU, 24, INK, 2.0)
			draw_circle(e, 3.5, INK)
		brow(Vector2(64, 90), Vector2(90, 80))
		brow(Vector2(110, 80), Vector2(134, 90))
		draw_circle(Vector2(100, 152), 11.0, LIPS)
		draw_arc(Vector2(100, 152), 11.0, 0.0, TAU, 20, INK, 2.0)
		draw_circle(Vector2(152, 92), 5.0, Color("8ecae6"))
		draw_colored_polygon(PackedVector2Array([Vector2(152, 79), Vector2(147, 91), Vector2(157, 91)]), Color("8ecae6"))
	elif mood == Mood.WORRIED:
		eye(le, 7.0)
		eye(re, 7.0)
		brow(Vector2(66, 100), Vector2(90, 90))
		brow(Vector2(110, 90), Vector2(134, 100))
		draw_arc(Vector2(100, 158), 11.0, deg_to_rad(200.0), deg_to_rad(340.0), 12, LIPS, 4.0)
		draw_circle(Vector2(150, 96), 4.0, Color("8ecae6"))
		draw_colored_polygon(PackedVector2Array([Vector2(150, 86), Vector2(146, 95), Vector2(154, 95)]), Color("8ecae6"))
	else:
		eye(le, 7.0)
		eye(re, 7.0)
		brow(Vector2(66, 98), Vector2(90, 93))
		brow(Vector2(110, 93), Vector2(134, 98))
		if talking:
			var o := 3.0 + 5.0 * absf(sin(t * 12.0))
			draw_circle(Vector2(100, 152), o, LIPS)
		else:
			draw_arc(Vector2(100, 144), 14.0, deg_to_rad(30.0), deg_to_rad(150.0), 12, LIPS, 4.0)


func draw_phone() -> void:
	draw_rect(Rect2(160, 84, 14, 44), Color("2d3142"))
	draw_rect(Rect2(163, 88, 8, 30), Color("8ecae6"))
	draw_circle(Vector2(160, 134), 9.0, SKIN)


func draw_heart(p: Vector2, s: float, col: Color) -> void:
	draw_circle(p + Vector2(-s * 0.5, 0.0), s * 0.55, col)
	draw_circle(p + Vector2(s * 0.5, 0.0), s * 0.55, col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 1.02, s * 0.2), p + Vector2(s * 1.02, s * 0.2), p + Vector2(0.0, s * 1.4)]), col)
