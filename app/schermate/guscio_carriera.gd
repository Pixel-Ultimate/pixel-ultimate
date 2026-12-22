class_name GuscioCarriera
extends GuscioSchermata
## L'ossatura delle schermate della carriera: in piu' del guscio comune ha la barra in alto e la colonna delle sezioni (BarreCarriera), i fumetti di primo accesso, la finestra «Consiglio» e la conferenza stampa.
## PWA: 50-schermate/09-consigli-fumetti.js (tipOnce, «Un altro»), 10-conferenza-stampa.js (openPress, pressApply), 21-tutorial.js («Scopri di più»).

static var salto_consiglio: int = 0   # PWA: tipSkip


## La sezione della colonna in cui si trova la schermata (la scrive ciascuna prima di `costruisci`).
var sezione: String = "home"
var _barra: Control = null
var _colonna: Control = null
var _sopra: VBoxContainer = null
var _fascia_centro: HBoxContainer = null
var _barre_in_attesa: bool = false
var _margini: MarginContainer = null
var _sicuri: Dictionary = {}
var _controllo_lati: Timer = null


## In un campionato femminile le scritte della carriera sono al femminile (PWA: femNow). Si torna indietro con la colonna: niente «‹ Indietro».
func costruisci(titolo: String, _indietro_a: String = "", musica: String = "home") -> void:
	ContestoTesti.dichiara(self, CarrieraApp.attiva() and Mondo.donne_ora(CarrieraApp.sv))
	senza_fascia = true   # nella carriera il titolo sta sullo sfondo, senza la striscia scura
	super.costruisci(titolo, "", musica)
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## Il tasto Indietro di Android: una finestra aperta si chiude; da una sezione si torna alla Partita (la Home); dalla Home al menu principale.
func indietro_android() -> bool:
	if super.indietro_android():
		return true
	var home: String = BarreCarriera.scena("home")
	if scene_file_path == home:
		Navigazione.apri("res://app/main.tscn", CarrieraApp.chiudi)   # vedi _menu
	else:
		Navigazione.apri(home)
	return true


## Barra in alto, colonna di lato e, nello spazio che resta, testata e corpo.
func _telaio() -> VBoxContainer:
	_sopra = VBoxContainer.new()
	_sopra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sopra.add_theme_constant_override("separation", 0)
	add_child(_sopra)
	_fascia_centro = HBoxContainer.new()
	_fascia_centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fascia_centro.add_theme_constant_override("separation", 0)
	_sopra.add_child(_fascia_centro)
	var m: MarginContainer = MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margini = m
	_applica_margini()
	_fascia_centro.add_child(m)
	if _controllo_lati == null:   # il telefono girato di 180 gradi sposta il ritaglio dall'altra parte senza cambiare la dimensione della finestra
		_controllo_lati = Timer.new()
		_controllo_lati.wait_time = 0.5
		_controllo_lati.timeout.connect(_controlla_lati)
		add_child(_controllo_lati)
		_controllo_lati.start()
	var esterno: VBoxContainer = VBoxContainer.new()
	esterno.add_theme_constant_override("separation", SEP_COLONNA)
	m.add_child(esterno)
	_metti_fondo(esterno)
	_programma_barre()
	return esterno


func _applica_margini() -> void:
	_sicuri = Layout.sicuri()
	var destra: bool = BarreCarriera.a_destra()
	_margini.add_theme_constant_override("margin_left", Layout.margine("left") if destra else 10)
	_margini.add_theme_constant_override("margin_top", 6)
	_margini.add_theme_constant_override("margin_right", 10 if destra else Layout.margine("right"))
	_margini.add_theme_constant_override("margin_bottom", 0)   # lo spazio di sotto e' il fondo della colonna (GuscioSchermata._metti_fondo)
	aggiorna_fondo()


## Se i margini sicuri cambiano (telefono girato: il ritaglio passa dall'altro lato) la colonna va dalla parte libera e i margini si rifanno.
## Due volte al secondo e solo un confronto: non pesa.
func _controlla_lati() -> void:
	if _margini != null and Layout.sicuri() != _sicuri:
		_applica_margini()
		_programma_barre()


## La prima costruzione e i ridisegni nello stesso giro usano i dati più recenti.
func _programma_barre() -> void:
	if not _barre_in_attesa:
		_barre_in_attesa = true
		aggiorna_barre.call_deferred()


