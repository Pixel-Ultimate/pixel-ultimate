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


func test_pagine_nella_lingua_del_gioco() -> void:
	uguale("in italiano si apre la pagina italiana", Legale.SITO + "/it/privacy/index.html", Legale.nella_lingua(Legale.URL_PRIVACY, "it"))
	uguale("anche con la regione (it_IT)", Legale.SITO + "/it/delete-account/index.html", Legale.nella_lingua(Legale.URL_CANCELLAZIONE, "it_IT"))
	uguale("assistenza in italiano", Legale.SITO + "/it/support/index.html", Legale.nella_lingua(Legale.URL_SUPPORTO, "it"))
	uguale("in spagnolo si apre la pagina spagnola", Legale.SITO + "/es/privacy/index.html", Legale.nella_lingua(Legale.URL_PRIVACY, "es"))
	for lingua in ["en", "fr", "de", ""]:
		uguale("in «%s» si apre la pagina inglese (il sito non ha questa lingua)" % lingua, Legale.URL_PRIVACY, Legale.nella_lingua(Legale.URL_PRIVACY, lingua))
	uguale("un indirizzo fuori dal sito non cambia", "https://creativecommons.org/licenses/by-sa/4.0/", Legale.nella_lingua("https://creativecommons.org/licenses/by-sa/4.0/", "it"))


func test_la_schermata_ha_i_tre_indirizzi() -> void:
	var sc: Node = (load("res://app/schermate/informativa.tscn") as PackedScene).instantiate()
	albero.root.add_child(sc)
	await albero.process_frame
	for nome in ["apri_informativa", "apri_cancellazione", "apri_assistenza"]:
		var b: Button = sc.find_child(nome, true, false) as Button
		ok("pulsante «%s» visibile" % nome, b != null and b.is_visible_in_tree())
	sc.queue_free()
	await albero.process_frame


## Il manifesto della privacy di iOS (PrivacyInfo.xcprivacy) lo scrive Godot dalle opzioni `privacy/*` del preset: devono dire le stesse cose della scheda «App Privacy»
## di App Store Connect (docs/PRIVACY-E-DATI.md). I nomi sono quelli di Godot 4.7.2 (editor/export/editor_export_platform_apple_embedded.cpp): un nome sbagliato Godot lo ignora in silenzio.
func test_manifesto_privacy_ios() -> void:
	var cfg := ConfigFile.new()
	ok("export_presets.cfg si legge", cfg.load("res://export_presets.cfg") == OK)
	var sezione: String = ""
	for s in cfg.get_sections():
		if s.ends_with(".options") and cfg.get_value(s.trim_suffix(".options"), "platform", "") == "iOS":
			sezione = s
	ok("c'e' il preset iOS", sezione != "")
	if sezione == "":
		return
	const TIPI_GODOT: Array[String] = ["name", "email_address", "phone_number", "physical_address", "other_contact_info", "health", "fitness", "payment_info", "credit_info",
		"other_financial_info", "precise_location", "coarse_location", "sensitive_info", "contacts", "emails_or_text_messages", "photos_or_videos", "audio_data", "gameplay_content",
		"customer_support", "other_user_content", "browsing_history", "search_history", "user_id", "device_id", "purchase_history", "product_interaction", "advertising_data",
		"other_usage_data", "crash_data", "performance_data", "other_diagnostic_data", "environment_scanning", "hands", "head", "other_data_types"]
	const CAMPI: Array[String] = ["collected", "linked_to_user", "used_for_tracking", "collection_purposes"]
	const ANALISI: int = 1        # NSPrivacyCollectedDataTypePurposeAnalytics
	const FUNZIONI: int = 2       # NSPrivacyCollectedDataTypePurposeAppFunctionality
	var sconosciuti: Array[String] = []
	var raccolti: Dictionary = {}
	for k: String in cfg.get_section_keys(sezione):
		if not k.begins_with("privacy/collected_data/"):
			continue
		var parti: PackedStringArray = k.split("/")
		if parti.size() != 4 or not TIPI_GODOT.has(parti[2]) or not CAMPI.has(parti[3]):
			sconosciuti.append(k)
		elif parti[3] == "collected" and bool(cfg.get_value(sezione, k)):
			raccolti[parti[2]] = true
	ok("nessuna opzione privacy con un nome che Godot non conosce", sconosciuti.is_empty(), ", ".join(sconosciuti))
	ok("nessun tracciamento", cfg.get_value(sezione, "privacy/tracking_enabled", true) == false)
	var attesi: Dictionary = {
		"user_id": [true, FUNZIONI],              # UID del profilo online e ID tecnico delle statistiche (limite agli invii ripetuti): funzionamento e sicurezza
		"gameplay_content": [true, FUNZIONI],     # nome della squadra, rose, risultati, abbinamenti, classifiche e premi online
		"other_user_content": [true, FUNZIONI],   # le segnalazioni dei nomi (nome contestato, motivo, orario)
		"product_interaction": [false, ANALISI],  # statistiche facoltative: contatori giornalieri sommati per tutti, senza ID
	}
	uguale("i tipi di dati dichiarati sono quelli della scheda App Privacy", _ordinati(attesi.keys()), _ordinati(raccolti.keys()))
	for tipo: String in attesi:
		var base: String = "privacy/collected_data/%s/" % tipo
		uguale("%s: collegato all'utente" % tipo, attesi[tipo][0], cfg.get_value(sezione, base + "linked_to_user", null))
		uguale("%s: finalita'" % tipo, attesi[tipo][1], cfg.get_value(sezione, base + "collection_purposes", null))
		uguale("%s: niente tracciamento" % tipo, false, cfg.get_value(sezione, base + "used_for_tracking", null))


func _ordinati(a: Array) -> Array:
	var b: Array = a.duplicate()
	b.sort()
	return b
