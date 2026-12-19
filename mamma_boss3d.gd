extends "res://lucifero3d.gd"
# LIVELLO 15 - IL BOSS FINALE: LA MAMMA, in cima al Paradiso, sulla Candida Rosa (cielo rosa, mare di nuvole).
# Niente telefonate: ce l'hai davanti. Si gioca come Lucifero (prima persona, WASD, SPAZIO rotola, SHIFT scatto).
#   CLIC / F   tiri il TELEFONO (le toglie pochissimo; poi corri a riprenderlo, brilla per terra)
#   E          usi le cose (apri il frigo, accendi le luci, ti siedi sul divano...)
# Sull'arena compaiono le COSE CHE FANNO IMPAZZIRE LE MAMME: fatte = ~10% della sua vita e lei "sbotta"
# (resta ferma a urlare: i colpi fanno il doppio). Scarpe infangate sul TAPPETO, pallone sul VASO, frigo aperto,
# luci accese, asciugamano bagnato sul letto, briciole sul divano, porta aperta.
# POLLO DI GOMMA: arma leggendaria, un colpo solo (centrata o no, sparisce).
# Fasi: 1 normale (100-66%), 2 difficile (66-33%), 3 MAMMA FURIOSA (mezza mostro: lenta, ma picchia forte).
# Fine: schermo nero, apri gli occhi nel tuo letto e la mamma urla che e' tardi.
# Modello della fase 3: se c'e' assets/modelli/mamma_mostro_* (tools/modelli_glb/tool_rig.gd) usa quello,
# altrimenti la mamma vera ingrandita, piu' larga e rossa di rabbia.

const UmanoVero := preload("res://umano_vero.gd")

const MB_R := 15.0                # raggio dell'arena (oltre, i petali salgono: non si esce)
const S_M := 2.3                  # la mamma e' 2.3 volte piu' grande (circa 3.7 m)
const S_FURIA := 1.3              # in fase 3 cresce ancora
const DMG_TEL := 1.6
const DMG_TEL_TESTA := 2.6
const DMG_EVENTO := 10.0
const DMG_POLLO := 15.0
const APRI_T := 3.2          # quanto deve restare aperto il frigo / la porta
const EV_DURATA := 42.0
const MOM_COL := Color(1.0, 0.62, 0.78)
const FURIA_COL := Color(1.0, 0.4, 0.32)
const PRESA_R := 1.5              # distanza per raccogliere le cose
const USA_R := 2.6                # distanza per usare (E)

# tipo: [titolo, obiettivo, urlo della mamma quando succede]
const EVENTI := {
	"scarpe": ["LE SCARPE INFANGATE", "Mettiti le scarpe infangate e cammina sul TAPPETO", "IL TAPPETO!!! CON LE SCARPE!!! HO APPENA PULITO PER TERRA!!!"],
	"pallone": ["IL PALLONE", "Prendi il pallone e tiralo sul VASO", "IL VASO DELLA NONNA!!! IN CASA NO, TE L'HO DETTO MILLE VOLTE!!!"],
	"asciugamano": ["L'ASCIUGAMANO BAGNATO", "Prendi l'asciugamano bagnato e tiralo sul LETTO", "L'ASCIUGAMANO BAGNATO SUL LETTO?! SUL LETTO?!"],
	"bucato": ["IL BUCATO PULITO", "Butta giu' lo stendino: corrigli contro o tiragli il telefono", "IL BUCATO PULITO!!! NELLA POLVERE!!! E ADESSO CHI LO RILAVA, TUO PADRE?!"],
}
const M_INIZIO := [
	"Eccoti. Finalmente. Novecento chiamate. NOVECENTO.",
	"Ah, adesso vieni? Guarda che faccia. Non mangi.",
]
const M_FASE2 := [
	"Adesso mi arrabbio sul serio. Conto fino a tre. UNO...",
	"Ah, cosi'? COSI'?! Va bene. Va benissimo.",
]
const M_FASE3 := "ADESSO... MI... HAI... STUFATO!!!"
const M_TELEFONO := [
	"Il telefono?! Lo usi per TIRARMELO e non per CHIAMARMI?!",
	"Ahia! Ma l'hai pagato tu? No. L'ho pagato IO.",
	"Almeno adesso lo vedo, il telefono.",
	"Guarda che schermo rotto. Come la mia pazienza.",
	"Ah, quindi FUNZIONA. E perche' non mi rispondevi?",
]
const M_CHIUDE := ["E chiudi 'sto frigo! Che ci vuole?!", "Sempre io devo fare tutto. SEMPRE IO.", "La porta. Chiusa. Visto? Non e' difficile."]
const M_POLLO := "UN POLLO DI GOMMA?! MA DOVE L'HAI PRESO?! E SMETTILA DI FARLO STRILLARE!"
const M_FINE := "...va bene. Hai vinto tu. Pero'... hai mangiato?"
const URLI := ["HAI MANGIATO?!", "METTITI LA MAGLIA!", "RISPONDI QUANDO TI CHIAMO!", "CON CHI ESCI?!", "QUANDO TI SPOSI?!", "GUARDAMI QUANDO TI PARLO!"]

var mom: Node3D                   # Corpo della mamma (modello vero)
var mostro: Node3D                # fase 3 (se c'e' il modello mamma_mostro), altrimenti null
var mui: MammaUI
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var tele_sh: Shader
var onda_sh: Shader
var raggio_sh: Shader
var volanti: Array = []            # le cose della casa che galleggiano in cielo: {"n", "p", "ph", "rot"}
var lenzuola_sh: Shader
var suolo_onda_sh: Shader
var onda_mesh: ArrayMesh
var bt := 0.0                     # tempo nello stato del boss
var bspd := 0.0
var gira_snd := 0.0
var ultima := ""
var hit_gira := 0.0
var scopa_n: Node3D = null          # la scopa (in mano alla mamma quando spazza)
var aspira_n: Node3D = null         # l'aspirapolvere
var aspira_fx: CPUParticles3D
var aspira_snd: AudioStreamPlayer = null
var scala := S_M
var stun_mul := 1.0
var lanciata := false
var mira := Vector3.ZERO
var carica_dir := Vector3.ZERO
var carica_len := 0.0
var carica_fatta := 0.0
var va_inter: Dictionary = {}
var rabbia := 0.0                 # 0..1: il cielo si scalda in fase 2 e 3
var shout_label: Label3D
var shout_t := 0.0

var tel: Dictionary = {}          # il telefono: {"n", "pos", "vel", "spin", "stato": "mano"/"volo"/"terra"/"rimbalzo"}
var infangato := false            # hai le scarpe infangate ai piedi
var tenuto: Dictionary = {}       # la cosa che hai in mano (scarpe, pallone, asciugamano, pollo)
var cose: Array = []              # cose da prendere/tirare: {"n", "pos", "vel", "spin", "stato", "tipo", "ev", "home", "beam"}
var colpi: Array = []             # ciabatte, mestoli e massi della mamma: {"n", "pos", "vel", "tipo", "mark", "t", "target"}
var onde: Array = []              # onde d'urto/urla: {"n", "c", "r", "v", "max", "dmg", "hit", "h", "msg"}
var eventi: Array = []            # eventi attivi
var ev_cd := 14.0
var ev_mazzo: Array = []
var pollo_cd := 48.0
var pollo_on := false
var mangia := -1.0                # briciole: tempo seduto sul divano (-1 = no)
var fine_t := -1.0
var stanza: Node3D
var mamma_letto: Node3D
var camera_letto := false
var occhi := 0.0
var fatti := 0


# ================================================================ interfaccia

class MammaUI extends Control:
	var font: Font
	var hp := 1.0
	var hp_lag := 1.0
	var fase := 1
	var tries := 3
	var stamina := 100.0
	var winded := false
	var flash := 0.0
	var fade := 0.0
	var bianco := 0.0
	var show_bar := false
	var crosshair := false
	var t := 0.0
	var pop_txt := ""
	var pop_t := 0.0
	var hint := ""
	var tel_txt := ""
	var tel_ok := true
	var mano_txt := ""
	var usa_txt := ""
	var obiettivi: Array = []     # [[titolo, testo, frazione di tempo rimasta]]
	var occhi := -1.0             # finale: -1 = niente; 0 chiusi .. 1 aperti
	var sbotta := false

	func _process(delta: float) -> void:
		t += delta
		hp_lag = move_toward(hp_lag, hp, delta * 0.25)
		flash = maxf(0.0, flash - delta * 2.2)
		pop_t = maxf(0.0, pop_t - delta)
		queue_redraw()

	func _txt(p: Vector2, s: String, sz: int, col: Color, w: float = -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string_outline(font, p, s, al, w, sz, 6, Color(0, 0, 0, col.a * 0.75))
		draw_string(font, p, s, al, w, sz, col)

	func _draw() -> void:
		var W := size.x
		var H := size.y
		if occhi >= 0.0:
			# risveglio: le palpebre (nero sopra e sotto, bordo curvo e sfumato)
			var o := clampf(occhi, 0.0, 1.0)
			var hh := H * 0.5 * (1.0 - o)
			for k in 2:
				var pts := PackedVector2Array()
				var top := k == 0
				pts.append(Vector2(0, 0 if top else H))
				for i in 33:
					var x := W * float(i) / 32.0
					var c := 1.0 - pow((x / W - 0.5) * 2.0, 2.0)
					var y := hh + c * H * 0.12 * o
					pts.append(Vector2(x, y if top else H - y))
				pts.append(Vector2(W, 0 if top else H))
				draw_colored_polygon(pts, Color(0, 0, 0))
			if o < 1.0:
				draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, (1.0 - o) * 0.35))
			if fade > 0.0:
				draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, fade))
			return
		if flash > 0.0:
			for i in 6:
				var a := flash * 0.12 * float(6 - i) / 6.0
				var m := float(i) * 18.0
				draw_rect(Rect2(m, m, W - m * 2.0, H - m * 2.0), Color(0.85, 0.1, 0.2, a), false, 18.0)
		if show_bar:
			var bw := 460.0
			var x0 := (W - bw) * 0.5
			var y0 := 40.0
			var tit := tr("LA MAMMA") if fase < 3 else tr("LA MAMMA FURIOSA")
			_txt(Vector2(x0, y0 - 8), tit, 17, Color(1.0, 0.88, 0.92))
			var fz: String = [tr("FASE 1"), tr("FASE 2: SI E' ARRABBIATA"), tr("FASE 3: FURIA")][clampi(fase - 1, 0, 2)]
			_txt(Vector2(x0, y0 - 8), fz, 15, Color(1.0, 0.75, 0.5) if fase < 3 else Color(1.0, 0.4, 0.3), bw, HORIZONTAL_ALIGNMENT_RIGHT)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.08, 0.0, 0.03, 0.85)
			sb.border_color = Color(0, 0, 0)
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(4)
			draw_style_box(sb, Rect2(x0 - 3, y0 - 3, bw + 6, 22))
			draw_rect(Rect2(x0, y0, bw * hp_lag, 16), Color(1.0, 0.9, 0.7, 0.8))
			var c1 := Color(0.95, 0.35, 0.6)
			if fase == 2:
				c1 = Color(1.0, 0.45, 0.2)
			elif fase == 3:
				c1 = Color(0.9, 0.1, 0.08).lerp(Color(1.0, 0.35, 0.1), 0.5 + 0.5 * sin(t * 8.0))
			draw_rect(Rect2(x0, y0, bw * hp, 16), c1)
			draw_rect(Rect2(x0, y0, bw * hp, 5), Color(1, 1, 1, 0.2))
			for f in [0.66, 0.33]:
				draw_rect(Rect2(x0 + bw * f - 1, y0 - 4, 3, 24), Color(1.0, 0.9, 0.5))
			if sbotta:
				_txt(Vector2(0, y0 + 44), tr("STA SBOTTANDO: COLPISCILA! (danno doppio)"), 17, Color(1.0, 0.95, 0.5, 0.6 + 0.4 * sin(t * 10.0)), W, HORIZONTAL_ALIGNMENT_CENTER)
		# tentativi
		var tx := 30.0
		var ty := 290.0
		_txt(Vector2(tx, ty), tr("TENTATIVI"), 16, Color(1, 0.88, 0.92))
		for i in 3:
			var c := Color(1.0, 0.45, 0.65) if i < tries else Color(0.25, 0.1, 0.15)
			draw_circle(Vector2(tx + 12 + float(i) * 28.0, ty + 18), 10.0, Color(0, 0, 0, 0.8))
			draw_circle(Vector2(tx + 12 + float(i) * 28.0, ty + 18), 7.5, c)
		# telefono / cosa in mano
		var cx := 30.0
		var cy := 340.0
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = Color(0.1, 0.03, 0.07, 0.78)
		sb2.border_color = Color(1.0, 0.65, 0.8, 0.7) if tel_ok else Color(1.0, 0.4, 0.3, 0.9)
		sb2.set_border_width_all(2)
		sb2.set_corner_radius_all(12)
		draw_style_box(sb2, Rect2(cx, cy, 250, 58 if mano_txt == "" else 84))
		# icona del telefono
		draw_rect(Rect2(cx + 16, cy + 10, 22, 38), Color(0.1, 0.1, 0.12) if tel_ok else Color(0.3, 0.15, 0.15))
		draw_rect(Rect2(cx + 18, cy + 13, 18, 30), Color(0.4, 0.6, 1.0, 0.9) if tel_ok else Color(0.2, 0.2, 0.25))
		_txt(Vector2(cx + 50, cy + 25), tr("TELEFONO"), 15, Color(1, 0.9, 0.95))
		_txt(Vector2(cx + 50, cy + 46), tel_txt, 14, Color(0.75, 1.0, 0.8) if tel_ok else Color(1.0, 0.6, 0.45))
		if mano_txt != "":
			_txt(Vector2(cx + 16, cy + 74), tr("IN MANO: ") + mano_txt, 15, Color(1.0, 0.85, 0.4))
		# fiato
		var fy := cy + (70.0 if mano_txt == "" else 96.0)
		_txt(Vector2(cx, fy + 12), tr("FIATO") + ("  -  " + tr("SENZA FIATO!") if winded else ""), 14, Color(1, 0.88, 0.92) if not winded else Color(1.0, 0.4, 0.3))
		draw_rect(Rect2(cx - 2, fy + 18, 214, 14), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(cx, fy + 20, 210.0 * clampf(stamina / 100.0, 0.0, 1.0), 10), Color(0.55, 0.9, 1.0) if not winded else Color(0.9, 0.3, 0.2))
		# obiettivi (le cose comparse sull'arena)
		var oy := 120.0
		for ob in obiettivi:
			var ox := W - 330.0
			var sb3 := StyleBoxFlat.new()
			sb3.bg_color = Color(0.12, 0.05, 0.02, 0.8)
			sb3.border_color = Color(1.0, 0.8, 0.35, 0.85)
			sb3.set_border_width_all(2)
			sb3.set_corner_radius_all(10)
			draw_style_box(sb3, Rect2(ox, oy, 300, 66))
			_txt(Vector2(ox + 12, oy + 22), "★ " + str(ob[0]), 15, Color(1.0, 0.85, 0.35))
			_txt(Vector2(ox + 12, oy + 44), str(ob[1]), 13, Color(1, 0.95, 0.9), 280)
			draw_rect(Rect2(ox + 12, oy + 52, 276, 5), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(ox + 12, oy + 52, 276.0 * clampf(float(ob[2]), 0.0, 1.0), 5), Color(1.0, 0.75, 0.3))
			oy += 76.0
		if usa_txt != "":
			_txt(Vector2(0, H * 0.62), usa_txt, 22, Color(1.0, 0.95, 0.6), W, HORIZONTAL_ALIGNMENT_CENTER)
		if hint != "":
			_txt(Vector2(0, H - 92), hint, 17, Color(1, 0.92, 0.85, 0.9), W, HORIZONTAL_ALIGNMENT_CENTER)
		if crosshair:
			var c0 := Vector2(W * 0.5, H * 0.5)
			var col := Color(1, 1, 1, 0.9) if (tel_ok or mano_txt != "") else Color(1, 1, 1, 0.35)
			draw_arc(c0, 11.0, 0, TAU, 28, Color(0, 0, 0, 0.6), 4.0)
			draw_arc(c0, 11.0, 0, TAU, 28, col, 2.0)
			draw_circle(c0, 2.2, col)
		if pop_t > 0.0:
			var s := 1.0 + (1.0 - minf(1.0, (1.4 - pop_t) * 6.0)) * 0.4
			draw_string_outline(font, Vector2(0, H * 0.36), pop_txt, HORIZONTAL_ALIGNMENT_CENTER, W, int(34 * s), 8, Color(0, 0, 0, minf(1.0, pop_t * 2.0)))
			draw_string(font, Vector2(0, H * 0.36), pop_txt, HORIZONTAL_ALIGNMENT_CENTER, W, int(34 * s), Color(1.0, 0.85, 0.35, minf(1.0, pop_t * 2.0)))
		if bianco > 0.0:
			draw_rect(Rect2(0, 0, W, H), Color(1, 0.97, 0.94, bianco))
		if fade > 0.0:
			draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, fade))


# ================================================================ livello

func _init() -> void:
	level_num = 15
	level_name = "LA MAMMA"
	level_time = 540.0
	next_scene = ""
	music_file = "musica_paradiso.ogg"
	music_db = -9.0
	call_enabled = false
	risposte_numeri = false
	intro_text = "In cima al Paradiso, sulla Candida Rosa, c'e' LEI. Di persona. Niente telefonate: ce l'hai davanti.\n\nW A S D  ti muovi      MOUSE  guardi e miri      SPAZIO  rotoli      SHIFT  scatto\nCLIC / F  tiri il TELEFONO (fa pochissimo: poi corri a riprenderlo)\nLe cose si raccolgono passandoci sopra\n\nSull'arena compaiono le COSE CHE FANNO IMPAZZIRE LE MAMME: falle e le togli un sacco di vita.\nE se vedi il POLLO DI GOMMA... un colpo solo. Usalo bene."
	win_text = "Hai sconfitto la mamma.\nO forse era solo un sogno.\n\nGrazie per aver giocato!"
	mom_questions = []


func _build_level() -> void:
	var c := Commedia.carica()
	tries = clampi(int(c.get("tentativi", 3)), 1, 3)
	env = make_env({"ambient_light_source": Environment.AMBIENT_SOURCE_COLOR, "ambient_light_color": Color(1.0, 0.82, 0.86), "ambient_light_energy": 0.3,
		"tonemap_exposure": 0.85, "glow_intensity": 0.5, "glow_bloom": 0.0, "glow_hdr_threshold": 1.4,
		"fog_enabled": true, "fog_light_color": Color(1.0, 0.78, 0.82), "fog_density": 0.0025, "fog_sky_affect": 0.0, "fog_light_energy": 0.6,
		"adjustment_saturation": 1.08, "adjustment_contrast": 1.08}, {})
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = _sky_shader()
	env.sky.sky_material = sky_mat
	sun = DirectionalLight3D.new()
	# sole basso all'alba, dietro la mamma (vista dalla partenza): petali in controluce e ombre lunghe
	sun.global_transform = Transform3D(Basis.looking_at(Vector3(0.35, -0.42, 0.84), Vector3.UP), Vector3.ZERO)
	Forme.put(sun, {"light_color": Color(1.0, 0.8, 0.62), "light_energy": 1.35, "shadow_enabled": true, "directional_shadow_max_distance": 60.0,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "light_angular_distance": 0.8, "shadow_blur": 1.3, "shadow_bias": 0.05, "shadow_normal_bias": 1.0})
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.global_transform = Transform3D(Basis.looking_at(Vector3(-0.3, -0.6, -0.7), Vector3.UP), Vector3.ZERO)
	Forme.put(fill, {"light_color": Color(0.75, 0.7, 1.0), "light_energy": 0.35, "shadow_enabled": false, "light_specular": 0.2})
	add_child(fill)
	_shaders()
	_build_rosa()
	_build_nuvole_mare()
	_build_polline()
	_build_arredi()
	# la mamma
	mom = Corpo.new("mamma")
	mom.modello = "mamma"
	add_child(mom)
	mom.hand_slipper.visible = false     # la ciabatta (gia' sua) si vede solo quando la sta per tirare
	bpos = Vector3(0, 0, -4)
	byaw = 0.0
	mom.position = bpos
	mom.scale = Vector3.ONE * S_M
	mom.rag.set_mode("minaccia")
	# fase 3: il modello della mamma mostro (se l'hai fatto), nascosto fino alla trasformazione
	if UmanoVero.esiste("mamma_mostro"):
		mostro = Corpo.new("mamma")
		mostro.modello = "mamma_mostro"
		add_child(mostro)
		if mostro.hand_slipper != null:
			mostro.hand_slipper.visible = false
		mostro.scale = Vector3.ONE * S_M * S_FURIA
		mostro.visible = false
	_attrezzi()
	shout_label = Label3D.new()
	Forme.put(shout_label, {"font": load("res://assets/font/Poppins-Bold.ttf"), "font_size": 110, "pixel_size": 0.0045, "outline_size": 26,
		"modulate": Color(1.0, 0.35, 0.55), "outline_modulate": Color(0.15, 0.0, 0.05), "billboard": BaseMaterial3D.BILLBOARD_ENABLED,
		"no_depth_test": true, "width": 900.0, "autowrap_mode": TextServer.AUTOWRAP_WORD_SMART, "visible": false})
	add_child(shout_label)
	cam = make_camera(74.0, 1200.0)
	add_child(cam)
	_build_hand()
	_telefono_in_mano()
	front_light = OmniLight3D.new()
	Forme.put(front_light, {"light_color": Color(1.0, 0.85, 0.9), "light_energy": 0.6, "omni_range": 14.0, "omni_attenuation": 0.8, "shadow_enabled": false})
	add_child(front_light)
	ppos = Vector3(0, 0, 9)
	yaw = 0.0
	_place_camera(0.0)


func _build_hand() -> void:
	# la tua mano destra: palmo aperto verso di te, il telefono appoggiato nel palmo (schermo verso gli occhi),
	# come quando lo guardi. Le dita stanno dietro il telefono, il pollice di lato sul bordo.
	var skin := Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var hoodie := Forme.mat("felpa", "velluto", {"albedo_color": Color(0.42, 0.43, 0.46), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "normal_scale": 0.5})
	var rib := Forme.mat("felpa_polsino", "persiana", {"albedo_color": Color(1.1, 1.1, 1.15) * 0.4, "uv1_scale": Vector3(1, 6, 1)})
	var rig := Node3D.new()
	cam.add_child(rig)
	hand = Node3D.new()                 # Y = verso le dita, Z = fuori dal palmo
	rig.add_child(hand)
	var mi := MeshInstance3D.new()
	mi.mesh = Ragazza._mesh(GD.MANO_RILASSATA, false)
	mi.material_override = skin
	mi.position = -Ragazza.GRIP
	hand.add_child(mi)
	hand_slipper = Node3D.new()         # quello che tieni: davanti al palmo
	hand.add_child(hand_slipper)
	hand_slipper.position = Vector3(-0.004, 0.028, 0.026)
	fore = Forme.mi(rig, A.avambraccio(0.3, 0.049, 0.041, 0.9, 0.8), hoodie)
	cuff = Forme.mi(rig, Forme.cyl(0.042, 0.042, 0.04, 20), rib)
	_tel_mesh(hand_slipper, 1.0)
	_no_shadow(rig)


