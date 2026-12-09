extends CanvasLayer
# MODULO OBIETTIVI / ACHIEVEMENT (autoload "Obiettivi", sempre attivo anche in pausa)
#
# - Lista degli obiettivi in LISTA: id (uguale al nome API da usare su Steam), titolo, descrizione,
#   segreto (titolo nascosto finche' non lo sblocchi), traguardo numerico (contatori).
# - Sblocco:                 Obiettivi.sblocca("ACH_xxx")
# - Contatori:               Obiettivi.conta("risposte_giuste")   (sblocca da solo ai traguardi)
# - Eventi gia' collegati:   l'HUD chiama risposta() e fine_livello(); mamma3d chiama finale5().
# - Schermata:               Obiettivi.apri()  (dal menu "OBIETTIVI"; ESC / B per chiudere)
# Salvataggio in user://obiettivi.cfg. Se il gioco gira con GodotSteam (singleton "Steam"),
# ogni sblocco viene mandato anche a Steam con lo stesso id.

signal sbloccato(id: String)

const SAVE_PATH := "user://obiettivi.cfg"
const C_BG := Color("14161f")
const C_PANEL := Color("1f2330")
const C_TEXT := Color("f2f3f7")
const C_MUTED := Color("9aa1b5")
const C_ACCENT := Color("ffb703")

# [id, titolo, descrizione, segreto, contatore, traguardo]
const LISTA := [
	["ACH_PRONTO", "Pronto, mamma?", "Rispondi bene alla prima domanda della mamma.", false, "", 0],
	["ACH_RISPOSTE_50", "Figlio modello", "Dai 50 risposte giuste alla mamma.", false, "risposte_giuste", 50],
	["ACH_RISPOSTE_200", "Figlio d'oro", "Dai 200 risposte giuste alla mamma.", false, "risposte_giuste", 200],
	["ACH_SBAGLIATE_25", "Ti richiamo dopo", "Sbaglia 25 risposte. Lei se le ricorda tutte.", false, "risposte_sbagliate", 25],
	["ACH_LV1", "Il panino è salvo", "Completa IL CAMERIERE.", false, "", 0],
	["ACH_LV2", "Galeotto fu lo smartphone", "Completa L'APPUNTAMENTO.", false, "", 0],
	["ACH_LV3", "Latitante, ma ha mangiato", "Completa LA FUGA.", false, "", 0],
	["ACH_LV4", "Posto fisso", "Completa IL COLLOQUIO.", false, "", 0],
	["ACH_LV5", "Sopravvissuto alla ciabatta", "Batti LA MAMMA IN PERSONA.", false, "", 0],
	["ACH_LV6", "Mi sono coperto, mamma", "Completa IL FUNAMBOLO.", false, "", 0],
	["ACH_LV7", "Non ho riso (quasi)", "Completa IL FUNERALE.", false, "", 0],
	["ACH_LV8", "Sei in muto", "Completa LA CALL DI LAVORO.", false, "", 0],
	["ACH_LV9", "Patentato", "Completa L'ESAME DI GUIDA.", false, "", 0],
	["ACH_LV10", "Testamento? Mio.", "Batti la zia Carmela nell'EREDITÀ.", false, "", 0],
	["ACH_LV11", "Lei chiama anche qui", "Completa L'ALDILÀ.", false, "", 0],
	["ACH_LV12", "Apra di più", "Sopravvivi al DENTISTA.", false, "", 0],
	["ACH_LV13", "Lasciate ogni spunta blu", "Esci vivo dall'INFERNO.", false, "", 0],
	["ACH_LV14", "Fronte pulita", "Cancella le 7 P del PURGATORIO.", false, "", 0],
	["ACH_LV15", "La Divina Chiamata", "Sconfiggi la mamma in PARADISO. Hai finito il gioco.", false, "", 0],
	["ACH_TUTTI", "Rispondi alla mamma", "Completa tutti i 15 livelli.", false, "livelli_vinti", 15],
	["ACH_PRIMO_KO", "Mamma, ti richiamo", "Perdi un livello per la prima volta.", false, "", 0],
	["ACH_TESTARDO", "Testardo come tuo padre", "Perdi lo stesso livello 5 volte.", false, "", 0],
	["ACH_PERFETTO", "Senza un graffio", "Vinci un livello senza sbagliare nessuna risposta.", false, "", 0],
	["ACH_ZEN", "Ansia zero", "Vinci un livello con l'ansia della mamma sotto il 25%.", false, "", 0],
	["ACH_RASOIO", "Sul filo del rasoio", "Vinci un livello con l'ansia della mamma sopra l'85%.", false, "", 0],
	["ACH_FINALI5", "Tutte le strade portano a lei", "Trova i 3 finali della MAMMA IN PERSONA.", false, "finali5", 3],
	["ACH_SEGRETO", "Chiamata d'emergenza", "Trova il finale segreto del livello 5.", true, "", 0],
	["ACH_NOTTE", "Vai a dormire!", "Gioca tra mezzanotte e le 5 del mattino.", true, "", 0],
	["ACH_MUTO", "La senti lo stesso", "Abbassa il volume generale a zero.", true, "", 0],
	["ACH_PAD", "Telecomando alla mano", "Vinci un livello col controller.", false, "", 0],
	["ACH_ORA", "Bolletta telefonica", "Passa un'ora in chiamata con la mamma.", false, "minuti", 60],
	["ACH_POLLO", "Il pollo leggendario", "Colpisci la mamma col pollo di gomma.", false, "", 0],
	["ACH_INFERNO_INTATTO", "Ciabatta d'oro", "Sconfiggi Lucifero senza prendere nemmeno un danno.", false, "", 0],
	["ACH_PURGATORIO_INTATTO", "Zero tracce", "Sconfiggi l'Archivista senza prendere nemmeno un danno.", false, "", 0],
	["ACH_PARADISO_INTATTO", "Riflessi effimeri", "Sconfiggi la mamma sulla Candida Rosa senza prendere nemmeno un danno.", false, "", 0],
]
const LIVELLI := ["cameriere3d", "appuntamento3d", "fuga3d", "colloquio3d", "mamma3d", "funambolo3d", "funerale3d", "call3d", "patente3d", "eredita3d", "aldila3d", "dentista3d", "inferno3d", "purgatorio3d", "paradiso3d"]

