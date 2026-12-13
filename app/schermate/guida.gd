class_name SchermataGuida
extends GuscioSchermata
## La Guida a schede (PWA: openGuide, 50-schermate/05-avvisi-opzioni-guida-pausa.js; testi di 20-html/07-guida.html). Si apre dal titolo come schermata
## e dalla pausa di una partita come riquadro sopra il campo (`sovrapposta`): in quel caso «Chiudi» la toglie senza cambiare scena, altrimenti torna al titolo.

signal chiusa

## La scheda da mostrare all'apertura (1 Attacco, 2 Difesa, 3 Schemi, 4 Partita, 5 Carriera, 6 Modalita'); vale una volta. La scheda 0 «Inizio» nei dati c'e' ancora, ma non si mostra piu' (0 = la prima visibile).
static var apri_scheda: int = 0
const PRIMA_VISIBILE: int = 1

var sovrapposta: bool = false
## La parola con cui comincia la voce da mostrare (guida contestuale: il tasto «?» di una schermata porta al punto che la riguarda).
var chiave: String = ""
var scheda: int = 0
var _schede: Array[Button] = []
var _scorri: ScrollContainer
var _lista: VBoxContainer
var _righe: CostruzioneProgressiva
var _versione: int = 0
var _stile_voce: StyleBoxFlat
static var _tag: RegEx = RegEx.create_from_string("<[^>]*>")


func _ready() -> void:
	ContestoTesti.dichiara(self, false)   # la Guida resta com'e' scritta (PWA: FEM_EXCLUDE)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_riquadro()
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	corpo.add_child(riga)
	var dati: Array = TestiManuale.schede_guida()
	for i in dati.size():
		var b: Button = TemaPixel.pulsante(str(dati[i]["t"]), "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			chiave = ""
			mostra(i))
		b.visible = i >= PRIMA_VISIBILE
		riga.add_child(b)
		_schede.append(b)
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 10)
	_scorri.add_child(_lista)
	_righe = CostruzioneProgressiva.new()
	_righe.completata.connect(_finita)
	add_child(_righe)
	mostra(apri_scheda)
	apri_scheda = 0


func mostra(i: int) -> void:
	_versione += 1
	var dati: Array = TestiManuale.schede_guida()
	scheda = clampi(i, PRIMA_VISIBILE, dati.size() - 1)
	for k in _schede.size():
		TemaPixel.stile_pulsante(_schede[k], "acceso" if k == scheda else "sec")
		_schede[k].add_theme_font_size_override("font_size", 18 if Traduttore.lingua == "it" else 15)   # in francese e tedesco le sette schede ci devono stare
		_schede[k].custom_minimum_size.y = 38
	for n in _lista.get_children():
		_lista.remove_child(n)
		n.queue_free()
	_scorri.scroll_vertical = 0
	var voci: Array = dati[scheda]["v"].duplicate()
	if scheda == 4:
		voci.append({"x": "<b>Cambi</b>. Tocca un giocatore in campo e uno in panchina per scambiarli. Puoi anche schierare i migliori 7 in attacco o in difesa. In Carriera la scelta vale per la linea in campo."})
	if scheda == 5:
		for k in voci.size():
			if str(voci[k].get("x", "")).begins_with("<b>Allenamenti</b>"):
				var sotto: Array = voci[k].get("s", [])
				var dettagli := [
					{"x": "<b>Punti attributo</b>. +9,5 è una stima totale per tutti i partecipanti. Un punto porta, per esempio, il Lancio da 45 a 46. L’Overall può restare uguale."},
					{"x": "<b>Energia</b>. La barra dal rosso al verde mostra la media della rosa. −7 indica la perdita media prevista per chi si allena. Controlla i singoli in Individuali."},
					{"x": "<b>Priorità ★</b>. Tocca la stella per dare la precedenza a un massimo di tre giocatori nelle sedute automatiche individuali. Ritoccala per rimuoverla. Se sono infortunati o sotto il 48% di energia fanno Recupero."},
					{"x": "<b>Programma automatico</b>. Aprire la scheda non avvia nulla. Attivandolo, le sedute disponibili partono subito. Sotto il 62% di energia media la squadra recupera anche se hai scelto un altro esercizio. Risultati nella Posta."},
				]
				# Mantieni le descrizioni degli esercizi e delle intensità del manuale.
				dettagli.append_array(sotto.slice(0, 3))
				voci[k] = {"x": "<b>Allenamenti</b>. Ogni sessione offre una seduta di squadra e fino a tre individuali. Il lavoro individuale aumenta del 50% la crescita di base.", "s": dettagli}
				break
		voci.append({"x": "<b>Morale e affiatamento</b>. Le sconfitte abbassano entrambi. In Società, nella scheda Generale, puoi pagare una cena o una vacanza di squadra per recuperare affiatamento."})
		voci.append({"x": "<b>Invasione di campo</b>. Nelle partite in casa, con Tribune dal livello 3 e più del 60% di tifosi, può entrare un tifoso. Quando grida «Passa!», miragli e lancia come fai in partita. La skin Tifoso si trova in Negozio, nella scheda Skin."})
	if scheda == 6:
		voci.append({"x": "<b>Livello degli eroi</b>. Nel draft i quadratini gialli indicano il livello. La freccia verso l’alto indica un potenziamento."})
		voci.append({"x": "<b>Superpoteri</b>. Scegli un eroe prima del pull e dopo 2, 4 e 6 mete totali. Hai cinque scelte all’inizio e quattro nei giri successivi. Al secondo e al terzo giro puoi potenziare un eroe. Ogni eroe si carica con le sue azioni: il pulsante diventa rosso quando è pronto. Se due eroi compatibili sono carichi, i pulsanti diventano viola. Toccane uno per attivare entrambi e la combo."})
		voci.append({"x": "<b>Skin di Ultimate Team</b>. Guadagni 20 gemme se vinci e 5 se perdi. In Negozio, apri Skin per cambiare aspetto o sbloccare i colori della divisa. Dopo lo sblocco cambi i colori in Equipaggiamento."})
	_righe.avvia(voci.size(), func(k: int) -> bool:
		_voce(voci[k], 0)
		return true, 6)


