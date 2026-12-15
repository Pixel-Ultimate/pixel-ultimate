extends Collaudo
## Smoke test: la scena di avvio si istanzia, entra nell'albero e mostra il menu e l'identità della build.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_la_scena_di_avvio_parte() -> void:
	var scena: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene
	ok("la scena si carica", scena != null)
	if scena == null:
		return
	var radice: Control = scena.instantiate() as Control
	albero.root.add_child(radice)
	await albero.process_frame
	var etichette: Array = radice.find_children("*", "Label", true, false)
	var versione: Label = null
	var voci: Array[String] = []
	for e in etichette:
		var l: Label = e as Label
		if l.text.begins_with("Versione "):
			versione = l
		voci.append(l.text)
	ok("c'è la versione", versione != null)
	if versione != null:
		uguale("la versione mostrata è quella dell'autoload Build", "Versione " + albero.root.get_node("Build").descrizione(), versione.text)
		ok("la versione dice di che build si tratta", versione.text.begins_with("Versione v0.") or versione.text.begins_with("Versione v1."), versione.text)
	ok("il menu ha la partita veloce e le impostazioni", voci.has("Partita veloce") and radice.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return (b as Button).text == "Impostazioni"))
	# il resto sta dietro «Altro», che si apre e si chiude
	var menu: Control = radice.find_child("menu_altro", true, false) as Control
	var altro: Button = radice.find_child("altro", true, false) as Button
	ok("il menu «Altro» parte chiuso", menu != null and altro != null and not menu.visible)
	var in_vista: Array = radice.find_children("rapido_*", "Button", true, false)
	ok("Guida e Allenamento sono pulsanti in vista accanto a «Altro»", in_vista.size() == 2 and in_vista.all(func(b: Button) -> bool: return b.is_visible_in_tree()), str(in_vista.map(func(b: Button) -> String: return b.text)))
	if menu != null and altro != null:
		altro.pressed.emit()
		var dentro: Array = menu.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
		ok("«Altro» si apre con le voci rimaste: Amministrazione e Impostazioni", menu.visible and ["Amministrazione", "Impostazioni"].all(func(v: String) -> bool: return dentro.has(v)) and not dentro.has("Guida passo passo") and menu.find_child("musica", true, false) == null, str(dentro))   # la musica sta nelle Impostazioni
		ok("Guida e Allenamento non stanno piu' nel menu: sono in vista in alto", not dentro.has("Guida") and not dentro.has("Allenamento"), str(dentro))
		altro.pressed.emit()
		ok("«Altro» si richiude", not menu.visible)
	radice.queue_free()
	await albero.process_frame


func test_lo_stadio_del_titolo_viene_liberato() -> void:
	var riferimenti: Array[WeakRef] = []
	var solo_scenario: bool = true
	for i in 3:
		var sfondo: SfondoStadio = SfondoStadio.new()
		albero.root.add_child(sfondo)
		solo_scenario = solo_scenario and sfondo._vista.sim == null and sfondo._vista.omini == null
		riferimenti.append(weakref(sfondo._stato))
		sfondo.queue_free()
		await albero.process_frame
	ok("lo sfondo del titolo crea solo gli strati di scenario", solo_scenario)
	ok("chiudere ripetutamente il titolo libera lo stato dello scenario",
		riferimenti.all(func(r: WeakRef) -> bool: return r.get_ref() == null))


func test_la_partita_libera_la_grafica_e_i_giocatori() -> void:
	var scena: PackedScene = load("res://app/partita/partita.tscn") as PackedScene
	var misura_precedente: bool = PartitaApp.misura
	PartitaApp.misura = true
	var rimasti: Array[String] = []
	for i in 3:
		var partita: PartitaApp = scena.instantiate() as PartitaApp
		albero.root.add_child(partita)
		await albero.process_frame
		var ids: Dictionary[String, int] = _id_risorse_partita(partita)
		partita.queue_free()
		await albero.process_frame
		for nome: String in ids:
			if is_instance_id_valid(ids[nome]):
				rimasti.append("partita %d: %s" % [i + 1, nome])
	PartitaApp.misura = misura_precedente
	ok("la chiusura delle partite libera omini, esultanze, pose, stato e giocatori", rimasti.is_empty(), str(rimasti))


