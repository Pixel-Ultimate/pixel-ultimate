class_name PannelliPartita
extends Control
## I pannelli della partita: pausa, intervallo, timeout, schemi, cambi (anche quelli obbligati dopo un infortunio) e fine partita. PWA: 06-pannelli-partita.html,
## 08-avvisi-opzioni-pausa-fine.html, openSchemes e showOver (20-ui/08-schemi-fine-partita.js), pausa e timeout (50-schermate/05-...-pausa.js), renderLineupBox.
## Provvisori nell'aspetto (tappa M6: tema, componenti e testi tradotti); la logica e i comandi sono quelli della PWA. Niente stato della partita si scrive da qui:
## ogni scelta e' un comando della sessione (SessioneMotore.comando), cosi' finisce anche nella registrazione degli input.

signal esci_dalla_partita
signal abbandono_confermato
signal guida_chiesta      # la Guida sopra il campo
signal segnala_chiesto    # «Segnala un problema» dalla pausa
signal scelta_conclusa
signal sospendi_chiesto   # carriera: «Sospendi e continua piu' tardi»

var ses: SessioneMotore
var _aperto: Control = null
var _colonna: VBoxContainer
var _forzato: bool = false
## Punti che si perderebbero abbandonando, già limitati al saldo disponibile. -1 fuori dalle sfide online.
var perdita_online: int = -1
## L'esito di «Segnala un problema»: vale per una sola pausa.
var _esito_segnala: Label = null
var _testo_segnala: String = ""
## Solo in carriera: il pulsante «Sospendi» (la partita si salva e si riprende piu' tardi).
var puo_sospendere: bool = false
## Solo in Carriera gli schemi si sbloccano con l'analista e la scelta resta nel salvataggio.
var schemi_carriera: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _g() -> StatoPartita:
	return ses.sim.g


func aperto() -> bool:
	return _aperto != null


var _pausa: bool = false


## true se il pannello aperto e' la pausa.
func in_pausa() -> bool:
	return _aperto != null and _pausa


## Un pannello a tutto schermo: velo scuro e un riquadro al centro con il contenuto. Restituisce il contenitore verticale del riquadro.
func _apri(titolo: String, sottotitolo: String = "", largo: float = 520.0) -> VBoxContainer:
	_chiudi()
	var radice: Control = Control.new()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP   # il velo ferma i tocchi: il campo sotto non li vede
	radice.add_child(TemaPixel.velo())
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(centro)
	var pann: PanelContainer = TemaPixel.pannello()
	largo = Layout.larghezza_finestra(largo, get_viewport_rect().size.x, pann.get_theme_stylebox("panel").get_minimum_size().x)
	pann.custom_minimum_size = Vector2(largo, 0)
	centro.add_child(pann)
	var scorri: ScrollContainer = ScrollContainer.new()   # un riquadro lungo (fine partita di carriera) scorre invece di uscire dallo schermo
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.custom_minimum_size = Vector2(largo, 0)
	pann.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	_limita_altezza.call_deferred(scorri, col)
	col.minimum_size_changed.connect(func() -> void: _limita_altezza.call_deferred(scorri, col))   # le carte e le righe a capo sanno l'altezza solo dopo l'impaginazione
	if titolo != "":
		col.add_child(TemaPixel.etichetta(titolo, 28, TemaPixel.INK))
	if sottotitolo != "":
		col.add_child(TemaPixel.etichetta(sottotitolo, 18, TemaPixel.MUTE))
	add_child(radice)
	_aperto = radice
	_colonna = col
	return col


## PWA: #half e #tout. A tutto schermo, senza riquadro: il titolo giallo grande, una riga bianca e i pulsanti al centro.
func _apri_grande(titolo: String, sottotitolo: String) -> VBoxContainer:
	_chiudi()
	var radice: Control = Control.new()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP
	radice.add_child(TemaPixel.velo())
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(centro)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	centro.add_child(col)
	var alto: float = get_viewport_rect().size.y
	var t: Label = TemaPixel.titolo(titolo, int(clampf(alto * 0.11, 22.0, 52.0)))
	t.add_theme_constant_override("shadow_offset_x", 5)
	t.add_theme_constant_override("shadow_offset_y", 5)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var s: Label = TemaPixel.etichetta(sottotitolo, int(clampf(alto * 0.07, 18.0, 28.0)), Color.WHITE)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size.x = minf(560.0, get_viewport_rect().size.x * 0.92)
	col.add_child(s)
	add_child(radice)
	_aperto = radice
	return col


