extends Collaudo


func area() -> String:
	return "app"


func test_accesso_e_cancellazione() -> void:
	var db := DbFinto.new()
	var s := UtOnline.new()
	s.cartella = "user://prova_privacy_fb/"
	s.fb.trasporto = db
	var anonimo := await s.leggi_db("ut/players")
	ok("nessun GET senza sessione", not anonimo.ok and db.richieste.is_empty())
	var a := await s.fb.sign_up()
	s.p = s.nuovo_profilo(a.id, "Test", a.rt)
	s.salva_profilo()
	s.usa_profilo(true)
	await s.classifica("cur")
	var get: Array = db.richieste.filter(func(r: Dictionary) -> bool: return r.metodo == "GET")
	ok("classifica limitata con accesso", not get.is_empty() and get.all(func(r: Dictionary) -> bool: return r.url.contains("auth=") and r.url.contains("limitToLast=50")))
	ok("rifiuta UID diverso da quello confermato", await s.richiedi_cancellazione("altro") == "errore" and not db.radice.has("deletionRequests"))
	db.rete = false
	ok("offline conserva le credenziali", await s.richiedi_cancellazione(a.id) == "errore" and s.profilo_per_premi().id == a.id)
	db.rete = true
	ok("accoda richiesta soltanto per il profilo attivo", await s.richiedi_cancellazione(a.id) == "richiesta" and db.radice.deletionRequests.has(a.id))
	ok("nessuna risincronizzazione delle due modalità", s.p.is_empty() and s.profilo_per_premi().is_empty())
