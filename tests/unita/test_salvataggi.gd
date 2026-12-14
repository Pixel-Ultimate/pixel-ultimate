extends Collaudo
## Il sistema di salvataggio (Salvataggi, piano 9.2-9.4): scrittura atomica con copie, lettura con recupero, impronta, versioni future e migrazioni.

const P: String = "user://prova_salvataggi/carriera.json"


func area() -> String:
	return "app"


func _pulisci() -> void:
	Salvataggi.elimina(P)


func _scrivi_testo(percorso: String, testo: String) -> void:
	var f: FileAccess = FileAccess.open(percorso, FileAccess.WRITE)
	f.store_string(testo)
	f.close()


func test_scrittura_e_lettura() -> void:
	_pulisci()
	uguale("scrittura riuscita", OK, Salvataggi.scrivi("carriera", P, {"squadra": "Grem", "punti": 7, "elenco": [1, 2, 3]}, 1))
	var r: Dictionary = Salvataggi.leggi("carriera", P, 1)
	ok("si rilegge uguale", r["ok"] and r["origine"] == "principale" and r["contenuto"]["squadra"] == "Grem" and r["avviso"] == "")
	uguale("i numeri tornano interi con interi()", TYPE_INT, typeof(Salvataggi.interi(r["contenuto"])["punti"]))
	ok("l'impronta non dipende dall'ordine delle chiavi", Salvataggi.impronta({"a": 1, "b": 2}) == Salvataggi.impronta({"b": 2, "a": 1}))
	ok("un tipo diverso non si legge", not Salvataggi.leggi("torneo", P, 1)["ok"])
	_pulisci()


func test_decimali_esatti() -> void:
	_pulisci()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9
	var lista: Array = [0.1 + 0.2, 1.0 / 3.0, 0.78, 5.0, -0.0001234567891234567, 1e-9, 123456.789012345678]
	for i in 200:
		lista.append(rng.randf() * pow(10.0, rng.randi_range(-4, 6)))
	Salvataggi.scrivi("carriera", P, {"x": lista, "d": {"y": 1.0 / 7.0}, "t": "§d:0000"}, 1)
	var r: Dictionary = Salvataggi.leggi("carriera", P, 1)
	var uguali: bool = r["ok"]
	if uguali:
		for i in lista.size():
			if float(r["contenuto"]["x"][i]) != float(lista[i]):
				uguali = false
	ok("i decimali tornano identici bit per bit dopo scrittura e lettura", uguali and float(r["contenuto"]["d"]["y"]) == 1.0 / 7.0)
	uguale("un testo che somiglia alla marca non si altera", "§d:0000", r["contenuto"]["t"])
	ok("i decimali semplici restano numeri leggibili nel file", FileAccess.get_file_as_string(P).contains("0.78"))
	_pulisci()


func test_copie_a_rotazione() -> void:
	_pulisci()
	for i in 6:
		Salvataggi.scrivi("carriera", P, {"n": i}, 1)
	ok("restano il file e tre copie, non di piu'", FileAccess.file_exists(P) and FileAccess.file_exists(P + ".bak1") and FileAccess.file_exists(P + ".bak2") and FileAccess.file_exists(P + ".bak3") and not FileAccess.file_exists(P + ".bak4"))
	uguale("l'ultimo e' il piu' recente", 5, int(Salvataggi.leggi("carriera", P, 1)["contenuto"]["n"]))
	var b1: Dictionary = Salvataggi._leggi_file(P + ".bak1", "carriera")
	var b3: Dictionary = Salvataggi._leggi_file(P + ".bak3", "carriera")
	ok("bak1 e' quello prima, bak3 il piu' vecchio", int(b1["contenuto"]["n"]) == 4 and int(b3["contenuto"]["n"]) == 2)
	_pulisci()


func test_recupero() -> void:
	_pulisci()
	Salvataggi.scrivi("carriera", P, {"n": 1}, 1)
	Salvataggi.scrivi("carriera", P, {"n": 2}, 1)
	_scrivi_testo(P, '{"formato": "pixel-ultimate", "tipo": "carr')   # file troncato
	var r: Dictionary = Salvataggi.leggi("carriera", P, 1)
	ok("file troncato: si recupera la copia e lo si dice", r["ok"] and r["origine"] == "bak1" and int(r["contenuto"]["n"]) == 1 and r["avviso"] != "")
	Salvataggi.scrivi("carriera", P, {"n": 3}, 1)
	ok("il principale rotto non prende il posto di una copia buona", FileAccess.file_exists(P + ".rotto") and int(Salvataggi._leggi_file(P + ".bak1", "carriera")["contenuto"]["n"]) == 1)
	var testo: String = FileAccess.get_file_as_string(P).replace('"n": 3', '"n": 99')
	_scrivi_testo(P, testo)   # modificato a mano: l'impronta non torna
	r = Salvataggi.leggi("carriera", P, 1)
	ok("impronta sbagliata: copia precedente", r["ok"] and r["origine"] == "bak1")
	_scrivi_testo(P + ".tmp", "scrittura interrotta {")   # un .tmp lasciato a meta' non disturba
	ok("un .tmp lasciato a meta' non cambia l'ultimo buono", Salvataggi.leggi("carriera", P, 1)["ok"])
	Salvataggi.scrivi("carriera", P, {"n": 4}, 1)
	var originale: String = FileAccess.get_file_as_string(P)
	_scrivi_testo(P, originale.replace('"n": 4', '"n": 9'))
	Salvataggi.scrivi("carriera", P, {"n": 5}, 1)
	ok("un file già verificato ma alterato a parità di lunghezza resta fuori dalla rotazione", FileAccess.get_file_as_string(P + ".rotto").contains('"n": 9') and Salvataggi._leggi_file(P + ".bak1", "carriera")["ok"])
	_pulisci()
	ok("senza nessun file: errore chiaro, niente salvataggio", not Salvataggi.leggi("carriera", P, 1)["ok"] and not Salvataggi.esiste(P))