func _after_hud() -> void:
	hud.show_meter("RIMPROVERI", Color(1.0, 0.4, 0.6))
	hud.set_meter(0.0)
	# niente telefonata: via il riquadro della chiamata e l'ansia della mamma
	hud.card.visible = false
	hud.ansia_bar.get_parent().visible = false
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	mui = MammaUI.new()
	mui.size = Vector2(1280, 720)
	mui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mui.font = load("res://assets/font/Poppins-Bold.ttf")
	mui.tries = tries
	lay.add_child(mui)
	_aggiorna_ui()


func _on_start() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	land_t = 0.0
	bstate = "attesa"
	mui.crosshair = true
	mui.hint = tr("CLIC tira il telefono   ·   SPAZIO rotola   ·   SHIFT scatto")
	Forme.sfx(self, "campana_cielo.wav", -4.0)


func _cine_cfg(c) -> void:
	c.boss = mom
	c.nome = "LA MAMMA"
	c.titolo = "Boss finale. Di persona."
	c.battuta = "«Dove credevi di scappare? In Paradiso?»"
	c.colore = Color(1.0, 0.5, 0.72)
	c.suono = "mamma_arrabbiata_2.wav"
	c.suono_db = 0.0
	c.suono_pitch = 0.85
	c.on_roar = func() -> void:
		mom.hand_slipper.visible = true
		mom.rag.set_mode("minaccia")


func _fine_cutscene() -> void:
	if mom != null:
		mom.hand_slipper.visible = false
	super._fine_cutscene()


func _boss_intro() -> void:
	bstate = "intro"
	bt = 0.0
	mui.show_bar = true
	hud.say(tr("Mamma"), tr(M_INIZIO[rng.randi() % M_INIZIO.size()]), MOM_COL)
	Forme.sfx(self, "mamma_arrabbiata_1.wav", -2.0)


# ================================================================ comandi

func _level_key(k: int) -> void:
	if cine != null:
		return
	match k:
		KEY_SPACE:
			_roll()
		KEY_F:
			_throw()
		KEY_E:
			_usa()


func _throw() -> void:
	if throw_cd > 0.0 or land_t >= 0.0 or throw_pending:
		return
	if tenuto.is_empty() and tel.get("stato", "") != "mano":
		hud.notice(tr("Il telefono e' per terra: vai a riprenderlo!"))
		return
	throw_cd = 0.5
	throw_t = 0.0
	throw_pending = true
	Forme.sfx(self, "fruscio.wav", -8.0, 1.3)


func _release() -> void:
	throw_pending = false
	var dir := -cam.global_transform.basis.z
	var start := cam.global_position + cam.global_transform.basis.x * 0.25 - cam.global_transform.basis.y * 0.15 + dir * 0.5
	if not tenuto.is_empty():
		var o := tenuto
		tenuto = {}
		o["stato"] = "volo"
		o["pos"] = start
		var forza := 21.0 if o["tipo"] != "pallone" else 24.0
		o["vel"] = dir * forza + Vector3(0, 3.0, 0)
		o["spin"] = Vector3(rng.randf_range(5, 9), rng.randf_range(-4, 4), 0)
		(o["n"] as Node3D).visible = true
		(o["n"] as Node3D).global_position = start
		Forme.sfx(self, "lancio.wav", -3.0, 0.9)
		if o["tipo"] == "pollo":
			_squit(-1.0)
	else:
		tel["stato"] = "volo"
		tel["tv"] = 0.0
		tel["pos"] = start
		tel["vel"] = dir * 28.0 + Vector3(0, 2.2, 0)
		tel["spin"] = Vector3(rng.randf_range(12, 18), rng.randf_range(-6, 6), rng.randf_range(-3, 3))
		(tel["n"] as Node3D).visible = true
		(tel["n"] as Node3D).global_position = start
		Forme.sfx(self, "lancio.wav", -4.0, 1.2)
	_aggiorna_mano()


func _usa() -> void:
	if state != S.PLAY or land_t >= 0.0:
		return
	var it := _inter_vicino()
	if it.is_empty():
		return
	var ev: Dictionary = it["ev"]
	match String(it["kind"]):
		"apri":
			if it["stato"] == "chiuso":
				it["stato"] = "aperto"
				it["t"] = 0.0
				Forme.sfx(self, "porta.wav" if ev["tipo"] == "porta" else "cassetto.wav", -2.0)
		"accendi":
			if not bool(it["on"]):
				it["on"] = true
				var l: OmniLight3D = it["luce"]
				l.visible = true
				(it["paralume"] as StandardMaterial3D).emission_energy_multiplier = 2.5
				Forme.sfx(self, "tic.wav", 0.0)
				var tutte := true
				for x in ev["inter"]:
					if not bool(x["on"]):
						tutte = false
				if tutte:
					_evento_fatto(ev)
		"siedi":
			if mangia < 0.0:
				mangia = 0.0
				Forme.sfx(self, "sedia.wav", -3.0)


# ================================================================ gioco

func _update_level(delta: float, _diff: float) -> void:
	_update_player(delta)
	# la mamma e' grossa: non ci si passa attraverso
	var bd := Vector2(ppos.x - bpos.x, ppos.z - bpos.z)
	var rr := 0.75 * scala
	if bd.length() < rr and bd.length() > 0.001:
		bd = bd.normalized() * rr
		ppos.x = bpos.x + bd.x
		ppos.z = bpos.z + bd.y
	_update_boss(delta)
	_update_tel(delta)
	_update_cose(delta)
	_update_colpi(delta)
	_update_onde(delta)
	_update_eventi(delta)
	hud.set_meter(burn)
	mui.stamina = stamina
	mui.winded = winded
	if t_play > 16.0 and mui.hint != "":
		mui.hint = ""
	hud.set_stress(clampf((burn - 50.0) / 50.0, 0.0, 1.0))
	if burn >= 100.0:
		_finish(false, "Troppi rimproveri.\nSei in punizione. Per l'eternita'.\nSenza telefono.")


func _bordo(_delta: float) -> void:
	var flat := Vector2(ppos.x, ppos.z)
	if flat.length() > MB_R:
		flat = flat.normalized() * MB_R
		ppos.x = flat.x
		ppos.z = flat.y


func _hurt(amount: float, msg: String, from: Vector3 = Vector3.INF) -> void:
	if _invulnerable() or state != S.PLAY:
		return
	colpito = true
	burn += amount
	inv_t = 0.8
	shake = maxf(shake, 0.9)
	mui.flash = 1.0
	Forme.sfx(self, "ahia.wav", -4.0)
	Forme.sfx(self, "ciabattata.wav", -6.0, 0.8)
	Pad.vibra(0.7, 1.0, 0.35)
	hud.notice(tr(msg))
	mangia = -1.0
	if from != Vector3.INF:
		var away := (ppos - from)
		away.y = 0.0
		if away.length() > 0.01:
			push = away.normalized() * 8.0


# ------------------------------------------------------------ il telefono e le cose

func _telefono_in_mano() -> void:
	if tel.is_empty():
		var n := Node3D.new()
		add_child(n)
		_tel_mesh(n, 1.6)
		tel = {"n": n, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "stato": "mano", "glow": null}
	tel["stato"] = "mano"
	(tel["n"] as Node3D).visible = false
	if tel["glow"] != null:
		(tel["glow"] as Node3D).queue_free()
		tel["glow"] = null
	_aggiorna_mano()


func _aggiorna_mano() -> void:
	var in_mano: bool = tel.get("stato", "") == "mano"
	carry = 1 if (in_mano or not tenuto.is_empty()) else 0
	# in mano si vede la cosa che stai per tirare (o il telefono)
	for ch in hand_slipper.get_children():
		(ch as Node3D).visible = false
	if not tenuto.is_empty():
		var hn: Node3D = tenuto.get("mano_n")
		if hn != null:
			hn.visible = true
	elif in_mano and hand_slipper.get_child_count() > 0:
		(hand_slipper.get_child(0) as Node3D).visible = true
	_aggiorna_ui()


func _aggiorna_ui() -> void:
	if mui == null:
		return
	var st: String = tel.get("stato", "mano")
	mui.tel_ok = st == "mano"
	mui.tel_txt = tr("in mano") if st == "mano" else (tr("in volo...") if st == "volo" or st == "torna" else tr("per terra: riprendilo!"))
	mui.mano_txt = ""
	if not tenuto.is_empty():
		mui.mano_txt = tr({"scarpe": "SCARPE INFANGATE", "pallone": "PALLONE", "asciugamano": "ASCIUGAMANO BAGNATO", "pollo": "POLLO DI GOMMA"}.get(tenuto["tipo"], ""))
	mui.hp = hp / BOSS_HP
	mui.fase = phase
	mui.tries = tries


func _update_tel(delta: float) -> void:
	if tel.is_empty():
		return
	var n: Node3D = tel["n"]
	match String(tel["stato"]):
		"volo":
			var p0: Vector3 = tel["pos"]
			var v: Vector3 = tel["vel"]
			v.y -= 13.0 * delta
			var p1 := p0 + v * delta
			tel["vel"] = v
			tel["tv"] = float(tel.get("tv", 0.0)) + delta
			n.rotation += (tel["spin"] as Vector3) * delta
			var hit := _colpisce_mamma(p0, p1)
			if hit != "":
				_colpo_telefono(hit == "head", p1)
				_tel_torna(p1)
			elif p1.y <= 0.03 or float(tel["tv"]) > 1.3:
				Forme.sfx(self, "urto.wav", -10.0, 1.6)
				_tel_torna(Vector3(p1.x, maxf(p1.y, 0.03), p1.z))
			else:
				tel["pos"] = p1
				n.global_position = p1
		"torna":
			# rimbalza e ricade a caso vicino a te (entro un rotolo e mezzo): niente corse fino alla mamma
			tel["k"] = float(tel["k"]) + delta / 0.85
			var k := minf(1.0, float(tel["k"]))
			var a0: Vector3 = tel["da"]
			var b0: Vector3 = tel["a"]
			var p := a0.lerp(b0, k) + Vector3(0, 3.2 * 4.0 * k * (1.0 - k), 0)
			n.global_position = p
			n.rotation += (tel["spin"] as Vector3) * delta
			tel["pos"] = p
			if k >= 1.0:
				tel["pos"] = b0
				tel["stato"] = "terra"
				n.rotation = Vector3(0, n.rotation.y, 0)
				Forme.sfx(self, "urto.wav", -10.0, 1.6)
				tel["glow"] = _segnale(b0, Color(0.45, 0.7, 1.0), 0.18)
				_aggiorna_ui()
		"terra":
			var pp: Vector3 = tel["pos"]
			n.global_position = pp + Vector3(0, 0.04 + 0.03 * sin(t * 4.0), 0)
			n.rotation.y += delta * 1.2
			if Vector2(ppos.x - pp.x, ppos.z - pp.z).length() < PRESA_R:
				Forme.sfx(self, "ding.wav", -10.0, 1.2)
				_telefono_in_mano()


func _tel_torna(da: Vector3) -> void:
	# punto a caso intorno al figlio: tra 2 m e un rotolo e mezzo (~5 m), dentro l'arena
	var a := ppos
	for i in 12:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(2.2, 5.0)
		a = ppos + Vector3(cos(ang), 0, sin(ang)) * r
		if Vector2(a.x, a.z).length() < MB_R - 1.0:
			break
	var fl := Vector2(a.x, a.z)
	if fl.length() > MB_R - 1.0:
		fl = fl.normalized() * (MB_R - 1.0)
	tel["stato"] = "torna"
	tel["da"] = da
	tel["a"] = Vector3(fl.x, 0.03, fl.y)
	tel["k"] = 0.0
	tel["tv"] = 0.0


func _update_cose(delta: float) -> void:
	var keep: Array = []
	for o in cose:
		if not is_instance_valid(o["n"]):
			continue
		var n: Node3D = o["n"]
		var tieni := true
		match String(o["stato"]):
			"terra":
				var pp: Vector3 = o["pos"]
				n.rotation.y += delta * 0.6
				if o["tipo"] == "scarpe" and Vector2(ppos.x - pp.x, ppos.z - pp.z).length() < PRESA_R and state == S.PLAY:
					# le scarpe non si tirano: te le metti
					infangato = true
					Forme.sfx(self, "splat.wav", -4.0, 0.8)
					hud.notice(tr("Scarpe infangate ai piedi: ora cammina sul TAPPETO!"))
					tieni = false
					_via(o)
					continue
				if tenuto.is_empty() and Vector2(ppos.x - pp.x, ppos.z - pp.z).length() < PRESA_R and state == S.PLAY:
					tenuto = o
					o["stato"] = "mano"
					n.visible = false
					if is_instance_valid(o["beam"]):
						(o["beam"] as Node3D).visible = false
					Forme.sfx(self, "fruscio.wav", -2.0, 1.2)
					if o["tipo"] == "pollo":
						Forme.sfx(self, "coro.ogg", -6.0)
						_squit(0.0)
						hud.notice(tr("POLLO DI GOMMA! Un colpo solo: mira bene!"))
					_aggiorna_mano()
			"volo":
				var p0: Vector3 = o["pos"]
				var v: Vector3 = o["vel"]
				v.y -= 13.0 * delta
				var p1 := p0 + v * delta
				o["vel"] = v
				n.rotation += (o["spin"] as Vector3) * delta
				var ev = o["ev"]
				if o["tipo"] == "pollo":
					var hit := _colpisce_mamma(p0, p1)
					if hit != "":
						_colpo_pollo(p1)
						tieni = false
						_via(o)
						continue
				elif o["tipo"] == "pallone" and ev != null and not bool(ev["fatto"]):
					var vc: Vector3 = ev["bersaglio"]["c"]
					if _seg_dist(p0, p1, vc) < 0.6:
						_rompi_vaso(ev)
						_evento_fatto(ev)
						o["vel"] = Vector3(-v.x * 0.3, 2.0, -v.z * 0.3)
				# contro la mamma rimbalzano e basta
				if o["tipo"] != "pollo" and _colpisce_mamma(p0, p1) != "":
					o["vel"] = Vector3(-v.x * 0.25, 2.5, -v.z * 0.25)
					p1 = p0
					Forme.sfx(self, "urto.wav", -8.0)
				if p1.y <= float(o.get("y0", 0.12)):
					p1.y = float(o.get("y0", 0.12))
					if Vector2(p1.x, p1.z).length() > MB_R + 0.5:
						var fl := Vector2(p1.x, p1.z).normalized() * (MB_R - 0.6)
						p1 = Vector3(fl.x, p1.y, fl.y)
					if o["tipo"] == "pollo":
						# un colpo solo: se manca, torna in cielo
						_scintille(p1, Color(1.0, 0.85, 0.3), 1.2)
						hud.notice(tr("Mancato! Il pollo di gomma e' tornato in cielo."))
						_squit(-6.0)
						Forme.sfx(self, "trombone_triste.wav", -10.0, 1.4)
						pollo_on = false
						pollo_cd = 40.0
						tieni = false
						_via(o)
						continue
					if ev == null:
						# la cosa non serve piu' (la mamma ha gia' rimesso a posto): sparisce
						_polvere(p1, 0.6)
						tieni = false
						_via(o)
						continue
					o["stato"] = "terra"
					n.rotation = Vector3(0, n.rotation.y, 0)
					Forme.sfx(self, "splat.wav" if o["tipo"] != "pallone" else "urto.wav", -6.0)
					# atterrata sul bersaglio?
					if ev != null and not bool(ev["fatto"]) and o["tipo"] != "pallone":
						if _sul_bersaglio(ev, p1):
							_evento_fatto(ev)
							if o["tipo"] == "scarpe":
								_impronte(ev)
					if is_instance_valid(o["beam"]):
						(o["beam"] as Node3D).visible = true
						(o["beam"] as Node3D).global_position = p1
				o["pos"] = p1
				n.global_position = p1
			"mano":
				pass
		if tieni:
			keep.append(o)
	cose = keep


func _via(o: Dictionary) -> void:
	for k in ["n", "mano_n", "beam"]:
		if is_instance_valid(o.get(k)):
			(o[k] as Node3D).queue_free()


func _colpisce_mamma(a: Vector3, b: Vector3) -> String:
	if mom == null or bstate == "morto" or bstate == "attesa":
		return ""
	var corpo: Node3D = _corpo()
	var hc: Vector3 = (corpo.get("rag").get("head") as Node3D).global_position
	if _seg_dist(a, b, hc) < 0.28 * scala:
		return "head"
	var base := Vector3(bpos.x, 0.35 * scala, bpos.z)
	var top := Vector3(bpos.x, 1.35 * scala, bpos.z)
	for i in 6:
		var c := base.lerp(top, float(i) / 5.0)
		if _seg_dist(a, b, c) < 0.33 * scala:
			return "body"
	return ""


func _colpo_telefono(head: bool, at: Vector3) -> void:
	if state != S.PLAY or bstate == "morto":
		return
	var dmg := (DMG_TEL_TESTA if head else DMG_TEL) * stun_mul
	_danno(dmg)
	Forme.sfx(self, "urto.wav", 0.0, 1.3)
	Forme.sfx(self, "vetro.wav", -12.0, 1.6)
	_scintille(at, Color(0.6, 0.8, 1.0), 0.5)
	mui.pop_txt = tr("TELEFONATA IN TESTA!") if head else tr("TELEFONATA!")
	mui.pop_t = 1.0
	if rng.randf() < 0.25 and taunt_t <= 0.0:
		taunt_t = 9.0
		hud.say(tr("Mamma"), tr(M_TELEFONO[rng.randi() % M_TELEFONO.size()]), MOM_COL)


func _colpo_pollo(at: Vector3) -> void:
	pollo_on = false
	pollo_cd = 55.0
	Obiettivi.sblocca("ACH_POLLO")
	_danno(DMG_POLLO)
	_scintille(at, Color(1.0, 0.85, 0.3), 3.0)
	_squit(3.0)
	get_tree().create_timer(0.18).timeout.connect(_squit.bind(1.0))
	get_tree().create_timer(0.4).timeout.connect(_squit.bind(-2.0))
	Forme.sfx(self, "coro.ogg", -2.0)
	Forme.sfx(self, "tuono.wav", -6.0, 1.4)
	shake = 1.0
	mui.pop_txt = tr("POLLATA LEGGENDARIA!!!")
	mui.pop_t = 1.6
	hud.say(tr("Mamma"), tr(M_POLLO), MOM_COL)
	if bstate in ["cammina", "intro"] or bstate.begins_with("lancio"):
		_set_b("sbotta")


func _danno(d: float) -> void:
	hp = maxf(0.0, hp - d)
	_aggiorna_ui()
	if mom != null and bstate in ["cammina", "intro"]:
		mom.rag.set_mode("colpito")
		mom.rag.mode_t = 0.0
	if phase == 1 and hp <= BOSS_HP * 0.66:
		_fase2()
	elif phase == 2 and hp <= BOSS_HP * 0.33:
		_set_b("trasforma")
	if hp <= 0.0 and bstate != "morto":
		_mamma_vinta()


# ------------------------------------------------------------ le cose che fanno impazzire le mamme

