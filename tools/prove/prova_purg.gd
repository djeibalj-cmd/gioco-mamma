extends Node
# SOLO TEST: purgatorio parkour (teletrasporti + tasti simulati, per le foto)
var L
var f := 0
var out := OS.get_environment("OUT")
var tp: Camera3D
var steps: Array = []
var wait := 0

func _ready():
	L = load("res://purgatorio3d.tscn").instantiate()
	add_child(L)

func _shot(n):
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("SHOT ", n, " pstate=", L.pstate, " pos=", L.pl.global_position, " p_tolte=", L.p_tolte, " err=", L.errori)

func key(k, down):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func tap(k):
	key(k, true)
	key(k, false)

func _third(on: bool, pos: Vector3, look: Vector3):
	if tp == null:
		tp = Camera3D.new()
		tp.fov = 60
		tp.far = 900
		L.add_child(tp)
	tp.current = on
	if not on:
		L.cam.current = true
		return
	tp.global_position = pos
	tp.look_at(look)

func tappa(kind, n := 0) -> Array:
	var c := 0
	for tt in L.tappe:
		if tt[0] == kind:
			if c == n:
				return tt
			c += 1
	return []

func put_before(th, y, back, rad_off := 0.0):
	var r: float = L._rc(y) + rad_off
	var tth: float = th - back / r
	L.pl.global_position = L._pt(tth, r, y + 0.05)
	L.pl.velocity = Vector3.ZERO
	L.yaw = PI - tth
	L.pitch = 0.0
	L.pstate = "terra"

