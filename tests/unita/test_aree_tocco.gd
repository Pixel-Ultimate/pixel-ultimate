extends Collaudo
## L'area di tocco dei pulsanti (PulsantePixel): arriva a 44 punti senza cambiare quello che si vede e senza rubare il tocco ai pulsanti vicini (Apple HIG).


func area() -> String:
	return "app"


func _pulsante(dim: Vector2) -> PulsantePixel:
	var b: PulsantePixel = PulsantePixel.new()   # senza i margini del tema, cosi' la dimensione chiesta si ottiene davvero (come Pausa e ATT/DIF: 26 e 24 unita' di altezza)
	b.custom_minimum_size = dim
	b.size = dim
	return b


func test_ogni_pulsante_del_tema_e_largo_al_tocco() -> void:
	var b: Button = TemaPixel.pulsante("Prova")
	ok("TemaPixel.pulsante crea un PulsantePixel (cosi' lo sono tutti, Pausa e ATT/DIF compresi)", b is PulsantePixel)
	b.free()   # un pulsante con testo lasciato vivo fa scrivere a Godot, in chiusura, errori di risorse non liberate (e la verifica diventa rossa)


func test_isolato_arriva_a_44_punti() -> void:
	PulsantePixel.punti_per_unita_prova = 1.0   # un iPhone 14: una unita' = un punto
	for dim in [Vector2(52, 26), Vector2(41, 24), Vector2(101, 30), Vector2(94, 25)]:
		var b: PulsantePixel = _pulsante(dim)
		var m: Vector2 = b.margine_tocco()
		uguale("%s: la dimensione chiesta e' quella vera" % dim, dim, b.size)
		ok("%s: l'area sensibile e' almeno 44x44" % dim, dim.x + 2.0 * m.x >= 43.99 and dim.y + 2.0 * m.y >= 43.99, str(m))
		ok("%s: il centro risponde, un punto lontano no" % dim, b._has_point(dim * 0.5) and not b._has_point(Vector2(-60, -60)) and not b._has_point(dim + Vector2(60, 60)))
		ok("%s: il margine in alto risponde" % dim, b._has_point(Vector2(dim.x * 0.5, -m.y + 0.5)) if m.y > 0.0 else true)
		b.free()
	var grande: PulsantePixel = _pulsante(Vector2(120, 50))
	ok("un pulsante gia' grande non si allarga", grande.margine_tocco() == Vector2.ZERO and not grande._has_point(Vector2(-1, 25)))
	grande.free()
	PulsantePixel.punti_per_unita_prova = 0.0


func test_telefono_piccolo_si_allarga_di_piu_ma_con_un_tetto() -> void:
	PulsantePixel.punti_per_unita_prova = 0.79   # iPhone SE: servono 56 unita'
	var b: PulsantePixel = _pulsante(Vector2(52, 26))
	var m: Vector2 = b.margine_tocco()
	ok("piu' margine che su un iPhone 14", m.y > 9.0)
	ok("ma mai oltre il tetto", m.x <= PulsantePixel.MASSIMO_LATO and m.y <= PulsantePixel.MASSIMO_LATO, str(m))
	b.free()
	PulsantePixel.punti_per_unita_prova = 0.0


func test_non_ruba_il_tocco_ai_vicini() -> void:
	PulsantePixel.punti_per_unita_prova = 1.0
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 5)
	albero.root.add_child(riga)
	var a: PulsantePixel = _pulsante(Vector2(30, 24))
	var b: PulsantePixel = _pulsante(Vector2(30, 24))
	riga.add_child(a)
	riga.add_child(b)
	riga.size = Vector2(200, 60)
	await albero.process_frame
	var sopra_b: Vector2 = a.get_transform().affine_inverse() * (b.get_transform() * Vector2(1, 12))   # un punto dentro il disegno di B (1 unita' dal bordo), nelle coordinate di A: e' anche nel margine di A
	ok("la fessura tra i due e' nel margine di A (A e B sono a 5 unita')", a._has_point(Vector2(a.size.x + 2.0, 12.0)))
	ok("sopra il disegno di B, A non risponde", not a._has_point(sopra_b), str(sopra_b))
	ok("sopra il disegno di B risponde B", b._has_point(Vector2(1, 12)))
	b.visible = false
	ok("se il vicino e' nascosto, il margine di A torna intero", a._has_point(sopra_b))
	riga.free()
	PulsantePixel.punti_per_unita_prova = 0.0


func test_non_ruba_il_tocco_a_un_pulsante_in_un_altro_contenitore() -> void:
	PulsantePixel.punti_per_unita_prova = 1.0
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 5)
	albero.root.add_child(colonna)
	var riga_a: HBoxContainer = HBoxContainer.new()
	var riga_b: HBoxContainer = HBoxContainer.new()
	colonna.add_child(riga_a)
	colonna.add_child(riga_b)
	var a: PulsantePixel = _pulsante(Vector2(60, 24))
	var b: PulsantePixel = _pulsante(Vector2(60, 24))
	riga_a.add_child(a)
	riga_b.add_child(b)
	colonna.size = Vector2(200, 100)
	await albero.process_frame
	# la striscia sotto A (margine verticale 10) arriva fin dentro B, che sta in un'altra riga a 5 unita'
	var dentro_b: Vector2 = a.get_global_transform().affine_inverse() * (b.get_global_transform() * Vector2(30, 1))
	ok("quel punto e' nel margine di A (sotto il suo disegno)", dentro_b.y > a.size.y and dentro_b.y < a.size.y + a.margine_tocco().y, str(dentro_b))
	ok("sopra il disegno di B (altro contenitore), A non risponde", not a._has_point(dentro_b))
	ok("nella fessura vuota tra i due, A risponde", a._has_point(Vector2(30, a.size.y + 2.0)))
	b.visible = false
	ok("se B e' nascosto il margine di A torna intero", a._has_point(dentro_b))
	colonna.free()
	PulsantePixel.punti_per_unita_prova = 0.0
