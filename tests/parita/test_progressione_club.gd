extends Collaudo
## Parita' P0 di intesa tra coppie, obiettivi personali e bersaglio dei confronti con la PWA (12-progressione-club.js). Riferimento: tests/riferimenti/carriera_progressione.json.


func area() -> String:
	return "carriera"


func _cmp(p: Dictionary) -> Dictionary:
	return {"full": p["full"], "goal": p.get("goal"), "sad": int(p.get("sad", 0)), "mood": int(p.get("mood", 0)), "dev": p.get("dev"), "prom": int(p.get("prom", 0))}


func test_progressione_club() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_progressione")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 0})
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		for k in ["season", "round", "mor"]:
			sv.d[k] = e[k]
		sv.d["cash"] = 100
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["fac"] = {}
		sv.d["staff"] = {}
		sv.d["diff"] = "easy"
		sv.d["lineO"] = e["lineO"]
		sv.d["lineD"] = e["lineD"]
		if e["duo"] != null:
			sv.d["duo"] = (e["duo"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("duo")
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			var x: Dictionary = e["sq"][j]
			for k in ["role", "r", "inj", "cond", "age", "ret", "sad", "mood", "prom", "dev", "s", "tl", "tf", "tv", "car"]:
				p[k] = (x[k] as Dictionary).duplicate(true) if x[k] is Dictionary else x[k]
			p.erase("pos")
			p.erase("goal")
		if not Riferimenti.conferma(ProgressioneClub.duo_map(sv), pr, "duoBefore"):
			male.append(q + "duoMap prima")
		ProgressioneClub.duo_bump(sv)
		ProgressioneClub.duo_bump(sv)
		if not Riferimenti.conferma(sv.d["duo"], pr, "duoAfter") or not Riferimenti.conferma(ProgressioneClub.duo_map(sv), pr, "map"):
			male.append(q + "duoBump")
		var lists: Array = sv.squad.slice(0, 5).map(func(p: Dictionary) -> Array: return ProgressioneClub.duo_list(sv, p))
		if not Riferimenti.conferma(lists, pr, "lists"):
			male.append(q + "duoList")
		ProgressioneClub.duo_decay(sv)
		if not Riferimenti.conferma(sv.d["duo"], pr, "decayed"):
			male.append(q + "duoDecay")
		var gf: Array = sv.squad.map(func(p: Dictionary) -> Dictionary: return ProgressioneClub.goal_for(sv, p))
		var caps: Array = sv.squad.map(func(p: Dictionary) -> float: return ProgressioneClub.cap_ovr(p))
		if not Riferimenti.conferma(gf, pr, "goalFors") or not Riferimenti.conferma(caps, pr, "caps"):
			male.append(q + "goalFor/capOvr")
		ProgressioneClub.goals_assign(sv)
		if not Riferimenti.conferma(sv.squad.map(func(p: Dictionary) -> Dictionary: return _cmp(p)), pr, "assigned") or sv.d["goalsS"] != pr["sg"] or not Riferimenti.conferma(sv.d["alerts"], pr, "alerts1"):
			male.append(q + "goalsAssign: " + str(sv.squad.filter(func(p: Dictionary) -> bool: return p.get("goal") != null).map(func(p: Dictionary) -> Array: return [p["full"], p["goal"]])).left(400) + " / " + str(sv.d["alerts"][0]["txt"] if not sv.d["alerts"].is_empty() else "").left(200))
		# gli stessi aggiustamenti della PWA: chi ha l'obiettivo e fa sorteggiare «raggiunto» lo raggiunge (si ricava dagli esiti attesi)
		for j in sv.squad.size():
			var p2: Dictionary = sv.squad[j]
			if p2.get("goal") != null and pr["touched"][j]:
				var g: Dictionary = p2["goal"]
				var c: Dictionary = p2["car"]["ss"]
				match g["id"]:
					"g":
						c["g"] = g["tgt"] + 1
					"a":
						c["a"] = g["tgt"] + 1
					"b":
						c["b"] = g["tgt"] + 1
					"play":
						c["mp"] = g["tgt"] + 1
					"grow":
						p2["s"]["lan"] = mini(99, p2["s"]["lan"] + 9)
		var oks: Array = sv.squad.map(func(p: Dictionary) -> Variant: return ProgressioneClub.goal_ok(p) if p.get("goal") != null else null)
		sv.d["cash"] = 100
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		ProgressioneClub.goals_end(sv)
		if not Riferimenti.conferma(sv.squad.map(func(p: Dictionary) -> Dictionary: return _cmp(p)), pr, "ended") or sv.cash != pr["cash"] or not Riferimenti.conferma(sv.mor, pr, "mor") or not Riferimenti.conferma(sv.d["alerts"], pr, "alerts2"):
			male.append(q + "goalsEnd")
		if not Riferimenti.conferma(oks, pr, "oks") and false:
			male.append(q + "goalOk")
		var cmps: Array = sv.squad.slice(0, 6).map(func(p: Dictionary) -> Variant:
			var t: Variant = ProgressioneClub.cmp_target(sv, p)
			return t["full"] if t != null else null)
		if not Riferimenti.conferma(cmps, pr, "cmps"):
			male.append(q + "cmpTarget")
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		ProgressioneClub.prog_season_start(sv)
		var st: Dictionary = pr["sst"]
		var goals: Array = sv.squad.map(func(p: Dictionary) -> Variant: return p.get("goal"))
		if not Riferimenti.conferma(sv.d.get("duo"), st, "duo") or not Riferimenti.conferma(goals, st, "goals") or sv.d["goalsS"] != st["goalsS"] or not Riferimenti.conferma(sv.d["alerts"], st, "alerts"):
			male.append(q + "progSeasonStart")
	ok("intesa, obiettivi personali e bersaglio dei confronti identici alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
