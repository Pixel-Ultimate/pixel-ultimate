extends Control
## Amichevole breve. Il campo usa la stessa fotografia della simulazione sui due telefoni.
const Stanza = preload("res://servizi/online/stanza_duello.gd")
var rete := Stanza.new()
var rose: Array
var scelte: Dictionary
var ses: SessioneMotore
var lato := 0
var sala := VBoxContainer.new()
var nota := TemaPixel.etichetta("", 17)
var invito := LineEdit.new()
var pin_grande := TemaPixel.titolo("", 29)
var manuale := TemaPixel.pulsante("Manuale", "sec")
var ip_manual := LineEdit.new()
var pannello_ip := HBoxContainer.new()
var indirizzo := OptionButton.new()
var crea := TemaPixel.pulsante("Crea stanza", "go")
var entra := TemaPixel.pulsante("Entra", "sec")
var esci := TemaPixel.pulsante("Indietro", "sec")
var titolo := TemaPixel.titolo("DUELLO 1VS1", 19)
var ancora := TemaPixel.pulsante("Rivincita", "go")
var cambio := TemaPixel.pulsante("")
var stick := HudPartita.LevaDifesa.new()
var anticipa := PulsanteGioco.new("", HudPartita.FRECCE_ANTICIPO, Color("#18569f"))
var mano := PulsanteGioco.new("", PulsanteGioco.MANO, PulsanteGioco.ROSSO)
var pressione := -1
var scelto_cambio := -1
var dita := {}
var campo := Rect2()
var leva := Vector2.ZERO
var ruolo := -1
var attiva := false
var risultato := {}
var dito := -1
var centro := Vector2.ZERO
var ultimo_tick := -1
var attesa := 0.0
var vista: VistaPartita
var buffer: SubViewport
var cam := CameraPartita.new()
var copia: SessioneMotore
var scala := 1.0
var gara_vista := -1
var mira := Vector2.ZERO
var dito_mira := -1
var alto := TemaPixel.pulsante("Alto", "sec")
var ultimo_invio := -1
var meta_vista := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(esci)
	esci.position = Vector2(18, 10)
	esci.custom_minimum_size = Vector2(110, 40)
	esci.pressed.connect(queue_free)
	add_child(titolo)
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titolo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ancora)
	ancora.hide()
	ancora.custom_minimum_size = Vector2(214, 46)
	ancora.pressed.connect(func(): rete.comando("rivincita", Vector2.ZERO, rete.stato.gara))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(alto)
	alto.toggle_mode = true
	alto.custom_minimum_size = Vector2(124, 48)
	alto.hide()
	add_child(cambio)
	cambio.visible = false
	cambio.icon = HudPartita.icona("M2 5h10M9 2l3 3-3 3M14 11H4M7 8l-3 3 3 3")
	cambio.expand_icon = true
	cambio.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cambio.button_down.connect(_inizia_cambio)
	cambio.button_up.connect(_cambia)
	stick.mouse_filter = MOUSE_FILTER_IGNORE
	for b in [stick, anticipa, mano]:
		add_child(b)
		b.hide()
	anticipa.colore_attivo = Color("#63e6ff")
	anticipa.button_down.connect(func(): rete.comando("anticipa"))
	mano.button_down.connect(func(): rete.comando("handblock"))
	add_child(sala)
	sala.add_theme_constant_override("separation", 10)
	sala.alignment = BoxContainer.ALIGNMENT_CENTER
	var info := TemaPixel.etichetta("%d punti  ·  Due telefoni sullo stesso Wi-Fi" % scelte.len, 19, TemaPixel.ACCENT)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sala.add_child(info)
	var squadre := TemaPixel.etichetta("%s   /   %s" % [scelte.a, scelte.b], 17)
	squadre.autowrap_mode = TextServer.AUTOWRAP_OFF
	squadre.custom_minimum_size.y = 25
	squadre.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	squadre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	squadre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sala.add_child(squadre)
	var riga := HBoxContainer.new()
	sala.add_child(riga)
	crea.size_flags_horizontal = SIZE_EXPAND_FILL
	crea.custom_minimum_size.y = 48
	riga.add_child(crea)
	pin_grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin_grande.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pin_grande.size_flags_horizontal = SIZE_EXPAND_FILL
	pin_grande.custom_minimum_size.y = 52
	pin_grande.hide()
	riga.add_child(pin_grande)
	crea.pressed.connect(_crea)
	var accesso := HBoxContainer.new()
	sala.add_child(accesso)
	accesso.alignment = BoxContainer.ALIGNMENT_CENTER
	invito.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	invito.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.BORDO))
	invito.add_theme_stylebox_override("read_only", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.ACCENT))
	invito.placeholder_text = "PIN a 4 cifre"
	invito.alignment = HORIZONTAL_ALIGNMENT_CENTER
	invito.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	invito.max_length = 4
	invito.text_submitted.connect(func(_testo): _entra())
	invito.size_flags_horizontal = SIZE_EXPAND_FILL
	invito.add_theme_font_size_override("font_size", 19)
	accesso.add_child(invito)
	entra.custom_minimum_size = Vector2(124, 46)
	accesso.add_child(entra)
	entra.pressed.connect(_entra)
	manuale.toggle_mode = true
	accesso.add_child(manuale)
	sala.add_child(pannello_ip)
	pannello_ip.hide()
	pannello_ip.add_child(indirizzo)
	ip_manual.placeholder_text = "IP di chi crea"
	ip_manual.size_flags_horizontal = SIZE_EXPAND_FILL
	ip_manual.max_length = 15
	ip_manual.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	ip_manual.add_theme_font_size_override("font_size", 17)
	pannello_ip.add_child(ip_manual)
	_aggiorna_ip()
	manuale.toggled.connect(func(aperto: bool): pannello_ip.visible = aperto)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota.size.x = minf(520, size.x - 60)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size.y = 42
	sala.add_child(nota)
	nota.text = "Chi crea sceglie le squadre e gioca in blu. Chi entra gioca in rosso."
	resized.connect(_dimensioni)
	_dimensioni.call_deferred()
	_dimensioni()