func _update_eventi(delta: float) -> void:
	if bstate in ["attesa", "intro", "trasforma", "morto"]:
		return
	if eventi.size() < (1 if phase == 1 else 2):
		ev_cd -= delta
		if ev_cd <= 0.0:
			if ev_mazzo.is_empty():
				ev_mazzo = EVENTI.keys()
				ev_mazzo.shuffle()
			_spawn_evento(String(ev_mazzo.pop_back()))
			ev_cd = rng.randf_range(12.0, 17.0)
	if not pollo_on:
		pollo_cd -= delta
		if pollo_cd <= 0.0:
			_spawn_pollo()
	var vicino := _inter_vicino()
	mui.usa_txt = ""
	if not vicino.is_empty():
		match String(vicino["kind"]):
			"apri":
				if vicino["stato"] == "chiuso":
					mui.usa_txt = tr("E  apri il frigo") if vicino["ev"]["tipo"] == "frigo" else tr("E  apri la porta")
			"accendi":
				mui.usa_txt = tr("E  accendi la lampada")
			"siedi":
				if mangia < 0.0:
					mui.usa_txt = tr("E  siediti e mangia i biscotti")
	var obs: Array = []
	var keep: Array = []
	for ev in eventi:
		ev["t"] = float(ev["t"]) + delta
		var tipo: String = ev["tipo"]
		if not bool(ev["fatto"]):
			# frigo e porta: restano aperti per un po' (la mamma corre a chiuderli)
			for it in ev["inter"]:
				if it["kind"] == "apri":
					var aperto: bool = it["stato"] == "aperto"
					it["ang"] = lerpf(float(it["ang"]), 1.0 if aperto else 0.0, minf(1.0, delta * 5.0))
					(it["anta"] as Node3D).rotation.y = -float(it["ang"]) * 1.7
					if it.has("fx"):
						(it["fx"] as CPUParticles3D).emitting = aperto
					if aperto:
						it["t"] = float(it["t"]) + delta
						if float(it["t"]) >= APRI_T:
							_evento_fatto(ev)
			if tipo == "scarpe" and infangato and _sul_bersaglio(ev, ppos) and Vector2(pvel.x, pvel.z).length() > 1.0:
				ev["passi"] = float(ev.get("passi", 0.0)) + delta
				ev["orma_t"] = float(ev.get("orma_t", 0.0)) - delta
				if float(ev["orma_t"]) <= 0.0:
					ev["orma_t"] = 0.28
					_orma(ev, ppos)
				if float(ev["passi"]) >= 2.5:
					infangato = false
					_evento_fatto(ev)
			if tipo == "bucato":
				var st5: Dictionary = ev["inter"][0]
				var sp5: Vector3 = st5["pos"]
				var urto := Vector2(ppos.x - sp5.x, ppos.z - sp5.z).length() < 1.3
				if tel.get("stato", "") == "volo" and (tel["pos"] as Vector3).distance_to(sp5 + Vector3(0, 0.9, 0)) < 1.3:
					urto = true
				if urto:
					var sn: Node3D = st5["n"]
					var tw5 := create_tween()
					var asse := (sn.global_position - ppos)
					tw5.tween_property(sn, "rotation:x", -1.45 if asse.dot(sn.global_transform.basis.z) < 0.0 else 1.45, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					_polvere(sp5, 1.6)
					Forme.sfx(self, "sedia.wav", 0.0, 0.8)
					_evento_fatto(ev)
			if tipo == "briciole" and mangia >= 0.0:
				var it2: Dictionary = ev["inter"][0]
				var pp: Vector3 = it2["pos"]
				if Vector2(ppos.x - pp.x, ppos.z - pp.z).length() > USA_R + 0.4 or not Input.is_key_pressed(KEY_E):
					if mangia > 0.2:
						hud.notice(tr("Ti sei alzato: le briciole non bastano!"))
					mangia = -1.0
				else:
					mangia += delta
					(it2["fx"] as CPUParticles3D).emitting = true
					if mangia >= 3.0:
						mangia = -1.0
						_evento_fatto(ev)
			if tipo == "briciole" and mangia < 0.0 and ev["inter"].size() > 0:
				(ev["inter"][0]["fx"] as CPUParticles3D).emitting = false
			var frac := 1.0 - float(ev["t"]) / EV_DURATA
			var testo := tr(EVENTI[tipo][1])
			if tipo == "briciole" and mangia >= 0.0:
				testo = tr("Mangia...") + " %d%%" % int(mangia / 3.0 * 100.0)
			if tipo == "scarpe" and infangato:
				testo = tr("Cammina sul tappeto!") + " %d%%" % int(float(ev.get("passi", 0.0)) / 2.5 * 100.0)
			for it3 in ev["inter"]:
				if it3["kind"] == "apri" and it3["stato"] == "aperto":
					testo = tr("Lascialo aperto!") + " %d%%" % int(float(it3["t"]) / APRI_T * 100.0)
			obs.append([tr(EVENTI[tipo][0]), testo, frac])
			if float(ev["t"]) >= EV_DURATA:
				hud.notice(tr("Troppo tardi: la mamma ha rimesso a posto."))
				_togli_evento(ev)
				continue
		else:
			ev["dopo"] = float(ev.get("dopo", 0.0)) + delta
			if float(ev["dopo"]) > 4.0:
				_togli_evento(ev)
				continue
		keep.append(ev)
	eventi = keep
	mui.obiettivi = obs


func _inter_vicino() -> Dictionary:
	var best := {}
	var bd := USA_R
	for ev in eventi:
		if bool(ev["fatto"]):
			continue
		for it in ev["inter"]:
			var pp: Vector3 = it["pos"]
			var d := Vector2(ppos.x - pp.x, ppos.z - pp.z).length()
			if d < bd:
				bd = d
				best = it
	return best


func _posto_libero(min_d: float, evita: Array) -> Vector3:
	var best := Vector3(0, 0, 8)
	var best_s := -1.0
	for k in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(5.5, MB_R - 2.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var s := minf(p.distance_to(Vector3(bpos.x, 0, bpos.z)) / 6.0, 1.5) + minf(p.distance_to(Vector3(ppos.x, 0, ppos.z)) / 4.0, 1.0)
		for e in evita:
			s = minf(s, (p.distance_to(e) - min_d) * 0.5 + 1.0)
		for ev in eventi:
			for nd in ev["posti"]:
				s = minf(s, (p.distance_to(nd) - 3.5) * 0.5 + 1.0)
		if s > best_s:
			best_s = s
			best = p
	return best


func _spawn_evento(tipo: String) -> void:
	var root := Node3D.new()
	add_child(root)
	var ev := {"tipo": tipo, "t": 0.0, "fatto": false, "root": root, "inter": [], "posti": [], "bersaglio": {}}
	var p := _posto_libero(0.0, [])
	ev["posti"].append(p)
	match tipo:
		"scarpe", "pallone", "asciugamano":
			var q := _posto_libero(7.5, [p])
			ev["posti"].append(q)
			var cosa := Node3D.new()
			add_child(cosa)
			var mano := Node3D.new()
			hand_slipper.add_child(mano)
			mano.visible = false
			var y0 := 0.12
			if tipo == "scarpe":
				_scarpe(cosa, 1.0)
				_scarpe(mano, 0.35)
				mano.position = Vector3(0, -0.01, 0.03)
				mano.rotation = Vector3(PI * 0.5, 0, 0)
				y0 = 0.02
			elif tipo == "pallone":
				_pallone(cosa, 1.0)
				_pallone(mano, 0.5)
				mano.position = Vector3(0, 0.0, 0.09)
				y0 = 0.22
			else:
				_asciugamano(cosa, 1.0)
				_asciugamano(mano, 0.35)
				mano.position = Vector3(0, 0.0, 0.0)
				mano.rotation = Vector3(PI * 0.5, 0, 0)
				y0 = 0.04
			cosa.global_position = p + Vector3(0, y0, 0)
			var beam := _raggio(p, Color(1.0, 0.85, 0.35))
			cose.append({"n": cosa, "pos": p + Vector3(0, y0, 0), "vel": Vector3.ZERO, "spin": Vector3.ZERO, "stato": "terra", "tipo": tipo, "ev": ev, "beam": beam, "mano_n": mano, "y0": y0})
			ev["cosa"] = cose[cose.size() - 1]
			var yaw_b := atan2(q.x - p.x, q.z - p.z)
			var b := Node3D.new()
			root.add_child(b)
			b.global_position = q
			b.rotation.y = yaw_b
			if tipo == "scarpe":
				_tappeto(b)
				ev["bersaglio"] = {"c": q, "yaw": yaw_b, "hx": 1.7, "hz": 1.15}
			elif tipo == "pallone":
				_tavolo_vaso(b, ev)
				ev["bersaglio"] = {"c": q + Vector3(0, 1.18, 0)}
			else:
				_letto(b)
				ev["bersaglio"] = {"c": q, "yaw": yaw_b, "hx": 1.1, "hz": 1.25}
			_raggio(q, Color(0.4, 1.0, 0.55), root)
		"bucato":
			var b5 := Node3D.new()
			root.add_child(b5)
			b5.global_position = p
			b5.rotation.y = rng.randf() * TAU
			var it5 := {"kind": "stendino", "pos": p, "ev": ev, "n": b5}
			_stendino(b5)
			ev["inter"].append(it5)
			_raggio(p, Color(1.0, 0.85, 0.35), root)
		"frigo", "porta":
			var b2 := Node3D.new()
			root.add_child(b2)
			b2.global_position = p
			b2.rotation.y = atan2(-p.x, -p.z)       # girato verso il centro
			var it := {"kind": "apri", "stato": "chiuso", "t": 0.0, "ang": 0.0, "pos": p, "ev": ev}
			if tipo == "frigo":
				_frigo(b2, it)
			else:
				_porta(b2, it)
			ev["inter"].append(it)
			_raggio(p, Color(1.0, 0.85, 0.35), root)
		"luci":
			var pts := [p]
			pts.append(_posto_libero(6.0, pts))
			pts.append(_posto_libero(6.0, pts))
			for lp in pts:
				ev["posti"].append(lp)
				var b3 := Node3D.new()
				root.add_child(b3)
				b3.global_position = lp
				var it2 := {"kind": "accendi", "on": false, "pos": lp, "ev": ev}
				_lampada(b3, it2)
				ev["inter"].append(it2)
				_raggio(lp, Color(1.0, 0.85, 0.35), root)
		"briciole":
			var b4 := Node3D.new()
			root.add_child(b4)
			b4.global_position = p
			b4.rotation.y = atan2(-p.x, -p.z)
			var it3 := {"kind": "siedi", "pos": p, "ev": ev}
			_divano(b4, it3)
			ev["inter"].append(it3)
			_raggio(p, Color(1.0, 0.85, 0.35), root)
	# compare con un lampo dorato
	root.scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for pp in ev["posti"]:
		_scintille(pp + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.4), 1.3)
	Forme.sfx(self, "campana_cielo.wav", -6.0, 1.2)
	hud.notice(tr("E' COMPARSO: ") + tr(EVENTI[tipo][0]))
	eventi.append(ev)


func _togli_evento(ev: Dictionary) -> void:
	if ev["tipo"] == "scarpe":
		infangato = false
	var root: Node3D = ev["root"]
	if ev.has("cosa"):
		var o: Dictionary = ev["cosa"]
		if o["stato"] != "mano":
			if is_instance_valid(o["n"]):
				(o["n"] as Node3D).queue_free()
			if is_instance_valid(o.get("mano_n")):
				(o["mano_n"] as Node3D).queue_free()
			cose.erase(o)
		else:
			o["ev"] = null       # ce l'hai in mano: resta, ma non serve piu'
		if is_instance_valid(o["beam"]):
			(o["beam"] as Node3D).queue_free()
	var tw := create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
	for it in ev["inter"]:
		if it == va_inter:
			va_inter = {}


func _sul_bersaglio(ev: Dictionary, p: Vector3) -> bool:
	var b: Dictionary = ev["bersaglio"]
	if b.is_empty() or not b.has("hx"):
		return false
	var c: Vector3 = b["c"]
	var d := Basis(Vector3.UP, -float(b["yaw"])) * (p - c)
	return absf(d.x) <= float(b["hx"]) + 0.25 and absf(d.z) <= float(b["hz"]) + 0.25


func _evento_fatto(ev: Dictionary) -> void:
	if bool(ev["fatto"]) or state != S.PLAY:
		return
	ev["fatto"] = true
	fatti += 1
	var tipo: String = ev["tipo"]
	# la mamma sbotta: urla, resta ferma (danno doppio)
	hud.say(tr("Mamma"), tr(EVENTI[tipo][2]), MOM_COL)
	_urla_3d(tr(EVENTI[tipo][2]))
	Forme.sfx(self, "mamma_arrabbiata_%d.wav" % (1 + rng.randi() % 3), 0.0)
	Forme.sfx(self, "giusto.wav", -6.0)
	mui.pop_txt = tr("ODDIO! ") + "-10%"
	mui.pop_t = 1.4
	shake = maxf(shake, 0.5)
	if tipo == "frigo" or tipo == "porta":
		for it in ev["inter"]:
			(it["anta"] as Node3D).rotation.y = -1.7
			it["stato"] = "fatto"
	if tipo == "asciugamano" and ev.has("cosa"):
		var o: Dictionary = ev["cosa"]
		if is_instance_valid(o["n"]):
			_scintille((o["n"] as Node3D).global_position, Color(0.6, 0.8, 1.0), 0.8)
	if bstate in ["cammina", "va", "lancio", "ventaglio", "urlo", "frighi", "masso", "pugno", "boomerang", "raffica", "pentola", "aspira"]:
		_set_b("sbotta")
	if va_inter != {} and va_inter.get("ev") == ev:
		va_inter = {}
	_danno(DMG_EVENTO)


func _spawn_pollo() -> void:
	pollo_on = true
	var p := _posto_libero(0.0, [])
	var n := Node3D.new()
	add_child(n)
	_pollo(n, 1.0, true)
	n.global_position = p + Vector3(0, 0.12, 0)
	var mano := Node3D.new()
	hand_slipper.add_child(mano)
	mano.visible = false
	_pollo(mano, 0.3)
	# stretto per la pancia nel palmo, collo e testa che escono sopra la mano, la faccia verso di te
	mano.transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.004, 0.035, 0.045))
	var beam := _raggio(p, Color(1.0, 0.78, 0.2), null, 2.2)
	cose.append({"n": n, "pos": p + Vector3(0, 0.12, 0), "vel": Vector3.ZERO, "spin": Vector3.ZERO, "stato": "terra", "tipo": "pollo", "ev": null, "beam": beam, "mano_n": mano, "y0": 0.12})
	_scintille(p + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.3), 2.0)
	Forme.sfx(self, "coro.ogg", -4.0)
	hud.notice(tr("E' COMPARSO IL POLLO DI GOMMA LEGGENDARIO!"))
	_squit(0.0)


# ------------------------------------------------------------ la mamma

func _set_b(s: String) -> void:
	if bstate == "aspira" and s != "aspira":
		_spegni_aspira()
	if bstate == "scopa":
		_nascondi_striscia()
	bstate = s
	if scopa_n != null:
		scopa_n.visible = s == "scopa"
	if aspira_n != null:
		aspira_n.visible = s == "aspira"
	bt = 0.0
	lanciata = false
	stun_mul = 1.0
	mui.sbotta = false
	var corpo: Node3D = _corpo()
	match s:
		"cammina":
			corpo.get("rag").set_mode("corsa")
		"lancio", "ventaglio", "boomerang", "raffica", "pentola":
			corpo.get("rag").set_mode("lancia")
		"scopa", "aspira":
			corpo.get("rag").set_mode("spazza")
		"urlo", "sbotta":
			corpo.get("rag").set_mode("urla")
		"frighi", "pugno", "masso", "trasforma":
			corpo.get("rag").set_mode("minaccia")
		"fiatone":
			corpo.get("rag").set_mode("fiatone")
			Forme.sfx(self, "fiatone.ogg", -2.0, 0.8)
		"carica", "va":
			corpo.get("rag").set_mode("corsa")
	if s == "sbotta" or s == "fiatone":
		stun_mul = 2.0
		mui.sbotta = true


func _corpo() -> Node3D:
	return mostro if mostro != null and mostro.visible else mom


func _vel() -> float:
	return [2.4, 3.3, 1.7][phase - 1]


func _update_boss(delta: float) -> void:
	if mom == null:
		return
	bt += delta
	taunt_t = maxf(0.0, taunt_t - delta)
	var corpo := _corpo()
	var to_p := Vector3(ppos.x - bpos.x, 0, ppos.z - bpos.z)
	var dist := to_p.length()
	var look := to_p
	var spd := 0.0
	var mv := to_p.normalized() if dist > 0.01 else Vector3.FORWARD
	match bstate:
		"attesa":
			pass
		"intro":
			if bt > 3.0:
				_set_b("cammina")
				bcool = 1.5
		"cammina":
			bcool -= delta
			var want := 7.0 if phase < 3 else 3.5
			if dist > want:
				spd = _vel()
			elif dist < want - 2.5:
				spd = -_vel() * 0.5
			# frigo o porta aperti: va a chiuderli
			for ev in eventi:
				for it in ev["inter"]:
					# se ne accorge dopo un attimo (prima deve finire di brontolare)
					if it["kind"] == "apri" and it["stato"] == "aperto" and phase < 3 and float(it["t"]) >= 1.3:
						va_inter = it
			if not va_inter.is_empty():
				_set_b("va")
				hud.say(tr("Mamma"), tr("CHI HA APERTO?! Chiudi subito!"), MOM_COL)
			elif bcool <= 0.0:
				_scegli_attacco(dist)
		"va":
			if va_inter.is_empty() or va_inter.get("stato") != "aperto":
				va_inter = {}
				_set_b("cammina")
			else:
				var vp: Vector3 = va_inter["pos"]
				var tv := Vector3(vp.x - bpos.x, 0, vp.z - bpos.z)
				look = tv
				mv = tv.normalized()
				spd = _vel() * 0.9
				if tv.length() < 1.9:
					va_inter["stato"] = "chiuso"
					va_inter["t"] = 0.0
					Forme.sfx(self, "porta.wav", 0.0, 0.8)
					hud.say(tr("Mamma"), tr(M_CHIUDE[rng.randi() % M_CHIUDE.size()]), MOM_COL)
					va_inter = {}
					_set_b("cammina")
					bcool = 1.0
		"lancio", "ventaglio":
			if bt < 0.3:
				mira = ppos + pvel * clampf(dist / 22.0, 0.1, 0.8)
			look = Vector3(mira.x - bpos.x, 0, mira.z - bpos.z)
			corpo.set("hand_slipper", corpo.get("hand_slipper"))
			if corpo.get("hand_slipper") != null:
				(corpo.get("hand_slipper") as Node3D).visible = not lanciata
			if not lanciata and bt >= 0.47:
				lanciata = true
				if bstate == "lancio":
					_lancia_ciabatta(mira)
				else:
					for k in [-1, 0, 1]:
						var dd := Vector3(mira.x - bpos.x, 0, mira.z - bpos.z)
						_lancia_ciabatta(bpos + dd.rotated(Vector3.UP, float(k) * 0.26))
			if bt >= 0.85:
				_set_b("cammina")
				bcool = _pausa()
		"boomerang":
			# la ciabatta boomerang: fa il giro e torna da lei (passa due volte!)
			look = to_p
			if corpo.get("hand_slipper") != null:
				(corpo.get("hand_slipper") as Node3D).visible = not lanciata
			if not lanciata and bt >= 0.47:
				lanciata = true
				_lancia_boomerang(ppos + pvel * 0.5, 1.0 if rng.randf() < 0.5 else -1.0)
				if phase >= 2:
					_lancia_boomerang(ppos + pvel * 0.5, -1.0, 0.55)
			if bt >= 0.85:
				_set_b("cammina")
				bcool = _pausa()
		"scopa":
			# passa la scopa di corsa: prima segna a terra dove passera', poi scatta e ti investe
			if bt < 1.0:
				if bt - delta < 0.01:
					hud.say(tr("Mamma"), tr(["Spostati che passo la scopa!", "Via di li', sto pulendo!"][rng.randi() % 2]), MOM_COL)
					Forme.sfx(self, "mamma_arrabbiata_3.wav", -3.0, 1.1)
				carica_dir = to_p.normalized() if dist > 0.1 else carica_dir
				look = carica_dir
				var lung := clampf(dist + 6.0, 10.0, 22.0)
				carica_fatta = lung
				_mostra_striscia(bpos, carica_dir, lung, bt / 1.0)
			elif bt < 1.0 + carica_fatta / 15.0:
				look = carica_dir
				mv = carica_dir
				spd = 15.0
				gira_snd -= delta
				if gira_snd <= 0.0:
					gira_snd = 0.12
					Forme.sfx(self, "fruscio.wav", -4.0, rng.randf_range(0.6, 0.8))
					_polvere(bpos + carica_dir * 1.4 * scala, 0.8)
				# investito se sei nella striscia, davanti alla scopa
				var rel := Vector3(ppos.x - bpos.x, 0, ppos.z - bpos.z)
				var avanti := rel.dot(carica_dir)
				var lato := absf(rel.dot(Vector3(-carica_dir.z, 0, carica_dir.x)))
				if hit_gira <= 0.0 and lato < 1.6 and avanti > -0.5 and avanti < 1.6 * scala:
					hit_gira = 1.0
					_hurt(16.0, "SPAZZATO VIA!", bpos)
					shake = maxf(shake, 0.6)
				var dopo2 := bpos + carica_dir * spd * delta
				if Vector2(dopo2.x, dopo2.z).length() > MB_R - 1.2:
					spd = 0.0
					bt = 99.0
			else:
				_nascondi_striscia()
				if bt >= 99.0 or bt >= 1.0 + carica_fatta / 15.0 + 0.5:
					_set_b("cammina")
					bcool = _pausa()
		"aspira":
			# l'aspirapolvere: ti risucchia verso di lei; se arrivi vicino, bastonata col tubo
			look = to_p
			if bt - delta < 0.01:
				hud.say(tr("Mamma"), tr("Fermo li' che passo l'aspirapolvere!"), MOM_COL)
			if bt >= 0.8 and bt < 4.0:
				if aspira_snd == null:
					aspira_snd = AudioStreamPlayer.new()
					aspira_snd.stream = Forme.audio("aspiratore.ogg")
					aspira_snd.volume_db = -2.0
					add_child(aspira_snd)
					aspira_snd.play()
					aspira_fx.emitting = true
				var verso := Vector3(bpos.x - ppos.x, 0, bpos.z - ppos.z)
				if verso.length() > 0.1:
					ppos += verso.normalized() * (3.0 if phase == 1 else 3.8) * delta
				shake = maxf(shake, 0.12)
				if dist < 0.95 * scala:
					_hurt(14.0, "TUBATA DELL'ASPIRAPOLVERE!", bpos)
					var via := -verso.normalized() * 3.0
					ppos += via
					bt = 4.0
			if bt >= 4.0:
				_spegni_aspira()
				if bt >= 4.4:
					_set_b("cammina")
					bcool = _pausa()
		"pentola":
			# appoggia vicino a te la pentola a pressione: fischia sempre piu' forte, poi scoppia
			look = to_p
			if bt - delta < 0.01:
				hud.say(tr("Mamma"), tr(["Ho messo su il ragu'. Non toccare!", "Occhio alla pentola, che fischia!"][rng.randi() % 2]), MOM_COL)
			if not lanciata and bt >= 0.47:
				lanciata = true
				var np := 1 if phase == 2 else 2
				for k3 in np:
					var off3 := Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)) if k3 == 0 else Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
					_lancia_pentola(ppos + pvel * 0.6 + off3)
			if bt >= 1.1:
				_set_b("cammina")
				bcool = _pausa()
		"raffica":
			# tre ciabatte dritte, una dopo l'altra
			look = to_p
			if corpo.get("hand_slipper") != null:
				(corpo.get("hand_slipper") as Node3D).visible = int(bt / 0.22) < 5
			for k2 in 3:
				var tk := 0.47 + float(k2) * 0.22
				if bt >= tk and bt - delta < tk:
					_lancia_ciabatta(ppos + pvel * 0.25 * float(k2), true)
			if bt >= 1.3:
				_set_b("cammina")
				bcool = _pausa()
		"urlo":
			if bt >= 0.7 and not lanciata:
				lanciata = true
				var u: String = URLI[rng.randi() % URLI.size()]
				_urla_3d(tr(u))
				_onda(bpos, 9.0, 22.0, 10.0, 1.3, Color(1.0, 0.45, 0.7), u)
				Forme.sfx(self, "mamma_arrabbiata_%d.wav" % (1 + rng.randi() % 3), 0.0, 0.9)
				shake = maxf(shake, 0.3)
			if phase >= 2 and bt >= 1.35 and bt - delta < 1.35:
				_onda(bpos, 10.0, 22.0, 10.0, 1.3, Color(1.0, 0.45, 0.7), "")
			if bt >= 1.9:
				_set_b("cammina")
				bcool = _pausa()
		"frighi":
			if bt - delta < 0.01:
				hud.say(tr("Mamma"), tr(["Il frigo nuovo! Anzi, TRE!", "Ti piace il frigo? PRENDI!"][rng.randi() % 2]), MOM_COL)
			if not lanciata and bt >= 0.25:
				lanciata = true
				var n := 3 if phase == 2 else 4
				for k in n:
					var off := Vector3.ZERO if k == 0 else Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(-3.5, 3.5))
					_mestolo(ppos + pvel * 0.6 + off, 1.1 + float(k) * 0.35)
			if bt >= 1.3:
				_set_b("cammina")
				bcool = _pausa()
		"sbotta":
			look = to_p
			if bt >= 2.6:
				_set_b("cammina")
				bcool = 0.8
		"trasforma":
			_trasforma(delta)
		"pugno":
			if bt < 1.1:
				corpo.get("rag").set_mode("minaccia")
			elif not lanciata:
				lanciata = true
				corpo.get("rag").set_mode("urla")
				_onda(bpos, 12.0, 24.0, 26.0, 1.0, Color(1.0, 0.25, 0.15), "")
				_onda(bpos, 7.0, 4.5, 34.0, 2.5, Color(1.0, 0.4, 0.2), "")
				_polvere(bpos, 4.0)
				Forme.sfx(self, "tuono.wav", 0.0, 0.6)
				shake = 1.0
				Pad.vibra(0.8, 1.0, 0.5)
			if bt >= 2.1:
				_set_b("cammina")
				bcool = _pausa()
		"carica":
			if bt < 1.15:
				carica_dir = to_p.normalized() if dist > 0.1 else carica_dir
				look = carica_dir
				_mostra_striscia(bpos, carica_dir, 20.0, bt / 1.15)
			else:
				_nascondi_striscia()
				look = carica_dir
				mv = carica_dir
				spd = 14.0
				carica_fatta += 14.0 * delta
				if dist < 1.0 * scala:
					_hurt(32.0, "Travolto dalla mamma furiosa!", bpos)
				var dopo := bpos + carica_dir * spd * delta
				if carica_fatta >= 20.0 or Vector2(dopo.x, dopo.z).length() > MB_R - 1.2:
					spd = 0.0
					_polvere(bpos, 2.5)
					Forme.sfx(self, "urto.wav", 0.0, 0.6)
					shake = 0.8
					hud.say(tr("Mamma"), tr("Fiuu... aspetta... un attimo... la pressione..."), FURIA_COL)
					_set_b("fiatone")
		"fiatone":
			if bt >= 3.6:
				_set_b("cammina")
				bcool = 1.2
		"masso":
			if not lanciata and bt >= 0.9:
				lanciata = true
				_lancia_masso(ppos + pvel * 0.9)
			if bt >= 1.6:
				_set_b("cammina")
				bcool = _pausa()
		"morto":
			_morte_mamma(delta)
	hit_gira = maxf(0.0, hit_gira - delta)
	bpos.y = 0.0
	bspd = lerpf(bspd, spd, minf(1.0, delta * 6.0))
	if bstate == "carica" or bstate == "scopa":
		bspd = spd
	bpos += mv * bspd * delta
	var fl := Vector2(bpos.x, bpos.z)
	if fl.length() > MB_R - 1.0:
		fl = fl.normalized() * (MB_R - 1.0)
		bpos = Vector3(fl.x, bpos.y, fl.y)
	if look.length() > 0.05 and bstate != "morto":
		byaw = lerp_angle(byaw, atan2(look.x, look.z), minf(1.0, delta * (9.0 if bstate == "carica" else 5.0)))
	corpo.position = bpos
	corpo.rotation.y = byaw
	_aggiorna_attrezzi(corpo)
	corpo.set("speed", absf(bspd) / scala)
	if cam != null:
		corpo.get("rag").set("look_target", cam.global_position)
	if shout_t > 0.0:
		shout_t -= delta
		shout_label.position = bpos + Vector3(0, 2.15 * scala, 0)
		shout_label.modulate.a = clampf(shout_t * 2.0, 0.0, 1.0)
		shout_label.outline_modulate.a = shout_label.modulate.a
		if shout_t <= 0.0:
			shout_label.visible = false
	# il cielo si scalda con la rabbia
	rabbia = lerpf(rabbia, [0.0, 0.35, 1.0][phase - 1], minf(1.0, delta * 0.8))
	sky_mat.set_shader_parameter("rabbia", rabbia)


