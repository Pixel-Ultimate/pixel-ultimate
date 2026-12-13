extends Collaudo
## Il Greatest: disco che esce con un attaccante vicino. Chi e' il candidato, le due barre (presa e lancio), gli esiti, e che nei test di parita' con la PWA resti spento.


func area() -> String:
	return "motore"


func _partita(seme: int) -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(seme)
	sim.prep.avvia_veloce("BFD La Fotta Offence", "DiscoBolo", SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 9), SchermataPartitaVeloce.rosa("DiscoBolo", 7), 1, 7, 0)
	return sim


## Un disco che esce dal lato alto a x=40: il tuo attaccante 2 e' appena dentro, gli altri lontani.
func _volo(sim: MatchSim, alto: bool) -> Dictionary:
	var atk: Array = sim.t[0]
	var gp: GiocatoreSim = atk[2]
	gp.x = 38.5
	gp.y = 1.0
	for i in [3, 4, 5, 6]:
		atk[i].x = 15.0 + 6.0 * i
		atk[i].y = 15.0
	for q in sim.t[1]:
		q.x = 60.0
		q.y = 20.0
	sim.g.holder = null
	return {"sx": atk[0].x, "sy": atk[0].y, "tx": 40.0, "ty": -1.0, "t": 1.0, "T": 1.0, "H": 3.0, "high": alto, "team": 0, "thrower": atk[0], "intended": null, "sparo": false,
		"info": {}, "cat": "lan", "kind": "x", "sp": {}, "stall": 0.0, "cx": 0.0, "cy": 0.0, "e": 1.0}


func _candidati(sim: MatchSim, f: Dictionary) -> Array:
	return [sim.t[0][2], sim.t[0][3], sim.t[0][4], sim.t[0][5], sim.t[0][6]]


func test_candidato_e_spento_nella_parita() -> void:
	var sim: MatchSim = _partita(5)
	var f: Dictionary = _volo(sim, false)
	var cd: Variant = sim.greatest.candidato(f, {"x": 40.0, "y": -1.0}, _candidati(sim, f))
	ok("l'attaccante vicino al punto d'uscita e' il candidato", cd != null and cd["p"] == sim.t[0][2])
	f["tx"] = 20.0   # un disco che esce lontano da tutti
	ok("se nessuno e' vicino non c'e' Greatest", sim.greatest.candidato(f, {"x": 20.0, "y": -9.0}, _candidati(sim, f)) == null)
	RegolePwa.solo_pwa = true
	var spento: bool = not sim.greatest.prova(_volo(sim, false), {"x": 40.0, "y": -1.0}, _candidati(sim, f))
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA il Greatest non esiste", spento)
	sim.chiudi()


func test_senza_scena_si_risolve_col_caso() -> void:
	var presi: int = 0
	var persi: int = 0
	for seme in 80:
		var sim: MatchSim = _partita(1000 + seme)
		sim.g.opt["cine"] = false
		var f: Dictionary = _volo(sim, seme % 2 == 0)
		var cmp0: float = float(sim.g.st["cmp"][0])
		var preso: bool = sim.greatest.prova(f, {"x": 40.0, "y": -1.0}, _candidati(sim, f))
		if not preso:
			ok("il Greatest prende in mano il disco (seme %d)" % seme, false)
		if sim.g.flight != null and sim.g.flight.get("greatest") == true:
			presi += 1
			if float(sim.g.st["cmp"][0]) < cmp0 + 1.0 or sim.g.flight["thrower"] != sim.t[0][2]:
				ok("il rilancio parte dal giocatore che ha preso (seme %d)" % seme, false)
		else:
			persi += 1
			if not (sim.g.poss == 1 or sim.g.walk != null):
				ok("altrimenti passa il disco agli avversari (seme %d)" % seme, false)
		sim.chiudi()
	ok("senza scena il Greatest riesce a volte (%d su 80)" % presi, presi > 0)
	ok("e a volte fallisce (%d su 80)" % persi, persi > 0)


