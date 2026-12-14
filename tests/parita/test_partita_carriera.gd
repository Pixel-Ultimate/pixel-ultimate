extends Collaudo
## Parita' P0 dell'avvio di una partita di carriera con la PWA (startMatch): stato della partita (vento, meteo, campo e pubblico, linee, schemi, intesa, forma), forma del giorno e posizioni di tutti i
## giocatori, e il caso consumato (la prossima estrazione deve essere la stessa). Cinque carriere con difficolta', durata, infortuni, staff, strutture, giornate e umori diversi.
## Riferimento: tests/riferimenti/carriera_partita.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "carriera"


func _prepara(c: Dictionary) -> Array:
	var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
	var sv: StatoCarriera = AvvioCarriera.avvia(c["nome"], ctx, {"coach": null})
	var set: Dictionary = c["set"]
	for k in ["diff", "len", "help", "autoSub", "scheme", "staff", "fac", "chem", "mor"]:
		if set.has(k):
			sv.d[k] = set[k].duplicate(true) if (set[k] is Dictionary or set[k] is Array) else set[k]
	if set.has("round"):
		sv.d["round"] = int(set["round"])
	for par in set.get("inj", []):
		sv.squad[int(par[0])]["inj"] = int(par[1])
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(int(c["seme2"]))
	var r: Dictionary = PartitaCarriera.avvia(sv, ctx, sim)
	return [sv, sim, r]


func _giocatori(lista: Array) -> Array:
	return lista.map(func(p: GiocatoreSim) -> Dictionary: return {"id": p.id, "name": p.name, "role": p.role, "s": p.s, "b": p.b, "st": p.st, "cond": p.cond, "inj": p.inj, "x": p.x, "y": p.y, "t": p.t, "i": p.i, "slot": p.slot})


func test_avvio_partita_di_carriera() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_partita")
	var male: Array[String] = []
	for c in r["casi"]:
		var q: String = "%s: " % c["nome"]
		var res: Array = _prepara(c)
		var sim: MatchSim = res[1]
		var g: StatoPartita = sim.g
		if not res[2]["pronta"]:
			male.append(q + "partita non preparata")
			sim.chiudi()
			continue
		var mio: Dictionary = {"wind": g.wind, "wx": g.wx, "target": g.target, "lvl": g.lvl, "oppPlus": g.opp_plus, "xtr": g.xtr, "hint": g.hint, "routes": g.routes, "duo": g.duo, "vn": g.vn, "sch": g.sch,
				"lines": g.lines, "injK": g.inj_k, "formB": g.form_b, "myName": g.my_name, "oppName": g.opp_name, "matchLabel": g.match_label, "inMatch": g.in_match, "recorded": g.recorded,
				"nextRec": g.next_rec, "startRec": g.start_rec, "score": g.score, "dir": g.dir}
		var d: String = Riferimenti.prima_differenza(mio, c["g"])
		if d == "":
			d = Riferimenti.prima_differenza(g.idn[1], c["idn"], [], "/idn")
		var altre: Array[String] = []
		for chiave in [["sq", sim.sq], ["t0", sim.t[0]], ["t1", sim.t[1]]]:
			var dg: String = Riferimenti.prima_differenza(_giocatori(chiave[1]), c[chiave[0]], [], "/" + chiave[0])
			if dg != "":
				altre.append(dg)
		var dc: String = Riferimenti.prima_differenza(sim.rng.prossimo(), c["next"], [], "/caso")
		if dc != "":
			altre.append(dc)
		if d != "":
			altre.push_front(d)
		if not altre.is_empty():
			male.append(q + " | ".join(altre))
		sim.chiudi()
	ok("avvio di una partita di carriera identico alla PWA (%d carriere)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))


func test_creazione_giocatore_con_statistiche_carriera() -> void:
	var dati: Dictionary = {
		"name": "Prova", "role": "C", "age": 25, "tl": 60, "tf": 60, "tv": 60,
		"s": {}, "trait": "", "car": {"gp": 3},
	}
	var giocatore: GiocatoreSim = Preparazione.new_player(0, 0, dati)
	ok("il giocatore con statistiche di carriera entra in campo", giocatore != null)
	if giocatore != null:
		uguale("le statistiche di carriera passano al giocatore in campo", dati["car"], giocatore.car)