func _finita() -> void:
	if chiave != "":
		var parola: String = chiave
		chiave = ""
		_vai_a(parola)


## La voce della scheda aperta che comincia con `parola` (null se non c'e').
func voce_di(parola: String) -> Control:
	return _cerca_voce(_lista, parola.to_lower())


func _cerca_voce(radice: Node, parola: String) -> Control:
	for nodo in radice.get_children():
		if _tag.sub(str(nodo.get_meta("testo", "")), "", true).strip_edges().to_lower().begins_with(parola):
			return nodo as Control
		var trovato: Control = _cerca_voce(nodo, parola)
		if trovato != null:
			return trovato
	return null


## PWA: openGuide, la finestra (.gpanel): sul titolo c'e' lo stadio dietro il velo, in partita e in carriera si vede quello che c'era.
## In alto a destra «Guida passo passo» (solo fuori dalla partita) e «Chiudi».
func _riquadro() -> void:
	if not sovrapposta:
		add_child(SfondoStadio.new())
		var audio: Node = get_node_or_null("/root/Audio")
		if audio != null:
			audio.sincronizza("home")
	add_child(TemaPixel.velo())
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:   # una finestra sopra lo schermo: basta il margine minimo (o quello sicuro, se piu' grande), la testata in tedesco ci deve stare
		m.add_theme_constant_override("margin_" + lato, Layout.dal_bordo(lato, Layout.MARGINE + 6))
	add_child(m)
	var pan: PanelContainer = TemaPixel.pannello()
	m.add_child(pan)
	corpo = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 6)
	pan.add_child(corpo)
	var testata: HBoxContainer = HBoxContainer.new()
	testata.add_theme_constant_override("separation", 10)
	corpo.add_child(testata)
	var t: Label = TemaPixel.titolo("Guida")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testata.add_child(t)
	if not sovrapposta:
		var passo: Button = TemaPixel.pulsante("Guida passo passo", "sec")
		passo.add_theme_font_size_override("font_size", 18)
		# La traduzione tedesca occupa quasi tutta la testata sugli schermi stretti.
		if get_viewport_rect().size.x - Layout.margine("left") - Layout.margine("right") < 580:
			passo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			passo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		passo.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/tutorial.tscn"))
		testata.add_child(passo)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(_chiudi)
	testata.add_child(chiudi)


func _chiudi() -> void:
	if sovrapposta:
		chiusa.emit()
		queue_free()
	else:
		Navigazione.apri("res://app/main.tscn")


## PWA: openGuide(tab,back,key), la parte che evidenzia la voce e la porta in cima.
func _vai_a(parola: String) -> void:
	var versione: int = _versione
	var nodo: Control = voce_di(parola)
	if nodo == null:
		return
	if parola != "Allenamenti":
		nodo.modulate = TemaPixel.ACCENT
	for i in 3:   # le voci hanno la loro altezza dopo l'impaginazione
		await get_tree().process_frame
	if versione == _versione and is_instance_valid(nodo):
		if nodo.size.y > _scorri.size.y:
			_scorri.scroll_vertical += roundi(nodo.global_position.y - _scorri.global_position.y)
		else:
			_scorri.ensure_control_visible(nodo)


## Ogni voce e' un riquadro a se' (sfondo piu' chiaro, titolo in oro, testo piu' grande e con piu' aria tra le righe); le sotto-voci stanno dentro il suo riquadro.
func _voce(voce: Dictionary, livello: int, dove: Container = null) -> void:
	var testo: RichTextLabel = TestiManuale.testo_ricco(str(voce["x"]), 20 - livello * 2, TemaPixel.INK, "" if livello == 0 else "◦ ", true)
	testo.add_theme_constant_override("line_separation", 5)
	if livello > 0:
		var rientro: MarginContainer = MarginContainer.new()
		rientro.add_theme_constant_override("margin_left", 16)
		rientro.add_child(testo)
		rientro.set_meta("testo", str(voce["x"]))
		dove.add_child(rientro)
		for sotto in voce.get("s", []):
			_voce(sotto, livello + 1, dove)
		return
	var scheda_voce: PanelContainer = PanelContainer.new()
	if _stile_voce == null:
		_stile_voce = TemaPixel.riquadro(Color("#2b405e"), Color("#192a41"), 2, Vector2(14, 10))
	scheda_voce.add_theme_stylebox_override("panel", _stile_voce)
	scheda_voce.mouse_filter = Control.MOUSE_FILTER_PASS
	scheda_voce.set_meta("testo", str(voce["x"]))
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 6)
	scheda_voce.add_child(colonna)
	colonna.add_child(testo)
	_lista.add_child(scheda_voce)
	for sotto in voce.get("s", []):
		_voce(sotto, livello + 1, colonna)
