extends Collaudo
## Pull e meteo, tuffo dei difensori: le regole dell'app (con solo_pwa restano quelle della PWA).
## - Il pull controvento non esce lungo piu' spesso che in calma: la tacca si sposta, il vento contrario frena l'eccesso.
## - Lo spostamento del vento cresce col tempo di volo; pioggia e neve allargano l'errore come per i lanci.
## - Un difensore non si tuffa piu' da 5-6 m dal disco: la portata del tuffo e' 1,6-3,2 m oltre quella a braccio (PWA 3-5,4 m).


func area() -> String:
	return "motore"


func _prepara() -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(2026)
	sim.prep.prepara_test(GenerazioneRose.make_roster(62, "pull-A"), GenerazioneRose.make_roster(62, "pull-B"), {"rec": 1, "lvl": 1})
	sim.schier.place_teams(1)
	return sim


## Carica che porta il punto medio del pull a `bersaglio` (x), come fa chi gioca guardando l'anteprima.
func _carica_per(sim: MatchSim, p: GiocatoreSim, pt: int, fwd: float, bersaglio: float) -> float:
	var best: float = 0.0
	var best_err: float = 1e9
	for i in 1001:
		var c: float = i / 1000.0
		var pl: Dictionary = sim.ia_lanc.pull_plan(p, pt, c, fwd)
		var x: float = p.x + cos(pl["a"]) * pl["dist"] + pl["wx"]
		if absf(x - bersaglio) < best_err:
			best_err = absf(x - bersaglio)
			best = c
	return best


## Frazione dei pull di chi gioca (abilita' 75) che escono dal fondo, mirando 8 m dentro la meta.
func _lunghi(sim: MatchSim, n: int) -> float:
	var g: StatoPartita = sim.g
	var lunghi: int = 0
	# Vento, lato, posizione e abilità sono costanti nella serie. La mira si calcola una volta,
	# mentre ogni lancio mantiene lo schieramento e la propria estrazione casuale.
	var c: float = 0.0
	for i in n:
		sim.schier.place_teams(1)
		var p: GiocatoreSim = g.puller
		p.s["spa"] = 75
		p.s["lan"] = 75
		var pt: int = int(g.pull_team)
		var fwd: float = 0.0 if sim.punto.dir_of(pt) > 0.0 else PI
		if i == 0:
			var bersaglio: float = 92.0 if sim.punto.dir_of(pt) > 0.0 else 8.0
			c = _carica_per(sim, p, pt, fwd, bersaglio)
		sim.ia_lanc.do_pull(c, fwd, IaLanciatore.PULL_HUM)
		var tx: float = g.pull["tx"]
		if (tx > 100.0 if sim.punto.dir_of(pt) > 0.0 else tx < 0.0):
			lunghi += 1
	return float(lunghi) / n


func test_il_pull_controvento_non_esce_lungo_piu_che_in_calma() -> void:
	var sim: MatchSim = _prepara()
	var g: StatoPartita = sim.g
	var pt: int = int(g.pull_team)
	var contro: float = PI if sim.punto.dir_of(pt) > 0.0 else 0.0
	var coda: float = 0.0 if sim.punto.dir_of(pt) > 0.0 else PI
	sim.vento.set_wx(0)
	sim.vento.set_wind(0.0, 0.0)
	var calma: float = _lunghi(sim, 1500)
	sim.vento.set_wind(3.0, contro)
	var vento_contro: float = _lunghi(sim, 1500)
	sim.vento.set_wind(3.0, coda)
	var vento_coda: float = _lunghi(sim, 1500)
	sim.vento.set_wind(0.0, 0.0)
	ok("in calma mirare 8 m dentro la meta resta rischioso (scelta di gioco)", calma > 0.05 and calma < 0.30, "%.1f%%" % (calma * 100.0))
	ok("controvento forte non esce lungo piu' che in calma", vento_contro <= calma + 0.01, "%.1f%% contro %.1f%% in calma" % [vento_contro * 100.0, calma * 100.0])
	ok("col vento in coda esce lungo piu' che controvento", vento_coda > vento_contro, "%.1f%% contro %.1f%%" % [vento_coda * 100.0, vento_contro * 100.0])
	sim.chiudi()


