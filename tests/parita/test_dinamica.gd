extends Collaudo
## Parita' P0 dei giocatori generati e della dinamica della carriera con la PWA (04-rosa-linee.js genPlayer, 11-carriera-dinamica.js): giocatori inventati, giovani del vivaio e dei provini, +1 ai giovani,
## premi di mantenimento delle strutture, sfida della dirigenza, dominio, imprevisti (sorteggio, testi, scelte, effetti), avvisi dopo la partita. Ogni prova segue la stessa sequenza della PWA.
## Riferimento: tests/riferimenti/carriera_dinamica.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _ps(x: Dictionary, ws: bool) -> Dictionary:
	var o: Dictionary = {"full": x["full"], "age": x["age"], "inj": int(x.get("inj", 0)), "abs": int(x.get("abs", 0)), "cond": x.get("cond"), "tl": x.get("tl"), "tf": x.get("tf"), "tv": x.get("tv"),
			"name": x.get("name"), "sk": x.get("sk"), "hang": float(x.get("hang", 0.0)), "raise": float(x.get("raise", 0.0))}
	if ws:
		o["s"] = x["s"]
		o["dev"] = x.get("dev")
		o["trait"] = x.get("trait")
		o["label"] = x.get("label")
		o["sur"] = x.get("sur")
	return o


func _stato(sv: StatoCarriera, ws: bool) -> Dictionary:
	return {"sq": sv.squad.map(func(p: Dictionary) -> Dictionary: return _ps(p, ws)), "news": sv.d["news"], "alerts": sv.d["alerts"], "cash": sv.cash, "mor": sv.mor, "chem": sv.chem, "rep": sv.rep,
			"lineO": sv.d["lineO"], "lineD": sv.d["lineD"], "evt": sv.d.get("evt"), "evtGap": sv.d.get("evtGap"), "evtLast": sv.d.get("evtLast"), "chal": sv.d.get("chal"), "dom": sv.d.get("dom"),
			"troph": sv.d.get("troph"), "tTeam": bool(sv.d.get("tTeam", false)), "facKeep": sv.d.get("facKeep"), "facDays": sv.d.get("facDays"), "facRnd": sv.d.get("facRnd"), "fisShield": sv.d.get("fisShield"),
			"tiredN": sv.d.get("tiredN"), "duo": sv.d.get("duo"), "goalsS": sv.d.get("goalsS")}


## Il primo campo diverso tra il mio stato e quello di riferimento ("" se uguali). Si guardano solo i campi del riferimento; null e mancante sono la stessa cosa.
func _diff(mio: Dictionary, rif: Dictionary) -> String:
	for k in rif:
		if k == "sq":
			if mio["sq"].size() != rif["sq"].size():
				return "rosa di %d invece di %d" % [mio["sq"].size(), rif["sq"].size()]
			for j in rif["sq"].size():
				for c in rif["sq"][j]:
					var rv: Variant = rif["sq"][j][c]
					var mv: Variant = mio["sq"][j].get(c)
					if c == "trait":
						rv = "" if rv == null else rv   # nella PWA nessun tratto e' null, qui e' il testo vuoto
						mv = "" if mv == null else mv
					if not Riferimenti.uguali(mv, rv):
						return "giocatore %d (%s) %s: %s invece di %s" % [j, rif["sq"][j]["full"], c, str(mv).left(200), str(rv).left(200)]
		elif not Riferimenti.conferma(mio.get(k), rif, k):
			return "%s: %s invece di %s" % [k, str(mio.get(k)).left(200), str(rif[k]).left(200)]
	return ""


func test_giocatori_generati() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_dinamica")
	var male: Array[String] = []
	for g in r["gen"]:
		var pot: float = -1.0 if g["pot"] == null else float(g["pot"])
		var o: Dictionary = GiocatoriGenerati.gen_player(float(g["lv"]), int(g["age"]), g["sd"], pot)
		var rif: Dictionary = g["o"]
		if rif.get("trait") == null:
			rif["trait"] = ""
		if not Riferimenti.uguali(o, rif):
			var dif: Array = []
			for k in rif:
				if not Riferimenti.conferma(o.get(k), rif, k):
					dif.append("%s: %s / %s" % [k, str(o.get(k)).left(40), str(rif[k]).left(40)])
			male.append("genPlayer %s (%s)" % [g["sd"], "; ".join(dif)])
	ok("giocatori inventati identici alla PWA su %d casi" % r["gen"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))


