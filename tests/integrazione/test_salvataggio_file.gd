extends Collaudo
## Esportare e importare i salvataggi con un file (SalvataggioFile) e i pulsanti nella scheda «Carriera» delle Impostazioni: andata e ritorno su un «dispositivo» vuoto,
## le altre modalita' solo se chieste, un file toccato a mano rifiutato senza cambiare nulla, la conferma prima di sostituire.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


const PROVA: String = "user://prova_esporta/"


func test_file() -> void:
	var cartella_prima: String = ArchivioCarriera.cartella
	var torneo_prima: String = Torneo.percorso
	var allenamento_prima: String = Allenamento.percorso
	var ut_prima: String = ArchivioUt.cartella
	Condivisione.cartella = PROVA + "condivisi/"
	ArchivioCarriera.cartella = PROVA + "uno/"
	ArchivioUt.cartella = PROVA + "uno/"
	Torneo.percorso = PROVA + "uno/torneo.json"
	Allenamento.percorso = PROVA + "uno/progressi.json"
	_pulisci(PROVA + "uno/")
	_pulisci(PROVA + "due/")
	UtApp.chiudi()
	CarrieraApp.chiudi()
	CarrieraApp.slot = 2
	CarrieraApp.nuova("CUS Padova Barbastreji", 2)
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	Salvataggi.scrivi("progressi", Allenamento.percorso, {"tut": true, "lv": 3, "best": {"a": 5}}, Allenamento.SALVATAGGIO_V)
	var mia: Dictionary = CarrieraApp.sv.d.duplicate(true)
	var inviati: Array = []
	Condivisione.prova_condividi = func(p: String, _m: String, _t: String) -> String:
		inviati.append(p)
		return ""
	SchermataImpostazioni.dalla_carriera = true   # i salvataggi stanno nella scheda «Carriera» delle Impostazioni
	SchermataImpostazioni.scheda = "car"
	var s: SchermataImpostazioni = (load("res://app/schermate/impostazioni.tscn") as PackedScene).instantiate() as SchermataImpostazioni
	albero.root.add_child(s)
	await albero.process_frame
	(s.find_child("esporta", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("esportare apre la condivisione del file", inviati.size() == 1 and FileAccess.file_exists(str(inviati[0])), str(inviati))
	var file: String = PROVA + "copia.json"
	DirAccess.copy_absolute(ProjectSettings.globalize_path(str(inviati[0])), ProjectSettings.globalize_path(file))
	var letto: Dictionary = SalvataggioFile.leggi(file)
	ok("anche il testo incollato viene verificato", SalvataggioFile.leggi_testo(FileAccess.get_file_as_string(file))["ok"] and not SalvataggioFile.leggi_testo("testo estraneo")["ok"])
	ok("il file si rilegge con tutti e due gli slot", letto["ok"] and letto["slot"] == 1 and letto["slots"].size() == 2, str(letto["errore"]))
	uguale("la carriera torna identica", Salvataggi.impronta(Salvataggi.codifica(_senza_ora(mia))), Salvataggi.impronta(Salvataggi.codifica(_senza_ora((letto["slots"][1] as StatoCarriera).d))))
	uguale("nel file c'e' anche l'allenamento", ["Allenamento"], SalvataggioFile.nomi_altre(letto))

	# un altro dispositivo, con una carriera diversa
	ArchivioCarriera.cartella = PROVA + "due/"
	ArchivioUt.cartella = PROVA + "due/"
	Torneo.percorso = PROVA + "due/torneo.json"
	Allenamento.percorso = PROVA + "due/progressi.json"
	Allenamento.carica()
	CarrieraApp.chiudi()
	CarrieraApp.nuova("CUS Padova Barbastreji", 1)
	Condivisione.prova_scegli = func(al_file: Callable) -> bool:
		al_file.call(file)
		return true
	(s.find_child("importa", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("importare chiede conferma e non ha ancora scritto nulla", s.finestra_aperta() and CarrieraApp.sv.team == "CUS Padova Barbastreji")
	var dove: OptionButton = s.find_child("destinazione", true, false) as OptionButton
	uguale("tre slot e «tutti»", 4, dove.item_count)
	s.chiudi_finestra()
	var prima: String = FileAccess.get_sha256(ArchivioCarriera.percorso(1))
	var indice: String = FileAccess.get_sha256(ArchivioCarriera.percorso_indice())
	var ostacolo: String = ProjectSettings.globalize_path(Allenamento.percorso + ".tmp")
	uguale("blocca la scrittura dell'ultima modalità", OK, DirAccess.make_dir_absolute(ostacolo))
	ok("un guasto annulla tutta l'importazione", SalvataggioFile.importa(letto, 0, true, true) != "")
	DirAccess.remove_absolute(ostacolo)
	ok("slot, indice e carriera attiva rimangono intatti", CarrieraApp.sv.team == "CUS Padova Barbastreji" and not ArchivioCarriera.esiste(2) and FileAccess.get_sha256(ArchivioCarriera.percorso(1)) == prima and FileAccess.get_sha256(ArchivioCarriera.percorso_indice()) == indice)
	ok("il ripristino chiude la transazione", not FileAccess.file_exists(SalvataggioFile._registro()))
	uguale("solo la carriera aperta, nello slot 3", "", SalvataggioFile.importa(letto, 3, false, false))
	ok("sta nello slot 3 ed e' aperta", CarrieraApp.slot == 3 and CarrieraApp.sv.team == "BFD La Fotta Offence" and not ArchivioCarriera.esiste(2))
	ok("le altre modalita' restano com'erano", not FileAccess.file_exists(Allenamento.percorso))
	uguale("tutti gli slot e le altre modalita'", "", SalvataggioFile.importa(letto, 0, true, true))
	ok("ogni slot al suo posto", CarrieraApp.slot == 1 and CarrieraApp.sv.team == "BFD La Fotta Offence" and ArchivioCarriera.carica(2)["stato"].team == "CUS Padova Barbastreji")
	ok("l'allenamento e' tornato", bool(Allenamento.progressi["tut"]) and Allenamento.progressi["lv"] == 3)
	uguale("la carriera sostituita resta tra le copie", "CUS Padova Barbastreji", ArchivioCarriera.carica_copia(1)["stato"].team)

	var testo: String = FileAccess.get_file_as_string(file).replace("BFD La Fotta Offence", "CUS Padova Barbastreji")
	var rotto: String = PROVA + "rotto.json"
	var f: FileAccess = FileAccess.open(rotto, FileAccess.WRITE)
	f.store_string(testo)
	f.close()
	ok("un file cambiato a mano si rifiuta", not SalvataggioFile.leggi(rotto)["ok"])
	ok("un file qualunque si rifiuta", not SalvataggioFile.leggi("res://project.godot")["ok"])
	ok("un file che non c'e' si rifiuta", not SalvataggioFile.leggi(PROVA + "niente.json")["ok"])

	s.queue_free()
	await albero.process_frame
	SchermataImpostazioni.azzera()
	Condivisione.prova_condividi = Callable()
	Condivisione.prova_scegli = Callable()
	Condivisione.cartella = Condivisione.CARTELLA
	CarrieraApp.chiudi()
	SchermataImpostazioni.scheda = "gen"
	s = (load("res://app/schermate/impostazioni.tscn") as PackedScene).instantiate()
	albero.root.add_child(s)
	await albero.process_frame
	ok("senza una carriera aperta si può importare", s.find_child("importa", true, false) != null)
	s.queue_free()
	await albero.process_frame
	SchermataImpostazioni.azzera()
	_pulisci(PROVA + "uno/")
	_pulisci(PROVA + "due/")
	ArchivioCarriera.cartella = cartella_prima
	ArchivioUt.cartella = ut_prima
	Torneo.percorso = torneo_prima
	Allenamento.percorso = allenamento_prima
	Allenamento.carica()


func _senza_ora(d: Dictionary) -> Dictionary:
	var c: Dictionary = d.duplicate(true)
	c.erase("savedAt")
	return c


func _pulisci(cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cartella))
	for f in DirAccess.get_files_at(cartella):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cartella + f))


## Un torneo a 5, 7 o 9 punti (e uno vecchio a 11 o 15) entra nel file di backup; una durata che il gioco non conosce no.
func test_durate_del_torneo() -> void:
	var torneo_prima: String = Torneo.percorso
	Torneo.percorso = PROVA + "durate/torneo.json"
	for n in Durata.METE:
		Torneo.crea(Rng.new(5), "BFD La Fotta Offence", 8, "lg", 0, n)
		ok("un torneo a %d punti entra nel backup" % n, int(Torneo.attuale["len"]) == n and SalvataggioFile._forma_altra("torneo", Torneo.attuale.duplicate(true)))
	var vecchio: Dictionary = Torneo.attuale.duplicate(true)
	vecchio["len"] = 15
	ok("anche un torneo di una versione precedente, a 15 punti", SalvataggioFile._forma_altra("torneo", vecchio))
	vecchio["len"] = 12
	ok("una durata sconosciuta no", not SalvataggioFile._forma_altra("torneo", vecchio))
	Torneo.attuale = {}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Torneo.percorso))
	Torneo.percorso = torneo_prima
