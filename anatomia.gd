extends RefCounted
# Corpi anatomici lisci, generati col codice: busto e collo (uomo, donna, mamma, zia), vestiti che
# seguono il corpo, braccia e gambe in un pezzo solo (pelle "skinnata" su due ossa: il gomito e il
# ginocchio si piegano senza giunture a palla), bacino coi glutei, scarpe vere.
# Tutte le misure sono in metri, nello spazio del nodo "torso" di ragazza.gd (y = 0 al bacino,
# spalle a y 0.455, base del collo a y 0.52, davanti = +Z).
#
#   var mesh := Anatomia.busto("donna")                      pelle del busto con il collo
#   var top := Anatomia.capo("mamma", 0.008, -0.03, {...})   maglia sopra il busto
#   var arm := Anatomia.Arto.new(); arm.costruisci(...); arm.posa(spalla, gomito, polso, polo)

const Forme := preload("res://forme.gd")

static var _cache := {}


# ------------------------------------------------------------ curve

# Interpolazione liscia (Hermite, tangenti alla Catmull-Rom non uniformi) della colonna col di una
# tabella di righe [x, v1, v2, ...] ordinate per x.
static func curva(tab: Array, x: float, col: int) -> float:
	var n := tab.size()
	if x <= float(tab[0][0]):
		return float(tab[0][col])
	if x >= float(tab[n - 1][0]):
		return float(tab[n - 1][col])
	var i := 0
	while i < n - 2 and x > float(tab[i + 1][0]):
		i += 1
	var x0 := float(tab[i][0])
	var x1 := float(tab[i + 1][0])
	var h := x1 - x0
	var t := (x - x0) / h
	var im := maxi(i - 1, 0)
	var ip := mini(i + 2, n - 1)
	var p0 := float(tab[im][col])
	var p1 := float(tab[i][col])
	var p2 := float(tab[i + 1][col])
	var p3 := float(tab[ip][col])
	var m1 := (p2 - p0) / maxf(x1 - float(tab[im][0]), 0.00001) * h
	var m2 := (p3 - p1) / maxf(float(tab[ip][0]) - x0, 0.00001) * h
	if im == i:
		m1 = p2 - p1
	if ip == i + 1:
		m2 = p2 - p1
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * p1 + (t3 - 2.0 * t2 + t) * m1 + (-2.0 * t3 + 3.0 * t2) * p2 + (t3 - t2) * m2


static func _se(c: float, e: float) -> float:
	return signf(c) * pow(absf(c), 2.0 / e)


# ------------------------------------------------------------ corporature

# Tabella del busto: righe [y, semilarghezza, davanti, dietro, centro z, esponente della sezione].
# seno / petto: [ampiezza, x, y, sigma x, sigma y sopra, sigma y sotto]; pancia: [ampiezza, y, sigma y, sigma x].
static func corporatura(tipo: String) -> Dictionary:
	match tipo:
		"uomo":
			return {
				"tab": [[-0.12, 0.152, 0.080, 0.104, -0.004, 2.6], [-0.05, 0.158, 0.083, 0.106, -0.004, 2.6], [0.0, 0.155, 0.082, 0.097, -0.002, 2.6], [0.05, 0.146, 0.080, 0.089, 0.0, 2.5], [0.13, 0.133, 0.076, 0.082, 0.0, 2.5],
					[0.21, 0.137, 0.079, 0.086, 0.0, 2.6], [0.29, 0.148, 0.086, 0.092, 0.0, 2.7], [0.36, 0.158, 0.090, 0.096, 0.0, 2.9],
					[0.41, 0.164, 0.086, 0.096, -0.002, 3.0], [0.445, 0.163, 0.074, 0.090, -0.006, 3.0], [0.472, 0.150, 0.060, 0.081, -0.010, 2.7],
					[0.495, 0.117, 0.050, 0.068, -0.012, 2.3], [0.515, 0.074, 0.050, 0.058, -0.013, 2.1], [0.535, 0.060, 0.050, 0.052, -0.013, 2.0],
					[0.58, 0.056, 0.050, 0.050, -0.011, 2.0], [0.64, 0.054, 0.048, 0.048, -0.006, 2.0]],
				"petto": [0.013, 0.062, 0.385, 0.05, 0.045, 0.022],
				"pomo": 0.006,
			}
		"mamma":
			return {
				"tab": [[-0.12, 0.175, 0.086, 0.128, -0.006, 2.6], [-0.05, 0.184, 0.091, 0.132, -0.006, 2.6], [0.0, 0.178, 0.091, 0.115, -0.004, 2.6], [0.05, 0.163, 0.089, 0.098, 0.0, 2.5], [0.11, 0.136, 0.086, 0.082, 0.0, 2.4],
					[0.19, 0.131, 0.084, 0.082, 0.0, 2.4], [0.26, 0.135, 0.084, 0.085, 0.0, 2.5], [0.33, 0.143, 0.084, 0.089, 0.0, 2.6],
					[0.39, 0.150, 0.078, 0.091, 0.0, 2.7], [0.435, 0.153, 0.066, 0.087, -0.004, 2.8], [0.465, 0.143, 0.054, 0.076, -0.008, 2.6],
					[0.49, 0.111, 0.046, 0.063, -0.010, 2.3], [0.51, 0.069, 0.044, 0.053, -0.012, 2.1], [0.53, 0.052, 0.043, 0.047, -0.012, 2.0],
					[0.58, 0.048, 0.042, 0.044, -0.010, 2.0], [0.64, 0.046, 0.041, 0.043, -0.005, 2.0]],
				"seno": [0.040, 0.056, 0.318, 0.047, 0.07, 0.04],
				"pancia": [0.014, 0.07, 0.06, 0.09],
			}
		"zia":
			return {
				"tab": [[-0.12, 0.182, 0.090, 0.133, -0.006, 2.6], [-0.05, 0.191, 0.096, 0.138, -0.006, 2.6], [0.0, 0.185, 0.096, 0.119, -0.004, 2.6], [0.05, 0.170, 0.094, 0.103, 0.0, 2.5], [0.11, 0.146, 0.092, 0.086, 0.0, 2.4],
					[0.19, 0.142, 0.090, 0.086, 0.0, 2.4], [0.26, 0.144, 0.088, 0.088, 0.0, 2.5], [0.33, 0.149, 0.086, 0.092, 0.0, 2.6],
					[0.39, 0.153, 0.078, 0.094, 0.0, 2.7], [0.435, 0.155, 0.066, 0.090, -0.006, 2.8], [0.465, 0.145, 0.055, 0.079, -0.010, 2.6],
					[0.49, 0.112, 0.047, 0.066, -0.012, 2.3], [0.51, 0.070, 0.045, 0.055, -0.013, 2.1], [0.53, 0.053, 0.044, 0.048, -0.013, 2.0],
					[0.58, 0.049, 0.043, 0.045, -0.010, 2.0], [0.64, 0.047, 0.042, 0.044, -0.005, 2.0]],
				"seno": [0.046, 0.058, 0.300, 0.05, 0.075, 0.045],
				"pancia": [0.022, 0.08, 0.07, 0.1],
			}
		_:
			return {
				"tab": [[-0.12, 0.166, 0.081, 0.122, -0.006, 2.6], [-0.05, 0.174, 0.085, 0.126, -0.006, 2.6], [0.0, 0.168, 0.085, 0.108, -0.004, 2.6], [0.05, 0.150, 0.081, 0.092, 0.0, 2.5], [0.12, 0.124, 0.074, 0.078, 0.0, 2.4],
					[0.19, 0.119, 0.075, 0.080, 0.0, 2.4], [0.26, 0.126, 0.080, 0.084, 0.0, 2.5], [0.33, 0.138, 0.082, 0.088, 0.0, 2.6],
					[0.39, 0.147, 0.077, 0.090, 0.0, 2.7], [0.435, 0.151, 0.065, 0.086, -0.004, 2.8], [0.465, 0.141, 0.053, 0.075, -0.008, 2.6],
					[0.49, 0.110, 0.045, 0.062, -0.010, 2.3], [0.51, 0.067, 0.043, 0.052, -0.012, 2.1], [0.53, 0.051, 0.042, 0.046, -0.012, 2.0],
					[0.58, 0.047, 0.041, 0.043, -0.010, 2.0], [0.64, 0.045, 0.040, 0.042, -0.005, 2.0]],
				"seno": [0.031, 0.052, 0.335, 0.042, 0.065, 0.034],
			}


