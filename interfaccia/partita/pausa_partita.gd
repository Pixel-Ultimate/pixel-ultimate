class_name PausaPartita
extends RefCounted
## Il contenuto della pausa su due colonne, come nel web: a sinistra le azioni e il tabellone, a destra le impostazioni che si cambiano al volo.
## La finestra e il suo stato stanno in PannelliPartita. PWA: #pause (08-avvisi-opzioni-pausa-fine.html, 11-pausa.css), pauseBoard, syncToggles.

const NOMI_DIFESA: Array = ["manuale", "saltata"]
const AZZURRO: Color = Color("#8db5ff")
const ROSSO: Color = Color("#ff9a9a")


static func costruisci(pannelli: PannelliPartita, col: VBoxContainer) -> void:
	var due: HBoxContainer = HBoxContainer.new()
	due.add_theme_constant_override("separation", 12)
	col.add_child(due)
	var azioni: VBoxContainer = _colonna(due, 1.1)
	var scelte: VBoxContainer = _colonna(due, 1.0)
	_azioni(pannelli, azioni)
	_tabellone(pannelli.ses.sim.g, azioni)
	_impostazioni(pannelli, scelte)


static func _colonna(dove: HBoxContainer, quota: float) -> VBoxContainer:
	var c: VBoxContainer = VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = quota
	c.add_theme_constant_override("separation", 3)
	dove.add_child(c)
	return c


