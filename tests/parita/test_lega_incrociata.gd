extends Collaudo
## Parita' P0 delle offerte tra le leghe con la PWA (35-usa/05-lega-incrociata.js): offerte di lavoro, scambi di giocatori, scadenze, risposta a uno scambio e cambio di lega (nuova carriera
## con storico e traguardi che restano, rose invecchiate delle stagioni gia' giocate), da carriere in Italia, USA, USA Women, Francia, Germania Women e Belgio.
## Riferimento: tests/riferimenti/carriera_lega_incrociata.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


func _stato(sv: StatoCarriera) -> Dictionary:
	var rost: Dictionary = {}
	for n in sv.d["rost"]:
		rost[n] = "|".join((sv.d["rost"][n] as Array).map(func(o: Dictionary) -> String: return str(o["full"])))
	return {"team": sv.team, "lk": sv.d.get("lk"), "sr": sv.sr, "season": sv.season, "rep": sv.rep, "cash": sv.cash, "fans": sv.d.get("fans"), "played": sv.int0("played"), "jobLast": sv.d.get("jobLast", 0), "chem": sv.chem, "mor": sv.mor,
			"squad": sv.squad.map(func(p: Dictionary) -> Array: return [p["full"], p["age"], Overall.KEYS.reduce(func(a: int, k: String) -> int: return a + int(p["s"][k]), 0)]), "rost": rost,
			"news": sv.d["news"].slice(0, 3).map(func(x: Dictionary) -> String: return x["txt"]), "alerts": sv.d["alerts"].slice(0, 2).map(func(a: Dictionary) -> String: return a["txt"]),
			"hist": sv.d["hist"].size(), "troph": sv.d["troph"], "abroad": sv.d.get("abroad", []), "lineO": sv.d.get("lineO"), "lineD": sv.d.get("lineD"), "coach": sv.d.get("coach"), "diff": sv.d.get("diff"), "len": sv.d.get("len")}


func _caso(c: Dictionary) -> String:
	var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
	var sv: StatoCarriera = AvvioCarriera.inizia(c["nome"], ctx, {"coach": null})
	sv.d["diff"] = "med"
	sv.d["len"] = 7
	sv.d["season"] = 3
	sv.d["rep"] = 60
	sv.d["hist"] = [{"season": 2, "rank": 1, "obj": true}]
	sv.d["next"] = null
	var w: String = c["nome"] + ": "
	for o in c["offerte"]:
		sv.d["job"] = null
		sv.d["jobLast"] = 0
		ctx.rng = Rng.new(1000 + int(o["k"]))
		var na: int = sv.d["alerts"].size()
		LegaIncrociata.offer(sv, ctx)
		var alert: Variant = sv.d["alerts"][0]["txt"] if sv.d["alerts"].size() > na else null
		var d: String = Riferimenti.prima_differenza({"job": sv.d.get("job"), "alert": alert, "jobLast": sv.d.get("jobLast", 0)}, {"job": o["job"], "alert": o["alert"], "jobLast": o["jobLast"]})
		if d != "":
			return w + "offerta %d: %s" % [o["k"], d]
	for o in c["scambi"]:
		sv.d["trade"] = null
		sv.d["job"] = null
		ctx.rng = Rng.new(2000 + int(o["k"]))
		var na2: int = sv.d["alerts"].size()
		LegaIncrociata.trade(sv, ctx)
		var tr: Variant = sv.d.get("trade")
		var mio: Variant = {"club": tr["club"], "mine": tr["mine"], "theirs": tr["theirs"]["full"], "season": tr["season"], "round": tr["round"]} if tr is Dictionary else null
		var alert2: Variant = sv.d["alerts"][0]["txt"] if sv.d["alerts"].size() > na2 else null
		var d2: String = Riferimenti.prima_differenza({"trade": mio, "alert": alert2}, {"trade": o["trade"], "alert": o["alert"]})
		if d2 != "":
			return w + "scambio %d: %s" % [o["k"], d2]
	# scadenze: offerta vecchia di una giornata
	sv.d["job"] = {"club": "x", "lk": "IT", "season": sv.season, "round": 0}
	sv.d["trade"] = null
	sv.d["round"] = 1
	ctx.rng = Rng.new(3001)
	LegaIncrociata.tick(sv, ctx)
	var res: Array = []
	for a in sv.d["alerts"]:
		if a.get("res") != null:
			res.append(a["res"])
	var trc: Variant = sv.d["trade"]["club"] if sv.d.get("trade") is Dictionary else null
	var d3: String = Riferimenti.differenza({"job": sv.d.get("job"), "trade": trc, "res": res}, c, "tick")
	if d3 != "":
		return w + "scadenze: " + d3
	sv.d["round"] = 0
	var ref_t: Variant = null
	for o in c["scambi"]:
		if o["trade"] != null:
			ref_t = o
			break
	if ref_t != null:
		sv.d["job"] = null
		sv.d["trade"] = null
		ctx.rng = Rng.new(2000 + int(ref_t["k"]))
		LegaIncrociata.trade(sv, ctx)
		ctx.rng = Rng.new(4001)
		var r: Dictionary = LegaIncrociata.answer(sv, ctx, "trade", true)
		var d4: String = Riferimenti.differenza({"msg": r["msg"], "s": _stato(sv)}, c, "rispT")
		if d4 != "":
			return w + "risposta allo scambio: " + d4
	var ref_j: Variant = null
	for o in c["offerte"]:
		if o["job"] != null:
			ref_j = o
			break
	if ref_j != null:
		sv.d["job"] = null
		sv.d["trade"] = null
		sv.d["jobLast"] = 0
		ctx.rng = Rng.new(1000 + int(ref_j["k"]))
		LegaIncrociata.offer(sv, ctx)
		ctx.rng = Rng.new(4002)
		var r2: Dictionary = LegaIncrociata.answer(sv, ctx, "job", true)
		var d5: String = Riferimenti.differenza({"msg": r2["msg"], "s": _stato(r2["sv"])}, c, "rispJ")
		if d5 != "":
			return w + "cambio di lega: " + d5
		sv = r2["sv"]   # come nella PWA, da qui in poi si e' nella carriera nuova
	# esonero: i club da cui ripartire e la ripartenza dal primo
	sv.d["played"] = 7
	var off: Array = EconomiaPartita.fired_offers(sv)
	if off != c["esonero"]:
		return w + "club offerti dopo l'esonero: %s invece di %s" % [str(off), str(c["esonero"])]
	if not off.is_empty():
		sv.d["fired"] = {"team": sv.team, "s": sv.season, "r": 0, "offers": off}
		sv.d["job"] = null
		sv.d["trade"] = null
		ctx.rng = Rng.new(4003)
		var rf: Dictionary = EconomiaPartita.fired_accept(sv, ctx, off[0])
		var d6: String = Riferimenti.differenza({"msg": rf["msg"], "s": _stato(rf["sv"])}, c, "rispF")
		if d6 != "":
			return w + "ripartenza dopo l'esonero: " + d6
	return ""


func test_lega_incrociata() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_lega_incrociata")
	var male: Array[String] = []
	for c in r["casi"]:
		var d: String = _caso(c)
		if d != "":
			male.append(d)
	ok("offerte di lavoro, scambi e cambio di lega identici alla PWA (%d carriere in Italia, USA, Women e leghe europee)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
