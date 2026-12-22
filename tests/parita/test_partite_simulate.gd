extends Collaudo
## Parita' delle partite simulate (13-partite-simulate.js): probabilita' del punto, partite a punti con lo stesso seme, probabilita' di vincere, infortuni.


func area() -> String:
	return "formule"


func test_partite_simulate() -> void:
	var r: Dictionary = Riferimenti.carica("partite_simulate")
	var male: Array[String] = []
	for c in r["punto"]:
		if PartiteSimulate.sim_point_p(float(c["d"])) != c["p"]:
			male.append("simPointP(%s)" % str(c["d"]))
	ok("probabilita' di vincere un punto identica alla PWA su %d scarti di forza" % r["punto"].size(), male.is_empty(), "; ".join(male))
	male.clear()
	for c in r["partite"]:
		var rng: Rng = Rng.new(int(c["seme"]))
		var e: Dictionary = PartiteSimulate.sim_match(rng, float(c["a"]), float(c["b"]), int(c["d"]))
		if e["a"] != int(c["esito"]["a"]) or e["b"] != int(c["esito"]["b"]) or e["p"] != c["esito"]["p"]:
			male.append("partita con seme %d" % c["seme"])
	ok("%d partite simulate con lo stesso seme: stesso esito" % r["partite"].size(), male.is_empty(), "; ".join(male))
	male.clear()
	for c in r["vincere"]:
		if PartiteSimulate.match_win_p(float(c["p"]), int(c["n"])) != c["v"]:
			male.append("matchWinP(%s, %s)" % [str(c["p"]), str(c["n"])])
	ok("probabilita' di vincere la partita identica alla PWA su %d casi" % r["vincere"].size(), male.is_empty(), "; ".join(male))
	male.clear()
	for c in r["probInf"]:
		if PartiteSimulate.sim_inj_p(float(c["c"]), float(c["i"])) != c["p"]:
			male.append("simInjP(%s)" % str(c["c"]))
	ok("rischio di infortunio identico alla PWA", male.is_empty(), "; ".join(male))
