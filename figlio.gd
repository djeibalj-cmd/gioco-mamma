extends Control
# Il figlio (il giocatore): personaggio originale disegnato col codice.
# Area di disegno: 160 x 290 (si rimpicciolisce con `scale`).
#
#   figlio.mood   = Mood.PANIC     espressione
#   figlio.pose   = Pose.TRAY      posizione del corpo
#   figlio.outfit = Outfit.WAITER  vestiti
#   figlio.sweat  = 0.0 .. 1.0     gocce di sudore

enum Mood { CALM, STRESSED, PANIC, HAPPY, SAD }
enum Pose { STAND, TRAY, RUN, SIT }
enum Outfit { CASUAL, WAITER, FORMAL }

const HEAD := Vector2(80, 80)
const TRAY_HAND := Vector2(138, 24)   # dove poggia la mano che regge il vassoio
const SKIN := Color("f1c27d")
const SKIN_SHADE := Color("d9a566")
const HAIR := Color("2b1d14")
const JEANS := Color("264653")
const SHOE := Color("f8f9fa")
const INK := Color("2b1b17")
const MOUTH := Color("8c1c13")
const SWEAT_COL := Color("8ecae6")

var mood: int = Mood.CALM
var pose: int = Pose.STAND
var outfit: int = Outfit.CASUAL
var sweat := 0.0
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var bob := 0.0
	if pose == Pose.RUN:
		bob = -absf(sin(t * 14.0)) * 5.0
	draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE)
	draw_legs()
	draw_torso()
	draw_arms()
	var shake := 0.0
	if mood == Mood.PANIC:
		shake = sin(t * 55.0) * 2.5
	elif mood == Mood.STRESSED:
		shake = sin(t * 25.0) * 0.8
	draw_set_transform(Vector2(shake, bob), 0.0, Vector2.ONE)
	draw_head()
	draw_face()
	draw_sweat()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func shirt_color() -> Color:
	if outfit == Outfit.WAITER:
		return Color("f4f4f4")
	if outfit == Outfit.FORMAL:
		return Color("2f3e46")
	return Color("3a86ff")


func pants_color() -> Color:
	if outfit == Outfit.WAITER:
		return Color("1d1d1f")
	if outfit == Outfit.FORMAL:
		return Color("2f3e46")
	return JEANS


# ------------------------------------------------------------ corpo

func draw_legs() -> void:
	var lx := 66.0
	var rx := 94.0
	var lf := Vector2(lx, 268.0)
	var rf := Vector2(rx, 268.0)
	if pose == Pose.RUN:
		var s := sin(t * 14.0)
		lf = Vector2(lx + 16.0 * s, 268.0 - 12.0 * maxf(0.0, -s))
		rf = Vector2(rx - 16.0 * s, 268.0 - 12.0 * maxf(0.0, s))
	var pants := pants_color()
	draw_line(Vector2(lx, 210.0), lf, pants, 22.0)
	draw_line(Vector2(rx, 210.0), rf, pants, 22.0)
	draw_circle(lf + Vector2(5, 4), 12.0, SHOE)
	draw_circle(rf + Vector2(5, 4), 12.0, SHOE)