# Punto della superficie del busto all'altezza y e all'angolo a (0 = fianco sinistro +X, PI/2 = davanti).
# infl: spessore aggiunto (vestiti); liscio: quanto i vestiti "coprono" i dettagli (0..1).
static func punto_busto(c: Dictionary, y: float, a: float, infl: float = 0.0, liscio: float = 0.0) -> Vector3:
	var tab: Array = c["tab"]
	var hw := curva(tab, y, 1) + infl
	var fr := curva(tab, y, 2) + infl
	var bk := curva(tab, y, 3) + infl
	var zc := curva(tab, y, 4)
	var e := curva(tab, y, 5)
	var ca := cos(a)
	var sa := sin(a)
	var x := _se(ca, e) * hw
	var z := zc + _se(sa, e) * (fr if sa > 0.0 else bk)
	if sa > 0.0:
		var front := pow(sa, 0.7)
		for key in ["seno", "petto"]:
			if c.has(key):
				var s: Array = c[key]
				var g := 0.0
				for sg in [-1.0, 1.0]:
					var dx: float = x - sg * float(s[1])
					var dy := y - float(s[2])
					var sy: float = float(s[4]) if dy > 0.0 else float(s[5])
					g += exp(-dx * dx / (float(s[3]) * float(s[3])) - dy * dy / (sy * sy))
				if key == "seno" and liscio > 0.0:
					# sotto la maglia il solco in mezzo si riempie e il seno "cade" meno netto
					var dy2 := y - float(s[2])
					var fill := exp(-x * x / (float(s[1]) * float(s[1]) * 1.6) - dy2 * dy2 / (float(s[4]) * float(s[4]) * 0.5))
					g = maxf(g, fill * liscio * 0.9)
				z += float(s[0]) * minf(g, 1.25) * front
		if c.has("pancia"):
			var p: Array = c["pancia"]
			var dy3 := y - float(p[1])
			z += float(p[0]) * exp(-dy3 * dy3 / (float(p[2]) * float(p[2])) - x * x / (float(p[3]) * float(p[3]))) * front
		if c.has("pomo") and liscio == 0.0:
			var dy4 := y - 0.565
			z += float(c["pomo"]) * exp(-x * x / 0.00012 - dy4 * dy4 / 0.0002) * pow(sa, 4.0)
	else:
		var back := pow(-sa, 0.8)
		# solco della colonna e scapole (sotto la maglia si vedono appena)
		var groove := 0.0045 * (1.0 - liscio * 0.8) * exp(-x * x / 0.0005) * smoothstep(0.02, 0.12, y) * (1.0 - smoothstep(0.44, 0.5, y))
		var dys := y - 0.38
		var scap := 0.007 * (1.0 - liscio * 0.5) * exp(-pow(absf(x) - 0.07, 2.0) / 0.0016 - dys * dys / 0.004)
		z += (groove - scap) * back
	return Vector3(x, y, z)


# Pelle del busto (con il collo che entra nella testa). y0 = bordo in basso.
static func busto(tipo: String, y0: float = -0.05, y1: float = 0.64) -> ArrayMesh:
	var key := "anat_busto_%s_%.3f_%.3f" % [tipo, y0, y1]
	if _cache.has(key):
		return _cache[key]
	var c := corporatura(tipo)
	var secs: Array = []
	var n := 44
	var rows := int(ceil((y1 - y0) / 0.012))
	for j in rows + 1:
		var y := lerpf(y0, y1, float(j) / float(rows))
		var ring := PackedVector3Array()
		for i in n:
			ring.append(punto_busto(c, y, TAU * float(i) / float(n)))
		secs.append(ring)
	var m := Forme.loft("", secs, true, true, 0.25, true)
	_cache[key] = m
	return m