func _process(_d):
	f += 1
	if f == 3:
		L._start()
		L.ansia = 0
	if f < 10:
		return
	if L.state == 1:
		L.ansia = 0.0
		L.t_play = minf(L.t_play, 60.0)
	if f == 10:
		var sp: Vector3 = L.start_pos
		_third(true, sp + sp.normalized() * 14.0 + Vector3(0, 6, 0) + sp.normalized().cross(Vector3.UP) * 6.0, Vector3(0, 10, 0))
	if f == 13:
		_shot("05_panorama")
		var sp2: Vector3 = L.start_pos
		_third(true, sp2 + Vector3(0, 1.7, 0) - sp2.normalized().cross(Vector3.UP) * 2.0, sp2 + Vector3(0, 1.5, 0) - sp2.normalized() * 3.0 + sp2.normalized().cross(Vector3.UP) * 6.0)
	if f == 14:
		_shot("06_strada")
		_third(false, Vector3.ZERO, Vector3.ZERO)
	if f == 15:
		L.hud.visible = false
		var mu = tappa("muro", 0)
		put_before(mu[1], mu[2], 1.3)
	if f == 25:
		_shot("10_davanti_muro")
		key(KEY_W, true)
	if f == 27:
		tap(KEY_SPACE)
	if f == 33:
		tap(KEY_E)
	if f == 36:
		key(KEY_W, false)
	if f == 40:
		_shot("11_appeso")
	if f == 41:
		_third(true, L.hang_edge + Vector3.UP.cross(L.hang_n).normalized() * 1.3 + L.hang_n * 0.5 + Vector3(0, 0.15, 0), L.hang_edge + L.hang_n * 0.25 - Vector3(0, 0.15, 0))
	if f == 42:
		_shot("12_appeso_3p")
	if f == 43:
		_third(true, L.hang_edge + L.hang_n * 1.5 + Vector3(0, -0.6, 0) + Vector3.UP.cross(L.hang_n).normalized() * 0.4, L.hang_edge)
	if f == 44:
		_shot("13_appeso_3p_alto")
		var cl := Camera3D.new()
		cl.fov = 35
		L.add_child(cl)
		cl.global_position = L.cam.global_position + Vector3(0, -0.05, 0)
		cl.look_at(L.hang_edge + Vector3(0, -0.05, 0))
		cl.current = true
		await get_tree().process_frame
		await get_tree().process_frame
		_shot("13b_zoom")
		cl.global_position = L.hang_edge + Vector3.UP.cross(L.hang_n).normalized() * 0.9 + Vector3(0, 0.12, 0) + L.hang_n * 0.15
		cl.look_at(L.hang_edge + Vector3(0, 0.0, 0))
		await get_tree().process_frame
		await get_tree().process_frame
		_shot("13c_profilo")
		cl.current = false
		L.cam.current = true
		_third(false, Vector3.ZERO, Vector3.ZERO)
		tap(KEY_SPACE)
	if f == 46:
		_shot("14a_sale_1p")
	if f == 50:
		_shot("14_sale")
	if f == 75:
		_shot("15_salito")
		if OS.get_environment("SOLO_MANI") != "":
			get_tree().quit()
	# pugni
	if f == 80:
		var pu = tappa("pugni", 0)
		put_before(pu[1], pu[2], 1.5, 0.0)
	if f == 82:
		L.yaw = PI - pu_th() + 0.0
	if f >= 82 and f < 200:
		var p0 = L.pugni[0]
		var ph := fmod(L.t / float(p0["per"]) + float(p0["ph"]), 1.0)
		if wait == 0 and ph > 0.65 and ph < 0.7:
			wait = 1
			_shot("20_pugno_trema")
		elif wait == 1 and ph > 0.83 and ph < 0.86:
			wait = 2
			_shot("21_pugno_fuori")
			_third(true, (p0["node"] as Node3D).global_position + Vector3(0, 2.5, 0) + L._pt(pu_th(), 1.0, 0).normalized() * 6.0 + Vector3(0, 0, 0), (p0["node"] as Node3D).global_position)
		elif wait == 2:
			wait = 3
			_shot("22_pugno_3p")
			_third(false, Vector3.ZERO, Vector3.ZERO)
	if f == 200:
		wait = 0
		var fr = tappa("frana", 0)
		var r: float = L._rc(fr[2])
		L.pl.global_position = L._pt(fr[1] + 4.0 / r, r, fr[2] + 1.0)
		L.yaw = PI - fr[1] - 4.0 / r
		L.pitch = 0.1
		L.frane[0]["t"] = 0.0
	if f == 230:
		_shot("30_frana")
	if f == 245:
		_shot("31_frana2")
	# crollo
	if f == 260:
		var cr = tappa("crollo", 0)
		var c0 = L.crolli[0]
		var o: Vector3 = (c0["body"] as Node3D).global_position
		L.pl.global_position = Vector3(o.x, o.y + 0.6, o.z)
		L.pitch = -0.6
	if f == 270:
		_shot("40_crollo_trema")
	if f == 290:
		_shot("41_crollo_cade")
	if f == 300:
		var bv = L.bivi[0]
		var t1: float = bv["t1"]
		var rr: float = L._rc(float(bv["y"]))
		L.pl.global_position = L._pt(t1 - 6.0 / rr, rr, float(bv["y"]) + 0.05)
		L.yaw = PI - t1 + 6.0 / rr
		L.pitch = 0.2
	if f == 310:
		L.hud.visible = true
		_shot("49_bivio_lontano")
		L.hud.visible = false
	# bivio
	if f == 320:
		var bv = L.bivi[0]
		var lane := (int(bv["good"]) + 1) % 3
		var rr: float = float(bv["r_in"]) + float(bv["lane_w"]) * (lane + 0.5)
		var t1: float = bv["t1"]
		L.pl.global_position = L._pt(t1 - 1.6 / rr, rr, float(bv["y"]) + 0.05)
		L.yaw = PI - t1
		L.pitch = 0.25
		L.pstate = "terra"
	if f == 335:
		L.hud.visible = true
		_shot("50_bivio")
		key(KEY_W, true)
	if f == 337:
		tap(KEY_SPACE)
	if f == 343:
		tap(KEY_E)
	if f == 346:
		key(KEY_W, false)
	if f == 352:
		_shot("51_appeso_scelta")
	if f == 355:
		tap(KEY_SPACE)
	if f == 372:
		_shot("52_bivio_cade")
	if f == 420:
		_shot("52b_dopo_caduta")
	if f == 560:
		var bv = L.bivi[0]
		var lane: int = int(bv["good"])
		var rr: float = float(bv["r_in"]) + float(bv["lane_w"]) * (lane + 0.5)
		var t1: float = bv["t1"]
		L.pl.global_position = L._pt(t1 - 1.6 / rr, rr, float(bv["y"]) + 0.05)
		L.pl.velocity = Vector3.ZERO
		L.yaw = PI - t1
		L.pitch = 0.25
		L.pstate = "terra"
	if f == 575:
		_shot("53_bivio_nuova")
		key(KEY_W, true)
	if f == 577:
		tap(KEY_SPACE)
	if f == 583:
		tap(KEY_E)
	if f == 586:
		key(KEY_W, false)
	if f == 592:
		_shot("53b_appeso_giusto")
	if f == 595:
		tap(KEY_SPACE)
	if f == 640:
		_shot("54_bivio_giusto")
	if f == 680:
		var r: float = L._rm(L.top_y) - 2.0
		L.pl.global_position = Vector3(r, L.top_y + 0.5, 0)
		L.yaw = PI * 0.5
	if f == 690:
		_shot("60_vetta")
		print("top_y=", L.top_y, " rm=", L._rm(L.top_y), " state=", L.state)
	if f == 800:
		_shot("61_vinto")
		get_tree().quit()

func pu_th():
	return tappa("pugni", 0)[1] + 0.5 / L._rc(tappa("pugni", 0)[2])
