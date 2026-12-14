extends SceneTree
## godot --headless --script res://tools/diagnostica/bilancio-ia.gd
## Partita veloce con vento, identità, rose e bonus reali. Il lato 0 viene
## pilotato dall'IA base. Stesse condizioni iniziali per i quattro livelli.
## Le misure riguardano il motore senza grafica, non gli fps del telefono.

func _initialize() -> void:
	var errori := 0
	for forza in [50, 62, 74]:
		for livello in 4:
			for riceve in 2:
				var esito := _partita(forza, livello, riceve)
				print(JSON.stringify(esito))
				if not esito.fine:
					errori += 1
	quit(1 if errori else 0)


func _partita(forza: int, livello: int, riceve: int) -> Dictionary:
	var sim := MatchSim.new()
	sim.rng = Rng.new(811 + riceve)
	var a := GenerazioneRose.make_roster(62, "controllo")
	var b := GenerazioneRose.make_roster(forza, "avversaria")
	sim.prep.avvia_veloce("A", "B", a, b, livello, 5, riceve)
	var g := sim.g
	g.auto = true
	g.scheme_open = false
	g.opt.cine = false
	var tempi := PackedInt64Array()
	var finte := 0
	var valido := true
	for i in 108000:
		var inizio := Time.get_ticks_usec()
		sim.punto.update(Punto.SIM_STEP)
		tempi.append(Time.get_ticks_usec() - inizio)
		if g.mode == "half":
			sim.punto.start_second_half()
		if g.mode == "over":
			break
		if i % 6 == 0:
			for p in sim.t[g.poss]:
				if p.cs == "finta":
					finte += 1
		if i % 30 == 0:
			for squadra in sim.t:
				for p in squadra:
					if not is_finite(p.x) or not is_finite(p.y):
						valido = false
			if not valido:
				break
	tempi.sort()
	var risultato := {"forza": forza, "livello": livello, "riceve": riceve, "fine": valido and g.mode == "over",
		"punti": g.score, "lanci": g.st.thr, "prese": g.st.cmp, "turnover": g.st.to, "campioni_finta": finte,
		"passi": tempi.size(), "p95_us": tempi[floori(tempi.size() * 0.95)], "p99_us": tempi[floori(tempi.size() * 0.99)]}
	sim.chiudi()
	return risultato
