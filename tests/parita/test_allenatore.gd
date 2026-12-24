extends Collaudo
## Parita' P0 dell'allenatore (30-carriera/24-allenatore.js): pulizia dei nomi, personaggio casuale, normalizzazione, nome e titolo, volto, allenatore di una carriera nuova.
## Riferimento: tests/riferimenti/carriera_allenatore.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _rnd(seme: int) -> Callable:
	var r: Rng = Rng.new(seme)
	return func() -> float: return r.prossimo()


func test_allenatore() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_allenatore")
	var male: Array[String] = []
	if not Riferimenti.conferma(Allenatore.facce(), r, "facce"):
		male.append("volti")
	for c in r["clean"]:
		var t: Variant = null if (typeof(c["t"]) == TYPE_STRING and c["t"] == "__undef__") else c["t"]
		if Allenatore.clean(t, Allenatore.COACH_N) != c["n"] or Allenatore.clean(t, Allenatore.COACH_S) != c["s"]:
			male.append("coachClean %s: '%s' invece di '%s'" % [str(c["t"]), Allenatore.clean(t, Allenatore.COACH_N), c["n"]])
	for c in r["random"]:
		if not Riferimenti.conferma(Allenatore.random(_rnd(int(c["seme"]))), c, "v"):
			male.append("coachRandom %d" % c["seme"])
	for c in r["norm"]:
		if not Riferimenti.conferma(Allenatore.norm(c["c"], _rnd(int(c["seme"]))), c, "v"):
			male.append("coachNorm %s seme %d" % [str(c["c"]).left(40), c["seme"]])
	for c in r["nomi"]:
		var sv: StatoCarriera = StatoCarriera.da_dizionario({"team": c["t"], "seed": c["seed"]})
		Allenatore.init(sv)
		if not Riferimenti.conferma(sv.d["coach"], c, "coach") or sv.d["start"] != c["start"] or Allenatore.nome(sv) != c["name"] or Allenatore.titolo(sv) != c["title"] or Allenatore.faccia(sv.d["coach"]["lk"]) != c["face"]:
			male.append("coachInit %s" % c["t"])
	for c in r["faccia"]:
		var lk: Variant = {"hair": "x"} if c["i"] < 0 else r["facce"][c["i"]]
		if Allenatore.faccia(lk) != c["v"]:
			male.append("coachFace %d" % c["i"])
	ok("allenatore identico alla PWA (nomi, volti, caso, normalizzazione, avvio)", male.is_empty(), "; ".join(male.slice(0, 5)))
