extends Collaudo
## Parita' P0 delle serie parallele, delle storie, della rivalita' e dei playoff con la PWA (13-campionati.js, 22-playoff.js, simPower): calendari e tabelle delle altre serie giornata per giornata,
## giro di boa, storie di fine stagione, rivalita' e derby, zone playoff e tabelloni simulati con il seme. Le operazioni seguono la stessa sequenza della PWA sulla stessa carriera.
## Riferimento: tests/riferimenti/carriera_campionato.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _azzera(sv: StatoCarriera) -> void:
	sv.d["story"] = []
	sv.d["news"] = []
	sv.d["alerts"] = []
	sv.d["alN"] = 0


func test_campionato() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_campionato")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "round": 0, "season": 1})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	var n: int = 0
	for op in r["ops"]:
		n += 1
		var q: String = "op %d %s " % [n, op["op"]]
		match op["op"]:
			"begin":
				sv.d["sr"] = op["sr"]
				sv.d["tab"] = Calendario.fresh_tab(sv.d["mem"][op["sr"]])
				_azzera(sv)
				Campionato.league_begin(sv)
				if not Riferimenti.conferma(sv.d["lg"], op, "lg"):
					male.append(q + op["sr"])
			"advance":
				sv.d["round"] = op["round"]
				sv.d["done"] = op["done"]
				_azzera(sv)
				ctx.rng = Rng.new(int(op["seed"]))
				Campionato.league_advance(sv, ctx)
				if not Riferimenti.conferma(sv.d["lg"], op, "lg") or not Riferimenti.conferma(sv.d["story"], op, "story") or not Riferimenti.conferma(sv.d["news"], op, "news"):
					male.append(q + "%s giornata %d" % [op["sr"], op["round"]])
			"half":
				sv.d["round"] = 8
				_azzera(sv)
				Campionato.league_half(sv)
				if not Riferimenti.conferma(sv.d["story"], op, "story"):
					male.append(q + op["sr"])
			"endstories":
				sv.d["sr"] = "A"
				sv.d["tab"] = Calendario.fresh_tab(sv.d["mem"]["A"])
				sv.d["done"] = false
				for sr in ["A", "B", "C"]:
					if sr != "A" and not (sv.d["lg"] as Dictionary).has(sr):
						Campionato.league_begin(sv)
				_azzera(sv)
				Campionato.league_end_stories(sv, op["order"], op["res"])
				if not Riferimenti.conferma(sv.d["story"], op, "story"):
					male.append(q + str(op["k"]))
			"rival":
				sv.d["sr"] = op["sr"]
				_azzera(sv)
				if op["riv0"] != null:
					sv.d["riv"] = op["riv0"]
				else:
					sv.d.erase("riv")
				if op["rec0"] != null:
					sv.d["rivRec"] = op["rec0"]
				else:
					sv.d.erase("rivRec")
				ctx.rng = Rng.new(int(op["seed"]))
				Campionato.pick_rival(sv, ctx)
				if not Riferimenti.conferma(sv.d.get("riv"), op, "riv") or not Riferimenti.conferma(sv.d.get("rivRec"), op, "rivRec") or not Riferimenti.conferma(sv.d["news"], op, "news"):
					male.append(q + op["sr"])
			"derby":
				sv.d["sr"] = "A"
				_azzera(sv)
				var mem_a: Array = sv.d["mem"]["A"]
				sv.d["riv"] = mem_a.filter(func(x: String) -> bool: return x != sv.team)[0]
				if op["rec0"] != null:
					sv.d["rivRec"] = op["rec0"]
				else:
					sv.d.erase("rivRec")
				sv.cash = 100
				sv.rep = 50.0
				sv.mor = 50.0
				var t: String = Campionato.derby_after(sv, op["opp"] if op["opp"] != "Altra" else "Altra", op["win"])
				if op["opp"] != "Altra" and typeof(op["opp"]) == TYPE_STRING and op["opp"] != sv.d["riv"]:
					male.append(q + "avversaria diversa dal rivale")
				if t != op["t"] or sv.cash != op["cash"] or not Riferimenti.conferma(sv.rep, op, "rep") or not Riferimenti.conferma(sv.mor, op, "mor") or not Riferimenti.conferma(sv.d.get("rivRec"), op, "rivRec") or not Riferimenti.conferma(sv.d["story"], op, "story") or not Riferimenti.conferma(sv.d["news"], op, "news"):
					male.append(q + str(op["win"]))
	ok("serie parallele, storie, rivalita' e derby identici alla PWA (%d operazioni)" % n, male.is_empty(), "; ".join(male.slice(0, 6)))


func test_playoff() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_campionato")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "round": 0, "season": 1})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for c in r["po"]:
		var sr: String = c["sr"]
		var o: Array = c["order"]
		var z: Variant = Playoff.zone(sr, {sr: o})
		if not Riferimenti.conferma(z, c, "z") or not Riferimenti.conferma(Playoff.zone(sr, {sr: o.slice(0, 7)}), c, "zc"):
			male.append(sr + " zona")
		sv.d["sr"] = "A"
		sv.d.erase("poRes")
		ctx.rng = Rng.new(int(c["seed"]))
		var sim: Variant = Playoff.sim_all(sv, ctx, z) if z != null else null
		if not Riferimenti.conferma(sim, c, "sim"):
			male.append(sr + " tabellone")
		ctx.rng = Rng.new(int(c["seed"]) + 1)
		if not Riferimenti.conferma(Playoff.resolve(sv, ctx, sr, {sr: o}), c, "rs"):
			male.append(sr + " resolve")
		sv.d["sr"] = sr
		sv.d["poRes"] = {"kind": "x", "win": "W"}
		if not Riferimenti.conferma(Playoff.resolve(sv, ctx, sr, {sr: o}), c, "rs2"):
			male.append(sr + " resolve con poRes")
		sv.d.erase("poRes")
		sv.d["sr"] = "A"
		ctx.rng = Rng.new(int(c["seed"]) + 2)
		var pl: Array = Playoff.play(sv, ctx, o[0], o[5])
		if not Riferimenti.conferma(pl, c, "pl") or Playoff.loser(pl) != c["loser"]:
			male.append(sr + " partita")
		if z != null:
			ctx.rng = Rng.new(int(c["seed"]) + 3)
			var t: Array = z["teams"]
			var s0: Array = Playoff.play(sv, ctx, t[0], t[3])
			var s1: Array = Playoff.play(sv, ctx, t[1], t[2])
			var sf: Dictionary = Playoff.sim_final(sv, ctx, [s0, s1], z["kind"], t, ["a", "b", 1, 2, "b"] if z["kind"] == "tit" else null)
			if not Riferimenti.conferma(sf, c, "sf"):
				male.append(sr + " finale")
	ok("zone playoff, partite e tabelloni simulati identici alla PWA", male.is_empty(), "; ".join(male.slice(0, 6)))
	sv.d["po"] = {"kind": "tit", "round": 1}
	var l1: String = Playoff.label(sv)
	sv.d["po"] = {"kind": "pro", "round": 2}
	uguale("etichette delle partite", r["lab"], [l1, Playoff.label(sv)])
