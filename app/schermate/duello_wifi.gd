extends Control
## Amichevole breve. Il campo usa la stessa fotografia della simulazione sui due telefoni.
const Stanza = preload("res://servizi/online/stanza_duello.gd")
const BLU := Color("#73baff")
const ROSSO := Color("#ff737c")
var rete := Stanza.new()
var rose: Array
var scelte: Dictionary
var ses: SessioneMotore
var lato := 0
var sala := VBoxContainer.new()
var nota := TemaPixel.etichetta("", 17)
var invito := LineEdit.new()
var indirizzo := OptionButton.new()
var crea := TemaPixel.pulsante("Crea stanza", "go")
var entra := TemaPixel.pulsante("Entra", "sec")
var esci := TemaPixel.pulsante("Indietro", "sec")
var titolo := TemaPixel.titolo("DUELLO 1VS1", 19)
var ancora := TemaPixel.pulsante("Rivincita", "go")
var cambio := TemaPixel.pulsante("Cambia", "sec")
var campo := Rect2()
var leva := Vector2.ZERO
var indice := -1
var ruolo := -1
var attiva := false
var risultato := {}
var dito := -1
var centro := Vector2.ZERO
var ultimo_tick := -1
var attesa := 0.0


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
	add_child(cambio)
	cambio.visible = false
	cambio.custom_minimum_size = Vector2(124, 48)
	cambio.pressed.connect(_cambia)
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
	for ip in Stanza.indirizzi():
		indirizzo.add_item(ip)
	indirizzo.visible = indirizzo.item_count > 1
	riga.add_child(indirizzo)
	crea.size_flags_horizontal = SIZE_EXPAND_FILL
	crea.custom_minimum_size.y = 48
	riga.add_child(crea)
	crea.pressed.connect(_crea)
	var accesso := HBoxContainer.new()
	sala.add_child(accesso)
	invito.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	invito.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.BORDO))
	invito.add_theme_stylebox_override("read_only", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.ACCENT))
	invito.placeholder_text = "Invito del tuo amico"
	invito.max_length = 24
	invito.size_flags_horizontal = SIZE_EXPAND_FILL
	invito.add_theme_font_size_override("font_size", 19)
	accesso.add_child(invito)
	entra.custom_minimum_size = Vector2(124, 46)
	accesso.add_child(entra)
	entra.pressed.connect(_entra)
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
	var scala := minf((size.x - 52) / 100, (size.y - 122) / 37)
	campo = Rect2(Vector2((size.x - scala * 100) / 2, 57), Vector2(100, 37) * scala)
	centro = Vector2(70, size.y - 58)
	ancora.position = Vector2((size.x - 214) / 2, size.y - 58)
	cambio.position = Vector2(size.x - 146, size.y - 60)
	queue_redraw()


func _crea() -> void:
	if indirizzo.item_count == 0:
		nota.text = "Nessuna rete privata trovata. Connettiti al Wi-Fi e riapri la schermata."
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
	invito.text = ip + "-" + rete.codice
	_blocca("Comunica l’invito all’altro giocatore. In attesa…")


func _entra() -> void:
	var parti := invito.text.strip_edges().to_upper().split("-")
	if parti.size() != 2 or not Stanza.privato(parti[0]) or parti[1].length() != 8 or not parti[1].is_valid_hex_number(false):
		nota.text = "Controlla l’invito. Inserisci anche il trattino."
		return
	if rete.entra(Stanza.PORTA, parti[1], parti[0]) != OK:
		nota.text = "Impossibile raggiungere la stanza."
		return
	lato = 1
	_blocca("Connessione alla stanza…")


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
		sala.show()
		cambio.hide()
		nota.text = "Connessione interrotta. Verifica Wi-Fi e invito, poi riprova."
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
	if ruolo != st.poss:
		ruolo = st.poss
		indice = -1
		dito = -1
		leva = Vector2.ZERO
	var fine: bool = st.modo == "over"
	risultato = st if fine else {}
	esci.text = "Fine" if fine else "Indietro"
	ancora.visible = fine
	ancora.disabled = st.voti[lato]
	ancora.text = "In attesa…" if st.voti[lato] else ("Accetta rivincita" if st.voti[1 - lato] else "Rivincita")
	if st.modo != "play":
		indice = -1
		dito = -1
		leva = Vector2.ZERO
	cambio.visible = ruolo != lato and st.modo == "play"
	titolo.text = ("BLU" if lato == 0 else "ROSSI") + ("   •   ATTACCO" if ruolo == lato else "   •   DIFESA")
	if fine:
		titolo.text = "VITTORIA" if st.punti[lato] > st.punti[1 - lato] else "SCONFITTA"
	queue_redraw()


