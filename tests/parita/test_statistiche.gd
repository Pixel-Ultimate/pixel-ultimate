extends Collaudo
## Parita' P0 delle statistiche individuali con la PWA (07-obiettivi-statistiche-premi.js, 17-statistiche-campionato.js): mete, assist e difese di una partita simulata, quelle degli avversari del girone,
## passaggio di stagione e graduatoria. Ogni prova segue la stessa sequenza della PWA. Riferimento: tests/riferimenti/carriera_statistiche.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_statistiche() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_statistiche")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 3, "diff": "easy"})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var q: String = "prova %d (%s) " % [pr["i"], pr["op"]]
		sv.d["len"] = pr["len"]
		ctx.rng = Rng.new(int(pr["seed"]))
		if pr["op"] != "ls":
			for p in sv.squad:
				p["lm"] = null
			Statistiche.sim_match_stats(sv, ctx, int(pr["goals"]))
		if pr["op"] != "sim":
			Statistiche.ls_match(sv, ctx, pr["team"], int(pr["g2"]))
		var d: Dictionary = pr["dopo"]
		for j in sv.squad.size():
			if not Riferimenti.conferma(sv.squad[j].get("car"), d["sq"][j], "car") or not Riferimenti.conferma(sv.squad[j].get("lm"), d["sq"][j], "lm"):
				male.append(q + "giocatore %d" % j)
				break
		if pr["op"] != "sim" and not Riferimenti.conferma(sv.d["rost"][pr["team"]], d, "rost"):
			male.append(q + "avversari")
	var fin: Dictionary = r["fin"]
	if not Riferimenti.conferma(Statistiche.ls_all(sv, "A"), fin, "before"):
		male.append("lsAll prima")
	Statistiche.ls_season_start(sv)
	if not Riferimenti.conferma(Statistiche.ls_all(sv, "A"), fin, "after") or Statistiche.ls_live(sv) != fin["live"] or not Riferimenti.conferma(sv.d["rost"], fin, "rost") or sv.d["lsOn"] != fin["lsOn"]:
		male.append("lsSeasonStart")
	sv.d["season"] = 3
	if Statistiche.ls_live(sv) != fin["live2"]:
		male.append("lsLive dopo il cambio di stagione")
	var punti: Array = []
	for j in 5:
		punti.append(Statistiche.season_score(sv.squad[j].get("car")))
	if not Riferimenti.conferma(punti, fin, "score"):
		male.append("seasonScore")
	ok("statistiche individuali identiche alla PWA su %d partite simulate" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 6)))
