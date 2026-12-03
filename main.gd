extends Control
# RISPONDI ALLA MAMMA - 5 livelli
# La telefonata della mamma e' sempre la stessa (tasti 1/2/3);
# cambia la situazione impossibile che gestisci nel frattempo.

enum State { MENU, INTRO, PLAYING, OVER }

const W := 1280
const H := 720
const TRAY_LEN := 300.0
const LANE_W := 180.0
const LANE_X0 := 20.0
const PANEL_POS := Vector2(40, 90)
const PANEL_SIZE := Vector2(580, 570)
const SAVE_PATH := "user://save.cfg"
# true = tutti i livelli giocabili subito (come SBLOCCA_TUTTO in home3d.gd)
const SBLOCCA_TUTTO := false
const MamaScript := preload("res://mama.gd")
const FiglioScript := preload("res://figlio.gd")
const PaninoScript := preload("res://panino.gd")
const SfondoScript := preload("res://sfondo.gd")

const LEVELS := [
	{
		"name": "IL CAMERIERE",
		"situation": "PORTI IL PANINO",
		"time": 60.0,
		"intro": "Stai portando un panino su un vassoio, in un pub affollato.\n\nA / D (o frecce): inclini il vassoio\n1 / 2 / 3: rispondi alla mamma\n\nSe il panino cade, hai perso.",
		"win": "La mamma: \"Bravo! Almeno sai portare un piatto in tavola.\"",
	},
	{
		"name": "L'APPUNTAMENTO",
		"situation": "SEI A CENA CON LEI",
		"time": 50.0,
		"intro": "Sei al ristorante con una persona che ti piace.\n\nSPAZIO: dici qualcosa di affascinante\n(ma non troppo di fretta: sembri insistente!)\n1 / 2 / 3: rispondi alla mamma\n\nSe l'interesse arriva a 0, se ne va.",
		"win": "Lei ti lascia il numero. La mamma: \"Quando me la presenti?!\"",
	},
	{
		"name": "LA FUGA",
		"situation": "SCAPPI DALLA POLIZIA",
		"time": 50.0,
		"intro": "Hai fatto una cosa. Non importa cosa. Scappa!\n\nA / D (o frecce): cambi corsia ed eviti i carabinieri\n1 / 2 / 3: rispondi alla mamma\n\nHai 3 vite.",
		"win": "Hai seminato la polizia. La mamma: \"Hai mangiato, almeno?\"",
	},
	{
		"name": "IL COLLOQUIO",
		"situation": "COLLOQUIO DI LAVORO",
		"time": 50.0,
		"intro": "Colloquio per il posto fisso. Stai sudando tantissimo.\n\nSPAZIO: ti asciughi la fronte\nMA NON farlo quando il selezionatore ti guarda!\n1 / 2 / 3: rispondi alla mamma",
		"win": "Assunto! La mamma: \"Posto fisso! Chiamo subito la zia Pina!\"",
	},
	{
		"name": "LA MAMMA IN PERSONA",
		"situation": "BOSS: LA MAMMA",
		"time": 60.0,
		"intro": "La mamma e' arrivata di persona e ti lancia le ciabatte!\n\nA / D (o frecce): cambi corsia\n1 / 2 / 3: rispondi alla mamma\n\nStavolta la sua ansia sale anche da sola:\nrispondi bene per calmarla!",
		"win": "La mamma ti abbraccia: \"Va bene, ti voglio bene. Ma mangia qualcosa.\"",
	},
]

const GOOD_REACTIONS := [
	"Bravo il mio tesoro!",
	"Ecco, così mi piaci.",
	"Che bravo figlio, lo dico a tutta la famiglia!",
	"Finalmente uno che ascolta la madre.",
]
const BAD_REACTIONS := [
	"MA COME?! NON MI VUOI BENE?!",
	"Questo lo dico a tua zia!",
	"Ai miei tempi non si rispondeva così!",
	"Ti sento strano... hai mangiato?!",
	"Madonna mia, che dolore al cuore...",
]

const DATE_LINES := [
	"Io ho una tartaruga che si chiama Gianni.",
	"Sai che le patate sono verdure sotto copertura?",
	"Sono molto bravo a lavare i piatti.",
	"Mia mamma dice che sono bellissimo.",
	"Vivo con mia mamma, ma è una scelta.",
	"Una volta ho vinto un concorso di lasagne.",
	"Ti piacciono i miei calzini?",
	"Offro io... no aspetta, pago a rate.",
]
const DATE_REACTIONS := [
	"Ahah, davvero?",
	"...ok.",
	"Che particolare!",
	"Sei strano ma mi piaci.",
	"Hmm, interessante.",
]

