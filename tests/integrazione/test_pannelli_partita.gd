extends Collaudo
## Percorsi reali dei pulsanti. Si ferma solo il tempo della scena, così un secondo tocco
## sullo stesso pulsante avviene prima che Godot lo rimuova a fine fotogramma.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _partita() -> PartitaApp:
	primi_passi_gia_fatti()
	var p: PartitaApp = (load(Navigazione.PARTITA) as PackedScene).instantiate()
	albero.root.add_child(p)
	await albero.process_frame
	p.set_process(false)
	return p


func _tasto(p: PartitaApp, testo: String) -> Button:
	if p.pannelli.aperto():
		for b: Button in p.pannelli._aperto.find_children("*", "Button", true, false):
			if b.text == testo and not b.disabled:
				return b
	return null


func _premi(p: PartitaApp, testo: String) -> bool:
	var b: Button = _tasto(p, testo)
	if b == null:
		return false
	b.pressed.emit()
	return true


func test_barra_e_pausa() -> void:
	var p: PartitaApp = await _partita()
	p.hud.aggiorna()
	var bordo: int = Layout.dal_bordo("left", Layout.DISTANZA_TASTI)
	ok("la meta usa il margine sicuro e il vecchio tasto non intercetta i tocchi", p.vista.inizio_meta == bordo and not p.hud.copre(Vector2(bordo + 20, 14)))
	# i numeri grandi del punteggio (16 pixel di gioco) stanno nella barra anche dove un pixel di gioco e' grande (tablet: 12 nella PWA)
	uguale("barra con i pixel di gioco piccoli: 28 px logici", 28, SchermoPixel.altezza_barra(1.0))
	var basse: Array = []
	for pxs in [1.5, 1.654, 2.0, 2.53, 3.0, 4.0]:
		if SchermoPixel.altezza_barra(pxs) <= Pittore.FONT_PX["P"]:
			basse.append(pxs)
	ok("i numeri del punteggio non si tagliano su nessuno schermo", basse.is_empty(), str(basse))
	ok("la pausa resta raggiungibile dalla barra", p.hud._pausa.is_visible_in_tree() and p.hud.copre(p.hud._pausa.get_global_rect().get_center()))
	p.hud._pausa.pressed.emit()
	ok("la pausa ferma la partita senza proporre la segnalazione", p.pannelli.in_pausa() and p.sim.g.paused == true and _tasto(p, "Segnala un problema") == null)
	ok("Riprendi riporta al campo", _premi(p, "Riprendi") and not p.pannelli.aperto() and p.sim.g.paused != true)
	p.queue_free()
	await albero.process_frame


func test_tabellone() -> void:
	var p: PartitaApp = await _partita()
	var barra := p.vista.tabellone
	var disegni := [0]
	barra.draw.connect(func() -> void: disegni[0] += 1)
	var g := p.sim.g
	g.mode = "play"
	g.score = [2.0, 1.0]
	barra.aggiorna()
	await albero.process_frame
	barra.aggiorna()
	await albero.process_frame
	uguale("tabellone fermo, un solo disegno", 1, disegni[0])
	g.score[0] += 1.0
	barra.aggiorna()
	await albero.process_frame
	uguale("il tabellone segue il nuovo punteggio", 2, disegni[0])
	p.vista.testi_barra = ["Prova", "A", "1", "2", "B"]
	barra.aggiorna()
	await albero.process_frame
	p.vista.testi_barra[2] = "3"
	barra.aggiorna()
	await albero.process_frame
	uguale("il tabellone segue le modifiche della prova", 4, disegni[0])
	g.scheme_open = true
	barra.aggiorna()
	ok("gli schemi nascondono il punteggio", not barra.visible)
	g.scheme_open = false
	barra.aggiorna()
	ok("il punteggio torna alla chiusura degli schemi", barra.visible)
	p.queue_free()
	await albero.process_frame