# Un capo (maglia, camicetta, giacca) sopra il busto: stessa forma gonfiata di infl, dall'orlo y0 fino
# allo scollo. scollo: {"dietro": y, "davanti": y, "v": y del fondo della V (0 = girocollo), "v_largo": 0..1}
# Restituisce [mesh, anello del bordo dello scollo, anello dell'orlo] (gli anelli servono per le rifiniture).
static func capo(tipo: String, infl: float, y0: float, scollo: Dictionary, liscio: float = 1.0, svasa: float = 0.0) -> Array:
	var key := "anat_capo_%s_%.4f_%.3f_%s_%.2f_%.3f" % [tipo, infl, y0, str(scollo), liscio, svasa]
	if _cache.has(key):
		return _cache[key]
	var c := corporatura(tipo)
	var n := 56
	var rows := 34
	var yb: float = scollo.get("dietro", 0.525)
	var yf: float = scollo.get("davanti", 0.505)
	var yv: float = scollo.get("v", 0.0)
	var vw: float = scollo.get("v_largo", 0.5)
	var tops: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		var sa := sin(a)
		var t := smoothstep(-1.0, 1.0, sa)
		var yt := lerpf(yb, yf, t)
		if yv > 0.0 and sa > 0.0:
			# V: scende al centro davanti; i lati della V salgono dritti verso le spalle
			var u := absf(cos(a)) / maxf(vw, 0.05)
			yt = minf(yt, yv + (yt - yv) * clampf(u, 0.0, 1.0) + 0.0 * u)
		tops.append(yt)
	var secs: Array = []
	for j in rows + 1:
		var f := float(j) / float(rows)
		# righe piu' fitte vicino allo scollo
		f = 1.0 - pow(1.0 - f, 1.35)
		var ring := PackedVector3Array()
		for i in n:
			var y := lerpf(y0, float(tops[i]), f)
			# in basso la maglia scende morbida e si stacca dai fianchi (svasa)
			var fl := svasa * smoothstep(0.06, y0, y)
			ring.append(punto_busto(c, y, TAU * float(i) / float(n), infl + fl, liscio))
		secs.append(ring)
	var m := Forme.loft("", secs, true, false, 0.25, true)
	var out := [m, secs[rows], secs[0]]
	_cache[key] = out
	return out


# Bordo arrotondato (collo a costine, orlo) lungo un anello chiuso di punti.
static func bordo(ring: PackedVector3Array, r: float, out_shift: float = 0.0) -> ArrayMesh:
	var path: Array = []
	var c := Vector3.ZERO
	for p in ring:
		c += p
	c /= float(ring.size())
	for p in ring:
		var d := Vector3(p.x - c.x, 0.0, p.z - c.z).normalized()
		path.append(p + d * out_shift)
	path.append(path[0])
	path.append(path[1])
	return Forme.tube("", path, r, 8)


# Bacino (sotto il busto): fianchi, glutei, cavallo. y relativo al bacino; i fianchi in alto si
# raccordano al busto (y 0.06), in basso si chiude tra le cosce.
static func bacino(tipo: String, infl: float = 0.0) -> ArrayMesh:
	var key := "anat_bacino_%s_%.3f" % [tipo, infl]
	if _cache.has(key):
		return _cache[key]
	var donna := tipo != "uomo"
	var k := 1.0 if tipo == "donna" or tipo == "uomo" else (1.06 if tipo == "mamma" else 1.1)
	var tab: Array
	if donna:
		tab = [[-0.165, 0.060, 0.04, 0.05, 0.0, 2.0], [-0.14, 0.135, 0.068, 0.085, -0.005, 2.3], [-0.10, 0.165, 0.080, 0.105, -0.008, 2.5],
			[-0.05, 0.172, 0.084, 0.112, -0.008, 2.6], [0.0, 0.168, 0.084, 0.104, -0.005, 2.6], [0.05, 0.156, 0.082, 0.094, 0.0, 2.6],
			[0.10, 0.142, 0.080, 0.086, 0.0, 2.5]]
	else:
		tab = [[-0.165, 0.060, 0.045, 0.05, 0.0, 2.0], [-0.14, 0.130, 0.070, 0.080, -0.004, 2.3], [-0.10, 0.152, 0.080, 0.096, -0.006, 2.5],
			[-0.05, 0.157, 0.082, 0.100, -0.006, 2.6], [0.0, 0.155, 0.082, 0.094, -0.004, 2.6], [0.05, 0.148, 0.080, 0.088, 0.0, 2.6],
			[0.10, 0.140, 0.078, 0.086, 0.0, 2.5]]
	var secs: Array = []
	var n := 44
	var rows := 22
	for j in rows + 1:
		var y := lerpf(-0.165, 0.10, float(j) / float(rows))
		var hw := curva(tab, y, 1) * k + infl
		var fr := curva(tab, y, 2) * k + infl
		var bk := curva(tab, y, 3) * k + infl
		var zc := curva(tab, y, 4)
		var e := curva(tab, y, 5)
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU * float(i) / float(n)
			var ca := cos(a)
			var sa := sin(a)
			var x := _se(ca, e) * hw
			var z := zc + _se(sa, e) * (fr if sa > 0.0 else bk)
			if sa < 0.0:
				# glutei: due rotondita' dietro con il solco in mezzo
				var dy := y - (-0.07)
				var g := 0.0
				for sg in [-1.0, 1.0]:
					var dx: float = x - sg * 0.065 * k
					g += exp(-dx * dx / 0.0028 - dy * dy / (0.0036 if dy > 0.0 else 0.0016))
				z -= (0.016 if donna else 0.01) * minf(g, 1.2) * pow(-sa, 0.8)
				z += 0.006 * exp(-x * x / 0.00025) * exp(-dy * dy / 0.004) * pow(-sa, 2.0) * (1.0 - infl * 60.0)
			ring.append(Vector3(x, y, z))
		secs.append(ring)
	var m := Forme.loft("", secs, true, true, 0.25, true)
	_cache[key] = m
	return m


# ------------------------------------------------------------ braccia e gambe

