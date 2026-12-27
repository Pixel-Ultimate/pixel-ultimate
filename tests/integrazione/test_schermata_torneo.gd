extends Collaudo
## Eventi usa la schermata veloce solo dopo la verifica online.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _prova(accesso: bool, caso: String) -> void:
	var pagina := (load("res://app/schermate/torneo.tscn") as PackedScene).instantiate()
	albero.root.add_child(pagina)
	for i in 4:
		await albero.process_frame
	ok(caso, (pagina.find_child("gioca", true, false) != null) == accesso)
	ok("1vs1 riservato a Eventi autorizzati", (pagina.find_child("duello_wifi", true, false) != null) == accesso)
	ok("nessun tabellone o scelta del formato", pagina.find_child("scelta_size_16", true, false) == null)
	if accesso:
		while pagina._gioca.disabled:
			await albero.process_frame
		pagina._duello_wifi()
		ok("Indietro di Android chiude il Duello e resta in Eventi", pagina.has_node("DuelloWifi") and pagina.indietro_android() and pagina.get_node("DuelloWifi").is_queued_for_deletion())
	pagina.queue_free()
	await albero.process_frame


func test_eventi_riservati() -> void:
	primi_passi_gia_fatti()
	var precedente := UtApp.online
	var attiva := UtAmministrazione.abilitata
	var scelte := SchermataPartitaVeloce.scelte.duplicate()
	var db := DbFinto.new()
	var servizio := UtOnline.new()
	servizio.cartella = "user://prova_eventi/"
	servizio.fb.trasporto = db
	UtApp.online = servizio
	var amm := UtAmministrazione.new(servizio)
	amm.imposta_codice("")
	UtAmministrazione.abilitata = true
	await _prova(false, "accesso diretto senza codice")
	await amm.entra("codice-di-prova")
	db.rifiuta = ["ut"]
	await _prova(false, "codice respinto")
	db.rifiuta = []
	await _prova(true, "amministratore con accesso alla partita veloce")
	UtAmministrazione.abilitata = false
	await _prova(false, "amministrazione disabilitata")
	amm.imposta_codice("")
	UtAmministrazione.abilitata = attiva
	UtApp.online = precedente
	SchermataPartitaVeloce.scelte = scelte


func test_duello_comandi_umani() -> void:
	for lato in 2:
		var sala := preload("res://app/schermate/duello_wifi.gd").new()
		sala.scelte = {"a": "One Tribe Next Gen", "b": "CUS Padova Barbastreji", "len": 7, "s": lato}
		sala.rose = [GenerazioneRose.make_roster(62, "A"), GenerazioneRose.make_roster(62, "B")]
		albero.root.add_child(sala)
		var ses := sala._sessione(0)
		ses.abilita_duello_locale()
		var sim := ses.sim
		var g := sim.g
		for i in 1200:
			sim.punto.update(1.0 / 60.0)
			if ses._campo_duello(lato) and g.holder != null:
				break
		ok("Riceve la squadra scelta", g.poss == lato and g.holder != null)
		var portatore: Variant = g.holder
		var dif := 1 - lato
		ok("Il portatore non guida la difesa", not ses.guida_duello(lato, 2, Vector2.RIGHT))
		ok("Il difensore è selezionabile", ses.guida_duello(dif, 2, Vector2.RIGHT))
		var q: GiocatoreSim = sim.t[dif][2]
		var x := q.x
		for i in 60:
			sim.punto.update(1.0 / 60.0)
		ok("La leva sposta il difensore", q.x > x and g.ctrl == q)
		ses.guida_duello(dif, 2, Vector2.ZERO)
		for i in 150:
			sim.punto.update(1.0 / 60.0)
		ok("Nessun passaggio autonomo", g.holder == portatore and g.flight == null)
		ok("Il difensore frena al rilascio", Vector2(q.vx, q.vy).length() < 0.1)
		ok("La difesa non può lanciare", not ses.lancio_duello(dif, Vector2(50, 18)))
		ok("Passaggio manuale", ses.lancio_duello(lato, Vector2(50, 18)) and g.flight != null)
		ses.chiudi()
		sala.free()