func test_intervallo() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	g.score = [4.0, 2.0]
	g.point_no = 6.0
	var sano: GiocatoreSim = p.sim.t[0][1]
	sano.st = 48.0
	var ferito: GiocatoreSim = p.sim.t[0][0]
	ferito.inj = 2.0
	g.injured = [ferito]
	p.sim.punto.half_time()
	ok("all'intervallo prima si deve sostituire l'infortunato", _tasto(p, "Fatto") == null and _premi(p, "Cambio automatico"))
	ok("dopo il cambio obbligato si torna all'intervallo", _premi(p, "Fatto") and not p.sim.t[0].has(ferito) and _tasto(p, "Continua partita") != null)
	var energia: float = sano.st
	var riceve: int = 1 - int(g.start_rec)
	var direzione: float = g.dir[0]
	ok("Cambi e Fatto lasciano disponibile anche Schemi", _premi(p, "Cambi") and _premi(p, "Fatto") and _premi(p, "Schemi"))
	ok("Schemi e Fatto ripristinano l'intervallo", _premi(p, "Fatto") and g.mode == "half" and not g.scheme_open and _tasto(p, "Continua partita") != null)
	ok("il giro dei pannelli non ripete il recupero", energia == 48.0 + Campo.HALF_REST and sano.st == energia and int(g.next_rec) == riceve)
	var continua: Button = _tasto(p, "Continua partita")
	if continua != null:
		continua.pressed.emit()
		continua.pressed.emit()
	ok("due tocchi avviano un solo secondo tempo", not p.pannelli.aperto() and g.mode == "ready" and g.point_no == 7.0 and g.dir[0] == -direzione)
	ok("punteggio, ricezione e infortunio sono conservati", g.score == [4.0, 2.0] and g.poss == riceve and int(g.pull_team) == 1 - riceve and ferito.inj == 2.0 and not p.sim.t[0].has(ferito))
	vicino("solo il recupero normale di inizio meta", energia + Movimento.REST_FIELD + 0.1 * sano.s.res, sano.st)
	p.queue_free()
	await albero.process_frame


func test_schemi_fuori_intervallo() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	p.pannelli.apri_schemi(false)
	ok("prima del pull Fatto richiude gli schemi", _premi(p, "Fatto") and g.mode == "ready" and not g.scheme_open and not p.pannelli.aperto())
	g.mode = "play"
	g.holder = p.sim.t[0][0]
	p.pannelli.apri_timeout()
	ok("dal timeout Fatto riprende il gioco senza un altro timeout", _premi(p, "Cambia schema") and _premi(p, "Fatto") and g.mode == "play" and g.paused == false and not g.scheme_open and not p.pannelli.aperto() and g.tmo[0] == 1)
	p.queue_free()
	await albero.process_frame