func _pausa() -> float:
	# quanto aspetta tra un attacco e l'altro (piu' corta di prima: la mamma non ti lascia respirare)
	return [rng.randf_range(1.5, 2.1), rng.randf_range(0.9, 1.4), rng.randf_range(1.1, 1.7)][phase - 1]


func _scegli_attacco(dist: float) -> void:
	# meno ciabatte: ogni fase ha le sue mosse, e non ripete la stessa due volte di fila
	var mazzo: Array
	match phase:
		1:
			mazzo = ["boomerang", "boomerang", "aspira", "aspira", "lancio", "urlo"]
		2:
			mazzo = ["raffica", "scopa", "scopa", "pentola", "pentola", "frighi", "frighi", "aspira", "boomerang"]
		_:
			mazzo = ["pugno", "carica", "masso", "frighi", "scopa", "pentola", "aspira"]
	mazzo.erase(ultima)
	var m: String = mazzo[rng.randi() % mazzo.size()]
	if m == "pugno" and dist > 9.0:
		m = "carica"
	if m == "aspira" and dist < 5.0:
		m = "scopa" if phase >= 2 else "boomerang"
	ultima = m
	if m == "carica":
		carica_fatta = 0.0
		carica_dir = Vector3(ppos.x - bpos.x, 0, ppos.z - bpos.z).normalized()
	_set_b(m)


func _fase2() -> void:
	phase = 2
	hud.notice(tr("LA MAMMA SI E' ARRABBIATA!"))
	hud.say(tr("Mamma"), tr(M_FASE2[rng.randi() % M_FASE2.size()]), MOM_COL)
	Forme.sfx(self, "mamma_arrabbiata_2.wav", 0.0)
	ev_cd = minf(ev_cd, 6.0)
	pollo_cd = minf(pollo_cd, 20.0)
	_aggiorna_ui()


func _trasforma(delta: float) -> void:
	# l'aureola si crepa, si gonfia, diventa rossa: MAMMA FURIOSA
	var k := clampf(bt / 4.0, 0.0, 1.0)
	if bt - delta <= 0.0:
		phase = 3
		hud.say(tr("Mamma"), tr(M_FASE3), FURIA_COL)
		_urla_3d(tr(M_FASE3))
		Forme.sfx(self, "tuono.wav", 0.0, 0.5)
		Forme.sfx(self, "mamma_arrabbiata_3.wav", 2.0, 0.75)
		for o in colpi:
			if is_instance_valid(o["n"]):
				(o["n"] as Node3D).queue_free()
			if is_instance_valid(o.get("mark")):
				(o["mark"] as Node3D).queue_free()
		colpi.clear()
		va_inter = {}
		_aggiorna_ui()
	shake = maxf(shake, 0.35 + 0.4 * k)
	var gonfio := 1.0 + (S_FURIA - 1.0) * smoothstep(0.1, 0.9, k) + 0.04 * sin(bt * 30.0) * (1.0 - k)
	if mostro == null:
		scala = S_M * gonfio
		mom.scale = Vector3(scala * (1.0 + 0.16 * k), scala, scala * (1.0 + 0.16 * k))
		_tinta(mom, Color(1, 1, 1).lerp(Color(1.0, 0.55, 0.5), k))
	elif k > 0.5 and not mostro.visible:
		mostro.visible = true
		mom.visible = false
		scala = S_M * S_FURIA
		_polvere(bpos, 4.0)
	if bt >= 4.2:
		scala = S_M * S_FURIA
		hud.notice(tr("LA MAMMA E' DIVENTATA UN MOSTRO! E' PIU' LENTA... MA FA MALISSIMO"))
		_set_b("cammina")
		bcool = 1.5


func _tinta(c: Node3D, col: Color) -> void:
	var uv = UmanoVero.di(c.get("rag"))
	if uv == null or uv.mi == null:
		return
	var m := uv.mi.material_override as StandardMaterial3D
	if m == null:
		return
	if not m.has_meta("tinta"):
		m = m.duplicate()
		m.set_meta("tinta", true)
		uv.mi.material_override = m
	m.albedo_color = col


func _mamma_vinta() -> void:
	bstate = "morto"
	bt = 0.0
	fine_t = 0.0
	mui.show_bar = false
	mui.crosshair = false
	mui.hint = ""
	mui.sbotta = false
	mui.obiettivi = []
	mui.usa_txt = ""
	_nascondi_striscia()
	for o in colpi:
		if is_instance_valid(o["n"]):
			(o["n"] as Node3D).queue_free()
		if is_instance_valid(o.get("mark")):
			(o["mark"] as Node3D).queue_free()
	colpi.clear()
	for w in onde:
		(w["n"] as Node3D).queue_free()
	onde.clear()
	for ev in eventi:
		_togli_evento(ev)
	eventi.clear()
	_begin_ending()
	_corpo().get("rag").set_mode("fiatone")
	hud.say(tr("Mamma"), tr(M_FINE), MOM_COL)
	Forme.sfx(self, "tuono.wav", -4.0, 0.7)
	shake = 1.0


func _morte_mamma(delta: float) -> void:
	fine_t += delta
	var corpo := _corpo()
	# si sgonfia e si siede per terra
	corpo.set("sit", clampf(fine_t / 1.5, 0.0, 1.0))
	if mostro == null and phase == 3:
		var s := lerpf(scala, S_M, clampf(fine_t / 2.0, 0.0, 1.0))
		mom.scale = Vector3.ONE * s
		_tinta(mom, Color(1.0, 0.55, 0.5).lerp(Color(1, 1, 1), clampf(fine_t / 2.0, 0.0, 1.0)))
	# bianco, poi nero, poi... il tuo letto
	if fine_t > 3.0 and fine_t < 5.0:
		mui.bianco = clampf((fine_t - 3.0) / 1.2, 0.0, 1.0)
	if fine_t >= 5.0 and not camera_letto:
		camera_letto = true
		mui.bianco = 0.0
		mui.fade = 1.0
		mui.crosshair = false
		mui.occhi = 0.0
		_costruisci_stanza()
		if music != null:
			music.stop()


# ------------------------------------------------------------ attacchi

func _lancia_ciabatta(target: Vector3, dritta: bool = false) -> void:
	var corpo := _corpo()
	var hs: Node3D = corpo.get("hand_slipper")
	var start: Vector3 = hs.global_position if hs != null else bpos + Vector3(0, 1.6 * scala, 0)
	var n := Corpo.make_slipper()
	n.scale = Vector3.ONE * 4.5
	add_child(n)
	var tg := Vector3(target.x, EYE * 0.75, target.z)
	var d := tg - start
	var gg := 9.0 if not dritta else 2.0
	var tvolo := clampf(d.length() / (20.0 if not dritta else 27.0), 0.2, 1.2)
	var vel := d / tvolo + Vector3(0, 0.5 * gg * tvolo, 0)
	n.global_position = start
	colpi.append({"n": n, "pos": start, "vel": vel, "tipo": "ciabatta", "g": gg, "spin": Vector3(14, 3, 0), "t": 0.0})
	Forme.sfx(self, "lancio.wav", -2.0, 0.7)


func _lancia_boomerang(target: Vector3, lato: float, ritardo: float = 0.0) -> void:
	var corpo := _corpo()
	var hs: Node3D = corpo.get("hand_slipper")
	var start: Vector3 = hs.global_position if hs != null else bpos + Vector3(0, 1.6 * scala, 0)
	var n := Corpo.make_slipper()
	n.scale = Vector3.ONE * 4.5
	add_child(n)
	n.global_position = start
	n.visible = ritardo <= 0.0
	var d := Vector3(target.x - bpos.x, 0, target.z - bpos.z)
	var lung := clampf(d.length() + 4.0, 8.0, 24.0)
	colpi.append({"n": n, "pos": start, "vel": Vector3.ZERO, "tipo": "boomerang", "t": -ritardo, "da": start, "dir": d.normalized() if d.length() > 0.1 else Vector3.FORWARD,
		"lung": lung, "lato": lato, "hit": false, "durata": 2.4 + lung * 0.03})
	Forme.sfx(self, "lancio.wav", -2.0, 0.6)


func _mestolo(target: Vector3, ritardo: float) -> void:
	var fl := Vector2(target.x, target.z)
	if fl.length() > MB_R - 1.0:
		fl = fl.normalized() * (MB_R - 1.0)
	var tg := Vector3(fl.x, 0, fl.y)
	var mark := _cerchio(tg, 2.4)
	var n := Node3D.new()
	add_child(n)
	_frigo_volante(n)
	n.global_position = tg + Vector3(0, 22, 0)
	n.rotation = Vector3(0.0, rng.randf() * TAU, 0.0)
	colpi.append({"n": n, "pos": tg + Vector3(0, 22, 0), "vel": Vector3.ZERO, "tipo": "mestolo", "t": 0.0, "ritardo": ritardo, "target": tg, "mark": mark})


func _frigo_volante(n: Node3D) -> void:
	# un frigorifero bianco, vero: due ante, maniglie, guarnizione, piedini
	var smalto := Forme.mat("frigo_smalto", "", {"albedo_color": Color(0.93, 0.93, 0.95), "roughness": 0.25, "metallic": 0.1, "clearcoat_enabled": true, "clearcoat": 0.6})
	var grigio := Forme.mat("frigo_guarnizione", "gomma", {"albedo_color": Color(0.55, 0.55, 0.58)})
	var cromo := Forme.mat("frigo_maniglia", "", {"albedo_color": Color(0.8, 0.8, 0.85), "metallic": 1.0, "roughness": 0.2})
	var s := 1.5
	Forme.mi(n, Forme.rbox(0.75 * s, 1.85 * s, 0.7 * s, 0.05 * s), smalto, Vector3(0, 0.95 * s, 0))
	Forme.mi(n, Forme.box(0.74 * s, 0.015 * s, 0.02 * s), grigio, Vector3(0, 1.3 * s, 0.355 * s))
	Forme.mi(n, Forme.rbox(0.035 * s, 0.4 * s, 0.05 * s, 0.015 * s), cromo, Vector3(0.28 * s, 1.55 * s, 0.38 * s))
	Forme.mi(n, Forme.rbox(0.035 * s, 0.55 * s, 0.05 * s, 0.015 * s), cromo, Vector3(0.28 * s, 0.95 * s, 0.38 * s))
	for x in [-0.3, 0.3]:
		for z in [-0.28, 0.28]:
			Forme.mi(n, Forme.cyl(0.03 * s, 0.03 * s, 0.05 * s, 8), grigio, Vector3(x * s, 0.015 * s, z * s))
	# calamite sull'anta (la mamma ne ha sempre troppe)
	var cols := [Color(1, 0.3, 0.3), Color(0.3, 0.6, 1), Color(1, 0.85, 0.2), Color(0.4, 0.9, 0.4)]
	for k in 4:
		Forme.mi(n, Forme.rbox(0.09 * s, 0.07 * s, 0.015 * s, 0.01 * s), Forme.mat("calamita_%d" % k, "", {"albedo_color": cols[k], "roughness": 0.4}),
			Vector3((-0.2 + 0.12 * float(k)) * s, (1.6 - 0.09 * float(k % 2)) * s, 0.36 * s))


func _lancia_pentola(target: Vector3) -> void:
	var fl := Vector2(target.x, target.z)
	if fl.length() > MB_R - 1.5:
		fl = fl.normalized() * (MB_R - 1.5)
	var tg := Vector3(fl.x, 0, fl.y)
	var n := Node3D.new()
	add_child(n)
	# pentola a pressione d'acciaio: corpo, coperchio, valvola, manici neri
	var acciaio := Forme.mat("pentola_acciaio", "acciaio", {"albedo_color": Color(0.82, 0.82, 0.85), "metallic": 1.0, "roughness": 0.22, "uv1_triplanar": true})
	var nero := Forme.mat("pentola_manico", "", {"albedo_color": Color(0.06, 0.06, 0.06), "roughness": 0.5})
	var s := 1.6
	Forme.mi(n, Forme.cyl(0.26 * s, 0.24 * s, 0.32 * s, 24), acciaio, Vector3(0, 0.16 * s, 0))
	var coperchio := Node3D.new()
	coperchio.name = "coperchio"
	n.add_child(coperchio)
	coperchio.position = Vector3(0, 0.33 * s, 0)
	Forme.mi(coperchio, Forme.cyl(0.2 * s, 0.27 * s, 0.05 * s, 24), acciaio)
	Forme.mi(coperchio, Forme.cyl(0.03 * s, 0.04 * s, 0.07 * s, 10), nero, Vector3(0, 0.06 * s, 0))
	Forme.mi(coperchio, Forme.rbox(0.42 * s, 0.035 * s, 0.05 * s, 0.015 * s), nero, Vector3(0.3 * s, 0.01 * s, 0))
	Forme.mi(n, Forme.rbox(0.22 * s, 0.035 * s, 0.05 * s, 0.015 * s), nero, Vector3(-0.33 * s, 0.28 * s, 0))
	# vapore dalla valvola: aumenta col fischio
	var vap := CPUParticles3D.new()
	var vm := StandardMaterial3D.new()
	Forme.put(vm, {"albedo_color": Color(0.55, 0.62, 0.74, 0.7), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("fumo.png")})
	var vq := QuadMesh.new()
	vq.size = Vector2(0.35, 0.35)
	vq.material = vm
	vap.mesh = vq
	Forme.put(vap, {"amount": 30, "lifetime": 0.8, "direction": Vector3.UP, "spread": 12.0, "initial_velocity_min": 1.5, "initial_velocity_max": 3.0,
		"gravity": Vector3(0, 0.5, 0), "scale_amount_min": 0.6, "scale_amount_max": 1.6, "emitting": false})
	coperchio.add_child(vap)
	vap.position = Vector3(0, 0.1 * s, 0)
	var start := bpos + Vector3(0, 1.6 * scala, 0)
	n.global_position = start
	var tvolo := 0.9
	var vel := (tg - start) / tvolo + Vector3(0, 0.5 * 12.0 * tvolo, 0)
	colpi.append({"n": n, "pos": start, "vel": vel, "tipo": "pentola", "t": 0.0, "target": tg, "mark": null, "vap": vap, "cop": coperchio, "fase": "volo"})
	Forme.sfx(self, "lancio.wav", -2.0, 0.55)


func _scoppio_vapore(p: Vector3, r: float) -> void:
	# la nuvola di vapore che esplode tutta intorno
	var d := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	# grigio-azzurro (non bianco: sul rosa chiaro dell'arena il bianco sparisce)
	Forme.put(m, {"albedo_color": Color(0.5, 0.58, 0.7, 1.0), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("fumo.png"), "vertex_color_use_as_albedo": true})
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 2.2)
	q.material = m
	d.mesh = q
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.9))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	Forme.put(d, {"amount": 80, "lifetime": 1.8, "one_shot": true, "explosiveness": 0.95, "direction": Vector3(0, 0.6, 0), "spread": 180.0,
		"initial_velocity_min": r * 1.5, "initial_velocity_max": r * 3.0, "damping_min": 3.0, "damping_max": 5.0, "gravity": Vector3(0, 1.2, 0),
		"scale_amount_min": 0.7, "scale_amount_max": 1.8, "color_ramp": grad})
	add_child(d)
	d.global_position = p + Vector3(0, 0.5, 0)
	d.emitting = true
	get_tree().create_timer(2.2).timeout.connect(d.queue_free)
	_onda(p, 9.0, r + 0.5, 0.0, 0.8, Color(0.45, 0.55, 0.75), "")
	Forme.sfx(self, "scoppio_vapore.wav", 0.0)
	Forme.sfx(self, "pfff.wav", -4.0, 0.7)
	shake = maxf(shake, 0.5)


func _spegni_aspira() -> void:
	if aspira_snd != null:
		aspira_snd.stop()
		aspira_snd.queue_free()
		aspira_snd = null
	if aspira_fx != null:
		aspira_fx.emitting = false


func _attrezzi() -> void:
	# scopa e aspirapolvere della mamma (a scala della mamma: figli del corpo)
	var manico := Forme.mat("scopa_manico", "", {"albedo_color": Color(0.2, 0.55, 0.95), "roughness": 0.35})
	var setole := Forme.mat("scopa_setole", "", {"albedo_color": Color(0.95, 0.78, 0.25), "roughness": 0.9})
	var plast := Forme.mat("scopa_testa", "", {"albedo_color": Color(0.85, 0.2, 0.3), "roughness": 0.4})
	scopa_n = Node3D.new()
	add_child(scopa_n)
	var asta := Forme.mi(scopa_n, Forme.cyl(0.035, 0.035, 1.0, 10), manico, Vector3(0, 0.5, 0))
	asta.name = "asta"
	var testa := Node3D.new()
	testa.name = "testa"
	scopa_n.add_child(testa)
	Forme.mi(testa, Forme.rbox(1.1, 0.14, 0.16, 0.04), plast, Vector3(0, 0.2, 0))
	Forme.mi(testa, Forme.box(1.05, 0.22, 0.12), setole, Vector3(0, 0.06, 0))
	scopa_n.visible = false
	aspira_n = Node3D.new()
	add_child(aspira_n)
	var rosso := Forme.mat("aspira_corpo", "", {"albedo_color": Color(0.85, 0.12, 0.15), "roughness": 0.3, "clearcoat_enabled": true})
	var nero := Forme.mat("aspira_nero", "gomma", {"albedo_color": Color(0.12, 0.12, 0.13)})
	var tubo := Forme.mat("aspira_tubo", "", {"albedo_color": Color(0.7, 0.72, 0.75), "metallic": 0.9, "roughness": 0.25})
	var corpo_a := Node3D.new()
	corpo_a.name = "corpo"
	aspira_n.add_child(corpo_a)
	Forme.mi(corpo_a, Forme.sphere(1.0, 20), rosso, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(0.55, 0.45, 0.8))
	for x in [-0.45, 0.45]:
		Forme.mi(corpo_a, Forme.cyl(0.2, 0.2, 0.08, 14), nero, Vector3(x, 0.2, -0.3), Vector3(0, 0, 90))
	var asta2 := Forme.mi(aspira_n, Forme.cyl(0.05, 0.05, 1.0, 10), tubo, Vector3(0, 0.5, 0))
	asta2.name = "asta"
	var bocca := Node3D.new()
	bocca.name = "testa"
	aspira_n.add_child(bocca)
	Forme.mi(bocca, Forme.rbox(0.9, 0.12, 0.3, 0.05), nero, Vector3(0, 0.06, 0))
	var flex := Forme.mi(aspira_n, Forme.cyl(0.07, 0.07, 1.0, 10), nero, Vector3(0, 0.5, 0))
	flex.name = "flex"
	# la polvere risucchiata: tutto corre verso la bocca
	aspira_fx = CPUParticles3D.new()
	var dm := StandardMaterial3D.new()
	Forme.put(dm, {"albedo_color": Color(0.7, 0.62, 0.62, 0.6), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("fumo.png")})
	var dq := QuadMesh.new()
	dq.size = Vector2(0.5, 0.5)
	dq.material = dm
	aspira_fx.mesh = dq
	Forme.put(aspira_fx, {"amount": 60, "lifetime": 0.9, "local_coords": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_SPHERE, "emission_sphere_radius": 6.0,
		"direction": Vector3.ZERO, "spread": 180.0, "initial_velocity_min": 0.0, "initial_velocity_max": 0.2, "radial_accel_min": -16.0, "radial_accel_max": -10.0,
		"gravity": Vector3.ZERO, "scale_amount_min": 0.5, "scale_amount_max": 1.4, "emitting": false})
	bocca.add_child(aspira_fx)
	aspira_n.visible = false