func _dimensioni() -> void:
	titolo.position = Vector2(136, 15)
	titolo.size = Vector2(size.x - 272, 32)
	sala.size = Vector2(minf(520, size.x - 60), size.y - 60)
	sala.position = Vector2((size.x - sala.size.x) / 2, 54)
	campo = Rect2(0, 0, size.x, size.y)
	if buffer != null:
		var dim := SchermoPixel.per_riquadro(size, get_viewport().get_final_transform().get_scale().y)
		scala = dim.k
		buffer.size = Vector2i(dim.vw, dim.vh)
		cam.dimensioni(dim.vw, dim.vh, SchermoPixel.altezza_barra(scala))
		vista.mira.pxs = scala
		cam.snap = true
	var imp := get_node_or_null("/root/Impostazioni")
	var tb := PulsanteGioco.lato(size.y, int(imp.ottieni("pulsanti")) if imp != null else 2)
	var posti: Dictionary = imp.ottieni("posizioni") if imp != null else {}
	var aree := PulsanteGioco.comandi(size, tb, posti, Layout.sicuri())
	stick.position = aree.leva.position
	stick.size = aree.leva.size
	centro = aree.leva.get_center()
	cambio.position = aree.cambio.position
	cambio.size = aree.cambio.size
	cambio.add_theme_constant_override("icon_max_width", roundi(26 * cambio.size.x / 56))
	anticipa.size = Vector2.ONE * tb
	mano.size = anticipa.size
	anticipa.position = aree.hammer - anticipa.size * 0.5
	mano.position = aree.throw - mano.size * 0.5
	ancora.position = Vector2((size.x - 214) / 2, size.y - 58)
	alto.position = Vector2(size.x - 146, size.y - 60)
	queue_redraw()


func _aggiorna_ip() -> void:
	var ultimo := indirizzo.get_item_text(indirizzo.selected) if indirizzo.selected >= 0 else ""
	indirizzo.clear()
	for ip in Stanza.indirizzi():
		indirizzo.add_item(ip)
		if ip == ultimo:
			indirizzo.select(indirizzo.item_count - 1)
	indirizzo.visible = indirizzo.item_count > 1


