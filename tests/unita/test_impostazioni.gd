extends Collaudo
## Le impostazioni del giocatore (ServizioImpostazioni): valori predefiniti, salvataggio e rilettura, campi mancanti, file rovinato.


func area() -> String:
	return "app"


func _servizio(percorso: String) -> ServizioImpostazioni:
	var s: ServizioImpostazioni = ServizioImpostazioni.new()
	s.percorso = percorso
	return s


func test_predefiniti_e_salvataggio() -> void:
	var p: String = "user://prova_impostazioni.json"
	Salvataggi.elimina(p)
	var s: ServizioImpostazioni = _servizio(p)
	s.carica()
	ok("senza file: tutto acceso, difesa manuale", s.ottieni("musica") == true and s.ottieni("effetti") == true and s.ottieni("stacchi") == true and s.ottieni("meteo") == true and s.ottieni("difesa") == 1)
	uguale("nuovo profilo in Auto", 2, s.ottieni("frequenza"))
	s.imposta("frequenza", 1)
	s.imposta("stacchi", false)
	s.imposta("difesa", 2)
	var t: ServizioImpostazioni = _servizio(p)
	t.carica()
	ok("riletto da file: scene spente e difesa saltata, il resto invariato", t.ottieni("stacchi") == false and t.ottieni("difesa") == 2 and t.ottieni("musica") == true)
	uguale("la difesa torna intera (JSON legge i numeri come decimali)", TYPE_INT, typeof(t.ottieni("difesa")))
	uguale("la scelta esplicita di 60 FPS resta salvata", 1, t.ottieni("frequenza"))
	s.free()
	t.free()
	Salvataggi.elimina(p)


func test_file_vecchio_o_rovinato() -> void:
	var p: String = "user://prova_impostazioni2.json"
	Salvataggi.elimina(p)
	Salvataggi.scrivi("impostazioni", p, {"musica": false, "inventato": 5, "difesa": "x"}, ServizioImpostazioni.SALVATAGGIO_V)
	var s: ServizioImpostazioni = _servizio(p)
	s.carica()
	ok("un campo noto si legge, uno sconosciuto si ignora, uno del tipo sbagliato resta predefinito", s.ottieni("musica") == false and s.ottieni("difesa") == 1 and not s.valori.has("inventato"))
	Salvataggi.elimina(p)
	Salvataggi.scrivi("impostazioni", p, {"difesa": 0, "musica": false}, ServizioImpostazioni.SALVATAGGIO_V)
	s.carica()
	ok("la vecchia difesa automatica diventa manuale senza cambiare la musica", s.ottieni("difesa") == 1 and not s.ottieni("musica"))
	Salvataggi.elimina(p)
	var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
	f.store_string("non e' json {{{")
	f.close()
	s.carica()
	ok("un file rovinato lascia i valori predefiniti", s.ottieni("musica") == true)
	Salvataggi.elimina(p)
	s.free()
