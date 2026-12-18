class_name Interruttore
extends SchedaScelta
## Una riga con interruttore: titolo con «sì/no», spiegazione e a destra la levetta (verde accesa, grigia spenta). Tutta la riga si tocca (PWA: .swr, role=switch).

var acceso: bool = false

var _stato: Label
var _spiega: Label
var _leva: Control
var _testo_acceso: String
var _testo_spento: String


func _init(titolo: String, testo_acceso: String, testo_spento: String) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	super(riga, "", Vector2(8, 5), 48.0)
	_testo_acceso = testo_acceso
	_testo_spento = testo_spento
	for stato in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(stato, TemaPixel.riquadro(Color("#304564"), Color.BLACK, 3))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", 0)
	testi.alignment = BoxContainer.ALIGNMENT_CENTER   # se la riga si allarga, il testo resta a meta' altezza
	riga.add_child(testi)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 4)
	testi.add_child(testa)
	var nome: Label = TemaPixel.etichetta(titolo, 18)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testa.add_child(nome)
	_stato = TemaPixel.etichetta("", 18)
	testa.add_child(_stato)
	_spiega = TemaPixel.etichetta("", 15, TemaPixel.MUTE)
	_spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spiega.add_theme_constant_override("line_spacing", -4)
	testi.add_child(_spiega)
	_leva = Control.new()
	_leva.custom_minimum_size = Vector2(58, 30)
	_leva.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_leva.draw.connect(_disegna_leva)
	riga.add_child(_leva)
	for e in riga.find_children("*", "Control", true, false):
		(e as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	imposta(false)


func imposta(si: bool) -> void:
	acceso = si
	_stato.text = "· sì" if si else "· no"
	_stato.add_theme_color_override("font_color", Color("#8cf0a8") if si else TemaPixel.MUTE)
	_spiega.text = _testo_acceso if si else _testo_spento
	_leva.queue_redraw()


func _disegna_leva() -> void:
	_leva.draw_rect(Rect2(0, 0, 58, 30), Color.BLACK)
	_leva.draw_rect(Rect2(3, 3, 52, 24), Color("#2f7b4f") if acceso else Color("#3f5a81"))
	var x: float = 32.0 if acceso else 6.0
	_leva.draw_rect(Rect2(x, 6, 20, 18), Color.BLACK)
	_leva.draw_rect(Rect2(x + 2, 8, 16, 14), Color.WHITE if acceso else Color("#dde6f1"))
