class_name Traduttore
extends RefCounted
## La traduzione dei testi: il gioco e' scritto in italiano, le altre lingue sostituiscono la scritta intera con quella del dizionario; le frasi con numeri o nomi sono modelli con {0}, {1}...
## Se una scritta non c'e' resta l'italiano. Logica pura: i dizionari li carica il servizio (servizi/lingua/). PWA: 20-ui/30-lingua.js (lgTr, lgPats, lgC, lgSigla).

const LINGUE: Array = [["it", "Italiano"], ["en", "English"], ["fr", "Français"], ["de", "Deutsch"]]
const SIGLE: Dictionary = {"en": {"G": "MD", "V": "W", "S": "L"}, "fr": {"G": "J", "V": "V", "S": "D"}, "de": {"G": "ST", "V": "S", "S": "N"}}
const MEMORIA_MAX: int = 4000

static var lingua: String = "it"
static var _testi: Dictionary = {}
static var _modelli: Array = []   # [[modello italiano, traduzione]]
static var _preparati: Array = []   # i modelli come espressioni regolari, compilati al primo uso
static var _memoria: Dictionary = {}
static var _memoria_campo: Dictionary = {}
static var _spazi: RegEx = null
static var _lettere: RegEx = null
static var _segnaposto: RegEx = null
static var _numeri: RegEx = null


## Cambia lingua: `testi` {italiano: traduzione} e `modelli` [[italiano con {0}, traduzione]] (per l'italiano, vuoti).
static func imposta(codice: String, testi: Dictionary = {}, modelli: Array = []) -> void:
	lingua = codice
	_testi = testi
	_modelli = modelli
	_preparati = []
	_memoria = {}
	_memoria_campo = {}


static func _prepara_regex() -> void:
	if _spazi != null:
		return
	_spazi = RegEx.create_from_string("[\\s\\x{00A0}]+")
	_lettere = RegEx.create_from_string("[A-Za-z\\x{00C0}-\\x{00FF}]{2,}")
	_segnaposto = RegEx.create_from_string("\\{([#^=]?)(\\d+)\\}")
	_numeri = RegEx.create_from_string("[A-Z]{2,}")


static func _letterale(s: String) -> String:
	var out: String = ""
	for c in s:
		out += ("\\" + c) if ".*+?^${}()|[]\\".contains(c) else c
	return out


## PWA: lgPats(l). Ogni modello diventa un'espressione regolare: {0} testo qualsiasi, {#0} solo un numero, {^0} pezzo scritto in minuscolo nella frase ma con la maiuscola nel dizionario.
## {=0} conserva il testo originale (nome o soprannome), anche se coincide con una voce del dizionario.
## `lit` e' il pezzo fisso piu' lungo: se la scritta non lo contiene il modello non si prova nemmeno.
static func _modelli_pronti() -> Array:
	if not _preparati.is_empty() or _modelli.is_empty():
		return _preparati
	for coppia in _modelli:
		var modello: String = coppia[0]
		var sorgente: String = "^"
		var numeri: Array = []
		var tipi: Array = []
		var lit: String = ""
		var da: int = 0
		for m in _segnaposto.search_all(modello):
			var fisso: String = modello.substr(da, m.get_start() - da)
			if fisso.length() > lit.length():
				lit = fisso
			sorgente += _letterale(fisso) + ("(\\d+)" if m.get_string(1) == "#" else "(.+?)")
			numeri.append(int(m.get_string(2)))
			tipi.append(m.get_string(1))
			da = m.get_end()
		var coda: String = modello.substr(da)
		if coda.length() > lit.length():
			lit = coda
		sorgente += _letterale(coda) + "$"
		_preparati.append({"sorgente": sorgente, "rx": null, "n": numeri, "tipi": tipi, "to": str(coppia[1]), "lit": lit})
	return _preparati


## PWA: lgTr(s). Un testo italiano nella lingua scelta (invariato se non c'e').
static func tr_testo(s: String) -> String:
	if lingua == "it" or s == "":
		return s
	var nota: Variant = _memoria.get(s)
	if nota != null:
		return nota
	var v: String = _traduci(s)
	if _memoria.size() > MEMORIA_MAX:
		_memoria.clear()
	_memoria[s] = v
	return v


## La scritta intera (a spazi compattati) e' una voce del dizionario, non un caso da modello.
static func esatto(s: String) -> bool:
	_prepara_regex()
	return _testi.has(_spazi.sub(s, " ", true).strip_edges())


static func _traduci(s: String) -> String:
	_prepara_regex()
	var t: String = _spazi.sub(s, " ", true).strip_edges()   # a capo e rientri non contano: la chiave ha gli spazi compattati
	if t == "" or _lettere.search(t) == null:
		return s
	var inizio: int = 0
	while inizio < s.length() and _spazio(s[inizio]):
		inizio += 1
	var fine: int = s.length()
	while fine > inizio and _spazio(s[fine - 1]):
		fine -= 1
	var testa: String = s.substr(0, inizio)
	var coda: String = s.substr(fine)
	if _testi.has(t):
		return testa + str(_testi[t]) + coda
	for p in _modelli_pronti():
		if p["lit"] != "" and not t.contains(p["lit"]):
			continue
		if p["rx"] == null:
			p["rx"] = RegEx.create_from_string(p["sorgente"])
		var m: RegExMatch = (p["rx"] as RegEx).search(t)
		if m == null:
			continue
		var valori: Dictionary = {}
		for i in (p["n"] as Array).size():
			var pezzo: String = m.get_string(i + 1)
			if p["tipi"][i] == "^":
				pezzo = pezzo.left(1).to_upper() + pezzo.substr(1)
			valori[p["n"][i]] = pezzo if p["tipi"][i] == "=" else tr_testo(pezzo)
		var out: String = ""
		var da: int = 0
		var to: String = p["to"]
		for h in _segnaposto.search_all(to):
			if h.get_string(1) != "":
				continue   # nella traduzione i segnaposto sono solo {0}, {1}...
			var k: int = int(h.get_string(2))
			out += to.substr(da, h.get_start() - da) + (str(valori[k]) if valori.has(k) else h.get_string())
			da = h.get_end()
		return testa + out + to.substr(da) + coda
	return s


static func _spazio(c: String) -> bool:
	return c == " " or c == "\n" or c == "\t" or c == "\r" or c.unicode_at(0) == 0xA0


## PWA: lgC(s). I testi dipinti nel campo, spesso in maiuscolo: si cerca anche la forma normale e si rimette in maiuscolo.
static func campo(s: String) -> String:
	if lingua == "it":
		return s
	var nota: Variant = _memoria_campo.get(s)
	if nota != null:
		return nota
	var v: String = tr_testo(s)
	if v == s and s == s.to_upper() and _numeri != null and _numeri.search(s) != null:
		var c: String = s.left(1) + s.substr(1).to_lower()
		var t: String = tr_testo(c)
		if t != c:
			v = t.to_upper()
	if _memoria_campo.size() > MEMORIA_MAX:
		_memoria_campo.clear()
	_memoria_campo[s] = v
	return v


## PWA: lgSigla(k). Sigle di una lettera scritte da sole (G = giornata, V = vinta, S = sconfitta).
static func sigla(k: String) -> String:
	return str((SIGLE.get(lingua, {}) as Dictionary).get(k, k))
