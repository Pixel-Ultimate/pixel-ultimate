extends Collaudo
## Il torneo personalizzato (Torneo, PWA 03-torneo.js): sorteggio, turni, eliminazione e vittoria, rilettura da file.


func area() -> String:
	return "app"


func _inizio(dim: int, tipo: String = "lg") -> void:
	Torneo.percorso = "user://prova_torneo.json"
	Torneo.nuovo()
	Torneo.crea(Rng.new(7), "Grem", dim, tipo, 1, 7)


func test_sorteggio() -> void:
	for dim in [4, 8, 16]:
		_inizio(dim)
		ok("il tabellone è importabile", SalvataggioFile._forma_altra("torneo", Torneo.attuale))
		var t: Array = Torneo.turno_corrente()
		var senza_doppi: bool = true
		for n in t:
			if t.count(n) != 1:
				senza_doppi = false
		ok("tabellone da %d squadre, la tua c'e' e nessuna ripetuta" % dim, t.size() == dim and t.has("Grem") and senza_doppi)
	_inizio(8, "grp")
	var stessa_serie: int = 0
	for n in Torneo.turno_corrente():
		if Torneo.serie_di(n) == Torneo.serie_di("Grem"):
			stessa_serie += 1
	ok("con «la serie» le avversarie vengono prima dalla tua serie", stessa_serie >= mini(8, Torneo.club().filter(func(n: String) -> bool: return Torneo.serie_di(n) == Torneo.serie_di("Grem")).size()))
	var a: Array = Torneo.turno_corrente().duplicate()
	_inizio(8, "grp")
	uguale("stesso seme, stesso tabellone", a, Torneo.turno_corrente())
	Torneo.nuovo()


## Le squadre di tutti i campionati: i filtri della creazione (PWA: catalogClubs) e le avversarie della stessa divisione (PWA: tnPools).
func test_tutti_i_campionati() -> void:
	var donne: Array = Torneo.catalogo("w")
	var uomini: Array = Torneo.catalogo("m")
	var mixed: Array = Torneo.catalogo("x")
	ok("le tre divisioni insieme fanno tutti i club", donne.size() > 0 and mixed.size() > 0 and donne.size() + uomini.size() + mixed.size() == Torneo.club().size() and Torneo.club().size() > 300)
	ok("il Mixed non entra fra Open e Women", mixed.all(func(n: String) -> bool: return Mondo.club_mixed(n) and not uomini.has(n) and not donne.has(n)))
	ok("la ricerca non guarda maiuscole", Torneo.catalogo("", "IT", "", "grem").has("Grem"))
	var team: String = donne[0]
	Torneo.percorso = "user://prova_torneo.json"
	Torneo.crea(Rng.new(5), team, 16, "all", 0, 7)
	ok("le femminili giocano solo tra loro", Torneo.turno_corrente().size() == 16 and Torneo.turno_corrente().all(func(n: String) -> bool: return donne.has(n)))
	Torneo.attuale = {}
	Torneo.carica()
	uguale("un torneo di un altro campionato si rilegge", team, str(Torneo.attuale.get("team", "")))
	Torneo.nuovo()
	Torneo.crea(Rng.new(6), str(mixed[0]), 16, "all", 0, 7)
	ok("le Mixed giocano solo tra loro", Torneo.turno_corrente().size() == 16 and Torneo.turno_corrente().all(func(n: String) -> bool: return mixed.has(n)))
	Torneo.attuale = {}
	Torneo.carica()
	uguale("un torneo Mixed si rilegge", str(mixed[0]), str(Torneo.attuale.get("team", "")))
	Torneo.nuovo()


