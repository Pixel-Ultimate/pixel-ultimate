class_name Traduttore
extends RefCounted
## La traduzione dei testi: il gioco e' scritto in italiano, le altre lingue sostituiscono la scritta intera con quella del dizionario; le frasi con numeri o nomi sono modelli con {0}, {1}...
## Una scritta di piu' frasi che il dizionario non conosce intera si traduce frase per frase. Se non c'e' resta l'italiano. Logica pura: i dizionari li carica il servizio (servizi/lingua/). PWA: 20-ui/30-lingua.js (lgTr, lgPats, lgC, lgSigla).

const LINGUE: Array = [["it", "Italiano"], ["en", "English"], ["fr", "Français"], ["de", "Deutsch"], ["es", "Español"]]
const SIGLE: Dictionary = {"en": {"G": "MD", "V": "W", "S": "L"},
		"fr": {"G": "J", "V": "V", "S": "D"}, "de": {"G": "ST", "V": "S", "S": "N"},
		"es": {"G": "J", "V": "V", "S": "D"}}
const MEMORIA_MAX: int = 4000
const VIRGOLETTE: Dictionary = {"en": ["“", "”"], "fr": ["«\u00a0", "\u00a0»"], "de": ["„", "“"], "es": ["«", "»"]}
## I numeri d'ordine: il dizionario scrive «{0}th place», «{0}e place», «{0}.° puesto»; con 1, 2 e 3 (e in spagnolo con 1 e 3 davanti al nome) la forma e' un'altra. In tedesco si scrive «Platz 1».
## In italiano «assist» non cambia al plurale: «1 assists» torna al singolare qui, una volta per tutti i messaggi. In spagnolo «y» davanti a un nome che comincia per I diventa «e» («Ugo Verdi e Ivo Neri»).
const ORDINALI: Dictionary = {"en": [["(?<!1)1th\\b", "1st"], ["(?<!1)2th\\b", "2nd"], ["(?<!1)3th\\b", "3rd"], ["(?<![\\d.,])1 assists\\b", "1 assist"]],
		"fr": [["(?<!\\d)1e(?= (place|journée|saison)\\b)|(?<=\\bla )1e\\b", "1re"], ["(?<!\\d)1e\\b", "1er"], ["(?<![\\d.,])1 assists\\b", "1 assist"]],
		"de": [["(?<![\\d.,])1 Assists\\b", "1 Assist"]],
		"es": [["(?<!1)([13])\\.° (?=puesto|partido)", "$1.er "], ["(?<![\\d.,])1 asistencias\\b", "1 asistencia"], [" y (?=(?:[IÍ]|Hi)(?![aeo]))", " e "]]}

static var lingua: String = "it"
static var _testi: Dictionary = {}
static var _modelli: Array = []   # [[modello italiano, traduzione]]
static var _preparati: Array = []   # i modelli come espressioni regolari, compilati al primo uso
static var _memoria: Dictionary = {}
static var _memoria_campo: Dictionary = {}
static var _spazi: RegEx = null
static var _lettere: RegEx = null
static var _resto: RegEx = null
static var _segnaposto: RegEx = null
static var _numeri: RegEx = null
static var _frasi: RegEx = null
static var _ordinali: Dictionary[String, Array] = {}   # ORDINALI con le espressioni compilate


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
	_resto = RegEx.create_from_string("[.!?] \\{[#^=]?\\d+\\}$")
	_segnaposto = RegEx.create_from_string("\\{([#^=]?)(\\d+)\\}")
	_numeri = RegEx.create_from_string("[A-Z]{2,}")
	# la fine di una frase: il punto dopo una parola (non dopo un'iniziale, «M. Rossi») o il segno delle gemme, e poi l'inizio di un'altra.
	# Certe squadre finiscono con un punto o un'iniziale («shame.», «Rhino Slam!», «SMASH'D»): dopo il nome un risultato («7–4») non apre una frase, le frasi fisse della giornata si'
	var parola: String = "[\\w\\x{00C0}-\\x{00FF}]"
	_frasi = RegEx.create_from_string("(?<=%s%s[.!?…]|[0-9%%°ª)»][.!?…]|%s[!?]|Serie [A-Z]\\.| ◆)[ \\x{00A0}]+(?!Liga\\b|\\d+–\\d)(?=[A-Z\\x{00C0}-\\x{00DE}0-9+−«])" % [parola, parola, parola]
		+ "|(?<=[.!?])[ \\x{00A0}]+(?=Derby (?:vinto|perso)\\b|Prossima: |Ranking nazionale: )")
	for codice: String in ORDINALI:
		_ordinali[codice] = ORDINALI[codice].map(func(o: Array) -> Array: return [RegEx.create_from_string(o[0]), o[1]])


