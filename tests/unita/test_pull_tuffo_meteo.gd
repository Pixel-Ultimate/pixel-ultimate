extends Collaudo
## Pull e meteo, tuffo dei difensori: le regole dell'app (con solo_pwa restano quelle della PWA).
## - Il pull vola nell'aria (VoloPull): il vento lo frena, lo spinge o lo curva. Contro un vento medio o forte non puo' uscire dal fondo, qualunque sia l'errore.
## - Il vento si sente ma non decide: anche forte, lascia quasi sempre il pull in campo. Pioggia e neve allargano l'errore come per i lanci.
## - Un difensore non si tuffa piu' da 5-6 m dal disco: la portata del tuffo e' 1,6-3,2 m oltre quella a braccio (PWA 3-5,4 m).


func area() -> String:
	return "motore"


func _prepara() -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(2026)
	sim.prep.prepara_test(GenerazioneRose.make_roster(62, "pull-A"), GenerazioneRose.make_roster(62, "pull-B"), {"rec": 1, "lvl": 1})
	sim.schier.place_teams(1)
	return sim


func _fwd(sim: MatchSim) -> float:
	return 0.0 if sim.punto.dir_of(int(sim.g.pull_team)) > 0.0 else PI


## Metri dalla linea di fondo di chi tira, nel verso del pull: 82 = linea di meta avversaria, oltre 100 = lungo.
func _avanti(sim: MatchSim, x: float) -> float:
	return x if sim.punto.dir_of(int(sim.g.pull_team)) > 0.0 else 100.0 - x


## Punti d'arrivo di n pull con abilita' 75. Chi gioca mira a 91 m guardando l'anteprima; l'IA fa da se'.
func _arrivi(sim: MatchSim, n: int, ia: bool, abilita: int = 75) -> PackedFloat64Array:
	var g: StatoPartita = sim.g
	var r := PackedFloat64Array()
	var c: float = 0.0
	for i in n:
		sim.schier.place_teams(1)
		var p: GiocatoreSim = g.puller
		p.s["spa"] = abilita
		p.s["lan"] = abilita
		if ia:
			sim.ia_lanc.ai_pull()
		else:
			if i == 0:   # vento e abilita' sono gli stessi in tutta la serie
				while c < 1.0 and _avanti(sim, p.x + sim.ia_lanc.pull_volo(int(g.pull_team), c, _fwd(sim)).x) < 91.0:
					c += 0.01
			sim.ia_lanc.do_pull(clampf(c + sim.rng.normale() * 0.045, 0.12, 1.0), _fwd(sim), IaLanciatore.PULL_HUM)   # e un tocco fuori tempo di 30 ms
		r.append(_avanti(sim, g.pull["tx"]))
	return r


func _quota(valori: PackedFloat64Array, da: float, a: float) -> float:
	var n: int = 0
	for x in valori:
		if x >= da and x < a:
			n += 1
	return float(n) / valori.size()


func test_vento_e_pull_lungo() -> void:
	var sim: MatchSim = _prepara()
	var coda: float = _fwd(sim)
	sim.vento.set_wx(0)
	sim.vento.set_wind(0.0, 0.0)
	var calma: PackedFloat64Array = _arrivi(sim, 800, false)
	var lunghi_calma: float = _quota(calma, 100.0, 999.0)
	ok("in calma mirare 9 m dentro la meta ogni tanto esce lungo", lunghi_calma > 0.005 and lunghi_calma < 0.08, "%.1f%%" % (lunghi_calma * 100.0))
	for lv in [2.0, 3.0]:
		sim.vento.set_wind(lv, coda + PI)
		for ia in [false, true]:
			var contro: PackedFloat64Array = _arrivi(sim, 400, ia)
			vicino("vento %d contrario, %s: mai lungo" % [lv, "IA" if ia else "chi gioca"], 0.0, _quota(contro, 100.0, 999.0), 0.0)
			ok("vento %d contrario, %s: il pull arriva ancora in meta" % [lv, "IA" if ia else "chi gioca"], _quota(contro, 82.0, 100.0) > 0.75, "%.0f%%" % (_quota(contro, 82.0, 100.0) * 100.0))
	sim.vento.set_wind(3.0, coda)
	for ia in [false, true]:
		var spinti: PackedFloat64Array = _arrivi(sim, 800, ia)
		var lunghi: float = _quota(spinti, 100.0, 999.0)
		ok("vento forte in coda, %s: si rischia di piu' ma la partita resta giocabile" % ("IA" if ia else "chi gioca"), lunghi > 0.01 and lunghi < 0.16, "%.1f%%" % (lunghi * 100.0))
	sim.chiudi()