## L'altezza del riquadro e' quella del contenuto, ma mai piu' dello schermo (meno un margine).
func _limita_altezza(scorri: ScrollContainer, col: Control) -> void:
	if is_instance_valid(scorri) and is_instance_valid(col):
		scorri.custom_minimum_size.y = minf(col.get_combined_minimum_size().y, get_viewport_rect().size.y - 40.0)


func _chiudi() -> void:
	if _aperto != null:
		_aperto.hide()
		_aperto.queue_free()
		_aperto = null
		_colonna = null
	_pausa = false


func _riga(col: Container, bottoni: Array) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	for b in bottoni:
		r.add_child(b)
	col.add_child(r)
	return r


func _punteggio() -> String:
	var g: StatoPartita = _g()
	return "%s %d – %d %s" % [str(g.my_name) if Js.vero(g.my_name) else "Blu", int(g.score[0]), int(g.score[1]), str(g.opp_name) if Js.vero(g.opp_name) else "Rossi"]


# ---------------------------------------------------------------- pausa

## PWA: openPause. La partita si ferma davvero (comando «pausa»); da qui si riprende, si regola la difesa o si abbandona.
func apri_pausa() -> void:
	if not ses.comando("pausa"):
		return
	_testo_segnala = ""
	_ricostruisci_pausa()


func _ricostruisci_pausa() -> void:
	var g: StatoPartita = _g()
	var col: VBoxContainer = _apri("Pausa", "%s · meta %d" % [_punteggio(), int(g.point_no)], minf(660.0, get_viewport_rect().size.x - 28.0))
	col.add_theme_constant_override("separation", 3)
	_pausa = true
	var testa: Label = col.get_child(0)
	testa.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	testa.add_theme_font_size_override("font_size", 18)
	testa.add_theme_color_override("font_color", TemaPixel.ACCENT)
	testa.uppercase = true
	PausaPartita.costruisci(self, col)


# i comandi della pausa, chiamati dai suoi pulsanti (PausaPartita)

func riprendi_da_pausa() -> void:
	ses.comando("riprendi")
	_chiudi()


func sospendi_da_pausa() -> void:
	if in_pausa():
		sospendi_chiesto.emit()


