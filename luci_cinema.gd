extends RefCounted
# LUCI DA CINEMA come il livello 1, per tutti gli altri livelli.
# Cerca la luce principale della scena (la piu' forte con le ombre) e:
#  - le ammorbidisce le ombre;
#  - aggiunge un RIEMPIMENTO dal lato opposto, debole e di colore opposto (luce calda -> riempimento freddo);
#  - aggiunge una CONTROLUCE che arriva da dietro le cose verso la camera e ne accende i bordi;
#  - se la camera non ha gia' la profondita' di campo, ne mette una leggera sullo sfondo lontano.
# Le due luci nuove sono direzionali SENZA ombre: costano pochissimo.
# Uso: LuciCinema.applica(self, qualita, distanza_sfuocatura)  (chiamare quando la camera c'e' gia').

const NOME_FILL := "LuceRiempimento"
const NOME_RIM := "LuceControluce"


static func applica(root: Node, quality: int, dof_dist: float = 18.0, forza: float = 1.0) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree() or root.get_node_or_null(NOME_RIM) != null:
		return
	var luci: Array[Light3D] = []
	_raccogli(root, luci)
	var main: Light3D = null
	var best := -1.0
	for l in luci:
		var e: float = l.light_energy * (2.0 if l.shadow_enabled else 1.0) * (3.0 if l is DirectionalLight3D else 1.0)
		if l.visible and e > best:
			best = e
			main = l
	var cam := root.get_viewport().get_camera_3d()
	# ombre morbide sulla luce principale
	var main_col := Color(1.0, 0.92, 0.8)
	var main_e := 1.0
	var main_dir := Vector3(-0.5, -0.7, -0.4).normalized()
	if main != null:
		main_col = main.light_color
		main_e = main.light_energy
		if main is DirectionalLight3D:
			main_dir = -main.global_transform.basis.z
			main_e = clampf(main_e, 0.3, 3.0)
			if main.shadow_enabled:
				main.shadow_blur = maxf(main.shadow_blur, 1.5)
				if quality >= 2 and main.light_angular_distance < 0.5:
					main.light_angular_distance = 0.5
		else:
			if cam != null:
				main_dir = (cam.global_position - main.global_position)
				main_dir.y = minf(main_dir.y, -0.6 * Vector2(main_dir.x, main_dir.z).length())
				main_dir = main_dir.normalized()
			main_e = clampf(main_e * 0.25, 0.15, 0.6)
			if main.shadow_enabled:
				main.shadow_blur = maxf(main.shadow_blur, 1.5)
				if quality >= 2 and main.light_size < 0.12:
					main.light_size = 0.12
	var caldo: bool = main_col.r >= main_col.b
	# RIEMPIMENTO: dal lato opposto della principale, piu' basso, colore opposto
	var fill := DirectionalLight3D.new()
	fill.name = NOME_FILL
	var fd := Vector3(-main_dir.x, -0.35, -main_dir.z)
	if Vector2(fd.x, fd.z).length() < 0.1:
		fd = Vector3(0.6, -0.35, 0.4)
	fill.light_color = (Color(0.62, 0.74, 1.0) if caldo else Color(1.0, 0.82, 0.62))
	fill.light_energy = main_e * 0.16 * forza
	fill.light_specular = 0.2
	fill.shadow_enabled = false
	fill.light_volumetric_fog_energy = 0.0
	root.add_child(fill)
	_punta(fill, fd)
	# CONTROLUCE: da dietro le cose verso la camera, radente, piu' chiara
	if cam != null:
		var fwd := -cam.global_transform.basis.z
		var rd := Vector3(-fwd.x, -0.15, -fwd.z)
		if Vector2(rd.x, rd.z).length() < 0.1:
			rd = Vector3(0.0, -0.15, 1.0)
		var rim := DirectionalLight3D.new()
		rim.name = NOME_RIM
		rim.light_color = main_col.lerp(Color(0.8, 0.88, 1.0) if caldo else Color(1.0, 0.9, 0.75), 0.5)
		rim.light_energy = main_e * 0.42 * forza
		rim.light_specular = 0.8
		rim.shadow_enabled = false
		rim.light_volumetric_fog_energy = 0.0   # altrimenti accende tutta la nebbia davanti alla camera
		root.add_child(rim)
		_punta(rim, rd)
		# profondita' di campo leggera, solo se il livello non ne ha gia' una
		if quality >= 1 and cam.attributes == null and dof_dist > 0.0:
			var attr := CameraAttributesPractical.new()
			attr.dof_blur_far_enabled = true
			attr.dof_blur_far_distance = dof_dist
			attr.dof_blur_far_transition = dof_dist
			attr.dof_blur_amount = 0.04
			cam.attributes = attr


static func _punta(l: DirectionalLight3D, dir: Vector3) -> void:
	var d := dir.normalized()
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD
	l.global_transform = Transform3D(Basis.looking_at(d, up), Vector3.ZERO)


static func _raccogli(n: Node, out: Array[Light3D]) -> void:
	if n is Light3D:
		out.append(n as Light3D)
	for c in n.get_children():
		_raccogli(c, out)
