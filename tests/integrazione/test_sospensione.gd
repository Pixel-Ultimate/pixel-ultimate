extends Collaudo
## Sospendi e riprendi una partita di carriera (PWA: 07-sospendi.js): si gioca un po', si sospende dal menu di pausa, la carriera si salva con la fotografia, la schermata principale offre «Riprendi la partita»
## e la ripresa rimette punteggio, timeout, energie, statistiche dei giocatori e schemi. Un'altra avversaria, un abbandono o la fine della partita tolgono la sospensione.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _premi(radice: Node, esatto: String) -> bool:
	if radice == null:
		return false
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text == esatto and not (e as Button).disabled:
			(e as Button).pressed.emit()
			return true
	return false


func test_sospendi_e_riprendi() -> void:
	primi_passi_gia_fatti()
	ArchivioCarriera.cartella = "user://prova_sospensione/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	fumetti_gia_visti(CarrieraApp.sv)
	var sv: StatoCarriera = CarrieraApp.sv
	sv.d["len"] = 9   # una durata nuova (5/7/9): la partita sospesa deve riaprirsi e il backup essere valido
	Sponsor.sp_choose(sv, 1)
	# una partita in corso
	PartitaApp.carriera_attiva = true
	var partita: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	await albero.process_frame
	var g: StatoPartita = partita.sim.g
	ok("la partita di carriera e' in corso e puo' essere sospesa", partita.carriera and partita.pannelli.puo_sospendere and g.in_match)
	g.mode = "ready"
	g.score = [3.0, 2.0]
	g.point_no = 6.0
	g.tmo = [1, 0]
	g.mom_pt = 2.0
	partita.sim.sq[0].st = 55.4
	partita.sim.sq[0].m["pts"] = 2
	partita.sim.t[1][0].st = 61.0
	partita.sim.t[1][0].m["pts"] = 1
	var campo: Array = partita.sim.rose.lineup_ids()
	var fuori: int = campo[0]
	campo[0] = partita.sim.sq.filter(func(q: GiocatoreSim) -> bool: return not campo.has(q.id) and not q.inj)[0].id
	partita.sim.rose.set_lineup(campo)
	partita.sim.sq[fuori].inj = 2
	partita.sim.sq[fuori].inj_new = true
	campo = partita.sim.rose.lineup_ids()
	var forma: Dictionary = partita.sim.sq[0].s.duplicate()
	var durata: int = g.target
	var estremo: bool = g.xtr
	var nome0: String = partita.sim.sq[0].full
	var avversaria: String = str(g.opp_name)
	Sospensione.punto = null
	# «Sospendi» dalla pausa
	partita.pannelli.apri_pausa()
	await albero.process_frame
	ok("il menu di pausa ha «Sospendi e continua più tardi»", partita.pannelli.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Sospendi e continua più tardi"))
	var percorso: String = ArchivioCarriera.percorso(CarrieraApp.slot)
	var casa_percorso: String = "res://app/schermate/carriera_home.tscn"
	var blocco: String = ProjectSettings.globalize_path(percorso + ".tmp")
	uguale("simula il temporaneo non scrivibile", OK, DirAccess.make_dir_absolute(blocco))
	_premi(partita.pannelli, "Sospendi e continua più tardi")
	ok("il guasto non avvia il rientro e la partita resta in pausa", not Navigazione.sta_aprendo(casa_percorso) and partita.pannelli.aperto() and g.paused)
	Navigazione.annulla()
	ok("la carriera ha la fotografia: punteggio, timeout e giocatori", sv.d.get("susp") is Dictionary and sv.d["susp"]["score"] == [3.0, 2.0] and sv.d["susp"]["tmo"] == [1, 0] and int(sv.d["susp"]["pno"]) == 6, str(sv.d.get("susp")).left(200))
	var letto: Dictionary = Salvataggi.leggi("carriera", percorso, StatoCarriera.SALVATAGGIO_V)
	ok("la scrittura fallita non modifica la carriera su disco", letto["ok"] and letto["origine"] == "principale" and letto["contenuto"].get("susp") == null)
	DirAccess.remove_absolute(blocco)
	ok("il nuovo tentativo prepara la navigazione", _premi(partita.pannelli._aperto, "Riprova salvataggio") and Navigazione.sta_aprendo(casa_percorso))
	letto = Salvataggi.leggi("carriera", percorso, StatoCarriera.SALVATAGGIO_V)
	ok("la fotografia completa è nel principale", letto["ok"] and letto["origine"] == "principale" and Js.interi(letto["contenuto"].get("susp")) == Js.interi(sv.d["susp"]))
	Navigazione.annulla()
	ok("anche dopo Annulla si può continuare", _premi(partita.pannelli._aperto, "Continua") and Navigazione.sta_aprendo(casa_percorso))
	Navigazione._errore(casa_percorso)
	Navigazione._bottone.pressed.emit()
	ok("se la Carriera non si carica resta il menu principale", _premi(partita.pannelli._aperto, "Menu principale") and Navigazione.sta_aprendo("res://app/main.tscn"))
	Navigazione.annulla()
	ok("anche dopo un errore si può riprovare senza risalvare", _premi(partita.pannelli._aperto, "Continua") and Navigazione.sta_aprendo(casa_percorso) and sv.d["savedAt"] == letto["contenuto"]["savedAt"])
	Navigazione.annulla()
	ok("vale per questa avversaria", Sospensione.valida(sv))
	var copia: Dictionary = sv.d.duplicate(true)
	var dati: Dictionary = {"carriera_v": StatoCarriera.SALVATAGGIO_V, "slot": 1, "slots": {"1": copia}, "altre": {}}
	ok("il file con la partita sospesa è valido", SalvataggioFile.leggi_testo(Salvataggi.prepara(SalvataggioFile.TIPO, dati, 1))["ok"])
	copia["susp"]["my"][0].erase("st")
	ok("la stamina mancante blocca importazione e ripresa anche con impronta valida", not Sospensione.completa(copia["susp"]) and not SalvataggioFile.leggi_testo(Salvataggi.prepara(SalvataggioFile.TIPO, dati, 1))["ok"])
	albero.current_scene.queue_free() if albero.current_scene != null and albero.current_scene != partita else null
	partita.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	var aperta: Dictionary = CarrieraApp.apri(1)
	ok("si riapre dal disco con la sospensione", aperta["ok"] and aperta["avviso"] == "" and Sospensione.valida(CarrieraApp.sv))
	sv = CarrieraApp.sv
	sv.d["len"] = 15 if durata != 15 else 7
	sv.d["diff"] = "easy" if estremo else "xtr"
	sv.squad[0]["full"] = "Nuovo acquisto"
	sv.squad.reverse()
	# la schermata principale offre di riprenderla
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	var testi: Array[String] = []
	for e in casa.find_children("*", "Label", true, false):
		testi.append((e as Label).text)
	ok("la schermata principale dice «Sospesa sul 3–2» e offre «Riprendi la partita»", testi.any(func(t: String) -> bool: return t == "Sospesa sul 3–2 contro %s" % avversaria) and testi.has("Riprendi la partita") and casa.find_child("simula", true, false) == null, "; ".join(testi.slice(0, 6)))
	casa.queue_free()
	await albero.process_frame
	# la ripresa
	PartitaApp.carriera_attiva = true
	PartitaApp.riprendi_carriera = true
	var ripresa: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	await albero.process_frame
	var g2: StatoPartita = ripresa.sim.g
	ok("la partita ripresa ha il punteggio, la meta e il timeout di prima", Js.interi(g2.score) == [3, 2] and int(g2.point_no) == 6 and g2.tmo == [1, 0], "%s %s %s" % [g2.score, g2.point_no, g2.tmo])
	var p0: GiocatoreSim = null
	for p in ripresa.sim.sq:
		if p.full == nome0:
			p0 = p
	ok("le energie e le statistiche dei giocatori sono quelle di prima", p0 != null and int(Js.arrotonda(p0.st)) == 55 and int(p0.m["pts"]) == 2 and int(ripresa.sim.t[1][0].m["pts"]) == 1 and int(Js.arrotonda(ripresa.sim.t[1][0].st)) == 61)
	ok("restano sostituzione e infortunio", ripresa.sim.rose.lineup_ids() == campo and ripresa.sim.sq[fuori].inj == 2 and ripresa.sim.sq[fuori].inj_new)
	ok("restano durata, difficoltà e forma iniziali", g2.target == durata and g2.xtr == estremo and p0 != null and Js.interi(p0.s) == Js.interi(forma))
	ok("la rosa aggiornata e le opzioni rimangono disponibili", sv.squad.back()["full"] == "Nuovo acquisto" and sv.d["len"] != durata)
	ok("la sospensione e' consumata", sv.d.get("susp") == null and not Sospensione.valida(sv))
	var dopo: Dictionary = sv.squad.back().duplicate(true)
	g2.score = [durata, 2]
	var esito: Dictionary = PartitaCarriera.chiudi(sv, CarrieraApp.ctx, ripresa.sim)
	ok("la conclusione conserva le nuove opzioni", esito["win"] and sv.d["len"] != durata and sv.d["diff"] == ("easy" if estremo else "xtr"))
	ok("il nuovo acquisto non eredita la prestazione del ceduto", sv.squad.back()["s"] == dopo["s"] and sv.squad.back().get("lm") == null)
	# finire la partita toglie ogni sospensione; abbandonare pure
	sv.d["susp"] = {"key": "x|y"}
	ok("una sospensione di un'altra avversaria non vale", not Sospensione.valida(sv))
	ripresa.queue_free()
	await albero.process_frame
	if albero.current_scene != null:
		albero.current_scene.queue_free()
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func test_salvataggio_automatico_all_intervallo() -> void:
	primi_passi_gia_fatti()
	ArchivioCarriera.cartella = "user://prova_auto_sospensione/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	fumetti_gia_visti(CarrieraApp.sv)
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	PartitaApp.carriera_attiva = true
	var p: PartitaApp = _scena(Navigazione.PARTITA) as PartitaApp
	await albero.process_frame
	var g: StatoPartita = p.sim.g
	g.score = [4.0, 3.0]
	g.point_no = 7.0
	g.scheme_open = false
	p.sim.punto.half_time()
	var intervallo: Control = p.pannelli._aperto
	var blocco: String = ProjectSettings.globalize_path(ArchivioCarriera.percorso_indice() + ".tmp")
	uguale("indice bloccato dopo la scrittura dello slot", OK, DirAccess.make_dir_absolute(blocco))
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	p.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await albero.process_frame   # l'avviso nasce subito dopo la notifica (durante non si possono aggiungere nodi)
	ok("un solo avviso di errore mantiene l'intervallo", CarrieraApp.errore_salvataggio != OK and is_same(intervallo, p.pannelli._aperto) and not p.is_processing() and p.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Riprova salvataggio").size() == 1)
	DirAccess.remove_absolute(blocco)
	ok("ritentare aggiorna anche l'indice", _premi(p, "Riprova salvataggio") and CarrieraApp.errore_salvataggio == OK and ArchivioCarriera.elenco()[0].get("susp") == true)
	var letto: Dictionary = ArchivioCarriera.carica(1)
	ok("lo slot riletto contiene l'intervallo", letto["ok"] and letto["avviso"] == "" and letto["stato"].d["susp"]["score"] == [4, 3])
	ok("il secondo tempo resta raggiungibile", p.is_processing() and _premi(p.pannelli._aperto, "Continua partita") and g.mode == "ready")
	p.pannelli.apri_pausa()
	ok("in carriera l'abbandono richiede conferma", _premi(p.pannelli._aperto, "Abbandona la partita") and _premi(p.pannelli._aperto, "Abbandona"))
	Navigazione.annulla()
	p.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	letto = ArchivioCarriera.carica(1)
	ok("un cambio di app non ripristina la sospensione abbandonata e non assegna una sconfitta", letto["ok"] and letto["avviso"] == "" and letto["stato"].d.get("susp") == null and letto["stato"].round == 0)
	p.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