# Profili anatomici lungo l'arto: righe [s, rx (di lato), r+z (lato del polo: gomito / rotula), r-z (bicipite / polpaccio)].
# s = distanza dalla spalla / dall'anca lungo l'arto disteso; l1 = osso di sopra.
static func profilo_braccio(tipo: String) -> Array:
	var k := 1.0
	var p: Array = [[-0.027, 0.006, 0.006, 0.006], [-0.022, 0.021, 0.022, 0.021], [-0.014, 0.031, 0.033, 0.031], [-0.003, 0.038, 0.040, 0.037],
		[0.03, 0.040, 0.039, 0.037], [0.085, 0.034, 0.034, 0.033], [0.125, 0.030, 0.032, 0.031], [0.175, 0.028, 0.031, 0.032],
		[0.225, 0.026, 0.028, 0.027], [0.262, 0.026, 0.031, 0.024], [0.295, 0.028, 0.029, 0.027], [0.335, 0.0295, 0.027, 0.029],
		[0.395, 0.026, 0.023, 0.024], [0.455, 0.0215, 0.0175, 0.018], [0.495, 0.0205, 0.016, 0.016], [0.522, 0.019, 0.0145, 0.0145],
		[0.532, 0.012, 0.010, 0.010], [0.537, 0.004, 0.004, 0.004]]
	match tipo:
		"uomo":
			k = 1.13
			p[3] = [-0.003, 0.043, 0.045, 0.042]
			p[4] = [0.03, 0.046, 0.044, 0.042]
			p[7] = [0.175, 0.031, 0.034, 0.037]
			p[11] = [0.335, 0.032, 0.029, 0.031]
		"mamma", "zia":
			k = 1.07
			p[6] = [0.125, 0.032, 0.036, 0.031]
			p[7] = [0.175, 0.030, 0.035, 0.031]
	if k != 1.0:
		for r in p:
			for i in range(1, 4):
				r[i] = float(r[i]) * k
	return p


static func profilo_gamba(tipo: String) -> Array:
	var p: Array = [[-0.10, 0.010, 0.010, 0.010], [-0.088, 0.040, 0.042, 0.042], [-0.06, 0.058, 0.064, 0.064], [0.0, 0.068, 0.074, 0.071],
		[0.08, 0.071, 0.074, 0.070], [0.20, 0.065, 0.066, 0.061], [0.32, 0.053, 0.053, 0.050], [0.40, 0.046, 0.047, 0.044],
		[0.44, 0.045, 0.051, 0.042], [0.48, 0.044, 0.045, 0.045], [0.56, 0.046, 0.038, 0.058], [0.64, 0.042, 0.035, 0.051],
		[0.74, 0.033, 0.030, 0.035], [0.82, 0.027, 0.028, 0.026], [0.87, 0.026, 0.029, 0.029], [0.89, 0.012, 0.012, 0.012], [0.895, 0.004, 0.004, 0.004]]
	if tipo == "uomo":
		for r in p:
			for i in range(1, 4):
				r[i] = float(r[i]) * 1.04
	elif tipo != "donna":
		for r in p:
			if float(r[0]) < 0.45:
				for i in range(1, 4):
					r[i] = float(r[i]) * 1.08
	return p


# Profilo di un capo sopra l'arto: copre i muscoli (massimo nei dintorni), con l'agio "infl".
# drop: [s, quanto si allarga] per svasature (orlo dei pantaloni, manica a campana).
static func profilo_stoffa(pelle: Array, infl: float, s0: float, s1: float, liscio: float = 0.035, extra: Array = []) -> Array:
	var out: Array = []
	var s := s0
	while true:
		var row := [s]
		for col in range(1, 4):
			var m := 0.0
			# sulla calotta (s < 0) la stoffa segue la pelle, altrimenti copre i muscoli come un tubo morbido
			var lw := liscio * smoothstep(-0.01, 0.04, s)
			for d in [-lw, -lw * 0.5, 0.0, lw * 0.5, lw]:
				m = maxf(m, curva(pelle, s + float(d), col))
			var add := 0.0
			for ex in extra:
				add += float(ex[1]) * clampf((s - float(ex[0])) / maxf(float(ex[2]), 0.001), 0.0, 1.0)
			row.append(m + infl + add)
		out.append(row)
		if s >= s1:
			break
		s = minf(s + 0.012, s1)
	return out