var fatti := {}          # id -> data di sblocco (unix)
var stat := {}           # contatori
var is_open := false
var _coda: Array = []
var _toast_busy := false
var _min_t := 0.0

var font_bold: Font
var font_med: Font
var root: Control
var lista_box: VBoxContainer
var scroll: ScrollContainer
var count_lbl: Label
var bar: ProgressBar
var close_btn: Button
var toast: PanelContainer
var toast_title: Label
var toast_name: Label
var toast_icona: TextureRect
var ding: AudioStreamPlayer
var prev_focus: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	font_bold = load("res://assets/font/Poppins-Bold.ttf")
	font_med = load("res://assets/font/Poppins-Medium.ttf")
	_load()
	_build_toast()
	_build_screen()
	var st := load("res://assets/audio/vittoria.wav") if ResourceLoader.exists("res://assets/audio/vittoria.wav") else null
	ding = AudioStreamPlayer.new()
	ding.stream = st
	ding.volume_db = -10.0
	ding.bus = "Effetti"
	add_child(ding)
	Impostazioni.changed.connect(func(_v, _b):
		if Impostazioni.vol_pct <= 0:
			sblocca("ACH_MUTO"))
	_check_notte.call_deferred()


# ------------------------------------------------------------ API

func ha(id: String) -> bool:
	return fatti.has(id)


func sblocca(id: String) -> void:
	if fatti.has(id) or _info(id).is_empty():
		return
	# le registrazioni automatiche (trailer, schermate) non sbloccano nulla; i test del controller si'
	var shot := OS.get_environment("SHOT_MODE")
	if shot != "" and not shot.begins_with("pad"):
		return
	fatti[id] = int(Time.get_unix_time_from_system())
	_save()
	_steam(id)
	sbloccato.emit(id)
	_coda.append(id)
	_next_toast()
	if is_open:
		_fill()


func conta(nome: String, quanto: int = 1) -> void:
	stat[nome] = int(stat.get(nome, 0)) + quanto
	_save()
	for a in LISTA:
		if a[4] == nome and int(stat[nome]) >= int(a[5]):
			sblocca(a[0])


func valore(nome: String) -> int:
	return int(stat.get(nome, 0))


