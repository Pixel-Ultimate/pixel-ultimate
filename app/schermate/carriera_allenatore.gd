class_name SchermataCarrieraAllenatore
extends GuscioSchermata
## «Il tuo allenatore» (PWA: schermata «coachsel», 50-schermate/12-allenatore-scelta.js): nome, cognome e volto tra dodici, con «Personaggio casuale». Per una carriera nuova c'e' anche la difficolta' (cinque scelte,
## una volta sola); la stessa schermata serve per cambiare nome o volto dopo (dalla schermata principale). Provvisoria (tappa M6).
## La bozza della carriera nuova passa da `bozza` (squadra, subentro, slot): la carriera nasce solo con «Inizia la carriera».

## {mode: «new» o «edit», team, relief, n, s, lk, diff}. Vuota = si torna alla scelta della squadra.
static var bozza: Dictionary = {}

var _n: LineEdit
var _s: LineEdit
var _anteprima: Control
var _facce: GridContainer
var _nome_coach: Label
var _diff_box: VBoxContainer
var _dettagli_diff: bool = false
var _msg: Label


static func apri_nuova(squadra: String, subentro: bool) -> Dictionary:
	var r: Dictionary = Allenatore.random(func() -> float: return UtApp.rng().prossimo())
	bozza = {"mode": "new", "team": squadra, "relief": subentro, "n": r["n"], "s": r["s"], "lk": r["lk"], "diff": "easy"}
	return bozza


static func apri_modifica(sv: StatoCarriera) -> void:
	var c: Dictionary = sv.d["coach"]
	bozza = {"mode": "edit", "n": c["n"], "s": c["s"], "lk": (c["lk"] as Dictionary).duplicate()}


func _ready() -> void:
	if bozza.is_empty():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_squadra.tscn" if not CarrieraApp.attiva() else "res://app/schermate/carriera_home.tscn")
		return
	var nuova: bool = bozza["mode"] == "new"
	ContestoTesti.dichiara(self, Mondo.club_donne(str(bozza["team"])) if nuova else Mondo.donne_ora(CarrieraApp.sv))
	costruisci("Il tuo allenatore", "res://app/schermate/carriera_squadra.tscn" if nuova else "res://app/schermate/carriera_home.tscn")
	var perche: String
	if nuova:
		perche = ("%s ti ha scelto come nuovo allenatore. Come ti chiami?" % bozza["team"]) if bozza["relief"] else ("Stai per allenare %s. Come ti chiami e che faccia hai?" % bozza["team"])
	else:
		perche = "Cambia nome o volto quando vuoi: compari nella schermata Partita, nelle notizie e nella Hall of Fame."
	if nuova:
		in_testata(Passi.new(3))
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	var w: Label = TemaPixel.etichetta(perche, 19, TemaPixel.MUTE)
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(w)
	_msg = TemaPixel.etichetta("", 15, TemaPixel.BAD_TESTO)
	_msg.visible = false   # riservato ai messaggi: finche' e' vuoto non occupa una riga
	col.add_child(_msg)
	if nuova:   # la difficolta' si sceglie in cima, dopo la squadra (PWA: .codiff)
		_diff_box = VBoxContainer.new()
		col.add_child(_diff_box)
		_difficolta()
	var due: HBoxContainer = HBoxContainer.new()   # PWA: .coedit, a sinistra l'anteprima coi nomi, a destra i volti
	due.add_theme_constant_override("separation", 14)
	col.add_child(due)
	var lato: PanelContainer = PanelContainer.new()
	lato.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#304564"), Color.BLACK, 3, Vector2(10, 8)))
	lato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lato.size_flags_stretch_ratio = 1.1
	lato.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	due.add_child(lato)
	var dentro: HBoxContainer = HBoxContainer.new()   # il volto a sinistra e i campi a destra: il pannello e' basso e tutta la pagina sta in uno schermo
	dentro.add_theme_constant_override("separation", 12)
	lato.add_child(dentro)
	var campi: VBoxContainer = VBoxContainer.new()
	campi.add_theme_constant_override("separation", 4)
	dentro.add_child(campi)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", 4)
	dentro.add_child(testi)
	var cornice: PanelContainer = PanelContainer.new()   # PWA: .coprev, il bordo oro attorno al volto
	cornice.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#273852"), TemaPixel.ACCENT, 3, Vector2(4, 4)))
	cornice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	campi.add_child(cornice)
	_anteprima = Control.new()
	_anteprima.custom_minimum_size = Vector2(100, 100)
	cornice.add_child(_anteprima)
	_nome_coach = TemaPixel.etichetta("", 9, TemaPixel.ACCENT, true)
	_nome_coach.uppercase = true
	_nome_coach.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome_coach.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	campi.add_child(_nome_coach)
	_n = _campo(testi, "Nome", "n", Allenatore.COACH_N)
	_s = _campo(testi, "Cognome", "s", Allenatore.COACH_S)
	var destra: VBoxContainer = VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.size_flags_stretch_ratio = 1.2
	destra.add_theme_constant_override("separation", 10)
	due.add_child(destra)
	_facce = GridContainer.new()
	_facce.columns = 6 if get_viewport_rect().size.x >= 820 else 4
	_facce.add_theme_constant_override("h_separation", 8)
	_facce.add_theme_constant_override("v_separation", 8)
	destra.add_child(_facce)
	var tasti: HFlowContainer = HFlowContainer.new()
	tasti.add_theme_constant_override("h_separation", 10)
	tasti.add_theme_constant_override("v_separation", 8)
	destra.add_child(tasti)
	var casuale: Button = TemaPixel.pulsante("Personaggio casuale", "sec")
	casuale.pressed.connect(func() -> void:
		var r: Dictionary = Allenatore.random(func() -> float: return UtApp.rng().prossimo())
		bozza["n"] = r["n"]
		bozza["s"] = r["s"]
		bozza["lk"] = r["lk"]
		_n.text = r["n"]
		_s.text = r["s"]
		_disegna())
	tasti.add_child(casuale)
	var vai: Button = TemaPixel.pulsante("Inizia la carriera" if nuova else "Salva", "go")
	vai.pressed.connect(_conferma)
	tasti.add_child(vai)
	_disegna()


