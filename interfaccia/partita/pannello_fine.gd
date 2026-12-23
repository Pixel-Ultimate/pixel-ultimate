class_name PannelloFine
extends RefCounted
## La finestra di fine partita: tabellone con stemmi e punteggio, migliore in campo, messaggio della modalita', conti, confronto a barre, dettagli a richiesta, crescita e infortuni.
## PWA: showOver, overBest e overMoreHTML (20-ui/08-schemi-fine-partita.js), moneyHTML (30-carriera/26-economia-partita.js), #over e 15-gerarchia.css.

const VENUE_TXT: Dictionary = {"H": "In casa", "A": "In trasferta", "N": "Campo neutro"}
const BLU: Color = Color("#8db5ff")
const ROSSO: Color = Color("#ff9a9a")


static func costruisci(p: PannelliPartita) -> void:
	var g: StatoPartita = p.ses.sim.g
	var vinto: bool = g.score[0] > g.score[1]
	var fin: Dictionary = g.finish if g.finish is Dictionary else {}
	var titolo: String = "Vittoria!" if vinto else ("Sconfitta a tavolino" if g.forfeit == true else "Sconfitta")
	if fin.get("title") is Dictionary:
		titolo = str(fin["title"]["text"])
	if fin.get("mny") is Dictionary and CarrieraApp.attiva():
		_carriera(p, g, fin, titolo)
		return
	var largo: float = minf(520.0, p.get_viewport_rect().size.x - 28.0)
	var col: VBoxContainer = p._apri("", "", largo)
	var t: Label = TemaPixel.titolo_in_cima(titolo, 20)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var mio: String = str(g.my_name) if Js.vero(g.my_name) else Traduttore.tr_testo("Blu")
	var loro: String = str(g.opp_name) if Js.vero(g.opp_name) else Traduttore.tr_testo("Rossi")
	col.add_child(_tabellone(mio, loro, int(g.score[0]), int(g.score[1])))
	var cont: Button = TemaPixel.pulsante("Continua", "go")
	cont.pressed.connect(p.esci_dalla_partita.emit)
	col.add_child(cont)
	var migliori: Array = _migliori(p.ses.sim)
	if not migliori.is_empty():
		col.add_child(_migliore(migliori[0]))
	if str(fin.get("msg", "")) != "":
		col.add_child(_testo(str(fin["msg"]), 19, Color.WHITE))
	_crescita(col, fin)
	if not g.st.is_empty():
		col.add_child(_statistiche(g, mio, loro))
	_dettagli(p, col, g, migliori)
	if fin.get("hurt") is Array and not (fin["hurt"] as Array).is_empty():
		col.add_child(_testo(_infortuni(fin["hurt"]), 18, TemaPixel.BAD))



## Le tre pagine condividono il punteggio e il comando di uscita.
static func _carriera(p: PannelliPartita, g: StatoPartita, fin: Dictionary, titolo: String) -> void:
	var col := p._apri("", "", 680)
	col.add_theme_constant_override("separation", 5)
	var testa := HBoxContainer.new()
	col.add_child(testa)
	var esito := TemaPixel.titolo_in_cima(titolo, 16)
	esito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	esito.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(esito)
	var avanti := TemaPixel.pulsante("Continua", "go")
	avanti.pressed.connect(func() -> void:
		p._chiudi()
		p.esci_dalla_partita.emit())
	testa.add_child(avanti)
	col.add_child(_tabellone(g.my_name, g.opp_name, int(g.score[0]), int(g.score[1])))
	var barra := HBoxContainer.new()
	col.add_child(barra)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = maxf(100, p.get_viewport_rect().size.y - 174)
	col.add_child(sc)
	var pagine: Array[VBoxContainer] = []
	var gruppo := ButtonGroup.new()
	for voce in ["Risultato", "Statistiche", "Giocatori"]:
		var scheda := VBoxContainer.new()
		scheda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scheda.visible = pagine.is_empty()
		sc.add_child(scheda)
		var b := TemaPixel.pulsante(voce, "sec")
		b.name = "fine_tab%d" % pagine.size()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = gruppo
		b.toggled.connect(func(attiva: bool) -> void:
			TemaPixel.stile_pulsante(b, "acceso" if attiva else "sec")
			b.add_theme_font_size_override("font_size", 17)
			scheda.visible = attiva
			sc.scroll_vertical = 0)
		b.add_theme_font_size_override("font_size", 17)
		b.button_pressed = scheda.visible
		barra.add_child(b)
		pagine.append(scheda)
	var migliori := _migliori(p.ses.sim, true)
	if not migliori.is_empty():
		pagine[0].add_child(_migliore(migliori[0]))
	if str(fin.get("msg", "")) != "":
		pagine[0].add_child(_testo(fin["msg"], 18, TemaPixel.INK))
	if str(fin.get("dyn", "")) != "":   # la Dinamica ha cambiato livello (Forza.dyn_aggiorna)
		pagine[0].add_child(_testo(str(fin["dyn"]), 18, TemaPixel.INK))
	pagine[0].add_child(conti(fin["mny"]))
	if not g.st.is_empty():
		pagine[1].add_child(_statistiche(g, g.my_name, g.opp_name, true))
	_dettagli(p, pagine[1], g, migliori, pagine[2])
	_crescita(pagine[2], fin)
	if fin.get("hurt") is Array and not fin["hurt"].is_empty():
		pagine[2].add_child(_testo(_infortuni(fin["hurt"]), 18, TemaPixel.BAD))


