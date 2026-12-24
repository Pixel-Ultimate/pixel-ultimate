extends Collaudo
## Parita' P0 di una stagione intera con la PWA: tutte le partite di campionato una per una (tabella, soldi, fatica, infortuni, umore, tifosi, altre serie, statistiche), i playoff, la fine della stagione
## (promozioni, premi, sponsor, premi individuali, traguardi) e la stagione nuova (ritiri, preparazione estiva, crescita, evoluzione del campionato, mercato del computer, sfida, obiettivi), poi altre sei partite.
## Mercato del giocatore, EUCF, giocatori internazionali e salvataggio sono spenti in entrambe le parti. Riferimento: tests/riferimenti/carriera_stagione.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


## Da come la PWA salva un giocatore (squadData) al giocatore in gioco (setSquad): nomi dei campi e valori predefiniti.
func _scheda(o: Dictionary) -> Dictionary:
	var p: Dictionary = o.duplicate(true)
	p["name"] = o.get("n")
	p["role"] = o.get("r")
	p["nick"] = o.get("nk", "")
	p["ext"] = o.get("ex", 0)
	p["hist"] = o.get("hi", [])
	p["m"] = {"pts": 0}
	RosaLinee.normalizza_scheda(p)
	p["m"] = {"pts": 0}
	return p


func _riep(sv: StatoCarriera) -> Dictionary:
	var o: Dictionary = {}
	for n in sv.d["rost"]:
		var ro: Array = sv.d["rost"][n]
		var st: int = 0
		var ag: int = 0
		for p in ro:
			for k in Overall.KEYS:
				st += int(p["s"][k])
			ag += int(p["age"])
		o[n] = [ro.size(), st, ag]
	return o


func _summ(sv: StatoCarriera) -> Dictionary:
	var tab: Dictionary = {}
	for n in sv.d["tab"]:
		tab[n] = [sv.d["tab"][n]["pts"], sv.d["tab"][n]["pf"], sv.d["tab"][n]["pa"]]
	var po: Variant = sv.d.get("po")
	var nxt: Variant = sv.d.get("next")
	var hist: Array = sv.d.get("hist", [])
	var sp: Variant = sv.d.get("sp")
	var obj: Variant = sv.d.get("obj")
	return {"season": sv.season, "round": sv.round, "event": sv.event, "done": bool(sv.d.get("done", false)), "cash": sv.cash, "mor": sv.mor, "chem": sv.chem, "rep": sv.rep, "fans": sv.d.get("fans"),
			"played": sv.int0("played"), "sgp": sv.int0("sgp"), "tab": tab, "res": sv.d["res"].size(),
			"po": {"on": bool(po.get("on", false)), "round": po["round"], "opp": po["opp"], "kind": po["kind"]} if po is Dictionary else null,
			"news": sv.d["news"].slice(0, 3).map(func(x: Dictionary) -> String: return x["txt"]), "nAlerts": sv.d["alerts"].size(), "alerts": sv.d["alerts"].slice(0, 2).map(func(a: Dictionary) -> String: return a["txt"]),
			"sq": sv.squad.map(func(p: Dictionary) -> Array: return [int(p.get("inj", 0)), int(Js.arrotonda(float(p["cond"]))), p["age"], int(p.get("mood", 0)), int(p.get("idle", 0))]),
			"next": {"rank": nxt["rank"], "short": nxt["short"], "tit": bool(nxt.get("tit", false)), "qual": bool(nxt.get("qual", false)), "prize": nxt.get("prize"), "objOk": bool(nxt.get("objOk", false)), "sr": nxt["sr"], "promoP": nxt.get("promoP", 0)} if nxt is Dictionary else null,
			"hist0": {"season": hist[0]["season"], "rank": hist[0]["rank"], "mvp": hist[0]["mvp"]} if not hist.is_empty() else null,
			"evt": sv.d["evt"]["id"] if sv.d.get("evt") is Dictionary else null, "sp": {"k": sp.get("k"), "fix": sp.get("fix")} if sp is Dictionary else null,
			"obj": {"tgt": obj["tgt"], "reward": obj["reward"], "txt": obj["txt"]} if obj is Dictionary else null, "riv": sv.d.get("riv"), "staff": sv.d.get("staff"), "fired": bool(sv.d.get("fired", false))}


