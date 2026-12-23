extends Collaudo
## Ogni lettera e ogni segno scritto nel gioco sta nei caratteri del gioco (Caratteri e le sue riserve). Quello che manca lo cerca il telefono fra i suoi: cambia
## da un modello all'altro e su iPhone puo' diventare un quadratino con un codice (e' successo al «◦» della Guida). Se qui manca un segno si disegna in
## tools/grafica/genera-simboli.py.

const CODICE: Array[String] = ["app", "interfaccia", "grafica", "servizi", "dominio", "motore", "nucleo"]
const DATI: Array[String] = ["res://dati/lingue", "res://dati/json"]
## Le tabelle che tolgono gli accenti per confrontare i nomi: le loro lettere non si scrivono sullo schermo.
const TABELLE: Dictionary = {"ovr.json": "nfd", "stemmi.json": "norm", "identita.json": "semi"}


func area() -> String:
	return "app"


func _file(cartella: String, estensione: String, dove: Array[String]) -> void:
	for f in DirAccess.get_files_at(cartella):
		if f.ends_with(estensione):
			dove.append(cartella + "/" + f)
	for d in DirAccess.get_directories_at(cartella):
		_file(cartella + "/" + d, estensione, dove)


## I caratteri fuori dall'ASCII di un testo, con il primo posto in cui si trovano.
func _raccogli(testo: String, dove: String, trovati: Dictionary) -> void:
	for i in testo.length():
		if testo.unicode_at(i) > 126 and not trovati.has(testo[i]):
			trovati[testo[i]] = "%s «%s»" % [dove, testo.substr(maxi(0, i - 15), 40).replace("\n", " ")]


func test_tutti_i_segni() -> void:
	var trovati: Dictionary = {}
	var file: Array[String] = []
	for c in CODICE:
		_file("res://" + c, ".gd", file)
	# le scritte fra virgolette; un commento si consuma intero, cosi' le virgolette che contiene non contano
	var pezzi: RegEx = RegEx.create_from_string("#[^\\n]*|\"(?:\\\\.|[^\"\\\\\\n])*\"")
	var non_ascii: RegEx = RegEx.create_from_string("[^\\x00-\\x7F]")
	for f in file:
		if f.get_file() in ["disegno_campo.gd", "js.gd"]:
			continue   # tabelle che tolgono gli accenti: le loro lettere non si scrivono sullo schermo
		for m in pezzi.search_all(FileAccess.get_file_as_string(f)):
			var s: String = m.get_string()
			if s.begins_with("\"") and non_ascii.search(s) != null:
				_raccogli(s, f.get_file(), trovati)
	file.clear()
	for c in DATI:
		_file(c, ".json", file)
	for f in file:
		var testo: String = FileAccess.get_file_as_string(f)
		if TABELLE.has(f.get_file()):
			var letto: Dictionary = JSON.parse_string(testo)
			(letto["dati"] as Dictionary).erase(TABELLE[f.get_file()])
			testo = JSON.stringify(letto)
		for m in non_ascii.search_all(testo):
			if not trovati.has(m.get_string()):
				_raccogli(testo.substr(maxi(0, m.get_start() - 15), 40), f.get_file(), trovati)
	ok("la ricerca trova i segni del gioco", trovati.size() > 40 and trovati.has("★") and trovati.has("◦") and trovati.has("ř"), "%d segni diversi" % trovati.size())
	for carattere: String in [Caratteri.TESTO, Caratteri.NUMERI]:
		var disponibili: Dictionary = {}
		for f: String in [carattere] + Caratteri.RISERVE[carattere]:
			for c in Caratteri.carica(f).get_supported_chars():
				disponibili[c] = true
		var mancano: Array[String] = []
		for c: String in trovati:
			if not disponibili.has(c):
				mancano.append("U+%04X %s in %s" % [c.unicode_at(0), c, trovati[c]])
		ok("%s ha tutti i segni delle scritte" % carattere.get_file(), mancano.is_empty(), "; ".join(mancano.slice(0, 12)))


## Le riserve non devono alzare le righe: Godot prende l'altezza maggiore fra il carattere e le sue riserve.
func test_altezza_delle_righe() -> void:
	for carattere: String in Caratteri.RISERVE:
		var f: FontFile = Caratteri.carica(carattere)
		var solo: FontFile = load(carattere).duplicate()
		solo.fallbacks = [Caratteri.carica(Caratteri.MONETA)] as Array[Font]
		for dim in [8, 16, 19, 22, 24]:
			if f.get_height(dim) != solo.get_height(dim):
				ok("%s: riga alta uguale a %d punti" % [carattere.get_file(), dim], false, "%s contro %s" % [f.get_height(dim), solo.get_height(dim)])
				return
	ok("le riserve non cambiano l'altezza delle righe", true)