# l'HUD: ogni risposta alla mamma
func risposta(giusta: bool) -> void:
	if giusta:
		sblocca("ACH_PRONTO")
		conta("risposte_giuste")
	else:
		conta("risposte_sbagliate")


# l'HUD: schermata di vittoria / sconfitta di un livello
func fine_livello(scena: String, vinto: bool, errori: int, ansia: float) -> void:
	if scena == "lucifero3d":
		scena = "inferno3d"          # il boss e' la fine del livello 13
	elif scena == "archivista3d":
		scena = "purgatorio3d"       # l'Archivista e' la fine del livello 14
	elif scena == "mamma_boss3d":
		scena = "paradiso3d"         # la mamma e' la fine del livello 15 (e del gioco)
	var i := LIVELLI.find(scena)
	if i < 0:
		return
	if vinto:
		var id := "ACH_LV%d" % (i + 1)
		if not fatti.has(id):
			sblocca(id)
			if not bool(stat.get("vinto_" + scena, false)):
				stat["vinto_" + scena] = true
				conta("livelli_vinti")
		if errori == 0:
			sblocca("ACH_PERFETTO")
		if ansia < 25.0:
			sblocca("ACH_ZEN")
		elif ansia > 85.0:
			sblocca("ACH_RASOIO")
		if Pad.in_uso:
			sblocca("ACH_PAD")
	else:
		sblocca("ACH_PRIMO_KO")
		conta("persi_" + scena)
		if valore("persi_" + scena) >= 5:
			sblocca("ACH_TESTARDO")


# livello 5: un finale trovato ("stanca", "azzurro", "panni")
func finale5(kind: String) -> void:
	if kind == "azzurro":
		sblocca("ACH_SEGRETO")
	if not bool(stat.get("f5_" + kind, false)):
		stat["f5_" + kind] = true
		conta("finali5")


func _process(delta: float) -> void:
	# minuti "in chiamata": tempo passato dentro un livello, gioco non in pausa
	if not get_tree().paused and get_tree().get_first_node_in_group("hud3d") != null:
		_min_t += delta
		if _min_t >= 60.0:
			_min_t -= 60.0
			conta("minuti")


func _check_notte() -> void:
	var h := int(Time.get_datetime_dict_from_system()["hour"])
	if h < 5:
		sblocca("ACH_NOTTE")


func _steam(id: String) -> void:
	# GodotSteam: se presente, sblocca anche l'achievement di Steam con lo stesso nome
	if Engine.has_singleton("Steam"):
		var s = Engine.get_singleton("Steam")
		s.call("setAchievement", id)
		s.call("storeStats")


func _info(id: String) -> Array:
	for a in LISTA:
		if a[0] == id:
			return a
	return []


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for k in cfg.get_section_keys("sbloccati") if cfg.has_section("sbloccati") else []:
		fatti[k] = cfg.get_value("sbloccati", k)
	for k in cfg.get_section_keys("statistiche") if cfg.has_section("statistiche") else []:
		stat[k] = cfg.get_value("statistiche", k)


func _save() -> void:
	var cfg := ConfigFile.new()
	for k in fatti:
		cfg.set_value("sbloccati", k, fatti[k])
	for k in stat:
		cfg.set_value("statistiche", k, stat[k])
	cfg.save(SAVE_PATH)


# ------------------------------------------------------------ notifica "Obiettivo sbloccato"

