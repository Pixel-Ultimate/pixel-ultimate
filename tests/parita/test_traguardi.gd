extends Collaudo
## Parita' P0 dei traguardi con la PWA (23-traguardi.js): elenco, avanzamento, percentuale, controllo con premio e in silenzio, totali di mete, assist, difese e vittorie.
## Riferimento: tests/riferimenti/carriera_traguardi.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_traguardi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_traguardi")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "team": base["team"], "mem": base["mem"], "seed": base["seed"], "sr": "A", "round": 0})
	var male: Array[String] = []
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		sv.d["hist"] = e["hist"]
		sv.d["tab"] = Calendario.fresh_tab(sv.d["mem"]["A"])
		sv.d["tab"][sv.team]["w"] = e["tabw"]
		sv.d["done"] = e["done"]
		if e["w0"] != null:
			sv.d["w0"] = e["w0"]
		else:
			sv.d.erase("w0")
		sv.d["former"] = e["former"]
		for j in sv.squad.size():
			if e["car"][j] != null:
				sv.squad[j]["car"] = e["car"][j]
			else:
				sv.squad[j].erase("car")
		sv.d["troph"] = e["troph"] if e["troph"] != null else {}
		if e["fans"] != null:
			sv.d["fans"] = e["fans"]
		else:
			sv.d.erase("fans")
		sv.d["fac"] = e["fac"]
		sv.d["staff"] = e["staff"]
		if e["rivRec"] != null:
			sv.d["rivRec"] = e["rivRec"]
		else:
			sv.d.erase("rivRec")
		sv.d["hof"] = range(e["hof"]).map(func(_i: int) -> Dictionary: return {})
		if e["ach"] != null:
			sv.d["ach"] = (e["ach"] as Dictionary).duplicate(true)
		else:
			sv.d.erase("ach")
		sv.d["cash"] = 100
		sv.d["alerts"] = []
		sv.d["news"] = []
		sv.d["alN"] = 0
		sv.d["season"] = e["season"]
		if Traguardi.ach_list(sv).map(func(a: Array) -> Array: return a.slice(0, 5)) != pr["list"]:
			male.append(q + "elenco")
		if not (sv.d.get("ach") is Dictionary):
			sv.d["ach"] = {}
		var states: Array = Traguardi.ach_list(sv).map(func(a: Array) -> Dictionary: return Traguardi.ach_state(sv, a))
		if not Riferimenti.conferma(states, pr, "states") or not Riferimenti.conferma(Traguardi.ach_pct(sv), pr, "pct"):
			male.append(q + "avanzamento")
		var tot: Array = [Traguardi.club_tot(sv, "g"), Traguardi.club_tot(sv, "a"), Traguardi.club_tot(sv, "b"), Traguardi.wins_tot(sv)]
		if not Riferimenti.conferma(tot, pr, "tot"):
			male.append(q + "totali")
		Traguardi.ach_check(sv, pr["silent"])
		var af: Dictionary = pr["after"]
		if not Riferimenti.conferma(sv.d["ach"], af, "ach") or sv.cash != af["cash"] or not Riferimenti.conferma(sv.d["alerts"], af, "alerts") or not Riferimenti.conferma(sv.d["news"], af, "news"):
			male.append(q + "achCheck")
		sv.d["news"] = []
	ok("traguardi identici alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
