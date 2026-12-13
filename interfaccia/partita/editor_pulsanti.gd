class_name EditorPulsanti
extends Control
## Spostare i pulsanti di gioco (PWA: la schermata «posedit», 06-diagnostica-mira.js): si trascinano dove si vuole, «Ripristina» torna al posto
## predefinito, «Fatto» chiude. Le posizioni si salvano in frazioni dello schermo, cosi' valgono anche se cambia la misura.

signal chiuso()

const NOMI: Array = [["hammer", "Tuffo", PulsanteGioco.TUFFO, PulsanteGioco.ROSSO], ["throw", "Handblock", PulsanteGioco.MANO, PulsanteGioco.ROSSO],
	["sprint", "Scatto", PulsanteGioco.FULMINE, PulsanteGioco.SCURO]]

var _imp: Node
var _pulsanti: Dictionary = {}   ## nome -> PulsanteGioco
var _preso: String = ""


func _init(impostazioni: Node) -> void:
	_imp = impostazioni


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(SfondoSchermata.new())
	var testi: VBoxContainer = VBoxContainer.new()
	testi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	testi.offset_left = 40
	testi.offset_right = -40
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(testi)
	for v in [["Trascina i pulsanti dove vuoi", 22, 0.75], ["Handblock (la mano) e tuffo compaiono solo in difesa, lo scatto sui lanci lunghi. In attacco si lancia con le dita", 17, 0.6]]:
		var l: Label = TemaPixel.etichetta(v[0], v[1], Color(1, 1, 1, v[2]))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		testi.add_child(l)
	var barra: HBoxContainer = HBoxContainer.new()
	barra.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	barra.offset_top = Layout.margine("top")
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 10)
	add_child(barra)
	var fatto: Button = TemaPixel.pulsante("Fatto", "go")
	fatto.name = "fatto"
	fatto.pressed.connect(func() -> void:
		queue_free()
		chiuso.emit())
	barra.add_child(fatto)
	var ripristina: Button = TemaPixel.pulsante("Ripristina", "sec")
	ripristina.name = "ripristina"
	ripristina.pressed.connect(func() -> void:
		_imp.imposta("posizioni", {})
		disponi())
	barra.add_child(ripristina)
	for v in NOMI:
		var b: PulsanteGioco = PulsanteGioco.new(v[1], v[2], v[3])
		b.name = "posto_" + str(v[0])
		var quale: String = v[0]
		b.gui_input.connect(func(e: InputEvent) -> void: _su_pulsante(quale, e))
		add_child(b)
		_pulsanti[quale] = b
	resized.connect(disponi)
	disponi()


func _lato() -> float:
	return PulsanteGioco.lato(size.y, int(_imp.ottieni("pulsanti")))


## PWA: layoutButtons().
func disponi() -> void:
	var tb: float = _lato()
	var centri: Dictionary = PulsanteGioco.disposizione(size, tb, _imp.ottieni("posizioni"), Layout.sicuri())
	for nome in _pulsanti:
		var b: PulsanteGioco = _pulsanti[nome]
		b.size = Vector2(tb, tb)
		b.position = centri[nome] - b.size / 2.0


## Il trascinamento: il pulsante segue il dito e al rilascio la posizione si salva.
func _su_pulsante(nome: String, e: InputEvent) -> void:
	var b: PulsanteGioco = _pulsanti[nome]
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (e as InputEventMouseButton).pressed:
			_preso = nome
		elif _preso == nome:
			_preso = ""
			sposta(nome, b.position + b.size / 2.0)
	elif e is InputEventMouseMotion and _preso == nome:
		b.position = (b.position + (e as InputEventMouseMotion).relative).clamp(Vector2(2, 2), size - b.size - Vector2(2, 2))


## Salva il centro di un pulsante come frazione dello schermo.
func sposta(nome: String, centro_nuovo: Vector2) -> void:
	var posti: Dictionary = (_imp.ottieni("posizioni") as Dictionary).duplicate(true)
	posti[nome] = [clampf(centro_nuovo.x / size.x, 0.0, 1.0), clampf(centro_nuovo.y / size.y, 0.0, 1.0)]
	var centri: Dictionary = PulsanteGioco.disposizione(size, _lato(), posti, Layout.sicuri(), false)
	if centri.is_empty():
		disponi()
		return
	var scelto: Vector2 = centri[nome]
	posti[nome] = [scelto.x / size.x, scelto.y / size.y]
	_imp.imposta("posizioni", posti)
	disponi()