# a = tre risposte, good = indice della risposta che la mamma vuole sentire
const QUESTIONS := [
	{"q": "Hai mangiato?", "a": ["Sì mamma, tre volte", "No, sto morendo di fame", "Ho mangiato un'insalata"], "good": 0},
	{"q": "Ti copri? Fuori ci sono 14 gradi!", "a": ["Ho giubbotto e maglia della salute", "Sono in canottiera", "Ho caldo, mamma"], "good": 0},
	{"q": "Quando mi porti una fidanzata?", "a": ["Presto, mamma, ci sto lavorando", "Mai, mamma", "Ho dei figli segreti"], "good": 0},
	{"q": "Hai chiamato la zia Pina?", "a": ["Sì, le ho fatto gli auguri", "Chi è la zia Pina?", "Domani la chiamo"], "good": 0},
	{"q": "Hai il posto fisso o ancora quel lavoretto?", "a": ["Sto valutando delle opzioni", "Faccio il cameriere", "Sono dirigente di me stesso"], "good": 2},
	{"q": "Mi sembri dimagrito. Mangi?", "a": ["Sì, due piatti di pasta", "No, non mangio", "Sono a dieta"], "good": 0},
	{"q": "Il figlio del vicino è ingegnere. Tu?", "a": ["Sono unico nel mio genere", "Ingegnere della vita, mamma", "Il figlio del vicino mi sta antipatico"], "good": 1},
	{"q": "Hai messo la maglietta della salute?", "a": ["Sì, anche due", "Non la porto più", "Che cos'è la maglietta della salute?"], "good": 0},
	{"q": "Ti ho lasciato le lasagne, le hai finite?", "a": ["Buonissime, ne voglio altre", "Le ho buttate", "Le lasagne mi fanno male"], "good": 0},
	{"q": "Perché non rispondi ai messaggi?", "a": ["Il telefono era in mutande", "Ero in una riunione importante", "Non li ho letti"], "good": 1},
	{"q": "Ti ho prenotato dal dottore. Ci vai?", "a": ["Sì, mamma, vado domani", "Sto bene, non serve", "Il medico sono io"], "good": 0},
	{"q": "Hai chiuso il gas prima di uscire?", "a": ["Sì, due volte", "Quale gas?", "Credo di no"], "good": 0},
	{"q": "Domenica vieni a pranzo?", "a": ["Certo, porto il dolce", "Domenica lavoro", "Ho già pranzato"], "good": 0},
	{"q": "Sempre su quel telefono! E la vita vera?", "a": ["Hai ragione, lo poso... tra poco", "Sto cercando lavoro online", "Il telefono è la mia vita"], "good": 1},
	{"q": "Dimmi la verità: stai bene?", "a": ["Sì mamma, benissimo", "Sto vivendo una situazione complicata", "Aiuto"], "good": 0},
	{"q": "Ti ho fatto la parmigiana. Ne vuoi?", "a": ["Ne voglio tre porzioni", "Sono intollerante", "No grazie"], "good": 0},
]

# domande extra, specifiche di un livello (indice del livello)
const LEVEL_QUESTIONS := {
	1: [
		{"q": "Con chi sei? Sento una voce!", "a": ["Con una collega", "Con la mia fidanzata, mamma", "Parlo da solo"], "good": 1},
		{"q": "È di buona famiglia?", "a": ["Sì, i genitori sono medici", "L'ho conosciuta oggi", "Ha un tatuaggio"], "good": 0},
		{"q": "Paghi tu, vero? Non fare il pezzente!", "a": ["Certo, offro io", "Dividiamo alla romana", "Ho dimenticato il portafoglio"], "good": 0},
	],
	2: [
		{"q": "Dove sei? Sento le sirene!", "a": ["Sono a una festa di compleanno", "Sto scappando dalla polizia", "Sono dal dottore"], "good": 0},
		{"q": "Perché hai il fiatone?", "a": ["Sto facendo sport, mamma", "Mi inseguono", "Ho preso il treno"], "good": 0},
		{"q": "Ma lavori o no?", "a": ["Sì, nel settore sicurezza", "Sto cambiando carriera", "Faccio il ladro"], "good": 0},
	],
	3: [
		{"q": "Hai detto che sai le lingue?", "a": ["Sì, anche il dialetto di nonna", "No, ho mentito", "Solo l'inglese di Google"], "good": 0},
		{"q": "Ricordati di sorridere! Stai sorridendo?", "a": ["Sì, tantissimo", "No, sto sudando", "Ho la faccia seria"], "good": 0},
		{"q": "Chiedi il posto fisso, mi raccomando!", "a": ["Certo, lo chiedo subito", "Voglio fare lo YouTuber", "Voglio lavorare da casa"], "good": 0},
	],
	4: [
		{"q": "Ti ho fatto la parmigiana di melanzane. Perché non vieni?", "a": ["Arrivo subito, mamma", "Sono a dieta", "Ho altro da fare"], "good": 0},
		{"q": "Hai visto che lavoro ha il figlio della Rossi?", "a": ["Bravissimo, complimenti a lui", "Chi se ne frega", "Anch'io faccio carriera"], "good": 0},
		{"q": "Tu non mi dici mai niente! Mi vuoi bene?", "a": ["Ti voglio un bene dell'anima", "Sì, ma ora lavoro", "Ho un vassoio da portare"], "good": 0},
	],
}

