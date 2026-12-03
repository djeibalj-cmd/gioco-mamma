extends "res://riquadro.gd"
# Disegna solo l'oggetto simbolo di un livello (usato, rimpicciolito, nelle schede della scelta livelli).


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	_level_icon(size * 0.5)
