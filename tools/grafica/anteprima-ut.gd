extends SceneTree
## Anteprima visiva di Ultimate Team: la scelta della modalita', il pacchetto chiuso e le carte girate, il torneo, la squadra, il Negozio e l'equipaggiamento col manichino.
## Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-ut.gd
## I salvataggi di prova stanno in una cartella a parte di user:// e si cancellano alla fine.


func _foto(nome: String, dove: String, quanti: int = 6) -> void:
	for i in quanti:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _premi(sc: Node, inizio: String) -> void:
	for e in sc.find_children("*", "Button", true, false):
		if (e as Button).text.begins_with(inizio):
			(e as Button).pressed.emit()
			return


## Il catalogo è preparato a tranche. Prima di consumare gli altri pacchetti
## aspettiamo sia l'apertura reale sia l'ultima carta girata.
func _attendi(sc: Node, stato: String, finite: bool = false) -> bool:
	var limite: int = Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < limite:
		if sc.get("_stato") == stato and (not finite or sc.get("_bottone").text != "Mostra tutto"):
			return true
		await process_frame
	push_error("Apertura pacchetto ferma in %s, atteso %s" % [sc.get("_stato"), stato])
	quit(1)
	return false


func _scena(percorso: String) -> Node:
	var sc: Node = (load(percorso) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	ReteApp.collegata = true
	var dove: String = OS.get_environment("SALVA")
	# Carica la scena prima dello stato statico. Con --script l'ordine inverso
	# tiene in memoria il tema e le texture delle schermate alla chiusura.
	var modalita: PackedScene = load("res://app/schermate/ut_modalita.tscn")
	var ut_app: GDScript = load("res://app/modalita/ultimate_team.gd")
	var iniziale: UtOnline = ut_app.online
	ArchivioUt.cartella = "user://anteprima_ut/"
	Salvataggi.elimina("user://anteprima_ut_mio/ut_profilo.json")
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	ut_app.chiudi()
	var sc: Node = modalita.instantiate()
	root.add_child(sc)
	await _foto("1_modalita", dove)
	sc.queue_free()
	# senza premere «Computer»: il cambio di scena dell'app aggiungerebbe una seconda schermata sopra la nostra
	ut_app.usa(false, false)
	ut_app.entra()
	sc = _scena("res://app/schermate/ut_pacchetto.tscn")
	await _foto("2_pacchetto_chiuso", dove)
	_premi(sc, "Apri")
	if not await _attendi(sc, "opening"):
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/3_carica.png" % dove)
	if not await _attendi(sc, "open"):
		return
	_premi(sc, "Mostra tutto")
	if not await _attendi(sc, "open", true):
		return
	await _foto("4_carte", dove)
	sc.queue_free()
	await process_frame
	var rng: Rng = Rng.new(11)
	while not (ut_app.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(ut_app.ut, rng)
	UltimateTeam.auto(ut_app.ut)
	EquipaggiamentoUt.eq_gain(ut_app.ut["eq"], [{"k": "boot", "r": 2}, {"k": "glove", "r": 1}, {"k": "drink", "r": 0}, {"k": "band", "r": 2}])
	ut_app.ut["eq"]["kit"] = {"s": "#e8383d", "p": "#f2f5fa", "c": "#e8383d", "b": "#f2f5fa", "m": "str"}
	ut_app.salva()
	sc = _scena("res://app/schermate/ut_computer.tscn")
	await _foto("5_torneo", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/ut_squadra.tscn")
	await _foto("6_squadra", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/ut_negozio.tscn")
	await _foto("7_negozio", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/ut_equipaggiamento.tscn")
	await _foto("8_equipaggiamento", dove)
	sc.queue_free()
	# Real player e Superpoteri con un database finto (nessuna rete)
	var db: DbFinto = DbFinto.new()
	var ora: Dictionary = {"ms": 1794312000000}
	var altri: Array = []
	for i in 6:
		var a: UtOnline = UtOnline.new()
		a.fb.trasporto = db
		a.fb.ora = func() -> int: return int(ora["ms"])
		a.cartella = "user://anteprima_ut_altri%d/" % i
		a.usa_profilo(false)
		var u2: Dictionary = UltimateTeam.nuovo()
		u2["rp"] = true
		var r2: Rng = Rng.new(40 + i)
		for pk in [0, 1, 54]:
			for c in UltimateTeam.make_pack(u2, pk, r2):
				u2["col"].append(c)
		UltimateTeam.auto(u2)
		await a.scegli_nome(["Anna", "Bruno", "Carla", "Dario", "Elena", "Fabio"][i], u2)
		a.p["p"] = 1000 + 37 * i
		a.p["g"] = 4 + 3 * i
		a.p["w"] = 2 + i
		a.p["l"] = 2 + i
		a.p["sg"] = a.p["g"]
		a.p["dirty"] = true
		a.s_key = ""
		await a.invia_in_sospeso()
		altri.append(a)
	var mio: UtOnline = UtOnline.new()
	mio.fb.trasporto = db
	mio.fb.ora = func() -> int: return int(ora["ms"])
	mio.cartella = "user://anteprima_ut_mio/"
	ut_app.chiudi()
	ut_app.online = mio
	ut_app.entra_online(false)
	var r3: Rng = Rng.new(77)
	while not (ut_app.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(ut_app.ut, r3)
	UltimateTeam.auto(ut_app.ut)
	ut_app.salva()
	sc = _scena("res://app/schermate/ut_real.tscn")
	await _foto("9_real_nome", dove)
	(sc.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Tu"
	_premi(sc, "Conferma")
	await process_frame
	_premi(root, "Accetto")   # la finestra con le regole del nome (senza, il profilo non nasce e l'invio piu' sotto fallisce)
	await _foto("10_real", dove)
	sc.queue_free()
	mio.p["p"] = 1137
	mio.p["g"] = 12
	mio.p["w"] = 8
	mio.p["l"] = 4
	mio.p["sg"] = 12
	mio.p["dirty"] = true
	await mio.invia_in_sospeso()
	sc = _scena("res://app/schermate/ut_classifica.tscn")
	await _foto("11_classifica", dove)
	sc.queue_free()
	ut_app.ut["hm"] = true
	(ut_app.ut["hc"] as Dictionary)["lupo"] = 3
	(ut_app.ut["hc"] as Dictionary)["tele"] = 1
	(ut_app.ut["hc"] as Dictionary)["clone"] = 2
	ut_app.ut["col"][ut_app.ut["sel"][0]]["hk"] = "lupo"
	sc = _scena("res://app/schermate/ut_eroi.tscn")
	await _foto("12_eroi", dove)
	sc.queue_free()
	await process_frame
	ut_app.chiudi()
	ut_app.online = iniziale
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI]:
		ArchivioUt.elimina(t)
	for c in ["mio"] + range(6).map(func(i: int) -> String: return "altri%d" % i):
		for f in [UtOnline.KEY_REAL, UtOnline.KEY_EROI, UtOnline.KEY_OBIETTIVI]:
			Salvataggi.elimina("user://anteprima_ut_%s/%s.json" % [c, f])
	await process_frame
	quit()
