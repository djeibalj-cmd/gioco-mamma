extends Node
# test: controller finto su home, impostazioni, obiettivi, livello
var f := 0
var out := OS.get_environment("SHOT_DIR")
var steps := []

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var m := OS.get_environment("SHOT_MODE")
	if m == "pad2":
		steps = [[30, "obj", "ACH_LV1"], [31, "obj", "ACH_PRONTO"], [32, "obj", "ACH_PAD"], [40, "btn", JOY_BUTTON_DPAD_DOWN], [45, "btn", JOY_BUTTON_DPAD_DOWN], [55, "btn", JOY_BUTTON_A], [75, "shot", "ob_screen"],
			[80, "btn", JOY_BUTTON_DPAD_DOWN], [85, "btn", JOY_BUTTON_DPAD_DOWN], [90, "btn", JOY_BUTTON_DPAD_DOWN], [95, "btn", JOY_BUTTON_DPAD_DOWN], [100, "btn", JOY_BUTTON_DPAD_DOWN], [110, "shot", "ob_scroll"],
			[115, "btn", JOY_BUTTON_B], [130, "shot", "ob_chiuso"], [135, "obj", "ACH_TESTARDO"], [150, "shot", "toast1"], [175, "shot", "toast2"], [180, "quit", 0]]
		return
	if m != "pad":
		set_process(false)
		return
	steps = [
		[40, "btn", JOY_BUTTON_DPAD_DOWN], [50, "shot", "home_focus"],
		[55, "btn", JOY_BUTTON_DPAD_DOWN], [65, "btn", JOY_BUTTON_DPAD_DOWN], [75, "shot", "home_focus3"],
		[80, "btn", JOY_BUTTON_A], [100, "shot", "impostazioni"],
		[105, "btn", JOY_BUTTON_DPAD_RIGHT], [110, "btn", JOY_BUTTON_DPAD_DOWN], [115, "btn", JOY_BUTTON_DPAD_DOWN],[120, "btn", JOY_BUTTON_DPAD_LEFT], [130, "shot", "impostazioni_nav"],
		[135, "btn", JOY_BUTTON_B], [150, "btn", JOY_BUTTON_DPAD_UP], [160, "btn", JOY_BUTTON_A], [185, "shot", "obiettivi"],
		[190, "btn", JOY_BUTTON_DPAD_DOWN], [195, "btn", JOY_BUTTON_DPAD_DOWN], [200, "btn", JOY_BUTTON_DPAD_DOWN], [210, "shot", "obiettivi_scroll"],
		[215, "btn", JOY_BUTTON_B], [225, "btn", JOY_BUTTON_DPAD_UP], [235, "btn", JOY_BUTTON_A], [290, "shot", "livelli"],
		[295, "btn", JOY_BUTTON_DPAD_RIGHT], [310, "shot", "livelli_dx"],
		[315, "btn", JOY_BUTTON_DPAD_LEFT], [325, "btn", JOY_BUTTON_A], [420, "shot", "intro_livello"],
		[425, "btn", JOY_BUTTON_A], [520, "shot", "gioco"],
		[525, "btn", JOY_BUTTON_X], [560, "shot", "gioco_risposta"],
		[570, "btn", JOY_BUTTON_START], [600, "shot", "pausa"],
		[610, "obj", "ACH_LV1"], [630, "shot", "toast"],
		[640, "quit", 0],
	]

func _process(_d):
	f += 1
	for s in steps:
		if s[0] == f:
			match s[1]:
				"btn":
					for down in [true, false]:
						var e := InputEventJoypadButton.new()
						e.device = 0
						e.button_index = s[2]
						e.pressed = down
						Input.parse_input_event(e)
				"shot":
					var img := get_viewport().get_texture().get_image()
					img.save_png(out + "/" + s[2] + ".png")
					print("SHOT ", s[2], " focus=", get_viewport().gui_get_focus_owner())
				"obj":
					Obiettivi.fatti.erase(s[2])
					Obiettivi.sblocca(s[2])
				"quit":
					get_tree().quit()