# Mesh di un arto su due ossa. fasce: Array di {"prof": tabella, "da": s, "a": s, "tappo_su": bool, "tappo_giu": bool}
# (una superficie per fascia, per avere materiali diversi: manica e polso, pantaloni e caviglia).
static func arto_mesh(key: String, fasce: Array, l1: float, blend: float = 0.035, lati: int = 20) -> ArrayMesh:
	if key != "" and _cache.has(key):
		return _cache[key]
	var mesh := ArrayMesh.new()
	for f in fasce:
		var prof: Array = f["prof"]
		var s0: float = f["da"]
		var s1: float = f["a"]
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var idx := PackedInt32Array()
		var ss: Array = []
		var s := s0
		while true:
			ss.append(s)
			if s >= s1:
				break
			var near := absf(s - l1) < 0.05
			s = minf(s + (0.008 if near else 0.013), s1)
		var cols := lati + 1
		for j in ss.size():
			var sj: float = ss[j]
			var rx := curva(prof, sj, 1)
			var rp := curva(prof, sj, 2)
			var rn := curva(prof, sj, 3)
			var w1 := smoothstep(l1 - blend, l1 + blend * 0.8, sj)
			for i in cols:
				var a := TAU * float(i) / float(lati)
				var ca := cos(a)
				var sa := sin(a)
				verts.append(Vector3(ca * rx, sj, sa * (rp if sa > 0.0 else rn)))
				uvs.append(Vector2(float(i) / float(lati), sj * 3.0))
				bones.append_array([0, 1, 0, 0])
				weights.append_array([1.0 - w1, w1, 0.0, 0.0])
		for j in ss.size() - 1:
			for i in lati:
				var a0 := j * cols + i
				var b0 := a0 + cols
				idx.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
		# tappi: un vertice al centro
		for cap in [0, 1]:
			var want: bool = f.get("tappo_su", true) if cap == 0 else f.get("tappo_giu", true)
			if not want:
				continue
			var j: int = 0 if cap == 0 else ss.size() - 1
			var sj: float = ss[j]
			var ci := verts.size()
			verts.append(Vector3(0, sj + (-0.002 if cap == 0 else 0.002), 0))
			uvs.append(Vector2(0.5, sj * 3.0))
			var w1 := smoothstep(l1 - blend, l1 + blend * 0.8, sj)
			bones.append_array([0, 1, 0, 0])
			weights.append_array([1.0 - w1, w1, 0.0, 0.0])
			for i in lati:
				var a0 := j * cols + i
				if cap == 0:
					idx.append_array([ci, a0 + 1, a0])
				else:
					idx.append_array([ci, a0, a0 + 1])
		# normali lisse (cucitura chiusa: i vertici doppi in i=0 / i=lati prendono la stessa normale)
		var nrm := PackedVector3Array()
		nrm.resize(verts.size())
		for t in idx.size() / 3:
			var i0 := idx[t * 3]
			var i1 := idx[t * 3 + 1]
			var i2 := idx[t * 3 + 2]
			var fn := (verts[i2] - verts[i0]).cross(verts[i1] - verts[i0])
			nrm[i0] += fn
			nrm[i1] += fn
			nrm[i2] += fn
		for j in ss.size():
			var a0 := j * cols
			var sum := nrm[a0] + nrm[a0 + lati]
			nrm[a0] = sum
			nrm[a0 + lati] = sum
		for i in nrm.size():
			nrm[i] = nrm[i].normalized() if nrm[i].length_squared() > 0.0 else Vector3.UP
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		arr[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if key != "":
		_cache[key] = mesh
	return mesh


# Un arto vivo: scheletro a due ossa + mesh skinnata. Si posiziona dando i tre punti (spalla, gomito,
# polso oppure anca, ginocchio, caviglia) e il polo (dove punta il gomito / il ginocchio).
class Arto extends Node3D:
	var skel: Skeleton3D
	var mi: MeshInstance3D
	var l1 := 0.27

	func costruisci(mesh: ArrayMesh, lung1: float, mats: Array) -> void:
		l1 = lung1
		skel = Skeleton3D.new()
		skel.add_bone("su")
		skel.add_bone("giu")
		skel.set_bone_rest(0, Transform3D.IDENTITY)
		skel.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0, l1, 0)))
		add_child(skel)
		mi = MeshInstance3D.new()
		mi.mesh = mesh
		var sk := Skin.new()
		sk.add_bind(0, Transform3D.IDENTITY)
		sk.add_bind(1, Transform3D(Basis.IDENTITY, Vector3(0, -l1, 0)))
		mi.skin = sk
		skel.add_child(mi)
		mi.skeleton = NodePath("..")
		mi.custom_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3, 3, 3))
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, mats[mini(i, mats.size() - 1)])

	func materiali(mats: Array) -> void:
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, mats[mini(i, mats.size() - 1)])

	func cambia_mesh(mesh: ArrayMesh, mats: Array) -> void:
		mi.mesh = mesh
		materiali(mats)

	func posa(a: Vector3, b: Vector3, c: Vector3, polo: Vector3) -> void:
		var y1 := (b - a).normalized()
		var y2 := (c - b).normalized()
		var pp := polo - a
		pp -= y1 * pp.dot(y1)
		if pp.length_squared() < 0.0000001:
			pp = y1.cross(Vector3.RIGHT)
			if pp.length_squared() < 0.0000001:
				pp = y1.cross(Vector3.BACK)
		var n := y1.cross(pp.normalized()).normalized()
		var b1 := Basis(n, y1, n.cross(y1).normalized())
		var n2 := (n - y2 * n.dot(y2)).normalized()
		var b2 := Basis(n2, y2, n2.cross(y2).normalized())
		skel.set_bone_pose_position(0, a)
		skel.set_bone_pose_rotation(0, b1.get_rotation_quaternion())
		skel.set_bone_pose_position(1, b)
		skel.set_bone_pose_rotation(1, b2.get_rotation_quaternion())


# Braccio completo (pelle nuda, oppure manica di stoffa fino al polsino).
# manica: "" = nudo, "maglia", "camicia", "giacca", "corta" (maniche corte)
static func braccio(tipo: String, manica: String, l1: float, l2: float, pelle: Material, stoffa: Material) -> Arto:
	var prof := profilo_braccio(tipo)
	var end := l1 + l2
	# il profilo e' disegnato per 0.27 + 0.245: lo stiro sulle lunghezze vere
	var sc1 := l1 / 0.27
	var sc2 := l2 / 0.245
	var pr: Array = []
	for r in prof:
		var s: float = r[0]
		var s2 := s * sc1 if s <= 0.27 else l1 + (s - 0.27) * sc2
		pr.append([s2, r[1], r[2], r[3]])
	var fasce: Array = []
	var s_top: float = pr[0][0]
	var s_end: float = pr[pr.size() - 1][0]
	var mats: Array = [pelle]
	if manica == "":
		fasce.append({"prof": pr, "da": s_top, "a": s_end})
	else:
		var infl := {"maglia": 0.006, "camicia": 0.0045, "giacca": 0.011, "corta": 0.005}.get(manica, 0.006) as float
		var fine := end - 0.03 if manica != "corta" else 0.13
		var extra: Array = []
		if manica == "giacca":
			extra = [[-0.03, -0.004, 0.05]]
		var st := profilo_stoffa(pr, infl, s_top, fine, 0.04 if manica != "camicia" else 0.025, extra)
		# spallina e testa della manica un po' piu' piene
		for r in st:
			var s: float = r[0]
			var pad := 0.004 * (1.0 - smoothstep(0.0, 0.08, s)) if manica == "giacca" else 0.0
			for i in range(1, 4):
				r[i] = float(r[i]) + pad
		# polsino: un bordino appena piu' spesso, poi la stoffa rientra verso la pelle
		var last: Array = st[st.size() - 1]
		var lip := [last[0] + 0.0015, curva(pr, last[0], 1) * 0.96, curva(pr, last[0], 2) * 0.96, curva(pr, last[0], 3) * 0.96]
		st.append(lip)
		fasce.append({"prof": st, "da": s_top, "a": lip[0], "tappo_giu": false})
		fasce.append({"prof": pr, "da": fine - 0.02, "a": s_end, "tappo_su": false})
		mats = [stoffa, pelle]
	var key := "anat_braccio_%s_%s_%.3f_%.3f" % [tipo, manica, l1, l2]
	var mesh := arto_mesh(key, fasce, l1, 0.032)
	var arm := Arto.new()
	arm.costruisci(mesh, l1, mats)
	return arm