func _aggiorna_attrezzi(corpo: Node3D) -> void:
	var hs: Node3D = corpo.get("hand_slipper")
	if hs == null:
		return
	var avanti := Vector3(sin(byaw), 0, cos(byaw))
	var destra := Vector3(-avanti.z, 0, avanti.x)
	var mano := hs.global_position
	if scopa_n.visible:
		_metti_asta(scopa_n, mano, bpos + avanti * 1.25 * scala + Vector3(0, 0.02, 0))
	if aspira_n.visible:
		var terra := bpos + avanti * 1.2 * scala + Vector3(0, 0.02, 0)
		_metti_asta(aspira_n, mano, terra)
		var cp := bpos - destra * 0.75 * scala
		var ca: Node3D = aspira_n.get_node("corpo")
		ca.global_transform = Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * 1.3), cp)
		# il tubo flessibile: dal bidone alla mano
		var flex: Node3D = aspira_n.get_node("flex")
		var a := cp + Vector3(0, 0.6 * 1.3, 0)
		var d := mano - a
		var l := maxf(0.1, d.length())
		var y := d / l
		var x := y.cross(avanti).normalized() if absf(y.dot(avanti)) < 0.99 else Vector3.RIGHT
		flex.global_transform = Transform3D(Basis(x * scala * 0.8, y * l, x.cross(y).normalized() * scala * 0.8), (a + mano) * 0.5)


func _metti_asta(n: Node3D, mano: Vector3, terra: Vector3) -> void:
	# l'asta va dalla mano della mamma a terra davanti a lei: sempre attaccata, mai sospesa
	var asta: Node3D = n.get_node("asta")
	var testa: Node3D = n.get_node("testa")
	var d := mano - terra
	var l := maxf(0.2, d.length())
	var y := d / l
	var avanti := Vector3(sin(byaw), 0, cos(byaw))
	var x := y.cross(avanti).normalized() if absf(y.dot(avanti)) < 0.99 else Vector3.RIGHT
	var z := x.cross(y).normalized()
	var k := scala * 0.85
	asta.global_transform = Transform3D(Basis(x * k, y * l, z * k), (mano + terra) * 0.5)
	testa.global_transform = Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * k), terra)


func _lancia_masso(target: Vector3) -> void:
	var fl := Vector2(target.x, target.z)
	if fl.length() > MB_R - 1.0:
		fl = fl.normalized() * (MB_R - 1.0)
	var tg := Vector3(fl.x, 0, fl.y)
	var mark := _cerchio(tg, 2.4)
	var n := Node3D.new()
	add_child(n)
	var petalo := Forme.mat("petalo_masso", "", {"albedo_color": Color(0.96, 0.9, 0.88), "roughness": 0.7, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4})
	Forme.mi(n, _rock_mesh(rng.randi() % 4), petalo, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.3)
	var start := bpos + Vector3(0, 2.2 * scala, 0)
	var tvolo := 1.15
	var vel := (tg - start) / tvolo + Vector3(0, 0.5 * 14.0 * tvolo, 0)
	n.global_position = start
	colpi.append({"n": n, "pos": start, "vel": vel, "tipo": "masso", "g": 14.0, "spin": Vector3(3, 2, 1), "t": 0.0, "target": tg, "mark": mark})
	Forme.sfx(self, "scricchiolio.wav", 0.0, 0.6)


func _update_colpi(delta: float) -> void:
	var keep: Array = []
	for o in colpi:
		if not is_instance_valid(o["n"]):
			if is_instance_valid(o.get("mark")):
				(o["mark"] as Node3D).queue_free()
			continue
		var n: Node3D = o["n"]
		o["t"] = float(o["t"]) + delta
		var tieni := true
		match String(o["tipo"]):
			"ciabatta":
				var p0: Vector3 = o["pos"]
				var v: Vector3 = o["vel"]
				v.y -= float(o["g"]) * delta
				var p1 := p0 + v * delta
				o["vel"] = v
				n.global_position = p1
				n.rotation += (o["spin"] as Vector3) * delta
				o["pos"] = p1
				var me := Vector3(ppos.x, 1.0, ppos.z)
				if _seg_dist(p0, p1, me) < 0.85:
					_hurt(12.0 if phase == 1 else 14.0, "CIABATTATA!", p0)
					tieni = false
				elif p1.y < 0.05 or float(o["t"]) > 4.0:
					_polvere(Vector3(p1.x, 0, p1.z), 0.6)
					tieni = false
			"boomerang":
				var tt: float = o["t"]
				if tt < 0.0:
					pass
				else:
					n.visible = true
					var u := clampf(tt / float(o["durata"]), 0.0, 1.0)
					var dr: Vector3 = o["dir"]
					var side := Vector3(-dr.z, 0, dr.x) * float(o["lato"])
					var da: Vector3 = o["da"]
					# torna verso dove e' la mamma adesso
					var casa := Vector3(bpos.x, 1.6 * scala, bpos.z)
					var base := da.lerp(casa, smoothstep(0.5, 1.0, u))
					var p0b: Vector3 = o["pos"]
					var p1b := base + dr * float(o["lung"]) * sin(PI * u) + side * 4.5 * sin(TAU * u) * 0.5
					p1b.y = lerpf(base.y, 1.1, sin(PI * u))
					n.global_position = p1b
					n.rotation = Vector3(0, tt * 22.0, 0.3)
					o["pos"] = p1b
					if int(tt * 6.0) != int((tt - delta) * 6.0):
						Forme.sfx(self, "fruscio.wav", -12.0, 1.6)
					var meb := Vector3(ppos.x, 1.0, ppos.z)
					if not bool(o["hit"]) and _seg_dist(p0b, p1b, meb) < 0.8:
						o["hit"] = true
						_hurt(11.0, "CIABATTA BOOMERANG!", p0b)
					elif bool(o["hit"]) and _seg_dist(p0b, p1b, meb) > 2.5:
						o["hit"] = false
					if u >= 1.0:
						tieni = false
			"pentola":
				var R_P := 3.6
				if o["fase"] == "volo":
					var p0p: Vector3 = o["pos"]
					var vp: Vector3 = o["vel"]
					vp.y -= 12.0 * delta
					var p1p := p0p + vp * delta
					o["vel"] = vp
					n.global_position = p1p
					n.rotation.y += delta * 6.0
					o["pos"] = p1p
					if p1p.y <= 0.0:
						n.global_position = o["target"]
						n.rotation = Vector3(0, n.rotation.y, 0)
						o["fase"] = "fischia"
						o["t"] = 0.0
						o["mark"] = _cerchio(o["target"], R_P)
						Forme.sfx(self, "urto.wav", -6.0, 1.3)
						var fp := AudioStreamPlayer3D.new()
						fp.stream = Forme.audio("fischio_pentola.wav")
						fp.unit_size = 8.0
						n.add_child(fp)
						fp.play()
						(o["vap"] as CPUParticles3D).emitting = true
				elif o["fase"] == "fischia":
					var kp := clampf(float(o["t"]) / 3.2, 0.0, 1.0)
					if is_instance_valid(o["mark"]):
						_tele_fill(o["mark"], kp)
					var cop: Node3D = o["cop"]
					cop.position.y = 0.33 * 1.6 + absf(sin(float(o["t"]) * (20.0 + 40.0 * kp))) * 0.03 * kp
					cop.rotation.z = sin(float(o["t"]) * 31.0) * 0.06 * kp
					(o["vap"] as CPUParticles3D).initial_velocity_max = 3.0 + 6.0 * kp
					if kp >= 1.0:
						var tgp: Vector3 = o["target"]
						if Vector2(ppos.x - tgp.x, ppos.z - tgp.z).length() < R_P:
							_hurt(22.0, "VAPORE BOLLENTE!", tgp)
						_scoppio_vapore(tgp, R_P)
						if is_instance_valid(o["mark"]):
							(o["mark"] as Node3D).queue_free()
						tieni = false
			"mestolo":
				var rit: float = o["ritardo"]
				var mk = o["mark"]
				if is_instance_valid(mk):
					_tele_fill(mk, clampf(float(o["t"]) / rit, 0.0, 1.0))
				if float(o["t"]) >= rit - 0.35 and float(o["t"]) < rit:
					var f := (float(o["t"]) - (rit - 0.35)) / 0.35
					n.global_position = (o["target"] as Vector3) + Vector3(0, lerpf(22.0, 0.0, f * f), 0)
				elif float(o["t"]) >= rit and not o.has("giu"):
					o["giu"] = true
					n.global_position = o["target"]
					var tg: Vector3 = o["target"]
					if Vector2(ppos.x - tg.x, ppos.z - tg.z).length() < 2.4:
						_hurt(18.0, "FRIGORIFERO IN TESTA!", tg)
					_polvere(tg, 2.0)
					Forme.sfx(self, "urto.wav", 0.0, 0.7)
					shake = maxf(shake, 0.5)
					if is_instance_valid(mk):
						mk.queue_free()
				elif o.has("giu") and float(o["t"]) > rit + 1.0:
					tieni = false
			"masso":
				var p0m: Vector3 = o["pos"]
				var vm: Vector3 = o["vel"]
				vm.y -= float(o["g"]) * delta
				var p1m := p0m + vm * delta
				o["vel"] = vm
				n.global_position = p1m
				n.rotation += (o["spin"] as Vector3) * delta
				o["pos"] = p1m
				if is_instance_valid(o["mark"]):
					_tele_fill(o["mark"], clampf(float(o["t"]) / 1.15, 0.0, 1.0))
				if p1m.y <= 0.3:
					var tg2: Vector3 = o["target"]
					if Vector2(ppos.x - tg2.x, ppos.z - tg2.z).length() < 2.4:
						_hurt(30.0, "Ti ha tirato un pezzo di Paradiso!", tg2)
					_polvere(tg2, 2.5)
					Forme.sfx(self, "urto.wav", 0.0, 0.5)
					shake = maxf(shake, 0.7)
					if is_instance_valid(o["mark"]):
						(o["mark"] as Node3D).queue_free()
					tieni = false
		if not tieni:
			if is_instance_valid(n):
				n.queue_free()
			if is_instance_valid(o.get("mark")) and o["tipo"] != "ciabatta":
				(o["mark"] as Node3D).queue_free()
		else:
			keep.append(o)
	colpi = keep


func _onda(c: Vector3, v: float, max_r: float, dmg: float, h: float, col: Color, msg: String) -> void:
	var n := MeshInstance3D.new()
	n.mesh = onda_mesh
	var m := ShaderMaterial.new()
	m.shader = onda_sh
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = Vector3(c.x, 0.02, c.z)
	n.scale = Vector3(0.5, h, 0.5)
	m.set_shader_parameter("fumo", Forme.tex("fumo.png"))
	# a terra: il fronte di polvere e la scia
	var g := MeshInstance3D.new()
	g.mesh = Forme.plane(2.0, 2.0)
	var gm := ShaderMaterial.new()
	gm.shader = suolo_onda_sh
	gm.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	gm.set_shader_parameter("fumo", Forme.tex("fumo.png"))
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	g.global_position = Vector3(c.x, 0.04, c.z)
	g.scale = Vector3(0.5, 1.0, 0.5)
	# polvere che rotola con il fronte
	var dust := CPUParticles3D.new()
	var dm := StandardMaterial3D.new()
	Forme.put(dm, {"albedo_color": Color(0.58, 0.47, 0.49).lerp(col, 0.12), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("fumo.png"), "vertex_color_use_as_albedo": true, "disable_receive_shadows": true})
	var dq := QuadMesh.new()
	dq.size = Vector2(1.8, 1.8) * clampf(h, 0.8, 2.5)
	dq.material = dm
	dust.mesh = dq
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.add_point(0.15, Color(1, 1, 1, 0.75))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	Forme.put(dust, {"amount": 70, "lifetime": 0.9, "local_coords": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_RING, "emission_ring_axis": Vector3.UP,
		"emission_ring_height": 0.1, "emission_ring_radius": 0.5, "emission_ring_inner_radius": 0.3, "direction": Vector3.UP, "spread": 40.0,
		"initial_velocity_min": 0.6, "initial_velocity_max": 2.2, "radial_accel_min": 3.0, "radial_accel_max": 7.0, "gravity": Vector3(0, -0.6, 0),
		"damping_min": 0.5, "damping_max": 1.5, "angle_min": 0.0, "angle_max": 360.0, "scale_amount_min": 0.6, "scale_amount_max": 1.5, "color_ramp": grad})
	add_child(dust)
	dust.global_position = Vector3(c.x, 0.25, c.z)
	dust.emitting = true
	# petali strappati e schegge che volano via
	var pet := CPUParticles3D.new()
	var pm := StandardMaterial3D.new()
	Forme.put(pm, {"albedo_color": Color(1.0, 0.8, 0.86), "roughness": 0.7, "cull_mode": BaseMaterial3D.CULL_DISABLED, "subsurf_scatter_enabled": false,
		"vertex_color_use_as_albedo": true})
	var pq := SphereMesh.new()
	Forme.put(pq, {"radius": 0.07, "height": 0.03, "radial_segments": 8, "rings": 3})
	pq.material = pm
	pet.mesh = pq
	Forme.put(pet, {"amount": 40, "lifetime": 1.3, "local_coords": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_RING, "emission_ring_axis": Vector3.UP,
		"emission_ring_height": 0.05, "emission_ring_radius": 0.5, "emission_ring_inner_radius": 0.4, "direction": Vector3.UP, "spread": 30.0,
		"initial_velocity_min": 2.5, "initial_velocity_max": 5.5, "radial_accel_min": 4.0, "radial_accel_max": 9.0, "gravity": Vector3(0, -9.0, 0),
		"angular_velocity_min": -400.0, "angular_velocity_max": 400.0, "scale_amount_min": 0.6, "scale_amount_max": 1.6,
		"color": Color(1.0, 0.85, 0.9), "hue_variation_min": -0.03, "hue_variation_max": 0.03})
	pet.particle_flag_rotate_y = true
	add_child(pet)
	pet.global_position = Vector3(c.x, 0.1, c.z)
	pet.emitting = true
	# il colpo al centro
	_polvere(Vector3(c.x, 0, c.z), clampf(h * 1.5, 1.0, 3.5))
	onde.append({"n": n, "c": Vector3(c.x, 0, c.z), "r": 0.5, "v": v, "max": max_r, "dmg": dmg, "hit": false, "m": m, "h": h, "msg": msg,
		"g": g, "gm": gm, "dust": dust, "pet": pet})


func _update_onde(delta: float) -> void:
	var keep: Array = []
	for w in onde:
		var r: float = float(w["r"]) + float(w["v"]) * delta
		w["r"] = r
		var n: MeshInstance3D = w["n"]
		n.scale = Vector3(r, float(w["h"]), r)
		var fz := 1.0 - smoothstep(float(w["max"]) * 0.7, float(w["max"]), r)
		(w["m"] as ShaderMaterial).set_shader_parameter("forza", fz)
		(w["g"] as Node3D).scale = Vector3(r * 1.05, 1.0, r * 1.05)
		(w["gm"] as ShaderMaterial).set_shader_parameter("forza", fz)
		for k in ["dust", "pet"]:
			var pe: CPUParticles3D = w[k]
			pe.emission_ring_radius = r
			pe.emission_ring_inner_radius = maxf(0.0, r - 0.5)
			pe.emitting = fz > 0.25
		var c: Vector3 = w["c"]
		var dp := Vector2(ppos.x - c.x, ppos.z - c.z).length()
		if not bool(w["hit"]) and absf(dp - r) < 0.65:
			w["hit"] = true
			var msg: String = w["msg"] if String(w["msg"]) != "" else "L'onda d'urto!"
			_hurt(float(w["dmg"]), msg, c)
		if r >= float(w["max"]):
			n.queue_free()
			(w["g"] as Node3D).queue_free()
			for k in ["dust", "pet"]:
				var pe2: CPUParticles3D = w[k]
				pe2.emitting = false
				get_tree().create_timer(1.6).timeout.connect(pe2.queue_free)
		else:
			keep.append(w)
	onde = keep


func _urla_3d(txt: String) -> void:
	shout_label.text = txt
	shout_label.visible = true
	shout_t = 2.2