## Il pannello resta disponibile fino al cambio effettivo di scena. Un vecchio pulsante
## in attesa di queue_free non può confermare o ripetere l'operazione.
func avviso(titolo: String, testo: String, azione: String, esegui: Callable, alternativa: String = "", indietro: Callable = Callable(), stile: String = "go") -> void:
	var col: VBoxContainer = _apri(titolo)
	var l: Label = TemaPixel.etichetta(testo, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	_azione(col, azione, stile, esegui)
	if indietro.is_valid():
		_azione(col, alternativa, "sec", indietro)


func _azione(col: VBoxContainer, testo: String, stile: String, esegui: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, stile)
	b.pressed.connect(func() -> void:
		if _aperto != null and _aperto.is_ancestor_of(b):
			esegui.call())
	col.add_child(b)
	return b


func offri_menu(apri: Callable) -> void:
	if _colonna != null and not _colonna.has_node("menu"):
		_azione(_colonna, "Menu principale", "sec", apri).name = "menu"


func errore_salvataggio(riprova: Callable, indietro: Callable = Callable()) -> void:
	avviso("Salvataggio non riuscito", "I dati sono ancora in memoria. Controlla lo spazio libero e riprova prima di chiudere il gioco.", "Riprova salvataggio", riprova, "Indietro", indietro)


func ridisegna_pausa() -> void:
	_ricostruisci_pausa()


func abbandona() -> void:
	if not in_pausa():
		return
	var testo: String = "Se abbandoni, il risultato non viene registrato."
	if perdita_online == 0:
		testo = "L’abbandono conta come sconfitta. Non perderai punti in classifica."
	elif perdita_online == 1:
		testo = "L’abbandono conta come sconfitta. Perderai 1 punto in classifica."
	elif perdita_online > 1:
		testo = "L’abbandono conta come sconfitta. Perderai %d punti in classifica." % perdita_online
	elif puo_sospendere:
		testo = "Il risultato non viene registrato. Non potrai riprendere questa partita."
	avviso("Abbandonare la partita?", testo, "Abbandona", abbandono_confermato.emit, "Annulla", _ricostruisci_pausa, "pericolo")


## PWA: paSegT. La riga con l'esito di «Segnala un problema».
func riga_segnalazione(dove: Container) -> void:
	_esito_segnala = TemaPixel.etichetta(_testo_segnala, 16, TemaPixel.MUTE)
	_esito_segnala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_esito_segnala.visible = _testo_segnala != ""
	dove.add_child(_esito_segnala)


## Una voce dei conti della giornata: etichetta a sinistra, importo con segno (verde se entra, rosso se esce).
## PWA: sgSay. Il messaggio sotto il pulsante, se la pausa e' aperta; falso altrimenti.
func offri_copia(copia: Callable) -> void:
	if not is_instance_valid(_esito_segnala) or _aperto == null or not _aperto.is_ancestor_of(_esito_segnala):
		return
	var dove: Node = _esito_segnala.get_parent()
	if not dove.has_node("copia"):
		var b: Button = TemaPixel.pulsante("Copia", "sec")
		b.name = "copia"
		b.pressed.connect(copia)
		dove.add_child(b)


func di_segnalazione(testo: String) -> bool:
	if _aperto == null or not is_instance_valid(_esito_segnala) or not _aperto.is_ancestor_of(_esito_segnala):
		return false
	_testo_segnala = testo
	_esito_segnala.text = testo
	_esito_segnala.visible = true
	return true


# ---------------------------------------------------------------- segnalazione

## Il tasto «!»: solo la segnalazione (niente punteggio, statistiche o «Abbandona»: quelli stanno nella pausa). La partita si ferma come in pausa;
## il file si prepara da solo (SegnalazionePartita) e l'esito compare qui. `contatto`: l'indirizzo a cui scrivere.
func apri_segnalazione(contatto: String) -> bool:
	if not ses.comando("pausa"):
		return false
	_testo_segnala = ""
	var col: VBoxContainer = _apri("Segnala un problema", "", minf(560.0, get_viewport_rect().size.x - 28.0))
	var spiega: Label = TemaPixel.etichetta("Prepariamo un file con gli ultimi secondi della partita. Mandacelo con due righe su cosa è successo: ci aiuta a correggere il problema.", 17, TemaPixel.INK)
	spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(spiega)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	riga.add_child(TemaPixel.etichetta("Email:", 17, TemaPixel.MUTE))
	var indirizzo: Label = TemaPixel.etichetta(contatto, 17, TemaPixel.ACCENT)
	indirizzo.name = "contatto"
	riga.add_child(indirizzo)
	col.add_child(riga)
	riga_segnalazione(col)
	var email: Button = TemaPixel.pulsante("Scrivi un’email", "sec")
	email.name = "scrivi_email"
	email.pressed.connect(func() -> void: OS.shell_open("mailto:%s?subject=%s" % [contatto, "Segnalazione Pixel Ultimate".uri_encode()]))
	var riprendi: Button = TemaPixel.pulsante("Riprendi", "go")
	riprendi.name = "riprendi"
	riprendi.pressed.connect(riprendi_da_pausa)
	_riga(col, [riprendi, email])
	return true


# ---------------------------------------------------------------- intervallo

func apri_draft() -> void:
	var g: StatoPartita = _g()
	var col: VBoxContainer = _apri("Draft degli eroi", "Scegli un eroe per questa partita.", minf(610.0, get_viewport_rect().size.x - 56.0))
	var offerte: HFlowContainer = HFlowContainer.new()
	offerte.add_theme_constant_override("h_separation", 6)
	offerte.add_theme_constant_override("v_separation", 6)
	col.add_child(offerte)
	for id in DraftEroi.opzioni(g, 0):
		var k: String = id.trim_prefix("+")
		var aumenta: bool = id.begins_with("+")
		var livello: int = DraftEroi.livello_scelta(g, 0, id)
		var dentro: VBoxContainer = VBoxContainer.new()
		dentro.alignment = BoxContainer.ALIGNMENT_CENTER
		var b: SchedaScelta = SchedaScelta.new(dentro, "", Vector2(6, 6), 88.0)
		b.name = "draft_" + ("aggiorna_" if aumenta else "") + k
		b.custom_minimum_size.x = minf(175, (get_viewport_rect().size.x - 100) / 2)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var titolo: Label = b.riga(("↑ " if aumenta else "") + Traduttore.tr_testo(Superpoteri.HERO[k]["n"]), 16)
		titolo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		titolo.custom_minimum_size.y = 32
		var immagine: IconaEroe = IconaEroe.new(k, Vector2(40, 32))
		immagine.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dentro.add_child(immagine)
		dentro.add_child(_livello_draft(livello))
		b.riga(Traduttore.tr_testo("Livello %d su %d") % [livello, DraftEroi.LV_MAX], 15, TemaPixel.ACCENT)
		b.riga(str(DraftEroi.ABILITA[k]), 16)
		for altro in g.draft_eroi["squadre"][0]:
			if k != altro and Superpoteri.HERO_COMBO.has(ses.sim.eroi.combo_key(k, altro)):
				b.riga("Combo + " + Traduttore.tr_testo(Superpoteri.HERO[altro]["n"]), 15, TemaPixel.GOOD)
		b.tooltip_text = "%s · %s" % [Traduttore.tr_testo("Livello %d su %d") % [livello, DraftEroi.LV_MAX], Traduttore.tr_testo(DraftEroi.ABILITA[k])]
		b.pressed.connect(func() -> void:
			if ses.comando("eroe", [id, false]):
				_chiudi())
		offerte.add_child(b)


func _livello_draft(livello: int) -> Control:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in DraftEroi.LV_MAX:
		var tacca: PanelContainer = PanelContainer.new()
		tacca.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tacca.custom_minimum_size = Vector2(12, 12)
		tacca.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.ACCENT if i < livello else Color("#768295"), TemaPixel.BORDO, 2, Vector2.ZERO))
		riga.add_child(tacca)
	return riga


