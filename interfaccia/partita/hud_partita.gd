class_name HudPartita
extends Control
## L'HUD della partita: pulsante di pausa, pulsanti di gioco (schemi, cambi, simula meta, timeout, marcatura, salta), pulsanti di difesa (tuffo, handblock),
## scatto sotto uno sparo, messaggi di stato e il tasto «Salta» di scene e replay. PWA: updateHUD (20-ui/04-hud.js) e la barra di 01-campo-hud.html.
## L'aspetto e' quello del web (03-tema-retro.css): riquadri neri con il bordo bianco e l'ombra, le icone accanto a Schemi, Cambi, Simula meta e Timeout.
## Ogni pulsante da' un comando alla sessione (SessioneMotore.comando): niente stato della partita si scrive da qui.

signal pausa_chiesta
signal schemi_chiesti
signal cambi_chiesti
signal timeout_chiesto
signal combo_mancata   # superpoteri: il tocco non era a tempo

var ses: SessioneMotore
var _pausa: Button
var _ctrl: HBoxContainer
var _schemi: Button
var _cambi: Button
var _sim_meta: Button
var simulando: bool = false
var _attesa_meta: Label
var _timeout: Button
var _marcatura: Button
var _salta_dif: Button
const FRECCE_ANTICIPO: String = "<path d='M4 23L13 14 4 5M16 23L25 14 16 5' transform='translate(2 2)'/>"
var _guida_anticipo: GuidaAnticipo
var _suggerimenti_anticipo := false
var _inizio_guida := -1
var _guida_manuale := false
var _nome_anticipo: Label
var _energia: ColorRect
var _riserva: ColorRect
var _bersaglio := -1
var _dito_cambio := -1
var _cambia_dif: Button
var _pressione_dif := -1
var _leva: LevaDifesa
var _tuffo: PulsanteGioco
var _blocca: PulsanteGioco
var _scatto: PulsanteGioco
var _salta: Button
var _hint: Label
var _stall: Label
var _scatto_giu: bool = false
var _eroi: PulsantiEroi
var _stili: Dictionary = {}   # l'ultimo stile dato a ogni pulsante: lo stile si rifa' solo quando cambia (rifarlo a ogni fotogramma costava molto)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# La pausa rimane dentro la barra nera alta 28, rispettando i margini sicuri.
	var sicuri: Dictionary = Layout.sicuri()
	_pausa = TemaPixel.pulsante("II")
	ancora(_pausa, 1.0, 0.0, -(Layout.dal_bordo("right", Layout.DISTANZA_TASTI) + 52), 1, 52, 26)
	_barra_alta(_pausa, Color.WHITE)
	_pausa.pressed.connect(func() -> void: pausa_chiesta.emit())
	add_child(_pausa)
	_ctrl = HBoxContainer.new()
	_ctrl.add_theme_constant_override("separation", 8)
	ancora(_ctrl, 0.0, 1.0, Layout.dal_bordo("left", Layout.DISTANZA_TASTI), -44 - int(sicuri["bottom"]), 10, 34)
	add_child(_ctrl)
	_schemi = _bottone("Schemi", func() -> void: schemi_chiesti.emit(), "M4 2h8v2h2v11H2V4h2zM5 7h6M5 10h6M5 13h4")
	_cambi = _bottone("Cambi", func() -> void: cambi_chiesti.emit(), "M2 5h10M9 2l3 3-3 3M14 11H4M7 8l-3 3 3 3")
	_sim_meta = _bottone("Simula meta", _inizia_simulazione, "M2 3l6 5-6 5zM8 3l6 5-6 5z", true)
	_timeout = _bottone("Timeout", func() -> void: timeout_chiesto.emit(), "M3 3h10M8 3v11")
	_marcatura = _bottone("", func() -> void: ses.comando("marcatura"))
	_salta_dif = _bottone("Salta ▸▸", func() -> void: ses.comando("salta_difesa"))
	for b in [_schemi, _cambi, _sim_meta, _timeout, _marcatura, _salta_dif]:
		_ombra(b, Color("#3f5a80") if (b == _sim_meta or b == _salta_dif) else Color.BLACK)
	# in basso a destra, da sinistra: tuffo, handblock e scatto (nell'angolo), oppure dove li ha messi il giocatore (Impostazioni, «Comandi»)
	var imp: Node = get_node_or_null("/root/Impostazioni")
	var torneo: bool = ses.sim.g.opt.get("difesa_torneo", false)
	_tuffo = _gioco("Anticipo" if torneo else "Tuffo", FRECCE_ANTICIPO if torneo else PulsanteGioco.TUFFO, Color("#18569f") if torneo else PulsanteGioco.ROSSO, func() -> void: ses.comando("pulsante_difesa", [true]))
	if torneo:
		_suggerimenti_anticipo = imp != null and bool(imp.ottieni("suggerimenti"))
		_tuffo.colore_attivo = Color("#63e6ff")
		_tuffo.tooltip_text = ""
		_energia = ColorRect.new()
		_energia.color = Color("#0b1421")
		_energia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tuffo.add_child(_energia)
		_riserva = ColorRect.new()
		_riserva.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_energia.add_child(_riserva)
		var nome: Label = TemaPixel.etichetta("", 13)
		nome.visible = false
		_nome_anticipo = nome
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nome.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#101d35"), Color.WHITE, 1, Vector2(3, 1)))
		_tuffo.add_child(nome)
		_leva = LevaDifesa.new()
		_leva.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_leva.visible = false
		add_child(_leva)
		_cambia_dif = TemaPixel.pulsante("")
		_cambia_dif.name = "cambia_difensore"
		_cambia_dif.icon = icona("M2 5h10M9 2l3 3-3 3M14 11H4M7 8l-3 3 3 3")
		_ombra(_cambia_dif, Color.BLACK)
		_cambia_dif.custom_minimum_size = Vector2(48, 46)
		_cambia_dif.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cambia_dif.expand_icon = true
		_cambia_dif.add_theme_constant_override("icon_max_width", 26)
		_cambia_dif.visible = false
		_cambia_dif.button_down.connect(_inizia_cambio)
		_cambia_dif.button_up.connect(_rilascia_cambio)
		add_child(_cambia_dif)
	_blocca = _gioco("Handblock", PulsanteGioco.MANO, PulsanteGioco.ROSSO, func() -> void: ses.comando("pulsante_difesa", [false]))
	_scatto = _gioco("Scatto", PulsanteGioco.FULMINE, PulsanteGioco.SCURO, Callable())
	resized.connect(_disponi_comandi)
	_disponi_comandi()
	_scatto.button_down.connect(func() -> void:
		_scatto_giu = true
		ses.comando("tieni", [true]))
	_scatto.button_up.connect(func() -> void:
		_scatto_giu = false
		ses.comando("tieni", [false]))
	_eroi = PulsantiEroi.new(ses)
	ancora(_eroi, 0.0, 0.5, 10 + int(sicuri["left"]), -96, 54, 192)
	_eroi.combo_mancata.connect(func() -> void: combo_mancata.emit())
	add_child(_eroi)
	_salta = TemaPixel.pulsante("Salta")
	# in basso a destra: in alto copriva la fascia del replay e i nomi della scena laterale; in basso a destra non c'e' scritto nulla
	# (la barra del tempo della scena sta al centro, i tasti d'azione nelle scene sono nascosti)
	ancora(_salta, 1.0, 1.0, -(Layout.dal_bordo("right", Layout.DISTANZA_TASTI) + 140), -(Layout.dal_bordo("bottom", Layout.MARGINE) + 28 + 6), 140, 28)
	_salta.pressed.connect(_salta_scena)
	add_child(_salta)
	_hint = TemaPixel.etichetta("", 24)
	ancora(_hint, 0.5, 0.0, -140, 36, 280, 28)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color.BLACK, Color.WHITE, 2, Vector2(10, 2)))
	add_child(_hint)
	_stall = TemaPixel.etichetta("", 17, Color.WHITE, true)   # PWA: #stall, il conto del marcatore
	_stall.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_stall.uppercase = true
	_stall.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stall.position = Vector2(8 + int(sicuri["left"]), 34)
	_stall.visible = false
	add_child(_stall)


