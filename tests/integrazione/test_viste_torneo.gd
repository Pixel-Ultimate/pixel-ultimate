extends Collaudo
## Le viste del Campionato per le carriere USA (Conference, Play-in, Nationals, Ranking nazionale) e l'EUCF (gironi e tabellone): dopo una stagione simulata mostrano i dati veri
## del campionato e si aprono senza errori.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## I testi in vista: dopo il cambio di linguetta i nodi di prima aspettano di essere liberati e non contano.
## La squadra della riga evidenziata della classifica (quella ancora viva sullo schermo).
func _mia(radice: Node) -> String:
	for r in radice.find_children("mia", "HBoxContainer", true, false):
		if not r.is_queued_for_deletion() and r.find_child("nome", false, false) != null:
			return (r.find_child("nome", false, false) as Label).text
	return ""


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		var n: Node = e
		while n != null and not n.is_queued_for_deletion():
			n = n.get_parent()
		if n == null:
			out.append((e as Label).text)
	return out


func _nuova(nome: String, seme: int = -1) -> StatoCarriera:
	ArchivioCarriera.cartella = "user://prova_viste_torneo/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	if seme < 0:
		CarrieraApp.nuova(nome, 1)
	else:
		CarrieraApp.ctx = CarrieraApp._nuovo_contesto()
		CarrieraApp.ctx.rng = Rng.new(seme)
		CarrieraApp.slot = 1
		CarrieraApp.sostituisci(AvvioCarriera.inizia(nome, CarrieraApp.ctx, {"slot": 1}))
	fumetti_gia_visti(CarrieraApp.sv)
	return CarrieraApp.sv