func test_fine_e_ritorno() -> void:
	ArchivioUt.cartella = "user://prova_fine/"
	ArchivioUt.elimina(ArchivioUt.TIPO_COSMETICI)
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	g.score = [float(g.target) - 1.0, 3.0]
	p.sim.punto.score_goal(0, p.sim.t[0][0])
	var percorso: String = ArchivioUt.percorso(ArchivioUt.TIPO_COSMETICI)
	var premio: Dictionary = Salvataggi.leggi(ArchivioUt.TIPO_COSMETICI, percorso, 1)
	ok("alla meta decisiva le gemme sono già salvate", premio["ok"] and premio["origine"] == "principale" and premio["contenuto"]["gemme"] == 20)
	var impronta: String = FileAccess.get_sha256(percorso)
	g.banner["t"] = 0.0
	p.sim.punto.update(0.01)
	var ritorno: String = "res://app/main.tscn"
	ok("Continua lascia il riepilogo durante l'attesa", _premi(p, "Continua") and Navigazione.sta_aprendo(ritorno) and _tasto(p, "Continua") != null)
	Navigazione._messaggio("Caricamento…", "Annulla")
	Navigazione._bottone.pressed.emit()
	ok("annullare lascia un altro tentativo", not Navigazione.sta_aprendo(ritorno) and _premi(p, "Continua"))
	Navigazione._errore(ritorno)
	Navigazione._bottone.pressed.emit()
	ok("anche dopo l'errore si riprova dallo stesso riepilogo", _premi(p, "Continua") and Navigazione.sta_aprendo(ritorno))
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Navigazione.annulla()
	p.queue_free()
	await albero.process_frame
	uguale("una sola scrittura delle gemme", impronta, FileAccess.get_sha256(percorso))
	ArchivioUt.elimina(ArchivioUt.TIPO_COSMETICI)
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_torneo() -> void:
	ArchivioUt.cartella = "user://prova_fine/"
	ArchivioUt.elimina(ArchivioUt.TIPO_COSMETICI)
	Torneo.percorso = ArchivioUt.cartella + "torneo.json"
	Torneo.nuovo()
	Torneo.crea(Rng.new(7), "Grem", 4, "lg", 1, 7)
	var prima: String = FileAccess.get_sha256(Torneo.percorso)
	PartitaApp.torneo_attivo = true
	var p: PartitaApp = await _partita()
	ok("gli schemi del torneo sono indipendenti", not p.pannelli.schemi_carriera)
	p.pannelli.apri_pausa()
	ok("il torneo offline avvisa che non registra", _premi(p, "Abbandona la partita") and p.pannelli._aperto.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("non viene registrato")))
	ok("abbandonare non elimina dal torneo", _premi(p, "Abbandona") and Torneo.attuale["res"].is_empty() and FileAccess.get_sha256(Torneo.percorso) == prima)
	Navigazione.annulla()
	p.queue_free()
	await albero.process_frame
	PartitaApp.torneo_attivo = true
	p = await _partita()
	var blocco: String = ProjectSettings.globalize_path(Torneo.percorso + ".tmp")
	DirAccess.make_dir_absolute(blocco)
	var g: StatoPartita = p.sim.g
	g.score = [6.0, 3.0]
	p.sim.punto.score_goal(0, p.sim.t[0][0])
	g.banner["t"] = 0.0
	p.sim.punto.update(0.01)
	var turno: Dictionary = Torneo.attuale.duplicate(true)
	ok("turno in memoria ma non confermato", turno["res"].size() == 1 and FileAccess.get_sha256(Torneo.percorso) == prima and _tasto(p, "Continua") == null)
	Torneo.carica()
	ok("un rientro non cancella il turno ancora da salvare", Torneo.attuale == turno)
	DirAccess.remove_absolute(blocco)
	ok("si salva senza ripetere il sorteggio", _premi(p, "Riprova salvataggio") and _tasto(p, "Continua") != null)
	var r: Dictionary = Salvataggi.leggi("torneo", Torneo.percorso, Torneo.SALVATAGGIO_V)
	ok("il file conserva quel turno e il premio è unico", r["ok"] and r["origine"] == "principale" and Js.interi(r["contenuto"]) == Js.interi(turno) and ArchivioUt.cosmetici()["gemme"] == 20)
	p.queue_free()
	await albero.process_frame
	Torneo.nuovo()
	Torneo.percorso = Torneo.PERCORSO
	ArchivioUt.elimina(ArchivioUt.TIPO_COSMETICI)
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_avvisi_e_guida() -> void:
	var guida: String = JSON.stringify(TestiManuale.schede_guida())
	var lezioni: String = JSON.stringify(TestiManuale.capitoli())
	ok("la guida distingue abbandono online e offline", guida.contains("prima della meta decisiva") and guida.contains("Offline il risultato non viene registrato") and guida.contains("<b>Eventi</b>") and not guida.contains("sconfitta a tavolino"))
	ok("le lezioni non attribuiscono sconfitte offline", lezioni.contains("partite offline") and not lezioni.contains("sconfitta a tavolino"))
	var lingua: String = Traduttore.lingua
	for codice in ServizioLingua.COLONNE:
		ServizioLingua.applica(codice)
		var avviso: String = Traduttore.tr_testo("L’abbandono conta come sconfitta. Perderai 16 punti in classifica.")
		ok("avviso e azioni distinti in " + codice, not avviso.contains("sconfitta") and avviso.contains("16") and Traduttore.tr_testo("Abbandona") != Traduttore.tr_testo("Annulla") and Traduttore.tr_testo("Riprova salvataggio") != "Riprova salvataggio", avviso)
	ServizioLingua.applica(lingua)