func _crea() -> void:
	_aggiorna_ip()
	if indirizzo.item_count == 0:
		nota.text = "Nessuna rete privata trovata. Connettiti al Wi-Fi e riprova."
		return
	var ip := indirizzo.get_item_text(indirizzo.selected)
	_apri(ip)


func _sessione(gara: int) -> SessioneMotore:
	var sim := MatchSim.new()
	sim.rng = Rng.new(7 + gara)
	sim.prep.avvia_veloce(scelte.a, scelte.b, rose[0].duplicate(true), rose[1].duplicate(true), 0, scelte.len, (int(scelte.s) + gara) % 2, Mondo.club_mixed(scelte.a))
	sim.g.inj_k = 0.0
	sim.g.scheme_open = false
	sim.g.lvl = [2, 2]
	return SessioneMotore.new(sim)


func _apri(ip: String) -> void:
	ses = _sessione(0)
	if rete.crea(ses, Stanza.PORTA, ip) != OK:
		nota.text = "Rete non disponibile o porta occupata."
		ses.chiudi()
		ses = null
		return
	lato = 0
	invito.text = rete.codice
	ip_manual.text = ip
	ip_manual.editable = false
	indirizzo.hide()
	entra.hide()
	crea.hide()
	invito.hide()
	pin_grande.text = "PIN   " + rete.codice
	pin_grande.show()
	if not rete.automatico:
		manuale.button_pressed = true
	_blocca("Comunica il PIN al tuo amico. In attesa…" if rete.automatico else "Comunica PIN e IP al tuo amico per l’accesso manuale.")


func _entra() -> void:
	if attiva:
		return
	var pin := invito.text.strip_edges()
	if not Stanza.pin_valido(pin):
		nota.text = "Inserisci le 4 cifre del PIN."
		return
	var err: Error
	if manuale.button_pressed:
		var ip := ip_manual.text.strip_edges()
		if not Stanza.privato(ip):
			nota.text = "Inserisci l’IP locale di chi ha creato la stanza."
			return
		err = rete.entra(Stanza.PORTA, pin, ip)
	else:
		err = rete.cerca(pin)
	if err != OK:
		nota.text = "Connessione non disponibile. Controlla il Wi-Fi."
		return
	lato = 1
	ip_manual.editable = false
	manuale.disabled = true
	_blocca("Cerco la stanza sul Wi-Fi…")


func _blocca(messaggio: String) -> void:
	attiva = true
	attesa = 0.0
	ultimo_tick = -1
	crea.disabled = true
	entra.disabled = true
	indirizzo.disabled = true
	invito.editable = false
	invito.release_focus()
	nota.text = messaggio


