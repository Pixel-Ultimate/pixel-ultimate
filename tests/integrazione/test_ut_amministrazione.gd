extends Collaudo
## L'amministratore di Real player con un database finto: il codice (una volta per dispositivo, rifiutato se le regole non lo accettano), i numeri d'uso, «Nuova stagione» (stagione aperta a mano, punti che
## ripartono, mese chiuso con la sua classifica) e la schermata. Il codice di prova e' inventato: quello vero sta solo nella console di Firebase.

const NOV_10: int = 1794312000000


func area() -> String:
	return "app"


func _servizio(db: DbFinto, cartella: String, ora: Dictionary) -> UtOnline:
	var s: UtOnline = UtOnline.new()
	s.fb.trasporto = db
	s.fb.ora = func() -> int: return int(ora["ms"])
	s.cartella = cartella
	s.usa_profilo(false)
	Salvataggi.elimina(cartella + UtOnline.KEY_REAL + ".json")
	Salvataggi.elimina(cartella + UtAmministrazione.CHIAVE + ".json")
	s.usa_profilo(false)
	return s


func _squadra(seme: int) -> Dictionary:
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	var rng: Rng = Rng.new(seme)
	for pk in [0, 1, 54]:
		for c in UltimateTeam.make_pack(ut, int(pk), rng):
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	return ut


func test_percorsi_stagioni_firebase() -> void:
	ok("il percorso mensile resta invariato", UtOnline._chiave_stagione("2026-11") == "2026-11")
	ok("prima chiusura manuale", UtOnline._chiave_stagione("2026-11.02") == "2026-11_02")
	ok("seconda chiusura manuale", UtOnline._chiave_stagione("2026-11.03") == "2026-11_03")


func test_senza_squadra_online() -> void:
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": NOV_10}
	var s: UtOnline = _servizio(db, "user://prova_adm_senza_squadra/", t)
	Salvataggi.elimina(s.cartella + UtOnline.KEY_SERVIZIO + ".json")
	var adm: UtAmministrazione = UtAmministrazione.new(s)
	var iscrizioni: Callable = func() -> int: return db.richieste.filter(func(r: Dictionary) -> bool: return str(r["url"]).begins_with("https://identitytoolkit.googleapis.com/")).size()
	ok("senza aver scelto un nome non c'e' nessun accesso", s.p.is_empty() and not Salvataggi.leggi(UtOnline.KEY_SERVIZIO, s.cartella + UtOnline.KEY_SERVIZIO + ".json", UtOnline.VERSIONE)["ok"])
	db.rifiuta = ["ut"]
	var no: Dictionary = await adm.entra("sbagliato")
	ok("un codice rifiutato non si salva nemmeno senza squadra", not no["ok"] and no["rifiutato"] and adm.codice() == "")
	db.rifiuta = []
	var si: Dictionary = await adm.entra("codice-di-prova")
	ok("il codice si accetta anche senza aver scelto un nome", si["ok"] and adm.codice() == "codice-di-prova" and db.radice["ut"]["sessions"][s.fb.uid]["k"] == "codice-di-prova")
	ok("non nasce nessun profilo online: solo un accesso di servizio, creato una volta", s.p.is_empty() and int(iscrizioni.call()) == 1)
	ok("i numeri d'uso si leggono con quell'accesso", (await adm.statistiche())["ok"])
	await adm.entra("codice-di-prova")
	ok("entrare di nuovo non crea un altro accesso", int(iscrizioni.call()) == 1)
	var al_chiuso: DbFinto = DbFinto.new()
	al_chiuso.rete = false
	var s2: UtOnline = _servizio(al_chiuso, "user://prova_adm_senza_rete/", t)
	Salvataggi.elimina(s2.cartella + UtOnline.KEY_SERVIZIO + ".json")
	var offline: Dictionary = await UtAmministrazione.new(s2).entra("codice-di-prova")
	ok("senza rete il codice non si salva e l'errore e' chiaro", not offline["ok"] and not offline["rifiutato"] and UtAmministrazione.new(s2).codice() == "")


