class_name IndizioScorrimento
extends Node2D
## Il segno che una lista continua sotto il bordo: una freccetta verso il basso in fondo alla lista. Si vede solo se c'e' altro
## sotto e sparisce quando si arriva in fondo. Lo aggiunge a ogni lista che scorre in verticale l'autoload «Scorrimento».
## E' un Node2D figlio interno della lista: i contenitori impaginano solo i Control, quindi la lista non lo tratta come contenuto e non lo
## sposta quando scorre. Non e' «top_level» (come era prima): un elemento top_level si disegna sopra tutto, e la freccia della schermata
## sotto passava sopra le finestre aperte (due frecce). Cosi' una finestra aperta dopo lo copre. Si ridisegna solo quando la lista
## scorre o cambia misura (niente lavoro a ogni fotogramma).

const ALTEZZA: float = 34.0
## Pixel di contenuto nascosto sotto i quali non vale la pena segnalarlo (un bordo o un'ombra).
const MARGINE_FONDO: float = 16.0

var _lista: ScrollContainer
var _lato: float


static func aggiungi(id: int) -> void:
	var lista: ScrollContainer = instance_from_id(id) as ScrollContainer
	if lista == null or not lista.is_inside_tree() or lista.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return
	var i: IndizioScorrimento = IndizioScorrimento.new()
	i._lista = lista
	lista.add_child(i, false, Node.INTERNAL_MODE_BACK)   # interno: chi cerca i figli della lista non lo vede


func _ready() -> void:
	name = "indizio_scorrimento"
	_lista.resized.connect(_aggiorna)
	_lista.item_rect_changed.connect(_aggiorna)
	_lista.visibility_changed.connect(_aggiorna)
	var barra: VScrollBar = _lista.get_v_scroll_bar()
	barra.value_changed.connect(func(_v: float) -> void: _aggiorna())
	barra.changed.connect(_aggiorna)   # il contenuto e' cresciuto o calato
	_aggiorna.call_deferred()


func _aggiorna() -> void:
	if not is_instance_valid(_lista):
		return
	var barra: VScrollBar = _lista.get_v_scroll_bar()
	var fondo: float = float(_lista.get_meta("fondo_sicuro", 0))   # lo spazio vuoto in fondo alla lista sopra l'indicatore Home (GuscioSchermata._metti_fondo)
	var resta: float = barra.max_value - barra.page - barra.value - fondo
	var serve: bool = _lista.is_visible_in_tree() and resta > MARGINE_FONDO and _lista.size.y > ALTEZZA * 3.0
	if serve:
		# La freccia resta nella corsia della barra, fuori dalla colonna di testo.
		_lato = clampf(barra.size.x, 8.0, 20.0)
		position = Vector2(_lista.size.x - _lato, _lista.size.y - fondo - ALTEZZA)
	if visible != serve:
		visible = serve
	elif serve:
		queue_redraw()


func _draw() -> void:
	var cx: float = _lato / 2.0
	var y: float = ALTEZZA - 15.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(_lato, y), Vector2(cx, y + cx + 2)]), Color(0, 0, 0, 0.75))
	draw_colored_polygon(PackedVector2Array([Vector2(2, y + 1), Vector2(_lato - 2, y + 1), Vector2(cx, y + cx)]), TemaPixel.ACCENT)
