extends Collaudo
## Il segno a pixel sull'anello del tempismo (handblock e tuffo): l'esito non dipende solo dal colore.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _chiamate(esito: String, fatto: bool) -> Array:
	var reg := RegistratorePittore.new()
	var m := MiraDisegno.new(reg, CameraPartita.new())
	m.timing_ring(100.0, 60.0, 13.0, 11.0, "#46d36b", fatto, esito)
	return reg.chiamate


func test_soglie_esito() -> void:
	uguale("0,6 e' perfetto", "green", MiraDisegno.esito_da_qualita(0.6))
	uguale("0,59 e' buono", "yellow", MiraDisegno.esito_da_qualita(0.59))
	uguale("0,25 e' buono", "yellow", MiraDisegno.esito_da_qualita(0.25))
	uguale("sotto 0,25 e' mancato", "red", MiraDisegno.esito_da_qualita(0.24))


func test_forme_diverse() -> void:
	var viste: Array = []
	for esito in ["green", "yellow", "red"]:
		var righe: Array = MiraDisegno.SEGNI_ESITO[esito]
		ok("%s: righe tutte della stessa larghezza" % esito, righe.all(func(r: String) -> bool: return r.length() == righe[0].length()))
		ok("%s: almeno un pixel pieno" % esito, "".join(righe).contains("X"))
		viste.append("|".join(righe))
	ok("spunta, trattino e croce sono tre disegni diversi", viste[0] != viste[1] and viste[1] != viste[2] and viste[0] != viste[2])


func test_disegno_solo_a_cerchio_concluso() -> void:
	var base := _chiamate("", true)
	ok("senza esito l'anello e' quello della PWA", base == _chiamate("", true) and not base.is_empty())
	var in_corso := _chiamate("green", false)
	ok("a cerchio in corso nessun segno, anche se l'esito e' noto", in_corso == _chiamate("", false))
	var firme: Array = []
	for esito in ["green", "yellow", "red"]:
		var con := _chiamate(esito, true)
		ok("%s: l'anello resta com'era e il segno si aggiunge dopo" % esito, con.size() > base.size() and con.slice(0, base.size()) == base)
		firme.append(con.slice(base.size()))
	ok("i tre segni producono disegni diversi", firme[0] != firme[1] and firme[1] != firme[2] and firme[0] != firme[2])


func test_segno_sopra_all_anello() -> void:
	var base := _chiamate("", true)
	var con := _chiamate("red", true)
	var extra := con.slice(base.size())
	var in_alto := true
	for c in extra:
		# y del segno sempre sopra il bordo superiore dell'anello (60 - 13).
		in_alto = in_alto and float(c[2]) + float(c[4]) <= 60.0 - 13.0
	ok("il segno sta sopra l'anello e non copre il giocatore", in_alto)
