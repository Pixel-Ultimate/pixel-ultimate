extends Collaudo
## Parita' P0 delle leghe europee con la PWA (37-leghe/): la stagione intera di una carriera in ogni formato (Belgio, Francia, Germania, Regno Unito, Italia Women, Regno Unito, Belgio,
## Francia e Germania Women): gironi, fasi finali (c4, b6, c8, k4, rr, cross), «Lower pool» con seme proprio, promozioni e retrocessioni, fine stagione, stagione nuova e altre cinque partite.
## Il mercato del giocatore e l'EUCF sono spenti in entrambe le parti. Riferimenti: tests/riferimenti/carriera_stagione_lega_{nord,dach,women}.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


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


## La composizione delle competizioni (solo gironi o solo club), come la salva la PWA.
func _comp(T: Variant, chiave: String) -> Dictionary:
	var o: Dictionary = {}
	for t in T:
		o[t] = (T[t] as Array).map(func(c: Dictionary) -> Dictionary: return {"id": c["id"], chiave: c[chiave]})
	return o


func _summ(sv: StatoCarriera) -> Dictionary:
	var tab: Dictionary = {}
	for n in sv.d["tab"]:
		tab[n] = [sv.d["tab"][n]["pts"], sv.d["tab"][n]["pf"], sv.d["tab"][n]["pa"]]
	var po: Variant = sv.d.get("po")
	var nxt: Variant = sv.d.get("next")
	var hist: Array = sv.d.get("hist", [])
	var sp: Variant = sv.d.get("sp")
	var L: Dictionary = sv.d["ln"]
	var lg: Dictionary = {}
	for c in sv.d.get("lg", {}):
		lg[c] = sv.d["lg"][c]["round"]
	return {"season": sv.season, "round": sv.round, "event": sv.event, "done": bool(sv.d.get("done", false)), "cash": sv.cash, "mor": sv.mor, "chem": sv.chem, "rep": sv.rep, "fans": sv.d.get("fans"),
			"played": sv.int0("played"), "sgp": sv.int0("sgp"), "tab": tab, "res": sv.d["res"].size(),
			"po": {"on": bool(po.get("on", false)), "round": po["round"], "opp": po["opp"], "kind": po["kind"], "li": po.get("li"), "k": po.get("k")} if po is Dictionary else null,
			"news": sv.d["news"].slice(0, 3).map(func(x: Dictionary) -> String: return x["txt"]), "nAlerts": sv.d["alerts"].size(), "alerts": sv.d["alerts"].slice(0, 2).map(func(a: Dictionary) -> String: return a["txt"]),
			"sq": sv.squad.map(func(p: Dictionary) -> Array: return [int(p.get("inj", 0)), int(Js.arrotonda(float(p["cond"]))), p["age"], int(p.get("mood", 0)), int(p.get("idle", 0))]),
			"next": {"rank": nxt["rank"], "short": nxt["short"], "tit": bool(nxt.get("tit", false)), "prize": nxt.get("prize"), "objOk": bool(nxt.get("objOk", false)), "sr": nxt["sr"], "qual": bool(nxt.get("qual", false)), "ln": nxt.get("ln")} if nxt is Dictionary else null,
			"hist0": {"season": hist[0]["season"], "rank": hist[0]["rank"], "ln": hist[0].get("ln")} if not hist.is_empty() else null,
			"evt": sv.d["evt"]["id"] if sv.d.get("evt") is Dictionary else null, "sp": {"k": sp.get("k"), "fix": sp.get("fix")} if sp is Dictionary else null,
			"obj": sv.d.get("obj"), "riv": sv.d.get("riv"), "sr": sv.sr,
			"ln": {"ph": L["ph"], "tier": L["tier"], "ci": L["ci"], "pi": L["pi"], "stage": L.get("stage"), "rd": L["F"]["rd"] if L.get("F") != null else null, "rounds": L["F"]["rounds"] if L.get("F") != null else null},
			"lg": lg}


