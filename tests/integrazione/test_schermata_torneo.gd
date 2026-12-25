extends Collaudo
## Eventi usa la schermata veloce solo dopo la verifica online.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _prova(accesso: bool, caso: String) -> void:
	var pagina := (load("res://app/schermate/torneo.tscn") as PackedScene).instantiate()
	albero.root.add_child(pagina)
	for i in 4:
		await albero.process_frame
	ok(caso, (pagina.find_child("gioca", true, false) != null) == accesso)
	ok("1vs1 riservato a Eventi autorizzati", (pagina.find_child("duello_wifi", true, false) != null) == accesso)
	ok("nessun tabellone o scelta del formato", pagina.find_child("scelta_size_16", true, false) == null)
	pagina.queue_free()
	await albero.process_frame


func test_eventi_riservati() -> void:
	primi_passi_gia_fatti()
	var precedente := UtApp.online
	var attiva := UtAmministrazione.abilitata
	var scelte := SchermataPartitaVeloce.scelte.duplicate()
	var db := DbFinto.new()
	var servizio := UtOnline.new()
	servizio.cartella = "user://prova_eventi/"
	servizio.fb.trasporto = db
	UtApp.online = servizio
	var amm := UtAmministrazione.new(servizio)
	amm.imposta_codice("")
	UtAmministrazione.abilitata = true
	await _prova(false, "accesso diretto senza codice")
	await amm.entra("codice-di-prova")
	db.rifiuta = ["ut"]
	await _prova(false, "codice respinto")
	db.rifiuta = []
	await _prova(true, "amministratore con accesso alla partita veloce")
	UtAmministrazione.abilitata = false
	await _prova(false, "amministrazione disabilitata")
	amm.imposta_codice("")
	UtAmministrazione.abilitata = attiva
	UtApp.online = precedente
	SchermataPartitaVeloce.scelte = scelte
