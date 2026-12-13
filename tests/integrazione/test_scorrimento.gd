extends Collaudo
## Scorrere trascinando il dito anche partendo da un pulsante o da un riquadro (come sul web), senza premerlo. E il tocco che ferma una lista ancora
## in corsa dopo una spinta la ferma senza premere il pulsante che passa sotto il dito.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _tocco(vp: Viewport, dove: Vector2, giu: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if giu else 0
	e.pressed = giu
	e.position = dove
	e.global_position = dove
	vp.push_input(e, true)


func _muovi(vp: Viewport, dove: Vector2, di: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = dove
	e.global_position = dove
	e.relative = di
	e.screen_relative = di
	vp.push_input(e, true)


func test_trascinando_su_un_pulsante_si_scorre() -> void:
	await albero.process_frame
	var emulava: bool = Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true   # senza schermo tattile Godot non scorre col trascinamento
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(400, 300)
	albero.root.add_child(vp)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size = Vector2(400, 300)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(col)
	var premuti: Array = [0]
	for i in 20:
		var carta: PanelContainer = PanelContainer.new()
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 60)
		b.text = str(i)
		b.pressed.connect(func() -> void: premuti[0] += 1)
		carta.add_child(b)
		col.add_child(carta)
	vp.add_child(scorri)
	await albero.process_frame
	await albero.process_frame
	_tocco(vp, Vector2(100, 200), true)
	for i in 6:
		_muovi(vp, Vector2(100, 200 - 20 * (i + 1)), Vector2(0, -20))
		await albero.process_frame
	var finito: Array[bool] = [false]
	scorri.scroll_ended.connect(func() -> void: finito[0] = true, CONNECT_ONE_SHOT)
	_tocco(vp, Vector2(100, 80), false)
	await albero.process_frame
	ok("trascinando si scorre", scorri.scroll_vertical > 60, str(scorri.scroll_vertical))
	ok("e il pulsante non viene premuto", premuti[0] == 0, str(premuti[0]))
	# Godot consuma il primo tocco mentre la lista ha ancora inerzia.
	var scadenza: int = Time.get_ticks_msec() + 5000
	while not finito[0] and Time.get_ticks_msec() < scadenza:
		await albero.process_frame
	ok("lo scorrimento finisce dopo il rilascio", finito[0])
	_tocco(vp, Vector2(100, 100), true)
	_tocco(vp, Vector2(100, 100), false)
	await albero.process_frame
	ok("un tocco fermo preme ancora", premuti[0] == 1, str(premuti[0]))
	vp.queue_free()
	Input.emulate_touch_from_mouse = emulava


## Un dito vero: il clic che Godot ricava dal tocco e poi il tocco (sul telefono lo fa Input; nelle prove senza schermo si manda a mano), dalla finestra principale,
## cosi' passano dall'autoload «Scorrimento» come sul telefono.
func _dito(e: InputEvent) -> void:
	var m: InputEventMouse = null
	if e is InputEventScreenTouch:
		var b: InputEventMouseButton = InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = (e as InputEventScreenTouch).pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
		m = b
	else:
		var mm: InputEventMouseMotion = InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.relative = (e as InputEventScreenDrag).relative
		mm.screen_relative = mm.relative
		mm.velocity = (e as InputEventScreenDrag).velocity
		m = mm
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.position = e.get("position")
	m.global_position = m.position
	albero.root.push_input(m, true)   # prima il clic ricavato, poi il tocco: l'ordine di Input; coordinate della pagina (la finestra delle prove e' rimpicciolita)
	albero.root.push_input(e, true)
	await albero.process_frame


func _spinta() -> void:
	var t: InputEventScreenTouch = InputEventScreenTouch.new()
	t.position = Vector2(30, 56)
	t.pressed = true
	await _dito(t)
	for k in 4:
		var d: InputEventScreenDrag = InputEventScreenDrag.new()
		d.position = Vector2(30, 56 - 12 * (k + 1))
		d.relative = Vector2(0, -12)
		d.velocity = Vector2(0, -720)
		await _dito(d)
	var u: InputEventScreenTouch = InputEventScreenTouch.new()
	u.position = Vector2(30, 8)
	await _dito(u)


func _tocca(dove: Vector2) -> void:
	var t: InputEventScreenTouch = InputEventScreenTouch.new()
	t.position = dove
	t.pressed = true
	await _dito(t)
	var u: InputEventScreenTouch = InputEventScreenTouch.new()
	u.position = dove
	await _dito(u)


