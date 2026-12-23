extends Collaudo
## T1 e le difese dell'IA (SchemiApp): lo schema resta forte ma meno di prima, e l'IA cambia la difesa che lo stesso schema sta bucando.


func area() -> String:
	return "motore"


func test_t1_meno_vantaggioso_ma_ancora_forte() -> void:
	for d: String in SchemiDati.SCH_DEF:
		ok("contro %s rende meno di prima" % d, SchemiApp.eff("t1", d) < int(SchemiDati.SCH_EFF["t1"][d]))
		ok("contro %s la difesa lo legge meglio" % d, SchemiApp.fit("t1", d) > float(SchemiDati.SCH_FIT["t1"][d]))
		for a: String in ["vert", "horz", "hex", "side", "weave", "i34"]:
			uguale("%s contro %s non cambia" % [a, d], int(SchemiDati.SCH_EFF[a][d]), SchemiApp.eff(a, d))
	RegolePwa.solo_pwa = true
	vicino("con le regole della PWA valgono le tabelle originali", float(SchemiDati.SCH_FIT["t1"]["zone"]), SchemiApp.fit("t1", "zone"))
	RegolePwa.solo_pwa = false


func test_difese_bucate() -> void:
	var reg: Array = []
	for x: Array in [["t1", "zone", 0], ["t1", "zone", 0], ["t1", "man_in", 1], ["t1", "man_in", 0], ["vert", "man_out", 0], ["vert", "man_out", 0], ["vert", "zone", 1], ["vert", "zone", 1]]:
		reg.append({"att": x[0], "od": x[1], "by": x[2]})
	uguale("tre mete su quattro: si lascia la zona, che ne ha subite due su due", ["zone"], SchemiApp.bucate(reg, "t1"))
	uguale("due mete su quattro non sono troppe: nessun cambio", [], SchemiApp.bucate(reg, "vert"))
	uguale("con tre punti e' presto per dirlo", [], SchemiApp.bucate(reg.slice(0, 3), "t1"))
	uguale("all'inizio nessuna", [], SchemiApp.bucate([], "t1"))
	uguale("un registro senza le difese (partita ripresa da una versione vecchia) non da' errori", [], SchemiApp.bucate([{"att": "t1", "by": 0}, {"att": "t1", "by": 0}], "t1"))


## L'IA esperta contro chi usa sempre T1: la difesa migliore sulla carta, finche' regge; bucata quella, un'altra.
func test_l_ia_cambia_la_difesa_bucata() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(8)
	sim.prep.prepara_test(GenerazioneRose.make_roster(70.0, "A"), GenerazioneRose.make_roster(70.0, "B"), {"rec": 0, "lvl": 3, "len": 7})
	sim.g.seen = {"att": {"t1": 3}, "def": {}}
	var prima: int = 0
	var dopo: int = 0
	for i in 200:
		sim.schier.opp_schemes()
		prima += int(sim.g.opp["def"] == "man_in")
	for i in 4:
		sim.g.pt_log.append({"att": "t1", "od": "man_in", "by": 0, "rec": 0})
	for i in 200:
		sim.schier.opp_schemes()
		dopo += int(sim.g.opp["def"] == "man_in")
	ok("sceglie quasi sempre la difesa migliore", prima > 140, str(prima))
	ok("ma la lascia se non ferma piu' lo schema", dopo < 30, str(dopo))
	sim.chiudi()