## «Infortuni: Rossi (2 partite di stop), Bianchi (1 partita di stop).» Ogni nome si traduce da solo: in una frase sola il secondo resterebbe in italiano.
static func _infortuni(feriti: Array) -> String:
	return "Infortuni: " + ", ".join(feriti.map(func(h: Dictionary) -> String:
		return Traduttore.tr_testo("%s (%d %s di stop)" % [h["name"], h["inj"], "partite" if h["inj"] > 1 else "partita"]))) + "."


static func _testo(testo: String, misura: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, misura, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _nome(testo: String, misura: int, colore: Color, a_destra: bool = false) -> Label:
	var l: Label = TemaPixel.etichetta(testo, misura, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if a_destra:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


## .osb: stemma e nome, i due numeri grandi (giallo per chi ha vinto), nome e stemma.
static func _tabellone(mio: String, loro: String, a: int, b: int) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#273852"), Color("#3f5a7f"), 2, Vector2(10, 8)))
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	box.add_child(r)
	var numero: Callable = func(n: int, vincente: bool) -> Label:
		var l: Label = TemaPixel.etichetta(str(n), 22, TemaPixel.ACCENT if vincente else Color("#dde6f1"), true)
		l.add_theme_color_override("font_shadow_color", Color.BLACK)
		l.add_theme_constant_override("shadow_offset_x", 3)
		l.add_theme_constant_override("shadow_offset_y", 3)
		return l
	r.add_child(StemmaClub.new(mio, 34))
	r.add_child(_nome(mio, 21, Color.WHITE))
	r.add_child(numero.call(a, a > b))
	r.add_child(TemaPixel.etichetta("–", 22, TemaPixel.LINE))
	r.add_child(numero.call(b, b > a))
	r.add_child(_nome(loro, 21, Color.WHITE, true))
	r.add_child(StemmaClub.new(loro, 34))
	return box


## PWA: overBest. I migliori della tua squadra: mete, assist e difese contano di piu', poi i lanci riusciti.
static func _migliori(s: MatchSim, tutti: bool = false) -> Array:
	var lista: Array = []
	for q in s.sq:
		var m: Dictionary = q.m
		if m.is_empty() or not Js.vero(m.get("pts")):
			continue
		var lanci: float = 0.0
		var riusciti: float = 0.0
		for k in ["lan", "spa", "buc"]:
			var v: Array = m.get(k, [0, 0])
			lanci += float(v[0]) + float(v[1])
			riusciti += float(v[0])
		var mete: int = int(m.get("g", 0))
		var assist: int = int(m.get("a", 0))
		var difese: int = int(m.get("dif", 0))
		var voto: float = mete * 3.0 + assist * 3.0 + difese * 3.0 + riusciti * 0.3 + (float(q.xp_last) if q.xp_last != null else 0.0) * 0.1
		lista.append({"nome": q.label if q.label != "" else q.name, "voto": voto, "g": mete, "a": assist, "b": difese, "c": "%d%%" % int(Js.arrotonda(riusciti / lanci * 100.0)) if lanci > 0.0 else "–"})
	lista = Js.ordina_stabile(lista, func(a: Dictionary, b: Dictionary) -> float: return b["voto"] - a["voto"])
	return lista if tutti else lista.slice(0, 3)


static func _migliore(x: Dictionary) -> HFlowContainer:
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 5)
	r.add_child(TemaPixel.etichetta("★ Migliore in campo:", 19, Color("#dde6f1")))
	var chi: Label = TemaPixel.etichetta(str(x["nome"]), 19, TemaPixel.ACCENT)
	chi.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # un cognome non si traduce
	r.add_child(chi)
	var cose: Array = []
	if x["g"] > 0:
		cose.append("%d %s" % [x["g"], "mete" if x["g"] > 1 else "meta"])
	if x["a"] > 0:
		cose.append("%d assist" % x["a"])
	if x["b"] > 0:
		cose.append("%d %s" % [x["b"], "difese" if x["b"] > 1 else "difesa"])
	if not cose.is_empty():
		r.add_child(TemaPixel.etichetta("· " + ", ".join(cose.map(func(c: String) -> String: return Traduttore.tr_testo(c))), 19, Color("#dde6f1")))
	return r


static func _riga_conto(nome: String, importo: int, totale: bool = false) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	var n: Label = _testo(nome, 19, Color("#dde6f1"))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(n)
	var colore: Color = Color.WHITE
	if totale:
		colore = TemaPixel.BAD if importo < 0 else TemaPixel.ACCENT
	r.add_child(TemaPixel.etichetta("%+d" % importo, 19, colore))
	return r


## PWA: moneyHTML. Il riquadro dei conti della giornata (fine partita e «Simula»).
static func conti(mny: Dictionary) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(1, 1, 1, 0.07), Color.TRANSPARENT, 0, Vector2(10, 6)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	box.add_child(v)
	v.add_child(_testo("Conti della giornata · %s" % VENUE_TXT.get(mny.get("v"), ""), 17, TemaPixel.MUTE))
	for riga in EconomiaPartita.money_rows(CarrieraApp.sv, mny):
		v.add_child(_riga_conto(str(riga[0]), int(riga[1])))
	v.add_child(HSeparator.new())
	v.add_child(_riga_conto("Saldo", int(mny["net"]), true))
	return box


## #oStats: una barra divisa tra le due squadre (blu la tua, rossa l'avversaria) per ogni voce.
static func _statistiche(g: StatoPartita, mio: String, loro: String, compatta: bool = false) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var nomi: HBoxContainer = HBoxContainer.new()
	nomi.add_child(_nome(mio, 17, BLU))
	nomi.add_child(_nome(loro, 17, ROSSO, true))
	v.add_child(nomi)
	var griglia := GridContainer.new()
	griglia.add_theme_constant_override("h_separation", 20)
	griglia.add_theme_constant_override("v_separation", 3)
	v.add_child(griglia)
	if compatta:
		griglia.resized.connect(func() -> void: griglia.columns = 2 if griglia.size.x >= 610 else 1)
	var pct: Callable = func(t: int) -> String: return "%d%%" % int(Js.arrotonda(g.st["cmp"][t] / g.st["thr"][t] * 100.0)) if g.st["thr"][t] != 0 else "–"
	for r in [["Lanci riusciti", pct.call(0), pct.call(1)], ["Turnover causati", str(int(g.st["to"][1])), str(int(g.st["to"][0]))], ["Salti vinti", str(int(g.st["jump"][0])), str(int(g.st["jump"][1]))],
			["Tuffi riusciti", str(int(g.st["dive"][0])), str(int(g.st["dive"][1]))], ["Handblock", str(int(g.st["hb"][0])), str(int(g.st["hb"][1]))], ["Prese mancate", str(int(g.st["drop"][0])), str(int(g.st["drop"][1]))]]:
		var confronto := _confronto(r[0], r[1], r[2])
		confronto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		griglia.add_child(confronto)
	return v


static func _confronto(nome: String, a: String, b: String) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	var numero: Callable = func(testo: String) -> Label:
		var l: Label = TemaPixel.etichetta(testo, 19, Color.WHITE)
		l.custom_minimum_size = Vector2(48, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return l
	var mezzo: VBoxContainer = VBoxContainer.new()
	mezzo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mezzo.add_theme_constant_override("separation", 1)
	var n: Label = _testo(nome, 18, Color("#dde6f1"))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mezzo.add_child(n)
	var x: float = float(a)   # "62%" -> 62, "–" -> 0
	var y: float = float(b)
	var barra: PanelContainer = PanelContainer.new()
	barra.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#d94a50"), Color.BLACK, 2, Vector2(2, 2)))
	var dentro: Control = Control.new()
	dentro.custom_minimum_size = Vector2(0, 6)
	var blu: ColorRect = ColorRect.new()
	blu.color = Color("#3a82ff")
	blu.anchor_right = x / (x + y) if x + y > 0.0 else 0.5
	blu.anchor_bottom = 1.0
	dentro.add_child(blu)
	barra.add_child(dentro)
	mezzo.add_child(barra)
	r.add_child(numero.call(a))
	r.add_child(mezzo)
	r.add_child(numero.call(b))
	return r


## PWA: «Dettagli della partita» (overMoreHTML): attacco, difesa, schemi e migliori, che si aprono a richiesta.
static func _dettagli(p: PannelliPartita, col: VBoxContainer, g: StatoPartita, migliori: Array, giocatori: VBoxContainer = null) -> void:
	var apri: Button = Button.new()
	apri.text = "▸ Dettagli della partita"
	apri.flat = true
	apri.focus_mode = Control.FOCUS_NONE
	apri.alignment = HORIZONTAL_ALIGNMENT_LEFT
	apri.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	apri.add_theme_font_size_override("font_size", 19)
	apri.add_theme_color_override("font_color", TemaPixel.INTESTAZIONE)
	col.add_child(apri)
	var box: VBoxContainer = VBoxContainer.new()
	apri.visible = giocatori == null
	box.visible = giocatori != null
	col.add_child(box)
	apri.pressed.connect(func() -> void:
		box.visible = not box.visible
		apri.text = ("▾ " if box.visible else "▸ ") + "Dettagli della partita"
		var scorri: ScrollContainer = col.get_parent() as ScrollContainer
		p._limita_altezza.call_deferred(scorri, col))
	var attacco: Array = g.pt_log.filter(func(x: Dictionary) -> bool: return int(x["rec"]) == 0)
	var difesa: Array = g.pt_log.filter(func(x: Dictionary) -> bool: return int(x["rec"]) == 1)
	var tenute: int = attacco.filter(func(x: Dictionary) -> bool: return int(x["by"]) == 0).size()
	var rotture: int = difesa.filter(func(x: Dictionary) -> bool: return int(x["by"]) == 0).size()
	var quota: Callable = func(a: int, b: int) -> String: return " (%d%%)" % int(Js.arrotonda(float(a) / float(b) * 100.0)) if b > 0 else ""
	box.add_child(_testo("In attacco (ricevi il pull): %d %s su %d%s" % [tenute, "meta" if tenute == 1 else "mete", attacco.size(), quota.call(tenute, attacco.size())], 18, TemaPixel.INK))
	box.add_child(_testo("In difesa (tiri il pull): %d break su %d%s" % [rotture, difesa.size(), quota.call(rotture, difesa.size())], 18, TemaPixel.INK))
	for s in [[g.sch_r, Tattica.ATT_NAME, "Schemi d’attacco (mete su possessi)"], [g.def_r, Tattica.DEF_NAME, "Difese (mete subite su possessi avversari)"]]:
		var usati: Array = (s[0] as Dictionary).keys().filter(func(k: Variant) -> bool: return Js.vero(s[0][k][0]))
		if not usati.is_empty():
			box.add_child(_testo("%s: %s" % [Traduttore.tr_testo(s[2]), " · ".join(usati.map(func(k: Variant) -> String: return "%s %d/%d" % [Traduttore.tr_testo(str(s[1].get(k, k))), int(s[0][k][1]), int(s[0][k][0])]))], 18, TemaPixel.INK))
	if migliori.is_empty():
		return
	var tab: GridContainer = GridContainer.new()
	tab.columns = 5
	tab.add_theme_constant_override("h_separation", 12)
	for h in [("Giocatori" if giocatori != null else "Migliori"), "Mete", "Assist", "Difese", "Lanci"]:
		tab.add_child(TemaPixel.etichetta(h, 16, Color("#dde6f1")))
	tab.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in migliori.size():
		var x: Dictionary = migliori[i]
		for v in [("★ " if i == 0 else "") + str(x["nome"]), str(x["g"]), str(x["a"]), str(x["b"]), str(x["c"])]:
			var cella: Label = TemaPixel.etichetta(v, 18, TemaPixel.ACCENT if i == 0 and giocatori != null else TemaPixel.INK)
			cella.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			tab.add_child(cella)
	(giocatori if giocatori != null else box).add_child(tab)


static func _crescita(col: VBoxContainer, fin: Dictionary) -> void:
	if not (fin.get("grow") is Array) or (fin["grow"] as Array).is_empty():
		return
	col.add_child(_testo("Crescita in partita", 17, TemaPixel.MUTE))
	var per_giocatore: Dictionary = {}
	for c in fin["grow"]:
		if not per_giocatore.has(c["name"]):
			per_giocatore[c["name"]] = []
		per_giocatore[c["name"]].append("%s %d→%d" % [Traduttore.tr_testo(Overall.LBL.get(c["k"], c["k"])), int(c["from"]), int(c["to"])])
	for nome in per_giocatore:
		col.add_child(_testo("%s: %s" % [nome, ", ".join(per_giocatore[nome])], 18, Color("#f4f4f4")))
