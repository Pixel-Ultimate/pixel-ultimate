extends Collaudo
## Ultimate Team nell'app: dal menu alla modalita' contro il computer, il primo pacchetto che si apre da solo e si gira carta per carta, la schermata del torneo, la squadra, il Negozio e l'equipaggiamento
## (un accessorio trovato si indossa, si toglie, i colori della divisa si salvano). Le partite stesse sono provate nei test di parita'.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _premi(radice: Node, inizio: String) -> bool:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text.begins_with(inizio) and not (e as Button).disabled:
			(e as Button).pressed.emit()
			return true
	return false


func _pulsanti(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Button", true, false):
		out.append((e as Button).text)
	return out


func test_giro_di_ultimate_team() -> void:
	primi_passi_gia_fatti()
	ArchivioUt.cartella = "user://prova_ut_app/"
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI, ArchivioUt.TIPO_COSMETICI]:
		ArchivioUt.elimina(t)
	UtApp.chiudi()
	# la scelta della modalita'
	var mod: Control = _scena("res://app/schermate/ut_modalita.tscn")
	await albero.process_frame
	var voci: Array = ["mod_computer", "mod_online", "mod_eroi"].map(func(n: String) -> Button: return mod.find_child(n, true, false) as Button)
	var titoli: Array = mod.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	ok("tre modalita' attive: torneo contro l'IA, Sfide online e Superpoteri", voci.all(func(b: Button) -> bool: return b != null and not b.disabled) and ["Torneo contro l’IA", "Sfide online", "Superpoteri"].all(func(t: String) -> bool: return titoli.has(t)), str(titoli))
	if voci[0] != null:
		(voci[0] as Button).pressed.emit()
	ok("entrando si crea la squadra con il primo pacchetto in attesa", UtApp.caricata() and (UtApp.ut["packs"] as Array).size() == 1, str(UtApp.ut.get("packs")))
	mod.queue_free()
	await albero.process_frame
	# l'apertura del pacchetto (si apre da sola; qui lo si chiude per dominio, come «Mostra tutto»)
	var pk: Control = _scena("res://app/schermate/ut_pacchetto.tscn")
	await albero.process_frame
	ok("il pacchetto e' chiuso e si puo' aprire", _pulsanti(pk).any(func(t: String) -> bool: return t.begins_with("Apri")), "; ".join(_pulsanti(pk)))
	var pacco := pk as UtPacchetto
	var ridotto := Animazioni.forzato
	Animazioni.forzato = 0
	pacco._carte = UltimateTeam.make_pack(UtApp.ut.duplicate(true), 1, Rng.new(42))
	pacco._scopri()
	await albero.process_frame
	ok("prima del riepilogo compare un solo giocatore", pacco._zona.find_children("*", "PanelContainer", true, false).filter(func(c): return c is CartaUt).size() == 1)
	pacco._bottone.pressed.emit()
	await albero.process_frame
	await albero.process_frame
	ok("Mostra tutto passa al riepilogo", pacco._stato == "open" and pacco._zona.find_children("*", "PanelContainer", true, false).filter(func(c): return c is CartaUt).size() == pacco._carte.size())
	Animazioni.forzato = 1
	pacco._scopri()
	ok("con animazioni ridotte si salta la presentazione", pacco._stato == "open")
	Animazioni.forzato = ridotto
	pk.queue_free()
	await albero.process_frame
	var rng: Rng = Rng.new(5)
	while not (UtApp.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(UtApp.ut, rng)
	UltimateTeam.auto(UtApp.ut)
	UtApp.salva()
	ok("dopo il primo pacchetto c'e' una rosa e i sette titolari", (UtApp.ut["col"] as Array).size() >= 7 and (UtApp.ut["sel"] as Array).size() == 7)
	# il torneo
	var com: Control = _scena("res://app/schermate/ut_computer.tscn")
	await albero.process_frame
	var gioca: Button = com.find_child("gioca", true, false) as Button
	var simula: Button = com.find_child("simula", true, false) as Button
	ok("il torneo permette solo Gioca", gioca != null and not gioca.disabled and simula == null)
	(com.find_child("obiettivi", true, false) as Button).pressed.emit()
	var scritte: Array = com.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	(com as GuscioSchermata).chiudi_finestra()
	ok("gli obiettivi si leggono nella loro finestra, con avanzamento e premio", scritte.has(str(UltimateTeam.UT_OBJ[0]["txt"])) and scritte.any(func(t: String) -> bool: return t.ends_with("gettoni") and t.contains("premio")), str(scritte))
	ok("in pagina restano pochi tasti: niente obiettivi e difficolta' sparsi", com.find_child("obiettivi", true, false) is Button and com.find_child("difficolta", true, false) is Button and com.find_child("difficolta_2", true, false) == null)
	(com.find_child("difficolta", true, false) as Button).pressed.emit()
	var difficile: Button = com.find_child("difficolta_2", true, false) as Button
	if difficile != null:
		difficile.pressed.emit()
	ok("la difficolta' si sceglie nella sua finestra e si salva", difficile != null and int(UtApp.ut["d"]) == 2)
	(com as GuscioSchermata).chiudi_finestra()
	com.queue_free()
	await albero.process_frame
	# la squadra, il Negozio
	ok("il backup accetta una squadra reale", SalvataggioFile._forma_altra("ut", UltimateTeam.a_dizionario(UtApp.ut)))
	for i in 2:
		UtApp.ut["col"][i]["isNew"] = true
	for p in ["res://app/schermate/ut_squadra.tscn", "res://app/schermate/ut_negozio.tscn"]:
		var s: Control = _scena(p)
		await albero.process_frame
		ok("%s si apre con i suoi pulsanti" % p.get_file(), s.find_children("*", "Button", true, false).size() >= 2)
		if p.ends_with("ut_squadra.tscn"):
			ok("la rosa offre carte e tabella", s.find_child("vista_carte", true, false) != null and s.find_child("vista_tabella", true, false) != null)
			(s.find_child("vista_tabella", true, false) as Button).pressed.emit()
			ok("la lista conserva le carte nuove", UtApp.ut["col"][0]["isNew"])
			(s.find_child("carta_0", true, false) as Button).pressed.emit()
			ok("solo la carta aperta risulta vista", not UtApp.ut["col"][0]["isNew"] and UtApp.ut["col"][1]["isNew"])
			ok("la scheda del giocatore contiene titolari, vendita e potenziamento", ["titolare", "vendi_giocatore", "potenzia_giocatore"].all(func(id: String) -> bool:
				return s.find_child(id, true, false) is Button))
			(s as GuscioSchermata).chiudi_finestra()
			var col: Array = UtApp.ut["col"]
			var iniziali: int = col.size()
			for i in 48:
				col.append(col[0].duplicate(true))
			(s.find_child("vista_carte", true, false) as Button).pressed.emit()
			var squadra := s as SchermataUtSquadra
			ok("una rosa grande si costruisce in più fotogrammi", squadra._righe.in_corso())
			for vista in ["tabella", "carte"]:
				(s.find_child("vista_" + vista, true, false) as Button).pressed.emit()
			for i in 300:
				if not squadra._righe.in_corso():
					break
				await albero.process_frame
			uguale("i cambi rapidi conservano una sola copia di ogni carta", col.size(), s.find_children("carta_*", "Button", true, false).size())
			col.resize(iniziali)
		if p.ends_with("ut_negozio.tscn"):
			ok("Skin si apre dal Negozio", _premi(s, "Skin"))
			await albero.process_frame
			var skin: Array = s.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
			ok("il catalogo mostra i colori, Alieno e Dragone", skin.has("Colori divisa") and skin.has("Alieno") and skin.has("Dragone"))
			var robot: Button = s.find_child("skin_robot", true, false) as Button
			robot.pressed.emit()
			var pose: HBoxContainer = s.find_child("anteprima_campo", true, false) as HBoxContainer
			var in_piedi: ManichinoUt = pose.get_child(0).get_child(1)
			var in_tuffo: ManichinoUt = pose.get_child(1).get_child(1)
			ok("anteprima Robot anche senza gemme, con ritratto attuale e tuffo sul campo", in_piedi.ritratto_skin != null and in_piedi.sul_campo and in_tuffo.in_tuffo and in_tuffo.sul_campo)
			(s as GuscioSchermata).chiudi_finestra()
			ok("Pacchetti riapre il catalogo originale", _premi(s, "Pacchetti"))
		s.queue_free()
		await albero.process_frame
	# l'equipaggiamento: un accessorio trovato si indossa e si toglie, il colore della maglia si salva
	var eq: Dictionary = UtApp.ut["eq"]
	EquipaggiamentoUt.eq_gain(eq, [{"k": "boot", "r": 0}])
	ok("trovato, l'accessorio si equipaggia da solo", eq["on"].get("boot") == 0, str(eq["on"]))
	var sc: Control = _scena("res://app/schermate/ut_equipaggiamento.tscn")
	await albero.process_frame
	var posti: Array = EquipaggiamentoUt.EQ_ITEMS.filter(func(it: Dictionary) -> bool: return sc.find_child("posto_%s" % it["k"], true, false) != null)
	uguale("l'equipaggiamento mostra i sei posti", 6, posti.size())
	_premi(sc, "Togli")
	await albero.process_frame
	ok("«Togli» lo toglie e salva", not eq["on"].has("boot") and not (ArchivioUt.carica(false, false, Rng.new(1))["eq"]["on"] as Dictionary).has("boot"))
	(sc.find_child("rarita_0", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("scegliendo la rarita' l'accessorio si indossa di nuovo", eq["on"].get("boot") == 0, str(eq["on"]))
	sc.queue_free()
	await albero.process_frame
	# una partita vera: la divisa scelta (maglia rossa: l'avversaria gioca in bianco), la vittoria entra nel torneo e si salva
	eq["kit"] = {"s": "#e8383d", "p": "#f2f5fa", "c": "#e8383d", "b": "#101827", "m": "str"}
	ok("prima dello sblocco si usa il blu", EquipaggiamentoUt.divisa(eq)["s"] == "#2f7bff")
	ok("zero gemme: non puoi sbloccare i colori", not EquipaggiamentoUt.scegli_skin(eq, "colori"))
	for i in 5:
		EquipaggiamentoUt.gemme_partita(eq, true)
	ok("lo sblocco usa solo le gemme", EquipaggiamentoUt.scegli_skin(eq, "colori") and eq["gemme"] == 0)
	UtApp.salva()
	var turno0: int = int(UtApp.ut["round"])
	PartitaApp.ut_attivo = true
	var partita: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	ok("UT CPU richiede difesa manuale e ogni meta giocata", partita.sim.defman() and not partita.sessione.comando("simula_meta"))
	ok("gli schemi UT sono indipendenti dalla carriera", not partita.pannelli.schemi_carriera)
	await albero.process_frame
	await albero.process_frame
	ok("la partita e' quella di Ultimate Team", partita.ut and str(partita.sim.g.match_label).begins_with("Ultimate Team"), str(partita.sim.g.match_label))
	var look: Dictionary = Stadio.match_look(partita.sim.g)
	ok("la tua divisa e' quella scelta, con le strisce", look["uni"][0]["shirt"] == "#e8383d" and look["uni"][0]["pat"] == "str" and look["uni"][0]["shirtB"] == "#101827", str(look["uni"][0]))
	ok("con la maglia rossa l'avversaria e' in bianco", look["uni"][1]["shirt"] == "#f2f5fa", str(look["uni"][1]))
	partita.sim.g.score = [float(partita.sim.g.target), 2.0]
	partita.sessione.a_over.call()
	await albero.process_frame
	uguale("la vittoria avanza il torneo", turno0 + 1, int(UtApp.ut["round"]))
	ok("la vittoria e' salvata", int(ArchivioUt.carica(false, false, Rng.new(1))["round"]) == turno0 + 1)
	uguale("la vittoria dà 20 gemme", 20, int(ArchivioUt.carica(false, false, Rng.new(1))["eq"]["gemme"]))
	partita.queue_free()
	await albero.process_frame
	ok("fuori dalla partita la divisa torna quella dei club", Stadio.kit_ut.is_empty())
	UtApp.chiudi()
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI, ArchivioUt.TIPO_COSMETICI]:
		ArchivioUt.elimina(t)
	ArchivioUt.cartella = Salvataggi.CARTELLA



func test_portafoglio_skin_condiviso() -> void:
	var precedente: String = ArchivioUt.cartella
	ArchivioUt.cartella = "user://prova_cosmetici_ut/"
	for tipo in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI, ArchivioUt.TIPO_COSMETICI]:
		ArchivioUt.elimina(tipo)
	var ia: Dictionary = UltimateTeam.nuovo()
	ia["eq"]["gemme"] = 410
	ia["eq"]["skin_own"] = ["robot"]
	ia["eq"]["skin"] = "robot"
	ia["eq"]["own"] = {"boot": 1}
	var real: Dictionary = UltimateTeam.nuovo()
	real["eq"]["gemme"] = 200
	real["eq"]["skin_own"] = ["pirata"]
	real["eq"]["skin"] = "pirata"
	Salvataggi.scrivi(ArchivioUt.TIPO_COMPUTER, ArchivioUt.percorso(ArchivioUt.TIPO_COMPUTER), UltimateTeam.a_dizionario(ia), UltimateTeam.UT_SAVE_V)
	Salvataggi.scrivi(ArchivioUt.TIPO_REAL, ArchivioUt.percorso(ArchivioUt.TIPO_REAL), UltimateTeam.a_dizionario(real), UltimateTeam.UT_SAVE_V)
	var computer: Dictionary = ArchivioUt.carica(false, false, Rng.new(1))
	var online: Dictionary = ArchivioUt.carica(true, false, Rng.new(1))
	ok("la migrazione somma 610 gemme e unisce Robot e Pirata", computer["eq"]["gemme"] == 610 and online["eq"]["skin_own"].has("robot") and computer["eq"]["skin_own"].has("pirata"))
	ok("gli accessori restano della singola squadra", computer["eq"]["own"].has("boot") and not online["eq"]["own"].has("boot"))
	ArchivioUt.gemme_partita(true)
	EquipaggiamentoUt.gemme_partita(computer["eq"], false)
	ArchivioUt.salva(computer)
	uguale("una vittoria esterna e una sconfitta in UT si aggiungono entrambe", 635, ArchivioUt.cosmetici()["gemme"])
	ArchivioUt.aggiorna_cosmetici(online)
	ok("si può acquistare Astronauta con il saldo condiviso", EquipaggiamentoUt.scegli_skin(online["eq"], "astronauta"))
	ArchivioUt.salva(online)
	ArchivioUt.salva(computer)
	var eroi: Dictionary = ArchivioUt.carica(true, true, Rng.new(1))
	ok("il cambio di modalità non annulla un acquisto e non conta due volte i saldi", eroi["eq"]["skin"] == "astronauta" and eroi["eq"]["gemme"] == 35)
	for tipo in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI, ArchivioUt.TIPO_COSMETICI]:
		ArchivioUt.elimina(tipo)
	ArchivioUt.cartella = precedente