static func _tasto(dove: VBoxContainer, testo: String, tipo: String, alto: float, dimensione: int, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.custom_minimum_size.y = alto
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", dimensione)
	b.pressed.connect(azione)
	dove.add_child(b)
	return b


static func _azioni(pannelli: PannelliPartita, dove: VBoxContainer) -> void:
	_tasto(dove, "Riprendi", "go", 46, 26, pannelli.riprendi_da_pausa)
	if pannelli.puo_sospendere:   # PWA: paSusp
		_tasto(dove, "Sospendi e continua più tardi", "sec", 38, 19, pannelli.sospendi_da_pausa)
	_tasto(dove, "Abbandona la partita", "pericolo", 38, 19, pannelli.abbandona)


## PWA: pauseBoard(). Stemmi, sigle e punteggio, poi lanci riusciti, turnover causati e prese mancate.
static func _tabellone(g: StatoPartita, dove: VBoxContainer) -> void:
	if g.drill != null:
		return
	var mio: String = str(g.my_name) if Js.vero(g.my_name) else Traduttore.tr_testo("Blu")
	var loro: String = str(g.opp_name) if Js.vero(g.opp_name) else Traduttore.tr_testo("Rossi")
	var riquadro: PanelContainer = PanelContainer.new()
	riquadro.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#2b3d5c"), Color.BLACK, 2, Vector2(10, 4)))
	dove.add_child(riquadro)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	riquadro.add_child(riga)
	var sigla_mia: Label = TemaPixel.etichetta(IdentitaClub.sigla(mio), 20, Color.WHITE)
	var sigla_loro: Label = TemaPixel.etichetta(IdentitaClub.sigla(loro), 20, Color.WHITE)
	for c in [StemmaClub.new(mio, 28), sigla_mia, null, TemaPixel.etichetta(str(int(g.score[0])), 14, Color.WHITE), TemaPixel.etichetta("–", 20, TemaPixel.MUTE),
			TemaPixel.etichetta(str(int(g.score[1])), 14, Color.WHITE), null, sigla_loro, StemmaClub.new(loro, 28)]:
		if c == null:
			var vuoto: Control = Control.new()
			vuoto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			riga.add_child(vuoto)
			continue
		if c is Label:
			(c as Label).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
			if (c as Label).text.is_valid_int():
				(c as Label).add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
		riga.add_child(c)
	var meta: Label = TemaPixel.etichetta("Meta %d · si vince a %d" % [int(g.point_no), int(g.target)] if g.target != 0 else "Meta %d" % int(g.point_no), 15, TemaPixel.MUTE)
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dove.add_child(meta)
	if g.st.is_empty():
		return
	var pct: Callable = func(t: int) -> String: return "%d%%" % int(Js.arrotonda(g.st["cmp"][t] / g.st["thr"][t] * 100.0)) if g.st["thr"][t] != 0 else "–"
	for r in [["Lanci riusciti", pct.call(0), pct.call(1)], ["Turnover causati", str(int(g.st["to"][1])), str(int(g.st["to"][0]))], ["Prese mancate", str(int(g.st["drop"][0])), str(int(g.st["drop"][1]))]]:
		var voce: HBoxContainer = HBoxContainer.new()
		dove.add_child(voce)
		for i in 3:
			var l: Label = TemaPixel.etichetta([r[1], r[0], r[2]][i], 17, [AZZURRO, TemaPixel.INK, ROSSO][i])
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
			if i == 1:
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				l.custom_minimum_size.x = 42
			voce.add_child(l)


## PWA: .paside. Musica, effetti, salti e replay, difesa e guida: un tocco cambia e il quadratino verde dice se e' acceso.
static func _impostazioni(pannelli: PannelliPartita, dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.titolo("Impostazioni", 9))
	var imp: Node = pannelli.get_node_or_null("/root/Impostazioni")
	var g: StatoPartita = pannelli.ses.sim.g
	if imp != null:
		for v in [["musica", "Musica"], ["effetti", "Effetti sonori"], ["stacchi", "Salti, tuffi e replay"]]:
			var chiave: String = v[0]
			var acceso: bool = bool(imp.ottieni(chiave))
			var b: Button = _levetta(dove, "%s: %s" % [v[1], "sì" if acceso else "no"], acceso)
			b.name = "pausa_" + chiave
			b.pressed.connect(func() -> void:
				imp.imposta(chiave, not bool(imp.ottieni(chiave)))
				if chiave == "stacchi":
					g.opt["cine"] = bool(imp.ottieni(chiave))
				pannelli.ridisegna_pausa())
	var modo: int = int(g.opt.get("def", 0))
	var dif: Button = _levetta(dove, "Difesa: %s" % NOMI_DIFESA[1 if modo == 2 else 0], true)
	dif.name = "pausa_difesa"
	dif.disabled = Js.vero(g.primi_manual) or pannelli.ses.comandi.difesa_obbligatoria()
	dif.pressed.connect(func() -> void:
		var nuovo: int = 1 if modo == 2 else 2
		pannelli.ses.comando("difesa_modo", [nuovo])
		if imp != null:
			imp.imposta("difesa", nuovo)
		pannelli.ridisegna_pausa())
	if g.opt.get("difesa_torneo", false):
		var automatico: bool = imp != null and bool(imp.ottieni("suggerimenti")) and not PrimiPassi.spento
		var attivo: bool = automatico or g.opt.get("guida_anticipo", false)
		var ripeti := not attivo or HudPartita.GuidaAnticipo.completata(PrimiPassi.consigli)
		var salta: Button = _tasto(dove, "Ripeti tutorial Anticipa" if ripeti else "Salta tutorial Anticipa", "sec", 36, 18, func() -> void:
			g.opt["guida_anticipo"] = ripeti
			if ripeti:
				HudPartita.GuidaAnticipo.ripeti(PrimiPassi.consigli)
			else:
				HudPartita.GuidaAnticipo.salta(PrimiPassi.consigli)
			PrimiPassi.salva()
			pannelli.ridisegna_pausa())
		salta.name = "pausa_ripeti_anticipo" if ripeti else "pausa_salta_anticipo"
		salta.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var guida: Button = _tasto(dove, "Guida e comandi", "sec", 36, 18, func() -> void: pannelli.guida_chiesta.emit())
	guida.alignment = HORIZONTAL_ALIGNMENT_LEFT
	guida.name = "pausa_guida"


static func _levetta(dove: VBoxContainer, testo: String, acceso: bool) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "sec")
	b.custom_minimum_size.y = 36
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 18)
	var img: Image = Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	img.fill_rect(Rect2i(2, 2, 6, 6), TemaPixel.GOOD if acceso else Color("#456189"))
	b.icon = ImageTexture.create_from_image(img)
	b.add_theme_constant_override("h_separation", 8)
	dove.add_child(b)
	return b