func test_il_vento_contrario_sposta_la_tacca_e_il_meteo_allarga_l_errore() -> void:
	var sim: MatchSim = _prepara()
	var g: StatoPartita = sim.g
	var p: GiocatoreSim = g.puller
	p.s["spa"] = 75
	p.s["lan"] = 75
	var pt: int = int(g.pull_team)
	var fwd: float = 0.0 if sim.punto.dir_of(pt) > 0.0 else PI
	var contro: float = PI if sim.punto.dir_of(pt) > 0.0 else 0.0
	var coda: float = 0.0 if sim.punto.dir_of(pt) > 0.0 else PI
	sim.vento.set_wx(0)
	sim.vento.set_wind(0.0, 0.0)
	var calma: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.95, fwd)
	sim.vento.set_wind(3.0, contro)
	var testa: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.95, fwd)
	sim.vento.set_wind(3.0, coda)
	var spinta: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.95, fwd)
	ok("controvento ci sono metri di vento contrario, in coda no", testa["hw"] > 0.0 and spinta["hw"] == 0.0 and calma["hw"] == 0.0)
	ok("a carica 0,95 controvento l'errore e' minore che in calma (la tacca si e' spostata)", testa["sd"] < calma["sd"] and testa["sa"] < calma["sa"], "%.2f contro %.2f" % [testa["sd"], calma["sd"]])
	ok("col vento in coda a quella carica l'errore resta quello della calma allargato dal vento", spinta["sd"] > calma["sd"] * 1.2)
	# lo spostamento cresce col tempo di volo: un pull corto sente meno vento di uno lungo
	sim.vento.set_wind(3.0, coda)
	var corto: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.3, fwd)
	var lungo: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.85, fwd)
	ok("il vento sposta di meno un pull corto che uno lungo", absf(corto["wx"]) < absf(lungo["wx"]) and absf(lungo["wx"]) <= 6.5 * Vento.PULL_WK * Vento.PULL_WF_MAX + 0.001, "%.1f m contro %.1f m" % [absf(corto["wx"]), absf(lungo["wx"])])
	# pioggia e neve: errore piu' largo, come per i lanci
	sim.vento.set_wind(0.0, 0.0)
	var sereno: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.7, fwd)
	sim.vento.set_wx(1)
	var pioggia: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.7, fwd)
	sim.vento.set_wx(2)
	var neve: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.7, fwd)
	sim.vento.set_wx(0)
	vicino("la pioggia allarga la distanza come WX_SIG", sereno["sd"] * Vento.WX_SIG[1], pioggia["sd"], 1e-9)
	vicino("la neve allarga l'angolo come WX_SIG", sereno["sa"] * Vento.WX_SIG[2], neve["sa"], 1e-9)
	ok("neve peggio di pioggia, pioggia peggio del sereno", neve["sd"] > pioggia["sd"] and pioggia["sd"] > sereno["sd"])
	sim.chiudi()


func test_con_solo_pwa_il_pull_resta_quello_della_pwa() -> void:
	var prima: bool = RegolePwa.solo_pwa
	RegolePwa.solo_pwa = true
	var sim: MatchSim = _prepara()
	var g: StatoPartita = sim.g
	var p: GiocatoreSim = g.puller
	p.s["spa"] = 75
	p.s["lan"] = 75
	var pt: int = int(g.pull_team)
	var contro: float = PI if sim.punto.dir_of(pt) > 0.0 else 0.0
	sim.vento.set_wx(1)
	sim.vento.set_wind(3.0, contro)
	var pl: Dictionary = sim.ia_lanc.pull_plan(p, pt, 0.95, 0.0 if sim.punto.dir_of(pt) > 0.0 else PI)
	var skill: float = sim.ia_lanc.pull_skill(p)
	var over: float = (0.95 - IaLanciatore.PULL_TH) / (1.0 - IaLanciatore.PULL_TH)
	var wk: float = 1.0 + 0.15 * 3.0
	vicino("spostamento del vento fisso, come nella PWA", g.wind["x"] * 1.3, pl["wx"], 1e-9)
	vicino("errore di distanza come nella PWA, senza meteo", (0.7 + (100.0 - skill) * 0.09) * (1.0 + 2.0 * over) * wk * IaLanciatore.PULL_ERR, pl["sd"], 1e-9)
	vicino("errore d'angolo come nella PWA, senza meteo", (0.6 + (100.0 - skill) * 0.06) * (1.0 + 2.2 * over * over) * wk * IaLanciatore.PULL_ERR * PI / 180.0, pl["sa"], 1e-9)
	vicino("nessuna frenata del vento contrario", 0.0, pl["hw"], 1e-9)
	RegolePwa.solo_pwa = prima
	sim.chiudi()


