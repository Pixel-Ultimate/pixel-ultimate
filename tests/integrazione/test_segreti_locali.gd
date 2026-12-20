extends Collaudo
## I token di rinnovo dell'accesso online e il codice dell'Amministrazione stanno solo nei file locali del gioco (sandbox dell'app): non finiscono ne' nel file di
## esportazione dei salvataggi (che il giocatore condivide) ne' in ciò che i servizi online scrivono nel log. Si prova con valori inventati (docs/SICUREZZA.md, «Credenziali sul dispositivo»).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


const PROVA: String = "user://prova_segreti/"
const CODICE: String = "CODICE-ADMIN-DI-PROVA-7431"
const TOKEN_SERVIZIO: String = "TOKEN-SERVIZIO-DI-PROVA-5520"


func _pulisci() -> void:
	for f in ["ut_profilo", "ut_profilo_eroi", "ut_obiettivi", "ut_admin", "ut_accesso_servizio", "ut_real", "ut", "ut_eroi", "cosmetici", "torneo", "esporta"]:
		Salvataggi.elimina(PROVA + f + ".json")


func test_esportazione_senza_segreti() -> void:
	var cartella_prima: String = ArchivioCarriera.cartella
	var ut_prima: String = ArchivioUt.cartella
	var torneo_prima: String = Torneo.percorso
	ArchivioCarriera.cartella = PROVA
	ArchivioUt.cartella = PROVA
	Torneo.percorso = PROVA + "torneo.json"
	_pulisci()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	UtApp.chiudi()
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)

	# un profilo online vero (con il suo token di rinnovo), il codice dell'Amministrazione e l'accesso di servizio, tutti nella stessa cartella
	var db: DbFinto = DbFinto.new()
	var servizio: UtOnline = UtOnline.new()
	servizio.fb.trasporto = db
	servizio.cartella = PROVA
	servizio.usa_profilo(false)
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	var rng: Rng = Rng.new(11)
	for pk in [0, 1, 54]:
		for c in UltimateTeam.make_pack(ut, int(pk), rng):
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	await servizio.scegli_nome("Prova", ut)
	var token_profilo: String = str(servizio.p.get("rt", ""))
	ok("il profilo di prova ha un token di rinnovo", token_profilo != "")
	UtAmministrazione.new(servizio).imposta_codice(CODICE)
	servizio._salva_rt_servizio(TOKEN_SERVIZIO)

	# i segreti ci sono nei file locali (se no la prova non proverebbe nulla)
	var locali: String = FileAccess.get_file_as_string(PROVA + "ut_profilo.json") + FileAccess.get_file_as_string(PROVA + "ut_admin.json") + FileAccess.get_file_as_string(PROVA + "ut_accesso_servizio.json")
	ok("il token e i codici stanno nei file locali", locali.contains(token_profilo) and locali.contains(CODICE) and locali.contains(TOKEN_SERVIZIO))

	var file: String = PROVA + "esporta.json"
	uguale("l'esportazione riesce", OK, SalvataggioFile.esporta(file))
	var testo: String = FileAccess.get_file_as_string(file)
	ok("il file esportato non e' vuoto", testo.length() > 200)
	ok("il token del profilo non e' nel file esportato", not testo.contains(token_profilo))
	ok("il codice dell'Amministrazione non e' nel file esportato", not testo.contains(CODICE))
	ok("il token di servizio non e' nel file esportato", not testo.contains(TOKEN_SERVIZIO))
	ok("nel file non c'e' nemmeno il nome dei campi del token", not testo.contains("\"rt\""))
	ok("nel file non ci sono le chiavi dell'accesso", not testo.contains("ut_accesso_servizio") and not testo.contains("ut_admin"))

	_pulisci()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	UtApp.chiudi()
	ArchivioCarriera.cartella = cartella_prima
	ArchivioUt.cartella = ut_prima
	Torneo.percorso = torneo_prima


## Nessun servizio online scrive un token o un codice con print/push_error/push_warning: chi legge il log del telefono non li trova.
func test_nessun_log_dei_segreti() -> void:
	var colpevoli: Array[String] = []
	for cartella in ["res://servizi/online/", "res://app/schermate/"]:
		var d: DirAccess = DirAccess.open(cartella)
		for f in d.get_files():
			if not f.ends_with(".gd"):
				continue
			var righe: PackedStringArray = FileAccess.get_file_as_string(cartella + f).split("\n")
			for i in righe.size():
				var r: String = righe[i].strip_edges()
				if r.begins_with("#"):
					continue
				var scrive: bool = r.contains("print(") or r.contains("push_error(") or r.contains("push_warning(") or r.contains("printerr(") or r.contains("printraw(")
				if scrive and (r.contains("rt") or r.contains("token") or r.contains("codice") or r.contains("\"k\"")):
					colpevoli.append("%s:%d" % [f, i + 1])
	ok("nessuna riga di log nomina token o codici", colpevoli.is_empty(), ", ".join(colpevoli))
