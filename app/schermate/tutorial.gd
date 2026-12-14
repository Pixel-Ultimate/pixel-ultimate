class_name SchermataTutorial
extends GuscioSchermata
## Il tutorial completo: capitoli, lezioni brevi e lezioni gia' lette. PWA: tutRender, openTut, openTutLesson (50-schermate/21-tutorial.js).
## E' solo interfaccia: non cambia nessuna regola del gioco.

const CORPO: int = 20   # .tubody p: la web usa 16-18 px, il carattere di Godot e' piu' piccolo
const TESTO: Color = Color("#eaf0f7")

## Dove aprire la schermata (vale una volta): id del capitolo e della lezione; vuoti = l'indice dei capitoli.
static var apri_capitolo: String = ""
static var apri_lezione: String = ""
## La schermata a cui torna «Chiudi» (vale una volta); vuoto = il titolo.
static var ritorno: String = ""

var capitolo: String = ""
var lezione: String = ""
var _azzera_armato: bool = false
var _scorri: ScrollContainer
var _lista: VBoxContainer
var _piede: HBoxContainer


func _ready() -> void:
	TestiManuale.carica()
	capitolo = apri_capitolo
	lezione = apri_lezione
	apri_capitolo = ""
	apri_lezione = ""
	costruisci_finestra("Tutorial completo", ritorno if ritorno != "" else "res://app/main.tscn", 780.0)
	ritorno = ""
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	_scorri.add_child(_lista)
	_piede = HBoxContainer.new()
	_piede.add_theme_constant_override("separation", 10)
	corpo.add_child(_piede)
	mostra(capitolo, lezione)


func _capitolo(id: String) -> Variant:
	for c in TestiManuale.capitoli():
		if c["id"] == id:
			return c
	return null


## PWA: tutRender(). Senza capitolo: l'indice; senza lezione: l'elenco del capitolo.
func mostra(ch: String = "", ls: String = "") -> void:
	var c: Variant = _capitolo(ch)
	var i: int = -1
	if c != null:
		for k in (c["les"] as Array).size():
			if c["les"][k]["id"] == ls:
				i = k
	capitolo = ch if c != null else ""
	lezione = ls if i >= 0 else ""
	_azzera_armato = false
	for n in _lista.get_children() + _piede.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	_scorri.scroll_vertical = 0
	if i >= 0:
		_pagina_lezione(c, i)
	elif c != null:
		_pagina_capitolo(c)
	else:
		_pagina_indice()


func _bottone(testo: String, tipo: String, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(azione)
	_piede.add_child(b)
	return b


## PWA: .tul. Una lezione nell'elenco del capitolo: il numero nel quadratino (verde con la spunta se letta) e il titolo.
func _voce(numero: String, titolo: String, letta: bool, azione: Callable) -> void:
	var dentro: HBoxContainer = HBoxContainer.new()
	dentro.add_theme_constant_override("separation", 9)
	var b: SchedaScelta = SchedaScelta.new(dentro, "", Vector2(10, 6), 38.0)
	_stile_scheda(b)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var quadro: PanelContainer = PanelContainer.new()
	quadro.custom_minimum_size = Vector2(22, 22)
	quadro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#2f7b4f") if letta else Color("#1d293c"), Color.BLACK, 2, Vector2.ZERO))
	var n: Label = TemaPixel.etichetta("✓" if letta else numero, 16, Color.WHITE if letta else Color("#c9d3de"))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quadro.add_child(n)
	dentro.add_child(quadro)
	var t: Label = TemaPixel.etichetta(titolo, 19)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dentro.add_child(t)
	b.pressed.connect(azione)
	_lista.add_child(b)


## Le schede del tutorial (.tuc, .tul): fondo blu scuro e bordo nero.
func _stile_scheda(s: Button) -> void:
	for stato in ["normal", "hover", "pressed"]:
		s.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color("#304564"), Color.BLACK, 3))


## PWA: .tubody li. Un punto dell'elenco, rientrato: il testo che va a capo resta allineato.
func _punto(testo: String) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	var pallino: Label = TemaPixel.etichetta("•", CORPO, TESTO)
	pallino.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pallino.custom_minimum_size.x = 14.0
	pallino.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(pallino)
	r.add_child(TestiManuale.testo_ricco(testo, CORPO, TESTO))
	return r


## La PWA traduce quasi tutti i consigli come blocco unico. Alcuni hanno invece due voci separate.
func _trucco(tip: String) -> RichTextLabel:
	var blocco: String = "<b>Trucco.</b> " + tip
	if ServizioLingua.ricco(blocco) != "":
		return TestiManuale.testo_ricco(blocco, 19, Color.WHITE)
	var testo: String = ServizioLingua.ricco(tip)
	if testo == "":
		testo = Traduttore.tr_testo(tip)
	var r: RichTextLabel = TestiManuale.testo_ricco("<b>%s</b> %s" % [Traduttore.tr_testo("Trucco."), TraduzioneGioco.moneta(testo)], 19, Color.WHITE)
	r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return r


