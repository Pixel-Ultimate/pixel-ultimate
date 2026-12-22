extends Collaudo
## «Autori e licenze»: la schermata si apre da Impostazioni, cita lo stemma Tsunami (CC BY-SA 4.0) con le modifiche, il motore e i caratteri; i testi delle licenze
## si leggono senza internet e i file OFL entrano nel pacchetto (include_filter dell'esportazione).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _testi(radice: Node) -> String:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		out.append((e as Label).text)
	return "\n".join(out)


func test_testi_licenze_leggibili() -> void:
	var caratteri: String = SchermataCrediti.testo_licenza_caratteri()
	ok("i testi OFL dei tre caratteri ci sono", not caratteri.contains("non disponibile"), caratteri.substr(0, 80))
	ok("la licenza OFL e' quella giusta", caratteri.contains("SIL OPEN FONT LICENSE"))
	for c: Array in SchermataCrediti.CARATTERI:
		ok("il file %s esiste" % c[1], FileAccess.file_exists(str(c[1])))
	ok("il testo della licenza di Godot non e' vuoto", SchermataCrediti.testo_licenza_motore().length() > 200)


func test_preset_includono_le_licenze() -> void:
	var testo: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	var n: int = 0
	for riga in testo.split("\n"):
		if riga.begins_with("include_filter=") :
			n += 1
			ok("il preset include i testi OFL", riga.contains("assets/fonti/OFL-*.txt"), riga)
	ok("ci sono i preset Android e iOS", n >= 2)


func test_schermata() -> void:
	primi_passi_gia_fatti()
	var radice: Control = (load("res://app/schermate/crediti.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	await albero.process_frame
	await albero.process_frame
	var t: String = _testi(radice)
	ok("cita lo stemma Tsunami", t.contains("Tsunami"))
	ok("cita la licenza CC BY-SA 4.0", t.contains("CC BY-SA 4.0"))
	ok("cita l'autore dell'originale", t.contains("Régis Brouard"))
	ok("dice che ci sono modifiche", t.contains("Modifiche"))
	ok("cita Godot e la licenza MIT", t.contains("Godot") and t.contains("MIT"))
	ok("cita la licenza dei caratteri", t.contains("SIL Open Font License"))
	for nome in ["licenza_tsunami", "fonte_tsunami", "licenza_caratteri", "licenza_motore"]:
		ok("c'e' il pulsante " + nome, radice.find_child(nome, true, false) != null)
	(radice.find_child("licenza_caratteri", true, false) as Button).pressed.emit()
	await albero.process_frame
	var rt: RichTextLabel = radice.find_child("testo_licenza", true, false) as RichTextLabel
	ok("la finestra della licenza mostra il testo", rt != null and rt.text.contains("Press Start 2P"))
	radice.queue_free()
	await albero.process_frame


func test_traduzioni_complete() -> void:
	for lingua in ServizioLingua.COLONNE:
		ServizioLingua.applica(lingua)
		for sezione: Array in SchermataCrediti.SEZIONI:
			var voci: Array = [sezione[0]] + sezione[1]
			for riga: String in voci:
				if riga.begins_with("Press Start 2P,") or riga == "Pixel Ultimate":
					continue   # nomi propri e diritti d'autore: restano uguali in ogni lingua
				ok("%s: «%s»" % [lingua, riga.substr(0, 30)], Traduttore.tr_testo(riga) != riga, Traduttore.tr_testo(riga).substr(0, 40))
		for frase in ["Autori e licenze", "Licenza di Godot", "Licenza dei caratteri", "Stemma originale", "Licenza CC BY-SA 4.0"]:
			ok("%s: pulsante «%s»" % [lingua, frase], Traduttore.tr_testo(frase) != frase)
	ServizioLingua.applica("it")