func test_vittoria_e_sconfitta() -> void:
	_inizio(4)
	var rng: Rng = Rng.new(3)
	ok("l'avversario e' nel tuo incontro", Torneo.avversario() != "" and Torneo.avversario() != "Grem")
	var msg: String = Torneo.registra(rng, true, 7, 3)
	ok("vinta la semifinale: si va in finale", Torneo.attuale["st"] == "play" and Torneo.turno_corrente().size() == 2 and msg.begins_with("Si avanza: finale contro"))
	msg = Torneo.registra(rng, true, 7, 5)
	ok("vinta la finale: torneo vinto", Torneo.attuale["st"] == "won" and Torneo.attuale["champ"] == "Grem" and msg == "Avete vinto il torneo!")
	uguale("due turni registrati", 2, Torneo.attuale["res"].size())
	_inizio(8)
	msg = Torneo.registra(rng, false, 2, 7)
	ok("persi i quarti: eliminati e il torneo si chiude con un campione", Torneo.attuale["st"] == "out" and str(Torneo.attuale["champ"]) != "" and Torneo.attuale["champ"] != "Grem" and msg.begins_with("Eliminati: quarti di finale persa."))
	uguale("tutti i turni sono giocati (quarti, semifinale, finale)", 3, Torneo.attuale["res"].size())
	Torneo.nuovo()


func test_salvataggio() -> void:
	_inizio(8)
	var prima: Dictionary = Torneo.attuale.duplicate(true)
	Torneo.attuale = {}
	Torneo.carica()
	uguale("il torneo si rilegge uguale", prima["rounds"], Torneo.attuale["rounds"])
	uguale("e i numeri tornano interi", TYPE_INT, typeof(Torneo.attuale["size"]))
	Salvataggi.scrivi("torneo", Torneo.percorso, {"team": "Squadra Inventata", "rounds": [["Grem"]]}, Torneo.SALVATAGGIO_V)
	Torneo.carica()
	ok("un torneo con un club che non esiste si scarta", Torneo.attuale.is_empty())
	Torneo.nuovo()
	ok("nuovo torneo: il file sparisce", not Salvataggi.esiste(Torneo.percorso))
	var r: Dictionary = {}
	_inizio(4)
	r = Torneo.simula_la_tua(Rng.new(11))
	ok("simulare la tua partita registra il turno", Torneo.attuale["res"].size() >= 1 and r["messaggio"] != "")
	Torneo.nuovo()


func test_tabellone_importato_e_locale() -> void:
	_inizio(4)
	Torneo.attuale.erase("champ")
	Torneo.salva()
	ok("un torneo in corso senza campione si apre", Torneo.carica() == OK and Torneo.attuale.get("champ") == "")
	var rng := Rng.new(7)
	Torneo.registra(rng, true, 7, 4)
	var finale: Dictionary = Torneo.attuale.duplicate(true)
	Torneo.registra(rng, true, 7, 6)
	var vinto: Dictionary = Torneo.attuale.duplicate(true)
	ok("il campione coincide con la finale", SalvataggioFile._forma_altra("torneo", vinto))
	for errore in ["campione", "assente", "tipo", "duplicata", "turno", "risultato", "pareggio", "punteggio", "stato", "finale"]:
		var d: Dictionary = vinto.duplicate(true)
		match errore:
			"campione": d["champ"] = d["rounds"][0][0] if d["rounds"][0][0] != "Grem" else d["rounds"][0][1]
			"assente": d.erase("champ")
			"tipo": d["champ"] = 42
			"duplicata": d["rounds"][0][1] = d["rounds"][0][0]
			"turno": d["rounds"][0] = 4
			"risultato": d["res"][0][0] = [7]
			"pareggio": d["res"][0][0] = [3, 3]
			"punteggio": d["res"][0][0] = [70, 5]
			"stato": d["st"] = "out"
			"finale": d["rounds"][1].reverse()
		ok("backup respinto per " + errore, not SalvataggioFile._forma_altra("torneo", d))
		Salvataggi.scrivi("torneo", Torneo.percorso, d, Torneo.SALVATAGGIO_V)
		ok("stesso controllo locale per " + errore, Torneo.carica() == ERR_INVALID_DATA and Torneo.attuale.is_empty())
	Torneo.attuale = finale
	Torneo.registra(rng, false, 3, 7)
	ok("anche una sconfitta conserva il campione", Torneo.carica() == OK and Torneo.attuale["st"] == "out")
	Torneo.nuovo()
