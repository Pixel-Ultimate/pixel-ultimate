class_name Dati
extends RefCounted
## Accesso in sola lettura ai dati del gioco (dati/json/), esportati dalla PWA da tools/dati/esporta-dati-pwa.js.
## Livello «dati»: lo possono leggere motore e dominio. Ogni tabella si carica una volta sola.
## I decimali arrivano come «f:<bit esadecimali>» (il lettore JSON di Godot sbaglia l'ultimo bit in un caso su cinque) e qui si ricostruiscono esatti;
## gli interi diventano int. Attenzione: un dato intero diviso per un intero da' una divisione intera (docs/GUIDA-PORTING.md, regola 1).

static var _cache: Dictionary = {}


## La tabella dati/json/<nome>.json (la parte «dati»), decodificata.
static func tabella(nome: String) -> Dictionary:
	if not _cache.has(nome):
		var pronta: Dictionary = ArchivioCalcoli.tabella(nome)
		_cache[nome] = leggi_json(nome) if pronta.is_empty() else pronta
	return _cache[nome]


static func leggi_json(nome: String) -> Dictionary:
	var testo: String = FileAccess.get_file_as_string("res://dati/json/%s.json" % nome)
	var json: JSON = JSON.new()
	if testo.is_empty() or json.parse(testo) != OK:
		push_error("Dati: tabella non leggibile: " + nome)
		return {}
	return decodifica((json.data as Dictionary)["dati"], true)


## Nomi, colori e aspetti per generare i giocatori (NAME_POOL, HAIR_COLORS, SKIN_TONES, LOOKS della PWA).
static func generazione() -> Dictionary:
	return tabella("generazione")


## Campionato italiano: serie (club per serie), team (serie, rank, power), real (rose vere, gia' unite alla revisione Overall 2026).
static func italia() -> Dictionary:
	return tabella("italia")


## Campionato USA e USA Women: club (US_RAW, UW_CLUBS), conference, rose (UW_ROSTERS, US_CORE, US_ROSTER_ADD), eta', premi e storia dell'UFA, reputazione, giocatori delle stelle.
static func usa() -> Dictionary:
	return tabella("usa")


## Leghe europee (Belgio, Francia, Germania, Regno Unito, Italia Women e le Women di ognuna): formati (LN_DEF), club (LN_CL), giocatori (LN_PL e integrazioni), rose aggiunte.
static func leghe() -> Dictionary:
	return tabella("leghe")


## La revisione Overall 2026 delle rose (foglio, modifiche volute, scarti di club, ritocchi dai tornei, eta' verificate e stimate): serve alle rose dei club USA ed europei.
static func ovr() -> Dictionary:
	return tabella("ovr")


## Il Mixed (solo app, non c'e' nella PWA): formati (def, come LN_DEF), club (cl), giocatori (pl: [cognome, nome, eta', ruolo, Overall, 1 se donna])
## e i posti delle rose incomplete (posti: [ruolo, Overall]). Lo genera tools/dati/mixed.py dalle liste in docs/dati/.
static func mixed() -> Dictionary:
	return tabella("mixed")


## EUCF: i club di fuori campionato, i posti per paese, i premi.
static func europa() -> Dictionary:
	return tabella("europa")


## I ritratti dei giocatori veri: {cols, names (nome|cognome senza accenti, nell'ordine degli sprite), club (indice della maglia di ogni squadra), shirt (maglia e spalline)}. Il foglio e' assets/immagini/ritratti.png.
static func ritratti() -> Dictionary:
	return tabella("ritratti")


## I giocatori internazionali veri del mercato (STARS): [cognome, nome, eta' nel 2026, ruolo, Overall, squadra, tratto, 1 se l'eta' e' verificata].
static func stelle() -> Array:
	return tabella("stelle")["stars"]


## La tabella appena analizzata è privata. Gli altri chiamanti ricevono una copia.
## Le foglie (interi, testi) si trattano qui dentro senza una chiamata per valore: i file hanno decine di migliaia
## di numeri (gli stemmi soprattutto) e la ricorsione su ognuno costava piu' della lettura del JSON. Stesso risultato.
static func decodifica(x: Variant, in_sede: bool = false) -> Variant:
	var tipo: int = typeof(x)
	if tipo == TYPE_ARRAY:
		var sorgente: Array = x
		var a: Array = sorgente if in_sede else []
		if not in_sede:
			a.resize(sorgente.size())
		for i in sorgente.size():
			var v: Variant = sorgente[i]
			var t: int = typeof(v)
			if t == TYPE_FLOAT:
				a[i] = int(v)   # nei file restano numeri solo gli interi
			elif t == TYPE_ARRAY or t == TYPE_DICTIONARY or (t == TYPE_STRING and v.begins_with("f:")):
				a[i] = decodifica(v, in_sede)
			elif not in_sede:
				a[i] = v
		return a
	if tipo == TYPE_DICTIONARY:
		var sorgente: Dictionary = x
		var d: Dictionary = sorgente if in_sede else {}
		for k: Variant in sorgente:
			var v: Variant = sorgente[k]
			var t: int = typeof(v)
			if t == TYPE_FLOAT:
				d[k] = int(v)
			elif t == TYPE_ARRAY or t == TYPE_DICTIONARY or (t == TYPE_STRING and v.begins_with("f:")):
				d[k] = decodifica(v, in_sede)
			elif not in_sede:
				d[k] = v
		return d
	if tipo == TYPE_FLOAT:
		return int(x)
	if tipo == TYPE_STRING and x.begins_with("f:"):
		return da_bit(x.substr(2))
	return x


static func da_bit(esadecimale: String) -> float:
	var b: PackedByteArray = PackedByteArray()
	b.resize(8)
	for i in 8:
		b[7 - i] = esadecimale.substr(i * 2, 2).hex_to_int()
	return b.decode_double(0)
