extends Collaudo
## L'Amministrazione ha un interruttore unico (`UtAmministrazione.abilitata`): acceso, il gioco e' quello di sempre; spento, la voce nel menu «Altro» sparisce, la scena si richiude e
## il Negozio non chiede ne' concede nulla di illimitato. Cosi' si puo' togliere dalla build senza toccare altro (docs/SICUREZZA.md, «Rimozione dell'Amministrazione»).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _voci_menu() -> Array:   # va atteso: la schermata si costruisce al primo fotogramma
	var radice: Control = (load("res://app/main.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	await albero.process_frame
	var altro: Button = radice.find_child("altro", true, false) as Button
	altro.pressed.emit()
	var menu: Control = radice.find_child("menu_altro", true, false) as Control
	var voci: Array = menu.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	radice.queue_free()
	await albero.process_frame
	return voci


func test_interruttore() -> void:
	primi_passi_gia_fatti()
	var prima: bool = UtAmministrazione.abilitata
	ok("di serie l'Amministrazione c'e'", UtAmministrazione.disponibile())
	var acceso: Array = await _voci_menu()
	ok("acceso: il menu ha Impostazioni e Amministrazione", acceso.has("Impostazioni") and acceso.has("Amministrazione"), str(acceso))
	UtAmministrazione.abilitata = false
	ok("spento: non e' disponibile", not UtAmministrazione.disponibile())
	var spento: Array = await _voci_menu()
	ok("spento: nel menu resta solo Impostazioni", spento.has("Impostazioni") and not spento.has("Amministrazione"), str(spento))
	UtAmministrazione.abilitata = prima