## Ancora un controllo a un punto dello schermo (ax, ay in 0..1) con una distanza (ox, oy) e una misura (w, h) in pixel logici.
static func ancora(c: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ox + w
	c.offset_bottom = oy + h


## Il pulsante di pausa usa il carattere dei numeri della barra nera.
func _barra_alta(b: Button, colore: Color) -> void:
	b.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	b.add_theme_font_size_override("font_size", 11)
	for stato in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color.BLACK if stato != "pressed" else Color("#333333"), colore, 2, Vector2(2, 0)))
	for stato in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(stato, colore)


## PWA: #ctrl .btn. Bordo bianco e ombra sotto a destra; «Simula meta» ha il fondo azzurro.
func _ombra(b: Button, fondo: Color) -> void:
	b.add_theme_font_size_override("font_size", 18)
	for stato in ["normal", "hover", "pressed"]:
		var q: StyleBoxFlat = TemaPixel.riquadro(fondo.lightened(0.15) if stato == "pressed" else fondo, Color.WHITE, 2, Vector2(10, 3))
		q.shadow_color = Color(0, 0, 0, 0.45)
		q.shadow_offset = Vector2(3, 3)
		q.shadow_size = 1
		b.add_theme_stylebox_override(stato, q)


## PWA: .bi. L'icona a tratti di un pulsante, disegnata dallo stesso percorso del web (griglia 16x16).
static func icona(percorso: String, piena: bool = false) -> Texture2D:
	var stile: String = "fill='white' stroke='none'" if piena else "fill='none' stroke='white' stroke-width='2' stroke-linecap='square' stroke-linejoin='miter'"
	var img: Image = Image.new()
	if img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='15' height='15' viewBox='0 0 16 16'><path d='%s' %s/></svg>" % [percorso, stile], 3.0) != OK:
		return null
	return ImageTexture.create_from_image(img)


