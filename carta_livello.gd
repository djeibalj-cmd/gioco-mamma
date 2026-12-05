extends "res://riquadro.gd"
# La scheda di un livello nella scelta livelli (home3d.gd), tutta disegnata col codice:
#   - sfondo a sfumatura nei colori del tema del livello (gli stessi del riquadro di inizio livello)
#   - l'oggetto simbolo del livello al centro (gli stessi disegni del riquadro: panino, ciabatta, bara...)
#   - il numero in un bollino, il nastro "BOSS" sui livelli boss
#   - il titolo in una fascia scura: il carattere si rimpicciolisce e va a capo da solo, non esce mai
#   - bloccato: tutto scurito con il lucchetto; segnaposto: "?" e "IN ARRIVO"
# Va messa dentro il Button della scheda (che riceve i click): legge da li' se il mouse e' sopra.

const Hud := preload("res://hud3d.gd")

var num := 1
var etichetta := ""          # se non vuota sostituisce il numero nel bollino (es. "13b")
var title := ""
var boss := false
var locked := false
var soon := false
var hover := 0.0
var icon: Control
const ICON_S := 0.6
const ICON_Y := 80.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font_b = load("res://assets/font/Poppins-Bold.ttf")
	font_m = load("res://assets/font/Poppins-Medium.ttf")
	if not soon:
		# l'icona e' un secondo disegnatore scalato (i disegni del riquadro sono grandi ~150 px)
		icon = (load("res://carta_icona.gd") as GDScript).new()
		icon.tema = tema
		icon.font_b = font_b
		icon.font_m = font_m
		icon.size = Vector2(300, 240)
		icon.scale = Vector2.ONE * ICON_S
		icon.position = Vector2(size.x * 0.5 - 150.0 * ICON_S, ICON_Y - 120.0 * ICON_S)
		add_child(icon)


