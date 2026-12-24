extends Collaudo
## Parita' P0 di azioni sul giocatore (riposo, colloquio, soprannome, medaglie) e scuse con la PWA (21-azioni-giocatore.js, 34-scuse.js). Ogni prova segue la stessa sequenza della PWA.
## Riferimento: tests/riferimenti/carriera_azioni.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _snap(p: Dictionary) -> Dictionary:
	var d: Dictionary = {"inj": int(p.get("inj", 0)), "abs": p.get("abs"), "cond": p.get("cond"), "mood": p.get("mood"), "idle": p.get("idle"), "tk": p.get("tk"), "prom": p.get("prom"), "hang": p.get("hang"),
			"raise": p.get("raise"), "injNew": p.get("injNew"), "nick": p.get("nick"), "name": p.get("name")}
	return _pulisci(d)


## Un campo mancante nella PWA (undefined) non c'e' nel riferimento: si toglie anche da qui.
func _pulisci(d: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for k in d:
		if d[k] != null:
			o[k] = d[k]
	return o


func test_azioni() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_azioni")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 0})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		sv.d["season"] = 2
		sv.d["round"] = e["round"]
		sv.d["event"] = "camp"
		sv.d["done"] = false
		sv.d.erase("fired")
		sv.d["evt"] = null
		sv.d["cash"] = e["cash"]
		sv.d["mor"] = e["mor"]
		sv.d["sr"] = e["sr"]
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			var x: Dictionary = e["sq"][j]
			for k in ["inj", "abs", "cond", "mood", "idle", "prom", "hang", "raise", "f", "age"]:
				p[k] = x[k]
			if x.get("tk") != null:
				p["tk"] = x["tk"]
			else:
				p.erase("tk")
		for a in pr["azioni"]:
			ctx.rng = Rng.new(int(a["seed"]))
			var p2: Dictionary = sv.squad[int(a["id"])]
			var msg: String = AzioniGiocatore.rest_player(sv, p2) if a["op"] == "rest" else AzioniGiocatore.talk_player(sv, ctx, p2)
			if msg != a["msg"] or sv.cash != a["cash"] or not Riferimenti.conferma(sv.mor, a, "mor") or not Riferimenti.uguali(_snap(p2), _pulisci(a["p"])) or not Riferimenti.conferma(sv.d["lineO"], a, "lineO") or not Riferimenti.conferma(sv.d["lineD"], a, "lineD"):
				male.append(q + "%s su %d: cash %s/%s mor %s/%s p %s/%s" % [a["op"], a["id"], str(sv.cash), str(a["cash"]), str(sv.mor), str(a["mor"]), str(_snap(p2)), str(_pulisci(a["p"]))])
		AzioniGiocatore.talk_cool(sv)
		var tk: Array = sv.squad.map(func(p: Dictionary) -> Variant: return p.get("tk"))
		if not Riferimenti.conferma(tk, pr, "tk"):
			male.append(q + "talkCool")
		for k in pr["nicks"].size():
			var n: Dictionary = pr["nicks"][k]
			var pn: Dictionary = sv.squad[k]
			AzioniGiocatore.set_nick(sv, pn, n["t"])
			if pn.get("nick") != n["nick"] or pn.get("name") != n["name"] or AzioniGiocatore.nick_clean(n["t"]) != n["clean"]:
				male.append(q + "soprannome %d: '%s' / '%s'" % [k, str(pn.get("nick")), str(pn.get("name"))])
		for k in pr["medals"].size():
			var pm: Dictionary = sv.squad[k]
			pm["ti"] = k
			pm["aw"] = [{"s": 1, "k": "MVP del campionato"}, {"s": 2, "k": "Capocannoniere"}, {"s": 3, "k": "MVP del campionato"}].slice(0, k)
			if not Riferimenti.conferma(AzioniGiocatore.medals_of(pm), pr["medals"], k):
				male.append(q + "medaglie %d" % k)
		var sc: Dictionary = pr["scuse"]
		if not Riferimenti.conferma(Scuse.chance(sv), sc, "ch") or not Riferimenti.conferma(Scuse.tier_k(sv), sc, "tier"):
			male.append(q + "probabilita'")
		var k2: int = 0
		for ro in pr["rolls"]:
			sv.d["evt"] = null
			sv.d["mor"] = ro["mor"]
			for p3 in sv.squad:
				p3["hang"] = 0
			ctx.rng = Rng.new(int(ro["seed"]))
			Scuse.roll(sv, ctx, ro["force"])
			var evt: Variant = sv.d.get("evt")
			var okk: bool = Riferimenti.conferma(evt, ro, "evt") and Riferimenti.conferma(Scuse.chance(sv), ro, "ch")
			if okk and evt != null:
				var id: String = str(evt["id"]).substr(3)
				okk = Riferimenti.conferma([Scuse.testo(sv, id, evt["a"])], ro, "texts") and Riferimenti.conferma(Scuse.opzioni(id), ro, "opts")
			if not okk:
				male.append(q + "rollScusa %d" % k2)
			k2 += 1
		for ap in pr["applic"]:
			var j: int = (int(pr["i"]) + int(ap["oi"])) % sv.squad.size()
			var a2: Dictionary = {"f": sv.squad[j]["full"]}
			sv.d["mor"] = 50
			var res: String = Scuse.applica(sv, ap["id"], a2, int(ap["oi"]))
			var t: Array = Scuse.testo(sv, ap["id"], a2)
			if res != ap["r"] or not Riferimenti.uguali(_snap(sv.squad[j]), _pulisci(ap["p"])) or not Riferimenti.conferma(sv.mor, ap, "mor") or not Riferimenti.conferma(t, ap, "t"):
				male.append(q + "scusa %s/%d: '%s' invece di '%s'" % [ap["id"], ap["oi"], res, ap["r"]])
	ok("azioni sul giocatore e scuse identiche alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