func test_versione_futura_e_migrazioni() -> void:
	_pulisci()
	Salvataggi.scrivi("carriera", P, {"n": 1}, 3)
	var r: Dictionary = Salvataggi.leggi("carriera", P, 2)
	ok("versione futura: rifiutata, non sostituita da una copia", not r["ok"] and r["futuro"] and r["errore"] != "")
	ok("la scrittura non sovrascrive una versione futura", Salvataggi.scrivi("carriera", P, {"n": 2}, 2) != OK and Salvataggi.leggi("carriera", P, 2)["futuro"])
	_pulisci()
	Salvataggi.scrivi("carriera", P, {"squadra": "Grem"}, 1)
	var mig: Dictionary = {
		1: func(d: Dictionary) -> Dictionary:
			d["stagione"] = 1
			return d,
		2: func(d: Dictionary) -> Dictionary:
			d["soldi"] = 100
			return d,
	}
	r = Salvataggi.leggi("carriera", P, 3, mig)
	ok("la catena 1 -> 2 -> 3 aggiunge i campi nuovi", r["ok"] and r["contenuto"]["stagione"] == 1 and r["contenuto"]["soldi"] == 100 and r["contenuto"]["squadra"] == "Grem")
	ok("senza la conversione si dice cosa manca", not Salvataggi.leggi("carriera", P, 3, {1: mig[1]})["ok"])
	_pulisci()


func test_rotazione_fallita() -> void:
	_pulisci()
	uguale("prepara il salvataggio prima del guasto", OK, Salvataggi.scrivi("carriera", P, {"n": 1}, 1))
	var blocco: String = ProjectSettings.globalize_path(P + ".bak1")
	uguale("la destinazione della copia è occupata", OK, DirAccess.make_dir_absolute(blocco))
	var errore: Error = Salvataggi.scrivi("carriera", P, {"n": 2}, 1)
	var r: Dictionary = Salvataggi.leggi("carriera", P, 1)
	ok("se la copia fallisce resta il principale precedente", errore != OK and r["ok"] and r["origine"] == "principale" and r["contenuto"]["n"] == 1)
	DirAccess.remove_absolute(blocco)
	uguale("tolto il blocco si può ritentare", OK, Salvataggi.scrivi("carriera", P, {"n": 2}, 1))
	var copia: Dictionary = Salvataggi.leggi_copia("carriera", P, 1)
	ok("la copia conserva il valore prima del guasto", copia["ok"] and copia["contenuto"]["n"] == 1)
	_pulisci()


## I file campione della versione 1 (tests/salvataggi/fixture/v1/) si leggono sempre: se un formato cambia senza migrazione, qui si rompe.
func test_campioni_versione_1() -> void:
	var r: Dictionary = Salvataggi.leggi("impostazioni", "res://tests/salvataggi/fixture/v1/impostazioni.json", ServizioImpostazioni.SALVATAGGIO_V)
	ok("campione delle impostazioni v1", r["ok"] and r["contenuto"]["musica"] == false and int(r["contenuto"]["difesa"]) == 1)
	Allenamento.percorso = "res://tests/salvataggi/fixture/v1/progressi.json"
	Allenamento.carica()
	ok("campione dei progressi v1 letto da Allenamento", Allenamento.progressi["lv"] == 3 and Allenamento.progressi["best"]["pass"] == 12 and typeof(Allenamento.progressi["lv"]) == TYPE_INT)
	Allenamento.percorso = Allenamento.PERCORSO


func test_compatto_stessa_impronta() -> void:
	_pulisci()
	var dati: Dictionary = {"squad": [{"st": 50.0, "campioni": [0.1 + 0.2, 1.0 / 7.0, -8.0, 0, "à\"}"]}], "ok": true}
	var normale: Dictionary = JSON.parse_string(Salvataggi.prepara("carriera", dati, 1))
	var compatto: String = Salvataggi.prepara("carriera", dati, 1, "build\"}", true)
	uguale("la scrittura compatta ha la stessa impronta", normale["sha256"], JSON.parse_string(compatto)["sha256"])
	uguale("il file compatto passa la verifica prima della rotazione", OK, Salvataggi.scrivi_preparato("carriera", P, compatto, 1))
	var r: Dictionary = Salvataggi.leggi("carriera", P, 1)
	ok("il formato compatto conserva i dati esatti", r["ok"] and Js.interi(r["contenuto"]) == Js.interi(dati))
	_pulisci()
