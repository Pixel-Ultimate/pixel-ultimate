extends Collaudo
## Gli indirizzi legali e la schermata «Privacy e regole» (Legale, SchermataInformativa): solo indirizzi sicuri, giorni di cancellazione coerenti nei testi, nessun contatto personale nel repository.


func area() -> String:
	return "app"


func test_indirizzi_sicuri() -> void:
	for url in [Legale.URL_PRIVACY, Legale.URL_CANCELLAZIONE, Legale.URL_SUPPORTO]:
		ok("indirizzo https del sito: %s" % url, url.begins_with(Legale.SITO + "/") and url.begins_with("https://"))
	ok("un indirizzo non sicuro non si apre", not Legale.apri("http://esempio.it"))
	ok("nemmeno uno senza protocollo", not Legale.apri("javascript:alert(1)"))


func test_giorni_scritti_nei_testi() -> void:
	var giorni: String = "entro %d giorni" % Legale.GIORNI_CANCELLAZIONE
	var trovato: bool = false
	for sezione: Array in SchermataInformativa.SEZIONI:
		for riga: String in sezione[1]:
			if riga.contains(giorni):
				trovato = true
	ok("la schermata dice «%s»" % giorni, trovato)
	var sorgente: String = FileAccess.get_file_as_string("res://app/schermate/impostazioni.gd")
	ok("il messaggio dopo la richiesta dice «%s»" % giorni, sorgente.contains(giorni))


func test_le_sezioni_ci_sono() -> void:
	var titoli: Array = SchermataInformativa.SEZIONI.map(func(s: Array) -> String: return str(s[0]))
	for t in ["I tuoi dati", "Regole per il nome online", "Cancellare i dati"]:
		ok("sezione «%s»" % t, titoli.has(t))