## Il caso peggiore, senza affidarsi al caso: potenza massima e ogni combinazione degli errori d'angolo piu' grandi possibili (abilita' minima, Estrema, neve).
func test_contro_vento_forte_nessun_errore_porta_lungo() -> void:
	var sim: MatchSim = _prepara()
	var x0: float = _avanti(sim, sim.g.puller.x)
	sim.chiudi()
	for abilita in [20.0, 60.0, 99.0]:
		var manca: float = 100.0 - abilita
		var ea: float = deg_to_rad((IaLanciatore.PULL_ERR_ANG[0] + manca * IaLanciatore.PULL_ERR_ANG[1]) * IaLanciatore.PULL_ERR_UMANO[1] * Vento.WX_SIG[2] * ComandiGiocatore.PULL_ERRORE_APP[3]) * IaLanciatore.PULL_ERR_MAX
		for v in [Vento.WIND_V[2], Vento.WIND_V[3]]:
			for obliquo in [0.0, PI / 4.0]:   # vento contrario in pieno e di 45 gradi
				var peggio: float = 0.0
				for i in range(-4, 5):
					for j in range(-4, 5):
						for h in [-1.0, -0.5, 0.0, 0.5, 1.0]:
							peggio = maxf(peggio, x0 + VoloPull.vola(VoloPull.V_MAX, h * ea, -v * cos(obliquo), v * sin(obliquo), ea * 0.8 * i / 4.0, ea * 0.8 * j / 4.0).x)
				ok("abilita' %d, vento %.1f m/s contrario, obliquo di %d gradi: il punto piu' lontano possibile e' in campo" % [abilita, v, int(rad_to_deg(obliquo))], peggio < 100.0, "%.1f m" % peggio)


## Controvento non si esce dal fondo, ma di lato si': con la direzione a meta' barra il rischio c'e' ed e' piu' alto che in calma.
func test_controvento_si_puo_uscire_di_lato() -> void:
	var sim: MatchSim = _prepara()
	var g: StatoPartita = sim.g
	var di_lato: Callable = func(lv: float, carica: float) -> float:
		sim.vento.set_wind(lv, _fwd(sim) + PI)
		var fuori: int = 0
		for i in 400:
			sim.schier.place_teams(1)
			g.puller.s["spa"] = 75
			g.puller.s["lan"] = 75
			sim.ia_lanc.do_pull(carica, _fwd(sim) + IaLanciatore.PULL_SW * (0.5 if i % 2 == 0 else -0.5), IaLanciatore.PULL_HUM)
			if g.pull["ty"] < 0.0 or g.pull["ty"] > Campo.FIELD_W:
				fuori += 1
		return fuori / 400.0
	var calma: float = di_lato.call(0.0, 0.77)
	var contro: float = di_lato.call(3.0, 0.99)
	ok("controvento forte, direzione a meta' barra: si puo' uscire di lato", contro > 0.15 and contro < 0.60, "%.0f%%" % (contro * 100.0))
	ok("e il rischio di lato e' piu' alto che in calma", contro > calma, "%.0f%% contro %.0f%%" % [contro * 100.0, calma * 100.0])
	sim.chiudi()