func _apri() -> Control:
	var s: Control = (load("res://app/schermate/carriera_campionato.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(s)
	return s


func _scheda(s: Control, chiave: String) -> Array[String]:
	(s.find_child("linguetta_%s" % chiave, true, false) as Button).pressed.emit()
	return _testi(s)


func _chiudi(s: Node) -> void:
	s.queue_free()
	await albero.process_frame


## PWA: 33-elimina-carriera.js e 22-esonero.js.
func test_slot_ed_esonero() -> void:
	var sv: StatoCarriera = _nuova("BFD La Fotta Offence")
	# La finestra dell’esonero si prova senza un avviso urgente da chiudere prima.
	sv.d["alerts"] = []
	sv.d["fired"] = {"team": sv.team, "s": 1, "r": 0, "offers": EconomiaPartita.fired_offers(sv)}
	CarrieraApp.salva()
	var casa: Control = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(casa)
	await albero.process_frame
	await albero.process_frame
	var offerta: String = sv.d["fired"]["offers"][0]
	ok("l'esonero dice chi ti manda via e la forza dei club offerti", _testi(casa).has("%s ti ha esonerato" % sv.team) and _testi(casa).has(offerta) and _testi(casa).any(func(t: String) -> bool: return t.contains(" · forza ")), "; ".join(_testi(casa)))
	await _chiudi(casa)
	var slot: SchermataCarrieraSlot = (load("res://app/schermate/carriera_slot.tscn") as PackedScene).instantiate() as SchermataCarrieraSlot
	albero.root.add_child(slot)
	await albero.process_frame
	(slot.find_child("sostituisci_1", true, false) as Button).pressed.emit()
	ok("su uno slot occupato «Nuova carriera» chiede conferma", _testi(slot).has("Sostituire la carriera nello slot 1?") and not ArchivioCarriera.elenco()[0].is_empty())
	await _chiudi(slot)
	slot = (load("res://app/schermate/carriera_slot.tscn") as PackedScene).instantiate() as SchermataCarrieraSlot
	albero.root.add_child(slot)
	await albero.process_frame
	(slot.find_child("elimina_1", true, false) as Button).pressed.emit()
	ok("eliminare chiede conferma con il nome della squadra", _testi(slot).has("La carriera di %s verrà eliminata definitivamente." % sv.team))
	for b in slot.find_children("*", "Button", true, false):
		if (b as Button).text == "Elimina carriera" and b.name != "elimina_1":
			(b as Button).pressed.emit()
			break
	await albero.process_frame
	ok("confermata, lo slot si libera e la carriera non resta in memoria", ArchivioCarriera.elenco()[0].is_empty() and not CarrieraApp.attiva() and _testi(slot).has("Carriera eliminata."))
	await _chiudi(slot)


func test_conference_nationals_e_ranking() -> void:
	var sv: StatoCarriera = _nuova("New York PoNY")
	var U: Dictionary = sv.d["us"]
	var camp: Control = _apri()
	await albero.process_frame
	var testi: Array[String] = _testi(camp)
	ok("la tua Conference con i posti ai Nationals", testi.any(func(t: String) -> bool: return t.contains("ai Nationals")) and _mia(camp) == "New York PoNY", "; ".join(testi.slice(0, 14)))
	var altra: String = StagioneUsa.ck().filter(func(c: String) -> bool: return c != U["cf"])[0]
	testi = _scheda(camp, altra)
	ok("le altre Conference si guardano", testi.any(func(t: String) -> bool: return t.begins_with(StagioneUsa.conf_name(altra) + ", stagione 1")) and testi.has(str(U["conf"][altra][0])))
	testi = _scheda(camp, "nat")
	ok("prima della fine non si conoscono i qualificati", testi.has("I qualificati si conoscono alla fine della stagione regolare."))
	testi = _scheda(camp, "rank")
	ok("il ranking ha tutti i 48 club", testi.count("48.") == 1 and testi.count("49.") == 0 and testi.has("Ranking nazionale"))
	await _chiudi(camp)
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 60:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	camp = _apri()
	await albero.process_frame
	ok("a stagione finita si apre sui Nationals, con tabellone e gironi", camp.find_child("tabellone", true, false) != null and _testi(camp).has("Girone D") and _testi(camp).has("Finale"))
	ok("con il campione", _testi(camp).has("Campione degli Stati Uniti: %s" % U["nat"]["champ"]))
	testi = _scheda(camp, "tab")
	ok("i Play-in della Conference restano visibili", not (U["pin"] is Dictionary and U["pin"].has(U["cf"])) or testi.has("Play-in · %s" % StagioneUsa.conf_name(U["cf"])))
	await _chiudi(camp)
	CarrieraApp.chiudi()


func _gioca(sv: StatoCarriera, massimo: int) -> void:
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < massimo:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1


## Ogni riga del calendario come una frase: «giornata · avversaria» e il risultato a destra.
func _righe_calendario(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for p in radice.get_tree().get_nodes_in_group("riga_calendario"):
		if radice.is_ancestor_of(p) and not p.is_queued_for_deletion():
			out.append(" ".join(p.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))
	return out


## PWA: eventCalendar, leadersHTML, standingsHTML, poBracketHTML.
func test_italia_calendario_statistiche_e_playoff() -> void:
	var sv: StatoCarriera = _nuova("BFD La Fotta Offence")
	var turni: int = (sv.d["sched"] as Array).size()
	var camp: Control = _apri()
	await albero.process_frame
	_scheda(camp, "cal")
	var testi: Array[String] = _righe_calendario(camp)
	ok("il calendario ha tutte le giornate, la prima in arrivo", testi.filter(func(t: String) -> bool: return t.begins_with("Giornata ")).size() == turni and testi.any(func(t: String) -> bool: return t.begins_with("Giornata 1 · ") and t.ends_with("Prossima")), "; ".join(testi.slice(0, 8)))
	ok("senza partite non ci sono statistiche ne' tabellone", _scheda(camp, "stat").has("Le statistiche compariranno dopo le prime partite.") and _scheda(camp, "fin").has("Il tabellone sarà disponibile dopo la stagione regolare."))
	await _chiudi(camp)
	_gioca(sv, 4)
	camp = _apri()
	await albero.process_frame
	testi = _scheda(camp, "stat")
	ok("le statistiche mostrano i migliori del campionato", testi.has("I migliori di Serie A") and testi.has("Mete") and testi.has("Assist") and testi.has("Difese"), "; ".join(testi.slice(0, 8)))
	var primi: Array = VisteLega.migliori(Statistiche.ls_all(sv), "g")
	ok("al massimo cinque, in ordine di mete", primi.size() <= 5 and primi.size() > 0 and int(primi[0]["g"]) >= int(primi[-1]["g"]))
	_scheda(camp, "cal")
	testi = _righe_calendario(camp)
	ok("il calendario ha i risultati", testi.filter(func(t: String) -> bool: return t.begins_with("Giornata ") and t.contains(" – ")).size() == 4)
	await _chiudi(camp)
	_gioca(sv, 40)
	camp = _apri()
	await albero.process_frame
	testi = _scheda(camp, "fin")
	ok("a stagione chiusa c'e' il tabellone dei playoff", camp.find_child("tabellone", true, false) != null and testi.has("Semifinali") and testi.has("Finale"), "; ".join(testi.slice(0, 8)))
	await _chiudi(camp)
	CarrieraApp.chiudi()


## PWA: lnPoolView, lnFinView, lnTiersView.
func test_lega_europea() -> void:
	var sv: StatoCarriera = _nuova("Mooncatchers")
	var camp: Control = _apri()
	await albero.process_frame
	ok("il tuo girone con la spiegazione del formato", _mia(camp) == "Mooncatchers" and camp.find_child("info", true, false) != null)
	var testi: Array[String] = _scheda(camp, "liv")
	ok("i livelli con la forza dei club", testi.any(func(t: String) -> bool: return t.ends_with(" · il tuo livello")) and testi.any(func(t: String) -> bool: return t.begins_with("▶ Mooncatchers  ")))
	await _chiudi(camp)
	_gioca(sv, 60)
	camp = _apri()
	await albero.process_frame
	testi = _scheda(camp, "fin")
	ok("le fasi finali o la classifica del girone", testi.any(func(t: String) -> bool: return t.begins_with("Fasi finali · ") or t == "Nessuna fase finale"), "; ".join(testi.slice(0, 8)))
	ok("il calendario resta leggibile a stagione chiusa", not VisteLega.righe_calendario(sv).is_empty())
	await _chiudi(camp)
	CarrieraApp.chiudi()


func test_eucf() -> void:
	var sv: StatoCarriera = _nuova("BFD La Fotta Offence")
	sv.d["euUnlocked"] = true
	sv.d["eu"] = Eucf.new_eu(sv, sv.season)
	sv.d["event"] = "eu"
	var camp: Control = _apri()
	await albero.process_frame
	var testi: Array[String] = _testi(camp)
	ok("l'EUCF si apre sui suoi quattro gironi", testi.any(func(t: String) -> bool: return t.begins_with("EUCF · stagione 1 · ")) and testi.has("Girone A") and testi.has("Girone D"), "; ".join(testi.slice(0, 14)))
	ok("e il sorteggio resta salvato", sv.d["eu"].get("nat") is Dictionary)
	var n: int = 0
	while sv.d["eu"]["state"] == "on" and n < 12:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	await _chiudi(camp)
	camp = _apri()
	await albero.process_frame
	ok("a torneo finito c'e' il tabellone con il campione", camp.find_child("tabellone", true, false) != null and _testi(camp).any(func(t: String) -> bool: return t.begins_with("Campione d’Europa: ")), "; ".join(_testi(camp).slice(0, 14)))
	await _chiudi(camp)
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


## PWA: renderEvent. Ai playoff il tabellone sta sopra la classifica della tua serie; a europeo finito si torna al campionato.
func test_playoff_in_classifica_e_fine_europeo() -> void:
	# Con lo stesso seme del collaudo del ciclo europeo, la stagione arriva davvero ai playoff.
	var sv: StatoCarriera = _nuova("BFD La Fotta Offence", 4242)
	var n: int = 0
	while n < 60 and GiroStagione.next_match(sv) != null and not (sv.d.get("po") is Dictionary and Js.vero(sv.d["po"].get("on"))):
		sv.d["evt"] = null
		PartitaCarriera.simula(sv, CarrieraApp.ctx)
		n += 1
	ok("la stagione regolare porta ai playoff", sv.d.get("po") is Dictionary and Js.vero(sv.d["po"].get("on")), str(n))
	var camp: Control = _apri()
	await albero.process_frame
	ok("il tabellone sta sopra la classifica", camp.find_child("tabellone", true, false) != null and _mia(camp) == sv.team)
	await _chiudi(camp)
	while n < 70 and GiroStagione.next_match(sv) != null:
		sv.d["evt"] = null
		PartitaCarriera.simula(sv, CarrieraApp.ctx)
		n += 1
	ok("la prima della classifica si qualifica all'europeo", Eucf.open_season_europe(sv, CarrieraApp.ctx))
	while n < 90 and GiroStagione.next_match(sv) != null:
		sv.d["evt"] = null
		PartitaCarriera.simula(sv, CarrieraApp.ctx)
		n += 1
	camp = _apri()
	await albero.process_frame
	var torna: Button = camp.find_child("torna_campionato", true, false) as Button
	ok("a europeo finito c'e' «Torna al campionato»", torna != null, str(sv.d["eu"].get("state")))
	if torna != null:
		torna.pressed.emit()
		await albero.process_frame
		await albero.process_frame
		ok("e riporta al campionato", sv.event == "camp")
	await _chiudi(camp)
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