func _mostra_striscia(from: Vector3, dir: Vector3, lunghezza: float, fill: float) -> void:
	if not marks.has("strip"):
		var st := Forme.mi(self, Forme.plane(3.4, lunghezza), _tele(0, Vector4(1.7, lunghezza * 0.5, 0, 0)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		marks["strip"] = st
	var s: Node3D = marks["strip"]
	s.visible = true
	s.global_position = from + dir * (lunghezza * 0.5) + Vector3(0, 0.03, 0)
	s.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
	_tele_fill(s, fill)


func _nascondi_striscia() -> void:
	if marks.has("strip"):
		(marks["strip"] as Node3D).visible = false


func _cerchio(p: Vector3, r: float) -> Node3D:
	return Forme.mi(self, Forme.plane(r * 2.0, r * 2.0), _tele(2, Vector4(r, 0, 0, 0)), Vector3(p.x, 0.03, p.z), Vector3.ZERO, Vector3.ONE, false)


func _tele(kind: int, dims: Vector4) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = tele_sh
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("dims", dims)
	return m


func _polvere(p: Vector3, size: float) -> void:
	var d := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	Forme.put(m, {"albedo_color": Color(0.8, 0.71, 0.73, 0.6), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("nebbia.png")})
	var q := QuadMesh.new()
	q.size = Vector2(1, 1) * size * 0.6
	q.material = m
	d.mesh = q
	Forme.put(d, {"amount": 22, "lifetime": 1.2, "one_shot": true, "explosiveness": 0.95, "direction": Vector3(0, 0.3, 0), "spread": 180.0,
		"initial_velocity_min": size * 1.5, "initial_velocity_max": size * 3.0, "gravity": Vector3(0, -1.0, 0), "damping_min": 2.0, "damping_max": 4.0,
		"scale_amount_min": 0.6, "scale_amount_max": 1.4})
	add_child(d)
	d.global_position = p + Vector3(0, 0.3, 0)
	d.emitting = true
	get_tree().create_timer(2.0).timeout.connect(d.queue_free)


func _scintille(p: Vector3, col: Color, size: float) -> void:
	var d := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	Forme.put(m, {"albedo_color": col, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true,
		"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("scintilla.png")})
	var q := QuadMesh.new()
	q.size = Vector2(0.25, 0.25) * size
	q.material = m
	d.mesh = q
	Forme.put(d, {"amount": 40, "lifetime": 1.1, "one_shot": true, "explosiveness": 0.9, "direction": Vector3(0, 1, 0), "spread": 180.0,
		"initial_velocity_min": 2.0 * size, "initial_velocity_max": 5.0 * size, "gravity": Vector3(0, -3.0, 0), "damping_min": 1.0, "damping_max": 2.5,
		"scale_amount_min": 0.4, "scale_amount_max": 1.2})
	add_child(d)
	d.global_position = p
	d.emitting = true
	get_tree().create_timer(2.0).timeout.connect(d.queue_free)


# ================================================================ camera, mano, animazione

func _anima_volanti(delta: float) -> void:
	for v in volanti:
		var n: Node3D = v["n"]
		var p: Vector3 = v["p"]
		n.position = p + Vector3(0, sin(t_play * 0.6 + float(v["ph"])) * float(v["giu"]), 0)
		if float(v["rot"]) > 0.0:
			n.rotate_y(delta * float(v["rot"]))


func _animate(delta: float) -> void:
	_anima_volanti(delta)
	if camera_letto:
		_anima_letto(delta)
		return
	_place_camera(delta)
	if mui != null:
		mui.fade = clampf(1.0 - land_t * 3.0, 0.0, 1.0) if land_t >= 0.0 and land_t < 0.4 else 0.0
		var corpo := _corpo()
		if corpo != null and bstate == "attesa":
			corpo.position = bpos
	if state == S.ENDING:
		_update_boss(delta)
		_update_onde(delta)
		# vinta: lo sguardo va su di lei
		var d := Vector3(bpos.x - ppos.x, 0, bpos.z - ppos.z)
		if d.length() > 0.1:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(1.0, delta * 2.5))
			pitch = lerpf(pitch, 0.12, minf(1.0, delta * 2.0))
	# polline dorato e luce che segue
	if front_light != null:
		front_light.position = Vector3(ppos.x, 3.5, ppos.z)


func _place_hand(delta: float) -> void:
	# mano in basso a destra col telefono davanti agli occhi. Lancio: porta indietro sopra la spalla, poi frusta in avanti.
	var low := 0.0
	var swing := 0.0
	if throw_t >= 0.0:
		throw_t += delta / 0.42
		var f := clampf(throw_t, 0.0, 1.0)
		swing = -0.7 * sin(clampf(f / 0.3, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.3, 0.45, f)) + 1.2 * smoothstep(0.3, 0.5, f) * (1.0 - smoothstep(0.55, 1.0, f))
		if f > 0.5:
			low = smoothstep(0.5, 0.75, f) * 0.45 * (1.0 - smoothstep(0.8, 1.0, f) * (1.0 if carry > 0 else 0.0))
		if throw_pending and f >= 0.38:
			_release()
		if throw_t >= 1.0:
			throw_t = -1.0
	if throw_t < 0.0 and carry <= 0:
		low = 0.6
	if roll_t >= 0.0:
		low = maxf(low, 0.35 * sin(clampf(roll_t / ROLL_T, 0.0, 1.0) * PI))
	var sw := sin(step_t * PI) * 0.6
	var g := Vector3(0.2, -0.17, -0.42) + Vector3(sw * 0.01, -absf(sw) * 0.012 - low, 0.0)
	# palmo verso di te (un po' girato verso il centro), dita in su e un filo in avanti
	var ya := Vector3(-0.18, 1.0, -0.32).normalized()
	var za := Vector3(-0.3, 0.15, 1.0)
	za = (za - ya * za.dot(ya)).normalized()
	var b := Basis(ya.cross(za).normalized(), ya, za)
	# avambraccio: dal basso a destra fino al polso (il polso piegato indietro, come quando guardi il telefono)
	var wrist0 := g + b * Vector3(0.0, -0.085, -0.01)
	var fa := Vector3(-0.42, 0.55, -0.72).normalized()
	var elbow := wrist0 - fa * 0.3
	var rot := Basis(Vector3.RIGHT, -swing)
	g = elbow + rot * (g - elbow)
	b = rot * b
	hand.transform = Transform3D(b, g)
	hand_slipper.visible = throw_pending or (carry > 0 and (throw_t < 0.0 or throw_t > 0.8))
	var wrist := elbow + rot * (wrist0 - elbow)
	_place_between(fore, elbow, wrist, 0.3)
	_place_between(cuff, wrist - (rot * fa) * 0.03, wrist + (rot * fa) * 0.01, 0.04)
	var vis := low < 0.55
	hand.visible = vis
	fore.visible = vis
	cuff.visible = vis


# ================================================================ fine

func _on_mom_bad(_timeout: bool) -> void:
	pass


func _time_up() -> void:
	_finish(false, "Ci hai messo troppo.\nLa mamma si e' stancata di aspettare\ne ha chiamato la nonna. Anche lei e' in Paradiso.")


func _finish(win: bool, msg: String) -> void:
	if state == S.OVER:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if mui != null:
		mui.crosshair = false
		mui.hint = ""
		mui.usa_txt = ""
	msg = tr(msg)
	if not win:
		tries -= 1
		if mui != null:
			mui.tries = tries
		if tries > 0:
			Commedia.salva({"tentativi": tries})
			msg += "\n\n" + (tr("Ti resta 1 tentativo contro la mamma.") if tries == 1 else tr("Ti restano %d tentativi contro la mamma.") % tries)
		else:
			Commedia.salva({"tentativi": 3})
			tries = 3
			msg += "\n\n" + tr("Tentativi finiti: si riprova la mamma, con 3 tentativi.")
	else:
		Commedia.salva({"tentativi": 3})
	_finish_base(win, msg)


# ------------------------------------------------------------ il risveglio

func _costruisci_stanza() -> void:
	# la tua camera, al mattino: sei sdraiato a letto, la mamma sulla porta
	stanza = Node3D.new()
	stanza.position = Vector3(500, 0, 0)
	add_child(stanza)
	sun.visible = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.fog_enabled = false
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.35
	env.glow_hdr_threshold = 1.2
	var muro := Forme.mat("stanza_muro", "", {"albedo_color": Color(0.78, 0.84, 0.9), "roughness": 0.85})
	var pav := Forme.mat("stanza_pav", "rovere", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5)})
	var soff := Forme.mat("stanza_soffitto", "", {"albedo_color": Color(0.93, 0.92, 0.9), "roughness": 0.9})
	var W := 3.6
	var L := 4.2
	var H := 2.8
	Forme.mi(stanza, Forme.box(W, 0.1, L), pav, Vector3(0, -0.05, 0))
	Forme.mi(stanza, Forme.box(W, 0.1, L), soff, Vector3(0, H + 0.05, 0))
	Forme.mi(stanza, Forme.box(0.1, H, L), muro, Vector3(-W * 0.5, H * 0.5, 0))
	Forme.mi(stanza, Forme.box(W, H, 0.1), muro, Vector3(0, H * 0.5, -L * 0.5))
	# parete con la finestra (sinistra del letto: luce del mattino)
	Forme.mi(stanza, Forme.box(0.1, H, 1.2), muro, Vector3(W * 0.5, H * 0.5, -1.5))
	Forme.mi(stanza, Forme.box(0.1, H, 1.4), muro, Vector3(W * 0.5, H * 0.5, 1.4))
	Forme.mi(stanza, Forme.box(0.1, 0.9, 1.6), muro, Vector3(W * 0.5, 0.45, -0.1))
	Forme.mi(stanza, Forme.box(0.1, 0.5, 1.6), muro, Vector3(W * 0.5, H - 0.25, -0.1))
	var vetro := Forme.mat("stanza_finestra", "", {"albedo_color": Color(1.0, 0.96, 0.88), "emission_enabled": true, "emission": Color(1.0, 0.93, 0.8), "emission_energy_multiplier": 2.2, "liscio": true})
	Forme.mi(stanza, Forme.box(0.04, 1.4, 1.6), vetro, Vector3(W * 0.5 + 0.03, 1.6, -0.1))
	var tapp := Forme.mat("stanza_tapparella", "persiana", {"albedo_color": Color(0.9, 0.88, 0.82)})
	Forme.mi(stanza, Forme.box(0.03, 0.55, 1.6), tapp, Vector3(W * 0.5 - 0.03, 2.03, -0.1))
	# parete della porta (in fondo, davanti ai piedi del letto)
	Forme.mi(stanza, Forme.box(1.2, H, 0.1), muro, Vector3(-W * 0.5 + 0.6, H * 0.5, L * 0.5))
	Forme.mi(stanza, Forme.box(1.5, H, 0.1), muro, Vector3(W * 0.5 - 0.75, H * 0.5, L * 0.5))
	Forme.mi(stanza, Forme.box(0.9, 0.7, 0.1), muro, Vector3(-W * 0.5 + 1.65, H - 0.35, L * 0.5))
	var legno := Forme.mat("stanza_porta", "legno", {"albedo_color": Color(1.0, 0.95, 0.9)})
	var anta := Node3D.new()
	anta.position = Vector3(-W * 0.5 + 1.2, 0, L * 0.5)
	stanza.add_child(anta)
	Forme.mi(anta, Forme.box(0.9, 2.1, 0.04), legno, Vector3(0.45, 1.05, 0))
	anta.rotation.y = 1.6
	# corridoio illuminato dietro la porta
	var corr := OmniLight3D.new()
	Forme.put(corr, {"light_color": Color(1.0, 0.88, 0.7), "light_energy": 1.4, "omni_range": 4.0, "shadow_enabled": false})
	corr.position = Vector3(-W * 0.5 + 1.65, 1.8, L * 0.5 + 1.0)
	stanza.add_child(corr)
	Forme.mi(stanza, Forme.box(2.0, 0.1, 2.0), pav, Vector3(-W * 0.5 + 1.65, -0.05, L * 0.5 + 1.0))
	Forme.mi(stanza, Forme.box(2.0, H, 0.1), muro, Vector3(-W * 0.5 + 1.65, H * 0.5, L * 0.5 + 2.0))
	# il letto (ci sei dentro): testiera contro la parete di fondo
	var cop := Forme.mat("stanza_piumone", "copriletto", {"albedo_color": Color(0.75, 0.85, 1.0), "uv1_scale": Vector3(2, 2, 2)})
	var lenz := Forme.mat("stanza_lenzuolo", "lino", {"albedo_color": Color(1.05, 1.05, 1.08), "uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	Forme.mi(stanza, Forme.rbox(1.0, 0.45, 2.0, 0.06), legno, Vector3(0.6, 0.22, -1.05))
	Forme.mi(stanza, Forme.rbox(0.95, 0.18, 1.95, 0.08), lenz, Vector3(0.6, 0.52, -1.05))
	Forme.mi(stanza, Forme.rbox(0.98, 0.22, 1.35, 0.1), cop, Vector3(0.6, 0.62, -0.7))
	Forme.mi(stanza, Forme.rbox(0.6, 0.14, 0.38, 0.07), lenz, Vector3(0.6, 0.7, -1.82))
	Forme.mi(stanza, Forme.box(1.0, 1.0, 0.06), legno, Vector3(0.6, 0.8, -2.05))
	# armadio, comodino con la sveglia, poster
	Forme.mi(stanza, Forme.rbox(1.0, 2.2, 0.6, 0.02), legno, Vector3(-W * 0.5 + 0.35, 1.1, -0.9), Vector3(0, 90, 0))
	Forme.mi(stanza, Forme.rbox(0.45, 0.5, 0.4, 0.02), legno, Vector3(1.45, 0.25, -1.8))
	var sveglia := Forme.mat("stanza_sveglia", "", {"albedo_color": Color(0.1, 0.1, 0.1), "emission_enabled": true, "emission": Color(1.0, 0.15, 0.1), "emission_energy_multiplier": 1.5, "liscio": true})
	Forme.mi(stanza, Forme.rbox(0.18, 0.1, 0.08, 0.02), sveglia, Vector3(1.45, 0.56, -1.8), Vector3(0, -30, 0))
	var orario := Label3D.new()
	Forme.put(orario, {"text": "7:42", "font_size": 48, "pixel_size": 0.0016, "modulate": Color(1.0, 0.25, 0.2), "outline_size": 0, "position": Vector3(1.43, 0.565, -1.75), "rotation_degrees": Vector3(0, -30, 0)})
	stanza.add_child(orario)
	var poster := Forme.mat("stanza_poster", "quadro2", {})
	Forme.mi(stanza, Forme.box(0.7, 1.0, 0.02), poster, Vector3(0.0, 1.7, -L * 0.5 + 0.06))
	# luce del mattino dalla finestra
	var sole := SpotLight3D.new()
	Forme.put(sole, {"light_color": Color(1.0, 0.9, 0.75), "light_energy": 6.0, "spot_range": 7.0, "spot_angle": 50.0, "shadow_enabled": true})
	stanza.add_child(sole)
	sole.global_transform = Transform3D(Basis.looking_at(Vector3(-0.8, -0.45, -0.2), Vector3.UP), stanza.global_position + Vector3(W * 0.5 + 0.6, 2.4, -0.1))
	var amb := OmniLight3D.new()
	Forme.put(amb, {"light_color": Color(0.9, 0.92, 1.0), "light_energy": 0.5, "omni_range": 6.0, "shadow_enabled": false, "position": Vector3(0, 2.3, 0)})
	stanza.add_child(amb)
	# la mamma sulla porta
	var mm := Ragazza.new()
	mm.variant = "mamma"
	mm.modello = "mamma"
	mm.modello_piedi = true
	mm.position = Vector3(-W * 0.5 + 1.65, 0, L * 0.5 - 0.35)
	mm.rotation.y = PI
	stanza.add_child(mm)
	mm.set_mode("urla")
	mamma_letto = mm
	cam.fov = 70.0
	cam.attributes = null
	# nella camera da letto: niente mano col telefono, niente HUD della battaglia
	hand.get_parent().visible = false
	hud.visible = false
	Pausa.stop()
	if front_light != null:
		front_light.visible = false
	shout_label.visible = false


func _anima_letto(delta: float) -> void:
	fine_t += delta
	var k := fine_t - 5.0
	mui.fade = clampf(1.0 - k * 2.0, 0.0, 1.0)
	# gli occhi si aprono a fatica: due battiti, poi aperti
	var o := 0.0
	if k < 1.0:
		o = 0.0
	elif k < 1.6:
		o = smoothstep(1.0, 1.6, k) * 0.35
	elif k < 1.9:
		o = 0.35 * (1.0 - smoothstep(1.6, 1.9, k))
	elif k < 2.6:
		o = smoothstep(1.9, 2.6, k) * 0.7
	elif k < 2.8:
		o = 0.7 - 0.5 * sin((k - 2.6) / 0.2 * PI)
	else:
		o = minf(1.0, 0.7 + (k - 2.8) * 0.6)
	mui.occhi = o
	# sdraiato, guardi il soffitto; poi giri la testa verso la porta
	var eye := stanza.global_position + Vector3(0.6, 0.86, -1.65)
	var su := stanza.global_position + Vector3(0.6, 2.8, -1.0)
	var porta := stanza.global_position + Vector3(-1.8 + 1.65, 1.45, 2.1 - 0.35)
	var g := smoothstep(3.4, 4.4, k)
	var dove := su.lerp(porta, g)
	var sh := Vector3(sin(t * 47.0), sin(t * 53.0), 0) * 0.015 * smoothstep(3.0, 3.3, k) * (1.0 - smoothstep(5.0, 6.0, k))
	cam.global_transform = Transform3D(Basis.looking_at(dove - eye, Vector3.UP), eye + sh)
	if k >= 3.0 and not bool(get_meta("urlato", false)):
		set_meta("urlato", true)
		Forme.sfx(self, "mamma_arrabbiata_1.wav", 4.0)
		hud.say(tr("Mamma"), tr("ALZATI CHE E' TARDI!!! SONO LE SETTE E MEZZA!!! E HAI LA SVEGLIA CHE SUONA DA UN'ORA!!!"), MOM_COL)
		var lb := Label3D.new()
		Forme.put(lb, {"text": tr("ALZATI CHE E' TARDI!!!"), "font": load("res://assets/font/Poppins-Bold.ttf"), "font_size": 90, "pixel_size": 0.0022, "outline_size": 22,
			"modulate": Color(1.0, 0.3, 0.45), "outline_modulate": Color(0.1, 0, 0.03), "billboard": BaseMaterial3D.BILLBOARD_ENABLED, "no_depth_test": true})
		stanza.add_child(lb)
		lb.position = Vector3(-1.8 + 1.65, 2.25, 2.1 - 0.5)
	if mamma_letto != null:
		mamma_letto.look_target = eye
	if k >= 7.5 and state != S.OVER:
		hud.visible = true
		if not colpito:
			Obiettivi.sblocca("ACH_PARADISO_INTATTO")
		_finish(true, win_text)


# ================================================================ costruzione: arena

func _shaders() -> void:
	tele_sh = Shader.new()
	tele_sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int kind = 0;
uniform vec4 dims = vec4(1.4, 3.5, 0.0, 0.0);
uniform float fill = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float edge;
	float inside;
	if (kind == 0) {
		vec2 d = dims.xy - abs(lp.xz);
		edge = min(d.x, d.y);
		inside = (lp.z + dims.y) / (2.0 * dims.y);
	} else {
		float r = length(lp.xz);
		edge = dims.x - r;
		inside = r / dims.x;
	}
	if (edge < 0.0) discard;
	float rim = 1.0 - smoothstep(0.0, 0.14, edge);
	float body = 0.16 + 0.06 * sin(TIME * 14.0);
	float f = step(inside, fill) * 0.3;
	float stripes = 0.07 * step(0.5, fract((lp.x + lp.z) * 1.1 - TIME * 2.5));
	ALBEDO = vec3(0.95, 0.06, 0.05);
	ALPHA = clamp(rim * 0.9 + body + f + stripes, 0.0, 0.92);
}
"""
	onda_sh = Shader.new()
	onda_sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.45, 0.7);
uniform float forza = 1.0;
uniform sampler2D fumo : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	float v = UV.y;
	// un muro di polvere e aria che ribolle: denso in basso, si strappa in alto
	float n1 = texture(fumo, vec2(UV.x * 9.0 + TIME * 0.12, v * 0.8 - TIME * 0.7)).a;
	float n2 = texture(fumo, vec2(UV.x * 17.0 - TIME * 0.2, v * 1.5 - TIME * 1.3)).a;
	float n = clamp(n1 * 1.3 + n2 * 0.9, 0.0, 1.0);
	float dens = pow(1.0 - v, 1.3) * (0.25 + 0.75 * n) + smoothstep(0.18, 0.0, v) * 0.5;
	// volume: in basso scuro (ombra), in alto chiaro (luce del sole), il colore della rabbia dentro
	vec3 chiaro = vec3(0.72, 0.6, 0.6);
	vec3 scuro = mix(vec3(0.32, 0.22, 0.24), col * 0.45, 0.5);
	ALBEDO = mix(scuro, chiaro, clamp(v * 0.9 + n * 0.35, 0.0, 1.0));
	ALPHA = clamp(dens * forza * 1.15, 0.0, 0.95);
}
"""
	suolo_onda_sh = Shader.new()
	suolo_onda_sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.45, 0.7);
uniform float forza = 1.0;
uniform sampler2D fumo : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float a = atan(q.y, q.x);
	float n = texture(fumo, vec2(a * 1.5, d * 1.5 - TIME * 0.5)).a;
	float n2 = texture(fumo, q * 2.3 + vec2(TIME * 0.03, 0.0)).a;
	// il fronte: un rotolo di polvere chiara, frastagliato; la scia: petali schiacciati e polvere che si posa
	float fronte = smoothstep(0.78 - 0.12 * n, 0.94, d) * smoothstep(1.0, 0.94, d);
	float scia = smoothstep(0.2, 0.92, d) * smoothstep(1.0, 0.9, d) * (0.3 + 0.7 * n2);
	vec3 c = mix(vec3(0.62, 0.5, 0.5), col * 0.6, 0.3);
	ALBEDO = mix(c * 0.6, c, fronte);
	ALPHA = clamp((fronte * (0.5 + 0.5 * n) * 0.95 + scia * 0.35) * forza, 0.0, 0.95);
}
"""
	raggio_sh = Shader.new()
	raggio_sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.85, 0.35);
uniform float forza = 1.0;
uniform float alto = 14.0;
varying float ly;
void vertex() { ly = VERTEX.y / alto + 0.5; }
void fragment() {
	// forte alla base, sfuma verso l'alto (niente anello in cima)
	float c = pow(abs(dot(NORMAL, VIEW)), 2.0);
	float h = pow(1.0 - clamp(ly, 0.0, 1.0), 2.2);
	float pulse = 0.8 + 0.2 * sin(TIME * 4.0 + UV.y * 10.0);
	// da lontano si vede (ti dice dov'e' la cosa), da vicino sparisce (non acceca)
	vec3 base = NODE_POSITION_WORLD;
	float d = length(CAMERA_POSITION_WORLD.xz - base.xz);
	float vicino = smoothstep(2.5, 9.0, d);
	ALBEDO = col * c * h * pulse * forza * 0.75 * vicino;
}
"""
	# l'anello delle onde: una fascia verticale di raggio 1 e altezza 1 (si scala)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 96
	for i in N:
		var a0 := TAU * float(i) / float(N)
		var a1 := TAU * float(i + 1) / float(N)
		var p00 := Vector3(cos(a0), 0, sin(a0))
		var p10 := Vector3(cos(a1), 0, sin(a1))
		var u0 := float(i) / float(N)
		var u1 := float(i + 1) / float(N)
		for q in [[p00, u0, 0.0], [p10, u1, 0.0], [p10 + Vector3.UP, u1, 1.0], [p00, u0, 0.0], [p10 + Vector3.UP, u1, 1.0], [p00 + Vector3.UP, u0, 1.0]]:
			st.set_uv(Vector2(q[1], q[2]))
			st.set_normal((q[0] as Vector3) * Vector3(1, 0, 1))
			st.add_vertex(q[0])
	onda_mesh = st.commit()


func _sky_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type sky;
uniform float rabbia = 0.0;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * n3(p); p = p * 2.03 + vec3(1.7, -2.3, 0.9); a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	vec3 sd = normalize(-LIGHT0_DIRECTION);
	float y = d.y;
	// alba in Paradiso: rosa e pesca all'orizzonte, lilla in alto
	vec3 zen = mix(vec3(0.24, 0.24, 0.58), vec3(0.38, 0.1, 0.2), rabbia);
	vec3 hor = mix(vec3(1.0, 0.6, 0.55), vec3(1.0, 0.35, 0.2), rabbia);
	vec3 col = mix(hor, zen, pow(clamp(y, 0.0, 1.0), 0.55));
	col = mix(col, vec3(0.95, 0.68, 0.66), smoothstep(0.05, -0.25, y));
	// nuvole alte, sottili, accese dal sole
	vec2 cp = d.xz / max(y + 0.15, 0.05);
	float cn = fbm(vec3(cp * 0.6, TIME * 0.01));
	float nub = smoothstep(0.5, 0.8, cn) * smoothstep(0.0, 0.25, y) * (1.0 - smoothstep(0.6, 0.95, y));
	float sdot = max(dot(d, sd), 0.0);
	vec3 nubcol = mix(vec3(1.0, 0.86, 0.9), vec3(1.0, 0.75, 0.55), pow(sdot, 3.0));
	col = mix(col, nubcol * 1.15, nub * 0.8);
	// il sole e il suo alone dorato
	col += vec3(1.0, 0.75, 0.5) * pow(sdot, 8.0) * 0.6 + vec3(1.0, 0.85, 0.6) * pow(sdot, 64.0) * 1.2;
	col += vec3(1.0, 0.95, 0.85) * smoothstep(0.9993, 0.9997, sdot) * 6.0;
	COLOR = col;
}
"""
	return s


func _petalo_mat(chiave: String, base: Color, punta: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 base_col;
uniform vec3 punta_col;
uniform float vene = 1.0;
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = VERTEX; }
void fragment() {
	// petalo: dalla base dorata alla punta rosata, venature sottili lungo il petalo, bordi traslucidi
	float along = clamp(lp.x * 0.5 + 0.5, 0.0, 1.0);
	vec3 c = mix(base_col, punta_col, smoothstep(0.1, 0.9, along));
	float v = abs(sin(lp.z * 38.0 + n(lp.xz * 3.0) * 4.0));
	c *= 1.0 - vene * 0.06 * smoothstep(0.85, 1.0, v);
	c *= 0.94 + 0.08 * n(lp.xz * 9.0);
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	SSS_STRENGTH = 0.6;
	BACKLIGHT = vec3(1.0, 0.75, 0.75) * 0.45;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
"""
	m.shader = sh
	m.set_shader_parameter("base_col", Vector3(base.r, base.g, base.b))
	m.set_shader_parameter("punta_col", Vector3(punta.r, punta.g, punta.b))
	return m