var state: int = State.MENU
var level := 0
var unlocked := 1
var last_won := false
var menu_sel := 0
var rng := RandomNumberGenerator.new()

var t_total := 0.0
var level_time := 60.0

# telefonata della mamma
var ansia := 0.0
var q_timer := 0.0
var q_limit := 7.0
var gap_timer := 1.5
var waiting_answer := false
var cur_q: Dictionary = {}
var order: Array = []
var deck: Array = []
var notice_timer := 0.0

# livello 0: vassoio
var tilt := 0.0
var ball_x := 0.0
var ball_v := 0.0
var shock_timer := 3.0
# livello 1: appuntamento
var interest := 60.0
var last_press := -10.0
# livello 3: colloquio
var sweat := 20.0
var gaze_looking := false
var gaze_timer := 2.5
# livelli 2 e 4: corsie
var lane := 1
var lives := 3
var spawn_timer := 1.0
var obstacles: Array = []

# nodi
var containers: Array[Control] = []
var lane_root: Control
var time_label: Label
var situation_label: Label
var notice_label: Label
var question_label: Label
var answer_labels: Array[Label] = []
var reaction_label: Label
var ansia_bar: ProgressBar
var qbar: ProgressBar
var overlay: ColorRect
var center_label: Label
var tray: ColorRect
var ball   # il panino (panino.gd)
var interest_bar: ProgressBar
var date_face: Label
var say_label: Label
var sweat_bar: ProgressBar
var gaze_label: Label
var interviewer_face: Label
var lives_label: Label
var lane_player   # il figlio che corre (figlio.gd)
var sons: Array = []   # tutti i figli disegnati (uno per situazione)
var pending_open := -1   # livello da aprire al ritorno dalla scena 3D
var mood_timer := 0.0   # per quanto tempo il figlio mostra una reazione forte
var mood_flash: int = 0   # quale reazione (un valore di FiglioScript.Mood)
var mama


func _ready() -> void:
	rng.randomize()
	load_save()
	build_ui()
	if pending_open >= 1 and pending_open < LEVELS.size():
		menu_sel = pending_open
		open_intro(pending_open)
	else:
		show_menu()


# ------------------------------------------------------------ costruzione UI

