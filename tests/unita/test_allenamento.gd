extends Collaudo
## Il campo di allenamento (Allenamento, PWA 02-campo-allenamento.js): l'avvio sul motore, i punti delle lezioni e delle sfide, la fine con la medaglia e il record, i progressi salvati.


func area() -> String:
	return "app"


func _nuova(genere: String, lezione: int = 0) -> Allenamento:
	Allenamento.percorso = "user://prova_allenamento.json"
	Salvataggi.elimina(Allenamento.percorso)
	Allenamento.carica()
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(99)
	sim.g.tick = 5.0
	var a: Allenamento = Allenamento.new()
	a.avvia(sim, genere, lezione)
	return a


func _presa(a: Allenamento, gain: float, alto: bool = false) -> void:
	var p: GiocatoreSim = a.sim.t[0][1]
	p.x = 40.0
	a.gancio("catch", 0, p, {"sx": 40.0 - gain, "high": alto, "brk": false})


func test_avvio_della_prima_lezione() -> void:
	var a: Allenamento = _nuova("tut")
	var g: StatoPartita = a.sim.g
	ok("la lezione parte: campo in gioco, disco a un tuo giocatore, senza difesa", g.drill != null and g.mode == "play" and g.holder != null and g.holder.t == 0 and g.drill["def"] == "off")
	ok("e' un allenamento: carriera ferma, niente suggerimenti spenti", g.recorded == true and g.hint == true and g.in_match)
	var q: Dictionary = a.riquadro()
	ok("l'allenatore dice la lezione e l'obiettivo", q["titolo"] == "1 · Il lancio" and q["nota"] == "Completa 3 passaggi · 0/3")
	a.sim.chiudi()


func test_lezioni_e_progressi() -> void:
	var a: Allenamento = _nuova("tut")
	_presa(a, 10.0)
	_presa(a, 10.0)
	uguale("dopo due prese la lezione non e' superata", 0, a.step)
	_presa(a, 10.0)
	uguale("tre prese superano la prima lezione", 1, a.step)
	uguale("il progresso e' salvato", 1, int(Allenamento.progressi["lv"]))
	Allenamento.carica()
	uguale("e si rilegge dal file", 1, int(Allenamento.progressi["lv"]))
	ok("la lezione 2 chiede una presa dopo la chiamata", a.step == 1 and a.riquadro()["titolo"] == "2 · Chiama il taglio")
	_presa(a, 10.0)
	uguale("una presa senza aver chiamato il compagno non conta", 0, a.cnt)
	var p: GiocatoreSim = a.sim.t[0][1]
	p.called_t = float(a.sim.g.tick) - 1.0
	_presa(a, 10.0)
	uguale("con la chiamata fresca si", 1, a.cnt)
	Salvataggi.elimina(Allenamento.percorso)
	a.sim.chiudi()


func test_sfida_precisione_fino_alla_medaglia() -> void:
	var a: Allenamento = _nuova("prec")
	for i in 10:
		_presa(a, 20.0)   # 10 + 5 a lancio, la meta e' a 100: la presa a x=40 non e' in meta
	uguale("10 lanci da 15 punti", 150, a.score)
	uguale("la sfida e' finita (il motore la chiude dopo l'attesa)", true, a.sim.g.drill["done"])
	a.gancio("end")
	ok("riquadro finale: oro e record", a.fine != null and str(a.fine["titolo"]).begins_with("Precisione: 150") and a.fine["sotto"] == "Oro" and str(a.fine["messaggio"]).begins_with("Primo risultato"))
	uguale("il record e' salvato", 150, int(Allenamento.progressi["best"]["prec"]))
	a.riprova()
	ok("riprova azzera i punti e riapre il campo", a.score == 0 and a.tries == 0 and a.fine == null and a.sim.g.drill["live"] == true)
	Salvataggi.elimina(Allenamento.percorso)
	a.sim.chiudi()


func test_sfida_difesa_e_huck() -> void:
	var a: Allenamento = _nuova("huck")
	_presa(a, 10.0)
	uguale("un huck troppo corto non da' punti ma e' una prova", [0, 1], [a.score, a.tries])
	_presa(a, 30.0)
	uguale("un huck da 30 m vale 30", 30, a.score)
	var d: Allenamento = _nuova("dif")
	d.sim.g.ctrl = d.sim.t[0][2]
	d.gancio("to", 0, d.sim.t[0][2], null)
	uguale("il recupero del difensore guidato vale 30", 30, d.score)
	d.gancio("to", 0, d.sim.t[0][3], null)
	uguale("quello di un compagno vale 10", 40, d.score)
	Salvataggi.elimina(Allenamento.percorso)
	a.sim.chiudi()
	d.sim.chiudi()
