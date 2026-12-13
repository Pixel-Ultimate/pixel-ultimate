extends Collaudo
## I consigli nella partita vera: compaiono quando capita la situazione, fermano il gioco finche' il giocatore tocca lo schermo, e il tocco vale gia'
## come inizio del gesto suggerito (per il pull, a tempo, fa solo ripartire). Ognuno si vede una volta; «Niente consigli» li spegne tutti.

const PROVA: String = "user://prova_consigli.json"


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _tocco(p: PartitaApp, pos: Vector2, premuto: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = premuto
	p._input(e)


func test_consigli_in_partita() -> void:
	Salvataggi.elimina(PROVA)
	PrimiPassi.percorso = PROVA
	PrimiPassi.carica()
	PartitaApp.veloce = {}
	var p: PartitaApp = (load("res://app/partita/partita.tscn") as PackedScene).instantiate() as PartitaApp
	albero.root.add_child(p)
	p.set_process(false)   # i fotogrammi li da' la prova
	await albero.process_frame
	var c: ConsigliPartita = p.consigli
	ok("nella partita giocata ci sono i consigli, non le prove guidate", c != null and p.primi == null)
	if c == null:
		p.queue_free()
		return
	var sim: MatchSim = p.sim
	var g: StatoPartita = sim.g
	var centro: Vector2 = p.get_viewport_rect().size / 2.0
	# il pull: il gioco si ferma, il tocco fa solo ripartire (l'indicatore fermo verrebbe fermato dove sta)
	g.mode = "ready"
	g.pull = null
	g.pull_team = 0
	if g.puller == null:
		g.puller = sim.t[0][0]
	c.fotogramma(true, false)
	ok("coi Suggerimenti spenti non compaiono", not c.attivo())
	c.fotogramma(true, true)
	ok("al pull compare il consiglio e il gioco si ferma", c.attivo() and str(c.attuale["id"]) == "pull" and g.paused == true)
	await albero.process_frame
	ok("il riquadro e' in vista, con «Niente consigli»", p.pannello_primi.find_child("niente_consigli", true, false) != null)
	p.sessione.comandi.pull_tick()
	var indicatore: String = str(p.sessione.comandi.pm)
	_tocco(p, centro, true)
	_tocco(p, centro, false)
	ok("un tocco lo toglie e fa ripartire, senza avviare il pull", not c.attivo() and g.paused != true and str(p.sessione.comandi.pm) == indicatore)
	c.fotogramma(true, true)
	ok("un consiglio visto non si ripete", not c.attivo())
	# il disco in mano: il tocco che fa ripartire e' gia' l'inizio del passaggio
	g.auto = true
	for i in 3600:
		if g.mode == "play" and g.holder != null and g.holder.t == 0 and g.flight == null and g.freeze <= 0.0 and g.pull == null:
			break
		sim.punto.update(1.0 / 60.0)
	g.auto = false
	g.walk = null
	g.zoom_hold = null
	g.stall_t = 0.0
	ok("si arriva al disco in mano", g.mode == "play" and g.holder != null and g.holder.t == 0)
	c.fotogramma(true, true)
	ok("col disco in mano compare il consiglio sul passaggio", c.attivo() and str(c.attuale["id"]) == "throw" and g.paused == true)
	_tocco(p, centro, true)
	ok("il tocco sul campo fa ripartire e comincia la mira", not c.attivo() and g.paused != true and p.gesti.drag != null)
	p.gesti.annulla(0)
	# i consigli che dipendono da quello che e' successo prima
	g.st["cmp"][0] = 0   # nella simulazione per arrivare al disco qualche passaggio c'e' gia' stato
	g.holder.x = Campo.FIELD_L / 2.0   # lontano dalla meta: niente consiglio sul segnare
	ok("il taglio aspetta il primo passaggio completato", c.situazione() == "", c.situazione())
	g.st["cmp"][0] = 1
	ok("dopo il primo passaggio si suggerisce il taglio", c.situazione() == "calls", c.situazione())
	g.stall_t = ConsigliPartita.STALL_CONSIGLIO + 1.0
	ok("con lo stall alto conta prima lo stall", c.situazione() == "stall")
	g.auto = true
	ok("mentre simula il computer non compaiono", c.situazione() == "")
	g.auto = false
	c.fotogramma(true, true)
	ok("niente seconda finestra sullo stesso possesso", not c.attivo())
	var portatore: GiocatoreSim = g.holder
	g.holder = null
	c.fotogramma(true, true)
	g.holder = portatore
	# «Niente consigli» li spegne tutti, e cio' che si e' visto resta sul dispositivo
	c.fotogramma(true, true)
	await albero.process_frame
	var tasto: Button = p.pannello_primi.find_child("niente_consigli", true, false) as Button
	ok("«Niente consigli» copre i tocchi del campo solo dov'e' il tasto", tasto != null and p.pannello_primi.copre(tasto.get_global_rect().get_center()) and not p.pannello_primi.copre(centro))
	if tasto != null:
		tasto.pressed.emit()
	ok("«Niente consigli» li spegne e fa ripartire", not c.attivo() and g.paused != true and not ConsigliPartita.da_fare(true))
	PrimiPassi.carica()
	ok("i consigli visti restano sul dispositivo", PrimiPassi.spento and PrimiPassi.consigli.has("pull") and PrimiPassi.consigli.has("throw") and PrimiPassi.consigli.has("stall"))
	PrimiPassi.azzera()
	ok("riaccendere i Suggerimenti li fa rivedere", PrimiPassi.consigli.is_empty() and ConsigliPartita.da_fare(true))
	# un file di prima (senza la voce dei consigli) si legge con nessun consiglio visto
	Salvataggi.scrivi("primi_passi", PROVA, {"d": ["goal"], "off": 0}, PrimiPassi.SALVATAGGIO_V)
	PrimiPassi.carica()
	ok("un salvataggio di prima vale «nessun consiglio visto»", PrimiPassi.consigli.is_empty() and PrimiPassi.fatti == ["goal"])
	p.queue_free()
	await albero.process_frame
	Salvataggi.elimina(PROVA)
	PrimiPassi.percorso = PrimiPassi.PERCORSO
	PrimiPassi.carica()

