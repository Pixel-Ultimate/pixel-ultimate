extends Collaudo
## Parita' P0 del mercato d'estate tra le squadre del computer con la PWA (31-mercato-ia.js): chi e' attivo, acquisti, scambi, svincolati, rivali che inseguono, notizia della Posta. Cinque estati di fila,
## ognuna dopo l'evoluzione del campionato; dalla terza la tua squadra si rafforza e dalla quarta domina (cosi' scattano le inseguitrici). Il giocatore straniero delle inseguitrici (mkAbroad) e' spento in
## entrambe le parti (arriva con M9). Riferimento: tests/riferimenti/carriera_mercato_ia.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _riep(sv: StatoCarriera) -> Dictionary:
	var o: Dictionary = {}
	for n in sv.d["rost"]:
		var ro: Array = sv.d["rost"][n]
		var st: int = 0
		var ag: int = 0
		var ta: int = 0
		for p in ro:
			for k in Overall.KEYS:
				st += int(p["s"][k])
			ag += int(p["age"])
			ta += int(p["tl"]) + int(p["tf"]) + int(p["tv"])
		o[n] = [ro.size(), st, ag, ta, "|".join(ro.map(func(p: Dictionary) -> String: return p["full"]))]
	return o


func test_mercato_ia() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_mercato_ia")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": base["season"], "round": 0, "anc": base["anc"], "cyc": base["cyc"], "fa": base["fa"], "cash": 100, "rep": 50,
			"dom": 0, "blasone": (base["anc"] as Dictionary).duplicate()})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "estate %d " % pr["i"]
		sv.d["season"] = e["season"]
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["dom"] = e["dom"]
		sv.d["riv"] = sv.d["mem"]["A"][1]
		ctx.cgk = {"key": "", "v": 1.0}
		if e["boost"] != 0:
			for p in sv.squad:
				for k in Overall.KEYS:
					p["s"][k] = mini(99, int(p["s"][k]) + int(e["boost"]))
		if not Riferimenti.conferma(Forza.squad_power(sv), e, "squadPow"):
			male.append(q + "potenza della tua squadra")
		ctx.rng = Rng.new(int(pr["sdE"]))
		CampionatoIA.evolve_league(sv, ctx)
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		ctx.rng = Rng.new(int(pr["sdM"]))
		var done: Array = MercatoIA.ai_market(sv, ctx)
		var rid: Array = done.map(func(m: Dictionary) -> Array: return [m["k"], m["o"]["full"], m["x"]["full"] if m.get("x") != null else null, m.get("a"), m["b"], m["fee"], m["ov"], m.get("fc"), m["g"]])
		if not Riferimenti.conferma(rid, pr, "rid"):
			male.append(q + "operazioni: %d invece di %d" % [rid.size(), pr["rid"].size()])
		MercatoIA.ai_market_news(sv, done)
		var riep: Dictionary = _riep(sv)
		for n in pr["riep"]:
			if not Riferimenti.conferma(riep.get(n), pr["riep"], n):
				male.append(q + "rosa di " + n)
				break
		var fa: Array = sv.d.get("fa", []).map(func(o: Dictionary) -> Array: return [o["full"], o["age"], o.get("faS"), o.get("faC")])
		if not Riferimenti.conferma(fa, pr, "fa") or not Riferimenti.conferma(sv.d["news"], pr, "news") or not Riferimenti.conferma(sv.d["alerts"], pr, "alerts") or not Riferimenti.conferma(sv.d.get("abroad", []), pr, "abroad"):
			male.append(q + "svincolati, notizie o avvisi")
	ok("mercato d'estate tra le squadre del computer identico alla PWA su %d estati" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