func _pagina_lezione(c: Dictionary, i: int) -> void:
	var l: Dictionary = c["les"][i]
	imposta_titolo(str(l["t"]))
	TestiManuale.segna(str(l["id"]))   # aprirla vale come averla letta
	_lista.add_child(TestiManuale.testo_ricco("%s · lezione %d di %d%s" % [c["t"], i + 1, (c["les"] as Array).size(), " · " + str(l["w"]) if l.has("w") else ""], 17, Color("#8fb6ff")))
	for blocco in l["b"]:
		if blocco is Array:
			for voce in blocco:
				_lista.add_child(_punto(str(voce)))
		else:
			_lista.add_child(TestiManuale.testo_ricco(str(blocco), CORPO, TESTO))
	if l.has("tip"):
		var pan: PanelContainer = PanelContainer.new()
		pan.mouse_filter = Control.MOUSE_FILTER_PASS
		pan.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(1.0, 210 / 255.0, 63 / 255.0, 0.08), TemaPixel.ACCENT, 3, Vector2(10, 7)))
		pan.add_child(_trucco(str(l["tip"])))
		_lista.add_child(pan)
	var tutte: Array = TestiManuale.lezioni()
	var qui: int = 0
	for k in tutte.size():
		if tutte[k]["l"]["id"] == l["id"]:
			qui = k
	var prima: Variant = tutte[qui - 1] if qui > 0 else null
	var dopo: Variant = tutte[qui + 1] if qui + 1 < tutte.size() else null
	var p: Button = _bottone("‹ Prima", "sec", func() -> void: mostra(prima["c"]["id"], prima["l"]["id"]))
	p.disabled = prima == null
	_bottone("Elenco", "sec", func() -> void: mostra(c["id"]))
	var avanti: String = "Fine" if dopo == null else ("Dopo ›" if dopo["c"]["id"] == c["id"] else "Capitolo dopo ›")
	_bottone(avanti, "go", func() -> void:
		if dopo == null:
			mostra()
		else:
			mostra(dopo["c"]["id"], dopo["l"]["id"]))


func _pagina_capitolo(c: Dictionary) -> void:
	imposta_titolo(str(c["t"]))
	_lista.add_child(TestiManuale.testo_ricco(str(c["intro"]), 18, TemaPixel.MUTE))
	for k in (c["les"] as Array).size():
		var l: Dictionary = c["les"][k]
		var letta: bool = TestiManuale.lette.has(l["id"])
		_voce(str(k + 1), str(l["t"]), letta, func() -> void: mostra(c["id"], l["id"]))
	_bottone("‹ Tutti i capitoli", "sec", func() -> void: mostra())


func _pagina_indice() -> void:
	imposta_titolo("Tutorial completo")
	var tutte: Array = TestiManuale.lezioni()
	var fatte: int = 0
	var prossima: Variant = null
	for x in tutte:
		if TestiManuale.lette.has(x["l"]["id"]):
			fatte += 1
		elif prossima == null:
			prossima = x
	var testa: String = ("Hai letto %d lezioni su %d." % [fatte, tutte.size()]) if fatte > 0 else ("%d lezioni brevi, in ordine, per scoprire tutto il gioco." % tutte.size())
	_lista.add_child(TestiManuale.testo_ricco(testa + " Ogni capitolo si legge da solo: parti dall’inizio oppure vai dritto a ciò che ti serve.", 18, TemaPixel.MUTE))
	var barra: ProgressBar = ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 10)
	barra.max_value = tutte.size()
	barra.value = fatte
	barra.add_theme_stylebox_override("background", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.LINE, 1, Vector2.ZERO))
	barra.add_theme_stylebox_override("fill", TemaPixel.riquadro(TemaPixel.GOOD, TemaPixel.GOOD, 0, Vector2.ZERO))
	_lista.add_child(barra)
	var griglia: GridContainer = GridContainer.new()   # PWA: .tuchs, schede affiancate
	griglia.columns = clampi(int((get_viewport_rect().size.x - 60.0) / 250.0), 1, 3)
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 8)
	_lista.add_child(griglia)
	for c in TestiManuale.capitoli():
		griglia.add_child(_scheda_capitolo(c))
	if prossima != null:
		_bottone("Continua da dove eri" if fatte > 0 else "Comincia", "go", func() -> void: mostra(prossima["c"]["id"], prossima["l"]["id"]))
	_bottone("Guida", "sec", func() -> void: Navigazione.apri("res://app/schermate/guida.tscn"))
	if fatte > 0:
		var z: Button = _bottone("Azzera i progressi", "sec", Callable(self, "_azzera"))
		z.name = "Azzera"


## PWA: .tuc, la scheda di un capitolo: titolo oro, di che cosa parla e quante lezioni hai letto.
func _scheda_capitolo(c: Dictionary) -> SchedaScelta:
	var lette: int = TestiManuale.lette_nel(c)
	var n: int = (c["les"] as Array).size()
	var s: SchedaScelta = SchedaScelta.new(null, "", Vector2(11, 8))
	_stile_scheda(s)
	s.name = "capitolo_" + str(c["id"])
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.contenuto.add_theme_constant_override("separation", 2)
	s.riga(str(c["t"]), 21, TemaPixel.ACCENT)
	s.riga(str(c["sub"]), 18, Color("#dde6f1"))
	var quante: Label = s.riga("%d di %d lezioni" % [lette, n], 17, TemaPixel.GOOD)
	if lette == n:
		quante.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		quante.text = "✓ " + tr("%d di %d lezioni" % [lette, n])
	s.pressed.connect(func() -> void: mostra(str(c["id"])))
	return s


## Due tocchi: niente finestre di sistema.
func _azzera() -> void:
	if not _azzera_armato:
		_azzera_armato = true
		(_piede.get_node("Azzera") as Button).text = "Tocca ancora per azzerare"
		return
	TestiManuale.azzera()
	mostra()
