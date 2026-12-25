class_name AnteprimaRosa
extends CanvasLayer
## La rosa di un club prima di sceglierlo (PWA: finestra «rpv», openRosterPreview in 50-schermate/16-scelta-campionato.js): tabella Giocatore, Ruolo, Età, Overall,
## «Squadra del cuore» e «Allena questa squadra». Sta sopra la schermata della scelta.

signal scelta
signal cuore_chiesto

const RUOLI: Dictionary = {"H": "Handler", "C": "Cutter", "D": "Difensore"}

var _cuore: Button


func _init(club: String, sotto: String, rosa: Array, e_cuore: bool, nota_stime: bool, sola_lettura: bool = false) -> void:
	# Gli indizi di scorrimento sono top_level. Uno strato separato lascia quello della schermata sotto il velo.
	var vista: Control = Control.new()
	add_child(vista)
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vista.add_child(TemaPixel.velo())
	var margini: MarginContainer = MarginContainer.new()
	margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lato in ["left", "right"]:
		margini.add_theme_constant_override("margin_" + lato, 60)
	for lato in ["top", "bottom"]:
		margini.add_theme_constant_override("margin_" + lato, 12)
	vista.add_child(margini)
	var pan: PanelContainer = TemaPixel.pannello()
	margini.add_child(pan)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pan.add_child(col)
	var testa: HBoxContainer = HBoxContainer.new()
	col.add_child(testa)
	var titoli: VBoxContainer = VBoxContainer.new()
	titoli.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(titoli)
	titoli.add_child(StemmaClub.accanto(club, 28, TemaPixel.etichetta(club, 26, TemaPixel.ACCENT)))
	titoli.add_child(TemaPixel.etichetta(sotto, 16, TemaPixel.MUTE))
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	chiudi.pressed.connect(queue_free)
	testa.add_child(chiudi)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scorri)
	var corpo: VBoxContainer = VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(corpo)
	var tabella: GridContainer = GridContainer.new()
	tabella.columns = 4
	tabella.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabella.add_theme_constant_override("h_separation", 18)
	tabella.add_theme_constant_override("v_separation", 2)
	corpo.add_child(tabella)
	for t in ["Giocatore", "Ruolo", "Età", "Overall"]:
		var testata: Label = TemaPixel.etichetta(t, 15, TemaPixel.INTESTAZIONE)
		testata.size_flags_horizontal = Control.SIZE_EXPAND_FILL if t == "Giocatore" else Control.SIZE_FILL
		tabella.add_child(testata)
	var generati: bool = false
	for o in rosa:
		var nome: String = str(o["label"]) if Js.vero(o.get("label")) else str(o["n"])
		if Js.vero(o.get("star")):
			nome += " ★ int."
		if Js.vero(o.get("gen")):
			nome += " gen."
			generati = true
		var chi: Label = TemaPixel.etichetta(nome, 17)
		chi.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tabella.add_child(chi)
		tabella.add_child(TemaPixel.etichetta(str(RUOLI.get(Overall.pos_of(o), "")), 17))
		tabella.add_child(TemaPixel.etichetta(str(int(o["age"])), 17))
		tabella.add_child(TemaPixel.etichetta(str(int(Js.arrotonda(Overall.ovr_x(o)))), 17, TemaPixel.ACCENT))
	var nota: String = "Valori base della rosa." if sola_lettura else "Questa è la rosa con cui parti."
	if nota_stime:
		nota += " Gli Overall e i ruoli con pochi dati sono stimati."
	if generati:
		nota += " «gen.» = giocatore generato dal gioco, non presente nelle fonti."
	var n: Label = TemaPixel.etichetta(nota, 14, TemaPixel.MUTE)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(n)
	if sola_lettura:
		return
	var piede: HBoxContainer = HBoxContainer.new()
	piede.alignment = BoxContainer.ALIGNMENT_END
	piede.add_theme_constant_override("separation", 10)
	col.add_child(piede)
	_cuore = TemaPixel.pulsante("", "sec")
	_cuore.name = "cuore"
	imposta_cuore(e_cuore)
	_cuore.pressed.connect(func() -> void: cuore_chiesto.emit())
	piede.add_child(_cuore)
	var vai: Button = TemaPixel.pulsante("Allena questa squadra", "go")
	vai.pressed.connect(func() -> void:
		scelta.emit()
		queue_free())
	piede.add_child(vai)


func imposta_cuore(si: bool) -> void:
	_cuore.text = "★ Squadra del cuore (togli)" if si else "☆ Segna come squadra del cuore"
