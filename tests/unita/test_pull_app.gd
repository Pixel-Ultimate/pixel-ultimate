extends Collaudo
## Il pull nell'app (docs/DIFFERENZE-NOTE.md): un buon pull, piu' lungo, resta piu' in aria (difensori piu' vicini all'arrivo), conta la bravura di chi lo tira e,
## per chi gioca, salendo di difficolta' le barre corrono di piu' e l'errore cresce. Nelle prove di parita' tutto resta come nella PWA.


func area() -> String:
	return "motore"


func livello() -> String:
	return "rapido"


func _sessione() -> SessioneMotore:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(3)
	sim.prep.avvia_veloce("BFD La Fotta Offence", "DiscoBolo", SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 9), SchermataPartitaVeloce.rosa("DiscoBolo", 7), 1, 7, 0)
	return SessioneMotore.new(sim)


## Secondi in aria, in media, di un pull con questa carica tirato da un giocatore con questa bravura.
func _in_aria(sim: MatchSim, carica: float, bravura: float) -> float:
	var somma: float = 0.0
	sim.rng = Rng.new(41)
	for i in 60:
		sim.schier.place_teams(1)
		sim.g.puller.s["spa"] = bravura
		sim.g.puller.s["lan"] = bravura
		sim.ia_lanc.do_pull(carica, 0.0 if sim.punto.dir_of(int(sim.g.pull_team)) > 0.0 else PI)
		somma += float(sim.g.pull["T"])
	return somma / 60.0


func test_tempo_in_aria() -> void:
	var sim: MatchSim = _sessione().sim
	sim.vento.set_wind(0.0, 0.0)
	var corto: float = _in_aria(sim, 0.45, 60.0)
	var buono: float = _in_aria(sim, 0.8, 60.0)
	ok("un buon pull resta in aria piu' di uno corto", buono > corto * 1.15, "%.2f s contro %.2f s" % [buono, corto])
	ok("la durata tiene il ritmo della partita", buono > 3.2 and buono < 4.4, "%.2f s" % buono)
	var debole: float = _in_aria(sim, 0.8, 35.0)
	var forte: float = _in_aria(sim, 0.8, 95.0)
	ok("chi e' piu' bravo tiene il pull piu' in aria", forte > buono and buono > debole, "%.2f, %.2f, %.2f s" % [debole, buono, forte])
	sim.chiudi()


func test_pull_e_difficolta() -> void:
	var ses: SessioneMotore = _sessione()
	var g: StatoPartita = ses.sim.g
	var passi: Array = []
	for lv in 4:
		g.lvl = [g.lvl[0] if g.lvl.size() > 0 else 0, lv]
		passi.append(ses.comandi.pm_spd())
	ok("salendo di difficolta' le barre del pull corrono di piu'", passi[0] < passi[1] and passi[1] < passi[2] and passi[2] < passi[3], str(passi))
	RegolePwa.solo_pwa = true
	g.lvl = [g.lvl[0], 3]
	var pwa: float = ses.comandi.pm_spd()
	RegolePwa.solo_pwa = false
	ok("come nella PWA nelle prove di parita'", is_equal_approx(pwa, ComandiGiocatore.PM_SPD[3]))
	ses.chiudi()


func test_corsa_pull() -> void:
	var ses := _sessione()
	var sim := ses.sim
	for squadra in sim.t:
		var p: GiocatoreSim = squadra[0]
		var base := sim.mov.vmax_of(p)
		var acc := sim.mov.acc_of(p)
		sim.g.pull = {"landed": false}
		ok("Corsa sul pull per entrambi i lati", is_equal_approx(sim.mov.vmax_of(p), base * 1.05) and is_equal_approx(sim.mov.acc_of(p), acc * 1.05))
		p.x = 40
		p.vx = 0
		p.vy = 0
		sim.mov.move_to(p, 80, p.y, 0.1)
		ok("Accelerazione effettiva sul pull", is_equal_approx(p.vx, acc * 0.105))
		sim.g.pull = null
		ok("Fine pull, ritmo normale", sim.mov.vmax_of(p) == base and sim.mov.acc_of(p) == acc)
	ses.chiudi()
