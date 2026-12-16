extends Control
## La schermata del titolo (PWA: #title, 02-menu-impostazioni.html e 22-tema-azzurro.css): lo stadio vuoto, l'insegna al centro con il disco, le quattro scelte in basso,
## i riconoscimenti in alto a sinistra e il resto dietro «Altro» in alto a destra. Le prove di prestazioni e di costo usate sul telefono (Diagnostica) si aprono toccando 7 volte la versione in Impostazioni › Generali.
## Con i parametri --banco, --banco-motore, --misura-stadio, --misura-partita e --partita si salta il menu (prove da riga di comando).

# Le prove da riga di comando impostano la partita per percorso: un riferimento a PartitaApp
# farebbe compilare tutta la partita prima che il titolo compaia.
const SCRIPT_PARTITA: String = "res://app/partita/partita.gd"

var _versione: Label
var _altro: Button
var _icona_altro: IconaSezione
var _menu: Control


func _ready() -> void:
	# prove da riga di comando: si salta il menu
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.has("--banco"):
		_apri_banco.call_deferred()
		return
	if a.has("--banco-motore"):
		_apri_banco_motore.call_deferred()
		return
	if a.has("--misura-stadio"):
		_imposta_partita({"livello_stadio": 5})
		_apri_misura.call_deferred()
		return
	if a.has("--misura-partita"):
		_apri_misura.call_deferred()
		return
	if a.has("--partita"):
		_apri_partita.call_deferred()
		return
	if FileAccess.file_exists(ArchivioCarriera.cartella + "importazione.json") and not (load("res://app/modalita/salvataggio_file.gd") as GDScript).call("recupera"):
		# Un salvataggio importato a meta': si dice perche' non si parte e come rimediare, dentro i margini sicuri.
		var sicuri: Dictionary = Layout.sicuri()
		var margine: MarginContainer = MarginContainer.new()
		margine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for lato in ["left", "top", "right", "bottom"]:
			margine.add_theme_constant_override("margin_" + lato, int(sicuri[lato]) + 24)
		var colonna: VBoxContainer = VBoxContainer.new()
		colonna.alignment = BoxContainer.ALIGNMENT_CENTER
		colonna.add_theme_constant_override("separation", 14)
		var spiegazione: Label = TemaPixel.etichetta("Un salvataggio importato non è stato completato. Libera spazio sul telefono e riprova: le carriere che hai già non sono state toccate.", 20)
		spiegazione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spiegazione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		colonna.add_child(spiegazione)
		var riprova: Button = TemaPixel.pulsante("Riprova salvataggio", "go")
		riprova.pressed.connect(func() -> void: get_tree().reload_current_scene())
		colonna.add_child(riprova)
		margine.add_child(colonna)
		add_child(margine)
		return
	ReteApp.collega()
	_costruisci()
	StatisticheAnonime.istanza.apertura.call_deferred()
	_primo_avvio()
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null:
		audio.sincronizza("home")
	if OS.is_debug_build() and a.has("--profila-avvio") and DisplayServer.get_name() != "headless":
		_misura_avvio(a.has("--esci"))


func _misura_avvio(esci: bool) -> void:
	var pronta_us: int = Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var primo_us: int = Time.get_ticks_usec()
	var file: FileAccess = FileAccess.open("user://misura_avvio.json", FileAccess.WRITE)
	if file != null:
		file.store_line(JSON.stringify({"ready_ms": pronta_us / 1000.0,
			"dal_riferimento_monotono_ms": primo_us / 1000.0, "memoria": CampioniPrestazioni.memoria()}))
		file.close()
	else:
		push_error("Impossibile scrivere user://misura_avvio.json.")
	if esci:
		# Il campione è già scritto. Lascia concludere i precaricamenti avviati
		# dal titolo prima di chiudere il ResourceLoader.
		var scadenza_us: int = primo_us + 10000000
		var albero: SceneTree = get_tree()
		while Navigazione.is_processing() and Time.get_ticks_usec() < scadenza_us:
			await albero.process_frame
		get_tree().quit()


