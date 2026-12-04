extends Node
# SOLO PER I TEST (non fa parte del gioco): apre il livello 2, avvia la partita e salva schermate.
# Da avviare con --fixed-fps 30 (1 secondo = 30 fotogrammi, anche se il PC di prova e' lento).
var f := 0
var out := OS.get_environment("SHOT_DIR")
var tag := OS.get_environment("SHOT_TAG")
var no_hud := OS.get_environment("SHOT_NOHUD") == "1"
var mode := OS.get_environment("SHOT_MODE")    # "" = sequenza telefono, "giro" = varie inquadrature

func _ready():
	if mode == "prova" or mode.begins_with("pad"):
		set_process(false)
		return
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000      # dopo il livello: la camera del giro non viene sovrascritta
	var scn := OS.get_environment("SHOT_SCENE")
	get_tree().change_scene_to_file.call_deferred(scn if scn != "" else "res://appuntamento3d.tscn")

func _key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)

func _process(_d: float) -> void:
	f += 1
	var sc = get_tree().current_scene
	if mode == "solointro":
		if f == 60:
			_save("intro")
		if f == 61:
			sc.hud.show_overlay("LIVELLO COMPLETATO!", "Hai resistito fino alla fine.\nLa mamma e' fiera di te (per ora).", [["LIVELLO SUCCESSIVO", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "win")
		if f == 100:
			_save("win")
		if f == 101:
			sc.hud.show_overlay("GAME OVER", "La mamma si e' preoccupata troppo.", [["RIPROVA", KEY_ENTER, true], ["MENU", KEY_ESCAPE]], "lose")
		if f == 140:
			_save("lose")
		if f >= 141:
			get_tree().quit()
		return
	if mode == "gioca":
		_gioca(sc)
		return
	if mode == "regia":
		_regia(sc)
		return
	if mode == "colloquiobot":
		_colloquiobot(sc)
		return
	if mode == "mamma":
		_mamma(sc)
		return
	if mode == "colloquio" or mode == "colloquiozoom":
		_colloquio(sc)
		return
	if mode == "flusso":
		_flusso(sc)
		return
	if mode == "vittoria":
		_vittoria(sc)
		return
	if mode == "fuga":
		_fuga(sc)
		return
	if mode == "fugabot":
		_fugabot(sc)
		return
	if mode == "camerierebot":
		_camerierebot(sc)
		return
	if mode == "homezoom":
		if f == 40:
			sc._show_levels()
		if f >= 70:
			sc.levels_root.visible = false
			var hand: Node3D = sc.bomb["son"].hands[1]
			var hp: Vector3 = hand.global_position + Vector3(0.0, 0.03, 0.05)
			var views := [Vector3(0.05, 0.12, 0.42), Vector3(0.4, 0.05, 0.12), Vector3(0.02, 0.4, 0.1), Vector3(-0.25, 0.25, 0.4)]
			var i := int((f - 70) / 10)
			if i < views.size():
				sc.cam.fov = 40.0
				sc.cam.position = hp + views[i]
				sc.cam.look_at(hp, Vector3.UP)
				sc.cam_attr.dof_blur_far_enabled = false
				if (f - 70) % 10 == 9:
					_save("zoom_%d" % i)
			else:
				get_tree().quit()
		return
	if mode == "home":
		if f == 40:
			sc._show_levels()
		if f == 75:
			_save("livelli")
		if f == 90:
			sc._change_page(1)
		if f == 112:
			_save("livelli2")
		if f == 118:
			sc._change_page(1)
		if f == 140:
			_save("livelli3")
		if f == 160:
			get_tree().quit()
		return
	if mode == "fugafine":
		_fugafine(sc)
		return
	if sc != null and sc.get("interest") != null:
		sc.interest = 60.0          # nei test la partita non deve finire
		sc.ansia = 0.0
		if no_hud and sc.get("hud") != null:
			sc.hud.visible = false
	if f == 40 and OS.get_environment("SHOT_OFF") != "":
		for we in sc.get_children():
			if we is WorldEnvironment:
				for prop in OS.get_environment("SHOT_OFF").split(","):
					we.environment.set(prop, false)
					print("spento ", prop)
	if f == 30:
		_key(KEY_ENTER, true)
	if f == 32:
		_key(KEY_ENTER, false)
	if mode == "giro":
		_giro(sc)
		return
	if f == 99 and OS.get_environment("SHOT_DEBUG") == "1":
		_debug(sc, Vector2(810, 60))
	if f == 100:
		_save("1_lei")
		_key(KEY_SPACE, true)
	if f == 103:
		_save("2_inizio")
	if f == 106:
		_save("3_meta")
	if f == 110:
		_save("4_quasi")
	if f == 135:
		_save("5_telefono")
		_key(KEY_SPACE, false)
	if f == 140:
		_save("6_ritorno")
	if f == 165:
		_save("7_dopo")
	if f == 167:
		get_tree().quit()

# inquadrature libere della sala: la camera del livello viene spostata a mano
func _giro(sc) -> void:
	if sc == null or sc.get("cam") == null:
		return
	var views := [
		[Vector3(0, 1.22, 0), Vector3(0, 1.1, -1.4)],
		[Vector3(0.2, 1.3, 0.3), Vector3(-3.0, 1.6, -1.5)],
		[Vector3(-0.2, 1.3, 0.3), Vector3(3.0, 1.5, -2.0)],
		[Vector3(0, 1.4, 0.8), Vector3(0.5, 1.3, -6.0)],
		[Vector3(0.35, 1.05, -0.2), Vector3(-0.1, 0.78, -0.75)],
		[Vector3(0, 2.0, 1.5), Vector3(0, 0.6, -2.0)],
	]
	var i := int((f - 90) / 20)
	if f >= 90 and i < views.size():
		sc.state = 0         # niente aggiornamenti della camera da parte del livello
		var v: Array = views[i]
		sc.cam.position = v[0]
		sc.cam.look_at(v[1])
		sc.cam.fov = 60.0
		if (f - 90) % 20 == 19:
			_save("giro_%d" % i)
	if f > 90 + views.size() * 20 + 2:
		get_tree().quit()

func _save(n: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [out, tag, n])
	print("salvata ", n, " frame ", f)


# elenca oggetti e luci che finiscono vicino a un punto dello schermo
func _debug(sc, pt: Vector2) -> void:
	var cam: Camera3D = sc.cam
	var stack: Array = [sc]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is VisualInstance3D or n is Light3D:
			var p: Vector3 = (n as Node3D).global_position
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				p = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb().get_center()
			if cam.is_position_behind(p):
				continue
			var sp := cam.unproject_position(p)
			if sp.distance_to(pt) < 90.0:
				var info := n.get_class()
				if n is MeshInstance3D:
					var m = (n as MeshInstance3D).material_override
					info += " mesh=" + str((n as MeshInstance3D).mesh.get_class()) + " size=" + str((n as MeshInstance3D).mesh.get_aabb().size * (n as Node3D).global_transform.basis.get_scale())
					if m != null:
						info += " mat=" + str(m.resource_name) + " albedo=" + str(m.get("albedo_color")) + " emiss=" + str(m.get("emission_enabled"))
				print("VICINO ", sp, " ", p, " ", info, " parent=", n.get_parent().name)


var fase := 0
var t0 := 0
# partita vera: pausa, sguardo sul telefono finche' lei se ne va, riprova, vittoria
func _flusso(sc) -> void:
	if f == 30:
		_key(KEY_ENTER, true)
	if f == 32:
		_key(KEY_ENTER, false)
	if f == 60:
		_key(KEY_ESCAPE, true)
	if f == 61:
		_key(KEY_ESCAPE, false)
	if f == 75:
		_save("f1_pausa")
		print("in pausa: ", get_tree().paused)
	if f == 80:
		_key(KEY_ESCAPE, true)
	if f == 81:
		_key(KEY_ESCAPE, false)
	if f == 85:
		print("ripreso: ", not get_tree().paused)
		_key(KEY_SPACE, true)
	if sc == null or sc.get("state") == null:
		return
	if fase == 0 and f > 85 and sc.state == 2:
		fase = 1
		t0 = f
		_key(KEY_SPACE, false)
		print("ENDING al frame ", f, " interesse ", sc.interest)
	if fase == 1 and f == t0 + 22:
		_save("f2_vino")
	if fase == 1 and sc.state == 3:
		fase = 2
		t0 = f
		print("GAME OVER al frame ", f)
	if fase == 2 and f == t0 + 30:
		_save("f3_gameover")
		_key(KEY_ENTER, true)
	if fase == 2 and f == t0 + 32:
		_key(KEY_ENTER, false)
		fase = 3
		t0 = f
	if fase == 3 and f == t0 + 30:
		_key(KEY_ENTER, true)
	if fase == 3 and f == t0 + 32:
		_key(KEY_ENTER, false)
	if fase == 3 and f == t0 + 60 and sc.state == 1:
		sc.t_play = 59.0
		print("riprova ok, vado verso la vittoria")
	if fase == 3 and sc.state == 3 and sc.won:
		fase = 4
		t0 = f
		print("VITTORIA al frame ", f)
	if fase == 4 and f == t0 + 30:
		_save("f4_vittoria")
		get_tree().quit()
	if f > 2400:
		print("tempo scaduto, fase ", fase)
		get_tree().quit()


# riprova (ricarica della scena) e vittoria
func _vittoria(sc) -> void:
	if f == 30 or f == 110:
		_key(KEY_ENTER, true)
	if f == 32 or f == 112:
		_key(KEY_ENTER, false)
	if f == 50:
		sc._finish(false, "prova")
		print("perso apposta, stato ", sc.state)
	if f == 80:
		_key(KEY_ENTER, true)
	if f == 82:
		_key(KEY_ENTER, false)
	if f == 100:
		print("dopo riprova: stato ", sc.state, " (0 = intro)")
	if f == 130:
		print("partita ripartita: stato ", sc.state, " (1 = gioco)")
		sc.t_play = 59.0
	if f == 175:
		print("vinto: ", sc.won, " stato ", sc.state)
		_save("v_vittoria")
	if f == 177:
		get_tree().quit()


# livello 3: corsa, cambio corsia, salto (vantaggio e ansia tenuti fermi)
func _fuga(sc) -> void:
	if sc != null and sc.get("adv") != null and OS.get_environment("SHOT_LIBERO") != "1":
		sc.adv = float(OS.get_environment("SHOT_ADV")) if OS.get_environment("SHOT_ADV") != "" else 60.0
		sc.ansia = 0.0
		if no_hud:
			sc.hud.visible = false
	if f == 20:
		_save("0_intro")
	if f == 30:
		_key(KEY_ENTER, true)
	if f == 32:
		_key(KEY_ENTER, false)
	if f == 88 and sc.get("chaser") != null:
		for ch in sc.chaser.get_children():
			if ch is SpotLight3D:
				print("FARO pos ", ch.global_position, " dir ", -ch.global_transform.basis.z, " energia ", ch.light_energy, " visibile ", ch.is_visible_in_tree())
		print("CAMERA ", sc.cam.global_position, " AUTO ", sc.chaser.global_position)
	if f == 90:
		_save("1_corsa")
	if f == 95:
		_key(KEY_D, true)
	if f == 96:
		_key(KEY_D, false)
	if f == 99:
		_save("2_corsia")
	if f == 120:
		_key(KEY_SPACE, true)
	if f == 121:
		_key(KEY_SPACE, false)
	if f == 128:
		_save("3_salto")
	if f == 170:
		_save("4_corsa2")
	if f == 230:
		_save("5_corsa3")
	if f == 232:
		get_tree().quit()


var ff := 0
var ft := 0
# livello 3 senza aiuti: mi prendono, riprovo, vinco
func _fugafine(sc) -> void:
	if f == 30:
		_key(KEY_ENTER, true)
	if f == 32:
		_key(KEY_ENTER, false)
	if sc == null or sc.get("state") == null:
		return
	if ff == 0 and sc.state == 2:
		ff = 1
		ft = f
		print("PRESO al frame ", f, " tempo di gioco ", sc.t_play)
	if ff == 1 and f == ft + 30:
		_save("x_preso")
	if ff == 1 and sc.state == 4:
		ff = 2
		ft = f
		print("GAME OVER al frame ", f)
	if ff == 2 and f == ft + 25:
		_save("x_gameover")
		_key(KEY_ENTER, true)
	if ff == 2 and f == ft + 27:
		_key(KEY_ENTER, false)
	if ff == 2 and f == ft + 55:
		print("dopo riprova stato ", sc.state)
		_key(KEY_ENTER, true)
	if ff == 2 and f == ft + 57:
		_key(KEY_ENTER, false)
	if ff == 2 and f == ft + 80:
		print("ripartito stato ", sc.state)
		sc.t_play = 49.0
		ff = 3
	if ff == 3 and sc.state == 3:
		print("SEMINATI al frame ", f)
		ff = 4
	if ff == 4 and sc.state == 4:
		print("vinto ", sc.won)
		ff = 5
		ft = f
	if ff == 5 and f == ft + 25:
		_save("x_vinto")
		get_tree().quit()
	if f > 1500:
		print("tempo scaduto, fase ", ff)
		get_tree().quit()


# giocatore automatico con riflessi umani (vede ~1 s avanti), per misurare la difficolta' del livello 3
var bot_cool := 0.0
var bot_hits := 0
var bot_seen := {}
var bot_answer_at := -1.0
var bot_min_adv := 100.0
var bot_done := false
var bot_last_report := 0
func _fugabot(sc) -> void:
	if f == 10:
		_key(KEY_ENTER, true)
	if f == 11:
		_key(KEY_ENTER, false)
	if sc == null or sc.get("state") == null:
		return
	var dt := 1.0 / float(Engine.physics_ticks_per_second) if false else get_process_delta_time()
	if sc.state != 1:
		if sc.state >= 2 and not bot_done:
			bot_done = true
			print("FINE: stato ", sc.state, " vinto ", sc.won, " tempo ", snappedf(sc.t_play, 0.1), " urti ", bot_hits, " vantaggio minimo ", snappedf(bot_min_adv, 0.1))
		if bot_done and sc.state == 4:
			get_tree().quit()
		return
	bot_cool -= dt
	bot_min_adv = minf(bot_min_adv, sc.adv)
	for o in sc.obstacles:
		if o.get_meta("hit") and not bot_seen.has(o.get_instance_id()):
			bot_seen[o.get_instance_id()] = true
			bot_hits += 1
	if int(sc.t_play) / 5 != bot_last_report:
		bot_last_report = int(sc.t_play) / 5
		print("t=", int(sc.t_play), " vantaggio ", snappedf(sc.adv, 0.1), " urti ", bot_hits, " velocita' ", snappedf(sc.speed, 0.01), " ostacoli in pista ", sc.obstacles.size())
	var look: float = sc.speed * 1.0 + 3.0
	var blocked := [false, false, false]
	var low_only := [true, true, true]
	var near := [99.0, 99.0, 99.0]
	for o in sc.obstacles:
		if o.get_meta("hit"):
			continue
		var dz: float = sc.runner_z - o.position.z
		var depth: float = float(o.get_meta("depth")) * 0.5
		if dz < -depth - 0.3 or dz > look:
			continue
		var l := int(o.get_meta("lane"))
		blocked[l] = true
		near[l] = minf(near[l], dz - depth)
		if not o.get_meta("low"):
			low_only[l] = false
	var cur: int = sc.lane
	if blocked[cur] and bot_cool <= 0.0:
		var target := -1
		for d in [1, -1, 2, -2]:
			var l2: int = cur + d
			if l2 >= 0 and l2 <= 2 and not blocked[l2]:
				target = l2
				break
		if target == -1:
			for d in [1, -1, 2, -2]:
				var l2: int = cur + d
				if l2 >= 0 and l2 <= 2 and low_only[l2] and not low_only[cur]:
					target = l2
					break
		if target != -1:
			var k := KEY_D if target > cur else KEY_A
			_key(k, true)
			_key(k, false)
			bot_cool = 0.16
	if blocked[cur] and low_only[cur] and near[cur] < sc.speed * 0.22 and sc.jump_t < 0.0:
		_key(KEY_SPACE, true)
		_key(KEY_SPACE, false)
	# risponde giusto alla mamma dopo 1.5 s
	if sc.waiting:
		if bot_answer_at < 0.0:
			bot_answer_at = sc.t_play + 1.5
		elif sc.t_play >= bot_answer_at:
			var slot: int = sc.order.find(int(sc.cur_q["good"]))
			_key([KEY_I, KEY_O, KEY_P][slot], true)
			_key([KEY_I, KEY_O, KEY_P][slot], false)
			bot_answer_at = -1.0
	else:
		bot_answer_at = -1.0


# livello 1: tiene il panino in equilibrio con ~0.25 s di ritardo (come una persona), risponde giusto
var cb_hist: Array = []
var cb_max := 0.0
var cb_done := false
var cb_dir := 0
var cb_ans := -1.0
var cb_rep := 0
func _camerierebot(sc) -> void:
	if f == 10:
		_key(KEY_ENTER, true)
	if f == 11:
		_key(KEY_ENTER, false)
	if sc == null or sc.get("ball_x") == null:
		return
	if sc.state != 1:
		if sc.state >= 2 and not cb_done:
			cb_done = true
			print("FINE: stato ", sc.state, " vinto ", sc.won, " tempo ", snappedf(sc.t_play, 0.1), " massimo spostamento ", snappedf(cb_max, 0.001))
		if cb_done and sc.state == 3:
			get_tree().quit()
		return
	if f == 2:
		sc.rng.seed = int(OS.get_environment("SHOT_SEED")) if OS.get_environment("SHOT_SEED") != "" else 1
	cb_max = maxf(cb_max, absf(sc.ball_x))
	# vede posizione e velocita' con ~0.33 s di ritardo e inclina in proporzione (come una persona attenta)
	cb_hist.append([sc.ball_x, sc.ball_v])
	var seen: Array = cb_hist[maxi(0, cb_hist.size() - 5)]
	var desired := clampf(-(float(seen[0]) * 330.0 + float(seen[1]) * 130.0), -22.0, 22.0)
	var want := 0
	if sc.tilt < desired - 2.5:
		want = 1
	elif sc.tilt > desired + 2.5:
		want = -1
	if want != cb_dir:
		if cb_dir == -1: _key(KEY_A, false)
		if cb_dir == 1: _key(KEY_D, false)
		if want == -1: _key(KEY_A, true)
		if want == 1: _key(KEY_D, true)
		cb_dir = want
	if int(sc.t_play) / 10 != cb_rep:
		cb_rep = int(sc.t_play) / 10
		print("t=", int(sc.t_play), " spostamento massimo finora ", snappedf(cb_max, 0.001))
	if sc.waiting:
		if cb_ans < 0.0:
			cb_ans = sc.t_play + 1.5
		elif sc.t_play >= cb_ans:
			var slot: int = sc.order.find(int(sc.cur_q["good"]))
			_key([KEY_I, KEY_O, KEY_P][slot], true)
			_key([KEY_I, KEY_O, KEY_P][slot], false)
			cb_ans = -1.0
	else:
		cb_ans = -1.0


# livello 4: sequenza di pose della selezionatrice e asciugata (la partita e' "congelata")
# SHOT_POSE: elenco di pose separate da virgola (default tutte); colloquiozoom = primi piani senza HUD
func _colloquio(sc) -> void:
	if sc == null or sc.get("sel") == null:
		return
	var poses := ["parla", "menu", "scrive", "portatile", "telefono", "rialza", "sorride", "perplessa", "stretta", "porta", "WIPE_MID", "WIPE", "WIPE2"]
	var env_p := OS.get_environment("SHOT_POSE")
	if env_p != "":
		poses = Array(env_p.split(","))
	if f == 20:
		sc.start_play()
	if f < 22:
		return
	sc.sweat = 45.0
	sc.impression = 60.0
	sc.ansia = 10.0
	sc.phase = "reazione"
	sc.phase_t = 0.0
	sc.phase_len = 999.0
	sc.iq_timer = 5.0
	sc.q_timer = 6.0
	sc.t_play = 20.0
	var per := 24
	var i := int((f - 40) / per)
	if f < 40:
		return
	if i >= poses.size():
		get_tree().quit()
		return
	var p: String = poses[i]
	var ff := (f - 40) % per
	if ff == 0:
		sc.set_meta("bot_wipe", false)
		if p.begins_with("WIPE"):
			sc.sel.set_mode("menu")
		else:
			sc.sel.set_mode(p)
		if p == "stretta":
			sc.me.shake_target = sc.sel.to_global(Vector3(-0.05, 0.99, 0.68)) + Vector3(0.035, -0.005, 0.1)
			sc.state = sc.S.ENDING
			sc.end_kind = "vinto"
			sc.end_step = 1
			sc.end_t = -999.0
		else:
			sc.me.shake_target = Vector3.ZERO
			sc.me.shake_amt = 0.0
			sc.me.cloth.visible = true
	if p.begins_with("WIPE") and ff == 2:
		sc.set_meta("bot_wipe", true)
	var at := per - 1
	if p == "WIPE_MID":
		at = 6
	if p == "WIPE2":
		at = 30
	if mode == "colloquiozoom":
		sc.hud.visible = false
		sc.cam_attr.dof_blur_far_enabled = false
		if not p.begins_with("WIPE"):
			var head: Vector3 = sc.sel.head.global_position
			var focus := head + Vector3(0, -0.2, 0.1)
			if p in ["scrive", "portatile", "telefono", "menu", "stretta"]:
				focus = sc.sel.to_global(Vector3(0.0, 0.88, 0.42))
			sc.state = 0
			var off := Vector3(0.25, 0.15, 0.75) if (i % 2 == 0) else Vector3(-0.3, 0.25, 0.7)
			sc.cam.position = focus + off
			sc.cam.look_at(focus, Vector3.UP)
			sc.cam.fov = 40.0
		else:
			sc.state = 1
	if ff == at:
		_save("%02d_%s" % [i, p])


# ---------------------------------------------------------------- bot del livello 4
# Gioca come una persona: legge una domanda alla volta (tempo di lettura BOT_RT, a volte sbaglia: BOT_ACC),
# si asciuga quando lei e' distratta e smette quando lei rialza la testa (riflessi BOT_STOP).
var bq := []            # code di cose da fare: [tempo, tipo, slot]
var busy_until := 0.0
var cur_iq := ""
var cur_mq := ""
var stop_at := -1.0
var wiping := false
var bstat := {"min_imp": 100.0, "max_sweat": 0.0, "caught": 0, "iq_bad": 0, "mq_bad": 0, "iq_n": 0, "mq_n": 0}
var brng := RandomNumberGenerator.new()

func _colloquiobot(sc) -> void:
	if sc == null or sc.get("sel") == null:
		return
	var rt := float(OS.get_environment("BOT_RT")) if OS.get_environment("BOT_RT") != "" else 1.2
	var acc := float(OS.get_environment("BOT_ACC")) if OS.get_environment("BOT_ACC") != "" else 0.92
	var stop_rt := float(OS.get_environment("BOT_STOP")) if OS.get_environment("BOT_STOP") != "" else 0.3
	var seed_v := int(OS.get_environment("SHOT_SEED")) if OS.get_environment("SHOT_SEED") != "" else 1
	if f == 10:
		brng.seed = seed_v
		sc.rng.seed = seed_v
		sc.start_play()
	if f < 11:
		return
	var now: float = sc.t_play
	if sc.state != 1:
		if sc.state == 3 or (sc.state == 2 and sc.end_t > 0.5):
			print("FINE: esito ", sc.end_kind if sc.end_kind != "" else "?", " tempo %.1f" % now, " imp %.0f sudore %.0f ansia %.0f" % [sc.impression, sc.sweat, sc.ansia], " ", bstat)
			get_tree().quit()
		return
	bstat["min_imp"] = minf(bstat["min_imp"], sc.impression)
	bstat["max_sweat"] = maxf(bstat["max_sweat"], sc.sweat)
	bstat["caught"] = sc.caught_count
	# nuove domande: una persona le legge una alla volta (prima quella arrivata prima)
	if sc.iq_waiting and str(sc.iq_cur.get("q", "")) != cur_iq:
		cur_iq = str(sc.iq_cur.get("q", ""))
		var start := maxf(now, busy_until)
		busy_until = start + maxf(0.5, brng.randfn(rt, rt * 0.22))
		bq.append([busy_until, "iq"])
	if sc.waiting and str(sc.cur_q.get("q", "")) != cur_mq:
		cur_mq = str(sc.cur_q.get("q", ""))
		var start2 := maxf(now, busy_until)
		busy_until = start2 + maxf(0.5, brng.randfn(rt, rt * 0.22))
		bq.append([busy_until, "mq"])
	for item in bq.duplicate():
		if now >= float(item[0]):
			bq.erase(item)
			var good := brng.randf() < acc
			if item[1] == "iq" and sc.iq_waiting:
				var slot: int = sc.iq_order.find(int(sc.iq_cur["good"]))
				if not good:
					slot = (slot + 1 + brng.randi() % 2) % 3
					bstat["iq_bad"] += 1
				bstat["iq_n"] += 1
				sc._answer_interview(slot)
			elif item[1] == "mq" and sc.waiting:
				var slot2: int = sc.order.find(int(sc.cur_q["good"]))
				if not good:
					slot2 = (slot2 + 1 + brng.randi() % 2) % 3
					bstat["mq_bad"] += 1
				bstat["mq_n"] += 1
				sc._answer(slot2)
	# fazzoletto: quando lei e' chiaramente distratta; smette (coi riflessi) appena lei rialza la testa
	var distracted: bool = sc.sel.mode in ["menu", "scrive", "portatile", "telefono"] and sc.sel.mode_t > 0.35
	var tell: bool = sc.sel.mode == "rialza" or sc.sel.attention > 0.3
	if wiping:
		if tell and stop_at < 0.0:
			stop_at = now + maxf(0.12, brng.randfn(stop_rt, stop_rt * 0.25))
		if (stop_at >= 0.0 and now >= stop_at) or sc.sweat < 6.0:
			wiping = false
			stop_at = -1.0
	else:
		if distracted and not tell and sc.sweat > 30.0:
			wiping = true
			stop_at = -1.0
	sc.set_meta("bot_wipe", wiping)
	if f % 150 == 0:
		print("t=%.1f imp %.0f sudore %.0f ansia %.0f fase %s modo %s" % [now, sc.impression, sc.sweat, sc.ansia, sc.phase, sc.sel.mode])


# ------------------------------------------------------------ livello 5 (mamma3d)
var m_pose := OS.get_environment("SHOT_POSE")
var m_done := false
var m_hearts := 3

func _walls_for(sc, cam_p: Vector3, focus: Vector3) -> void:
	for w in sc.info["walls"]:
		if w["always"]:
			continue
		var low := false
		for y in [0.3, 1.2]:
			for dx in [-1.0, 0.0, 1.0]:
				if sc._ray_hits_wall(cam_p, focus + Vector3(dx, y, 0), w):
					low = true
		(w["node"] as Node3D).position.y = -(2.7 - 0.32) if low else 0.0

func _view(sc, pos: Vector3, look: Vector3, fov: float, lower: bool = true) -> void:
	sc.cam.position = pos
	sc.cam.look_at(look, Vector3.UP)
	sc.cam.fov = fov
	if lower:
		_walls_for(sc, pos, look)

func _mamma(sc) -> void:
	if sc == null or sc.get("mom") == null:
		return
	sc.hud.visible = OS.get_environment("SHOT_NOHUD") != "1"
	if m_pose == "casa":
		sc.hud.visible = false
		sc.ui.visible = false
		var views := [
			[Vector3(7, 15.5, 15.5), Vector3(7, 0, 5.2), 52.0, "pianta"],
			[Vector3(4.4, 4.2, 11.6), Vector3(2.4, 0.6, 8.0), 55.0, "soggiorno"],
			[Vector3(10.0, 4.4, 11.4), Vector3(11.8, 0.6, 7.8), 55.0, "cucina"],
			[Vector3(2.6, 5.0, 6.4), Vector3(2.4, 0.5, 1.8), 55.0, "camera"],
			[Vector3(9.8, 5.0, 6.4), Vector3(9.8, 0.5, 1.8), 55.0, "cameretta"],
			[Vector3(6.5, 5.0, 6.0), Vector3(6.5, 0.5, 1.8), 50.0, "bagno"],
			[Vector3(12.6, 4.6, 6.6), Vector3(12.8, 0.5, 2.4), 50.0, "ripostiglio"],
			[Vector3(5.0, 4.2, 8.6), Vector3(5.0, 0.5, 4.9), 60.0, "corridoio"],
		]
		var i := int((f - 40) / 12)
		if f >= 40 and i < views.size():
			var v: Array = views[i]
			_view(sc, v[0], v[1], v[2])
			if (f - 40) % 12 == 11:
				_save(str(v[3]))
		elif f >= 40:
			get_tree().quit()
		return
	if m_pose == "intro":
		if f == 25:
			_save("intro")
		if f == 26:
			# clic vero col mouse sul bottone principale
			var bt: Button = sc.hud.overlay_buttons.get_child(0)
			var c := bt.get_global_rect().get_center()
			for down in [true, false]:
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT
				mb.pressed = down
				mb.position = c
				mb.global_position = c
				Input.parse_input_event(mb)
		if f == 40:
			print("DOPO CLIC stato=%d overlay=%s" % [sc.state, str(sc.hud.overlay.visible)])
			sc.hearts = 0
			sc._start_ending("presa")
		if f == 120:
			_save("gameover")
		if f >= 121:
			get_tree().quit()
		return
	if m_pose == "pg":
		sc.hud.visible = false
		# figlio e mamma in soggiorno, inquadrati da vicino
		var poses := [
			["me", "corsa", 3.2, Vector3(1, 0, 0)], ["me", "corsa", 4.4, Vector3(0, 0, 1)], ["me", "corsa", 0.0, Vector3(0.6, 0, 1)],
			["mom", "corsa", 3.4, Vector3(1, 0, 0)], ["mom", "corsa", 3.4, Vector3(0, 0, 1)], ["mom", "minaccia", 0.0, Vector3(0.5, 0, 1)],
			["mom", "lancia", 0.0, Vector3(1, 0, 0.3)], ["mom", "fiatone", 0.0, Vector3(0.7, 0, 1)], ["mom", "seduta_terra", 0.0, Vector3(0.6, 0, 1)],
			["mom", "abbraccia", 0.0, Vector3(0.3, 0, 1)], ["mom", "sconvolta", 0.0, Vector3(0.2, 0, 1)],
			["me", "colpito", 0.0, Vector3(0.6, 0, 1)], ["me", "guarda_tel", 0.0, Vector3(0.5, 0, 1)], ["me", "orecchio", 0.0, Vector3(0.8, 0, 1)],
		]
		if OS.get_environment("POSE_WHO") != "":
			poses = poses.filter(func(q): return q[0] == OS.get_environment("POSE_WHO"))
		var i := int((f - 40) / 24)
		if f >= 40 and i < poses.size():
			var pz: Array = poses[i]
			var who: Node3D = sc.me if pz[0] == "me" else sc.mom
			var other: Node3D = sc.mom if pz[0] == "me" else sc.me
			other.position = Vector3(12.5, 0, 9.8)
			who.position = Vector3(5.0, 0, 8.3)
			who.rotation.y = 0.0
			who.visible = true
			if (f - 40) % 24 == 0:
				who.rag.mode = ""
				who.rag.set_mode(pz[1])
			who.speed = pz[2]
			who.sit = 1.0 if pz[1] in ["seduta_terra", "abbraccia"] else 0.0
			var d: Vector3 = (pz[3] as Vector3).normalized()
			var focus := who.position + Vector3(0, 0.85 - 0.35 * who.sit, 0)
			_view(sc, focus + d * 2.6 + Vector3(0, 0.5, 0), focus, 40.0)
			if pz[1] == "lancia" and (f - 40) % 24 == 0:
				pass
			var shot_at := 23 if pz[1] != "lancia" else 13
			if (f - 40) % 24 == shot_at:
				_save("%02d_%s_%s_%d" % [i, pz[0], pz[1], int(pz[2] * 10)])
		elif f >= 40:
			get_tree().quit()
		return
	# partita vera con il bot (e finali forzati)
	if f == 30:
		_key(KEY_ENTER, true)
	if f == 32:
		_key(KEY_ENTER, false)
	if f < 34:
		return
	if m_pose == "presa":
		# bloccato in un angolo con la mamma addosso: le prese devono essere distanziate
		if f == 40:
			sc.me_p = Vector2(0.4, 0.4)
			sc.mom_p = Vector2(1.0, 0.9)
		if f > 40 and f % 10 == 0:
			print("PRESA f=%d cuori=%d stato=%s inv=%.2f me=%s" % [f, sc.hearts, sc.mom_state, sc.invuln, str(sc.me_p)])
		if f >= 600:
			get_tree().quit()
		return
	if m_pose == "stanca" and f == 80:
		sc.fatigue = 99.0
	if m_pose == "azzurro":
		if f == 40:
			sc.me_p = sc.info["phone"]["pos"] + Vector2(0.15, 0.2)
			sc.mom_p = Vector2(10.5, 9.5)
			sc.press_e()
		if f == 60:
			sc._start_call()
		if f > 70 and f % 8 == 0 and sc.phone_state == "dial":
			sc._digit(int(sc.pin[sc.typed.length()]))
		sc.mom_p = sc.mom_p if f < 70 else sc.mom_p
	if m_pose == "panni":
		if f == 40:
			sc.me_p = Vector2(12.85, 2.85)
			sc.mom_p = Vector2(1.0, 9.5)
			sc.seen_t = 5.0
			sc.press_e()
	if m_pose in ["gioco", "stanca"]:
		if OS.get_environment("BOT_KIND") == "loop":
			_mbot3(sc)
		elif OS.get_environment("BOT_KIND") == "field":
			_mbot4(sc)
		else:
			_mbot2(sc)
	if sc.state == 3 and not m_done:
		m_done = true
		print("FINE %s t=%.1f fat %.0f cuori %d rabbia %.0f" % [sc.end_kind, sc.t_play, sc.fatigue, sc.hearts, sc.anger])
		if OS.get_environment("SHOT_DIR") == "/tmp":
			get_tree().quit()
	var every := 30 if m_pose != "gioco" else 45
	if OS.get_environment("SHOT_DIR") == "/tmp":
		every = int(OS.get_environment("BOT_EVERY")) if OS.get_environment("BOT_EVERY") != "" else 300
		if sc.hearts != m_hearts:
			print("  COLPO f=%d stato mamma %s stun %.2f me %s mom %s" % [f, sc.mom_state, sc.stun, sc.me_p, sc.mom_p])
			m_hearts = sc.hearts
	if f % every == 0:
		if OS.get_environment("SHOT_DIR") != "/tmp":
			_save("t%04d" % f)
		print("f=%d %s fat %.0f cuori %d fiato %.0f dist %.1f me %s v %.1f mom %s mv %.1f" % [f, sc.mom_state, sc.fatigue, sc.hearts, sc.stamina, sc.me_p.distance_to(sc.mom_p), sc.me_p, sc.me_v.length(), sc.mom_p, sc.mom_v.length()])
	var lim := int(OS.get_environment("SHOT_FRAMES")) if OS.get_environment("SHOT_FRAMES") != "" else 600
	if f > lim:
		get_tree().quit()


# bot che scappa: sceglie la direzione che lo allontana di piu' dalla mamma (senza incastrarsi)
var bot_dir := Vector2.ZERO
var bot_t := 0.0
func _mbot(sc) -> void:
	if sc.state != 1:
		sc.set_meta("bot_move", Vector2.ZERO)
		return
	bot_t -= 1.0 / 30.0
	var p: Vector2 = sc.me_p
	var m: Vector2 = sc.mom_p
	var dodge: bool = sc.mom_state == "throw" and not sc.thrown
	if bot_t <= 0.0 or dodge:
		bot_t = 0.25
		var best := Vector2.ZERO
		var bs := -1e9
		for k in 16:
			var a := float(k) / 16.0 * TAU
			var d := Vector2(cos(a), sin(a))
			var q: Vector2 = p
			for s in 4:
				q = sc._collide(q + d * 0.3, sc.ME_R)
			var moved := q.distance_to(p)
			var score := q.distance_to(m) * 1.0 + moved * 1.5
			# meglio non infilarsi negli angoli: spazio libero intorno
			var free := 0.0
			for k2 in 4:
				var a2 := float(k2) / 4.0 * TAU
				free += sc._collide(q + Vector2(cos(a2), sin(a2)) * 0.8, sc.ME_R).distance_to(q)
			score += free * 0.6
			if dodge:
				var to_me := (p - m).normalized()
				score += absf(d.dot(Vector2(-to_me.y, to_me.x))) * 3.0
			score += d.dot(bot_dir) * 0.6 + randf() * 0.3
			# skill del bot: piu' basso = sceglie peggio
			score += randf() * float(OS.get_environment("BOT_NOISE") if OS.get_environment("BOT_NOISE") != "" else "0")
			if score > bs:
				bs = score
				best = d
		bot_dir = best
	sc.set_meta("bot_move", bot_dir)
	sc.set_meta("bot_sprint", p.distance_to(m) < 3.2)
	# risponde alle domande (giusto 70% delle volte) dopo un po'
	if sc.waiting and sc.q_timer < sc.q_limit - 1.8:
		var good: int = sc.order.find(int(sc.cur_q["good"]))
		var pick := good if randf() < 0.7 else (good + 1) % 3
		sc._answer(pick)


# bot "umano": corre verso il punto della casa che lui raggiunge molto prima della mamma
# (cosi' gira intorno ai mobili e fa i giri tra soggiorno, corridoio e cucina), schiva i lanci
var wps: Array = []
var bot_path := PackedVector2Array()
var bot_pi := 0
var dodge_dir := Vector2.ZERO
var dodge_t := 0.0
var react := 0.0
var bot_goal := Vector2.ZERO

func _plen(sc, a: Vector2, b: Vector2) -> float:
	var pts: PackedVector2Array = sc.astar.get_point_path(sc._free_cell(sc._cell(a)), sc._free_cell(sc._cell(b)))
	if pts.size() == 0:
		return 999.0
	var l := 0.0
	for i in pts.size() - 1:
		l += pts[i].distance_to(pts[i + 1])
	return l

func _mbot2(sc) -> void:
	var noise := float(OS.get_environment("BOT_NOISE")) if OS.get_environment("BOT_NOISE") != "" else 0.0
	if wps.is_empty():
		# un giocatore che ha capito il livello evita le stanze cieche (una sola porta): gira
		# tra soggiorno, corridoio e cucina
		for x in range(1, 28):
			for y in range(9, 21):
				var c := Vector2(x * 0.5, y * 0.5)
				if not sc.astar.is_point_solid(sc._cell(c)):
					wps.append(c)
	if sc.state != 1:
		sc.set_meta("bot_move", Vector2.ZERO)
		return
	var p: Vector2 = sc.me_p
	var m: Vector2 = sc.mom_p
	bot_t -= 1.0 / 30.0
	if bot_t <= 0.0:
		bot_t = 0.4 + noise * 0.4
		var best: Vector2 = p
		var bs := -1e9
		for w in wps:
			var dm: float = w.distance_to(m)
			var dme: float = w.distance_to(p)
			if dme > 6.0 or dme < 1.5:
				continue
			var lme := _plen(sc, p, w)
			var lm := _plen(sc, m, w)
			# non passare vicino alla mamma: il percorso conta se ci arrivo prima io con margine
			var score := lm - lme * 1.6 + randf() * noise * 4.0
			if score > bs:
				bs = score
				best = w
		# isteresi: non cambia meta a ogni ripensamento
		if bot_goal != Vector2.ZERO and bot_goal.distance_to(p) > 0.6:
			var keep := _plen(sc, m, bot_goal) - _plen(sc, p, bot_goal) * 1.6
			if keep > bs - 1.5:
				best = bot_goal
		bot_goal = best
		bot_path = sc.astar.get_point_path(sc._free_cell(sc._cell(p)), sc._free_cell(sc._cell(best)))
		bot_pi = 0
	var dir := Vector2.ZERO
	while bot_pi < bot_path.size() and bot_path[bot_pi].distance_to(p) < 0.25:
		bot_pi += 1
	if bot_pi < bot_path.size():
		dir = (bot_path[bot_pi] - p).normalized()
	# schiva: quando lei carica il lancio, scarta di lato (con un tempo di reazione)
	if sc.mom_state == "throw" and not sc.thrown:
		react += 1.0 / 30.0
		if react > 0.3 + noise * 0.2 and dodge_t <= 0.0 and randf() > noise * 0.5:
			var to_me := (p - m).normalized()
			var side := Vector2(-to_me.y, to_me.x)
			if side.dot(dir) < 0.0:
				side = -side
			dodge_dir = side
			dodge_t = 0.45
	else:
		react = 0.0
	if dodge_t > 0.0:
		dodge_t -= 1.0 / 30.0
		dir = (dodge_dir * 1.0 + dir * 0.3).normalized()
	sc.set_meta("bot_move", dir)
	sc.set_meta("bot_sprint", (p.distance_to(m) < 2.4 and sc.stamina > 25.0) or dodge_t > 0.0 or p.distance_to(m) < 1.4)
	if sc.waiting and sc.q_timer < sc.q_limit - 1.8 - noise * 1.5:
		var good: int = sc.order.find(int(sc.cur_q["good"]))
		var pick := good if randf() < 0.75 - noise * 0.2 else (good + 1) % 3
		sc._answer(pick)


# bot "giro": il giocatore che ha capito il trucco gira in tondo corridoio -> cucina -> soggiorno
# tenendosi dalla parte opposta del giro rispetto alla mamma
const LOOP := [Vector2(1.6, 4.9), Vector2(9.6, 4.9), Vector2(9.6, 6.4), Vector2(8.6, 8.3), Vector2(7.2, 8.3), Vector2(5.5, 6.6), Vector2(1.6, 6.6)]
var loop_len := 0.0
var loop_dir := 1.0

func _loop_s(p: Vector2) -> float:
	var best := 0.0
	var bd := 1e9
	var acc := 0.0
	for i in LOOP.size():
		var a: Vector2 = LOOP[i]
		var b: Vector2 = LOOP[(i + 1) % LOOP.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p)
		if d < bd:
			bd = d
			best = acc + a.distance_to(q)
		acc += a.distance_to(b)
	loop_len = acc
	return best

func _loop_p(s: float) -> Vector2:
	s = fposmod(s, loop_len)
	for i in LOOP.size():
		var a: Vector2 = LOOP[i]
		var b: Vector2 = LOOP[(i + 1) % LOOP.size()]
		var l := a.distance_to(b)
		if s <= l:
			return a.lerp(b, s / l)
		s -= l
	return LOOP[0]

func _mbot3(sc) -> void:
	var noise := float(OS.get_environment("BOT_NOISE")) if OS.get_environment("BOT_NOISE") != "" else 0.0
	if sc.state != 1:
		sc.set_meta("bot_move", Vector2.ZERO)
		return
	var p: Vector2 = sc.me_p
	var m: Vector2 = sc.mom_p
	var sp := _loop_s(p)
	var sm := _loop_s(m)
	var ahead := fposmod(sm - sp, loop_len)      # quanto e' avanti la mamma nel verso +
	bot_t -= 1.0 / 30.0
	if bot_t <= 0.0:
		bot_t = 0.3 + noise * 0.5
		# scappa nel verso in cui lei e' piu' lontana
		loop_dir = -1.0 if ahead < loop_len * 0.5 else 1.0
	var target := _loop_p(sp + loop_dir * 1.2)
	var dir := (target - p).normalized()
	if sc.mom_state == "throw" and not sc.thrown:
		react += 1.0 / 30.0
		if react > 0.3 + noise * 0.2 and dodge_t <= 0.0 and randf() > noise * 0.5:
			var to_me := (p - m).normalized()
			var side := Vector2(-to_me.y, to_me.x)
			if side.dot(dir) < 0.0:
				side = -side
			dodge_dir = side
			dodge_t = 0.4
	else:
		react = 0.0
	if dodge_t > 0.0:
		dodge_t -= 1.0 / 30.0
		dir = (dodge_dir * 1.0 + dir * 0.4).normalized()
	sc.set_meta("bot_move", dir)
	sc.set_meta("bot_sprint", (p.distance_to(m) < 2.4 and sc.stamina > 25.0) or dodge_t > 0.0 or p.distance_to(m) < 1.4)
	if sc.waiting and sc.q_timer < sc.q_limit - 1.8 - noise * 1.5:
		var good: int = sc.order.find(int(sc.cur_q["good"]))
		var pick := good if randf() < 0.75 - noise * 0.2 else (good + 1) % 3
		sc._answer(pick)


# bot "campo": distanze vere (Dijkstra sulla griglia) da lui e dalla mamma; va nel punto della
# zona ad anello (corridoio, soggiorno, cucina) piu' lontano da lei che raggiunge prima di lei
func _field(sc, from: Vector2) -> PackedFloat32Array:
	var gw: int = sc.GRID.x
	var gh: int = sc.GRID.y
	var dist := PackedFloat32Array()
	dist.resize(gw * gh)
	dist.fill(1e9)
	var c0: Vector2i = sc._free_cell(sc._cell(from))
	var open: Array = [c0]
	dist[c0.y * gw + c0.x] = 0.0
	var dirs := [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, 1.414], [1, -1, 1.414], [-1, 1, 1.414], [-1, -1, 1.414]]
	# BFS a "ondate" (pesi quasi uniformi): abbastanza preciso per il bot
	var head := 0
	while head < open.size():
		var c: Vector2i = open[head]
		head += 1
		var dc: float = dist[c.y * gw + c.x]
		for d in dirs:
			var n := Vector2i(c.x + d[0], c.y + d[1])
			if n.x < 0 or n.y < 0 or n.x >= gw or n.y >= gh or sc.astar.is_point_solid(n):
				continue
			if d[2] > 1.0 and (sc.astar.is_point_solid(Vector2i(c.x + d[0], c.y)) or sc.astar.is_point_solid(Vector2i(c.x, c.y + d[1]))):
				continue
			var nd: float = dc + float(d[2]) * sc.CELL
			if nd < dist[n.y * gw + n.x] - 0.01:
				dist[n.y * gw + n.x] = nd
				open.append(n)
	return dist

var f_goal := Vector2i(-1, -1)
func _mbot4(sc) -> void:
	var noise := float(OS.get_environment("BOT_NOISE")) if OS.get_environment("BOT_NOISE") != "" else 0.0
	if sc.state != 1:
		sc.set_meta("bot_move", Vector2.ZERO)
		return
	var p: Vector2 = sc.me_p
	var m: Vector2 = sc.mom_p
	var gw: int = sc.GRID.x
	bot_t -= 1.0 / 30.0
	if bot_t <= 0.0:
		bot_t = 0.3 + noise * 0.4
		var dm := _field(sc, m)
		var dp := _field(sc, p)
		var best := Vector2i(-1, -1)
		var bs := -1e9
		for y in range(22, 54):
			for x in range(1, 69):
				var i := y * gw + x
				if dp[i] > 4.0 or dp[i] < 1.6 or dp[i] >= dm[i] - 0.5:
					continue
				# lontano da lei, ma senza infilarsi negli angoli (spazio libero intorno)
				var cx := Vector2((x + 0.5) * sc.CELL, (y + 0.5) * sc.CELL)
				var wall := 0.0
				for k in 4:
					var a := float(k) * PI * 0.5
					wall += sc._collide(cx + Vector2(cos(a), sin(a)) * 0.9, sc.ME_R).distance_to(cx)
				var score: float = dm[i] - 0.4 * dp[i] + wall * 0.5 + randf() * noise * 2.0
				if score > bs:
					bs = score
					best = Vector2i(x, y)
		if best.x < 0:
			# nessun posto sicuro: allontanati e basta
			best = sc._free_cell(sc._cell(p + (p - m).normalized() * 1.5))
		f_goal = best
		bot_path = sc.astar.get_point_path(sc._free_cell(sc._cell(p)), f_goal)
		bot_pi = 0
	var dir := Vector2.ZERO
	while bot_pi < bot_path.size() and bot_path[bot_pi].distance_to(p) < 0.25:
		bot_pi += 1
	if bot_pi < bot_path.size():
		var tgt: Vector2 = bot_path[bot_pi]
		for j in range(bot_pi, mini(bot_path.size(), bot_pi + 8)):
			if sc.clear_line(p, bot_path[j], sc.ME_R - 0.02):
				tgt = bot_path[j]
		dir = (tgt - p).normalized()
	if sc.mom_state == "throw" and not sc.thrown:
		react += 1.0 / 30.0
		if react > 0.3 + noise * 0.2 and dodge_t <= 0.0 and randf() > noise * 0.5:
			var to_me := (p - m).normalized()
			var side := Vector2(-to_me.y, to_me.x)
			if side.dot(dir) < 0.0:
				side = -side
			dodge_dir = side
			dodge_t = 0.4
	else:
		react = 0.0
	if dodge_t > 0.0:
		dodge_t -= 1.0 / 30.0
		dir = (dodge_dir * 1.0 + dir * 0.4).normalized()
	sc.set_meta("bot_move", dir)
	sc.set_meta("bot_sprint", (p.distance_to(m) < 2.4 and sc.stamina > 25.0) or dodge_t > 0.0 or p.distance_to(m) < 1.4)
	if sc.waiting and sc.q_timer < sc.q_limit - 1.8 - noise * 1.5:
		var good: int = sc.order.find(int(sc.cur_q["good"]))
		var pick := good if randf() < 0.75 - noise * 0.2 else (good + 1) % 3
		sc._answer(pick)


# --- livelli 6-10: INVIO al frame 20, schermate ai frame di SHOT_FRAMES, bot semplice per livello
var held := {}
func _hold(k: int, on: bool) -> void:
	if held.get(k, false) != on:
		held[k] = on
		_key(k, on)

func _tap(k: int) -> void:
	_key(k, true)
	_key(k, false)

func _gioca(sc) -> void:
	if sc == null:
		return
	if not ("state" in sc):
		if f > 30:
			print("SCENA ROTTA")
			get_tree().quit()
		return
	var frames := OS.get_environment("SHOT_FRAMES").split(",")
	if f == 20:
		_tap(KEY_ENTER)
	if str(f) in frames and out != "none":
		_save("f%d" % f)
	if f > int(frames[frames.size() - 1]):
		print("STATO FINE ", sc.state, " won ", sc.won, " ansia ", sc.ansia, " t ", snappedf(sc.t_play, 0.1), " me ", sc.get("my_score"), " zia ", sc.get("zia_score"))
		get_tree().quit()
		return
	if f < 22 or sc.state != 1:
		return
	var skill := float(OS.get_environment("BOT_SKILL")) if OS.get_environment("BOT_SKILL") != "" else 1.0
	var lv: String = sc.get_script().resource_path.get_file()
	# risponde alla mamma (giusto con probabilita' skill) dopo ~1.5 s
	var mom_ok := true
	if lv == "call3d.gd":
		mom_ok = sc.muted
	if mom_ok and sc.waiting and sc.q_timer < sc.q_limit - 1.5 and f % 7 == 0:
		var good := 0
		for i in 3:
			if int(sc.order[i]) == int(sc.cur_q["good"]):
				good = i
		var pick := good if randf() < skill else (good + 1) % 3
		_tap([KEY_I, KEY_O, KEY_P][pick])
	if lv == "funambolo3d.gd":
		var x: float = sc.lean + sc.lean_v * 0.35
		_hold(KEY_A, x > 0.02)
		_hold(KEY_D, x < -0.02)
	elif lv == "funerale3d.gd":
		if sc.qte_on and sc.qte_t < sc.qte_lim - 0.55:
			var k: int = sc.qte_key if randf() < skill else KEY_W if sc.qte_key != KEY_W else KEY_S
			_tap(k)
	elif lv == "call3d.gd":
		var want_mute: bool = sc.muted
		var boss_urg: float = sc.boss_timer if sc.boss_waiting and sc.boss_timer < sc.boss_limit - 1.2 else 99.0
		var mom_urg: float = sc.q_timer if sc.waiting else 99.0
		if sc.waiting:
			want_mute = true
		if boss_urg < 99.0 and boss_urg < mom_urg:
			want_mute = false
		if want_mute != sc.muted and f % 5 == 0:
			_tap(KEY_M)
		elif not sc.muted and boss_urg < 99.0 and f % 6 == 0:
			var good := 0
			for i in 3:
				if int(sc.boss_order[i]) == int(sc.boss_cur["good"]):
					good = i
			var pick := good if randf() < skill else (good + 1) % 3
			_tap([KEY_1, KEY_2, KEY_3][pick])
	elif lv == "patente3d.gd":
		var target := 1.75
		var brake := false
		var zc: float = sc.car.position.z
		var oncoming := false
		for o in sc.obstacles:
			var dz: float = zc - float(o["z"])
			if o["kind"] == "contromano" and dz < 40.0 and dz > -3.0:
				oncoming = true
		for o in sc.obstacles:
			var dz: float = zc - float(o["z"])
			if dz < -2.0 or dz > 30.0:
				continue
			match str(o["kind"]):
				"buca":
					target = 0.2 if float(o["x"]) > 1.2 else 2.6
				"doppiafila":
					if dz < 22.0:
						target = -1.6 if not oncoming else 1.75
						brake = oncoming and dz < 14.0
				"monopattino":
					if dz < 12.0:
						target = 0.1 if not oncoming else 1.75
						brake = oncoming
				"semaforo":
					if int(o["phase"]) == 2 and dz < 13.0 and dz > 0.5:
						brake = true
				"anatre":
					var dk: Array = o["ducks"]
					var lx: float = (dk[dk.size() - 1] as Node3D).position.x
					var fx: float = (dk[0] as Node3D).position.x
					if dz < 12.0 and dz > 0.0 and lx < sc.cx + 1.6 and fx > sc.cx - 1.6:
						brake = true
		if randf() > skill and f % 40 < 4:
			target += 2.0
		var err: float = target - sc.cx
		_hold(KEY_D, err > 0.15)
		_hold(KEY_A, err < -0.15)
		_hold(KEY_S, brake)
	elif lv == "eredita3d.gd":
		var mp: Vector2 = sc.me_p
		var zp: Vector2 = sc.zia_p
		var target: Vector2 = mp
		if not sc.me_item.is_empty():
			target = sc.MY_TRUNK
		elif not sc.zia_item.is_empty() and mp.distance_to(zp) < 4.0 and sc.dash_cd <= 0.0:
			target = zp
			if mp.distance_to(zp) < 1.8 and f % 3 == 0:
				sc.me_dir = (zp - mp).normalized()
				_tap(KEY_SHIFT)
		else:
			var best := 999.0
			for it in sc.items:
				if it["state"] != "ground":
					continue
				var d: float = mp.distance_to(it["p"]) / (2.0 if it["wanted"] else 1.0) - float(it["val"]) * 0.1
				if d < best:
					best = d
					target = it["p"]
		var dir: Vector2 = sc._steer(mp, target)
		# scansa la zia quando sta per tirare la borsetta (se e' bravo)
		if sc.zia_state == "swing" and mp.distance_to(zp) < 2.2 and randf() < skill:
			dir = (mp - zp).normalized()
		if randf() > skill and f % 30 < 14:
			dir = dir.rotated(1.4)
		sc.set_meta("bot_move", dir)
	elif lv == "aldila3d.gd":
		if not sc.cur.is_empty() and sc.ui.stamp == 0 and sc.soul_t < sc.soul_lim - 1.2:
			var hell: bool = sc.cur["hell"]
			if randf() > skill:
				hell = not hell
			_tap(KEY_D if hell else KEY_A)


# ------------------------------------------------------------ REGIA per i trailer (--write-movie)
# REGIA_T = secondi di gioco prima del finale forzato, REGIA_END = win / lose / none
var rg_t0 := -1.0
var rg_end_f := -1
func _regia(sc) -> void:
	if sc == null or sc.get("state") == null:
		return
	var lv: String = sc.get_script().resource_path.get_file()
	var intro := 55
	if f < intro:
		return
	var T := float(OS.get_environment("REGIA_T")) if OS.get_environment("REGIA_T") != "" else 16.0
	var END := OS.get_environment("REGIA_END")
	if rg_end_f > 0:
		if f >= rg_end_f + 110:
			get_tree().quit()
		return
	if sc.state != 1 and rg_t0 >= 0.0 and f > intro + 60:
		rg_end_f = f
		print("REGIA_FINE ", f, " stato ", sc.state)
		return
	if sc.state == 1 and rg_t0 < 0.0:
		rg_t0 = float(f)
		print("REGIA_INIZIO ", f)
	if rg_t0 >= 0.0 and float(f) - rg_t0 >= T * 30.0 and sc.state == 1:
		if END == "lose":
			sc.ansia = 100.0
			sc.hud.set_ansia(100.0)
			if sc.get("ansia_lose_text") != null:
				sc._finish(false, sc.ansia_lose_text)
			elif lv == "fuga3d.gd":
				sc._finish(false, "La mamma ha chiamato lei i carabinieri\nper sapere dove sei.\nOra ti cercano in due.")
			elif lv == "appuntamento3d.gd":
				sc.giulia.set_mode("offesa")
				sc._finish(false, "La mamma e' entrata nel ristorante\ncol cappotto sopra la vestaglia.\nSi e' seduta al vostro tavolo e ha ordinato per tutti.")
			elif lv == "cameriere3d.gd":
				sc._finish(false, "La mamma e' gia' sotto casa tua\ncon la parmigiana e il giubbotto.")
			return
		elif END == "win":
			var lt := {"cameriere3d.gd": 60.0, "appuntamento3d.gd": 60.0, "colloquio3d.gd": 60.0, "fuga3d.gd": 50.0}
			if sc.get("level_time") != null:
				sc.t_play = maxf(sc.t_play, float(sc.level_time) - 0.01)
			elif lt.has(lv):
				sc.t_play = maxf(sc.t_play, float(lt[lv]) - 0.01)
			print("REGIA_FORZA ", END, " t_play=", sc.t_play, " stato=", sc.state)
			return
		else:
			rg_end_f = f - 80
			print("REGIA_FINE ", f, " taglio")
			return
	var g := f - intro + 5
	var fs := f
	f = g
	if lv == "cameriere3d.gd":
		_camerierebot(sc)
	elif lv == "fuga3d.gd":
		_fugabot(sc)
	elif lv == "colloquio3d.gd":
		_colloquiobot(sc)
	elif lv == "mamma3d.gd":
		if f == 10:
			_tap(KEY_ENTER)
		_mbot4(sc)
		if sc.waiting and sc.q_timer < sc.q_limit - 1.5 and f % 9 == 0:
			var slot: int = sc.order.find(int(sc.cur_q["good"]))
			_tap([KEY_I, KEY_O, KEY_P][slot])
	else:
		_gioca_bot(sc)
	f = fs

func _gioca_bot(sc) -> void:
	if sc == null:
		return
	if not ("state" in sc):
		if f > 30:
			print("SCENA ROTTA")
			get_tree().quit()
		return
	if f == 10:
		_tap(KEY_ENTER)
	if f < 12 or sc.state != 1:
		return
	var skill := float(OS.get_environment("BOT_SKILL")) if OS.get_environment("BOT_SKILL") != "" else 1.0
	var lv: String = sc.get_script().resource_path.get_file()
	# risponde alla mamma (giusto con probabilita' skill) dopo ~1.5 s
	var mom_ok := true
	if lv == "call3d.gd":
		mom_ok = sc.muted
	if mom_ok and sc.waiting and sc.q_timer < sc.q_limit - 1.5 and f % 7 == 0:
		var good := 0
		for i in 3:
			if int(sc.order[i]) == int(sc.cur_q["good"]):
				good = i
		var pick := good if randf() < skill else (good + 1) % 3
		_tap([KEY_I, KEY_O, KEY_P][pick])
	if lv == "funambolo3d.gd":
		var x: float = sc.lean + sc.lean_v * 0.35
		_hold(KEY_A, x > 0.02)
		_hold(KEY_D, x < -0.02)
	elif lv == "funerale3d.gd":
		if sc.qte_on and sc.qte_t < sc.qte_lim - 0.55:
			var k: int = sc.qte_key if randf() < skill else KEY_W if sc.qte_key != KEY_W else KEY_S
			_tap(k)
	elif lv == "call3d.gd":
		var want_mute: bool = sc.muted
		var boss_urg: float = sc.boss_timer if sc.boss_waiting and sc.boss_timer < sc.boss_limit - 1.2 else 99.0
		var mom_urg: float = sc.q_timer if sc.waiting else 99.0
		if sc.waiting:
			want_mute = true
		if boss_urg < 99.0 and boss_urg < mom_urg:
			want_mute = false
		if want_mute != sc.muted and f % 5 == 0:
			_tap(KEY_M)
		elif not sc.muted and boss_urg < 99.0 and f % 6 == 0:
			var good := 0
			for i in 3:
				if int(sc.boss_order[i]) == int(sc.boss_cur["good"]):
					good = i
			var pick := good if randf() < skill else (good + 1) % 3
			_tap([KEY_1, KEY_2, KEY_3][pick])
	elif lv == "patente3d.gd":
		var target := 1.75
		var brake := false
		var zc: float = sc.car.position.z
		var oncoming := false
		for o in sc.obstacles:
			var dz: float = zc - float(o["z"])
			if o["kind"] == "contromano" and dz < 40.0 and dz > -3.0:
				oncoming = true
		for o in sc.obstacles:
			var dz: float = zc - float(o["z"])
			if dz < -2.0 or dz > 30.0:
				continue
			match str(o["kind"]):
				"buca":
					target = 0.2 if float(o["x"]) > 1.2 else 2.6
				"doppiafila":
					if dz < 22.0:
						target = -1.6 if not oncoming else 1.75
						brake = oncoming and dz < 14.0
				"monopattino":
					if dz < 12.0:
						target = 0.1 if not oncoming else 1.75
						brake = oncoming
				"semaforo":
					if int(o["phase"]) == 2 and dz < 13.0 and dz > 0.5:
						brake = true
				"anatre":
					var dk: Array = o["ducks"]
					var lx: float = (dk[dk.size() - 1] as Node3D).position.x
					var fx: float = (dk[0] as Node3D).position.x
					if dz < 12.0 and dz > 0.0 and lx < sc.cx + 1.6 and fx > sc.cx - 1.6:
						brake = true
		if randf() > skill and f % 40 < 4:
			target += 2.0
		var err: float = target - sc.cx
		_hold(KEY_D, err > 0.15)
		_hold(KEY_A, err < -0.15)
		_hold(KEY_S, brake)
	elif lv == "eredita3d.gd":
		var mp: Vector2 = sc.me_p
		var zp: Vector2 = sc.zia_p
		var target: Vector2 = mp
		if not sc.me_item.is_empty():
			target = sc.MY_TRUNK
		elif not sc.zia_item.is_empty() and mp.distance_to(zp) < 4.0 and sc.dash_cd <= 0.0:
			target = zp
			if mp.distance_to(zp) < 1.8 and f % 3 == 0:
				sc.me_dir = (zp - mp).normalized()
				_tap(KEY_SHIFT)
		else:
			var best := 999.0
			for it in sc.items:
				if it["state"] != "ground":
					continue
				var d: float = mp.distance_to(it["p"]) / (2.0 if it["wanted"] else 1.0) - float(it["val"]) * 0.1
				if d < best:
					best = d
					target = it["p"]
		var dir: Vector2 = sc._steer(mp, target)
		# scansa la zia quando sta per tirare la borsetta (se e' bravo)
		if sc.zia_state == "swing" and mp.distance_to(zp) < 2.2 and randf() < skill:
			dir = (mp - zp).normalized()
		if randf() > skill and f % 30 < 14:
			dir = dir.rotated(1.4)
		sc.set_meta("bot_move", dir)
	elif lv == "aldila3d.gd":
		if not sc.cur.is_empty() and sc.ui.stamp == 0 and sc.soul_t < sc.soul_lim - 1.2:
			var hell: bool = sc.cur["hell"]
			if randf() > skill:
				hell = not hell
			_tap(KEY_D if hell else KEY_A)

