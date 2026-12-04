extends SceneTree
func _init() -> void:
	var d := DirAccess.open("res://")
	for f in d.get_files():
		if f.ends_with(".gd") and f != "probe.gd":
			var s = load("res://" + f)
			if s == null:
				print("FAIL ", f)
	print("done")
	quit()
