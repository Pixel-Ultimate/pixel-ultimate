extends Node
## Scorrere con il dito ovunque, come sul web, senza barra di scorrimento (autoload «Scorrimento»). In Godot il trascinamento arriva alla lista che scorre solo se i riquadri e i
## pulsanti al suo interno lo lasciano passare: qui ogni controllo che entra in un'area che scorre viene impostato su «lascia passare». I pulsanti restano
## premibili e, quando il dito comincia a trascinare, annullano il tocco da soli. Restano fermi i controlli che il dito lo usano per se' (barre, campi di testo).
## Dopo una spinta la lista continua a scorrere da sola: il tocco che arriva in quel momento serve a fermarla, non a premere il pulsante che passa sotto il dito
## (in Godot lo premeva, e la lista non si fermava). Costo: un confronto a ogni tocco e a ogni passo dello scorrimento, niente a ogni fotogramma.
## Una lista che continua sotto il bordo lo fa vedere: in basso una sfumatura con una freccetta, finche' non si arriva in fondo. Il disegno sta nell'interfaccia
## (IndizioScorrimento): qui si dice solo che e' nata una lista (`lista_nuova`), e la navigazione li collega.

## E' entrata nell'albero una lista che scorre (l'id dell'istanza), dopo che chi l'ha creata ha potuto impostarla.
signal lista_nuova(id: int)

## Il movimento, in unita' dell'interfaccia, sotto il quale e' un tocco e non uno scorrimento (un dito non sta mai perfettamente fermo).
const SOGLIA: int = 8
## Una lista che si e' mossa da meno di cosi' (millisecondi) senza dita sullo schermo sta ancora scorrendo da sola.
const IN_CORSA_MS: int = 90

var _mossa_id: int = 0       # l'ultima lista che si e' mossa
var _mossa_ms: int = -100000
var _dita: Dictionary = {}   # le dita sullo schermo (indice -> true)
var _ferma: bool = false     # il tocco in corso e' servito a fermare una lista: non arriva ai pulsanti
var _contatto: bool = false  # un dito e' appoggiato (dal primo evento del tocco all'ultimo dito alzato)
var _spinta: bool = false    # l'ultimo dito si e' alzato con la lista in movimento: puo' scorrere da sola


func _enter_tree() -> void:   # prima delle altre scene: anche i controlli della prima passano di qui
	get_tree().node_added.connect(_su_nodo)
	add_child(CampoVisibile.new())   # la tastiera non deve coprire il campo in cui si scrive


func _su_nodo(n: Node) -> void:
	if n is ScrollContainer:
		var sc: ScrollContainer = n
		sc.scroll_deadzone = SOGLIA
		var id: int = sc.get_instance_id()
		sc.get_v_scroll_bar().value_changed.connect(_mossa.bind(id))
		sc.get_h_scroll_bar().value_changed.connect(_mossa.bind(id))
		_nascondi_barre.call_deferred(n.get_instance_id())
		lista_nuova.emit.call_deferred(id)
	if n is Control:
		_lascia_passare.call_deferred(n.get_instance_id())   # dopo: chi crea il controllo puo' ancora impostarlo


## Niente barra grigia di scorrimento: si scorre con il dito e la barra non toglie piu' spazio alla pagina. Le liste che non scorrono (DISABLED) restano cosi'.
func _nascondi_barre(id: int) -> void:
	var s: ScrollContainer = instance_from_id(id) as ScrollContainer
	if s == null:
		return
	if s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO:
		s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if s.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO:
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER


func _lascia_passare(id: int) -> void:
	var c: Control = instance_from_id(id) as Control
	if c == null or c.mouse_filter != Control.MOUSE_FILTER_STOP or c is ScrollBar or c is Slider or c is LineEdit or c is TextEdit:
		return
	var su: Node = c.get_parent()
	while su != null:
		if su is ScrollContainer:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		su = su.get_parent()


func _mossa(_valore: float, id: int) -> void:
	_mossa_id = id
	_mossa_ms = Time.get_ticks_msec()


## Il tocco che ferma una lista ancora in corsa ferma la lista e non arriva all'interfaccia: ne' il tocco ne' il clic che Godot ne ricava (pressione,
## movimento e rilascio, tutti insieme, cosi' l'interfaccia non resta mai con un tocco a meta'). Si decide al primo evento del tocco: Godot manda prima
## il clic ricavato e poi il tocco.
func _input(e: InputEvent) -> void:
	var clic: bool = (e is InputEventMouse) and e.device == InputEvent.DEVICE_ID_EMULATION
	if not (clic or e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	var in_corsa: bool = Time.get_ticks_msec() - _mossa_ms < IN_CORSA_MS
	var giu: bool = (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed) or (e is InputEventMouseButton and (e as InputEventMouseButton).pressed)
	if giu and not _contatto:
		_contatto = true
		var lista: ScrollContainer = instance_from_id(_mossa_id) as ScrollContainer if _spinta and in_corsa else null
		_ferma = lista != null and lista.is_visible_in_tree()   # una lista sparita (schermata cambiata) non si ferma: il tocco vale normalmente
		_spinta = false
		if _ferma:   # riassegnare la posizione annulla la corsa (in Godot set_v_scroll e set_h_scroll chiamano _cancel_drag)
			lista.scroll_vertical = lista.scroll_vertical
			lista.scroll_horizontal = lista.scroll_horizontal
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if t.pressed:
			_dita[t.index] = true
		else:
			_dita.erase(t.index)
			if _dita.is_empty():
				_contatto = false
				_spinta = in_corsa and not _ferma   # alzato con la lista in movimento: ora corre da sola (il dito che l'ha fermata non la spinge)
	if _ferma:
		get_viewport().set_input_as_handled()


## Quando l'app perde il fuoco iOS dimentica le dita appoggiate senza dire che si sono alzate: una rimasta in elenco (il secondo dito) terrebbe «aperto» il
## contatto per sempre e, se stava fermando una lista, tutti i tocchi successivi verrebbero scartati.
func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_APPLICATION_FOCUS_OUT or cosa == NOTIFICATION_APPLICATION_PAUSED:
		_dita.clear()
		_contatto = false
		_ferma = false
		_spinta = false