func _campo(dove: Container, nome: String, chiave: String, massimo: int) -> LineEdit:
	dove.add_child(TemaPixel.etichetta(nome, 15, TemaPixel.MUTE))
	var l: LineEdit = LineEdit.new()
	l.max_length = massimo
	l.custom_minimum_size = Vector2(0, 40)
	l.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#273852"), Color.BLACK, 3, Vector2(7, 4)))
	l.text = bozza[chiave]
	l.text_changed.connect(func(t: String) -> void:
		bozza[chiave] = t
		_aggiorna_nome())
	dove.add_child(l)
	return l


func _aggiorna_nome() -> void:
	_nome_coach.text = "Coach " + ("%s %s" % [bozza["n"], bozza["s"]]).strip_edges()


## PWA: coPaint() e coDiffPaint(). L'anteprima, la griglia dei volti (quello scelto in evidenza) e il volto scelto.
func _disegna() -> void:
	for c in _anteprima.get_children():
		c.queue_free()
	var p: TextureRect = Ritratti.controllo({"look": bozza["lk"]}, 88)
	p.custom_minimum_size = Vector2(100, 100)
	_anteprima.add_child(p)
	_aggiorna_nome()
	for c in _facce.get_children():
		c.queue_free()
	var sel: int = Allenatore.faccia(bozza["lk"])
	var facce: Array = Allenatore.facce()
	for i in facce.size():
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(54, 68)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#18253a"), Color.BLACK, 3))
		b.add_theme_stylebox_override("hover", TemaPixel.riquadro(Color("#18253a"), Color.BLACK, 3))
		b.add_theme_stylebox_override("pressed", TemaPixel.riquadro(Color("#18253a"), TemaPixel.ACCENT, 3))
		b.toggle_mode = true
		b.button_pressed = i == sel
		b.tooltip_text = "Volto %d" % (i + 1)
		var t: TextureRect = Ritratti.controllo({"look": facce[i]}, 56)
		t.custom_minimum_size = Vector2(56, 56)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cc: CenterContainer = CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(t)
		b.add_child(cc)
		b.pressed.connect(func() -> void:
			bozza["lk"] = (facce[i] as Dictionary).duplicate()
			_disegna())
		_facce.add_child(b)


func _difficolta() -> void:
	for figlio in _diff_box.get_children():
		_diff_box.remove_child(figlio)
		figlio.queue_free()
	var barra := HBoxContainer.new()
	_diff_box.add_child(barra)
	var riga := HFlowContainer.new()
	riga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("h_separation", 6)
	barra.add_child(riga)
	var titolo := TemaPixel.etichetta("Difficoltà", 17, TemaPixel.MUTE)
	titolo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(titolo)
	for k in Forza.CAR_DIFF_SCELTE:
		var b := TemaPixel.pulsante(str(Forza.CAR_DIFF[k]["name"]), "acceso" if bozza["diff"] == k else "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size.y = 36
		b.pressed.connect(func() -> void:
			bozza["diff"] = k
			_difficolta())
		riga.add_child(b)
	var freccia := TemaPixel.pulsante("▴" if _dettagli_diff else "▾", "sec")
	freccia.name = "dettagli_difficolta"
	freccia.tooltip_text = Traduttore.tr_testo("Difficoltà")
	freccia.custom_minimum_size = Vector2(42, 36)
	freccia.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	freccia.pressed.connect(func() -> void:
		_dettagli_diff = not _dettagli_diff
		_difficolta())
	barra.add_child(freccia)
	if _dettagli_diff:
		var note := PezziClub.scheda("")
		note.name = "spiegazione_difficolta"
		_diff_box.add_child(note.get_parent())
		var descrizione := TemaPixel.etichetta(str(Forza.CAR_DIFF[bozza["diff"]]["txt"]), 18)
		descrizione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_child(descrizione)
		var promemoria := TemaPixel.etichetta("Potrai cambiarla quando vuoi da Impostazioni › Carriera.", 16, TemaPixel.MUTE)
		promemoria.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_child(promemoria)


## PWA: il gestore di «coGo».
func _conferma() -> void:
	if bozza.is_empty() or Navigazione.sta_aprendo("res://app/schermate/carriera_home.tscn"):
		return
	var b: Dictionary = bozza.duplicate()
	Navigazione.apri("res://app/schermate/carriera_home.tscn", func() -> void:
		var c: Dictionary = Allenatore.norm({"n": b["n"], "s": b["s"], "lk": b["lk"]}, func() -> float: return UtApp.rng().prossimo())
		bozza = {}
		if b["mode"] == "new":
			CarrieraApp.nuova(str(b["team"]), CarrieraApp.slot, c, str(b["diff"]), bool(b["relief"]))
		else:
			CarrieraApp.sv.d["coach"] = c
			CarrieraApp.salva())
