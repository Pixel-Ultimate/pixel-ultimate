extends Collaudo
## Parita' P0 della preparazione estiva (30-carriera/28-allenamenti-fuori-stagione.js): sedute dovute, chiusura degli infortuni, sedute estive con il caso della stagione e avviso dei progressi.
## Riferimento: tests/riferimenti/carriera_fuori_stagione.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_fuori_stagione() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_fuori_stagione")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"], "mem": base["mem"], "seed": base["seed"], "sr": "A"})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	var diffs: Array = ["easy", "med", "hard", "xtr"]
	for c in r["sess"]:
		sv.d["diff"] = c["d"]
		if FuoriStagione.sess_for(sv, int(c["m"])) != c["v"]:
			male.append("sessFor %s %d" % [c["d"], c["m"]])
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		for k in ["season", "diff", "tInt", "played", "chem"]:
			sv.d[k] = e[k]
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["staff"] = (e["staff"] as Dictionary).duplicate(true)
		sv.d["stp"] = (e["stp"] as Dictionary).duplicate(true)
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		ctx.cgk = {"key": "", "v": 1.0}
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			for k in ["cond", "inj", "abs", "hang", "raise", "tr", "injNew", "injBig"]:
				p[k] = e["pre"][j][k]
		sv.d["rost"] = (e["rost"] as Dictionary).duplicate(true)
		sv.d["tTeam"] = true
		FuoriStagione.season_ready(sv)
		var rd: Dictionary = pr["ready"]
		for j in sv.squad.size():
			var p2: Dictionary = sv.squad[j]
			for k in ["cond", "inj", "abs", "hang", "raise", "tr", "injNew", "injBig"]:
				if not Riferimenti.conferma(p2[k], rd["sq"][j], k):
					male.append(q + "seasonReady giocatore %d %s" % [j, k])
		if not Riferimenti.conferma(sv.d["rost"], rd, "rost") or sv.d["tTeam"] != rd["tTeam"]:
			male.append(q + "seasonReady rose o tTeam")
		var before: Dictionary = {}
		for b in pr["before"]:
			before[b[0]] = b[1]
		FuoriStagione.off_train(sv, ctx, int(pr["sessions"]))
		for j in sv.squad.size():
			if not Riferimenti.conferma(sv.squad[j]["s"], pr["after"]["s"], j):
				male.append(q + "offTrain giocatore %d: %s invece di %s" % [j, str(sv.squad[j]["s"]), str(pr["after"]["s"][j])])
				break
		if not Riferimenti.conferma(sv.chem, pr["after"], "chem"):
			male.append(q + "offTrain intesa")
		FuoriStagione.off_train_mail(sv, before, int(pr["sessions"]))
		if not Riferimenti.conferma(sv.d["alerts"], pr, "alerts") or not Riferimenti.conferma(sv.d["news"], pr, "news"):
			male.append(q + "offTrainMail")
	ok("preparazione estiva identica alla PWA su %d estati" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