func _build_toast() -> void:
	toast = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.09, 0.12, 0.96)
	st.border_color = C_ACCENT
	st.set_border_width_all(0)
	st.border_width_left = 5
	st.set_corner_radius_all(14)
	st.content_margin_left = 16
	st.content_margin_right = 20
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 14
	st.anti_aliasing = true
	toast.add_theme_stylebox_override("panel", st)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.visible = false
	add_child(toast)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	toast.add_child(hb)
	toast_icona = TextureRect.new()
	toast_icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	toast_icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	toast_icona.custom_minimum_size = Vector2(52, 52)
	toast_icona.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(toast_icona)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	hb.add_child(vb)
	toast_title = _lbl(vb, "OBIETTIVO SBLOCCATO", font_bold, 12, C_ACCENT)
	toast_name = _lbl(vb, "", font_bold, 19, C_TEXT)
	toast_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _next_toast() -> void:
	if _toast_busy or _coda.is_empty():
		return
	_toast_busy = true
	var id: String = _coda.pop_front()
	toast_name.text = tr(_info(id)[1])
	toast_icona.texture = _tex(id, true)
	toast.reset_size()
	toast.size = toast.get_combined_minimum_size()
	var w := toast.size.x
	# in alto al centro: a sinistra c'e' il tempo, a destra l'ansia della mamma
	toast.position = Vector2(roundf((1280.0 - w) / 2.0), -toast.size.y - 10)
	toast.visible = true
	if ding.stream != null:
		ding.play()
	Pad.vibra(0.3, 0.2, 0.25)
	var tw := create_tween()
	tw.tween_property(toast, "position:y", 18.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.2)
	tw.tween_property(toast, "position:y", -toast.size.y - 10, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		toast.visible = false
		_toast_busy = false
		_next_toast())


# ------------------------------------------------------------ schermata degli obiettivi

func apri() -> void:
	_fill()
	var prev := get_viewport().gui_get_focus_owner()
	prev_focus = prev if prev != null and not root.is_ancestor_of(prev) else null
	root.visible = true
	is_open = true
	scroll.scroll_vertical = 0
	var first := lista_box.get_child(0) if lista_box.get_child_count() > 0 else null
	if first is Control:
		(first as Control).grab_focus()


func chiudi() -> void:
	if not is_open:
		return
	root.visible = false
	is_open = false
	var f := root.get_viewport().gui_get_focus_owner()
	if f != null and root.is_ancestor_of(f):
		f.release_focus()
	if is_instance_valid(prev_focus) and prev_focus.is_visible_in_tree():
		prev_focus.grab_focus()
	prev_focus = null


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	var ev := event as InputEventKey
	if ev != null and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		chiudi()


