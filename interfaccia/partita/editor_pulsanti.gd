class_name EditorPulsanti
extends Control
## Spostare i pulsanti di gioco (PWA: la schermata «posedit», 06-diagnostica-mira.js): si trascinano dove si vuole, «Ripristina» torna al posto
## predefinito, «Fatto» chiude. Le posizioni si salvano in frazioni dello schermo, cosi' valgono anche se cambia la misura.

signal chiuso()

const NOMI: Array = [["hammer", "Tuffo", PulsanteGioco.TUFFO, PulsanteGioco.ROSSO], ["throw", "Handblock", PulsanteGioco.MANO, PulsanteGioco.ROSSO],
	["sprint", "Scatto", PulsanteGioco.FULMINE, PulsanteGioco.SCURO]]

var _imp: Node
var _pulsanti: Dictionary = {}   ## nome -> Control
var _selezione := "leva"
var _misura: Button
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
	for v in [["Trascina i pulsanti dove vuoi", 22, 0.75], ["Tocca Joystick o Cambio e usa − e + per regolare la dimensione", 17, 0.6]]:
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
	var meno := TemaPixel.pulsante("−")
	meno.pressed.connect(func() -> void: ridimensiona(-10))
	barra.add_child(meno)
	_misura = TemaPixel.pulsante("")
	_misura.custom_minimum_size.x = 160
	_misura.pressed.connect(func() -> void:
		_selezione = "cambio" if _selezione == "leva" else "leva"
		_indica())
	barra.add_child(_misura)
	var piu := TemaPixel.pulsante("+")
	piu.pressed.connect(func() -> void: ridimensiona(10))
	barra.add_child(piu)
	var cambio := TemaPixel.pulsante("")
	cambio.icon = HudPartita.icona("M2 5h10M9 2l3 3-3 3M14 11H4M7 8l-3 3 3 3")
	cambio.expand_icon = true
	cambio.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pulsanti["leva"] = HudPartita.LevaDifesa.new()
	_pulsanti["cambio"] = cambio
	for nome in ["leva", "cambio"]:
		var controllo: Control = _pulsanti[nome]
		controllo.name = "posto_" + nome
		controllo.gui_input.connect(func(e: InputEvent) -> void: _su_pulsante(nome, e))
		add_child(controllo)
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
	var centri: Dictionary = PulsanteGioco.comandi(size, tb, _imp.ottieni("posizioni"), Layout.sicuri())
	for nome in _pulsanti:
		var b: Control = _pulsanti[nome]
		if centri[nome] is Rect2:
			b.position = centri[nome].position
			b.size = centri[nome].size
			if nome == "cambio":
				b.add_theme_constant_override("icon_max_width", roundi(26 * b.size.x / 56))
			continue
		b.size = Vector2(tb, tb)
		b.position = centri[nome] - b.size / 2.0
	_indica()


func _indica() -> void:
	var percentuale: int = _imp.ottieni("posizioni").get("scala_" + _selezione, 100)
	_misura.text = "%s %d%%" % ["Joystick" if _selezione == "leva" else "Cambio", percentuale]


func ridimensiona(delta: int) -> void:
	var posti: Dictionary = _imp.ottieni("posizioni").duplicate()
	var chiave := "scala_" + _selezione
	posti[chiave] = clampi(int(posti.get(chiave, 100)) + delta, 90 if _selezione == "cambio" else 80, 140)
	if not PulsanteGioco.comandi(size, _lato(), posti, Layout.sicuri(), false).is_empty():
		_imp.imposta("posizioni", posti)
	disponi()


## Il trascinamento: il pulsante segue il dito e al rilascio la posizione si salva.
func _su_pulsante(nome: String, e: InputEvent) -> void:
	var b: Control = _pulsanti[nome]
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (e as InputEventMouseButton).pressed:
			_preso = nome
			if nome in ["leva", "cambio"]:
				_selezione = nome
				_indica()
		elif _preso == nome:
			_preso = ""
			sposta(nome, b.position + b.size / 2.0)
	elif e is InputEventMouseMotion and _preso == nome:
		b.position = (b.position + (e as InputEventMouseMotion).relative).clamp(Vector2(2, 2), size - b.size - Vector2(2, 2))


## Salva il centro di un pulsante come frazione dello schermo.
func sposta(nome: String, centro_nuovo: Vector2) -> void:
	var posti: Dictionary = (_imp.ottieni("posizioni") as Dictionary).duplicate(true)
	posti[nome] = [clampf(centro_nuovo.x / size.x, 0.0, 1.0), clampf(centro_nuovo.y / size.y, 0.0, 1.0)]
	var centri: Dictionary = PulsanteGioco.comandi(size, _lato(), posti, Layout.sicuri(), false)
	if centri.is_empty():
		disponi()
		return
	var scelto: Vector2 = centri[nome].get_center() if centri[nome] is Rect2 else centri[nome]
	posti[nome] = [scelto.x / size.x, scelto.y / size.y]
	_imp.imposta("posizioni", posti)
	disponi()
