extends Collaudo
## Ciclo di vita del motore: una partita (MatchSim e i suoi sistemi si tengono a vicenda) dopo chiudi() non lascia oggetti in memoria.
## Nel gioco si gioca una partita dopo l'altra: un ciclo di riferimenti dimenticato farebbe crescere la memoria a ogni partita.


func area() -> String:
	return "motore"


func _una_partita(fotogrammi: int) -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(5)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "vita-A"), GenerazioneRose.make_roster(60, "vita-B"), {"rec": 0, "lvl": 1, "hero": 2})
	for i in fotogrammi:
		sim.punto.update(1.0 / 60.0)
		if sim.g.mode == "half":
			sim.punto.start_second_half()
	sim.chiudi()


func test_nessuna_perdita_dopo_chiudi() -> void:
	_una_partita(60)   # la prima volta si caricano gli script: non conta
	var prima: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for k in 3:
		_una_partita(1200)
	var dopo: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	ok("tre partite giocate e chiuse non lasciano oggetti in memoria", dopo <= prima, "oggetti prima %d, dopo %d" % [prima, dopo])


## Contratto C4: la partita giocata (SessioneMotore con comandi, scene a tempo e replay, rigiocata da una registrazione vera) dopo chiudi() non
## lascia oggetti in memoria, nemmeno a meta' partita (chi esce dalla partita con la pausa).
func _una_partita_giocata(p: Dictionary, fotogrammi: int) -> void:
	var sessione: SessioneMotore = SessioneMotore.new(StatoMotore.carica(p["stato"]))
	var rip: RiproduttoreIngressi = RiproduttoreIngressi.new(sessione)
	var fr: Array = RiproduttoreIngressi.espandi(p["fotogrammi"])
	for i in mini(fotogrammi, fr.size()):
		rip.esegui(fr[i])
	sessione.chiudi()


func test_partita_giocata_chiusa() -> void:
	var partite: Array = Riferimenti.carica("comandi")["partite"]
	_una_partita_giocata(partite[0], 30)   # la prima volta si caricano gli script: non conta
	var prima: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for p in partite:
		_una_partita_giocata(p, 2500)
	var dopo: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	ok("%d partite giocate (comandi, scene, replay) chiuse con SessioneMotore.chiudi() non lasciano oggetti in memoria" % partite.size(), dopo <= prima, "oggetti prima %d, dopo %d" % [prima, dopo])


func _chiudi_con_stacco_e_clone() -> bool:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "vita-C"), GenerazioneRose.make_roster(60, "vita-D"), {"rec": 0, "lvl": 1, "hero": 2})
	var sessione: SessioneMotore = SessioneMotore.new(sim)
	sim.ganci.toast = func(_t: String, _b: Variant = 0, _e: Variant = null) -> void: pass
	sim.g.dec = [null, null]
	sim.eroi.clone_make(sim.t[0][0])
	sessione.stacco.inizia({"kind": "jump", "a": sim.t[0][0], "d": sim.t[1][0], "resolve": func(_b: float) -> void: pass, "apply": func(_o: Variant) -> void: pass})
	var st: Stacco = sessione.stacco
	sessione.chiudi()
	return st.cine == null and not sim.ganci.acceso(&"toast") and not sim.ganci.acceso(&"cine") and sim.g.dec == null


func test_chiusura_completa_stacco_e_clone() -> void:
	ok("chiudi() azzera stacco, ganci e cloni", _chiudi_con_stacco_e_clone())
	var prima: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for k in 5:
		_chiudi_con_stacco_e_clone()
	var dopo: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	ok("chiudere con stacco aperto e clone attivo non lascia oggetti in memoria", dopo <= prima, "oggetti prima %d, dopo %d" % [prima, dopo])


func test_cambio_rose_nella_stessa_sessione() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(590)
	sim.prep.init_teams()
	var attacco: WeakRef = weakref(sim.t[0][0])
	var difesa: WeakRef = weakref(sim.t[1][0])
	sim.t[1][0].mark = sim.t[0][0]
	sim.t[0][0].mk_a = sim.t[1][0]
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "altra-A"), GenerazioneRose.make_roster(60, "altra-B"), {"rec": 0, "lvl": 1})
	ok("al cambio di entrambe le rose i vecchi marcatori vengono rilasciati", attacco.get_ref() == null and difesa.get_ref() == null)
	sim.chiudi()