## Primo avvio: lingua, avviso sulla simulazione, scelta sulle statistiche e proposta del campo.
## «Prima volta»: non c'era ancora il file delle impostazioni e nessuna carriera salvata; chi gioca gia' non vede la finestra.
func _primo_avvio() -> void:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	if imp != null and bool(imp.get("primo_avvio")) and ArchivioCarriera.elenco().all(func(i: Dictionary) -> bool: return i.is_empty()):
		imp.set("primo_avvio", false)
		imp.call("imposta", "lingua_chiedi", true)
	if imp != null and bool(imp.call("ottieni", "lingua_chiedi")):
		_scegli_lingua(imp)
	elif imp != null and bool(imp.call("ottieni", "avviso_simulazione")):
		_avviso_simulazione(imp)
	elif StatisticheAnonime.istanza.avviso_da_mostrare():
		_avviso_statistiche()


func _scegli_lingua(imp: Node) -> void:
	var velo: ColorRect = ColorRect.new()
	velo.name = "scelta_lingua"
	velo.color = Color(0, 0, 0, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(c)
	var pan: PanelContainer = TemaPixel.pannello()
	pan.custom_minimum_size = Vector2(360, 0)
	c.add_child(pan)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pan.add_child(v)
	var t: Label = TemaPixel.etichetta("Lingua · Language · Langue · Sprache", 18, TemaPixel.ACCENT)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(t)
	for i in Traduttore.LINGUE.size():
		var b: Button = TemaPixel.pulsante(Traduttore.LINGUE[i][1], "sec" if i != 0 else "go")
		b.name = "lingua_%s" % Traduttore.LINGUE[i][0]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var codice: String = Traduttore.LINGUE[i][0]
		b.pressed.connect(func() -> void:
			imp.call("imposta", "lingua", codice)
			imp.call("imposta", "avviso_simulazione", true)
			imp.call("imposta", "lingua_chiedi", false)
			ServizioLingua.applica(codice)
			velo.queue_free()
			_avviso_simulazione(imp))
		v.add_child(b)


func _avviso_simulazione(imp: Node) -> void:
	var velo: ColorRect = TemaPixel.velo()
	velo.name = "avviso_simulazione"
	add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(centro)
	var pannello := TemaPixel.pannello()
	pannello.custom_minimum_size.x = minf(640, get_viewport_rect().size.x - 32)
	centro.add_child(pannello)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pannello.add_child(col)
	col.add_child(TemaPixel.titolo("Una simulazione sportiva", 18))
	col.add_child(TemaPixel.etichetta("Pixel Ultimate è un gioco indipendente creato da appassionati di ultimate.", 19, TemaPixel.INTESTAZIONE))
	col.add_child(TemaPixel.etichetta("Gli avatar sono illustrazioni in pixel art. Alcuni sono disegnati a mano, altri sono generati dal gioco.", 18))
	col.add_child(TemaPixel.etichetta("Valutazioni, abilità, personalità, trasferimenti, infortuni ed eventi sono simulati. Non descrivono le prestazioni, la salute o il comportamento reale degli atleti.", 18))
	var avanti := TemaPixel.pulsante("Continua", "go")
	avanti.name = "continua_simulazione"
	avanti.pressed.connect(func() -> void:
		imp.call("imposta", "avviso_simulazione", false)
		velo.queue_free()
		if StatisticheAnonime.istanza.avviso_da_mostrare():
			_avviso_statistiche(), CONNECT_ONE_SHOT)
	col.add_child(avanti)


## L'avviso della prima volta sulle statistiche anonime (PWA: uosStart): «Va bene» o «Non inviare». Si spengono anche da Impostazioni.
func _avviso_statistiche() -> void:
	var velo: ColorRect = ColorRect.new()
	velo.color = Color(0, 0, 0, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(c)
	var pan: PanelContainer = TemaPixel.pannello()
	pan.custom_minimum_size = Vector2(520, 0)
	c.add_child(pan)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	v.add_child(TemaPixel.etichetta("Statistiche facoltative", 26, TemaPixel.ACCENT))
	var t: Label = TemaPixel.etichetta("Con il tuo consenso inviamo conteggi giornalieri e impostazioni di gioco. Un ID tecnico separato limita gli invii. Puoi cambiare scelta in Impostazioni.", 17, TemaPixel.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	var no: Button = TemaPixel.pulsante("Non inviare", "sec")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func() -> void:
		StatisticheAnonime.istanza.imposta(false)
		velo.queue_free()
		_proponi_campo())
	r.add_child(no)
	var si: Button = TemaPixel.pulsante("Va bene", "go")
	si.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	si.pressed.connect(func() -> void:
		StatisticheAnonime.istanza.imposta(true)
		StatisticheAnonime.istanza.apertura()
		velo.queue_free()
		_proponi_campo())
	r.add_child(si)
	v.add_child(r)


func _proponi_campo() -> void:
	var velo: ColorRect = TemaPixel.velo()
	add_child(velo)
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(centro)
	var pannello: PanelContainer = TemaPixel.pannello()
	pannello.custom_minimum_size.x = minf(480, get_viewport_rect().size.x - 48)
	centro.add_child(pannello)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pannello.add_child(col)
	col.add_child(TemaPixel.etichetta("Allenamento", 24, TemaPixel.ACCENT))
	var nota: Label = TemaPixel.etichetta("Prova lancio e difesa senza modificare la Carriera. Puoi tornare qui da Altro.", 18)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota)
	var campo: Button = TemaPixel.pulsante("Vai al campo", "go")
	campo.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/allenamento.tscn"))
	col.add_child(campo)
	var salta: Button = TemaPixel.pulsante("Menu principale", "sec")
	salta.pressed.connect(velo.queue_free)
	col.add_child(salta)


func _costruisci() -> void:
	var stadio: SfondoStadio = SfondoStadio.new()
	add_child(stadio)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, Layout.margine(lato) + (8 if get_viewport_rect().size.y >= 340.0 else 2))
	add_child(m)
	var utile: Vector2 = get_viewport_rect().size - Vector2(Layout.margine("left") + Layout.margine("right"), Layout.margine("top") + Layout.margine("bottom"))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	m.add_child(col)
	# in alto i riconoscimenti e «Altro», sotto l'insegna
	var cima: HBoxContainer = HBoxContainer.new()
	cima.add_child(_pulsante_riconoscimenti())
	var spazio: Control = Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cima.add_child(spazio)
	# Guida e Allenamento in vista (prima stavano dentro «Altro»): sono le due cose che servono a chi comincia
	for voce in [["Guida", "aiuto", "guida"], ["Allenamento", "disco", "allenamento"]]:
		var rapido: Button = TemaPixel.pulsante(voce[0], "sec")
		rapido.name = "rapido_%s" % voce[2]
		IconaSezione.su_pulsante(rapido, voce[1])
		rapido.custom_minimum_size = Vector2(0, 36)
		rapido.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rapido.tooltip_text = voce[0]
		if utile.x < 760.0:   # sugli schermi stretti (anche in tedesco e francese) restano le sole icone: la barra deve starci tutta
			rapido.text = ""
			rapido.custom_minimum_size = Vector2(46, 36)
		var scena_rapida: String = "res://app/schermate/%s.tscn" % voce[2]
		rapido.pressed.connect(func() -> void: Navigazione.apri(scena_rapida))
		cima.add_child(rapido)
	_altro = TemaPixel.pulsante("Altro", "sec")
	_altro.name = "altro"
	_icona_altro = IconaSezione.su_pulsante(_altro, "menu")
	_altro.custom_minimum_size = Vector2(110, 36)
	_altro.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_altro.pressed.connect(func() -> void: _apri_menu(not _menu.visible))
	cima.add_child(_altro)
	col.add_child(cima)
	var insegna: InsegnaTitolo = InsegnaTitolo.new(utile)
	insegna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(insegna)
	var molla: Control = Control.new()
	molla.size_flags_vertical = Control.SIZE_EXPAND_FILL
	molla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(molla)
	# le quattro scelte, due per riga
	var griglia: GridContainer = GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 8)
	griglia.custom_minimum_size = Vector2(minf(680.0, maxf(utile.x * 0.84, minf(600.0, utile.x - 16.0))), 0)
	griglia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(griglia)
	_voce(griglia, "coppa", "Carriera", "Scegli lo slot e la squadra", func() -> void: Navigazione.apri("res://app/schermate/carriera_slot.tscn"))
	_voce(griglia, "disco", "Partita veloce", "Scegli le squadre e vai in campo", func() -> void: Navigazione.apri("res://app/schermate/partita_veloce.tscn"))
	_voce(griglia, "carte", "Ultimate Team", "Apri pacchetti e vinci il torneo", func() -> void: Navigazione.apri("res://app/schermate/ut_modalita.tscn"))
	_voce(griglia, "torneo", "Torneo", "Crea il tuo torneo", func() -> void: Navigazione.apri("res://app/schermate/torneo.tscn"))
	# in fondo la versione e i crediti
	var piede: HBoxContainer = HBoxContainer.new()
	_versione = TemaPixel.etichetta("Versione " + Build.descrizione(), 13 if utile.x < 550 else 14, TemaPixel.MUTE)
	_versione.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piede.add_child(_versione)
	var crediti: Label = TemaPixel.etichetta("Il gioco è nato da un’idea di Turci e Spirit", 14, TemaPixel.MUTE)
	crediti.autowrap_mode = TextServer.AUTOWRAP_OFF   # le due righe in fondo stanno intere ai due lati
	_versione.autowrap_mode = TextServer.AUTOWRAP_OFF
	_versione.clip_text = true   # col notch la versione cede il posto ai crediti
	_versione.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	piede.add_child(crediti)
	col.add_child(piede)
	# il giocatore in tuffo: sopra lo stadio e il velo, sotto insegna e pulsanti
	var tuffo: TuffoTitolo = TuffoTitolo.new(insegna, griglia)
	tuffo.name = "tuffo"
	add_child(tuffo)
	move_child(tuffo, m.get_index())
	stadio.sul_campo(tuffo.prato())
	_costruisci_menu()