func test_il_vento_sposta_il_pull_senza_dominarlo() -> void:
	var sim: MatchSim = _prepara()
	var pt: int = int(sim.g.pull_team)
	var fwd: float = _fwd(sim)
	var volo: Callable = func(lv: float, verso: float, c: float) -> Vector3:
		sim.vento.set_wind(lv, fwd + verso)
		return sim.ia_lanc.pull_volo(pt, c, fwd)
	var calma: Vector3 = volo.call(0.0, 0.0, 0.8)
	var contro: Vector3 = volo.call(3.0, PI, 0.8)
	var coda: Vector3 = volo.call(3.0, 0.0, 0.8)
	var lato: Vector3 = volo.call(3.0, PI / 2.0, 0.8)
	var frena: float = absf(calma.x) - absf(contro.x)
	var spinge: float = absf(coda.x) - absf(calma.x)
	ok("il vento forte contrario accorcia, quello in coda allunga, di pochi metri", frena > 3.0 and frena < 14.0 and spinge > 1.0 and spinge < 10.0, "-%.1f m, +%.1f m" % [frena, spinge])
	ok("il vento forte di lato sposta il disco ma lo lascia in campo", absf(lato.y) > 4.0 and absf(lato.y) < 13.0, "%.1f m" % absf(lato.y))
	ok("controvento il disco galleggia di piu', in coda di meno", contro.z > calma.z and calma.z > coda.z)
	var corto: Vector3 = volo.call(3.0, PI / 2.0, 0.3)
	ok("un pull corto sente il vento meno di uno lungo", absf(corto.y) < absf(lato.y))
	var prima: float = 0.0
	for i in 21:   # la barra della potenza ha senso solo se piu' carica vuol dire sempre piu' lontano
		var x: float = absf(volo.call(3.0, PI, i / 20.0).x)
		if x <= prima:
			ok("piu' carica, piu' lontano", false, "carica %.2f" % (i / 20.0))
		prima = x
	sim.chiudi()


func test_pioggia_e_neve_allargano_l_errore() -> void:
	var sim: MatchSim = _prepara()
	sim.vento.set_wind(0.0, 0.0)
	var larghezza: Callable = func(wx: int) -> float:
		sim.vento.set_wx(wx)
		sim.rng = Rng.new(77)   # stesse estrazioni: cambia solo il meteo
		var somma: float = 0.0
		for i in 200:
			sim.schier.place_teams(1)
			sim.g.puller.s["spa"] = 75
			sim.g.puller.s["lan"] = 75
			sim.ia_lanc.do_pull(0.7, _fwd(sim), IaLanciatore.PULL_HUM)
			somma += absf(float(sim.g.pull["ty"]) - float(sim.g.pull["sy"]))
		return somma
	var sereno: float = larghezza.call(0)
	var pioggia: float = larghezza.call(1)
	var neve: float = larghezza.call(2)
	ok("neve peggio di pioggia, pioggia peggio del sereno", neve > pioggia and pioggia > sereno, "%.0f, %.0f, %.0f" % [sereno, pioggia, neve])
	sim.chiudi()


## Il disco segue la traiettoria calcolata al rilascio e tocca terra dove il volo finisce: nessun salto, neanche quando esce.
func test_il_disco_segue_il_volo_e_cade_dove_deve() -> void:
	var sim: MatchSim = _prepara()
	var g: StatoPartita = sim.g
	var visti: Dictionary = {}
	for prova in 60:
		sim.schier.place_teams(1)
		sim.vento.set_wind(3.0, _fwd(sim))
		sim.ia_lanc.do_pull(1.0 if prova % 2 == 1 else 0.75, _fwd(sim))
		var pu: Dictionary = g.pull
		if visti.has(pu["oob"]):
			continue
		visti[pu["oob"]] = true
		var passo_max: float = 0.0
		var prec := Vector2(pu["sx"], pu["sy"])
		while not pu["landed"]:
			sim.lanci.update_disc(1.0 / 60.0)
			var qui := Vector2(g.disc.x, g.disc.y)
			passo_max = maxf(passo_max, prec.distance_to(qui))
			prec = qui
		ok("%s: nessuno scatto del disco in volo o a terra" % ("fuori" if pu["oob"] else "in campo"), passo_max < 1.2, "%.2f m in un fotogramma" % passo_max)
		if pu["oob"]:
			vicino("il disco uscito si vede dov'e' caduto", 0.0, prec.distance_to(Vector2(pu["tx"], pu["ty"])), 0.01)
			for i in 30:
				sim.lanci.update_disc(1.0 / 60.0)
			vicino("poi si riparte dal segno", 0.0, Vector2(g.disc.x, g.disc.y).distance_to(Vector2(pu["spot"]["x"], pu["spot"]["y"])), 1.0)
	ok("provati un pull in campo e uno fuori", visti.size() == 2)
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
	sim.ia_lanc.do_pull(0.8, 0.0, IaLanciatore.PULL_HUM)
	ok("e il volo resta la linea retta della PWA", not g.pull.has("punti"))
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