func _cambia() -> void:
	indice = (maxi(indice, 0) + 1) % 7 if indice >= 0 else (rete.stato.difensore + 1) % 7
	rete.comando("guida", leva, indice)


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
		rete.comando("guida", leva, indice)
		return
	if st.modo == "cine":
		if tocco and e.pressed and st.barre.size() > lato:
			rete.comando("presa", Vector2.ZERO, st.scena)
		return
	if st.modo != "play":
		return
	if ruolo == lato:
		if tocco and e.pressed and campo.has_point(p):
			rete.comando("lancio", (p - campo.position) / campo.size * Vector2(100, 37))
		return
	if tocco and e.pressed and p.distance_to(centro) <= 56:
		dito = id
		if indice < 0:
			indice = maxi(st.difensore, 0)
	if dito == id:
		leva = ((p - centro) / 36).limit_length()
		rete.comando("guida", leva, indice)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TemaPixel.PANEL)
	if sala.visible:
		draw_rect(Rect2(sala.position.x - 18, 58, sala.size.x + 36, size.y - 73), TemaPixel.BG)
		return
	var st := rete.stato if risultato.is_empty() else risultato
	var font := TemaPixel.font(TemaPixel.FONT_TESTO)
	draw_string(font, Vector2(size.x - 128, 27), "%d  -  %d" % st.punti, HORIZONTAL_ALIGNMENT_CENTER, 110, 22, TemaPixel.ACCENT)
	draw_string(font, Vector2(size.x - 128, 46), "A %d PUNTI" % st.target, HORIZONTAL_ALIGNMENT_CENTER, 110, 15, TemaPixel.MUTE)
	var scala := campo.size.x / 100
	draw_rect(campo, Color("#267c55"))
	for i in 10:
		draw_rect(Rect2(campo.position + Vector2(10 * i * scala, 0), Vector2(5 * scala, campo.size.y)), Color("#29855a"))
	for x in [0, 82]:
		draw_rect(Rect2(campo.position + Vector2(x * scala, 0), Vector2(18 * scala, campo.size.y)), Color("#15355477"))
	for x in [18, 82]:
		var a := campo.position + Vector2(x * scala, 0)
		draw_line(a, a + Vector2(0, campo.size.y), Color.WHITE, 2)
	draw_rect(campo, Color.WHITE, false, 2)
	for i in st.posizioni.size():
		var p: Vector2 = campo.position + st.posizioni[i] * scala
		if i == (1 - ruolo) * 7 + st.difensore and st.difensore >= 0:
			draw_arc(p, 14, 0, TAU, 24, TemaPixel.ACCENT, 3)
		draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 17)), TemaPixel.BORDO)
		draw_rect(Rect2(p - Vector2(6, 5), Vector2(12, 12)), BLU if i < 7 else ROSSO)
		draw_rect(Rect2(p - Vector2(4, 10), Vector2(8, 7)), Color("#ffcf99"))
	var disco := campo.position + Vector2(st.disco.x, st.disco.y) * scala
	draw_circle(disco, 6, TemaPixel.BORDO)
	draw_circle(disco, 4, Color.WHITE)
	var msg := "Tocca il campo per lanciare" if ruolo == lato else "Usa la leva per difendere"
	if cambio.visible:
		draw_circle(centro, 45, Color("#102338cc"))
		draw_circle(centro + leva * 30, 18, TemaPixel.INK)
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
	if st.modo == "play":
		msg = msg + "   >>" if avanti else "<<   " + msg
	draw_string(TemaPixel.font(TemaPixel.FONT_TESTO), Vector2(128, size.y - 24), msg, HORIZONTAL_ALIGNMENT_CENTER, size.x - 256, 18)


func _exit_tree() -> void:
	rete.chiudi()
	if ses != null:
		ses.chiudi()