## I badge vinti, con un punto se ce n'e' uno nuovo (PWA: ricBtn): la coppa e accanto il numero.
func _pulsante_riconoscimenti() -> Button:
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	var n: int = Riconoscimenti.quanti(registro)
	var nuovo: bool = Riconoscimenti.ha_novita(registro) or Premi.novita(RegistroPremi.carica(), registro)   # PremiApp.stato(), senza compilare Ultimate Team
	var testo: String = (str(n) if n > 0 else "") + (" •" if nuovo else "")
	var b: Button = TemaPixel.pulsante(Traduttore.tr_testo("Riconoscimenti") + (" " + testo if testo != "" else ""), "sec")
	b.name = "riconoscimenti"
	b.tooltip_text = "Riconoscimenti"
	b.custom_minimum_size.y = 36
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	IconaSezione.su_pulsante(b, "coppa")
	b.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/riconoscimenti.tscn"))
	return b


## Il riquadro di «Altro» (PWA: tMenu, 31-menu-altro.js): si chiude toccando una voce o fuori.
func _costruisci_menu() -> void:
	_menu = Control.new()
	_menu.name = "menu_altro"
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	add_child(_menu)
	var fuori: Button = Button.new()
	fuori.flat = true
	fuori.focus_mode = Control.FOCUS_NONE
	fuori.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for stato in ["normal", "hover", "pressed", "focus"]:
		fuori.add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	fuori.pressed.connect(func() -> void: _apri_menu(false))
	_menu.add_child(fuori)
	var pan: PanelContainer = TemaPixel.pannello()
	pan.custom_minimum_size = Vector2(250, 0)
	pan.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pan.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pan.offset_right = -float(Layout.margine("right") + 8)
	pan.offset_top = float(Layout.margine("top") + 48)
	_menu.add_child(pan)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pan.add_child(v)
	# una voce per riga con la sua icona; l'Amministrazione chiede il codice una volta per dispositivo (prima stava nella classifica online)
	# la musica non c'e': sta gia' nelle Impostazioni (richiesta del proprietario)
	for voce in [["Impostazioni", "ingranaggio", "impostazioni"], ["Amministrazione", "lucchetto", "ut_admin"]]:
		var b: Button = TemaPixel.pulsante(voce[0], "sec")
		b.custom_minimum_size = Vector2(0, 40)
		IconaSezione.su_pulsante(b, voce[1])
		var scena: String = "res://app/schermate/%s.tscn" % voce[2]
		b.pressed.connect(func() -> void: Navigazione.apri(scena))
		v.add_child(b)


