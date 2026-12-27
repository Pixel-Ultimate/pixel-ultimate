extends Collaudo
## Stessa posizione per il disegno su telefono e per il comando del giocatore.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_tocco_nel_tuffo_conteso() -> void:
	# Anche se il test parte per primo, _ready deve precedere set_process(false).
	await albero.process_frame
	PartitaApp.misura = true
	var partita: PartitaApp = (load(Navigazione.PARTITA) as PackedScene).instantiate()
	albero.root.add_child(partita)
	partita.set_process(false)
	PartitaApp.misura = false
	await albero.process_frame
	var vista: VistaPartita = partita.vista
	vista.stacchi_mobili = true
	vista.cam.dimensioni(480, 216, 14)
	var a: GiocatoreSim = vista.sim.t[0][0]
	var d: GiocatoreSim = vista.sim.t[1][0]
	var stacco: Stacco = partita.sessione.stacco
	stacco.inizia({"kind": "dive2", "a": a, "d": d, "diver": a, "att": true,
		"timing": true, "fixed": "att", "apply": func(_esito: Variant) -> void: pass})
	vista.cine = stacco.cine
	vista.cine.hw = 0.02499
	vista.cine.sp = 2.0
	var barra: BarraStacco = vista.barra_stacco
	var fondo: StratoStaccoFondo = vista.strato_stacco_fondo
	var disegni: Array = [0, 0]
	fondo.draw.connect(func() -> void: disegni[0] += 1)
	barra.cursore.draw.connect(func() -> void: disegni[1] += 1)
	var allineato: bool = true
	var pose: int = 0
	for i in range(1, 64):
		stacco.aggiorna(1.0 / 60.0)
		vista.aggiorna()
		await albero.process_frame
		if i == 47:
			partita.sessione.comando("stacco_tocco")
			ok("prima del via il tocco è ignorato", not vista.cine.locked and partita.fase_profilazione() == "scena_laterale")
		if i >= 48:
			pose += vista._paralleli._lavoro.size()
			allineato = allineato and barra.cursore.position.x == Js.arrotonda(130.0 + 221.0 * vista.cine.pos)
			allineato = allineato and barra._verde == (absf(vista.cine.pos - 0.5) <= vista.cine.hw)
	ok("il cursore segue il motore a ogni fotogramma", barra.is_visible_in_tree() and allineato)
	uguale("la barra attiva ha una misura distinta", "barra_presa", partita.fase_profilazione())
	uguale("nessuna posa nuova nella finestra di tocco", 0, pose)
	uguale("la tribuna si compone in due passaggi e il cursore si disegna una volta sola", [2, 1], disegni)
	ok("tribuna e fascia avanzano con passi diversi", fondo.position.x < 0 and fondo._fascia.position.x < 0)
	vicino("al centro del verde", 0.5, vista.cine.pos)
	partita.sessione.comando("stacco_tocco")
	stacco.aggiorna(1.0 / 30.0)
	vista.aggiorna()
	await albero.process_frame
	ok("il tocco blocca la posizione e lascia il disegno all'esito", vista.cine.locked and not barra.visible)
	vicino("il cursore resta al centro", 0.5, vista.cine.pos)
	uguale("bonus pieno", 1.0, vista.cine.bonus)
	stacco.salta()
	vista.cine = null
	vista.aggiorna()
	ok("alla ripresa sparisce la scena", not vista.strato_stacco.visible)
	partita.queue_free()
	await albero.process_frame


func test_seconda_barra_e_ridimensionamento() -> void:
	var barra: BarraStacco = BarraStacco.new()
	albero.root.add_child(barra)
	var c: Dictionary = {"spec": {"kind": "greatest"}, "pos": 0.5, "hw": 0.03, "yw": 0.09, "stage": 1}
	barra.aggiorna(c, 480, 216)
	uguale("prima istruzione", "PRENDI IL DISCO!", barra._testo)
	c.stage = 2
	c.pos = 0.0
	c.hw = 0.06
	barra.aggiorna(c, 400, 200)
	uguale("seconda istruzione", "LANCIA AL COMPAGNO!", barra._testo)
	ok("riparte da sinistra con la nuova zona verde", barra.cursore.position.x == 108 and not barra._verde and barra._hw == c.hw)
	barra.free()


