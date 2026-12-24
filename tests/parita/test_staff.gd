extends Collaudo
## Parita' P0 dello staff con la PWA (12-progressione-club.js, 25-staff-persone.js): effetti su allenamenti e infortuni, indirizzi di sviluppo, stipendi a giornata, candidati e assunzioni con il seme,
## rinnovi, addii, nuova stagione e avvio. Ogni prova segue la stessa sequenza di operazioni della PWA sulla stessa carriera. Riferimento: tests/riferimenti/carriera_staff.json.


func area() -> String:
	return "carriera"


func _sv(base: Dictionary) -> StatoCarriera:
	return StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A"})


func test_staff() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_staff")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = _sv(base)
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var i: int = int(pr["i"])
		var e: Dictionary = pr["ent"]
		sv.d["season"] = e["season"]
		sv.d["round"] = e["round"]
		sv.d["sgp"] = e["sgp"]
		sv.d["done"] = e["done"]
		sv.d["po"] = e["po"]
		sv.d["event"] = e["event"]
		sv.d["tInt"] = e["tInt"]
		sv.d["mor"] = e["mor"]
		sv.d["cash"] = e["cash"]
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["played"] = e["played"]
		sv.d["staff"] = (e["staff"] as Dictionary).duplicate(true)
		sv.d["stp"] = (e["stp"] as Dictionary).duplicate(true)
		if e.get("staffLegacy") != null:
			sv.d["staffLegacy"] = (e["staffLegacy"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("staffLegacy")
		sv.d["cand"] = {}
		sv.d["candN"] = (e["candN"] as Dictionary).duplicate(true)
		ctx.cgk = {"key": "", "v": 1.0}
		var sp: Dictionary = sv.squad[i % sv.squad.size()]
		if i % 3 == 0:
			sp["spec"] = "huck"
		else:
			sp.erase("spec")
		sp["s"]["lan"] = 30 + i * 2
		var o: Dictionary = pr["out"]
		var q: String = "prova %d " % i
		var ck: Array = [["trCostK", Staff.tr_cost_k(sv)], ["physRecovery", Staff.phys_recovery(sv)], ["injK", Staff.staff_injury_k(sv)], ["regGames", Stagione.regular_games(sv)], ["regPhase", Stagione.regular_phase(sv)],
				["wage", Staff.wage(sv)], ["seasonWage", Staff.season_wage(sv)], ["mood", Staff.mood_key(sv)]]
		for c in ck:
			if not Riferimenti.conferma(c[1], o, c[0]):
				male.append(q + c[0] + ": " + str(c[1]) + " invece di " + str(o[c[0]]))
		var stop: Array = [1, 2, 3, 4, 5, 6, 8].map(func(d: int) -> int: return Staff.injury_stop(sv, d))
		if not Riferimenti.conferma(stop, o, "stop"):
			male.append(q + "injuryStop")
		for j in 6:
			var p: Dictionary = sv.squad[j]
			p["age"] = r["giocatori"][j]["age"]
			var tm: Array = [Staff.train_mul(sv, ctx, p, false), Staff.train_mul(sv, ctx, p, true)]
			if not Riferimenti.conferma(tm, o["tm"], j):
				male.append(q + "trainMul %d" % j)
			if Staff.spec_cost(p) != o["specCost"][j]:
				male.append(q + "specCost %d" % j)
		var rem: Array = []
		for k in ["fit", "fis", "ana"]:
			rem.append([Staff.remaining(sv, k), Staff.remaining(sv, k, 3), Staff.remaining(sv, k, 0)])
		if not Riferimenti.conferma(rem, o, "rem"):
			male.append(q + "staffRemaining")
		var hire: Array = []
		for l in [1, 2, 3]:
			hire.append(["fit", "fis", "ana"].map(func(k: String) -> int: return Staff.hire_cost(sv, k, l)))
		if not Riferimenti.conferma(hire, o, "hire"):
			male.append(q + "staffHireCost")
		for k in ["fit", "fis", "ana"]:
			if not Riferimenti.conferma(Staff.cands(sv, k), pr["cands"], k):
				male.append(q + "candidati " + k)
		var sq: Dictionary = sv.squad[(i + 3) % sv.squad.size()]
		var msg: String = Staff.set_spec(sv, sq, pr["spec"]["id"])
		if msg != pr["spec"]["msg"] or not Riferimenti.conferma(sq.get("spec"), pr["spec"], "dopo"):
			male.append(q + "setSpec: " + msg)
		var idx: int = 0
		for a in pr["azioni"]:
			idx += 1
			var w: String = q + "azione %d %s" % [idx, a["op"]]
			match a["op"]:
				"hire":
					var t: String = Staff.hire(sv, a["k"], int(a["idx"]))
					if t != a["r"] or sv.cash != a["cash"] or not Riferimenti.conferma(sv.d["staff"], a, "staff") or not Riferimenti.conferma(sv.d["stp"], a, "stp") or (sv.d["cand"] as Dictionary).keys() != a["cand"]:
						male.append(w + " (" + t + ")")
				"renew":
					var b: bool = Staff.renew(sv, a["k"])
					if b != a["r"] or sv.cash != a["cash"] or not Riferimenti.conferma(sv.d["candN"], a, "candN") or (sv.d["cand"] as Dictionary).keys() != a["cand"]:
						male.append(w)
				"leave":
					var b2: bool = Staff.leave(sv, a["k"])
					if b2 != a["r"] or not Riferimenti.conferma(sv.d["staff"], a, "staff") or not Riferimenti.conferma(sv.d["stp"], a, "stp"):
						male.append(w)
				"year":
					sv.d["cand"] = {"x": 1}
					Staff.year(sv)
					if not Riferimenti.conferma(sv.d["stp"], a, "stp") or not Riferimenti.conferma(sv.d["cand"], a, "cand") or sv.d.has("staffLegacy"):
						male.append(w)
		if not Riferimenti.conferma(sv.d["news"].slice(0, 3), pr["spec"], "news"):
			male.append(q + "notizie")
		sv.d["staff"] = {"fit": 2, "ana": 1}
		sv.d["stp"] = {"fit": {"n": "X", "tr": "rec", "a": 40}}
		sv.d["cand"] = null
		sv.d["candN"] = null
		Staff.init(sv)
		var ini: Dictionary = pr["init"]
		if not Riferimenti.conferma(sv.d["stp"], ini, "stp") or not Riferimenti.conferma(sv.d["cand"], ini, "cand") or not Riferimenti.conferma(sv.d["candN"], ini, "candN"):
			male.append(q + "staffInit")
	ok("staff, allenamenti, infortuni, stipendi, candidati e assunzioni identici alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 6)))