func _process(dt: float) -> void:
	if not attiva:
		return
	rete.aggiorna(dt)
	if rete.fase == "gioco":
		attesa = attesa + dt if ultimo_tick == rete.tick else 0.0
		ultimo_tick = rete.tick
		if attesa > 8:
			rete.chiudi()
	if rete.fase == "chiusa":
		attiva = false
		ancora.hide()
		if not risultato.is_empty():
			queue_redraw()
			return
		_pulisci_vista()
		titolo.show()
		esci.position = Vector2(18, 10)
		alto.hide()
		sala.show()
		_mostra_difesa(false, {})
		nota.text = rete.errore if rete.errore != "" else "Connessione interrotta. Verifica Wi-Fi e PIN."
		pin_grande.hide()
		crea.show()
		invito.show()
		entra.show()
		manuale.disabled = false
		ip_manual.editable = true
		if lato == 0:
			ip_manual.clear()
			invito.clear()
		_aggiorna_ip()
		titolo.text = "DUELLO 1VS1"
		crea.disabled = false
		entra.disabled = false
		indirizzo.disabled = false
		invito.editable = true
		if ses != null:
			ses.chiudi()
			ses = null
		ruolo = -1
		dito = -1
		queue_redraw()
		return
	if rete.fase != "gioco":
		return
	sala.hide()
	var st := rete.stato
	if lato == 0 and st.modo == "over" and st.voti[0] and st.voti[1] and rete.sessione.sim.g.mode == "over":
		var nuova := _sessione(st.gara + 1)
		if rete.rivincita(nuova):
			ses = nuova
		else:
			nuova.chiudi()
	_aggiorna_vista(st, dt)
	if ruolo != st.poss:
		dito_mira = -1
		alto.button_pressed = false
		ruolo = st.poss
		pressione = -1
		dito = -1
		leva = Vector2.ZERO
	var fine: bool = st.modo == "over"
	risultato = st if fine else {}
	esci.text = "Fine" if fine else "Indietro"
	ancora.visible = fine
	ancora.disabled = st.voti[lato]
	ancora.text = "In attesa…" if st.voti[lato] else ("Accetta rivincita" if st.voti[1 - lato] else "Rivincita")
	if st.modo != "play" or not st.get("pronto", true):
		pressione = -1
		dito = -1
		leva = Vector2.ZERO
	var pronto: bool = st.get("pronto", st.modo == "play" and not st.pull)
	_mostra_difesa(ruolo != lato and pronto, st)
	alto.visible = ruolo == lato and pronto and not st.volo and not st.get("rilascio", false)
	if not alto.visible:
		dito_mira = -1
	if stick.visible and dito >= 0 and st.tick - ultimo_invio >= 3:
		rete.comando("guida", leva, -1)
		ultimo_invio = st.tick
	titolo.visible = fine
	esci.position.y = 31
	titolo.text = ("BLU" if lato == 0 else "ROSSI") + ("   •   ATTACCO" if ruolo == lato else "   •   DIFESA")
	if fine:
		titolo.text = "VITTORIA" if st.punti[lato] > st.punti[1 - lato] else "SCONFITTA"
	queue_redraw()


func _mostra_difesa(visibile: bool, st: Dictionary) -> void:
	for b in [stick, anticipa, mano, cambio]:
		b.visible = visibile
	if not visibile:
		pressione = -1
		dita.clear()
		return
	stick.aggiorna(leva)
	var tuffo: Dictionary = st.get("tuffo", {})
	var hb: Dictionary = st.get("hb", {})
	anticipa.stato((not tuffo.is_empty() and not tuffo.done) or st.get("occasione", false))
	anticipa.self_modulate = Color.WHITE if st.get("disponibile", false) or not tuffo.is_empty() else Color("#999999")
	mano.stato(not hb.is_empty() and not hb.done)
	cambio.visible = not st.get("recupero", false)
	if not cambio.visible:
		pressione = -1
	elif pressione >= 0 and not st.volo and Time.get_ticks_msec() - pressione >= 400:
		_cambia()


func _inizia_cambio() -> void:
	pressione = Time.get_ticks_msec()
	scelto_cambio = rete.stato.get("prossimo", -1)


func _cambia() -> void:
	if pressione < 0 or not cambio.visible:
		return
	var lungo: bool = Time.get_ticks_msec() - pressione >= 400 and not rete.stato.volo
	pressione = -1
	rete.comando("marcatore" if lungo else "cambio", Vector2.ZERO, scelto_cambio)


# Tratta separatamente i tocchi sui comandi mentre un altro dito tiene la leva.
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		GestiPartita.segna_annullato(e)
	if not e is InputEventScreenTouch or not stick.is_visible_in_tree():
		return
	if e.pressed:
		for b in [cambio, anticipa, mano]:
			if b.visible and b.get_global_rect().has_point(e.position):
				dita[e.index] = b
				b.button_down.emit()
				get_viewport().set_input_as_handled()
				return
	elif dita.has(e.index):
		var b: Button = dita[e.index]
		dita.erase(e.index)
		if b == cambio and (e.canceled or not b.get_global_rect().has_point(e.position)):
			pressione = -1
		else:
			b.button_up.emit()
		get_viewport().set_input_as_handled()