func test_probabilita_tuffo_laterale() -> void:
	vicino("nero o nessun tocco", 0.0, Prese.probabilita_tuffo(0.0))
	vicino("bordo esterno giallo", 0.4, Prese.probabilita_tuffo(0.5))
	vicino("metà giallo", 0.6, Prese.probabilita_tuffo(0.75))
	vicino("giallo vicino al verde", 0.7992, Prese.probabilita_tuffo(0.999))
	vicino("verde", 0.9, Prese.probabilita_tuffo(1.0))


func test_duello_pesi_e_tempismo() -> void:
	vicino("peso posizione", 35.0, Prese.punti_duello(1, 0, 0))
	vicino("peso statistica", 35.0, Prese.punti_duello(0, 1, 0))
	vicino("peso precisione", 30.0, Prese.punti_duello(0, 0, 1))
	var centro := Vector3(0.5, 0.7, Stacco.precisione_duello(0, 0.03, 0.06))
	var bordo := Vector3(0.5, 0.7, Stacco.precisione_duello(0.03, 0.03, 0.06))
	var nero := Vector3(1, 1, Stacco.precisione_duello(0.2, 0.03, 0.06))
	uguale("verde centrale batte verde esterno", "att", Prese.vincitore_duello(centro, bordo))
	uguale("stessa regola in difesa", "def", Prese.vincitore_duello(bordo, centro))
	uguale("nessun blocco sul nero", "att", Prese.vincitore_duello(bordo, nero))
	uguale("entrambi fuori tempo", "nessuno", Prese.vincitore_duello(nero, nero))
	uguale("parità assoluta", "nessuno", Prese.vincitore_duello(centro, centro))
	uguale("la posizione può compensare il tempismo", "def", Prese.vincitore_duello(centro, Vector3(1, 0.7, 0.6)))


func test_due_barre_con_un_solo_esito() -> void:
	var sim := MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "A"), GenerazioneRose.make_roster(60, "B"), {"rec": 1, "lvl": 1})
	var ses := SessioneMotore.new(sim)
	var st := ses.stacco
	ses.abilita_duello_locale()
	var esiti := []
	var spec := {"kind": "jump", "duello": true, "a": sim.t[0][0], "d": sim.t[1][0],
		"resolve": func(a: float, d: float) -> String: return "att" if a > d else "def",
		"apply": func(esito: String) -> void: esiti.append(esito)}
	st.inizia(spec)
	st.aggiorna(1.0)
	st.cine.pos = 0.5
	ok("prima barra bloccata", ses.tocco_duello(0, st.id_scena) and not ses.tocco_duello(0, st.id_scena))
	st.aggiorna(0.6)
	st.salta()
	ok("la scena attende il secondo tocco", sim.g.mode == "cine" and st.cine.phase == "aim")
	var seconda: Dictionary = st.vista_lato(1)
	seconda.pos = 0.0
	ok("secondo tocco indipendente", ses.tocco_duello(1, st.id_scena))
	st.aggiorna(0.5)
	ok("esito condiviso", st.cine.out == "att" and seconda.out == "att")
	st.aggiorna(1.5)
	ok("una sola ripresa", sim.g.mode == "play" and esiti == ["att"])
	st.inizia(spec)
	st.aggiorna(1.0)
	ok("tocco precedente respinto", not ses.tocco_duello(0, st.id_scena - 1))
	st.aggiorna(1.5)
	st.aggiorna(1.5)
	ok("il timeout sblocca la scena", sim.g.mode == "play" and esiti.size() == 2)
	ses.chiudi()


func test_velocita_barra_giocatori_forti() -> void:
	vicino("velocità minima originale dei giocatori deboli", 2.3, Stacco.velocita_presa(0.0, 0.72))
	vicino("giocatore forte a Facile", 1.65, Stacco.velocita_presa(1.0, 1.0))
	vicino("giocatore forte a Difficile", 1.895, Stacco.velocita_presa(1.0, 0.72))
	vicino("giocatore forte a Estrema", 2.0, Stacco.velocita_presa(1.0, 0.60))
	ok("forti conservano un vantaggio", Stacco.velocita_presa(1.0, 0.72) < Stacco.velocita_presa(0.5, 0.72))
	vicino("regole storiche invariate", 1.3, Stacco.velocita_presa(1.0, 0.72, true))
