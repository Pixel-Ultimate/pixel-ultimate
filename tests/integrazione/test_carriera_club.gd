extends Collaudo
## Il Club della carriera dopo una stagione intera simulata: le quattro schede (Societa', Strutture, Staff, Bacheca con Stagioni, Traguardi e Record) si aprono senza errori e mostrano i dati veri
## (conti delle partite, sponsor, bilancio, trofei, albo d'oro con i numeri romani, la stagione appena finita), in ognuno dei campionati con una Bacheca diversa (Italia, USA, una lega europea).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		out.append((e as Label).text)
	return out


func _premi(radice: Node, esatto: String) -> bool:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text == esatto:
			(e as Button).pressed.emit()
			return true
	return false


func _stagione(nome: String, seme: int) -> void:
	ArchivioCarriera.cartella = "user://prova_carriera_club/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova(nome, seme)
	fumetti_gia_visti(CarrieraApp.sv)
	var sv: StatoCarriera = CarrieraApp.sv
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 90:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	if Eucf.eu_before_new_season(sv):
		Eucf.open_season_europe(sv, CarrieraApp.ctx)
		n = 0
		while GiroStagione.next_match(sv) != null and n < 12:
			if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
				break
			n += 1
	for k in ["job", "trade"]:
		if sv.d.get(k) is Dictionary:
			LegaIncrociata.answer(sv, CarrieraApp.ctx, k, false)
	GiroStagione.new_season(sv, CarrieraApp.ctx)


func _giro(nome: String, seme: int, trofeo: String) -> void:
	_stagione(nome, seme)
	var sv: StatoCarriera = CarrieraApp.sv
	var club: Control = (load("res://app/schermate/carriera_club.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(club)
	await albero.process_frame
	var generale: Array[String] = _testi(club)
	ok("%s: Generale mostra sponsor, attività e obiettivi" % nome, generale.has("Sponsor e obiettivo") and generale.has("Attività di squadra") and generale.has("Obiettivi dei giocatori") and not generale.has("Conti delle partite"))
	_premi(club, "Strutture e conti")
	await albero.process_frame
	var conti: Array[String] = _testi(club)
	ok("%s: Strutture e conti mostra bilancio e storico" % nome, conti.has("Bilancio previsionale") and club.find_child("mostra_conti", true, false) != null)
	_premi(club, "Staff")
	await albero.process_frame
	ok("%s: Staff ha lo staff tecnico" % nome, _testi(club).any(func(t: String) -> bool: return t == "Staff tecnico"))
	_premi(club, "Bacheca")
	await albero.process_frame
	var testi: Array[String] = _testi(club)
	ok("%s: Bacheca ha trofei, albo e la stagione conclusa" % nome, testi.any(func(t: String) -> bool: return t == "I tuoi trofei") and testi.any(func(t: String) -> bool: return t.begins_with("Albo d’oro")) and testi.any(func(t: String) -> bool: return t.begins_with("Stagione 1 · ")), "; ".join(testi.slice(0, 12)))
	ok("%s: la Bacheca non replica i premi di Lega" % nome, not testi.has("Premi") and not testi.has("Squadra ideale"))
	ok("%s: l'albo ha la prima edizione in numeri romani" % nome, testi.any(func(t: String) -> bool: return t == "I"), "; ".join(testi.filter(func(t: String) -> bool: return t.length() <= 3)))
	ok("%s: tra i trofei c'e' «%s»" % [nome, trofeo], testi.any(func(t: String) -> bool: return t == trofeo), "; ".join(testi.slice(0, 14)))
	_premi(club, "Traguardi")
	await albero.process_frame
	ok("%s: Traguardi con la percentuale" % nome, _testi(club).any(func(t: String) -> bool: return t.contains("completati")))
	_premi(club, "Record")
	await albero.process_frame
	ok("%s: Record con le classifiche di sempre e la Hall of Fame" % nome, _testi(club).any(func(t: String) -> bool: return t == "Hall of Fame") and _testi(club).any(func(t: String) -> bool: return t == "Mete di sempre"))
	club.queue_free()
	await albero.process_frame
	SchermataCarrieraClub.scheda = "man"
	SchermataCarrieraClub.sotto = "hon"


func test_club_italia() -> void:
	await _giro("BFD La Fotta Offence", 3, "Scudetti Serie A")


func test_club_usa() -> void:
	await _giro("New York PoNY", 4, "Nationals USA")


func test_club_lega_europea() -> void:
	await _giro("Mooncatchers", 5, "Titoli del Belgio")


func test_fine_stagione() -> void:
	ArchivioCarriera.cartella = "user://prova_carriera_club/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 3)
	fumetti_gia_visti(CarrieraApp.sv)
	var sv: StatoCarriera = CarrieraApp.sv
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 90:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	var casa: Control = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(casa)
	await albero.process_frame
	var testi: Array[String] = _testi(casa)
	ok("a stagione chiusa la schermata Partita porta in Lega (o all'EUCF), senza «Simula»", (testi.has("Nuova stagione") or testi.has("Gioca l’EUCF")) and casa.find_child("simula", true, false) == null, "; ".join(testi))
	casa.queue_free()
	await albero.process_frame
	casa = (load("res://app/schermate/carriera_campionato.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(casa)
	await albero.process_frame
	testi = _testi(casa)
	ok("la scheda di fine stagione in Lega dice com'e' andata", testi.any(func(t: String) -> bool: return t.begins_with("Stagione 1 conclusa")) and testi.any(func(t: String) -> bool: return t == "Classifica" or t == "Conference") and testi.any(func(t: String) -> bool: return t == "Saldo attuale"), "; ".join(testi.slice(0, 12)))
	ok("c'e' il pulsante per la stagione nuova", casa.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text in ["Inizia la nuova stagione", "Gioca l’EUCF", "Vai all’EUCF"]))
	if _premi(casa, "Premi e squadra ideale"):
		await albero.process_frame
		var ideale: Callable = func() -> bool: return casa.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Squadra ideale") and l.is_visible_in_tree())
		ok("i premi si aprono sul posto con la squadra ideale", ideale.call(), "; ".join(_testi(casa).slice(-6)))
		_premi(casa, "Premi e squadra ideale")
		await albero.process_frame
		ok("e si richiudono", not ideale.call())
	casa.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func test_pulizia() -> void:
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	var residui: int = 0   # si controlla PRIMA di tornare alla cartella vera: altrimenti si guarderebbero i salvataggi del giocatore
	for s in range(1, ArchivioCarriera.SLOT + 1):
		if ArchivioCarriera.esiste(s):
			residui += 1
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
	ok("cartella di prova ripulita: nessuno slot rimasto", residui == 0, "%d slot rimasti" % residui)