func _id_risorse_partita(partita: PartitaApp) -> Dictionary[String, int]:
	var omini: DisegnoOmini = partita.vista.omini
	return {"omini": omini.get_instance_id(), "esultanze": omini.esultanze.get_instance_id(),
		"pose": omini.esultanze._pose.get_instance_id(), "stato": partita.sim.g.get_instance_id(),
		"giocatore": partita.sim.t[0][0].get_instance_id()}


func test_campo_facoltativo() -> void:
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = imp.valori.duplicate(true)
	var avvio: bool = imp.primo_avvio
	var percorso: String = imp.percorso
	imp.percorso = "user://prova_avviso_iniziale.json"
	imp.primo_avvio = false
	imp.valori["lingua_chiedi"] = false
	imp.valori["stat_scelta"] = false
	imp.valori["statistiche"] = false
	var scena: PackedScene = load("res://app/main.tscn")
	for tentativo in 3:
		var titolo: Node = scena.instantiate()
		albero.root.add_child(titolo)
		await albero.process_frame
		var bottoni: Array = titolo.find_children("*", "Button", true, false)
		var rifiuta: Array = bottoni.filter(func(b: Button) -> bool: return b.text == "Non inviare")
		if tentativo < 2:
			ok("chiudere senza risposta conserva la domanda", rifiuta.size() == 1 and not StatisticheAnonime.istanza.attive())
		else:
			ok("il rifiuto resta memorizzato", rifiuta.is_empty() and not StatisticheAnonime.istanza.attive())
		if tentativo == 1 and not rifiuta.is_empty():
			rifiuta[0].pressed.emit()
			await albero.process_frame
			bottoni = titolo.find_children("*", "Button", true, false)
			ok("è possibile provare o saltare l'allenamento", bottoni.any(func(b: Button) -> bool: return b.text == "Vai al campo") and bottoni.any(func(b: Button) -> bool: return b.text == "Menu principale"))
			imp.carica()
			imp.primo_avvio = false
		titolo.queue_free()
		await albero.process_frame
	Salvataggi.elimina(imp.percorso)
	imp.valori = prima
	imp.primo_avvio = avvio
	imp.percorso = percorso


func test_simulazione_dopo_lingua() -> void:
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = imp.valori.duplicate(true)
	var avvio: bool = imp.primo_avvio
	var percorso: String = imp.percorso
	imp.percorso = "user://prova_simulazione.json"
	var scena: PackedScene = load("res://app/main.tscn")
	for lingua in Traduttore.LINGUE:
		imp.primo_avvio = false
		imp.valori.merge({"lingua_chiedi": true, "stat_scelta": false, "statistiche": false}, true)
		var titolo: Node = scena.instantiate()
		albero.root.add_child(titolo)
		titolo.find_child("lingua_" + lingua[0], true, false).pressed.emit()
		await albero.process_frame
		ok("avviso nella lingua scelta " + lingua[0], titolo.has_node("avviso_simulazione") and not imp.ottieni("stat_scelta"))
		titolo.queue_free()
		await albero.process_frame
		imp.carica()
		titolo = scena.instantiate()
		albero.root.add_child(titolo)
		var avanti := titolo.find_child("continua_simulazione", true, false) as Button
		ok("l'avviso interrotto si ripresenta", avanti != null)
		if avanti != null:
			avanti.pressed.emit()
			await albero.process_frame
			imp.carica()
			ok("continua non decide sulle statistiche", not imp.ottieni("avviso_simulazione") and not imp.ottieni("stat_scelta") and titolo.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Non inviare"))
		titolo.queue_free()
		await albero.process_frame
	Salvataggi.elimina(imp.percorso)
	imp.valori = prima
	imp.primo_avvio = avvio
	imp.percorso = percorso
	ServizioLingua.applica(prima["lingua"])
