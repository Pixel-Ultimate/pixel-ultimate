extends Collaudo
## Le durate dette dal manuale (Tutorial, Guida, Primi passi) sono quelle vere del gioco: Durata.METE (5, 7 o 9 mete). Prima la prima lezione parlava di 11 e 15.

## Frasi che nominano durate che il gioco non offre piu' (11 e 15 mete, i nomi vecchi dei livelli).
const VECCHIE: Array[String] = ["11 o 15", "su 11", "su 15", "Competitiva 11", "Lunga 15", "Arcade 7", "(11 mete", "(15 mete", "Arcade (7", "o Lunga (15)"]


func area() -> String:
	return "app"


func _stringhe(nodo: Variant, fuori: Array[String]) -> void:
	if nodo is String:
		fuori.append(nodo)
	elif nodo is Array:
		for x in nodo:
			_stringhe(x, fuori)
	elif nodo is Dictionary:
		for k in nodo:
			_stringhe(nodo[k], fuori)


func test_il_manuale_non_cita_durate_inesistenti() -> void:
	var testi: Array[String] = []
	_stringhe(TestiManuale.capitoli(), testi)
	_stringhe(TestiManuale.schede_guida(), testi)
	_stringhe(TestiManuale.passi(), testi)
	ok("il manuale ha testi da controllare", testi.size() > 100, str(testi.size()))
	var trovate: Array[String] = []
	for t in testi:
		for v in VECCHIE:
			if t.contains(v):
				trovate.append("%s → %s" % [v, t.substr(0, 90)])
	ok("nessuna frase del manuale nomina 11 o 15 mete", trovate.is_empty(), "\n".join(trovate))


func test_le_durate_dette_sono_quelle_vere() -> void:
	uguale("le durate del gioco", [5, 7, 9], Durata.METE)
	var testo: String = ""
	for lezione in TestiManuale.lezioni():
		testo += str(lezione["l"])
	ok("la prima lezione dice le tre durate", testo.contains("5 o 9") and testo.contains("7 mete"))
	var durata_guida: String = ""
	var guida: Array[String] = []
	_stringhe(TestiManuale.schede_guida(), guida)
	for t in guida:
		if t.contains("Durata e intervallo"):
			durata_guida = t
	ok("la Guida dice 5, 7 o 9 mete", durata_guida.contains("5, 7 o 9 mete"), durata_guida.substr(0, 100))