func test_cambio_modalita_con_errori() -> void:
	UtApp.chiudi()
	ArchivioUt.cartella = "user://prova_ut_guasto/"
	for tipo in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_COSMETICI]:
		ArchivioUt.elimina(tipo)
	UtApp.usa(false, false)
	UtApp.entra()
	UtApp.ut["coins"] = 137
	var precedente: Dictionary = UtApp.ut
	var blocco: String = ProjectSettings.globalize_path(ArchivioUt.percorso(ArchivioUt.TIPO_COMPUTER) + ".tmp")
	uguale("blocco della scrittura prima del cambio", OK, DirAccess.make_dir_absolute(blocco))
	UtApp.usa(true, false)
	ok("se il salvataggio fallisce si resta sulla squadra in memoria", is_same(precedente, UtApp.ut) and UtApp.ut["coins"] == 137)
	DirAccess.remove_absolute(blocco)
	var file: String = ArchivioUt.percorso(ArchivioUt.TIPO_REAL)
	var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	f.store_string("incompleto")
	f.close()
	UtApp.usa(true, false)
	ok("se la lettura fallisce non si sostituisce la squadra con una vuota", is_same(precedente, UtApp.ut) and FileAccess.get_file_as_string(file) == "incompleto")
	ArchivioUt.elimina(ArchivioUt.TIPO_REAL)
	UtApp.usa(true, false)
	var r: Dictionary = ArchivioUt.carica(false, false, Rng.new(1))
	ok("il cambio riuscito conserva i gettoni della squadra precedente", UtApp.ut.get("rp") == true and int(r["coins"]) == 137)
	UtApp.chiudi()
	for tipo in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_COSMETICI]:
		ArchivioUt.elimina(tipo)
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_divise_skin() -> void:
	for id in EquipaggiamentoUt.SKIN:
		var e := EquipaggiamentoUt.eq_init()
		e.skin = id
		e.skin_own = ["colori", id]
		var valido := true
		for c in EquipaggiamentoUt.EQ_KIT_COL:
			e.kit.s = c
			var un := Stadio.divisa_ut(e)
			var ospite := Stadio.maglia_ospite(un, un.shirt)
			valido = valido and (id == "blu" or un.shirt == c) and ospite != un.shirt
			if id == "drago":
				valido = valido and Stadio.maglia_ospite(un, "#ff4b4b") != "#ff4b4b"
		ok("divisa e contrasto " + str(id), valido)