func _bottone(testo: String, azione: Callable, percorso: String = "", piena: bool = false) -> Button:
	var b: Button = TemaPixel.pulsante(testo)
	if percorso != "":
		b.icon = icona(percorso, piena)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 15)
		b.add_theme_constant_override("h_separation", 6)
	b.pressed.connect(azione)
	_ctrl.add_child(b)
	return b


func _disponi_comandi() -> void:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	var tb: float = PulsanteGioco.lato(size.y, int(imp.ottieni("pulsanti")) if imp != null else 2)
	var posti: Dictionary = imp.ottieni("posizioni") if imp != null else {}
	var centri: Dictionary = PulsanteGioco.comandi(size, tb, posti, Layout.sicuri())
	var pulsanti: Dictionary = {"sprint": _scatto, "throw": _blocca, "hammer": _tuffo}
	for chiave in pulsanti:
		var b: PulsanteGioco = pulsanti[chiave]
		b.pivot_offset = Vector2.ONE * tb / 2
		b.size = Vector2.ONE * tb
		b.position = centri[chiave] - b.pivot_offset
	if _leva != null:
		var aree: Array[Rect2] = [centri["leva"], centri["cambio"]]
		_leva.position = aree[0].position
		_leva.size = aree[0].size
		_cambia_dif.position = aree[1].position
		_cambia_dif.size = aree[1].size
		_cambia_dif.add_theme_constant_override("icon_max_width", roundi(26 * aree[1].size.x / 56))
		ancora(_energia, 0, 0, -12 if _tuffo.position.x >= 12 else tb + 5, 0, 7, tb)
		ancora(_riserva, 0, 1, 1, 1 - tb, 5, tb - 2)
		ancora(_nome_anticipo, 0.0, 0.0, tb / 2 - 38, -24, 76, 19)


func _gioco(nome: String, disegno: String, fondo: Color, azione: Callable) -> PulsanteGioco:
	var b: PulsanteGioco = PulsanteGioco.new(nome, disegno, fondo)
	if azione.is_valid():
		b.button_down.connect(azione)
	add_child(b)
	return b


