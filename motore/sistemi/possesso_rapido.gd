class_name PossessoRapido
extends SistemaSim
## Una decisione per passaggio. Prese e cambi di possesso passano dagli stessi
## sistemi della partita giocata, compresi assist, infortuni e fine partita.
## Il seme è quello della partita. Nessuna dipendenza dal tempo del dispositivo.

func simula(solo_difesa: bool) -> void:
	if g.mode == "ready":
		g.mode = "play"
		g.holder = t[g.poss][0]
		g.open = true
		g.holder.x += dir_of(g.poss) * s.rng.intervallo(0.0, 9.0)
		g.gt = float(g.gt if g.gt != null else 0.0) + 4.0
	g.edge = null
	g.ai_sprint = []
	g.sprint = null
	g.hold = false
	g.dive = null
	g.dive_goal = null
	s.prese.clear_fl()
	var eventi: int = 0
	while g.mode == "play" and (not solo_difesa or g.poss == 1):
		# Dopo una sequenza eccezionale di turnover si semplificano i passaggi
		# fino alla meta. Anche qui ogni ricezione viene registrata.
		_passaggio(eventi >= 96)
		eventi += 1


func _passaggio(sicuro: bool) -> void:
	var squadra: int = g.poss
	var verso: float = dir_of(squadra)
	var attacco: Array = t[squadra]
	var difesa: Array = t[1 - squadra]
	var volo: Variant = g.flight
	var da: GiocatoreSim = g.holder if volo == null else volo["thrower"]
	if g.walk != null:
		var spot: Dictionary = g.walk["line"] if g.walk["line"] != null else g.walk["pick"]
		da.x = spot["x"]
		da.y = spot["y"]
		g.walk = null
	var schema: Dictionary = g.sch if squadra == 0 else g.opp
	var copertura: Dictionary = g.opp if squadra == 0 else g.sch
	var resta: float = (Campo.FIELD_L - da.x if verso > 0 else da.x) - Campo.EZ
	var lungo: bool = resta > 29.0 and s.rng.prossimo() < (0.23 if schema["att"] == "vert" else 0.14)
	var metri: float = s.rng.intervallo(30.0, 43.0) if lungo else s.rng.intervallo(5.0, 17.0)
	var x: float = da.x + verso * minf(metri, resta + 3.0)
	var y: float = s.rng.intervallo(3.0, Campo.FIELD_W - 3.0)
	var a: GiocatoreSim = attacco[(attacco.find(da) + 1 + int(s.rng.prossimo() * (attacco.size() - 1))) % attacco.size()]
	if volo != null:
		# Un lancio già partito ha una destinazione e conta già nei tentativi.
		x = volo["tx"]
		y = volo["ty"]
		lungo = volo["sparo"]
		g.flight = null
		if not s.prese.in_field({"x": x, "y": y}):
			s.prese.out_turn(volo)
			return
		if volo["intended"] != null and volo["intended"] != da:
			a = volo["intended"]
	else:
		g.st["thr"][squadra] += 1
		volo = {"thrower": da, "team": squadra, "intended": a, "cat": "spa" if lungo else "lan",
			"sparo": lungo, "sx": da.x, "stall": g.stall_t}
	var marcatore: GiocatoreSim = s.mov.nearest_to(difesa, x, y)
	var lancio: float = da.s.spa if lungo else da.s.lan
	var att: float = (lancio * 0.45 + da.s.vis * 0.15 + a.s.pre * 0.25 + a.s.vel * 0.15) * s.mov.fatigue(da)
	var dif: float = (marcatore.s.dif * 0.7 + marcatore.s.vel * 0.3) * s.mov.fatigue(marcatore)
	var rischio: float = (0.34 if lungo else 0.18) + (dif - att) * 0.004
	rischio += (0.008 if squadra == 0 else -0.008) * (Difficolta.rischio(g) if g.lvl_dyn >= 0.0 else float(g.lvl[1] if g.lvl.size() > 1 else 0))
	rischio += (0.02 if g.wx != 0 else 0.0) + minf(0.035, absf(g.wind["v"]) * 0.003)
	if copertura["def"] == "zone":
		rischio += -0.02 if lungo else 0.015
	if g.dmode[1 - squadra] == 1:
		rischio += -0.04 if lungo else 0.015
	var perso: bool = not sicuro and s.rng.prossimo() < clampf(rischio, 0.035, 0.52)
	g.gt = float(g.gt if g.gt != null else 0.0) + (4.5 if lungo else 2.8)
	# Le due linee avanzano col disco. Alla ripresa gli altri giocatori
	# sono distribuiti attorno al luogo del recupero.
	for linea in t:
		for p: GiocatoreSim in linea:
			p.st = maxf(0.0, p.st - s.mov.sprint_cost(p) * (1.2 if lungo else 0.79))
			p.vx = 0.0
			p.vy = 0.0
			p.dv = null
			if p != da:
				p.x = clampf(x + verso * s.rng.intervallo(-12.0, 9.0), 1.0, Campo.FIELD_L - 1.0)
				p.y = 3.0 + (p.slot % 7) * 5.0
	a.x = x
	a.y = y
	marcatore.x = x
	marcatore.y = clampf(y + (0.0 if perso else s.rng.intervallo(1.0, 5.0)), 1.0, Campo.FIELD_W - 1.0)
	g.disc["z"] = 1.0
	if not perso:
		s.prese.catch_by(volo, a, "")
	elif s.rng.prossimo() < 0.62:
		s.prese.finish_turn(volo, marcatore, "Intercetto!", null)
	else:
		s.lanci.register_throw(da, false, volo["cat"])
		g.st["drop"][squadra] += 1
		s.prese.turnover(1 - squadra, x, y, marcatore, "Disco recuperato")
