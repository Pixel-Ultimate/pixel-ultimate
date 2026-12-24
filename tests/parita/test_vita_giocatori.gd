extends Collaudo
## Parita' P0 della vita dei giocatori con la PWA (09-vita-giocatori.js, 06-mercato-internazionali.js): punteggio di ritiro, annunci, permanenza, rientro da un infortunio serio, minutaggio e umore,
## offerte di altre squadre, cessioni, estate e ritiro vero con la Hall of Fame. Ogni prova segue la stessa sequenza di operazioni della PWA sulla stessa carriera.
## Riferimento: tests/riferimenti/carriera_vita.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _campi(p: Dictionary, ws: bool) -> Dictionary:
	var o: Dictionary = {"full": p["full"], "age": p["age"], "inj": int(p.get("inj", 0)), "abs": int(p.get("abs", 0)), "cond": p.get("cond"), "ret": int(p.get("ret", 0)), "retHold": int(p.get("retHold", 0)),
			"mood": int(p.get("mood", 0)), "idle": int(p.get("idle", 0)), "prom": int(p.get("prom", 0)), "rw": int(p.get("rw", 0)), "hang": float(p.get("hang", 0.0)), "raise": float(p.get("raise", 0.0)),
			"injBig": int(p.get("injBig", 0)), "injC": int(p.get("injC", 0)), "boom": int(p.get("boom", 0)), "nick": str(p.get("nick", "")), "ext": int(p.get("ext", 0)), "tl": p.get("tl"), "tf": p.get("tf"), "tv": p.get("tv"), "name": p.get("name")}
	if p.get("ra") != null:
		o["ra"] = p["ra"]
	if ws:
		o["s"] = p["s"]
	return o


func _stato(sv: StatoCarriera, ws: bool) -> Dictionary:
	var rost: Dictionary = {}
	for t in sv.d["rost"]:
		rost[t] = sv.d["rost"][t].size()
	return {"sq": sv.squad.map(func(p: Dictionary) -> Dictionary: return _campi(p, ws)), "news": sv.d["news"], "alerts": sv.d["alerts"], "former": sv.d.get("former", []), "hof": sv.d.get("hof", []),
			"offer": sv.d.get("offer"), "cash": sv.cash, "mor": sv.mor, "chem": sv.chem, "rep": sv.rep, "lineO": sv.d["lineO"], "lineD": sv.d["lineD"], "rost": rost}


## Confronta due stati e dice il primo campo diverso ("" se uguali). I campi opzionali (ra) mancanti nella PWA si ignorano.
func _diff(mio: Dictionary, rif: Dictionary) -> String:
	for k in rif:
		if k == "sq":
			if mio["sq"].size() != rif["sq"].size():
				return "rosa di %d invece di %d" % [mio["sq"].size(), rif["sq"].size()]
			for j in rif["sq"].size():
				for c in rif["sq"][j]:
					if not Riferimenti.conferma(mio["sq"][j].get(c), rif["sq"][j], c):
						return "giocatore %d (%s) %s: %s invece di %s" % [j, rif["sq"][j]["full"], c, str(mio["sq"][j].get(c)).left(300), str(rif["sq"][j][c]).left(300)]
		elif not Riferimenti.conferma(mio.get(k), rif, k):
			return "%s: %s invece di %s" % [k, str(mio.get(k)).left(160), str(rif[k]).left(160)]
	return ""