# Gamba completa: pantaloni ("jeans", "comodi", "eleganti"), calza ("calza") o nuda ("").
static func gamba(tipo: String, vestito: String, l1: float, l2: float, stoffa: Material, pelle: Material) -> Arto:
	var prof := profilo_gamba(tipo)
	var sc1 := l1 / 0.44
	var sc2 := l2 / 0.43
	var pr: Array = []
	for r in prof:
		var s: float = r[0]
		var s2 := s * sc1 if s <= 0.44 else l1 + (s - 0.44) * sc2
		pr.append([s2, r[1], r[2], r[3]])
	var s_top: float = pr[0][0]
	var s_end: float = pr[pr.size() - 1][0]
	var fasce: Array = []
	var mats: Array = [stoffa, pelle]
	match vestito:
		"jeans", "comodi", "eleganti":
			var infl := {"jeans": 0.006, "comodi": 0.012, "eleganti": 0.008}[vestito] as float
			var hem := l1 + l2 - (0.035 if vestito != "comodi" else 0.03)
			# gamba dritta: sotto il ginocchio la stoffa scende quasi diritta fino all'orlo
			var st := profilo_stoffa(pr, infl, s_top, hem, 0.06)
			var knee_r := curva(st, l1 + 0.02, 1)
			for r in st:
				var s: float = r[0]
				if s > l1:
					var u := clampf((s - l1) / l2, 0.0, 1.0)
					var tgt := knee_r * lerpf(0.98, 0.9 if vestito == "jeans" else 0.95, u)
					for i in range(1, 4):
						r[i] = lerpf(float(r[i]), tgt, smoothstep(0.0, 0.35, u))
			var last: Array = st[st.size() - 1]
			st.append([last[0] + 0.002, float(last[1]) * 0.7, float(last[2]) * 0.7, float(last[3]) * 0.7])
			fasce.append({"prof": st, "da": s_top, "a": float(last[0]) + 0.002, "tappo_giu": false})
			fasce.append({"prof": pr, "da": hem - 0.04, "a": s_end, "tappo_su": false})
		_:
			fasce.append({"prof": pr, "da": s_top, "a": s_end})
			mats = [stoffa]
	var key := "anat_gamba_%s_%s_%.3f_%.3f" % [tipo, vestito, l1, l2]
	var mesh := arto_mesh(key, fasce, l1, 0.045, 22)
	var leg := Arto.new()
	leg.costruisci(mesh, l1, mats)
	return leg


# ------------------------------------------------------------ piedi e scarpe

# Pianta del piede: righe [z, semilarghezza, altezza del collo del piede da terra, spostamento verso l'interno]
# (z: tallone indietro -0.065, punta 0.19; il piede sinistro e destro sono speculari: sgn = lato).
const PIEDE := [[-0.068, 0.012, 0.035, 0.0], [-0.062, 0.026, 0.060, 0.0], [-0.050, 0.033, 0.075, 0.0], [-0.03, 0.035, 0.085, 0.0],
	[0.0, 0.036, 0.085, 0.0], [0.03, 0.038, 0.072, 0.002], [0.07, 0.042, 0.055, 0.004], [0.11, 0.045, 0.042, 0.006],
	[0.15, 0.042, 0.033, 0.007], [0.175, 0.033, 0.028, 0.006], [0.19, 0.019, 0.023, 0.004], [0.196, 0.006, 0.018, 0.002]]


