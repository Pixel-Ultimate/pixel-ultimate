class_name FinestraGiocatore
extends Control
## La scheda a tutta area di un giocatore: bordo e testata nel colore del ruolo, frecce per passare al giocatore vicino, ✕, e sotto il contenuto che scorre.
## PWA: .pcov, .pcpanel, .pcph, .pcbd (04-carriera-e-pannelli.css, 05-schermi-grandi-e-tocco.css). Solo disegno: chi la usa riempie `testata` e `corpo`.

signal chiusa
signal vicino(passo: int)

var testata: HBoxContainer
var comandi: HBoxContainer   ## in testata, a destra: i pulsanti delle linee
var corpo: VBoxContainer

var _pannello: PanelContainer
var _scorri: ScrollContainer
var _area: Rect2


## `area`: il riquadro da coprire (il contenuto della schermata, senza barra in alto e fila delle sezioni).
func _init(area: Rect2, colore: Color, con_frecce: bool = true) -> void:
	_area = area
	position = area.position
	size = area.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var velo: ColorRect = ColorRect.new()
	velo.color = Color(23 / 255.0, 33 / 255.0, 48 / 255.0, 0.82)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			chiusa.emit())   # un tocco fuori dalla scheda la chiude
	add_child(velo)
	_pannello = PanelContainer.new()
	var bordo: StyleBoxFlat = StyleBoxFlat.new()
	bordo.bg_color = Color("#334a6a")
	bordo.border_color = colore
	bordo.set_border_width_all(4)
	bordo.set_content_margin_all(4)
	bordo.shadow_color = Color.BLACK
	bordo.shadow_size = 4
	_pannello.add_theme_stylebox_override("panel", bordo)
	add_child(_pannello)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_pannello.add_child(col)
	var fascia: PanelContainer = PanelContainer.new()
	var sf: StyleBoxFlat = StyleBoxFlat.new()
	sf.bg_color = colore
	sf.content_margin_left = 8
	sf.content_margin_right = 6
	sf.content_margin_top = 4
	sf.content_margin_bottom = 6
	fascia.add_theme_stylebox_override("panel", sf)
	col.add_child(fascia)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	fascia.add_child(riga)
	testata = HBoxContainer.new()
	testata.add_theme_constant_override("separation", 10)
	testata.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(testata)
	comandi = HBoxContainer.new()
	comandi.add_theme_constant_override("separation", 6)
	comandi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(comandi)
	for freccia in [["‹", -1, "precedente"], ["›", 1, "successivo"]] if con_frecce else []:
		var b: Button = _quadrato(freccia[0], Color(0, 0, 0, 0.35), Color.BLACK)
		b.name = freccia[2]
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void: vicino.emit(freccia[1]))
		riga.add_child(b)
	var x: Button = _quadrato("×", Color.BLACK, Color.WHITE)
	x.name = "chiudi_scheda"
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(func() -> void: chiusa.emit())
	riga.add_child(x)
	_scorri = ScrollContainer.new()
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scorri)
	var margine: MarginContainer = MarginContainer.new()
	margine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lato in ["left", "right"]:
		margine.add_theme_constant_override("margin_" + lato, 8)
	margine.add_theme_constant_override("margin_top", 6)
	margine.add_theme_constant_override("margin_bottom", 8)
	_scorri.add_child(margine)
	corpo = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 6)
	margine.add_child(corpo)


func _ready() -> void:
	_sistema.call_deferred()
	corpo.minimum_size_changed.connect(func() -> void: _sistema.call_deferred())


## Larga al massimo 760, alta quanto serve (poi scorre), al centro dell'area.
func _sistema() -> void:
	if not is_inside_tree():
		return
	var largo: float = minf(760.0, _area.size.x - 16.0)
	_pannello.custom_minimum_size.x = largo
	var fuori: float = _pannello.get_combined_minimum_size().y - _scorri.custom_minimum_size.y
	_scorri.custom_minimum_size.y = minf((_scorri.get_child(0) as Control).get_combined_minimum_size().y, maxf(80.0, _area.size.y - 12.0 - fuori))
	_pannello.reset_size()
	_pannello.position = ((_area.size - _pannello.size) / 2.0).floor()


func _quadrato(testo: String, fondo: Color, bordo: Color) -> Button:
	var b: Button = Button.new()
	b.text = testo
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.custom_minimum_size = Vector2(34, 34)
	b.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = fondo
	st.border_color = bordo
	st.set_border_width_all(3)
	for stato in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(stato, st)
	b.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	b.add_theme_font_size_override("font_size", 24)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	return b
