extends Control
## Le prove di prestazioni e di costo usate sul telefono (cancelli G1 e C3): banco grafico, costo del motore, partita di prova e le due misure. Si apre da «Diagnostica» nel titolo.


## Il tasto Indietro di Android fa quello che fa «‹ Indietro».
var _indietro: Button = null


func indietro_android() -> bool:
	if _indietro == null:
		return false
	_indietro.pressed.emit()
	return true


func _ready() -> void:
	add_child(SfondoSchermata.new())
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(m)
	add_child(m)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	m.add_child(col)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void: Navigazione.apri("res://app/main.tscn"))
	_indietro = indietro
	testa.add_child(indietro)
	var t: Label = TemaPixel.titolo("Diagnostica")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	col.add_child(testa)
	var scorri: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi le prove scorrono
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scorri)
	var prove: VBoxContainer = VBoxContainer.new()
	prove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prove.add_theme_constant_override("separation", 6)
	scorri.add_child(prove)
	_pulsante(prove, "Prova prestazioni grafiche", func() -> void: Navigazione.apri("res://app/diagnostica/banco_prestazioni.tscn"))
	_pulsante(prove, "Prova costo del motore", func() -> void: Navigazione.apri("res://app/diagnostica/banco_motore.tscn"))
	_pulsante(prove, "Partita di prova (rose generate)", func() -> void:
		Navigazione.apri(Navigazione.PARTITA, func() -> void:
			PartitaApp.veloce = {}
			PartitaApp.misura = false
			PartitaApp.livello_stadio = -1))
	_pulsante(prove, "Misura partita (motore e grafica)", func() -> void:
		Navigazione.apri(Navigazione.PARTITA, func() -> void:
			PartitaApp.veloce = {}
			PartitaApp.misura = true
			PartitaApp.livello_stadio = -1))
	_pulsante(prove, "Misura partita (stadio grande)", func() -> void:
		Navigazione.apri(Navigazione.PARTITA, func() -> void:
			PartitaApp.veloce = {}
			PartitaApp.misura = true
			PartitaApp.livello_stadio = 5))


func _pulsante(dove: VBoxContainer, testo: String, azione: Callable) -> void:
	var b: Button = TemaPixel.pulsante(testo, "sec")
	b.custom_minimum_size = Vector2(0, 50)
	b.pressed.connect(azione)
	dove.add_child(b)
