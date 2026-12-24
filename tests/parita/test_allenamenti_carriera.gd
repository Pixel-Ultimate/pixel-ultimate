extends Collaudo
## Parita' P0 degli allenamenti di carriera con la PWA: intensita', anteprima, sedute (Recupero, crescita, infortuni), scelte del programma automatico e programma eseguito con il seme.
## Ogni prova segue la stessa sequenza della PWA sulla stessa carriera. Riferimento: tests/riferimenti/carriera_allenamenti.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_allenamenti() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_allenamenti")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "seed": base["seed"], "sr": "A"})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var i: int = int(pr["i"])
		var e: Dictionary = pr["ent"]
		for k in ["season", "played", "diff", "tTeam", "chem", "mor"]:
			sv.d[k] = e[k]
		sv.d["round"] = 0
		sv.d["done"] = false
		sv.d["event"] = "camp"
		if e.get("tInt") != null:
			sv.d["tInt"] = e["tInt"]
		else:
			sv.d.erase("tInt")
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["staff"] = (e["staff"] as Dictionary).duplicate(true)
		sv.d["stp"] = (e["stp"] as Dictionary).duplicate(true)
		if e["prog"] != null:
			sv.d["prog"] = (e["prog"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("prog")
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			p["cond"] = e["cond"][j]
			p["inj"] = e["inj"][j]
			p["tr"] = e["tr"][j]
			p["pri"] = e["pri"][j]
		ctx.cgk = {"key": "", "v": 1.0}
		var q: String = "prova %d " % i
		var o: Dictionary = pr["out"]
		var ok_list: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0)
		if not Riferimenti.conferma(AllenamentiCarriera.tr_int(sv)["g"], o, "tInt") or AllenamentiCarriera.train_open(sv) != o["open"] or AllenamentiCarriera.train_wait(sv) != o["wait"]:
			male.append(q + "intensita'/sessione")
		for j in AllenamentiCarriera.TR_OPTS.size():
			var c: Dictionary = AllenamentiCarriera.TR_OPTS[j]
			var f: Array = [AllenamentiCarriera.train_forecast(sv, ctx, sv.squad, c, false), AllenamentiCarriera.train_forecast(sv, ctx, ok_list, c, true)]
			if not Riferimenti.conferma(f, o["forecast"], j):
				male.append(q + "anteprima " + c["id"])
		if AllenamentiCarriera.prog_team_pick(sv, ctx)["id"] != o["teamPick"]:
			male.append(q + "progTeamPick")
		for chiave in [["single", 3], ["single5", 5]]:
			var sg: Array = AllenamentiCarriera.prog_single_pick(sv, ctx, chiave[1]).map(func(x: Array) -> Array: return [x[0], x[1]["id"]])
			if not Riferimenti.conferma(sg, o, chiave[0]):
				male.append(q + chiave[0])
		ctx.rng = Rng.new(4000 + i)
		for a in pr["apply"]:
			var p2: Dictionary = sv.squad[int(a["id"])]
			var res: Dictionary = AllenamentiCarriera.train_apply(sv, ctx, p2, AllenamentiCarriera._opt(a["c"]), a["single"])
			var mio: Array = [res.get("gain"), res.get("rest"), res.get("heal"), res.get("hurt"), res.get("spec"), res.get("changes"), p2["cond"], int(p2.get("inj", 0))]
			var ref: Array = [a.get("gain"), a.get("rest"), a.get("heal"), a.get("hurt"), a.get("spec"), a.get("changes"), a["cond"], a["inj"]]
			if not Riferimenti.uguali(mio, ref):
				male.append(q + "trainApply %s su %d: %s invece di %s" % [a["c"], a["id"], str(mio).left(120), str(ref).left(120)])
		ctx.rng = Rng.new(int(pr["seedAuto"]))
		var txt: String = AllenamentiCarriera.auto_train(sv, ctx)
		var au: Dictionary = pr["auto"]
		if (au["txt"] == null and txt != "") or (au["txt"] != null and txt != au["txt"]):
			male.append(q + "autoTrain testo: '%s' invece di '%s'" % [txt, str(au["txt"])])
		for j in sv.squad.size():
			var p3: Dictionary = sv.squad[j]
			var st: Dictionary = au["after"][j]
			if not Riferimenti.conferma(p3["s"], st, "s") or not Riferimenti.conferma(p3["cond"], st, "cond") or int(p3.get("inj", 0)) != st["inj"] or bool(p3.get("tr", false)) != st["tr"]:
				male.append(q + "stato giocatore %d dopo autoTrain" % j)
				break
		if not Riferimenti.conferma(sv.chem, au, "chem") or not Riferimenti.conferma(sv.mor, au, "mor") or bool(sv.d.get("tTeam", false)) != au["tTeam"] or not Riferimenti.conferma(sv.d["alerts"], au, "alerts") or not Riferimenti.conferma(sv.d["news"], au, "news"):
			male.append(q + "stato dopo autoTrain")
		if not Riferimenti.conferma(sv.d["lineO"], au, "lineO") or not Riferimenti.conferma(sv.d["lineD"], au, "lineD"):
			male.append(q + "linee dopo autoTrain")
	ok("allenamenti di carriera identici alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
