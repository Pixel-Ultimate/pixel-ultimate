extends Collaudo
## La partita veloce con le squadre vere (Preparazione.avvia_veloce, PWA startQuick): lo stato dopo l'avvio e lo stesso avvio con lo stesso seme.


func area() -> String:
	return "motore"


func _avvia(d: int, lunghezza: int, inizia: int) -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(4242)
	sim.prep.avvia_veloce("BFD La Fotta Offence", "DiscoBolo", SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 9), SchermataPartitaVeloce.rosa("DiscoBolo", 7), d, lunghezza, inizia)
	return sim


func test_stato_dopo_l_avvio() -> void:
	var sim: MatchSim = _avvia(2, 9, 1)
	var g: StatoPartita = sim.g
	uguale("nome della tua squadra", "BFD La Fotta Offence", g.my_name)
	uguale("nome dell'avversaria", "DiscoBolo", g.opp_name)
	vicino("mete per vincere", 9.0, g.target)
	uguale("difficolta' (Difficile)", [0.0, 2.0], g.lvl)
	vicino("bonus degli avversari (Difficile = +4)", 4.0, g.opp_plus)
	ok("la partita e' in corso e tocca all'avversaria in attacco", g.in_match and g.next_rec == 1.0 and g.start_rec == 1.0)
	uguale("sette in campo per squadra", [7, 7], [sim.t[0].size(), sim.t[1].size()])
	ok("l'identita' tattica dell'avversaria c'e'", g.idn.size() == 2 and g.idn[1] != null)
	var facile: MatchSim = _avvia(0, 7, 0)
	ok("in Facile ci sono i suggerimenti e le linee dei tagli; in Difficile no", facile.g.hint and facile.g.routes and not g.hint and not g.routes)
	facile.chiudi()
	var durata_errata: MatchSim = _avvia(0, 4, 0)
	vicino("una durata non valida diventa quella predefinita", 7.0, durata_errata.g.target)
	durata_errata.chiudi()
	sim.chiudi()


func test_stesso_seme_stessa_partita() -> void:
	var a: MatchSim = _avvia(1, 7, 0)
	var b: MatchSim = _avvia(1, 7, 0)
	var uguali: bool = true
	for i in 7:
		if a.t[0][i].name != b.t[0][i].name or a.t[1][i].x != b.t[1][i].x or a.t[0][i].y != b.t[0][i].y:
			uguali = false
	ok("stesso seme, stessi giocatori e stesse posizioni", uguali)
	a.chiudi()
	b.chiudi()


## Le rose estere segnano l'età stimata («ae») con un numero, non con un booleano: la squadra deve nascere lo stesso (prima il confronto interrompeva
## la creazione e in campo mancava la tua squadra).
func test_squadra_estera_con_eta_stimata_in_campo() -> void:
	var rosa: Array = SchermataPartitaVeloce.rosa("Wall City", 9)
	ok("la rosa di prova ha giocatori con l'età stimata numerica", rosa.any(func(o: Dictionary) -> bool: return o.get("ae") is int or o.get("ae") is float))
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(77)
	sim.prep.avvia_veloce("Wall City", "BFD La Fotta Offence", rosa, SchermataPartitaVeloce.rosa("BFD La Fotta Offence", 7), 0, 7, 0)
	uguale("sette in campo per squadra", [7, 7], [sim.t[0].size(), sim.t[1].size()])
	ok("l'età stimata arriva ai giocatori", sim.sq.any(func(p: GiocatoreSim) -> bool: return p.ae != null))
	sim.chiudi()