func test_il_tuffo_dei_difensori_ha_una_portata_sensata() -> void:
	var prima: bool = RegolePwa.solo_pwa
	var sim: MatchSim = _prepara()
	var q: GiocatoreSim = sim.t[1][0]
	q.s["tuf"] = 40
	vicino("Tuffo 40: 1,6 m oltre la portata a braccio", 1.6, sim.punto.dr_of(q), 1e-9)
	q.s["tuf"] = 100
	vicino("Tuffo 100: 3,2 m oltre la portata a braccio", 3.2, sim.punto.dr_of(q), 1e-9)
	RegolePwa.solo_pwa = true
	vicino("PWA, Tuffo 100: 5,4 m", 5.4, sim.punto.dr_of(q), 1e-9)
	q.s["tuf"] = 40
	vicino("PWA, Tuffo 40: 3 m", 3.0, sim.punto.dr_of(q), 1e-9)
	vicino("PWA: -0,10 a metro", 0.1, sim.punto.tuffo_calo(), 1e-9)
	RegolePwa.solo_pwa = false
	vicino("app: -0,14 a metro", Punto.TUFFO_CALO_APP, sim.punto.tuffo_calo(), 1e-9)
	# un disco che cade a (50, 18); chi e' lontano non e' un candidato al tuffo, chi e' a pochi metri si'
	var f: Dictionary = {"tx": 50.0, "ty": 18.0, "team": 0, "high": false, "intended": null}
	var difensori: Array = sim.t[1]
	var lontano: Callable = func() -> void:
		for i in difensori.size():
			difensori[i].x = 10.0
			difensori[i].y = 2.0 + i
	lontano.call()
	q.x = 50.0 + 5.0
	q.y = 18.0
	q.s["tuf"] = 40
	RegolePwa.solo_pwa = true
	ok("PWA: a 5 m dal disco, Tuffo 40, ci si tuffa", sim.punto.dive_candidate(f) == q)
	RegolePwa.solo_pwa = false
	ok("app: a 5 m dal disco, Tuffo 40, non ci si tuffa piu'", sim.punto.dive_candidate(f) == null)
	q.x = 50.0 + 3.0
	ok("app: a 3 m dal disco ci si tuffa ancora", sim.punto.dive_candidate(f) == q)
	q.s["tuf"] = 100
	q.x = 50.0 + 6.5
	RegolePwa.solo_pwa = true
	ok("PWA: a 6,5 m dal disco, Tuffo 100, ci si tuffa", sim.punto.dive_candidate(f) == q)
	RegolePwa.solo_pwa = false
	ok("app: a 6,5 m dal disco, Tuffo 100, non ci si tuffa piu'", sim.punto.dive_candidate(f) == null)
	q.x = 50.0 + 4.5
	ok("app: a 4,5 m dal disco, Tuffo 100, ci si tuffa ancora", sim.punto.dive_candidate(f) == q)
	# oltre la portata la probabilita' cala: a 3 m oltre, Tuffo 80, resta ben sotto la meta' (PWA: 0,48)
	q.s["tuf"] = 80
	var o: Dictionary = {"p": q, "d": 1.5 + 3.0}
	var reach: Callable = func(_p: GiocatoreSim) -> float: return 1.5
	var pr: float = sim.prese._dive_p_of(o, reach)
	ok("app: tuffo a 3 m oltre la portata con Tuffo 80", pr > 0.30 and pr < 0.40, "%.2f" % pr)
	RegolePwa.solo_pwa = prima
	sim.chiudi()
