extends Collaudo
## Gli indicatori delle serie sotto i giocatori (stella del lancio, lineette in movimento dell'atletica) e, in partita,
## compaiono sotto chi e' in serie (PWA: 20-ui/02b-serie-atletica.js e drawPlayers).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_chiamate_di_disegno() -> void:
	# scelta dell'app (docs/DIFFERENZE-NOTE.md): lancio = stella (come la PWA), atletica = solo lineette che si muovono; da fermo l'atletica non disegna niente
	var ferma: RegistratorePittore = RegistratorePittore.new(null)
	SerieATerra.atletica(ferma, 50, 50, 0.0, 0.0, 2.0)
	ok("la serie atletica da fermi non disegna niente", ferma.chiamate.is_empty())
	var corsa: RegistratorePittore = RegistratorePittore.new(null)
	SerieATerra.atletica(corsa, 50, 50, 5.0, 0.0, 2.0)
	var altra: RegistratorePittore = RegistratorePittore.new(null)
	SerieATerra.atletica(altra, 50, 50, 5.0, 0.0, 3.0)
	ok("correndo sono lineette, e si muovono a ogni passo", corsa.chiamate.size() == 15 and corsa.chiamate != altra.chiamate, str(corsa.chiamate.size()))
	var calda: RegistratorePittore = RegistratorePittore.new(null)
	SerieATerra.lancio(calda, 50, 50, true)
	var fredda: RegistratorePittore = RegistratorePittore.new(null)
	SerieATerra.lancio(fredda, 50, 50, false)
	ok("la serie di lancio e' la stella, dello stesso disegno ma di colore diverso", calda.chiamate.size() > 0 and calda.chiamate.size() == fredda.chiamate.size() and calda.chiamate != fredda.chiamate)


func test_ordine_in_campo() -> void:
	var a: GiocatoreSim = GiocatoreSim.new()
	var b: GiocatoreSim = GiocatoreSim.new()
	var c: GiocatoreSim = GiocatoreSim.new()
	a.y = 5.5
	b.y = 5.5
	c.y = 5.4
	var tutti: Array = [a, b, c]
	NodoOmino.ordina_in_campo(tutti)
	ok("a parità di profondità si mantiene l’ordine delle formazioni", tutti == [c, a, b])


func test_in_partita() -> void:
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	for i in 10:
		await albero.process_frame
	var sim: MatchSim = p.get("sim")
	var vista: VistaPartita = p.get("vista")
	var chi: Array = sim.t[0].filter(func(q: GiocatoreSim) -> bool: return vista.omini.nodi.has(q) and (vista.omini.nodi[q] as NodoOmino).visible)
	ok("ci sono giocatori sullo schermo", not chi.is_empty())
	if not chi.is_empty():
		var q: GiocatoreSim = chi[0]
		q.hot = true
		for i in 3:
			await albero.process_frame
		var nodo: NodoOmino = vista.omini.nodi[q]
		ok("chi e' in serie ha la sua posa con la stella, ridisegnata a ogni fotogramma", typeof(nodo.chiave) == TYPE_STRING and nodo.chiave == "serie", str(nodo.chiave))
		q.hot = false
		for i in 3:
			await albero.process_frame
		ok("finita la serie si torna alle pose riusate", typeof(nodo.chiave) != TYPE_STRING, str(nodo.chiave))
	p.queue_free()
	await albero.process_frame


func test_figure_dei_primi_passi() -> void:
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	for i in 5:
		await albero.process_frame
	var figure: Array = p.call("_figure_serie")
	var pannello: PannelloPrimi = PannelloPrimi.new()
	albero.root.add_child(pannello)
	pannello.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pannello.size = Vector2(844, 390)
	pannello.mostra("Primi passi · 1 di 16", "Le serie", "Testo", "", "Capito", false, figure)
	await albero.process_frame
	var fila: Node = pannello.find_child("figure", true, false)
	ok("il passo «Le serie» ha tre figure con la didascalia", fila != null and fila.get_child_count() == 3 and TestiManuale.passi().any(func(x: Dictionary) -> bool: return x["id"] == "streaks"))
	pannello.queue_free()
	p.queue_free()
	await albero.process_frame
