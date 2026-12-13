extends Collaudo
## Il pull nell'app (docs/DIFFERENZE-NOTE.md): un buon pull resta piu' in aria (difensori piu' vicini all'arrivo), conta la bravura di chi lo tira e,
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


func test_tempo_in_aria() -> void:
	var sim: MatchSim = MatchSim.new()
	var p: GiocatoreSim = GiocatoreSim.new()
	p.s = {"spa": 60.0, "lan": 60.0}
	var aria: Array = range(4).map(func(q: int) -> float: return sim.ia_lanc.tempo_in_aria(q, p))
	ok("piu' e' buono il pull, piu' resta in aria", aria[0] < aria[1] and aria[1] < aria[2] and aria[2] < aria[3], str(aria))
	ok("un brick resta meno in aria di oggi, un gran pull il 30% in piu'", aria[0] < 1.0 and is_equal_approx(aria[3], 1.3), str(aria))
	var forte: GiocatoreSim = GiocatoreSim.new()
	forte.s = {"spa": 95.0, "lan": 90.0}
	var debole: GiocatoreSim = GiocatoreSim.new()
	debole.s = {"spa": 30.0, "lan": 35.0}
	ok("chi e' piu' bravo tiene il pull piu' in aria", sim.ia_lanc.tempo_in_aria(2, forte) > sim.ia_lanc.tempo_in_aria(2, p) and sim.ia_lanc.tempo_in_aria(2, debole) < sim.ia_lanc.tempo_in_aria(2, p))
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
