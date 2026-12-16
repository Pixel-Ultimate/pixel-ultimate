extends Collaudo
## La stessa rosa deve determinare le fasce, le partite fra rivali e le nostre.
## La difficoltà di gioco si applica a valle della potenza di base.


func area() -> String:
	return "campionati"


func _edizione(club: String, ctx: ContestoCarriera) -> StatoCarriera:
	Eucf.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia(club, ctx, {"coach": null})
	sv.d["diff"] = "med"
	sv.d["event"] = "eu"
	sv.d["help"] = true
	sv.d["euUnlocked"] = true
	sv.d["eu"] = Eucf.new_eu(sv, sv.season)
	Eucf.eu_ensure(sv, ctx)
	return sv


func _ricarica(sv: StatoCarriera) -> StatoCarriera:
	var v: int = StatoCarriera.SALVATAGGIO_V
	var testo: String = Salvataggi.prepara(ArchivioCarriera.TIPO, sv.a_dizionario(), v, "", true)
	var dati: Variant = Salvataggi.decodifica(JSON.parse_string(testo)["contenuto"])
	var risultato: Dictionary = ArchivioCarriera.stato_da_file(dati, v)
	ok("il salvataggio della coppa è valido", risultato["ok"])
	return risultato["stato"]


func test_fasce_e_rose() -> void:
	for club: String in ["BFD Shout", "Mooncatchers", "BFD La Fotta Offence"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(730)
		var sv: StatoCarriera = _edizione(club, ctx)
		var ed: Dictionary = sv.d["eu"]
		var estere: int = 0
		var italiane: int = 0
		for n: String in ed["it"]:
			if n == club:
				continue
			ed["cur"]["opp"] = n
			var m: Dictionary = GiroStagione.next_match(sv)
			var rosa: Array = m.get("roster", [])
			var potenza: float = Potenza.roster_power(rosa)
			vicino("fascia di %s per %s" % [n, club], 1500.0 + (potenza - 82.0) * 18.0, ed["rk"][n])
			vicino("forza mostrata di %s" % n, potenza + float(Forza.car_diff(sv)["plus"]), EconomiaPartita.opp_pow_of(sv, n))
			if sv.d["rost"].has(n):
				ok("la rosa nazionale è quella della carriera", is_same(rosa, sv.d["rost"][n]))
				continue
			estere += 1
			if Dati.italia()["real"].has(n):
				italiane += 1
				ok("anche dall'estero si incontrano i giocatori italiani", rosa.any(func(p: Dictionary) -> bool: return p.has("full")))
			sv.d["troph"] = {"eu": 4}
			ok("la rosa di %s resta identica con quattro coppe vinte" % n, rosa == GiroStagione.next_match(sv)["roster"])
			sv.d["troph"]["eu"] = 0
		ok("controllate le avversarie straniere di " + club, estere >= 12)
		if club == "Mooncatchers":
			ok("il club belga incontra almeno tre italiane", italiane >= 3)


func test_trasferimenti_dopo_il_sorteggio() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(311)
	var sv: StatoCarriera = _edizione("BFD Shout", ctx)
	var m: Dictionary = GiroStagione.next_match(sv)
	var n: String = m["name"]
	var ranking: float = sv.d["eu"]["rk"][n]
	var prima: float = Eucf.eu_pow_of(sv, n)
	var ceduta: Dictionary = Potenza.best_seven(m["roster"])[0]
	CampionatoIA.abroad_add(sv, ceduta)
	var dopo: Array = GiroStagione.next_match(sv)["roster"]
	ok("chi è arrivata dal mercato non gioca anche contro di noi", not dopo.any(func(p: Dictionary) -> bool: return p.get("full") == ceduta["full"]))
	vicino("le altre squadre affrontano la stessa rosa ridotta", Potenza.roster_power(dopo), Eucf.eu_pow_of(sv, n))
	ok("il trasferimento cambia la potenza", Eucf.eu_pow_of(sv, n) < prima)
	vicino("il ranking acquisito resta invariato", ranking, sv.d["eu"]["rk"][n])
	for p: Dictionary in dopo:
		CampionatoIA.abroad_add(sv, p)
	var emergenza: Array = GiroStagione.next_match(sv)["roster"]
	uguale("dopo le cessioni restano sette avversarie", 7, emergenza.size())
	ok("le riserve rispettano la categoria Women", emergenza.all(func(p: Dictionary) -> bool: return p.get("f", false)))
	vicino("la simulazione tiene conto anche delle riserve", Potenza.roster_power(emergenza), Eucf.eu_pow_of(sv, n))


func test_coppa_sospesa_e_vecchio_sorteggio() -> void:
	for precedente: bool in [false, true]:
		var ctx: ContestoCarriera = ContestoCarriera.new(99)
		var sv: StatoCarriera = _edizione("Mooncatchers", ctx)
		if precedente:
			sv.d["eu"].erase("forzeEstere")
		var m: Dictionary = GiroStagione.next_match(sv)
		var partita: MatchSim = MatchSim.new()
		partita.rng = Rng.new(63)
		var inizio: Dictionary = PartitaCarriera.avvia(sv, ctx, partita)
		ok("inizia la partita europea in campo", inizio["pronta"] and partita.g.opp_name == m["name"])
		if not precedente:
			vicino("il motore riceve la rosa del sorteggio", Eucf.eu_pow_of(sv, m["name"]), Potenza.roster_power(inizio["m"]["roster"]))
		partita.g.score = [2.0, 1.0]
		ok("si può sospendere la gara europea", Sospensione.sospendi(sv, partita))
		partita.chiudi()
		var copia: StatoCarriera = _ricarica(sv)
		if copia == null:
			return
		ok("nessun nuovo sorteggio al caricamento", m == GiroStagione.next_match(copia))
		uguale("restano le regole del sorteggio iniziale", not precedente, copia.d["eu"].has("forzeEstere"))
		var ripresa: MatchSim = MatchSim.new()
		ripresa.rng = Rng.new(64)
		PartitaCarriera.avvia(copia, ctx, ripresa, true)
		ok("si riprende dallo stesso punteggio", Sospensione.riprendi(copia, ripresa) and ripresa.g.score == [2, 1])
		ripresa.g.score = [ripresa.g.target, 1.0]
		PartitaCarriera.chiudi(copia, ctx, ripresa)
		uguale("la partita ripresa fa avanzare il girone una volta", 1, copia.d["eu"]["nat"]["rd"])
		ripresa.chiudi()
