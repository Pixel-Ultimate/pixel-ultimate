extends Collaudo
## Parita' P0 di rosa e linee con la PWA (30-carriera/04-rosa-linee.js): linee consigliate, linee sistemate (nomi sconosciuti, doppioni, mancanti) e linea di oggi con gli infortunati,
## su 60 rose con ruoli, condizione e infortuni a caso. Riferimento: tests/riferimenti/carriera_linee.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_linee() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_linee")
	var male: Array[String] = []
	for i in r["prove"].size():
		var pr: Dictionary = r["prove"][i]
		var d: Dictionary = {"squad": pr["rosa"]}
		for k in ["lineO", "lineD"]:
			if pr["prima"].has(k):
				d[k] = pr["prima"][k]
		var sv: StatoCarriera = StatoCarriera.da_dizionario(d)
		if not Riferimenti.conferma(RosaLinee.suggested_lines(sv), pr, "suggerite"):
			male.append("%d consigliate" % i)
		RosaLinee.fix_lines(sv)
		if not Riferimenti.conferma(sv.d["lineO"], pr["dopo"], "lineO") or not Riferimenti.conferma(sv.d["lineD"], pr["dopo"], "lineD"):
			male.append("%d sistemate" % i)
		for k in ["lineO", "lineD"]:
			if not Riferimenti.conferma(RosaLinee.match_line(sv, k), pr["oggi"], k):
				male.append("%d oggi %s" % [i, k])
	ok("linee consigliate, sistemate e di oggi identiche alla PWA su %d rose" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 6)))