func _gui_input(e: InputEvent) -> void:
	if rete.fase != "gioco":
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):
		return
	var id: int = e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else 99
	var p: Vector2 = e.position
	var tocco := e is InputEventScreenTouch or e is InputEventMouseButton
	var st := rete.stato
	if tocco and not e.pressed and dito == id:
		dito = -1
		leva = Vector2.ZERO
		rete.comando("guida", leva, -1)
		return
	if st.modo == "cine":
		if tocco and e.pressed and st.barre.size() > lato:
			rete.comando("presa", Vector2.ZERO, st.scena)
		return
	if st.modo != "play":
		return
	if ruolo == lato:
		if not alto.visible:
			return
		if tocco and e.pressed and dito_mira < 0:
			dito_mira = id
			rete.comando("mira")
		if dito_mira == id:
			mira = p
			if tocco and not e.pressed:
				var punto := cam.to_world(p.x / scala, p.y / scala)
				if (e is InputEventScreenTouch and e.canceled) or not campo.has_point(p) or st.portatore < 0 or punto.distance_to(st.posizioni[lato * 7 + st.portatore]) < 3.5:
					rete.comando("finta")
				else:
					rete.comando("lancio", punto, int(alto.button_pressed))
				alto.button_pressed = false
				dito_mira = -1
		return
	if not stick.visible:
		return
	if tocco and e.pressed:
		if p.distance_to(centro) <= stick.size.x * 0.5:
			if dito < 0:
				dito = id
		else:
			rete.comando("seleziona", cam.to_world(p.x / scala, p.y / scala))
	if dito == id:
		leva = ((p - centro) / (stick.size.x * 0.42)).limit_length()
		rete.comando("guida", leva, -1)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TemaPixel.PANEL)
	if sala.visible:
		draw_rect(Rect2(sala.position.x - 18, 58, sala.size.x + 36, size.y - 73), TemaPixel.BG)
		return
	var st := rete.stato if risultato.is_empty() else risultato
	if buffer == null:
		return
	draw_texture_rect(buffer.get_texture(), campo, false)
	var font := TemaPixel.font(TemaPixel.FONT_TESTO)
	var msg := ("Rilascia sul lanciatore per fingere" if dito_mira >= 0 else "Mira e rilascia") if ruolo == lato else "Muovi il difensore"
	if st.volo:
		msg = "Disco in volo" if ruolo == lato else "Intercetta"
	elif not st.get("pronto", true):
		msg = "Recupero disco"
	var scelto: int = st.portatore if ruolo == lato else st.difensore
	if scelto >= 0 and st.modo == "play" and not st.pull:
		var pos: Vector2 = st.posizioni[lato * 7 + scelto]
		var piedi := Vector2(cam.sxw(pos.x), cam.syw(pos.y)) * scala
		if ruolo != lato:
			draw_arc(piedi, 14, 0, TAU, 28, TemaPixel.ACCENT, 2)
		if dito_mira >= 0:
			draw_arc(piedi, 3.5 * absf(cam.sxw(pos.x + 1) - cam.sxw(pos.x)) * scala, 0, TAU, 40, TemaPixel.ACCENT, 2)
			draw_dashed_line(piedi, mira, Color.WHITE, 2, 7)
			draw_arc(mira, 10, 0, TAU, 24, TemaPixel.ACCENT, 3)
	if stick.visible:
		var prossimo: int = st.get("prossimo", -1)
		if prossimo >= 0 and cambio.visible:
			var q: Vector2 = st.posizioni[lato * 7 + prossimo]
			var punto := Vector2(cam.sxw(q.x), cam.syw(q.y)) * scala
			draw_arc(punto, 12, 0, TAU, 28, Color("#71dcff"), 2)
		if st.difensore >= 0:
			var energia: float = st.energia[lato * 7 + st.difensore]
			var barra := Rect2(anticipa.position - Vector2(10, 0), Vector2(7, anticipa.size.y))
			draw_rect(barra, Color("#101d35"))
			var h := (barra.size.y - 2) * clampf(energia / 100, 0, 1)
			draw_rect(Rect2(barra.position.x + 1, barra.end.y - h - 1, 5, h), SegniGiocatore.colore_barra(energia))
		if not st.get("tuffo", {}).is_empty():
			draw_string(font, anticipa.position + Vector2(-9, -6), "TUFFO", HORIZONTAL_ALIGNMENT_CENTER, anticipa.size.x + 18, 15)
	if st.modo in ["over", "half", "banner"]:
		var centro_campo := campo.get_center()
		draw_rect(Rect2(centro_campo - Vector2(161, 52), Vector2(322, 104)), TemaPixel.BORDO)
		draw_rect(Rect2(centro_campo - Vector2(158, 49), Vector2(316, 98)), TemaPixel.PANEL)
		var evento := "RISULTATO FINALE" if st.modo == "over" else ("INTERVALLO" if st.modo == "half" else "META!")
		draw_string(font, centro_campo + Vector2(-150, -12), evento, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, TemaPixel.ACCENT)
		draw_string(font, centro_campo + Vector2(-150, 26), "BLU   %d  -  %d   ROSSI" % st.punti, HORIZONTAL_ALIGNMENT_CENTER, 300, 29)
		if st.modo == "over":
			return
	if st.modo == "half":
		msg = "Secondo tempo in arrivo"
	elif st.modo == "ready":
		msg = "Lancio iniziale"
	elif st.modo == "banner":
		msg = "Cambio campo"
	elif st.modo == "cine":
		msg = "Presa avversaria"
		if st.barre.size() > lato:
			var b: Dictionary = st.barre[lato]
			msg = "In attesa" if b.bloccata else "Tocca sul verde"
			var r := Rect2(size.x * 0.25, size.y / 2 - 14, size.x * 0.5, 28)
			draw_rect(r, TemaPixel.BORDO)
			for w in [b.hw + b.yw, b.hw]:
				draw_rect(Rect2(r.position.x + r.size.x * (0.5 - w), r.position.y, r.size.x * 2 * w, 28), TemaPixel.GOOD if w == b.hw else TemaPixel.ACCENT)
			draw_rect(Rect2(r.position.x + r.size.x * b.pos - 2, r.position.y - 3, 4, 34), Color.WHITE)
	if st.modo == "play" and st.get("pull", false):
		msg = "Lancio iniziale"
	var avanti: bool = (st.direzione > 0) == (ruolo == 0)
	if st.modo == "play" and ruolo == lato and not st.pull:
		msg = msg + "   >>" if avanti else "<<   " + msg
	if stick.visible:
		return
	if st.get("rilascio", false):
		msg = "Rilascio…"
	var fase := "ATTACCO" if lato == ruolo else "DIFESA"
	var testo := fase + "  ·  " + msg if st.modo == "play" else msg
	var w := minf(size.x - 304, font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24)
	draw_rect(Rect2((size.x - w) / 2, size.y - 44, w, 32), Color("#050a13dd"))
	draw_string(font, Vector2((size.x - w) / 2, size.y - 23), testo, HORIZONTAL_ALIGNMENT_CENTER, w, 16)


