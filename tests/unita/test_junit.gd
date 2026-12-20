extends Collaudo
## Il rapporto JUnit e' XML valido anche con virgolette, apici, «<», «&», accenti e caratteri di controllo nei nomi e nei messaggi: lo leggiamo con il parser XML del motore.


func area() -> String:
	return "collaudo"


func livello() -> String:
	return "pr"


func _suite() -> Array[Dictionary]:
	var brutto: String = "il disco \"sfiora\" l'area <meta> & 'Re' è passato\u001b[31m\u0001 fine"
	return [{
		"file": "res://tests/unita/test_\"strano\"&.gd",
		"risultati": [{"nome": brutto, "ok": true, "valore": ""}, {"nome": "fallito: " + brutto, "ok": false, "valore": "atteso \"1\" <> trovato '2' & più\u0007"}],
		"saltati": [{"nome": "saltato " + brutto, "motivo": "l'area \"app\" non è tra quelle <toccate>"}],
		"secondi": 1.25,
	}]


func _leggi(xml: String) -> Array[Dictionary]:
	var p: XMLParser = XMLParser.new()
	ok("il parser apre il testo", p.open_buffer(xml.to_utf8_buffer()) == OK)
	var out: Array[Dictionary] = []
	var errore: bool = false
	while true:
		var e: int = p.read()
		if e == ERR_FILE_EOF:
			break
		if e != OK:
			errore = true
			break
		if p.get_node_type() == XMLParser.NODE_ELEMENT:
			var attributi: Dictionary = {}
			for i in p.get_attribute_count():
				attributi[p.get_attribute_name(i)] = p.get_attribute_value(i)
			out.append({"tag": p.get_node_name(), "attr": attributi})
	ok("il rapporto e' XML valido", not errore)
	return out


func test_xml_valido_con_caratteri_speciali() -> void:
	var elementi: Array[Dictionary] = _leggi(RapportoJunit.costruisci(_suite()))
	var casi: Array = elementi.filter(func(e: Dictionary) -> bool: return e["tag"] == "testcase")
	uguale("tre casi: uno riuscito, uno fallito, uno saltato", 3, casi.size())
	var suite_el: Dictionary = elementi.filter(func(e: Dictionary) -> bool: return e["tag"] == "testsuite")[0]
	uguale("conteggi della suite", ["3", "1", "1"], [suite_el["attr"]["tests"], suite_el["attr"]["failures"], suite_el["attr"]["skipped"]])
	ok("il nome con virgolette e apici si legge intatto", str(casi[0]["attr"]["name"]).begins_with("il disco \"sfiora\" l'area <meta> & 'Re' è passato"), str(casi[0]["attr"]["name"]))
	ok("i caratteri di controllo vietati da XML sono tolti", not str(casi[0]["attr"]["name"]).contains("\u001b") and not str(casi[0]["attr"]["name"]).contains("\u0001"))
	ok("il nome del file con virgolette si legge", str(casi[0]["attr"]["classname"]) == "res://tests/unita/test_\"strano\"&.gd")
	var guasti: Array = elementi.filter(func(e: Dictionary) -> bool: return e["tag"] == "failure")
	uguale("un guasto", 1, guasti.size())
	ok("il messaggio del guasto resta leggibile", str(guasti[0]["attr"]["message"]).begins_with("atteso \"1\" <> trovato '2' & più"))
	var saltati: Array = elementi.filter(func(e: Dictionary) -> bool: return e["tag"] == "skipped")
	ok("il motivo del salto resta leggibile", saltati.size() == 1 and str(saltati[0]["attr"]["message"]).contains("\"app\""))


func test_rapporto_vuoto() -> void:
	var elementi: Array[Dictionary] = _leggi(RapportoJunit.costruisci([]))
	uguale("solo l'elemento radice", ["testsuites"], elementi.map(func(e: Dictionary) -> String: return e["tag"]))
