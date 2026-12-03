extends Translation
# TRADUZIONE INGLESE DEL GIOCO (registrata da Impostazioni all'avvio).
# Il gioco e' scritto in italiano: i testi italiani sono le "chiavi".
# Label, Button, RichTextLabel e Label3D si traducono da sole (auto-translate);
# i testi composti o disegnati a mano passano da tr() / TranslationServer.translate().
# Le traduzioni stanno in tools/traduzioni_en.tsv -> tools/genera_lingua.py -> lingua_en.gd
#
# Per trovare testi non tradotti: avvia il gioco con la variabile d'ambiente
# LINGUA_LOG=1 e lingua inglese; in console escono le righe "MANCA_EN: ...".

const Dati := preload("res://lingua_en.gd")

var _log := false
var _visti := {}
var _valori := {}
var _cache := {}
var _sep: RegEx


func _init() -> void:
	locale = "en"
	_sep = RegEx.create_from_string("\\n|\\s*[«»“”]\\s*|:\\s+|\\s*(?:<<<|>>>)\\s*|\\.\\.\\.$")
	_log = OS.get_environment("LINGUA_LOG") != ""
	if _log:
		for v in Dati.EN.values():
			_valori[v] = true


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	# solo quando la lingua scelta e' l'inglese (evita che il "fallback" di Godot
	# mostri l'inglese a chi ha scelto l'italiano)
	if not TranslationServer.get_locale().begins_with("en"):
		return &""
	var s := String(src_message)
	if s.is_empty():
		return &""
	if Dati.EN.has(s):
		return StringName(Dati.EN[s])
	# testo composto da pezzi gia' tradotti: righe, «citazioni», “virgolette”,
	# "Nome:  frase", frecce <<< >>> e puntini finali
	if _cache.has(s):
		return _cache[s]
	var out := _per_pezzi(s)
	if out != "":
		_cache[s] = StringName(out)
		return _cache[s]
	if _log and not _visti.has(s) and not _valori.has(s) and _ha_lettere(s):
		_visti[s] = true
		print("MANCA_EN: ", s.c_escape())
	return &""


func _per_pezzi(s: String) -> String:
	# frase intera tra virgolette o «»: si traduce il contenuto
	for q in [["“", "”"], ["«", "»"], ["\"", "\""]]:
		if s.length() > 2 and s.begins_with(q[0]) and s.ends_with(q[1]):
			var inner := s.substr(q[0].length(), s.length() - q[0].length() - q[1].length())
			if Dati.EN.has(inner):
				return q[0] + Dati.EN[inner] + q[1]
	var out := ""
	var pos := 0
	var tradotto := false
	for m in _sep.search_all(s):
		var piece := s.substr(pos, m.get_start() - pos)
		if Dati.EN.has(piece):
			piece = Dati.EN[piece]
			tradotto = true
		out += piece + m.get_string()
		pos = m.get_end()
	var last := s.substr(pos)
	if Dati.EN.has(last):
		last = Dati.EN[last]
		tradotto = true
	out += last
	return out if tradotto else ""


static func _ha_lettere(s: String) -> bool:
	var lettere := 0
	for c in s:
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z"):
			lettere += 1
			if lettere >= 2:
				return true
	return false