func _pulisci_vista() -> void:
	if buffer != null:
		buffer.queue_free()
		buffer = null
		vista = null
	if copia != null:
		copia.chiudi()
		copia = null
	meta_vista = -1
	gara_vista = -1
	dito_mira = -1


func _aggiorna_vista(st: Dictionary, dt: float) -> void:
	if gara_vista != st.gara:
		_pulisci_vista()
		gara_vista = st.gara
		cam = CameraPartita.new()
		if lato == 1:
			copia = _sessione(st.gara)
			copia.abilita_duello_locale()
			copia.sim.g.opt["lato_locale"] = 1
			if st.has("club"):
				copia.sim.g.my_name = st.club[0]
				copia.sim.g.opp_name = st.club[1]
		var partita := ses if lato == 0 else copia
		buffer = SubViewport.new()
		buffer.disable_3d = true
		add_child(buffer)
		vista = VistaPartita.new()
		buffer.add_child(vista)
		vista.prepara(partita.sim, cam, partita.comandi)
		_dimensioni()
	if lato == 1:
		_replica(st)
	var g := vista.sim.g
	cam.aggiorna(g, dt)
	vista.dt_disegno = dt
	vista.aggiorna()


# Il secondo telefono disegna solo lo stato ricevuto, senza simulare una seconda partita.
func _replica(st: Dictionary) -> void:
	var sim := copia.sim
	var g := sim.g
	g.mode = st.modo
	g.tick = st.tick / 60.0
	g.poss = st.poss
	g.point_no = st.get("meta", 1)
	g.wind = st.get("vento", g.wind)
	g.ref = st.get("rif", g.ref)
	g.marker = sim.t[1 - g.poss][st.marcatore] if st.get("marcatore", -1) >= 0 else null
	g.stall_t = st.get("stall", 0.0)
	g.score = st.punti
	g.target = st.target
	g.dir = [st.direzione, -st.direzione]
	g.disc = st.disco
	g.puller = sim.t[1 - g.poss][st.puller] if st.get("puller", -1) >= 0 else null
	g.holder = sim.t[g.poss][st.portatore] if st.portatore >= 0 else null
	g.ctrl = sim.t[1 - g.poss][st.difensore] if st.difensore >= 0 else null
	g.opt["scatto_remoto"] = st.get("scatto", false)
	g.opt["perfetto_remoto"] = st.get("perfetto", false)
	g.slow_k = st.get("rallenta", 1.0)
	g.hb_wifi = st.get("hb", {}).duplicate()
	g.hb_att = null
	if not g.hb_wifi.is_empty():
		g.hb_wifi.q = g.marker
		if g.hb_wifi.done:
			g.hb_att = {"q": g.marker, "qual": g.hb_wifi.qual}
	g.dive_win = null
	if g.ctrl != null and not st.get("tuffo", {}).is_empty():
		g.dive_win = st.tuffo.duplicate()
		g.dive_win.p = g.ctrl
	for i in 14:
		var p: GiocatoreSim = sim.t[int(i / 7.0)][i % 7]
		if meta_vista != g.point_no and st.get("atleti", []).size() == 14:
			var atleta: Array = st.atleti[i]
			p.name = atleta[0]
			p.label = atleta[1]
			p.look = atleta[2]
			p.f = atleta[3]
		p.x = st.posizioni[i].x
		p.y = st.posizioni[i].y
		if st.has("velocita"):
			p.vx = st.velocita[i].x
			p.vy = st.velocita[i].y
			p.st = st.energia[i]
	meta_vista = int(g.point_no)
	var lanciatore: int = st.get("lanciatore", -1)
	if not st.pull:
		g.pull = null
	if not st.volo:
		g.flight = null
	if (st.volo or st.pull) and not st.get("traiettoria", {}).is_empty():
		var f: Variant = g.pull if st.pull else g.flight
		if f == null:
			f = {"intended": null}
		f.merge(st.traiettoria, true)
		if lanciatore >= 0 and lanciatore < 14:
			f.thrower = sim.t[int(lanciatore / 7.0)][lanciatore % 7]
		if st.pull:
			g.pull = f
		elif f.has("thrower"):
			g.flight = f


## Tendina, Centro di controllo o altra app: le dita appoggiate non si alzeranno piu' (iOS le dimentica). La mira diventa una finta e la leva si lascia, altrimenti
## il giocatore continuerebbe a correre o non potrebbe piu' lanciare. La partita dell'altro non si ferma: dopo 8 secondi di silenzio la stanza si chiude come prima.
func _notification(cosa: int) -> void:
	if cosa != NOTIFICATION_APPLICATION_FOCUS_OUT and cosa != NOTIFICATION_APPLICATION_PAUSED:
		return
	if dito_mira >= 0:
		rete.comando("finta")
		alto.button_pressed = false
	if dito >= 0:
		rete.comando("guida", Vector2.ZERO, -1)
	dito_mira = -1
	dito = -1
	leva = Vector2.ZERO
	pressione = -1
	dita.clear()


func _exit_tree() -> void:
	_pulisci_vista()
	rete.chiudi()
	if ses != null:
		ses.chiudi()
