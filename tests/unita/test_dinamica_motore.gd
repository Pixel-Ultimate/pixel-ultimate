extends Collaudo
## La difficolta' Dinamica nel motore: a un livello intero la partita e' identica, estrazione per estrazione, a quella della difficolta' fissa
## (stesso punteggio, stessa durata, stesse statistiche); al tetto (Estrema +5) la partita finisce regolarmente, senza blocchi ne' numeri non validi.


func area() -> String:
	return "motore"


func livello() -> String:
	return "pr"


func _partita(o: Dictionary) -> Dictionary:
	var suite: SuiteMotore = SuiteMotore.new(2, 4242)
	suite.sim.rng = Rng.new(4242)
	var r: Dictionary = suite.test_match(suite.ros(62.0, "dyn-a"), suite.ros(62.0, "dyn-b"), o)
	suite.chiudi()
	return r


func test_livello_intero_uguale_alla_fissa() -> void:
	var fissa: Dictionary = _partita({"lvl": 2, "len": 5})
	var dinamica: Dictionary = _partita({"lvl": 2, "len": 5, "dyn": 2.0})
	ok("Dinamica a Difficile: stesso punteggio della Difficile fissa", fissa["score"] == dinamica["score"], "%s / %s" % [fissa["score"], dinamica["score"]])
	ok("...e stessa partita, fotogramma per fotogramma", fissa["time"] == dinamica["time"] and fissa["st"] == dinamica["st"], "%s / %s" % [fissa["time"], dinamica["time"]])


func test_tetto_regolare() -> void:
	var r: Dictionary = _partita({"lvl": 3, "len": 5, "dyn": Difficolta.TETTO})
	ok("a Estrema +5 la partita finisce senza blocchi ne' numeri non validi", not r["stuck"] and int(r["nan"]) == 0 and maxf(r["score"][0], r["score"][1]) == 5.0, "%s" % [r["score"]])
