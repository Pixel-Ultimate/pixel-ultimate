extends Collaudo
## Parita' del motore con la PWA su PARTITE INTERE: stesse rose, stesso seme, preparazione e partita fino alla fine (ciclo di testMatch con advanceSimulation).
## Si confrontano il riassunto ogni 300 fotogrammi, il numero di fotogrammi, il punteggio, le statistiche, lo stato del caso e l'impronta dello stato finale.
## Tre partite identiche a 30, 60 e 120 fotogrammi al secondo dello schermo devono dare lo stesso risultato (il motore va a passo fisso).
## Riferimenti: tests/riferimenti/motore_partite.json (tools/parita/genera-motore.js).

const MAX_FOTOGRAMMI: int = 60 * 3600

var _r: Dictionary


func area() -> String:
	return "motore"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		var alt: String = OS.get_environment("MOTORE_PARTITE")   # prova densa fuori dal repository (tools/parita/genera-motore.js --denso-partite)
		if alt != "":
			var json: JSON = JSON.new()
			json.parse(FileAccess.get_file_as_string(alt))
			_r = Dati.decodifica((json.data as Dictionary)["dati"])
		else:
			_r = Riferimenti.carica("motore_partite")
	return _r


## Gioca la partita come fa testMatch (14-test.js). Ritorna {fotogrammi, punteggio, st, tracce, rng, impronta}.
func _gioca(c: Dictionary) -> Dictionary:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(int(c["seme"]))
	var rosa: String = c["rosa"] if c.has("rosa") else c["nome"]
	var ra: Array = GenerazioneRose.make_roster(c["pa"], "A" + rosa)
	var rb: Array = GenerazioneRose.make_roster(c["pb"], "B" + rosa)
	var o: Dictionary = c["o"].duplicate()
	if o.has("hero") and o["hero"] is String:
		o["hero"] = 2   # 'both': ne' 0 ne' 1 (testMatch confronta con 1 e 0)
	sim.prep.prepara_test(ra, rb, o)
	var tracce: Array = []
	var fr: Array = [0]
	var passo: Callable = func(_dt: float) -> bool:
		sim.punto.update(1.0 / 60.0)
		fr[0] += 1
		if sim.g.mode == "half":
			sim.punto.start_second_half()
		if fr[0] % 300 == 0:
			tracce.append(StatoMotore.riassunto(sim))
		return sim.g.mode != "over" and fr[0] < MAX_FOTOGRAMMI
	var rem: float = 0.0
	var elapsed: float = 1.0 / float(c["fps"])
	while sim.g.mode != "over" and fr[0] < MAX_FOTOGRAMMI:
		rem = sim.punto.advance_simulation(rem, elapsed, passo)
	var out: Dictionary = {"fotogrammi": fr[0], "punteggio": sim.g.score.duplicate(), "st": sim.g.st.duplicate(true), "tracce": tracce, "rng": sim.rng.stato(), "impronta": StatoMotore.impronta(StatoMotore.albero(sim))}
	sim.chiudi()
	return out


func test_partite_intere() -> void:
	var risultati_fps: Dictionary = {}
	for p in _ref()["partite"]:
		var c: Dictionary = p["config"]
		var got: Dictionary = _gioca(c)
		var male: Array[String] = []
		if got["fotogrammi"] != int(p["fotogrammi"]):
			male.append("fotogrammi %d invece di %d" % [got["fotogrammi"], p["fotogrammi"]])
		if not Riferimenti.conferma(got["punteggio"], p, "punteggio"):
			male.append("punteggio %s invece di %s" % [str(got["punteggio"]), str(p["punteggio"])])
		var primo: int = -1
		for i in mini(got["tracce"].size(), (p["tracce"] as Array).size()):
			if int(got["tracce"][i]) != int(p["tracce"][i]):
				primo = i
				break
		if primo >= 0:
			male.append("prima differenza al fotogramma %d" % ((primo + 1) * 300))
		if not Riferimenti.conferma(got["st"], p, "st"):
			male.append("statistiche diverse")
		if got["rng"] != int(p["rng_fine"]):
			male.append("il caso e' in un altro punto")
		if got["impronta"] != p["impronta_fine"]:
			male.append("stato finale diverso")
		ok("%s (%d fps): %d fotogrammi, punteggio %s identici alla PWA" % [p["nome"], int(p["fps"]), got["fotogrammi"], str(got["punteggio"])], male.is_empty(), "; ".join(male))
		if c.has("rosa"):
			risultati_fps[p["nome"]] = got["impronta"]
	if risultati_fps.size() >= 2:
		var vals: Array = risultati_fps.values()
		var uguali: bool = true
		for v in vals:
			if v != vals[0]:
				uguali = false
		ok("la stessa partita a 30, 60 e 120 fotogrammi al secondo dello schermo da' lo stesso stato finale", uguali, str(risultati_fps.keys()))