func _lbl(parent: Node, txt: String, f: Font, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _build_screen() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	add_child(root)
	move_child(root, 0)            # la notifica resta sopra
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = C_BG
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 640)
	var cs := StyleBoxFlat.new()
	cs.bg_color = C_PANEL
	cs.set_corner_radius_all(18)
	cs.content_margin_left = 28
	cs.content_margin_right = 28
	cs.content_margin_top = 20
	cs.content_margin_bottom = 20
	cs.shadow_color = Color(0, 0, 0, 0.45)
	cs.shadow_size = 20
	card.add_theme_stylebox_override("panel", cs)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := _lbl(head, "OBIETTIVI", font_bold, 28, C_TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_lbl = _lbl(head, "", font_bold, 20, C_ACCENT)
	count_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color("3a4054")
	bgs.set_corner_radius_all(4)
	var fgs := bgs.duplicate() as StyleBoxFlat
	fgs.bg_color = C_ACCENT
	bar.add_theme_stylebox_override("background", bgs)
	bar.add_theme_stylebox_override("fill", fgs)
	col.add_child(bar)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	lista_box = VBoxContainer.new()
	lista_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_box.add_theme_constant_override("separation", 8)
	scroll.add_child(lista_box)
	close_btn = Button.new()
	close_btn.text = "Indietro"
	close_btn.custom_minimum_size = Vector2(0, 46)
	close_btn.add_theme_font_override("font", font_bold)
	close_btn.add_theme_font_size_override("font_size", 18)
	var n := StyleBoxFlat.new()
	n.bg_color = C_ACCENT
	n.set_corner_radius_all(12)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = C_ACCENT.lightened(0.15)
	var f := n.duplicate() as StyleBoxFlat
	f.border_color = C_TEXT
	f.set_border_width_all(2)
	close_btn.add_theme_stylebox_override("normal", n)
	close_btn.add_theme_stylebox_override("hover", h)
	close_btn.add_theme_stylebox_override("pressed", n)
	close_btn.add_theme_stylebox_override("focus", f)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		close_btn.add_theme_color_override(k, Color("1a1a1a"))
	close_btn.pressed.connect(chiudi)
	col.add_child(close_btn)


func _fill() -> void:
	for c in lista_box.get_children():
		lista_box.remove_child(c)
		c.queue_free()
	var n := 0
	for a in LISTA:
		var done := fatti.has(a[0])
		if done:
			n += 1
		lista_box.add_child(_riga(a, done))
	count_lbl.text = "%d / %d" % [n, LISTA.size()]
	bar.max_value = LISTA.size()
	bar.value = n


func _riga(a: Array, done: bool) -> Control:
	# una riga focalizzabile (cosi' col controller si scorre la lista)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 64)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 1, 1, 0.06) if done else Color(1, 1, 1, 0.025)
	st.set_corner_radius_all(12)
	var fs := st.duplicate() as StyleBoxFlat
	fs.border_color = C_ACCENT
	fs.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("focus", fs)
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 12
	hb.offset_right = -14
	hb.add_theme_constant_override("separation", 14)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	var cup := _icona(str(a[0]), done, a[3] and not done)
	cup.custom_minimum_size = Vector2(50, 50)
	cup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cup)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", -3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)
	var hidden: bool = a[3] and not done
	var tl := _lbl(vb, "???" if hidden else str(a[1]), font_bold, 18, C_TEXT if done else Color(C_TEXT, 0.6))
	var dl := _lbl(vb, "Obiettivo segreto: continua a giocare." if hidden else str(a[2]), font_med, 14, C_MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if str(a[4]) != "" and int(a[5]) > 1:
		var v := mini(valore(a[4]), int(a[5]))
		var pl := _lbl(hb, "%d / %d" % [v, int(a[5])], font_bold, 15, C_ACCENT if done else C_MUTED)
		pl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	elif done:
		var d := Time.get_datetime_dict_from_unix_time(int(fatti[a[0]]))
		var pl := _lbl(hb, "%02d/%02d/%d" % [d["day"], d["month"], d["year"]], font_med, 13, C_MUTED)
		pl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


# icona dell'obiettivo (assets/obiettivi, generate da tools/genera_icone_obiettivi.py); se manca, la coppa disegnata
func _tex(id: String, done: bool) -> Texture2D:
	var p := "res://assets/obiettivi/%s%s.png" % [id, "" if done else "_off"]
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


func _icona(id: String, done: bool, segreto: bool) -> Control:
	var t: Texture2D = null if segreto else _tex(id, done)
	if t == null:
		var cup := Coppa.new()
		cup.spenta = not done
		return cup
	var tr_ := TextureRect.new()
	tr_.texture = t
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not done:
		tr_.modulate = Color(1, 1, 1, 0.75)
	return tr_


# coppa disegnata (niente immagini esterne)
class Coppa extends Control:
	var spenta := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		var r := minf(s.x, s.y) * 0.5
		var oro := Color(1.0, 0.76, 0.2) if not spenta else Color(0.35, 0.37, 0.43)
		var scuro := oro.darkened(0.35)
		draw_circle(c, r, Color(oro, 0.16))
		# coppa
		var top := c.y - r * 0.55
		var w := r * 0.62
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI * float(i) / 12.0
			pts.append(Vector2(c.x + cos(a) * w, top + sin(a) * r * 0.62))
		pts.append(Vector2(c.x - w, top))
		draw_colored_polygon(pts, oro)
		draw_arc(Vector2(c.x - w, top + r * 0.18), r * 0.2, PI * 0.5, PI * 1.5, 10, oro, 2.5, true)
		draw_arc(Vector2(c.x + w, top + r * 0.18), r * 0.2, -PI * 0.5, PI * 0.5, 10, oro, 2.5, true)
		draw_rect(Rect2(c.x - r * 0.08, top + r * 0.6, r * 0.16, r * 0.3), scuro)
		draw_rect(Rect2(c.x - r * 0.35, top + r * 0.88, r * 0.7, r * 0.16), oro)
		if not spenta:
			draw_circle(Vector2(c.x - w * 0.35, top + r * 0.15), r * 0.09, Color(1, 1, 1, 0.7))
		else:
			# lucchetto piccolo
			var lp := Vector2(c.x + r * 0.45, c.y + r * 0.45)
			draw_arc(lp - Vector2(0, r * 0.12), r * 0.13, PI, TAU, 10, Color(0.75, 0.77, 0.82), 2.0, true)
			draw_rect(Rect2(lp - Vector2(r * 0.19, r * 0.1), Vector2(r * 0.38, r * 0.28)), Color(0.75, 0.77, 0.82))
