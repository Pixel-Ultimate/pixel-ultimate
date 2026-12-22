class_name GuscioSchermata
extends Control
## L'ossatura comune delle schermate (sfondo, margini, barra in alto con «Indietro» e titolo, corpo): le schermate della carriera la riempiono.
## `indietro_a`: la scena a cui torna «Indietro» (vuoto = nessun pulsante).

var corpo: VBoxContainer
var _titolo: Label
var _testata: HBoxContainer
## Se valida, «‹ Indietro» la chiama al posto di cambiare scena (schermate a piu' passi: si torna al passo prima).
var al_indietro: Callable
## Da mettere prima di `costruisci`: il titolo senza la fascia dietro (le Impostazioni, come nella web).
var senza_fascia: bool = false
const SEP_COLONNA: int = 6
var _fondo: Control = null   # lo spazio di fondo della colonna (_metti_fondo)
var _indietro_a: String = ""   # dove porta «Indietro» (anche per il tasto Indietro di Android)
var _liste_in_fondo: Array[ScrollContainer] = []


func costruisci(titolo: String, indietro_a: String = "res://app/main.tscn", musica: String = "home") -> void:
	_indietro_a = indietro_a
	add_child(SfondoSchermata.new())
	var esterno: VBoxContainer = _telaio()
	_testata = HBoxContainer.new()
	_testata.add_theme_constant_override("separation", 12)
	if indietro_a != "":
		var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
		indietro.pressed.connect(func() -> void:
			if al_indietro.is_valid():
				al_indietro.call()
			else:
				Navigazione.apri(indietro_a))
		_testata.add_child(indietro)
	_titolo = TemaPixel.titolo(titolo)
	_titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # un titolo lungo (altre lingue) va a capo invece di allargare la testata
	_testata.add_child(_titolo)
	if senza_fascia:
		esterno.add_child(_testata)
	else:   # la fascia dietro titolo e «Indietro» (.shead)
		var fascia: PanelContainer = PanelContainer.new()
		var sfondo: StyleBoxFlat = StyleBoxFlat.new()
		sfondo.bg_color = Color("#3d5779")
		fascia.add_theme_stylebox_override("panel", sfondo)
		fascia.add_child(_testata)
		esterno.add_child(fascia)
	corpo = VBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 6)
	esterno.add_child(corpo)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null and musica != "":
		audio.sincronizza(musica)


## La schermata fatta a finestra (PWA: .overlay con .gpanel): titolo e «Chiudi» in alto su uno sfondo velato, `corpo` riempie il resto.
## Ritorna la colonna sotto il titolo, per il sottotitolo.
func costruisci_finestra(titolo: String, chiudi_verso: String, larghezza: float = 900.0, musica: String = "home") -> VBoxContainer:
	_indietro_a = chiudi_verso
	add_child(SfondoSchermata.new())
	add_child(TemaPixel.velo())
	var esterno: VBoxContainer = _telaio()
	var pannello: PanelContainer = TemaPixel.pannello()
	pannello.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# larghezza fissa solo se avanza spazio anche contando insieme distanza dei tasti e margini sicuri: con il notch la finestra riempie lo schermo
	var sicuri: Dictionary = Layout.sicuri()
	if get_viewport_rect().size.x - 2.0 * Layout.DISTANZA_TASTI - float(sicuri["left"]) - float(sicuri["right"]) - 24.0 > larghezza:
		pannello.custom_minimum_size.x = larghezza
		pannello.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	esterno.add_child(pannello)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	pannello.add_child(col)
	_testata = HBoxContainer.new()
	_testata.add_theme_constant_override("separation", 10)
	col.add_child(_testata)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.add_theme_constant_override("separation", 0)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_testata.add_child(testi)
	_titolo = TemaPixel.titolo(titolo, 23)
	_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testi.add_child(_titolo)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.name = "chiudi"
	chiudi.add_theme_font_size_override("font_size", 22)
	chiudi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chiudi.pressed.connect(func() -> void: Navigazione.apri(chiudi_verso))
	_testata.add_child(chiudi)
	corpo = VBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 4)
	col.add_child(corpo)
	var audio: Node = get_node_or_null("/root/Audio")
	if audio != null and musica != "":
		audio.sincronizza(musica)
	return testi