func make_label(parent: Node, txt: String, pos: Vector2, sz: Vector2, fs: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func make_rect(parent: Node, pos: Vector2, sz: Vector2, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = col
	parent.add_child(r)
	return r


func make_bar(parent: Node, pos: Vector2, sz: Vector2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = sz
	b.min_value = 0
	b.max_value = 100
	b.value = 0
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	b.add_theme_stylebox_override("fill", fill)
	parent.add_child(b)
	return b


func make_container() -> Control:
	var c := Control.new()
	c.position = PANEL_POS
	c.size = PANEL_SIZE
	add_child(c)
	return c


func build_ui() -> void:
	make_rect(self, Vector2(0, 0), Vector2(W, H), Color("1b1b2f"))
	make_label(self, "RISPONDI ALLA MAMMA", Vector2(40, 10), Vector2(600, 44), 32, Color("ffd166"))
	time_label = make_label(self, "", Vector2(40, 52), Vector2(560, 30), 22)

	# pannello sinistro: la situazione (ogni livello ha il suo contenitore)
	make_rect(self, PANEL_POS, PANEL_SIZE, Color("2b2d42"))
	for i in 4:
		containers.append(make_container())
	build_level0(containers[0])
	build_level1(containers[1])
	build_lanes(containers[2])
	build_level3(containers[3])
	lane_root = containers[2]
	# il titolo della situazione sta sopra gli sfondi, con il contorno per leggerlo bene
	situation_label = make_label(self, "", Vector2(60, 100), Vector2(340, 34), 24, Color("8ecae6"))
	situation_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	situation_label.add_theme_constant_override("outline_size", 8)
	notice_label = make_label(self, "", Vector2(60, 615), Vector2(540, 40), 26, Color("ff4d4d"))
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# pannello destro: la chiamata della mamma
	make_rect(self, Vector2(660, 90), Vector2(580, 570), Color("3d2c4f"))
	make_label(self, "ANSIA DELLA MAMMA", Vector2(660, 10), Vector2(400, 30), 22, Color("ff9aa2"))
	ansia_bar = make_bar(self, Vector2(660, 44), Vector2(580, 28), Color("e63946"))
	make_label(self, "MAMMA sta chiamando...", Vector2(680, 100), Vector2(540, 40), 30, Color("ffb3c1"))
	question_label = make_label(self, "...", Vector2(680, 155), Vector2(540, 140), 32)
	qbar = make_bar(self, Vector2(680, 310), Vector2(540, 14), Color("ffd166"))
	for i in 3:
		var l := make_label(self, "", Vector2(680, 345 + i * 80), Vector2(340, 70), 22, Color("caf0f8"))
		answer_labels.append(l)
	# la mamma, nella zona delle risposte (a destra)
	make_rect(self, Vector2(1030, 335), Vector2(200, 255), Color("5a3d6e"))
	mama = MamaScript.new()
	mama.position = Vector2(1030, 335)
	mama.size = Vector2(200, 255)
	add_child(mama)
	reaction_label = make_label(self, "", Vector2(680, 600), Vector2(540, 50), 26, Color("ffd166"))

	# schermata sopra a tutto (menu / intro / fine livello)
	overlay = make_rect(self, Vector2(0, 0), Vector2(W, H), Color(0, 0, 0, 0.88))
	center_label = make_label(overlay, "", Vector2(140, 60), Vector2(1000, 600), 30)
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func make_son(c: Control, pose: int, outfit: int, sc: float, pos: Vector2) -> Control:
	var son = FiglioScript.new()
	son.size = Vector2(160, 290)
	son.pose = pose
	son.outfit = outfit
	son.scale = Vector2(sc, sc)
	son.position = pos
	c.add_child(son)
	sons.append(son)
	return son


func build_level0(c: Control) -> void:
	# sfondo: pub / ristorante
	var bg = SfondoScript.new()
	bg.kind = SfondoScript.Kind.PUB
	bg.size = PANEL_SIZE
	c.add_child(bg)
	# il figlio cameriere, con il braccio alzato che regge il vassoio
	var son := make_son(c, FiglioScript.Pose.TRAY, FiglioScript.Outfit.WAITER, 1.0, Vector2(150, 255))
	var hand: Vector2 = son.position + FiglioScript.TRAY_HAND
	# il vassoio gira attorno alla mano
	tray = make_rect(c, Vector2(hand.x - TRAY_LEN / 2.0, hand.y - 18.0), Vector2(TRAY_LEN, 16), Color("c8ccd4"))
	tray.pivot_offset = Vector2(TRAY_LEN / 2.0, 8)
	make_rect(tray, Vector2(0, 11), Vector2(TRAY_LEN, 5), Color("8d99ae"))
	# il panino sul vassoio (al posto della pallina)
	ball = PaninoScript.new()
	ball.size = Vector2(64, 40)
	ball.pivot_offset = Vector2(32, 40)
	tray.add_child(ball)
	ball.position = Vector2(TRAY_LEN / 2.0 - 32.0, -40.0)


func build_level1(c: Control) -> void:
	# sfondo: ristorante romantico
	var bg = SfondoScript.new()
	bg.kind = SfondoScript.Kind.ROMANTIC
	bg.size = PANEL_SIZE
	c.add_child(bg)
	make_rect(c, Vector2(30, 52), Vector2(520, 70), Color(0, 0, 0, 0.45))
	make_label(c, "INTERESSE DI LEI", Vector2(40, 60), Vector2(400, 28), 22, Color("ff9aa2"))
	interest_bar = make_bar(c, Vector2(40, 92), Vector2(500, 24), Color("ff5d8f"))
	# il figlio seduto a tavola
	make_son(c, FiglioScript.Pose.SIT, FiglioScript.Outfit.CASUAL, 0.62, Vector2(70, 206))
	var date := make_rect(c, Vector2(410, 190), Vector2(80, 140), Color("ff8fab"))
	date_face = make_label(date, "(^_^)", Vector2(10, 8), Vector2(60, 30), 20)
	# tavolo con tovaglia e candela
	make_rect(c, Vector2(50, 330), Vector2(480, 56), Color("f1f1f1"))
	make_rect(c, Vector2(50, 330), Vector2(480, 6), Color("e63946"))
	make_rect(c, Vector2(284, 298), Vector2(12, 32), Color("f8f1e5"))
	make_rect(c, Vector2(287, 286), Vector2(6, 12), Color("ffb703"))
	say_label = make_label(c, "Premi SPAZIO per dire qualcosa di affascinante", Vector2(40, 400), Vector2(500, 150), 26, Color("ffe5ec"))


func build_lanes(c: Control) -> void:
	make_rect(c, Vector2(LANE_X0 + LANE_W - 1.0, 50), Vector2(2, 510), Color("555577"))
	make_rect(c, Vector2(LANE_X0 + 2.0 * LANE_W - 1.0, 50), Vector2(2, 510), Color("555577"))
	lives_label = make_label(c, "Vite: 3", Vector2(380, 10), Vector2(180, 34), 24, Color("ffd166"))
	lives_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lane_player = make_son(c, FiglioScript.Pose.RUN, FiglioScript.Outfit.CASUAL, 0.34, Vector2(0, 420))


func build_level3(c: Control) -> void:
	make_label(c, "SUDORE", Vector2(40, 60), Vector2(300, 28), 22, Color("8ecae6"))
	sweat_bar = make_bar(c, Vector2(40, 92), Vector2(500, 24), Color("48cae4"))
	# il figlio in giacca e cravatta, seduto alla scrivania
	make_son(c, FiglioScript.Pose.SIT, FiglioScript.Outfit.FORMAL, 0.62, Vector2(70, 206))
	var boss := make_rect(c, Vector2(410, 190), Vector2(80, 140), Color("adb5bd"))
	interviewer_face = make_label(boss, "(o_o)", Vector2(10, 8), Vector2(60, 30), 20, Color("222222"))
	make_rect(c, Vector2(50, 330), Vector2(480, 56), Color("8d5524"))
	make_rect(c, Vector2(50, 330), Vector2(480, 6), Color("a9713a"))
	gaze_label = make_label(c, "SCRIVE...", Vector2(40, 392), Vector2(500, 60), 40, Color("7dff7d"))
	gaze_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_label(c, "SPAZIO = ti asciughi la fronte", Vector2(40, 460), Vector2(500, 30), 22, Color("caf0f8"))


# ------------------------------------------------------------ menu e flusso

func _exit_tree() -> void:
	Pausa.stop()


func show_menu() -> void:
	# il menu ora e' la schermata iniziale 3D (home3d)
	get_tree().change_scene_to_file("res://home3d.tscn")
	return
	state = State.MENU
	menu_sel = clampi(menu_sel, 0, unlocked - 1)
	var t := "RISPONDI ALLA MAMMA\n\nScegli il livello (SU/GIÙ + INVIO, oppure i tasti 1-5)\n\n"
	for i in LEVELS.size():
		var mark := "     "
		if i == menu_sel:
			mark = ">>  "
		if i < unlocked:
			t += "%s%d. %s\n" % [mark, i + 1, LEVELS[i]["name"]]
		else:
			t += tr("     %d. ??? (bloccato)\n") % [i + 1]
	center_label.text = t
	overlay.visible = true


func open_intro(i: int) -> void:
	if i == 0:
		# il livello 1 ora e' in 3D (visuale in prima persona)
		get_tree().change_scene_to_file("res://cameriere3d.tscn")
		return
	if i == 1:
		# anche il livello 2 ora e' in 3D
		get_tree().change_scene_to_file("res://appuntamento3d.tscn")
		return
	if i == 2:
		# e il livello 3 (la fuga)
		get_tree().change_scene_to_file("res://fuga3d.tscn")
		return
	if i == 3:
		# e il livello 4 (il colloquio)
		get_tree().change_scene_to_file("res://colloquio3d.tscn")
		return
	if i == 4:
		# e il livello 5 (la mamma in persona, boss finale)
		get_tree().change_scene_to_file("res://mamma3d.tscn")
		return
	level = i
	state = State.INTRO
	var data: Dictionary = LEVELS[level]
	center_label.text = tr("LIVELLO %d: %s\n\n%s\n\nPremi INVIO per iniziare   |   ESC: menu") % [level + 1, tr(data["name"]), tr(data["intro"])]
	overlay.visible = true


func container_index(lv: int) -> int:
	if lv == 4:
		return 2
	return lv


func lane_center(i: int) -> float:
	return LANE_X0 + LANE_W * (float(i) + 0.5)


func clear_obstacles() -> void:
	for o in obstacles:
		o["node"].queue_free()
	obstacles.clear()


func start_game() -> void:
	var data: Dictionary = LEVELS[level]
	level_time = float(data["time"])
	state = State.PLAYING
	t_total = 0.0
	ansia = 0.0
	ansia_bar.value = 0
	deck.clear()
	waiting_answer = false
	gap_timer = 1.5
	notice_timer = 0.0
	notice_label.text = ""
	reaction_label.text = "Il telefono squilla..."
	mama.set_mood(MamaScript.Mood.IDLE)
	mama.talking = false
	question_label.text = "..."
	for l in answer_labels:
		l.text = ""
	qbar.value = 0
	situation_label.text = String(data["situation"])
	for i in containers.size():
		containers[i].visible = (i == container_index(level))
	# reset specifici di ogni situazione
	tilt = 0.0
	ball_x = 0.0
	ball_v = 0.0
	shock_timer = 3.0
	tray.rotation_degrees = 0.0
	interest = 60.0
	last_press = -10.0
	interest_bar.value = interest
	say_label.text = "Premi SPAZIO per dire qualcosa di affascinante"
	date_face.text = "(^_^)"
	sweat = 20.0
	sweat_bar.value = sweat
	gaze_looking = false
	gaze_timer = 2.5
	clear_obstacles()
	lane = 1
	lives = 3
	spawn_timer = 1.0
	lane_player.position.x = lane_center(lane) - 27.0
	lives_label.text = "Vite: 3"
	mood_timer = 0.0
	overlay.visible = false
	# pulsante pausa piccolo in alto a destra, sopra la barra dell'ansia
	Pausa.start(Vector2(1196, 2), 40.0)


func end_game(won: bool, msg: String) -> void:
	state = State.OVER
	Pausa.stop()
	waiting_answer = false
	last_won = won
	var t := ""
	if won:
		unlocked = maxi(unlocked, mini(level + 2, LEVELS.size()))
		save_game()
		t = tr("LIVELLO %d COMPLETATO!\n\n%s\n\n") % [level + 1, tr(msg)]
		if level == LEVELS.size() - 1:
			t += "HAI FINITO IL GIOCO!\nLa mamma è fiera di te e ti aspetta a pranzo domenica.\n\nINVIO: torna al menu"
		else:
			t += "INVIO: livello successivo   |   ESC: menu"
	else:
		t = tr("GAME OVER\n\n%s\n\nINVIO: riprova   |   ESC: menu") % tr(msg)
	center_label.text = t
	overlay.visible = true


# ------------------------------------------------------------ loop principale

func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	t_total += delta
	time_label.text = tr("Tempo: %d / %d") % [int(t_total), int(level_time)]
	if t_total >= level_time:
		end_game(true, String(LEVELS[level]["win"]))
		return

	if level == 0:
		update_balance(delta)
	elif level == 1:
		update_date(delta)
	elif level == 3:
		update_interview(delta)
	else:
		update_lanes(delta)
	if state != State.PLAYING:
		return

	if level == 4:
		ansia = minf(ansia + 1.0 * delta, 100.0)
		ansia_bar.value = ansia
		if ansia >= 100.0:
			end_game(false, "La mamma è già sotto casa tua\ncon la parmigiana e il giubbotto.")
			return

	if notice_timer > 0.0:
		notice_timer -= delta
		if notice_timer <= 0.0:
			notice_label.text = ""
	update_sons(delta)
	update_call(delta)


func show_notice(txt: String) -> void:
	notice_label.text = txt
	notice_timer = 1.0


func diff_now() -> float:
	return clampf(t_total / level_time, 0.0, 1.0)


# ------------------------------------------------------------ il figlio (espressioni)

func update_sons(delta: float) -> void:
	# quanto e' stressato il figlio: 0 = sereno, 1 = al limite
	var stress := ansia / 100.0
	if level == 0:
		stress = maxf(stress, absf(ball_x) / (TRAY_LEN * 0.5))
	elif level == 1:
		stress = maxf(stress, (1.0 - clampf(interest, 0.0, 100.0) / 100.0) * 0.9)
	elif level == 3:
		stress = maxf(stress, clampf(sweat, 0.0, 100.0) / 100.0)
	else:
		stress = maxf(stress, float(3 - maxi(lives, 0)) / 3.0 * 0.8)
	stress = clampf(stress, 0.0, 1.0)
	var m: int = FiglioScript.Mood.CALM
	if stress >= 0.75:
		m = FiglioScript.Mood.PANIC
	elif stress >= 0.4:
		m = FiglioScript.Mood.STRESSED
	if mood_timer > 0.0:
		mood_timer -= delta
		m = mood_flash
	for s in sons:
		s.mood = m
		s.sweat = stress


func son_flash(m: int, secs: float) -> void:
	mood_flash = m
	mood_timer = secs


# ------------------------------------------------------------ livello 0: vassoio

func update_balance(delta: float) -> void:
	var difficulty := diff_now()
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	tilt = move_toward(tilt, dir * 25.0, 110.0 * delta)
	tray.rotation_degrees = tilt
	ball_v += sin(deg_to_rad(tilt)) * 700.0 * delta
	ball_v *= (1.0 - 0.35 * delta)
	ball_x += ball_v * delta
	ball.position = Vector2(TRAY_LEN / 2.0 + ball_x - 32.0, -40.0)
	ball.rotation = clampf(ball_v / 500.0, -0.5, 0.5)
	ball.fear = clampf((absf(ball_x) / (TRAY_LEN * 0.5) - 0.4) / 0.6, 0.0, 1.0)
	ball.look = clampf(ball_v / 200.0, -1.0, 1.0)
	if absf(ball_x) > TRAY_LEN / 2.0:
		end_game(false, "Hai fatto cadere il panino!\nLa mamma: \"Cos'è stato quel rumore??\"")
		return
	shock_timer -= delta
	if shock_timer <= 0.0:
		shock(rng.randf_range(110.0, 200.0) * (1.0 + difficulty * 0.6))
		shock_timer = rng.randf_range(3.0, 5.0) - 1.5 * difficulty


func shock(mag: float) -> void:
	var dir := 1.0
	if rng.randf() < 0.5:
		dir = -1.0
	ball_v += dir * mag
	if dir > 0.0:
		show_notice("SCOSSONE >>>")
	else:
		show_notice("<<< SCOSSONE")


# ------------------------------------------------------------ livello 1: appuntamento

func update_date(delta: float) -> void:
	interest -= (12.0 + 10.0 * diff_now()) * delta
	interest = minf(interest, 100.0)
	interest_bar.value = maxf(interest, 0.0)
	if interest > 60.0:
		date_face.text = "(^_^)"
	elif interest > 30.0:
		date_face.text = "(-_-)"
	else:
		date_face.text = "(>_<)"
	if interest <= 0.0:
		end_game(false, "Se n'è andata col cameriere.\nLa mamma: \"Lo sapevo che non eri portato.\"")


func say_something() -> void:
	if t_total - last_press < 0.35:
		interest -= 10.0
		say_label.text = "Troppo insistente!\n(lei ti guarda male)"
		return
	last_press = t_total
	interest = minf(100.0, interest + 18.0)
	var a: String = DATE_LINES[rng.randi() % DATE_LINES.size()]
	var b: String = DATE_REACTIONS[rng.randi() % DATE_REACTIONS.size()]
	say_label.text = "Tu: \"%s\"\n\nLei: \"%s\"" % [a, b]


# ------------------------------------------------------------ livello 3: colloquio

func update_interview(delta: float) -> void:
	sweat += (7.0 + 7.0 * diff_now()) * delta
	gaze_timer -= delta
	if gaze_timer <= 0.0:
		gaze_looking = not gaze_looking
		if gaze_looking:
			gaze_timer = rng.randf_range(1.2, 2.2)
		else:
			gaze_timer = rng.randf_range(1.8, 3.2)
	if gaze_looking:
		gaze_label.text = "TI GUARDA!"
		gaze_label.add_theme_color_override("font_color", Color("ff4d4d"))
		interviewer_face.text = "(O_O)"
	elif gaze_timer < 0.5:
		gaze_label.text = "STA PER GUARDARTI..."
		gaze_label.add_theme_color_override("font_color", Color("ffd166"))
		interviewer_face.text = "(o_o)"
	else:
		gaze_label.text = "SCRIVE..."
		gaze_label.add_theme_color_override("font_color", Color("7dff7d"))
		interviewer_face.text = "(-_-)"
	sweat_bar.value = minf(sweat, 100.0)
	if sweat >= 100.0:
		end_game(false, "Hai sudato sul curriculum.\nLa mamma: \"Te l'avevo detto la maglietta della salute!\"")


func wipe_sweat() -> void:
	if gaze_looking:
		sweat += 14.0
		show_notice("Ti ha visto asciugarti! Sospetto!")
	else:
		sweat = maxf(0.0, sweat - 22.0)


# ------------------------------------------------------------ livelli 2 e 4: corsie

func spawn_obstacle(l: int) -> void:
	var col := Color("1d3557")
	var txt := "CC"
	if level == 4:
		col = Color("8d5524")
		txt = "ciabatta"
	var r := make_rect(lane_root, Vector2(lane_center(l) - 45.0, 40.0), Vector2(90, 70), col)
	make_label(r, txt, Vector2(6, 20), Vector2(84, 28), 18)
	obstacles.append({"node": r, "lane": l})


func move_lane(d: int) -> void:
	lane = clampi(lane + d, 0, 2)
	lane_player.position.x = lane_center(lane) - 27.0


func update_lanes(delta: float) -> void:
	var difficulty := diff_now()
	var speed := 230.0 + 170.0 * difficulty
	var rate := 1.1 - 0.4 * difficulty
	if level == 4:
		speed *= 1.15
		rate *= 0.85
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		var l := rng.randi() % 3
		spawn_obstacle(l)
		if rng.randf() < 0.3 + 0.3 * difficulty:
			spawn_obstacle((l + 1 + rng.randi() % 2) % 3)
		spawn_timer = rate
	var i := obstacles.size() - 1
	while i >= 0:
		var o: Dictionary = obstacles[i]
		var n: Control = o["node"]
		n.position.y += speed * delta
		var hit: bool = int(o["lane"]) == lane and n.position.y + 70.0 > 430.0 and n.position.y < 510.0
		if hit:
			n.queue_free()
			obstacles.remove_at(i)
			lives -= 1
			lives_label.text = tr("Vite: %d") % maxi(lives, 0)
			if level == 4:
				show_notice("CIABATTATA!")
			else:
				show_notice("AHI'! Un carabiniere!")
			if lives <= 0:
				if level == 4:
					end_game(false, "Colpito da troppe ciabatte.\nLa mamma: \"Così impari!\"")
				else:
					end_game(false, "Ti hanno preso!\nLa mamma: \"Dove sei? Sento le sirene!\"")
				return
		elif n.position.y > 570.0:
			n.queue_free()
			obstacles.remove_at(i)
		i -= 1


# ------------------------------------------------------------ telefonata della mamma

func update_call(delta: float) -> void:
	if waiting_answer:
		q_timer -= delta
		qbar.value = maxf(q_timer, 0.0) / q_limit * 100.0
		if q_timer <= 0.0:
			waiting_answer = false
			mom_reacts(false, true)
	else:
		gap_timer -= delta
		if gap_timer <= 0.0:
			ask_question()


func ask_question() -> void:
	if deck.is_empty():
		deck = QUESTIONS.duplicate()
		deck.append_array(LEVEL_QUESTIONS.get(level, []))
		deck.shuffle()
	cur_q = deck.pop_back()
	order = [0, 1, 2]
	order.shuffle()
	question_label.text = "\"" + String(cur_q["q"]) + "\""
	for i in 3:
		answer_labels[i].text = "[%d] %s" % [i + 1, cur_q["a"][order[i]]]
	var base := 7.0 - 0.4 * float(level)
	q_limit = lerpf(base, maxf(3.5, base - 3.0), diff_now())
	q_timer = q_limit
	waiting_answer = true
	reaction_label.text = ""
	mama.talking = true
	if ansia > 60.0:
		mama.set_mood(MamaScript.Mood.WORRIED)
	else:
		mama.set_mood(MamaScript.Mood.IDLE)


func answer(slot: int) -> void:
	if not waiting_answer:
		return
	waiting_answer = false
	var good: bool = int(order[slot]) == int(cur_q["good"])
	mom_reacts(good, false)


func mom_penalty() -> void:
	if level == 0:
		shock(150.0)
	elif level == 1:
		interest -= 12.0
		show_notice("La mamma urla: lei ha sentito tutto!")
	elif level == 3:
		sweat += 12.0
		show_notice("La mamma urla: il selezionatore ti guarda!")
	else:
		spawn_timer = 0.0
		show_notice("La mamma urla: ti sentono tutti!")


func mom_reacts(good: bool, timeout: bool) -> void:
	if good:
		ansia = maxf(0.0, ansia - 15.0)
		mama.set_mood(MamaScript.Mood.HAPPY)
		son_flash(FiglioScript.Mood.HAPPY, 1.0)
		reaction_label.text = GOOD_REACTIONS[rng.randi() % GOOD_REACTIONS.size()]
		reaction_label.add_theme_color_override("font_color", Color("7dff7d"))
	else:
		if timeout:
			ansia += 25.0
			mama.set_mood(MamaScript.Mood.SHOCK)
			son_flash(FiglioScript.Mood.SAD, 1.0)
			reaction_label.text = "PRONTO?? CI SEI?? MADONNA MIA..."
		else:
			ansia += 22.0
			mama.set_mood(MamaScript.Mood.ANGRY)
			son_flash(FiglioScript.Mood.PANIC, 0.9)
			reaction_label.text = BAD_REACTIONS[rng.randi() % BAD_REACTIONS.size()]
		reaction_label.add_theme_color_override("font_color", Color("ff6b6b"))
		mom_penalty()
	mama.talking = false
	ansia_bar.value = minf(ansia, 100.0)
	for l in answer_labels:
		l.text = ""
	question_label.text = "..."
	qbar.value = 0
	gap_timer = rng.randf_range(1.0, 1.8)
	if ansia >= 100.0 and state == State.PLAYING:
		end_game(false, "La mamma è già sotto casa tua\ncon la parmigiana e il giubbotto.")


# ------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	if ev == null or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if k == KEY_ESCAPE and state != State.MENU:
		show_menu()
		return
	if state == State.PLAYING:
		handle_play_key(k)
	elif state == State.MENU:
		handle_menu_key(k)
	elif state == State.INTRO:
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			start_game()
	else:
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			if last_won and level < LEVELS.size() - 1:
				open_intro(level + 1)
			elif last_won:
				show_menu()
			else:
				start_game()


func handle_play_key(k: int) -> void:
	if k == KEY_1:
		answer(0)
	elif k == KEY_2:
		answer(1)
	elif k == KEY_3:
		answer(2)
	elif k == KEY_SPACE:
		if level == 1:
			say_something()
		elif level == 3:
			wipe_sweat()
	elif k == KEY_A or k == KEY_LEFT:
		if level == 2 or level == 4:
			move_lane(-1)
	elif k == KEY_D or k == KEY_RIGHT:
		if level == 2 or level == 4:
			move_lane(1)


func handle_menu_key(k: int) -> void:
	if k == KEY_UP or k == KEY_W:
		menu_sel = maxi(0, menu_sel - 1)
		show_menu()
	elif k == KEY_DOWN or k == KEY_S:
		menu_sel = mini(unlocked - 1, menu_sel + 1)
		show_menu()
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		open_intro(menu_sel)
	elif k >= KEY_1 and k <= KEY_5:
		var n: int = k - KEY_1
		if n < unlocked:
			open_intro(n)


# ------------------------------------------------------------ salvataggio

func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, LEVELS.size())
		pending_open = int(cfg.get_value("flow", "open", -1))
		if pending_open != -1:
			cfg.set_value("flow", "open", -1)
			cfg.save(SAVE_PATH)
	if SBLOCCA_TUTTO:
		unlocked = LEVELS.size()


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.save(SAVE_PATH)