func test_il_tocco_che_ferma_la_lista_non_preme() -> void:
	var emulava: bool = Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size = Vector2(60, 60)   # dentro la finestra delle prove senza schermo (64x64)
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col: VBoxContainer = VBoxContainer.new()
	scorri.add_child(col)
	var premuti: Array = [0]
	for i in 30:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(56, 18)
		b.pressed.connect(func() -> void: premuti[0] += 1)
		col.add_child(b)
	albero.root.add_child(scorri)
	await albero.process_frame
	await albero.process_frame
	await _spinta()
	var prima: int = scorri.scroll_vertical
	await albero.process_frame
	ok("dopo la spinta la lista corre da sola", scorri.scroll_vertical > prima, "%d -> %d" % [prima, scorri.scroll_vertical])
	await _tocca(Vector2(30, 30))
	var fermata: int = scorri.scroll_vertical
	for i in 20:
		await albero.process_frame
	ok("il tocco durante la corsa la ferma", scorri.scroll_vertical == fermata, "%d -> %d" % [fermata, scorri.scroll_vertical])
	ok("e non preme il pulsante sotto il dito", premuti[0] == 0, str(premuti[0]))
	await _spinta()
	for i in 240:
		await albero.process_frame
	ok("una nuova spinta scorre ancora", scorri.scroll_vertical > fermata, "%d -> %d" % [fermata, scorri.scroll_vertical])
	await _tocca(Vector2(30, 30))
	await albero.process_frame
	ok("a lista ferma il tocco preme come sempre", premuti[0] == 1, str(premuti[0]))
	scorri.queue_free()
	Input.emulate_touch_from_mouse = emulava


func test_la_lista_lunga_mostra_che_continua() -> void:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(300, 200)
	albero.root.add_child(vp)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size = Vector2(300, 200)
	var col: VBoxContainer = VBoxContainer.new()
	scorri.add_child(col)
	var alto: Control = Control.new()
	alto.custom_minimum_size = Vector2(10, 600)
	col.add_child(alto)
	vp.add_child(scorri)
	for i in 4:
		await albero.process_frame
	var indizio: Node2D = scorri.get_node_or_null("indizio_scorrimento") as Node2D
	ok("una lista che continua sotto ha l'indizio in fondo", indizio != null and indizio.visible and scorri.get_child_count() == 1, str(indizio))
	if indizio != null:
		ok("la freccia resta al margine destro, lontana dal centro delle scritte", indizio.position.x >= scorri.size.x - 20)
		ok("e sta sul bordo basso della lista", is_equal_approx(indizio.global_position.y + IndizioScorrimento.ALTEZZA, scorri.get_global_rect().end.y))
		ok("e non e' top_level: una finestra aperta sopra la copre (prima la freccia della schermata sotto passava sopra)", not indizio.top_level)
		ok("e la lista non lo impagina come contenuto", col.size.y >= 600.0, str(col.size))
		scorri.scroll_vertical = 1000
		await albero.process_frame
		ok("arrivati in fondo sparisce", not indizio.visible)
		alto.custom_minimum_size = Vector2(10, 100)
		scorri.scroll_vertical = 0
		await albero.process_frame
		await albero.process_frame
		ok("una lista che sta tutta nello schermo non ce l'ha", not indizio.visible)
	vp.queue_free()


## Una schermata con la lista in fondo e i margini di un iPhone in orizzontale: la lista arriva al bordo dello schermo (niente striscia vuota che taglia
## le carte) e a fine lista l'ultima riga resta sopra l'indicatore Home. Con dei pulsanti sotto la lista lo spazio di fondo resta alla colonna.
func test_la_lista_in_fondo_arriva_al_bordo() -> void:
	Layout.forzati = {"left": 59, "top": 0, "right": 59, "bottom": 21}
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(844, 390)
	albero.root.add_child(vp)
	var g: GuscioSchermata = GuscioSchermata.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp.add_child(g)
	g.costruisci("Prova", "")
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(col)
	var ultima: Control = null
	for i in 12:
		ultima = Button.new()
		ultima.custom_minimum_size = Vector2(0, 60)
		col.add_child(ultima)
	g.corpo.add_child(scorri)
	g.call("_lista_nuova", scorri.get_instance_id())
	g.call("_lista_nuova", scorri.get_instance_id())   # anche se l'autoload la segnala di nuovo, lo spazio si aggiunge una volta sola
	await albero.process_frame
	await albero.process_frame
	uguale("la lista in fondo arriva al bordo dello schermo", 390.0, scorri.get_global_rect().end.y)
	scorri.scroll_vertical = 100000
	await albero.process_frame
	await albero.process_frame
	ok("a fine lista l'ultima riga resta sopra l'indicatore Home", ultima.get_global_rect().end.y <= 390.0 - 21.0, str(ultima.get_global_rect().end.y))
	g.svuota()
	var piede: Button = Button.new()
	piede.custom_minimum_size = Vector2(0, 40)
	var corta: ScrollContainer = ScrollContainer.new()
	corta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corta.add_child(VBoxContainer.new())
	g.corpo.add_child(corta)
	g.corpo.add_child(piede)
	await albero.process_frame
	g.call("_lista_nuova", corta.get_instance_id())
	await albero.process_frame
	await albero.process_frame
	ok("con un pulsante sotto la lista lo spazio di fondo resta: il pulsante sta sopra l'indicatore", piede.get_global_rect().end.y <= 390.0 - 21.0 and piede.get_global_rect().end.y >= 390.0 - 22.0, str(piede.get_global_rect().end.y))
	Layout.forzati = {}
	vp.queue_free()
	await albero.process_frame
