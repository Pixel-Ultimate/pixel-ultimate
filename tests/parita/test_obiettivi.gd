extends Collaudo
## Parita' P0 degli obiettivi e degli sponsor con la PWA (07-obiettivi-statistiche-premi.js, 27-obiettivi-sponsor.js, 26-economia-partita.js): posizione attesa, tre traguardi, obiettivo della dirigenza,
## obiettivo raggiunto, tre contratti di sponsor, scelta, contratto di default, subentro e testi. Serie A, B e C. Riferimento: tests/riferimenti/carriera_obiettivi.json.


func area() -> String:
	return "carriera"


func test_obiettivi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_obiettivi")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 1, "round": 0})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		sv.d["sr"] = e["sr"]
		sv.d["team"] = e["team"]
		sv.d["season"] = e["season"]
		sv.d["rep"] = e["rep"]
		sv.d["cash"] = 100
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d.erase("sp")
		sv.d.erase("obj")
		var nomi: Array = sv.d["mem"][e["sr"]]
		sv.d["sched"] = Calendario.round_robin(nomi.size())
		sv.d["tab"] = Calendario.fresh_tab(nomi)
		sv.d["round"] = 0
		sv.d["done"] = false
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["diff"] = "easy"
		sv.d["fans"] = 50
		if e["eu"] != null:
			sv.d["eu"] = (e["eu"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("eu")
		if e["euUnlocked"] != null:
			sv.d["euUnlocked"] = e["euUnlocked"]
		else:
			sv.d.erase("euUnlocked")
		if e["lastRk"] != null:
			sv.d["lastRk"] = (e["lastRk"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("lastRk")
		ctx.eco_kc = {"key": "", "v": 1.0}
		ctx.cgk = {"key": "", "v": 1.0}
		var c: Dictionary = Obiettivi.obj_ctx(sv)
		var n: int = c["n"]
		if Obiettivi.obj_exp(sv, c["names"], c["cat"], c["pow"]) != pr["exp"]:
			male.append(q + "objExp")
		for t in pr["targets"]:
			if not Riferimenti.conferma(Obiettivi.obj_targets(int(t["e"]), n, c["safe"]), t, "t"):
				male.append(q + "objTargets %d" % t["e"])
		var cx: Dictionary = pr["ctx"]
		var low: Array = [1, n - 2, n - 1, n].map(func(t: int) -> String: return c["low"].call(t))
		if n != cx["n"] or c["up"] != cx["up"] or c["safe"] != cx["safe"] or c["title"] != cx["title"] or c["upTxt"] != cx["upTxt"] or c["eu"] != cx["eu"] or low != cx["low"]:
			male.append(q + "objCtx")
		for f in pr["fors"]:
			if not Riferimenti.conferma(Obiettivi.obj_for(sv, ctx, f["k"], int(f["e"])), f, "o"):
				male.append(q + "objFor %s %d" % [f["k"], f["e"]])
		for l in pr["last"]:
			if Obiettivi.obj_last(sv, int(l["e"]), n) != l["v"]:
				male.append(q + "objLast %d" % l["e"])
		Obiettivi.set_objective(sv, ctx)
		if not Riferimenti.conferma(sv.d["obj"], pr, "obj") or not Riferimenti.conferma(sv.d["sp"], pr, "sp"):
			male.append(q + "setObjective")
		for m in pr["mets"]:
			if Obiettivi.obj_met(sv, int(m["rank"]), m["x"]) != m["v"]:
				male.append(q + "objMet %s" % str(m))
		var off: Array = sv.d["sp"]["off"]
		var bonus: Array = off.map(func(d: Dictionary) -> String: return Sponsor.sp_bonus_txt(d["obj"]))
		var rank: Array = [[1, 16], [15, 16], [14, 16], [7, 16]].map(func(x: Array) -> String: return Sponsor.sp_rank_txt(x[0], x[1]))
		var lc: Array = ["Primo posto", "Éclat", ""].map(func(x: String) -> String: return Sponsor.lc1(x))
		if not Riferimenti.conferma(bonus, pr["txt"], "bonus") or not Riferimenti.conferma(rank, pr["txt"], "rank") or not Riferimenti.conferma(lc, pr["txt"], "lc"):
			male.append(q + "testi")
		var pay: Array = [[true, false], [true, true], [false, true], [false, false]].map(func(x: Array) -> int: return Sponsor.sp_payout(sv, x[0], x[1]))
		if not Riferimenti.conferma(pay, pr, "pay"):
			male.append(q + "spPayout")
		var choose: String = Sponsor.sp_choose(sv, pr["i"] % 3)
		var af: Dictionary = pr["after"]
		if choose != af["choose"] or not Riferimenti.conferma(sv.d["sp"], af, "sp") or not Riferimenti.conferma(sv.d["obj"], af, "obj") or not Riferimenti.conferma(sv.d["news"], af, "news"):
			male.append(q + "spChoose")
		var pay2: Array = [[true, false], [true, true], [false, true], [false, false]].map(func(x: Array) -> int: return Sponsor.sp_payout(sv, x[0], x[1]))
		if not Riferimenti.conferma(pay2, pr, "pay2"):
			male.append(q + "dopo la scelta")
		sv.d.erase("sp")
		Sponsor.sp_default(sv, ctx)
		if not Riferimenti.conferma(sv.d["sp"], pr, "def"):
			male.append(q + "spDefault")
		var ob: Dictionary = (sv.d["obj"] as Dictionary).duplicate(true)
		ob["rel"] = 1
		ob["tgt"] = n - 2
		ob["exp"] = n - 3
		sv.d["obj"] = ob
		sv.d.erase("sp")
		Sponsor.sp_offer(sv, ctx)
		if not Riferimenti.conferma(sv.d["sp"], pr, "rel"):
			male.append(q + "subentro")
		if not Riferimenti.conferma(Sponsor.sp_base(sv, ctx), pr, "spBase") or absf(EconomiaPartita.eco_k(sv, ctx) - float(pr["ecoK"])) > 1e-12:   # pow di V8 e di Godot possono differire sull'ultima cifra
			male.append(q + "spBase/ecoK")
	ok("obiettivi e sponsor identici alla PWA su %d carriere (Serie A, B, C)" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 6)))
