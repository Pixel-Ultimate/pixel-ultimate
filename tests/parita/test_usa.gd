extends Collaudo
## Parita' P0 del campionato USA con la PWA (35-usa/): l'inizio di una carriera (rose di tutti i club, Conference, ranking, obiettivo, sponsor) maschile e Women, e la stagione intera partita per partita
## (giornate di Conference, interregionali, ranking, Play-in, Nationals, fine stagione) con la tua squadra che vince o perde.
## Riferimenti: tests/riferimenti/carriera_avvio_usa.json e carriera_stagione_usa.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


func test_avvio_usa() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_avvio_usa")
	var male: Array[String] = []
	for c in r["casi"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var sv: StatoCarriera = CarrieraUsa.start_career(c["nome"], ctx, {"coach": null})
		var d: String = ConfrontoCarriera.differenza(sv, c["dump"])
		if d != "":
			male.append("%s: %s" % [c["nome"], d])
	ok("inizio carriera USA identico alla PWA (%d club, maschili e Women)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))


func _summ(sv: StatoCarriera) -> Dictionary:
	var tab: Dictionary = {}
	for n in sv.d["tab"]:
		tab[n] = [sv.d["tab"][n]["pts"], sv.d["tab"][n]["pf"], sv.d["tab"][n]["pa"]]
	var po: Variant = sv.d.get("po")
	var nxt: Variant = sv.d.get("next")
	var hist: Array = sv.d.get("hist", [])
	var sp: Variant = sv.d.get("sp")
	var U: Dictionary = sv.d["us"]
	var lg: Dictionary = {}
	for c in sv.d.get("lg", {}):
		lg[c] = sv.d["lg"][c]["round"]
	return {"season": sv.season, "round": sv.round, "event": sv.event, "done": bool(sv.d.get("done", false)), "cash": sv.cash, "mor": sv.mor, "chem": sv.chem, "rep": sv.rep, "fans": sv.d.get("fans"),
			"played": sv.int0("played"), "sgp": sv.int0("sgp"), "tab": tab, "res": sv.d["res"].size(),
			"po": {"on": bool(po.get("on", false)), "round": po["round"], "opp": po["opp"], "kind": po["kind"]} if po is Dictionary else null,
			"news": sv.d["news"].slice(0, 3).map(func(x: Dictionary) -> String: return x["txt"]), "nAlerts": sv.d["alerts"].size(), "alerts": sv.d["alerts"].slice(0, 2).map(func(a: Dictionary) -> String: return a["txt"]),
			"sq": sv.squad.map(func(p: Dictionary) -> Array: return [int(p.get("inj", 0)), int(Js.arrotonda(float(p["cond"]))), p["age"], int(p.get("mood", 0)), int(p.get("idle", 0))]),
			"next": {"rank": nxt["rank"], "short": nxt["short"], "tit": bool(nxt.get("tit", false)), "prize": nxt.get("prize"), "objOk": bool(nxt.get("objOk", false)), "sr": nxt["sr"], "us": nxt.get("us")} if nxt is Dictionary else null,
			"hist0": {"season": hist[0]["season"], "rank": hist[0]["rank"], "us": hist[0].get("us")} if not hist.is_empty() else null,
			"evt": sv.d["evt"]["id"] if sv.d.get("evt") is Dictionary else null, "sp": {"k": sp.get("k"), "fix": sp.get("fix")} if sp is Dictionary else null,
			"obj": sv.d.get("obj"), "riv": sv.d.get("riv"),
			"us": {"ph": U["ph"], "ci": U.get("ci"), "xn": U.get("xn"), "stage": U.get("stage"), "lp": U.get("lp"), "bids": U["bids"] if U.get("bids") != null else StagioneUsa.bids(sv), "rd": U["nat"]["rd"] if U.get("nat") != null else null, "pr": U["pr"]},
			"lg": lg}


## I punteggi Elo (`pr`, `pr0`) si confrontano a 6 decimali: Math.pow di V8 non e' uguale al bit tra una versione e l'altra del browser (Chromium recente usa la pow del sistema,
## il porting segue quella portabile di fdlibm, uguale su ogni telefono). La differenza e' di un'unita' dell'ultima cifra (~2e-13): non sposta classifiche ne' risultati.
func _elo_arrotondato(v: Variant) -> Variant:
	if v is Dictionary:
		var o: Dictionary = {}
		for k in v:
			if (k == "pr" or k == "pr0") and v[k] is Dictionary:
				var q: Dictionary = {}
				for n in v[k]:
					q[n] = Js.arrotonda(float(v[k][n]) * 1.0e6) / 1.0e6
				o[k] = q
			else:
				o[k] = _elo_arrotondato(v[k])
		return o
	if v is Array:
		return v.map(func(x: Variant) -> Variant: return _elo_arrotondato(x))
	return v


func test_stagione_usa() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_stagione_usa")
	var male: Array[String] = []
	for c in r["casi"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var sv: StatoCarriera = CarrieraUsa.start_career(c["nome"], ctx, {"coach": null})
		sv.d["diff"] = "med"
		sv.d["len"] = 7
		var q: String = "%s: " % c["nome"]
		var d: String = ""
		for passo in c["passi"]:
			var w: String = "passo %s " % str(passo.get("n", passo["op"]))
			match passo["op"]:
				"risultato":
					var pre: Dictionary = passo["pre"]
					for j in sv.squad.size():
						sv.squad[j]["m"] = {"pts": pre["m"][j]}
						sv.squad[j]["injNew"] = pre["injNew"][j]
						sv.squad[j]["inj"] = pre["inj"][j]
					var m: Variant = GiroStagione.next_match(sv)
					if (m["name"] if m != null else null) != passo["prima"] or (m["label"] if m != null else null) != passo["label"]:
						d = w + "avversaria o etichetta: %s invece di %s" % [str(m["name"] if m != null else null) + " / " + str(m["label"] if m != null else null), str(passo["prima"]) + " / " + str(passo["label"])]
						break
					ctx.rng = Rng.new(int(passo["seed"]))
					var msg: String = GiroStagione.record_result(sv, ctx, pre["win"], int(pre["su"]), int(pre["so"]))
					if msg != passo["msg"]:
						d = w + "messaggio: '%s' invece di '%s'" % [msg, passo["msg"]]
						break
					d = Riferimenti.prima_differenza(_elo_arrotondato(_summ(sv)), _elo_arrotondato(passo["s"]))
					if d != "":
						d = w + d
						break
				"fine":
					d = Riferimenti.differenza(sv.d.get("usAlb"), passo, "usAlb", [], "/usAlb")
					if d == "":
						d = Riferimenti.differenza(sv.d["hist"][0], passo, "hist0", [], "/hist0")
					if d == "":
						d = Riferimenti.differenza(sv.d.get("troph"), passo, "troph", [], "/troph")
					if d == "":
						var us: Dictionary = (sv.d["us"] as Dictionary).duplicate()
						us["xp"] = null
						d = Riferimenti.prima_differenza(_elo_arrotondato(us), _elo_arrotondato(passo["us"]), [], "/us")
					if d == "":
						d = Riferimenti.differenza(sv.d.get("lastRk"), passo, "lastRk", [], "/lastRk")
					if d != "":
						d = w + "fine stagione " + d
						break
				"nuova":
					ctx.rng = Rng.new(int(passo["seed"]))
					var ok_n: bool = GiroStagione.new_season(sv, ctx)
					if ok_n != passo["ok"]:
						d = w + "newSeason ha risposto %s" % str(ok_n)
						break
					d = Riferimenti.differenza(_riep(sv), passo, "riep", [], "/riep")
					if d == "":
						d = Riferimenti.prima_differenza(_elo_arrotondato(_summ(sv)), _elo_arrotondato(passo["s"]))
					if d == "":
						d = Riferimenti.differenza(sv.d["mem"], passo, "mem", [], "/mem")
					if d == "":
						d = Riferimenti.differenza(sv.d.get("obj"), passo, "obj", [], "/obj")
					if d == "":
						d = Riferimenti.differenza(sv.d.get("sp"), passo, "sp", [], "/sp")
					if d != "":
						d = w + "stagione nuova " + d
						break
		if d != "":
			male.append(q + d)
	ok("stagioni USA intere identiche alla PWA (%d carriere: stagione regolare, Play-in, Nationals, fine, stagione nuova)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))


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
