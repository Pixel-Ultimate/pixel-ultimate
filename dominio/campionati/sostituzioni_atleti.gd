class_name SostituzioniAtleti
extends RefCounted

const REGISTRO: Dictionary = {}


static func attive() -> bool:
	return not REGISTRO.is_empty()


static func codice(club: String, p: Dictionary, registro: Dictionary) -> String:
	if club.is_empty() or p.get("gen", false) == true or not p.get("full") is String:
		return ""
	var chiave := (club + "\n" + str(p["full"])).sha256_text()
	return str(registro.get(chiave, ""))


# Copia solo dati sportivi e di avanzamento, senza collegamenti alla scheda originale.
const CAMPI := ["cl", "s", "r", "role", "pos", "ovr", "up", "ul", "tl", "tf", "tv", "trait", "dev", "sk", "cond", "f", "a", "g", "tot"]
const ABILITA := ["lan", "buc", "spa", "dif", "sal", "sca", "tuf", "vel", "vis", "res", "pre", "agi"]


static func sostituisci(p: Dictionary, token: String, carta: bool) -> Dictionary:
	if not p.get("s") is Dictionary or not p["s"].has_all(ABILITA):
		push_error("Statistiche incomplete: verificare la sostituzione prima del rilascio.")
		return p
	var nomi := ["Ari", "Vale", "Dani", "Mika", "Sami", "Alex", "Eli", "Niki"]
	var cognomi := ["Velari", "Rivelo", "Solari", "Orvani", "Dorelli", "Nivoli", "Zerani", "Lumeri"]
	var seme := ("pixel-riserva|" + token).sha256_text()
	var nome: String = nomi[seme.substr(0, 2).hex_to_int() % nomi.size()]
	var cognome: String = cognomi[seme.substr(2, 2).hex_to_int() % cognomi.size()]
	if cognome.to_lower() == str(p.get("sur", "")).to_lower() or (nome + " " + cognome).to_lower() == str(p.get("label", "")).to_lower():
		cognome = "Ventalis"
	var etichetta := nome + " " + cognome
	var nuovo := {"gen": true, "label": etichetta, "n": cognome, "sur": cognome,
		"full": etichetta + " (g" + str(seme.substr(4, 12).hex_to_int()) + ")",
		"age": 19 + seme.substr(16, 2).hex_to_int() % 12}
	if nuovo["age"] == p.get("age"):
		nuovo["age"] = 19 + (int(nuovo["age"]) - 18) % 12
	var copia := p.duplicate(true)
	for campo in CAMPI:
		if copia.has(campo):
			nuovo[campo] = copia[campo]
	if not carta:
		nuovo["car"] = null
	return nuovo


static func _applica(elenco: Array, club: String, carte: bool, registro: Dictionary = REGISTRO) -> Array:
	if registro.is_empty():
		return elenco
	var nuovi := elenco.duplicate()
	var indici := {}
	for i in range(elenco.size()):
		if not elenco[i] is Dictionary:
			continue
		var p: Dictionary = elenco[i]
		var token := codice(str(p.get("cl", "")) if carte else club, p, registro)
		if token.is_empty():
			continue
		if not indici.has(token):
			indici[token] = []
		indici[token].append(i)
	for token in indici:
		if indici[token].size() != 1:
			push_error("Sostituzione ambigua: verificare gli omonimi prima del rilascio.")
			continue
		var i: int = indici[token][0]
		nuovi[i] = sostituisci(elenco[i], token, carte)
	return nuovi


static func rosa(club: String, elenco: Array) -> Array:
	return _applica(elenco, club, false)


static func collezione(elenco: Array) -> Array:
	return _applica(elenco, "", true)


# Partite sospese e relativo snapshot devono restare coerenti.
static func carriera(d: Dictionary, registro: Dictionary = REGISTRO) -> void:
	if registro.is_empty() or d.get("susp") != null or not d.get("squad") is Array:
		return
	var rosa_salvata: Array = d["squad"]
	var nuove := _applica(rosa_salvata, str(d.get("team", "")), false, registro)
	for i in rosa_salvata.size():
		if not is_same(rosa_salvata[i], nuove[i]):
			_identita(rosa_salvata[i], nuove[i])


static func _identita(p: Dictionary, nuova: Dictionary) -> void:
	for campo in ["full", "n", "sur", "label", "age", "gen"]:
		p[campo] = nuova[campo]


# Solo copie verificate singolarmente. Le vecchie squadre non contengono il club.
const COPIE_ONLINE: Dictionary = {}


static func impronta_online(p: Dictionary, modo: String, proprietario: String) -> String:
	return JSON.stringify([modo, proprietario, p["n"], p["r"], p.get("age"), p["s"], p.get("trait"), p.get("hero"), p.get("hlv")], "", true).sha256_text()


static func ospiti(rosa_online: Variant, modo: String, proprietario: String, copie: Dictionary = COPIE_ONLINE) -> Variant:
	if copie.is_empty() or not rosa_online is Array:
		return rosa_online
	var indici := {}
	for p in rosa_online:
		var chiave := impronta_online(p, modo, proprietario)
		var token := str(copie.get(chiave, ""))
		if not token.is_empty():
			indici[token] = null if indici.has(token) else p
	for token in indici:
		if indici[token] != null:
			var p: Dictionary = indici[token]
			_identita(p, sostituisci(p, token, true))
	return rosa_online