func _build_rosa() -> void:
	# il pavimento: il cuore della Candida Rosa, un disco di petali bianchi stretti uno sull'altro
	var pav := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { s += a * n(p); p *= 2.07; a *= 0.5; } return s; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(wp.xz);
	float a = atan(wp.z, wp.x);
	// petali che si sovrappongono a spirale: ognuno ha un bordo leggermente piu' scuro (l'ombra di quello sopra)
	float k = a * 9.0 / 6.2832 + r * 0.22;
	float id = floor(k);
	float f = fract(k);
	float bordo = smoothstep(0.0, 0.08, f) * (0.9 + 0.1 * smoothstep(0.3, 1.0, f));
	float vena = abs(sin(a * 140.0 + fbm(wp.xz * 0.7) * 6.0));
	vec3 c = mix(vec3(0.9, 0.74, 0.55), vec3(0.88, 0.76, 0.78), smoothstep(1.0, 9.0, r));
	c = mix(c, vec3(0.92, 0.66, 0.74), 0.3 * fbm(wp.xz * 0.15 + id));
	c *= 0.86 + 0.14 * bordo;
	c *= 1.0 - 0.035 * smoothstep(0.9, 1.0, vena);
	c *= 0.95 + 0.07 * fbm(wp.xz * 4.0);
	ALBEDO = c;
	ROUGHNESS = 0.6 - 0.1 * fbm(wp.xz * 2.0);
	SPECULAR = 0.3;
	SSS_STRENGTH = 0.3;
	NORMAL_MAP = vec3(0.5 + 0.06 * (fbm(wp.xz * 5.0 + 1.3) - 0.5), 0.5 + 0.06 * (fbm(wp.xz * 5.0 - 2.1) - 0.5), 1.0);
}
"""
	pav.shader = sh
	var disco := Forme.cyl(MB_R + 1.5, MB_R + 0.5, 1.2, 96)
	Forme.mi(self, disco, pav, Vector3(0, -0.6, 0))
	# la corona di petali che sale tutto intorno (come uno stadio): fa da bordo dell'arena
	var pet := SphereMesh.new()
	Forme.put(pet, {"radius": 1.0, "height": 2.0, "radial_segments": 40, "rings": 20})
	for row in 4:
		var tr_ := float(row) / 3.0
		var m := _petalo_mat("rosa_%d" % row, Color(1.0, 0.78, 0.5).lerp(Color(0.95, 0.8, 0.8), tr_), Color(0.98, 0.72, 0.8).lerp(Color(0.9, 0.6, 0.75), tr_))
		var n := 16 + row * 6
		var r := MB_R + 2.5 + float(row) * 6.5
		for j in n:
			var a := float(j) / float(n) * TAU + float(row) * 0.37
			var lunghezza := 4.5 + float(row) * 2.2
			var p := Vector3(cos(a) * r, -0.5 + float(row) * 2.6, sin(a) * r)
			var mi := Forme.mi(self, pet, m, p, Vector3.ZERO, Vector3(lunghezza, 0.35 + float(row) * 0.1, 2.2 + float(row) * 0.7))
			# il petalo punta verso fuori e si alza
			mi.rotation = Vector3(0, -a, 0)
			mi.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(18.0 + float(row) * 9.0))
	# al centro, lontano sotto i piedi, il bottone d'oro della rosa (si vede dalle fessure del bordo)
	# colonne di luce lontane (i cieli sotto, che salgono)
	for k in 7:
		var a2 := float(k) / 7.0 * TAU + 0.3
		var b := MeshInstance3D.new()
		b.mesh = _tubo(3.0, 5.0, 220.0)
		var bm := ShaderMaterial.new()
		bm.shader = raggio_sh
		bm.set_shader_parameter("col", Vector3(1.0, 0.85, 0.75))
		bm.set_shader_parameter("forza", 0.12)
		bm.set_shader_parameter("alto", 220.0)
		b.material_override = bm
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		b.position = Vector3(cos(a2) * 140.0, 20.0, sin(a2) * 140.0)


func _build_arredi() -> void:
	# il Paradiso della mamma: arredato da lei. Quadri di famiglia, bucato steso, la moka, il ferro da stiro...
	var oro := Forme.mat("cornice_oro", "", {"albedo_color": Color(0.95, 0.72, 0.32), "metallic": 1.0, "roughness": 0.3})
	# 1) quadri di famiglia che galleggiano intorno all'arena, girati verso il centro
	for k in 7:
		var a := float(k) / 7.0 * TAU + 0.45
		var rr := 23.0 + float(k % 3) * 3.0
		var q := Node3D.new()
		add_child(q)
		var w := 2.6 + float(k % 2) * 0.8
		var h := w * 1.3
		Forme.mi(q, Forme.rbox(w + 0.35, h + 0.35, 0.16, 0.05), oro)
		var foto := Forme.mat("foto_famiglia_%d" % (k % 3), "quadro%d" % (1 + k % 3), {"roughness": 0.35, "emission_enabled": true, "emission": Color(1, 1, 1), "emission_energy_multiplier": 0.12})
		foto.emission_texture = foto.albedo_texture
		Forme.mi(q, Forme.box(w, h, 0.02), foto, Vector3(0, 0, 0.08))
		var p := Vector3(cos(a) * rr, 5.0 + float(k % 3) * 2.2, sin(a) * rr)
		q.position = p
		q.look_at(Vector3(0, p.y - 1.5, 0), Vector3.UP)
		q.rotate_object_local(Vector3.UP, PI)
		volanti.append({"n": q, "p": p, "ph": float(k) * 1.7, "rot": 0.0, "giu": 0.25})
	# 2) i fili del bucato tra due pali (sul primo giro di petali), lenzuola e calzini al vento
	lenzuola_sh = Shader.new()
	lenzuola_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(1.0);
uniform float fase = 0.0;
void vertex() {
	// appeso in alto (UV.y = 0), il vento lo gonfia sempre di piu' verso il basso
	float k = UV.y;
	VERTEX.z += sin(TIME * 2.2 + fase + VERTEX.x * 1.7) * 0.22 * k + 0.18 * k * k;
	VERTEX.x += sin(TIME * 1.6 + fase) * 0.04 * k;
}
void fragment() {
	ALBEDO = texture(tex, UV * vec2(2.0, 2.0)).rgb * tinta;
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.35);
}
"""
	var legno := Forme.mat("palo_bucato", "rovere", {"albedo_color": Color(1.1, 1.0, 0.9), "uv1_triplanar": true})
	var filo := Forme.mat("filo_bucato", "", {"albedo_color": Color(0.9, 0.9, 0.92), "roughness": 0.6})
	var colori := [Color(1, 1, 1), Color(0.75, 0.85, 1.0), Color(1.0, 0.8, 0.85), Color(1.0, 0.95, 0.7), Color(0.8, 1.0, 0.85)]
	for k in 3:
		var a := float(k) / 3.0 * TAU + 1.1
		var r := MB_R + 3.0
		var a2 := a + 0.42
		var p1 := Vector3(cos(a) * r, 0, sin(a) * r)
		var p2 := Vector3(cos(a2) * r, 0, sin(a2) * r)
		for pp in [p1, p2]:
			Forme.mi(self, Forme.cyl(0.08, 0.1, 4.6, 10), legno, pp + Vector3(0, 1.8, 0))
			Forme.mi(self, Forme.cyl(0.05, 0.05, 0.9, 8), legno, pp + Vector3(0, 4.0, 0), Vector3(0, 0, 90))
		var a_ := p1 + Vector3(0, 4.05, 0)
		var b_ := p2 + Vector3(0, 4.05, 0)
		var path := []
		for i in 11:
			var t := float(i) / 10.0
			path.append(a_.lerp(b_, t) + Vector3(0, -0.45 * sin(t * PI), 0))
		Forme.mi(self, Forme.tube("", path, 0.015, 6), filo)
		# panni appesi
		var lungo := a_.distance_to(b_)
		var dirx := (b_ - a_).normalized()
		var x := 0.6
		var j := 0
		while x < lungo - 0.8:
			var calza := (j % 3 == 2)
			var pw := 0.25 if calza else rng.randf_range(1.0, 1.8)
			var ph := 0.6 if calza else rng.randf_range(1.3, 2.0)
			var t2 := (x + pw * 0.5) / lungo
			var top := a_.lerp(b_, t2) + Vector3(0, -0.45 * sin(t2 * PI), 0)
			var qm := PlaneMesh.new()
			Forme.put(qm, {"size": Vector2(pw, ph), "subdivide_width": 6, "subdivide_depth": 10, "orientation": PlaneMesh.FACE_Z})
			var sm := ShaderMaterial.new()
			sm.shader = lenzuola_sh
			sm.set_shader_parameter("tex", Forme.tex("lino_a.jpg"))
			var col: Color = colori[(j + k) % colori.size()]
			sm.set_shader_parameter("tinta", Vector3(col.r, col.g, col.b))
			sm.set_shader_parameter("fase", float(j) * 1.3)
			var mi := MeshInstance3D.new()
			mi.mesh = qm
			mi.material_override = sm
			add_child(mi)
			mi.global_transform = Transform3D(Basis(dirx, Vector3.UP, dirx.cross(Vector3.UP)), top + Vector3(0, -ph * 0.5, 0))
			# mollette
			for m in [-0.4, 0.4]:
				Forme.mi(self, Forme.box(0.03, 0.08, 0.025), Forme.mat("molletta", "", {"albedo_color": Color(0.3, 0.75, 1.0), "roughness": 0.4}), top + dirx * pw * float(m) + Vector3(0, 0.0, 0))
			x += pw + 0.25
			j += 1
	# 3) la casa che vola: moka, ferro da stiro, mestolo, scolapasta, giganti, lontani nel cielo
	var acciaio := Forme.mat("moka_acciaio", "acciaio", {"albedo_color": Color(0.78, 0.78, 0.8), "metallic": 1.0, "roughness": 0.28, "uv1_triplanar": true})
	var nero := Forme.mat("moka_manico", "", {"albedo_color": Color(0.05, 0.05, 0.05), "roughness": 0.5})
	var plastica := Forme.mat("ferro_plastica", "", {"albedo_color": Color(0.35, 0.65, 0.95), "roughness": 0.35})
	var rovere := Forme.mat("mestolo_legno", "rovere", {"albedo_color": Color(1.15, 1.0, 0.85), "uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	var rosso := Forme.mat("scolapasta", "", {"albedo_color": Color(0.9, 0.15, 0.12), "roughness": 0.3, "metallic": 0.1})
	for k in 5:
		var o := Node3D.new()
		add_child(o)
		match k:
			0, 4:
				# moka (ottagonale), 3 m
				Forme.mi(o, Forme.cyl(0.75, 0.95, 1.2, 8), acciaio, Vector3(0, 0.6, 0))
				Forme.mi(o, Forme.cyl(0.55, 0.55, 0.15, 8), acciaio, Vector3(0, 1.27, 0))
				Forme.mi(o, Forme.cyl(0.95, 0.7, 1.4, 8), acciaio, Vector3(0, 2.05, 0))
				Forme.mi(o, Forme.cyl(0.1, 0.75, 0.35, 8), acciaio, Vector3(0, 2.9, 0))
				Forme.mi(o, Forme.sphere(0.14, 10), nero, Vector3(0, 3.1, 0))
				Forme.mi(o, Forme.rbox(0.25, 1.3, 0.3, 0.1), nero, Vector3(-1.15, 2.0, 0), Vector3(0, 0, -8))
				Forme.mi(o, Forme.cyl(0.04, 0.22, 0.55, 8), acciaio, Vector3(0.95, 2.55, 0), Vector3(0, 0, -50))
			1:
				# ferro da stiro
				Forme.mi(o, Forme.rbox(1.4, 0.35, 2.6, 0.12), acciaio, Vector3(0, 0.17, 0))
				Forme.mi(o, Forme.rbox(1.2, 0.7, 2.2, 0.3), plastica, Vector3(0, 0.6, -0.1))
				Forme.mi(o, Forme.rbox(0.3, 0.9, 1.6, 0.14), plastica, Vector3(0, 1.3, -0.3))
			2:
				# mestolo di legno
				Forme.mi(o, Forme.cyl(0.12, 0.16, 4.0, 12), rovere, Vector3(0, 2.2, 0))
				Forme.mi(o, Forme.sphere(0.7, 18), rovere, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.45, 1.25))
			3:
				# scolapasta rosso coi buchi (i buchi sono pallini scuri)
				var sc := Forme.sphere(1.0, 20)
				Forme.mi(o, sc, rosso, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.3, 0.8, 1.3))
				Forme.mi(o, Forme.cyl(1.35, 1.35, 0.12, 24), rosso, Vector3(0, 0.0, 0))
				for i in 14:
					var aa := float(i) / 14.0 * TAU
					Forme.mi(o, Forme.sphere(0.07, 6), nero, Vector3(cos(aa) * 1.12, -0.35, sin(aa) * 1.12), Vector3.ZERO, Vector3(1, 0.4, 1), false)
		var ang := float(k) / 5.0 * TAU + 0.2
		var dist := 42.0 + float(k % 2) * 10.0
		var pos := Vector3(cos(ang) * dist, 10.0 + float(k) * 2.5, sin(ang) * dist)
		o.position = pos
		o.scale = Vector3.ONE * (1.6 + float(k % 3) * 0.4)
		o.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		volanti.append({"n": o, "p": pos, "ph": float(k) * 2.1, "rot": 0.08 + 0.04 * float(k % 2), "giu": 0.9})
	# 4) petali staccati sparsi sul pavimento
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := SphereMesh.new()
	Forme.put(pm, {"radius": 0.5, "height": 1.0, "radial_segments": 10, "rings": 4})
	mm.mesh = pm
	mm.instance_count = 260
	for i in mm.instance_count:
		var rr2 := sqrt(rng.randf()) * (MB_R - 0.6)
		var aa2 := rng.randf() * TAU
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.14, 0.26), 0.018, rng.randf_range(0.09, 0.15)))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(aa2) * rr2, 0.008, sin(aa2) * rr2)))
		mm.set_instance_color(i, Color(1.0, 0.78, 0.84).lerp(Color(1.0, 0.97, 0.95), rng.randf()))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Forme.mat("petali_sparsi", "", {"albedo_color": Color(1, 1, 1), "vertex_color_use_as_albedo": true, "roughness": 0.65, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.3})
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _build_nuvole_mare() -> void:
	# il mare di nuvole rosa sotto la rosa
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 6; i++) { s += a * n(p); p = p * 2.03 + vec2(1.3, -0.7); a *= 0.5; } return s; }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float c = fbm(wp.xz * 0.012 + vec2(TIME * 0.004, 0.0));
	VERTEX.y += c * 26.0;
	wp.y += c * 26.0;
}
void fragment() {
	float c = fbm(wp.xz * 0.012 + vec2(TIME * 0.004, 0.0));
	float d = fbm(wp.xz * 0.05 - vec2(0.0, TIME * 0.01));
	float alto = smoothstep(0.35, 0.75, c);
	vec3 ombra = vec3(0.5, 0.38, 0.6);
	vec3 luce = vec3(1.0, 0.8, 0.8);
	vec3 col = mix(ombra, luce, alto * 0.8 + d * 0.3);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = vec3(0.6, 0.45, 0.5);
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	ALPHA = 1.0;
	EMISSION = col * 0.18;
}
"""
	m.shader = sh
	var piano := PlaneMesh.new()
	Forme.put(piano, {"size": Vector2(1600, 1600), "subdivide_width": 160, "subdivide_depth": 160})
	var mi := MeshInstance3D.new()
	mi.mesh = piano
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = Vector3(0, -48, 0)
	# qualche nuvolone vicino, morbido, sotto il bordo della rosa
	var nm := ShaderMaterial.new()
	var nsh := Shader.new()
	nsh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n(vec3 x) { vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fr = abs(dot(NORMAL, VIEW));
	float nn = n(wp * 0.08 + vec3(0.0, TIME * 0.02, 0.0)) * 0.6 + n(wp * 0.25) * 0.4;
	ALBEDO = mix(vec3(0.75, 0.62, 0.8), vec3(1.0, 0.9, 0.92), clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0));
	ALPHA = smoothstep(0.1, 0.6, fr) * (0.55 + 0.45 * nn);
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.5, 0.4, 0.45);
}
"""
	nm.shader = nsh
	var sf := Forme.sphere(1.0, 24)
	for k in 26:
		var a := float(k) / 26.0 * TAU + rng.randf() * 0.2
		var r := rng.randf_range(42.0, 90.0)
		var c := Vector3(cos(a) * r, rng.randf_range(-28.0, -12.0), sin(a) * r)
		for j in 4:
			var mi2 := MeshInstance3D.new()
			mi2.mesh = sf
			mi2.material_override = nm
			mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi2)
			var s := rng.randf_range(6.0, 13.0)
			mi2.position = c + Vector3(rng.randf_range(-9, 9), rng.randf_range(-2, 4), rng.randf_range(-9, 9))
			mi2.scale = Vector3(s * 1.4, s * 0.7, s * 1.2)