## In cima a un riquadro che scorre l'accento di una maiuscola usciva dalla riga e veniva tagliato («TACTICAS», «DEFAITE»).
func test_accenti_nei_titoli() -> void:
	var lingua: String = Traduttore.lingua
	for caso in [["it", "Schemi", false], ["es", "Schemi", true], ["fr", "Sconfitta", true], ["de", "Sconfitta", false]]:
		ServizioLingua.applica(caso[0])
		var l: Label = TemaPixel.titolo_in_cima(caso[1], 20)
		ok("%s: «%s» %s" % [caso[0], caso[1], "ha lo spazio per l'accento" if caso[2] else "resta com'era"], (l.get_theme_stylebox("normal").content_margin_top > 0.0) == caso[2])
		l.free()
	ServizioLingua.applica(lingua)


func test_mobile() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	p.gesti.avvia_scatto(2)
	p.gesti.avvia_scatto(3)
	p.gesti.ddrag = {"pid": 1, "mv": true}
	p.gesti.annulla(3)
	ok("il secondo dito non interrompe scatto né difesa", g.hold and p.gesti.ddrag != null)
	p.gesti.su(2, Vector2.ZERO)
	ok("lo scatto finisce al rilascio del dito rimasto", not g.hold and p.gesti.ddrag != null)
	p.gesti.annulla(1)
	ok("il dito della difesa può annullarla", p.gesti.ddrag == null)
	g.mode = "banner"
	p.hud.aggiorna()
	ok("durante il banner la pausa è nascosta", not p.hud._pausa.visible)
	p.queue_free()
	await albero.process_frame


func test_simulazione_a_blocchi() -> void:
	await albero.process_frame
	var risultati: Array = []
	for a_blocchi in [false, true]:
		PartitaApp.misura = true
		var partita: PartitaApp = (load(Navigazione.PARTITA) as PackedScene).instantiate()
		albero.root.add_child(partita)
		partita.set_process(false)
		PartitaApp.misura = false
		var g: StatoPartita = partita.sim.g
		g.auto = false
		if a_blocchi:
			partita.hud._sim_meta.pressed.emit()
			partita.hud._sim_meta.pressed.emit()
			ok("il pulsante avvia una sola simulazione senza bloccare il tocco", partita.hud.simulando and not partita.hud._ctrl.visible and g.score[0] + g.score[1] == 0, str([partita.hud.simulando, partita.hud._ctrl.visible, g.score]))
			for i in 6001:
				if not partita.hud.simulando:
					break
				partita.hud.avanza_simulazione()
		else:
			partita.sessione.comando("simula_meta")
		ok("la simulazione arriva alla meta", g.mode == "banner" and g.score[0] + g.score[1] == 1 and not partita.hud.simulando)
		risultati.append([g.score, g.st, partita.sim.rng.stato()])
		partita.queue_free()
		await albero.process_frame
	uguale("stesso punteggio, statistiche e stato casuale", risultati[0], risultati[1])


