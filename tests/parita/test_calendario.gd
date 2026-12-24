extends Collaudo
## Parita' P0 del calendario e della classifica di carriera con la PWA (30-carriera/03-calendario-stagione.js): roundRobin da 2 a 24 squadre, tabelle e classifiche di partite simulate.
## Riferimento: tests/riferimenti/carriera_calendario.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_round_robin() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_calendario")
	var male: Array[String] = []
	for c in r["giornate"]:
		if not Riferimenti.conferma(Calendario.round_robin(int(c["n"])), c, "giornate"):
			male.append("n=%d" % c["n"])
	ok("roundRobin identico alla PWA per 2..24 squadre", male.is_empty(), ", ".join(male))
	var coppie: Dictionary = {}
	for g in Calendario.round_robin(15):
		for m in g:
			coppie["%d-%d" % [mini(m[0], m[1]), maxi(m[0], m[1])]] = true
	uguale("con 15 squadre ogni coppia gioca una volta sola (105 coppie)", 105, coppie.size())


func test_tabelle_e_classifiche() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_calendario")
	var male: Array[String] = []
	for c in r["tabelle"]:
		var nomi: Array = []
		for i in int(c["n"]):
			nomi.append("Club %d" % i)
		var t: Dictionary = Calendario.fresh_tab(nomi)
		for p in c["partite"]:
			Calendario.add_res(t, nomi[p[0]], nomi[p[1]], int(p[2]), int(p[3]))
		if not Riferimenti.conferma(t, c, "tab"):
			male.append("tabella seme %d" % c["seme"])
		if Calendario.ranking(t, nomi) != c["classifica"]:
			male.append("classifica seme %d" % c["seme"])
	ok("tabella e classifica identiche alla PWA su %d campionati simulati" % r["tabelle"].size(), male.is_empty(), "; ".join(male))
	var t2: Dictionary = Calendario.fresh_tab(["A", "B", "C"])
	ok("a parita' totale resta l'ordine di partenza (ordinamento stabile)", Calendario.ranking(t2, ["C", "A", "B"]) == ["C", "A", "B"])
