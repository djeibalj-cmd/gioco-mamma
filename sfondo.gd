extends Control
# Sfondi disegnati col codice (area 580 x 570).
#   sfondo.kind = Kind.PUB        pub / ristorante con bancone, bottiglie e insegna
#   sfondo.kind = Kind.ROMANTIC   ristorante romantico con quadri e luci calde

enum Kind { PUB, ROMANTIC }

const W := 580.0

var kind: int = Kind.PUB
var t := 0.0


func _ready() -> void:
	clip_contents = true


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if kind == Kind.ROMANTIC:
		draw_romantic()
	else:
		draw_pub()


func draw_floor(c1: Color, c2: Color) -> void:
	for row in 4:
		for col in 15:
			var c := c1
			if (row + col) % 2 == 1:
				c = c2
			draw_rect(Rect2(float(col) * 40.0, 410.0 + float(row) * 40.0, 40.0, 40.0), c)


func draw_lamp(lx: float, shade: Color) -> void:
	draw_line(Vector2(lx, 0), Vector2(lx, 50), Color("1d1d1f"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(lx - 8, 50), Vector2(lx + 8, 50), Vector2(lx + 26, 78), Vector2(lx - 26, 78)]), shade)
	draw_circle(Vector2(lx, 80), 7.0, Color("fff3b0"))
	draw_circle(Vector2(lx, 96), 62.0, Color(1.0, 0.85, 0.4, 0.09))
	draw_circle(Vector2(lx, 90), 36.0, Color(1.0, 0.9, 0.5, 0.10))


func draw_pub() -> void:
	# parete di legno
	draw_rect(Rect2(0, 0, W, 390), Color("6b3e26"))
	var x := 0.0
	while x < W:
		draw_rect(Rect2(x, 0, 2, 390), Color("5a3220"))
		x += 36.0
	# bancone e pavimento
	draw_rect(Rect2(0, 372, W, 40), Color("4e2f1b"))
	draw_rect(Rect2(0, 366, W, 8), Color("9c6a3a"))
	draw_floor(Color("4a3426"), Color("3d2b1f"))
	# lampade
	for lx in [110.0, 290.0, 470.0]:
		draw_lamp(lx, Color("e9c46a"))
	# mensola con le bottiglie
	var cols := [Color("2d6a4f"), Color("b5651d"), Color("9d0208"), Color("264653"), Color("e9c46a")]
	for i in 9:
		var bx := 36.0 + float(i) * 22.0
		var h := 34.0 + float((i * 7) % 3) * 6.0
		var c: Color = cols[i % cols.size()]
		draw_rect(Rect2(bx, 170.0 - h, 14, h), c)
		draw_rect(Rect2(bx + 4.0, 170.0 - h - 14.0, 6, 14), c)
		draw_rect(Rect2(bx + 4.0, 170.0 - h - 17.0, 6, 3), Color("e5e5e5"))
		draw_rect(Rect2(bx + 2.0, 170.0 - h + 10.0, 10, 12), Color("f1faee"))
	draw_rect(Rect2(24, 170, 214, 8), Color("2a1a10"))
	# mensola con le birre
	for i in 5:
		var mx := 40.0 + float(i) * 40.0
		draw_rect(Rect2(mx, 203, 20, 22), Color("f2b134"))
		draw_rect(Rect2(mx + 3.0, 206, 4, 16), Color("ffd97a"))
		draw_circle(Vector2(mx + 5.0, 203), 6.0, Color.WHITE)
		draw_circle(Vector2(mx + 13.0, 201), 6.0, Color.WHITE)
		draw_arc(Vector2(mx + 22.0, 214), 6.0, -PI / 2.0, PI / 2.0, 10, Color("f2b134"), 3.0)
	draw_rect(Rect2(24, 225, 214, 8), Color("2a1a10"))
	# lavagna del menu
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(268, 112, 120, 100), Color("8b5a2b"))
	draw_rect(Rect2(274, 118, 108, 88), Color("2f4f4f"))
	draw_string(font, Vector2(290, 142), "MENU", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(font, Vector2(284, 164), tr("Panino"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e9edc9"))
	draw_string(font, Vector2(284, 182), tr("Birra"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e9edc9"))
	draw_string(font, Vector2(284, 200), tr("Polpette"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e9edc9"))
	# finestra con insegna al neon
	var frame := Color("2a1a10")
	draw_rect(Rect2(414, 104, 140, 118), frame)
	draw_rect(Rect2(420, 110, 128, 106), Color("1b2a49"))
	draw_circle(Vector2(520, 138), 12.0, Color("fff3b0"))
	draw_circle(Vector2(527, 134), 11.0, Color("1b2a49"))
	draw_circle(Vector2(440, 128), 1.5, Color.WHITE)
	draw_circle(Vector2(470, 122), 1.5, Color.WHITE)
	draw_circle(Vector2(500, 150), 1.5, Color.WHITE)
	draw_line(Vector2(484, 110), Vector2(484, 216), frame, 4.0)
	draw_line(Vector2(420, 163), Vector2(548, 163), frame, 4.0)
	var glow := 0.75 + 0.25 * sin(t * 7.0)
	draw_string(font, Vector2(432, 202), "OPEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.36, 0.56, glow))


func draw_romantic() -> void:
	draw_rect(Rect2(0, 0, W, 390), Color("5a1b2c"))
	var x := 6.0
	while x < W:
		draw_rect(Rect2(x, 0, 12, 300), Color("6b2538"))
		x += 30.0
	draw_rect(Rect2(0, 300, W, 90), Color("3b1220"))
	draw_rect(Rect2(0, 296, W, 6), Color("d4a24c"))
	draw_floor(Color("3a2a2a"), Color("2b1d1d"))
	for lx in [230.0, 350.0]:
		draw_lamp(lx, Color("e76f51"))
	draw_set_transform(Vector2(0.0, 42.0), 0.0, Vector2.ONE)
	# quadro 1: tramonto
	draw_rect(Rect2(40, 100, 110, 84), Color("d4a24c"))
	draw_rect(Rect2(48, 108, 94, 68), Color("f4a261"))
	draw_circle(Vector2(95, 146), 16.0, Color("e76f51"))
	draw_colored_polygon(PackedVector2Array([Vector2(48, 176), Vector2(48, 154), Vector2(80, 140), Vector2(110, 160), Vector2(142, 144), Vector2(142, 176)]), Color("264653"))
	# quadro 2: vaso di fiori
	draw_rect(Rect2(430, 92, 110, 100), Color("d4a24c"))
	draw_rect(Rect2(438, 100, 94, 84), Color("a8dadc"))
	draw_line(Vector2(485, 150), Vector2(480, 128), Color("2d6a4f"), 3.0)
	draw_line(Vector2(485, 150), Vector2(492, 124), Color("2d6a4f"), 3.0)
	draw_line(Vector2(485, 150), Vector2(500, 134), Color("2d6a4f"), 3.0)
	draw_circle(Vector2(480, 126), 8.0, Color("e63946"))
	draw_circle(Vector2(492, 122), 8.0, Color("ff8fab"))
	draw_circle(Vector2(501, 132), 8.0, Color("e63946"))
	draw_rect(Rect2(473, 150, 24, 30), Color("457b9d"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