func test_possessi_rapidi() -> void:
	var recuperi: int = 0
	var mete: int = 0
	for i in 24:
		var sim := MatchSim.new()
		sim.rng = Rng.new(305 + i)
		sim.prep.prepara_test(GenerazioneRose.make_roster(60, "eventi-A"), GenerazioneRose.make_roster(60, "eventi-B"), {"rec": 1, "lvl": i % 4})
		var ses := SessioneMotore.new(sim)
		var g := sim.g
		g.auto = false
		g.mode = "play"
		g.holder = sim.t[1][0]
		g.opt["def"] = 1
		g.opt["difesa_torneo"] = true
		ok("nel torneo non si salta il possesso", not ses.comandi.salta_difesa())
		g.opt["difesa_torneo"] = false
		g.opt["ultimate_team"] = true
		ok("in UT non si salta il possesso", not ses.comandi.salta_difesa())
		g.opt.erase("ultimate_team")
		if i % 2:
			ses.comandi.difesa_modo(2)
			g.hold_t = 0.6
			ses.comandi.def_tick()
		else:
			ses.comandi.salta_difesa()
		if g.mode == "banner":
			mete += 1
			ok("meta avversaria", g.score == [0, 1])
		else:
			recuperi += 1
			ok("recupero giocabile", g.poss == 0 and g.holder.t == 0 and g.flight == null and g.st["to"][1] == 1)
			sim.punto.update(1.0 / 60.0)
		ok("ogni passaggio ha un esito", g.st["thr"][1] == g.st["cmp"][1] + g.st["to"][1])
		ses.chiudi()
	ok("provati entrambi gli esiti", recuperi > 0 and mete > 0)


func test_pausa_durante_i_duelli() -> void:
	var p: PartitaApp = await _partita()
	var stacco: Stacco = p.sessione.stacco
	for tipo in ["jump", "dive2", "greatest"]:
		var a: GiocatoreSim = p.sim.t[0][0]
		stacco.inizia({"kind": tipo, "a": a, "d": p.sim.t[1][0], "diver": a, "att": true, "timing": true,
			"resolve": func(_bonus: float) -> Dictionary: return {"caught": true}})
		for fase in (2 if tipo == "greatest" else 1):
			if fase == 1:
				stacco._risolvi(stacco.cine)
			stacco.aggiorna(1.0)
			var prima: Dictionary = stacco.cine.duplicate()
			p._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			p._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			stacco.salta()
			ok("i tocchi in pausa non risolvono " + tipo, not stacco.tocco())
			for i in 100:
				p.sessione.fotogramma(1.0 / 60, p)
			ok("duello fermo %s, barra %d" % [tipo, fase + 1], p.pannelli.in_pausa() and prima == stacco.cine)
			ok("ripresa esplicita " + tipo, _premi(p, "Riprendi"))
			p.sessione.fotogramma(1.0 / 60, p)
			ok("riparte dal tempo residuo " + tipo, stacco.cine["t"] > prima["t"] and stacco.cine["phase"] == "aim")
	p.queue_free()
	await albero.process_frame


func test_la_visuale_si_interpola_a_ogni_frequenza() -> void:
	var menu: int = Engine.max_fps
	for fps: int in [30, 60, 120, 0]:
		Engine.max_fps = fps
		var p: PartitaApp = await _partita()
		ok("a %d FPS il motore prepara l'interpolazione prima di ogni passo" % fps, p.sessione.prima_del_passo.is_valid())
		p.queue_free()
		await albero.process_frame
	Engine.max_fps = menu


func test_la_pausa_dimentica_il_dito_sul_cambio_difensore() -> void:
	var p: PartitaApp = await _partita()
	p.hud._dito_cambio = 0
	p.hud._pressione_dif = Time.get_ticks_msec() - 5000   # il dito era sul pulsante quando si e' usciti dall'app
	p.pannelli.apri_pausa()
	ok("in pausa il rilascio mai arrivato non conta piu'", p.hud._dito_cambio == -1 and p.hud._pressione_dif == -1)
	p.queue_free()
	await albero.process_frame