func _apri_menu(aperto: bool) -> void:
	_menu.visible = aperto
	TemaPixel.stile_pulsante(_altro, "acceso" if aperto else "sec")
	_icona_altro.get_parent().remove_child(_icona_altro)   # lo stile nuovo azzera il posto dell'icona: la si rimette
	_icona_altro.queue_free()
	_icona_altro = IconaSezione.su_pulsante(_altro, "menu")
	_icona_altro.colore = _altro.get_theme_color("font_color")


## Il tasto Indietro di Android sul titolo: chiude il menu «Altro»; altrimenti serve un secondo tocco entro due secondi per uscire dal gioco
## (la schermata e' la prima: non c'e' nessuna schermata prima a cui tornare).
var _indietro_ms: int = -100000


func indietro_android() -> bool:
	if _menu != null and _menu.visible:
		_apri_menu(false)
		return true
	var ora: int = Time.get_ticks_msec()
	if ora - _indietro_ms <= 2000:
		get_tree().quit()
		return true
	_indietro_ms = ora
	var avviso: Label = TemaPixel.etichetta("Tocca ancora Indietro per uscire", 18, TemaPixel.INK)
	avviso.name = "avviso_uscita"
	avviso.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.SCRIM, TemaPixel.LINE, 2, Vector2(12, 6)))
	avviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	avviso.offset_bottom = -float(Layout.margine("bottom") + 16)
	add_child(avviso)
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if is_instance_valid(avviso):
			avviso.queue_free())
	return true