## Giallo e, per i pulsanti di difesa, il battito di «e' il momento» (PWA: tpulse .3s steps(2)).
func _pronto(b: PulsanteGioco, si: bool) -> void:
	b.stato(si)
	var grande: bool = si and not Animazioni.ridotto() and (Time.get_ticks_msec() / 300) % 2 == 1
	b.scale = Vector2(1.12, 1.12) if grande else Vector2.ONE


## Cambia lo stile di un pulsante solo se e' diverso da quello che ha gia'.
func _stile(b: Button, tipo: String) -> void:
	if _stili.get(b) != tipo:
		_stili[b] = tipo
		TemaPixel.stile_pulsante(b, tipo)
		if b == _marcatura:   # resta come gli altri pulsanti in basso: giallo con l'anticipo
			_ombra(b, TemaPixel.ACCENT if tipo == "acceso" else Color.BLACK)


func _testo(b: Button, t: String) -> void:
	if b.text != t:
		b.text = t


func _salta_scena() -> void:
	if ses.replay.on != null:
		ses.comando("salta_replay")
	else:
		ses.comando("stacco_salta")


## True se la posizione (in pixel logici della finestra) cade su un pulsante visibile: i gesti sul campo la ignorano.
func copre(pos: Vector2) -> bool:
	if _cambia_dif != null and _cambia_dif.visible and _cambia_dif.get_global_rect().has_point(pos):
		return true
	for c in [_pausa, _schemi, _cambi, _sim_meta, _timeout, _marcatura, _salta_dif, _tuffo, _blocca, _scatto, _salta]:
		var b: Control = c
		if b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	return _eroi.copre(pos)


## Il dito sul pulsante «cambia difensore» si dimentica (pausa, uscita dall'app): il rilascio non arriverebbe mai e, riprendendo,
## il tempo trascorso varrebbe come una pressione lunga e un nuovo tocco sul pulsante verrebbe ignorato.
func azzera_dita() -> void:
	_dito_cambio = -1
	_pressione_dif = -1


func _inizia_cambio() -> void:
	_pressione_dif = Time.get_ticks_msec()
	_bersaglio = ses.sim.t[0].find(ses.sim.ia_def.prossimo_difensore())


func tocco_cambio(evento: InputEventScreenTouch) -> bool:
	if _cambia_dif == null:
		return false
	if evento.index == _dito_cambio and (evento.canceled or not evento.pressed):
		_dito_cambio = -1
		if not evento.canceled and _cambia_dif.get_global_rect().has_point(evento.position):
			_rilascia_cambio()
		_pressione_dif = -1
		return true
	if evento.pressed and _dito_cambio < 0 and _cambia_dif.is_visible_in_tree() and _cambia_dif.get_global_rect().has_point(evento.position):
		_dito_cambio = evento.index
		_inizia_cambio()
		return true
	return false


func _rilascia_cambio() -> void:
	if _pressione_dif >= 0 and _cambia_dif.visible:
		var lungo := Time.get_ticks_msec() - _pressione_dif >= 400 and ses.sim.g.flight == null
		_pressione_dif = -1
		ses.comando("cambia_difensore", [lungo, _bersaglio])


func centro_leva(pos: Vector2) -> Variant:
	if _leva == null or not _leva.is_visible_in_tree():
		return null
	var centro: Vector2 = _leva.get_global_rect().get_center()
	return centro if pos.distance_to(centro) <= _leva.size.x * 0.5 else null


## Riceve anche il secondo dito mentre il primo guida il difensore.
func su_scatto(pos: Vector2) -> bool:
	return _scatto.is_visible_in_tree() and _scatto.get_global_rect().has_point(pos)


func tocco_anticipo(pos: Vector2) -> bool:
	if not ses.sim.g.opt.get("difesa_torneo", false) or not _tuffo.is_visible_in_tree() or not _tuffo.get_global_rect().has_point(pos):
		return false
	var g: StatoPartita = ses.sim.g
	if g.dive_win == null and g.ctrl != null and g.ctrl.st < IaDifesa.ANTICIPO_COSTO and not ses.sim.ia_def.recupero_anticipo():
		ses.sim.ganci.emetti("toast", ["Energia insufficiente", 0])
		return true
	if not ses.sim.ia_def.anticipo_pronto() and not ses.sim.ia_def.recupero_anticipo() and ses.sim.g.cdir == null:
		ses.sim.ganci.emetti("toast", ["Indica la direzione con il joystick", 0])
		return true
	ses.comando("pulsante_difesa", [true])
	return true