func _process(delta: float) -> void:
	t += delta
	var b := get_parent() as BaseButton
	var want := 1.0 if b != null and b.is_hovered() and not locked else 0.0
	hover = move_toward(hover, want, delta * 6.0)
	if icon != null:
		icon.modulate = Color(0.35, 0.35, 0.38, 0.85) if locked else Color(1, 1, 1, 1)
		icon.position.y = ICON_Y - 120.0 * ICON_S - 4.0 * hover
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var th: Dictionary = Hud.TEMI.get(tema, Hud.TEMI["mamma"])
	var c1: Color = th["c1"]
	var c2: Color = th["c2"]
	var edge: Color = th["edge"]
	var accent: Color = th["accent"]
	if soon:
		c1 = Color(0.09, 0.09, 0.1)
		c2 = Color(0.16, 0.16, 0.18)
		edge = Color(0.45, 0.45, 0.5)
		accent = Color(0.35, 0.35, 0.4)
	# ombra
	draw_style_box(_flat(Color(0, 0, 0, 0.45), 18), Rect2(r.position + Vector2(0, 6), r.size))
	# sfondo: sfumatura verticale con gli angoli arrotondati (disegnata a strisce sotto una maschera arrotondata)
	var base := StyleBoxFlat.new()
	base.bg_color = c1
	base.set_corner_radius_all(18)
	base.anti_aliasing = true
	draw_style_box(base, r)
	var steps := 14
	for i in steps:
		var y0 := 14.0 + (r.size.y - 28.0) * float(i) / float(steps)
		var y1 := 14.0 + (r.size.y - 28.0) * float(i + 1) / float(steps)
		var col := c1.lerp(c2, float(i) / float(steps - 1))
		draw_rect(Rect2(3, y0, r.size.x - 6, y1 - y0 + 1), col)
	var bottom := StyleBoxFlat.new()
	bottom.bg_color = c2
	bottom.set_corner_radius_all(18)
	bottom.corner_radius_top_left = 0
	bottom.corner_radius_top_right = 0
	bottom.anti_aliasing = true
	draw_style_box(bottom, Rect2(0, r.size.y - 20, r.size.x, 20))
	# trama leggera: puntini diagonali
	for yy in range(10, int(r.size.y) - 40, 16):
		for xx in range(10 + (yy / 16 % 2) * 8, int(r.size.x) - 6, 16):
			draw_circle(Vector2(xx, yy), 1.2, Color(1, 1, 1, 0.05))
	# raggi dietro l'icona quando ci passi sopra
	if hover > 0.01 and not locked:
		var cc := Vector2(r.size.x * 0.5, 72)
		for k in 12:
			var a := t * 0.6 + float(k) / 12.0 * TAU
			var pts := PackedVector2Array([cc, cc + Vector2.from_angle(a - 0.12) * 120.0, cc + Vector2.from_angle(a + 0.12) * 120.0])
			draw_colored_polygon(pts, Color(edge.r, edge.g, edge.b, 0.1 * hover))
	if soon:
		var q := "?"
		var qs := font_b.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, 72)
		draw_string(font_b, Vector2((r.size.x - qs.x) * 0.5, 104), q, HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color(1, 1, 1, 0.18 + 0.05 * sin(t * 2.0)))
	# fascia del titolo
	var band := Rect2(0, r.size.y - 62, r.size.x, 62)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0, 0, 0, 0.55)
	bs.corner_radius_bottom_left = 18
	bs.corner_radius_bottom_right = 18
	bs.anti_aliasing = true
	draw_style_box(bs, band)
	draw_rect(Rect2(14, band.position.y, r.size.x - 28, 2), Color(edge.r, edge.g, edge.b, 0.55))
	var txt := tr("IN ARRIVO") if soon else tr(title)
	var tcol := Color(1, 1, 1, 0.95) if not locked else Color(0.75, 0.75, 0.78)
	if soon:
		tcol = Color(0.7, 0.7, 0.74)
	_fit_text(txt, Rect2(10, band.position.y + 4, r.size.x - 20, band.size.y - 8), tcol)
	# bollino col numero
	var bc := Vector2(26, 26)
	draw_circle(bc + Vector2(0, 2), 19.0, Color(0, 0, 0, 0.4))
	draw_circle(bc, 19.0, accent if not locked else Color(0.3, 0.3, 0.33))
	draw_arc(bc, 19.0, 0, TAU, 32, Color(1, 1, 1, 0.55), 2.0, true)
	var ns := str(num) if etichetta == "" else etichetta
	var nfs := (20 if num < 10 else 17) if etichetta == "" else 15
	var nsz := font_b.get_string_size(ns, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs)
	draw_string(font_b, bc + Vector2(-nsz.x * 0.5, nfs * 0.36), ns, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, Color.WHITE)
	# nastro BOSS nell'angolo in alto a destra
	if boss and not soon:
		var bw := 78.0
		var p0 := Vector2(r.size.x - bw, 0)
		draw_set_transform(Vector2(r.size.x - 34, 30), 0.785, Vector2.ONE)
		draw_rect(Rect2(-36, -11, 72, 22), Color(0.85, 0.1, 0.12) if not locked else Color(0.35, 0.2, 0.2))
		draw_rect(Rect2(-36, -11, 72, 3), Color(1, 0.5, 0.45, 0.6))
		var bs2 := font_b.get_string_size("BOSS", HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(font_b, Vector2(-bs2.x * 0.5, 5), "BOSS", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		p0 = p0
	# bloccato: velo scuro e lucchetto grande
	if locked and not soon:
		draw_style_box(_flat(Color(0.02, 0.02, 0.03, 0.45), 18), Rect2(0, 0, r.size.x, r.size.y - 62))
		_padlock(Vector2(r.size.x * 0.5, 78), 1.0)
	# cornice (piu' viva quando ci passi sopra)
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.set_corner_radius_all(18)
	frame.anti_aliasing = true
	var fw := 2 + int(round(2.0 * hover))
	frame.set_border_width_all(fw)
	frame.border_color = Color(edge.r, edge.g, edge.b, 0.45 + 0.55 * hover) if not locked else Color(1, 1, 1, 0.12)
	draw_style_box(frame, r)


# testo centrato che sta sempre dentro: prova una riga e rimpicciolisce, poi due righe
func _fit_text(txt: String, box: Rect2, col: Color) -> void:
	for fs in range(19, 11, -1):
		var w := font_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w <= box.size.x and fs >= 15:
			_line(txt, box.get_center().y + fs * 0.36, box, fs, col)
			return
	var words := txt.split(" ")
	var best := [txt, ""]
	var best_w := 99999.0
	for k in range(1, words.size()):
		var a := " ".join(words.slice(0, k))
		var b := " ".join(words.slice(k))
		var w := maxf(font_b.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, font_b.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		if w < best_w:
			best_w = w
			best = [a, b]
	for fs in range(17, 9, -1):
		var w2 := maxf(font_b.get_string_size(best[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, font_b.get_string_size(best[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if w2 <= box.size.x or fs == 10:
			var cy := box.get_center().y
			_line(best[0], cy - fs * 0.22, box, fs, col)
			_line(best[1], cy + fs * 0.98, box, fs, col)
			return


func _line(s: String, y: float, box: Rect2, fs: int, col: Color) -> void:
	var w := font_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := box.position.x + (box.size.x - w) * 0.5
	draw_string(font_b, Vector2(x + 1, y + 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
	draw_string(font_b, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _padlock(c: Vector2, s: float) -> void:
	var col := Color(0.82, 0.82, 0.86)
	draw_arc(c + Vector2(0, -10) * s, 15.0 * s, PI, TAU, 24, col, 6.0 * s, true)
	draw_line(c + Vector2(-15, -10) * s, c + Vector2(-15, 2) * s, col, 6.0 * s)
	draw_line(c + Vector2(15, -10) * s, c + Vector2(15, 2) * s, col, 6.0 * s)
	draw_style_box(_flat(col, int(6 * s)), Rect2(c + Vector2(-24, 0) * s, Vector2(48, 36) * s))
	draw_circle(c + Vector2(0, 14) * s, 5.0 * s, Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(c + Vector2(-2, 16) * s, Vector2(4, 9) * s), Color(0.2, 0.2, 0.22))