func _gioca_caso(nome: String, c: Dictionary, con_eucf: bool = false) -> String:
	var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
	if con_eucf:
		Eucf.collega(ctx)   # il campo dell'EUCF e il blocco della nuova stagione
	else:
		ctx.eu_campo = func(_sv: StatoCarriera, _lk: String, _top: Array, _quarta: Variant) -> Array: return []
	var sv: StatoCarriera = CarrieraLega.start_career(c["nome"], ctx, {"coach": null})
	sv.d["diff"] = "med"
	sv.d["len"] = 7
	for passo in c["passi"]:
		var w: String = "%s: passo %s " % [nome, str(passo.get("n", passo["op"]))]
		match passo["op"]:
			"risultato":
				var pre: Dictionary = passo["pre"]
				for j in sv.squad.size():
					sv.squad[j]["m"] = {"pts": pre["m"][j]}
					sv.squad[j]["injNew"] = pre["injNew"][j]
					sv.squad[j]["inj"] = pre["inj"][j]
				var m: Variant = GiroStagione.next_match(sv)
				if (m["name"] if m != null else null) != passo["prima"] or (m["label"] if m != null else null) != passo["label"]:
					return w + "avversaria o etichetta: %s invece di %s" % [str(m["name"] if m != null else null) + " / " + str(m["label"] if m != null else null), str(passo["prima"]) + " / " + str(passo["label"])]
				var mm: Dictionary = EconomiaPartita.match_money(sv, ctx, pre["win"], m)
				for k in ["v", "gate", "rent", "spon", "wb", "trv", "wage", "up", "stf", "net"]:
					if mm[k] != passo["mm"][k]:
						return w + "conto della partita: %s = %s invece di %s" % [k, str(mm[k]), str(passo["mm"][k])]
				ctx.rng = Rng.new(int(passo["seed"]))
				var msg: String = GiroStagione.record_result(sv, ctx, pre["win"], int(pre["su"]), int(pre["so"]))
				if msg != passo["msg"]:
					return w + "messaggio: '%s' invece di '%s'" % [msg, passo["msg"]]
				var lm: Dictionary = sv.d["lastMoney"]
				for k in ["v", "gate", "rent", "spon", "wb", "trv", "wage", "up", "stf", "net"]:
					if lm[k] != passo["lm"][k]:
						return w + "conto registrato: %s = %s invece di %s" % [k, str(lm[k]), str(passo["lm"][k])]
				var d: String = Riferimenti.differenza(_summ(sv), passo, "s")
				if d != "":
					return w + d
			"eu":
				var nx: Variant = sv.d.get("next")
				var d7: String = Riferimenti.prima_differenza({"qual": bool(nx.get("qual", false)), "euQ": nx.get("euQ"), "pend": Eucf.eu_before_new_season(sv)}, {"qual": passo["qual"], "euQ": passo["euQ"], "pend": passo["pend"]}, [], "/qualificazione")
				if d7 != "":
					return w + d7
			"eu_apri":
				var apre: bool = Eucf.open_season_europe(sv, ctx)
				var d8: String = Riferimenti.prima_differenza({"apre": apre, "event": sv.event, "eu": sv.d["eu"]}, {"apre": passo["apre"], "event": passo["event"], "eu": passo["eu"]}, [], "/eu-apri")
				if d8 != "":
					return w + d8
			"fine":
				var d2: String = Riferimenti.differenza(_comp(sv.d["ln"]["T"], "pools"), passo, "T0", [], "/T0")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d.get("lnAlb"), passo, "lnAlb", [], "/lnAlb")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d["hist"][0], passo, "hist0", [], "/hist0")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d.get("troph"), passo, "troph", [], "/troph")
				if d2 == "":
					d2 = Riferimenti.differenza(_comp(sv.d["ln"]["nT"], "clubs"), passo, "nT", [], "/nT")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d["ln"]["nTier"], passo, "nTier", [], "/nTier")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d["ln"].get("ord"), passo, "ord", [], "/ord")
				if d2 == "":
					d2 = Riferimenti.differenza(sv.d.get("lastRk"), passo, "lastRk", [], "/lastRk")
				if d2 != "":
					return w + "fine stagione " + d2
			"nuova":
				ctx.rng = Rng.new(int(passo["seed"]))
				var ok_n: bool = GiroStagione.new_season(sv, ctx)
				if ok_n != passo["ok"]:
					return w + "newSeason ha risposto %s" % str(ok_n)
				var d3: String = Riferimenti.differenza(_riep(sv), passo, "riep", [], "/riep")
				if d3 == "":
					for j in passo["sq"].size():
						var x: Dictionary = passo["sq"][j]
						var p: Dictionary = sv.squad[j]
						if p["full"] != x["full"] or p["age"] != x["age"] or not Riferimenti.conferma(p["s"], x, "s") or p["tl"] != x["tl"] or int(p.get("sk", 0)) != int(x["sk"]):
							d3 = "giocatore %d (%s) /sq: %s | %s" % [j, x["full"], str(p["s"]), str(x["s"])]
							break
				if d3 == "":
					d3 = Riferimenti.differenza(_summ(sv), passo, "s")
				if d3 == "":
					d3 = Riferimenti.differenza(sv.d["mem"], passo, "mem", [], "/mem")
				if d3 == "":
					d3 = Riferimenti.differenza(sv.d.get("obj"), passo, "obj", [], "/obj")
				if d3 == "":
					d3 = Riferimenti.differenza(sv.d.get("sp"), passo, "sp", [], "/sp")
				if d3 == "":
					d3 = Riferimenti.differenza(_comp(sv.d["ln"]["T"], "pools"), passo, "T1", [], "/T1")
				if d3 != "":
					return w + "stagione nuova " + d3
	return ""


func _prova(file: String, titolo: String, con_eucf: bool = false) -> void:
	var r: Dictionary = Riferimenti.carica(file)
	var male: Array[String] = []
	for c in r["casi"]:
		var d: String = _gioca_caso(str(c["nome"]), c, con_eucf)
		if d != "":
			male.append(d)
	ok("%s identiche alla PWA (%d carriere: gironi, fasi finali, fine stagione, promozioni, stagione nuova)" % [titolo, r["casi"].size()], male.is_empty(), "; ".join(male.slice(0, 4)))


func test_leghe_belgio_francia() -> void:
	_prova("carriera_stagione_lega_nord", "stagioni di Belgio e Francia")


func test_leghe_germania_regno_unito() -> void:
	_prova("carriera_stagione_lega_dach", "stagioni di Germania e Regno Unito")


func test_leghe_women() -> void:
	_prova("carriera_stagione_lega_women", "stagioni dei campionati Women (Italia, Regno Unito, Belgio, Francia, Germania)")


func test_leghe_con_eucf() -> void:
	_prova("carriera_stagione_lega_eucf", "stagioni con le prime in Europa (qualificazione, EUCF intero, stagione nuova) in Francia, Regno Unito, Italia Women e Germania Women", true)
