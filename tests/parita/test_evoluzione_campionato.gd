extends Collaudo
## Parita' P0 dell'evoluzione del campionato del computer con la PWA (08-evoluzione-campionato.js, 33-mercato-veri.js, agePlayers): invecchiamento di tutte le rose, svincolati, ritiri, trasferimenti,
## giovani, ciclo e livello storico delle squadre, su tre estati di fila. Si confronta un riepilogo di ogni rosa (giocatori, statistiche, eta', talenti, ritiri, nomi) e tre rose per intero.
## Riferimento: tests/riferimenti/carriera_evoluzione.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _riep(sv: StatoCarriera) -> Dictionary:
	var o: Dictionary = {}
	for n in sv.d["rost"]:
		var ro: Array = sv.d["rost"][n]
		var st: int = 0
		var ag: int = 0
		var ta: int = 0
		var ret: int = 0
		for p in ro:
			for k in Overall.KEYS:
				st += int(p["s"][k])
			ag += int(p["age"])
			ta += int(p["tl"]) + int(p["tf"]) + int(p["tv"])
			ret += 1 if p.get("ret") else 0
		o[n] = [ro.size(), st, ag, ta, ret, "|".join(ro.map(func(p: Dictionary) -> String: return p["full"]))]
	return o


func _fa(sv: StatoCarriera) -> Array:
	return sv.d.get("fa", []).map(func(o: Dictionary) -> Array: return [o["full"], o["age"], o.get("faS"), o.get("faC")])


func test_evoluzione_campionato() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_evoluzione")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": base["season"], "round": 0, "anc": base["anc"], "cyc": base["cyc"], "fa": base["fa"], "cash": 100, "rep": 50,
			"dom": 0, "blasone": (base["anc"] as Dictionary).duplicate()})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	for pr in r["prove"]:
		var q: String = "estate %d " % pr["i"]
		sv.d["season"] = pr["season"]
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d["dom"] = pr["dom"]
		for op in pr["ops"]:
			ctx.rng = Rng.new(int(op["seed"]))
			var w: String = q + op["op"] + " "
			match op["op"]:
				"age":
					CampionatoIA.age_players(sv, ctx)
					if not Riferimenti.conferma(_riep(sv), op, "riep") or not Riferimenti.conferma(sv.squad.map(func(p: Dictionary) -> Dictionary: return p["s"]), op, "sq") or not Riferimenti.conferma(sv.squad.map(func(p: Dictionary) -> int: return p["age"]), op, "ages"):
						male.append(w)
				"faYear":
					CampionatoIA.fa_year(sv, ctx)
					if not Riferimenti.conferma(_fa(sv), op, "fa"):
						male.append(w)
				"evolve":
					CampionatoIA.evolve_league(sv, ctx)
					var riep: Dictionary = _riep(sv)
					for n in op["riep"]:
						if not Riferimenti.conferma(riep.get(n), op["riep"], n):
							male.append(w + "rosa di " + n)
							break
					if not Riferimenti.conferma(sv.d["anc"], op, "anc") or not Riferimenti.conferma(sv.d["cyc"], op, "cyc"):
						male.append(w + "livello storico o ciclo")
					var blas: Dictionary = {}
					for n in sv.d["anc"]:
						blas[n] = sv.d["blasone"].get(n)
					if not Riferimenti.conferma(blas, op, "blas") or not Riferimenti.conferma(_fa(sv), op, "fa") or not Riferimenti.conferma(sv.d["news"], op, "news"):
						male.append(w + "blasone, svincolati o notizie")
					for n in op["squadre"]:
						var mia: Array = sv.d["rost"][n]
						var rif: Array = op["squadre"][n]
						if mia.size() != rif.size():
							male.append(w + "rosa intera di %s: %d giocatori invece di %d" % [n, mia.size(), rif.size()])
							continue
						for j in rif.size():
							for k in rif[j]:
								var rv: Variant = rif[j][k]
								var mv: Variant = mia[j].get(k)
								if k == "trait":
									rv = "" if rv == null else rv
									mv = "" if mv == null else mv
								if not Riferimenti.uguali(mv, rv):
									male.append(w + "rosa di %s, giocatore %d, %s: %s invece di %s" % [n, j, k, str(mv).left(60), str(rv).left(60)])
									break
	ok("evoluzione del campionato identica alla PWA su 3 estati", male.is_empty(), "; ".join(male.slice(0, 5)))