## HOOKS.half: la partita e' a meta' (G.mode = «half»); il campo e' fermo da solo.
func apri_intervallo() -> void:
	var col: VBoxContainer = _apri_grande("Intervallo", _punteggio())
	var sch: Button = TemaPixel.pulsante("Schemi", "sec")
	sch.pressed.connect(func() -> void: apri_schemi(false))
	var camb: Button = TemaPixel.pulsante("Cambi", "sec")
	camb.pressed.connect(func() -> void: apri_cambi(false))
	var cont: Button = TemaPixel.pulsante("Continua partita", "go")
	cont.pressed.connect(func() -> void:
		if not _forzato and not _g().scheme_open and ses.comando("secondo_tempo"):
			_chiudi())
	_riga(col, [sch, camb, cont]).alignment = BoxContainer.ALIGNMENT_CENTER


# ---------------------------------------------------------------- timeout

## PWA: il pulsante Timeout (bTO): il campo si ferma, l'energia sale, lo stall riparte da zero; si puo' cambiare lo schema d'attacco.
func apri_timeout() -> void:
	if not ses.comando("timeout"):
		return
	var col: VBoxContainer = _apri_grande("Timeout", "Energia +%d · stall a zero · uno a partita" % int(Timeout.TMO_REST))
	var sch: Button = TemaPixel.pulsante("Cambia schema", "sec")
	sch.pressed.connect(func() -> void: apri_schemi(true))
	var go: Button = TemaPixel.pulsante("Riprendi", "go")
	go.pressed.connect(func() -> void:
		ses.comando("fine_timeout")
		_chiudi())
	for b in [sch, go]:
		b.custom_minimum_size.y = 44.0   # PWA: .hbs, pulsanti alti
	_riga(col, [sch, go]).alignment = BoxContainer.ALIGNMENT_CENTER


# ---------------------------------------------------------------- schemi

## PWA: openSchemes(first, fromHome). A inizio meta si sceglie solo lo schema che serve: se difendi (tiri tu il pull) quello difensivo, se attacchi quello d'attacco.
func apri_schemi(da_timeout: bool, prima_partita: bool = false) -> void:
	if not da_timeout:
		ses.comando("apri_finestra")
	PannelloSchemi.costruisci(self, da_timeout, schemi_carriera and _g().in_match and _g().drill == null, prima_partita)


## «Fatto» in Schemi e Cambi torna all'intervallo senza ripetere il recupero di energia.
func chiudi_scelta(fatto: Button, da_timeout: bool = false) -> void:
	if fatto.disabled or _aperto == null or not _aperto.is_ancestor_of(fatto):
		return
	_forzato = false
	ses.comando("fine_timeout" if da_timeout else "chiudi_finestra")
	scelta_conclusa.emit()
	if _g().mode == "half":
		apri_intervallo()
	else:
		_chiudi()


# ---------------------------------------------------------------- presentazione

## PWA: showIntro(m). Nelle partite che contano, un cartello prima del pull; il campo aspetta come con gli schemi aperti.
func apri_presentazione(mia: String, avversaria: String, cartello: Dictionary) -> void:
	ses.comando("apri_finestra")
	PannelloPresentazione.costruisci(self, mia, avversaria, cartello)


# ---------------------------------------------------------------- cambi

## PWA: il pulsante Cambi (bSub) e il pannello obbligato dopo un infortunio (HOOKS.injury). Tocca un giocatore in campo e uno in panchina: si scambiano.
func apri_cambi(forzato: bool, infortunati: Array = []) -> void:
	_forzato = forzato
	if not forzato:
		ses.comando("apri_finestra")
	_ricostruisci_cambi(infortunati)


func _ricostruisci_cambi(infortunati: Array = []) -> void:
	PannelloCambi.costruisci(self, infortunati)


# ---------------------------------------------------------------- fine partita

## HOOKS.over (showOver).
func apri_fine() -> void:
	PannelloFine.costruisci(self)