static func _sezione(w: float, y_bot: float, y_top: float, x0: float, n: int, z: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	var yc := (y_bot + y_top) * 0.5
	var hh := (y_top - y_bot) * 0.5
	for i in n:
		var a := TAU * float(i) / float(n)
		var ca := cos(a)
		var sa := sin(a)
		var e := 2.6 if sa > 0.0 else 6.0
		ring.append(Vector3(x0 + _se(ca, e) * w, yc + _se(sa, e) * hh, z))
	return ring


# Una scarpa intera nel sistema del piede: origine alla caviglia, suolo a y = -ankle, punta verso +Z.
# tipo: "ginnastica", "elegante", "decollete", "ciabatta". Restituisce un Node3D da appendere al piede.
static func scarpa(tipo: String, sgn: float, ankle: float, mats: Dictionary) -> Node3D:
	var root := Node3D.new()
	var g := -ankle
	var sole_t := {"ginnastica": 0.026, "elegante": 0.012, "decollete": 0.01, "ciabatta": 0.02}[tipo] as float
	var up_add := {"ginnastica": 0.006, "elegante": 0.004, "decollete": 0.003, "ciabatta": 0.012}[tipo] as float
	var heel := 0.035 if tipo == "decollete" else 0.0
	var key := "anat_scarpa_%s_%d_%.3f" % [tipo, int(sgn), ankle]
	var parts: Array
	if _cache.has(key):
		parts = _cache[key]
	else:
		parts = []
		var n := 28
		# suola: pianta un po' piu' larga, piatta, con la punta che si alza appena
		var secs: Array = []
		var zs: Array = []
		var z := -0.072
		while z <= 0.202:
			zs.append(z)
			z += 0.008
		for zz in zs:
			var zf: float = zz
			var w := curva(PIEDE, zf, 1) + 0.004
			var x0 := -sgn * curva(PIEDE, zf, 3)
			var lift := 0.012 * smoothstep(0.13, 0.2, zf) if tipo == "ginnastica" else 0.006 * smoothstep(0.14, 0.2, zf)
			var hl := heel * (1.0 - smoothstep(-0.01, 0.1, zf))
			secs.append(_sezione(maxf(w, 0.004), g + lift + hl, g + sole_t + lift + hl, x0, n, zf))
		parts.append(Forme.loft("", secs, true, true, 0.1))
		# tomaia: il piede gonfiato; la decollete' e la ciabatta lasciano scoperto il collo del piede
		secs = []
		for zz in zs:
			var zf: float = zz
			var w := curva(PIEDE, zf, 1) + up_add
			var x0 := -sgn * curva(PIEDE, zf, 3)
			var top := g + curva(PIEDE, zf, 2) + up_add
			if tipo == "ginnastica":
				top += 0.012 * (1.0 - smoothstep(-0.02, 0.05, zf))      # collo imbottito alto
			var hl := heel * (1.0 - smoothstep(-0.01, 0.1, zf))
			var bot := g + sole_t * 0.6 + hl
			if tipo == "decollete":
				top = minf(top, g + hl + 0.03 + 0.018 * smoothstep(0.09, 0.17, zf) - 0.006 * smoothstep(0.17, 0.2, zf))
				top = maxf(top, bot + 0.012)
			elif tipo == "ciabatta":
				if zf < 0.015:
					top = bot + 0.004       # dietro e' aperta: solo la suola
				else:
					top += 0.008
			secs.append(_sezione(maxf(w, 0.004), bot, top, x0, n, zf))
		parts.append(Forme.loft("", secs, true, true, 0.1))
		# piede (calza o pelle) che si vede dove la scarpa e' aperta
		secs = []
		for zz in zs:
			var zf: float = zz
			var w := curva(PIEDE, zf, 1) - 0.002
			var x0 := -sgn * curva(PIEDE, zf, 3)
			var hl := heel * (1.0 - smoothstep(-0.01, 0.1, zf))
			secs.append(_sezione(maxf(w, 0.003), g + sole_t + hl, g + curva(PIEDE, zf, 2) + hl * 0.3, x0, n, zf))
		parts.append(Forme.loft("", secs, true, true, 0.1))
		_cache[key] = parts
	Forme.mi(root, parts[0], mats.get("suola"))
	Forme.mi(root, parts[1], mats.get("tomaia"))
	if tipo == "decollete" or tipo == "ciabatta":
		Forme.mi(root, parts[2], mats.get("piede"))
	if tipo == "decollete":
		# tacco a rocchetto sotto il tallone
		Forme.mi(root, Forme.cyl(0.013, 0.009, heel + 0.002, 14), mats.get("suola"), Vector3(0, g + heel * 0.5, -0.048), Vector3.ZERO, Vector3(1.0, 1.0, 1.1))
	if tipo == "ginnastica":
		# lacci, linguetta, e la striscia laterale colorata
		var lace: Material = mats.get("lacci", mats.get("tomaia"))
		for i in 5:
			var zf := 0.0 + float(i) * 0.02
			var y := g + curva(PIEDE, zf, 2) + up_add + 0.002
			Forme.mi(root, Forme.box(0.042 - float(i) * 0.002, 0.004, 0.006), lace, Vector3(-sgn * curva(PIEDE, zf, 3), y, zf), Vector3(-30.0 + float(i) * 4.0, 0, 0), Vector3.ONE, false)
		if mats.has("striscia"):
			for sd in [-1.0, 1.0]:
				var stripe := Forme.rbox(0.003, 0.012, 0.09, 0.0015)
				var zc := 0.05
				var xx: float = -sgn * curva(PIEDE, zc, 3) + sd * (curva(PIEDE, zc, 1) + up_add + 0.0005)
				Forme.mi(root, stripe, mats["striscia"], Vector3(xx, g + 0.04, zc), Vector3(-12, sd * 4.0, 0), Vector3.ONE, false)
	if tipo == "ciabatta" and mats.has("pon"):
		Forme.mi(root, Forme.sphere(1.0, 12), mats["pon"], Vector3(-sgn * 0.006, g + 0.065, 0.085), Vector3.ZERO, Vector3(0.026, 0.022, 0.022))
	return root


# ------------------------------------------------------------ teste semplici (sagome da lontano)

# Testa con la mascella e il mento (per i personaggi senza volto scolpito): ovoide piu' stretto in basso.
static func testa_sagoma() -> ArrayMesh:
	if _cache.has("anat_testa_sagoma"):
		return _cache["anat_testa_sagoma"]
	var prof: Array = []
	for i in 25:
		var t := float(i) / 24.0
		var ang := PI * t
		var y := -cos(ang)
		var r := sin(ang)
		# mento piu' stretto, cranio pieno
		r *= lerpf(0.78, 1.0, smoothstep(-1.0, 0.2, y))
		prof.append([r, y])
	var m := Forme.lathe("anat_testa_sagoma_l", Forme.pts(prof), 28)
	_cache["anat_testa_sagoma"] = m
	return m


# ------------------------------------------------------------ io, seduto al tavolo (prima persona)

# Il mio corpo seduto (livelli 2 e 4): giacca sopra la camicia con la cravatta, gambe coi pantaloni,
# scarpe. Coordinate del livello: occhi in (0, 1.22, 0), guardo verso -Z, la mia destra e' +X.
# m: {"giacca", "camicia", "cravatta", "pantaloni", "scarpe", "pelle"}
static func io_seduto(parent: Node3D, m: Dictionary) -> void:
	var t := Node3D.new()
	t.name = "BustoIo"
	parent.add_child(t)
	# il busto di "uomo" girato verso -Z, appena chino in avanti, spalle larghe come le mie (0.19)
	t.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.06) * Basis.from_scale(Vector3(1.16, 1.0, 1.05)), Vector3(0, 0.585, 0.085))
	var body := corporatura("uomo")
	var sh: Array = capo("uomo", 0.004, 0.0, {"dietro": 0.552, "davanti": 0.538})
	Forme.mi(t, sh[0], m["camicia"])
	var collar := TorusMesh.new()
	collar.inner_radius = 0.047
	collar.outer_radius = 0.06
	Forme.mi(t, collar, m["camicia"], Vector3(0, 0.542, -0.012), Vector3(-14, 0, 0), Vector3(1.08, 0.7, 1.02))
	var jk: Array = capo("uomo", 0.013, 0.0, {"dietro": 0.552, "davanti": 0.535, "v": 0.33, "v_largo": 0.45})
	Forme.mi(t, jk[0], m["giacca"])
	Forme.mi(t, bordo(jk[1], 0.008, 0.002), m["giacca"])
	Forme.mi(t, bordo(jk[2], 0.006), m["giacca"])
	var fz := punto_busto(body, 0.5, PI * 0.5, 0.004).z
	Forme.mi(t, Forme.rbox(0.032, 0.033, 0.016, 0.006), m["cravatta"], Vector3(0, 0.515, fz + 0.004), Vector3(-14, 0, 0))
	for k in 7:
		var y := 0.492 - float(k) * 0.03
		var zz := punto_busto(body, y, PI * 0.5, 0.004).z + 0.004
		Forme.mi(t, Forme.rbox(0.036 + float(k) * 0.002, 0.034, 0.007, 0.003), m["cravatta"], Vector3(0, y, zz), Vector3(-8.0 + float(k) * 3.0, 0, 0))
	# gambe sedute: cosce in avanti, stinchi giu', scarpe eleganti
	var smats := {"suola": m["scarpe"], "tomaia": m["scarpe"]}
	for sd in [-1.0, 1.0]:
		var hip := Vector3(sd * 0.1, 0.585, 0.06)
		var knee := Vector3(sd * 0.116, 0.598, -0.45)
		var ankle := Vector3(sd * 0.12, 0.1, -0.47)
		var leg := gamba("uomo", "eleganti", hip.distance_to(knee), knee.distance_to(ankle), m["pantaloni"], m["pelle"])
		parent.add_child(leg)
		leg.posa(hip, knee, ankle, knee + Vector3(0, 1.0, -0.4))
		var shoe := scarpa("elegante", -sd, 0.1, smats)
		shoe.transform = Transform3D(Basis(Vector3.UP, PI), ankle)
		parent.add_child(shoe)