func draw_torso() -> void:
	var body := PackedVector2Array([Vector2(44, 134), Vector2(116, 134), Vector2(108, 218), Vector2(52, 218)])
	draw_colored_polygon(body, shirt_color())
	if outfit == Outfit.CASUAL:
		draw_rect(Rect2(48, 168, 64, 9), Color("ffd166"))
	elif outfit == Outfit.WAITER:
		var vest := Color("1d1d1f")
		draw_colored_polygon(PackedVector2Array([Vector2(44, 134), Vector2(72, 134), Vector2(80, 178), Vector2(52, 218)]), vest)
		draw_colored_polygon(PackedVector2Array([Vector2(116, 134), Vector2(88, 134), Vector2(80, 178), Vector2(108, 218)]), vest)
		# papillon
		draw_colored_polygon(PackedVector2Array([Vector2(80, 138), Vector2(63, 129), Vector2(63, 147)]), Color("d00000"))
		draw_colored_polygon(PackedVector2Array([Vector2(80, 138), Vector2(97, 129), Vector2(97, 147)]), Color("d00000"))
		draw_circle(Vector2(80, 138), 4.5, Color("a00000"))
		# grembiule
		draw_colored_polygon(PackedVector2Array([Vector2(58, 184), Vector2(102, 184), Vector2(112, 246), Vector2(48, 246)]), Color("f1ead2"))
		draw_line(Vector2(58, 184), Vector2(102, 184), Color("c9bfa0"), 3.0)
		draw_rect(Rect2(66, 204, 28, 16), Color("e0d7b8"))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(68, 134), Vector2(92, 134), Vector2(80, 176)]), Color("f8f9fa"))
		draw_colored_polygon(PackedVector2Array([Vector2(77, 140), Vector2(83, 140), Vector2(86, 160), Vector2(80, 190), Vector2(74, 160)]), Color("d00000"))


func draw_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color) -> void:
	draw_line(elbow, hand, SKIN, 13.0)
	draw_line(shoulder, elbow, sleeve, 16.0)
	draw_circle(elbow, 8.0, sleeve)
	draw_circle(hand, 9.0, SKIN)


func draw_arms() -> void:
	var sleeve := shirt_color()
	var ls := Vector2(46, 140)
	var rs := Vector2(114, 140)
	var le := Vector2(32, 182)
	var lh := Vector2(36, 214)
	var re := Vector2(128, 182)
	var rh := Vector2(124, 214)
	if pose == Pose.TRAY:
		le = Vector2(26, 178)
		lh = Vector2(54, 204)
		re = Vector2(150, 92)
		rh = TRAY_HAND + Vector2(0, 4)
	elif pose == Pose.SIT:
		le = Vector2(30, 178)
		lh = Vector2(62, 196)
		re = Vector2(130, 178)
		rh = Vector2(98, 196)
	elif pose == Pose.RUN:
		var s := sin(t * 14.0)
		le = Vector2(36.0 + 14.0 * s, 178.0)
		lh = Vector2(44.0 + 30.0 * s, 200.0 - 14.0 * absf(s))
		re = Vector2(124.0 - 14.0 * s, 178.0)
		rh = Vector2(116.0 - 30.0 * s, 200.0 - 14.0 * absf(s))
	draw_arm(ls, le, lh, sleeve)
	draw_arm(rs, re, rh, sleeve)


# ------------------------------------------------------------ testa

func draw_head() -> void:
	draw_rect(Rect2(70, 108, 20, 30), SKIN_SHADE)
	# capelli dietro la testa e orecchie
	draw_circle(HEAD + Vector2(0, -6), 39.0, HAIR)
	draw_circle(HEAD + Vector2(-36, 6), 9.0, SKIN)
	draw_circle(HEAD + Vector2(36, 6), 9.0, SKIN)
	# faccia
	draw_circle(HEAD, 35.0, SKIN)
	# ciuffo
	draw_circle(HEAD + Vector2(-22, -26), 13.0, HAIR)
	draw_circle(HEAD + Vector2(-6, -33), 14.0, HAIR)
	draw_circle(HEAD + Vector2(12, -33), 14.0, HAIR)
	draw_circle(HEAD + Vector2(26, -22), 12.0, HAIR)


func brow(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, HAIR, 4.0)


func eye(p: Vector2, r: float) -> void:
	draw_circle(p, r, INK)
	draw_circle(p + Vector2(-1.5, -1.5), r * 0.35, Color.WHITE)


func big_eye(p: Vector2) -> void:
	draw_circle(p, 8.5, Color.WHITE)
	draw_arc(p, 8.5, 0.0, TAU, 20, INK, 1.5)
	draw_circle(p + Vector2(sin(t * 40.0) * 1.8, 0.0), 2.6, INK)


