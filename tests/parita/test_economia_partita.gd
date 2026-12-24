extends Collaudo
## Parita' P0 dell'economia di una partita con la PWA (26-economia-partita.js, 19-presentazioni.js): dove si gioca, spettatori, premio vittoria, conto della giornata, registro, conti in rosso,
## premio per una partita straordinaria e presentazione delle partite che contano. Ogni prova segue la stessa sequenza della PWA sulla stessa carriera.
## Riferimento: tests/riferimenti/carriera_economia_partita.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _sv(base: Dictionary) -> StatoCarriera:
	return StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "tab": Calendario.fresh_tab(base["mem"]["A"]), "season": 1, "round": 0})


func test_economia_partita() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_economia_partita")
	var sv: StatoCarriera = _sv(r["base"])
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		for k in ["season", "round", "played", "sgp", "event", "po", "riv", "res", "fans", "rep", "diff", "cash", "mor", "chem"]:
			sv.d[k] = e[k]
		sv.d["done"] = false
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["staff"] = (e["staff"] as Dictionary).duplicate(true)
		sv.d["stp"] = {}
		sv.d["sp"] = (e["sp"] as Dictionary).duplicate(true)
		if e["eu"] != null:
			sv.d["eu"] = (e["eu"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("eu")
		for c in ["fin", "news", "alerts", "story"]:
			sv.d[c] = []
		sv.d["alN"] = 0
		ctx.eco_kc = {"key": "", "v": 1.0}
		var opp: String = pr["opp"]
		var m: Dictionary = {"name": opp, "roster": sv.d["rost"][opp]}
		var o: Dictionary = pr["out"]
		var conf: Array = [["ecoK", EconomiaPartita.eco_k(sv, ctx)], ["venueOf", EconomiaPartita.venue_of(sv)], ["phaseImp", EconomiaPartita.phase_imp(sv)], ["stadCap", EconomiaPartita.stad_cap(sv, ctx)],
				["stadRentYear", EconomiaPartita.stad_rent_year(sv)], ["tix", EconomiaPartita.tix_price(sv, ctx)], ["oppPow", EconomiaPartita.opp_pow_of(sv, opp)],
				["interest", EconomiaPartita.interest_of(sv, ctx, m)], ["att", EconomiaPartita.attendance(sv, ctx, m)], ["dem", EconomiaPartita.demand_exp(sv, ctx, opp)], ["demNull", EconomiaPartita.demand_exp(sv, ctx, "")],
				["trv", EconomiaPartita.travel_cost(sv, ctx)], ["regGames", Stagione.regular_games(sv)], ["stakes", Presentazioni.match_stakes(sv, m)]]
		for c in conf:
			if not Riferimenti.conferma(c[1], o, c[0]):
				male.append("%s%s: %s invece di %s" % [q, c[0], str(c[1]).left(80), str(o[c[0]]).left(80)])
		var rent: Array = [0, 1, 5, 14, 15, 16].map(func(g: int) -> int: return EconomiaPartita.stadium_rent(sv, g, 15))
		var va: Array = [0, 1, 2, 3, 10].map(func(x: int) -> String: return EconomiaPartita.venue_alt(sv, x))
		var wb: Array = ["H", "A", "N"].map(func(v: String) -> Dictionary: return EconomiaPartita.win_bonus(sv, ctx, m, v))
		var money: Array = [EconomiaPartita.match_money(sv, ctx, true, m), EconomiaPartita.match_money(sv, ctx, false, m)]
		if not Riferimenti.conferma(rent, o, "rent") or not Riferimenti.conferma(va, o, "venueAlt") or not Riferimenti.conferma(wb, o, "wb") or not Riferimenti.conferma(money, o, "money"):
			male.append(q + "affitti/trasferte/premi/conti")
		var mm: Dictionary = EconomiaPartita.match_money(sv, ctx, pr["i"] % 2 == 0, m)
		EconomiaPartita.ledger_add(sv, mm)
		if not Riferimenti.conferma(sv.d["fin"], pr, "fin"):
			male.append(q + "registro")
		if pr["i"] % 5 == 0:
			sv.d.erase("red")
		else:
			sv.d["red"] = {"n": pr["i"] % 4, "w": pr["i"] % 3}
		var k: int = 0
		for c in pr["reds"]:
			sv.cash = int(c["cash"])
			EconomiaPartita.red_update(sv, int(c["net"]))
			var esonero: Variant = sv.d.get("fired")   # i club offerti dopo l'esonero (firedOffers) si provano in test_lega_incrociata: qui la PWA li ha spenti
			if esonero is Dictionary:
				esonero = (esonero as Dictionary).duplicate()
				esonero["offers"] = []
			if not Riferimenti.conferma(sv.d.get("red"), c, "red") or not Riferimenti.conferma(esonero, c, "fired") or not Riferimenti.conferma(EconomiaPartita.red_pen(sv), c, "pen") or sv.d["alerts"].size() != c["alerts"]:
				male.append("%srosso %d" % [q, k])
			k += 1
		if not Riferimenti.conferma(sv.d["alerts"], pr, "redA") or not Riferimenti.conferma(sv.d["news"], pr, "redN"):
			male.append(q + "avvisi del rosso")
		var b: Dictionary = pr["bonus"]
		sv.cash = 100
		sv.d.erase("fired")
		sv.d["evt"] = null
		sv.d["done"] = false
		sv.d["event"] = "camp"
		sv.d["bonusGap"] = pr["i"] % 8
		for j in sv.squad.size():
			sv.squad[j]["lm"] = b["lms"][j]
		sv.d["len"] = [0, 7, 11, 15][pr["i"] % 4]
		ctx.rng = Rng.new(int(b["seed"]))
		EconomiaPartita.bonus_roll(sv, ctx)
		if not Riferimenti.conferma(sv.d["evt"], b, "evt") or sv.d.get("bonusGap") != b["gap"] or not Riferimenti.conferma(sv.d.get("evtGap"), b, "evtGap"):
			male.append(q + "bonusRoll")
		var af: Dictionary = pr["after"]
		sv.d["evt"] = null
		sv.d["red"] = {"n": 0, "w": 0}
		sv.cash = 20
		sv.d["fin"] = []
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["bonusGap"] = 0
		sv.d.erase("lastMoney")
		sv.d["played"] = pr["i"] % 9
		ctx.rng = Rng.new(int(af["seed"]))
		EconomiaPartita.econ_after_match(sv, ctx, mm)
		if not Riferimenti.conferma(sv.d["lastMoney"], af, "lastMoney") or not Riferimenti.conferma(sv.d["fin"], af, "fin") or not Riferimenti.conferma(sv.d["red"], af, "red") or not Riferimenti.conferma(sv.d.get("evt"), af, "evt"):
			male.append(q + "econAfterMatch")
	ok("economia della partita identica alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 6)))