# Punto verso cui punta il gomito, dati spalla, gomito e polso (per posa()).
static func polo_gomito(a: Vector3, b: Vector3, c: Vector3, riserva: Vector3) -> Vector3:
	var mid := (a + c) * 0.5
	var d := b - mid
	if d.length() < 0.01:
		return riserva
	return b + d.normalized()


# Avambraccio (o manica) "a cilindro": asse Y, centrato, lungo length; da r0 (gomito, in basso) a r1
# (polso, in alto), col ventre muscolare vicino al gomito e il polso appiattito. pieghe > 0: manica
# morbida con le grinze (felpa). Per i pezzi che si allungano tra due punti (braccia in prima persona).
static func avambraccio(length: float, r0: float, r1: float, appiattito: float = 0.8, pieghe: float = 0.0) -> ArrayMesh:
	var key := "anat_avambraccio_%.3f_%.4f_%.4f_%.2f_%.2f" % [length, r0, r1, appiattito, pieghe]
	if _cache.has(key):
		return _cache[key]
	var secs: Array = []
	var rows := 28
	var n := 26
	for j in rows + 1:
		var t := float(j) / float(rows)
		var y := (t - 0.5) * length
		var base := lerpf(r0, r1, smoothstep(0.0, 1.0, t))
		if pieghe == 0.0:
			base *= 1.0 + 0.11 * exp(-pow((t - 0.2) / 0.16, 2.0))
		# estremi arrotondati (entrano nel gomito e nella mano)
		var endk := sqrt(clampf(minf(t, 1.0 - t) / 0.03, 0.0, 1.0))
		endk = lerpf(0.55, 1.0, endk)
		var rz := base * lerpf(1.0, appiattito, smoothstep(0.45, 1.0, t))
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU * float(i) / float(n)
			var w := 1.0
			if pieghe > 0.0:
				w += pieghe * 0.055 * sin(3.0 * a + t * 11.0) * sin(t * PI) + pieghe * 0.035 * sin(t * 23.0 + a)
			ring.append(Vector3(cos(a) * base * w * endk, y, sin(a) * rz * w * endk))
		secs.append(ring)
	var m := Forme.loft("", secs, true, true, 0.1, true)
	_cache[key] = m
	return m


# ------------------------------------------------------------ comparse

static func ik(a: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := target - a
	var dist := clampf(d.length(), 0.02, l1 + l2 - 0.002)
	var dir := d.normalized()
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp := pole - a
	pp = pp - dir * pp.dot(dir)
	if pp.length() < 0.0001:
		pp = dir.cross(Vector3.RIGHT)
	pp = pp.normalized()
	return [a + dir * x + pp * h, a + dir * dist]


# Un passante in piedi (ragazzo con la felpa col cappuccio), fermo in posa: guarda verso +Z, piedi a y = suolo.
# mani: posizioni dei polsi [destra, sinistra] in coordinate locali (es. sul manubrio del monopattino).
static func passante(parent: Node3D, m: Dictionary, suolo: float, mani: Array) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var hip_y := suolo + 0.93
	var t := Node3D.new()
	t.position = Vector3(0, hip_y, 0)
	t.rotation.x = 0.06
	root.add_child(t)
	Forme.mi(t, busto("uomo"), m["pelle"])
	var cp: Array = capo("uomo", 0.013, -0.12, {"dietro": 0.548, "davanti": 0.53}, 1.0, 0.022)
	Forme.mi(t, cp[0], m["felpa"])
	Forme.mi(t, bordo(cp[1], 0.016, 0.004), m["felpa"])       # cappuccio arrotolato sul collo
	Forme.mi(t, bordo(cp[2], 0.01), m["felpa"])
	Forme.mi(t, bacino("uomo"), m["pantaloni"], Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.0, 0.95))
	var head := Vector3(0, 0.683, 0.012)
	Forme.mi(t, testa_sagoma(), m["pelle"], head, Vector3.ZERO, Vector3(0.082, 0.11, 0.098))
	Forme.mi(t, Forme.sphere(1.0, 20), m["capelli"], head + Vector3(0, 0.03, -0.012), Vector3.ZERO, Vector3(0.088, 0.088, 0.1))
	var smats := {"suola": m.get("suola", m["scarpe"]), "tomaia": m["scarpe"], "lacci": m["scarpe"]}
	for k in 2:
		var sd := -1.0 if k == 0 else 1.0
		var hip := Vector3(sd * 0.085, hip_y - 0.06, 0.0)
		var ankle := Vector3(sd * 0.11, suolo + 0.075, 0.03 * sd)
		var pole := hip + Vector3(0, 0, 1.0)
		var r := ik(hip, ankle, 0.44, 0.43, pole)
		var leg := gamba("uomo", "jeans", 0.44, 0.43, m["pantaloni"], m["pelle"])
		root.add_child(leg)
		leg.posa(hip, r[0], r[1], pole)
		var shoe := scarpa("ginnastica", sd, 0.075, smats)
		shoe.position = r[1]
		shoe.rotation.y = sd * 0.15
		root.add_child(shoe)
		var sh := t.transform * Vector3(sd * 0.152, 0.455, -0.02)
		var wrist: Vector3 = mani[k] if k < mani.size() else sh + Vector3(sd * 0.05, -0.5, 0.05)
		var ap := sh + Vector3(sd * 0.5, -0.4, -0.35)
		var ra := ik(sh, wrist, 0.29, 0.265, ap)
		var arm := braccio("uomo", "maglia", 0.29, 0.265, m["pelle"], m["felpa"])
		root.add_child(arm)
		arm.posa(sh, ra[0], ra[1], ap)
		# pugno chiuso (sul manubrio)
		Forme.mi(root, Forme.sphere(1.0, 12), m["pelle"], ra[1] + (ra[1] - ra[0]).normalized() * 0.045, Vector3.ZERO, Vector3(0.035, 0.042, 0.045))
	return root
