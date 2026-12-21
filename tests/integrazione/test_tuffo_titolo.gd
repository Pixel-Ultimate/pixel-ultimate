extends Collaudo
## Sequenza del titolo, gestione del primo avvio e finale accessibile.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _titolo() -> Array:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(844, 390)
	albero.root.add_child(vp)
	var radice: Control = (load("res://app/main.tscn") as PackedScene).instantiate() as Control
	vp.add_child(radice)
	await albero.process_frame
	await albero.process_frame
	return [vp, radice.find_child("tuffo", true, false)]


func test_tuffo() -> void:
	var prima: int = Animazioni.forzato
	var gia_vista: bool = TuffoTitolo.vista
	Animazioni.forzato = 0
	TuffoTitolo.vista = false
	var a: Array = await _titolo()
	var tuffo: TuffoTitolo = a[1]
	ok("il titolo ha il giocatore, ancora in corsa", tuffo != null and not tuffo.fatto)
	ok("i tocchi passano al menu", tuffo.mouse_filter == Control.MOUSE_FILTER_IGNORE and tuffo._insegna.disco_esterno)
	var attesa := Control.new()
	tuffo.add_child(attesa)
	tuffo.attendi(attesa)
	var tempo: float = tuffo.t
	tuffo._process(0.05)
	ok("il primo avviso sospende la sequenza", tuffo.t == tempo)
	attesa.free()
	tuffo._process(0.05)
	ok("dopo gli avvisi si avvia la corsa", tuffo.t > tempo)
	tuffo.avanza(4.0 - tuffo.t)
	ok("la presa non ferma più la scena", not tuffo.fatto and TuffoTitolo.vista)
	var caricamento: Vector2 = tuffo._posizione_disco(276)
	var rilascio: Vector2 = tuffo._posizione_disco(TuffoTitolo.LANCIO)
	ok("il disco attraversa il corpo durante il rovescio", caricamento.x < 390.0 and rilascio.x > 470.0)
	ok("dopo il lancio il disco esce a destra", tuffo._posizione_disco(380).x > 844)
	tuffo.avanza(3.0)
	ok("il giocatore è uscito prima del ritorno al centro", tuffo.t * TuffoTitolo.FPS >= TuffoTitolo.POSE.size() and tuffo._posizione_disco(420).x > 422)
	tuffo.avanza(3.0)
	ok("resta il disco centrato sotto la targa", tuffo.fatto and tuffo._posizione_disco(590).is_equal_approx(Vector2(422, 182)))
	a[0].queue_free()
	await albero.process_frame
	var b: Array = await _titolo()
	ok("al ritorno si vede il finale", (b[1] as TuffoTitolo).fatto)
	b[0].queue_free()
	await albero.process_frame
	TuffoTitolo.vista = false
	Animazioni.forzato = 1
	var c: Array = await _titolo()
	ok("con «riduci animazioni» e' ferma subito", (c[1] as TuffoTitolo).fatto and (c[1] as TuffoTitolo).t == 0.0)
	var ridotto: TuffoTitolo = c[1]
	ridotto.avanza(1.0)
	ok("il finale ridotto non oscilla e non avvia effetti", not ridotto.is_processing() and ridotto._fase == 0.0 and ridotto._suono == 0)
	c[0].queue_free()
	await albero.process_frame
	Animazioni.forzato = prima
	TuffoTitolo.vista = gia_vista


func test_atlante_titolo() -> void:
	var limiti := Rect2(Vector2.ZERO, TuffoTitolo.ATLANTE.get_size())
	var valido: bool = TuffoTitolo.POSE.size() >= TuffoTitolo.RIENTRO
	for riga in TuffoTitolo.POSE:
		if riga.size() != 11 or not limiti.encloses(Rect2(riga[0], riga[1], riga[2], riga[3])):
			valido = false
			break
	ok("tutte le pose sono complete e dentro l’atlante", valido)
