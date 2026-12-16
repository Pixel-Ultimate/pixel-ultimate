extends Collaudo
## La difficolta' Dinamica in una carriera vera: la partita parte col livello del contatore (IA, bonus delle avversarie), alla fine il contatore si muove
## e la frase arriva al pannello di fine partita; conta la difficolta' con cui la partita e' cominciata; la simulata muove il contatore come una giocata;
## la partita dopo, a difficolta' fissa, non si porta dietro la Dinamica; una stagione in Dinamica non da' riconoscimenti.


func area() -> String:
	return "carriera"


func livello() -> String:
	return "pr"


func _carriera(punti: int) -> StatoCarriera:
	var ctx: ContestoCarriera = ContestoCarriera.new(77)
	var sv: StatoCarriera = AvvioCarriera.avvia("BFD La Fotta Offence", ctx, {"coach": null})
	sv.d["diff"] = Forza.DYN
	sv.d["dynP"] = punti
	sv.d["len"] = 7
	sv.d["help"] = true
	return sv


func test_partita_giocata() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(78)
	var sv: StatoCarriera = _carriera(5)   # Medio, 2 tacche su 3
	Forza.dyn_aggiorna(sv, 7, 7, 6)
	Forza.dyn_aggiorna(sv, 7, 7, 5)
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(5)
	PartitaCarriera.avvia(sv, ctx, sim)
	var g: StatoPartita = sim.g
	var l: float = 5.0 / 3.0
	ok("la partita parte al livello del contatore", is_equal_approx(g.lvl_dyn, l) and g.lvl[1] == 1.0 and is_equal_approx(g.opp_plus, Difficolta.plus(l)), "%s %s %s" % [g.lvl_dyn, g.lvl, g.opp_plus])
	ok("l'IA avversaria usa la riga interpolata", sim.punto.aik(1) == Difficolta.riga_ai(l) and sim.punto.aik(0) == Punto.DIFF_AI[0])
	ok("aiuti e traiettorie come il livello intero (Medio)", g.routes and not g.hint and not g.xtr)
	uguale("il livello d'inizio resta nei dati della partita (anche per la sospensione)", 5, sim.dati_iniziali.get("dynP"))
	sv.d["diff"] = "xtr"   # cambiata a partita in corso: vale dalla prossima
	g.score = [7.0, 5.0]
	var fin: Dictionary = PartitaCarriera.chiudi(sv, ctx, sim)
	uguale("vinta 7-5: una tacca, e si sale a Difficile", 6, sv.d["dynP"])
	uguale("il pannello di fine partita riceve la frase", "Difficoltà dinamica: sali a Difficile.", fin.get("dyn"))
	ok("la difficolta' scelta durante la partita resta", sv.d["diff"] == "xtr")
	var dopo: MatchSim = MatchSim.new()
	dopo.rng = Rng.new(6)
	PartitaCarriera.avvia(sv, ctx, dopo)
	ok("la partita dopo, a Estrema fissa, non ha la Dinamica", dopo.g.lvl_dyn == -1.0 and dopo.g.ai_dyn.is_empty() and dopo.g.lvl[1] == 3.0 and dopo.g.xtr)
	dopo.g.score = [7.0, 0.0]
	var fin2: Dictionary = PartitaCarriera.chiudi(sv, ctx, dopo)
	ok("e non muove il contatore", sv.d["dynP"] == 6 and not fin2.has("dyn"))
	sim.chiudi()
	dopo.chiudi()


func test_partita_simulata() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(79)
	var sv: StatoCarriera = _carriera(Forza.DYN_MAX)
	Forza.dyn_aggiorna(sv, 7, 0, 7)
	Forza.dyn_aggiorna(sv, 7, 2, 7)
	var r: Dictionary = PartitaCarriera.simula(sv, ctx)
	var atteso: int = Forza.DYN_MAX - (1 if r["win"] else 2)
	ok("la simulata muove il contatore come una giocata", not r.is_empty() and sv.d["dynP"] == atteso, "%d-%d -> %s" % [r.get("su"), r.get("so"), sv.d["dynP"]])
	ok("e manda la frase solo se cambia il livello", (str(r["dyn"]) == "") == (atteso == Forza.DYN_MAX), str(r["dyn"]))


func test_niente_riconoscimenti() -> void:
	var sv: StatoCarriera = _carriera(9)
	uguale("in Dinamica la difficolta' dei riconoscimenti e' la Dinamica", Forza.DYN, RiconoscimentiApp.difficolta(sv))
	ok("e non si assegna niente", not RiconoscimentiApp.carriera(sv, "ita_a"))
	sv.d["diff"] = "xtr"
	sv.d["diffMin"] = {"s": sv.season, "k": Forza.DYN}
	uguale("tornati a Estrema, la stagione in cui hai usato la Dinamica resta senza", Forza.DYN, RiconoscimentiApp.difficolta(sv))
	sv.d["season"] = sv.season + 1
	uguale("dalla stagione dopo conta Estrema", "xtr", RiconoscimentiApp.difficolta(sv))