func draw_face() -> void:
	var le := HEAD + Vector2(-14, -2)
	var re := HEAD + Vector2(14, -2)
	var mouth := HEAD + Vector2(0, 19)
	var blush := Color(1.0, 0.45, 0.5, 0.45)
	if mood == Mood.HAPPY:
		blush = Color(1.0, 0.35, 0.45, 0.75)
	draw_circle(HEAD + Vector2(-25, 11), 7.0, blush)
	draw_circle(HEAD + Vector2(25, 11), 7.0, blush)
	draw_circle(HEAD + Vector2(0, 7), 3.0, SKIN_SHADE)

	if mood == Mood.HAPPY:
		draw_arc(le + Vector2(0, 3), 6.0, PI, TAU, 12, INK, 3.0)
		draw_arc(re + Vector2(0, 3), 6.0, PI, TAU, 12, INK, 3.0)
		brow(le + Vector2(-8, -12), le + Vector2(7, -14))
		brow(re + Vector2(-7, -14), re + Vector2(8, -12))
		var pts := PackedVector2Array()
		for i in 11:
			var a := deg_to_rad(5.0 + float(i) * 17.0)
			pts.append(mouth + Vector2(0, -2) + Vector2(cos(a) * 14.0, sin(a) * 12.0))
		draw_colored_polygon(pts, MOUTH)
	elif mood == Mood.SAD:
		eye(le, 4.0)
		eye(re, 4.0)
		brow(le + Vector2(-8, -8), le + Vector2(7, -14))
		brow(re + Vector2(-7, -14), re + Vector2(8, -8))
		draw_arc(mouth + Vector2(0, 7), 10.0, deg_to_rad(205.0), deg_to_rad(335.0), 12, MOUTH, 3.0)
		var ty := fposmod(t * 40.0, 24.0)
		draw_circle(le + Vector2(-2, 8.0 + ty), 3.0, SWEAT_COL)
		draw_circle(re + Vector2(2, 8.0 + ty), 3.0, SWEAT_COL)
	elif mood == Mood.PANIC:
		big_eye(le)
		big_eye(re)
		brow(le + Vector2(-9, -15), le + Vector2(8, -19))
		brow(re + Vector2(-8, -19), re + Vector2(9, -15))
		draw_circle(mouth + Vector2(0, 5), 8.0 + sin(t * 25.0) * 1.5, MOUTH)
		draw_circle(mouth + Vector2(0, 10), 4.0, Color("e5707e"))
	elif mood == Mood.STRESSED:
		eye(le, 4.5)
		eye(re, 4.5)
		brow(le + Vector2(-8, -11), le + Vector2(7, -15))
		brow(re + Vector2(-7, -15), re + Vector2(8, -11))
		var wave := PackedVector2Array([mouth + Vector2(-10, 3), mouth + Vector2(-5, 0), mouth + Vector2(0, 3), mouth + Vector2(5, 0), mouth + Vector2(10, 3)])
		draw_polyline(wave, MOUTH, 3.0)
	else:
		eye(le, 4.0)
		eye(re, 4.0)
		brow(le + Vector2(-8, -11), le + Vector2(7, -12))
		brow(re + Vector2(-7, -12), re + Vector2(8, -11))
		draw_arc(mouth + Vector2(0, -3), 9.0, deg_to_rad(25.0), deg_to_rad(155.0), 10, MOUTH, 3.0)


func draw_sweat() -> void:
	var n := int(sweat * 5.0)
	for i in n:
		var side := -1.0
		if i % 2 == 1:
			side = 1.0
		var k := floorf(float(i) * 0.5)
		var x := HEAD.x + side * (40.0 + k * 7.0)
		var y := HEAD.y - 30.0 + fposmod(t * 60.0 + float(i) * 23.0, 70.0)
		draw_circle(Vector2(x, y), 4.0, SWEAT_COL)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 11.0), Vector2(x - 3.6, y - 2.0), Vector2(x + 3.6, y - 2.0)]), SWEAT_COL)
