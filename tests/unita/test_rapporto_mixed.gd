extends Collaudo
## La regola 4-3 delle partite Mixed (solo app): a ogni meta 4 di un genere e 3 dell'altro, a turni ABBA, per te e per l'avversario.
## I cambi a mano si fanno solo tra lo stesso genere; senza l'interruttore (Open, Women, test di parita') non cambia nulla.


func area() -> String:
	return "motore"


func livello() -> String:
	return "pr"


func _club(serie: String) -> String:
	for r in FormatiLeghe.cl("IM"):
		if str(r[1]) == serie:
			return str(r[0])
	return ""


func _partita(mixed: bool) -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(77)
	var a: String = _club("A")
	var b: String = _club("B")
	sim.prep.avvia_veloce(a, b, SchermataPartitaVeloce.rosa(a, 9), SchermataPartitaVeloce.rosa(b, 7), 1, 7, 0, mixed)
	return sim


func _uomini(sim: MatchSim) -> Array:
	return [sim.t[0].filter(func(p: GiocatoreSim) -> bool: return not p.f).size(), sim.t[1].filter(func(q: GiocatoreSim) -> bool: return not Js.vero(q.ro.get("f"))).size()]


func test_rapporto_a_turni() -> void:
	var sim: MatchSim = _partita(true)
	ok("la partita Mixed accende la regola", sim.g.mixed)
	uguale("prima meta: 4 uomini e 3 donne per tutte e due", [4, 4], _uomini(sim))
	var visti: Array = []
	for n in [2, 3, 4, 5, 6]:
		sim.g.point_no = float(n)
		sim.schier.start_point(n % 2)
		visti.append(_uomini(sim))
	uguale("poi 3, 3, 4, 4, 3 uomini (ABBA)", [[3, 3], [3, 3], [4, 4], [4, 4], [3, 3]], visti)
	ok("sempre 7 in campo, senza doppioni", sim.t[0].size() == 7 and sim.rose.lineup_ids().size() == 7 and sim.t[1].size() == 7
		and sim.t[1].map(func(q: GiocatoreSim) -> Variant: return q.ro).filter(func(o: Variant) -> bool: return o != null).size() == 7)
	sim.chiudi()


func test_cambi_dello_stesso_genere() -> void:
	var sim: MatchSim = _partita(true)
	var cmd: ComandiGiocatore = ComandiGiocatore.new(sim)
	var prima: Array = sim.rose.lineup_ids()
	var uomo: GiocatoreSim = sim.t[0].filter(func(p: GiocatoreSim) -> bool: return not p.f)[0]
	var panchina: Array = sim.sq.filter(func(p: GiocatoreSim) -> bool: return not prima.has(p.id) and not (p.inj > 0.0))
	var donna: GiocatoreSim = panchina.filter(func(p: GiocatoreSim) -> bool: return p.f)[0]
	cmd.tocca_cambio(uomo.id)
	cmd.tocca_cambio(donna.id)
	uguale("un uomo non esce per una donna", prima, sim.rose.lineup_ids())
	cmd.swap_sel = null
	var altro: GiocatoreSim = panchina.filter(func(p: GiocatoreSim) -> bool: return not p.f)[0]
	cmd.tocca_cambio(uomo.id)
	cmd.tocca_cambio(altro.id)
	ok("un uomo esce per un uomo", sim.rose.lineup_ids().has(altro.id) and not sim.rose.lineup_ids().has(uomo.id))
	sim.chiudi()


func test_poche_donne() -> void:
	var sim: MatchSim = _partita(true)
	for p in sim.sq:
		if p.f and not sim.rose.lineup_ids().has(p.id):
			p.inj = 2.0
	var in_campo: Array = sim.t[0].filter(func(p: GiocatoreSim) -> bool: return p.f)
	in_campo[0].inj = 2.0
	sim.rose.fix_lineup()
	ok("senza donne in panchina si gioca lo stesso in 7, con chi c'e'", sim.rose.lineup_ids().size() == 7 and not sim.t[0].any(func(p: GiocatoreSim) -> bool: return p.inj > 0.0))
	sim.chiudi()


func test_spenta_fuori_dal_mixed() -> void:
	var sim: MatchSim = _partita(false)
	var prima: Array = [sim.rose.lineup_ids(), sim.t[1].map(func(q: GiocatoreSim) -> Variant: return q.ro)]
	sim.g.point_no = 2.0
	sim.schier.start_point(1)
	var dopo: Array = [sim.rose.lineup_ids(), sim.t[1].map(func(q: GiocatoreSim) -> Variant: return q.ro)]
	ok("senza l'interruttore la formazione non si adegua al rapporto", not sim.g.mixed and prima[0] == dopo[0] and prima[1].size() == dopo[1].size()
		and range(7).all(func(i: int) -> bool: return is_same(prima[1][i], dopo[1][i])))
	var open: MatchSim = MatchSim.new()
	open.rng = Rng.new(5)
	open.prep.avvia_veloce("BFD La Fotta Offence", "DiscoBolo", SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 9), SchermataPartitaVeloce.rosa("DiscoBolo", 7), 1, 7, 0)
	ok("le partite Open restano senza regola", not open.g.mixed)
	sim.chiudi()
	open.chiudi()