static func _con_ordinali(s: String) -> String:
	for o: Array in _ordinali.get(lingua, []):
		s = (o[0] as RegEx).sub(s, o[1], true)
	return s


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
		_preparati.append({"sorgente": sorgente, "rx": null, "n": numeri, "tipi": tipi, "to": str(coppia[1]), "lit": lit, "resto": _resto.search(modello) != null, "parole": _lettere.search(modello) != null})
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
	var frasi: Array = [] if RegolePwa.solo_pwa else _frasi.search_all(t)   # la PWA non le divide: la' ogni pezzo e' un nodo per conto suo
	var out: String = _da_modello(t, not frasi.is_empty())
	if out == "" and not frasi.is_empty():
		out = _a_frasi(t, frasi)
		if out == "":
			out = _da_modello(t, false)
	if out == "" and not RegolePwa.solo_pwa and t.begins_with("«") and t.ends_with("»") and t.count("«") == 1:
		var detto: String = t.substr(1, t.length() - 2)
		var tradotto: String = tr_testo(detto)
		if tradotto != detto:
			var segni: Array = VIRGOLETTE.get(lingua, ["«", "»"])
			out = segni[0] + tradotto + segni[1]
	if out == "" and not RegolePwa.solo_pwa:
		out = tr_testo(t.trim_suffix(".")) + "." if t.ends_with(".") and esatto(t.trim_suffix(".")) else _titolo_e_testo(t)   # il codice aggiunge il punto a una voce che il dizionario ha senza
	return testa + out + coda if out != "" else s


## «Torneo amichevole: Bel torneo: gruppo più unito, gambe più pesanti.»: gli imprevisti finiscono nelle notizie come titolo, due punti ed esito, che il dizionario conosce uno per uno. "" se il titolo non e' suo.
static func _titolo_e_testo(t: String) -> String:
	var due_punti: int = t.find(": ")
	if due_punti <= 0 or not esatto(t.left(due_punti)):
		return ""
	return "%s: %s" % [tr_testo(t.left(due_punti)), tr_testo(t.substr(due_punti + 2))]


## La scritta divisa in frasi, tradotte una per una: i messaggi della carriera sono pezzi attaccati («Giornata 3 di 13 conclusa: ... Prossima: ... Derby vinto: ...»). "" se non ne conosce nessuna.
static func _a_frasi(t: String, tagli: Array) -> String:
	var out: String = ""
	var da: int = 0
	var cambiata: bool = false
	for i in tagli.size() + 1:
		var fine: int = tagli[i].get_start() if i < tagli.size() else t.length()
		var frase: String = t.substr(da, fine - da)
		var tradotta: String = tr_testo(frase)
		cambiata = cambiata or tradotta != frase
		out += tradotta
		if i < tagli.size():
			out += tagli[i].get_string()
			da = tagli[i].get_end()
	return out if cambiata else ""


## La traduzione dal primo modello che va bene, "" se non ce n'e'. `piu_frasi`: non vanno bene quelli che si prenderebbero piu' frasi in un pezzo solo.
static func _da_modello(t: String, piu_frasi: bool) -> String:
	for p in _modelli_pronti():
		if p["lit"] != "" and not t.contains(p["lit"]):
			continue
		if p["rx"] == null:
			p["rx"] = RegEx.create_from_string(p["sorgente"])
		var m: RegExMatch = (p["rx"] as RegEx).search(t)
		if m == null or (piu_frasi and _mangia_frasi(m, p["resto"])):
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
		out += to.substr(da)
		if RegolePwa.solo_pwa:
			return out
		if out != t or p["parole"]:   # «{0} · {1}» con i due pezzi sconosciuti non traduce niente: si prova il modello dopo
			return _con_ordinali(out)
	return ""


## Un pezzo variabile ha preso piu' frasi. Va bene solo l'ultimo, se il modello e' fatto apposta («Finale persa contro {0}. {1}», `resto`) o se il dizionario lo conosce intero; «Stagione {0}» si mangerebbe tutto il messaggio.
static func _mangia_frasi(m: RegExMatch, resto: bool) -> bool:
	var ultimo: int = m.get_group_count()
	for i in range(1, ultimo + 1):
		if _frasi.search(m.get_string(i)) != null and not (i == ultimo and (resto or esatto(m.get_string(i)))):
			return true
	return false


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


## L'intestazione della colonna «giocate» nelle classifiche. In italiano e' la stessa G della giornata; nelle altre lingue no, e con sigla("G") la colonna diceva «MD» o «ST».
static func sigla_giocate() -> String:
	return str({"en": "GP", "fr": "J", "de": "Sp", "es": "PJ"}.get(lingua, "G"))


## Un numero d'ordine scritto da solo («3°»): «3rd» in inglese, «3e» in francese, «3.» in tedesco, «3.°» in spagnolo.
static func posto(n: int) -> String:
	_prepara_regex()
	return _con_ordinali(str(n) + str({"en": "th", "fr": "e", "de": ".", "es": ".°"}.get(lingua, "°")))


## «S1·G3»: stagione e giornata in breve.
static func stagione_e_giornata(stagione: int, giornata: int) -> String:
	return "%s%d·%s%d" % [sigla_stagione(), stagione, sigla("G"), giornata]


## La S di stagione (e non quella di sconfitta): cambia solo in spagnolo, «temporada».
static func sigla_stagione() -> String:
	return "T" if lingua == "es" else "S"


## PWA: lgSigla(k). Sigle di una lettera scritte da sole (G = giornata, V = vinta, S = sconfitta).
static func sigla(k: String) -> String:
	return str((SIGLE.get(lingua, {}) as Dictionary).get(k, k))
