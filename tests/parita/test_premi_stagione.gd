extends Collaudo
## Parita' P0 dei premi di fine stagione con la PWA (07-obiettivi-statistiche-premi.js): statistiche di tutto il campionato (vere o ricostruite dai risultati), premi individuali, allenatore dell'anno,
## squadra ideale, premi ai tuoi, record, bacheca e storia delle stagioni. Riferimento: tests/riferimenti/carriera_premi.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_premi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_premi")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 15})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		for k in ["season", "len", "tab", "next"]:
			sv.d[k] = (e[k] as Dictionary).duplicate(true) if e[k] is Dictionary else e[k]
		sv.d["round"] = 15
		sv.d["done"] = true
		sv.d["diff"] = "easy"
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["rep"] = 50
		sv.d["cash"] = 100
		sv.d["rec"] = (e["rec"] as Dictionary).duplicate(true)
		sv.d["troph"] = (e["troph"] as Dictionary).duplicate(true)
		sv.d["hist"] = (e["hist"] as Array).duplicate(true)
		if e["expOrd"] != null:
			sv.d["expOrd"] = e["expOrd"]
		else:
			sv.d.erase("expOrd")
		if e["lsOn"] != null:
			sv.d["lsOn"] = e["lsOn"]
		else:
			sv.d.erase("lsOn")
		if e["obj"] != null:
			sv.d["obj"] = e["obj"]
		else:
			sv.d.erase("obj")
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			var x: Dictionary = e["sq"][j]
			p["age"] = x["age"]
			p["role"] = x["role"]
			p["r"] = x["role"]
			p["aw"] = []
			p["ti"] = 0
			if x["car"] != null:
				p["car"] = (x["car"] as Dictionary).duplicate(true)
			else:
				p.erase("car")
		for n in e["rostSs"]:
			for j in sv.d["rost"][n].size():
				var ss: Variant = e["rostSs"][n][j]
				if ss != null:
					sv.d["rost"][n][j]["ss"] = (ss as Dictionary).duplicate(true)
				else:
					sv.d["rost"][n][j].erase("ss")
		var mem: Dictionary = sv.d["mem"]
		var order: Variant = {"A": (mem["A"] as Array).duplicate(), "B": (mem["B"] as Array).duplicate(), "C": (mem["C"] as Array).duplicate()} if pr["i"] % 2 == 1 else null
		var stats: Array = PremiStagione.series_stats(sv, "A")
		if not Riferimenti.conferma(stats, pr, "stats"):
			male.append(q + "seriesStats: %d giocatori invece di %d" % [stats.size(), pr["stats"].size()])
		PremiStagione.season_awards(sv, ctx, int(pr["rank"]), order)
		if not Riferimenti.conferma(sv.d["hist"], pr, "hist"):
			var h0: Dictionary = sv.d["hist"][0]
			var r0: Dictionary = pr["hist"][0]
			var dd: Array = []
			for k in r0:
				if not Riferimenti.conferma(h0.get(k), r0, k):
					dd.append("%s: %s / %s" % [k, str(h0.get(k)).left(120), str(r0[k]).left(120)])
			male.append(q + "storia: " + "; ".join(dd))
		if not Riferimenti.conferma(sv.d["rec"], pr, "rec") or not Riferimenti.conferma(sv.d["troph"], pr, "troph") or not Riferimenti.conferma(sv.d["news"], pr, "news") or not Riferimenti.conferma(sv.rep, pr, "rep") or sv.cash != pr["cash"]:
			male.append(q + "record, bacheca, notizie, reputazione o crediti")
		for j in sv.squad.size():
			if not Riferimenti.conferma(sv.squad[j].get("aw", []), pr["sq"][j], "aw") or int(sv.squad[j].get("ti", 0)) != pr["sq"][j]["ti"]:
				male.append(q + "premi del giocatore %d" % j)
				break
	ok("premi di fine stagione identici alla PWA su %d stagioni" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