## PWA: updateHUD(dt), la parte dei pulsanti e dei messaggi.
func _inizia_simulazione() -> void:
	if simulando or ses.sim.g.opt.get("ultimate_team", false) or ses.sim.g.mode != "ready" or ses.sim.g.paused == true:
		return
	if ses.registrazione != null:
		ses.comando("simula_meta")
		return
	simulando = true
	_ctrl.hide()
	_pausa.hide()
	_attesa_meta = TemaPixel.etichetta("Simulazione in corso…", 20, Color.WHITE)
	_attesa_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_attesa_meta.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_attesa_meta.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_attesa_meta.position.y = Layout.dal_bordo("top", 48)
	_attesa_meta.add_theme_constant_override("outline_size", 6)
	add_child(_attesa_meta)


func avanza_simulazione() -> void:
	var fino: int = Time.get_ticks_usec() + (4000 if Engine.max_fps > 60 else 8000)
	while true:
		if not ses.comando("simula_meta", [4]) or ses.comandi.passi_simulazione == 0:
			simulando = false
			_attesa_meta.queue_free()
			aggiorna()
			return
		if Time.get_ticks_usec() >= fino:
			_attesa_meta.text = Traduttore.tr_testo("Simulazione in corso…") + " " + str(int((24000 - ses.comandi.passi_simulazione) / 60.0)) + " s"
			return