## Rifa' la barra e la colonna con il saldo e i segnalini di adesso.
func aggiorna_barre() -> void:
	_barre_in_attesa = false
	if not CarrieraApp.attiva() or _sopra == null:
		return
	for vecchio in [_barra, _colonna]:
		if vecchio != null:
			vecchio.get_parent().remove_child(vecchio)
			vecchio.queue_free()
	_barra = BarreCarriera.alta(CarrieraApp.sv, _allenatore, _menu)
	_sopra.add_child(_barra)
	_sopra.move_child(_barra, 0)
	_colonna = BarreCarriera.colonna(CarrieraApp.sv, sezione, _vai_sezione)
	_fascia_centro.add_child(_colonna)
	if not BarreCarriera.a_destra():
		_fascia_centro.move_child(_colonna, 0)


func svuota() -> void:
	super.svuota()
	_programma_barre()   # chi ridisegna il corpo ha di solito appena cambiato qualcosa


func _vai_sezione(s: String) -> void:
	if s != sezione:
		Navigazione.apri(BarreCarriera.scena(s))


## PWA: hCoach. Il volto in alto: si tocca per cambiare nome o volto.
func _allenatore() -> void:
	Navigazione.apri("res://app/schermate/carriera_allenatore.tscn", func() -> void:
		var script_allenatore: GDScript = load("res://app/schermate/carriera_allenatore.gd") as GDScript
		script_allenatore.apri_modifica(CarrieraApp.sv))


## PWA: hMenu. La tendina sotto «Menu»: Guida, Impostazioni (con la scheda «Carriera», che nella PWA sono le Opzioni) e ritorno al titolo; toccando fuori si chiude.
func _menu() -> void:
	chiudi_finestra()
	var velo: Control = Control.new()
	velo.name = "tendina_menu"
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			chiudi_finestra())
	var pan: PanelContainer = PanelContainer.new()
	pan.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#2a3d5b"), Color.BLACK, 3, Vector2(8, 8)))
	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(180, 0)
	col.add_theme_constant_override("separation", 5)
	pan.add_child(col)
	for voce in [["Guida", "aiuto", func() -> void:
				chiudi_finestra()
				apri_aiuto("")], ["Impostazioni", "ingranaggio", func() -> void:
				# una voce sola: le impostazioni del gioco con in testa la scheda «Carriera» (difficolta', durata, salvataggi; prima «Opzioni»)
				var ritorno: String = scene_file_path
				Navigazione.apri("res://app/schermate/impostazioni.tscn", func() -> void:
					var script_impostazioni: GDScript = load("res://app/schermate/impostazioni.gd") as GDScript
					script_impostazioni.set("ritorno", ritorno)
					script_impostazioni.set("dalla_carriera", true)
					script_impostazioni.set("scheda", "car"))], ["Menu principale", "esci", func() -> void:
				# la carriera si chiude quando il titolo prende il posto di questa schermata: finche' si carica, i pulsanti qui sono ancora toccabili
				Navigazione.apri("res://app/main.tscn", CarrieraApp.chiudi)]]:
		var b: Button = TemaPixel.pulsante(voce[0], "sec")
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 16)
		IconaSezione.su_pulsante(b, voce[1])
		b.pressed.connect(voce[2])
		col.add_child(b)
	add_child(velo)
	velo.add_child(pan)
	# in alto a destra, sotto il tasto «Menu», dentro i margini sicuri
	pan.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	pan.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pan.offset_right = -float(Layout.margine("right"))   # allineato al tasto «Menu»
	pan.offset_top = float(Layout.sicuri()["top"]) + BarreCarriera.ALTA + 4.0
	_finestra = velo


## I suggerimenti sono accesi (Impostazioni). Nelle prove senza autoload valgono accesi.
func _suggerimenti() -> bool:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	return imp == null or bool(imp.ottieni("suggerimenti"))


## Il tasto «?» in alto a destra: apre la Guida (scheda Carriera) sopra la schermata, al punto che la riguarda. PWA: .shelp e hHelp, openGuide(5,null,chiave).
func aiuto(chiave: String = "") -> void:
	var b: Button = TemaPixel.pulsante("?", "sec")
	b.name = "aiuto"
	b.custom_minimum_size = Vector2(44, 0)
	b.pressed.connect(func() -> void: apri_aiuto(chiave))
	_testata.add_child(b)


func apri_aiuto(chiave: String) -> void:
	if finestra_aperta() or get_node_or_null("Guida") != null:
		return
	var script_guida: GDScript = load("res://app/schermate/guida.gd") as GDScript
	script_guida.set("apri_scheda", 5)
	var g: Control = script_guida.new() as Control
	g.name = "Guida"
	g.set("sovrapposta", true)
	g.set("chiave", chiave)
	add_child(g)