func _build_polline() -> void:
	# polline dorato che galleggia sull'arena
	var d := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	Forme.put(m, {"albedo_color": Color(1.0, 0.85, 0.5, 0.8), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true,
		"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("scintilla.png")})
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.material = m
	d.mesh = q
	Forme.put(d, {"amount": 260, "lifetime": 9.0, "preprocess": 9.0, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(MB_R, 3.0, MB_R),
		"direction": Vector3(0.2, 1, 0), "spread": 40.0, "initial_velocity_min": 0.05, "initial_velocity_max": 0.25, "gravity": Vector3(0, 0.02, 0),
		"scale_amount_min": 0.5, "scale_amount_max": 1.5})
	add_child(d)
	d.position = Vector3(0, 3.0, 0)


# ================================================================ costruzione: le cose

func _raggio(p: Vector3, col: Color, parent: Node = null, larghezza: float = 1.0) -> Node3D:
	var n := Node3D.new()
	if parent == null:
		add_child(n)
	else:
		parent.add_child(n)
	n.global_position = p
	var b := MeshInstance3D.new()
	b.mesh = _tubo(0.55 * larghezza, 0.75 * larghezza, 14.0)
	var bm := ShaderMaterial.new()
	bm.shader = raggio_sh
	bm.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	b.material_override = bm
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = Vector3(0, 7.0, 0)
	n.add_child(b)
	var l := OmniLight3D.new()
	Forme.put(l, {"light_color": col.lerp(Color.WHITE, 0.5), "light_energy": 0.3, "omni_range": 2.5, "shadow_enabled": false})
	l.position = Vector3(0, 1.0, 0)
	n.add_child(l)
	return n


func _tubo(r_top: float, r_bot: float, h: float) -> CylinderMesh:
	# cilindro senza tappi (i raggi di luce: dall'alto non si vede il cerchio)
	var c := CylinderMesh.new()
	Forme.put(c, {"top_radius": r_top, "bottom_radius": r_bot, "height": h, "radial_segments": 20, "rings": 1, "cap_top": false, "cap_bottom": false})
	return c


func _segnale(p: Vector3, col: Color, larghezza: float) -> Node3D:
	return _raggio(p, col, null, larghezza)


func _tel_mesh(parent: Node3D, s: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var nero := Forme.mat("tel_corpo", "", {"albedo_color": Color(0.06, 0.06, 0.07), "metallic": 0.5, "roughness": 0.3})
	var schermo := Forme.mat("tel_schermo", "schermo", {"emission_enabled": true, "emission_texture": Forme.tex("schermo_a.jpg"), "emission": Color(1, 1, 1), "emission_energy_multiplier": 0.3, "roughness": 0.1})
	Forme.mi(n, Forme.rbox(0.075 * s, 0.155 * s, 0.009 * s, 0.006 * s), nero, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, s > 1.2)
	Forme.mi(n, Forme.box(0.068 * s, 0.145 * s, 0.001), schermo, Vector3(0, 0, 0.0048 * s), Vector3.ZERO, Vector3.ONE, false)
	return n


func _scarpe(n: Node3D, s: float) -> void:
	var tela := Forme.mat("scarpa_tela", "tessuto_divano", {"albedo_color": Color(1.05, 1.05, 1.08), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)})
	var suola := Forme.mat("scarpa_suola", "gomma", {"albedo_color": Color(0.95, 0.93, 0.9)})
	var fango := Forme.mat("fango", "", {"albedo_color": Color(0.24, 0.16, 0.08), "roughness": 0.45, "metallic_specular": 0.7})
	for k in 2:
		var x := (-0.13 if k == 0 else 0.13) * s
		var r := Node3D.new()
		n.add_child(r)
		r.position = Vector3(x, 0, (0.03 if k == 0 else -0.03) * s)
		r.rotation.y = 0.15 if k == 0 else -0.1
		Forme.mi(r, Forme.rbox(0.11 * s, 0.035 * s, 0.3 * s, 0.015 * s), suola, Vector3(0, 0.018 * s, 0))
		Forme.mi(r, Forme.sphere(1.0, 16), tela, Vector3(0, 0.07 * s, -0.02 * s), Vector3.ZERO, Vector3(0.055, 0.055, 0.13) * s)
		Forme.mi(r, Forme.cyl(0.05 * s, 0.055 * s, 0.07 * s, 14), tela, Vector3(0, 0.1 * s, -0.08 * s))
		for j in 5:
			Forme.mi(r, Forme.sphere(1.0, 8), fango, Vector3(randf_range(-0.05, 0.05), randf_range(0.0, 0.07), randf_range(-0.14, 0.14)) * s, Vector3.ZERO, Vector3(0.035, 0.018, 0.04) * s * randf_range(0.7, 1.4))


func _pallone(n: Node3D, s: float) -> void:
	var m := Forme.mat("pallone", "gomma", {"albedo_color": Color(1.0, 0.45, 0.08), "roughness": 0.5, "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
	var riga := Forme.mat("pallone_riga", "", {"albedo_color": Color(0.05, 0.05, 0.05), "roughness": 0.5})
	Forme.mi(n, Forme.sphere(0.22 * s, 24), m)
	var t1 := TorusMesh.new()
	Forme.put(t1, {"inner_radius": 0.217 * s, "outer_radius": 0.226 * s, "rings": 32, "ring_segments": 6})
	Forme.mi(n, t1, riga, Vector3.ZERO, Vector3(90, 0, 0))
	Forme.mi(n, t1, riga, Vector3.ZERO, Vector3(0, 0, 90))


func _asciugamano(n: Node3D, s: float) -> void:
	var m := Forme.mat("asciugamano", "panni", {"albedo_color": Color(0.55, 0.75, 1.0), "uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5), "roughness": 1.0})
	var bag := Forme.mat("asciugamano_bagnato", "panni", {"albedo_color": Color(0.32, 0.48, 0.75), "uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5), "roughness": 0.35})
	Forme.mi(n, Forme.rbox(0.5 * s, 0.06 * s, 0.35 * s, 0.025 * s), m, Vector3(0, 0.03 * s, 0))
	Forme.mi(n, Forme.rbox(0.48 * s, 0.03 * s, 0.33 * s, 0.015 * s), bag, Vector3(0.02 * s, 0.065 * s, 0.01 * s), Vector3(0, 8, 0))
	# gocce che cadono
	if s > 0.9:
		var g := CPUParticles3D.new()
		var gm := StandardMaterial3D.new()
		Forme.put(gm, {"albedo_color": Color(0.7, 0.85, 1.0, 0.8), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
		var sm := SphereMesh.new()
		Forme.put(sm, {"radius": 0.012, "height": 0.03, "radial_segments": 6, "rings": 3})
		sm.material = gm
		g.mesh = sm
		Forme.put(g, {"amount": 10, "lifetime": 0.6, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(0.22, 0.0, 0.15),
			"gravity": Vector3(0, -9.0, 0), "initial_velocity_min": 0.0, "initial_velocity_max": 0.1, "local_coords": false})
		n.add_child(g)


func _pollo(n: Node3D, s: float, sdraiato: bool = false) -> void:
	# il pollo di gomma che strilla (quello classico): in piedi, giallo lucido, collo lungo dritto, becco a "O"
	# spalancato, occhi tondi, cresta rossa, collarino rosso col fiocco, alette, cosce e zampe dritte coi piedi rossi.
	# In piedi: y in su, la faccia guarda verso +Z. Alto circa 0.95 m a s = 1.
	var giallo := Forme.mat("pollo_gomma2", "", {"albedo_color": Color(1.0, 0.88, 0.1), "roughness": 0.3, "metallic_specular": 0.6,
		"clearcoat_enabled": true, "clearcoat": 0.6, "clearcoat_roughness": 0.25})
	var rosso := Forme.mat("pollo_rosso", "gomma", {"albedo_color": Color(0.9, 0.1, 0.06), "roughness": 0.35, "uv1_triplanar": true, "uv1_scale": Vector3(8, 8, 8)})
	var arancio := Forme.mat("pollo_becco", "gomma", {"albedo_color": Color(1.0, 0.42, 0.05), "roughness": 0.35})
	var gola := Forme.mat("pollo_bocca", "", {"albedo_color": Color(0.45, 0.04, 0.03), "roughness": 0.7})
	var bianco := Forme.mat("pollo_occhio_b", "", {"albedo_color": Color(0.97, 0.97, 0.95), "roughness": 0.2})
	var nero := Forme.mat("pollo_occhio", "", {"albedo_color": Color(0.02, 0.02, 0.02), "roughness": 0.1})
	var r := Node3D.new()
	n.add_child(r)
	r.scale = Vector3.ONE * s
	if sdraiato:
		# per terra: sdraiato sulla schiena, a pancia in su
		r.rotation = Vector3(-PI * 0.5, 0, 0)
		r.position = Vector3(0, 0.0, 0.0)
	# corpo a goccia, grassoccio in basso
	Forme.mi(r, Forme.sphere(1.0, 22), giallo, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(0.115, 0.2, 0.095))
	Forme.mi(r, Forme.sphere(1.0, 18), giallo, Vector3(0, -0.1, 0.01), Vector3.ZERO, Vector3(0.11, 0.12, 0.09))
	# alette attaccate ai fianchi
	for x in [-1.0, 1.0]:
		Forme.mi(r, Forme.sphere(1.0, 14), giallo, Vector3(x * 0.1, 0.03, 0.0), Vector3(0, 0, x * -8.0), Vector3(0.028, 0.1, 0.055))
	# collo lungo e dritto, appena all'indietro
	Forme.mi(r, Forme.cyl(0.036, 0.05, 0.27, 16), giallo, Vector3(0, 0.3, -0.005), Vector3(-4, 0, 0))
	# collarino rosso col fiocchetto davanti
	var col := TorusMesh.new()
	Forme.put(col, {"inner_radius": 0.04, "outer_radius": 0.058, "rings": 20, "ring_segments": 8})
	Forme.mi(r, col, rosso, Vector3(0, 0.19, 0))
	for x in [-1.0, 1.0]:
		Forme.mi(r, Forme.cyl(0.0, 0.022, 0.035, 8), rosso, Vector3(x * 0.018, 0.19, 0.06), Vector3(0, 0, x * 90.0))
	Forme.mi(r, Forme.sphere(0.01, 8), rosso, Vector3(0, 0.19, 0.06))
	# testa
	Forme.mi(r, Forme.sphere(1.0, 18), giallo, Vector3(0, 0.47, 0.0), Vector3.ZERO, Vector3(0.05, 0.058, 0.056))
	# becco a "O" spalancato: anello arancione con la gola scura, guarda avanti e un po' in su
	var bocca := Node3D.new()
	r.add_child(bocca)
	bocca.position = Vector3(0, 0.46, 0.055)
	bocca.rotation = Vector3(deg_to_rad(70.0), 0, 0)
	var anello := TorusMesh.new()
	Forme.put(anello, {"inner_radius": 0.016, "outer_radius": 0.032, "rings": 20, "ring_segments": 10})
	Forme.mi(bocca, anello, arancio, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1.0, 1.6, 1.15))
	Forme.mi(bocca, Forme.cyl(0.018, 0.018, 0.012, 14), gola, Vector3(0, 0.004, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15))
	# occhi tondi con la pupilla
	for x in [-1.0, 1.0]:
		Forme.mi(r, Forme.sphere(0.014, 10), bianco, Vector3(x * 0.027, 0.505, 0.04))
		Forme.mi(r, Forme.sphere(0.0075, 8), nero, Vector3(x * 0.029, 0.507, 0.052))
	# cresta e bargiglio
	for k in 3:
		Forme.mi(r, Forme.sphere(1.0, 10), rosso, Vector3(0, 0.525 + float(k % 2) * 0.006, -0.02 + float(k) * 0.022), Vector3.ZERO, Vector3(0.011, 0.02, 0.014))
	Forme.mi(r, Forme.sphere(1.0, 8), rosso, Vector3(0, 0.425, 0.05), Vector3.ZERO, Vector3(0.01, 0.018, 0.01))
	# cosce, zampe dritte e piedi rossi a tre dita
	for x in [-1.0, 1.0]:
		Forme.mi(r, Forme.sphere(1.0, 14), giallo, Vector3(x * 0.05, -0.21, 0.0), Vector3(0, 0, x * 6.0), Vector3(0.045, 0.1, 0.045))
		Forme.mi(r, Forme.cyl(0.013, 0.016, 0.1, 8), giallo, Vector3(x * 0.058, -0.34, 0.0))
		for dd in [-1.0, 0.0, 1.0]:
			Forme.mi(r, Forme.cyl(0.006, 0.012, 0.055, 6), rosso, Vector3(x * 0.058 + dd * 0.014, -0.395, 0.022), Vector3(80, dd * 28.0, 0))
		Forme.mi(r, Forme.sphere(0.016, 8), rosso, Vector3(x * 0.058, -0.392, 0.0))


func _squit(db: float = -2.0) -> void:
	# lo strillo del pollo di gomma
	Forme.sfx(self, "quack.wav", db, rng.randf_range(1.7, 2.1))


func _tappeto(b: Node3D) -> void:
	var m := Forme.mat("tappeto_nuovo", "tappeto", {"albedo_color": Color(1.0, 0.95, 0.95)})
	var frange := Forme.mat("tappeto_frange", "lino", {"albedo_color": Color(1.0, 0.95, 0.85)})
	Forme.mi(b, Forme.rbox(3.4, 0.04, 2.3, 0.01), m, Vector3(0, 0.02, 0))
	for z in [-1.0, 1.0]:
		Forme.mi(b, Forme.box(3.3, 0.01, 0.12), frange, Vector3(0, 0.012, z * 1.21))


func _impronte(ev: Dictionary) -> void:
	var b: Dictionary = ev["bersaglio"]
	var fango := Forme.mat("fango_impronta", "", {"albedo_color": Color(0.22, 0.14, 0.07), "roughness": 0.4})
	for k in 7:
		var off := Vector3(rng.randf_range(-1.4, 1.4), 0.045, rng.randf_range(-0.9, 0.9))
		var p: Vector3 = (b["c"] as Vector3) + Basis(Vector3.UP, float(b["yaw"])) * off
		Forme.mi(ev["root"], Forme.cyl(0.12, 0.12, 0.005, 12), fango, p, Vector3(0, rng.randf() * 180.0, 0), Vector3(0.7, 1.0, 1.4), false)


func _orma(ev: Dictionary, p: Vector3) -> void:
	var fango := Forme.mat("fango_impronta", "", {"albedo_color": Color(0.22, 0.14, 0.07), "roughness": 0.4})
	var side := 0.09 if int(float(ev.get("passi", 0.0)) * 3.6) % 2 == 0 else -0.09
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var dx := Vector3(dir.z, 0, -dir.x)
	Forme.mi(ev["root"], Forme.cyl(0.12, 0.12, 0.005, 12), fango, Vector3(p.x, 0.05, p.z) + dx * side, Vector3(0, rad_to_deg(yaw), 0), Vector3(0.6, 1.0, 1.35), false)
	Forme.sfx(self, "splat.wav", -16.0, rng.randf_range(1.2, 1.5))


func _stendino(b: Node3D) -> void:
	# lo stendino pieghevole col bucato bianco appena lavato (gira intorno al piede: cade in avanti o indietro)
	var metallo := Forme.mat("stendino_metallo", "", {"albedo_color": Color(0.85, 0.86, 0.9), "metallic": 1.0, "roughness": 0.3})
	for x in [-0.7, 0.7]:
		for z in [-1.0, 1.0]:
			Forme.mi(b, Forme.cyl(0.015, 0.015, 1.25, 6), metallo, Vector3(x, 0.55, z * 0.25), Vector3(z * 25.0, 0, 0))
	for k in 6:
		var z2 := -0.3 + float(k) * 0.12
		Forme.mi(b, Forme.cyl(0.008, 0.008, 1.5, 6), metallo, Vector3(0, 1.1, z2), Vector3(0, 0, 90))
	var lino := Forme.mat("bucato_pulito", "lino", {"albedo_color": Color(1.05, 1.05, 1.1), "roughness": 1.0, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	Forme.mi(b, Forme.box(1.35, 0.85, 0.01), lino, Vector3(0, 0.7, -0.18))
	Forme.mi(b, Forme.box(0.5, 0.6, 0.01), Forme.mat("bucato_azzurro", "lino", {"albedo_color": Color(0.7, 0.85, 1.05), "roughness": 1.0}), Vector3(-0.35, 0.82, 0.12))
	Forme.mi(b, Forme.box(0.45, 0.55, 0.01), Forme.mat("bucato_rosa", "lino", {"albedo_color": Color(1.05, 0.8, 0.85), "roughness": 1.0}), Vector3(0.35, 0.84, 0.24))
	# calzini
	for x2 in [-0.5, -0.3, 0.45]:
		Forme.mi(b, Forme.rbox(0.08, 0.22, 0.03, 0.015), Forme.mat("calzino", "pile", {"albedo_color": Color(0.95, 0.95, 0.95)}), Vector3(x2, 0.98, 0.3))


func _tavolo_vaso(b: Node3D, ev: Dictionary) -> void:
	var legno := Forme.mat("tavolino_legno", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5)})
	var pizzo := Forme.mat("centrino", "lino", {"albedo_color": Color(1.05, 1.05, 1.0)})
	Forme.mi(b, Forme.cyl(0.55, 0.55, 0.05, 32), legno, Vector3(0, 0.78, 0))
	Forme.mi(b, Forme.cyl(0.05, 0.07, 0.75, 12), legno, Vector3(0, 0.38, 0))
	Forme.mi(b, Forme.cyl(0.3, 0.35, 0.03, 16), legno, Vector3(0, 0.015, 0))
	Forme.mi(b, Forme.cyl(0.35, 0.35, 0.005, 24), pizzo, Vector3(0, 0.81, 0))
	var vaso := Node3D.new()
	b.add_child(vaso)
	vaso.position = Vector3(0, 0.81, 0)
	var porc := Forme.mat("vaso_nonna", "", {"albedo_color": Color(0.95, 0.96, 1.0), "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
	var blu := Forme.mat("vaso_nonna_blu", "", {"albedo_color": Color(0.15, 0.25, 0.7), "roughness": 0.15, "clearcoat_enabled": true})
	var prof := Forme.pts([[0.0, 0.0], [0.11, 0.0], [0.17, 0.12], [0.2, 0.25], [0.13, 0.42], [0.08, 0.5], [0.11, 0.56], [0.0, 0.56]])
	Forme.mi(vaso, Forme.lathe("vaso_nonna", prof, 32), porc)
	var fascia := TorusMesh.new()
	Forme.put(fascia, {"inner_radius": 0.185, "outer_radius": 0.205, "rings": 32, "ring_segments": 6})
	Forme.mi(vaso, fascia, blu, Vector3(0, 0.25, 0))
	Forme.mi(vaso, fascia, blu, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.82, 1.0, 0.82))
	# fiori finti
	var fiore := Forme.mat("fiore_finto", "", {"albedo_color": Color(1.0, 0.4, 0.55), "roughness": 0.6})
	for k in 5:
		var a := float(k) / 5.0 * TAU
		Forme.mi(vaso, Forme.sphere(0.05, 10), fiore, Vector3(cos(a) * 0.07, 0.68 + float(k % 2) * 0.05, sin(a) * 0.07))
	ev["vaso"] = vaso


func _rompi_vaso(ev: Dictionary) -> void:
	var v: Node3D = ev.get("vaso")
	if v == null or not is_instance_valid(v):
		return
	var c := v.global_position + Vector3(0, 0.25, 0)
	v.queue_free()
	Forme.sfx(self, "vetro.wav", 2.0, 0.85)
	var porc := Forme.mat("vaso_nonna", "", {})
	for k in 10:
		var n := Forme.mi(ev["root"], Forme.box(0.12, 0.02, 0.09), porc, Vector3.ZERO, Vector3(rng.randf() * 90, rng.randf() * 90, 0))
		n.global_position = c
		var tw := create_tween()
		var dest := c + Vector3(rng.randf_range(-1.2, 1.2), -0.25 - c.y + 0.02, rng.randf_range(-1.2, 1.2))
		tw.tween_property(n, "global_position", dest, 0.45).set_ease(Tween.EASE_IN)


func _letto(b: Node3D) -> void:
	var legno := Forme.mat("letto_legno", "rovere", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2)})
	var lenz := Forme.mat("letto_lenzuolo", "lino", {"albedo_color": Color(1.08, 1.08, 1.1), "uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	var cop := Forme.mat("letto_copriletto", "copriletto", {"uv1_scale": Vector3(2, 2, 2)})
	Forme.mi(b, Forme.rbox(1.7, 0.35, 2.2, 0.05), legno, Vector3(0, 0.18, 0))
	Forme.mi(b, Forme.rbox(1.62, 0.2, 2.1, 0.08), lenz, Vector3(0, 0.45, 0))
	Forme.mi(b, Forme.rbox(1.66, 0.06, 1.5, 0.05), cop, Vector3(0, 0.56, 0.3))
	for x in [-0.4, 0.4]:
		Forme.mi(b, Forme.rbox(0.6, 0.14, 0.35, 0.07), lenz, Vector3(x, 0.6, -0.8))
	Forme.mi(b, Forme.rbox(1.75, 0.9, 0.08, 0.03), legno, Vector3(0, 0.6, -1.12))


func _frigo(b: Node3D, it: Dictionary) -> void:
	var bianco := Forme.mat("frigo_smalto", "", {"albedo_color": Color(0.96, 0.96, 0.95), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.6})
	var interno := Forme.mat("frigo_interno", "", {"albedo_color": Color(0.9, 0.95, 1.0), "roughness": 0.4, "emission_enabled": true, "emission": Color(0.85, 0.92, 1.0), "emission_energy_multiplier": 0.5})
	var maniglia := Forme.mat("frigo_maniglia", "", {"albedo_color": Color(0.75, 0.75, 0.78), "metallic": 1.0, "roughness": 0.25})
	Forme.mi(b, Forme.rbox(0.8, 1.9, 0.7, 0.04), bianco, Vector3(0, 0.95, 0))
	Forme.mi(b, Forme.box(0.7, 1.75, 0.02), interno, Vector3(0, 0.95, 0.34), Vector3.ZERO, Vector3.ONE, false)
	var cibo := [Color(1.0, 0.85, 0.2), Color(0.9, 0.2, 0.15), Color(0.3, 0.7, 0.3), Color(1, 1, 0.95)]
	for k in 3:
		Forme.mi(b, Forme.box(0.7, 0.015, 0.3), interno, Vector3(0, 0.45 + float(k) * 0.45, 0.2), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(b, Forme.rbox(0.18, 0.15, 0.15, 0.03), Forme.mat("frigo_cibo_%d" % k, "", {"albedo_color": cibo[k]}), Vector3(-0.15 + float(k) * 0.13, 0.55 + float(k) * 0.45, 0.22))
	var anta := Node3D.new()
	anta.position = Vector3(0.4, 0, 0.36)
	b.add_child(anta)
	Forme.mi(anta, Forme.rbox(0.8, 1.88, 0.08, 0.03), bianco, Vector3(-0.4, 0.95, 0.03))
	Forme.mi(anta, Forme.rbox(0.03, 0.5, 0.04, 0.01), maniglia, Vector3(-0.72, 1.15, 0.09))
	var luce := OmniLight3D.new()
	Forme.put(luce, {"light_color": Color(0.8, 0.9, 1.0), "light_energy": 1.2, "omni_range": 3.0, "shadow_enabled": false})
	luce.position = Vector3(0, 1.2, 0.6)
	b.add_child(luce)
	# aria fredda che esce quando e' aperto
	var fx := CPUParticles3D.new()
	var fm := StandardMaterial3D.new()
	Forme.put(fm, {"albedo_color": Color(0.85, 0.92, 1.0, 0.25), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("nebbia.png")})
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	q.material = fm
	fx.mesh = q
	Forme.put(fx, {"amount": 24, "lifetime": 2.0, "emitting": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(0.35, 0.8, 0.1),
		"direction": Vector3(0, -0.3, 1), "spread": 25.0, "initial_velocity_min": 0.4, "initial_velocity_max": 0.9, "gravity": Vector3(0, -0.4, 0), "local_coords": false})
	fx.position = Vector3(0, 0.95, 0.5)
	b.add_child(fx)
	it["anta"] = anta
	it["fx"] = fx


func _porta(b: Node3D, it: Dictionary) -> void:
	var legno := Forme.mat("porta_legno", "legno", {"albedo_color": Color(1.0, 0.95, 0.9), "uv1_triplanar": true, "uv1_scale": Vector3(1, 1, 1)})
	var stipite := Forme.mat("porta_stipite", "", {"albedo_color": Color(0.96, 0.95, 0.92), "roughness": 0.5})
	var ottone := Forme.mat("porta_maniglia", "", {"albedo_color": Color(0.95, 0.75, 0.35), "metallic": 1.0, "roughness": 0.25})
	Forme.mi(b, Forme.box(0.12, 2.3, 0.18), stipite, Vector3(-0.52, 1.15, 0))
	Forme.mi(b, Forme.box(0.12, 2.3, 0.18), stipite, Vector3(0.52, 1.15, 0))
	Forme.mi(b, Forme.box(1.16, 0.12, 0.18), stipite, Vector3(0, 2.3, 0))
	var anta := Node3D.new()
	anta.position = Vector3(0.46, 0, 0)
	b.add_child(anta)
	Forme.mi(anta, Forme.rbox(0.92, 2.18, 0.05, 0.01), legno, Vector3(-0.46, 1.1, 0))
	Forme.mi(anta, Forme.sphere(0.035, 12), ottone, Vector3(-0.82, 1.05, 0.06))
	Forme.mi(anta, Forme.sphere(0.035, 12), ottone, Vector3(-0.82, 1.05, -0.06))
	# corrente d'aria fredda (foglie e polvere) quando e' aperta
	var fx := CPUParticles3D.new()
	var fm := StandardMaterial3D.new()
	Forme.put(fm, {"albedo_color": Color(0.9, 0.95, 1.0, 0.35), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED,
		"billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "albedo_texture": Forme.tex("nebbia.png")})
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	q.material = fm
	fx.mesh = q
	Forme.put(fx, {"amount": 40, "lifetime": 1.6, "emitting": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(0.4, 1.0, 0.1),
		"direction": Vector3(0, 0, 1), "spread": 15.0, "initial_velocity_min": 3.0, "initial_velocity_max": 5.0, "gravity": Vector3.ZERO, "local_coords": false})
	fx.position = Vector3(0, 1.1, 0.2)
	b.add_child(fx)
	it["anta"] = anta
	it["fx"] = fx


func _lampada(b: Node3D, it: Dictionary) -> void:
	var metallo := Forme.mat("lampada_metallo", "", {"albedo_color": Color(0.85, 0.7, 0.4), "metallic": 1.0, "roughness": 0.3})
	var par := StandardMaterial3D.new()
	Forme.put(par, {"albedo_color": Color(1.0, 0.95, 0.85), "roughness": 0.8, "emission_enabled": true, "emission": Color(1.0, 0.8, 0.5), "emission_energy_multiplier": 0.0, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	Forme.mi(b, Forme.cyl(0.22, 0.25, 0.04, 24), metallo, Vector3(0, 0.02, 0))
	Forme.mi(b, Forme.cyl(0.018, 0.018, 1.6, 8), metallo, Vector3(0, 0.82, 0))
	Forme.mi(b, Forme.cyl(0.16, 0.3, 0.36, 28), par, Vector3(0, 1.72, 0))
	var l := OmniLight3D.new()
	Forme.put(l, {"light_color": Color(1.0, 0.78, 0.45), "light_energy": 2.0, "omni_range": 5.0, "shadow_enabled": false, "visible": false})
	l.position = Vector3(0, 1.6, 0)
	b.add_child(l)
	it["luce"] = l
	it["paralume"] = par


func _divano(b: Node3D, it: Dictionary) -> void:
	var stoffa := Forme.mat("divano_bianco", "tessuto_divano", {"albedo_color": Color(1.1, 1.08, 1.05), "uv1_triplanar": true, "uv1_scale": Vector3(2.5, 2.5, 2.5)})
	var piedi := Forme.mat("divano_piedi", "", {"albedo_color": Color(0.25, 0.18, 0.12), "roughness": 0.5})
	Forme.mi(b, Forme.rbox(2.0, 0.42, 0.9, 0.08), stoffa, Vector3(0, 0.32, 0))
	Forme.mi(b, Forme.rbox(2.0, 0.55, 0.22, 0.09), stoffa, Vector3(0, 0.78, -0.36))
	for x in [-1.0, 1.0]:
		Forme.mi(b, Forme.rbox(0.22, 0.38, 0.9, 0.09), stoffa, Vector3(x * 1.0, 0.65, 0))
		Forme.mi(b, Forme.rbox(0.92, 0.14, 0.7, 0.06), stoffa, Vector3(x * 0.48, 0.6, 0.05))
	for x in [-0.9, 0.9]:
		for z in [-0.35, 0.35]:
			Forme.mi(b, Forme.cyl(0.03, 0.025, 0.12, 8), piedi, Vector3(x, 0.06, z))
	# il pacco di biscotti sul cuscino
	var pacco := Forme.mat("pacco_biscotti", "", {"albedo_color": Color(0.95, 0.7, 0.2), "roughness": 0.35})
	Forme.mi(b, Forme.rbox(0.3, 0.08, 0.2, 0.02), pacco, Vector3(0.45, 0.71, 0.1), Vector3(0, 20, 0))
	var bisc := Forme.mat("biscotto", "pane", {"albedo_color": Color(1.0, 0.85, 0.6)})
	for k in 3:
		Forme.mi(b, Forme.cyl(0.035, 0.035, 0.012, 14), bisc, Vector3(0.2 + float(k) * 0.07, 0.68, 0.25))
	var fx := CPUParticles3D.new()
	var bm := StandardMaterial3D.new()
	Forme.put(bm, {"albedo_color": Color(0.85, 0.65, 0.35)})
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.015, 0.01, 0.015)
	bmesh.material = bm
	fx.mesh = bmesh
	Forme.put(fx, {"amount": 30, "lifetime": 1.0, "emitting": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(0.6, 0.05, 0.3),
		"direction": Vector3(0, -1, 0), "spread": 40.0, "initial_velocity_min": 0.2, "initial_velocity_max": 0.6, "gravity": Vector3(0, -6.0, 0), "local_coords": false})
	fx.position = Vector3(0, 0.95, 0.2)
	b.add_child(fx)
	it["fx"] = fx
