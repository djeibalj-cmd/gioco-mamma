extends Node3D
const Casa := preload("res://casa3d.gd")
func _ready():
	var info: Dictionary = Casa.build(self, 1)
	for w in info["walls"]:
		var wn: Node3D = w["node"]
		for c in wn.get_children():
			if not c.has_meta("appeso"):
				continue
			var desc := c.get_class()
			if c is MeshInstance3D:
				var m = c.material_override if c.material_override else (c.mesh.surface_get_material(0) if c.mesh else null)
				desc += " " + (m.resource_name if m else "?") + " " + c.mesh.get_class() + " aabb=" + str(c.get_aabb().size)
			else:
				desc += " figli=" + str(c.get_child_count())
				if c.get_child_count() > 1 and c.get_child(1) is MeshInstance3D:
					var m2 = c.get_child(1).material_override
					desc += " " + (m2.resource_name if m2 else "")
			print("APPESO muro c=", w["c"], " oriz=", w["horiz"], " ", desc, " pos=", c.position)
	get_tree().quit()