func test_amministratore() -> void:
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": NOV_10}
	var s: UtOnline = _servizio(db, "user://prova_adm/", t)
	var adm: UtAmministrazione = UtAmministrazione.new(s)
	await s.scegli_nome("Capo", _squadra(21))
	for g in 11:   # l'amministratore stesso gioca dieci partite: avra' il badge del mese chiuso
		s.segna_inizio({"id": "x", "n": "Altro", "p": 1000, "pw": 60})
		s.registra(_squadra(21), true, 2)
	await s.invia_in_sospeso()
	ok("nessun codice sul dispositivo", adm.codice() == "")
	# il codice: le regole lo accettano o no
	db.rifiuta = ["ut"]
	var no: Dictionary = await adm.entra("sbagliato")
	ok("un codice rifiutato non si salva", not no["ok"] and no["rifiutato"] and adm.codice() == "")
	db.rifiuta = []
	var si: Dictionary = await adm.entra("codice-di-prova")
	ok("un codice accettato si salva su questo dispositivo", si["ok"] and adm.codice() == "codice-di-prova")
	ok("la scrittura porta il codice e l'ora del server", db.radice["ut"]["sessions"][s.fb.uid]["k"] == "codice-di-prova" and db.radice["ut"]["sessions"][s.fb.uid]["at"][".sv"] == "timestamp")
	var ut: Dictionary = UltimateTeam.nuovo()
	# Apri il negozio dal torneo locale, prima di caricare il profilo online.
	s.p = {}
	s.fb.dimentica_accesso()
	var permesso: bool = await adm.verifica_negozio()
	ok("il codice valido abilita il saldo illimitato anche dopo un avvio a freddo", permesso and not s.p.is_empty())
	ok("un pacchetto amministratore non addebita gettoni", UltimateTeam.compra(ut, "std", permesso) and ut["coins"] == 0)
	ok("una skin amministratore non addebita gemme", EquipaggiamentoUt.scegli_skin(ut["eq"], "drago", permesso) and ut["eq"]["gemme"] == 0)
	db.rifiuta = ["ut"]
	permesso = await adm.verifica_negozio()
	ok("un codice rifiutato non abilita gli acquisti", not permesso and not UltimateTeam.compra(ut, "std", permesso) and not EquipaggiamentoUt.scegli_skin(ut["eq"], "alieno", permesso))
	db.rifiuta = []
	# i numeri
	db.radice["ut"]["stats"] = {"2026-11-09": {"carriera": 10, "xcarriera": 4, "sfide": 3, "dauto": 5, "dmanual": 2, "dsalta": 1, "apre": 9}, "2026-11-10": {"carriera": 1, "utteam": 2, "dauto": 1, "apre": 2}, "2026-10-01": {"carriera": 99}}
	var st: Dictionary = await adm.statistiche()
	ok("i giocatori con un profilo sono contati", st["ok"] and st["totale"] == 1 and st["giorno"] == 1 and st["ora"] == 1, str(st))
	ok("i contatori degli ultimi 7 giorni si sommano (il vecchio resta fuori)", st["per_modalita"]["carriera"] == [11, 4] and st["per_modalita"]["sfide"] == [3, 0] and st["per_modalita"]["utteam"] == [2, 0], str(st["per_modalita"]))
	ok("la difesa e i dispositivi per giorno", st["difesa"] == [6, 2, 1] and st["dispositivi"]["2026-11-09"] == [8, 9] and st["dispositivi"]["2026-11-10"] == [1, 2] and not st["dispositivi"].has("2026-10-01"), str(st["dispositivi"]))
	# nuova stagione
	var ch: Dictionary = await adm.chiudi_stagione()
	ok("la stagione si chiude e se ne apre una nuova nello stesso mese", ch["ok"] and ch["nuova"] == "2026-11.02" and ch["chiusa"] == "2026-11", str(ch))
	ok("il database ha la stagione a mano", db.radice["ut"]["meta"]["s"] == "2026-11.02" and db.radice["ut"]["meta"]["p"] == "2026-11")
	ok("l'amministratore e' passato alla stagione nuova, coi punti ripartiti", s.p["s"] == "2026-11.02" and s.p["prev"]["s"] == "2026-11" and int(s.p["sg"]) == 0 and int(s.p["p"]) == ClassificaUt.uto_season_start(int(s.p["prev"]["p"])), str(s.p))
	ok("la stagione corrente e' quella aperta a mano", s.stagione_corrente() == "2026-11.02")
	# la schermata
	UtApp.chiudi()
	ArchivioUt.cartella = "user://prova_adm_ut/"
	UtApp.online = s
	UtApp.ut = _squadra(22)
	var sc: Control = (load("res://app/schermate/ut_admin.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(sc)
	await albero.process_frame
	await albero.process_frame
	var testi: Array = []
	for e in sc.find_children("*", "Label", true, false):
		testi.append((e as Label).text)
	ok("la schermata mostra i numeri e «Nuova stagione»", testi.any(func(x: String) -> bool: return x.begins_with("Giocatori con un profilo online: 1")) and sc.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Nuova stagione"), "; ".join(testi.slice(0, 4)))
	sc.queue_free()
	await albero.process_frame
	adm.imposta_codice("")
	ok("«Esci» toglie il codice", adm.codice() == "")
	UtApp.online = UtOnline.new()
	UtApp.chiudi()
	Salvataggi.elimina("user://prova_adm/" + UtOnline.KEY_REAL + ".json")
	ArchivioUt.cartella = Salvataggi.CARTELLA