func test_dinamica() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_dinamica")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 0, "troph": {}, "duo": {}, "goalsS": 1})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var i: int = int(pr["i"])
		var q: String = "prova %d " % i
		for k in ["season", "round", "cash", "mor", "chem", "rep", "evtGap", "played", "res", "facRnd", "lineO", "lineD"]:
			sv.d[k] = e[k]
		sv.d["event"] = "camp"
		sv.d["done"] = false
		sv.d["sr"] = "A"
		sv.d["tab"] = Calendario.fresh_tab(sv.d["mem"]["A"])
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["evt"] = null
		if e["evtLast"] != null:
			sv.d["evtLast"] = e["evtLast"]
		else:
			sv.d.erase("evtLast")
		sv.d["tTeam"] = e["tTeam"]
		sv.d["diff"] = "easy"
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["staff"] = {}
		sv.d["market"] = []
		sv.d["len"] = 7
		sv.d["facDays"] = (e["facDays"] as Dictionary).duplicate(true)
		sv.d["facKeep"] = (e["facKeep"] as Dictionary).duplicate(true)
		if e["dom"] != null:
			sv.d["dom"] = e["dom"]
		else:
			sv.d.erase("dom")
		sv.d["troph"] = (e["troph"] as Dictionary).duplicate(true)
		ctx.cgk = {"key": "", "v": 1.0}
		ctx.eco_kc = {"key": "", "v": 1.0}
		if sv.squad.size() != e["sq"].size():
			male.append(q + "rosa di partenza diversa (%d invece di %d)" % [sv.squad.size(), e["sq"].size()])
			break
		for j in sv.squad.size():
			var p: Dictionary = sv.squad[j]
			var x: Dictionary = e["sq"][j]
			for k in ["age", "inj", "abs", "cond", "tl", "tf", "tv", "s", "dev", "trait", "label", "sur", "role", "r", "car", "m", "sk"]:
				p[k] = (x[k] as Dictionary).duplicate(true) if x[k] is Dictionary else x[k]
			p["ret"] = 0
			p["mood"] = 0
			p["idle"] = 0
			p["hang"] = 0.0
			p["raise"] = 0.0
			p["nick"] = ""
		var n: int = 0
		var roll_k: int = 0
		for op in pr["ops"]:
			n += 1
			var w: String = q + "op %d %s " % [n, op["op"]]
			ctx.rng = Rng.new(int(op.get("seed", 0)))
			var ws: bool = false
			match op["op"]:
				"boost":
					ws = true
					if GiocatoriGenerati.boost_young(sv, ctx, 23, 2) != op["r"]:
						male.append(w + "esito")
				"youth":
					var o: Variant = GiocatoriGenerati.youth_from_academy(sv, ctx, op["tag"], float(op["bonus"]))
					if (o["full"] if o != null else null) != op["full"] or (o["age"] if o != null else null) != op["age"]:
						male.append(w + "giocatore")
					var nuovo_rif: Variant = op["nuovo"]
					if nuovo_rif != null and nuovo_rif.get("trait") == null:
						nuovo_rif["trait"] = ""
					if o != null and not Riferimenti.uguali(_ps(o, true), nuovo_rif):
						male.append(w + "scheda del nuovo giocatore")
				"seasonStart":
					ws = true
					sv.d["news"] = []
					sv.d["alerts"] = []
					sv.d["alN"] = 0
					Dinamica.season_start_dyn(sv, ctx)
				"chalEval":
					sv.d["tab"] = Calendario.fresh_tab(sv.d["mem"]["A"])
					sv.d["tab"][sv.team]["l"] = op["tabl"]
					sv.d["tab"][sv.team]["pf"] = op["tabpf"]
					if sv.d.get("chal") is Dictionary:
						Dinamica.chal_eval(sv)
					if Dinamica.chal_txt(sv) != op["txt"]:
						male.append(w + "testo della sfida")
				"seasonEnd":
					sv.d["next"] = {"tit": i % 2 == 0}
					sv.d["news"] = []
					sv.d["alerts"] = []
					Dinamica.season_end_dyn(sv, int(op["rank"]))
				"domBoost":
					var mem: Dictionary = sv.d["mem"]
					var v: Array = [mem["A"][0], mem["B"][0]].map(func(x: String) -> float: return Dinamica.dom_boost(sv, x))
					if not Riferimenti.conferma(v, op, "v") or Dinamica.eu_plus(sv) != op["eu"]:
						male.append(w)
					continue
				"evt":
					sv.d["res"] = [{"su": 5, "so": 1}, {"su": 4, "so": 2}] if i % 2 == 1 else []
					sv.d["tTeam"] = i % 3 == 0
					var id: String = op["id"]
					if Dinamica.evt_ok(sv, id) != op["ok"]:
						male.append(w + id + " ok")
					ctx.rng = Rng.new(int(op["seedMk"]))
					var a: Variant = Dinamica.evt_mk(sv, ctx, id)
					if not Riferimenti.conferma(a, op, "a"):
						male.append(w + id + " dati")
						continue
					if a != null:
						var t: Array = Dinamica.evt_testo(sv, id, a)
						var opz: Array = Dinamica.evt_opzioni(sv, id, a).map(func(x: Dictionary) -> Array: return [x["t"], x["ok"]])
						if not Riferimenti.conferma(t, op, "t") or not Riferimenti.conferma(opz, op, "o"):
							male.append(w + id + " testi o scelte")
						for ap in op["applied"]:
							ctx.rng = Rng.new(int(ap["seed"]))
							sv.d["evt"] = {"id": id, "a": (a as Dictionary).duplicate(true)}
							var res: String = Dinamica.evt_answer(sv, ctx, int(ap["k"]))
							var d: String = _diff(_stato(sv, id == "stage"), ap["st"])
							if res != ap["r"] or d != "":
								male.append(w + "%s scelta %d: '%s' / %s" % [id, ap["k"], res, d])
							sv.d["evt"] = null
							sv.d["news"] = []
					continue
				"roll":
					sv.d["evt"] = null
					if roll_k % 3 == 0:
						sv.d["evtGap"] = 0
					roll_k += 1
					Dinamica.roll_event(sv, ctx, op["force"])
					if not Riferimenti.conferma(sv.d.get("evt"), op, "evt") or not Riferimenti.conferma(sv.d.get("evtGap"), op, "gap") or not Riferimenti.conferma(sv.d.get("evtLast"), op, "last"):
						male.append(w + "esito")
					continue
				"dynAfter":
					sv.d["evt"] = null
					sv.d["news"] = []
					sv.d["alerts"] = []
					sv.d["alN"] = 0
					for j in sv.squad.size():
						sv.squad[j]["cond"] = op["conds"][j]
					sv.d["tiredN"] = i % 3
					sv.d["facRnd"] = 3
					Dinamica.dyn_after_match(sv, ctx)
			if op.has("st"):
				var dd: String = _diff(_stato(sv, ws), op["st"])
				if dd != "":
					male.append(w + dd)
					break
		if not male.is_empty():
			break
	ok("dinamica della carriera identica alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))


## Il premio e le scuse stanno nella stessa tabella degli imprevisti (PWA: EVT.bonus, EVT['sc_'+k]): chi risponde da `Dinamica` deve avere i loro testi e i loro effetti, non quelli dell'ultimo imprevisto in elenco.
func test_imprevisti_degli_altri_moduli() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var sv: StatoCarriera = AvvioCarriera.inizia("BFD La Fotta Offence", ctx, {"coach": null})
	var p: Dictionary = sv.squad[0]
	p["lm"] = {"g": 3, "a": 1, "b": 1}
	var a: Dictionary = {"f": p["full"], "c": 9}
	var t: Array = Dinamica.evt_testo(sv, "bonus", a)
	ok("premio: titolo e testo", t == ["Partita straordinaria", "%s ha giocato una partita fuori dal comune (3 mete, 1 assist e 1 difesa). La società ha deciso di riconoscerglielo con un premio di 9 crediti." % Notizie.pname(p)], str(t))
	sv.cash = 100
	sv.mor = 50.0
	sv.chem = 40.0
	sv.rep = 30.0
	sv.d["evt"] = {"id": "bonus", "a": a}
	var res: String = Dinamica.evt_answer(sv, ctx, 0)
	ok("premio: paga i crediti, +2 morale, +0,5 affiatamento", res == "Premio pagato: −9 crediti, spogliatoio contento." and sv.cash == 91 and sv.mor == 52.0 and sv.chem == 40.5 and sv.rep == 30.0 and sv.d.get("evt") == null,
		"%s %s %s %s %s" % [res, sv.cash, sv.mor, sv.chem, sv.rep])
	var male: Array = []
	for k in Scuse.SCUSE:
		var id: String = "sc_" + k
		var scelte: Array = Dinamica.evt_opzioni(sv, id, a).map(func(x: Dictionary) -> String: return x["t"])
		if Dinamica.evt_testo(sv, id, a) != Scuse.testo(sv, k, a) or scelte != Scuse.opzioni(k):
			male.append(k + " testi")
		p.erase("hang")
		p.erase("raise")
		p["inj"] = 0
		sv.d["evt"] = {"id": id, "a": a}
		if Dinamica.evt_answer(sv, ctx, 0) == "" or not (p.has("hang") or p.has("raise") or int(p["inj"]) > 0) or sv.rep != 30.0:
			male.append(k + " effetto")
	ok("scuse: testi, scelte ed effetti del modulo delle scuse", male.is_empty(), "; ".join(male))