func test_stagione_intera() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_stagione")
	var dump: Dictionary = (r["dump"] as Dictionary).duplicate(true)
	var squad: Array = dump["squad"].map(func(o: Dictionary) -> Dictionary: return _scheda(o))
	dump.erase("squad")
	var sv: StatoCarriera = StatoCarriera.da_dizionario(dump)
	sv.d["squad"] = squad
	sv.d["blasone"] = (sv.d["anc"] as Dictionary).duplicate()
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	ctx.eu_campo = func(_sv: StatoCarriera, _lk: String, _top: Array, _quarta: Variant) -> Array: return []
	var male: Array[String] = []
	for passo in r["passi"]:
		var w: String = "passo %s " % str(passo.get("n", passo["op"]))
		match passo["op"]:
			"risultato":
				var pre: Dictionary = passo["pre"]
				for j in sv.squad.size():
					sv.squad[j]["m"] = {"pts": pre["m"][j]}
					sv.squad[j]["injNew"] = pre["injNew"][j]
					sv.squad[j]["inj"] = pre["inj"][j]
				var m: Variant = GiroStagione.next_match(sv)
				if (m["name"] if m != null else null) != passo["prima"]:
					male.append(w + "avversaria")
					break
				ctx.rng = Rng.new(int(passo["seed"]))
				var msg: String = GiroStagione.record_result(sv, ctx, pre["win"], int(pre["su"]), int(pre["so"]))
				if msg != passo["msg"]:
					male.append(w + "messaggio: '%s' invece di '%s'" % [msg, passo["msg"]])
				var d: String = Riferimenti.differenza(_summ(sv), passo, "s")
				if d != "":
					male.append(w + d)
					break
			"fine":
				var d2: String = Riferimenti.differenza(_riep(sv), passo, "riep")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d.get("alb"), passo, "alb", [], "/alb")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d["hist"][0], passo, "hist0", [], "/hist0")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d.get("troph"), passo, "troph", [], "/troph")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d["next"]["mem"], passo, "mem", [], "/next.mem")
				if d2 != "":
					male.append(w + "fine stagione " + d2)
					break
			"nuova":
				ctx.rng = Rng.new(int(passo["seed"]))
				var ok_n: bool = GiroStagione.new_season(sv, ctx)
				if ok_n != passo["ok"]:
					male.append(w + "newSeason ha risposto %s" % str(ok_n))
					break
				var d3: String = Riferimenti.differenza(_summ(sv), passo, "s")
				if d3 == "":
					d3 = Riferimenti.differenza(_riep(sv), passo, "riep", [], "/riep")
				if d3 == "":
					d3 = Riferimenti.differenza(sv.d["mem"], passo, "mem", [], "/mem")
				if d3 == "":
					d3 = Riferimenti.differenza(sv.d["anc"], passo, "anc", [], "/anc")
				if d3 == "":
					d3 = Riferimenti.differenza(sv.d.get("chal"), passo, "chal", [], "/chal")
				if d3 == "":
					for j in passo["sq"].size():
						var x: Dictionary = passo["sq"][j]
						var p: Dictionary = sv.squad[j]
						if p["full"] != x["full"] or p["age"] != x["age"] or not Riferimenti.conferma(p["s"], x, "s") or p["tl"] != x["tl"] or int(p.get("sk", 0)) != int(x["sk"]):
							d3 = "giocatore %d (%s)" % [j, x["full"]]
							break
				if d3 != "":
					male.append(w + "stagione nuova " + d3)
					break
	ok("una stagione intera, la stagione nuova e altre sei partite identiche alla PWA", male.is_empty(), "; ".join(male.slice(0, 5)))