func test_vita_giocatori() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_vita")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 0, "former": [], "hof": []})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		var nomi: Array = sv.squad.map(func(p: Dictionary) -> String: return p["full"])
		var nomi_ref: Array = e["sq"].map(func(p: Dictionary) -> String: return p["full"])
		if nomi != nomi_ref:
			male.append(q + "rosa di partenza diversa")
			break
		for k in ["season", "round", "cash", "mor", "chem", "rep"]:
			sv.d[k] = e[k]
		sv.d["event"] = "camp"
		sv.d["done"] = false
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["offer"] = null
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			var x: Dictionary = e["sq"][j]
			for k in ["age", "ret", "retHold", "injC", "injBig", "inj", "cond", "mood", "idle", "prom", "rw", "ti", "dev", "trait", "car", "aw", "m", "abs", "hang", "raise", "ext", "tl", "tf", "tv"]:
				if x.get(k) != null:
					p[k] = x[k]
				else:
					p.erase(k)
			p.erase("ra")
			p["f"] = false
		var o: Dictionary = pr["out"]
		var sc: Array = sv.squad.map(func(p: Dictionary) -> float: return VitaGiocatori.ret_score(sv, p))
		var ai: Array = sv.squad.slice(0, 6).map(func(p: Dictionary) -> float: return VitaGiocatori.ai_ret_score(p, 70.0, true))
		var ain: Array = sv.squad.slice(0, 6).map(func(p: Dictionary) -> float: return VitaGiocatori.ai_ret_score(p, 70.0, false))
		var ra: Array = sv.squad.map(func(p: Dictionary) -> Variant: return p.get("ra"))
		if not Riferimenti.conferma(sc, o, "sc") or not Riferimenti.conferma(ai, o, "ai") or not Riferimenti.conferma(ain, o, "aiN") or not Riferimenti.conferma(ra, o, "ra"):
			male.append(q + "punteggi di ritiro")
		var n: int = 0
		for op in pr["ops"]:
			n += 1
			var w: String = q + "op %d %s " % [n, op["op"]]
			ctx.rng = Rng.new(int(op.get("seed", 0)))
			var ws: bool = false
			match op["op"]:
				"retireCheck":
					VitaGiocatori.retire_check(sv, ctx, op["when"])
				"persuade":
					sv.cash = int(op["cash0"])
					var res: Dictionary = VitaGiocatori.ret_persuade(sv, ctx, sv.squad[int(op["id"])])
					if not Riferimenti.conferma(res, op, "r"):
						male.append(w + "esito")
				"leagueRet":
					sv.cash = int(op["cash"])
					VitaGiocatori.league_ret_announce(sv, ctx)
					if not Riferimenti.conferma(sv.d["news"], op, "news"):
						male.append(w + "notizie")
					var cnt: Array = []
					for t in sv.d["rost"]:
						cnt.append([t, sv.d["rost"][t].filter(func(x: Dictionary) -> bool: return x.get("ret") != null and x["ret"] != 0 and x["ret"] != false).size()])
					if not Riferimenti.conferma(cnt, op, "n"):
						male.append(w + "annunci degli altri")
					continue
				"healed":
					ws = true
					var ph: Dictionary = sv.squad[int(op["id"])]
					ph["injBig"] = 1
					for k in ["vel", "sca", "agi", "sal"]:
						ph["s"][k] = 60
					VitaGiocatori.healed(sv, ctx, ph)
				"life":
					for j in sv.squad.size():
						sv.squad[j]["m"] = {"pts": op["m"][j]}
					if op["offerIn"] != null:
						sv.d["offer"] = (op["offerIn"] as Dictionary).duplicate(true)
					VitaGiocatori.life_after_match(sv, ctx)
				"offerAnswer":
					var msg: String = VitaGiocatori.offer_answer(sv, ctx, op["yes"])
					if msg == "":
						male.append(w)
				"summer":
					ws = true
					VitaGiocatori.summer_changes(sv, ctx, op["was"])
				"retireOwn":
					VitaGiocatori.retire_own(sv)
				"unhappy":
					var pu: Dictionary = sv.squad[RosaLinee.by_full(sv, str(op["full"]))]
					var u: String = VitaGiocatori.unhappy_answer(sv, pu, op["sell"])
					if u != op["r"]:
						male.append(w + "'%s' invece di '%s'" % [u, op["r"]])
				"sell":
					if VitaGiocatori.sell_player(sv, 2) != op["r"]:
						male.append(w + "esito")
			var d: String = _diff(_stato(sv, ws), op["st"])
			if d != "":
				male.append(w + d)
				break
		if not male.is_empty():
			break
	ok("vita dei giocatori identica alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
