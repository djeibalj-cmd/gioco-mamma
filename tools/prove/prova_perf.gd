extends Node
var L
var f := 0
var t0 := 0
func _ready():
	L = load("res://purgatorio3d.tscn").instantiate()
	add_child(L)
func _process(_d):
	f += 1
	if f == 3:
		L._start()
	if f == 20:
		t0 = Time.get_ticks_msec()
	if f == 80:
		var dt := (Time.get_ticks_msec() - t0) / 60.0
		print("PERF ms/frame=", dt, " draw=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " obj=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " prim=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		get_tree().quit()