func test_le_due_barre() -> void:
	var sim: MatchSim = _partita(31)
	var ses: SessioneMotore = SessioneMotore.new(sim)
	sim.g.opt["cine"] = true
	sim.g.no_cine = false
	var f: Dictionary = _volo(sim, false)
	ok("con la scena il Greatest si apre", sim.greatest.prova(f, {"x": 40.0, "y": -1.0}, _candidati(sim, f)))
	uguale("il campo si ferma sulla scena", "cine", sim.g.mode)
	var c: Dictionary = ses.stacco.cine
	uguale("la scena e' il Greatest sul tuffo", ["greatest", "tuf", false], [c["spec"]["kind"], c["spec"]["sk"], c["spec"]["jump"]])
	uguale("si parte dalla prima barra", 1, c["stage"])
	var hw1: float = c["hw"]
	# senza tocco la prima barra vale «nessun tocco»: presa mancata e fine
	var spec: Dictionary = c["spec"]
	ok("a barra nera la presa non riesce mai", not (spec["resolve"] as Callable).call(0.0)["caught"])
	var r: Dictionary = (spec["resolve2"] as Callable).call(1.0)
	uguale("verde: lancio «verde»", "verde", r["kind"])
	uguale("giallo: lancio «giallo»", "giallo", (spec["resolve2"] as Callable).call(0.7)["kind"])
	uguale("nero: lancio «nero»", "nero", (spec["resolve2"] as Callable).call(0.0)["kind"])
	# la prima barra a verde, se la presa riesce parte la seconda barra e il giocatore non atterra
	spec["resolve"] = func(_b: float) -> Dictionary: return {"caught": true}
	var guardia: int = 0
	while c["phase"] == "aim" and c["stage"] == 1 and guardia < 400:
		ses.stacco.aggiorna(0.02)
		guardia += 1
		if not c["locked"] and c["t"] >= 0.8 and absf(float(c["pos"]) - 0.5) <= float(c["hw"]):
			ok("il tocco sul verde viene accettato", ses.stacco.tocco())
			ok("la presa riuscita si sa subito, cosi lo stacco parte al tocco", c.get("caught1") == true and float(c["lock1"]) == float(c["t"]))
	uguale("dopo la presa c'e' la seconda barra", 2, c["stage"])
	uguale("e la scena e' ancora in attesa del tocco", "aim", c["phase"])
	ok("la seconda barra e' libera di nuovo", not c["locked"])
	ok("la seconda barra usa il verde calcolato sul Lancio", c["hw"] == c["hw2"] and String(c["stat_txt"]).begins_with("Lancio") and hw1 == c["hw1"])
	var prima: float = float(c["bar0"])
	ok("la seconda barra parte dopo la prima", prima > 0.0)
	# nessun tocco sulla seconda barra: si risolve da sola e la scena si chiude
	var applicato: Array = []
	var fin_apply: Callable = spec["apply"]
	spec["apply"] = func(o: Dictionary) -> void:
		applicato.append(o)
		fin_apply.call(o)
	guardia = 0
	while sim.g.mode == "cine" and guardia < 800:
		ses.stacco.aggiorna(0.02)
		guardia += 1
	uguale("la scena finisce e l'esito si applica una volta", 1, applicato.size())
	ok("senza tocco il lancio e' nero", applicato[0]["kind"] == "nero")
	uguale("il gioco riparte", "play", sim.g.mode)
	ses.chiudi()


func test_salta_la_scena_non_si_blocca() -> void:
	var sim: MatchSim = _partita(77)
	var ses: SessioneMotore = SessioneMotore.new(sim)
	sim.g.opt["cine"] = true
	sim.g.no_cine = false
	var f: Dictionary = _volo(sim, true)
	sim.greatest.prova(f, {"x": 40.0, "y": -1.0}, _candidati(sim, f))
	var spec: Dictionary = ses.stacco.cine["spec"]
	spec["resolve"] = func(_b: float) -> Dictionary: return {"caught": true}
	uguale("la scena e' sul salto", "sal", spec["sk"])
	ses.stacco.salta()
	ok("«Salta» chiude le due barre e il gioco riparte", ses.stacco.cine == null and sim.g.mode == "play")
	ses.chiudi()


func test_il_raggio_non_cambia_con_la_difficolta() -> void:
	var trovati: Array = []
	for lvl in 4:
		var sim: MatchSim = _partita(5)
		sim.g.lvl = [0.0, float(lvl)]
		var f: Dictionary = _volo(sim, false)
		sim.t[0][2].y = 3.0   # a circa 2,8 m oltre la portata: dentro i 3 m a ogni difficolta' (la difficolta' agisce solo sulle barre)
		trovati.append(sim.greatest.candidato(f, {"x": 40.0, "y": -1.0}, _candidati(sim, f)) != null)
		sim.chiudi()
	uguale("l'attaccante a 3 m dalla portata lo prova a tutte le difficolta'", [true, true, true, true], trovati)