func aggiorna() -> void:
	var s: MatchSim = ses.sim
	var g: StatoPartita = s.g
	var cmd: ComandiGiocatore = ses.comandi
	var gioco: bool = g.mode == "play" or g.mode == "banner" or g.mode == "ready"
	var chiuso: bool = g.scheme_open or g.paused == true
	var visibile: bool = gioco and not g.scheme_open
	_pausa.visible = visibile and not chiuso and g.mode in ["ready", "play"] and ses.replay.on == null and g.in_match and not Js.vero(g.primi)
	var in_scena: bool = g.mode == "cine" or ses.replay.on != null
	_salta.visible = in_scena and g.primi != "catchDive"
	if in_scena:
		_testo(_salta, "Salta il replay" if ses.replay.on != null else "Salta")
	var ready_ok: bool = g.mode == "ready" and g.drill == null and not Js.vero(g.primi)
	_ctrl.visible = visibile
	_schemi.visible = g.mode == "ready" and g.drill == null and (not Js.vero(g.primi) or g.primi == "schemi")
	_cambi.visible = ready_ok
	_sim_meta.visible = ready_ok and not g.opt.get("ultimate_team", false)
	var difesa: bool = cmd.in_defense()
	var man: bool = s.defman()
	var hb_pronto: bool = difesa and s.lanci.hb_window() != null and g.hb_att == null
	var tuffo_pronto: bool = difesa and g.dive_win != null and not g.dive_win["done"]
	_timeout.visible = visibile and (not Js.vero(g.primi) or g.primi == "next") and s.tmo.can_timeout(0) and not chiuso and not g.auto and g.freeze <= 0.0 and g.zoom_hold != true
	_salta_dif.visible = visibile and cmd.can_skip_def()
	_marcatura.visible = visibile and difesa and not g.opt.get("difesa_torneo", false)
	_testo(_marcatura, "Marcatura: anticipo" if int(g.dmode[0]) == 1 else "Marcatura: contenimento")
	_stile(_marcatura, "acceso" if int(g.dmode[0]) == 1 else "hud")
	if g.opt.get("difesa_torneo", false):
		_tuffo.visible = visibile and not in_scena and difesa and man and not g.auto and g.skip != true
		var disponibile: bool = _tuffo.visible and not chiuso and s.ia_def.anticipo_pronto()
		var tuffo: bool = tuffo_pronto and g.dive_win.get("anticipo", false)
		tuffo_pronto = tuffo
		if _energia != null:
			_energia.visible = g.ctrl != null
			if g.ctrl != null:
				_riserva.offset_top = -1.0 - roundf((_energia.size.y - 2.0) * clampf(g.ctrl.st / 100.0, 0.0, 1.0))
				_riserva.color = SegniGiocatore.colore_barra(g.ctrl.st)
		var manuale: bool = g.opt.get("guida_anticipo", false)
		if manuale != _guida_manuale:
			_guida_manuale = manuale
			_guida_anticipo = null
		if (_guida_manuale or (_suggerimenti_anticipo and not PrimiPassi.spento)) and _guida_anticipo == null and not GuidaAnticipo.completata(PrimiPassi.consigli):
			_guida_anticipo = GuidaAnticipo.new(PrimiPassi.consigli)
			_inizio_guida = -1
		if _guida_anticipo != null and _guida_anticipo.visti < GuidaAnticipo.ID.size() and GuidaAnticipo.completata(PrimiPassi.consigli):
			_guida_anticipo = null
		if _guida_anticipo != null and (_guida_manuale or not PrimiPassi.spento):
			if _inizio_guida < 0 and _tuffo.visible and not chiuso and g.walk == null and g.freeze <= 0.0:
				_inizio_guida = Time.get_ticks_msec()
			var prima: int = _guida_anticipo.visti
			tuffo_pronto = _guida_anticipo.mostra(disponibile and s.ia_def.occasione_anticipo(), Time.get_ticks_msec()) or tuffo
			if _guida_anticipo.visti > prima:
				PrimiPassi.consigli.append(GuidaAnticipo.ID[prima])
				PrimiPassi.salva()
			if _guida_anticipo.finita():
				_guida_anticipo = null
		_tuffo.self_modulate = Color.WHITE if disponibile or tuffo else Color("#999999")
		if _nome_anticipo != null:
			_nome_anticipo.visible = tuffo_pronto
			var testo: String = "TUFFO" if tuffo else "ORA"
			if _nome_anticipo.text != testo:
				_nome_anticipo.text = testo
		if _leva != null:
			_leva.visible = _tuffo.visible and not chiuso and g.walk == null and g.freeze <= 0.0
			_cambia_dif.visible = _leva.visible and not s.ia_def.recupero_anticipo()
			if not _cambia_dif.visible:
				_dito_cambio = -1
				_pressione_dif = -1
			elif _pressione_dif >= 0 and g.flight == null and Time.get_ticks_msec() - _pressione_dif >= 400:
				_rilascia_cambio()
			_leva.aggiorna(s.ia_def.direzione_anticipo())
	else:
		_tuffo.visible = visibile and difesa and (man or tuffo_pronto)
	_blocca.visible = visibile and difesa and man
	_pronto(_tuffo, tuffo_pronto)
	_pronto(_blocca, hb_pronto)
	var spr: bool = g.mode == "play" and g.flight != null and Js.vero(g.flight.get("sparo")) and g.sprint != null and g.pull == null   # scatto: solo sui lanci lunghi
	_scatto.visible = visibile and spr
	if spr:
		var energia: float = g.sprint["p"].st
		_scatto.stato(g.hold and energia > 3.0)
		_scatto.anello(energia / 100.0, SegniGiocatore.colore_barra(energia))
	elif _scatto_giu:
		_scatto_giu = false
	_eroi.aggiorna()
	if _eroi.visible and not g.draft_eroi.is_empty():
		_eroi.vertical = false
		if _eroi.get_theme_constant("separation") != 5:
			_eroi.add_theme_constant_override("separation", 5)
		var n := maxi(1, g.hk[0].size())
		var lato := minf(52, _tuffo.size.y)
		var larg := n * lato + (n - 1) * 5
		var sx := _ctrl.position.x + _ctrl.get_combined_minimum_size().x + 6 if _ctrl.visible else 6.0
		var dx := minf(_tuffo.position.x, _blocca.position.x) - 6 if _tuffo.visible else size.x - 12
		var x := clampf((size.x - larg) / 2, sx, maxf(sx, dx - larg))
		var y: float = size.y - Layout.sicuri()["bottom"] - lato - 10
		if dx - sx < larg:
			x = (size.x - larg) / 2
			y -= lato + 6
		for b in _eroi._bottoni:
			b.custom_minimum_size = Vector2(lato, lato)
		ancora(_eroi, 0, 0, x, y, larg, lato)
	# messaggi di stato: solo il conto alla rovescia e il disco da raccogliere
	var hint: String = ""
	if g.mode == "ready" and int(g.pull_team) == 1 and not g.scheme_open:
		hint = "Pull avversario tra %d" % maxi(1, ceili(g.ready_t))
	if g.mode == "play" and g.holder != null and g.flight == null and g.walk != null and not Js.vero(g.walk.get("line")):
		hint = "Si raccoglie il disco"
	if hint == "" and _guida_anticipo != null and _inizio_guida >= 0 and _tuffo.visible and not chiuso and (_guida_manuale or not PrimiPassi.spento):
		var trascorso := Time.get_ticks_msec() - _inizio_guida
		if g.dive_win != null:
			hint = "Premi TUFFO sul verde"
		elif trascorso < 3000:
			hint = "Punta e premi Anticipa"
		elif trascorso < 5500:
			hint = "Scatto: −15 energia"
		elif trascorso < 8200:
			hint = "Cerchio? Tuffo sul verde"
	_hint.visible = visibile and hint != ""
	_hint.text = hint
	var h: GiocatoreSim = g.holder
	var conto: int = 0
	if g.mode == "play" and h != null and g.flight == null and g.marker != null and Vector2(g.marker.x - h.x, g.marker.y - h.y).length() < 3.8:
		conto = mini(10, floori(g.stall_t) + 1)
	_stall.visible = visibile and conto > 0
	if _stall.visible:
		var caldo: bool = conto >= 7
		if _stili.get("conto") != conto:
			_stili["conto"] = conto
			_stall.text = ("! " if caldo else "") + "STALL %d/10" % conto
		if _stili.get(_stall) != caldo:
			_stili[_stall] = caldo
			_stall.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#861c27") if caldo else Color.BLACK, Color.WHITE, 2, Vector2(9, 5)))


