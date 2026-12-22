extends Collaudo
## I Riconoscimenti nell'app: vincere il campionato in carriera mette il badge nel registro (con la notizia), il titolo lo conta, la schermata lo mostra e visti una volta i badge non sono piu' nuovi.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scritto(radice: Node, testo: String) -> bool:
	return radice.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(testo) and not l.is_queued_for_deletion())


func test_dal_titolo_vinto_alla_schermata() -> void:
	var prima: String = RegistroRiconoscimenti.percorso
	RegistroRiconoscimenti.percorso = "user://prova_riconoscimenti_app/registro.json"
	Salvataggi.elimina(RegistroRiconoscimenti.percorso)
	ArchivioCarriera.cartella = "user://prova_riconoscimenti_app/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1, null, "hard")
	var sv: StatoCarriera = CarrieraApp.sv
	# Si prova la registrazione di un titolo vinto, anche a Difficile.
	CarrieraApp.ctx.vantaggio = 250.0
	Sponsor.sp_choose(sv, 1)
	for i in 60:
		if sv.d.get("done", false):
			break
		PartitaCarriera.simula(sv, CarrieraApp.ctx)
	CarrieraApp.ctx.vantaggio = 0.0
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	ok("vinto lo scudetto arriva il badge della Serie A alla difficolta' della carriera", registro.has("A:hard") and registro["A:hard"]["t"] == sv.team, str(registro.keys()))
	ok("con la notizia", (sv.d.get("news", []) as Array).any(func(x: Variant) -> bool: return str(x).contains("Nuovo riconoscimento: Serie A · Difficile")))
	var titolo: Control = (load("res://app/main.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(titolo)
	await albero.process_frame
	var pulsante: Button = titolo.find_child("riconoscimenti", true, false) as Button
	ok("la coppa dei Riconoscimenti è visibile senza testo", pulsante != null and pulsante.tooltip_text == "Riconoscimenti" and pulsante.text.is_empty() and pulsante.get_child_count() > 0 and pulsante.get_child(0) is IconaSezione)
	ok("con un badge non ancora visto sul pulsante c'e' il segnale di novita'", pulsante.find_child("novita", true, false) != null)
	titolo.queue_free()
	await albero.process_frame
	var s: SchermataRiconoscimenti = (load("res://app/schermate/riconoscimenti.tscn") as PackedScene).instantiate() as SchermataRiconoscimenti
	albero.root.add_child(s)
	await albero.process_frame
	ok("la schermata si apre sull'Italia e conta i badge", s.scheda == "IT" and _scritto(s, "su %d ·" % (Riconoscimenti.competizioni().size() * 4)))
	var badge: Button = s.find_child("badge_A_hard", true, false) as Button
	ok("c'e' il badge vinto", badge != null and badge.tooltip_text == "Serie A · Difficile", "" if badge == null else badge.tooltip_text)
	badge.pressed.emit()
	await albero.process_frame
	ok("toccandolo dice con chi e quando", _scritto(s, "Ottenuto con %s nella stagione 1 · " % sv.team))
	s.scegli("B:xtr")
	ok("per uno da ottenere dice come si fa", _scritto(s, "Vinci la Serie B con una carriera a difficoltà Estrema."))
	for l in Riconoscimenti.campionati() + [Riconoscimenti.ut(), Riconoscimenti.altro()]:
		s.apri_scheda(l["k"])
		await albero.process_frame
		ok("la linguetta %s mostra i suoi badge" % l["name"], s.find_children("badge_*", "Button", true, false).size() >= (l["comps"] as Array).size())
		var con_eucf: bool = s.find_child("badge_E1_hard", true, false) != null
		ok("%s: il podio dell'EUCF c'e' solo se il campionato gioca l'EUCF" % l["name"], con_eucf == Riconoscimenti.ha_eucf(str(l["k"])), "podio EUCF visibile: %s" % con_eucf)
	# I campionati sono divisi in Open, Women e Mixed; Ultimate Team e Altro non hanno campionati sotto.
	var attesi: Dictionary = {"open": ["IT", "BE", "FR", "DE", "UK", "US"], "women": ["IW", "BEW", "FRW", "DEW", "UKW", "UW"], "mixed": ["IM", "UM"]}
	for g: String in attesi:
		s.apri_scheda(attesi[g][0])
		await albero.process_frame
		ok("il gruppo %s ha il suo pulsante" % g, s.find_child("gruppo_" + g, true, false) != null)
		uguale("sotto il gruppo %s ci sono solo i suoi campionati" % g, attesi[g].size(), s._linguette.get_child_count())
		ok("e le linguette si vedono", s._linguette.visible)
	s.apri_scheda("AL")
	await albero.process_frame
	ok("in Altro non ci sono linguette di campionato", not s._linguette.visible)
	(s.find_child("gruppo_women", true, false) as Button).pressed.emit()
	await albero.process_frame
	uguale("il pulsante del gruppo apre il suo primo campionato", "IW", s.scheda)
	s.queue_free()
	await albero.process_frame
	ok("chiusa la schermata i badge non sono piu' nuovi", not Riconoscimenti.ha_novita(RegistroRiconoscimenti.carica()))
	titolo = (load("res://app/main.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(titolo)
	await albero.process_frame
	ok("e sul titolo il segnale di novita' sparisce", titolo.find_child("novita", true, false) == null)
	titolo.queue_free()
	await albero.process_frame
	ok("il badge del mese di Sfide online entra nel registro una volta", RiconoscimentiApp.mese(2, "2026-10", "Pino") and not RiconoscimentiApp.mese(1, "2026-10", "Pino"))
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
	Salvataggi.elimina(RegistroRiconoscimenti.percorso)
	RegistroRiconoscimenti.percorso = prima


func test_cumulativi_anche_sui_vecchi_registri() -> void:
	var vecchio: String = RegistroRiconoscimenti.percorso
	RegistroRiconoscimenti.percorso = "user://prova_podio/registro.json"
	var r: Dictionary = {}
	Riconoscimenti.dai(r, "E3", "easy", "Prima", 1, 100)
	r["E3:easy"]["nw"] = 0
	Riconoscimenti.dai(r, "E2", "med", "Seconda", 2, 200)
	Riconoscimenti.dai(r, "A", "hard", "Campioni", 3, 300)
	RegistroRiconoscimenti.salva(r)
	r = RegistroRiconoscimenti.carica()
	uguale("argento medio e titolo difficile valgono quattro più tre badge", 7, r.size())
	ok("nessun oro, nessuna difficoltà superiore", not r.has("E1:easy") and not r.has("A:xtr") and r.has("E3:med") and r.has("A:med"))
	Riconoscimenti.dai(r, "E1", "xtr", "Terza", 3, 400)
	Riconoscimenti.completa_podio_e_difficolta(r)
	uguale("oro estremo completa i dodici badge del podio", 15, r.size())
	ok("il primo bronzo rimane letto e della squadra originale", r["E3:easy"]["t"] == "Prima" and r["E3:easy"]["nw"] == 0)
	RegistroRiconoscimenti.salva(r)
	uguale("la rilettura non duplica i badge", r, RegistroRiconoscimenti.carica())
	Salvataggi.elimina(RegistroRiconoscimenti.percorso)
	RegistroRiconoscimenti.percorso = vecchio
