extends SceneTree
## godot --headless --path . --script res://tools/diagnostica/misura-possessi.gd -- 2000
## Cronometra il comando. Preparazione, interfaccia e scrittura del risultato sono escluse.

func _initialize() -> void:
	ReteApp.collegata = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = maxi(1, int(args[0])) if not args.is_empty() else 200
	var ra: Array = GenerazioneRose.make_roster(60, "eventi-A")
	var rb: Array = GenerazioneRose.make_roster(60, "eventi-B")
	for difesa in [false, true]:
		var tempi: PackedFloat64Array = []
		var lanci: int = 0
		var persi: int = 0
		var errori: int = 0
		for i in n:
			var sim: MatchSim = MatchSim.new()
			sim.rng = Rng.new(305 + i)
			sim.prep.prepara_test(ra.duplicate(true), rb.duplicate(true), {"rec": 1 if difesa else i % 2, "lvl": floori(i / 2.0) % 4})
			var ses: SessioneMotore = SessioneMotore.new(sim)
			var g: StatoPartita = sim.g
			g.auto = false
			g.opt["def"] = 1
			if difesa:
				g.mode = "play"
				g.holder = sim.t[1][0]
			var inizio: int = Time.get_ticks_usec()
			var esito: bool = ses.comandi.salta_difesa() if difesa else ses.comandi.simula_meta()
			tempi.append((Time.get_ticks_usec() - inizio) / 1000.0)
			var meta: bool = g.mode == "banner" and g.score[0] + g.score[1] == 1
			var recupero: bool = difesa and g.mode == "play" and g.poss == 0 and g.holder != null and g.holder.t == 0
			if not esito or not (meta or recupero):
				errori += 1
			for lato in 2:
				lanci += g.st["thr"][lato]
				persi += g.st["to"][lato]
			ses.chiudi()
		print("POSSESSI ", JSON.stringify({"difesa": difesa, "ms": CampioniPrestazioni.statistiche(tempi),
			"lanci": float(lanci) / n, "persi": float(persi) / n, "errori": errori}))
		if errori:
			quit(1)
			return
	quit()