func _unhandled_key_input(evento: InputEvent) -> void:
	if _menu != null and _menu.visible and evento.is_action_pressed("ui_cancel"):
		_apri_menu(false)


## Una scelta del menu: l'icona, il titolo e la riga di spiegazione.
func _voce(dove: GridContainer, icona: String, titolo: String, sotto: String, azione: Callable) -> void:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, 54 if get_viewport_rect().size.y >= 340.0 else 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TemaPixel.stile_pulsante(b, "sec")
	var riga: HBoxContainer = HBoxContainer.new()
	riga.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stretta: bool = dove.custom_minimum_size.x < 540.0
	riga.offset_left = 6 if stretta else 12
	riga.offset_right = -6 if stretta else -8
	riga.offset_bottom = -4
	riga.add_theme_constant_override("separation", 5 if stretta else 10)
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(IconaSezione.new(icona, 28.0, TemaPixel.INK))
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for testo in [[titolo, 24, TemaPixel.INK], [sotto, 15, TemaPixel.MUTE]]:
		var l: Label = TemaPixel.etichetta(testo[0], testo[1], testo[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		if testo[0] == sotto:
			var spazio: float = (dove.custom_minimum_size.x - 8.0) / 2.0 - (47.0 if stretta else 60.0)
			var font: Font = l.get_theme_font("font")
			for punti in range(15, 10, -1):
				l.add_theme_font_size_override("font_size", punti)
				if font.get_string_size(l.tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, punti).x <= spazio:
					break
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	riga.add_child(v)
	b.add_child(riga)
	b.pressed.connect(azione)
	dove.add_child(b)


func _apri_banco() -> void:
	Navigazione.apri("res://app/diagnostica/banco_prestazioni.tscn")


func _apri_banco_motore() -> void:
	Navigazione.apri("res://app/diagnostica/banco_motore.tscn")


func _apri_partita() -> void:
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		_imposta_partita({"veloce": {}, "misura": false, "livello_stadio": -1}))


func _apri_misura() -> void:
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		_imposta_partita({"veloce": {}, "misura": true}))


## Imposta le variabili statiche di PartitaApp, nello stesso ordine del dizionario.
func _imposta_partita(valori: Dictionary) -> void:
	var partita: GDScript = load(SCRIPT_PARTITA) as GDScript
	for chiave: String in valori:
		partita.set(chiave, valori[chiave])