func test_linee_ut() -> void:
	var u := UltimateTeam.nuovo()
	u.col = CarteUt.ut_opp_roster(74, "linee")
	u.sel = range(7)
	ok("Vecchia rosa con gli stessi sette", UltimateTeam.completa(u))
	UltimateTeam.titolare(u, 1, "selD")
	ok("Difesa incompleta, attacco invariato", not UltimateTeam.completa(u) and u.sel.size() == 7)
	u.selD = [0, 7, 8, 9, 10, 11, 12]
	var copia := UltimateTeam.da_dizionario(UltimateTeam.a_dizionario(u))
	ok("Due linee salvate", copia.selD == u.selD and copia.sel == u.sel)
	var pk := ClassificaUt.uto_pack(u.col, u.sel, null, u.selD)
	var opp: Array = ClassificaUt.uto_unpack(pk.m, "linee")
	ok("Sette difensori online", opp.filter(func(p): return p.get("ut_dif", false)).size() == 7)
	var sim := MatchSim.new()
	sim.rng = Rng.new(38)
	sim.prep.avvia_ut(u.col, u.sel, opp, "Test", "UT", 1, "Casa", null, u.selD)
	sim.schier.start_point(0)
	var ids := sim.rose.lineup_ids()
	ids.sort()
	ok("Ricezione in attacco", ids == u.sel)
	sim.sq[0].s.res = 95
	sim.sq[0].st = 50.0
	sim.schier.start_point(1)
	ids = sim.rose.lineup_ids()
	ids.sort()
	ok("Pull in difesa", ids == u.selD)
	ok("Recupero ridotto su punti consecutivi", is_equal_approx(sim.sq[0].st, 57.75))
	sim.chiudi()