## La colonna dove stanno testata e corpo, dentro i margini sicuri.
func _telaio() -> VBoxContainer:
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(m)   # i margini sicuri del telefono (notch, indicatore Home) arrivano da Layout
	m.add_theme_constant_override("margin_bottom", 0)   # quello di sotto lo tiene il fondo della colonna (_metti_fondo)
	add_child(m)
	var esterno: VBoxContainer = VBoxContainer.new()
	esterno.add_theme_constant_override("separation", SEP_COLONNA)
	m.add_child(esterno)
	_metti_fondo(esterno)
	return esterno


## Lo spazio libero in fondo allo schermo (l'indicatore Home, o il margine minimo, Layout.margine("bottom")) non e' un margine fisso della colonna ma il suo
## ultimo elemento. Se in fondo alla schermata c'e' una lista che scorre, lo prende lei: arriva fino al bordo dello schermo e tiene lo stesso spazio vuoto
## alla fine del contenuto. Cosi' le carte scorrono fino in fondo invece di fermarsi tagliate sopra una striscia vuota, e a fine lista l'ultima riga resta
## sopra l'indicatore come prima. Le schermate con pulsanti in fondo non cambiano. Nessun lavoro a ogni fotogramma: si rifa' quando nasce o sparisce una
## lista e quando cambiano i margini.
func _metti_fondo(colonna: VBoxContainer) -> void:
	_fondo = Control.new()
	_fondo.name = "FondoSicuro"
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonna.add_child(_fondo, false, Node.INTERNAL_MODE_BACK)   # interno: resta sempre ultimo e chi scorre i figli della colonna non lo vede
	aggiorna_fondo()
	var s: Node = get_node_or_null("/root/Scorrimento")
	if s != null and not s.is_connected("lista_nuova", _lista_nuova):
		s.connect("lista_nuova", _lista_nuova)


## Ridistribuisce lo spazio di fondo (anche dopo un cambio dei margini sicuri).
func aggiorna_fondo() -> void:
	if _fondo == null:
		return
	var h: int = Layout.margine("bottom")
	var vive: Array[ScrollContainer] = []
	for x in _liste_in_fondo:
		if is_instance_valid(x) and (x as ScrollContainer).is_inside_tree() and not (x as ScrollContainer).is_queued_for_deletion():
			vive.append(x)
	_liste_in_fondo = vive
	_fondo.custom_minimum_size.y = float(maxi(0, h - SEP_COLONNA))
	_fondo.visible = _liste_in_fondo.is_empty()
	for l in _liste_in_fondo:
		var contenuto: BoxContainer = l.get_child(0) as BoxContainer
		var coda: Control = contenuto.get_node_or_null("FondoLista") as Control if contenuto != null else null
		if coda != null:
			coda.custom_minimum_size.y = float(maxi(0, h - contenuto.get_theme_constant("separation")))
		l.set_meta("fondo_sicuro", h)


func _lista_nuova(id: int) -> void:
	var l: ScrollContainer = instance_from_id(id) as ScrollContainer
	if l == null or _fondo == null or l in _liste_in_fondo or not is_ancestor_of(l) or not _in_fondo(l):
		return
	var contenuto: VBoxContainer = l.get_child(0) as VBoxContainer if l.get_child_count() > 0 else null
	if contenuto == null:
		return
	var coda: Control = Control.new()
	coda.name = "FondoLista"
	coda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenuto.add_child(coda, false, Node.INTERNAL_MODE_BACK)   # resta dopo le righe aggiunte piu' tardi
	_liste_in_fondo.append(l)
	l.tree_exiting.connect(func() -> void:
		_liste_in_fondo.erase(l)
		aggiorna_fondo.call_deferred())
	aggiorna_fondo()


