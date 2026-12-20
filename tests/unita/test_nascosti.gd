extends Collaudo
## I giocatori nascosti (GiocatoriNascosti, solo app): si nascondono, si ritrovano dopo la chiusura, sparisce dalle liste, il file non cresce senza fine.

const FILE: String = "user://prova_nascosti.json"


func area() -> String:
	return "app"


func _prepara() -> void:
	GiocatoriNascosti.percorso = FILE
	DirAccess.remove_absolute(FILE)
	GiocatoriNascosti.ricarica()


func _chiudi() -> void:
	DirAccess.remove_absolute(FILE)
	GiocatoriNascosti.percorso = GiocatoriNascosti.PERCORSO
	GiocatoriNascosti.ricarica()


func test_nascondi_e_ritrova() -> void:
	_prepara()
	ok("all'inizio non c'e' nessuno", GiocatoriNascosti.quanti() == 0 and not GiocatoriNascosti.ha("x"))
	uguale("si nasconde", OK, GiocatoriNascosti.nascondi("x", "Brutto"))
	ok("ora c'e'", GiocatoriNascosti.ha("x") and GiocatoriNascosti.quanti() == 1)
	GiocatoriNascosti.ricarica()   # come dopo aver chiuso e riaperto il gioco: si rilegge dal file
	ok("dopo la chiusura c'e' ancora", GiocatoriNascosti.ha("x"))
	ok("un id vuoto non si nasconde", GiocatoriNascosti.nascondi("", "n") != OK)
	uguale("si rimettono tutti", OK, GiocatoriNascosti.mostra_tutti())
	GiocatoriNascosti.ricarica()
	ok("e il file lo ricorda", not GiocatoriNascosti.ha("x") and GiocatoriNascosti.quanti() == 0)
	_chiudi()


func test_liste_senza_nascosti() -> void:
	_prepara()
	var lista: Array = [{"id": "a", "n": "A"}, {"id": "b", "n": "B"}, {"id": "c", "n": "C"}]
	ok("senza nascosti la lista e' la stessa", GiocatoriNascosti.senza(lista).size() == 3)
	GiocatoriNascosti.nascondi("b", "B")
	var resto: Array = GiocatoriNascosti.senza(lista)
	ok("via solo il nascosto", resto.size() == 2 and resto[0]["id"] == "a" and resto[1]["id"] == "c")
	ok("la lista originale non cambia", lista.size() == 3)
	_chiudi()


func test_limite() -> void:
	_prepara()
	for i in GiocatoriNascosti.MASSIMO + 5:
		GiocatoriNascosti.nascondi("g%d" % i, "N")
	uguale("il file non cresce oltre il massimo", GiocatoriNascosti.MASSIMO, GiocatoriNascosti.quanti())
	ok("si dimenticano i piu' vecchi", not GiocatoriNascosti.ha("g0") and GiocatoriNascosti.ha("g%d" % (GiocatoriNascosti.MASSIMO + 4)))
	_chiudi()