## Una finestra continua conta una volta. Brevi interruzioni dello stick
## non consumano un altro consiglio. L'ultimo resta fino a fine occasione.
class GuidaAnticipo:
	extends RefCounted

	const ID: Array = ["anticipo_1", "anticipo_2", "anticipo_3"]
	var visti: int = 0
	var _visibile: bool = false
	var _ultima_ms: int = -1000

	static func completata(consigli: Array) -> bool:
		return consigli.has(ID.back())

	static func ripeti(consigli: Array) -> void:
		for id in ID:
			consigli.erase(id)

	static func salta(consigli: Array) -> void:
		for id in ID:
			if not consigli.has(id):
				consigli.append(id)

	func _init(consigli: Array) -> void:
		while visti < ID.size() and consigli.has(ID[visti]):
			visti += 1

	func finita() -> bool:
		return visti >= ID.size() and not _visibile

	func mostra(occasione: bool, ora_ms: int) -> bool:
		if not occasione or finita():
			_visibile = false
			return false
		if not _visibile and ora_ms - _ultima_ms >= 1000:
			visti += 1
		_ultima_ms = ora_ms
		_visibile = true
		return true


class LevaDifesa:
	extends Control

	var _direzione: Vector2 = Vector2.ZERO

	func aggiorna(direzione: Vector2) -> void:
		if _direzione != direzione:
			_direzione = direzione
			queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0, size / 84.0)
		var centro := Vector2(42, 42)
		draw_circle(centro, 40.0, Color("#0d294bad"))
		draw_arc(centro, 39.0, 0, TAU, 48, Color("#85e5ff"), 2.0)
		for verso in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var punta: Vector2 = centro + verso * 34.0
			var lato: Vector2 = verso.orthogonal() * 5.0
			var piede: Vector2 = punta - verso * 6.0
			draw_colored_polygon(PackedVector2Array([punta, piede + lato, piede - lato]), Color.WHITE)
		var pomello: Vector2 = centro + _direzione.limit_length() * 21.0
		draw_circle(pomello, 16.0, Color.WHITE)
		draw_circle(pomello, 13.0, Color("#18b7ec"))
