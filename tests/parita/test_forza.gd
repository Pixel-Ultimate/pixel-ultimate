extends Collaudo
## Parita' P0 della forza delle squadre in carriera con la PWA (04-rosa-linee.js, 10-partita-avvio.js, 21-due-linee.js): potenza e livello della tua squadra e delle altre, potenza di oggi
## (due linee, infortuni, condizione), livello delle linee, forma, difficolta' e durata. Riferimento: tests/riferimenti/carriera_forza.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_forza() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_forza")
	var male: Array[String] = []
	for i in r["prove"].size():
		var pr: Dictionary = r["prove"][i]
		var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": pr["rosa"], "lineO": pr["lineO"], "lineD": pr["lineD"], "rost": pr["rost"], "team": pr["team"], "chem": pr["chem"], "mor": pr["mor"], "len": pr["len"]})
		if pr.get("diff") != null:
			sv.d["diff"] = pr["diff"]
		var conf: Array = [
			["formB", Forza.team_form_b(sv)], ["squadPower", Forza.squad_power(sv)], ["squadLevel", Forza.squad_level(sv)], ["myPow", Forza.my_pow(sv, false)],
			["myPowCond", Forza.my_pow(sv, true)], ["myLinesLevel", Forza.my_lines_level(sv)], ["carLen", Forza.car_len(sv)],
		]
		for c in conf:
			if not Riferimenti.conferma(c[1], pr, c[0]):
				male.append("%d %s: %s invece di %s" % [i, c[0], str(c[1]), str(pr[c[0]])])
		var cd: Dictionary = Forza.car_diff(sv)
		for k in ["name", "n", "plus", "ai"]:
			if not Riferimenti.conferma(cd[k], pr["carDiff"], k):
				male.append("%d carDiff.%s" % [i, k])
		for q in pr["squadre"]:
			var t: String = q["t"]
			if not Riferimenti.conferma(Forza.team_pow(sv, t), q, "pow") or not Riferimenti.conferma(Forza.team_level(sv, t), q, "lvl") or not Riferimenti.conferma(Forza.match_pow(sv, t), q, "mpow") or not Riferimenti.conferma(Forza.match_level(sv, t), q, "mlvl"):
				male.append("%d squadra %s" % [i, t])
	ok("potenza, livello, potenza di oggi, linee, forma, difficolta' e durata identici alla PWA su %d rose" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