## Una lista che scorre in verticale, si allunga e sta in fondo alla colonna: ogni contenitore tra lei e la colonna e' una riga (dove conta solo chi
## e' in fondo), una fila o un margine. Pannelli e finestre sopra la schermata restano come sono.
func _in_fondo(l: ScrollContainer) -> bool:
	if l.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED or not (l.size_flags_vertical & Control.SIZE_EXPAND):
		return false
	var colonna: Node = _fondo.get_parent()
	var n: Node = l
	while n != colonna:
		var su: Node = n.get_parent()
		if su == null or not (su is VBoxContainer or su is HBoxContainer or su is MarginContainer):
			return false
		if su is VBoxContainer and _ultimo_visibile(su) != n:
			return false
		n = su
	return true


static func _ultimo_visibile(box: Node) -> Node:
	var figli: Array[Node] = box.get_children()
	for i in range(figli.size() - 1, -1, -1):
		var c: Control = figli[i] as Control
		if c != null and c.visible:
			return c
	return null


## Qualcosa in fondo alla testata, a destra (PWA: i passi, le scelte accanto al titolo).
func in_testata(nodo: Control) -> void:
	_testata.add_child(nodo)


func imposta_titolo(t: String) -> void:
	_titolo.text = t


func svuota() -> void:
	for c in corpo.get_children():
		corpo.remove_child(c)
		c.queue_free()


## Una finestra sopra la schermata (velo e riquadro): ritorna la colonna dove mettere testi e pulsanti. `chiudi_finestra` la toglie.
var _finestra: Control = null


func finestra(titolo: String, testo: String, larghezza: float = 460.0) -> VBoxContainer:
	chiudi_finestra()
	var velo: Control = Control.new()
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(TemaPixel.velo())
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.add_child(centro)
	var pan: PanelContainer = TemaPixel.pannello()
	larghezza = Layout.larghezza_finestra(larghezza, get_viewport_rect().size.x, pan.get_theme_stylebox("panel").get_minimum_size().x)
	pan.custom_minimum_size = Vector2(larghezza, 0)
	centro.add_child(pan)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.custom_minimum_size = Vector2(larghezza, 0)
	pan.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	if titolo != "":
		col.add_child(TemaPixel.etichetta(titolo, 26, TemaPixel.ACCENT))
	if testo != "":
		var t: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
	add_child(velo)
	_finestra = velo
	_limita.call_deferred(scorri, col)
	col.minimum_size_changed.connect(func() -> void: _limita.call_deferred(scorri, col))   # le righe a capo sanno l'altezza solo dopo l'impaginazione
	return col


func _limita(scorri: ScrollContainer, col: Control) -> void:
	if is_inside_tree() and is_instance_valid(scorri) and is_instance_valid(col):   # chiamata rinviata: nel frattempo si puo' essere usciti dalla schermata
		scorri.custom_minimum_size.y = minf(col.get_combined_minimum_size().y, get_viewport_rect().size.y - 40.0)


## Una finestra gia' costruita (es. la scheda del giocatore): si chiude come le altre.
func aggiungi_finestra(f: Control) -> void:
	add_child(f)
	_finestra = f


func finestra_aperta() -> bool:
	return _finestra != null and is_instance_valid(_finestra)


func chiudi_finestra() -> void:
	if _finestra != null and is_instance_valid(_finestra):
		_finestra.queue_free()
	_finestra = null


## Il tasto Indietro di Android (Navigazione lo chiama prima di tutto): con una finestra aperta preme il suo «Chiudi», «Annulla» o «Indietro»
## (una scelta obbligata, senza uscita, non si chiude); altrimenti fa quello che fa «‹ Indietro». false = di qui non c'e' un passo indietro.
func indietro_android() -> bool:
	if finestra_aperta():
		if _finestra is FinestraGiocatore:
			(_finestra as FinestraGiocatore).chiusa.emit()
			return true
		var uscita: Button = _pulsante_di_uscita(_finestra)
		if uscita != null and not uscita.disabled:
			uscita.pressed.emit()
		return true
	if al_indietro.is_valid():
		al_indietro.call()
		return true
	if _indietro_a != "":
		Navigazione.apri(_indietro_a)
		return true
	return false


