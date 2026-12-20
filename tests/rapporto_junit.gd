class_name RapportoJunit
## Il rapporto JUnit XML dei test (--junit=file.xml): una funzione pura, cosi' si prova senza far girare i test.
## Gli attributi passano da xml_escape(true) (virgolette comprese: un nome di controllo con «"» non rompe il file) e i caratteri di controllo che XML 1.0 vieta
## (come il carattere di escape dei colori del terminale) si tolgono: un rapporto non valido farebbe perdere l'esito alla CI.


## Il testo adatto a un attributo XML.
static func attributo(s: String) -> String:
	var pulito: String = ""
	for i in s.length():
		var c: int = s.unicode_at(i)
		if c == 9 or c == 10 or c == 13 or (c >= 32 and c != 0xFFFE and c != 0xFFFF and not (c >= 0xD800 and c <= 0xDFFF)):
			pulito += s[i]
	return pulito.xml_escape(true)


## suite: [{file, risultati: [{nome, ok, valore}], saltati: [{nome, motivo}], secondi}]
static func costruisci(suite: Array[Dictionary]) -> String:
	var out: String = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<testsuites>\n"
	for s in suite:
		var rs: Array = s["risultati"]
		var kk: int = 0
		for r in rs:
			if not r["ok"]:
				kk += 1
		var sal: Array = s.get("saltati", [])
		var file: String = attributo(str(s["file"]))
		out += "  <testsuite name=\"%s\" tests=\"%d\" failures=\"%d\" skipped=\"%d\" time=\"%.2f\">\n" % [file, rs.size() + sal.size(), kk, sal.size(), float(s.get("secondi", 0.0))]
		for r in rs:
			out += "    <testcase classname=\"%s\" name=\"%s\"" % [file, attributo(str(r["nome"]))]
			if r["ok"]:
				out += "/>\n"
			else:
				out += ">\n      <failure message=\"%s\"/>\n    </testcase>\n" % attributo(str(r["valore"]))
		for x in sal:
			out += "    <testcase classname=\"%s\" name=\"%s\">\n      <skipped message=\"%s\"/>\n    </testcase>\n" % [file, attributo(str(x["nome"])), attributo(str(x["motivo"]))]
		out += "  </testsuite>\n"
	return out + "</testsuites>\n"