## PWA: tipOnce(key, after). La prima volta che si apre una schermata, un riquadro dice a che cosa serve; non copre mai un'altra finestra.
## `dopo`: che cosa fare quando si chiude con «OK». Ritorna true se il fumetto si e' aperto.
func fumetto(chiave: String, dopo: Callable = Callable()) -> bool:
	if not CarrieraApp.attiva() or finestra_aperta() or not _suggerimenti():
		return false
	var testo: String = Consigli.prendi_fumetto(CarrieraApp.sv, chiave)
	if testo == "":
		return false
	CarrieraApp.salva()
	var col: VBoxContainer = finestra("", testo, 560.0)
	var r: HBoxContainer = _riga_pulsanti(col)
	var di_piu: Button = TemaPixel.pulsante("Scopri di più", "sec")
	di_piu.pressed.connect(func() -> void: _apri_lezione(str(Consigli.TIP_LES.get(chiave, ""))))
	r.add_child(di_piu)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		if dopo.is_valid():
			dopo.call())
	r.add_child(ok)
	return true


## PWA: openTutLesson(id, back). La lezione della schermata; «Indietro» riporta qui.
func _apri_lezione(id: String) -> void:
	var ritorno: String = scene_file_path
	Navigazione.apri("res://app/schermate/tutorial.tscn", func() -> void:
		var script_tutorial: GDScript = load("res://app/schermate/tutorial.gd") as GDScript
		TestiManuale.carica()
		for x in TestiManuale.lezioni():
			if x["l"]["id"] == id:
				script_tutorial.set("apri_capitolo", str(x["c"]["id"]))
				script_tutorial.set("apri_lezione", id)
		script_tutorial.set("ritorno", ritorno))


## La finestra «Consiglio»: la cosa piu' utile adesso; «Un altro» passa alla seguente.
func consiglio() -> void:
	var col: VBoxContainer = finestra("Consiglio", Consigli.testo(CarrieraApp.sv, salto_consiglio), 560.0)
	var r: HBoxContainer = _riga_pulsanti(col)
	var altro: Button = TemaPixel.pulsante("Un altro", "sec")
	altro.pressed.connect(func() -> void:
		salto_consiglio += 1
		consiglio())
	r.add_child(altro)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.pressed.connect(chiudi_finestra)
	r.add_child(ok)


## PWA: openPress(c). La conferenza stampa, se la partita ha una storia e non c'e' un'altra finestra aperta. «Salta» non cambia niente.
## `dopo`: che cosa fare alla chiusura. Ritorna true se si e' aperta.
func conferenza(contesto: Dictionary, dopo: Callable = Callable()) -> bool:
	if not CarrieraApp.attiva() or finestra_aperta() or not ConferenzaStampa.merita(contesto):
		return false
	var pr: Dictionary = ConferenzaStampa.domanda(CarrieraApp.sv, contesto)
	var col: VBoxContainer = _stampa_aperta()
	var domanda: Label = TemaPixel.etichetta("«%s»" % pr["q"], 19, Color.WHITE)
	domanda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	domanda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(domanda)
	for i in (pr["opts"] as Array).size():
		var o: Dictionary = pr["opts"][i]
		var b: SchedaScelta = FinestreEventi.risposta(str(o["tag"]), str(o["t"]))
		b.name = "risposta_%d" % i
		b.pressed.connect(func() -> void:
			var effetto: String = ConferenzaStampa.applica(CarrieraApp.sv, o)
			CarrieraApp.salva()
			var esito: VBoxContainer = _stampa_aperta()
			var detto: Label = TemaPixel.etichetta("«%s»" % pr["q"], 19, Color.WHITE)
			detto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			esito.add_child(detto)
			var r: Label = TemaPixel.etichetta(effetto if effetto != "" else "Nessun effetto", 20, TemaPixel.GOOD)
			r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			esito.add_child(r)
			_riga_pulsanti(esito).add_child(_chiusura("OK", "go", dopo)))
		col.add_child(b)
	var salta: HBoxContainer = _riga_pulsanti(col)
	salta.alignment = BoxContainer.ALIGNMENT_BEGIN
	salta.add_child(_chiusura("Salta", "sec", dopo))
	return true


## PWA: .presspanel. La finestra della conferenza stampa: titoletto giallo al centro.
func _stampa_aperta() -> VBoxContainer:
	var col: VBoxContainer = finestra("", "", minf(560.0, get_viewport_rect().size.x - 60.0))
	var t: Label = TemaPixel.etichetta("Conferenza stampa", 17, TemaPixel.ACCENT)
	t.uppercase = true
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	return col


func _chiusura(testo: String, tipo: String, dopo: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.pressed.connect(func() -> void:
		chiudi_finestra()
		if dopo.is_valid():
			dopo.call())
	return b


func _riga_pulsanti(col: VBoxContainer) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	col.add_child(r)
	return r