func _pulsante_di_uscita(nodo: Node) -> Button:
	if nodo is Button and (nodo as Button).text in ["Chiudi", "Annulla", "Indietro"]:
		return nodo as Button
	for figlio in nodo.get_children():
		var b: Button = _pulsante_di_uscita(figlio)
		if b != null:
			return b
	return null


## Il nuovo tentativo ripete soltanto la scrittura dello stato già calcolato.
func salva_e_continua(scrivi: Callable, poi: Callable = Callable()) -> void:
	if scrivi.call() != OK:
		errore_archivio(salva_e_continua.bind(scrivi, poi))
	elif poi.is_valid():
		poi.call()


func errore_archivio(riprova: Callable, lettura: bool = false, indietro: Callable = Callable()) -> void:
	var titolo: String = "Salvataggio non riuscito"
	var testo: String = "I dati sono ancora in memoria. Controlla lo spazio libero e riprova prima di chiudere il gioco."
	if lettura:
		titolo = "Lettura non riuscita"
		testo = "Non riesco ad aprire i dati salvati. Il file è rimasto invariato."
	var col: VBoxContainer = finestra(titolo, testo)
	var b: Button = TemaPixel.pulsante("Riprova" if lettura else "Riprova salvataggio", "go")
	b.pressed.connect(func() -> void:
		if _finestra != null and _finestra.is_ancestor_of(b):
			chiudi_finestra()
			riprova.call())
	col.add_child(b)
	if indietro.is_valid():
		var esci: Button = TemaPixel.pulsante("Indietro", "sec")
		esci.pressed.connect(indietro)
		col.add_child(esci)


## Una conferma dentro la schermata (mai dialoghi di sistema). `pericolo`: il pulsante di conferma e' rosso. `corpo_extra`: righe o tabelle sotto il testo (ogni scritta e' un'etichetta a se', cosi' si traduce da sola).
func conferma(titolo: String, testo: String, etichetta_ok: String, pericolo: bool, azione: Callable, corpo_extra: Array = []) -> void:
	var col: VBoxContainer = finestra(titolo, testo)
	for c in corpo_extra:
		col.add_child(c)
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	var annulla: Button = TemaPixel.pulsante("Annulla", "sec")
	annulla.pressed.connect(chiudi_finestra)
	r.add_child(annulla)
	var ok: Button = TemaPixel.pulsante(etichetta_ok, "pericolo" if pericolo else "go")
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		azione.call())
	r.add_child(ok)
	col.add_child(r)


## Il titolo di una sezione nelle schermate di testo (Privacy, Crediti, Morale e affiatamento): una fascia scura con la barra dorata a sinistra, cosi' si distingue dal testo sotto.
## La misura predefinita e' piu' piccola che nella Guida: «Regole per il nome online» deve stare anche a 667 px, in tedesco compreso.
func titolo_sezione(testo: String, misura: int = 20, a_capo: bool = true) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var stile: StyleBoxFlat = StyleBoxFlat.new()
	stile.bg_color = Color("#1a2640")
	stile.border_color = TemaPixel.ACCENT
	stile.border_width_left = 6
	stile.content_margin_left = 12
	stile.content_margin_right = 10
	stile.content_margin_top = 3
	stile.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", stile)
	var l: Label = TemaPixel.etichetta(testo, misura, TemaPixel.ACCENT, true)
	if a_capo:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p


## Apre una pagina del sito nel browser; se il telefono non ci riesce lo dice, e il testo della schermata resta quello che vale.
func apri_pagina(url: String) -> void:
	if not Legale.apri(url):
		var col: VBoxContainer = finestra("Non riesco ad aprire la pagina", "Il telefono non ha aperto il browser. Riprova più tardi: il testo di questa schermata è quello che vale.")
		var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
		chiudi.pressed.connect(chiudi_finestra)
		col.add_child(chiudi)
