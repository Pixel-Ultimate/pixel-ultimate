class_name PezziAllenamento
extends RefCounted
## I pezzi grafici della schermata «Allena» (PWA: renderTrain, forecastTxt, trCfHTML; .tch, .tteam2, .ttype, .prow, .tcf, .tres): non toccano lo stato della carriera.

## PWA: TR_INT[...].t.
const INTENSITA: Array[String] = ["metà fatica, crescita ridotta", "l’equilibrio di sempre", "si cresce di più, ma costa molta condizione e aumenta il rischio di infortuni"]


static func testo(s: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(s, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _fisso(s: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(s, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


static func pannello(singoli: bool) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, TemaPixel.ACCENT if singoli else Color.BLACK, 2, Vector2(6, 3)))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	p.add_child(col)
	return p


static func energia(rosa: Array) -> HBoxContainer:
	var somma := 0.0
	for p in rosa:
		somma += float(p.get("cond", 100))
	var media := somma / maxi(1, rosa.size())
	var r := HBoxContainer.new()
	r.name = "energia_squadra"
	var barra := SegniGiocatore.barra(media, 60, 14)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(barra)
	r.add_child(_fisso(Traduttore.tr_testo("Energia media squadra") + "  %d%%" % roundi(media), 16, TemaPixel.INK))
	return r


static func esercizio(nome: String, descrizione: String, icona: String, scelto: bool) -> SchedaScelta:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	var b := SchedaScelta.new(r, "", Vector2(9, 3), 46)
	r.add_child(IconaSezione.new(icona, 26, TemaPixel.ACCENT if scelto else TemaPixel.INTESTAZIONE))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(col)
	col.add_child(testo(nome, 19, TemaPixel.ACCENT if scelto else TemaPixel.INK))
	col.add_child(testo(descrizione, 15, TemaPixel.INTESTAZIONE))
	if scelto:
		for stato in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color("#354e72"), TemaPixel.ACCENT, 2))
	_ignora(r)
	return b


## Una riga dell'elenco dei giocatori (.prow): spunta, nome, ruolo, eta', Overall e potenziale, condizione.
static func giocatore(p: Dictionary, scelto: bool, bloccato: bool, priorita: Callable, squadra: String, automatico: bool, compatta: bool = false) -> SchedaScelta:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 5 if compatta else 10)
	var b: SchedaScelta = SchedaScelta.new(r, "", Vector2(8, 3), 44.0)
	var s: StyleBoxFlat = TemaPixel.riquadro(Color("#425e86") if scelto else TemaPixel.CHIP, TemaPixel.ACCENT if scelto else TemaPixel.BORDO, 3)
	for stato in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(stato, s)
	b.disabled = bloccato
	var spunta: Control = Control.new()
	spunta.custom_minimum_size = Vector2(20, 20)
	spunta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spunta.draw.connect(func() -> void:
		if scelto:
			spunta.draw_rect(Rect2(0, 0, 20, 20), TemaPixel.ACCENT)
			spunta.draw_polyline(PackedVector2Array([Vector2(4, 10), Vector2(8, 14), Vector2(16, 6)]), Color("#1d1700"), 3.0)
		else:
			spunta.draw_rect(Rect2(1, 1, 18, 18), Color(1, 1, 1, 0.5), false, 2.0))
	r.add_child(spunta)
	spunta.visible = not automatico
	r.add_child(Ritratti.controllo(p, 36, squadra))
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.add_theme_constant_override("separation", 0)
	r.add_child(nomi)
	var pot: Array = Progressione.pot_range(p)
	var potenziale: String = str(int(pot[0])) if pot[0] == pot[1] else "%d–%d" % [int(pot[0]), int(pot[1])]
	var intestazione: HBoxContainer = HBoxContainer.new()
	intestazione.add_theme_constant_override("separation", 6)
	nomi.add_child(intestazione)
	var nome: Label = _fisso(Notizie.pname(p), 17 if compatta else 18, TemaPixel.INK)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intestazione.add_child(nome)
	var dati: Label = _fisso("%s · %d anni · OVR %d · pot. %s" % [Overall.POS_NAME[Overall.pos_of(p)], int(p["age"]), Overall.ovr(p), potenziale], 15, Color(1, 1, 1, 0.85))
	dati.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nomi.add_child(dati)
	var energia_attuale := float(p.get("cond", 100))
	r.add_child(_fisso("%d%%" % roundi(energia_attuale), 17, SegniGiocatore.colore_barra(energia_attuale).lightened(0.35)))
	var segno: Array = []
	if int(p.get("inj", 0)) > 0:
		segno = ["Inf. %d" % int(p["inj"]), TemaPixel.BAD]
	elif Js.vero(p.get("tr")):
		segno = ["Fatto", TemaPixel.GOOD]
	if not segno.is_empty():
		(nomi if compatta else r).add_child(_fisso(segno[0], 14, segno[1]))
	if bloccato:
		for pezzo in [spunta, nome, dati]:
			pezzo.modulate.a = 0.55
	_ignora(r)
	var scelta_prioritaria: bool = Js.vero(p.get("pri"))
	var stella: Button = TemaPixel.pulsante("★", "sec")
	stella.name = "priorita"
	stella.flat = true
	stella.custom_minimum_size = Vector2(34, 32)
	stella.add_theme_font_size_override("font_size", 22)
	for stato in ["font_color", "font_hover_color", "font_pressed_color"]:
		stella.add_theme_color_override(stato, TemaPixel.ACCENT if scelta_prioritaria else TemaPixel.MUTE)
	stella.tooltip_text = Traduttore.tr_testo("Togli priorità" if scelta_prioritaria else "Segna come priorità")
	stella.pressed.connect(priorita)
	r.add_child(stella)
	return b


static func _ignora(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignora(c)


## Una scheda per partecipante, prima chi ha guadagnato più punti.
static func progressi(esiti: Array, nota: String, squadra: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var punti := 0
	var migliorati := 0
	for r in esiti:
		punti += int(r["gain"])
		if r["gain"] > 0:
			migliorati += 1
	var riposo: bool = esiti[0].has("rest")
	if not riposo:
		var sintesi := "%s  +%d     ·     %s  %d/%d" % [Traduttore.tr_testo("Punti attributo totali"), punti, Traduttore.tr_testo("Giocatori migliorati"), migliorati, esiti.size()]
		col.add_child(testo(sintesi, 19, TemaPixel.GOOD))
	if nota != "":
		col.add_child(testo(nota, 16, TemaPixel.INTESTAZIONE))
	var griglia := GridContainer.new()
	griglia.add_theme_constant_override("h_separation", 7)
	griglia.add_theme_constant_override("v_separation", 5)
	col.add_child(griglia)
	griglia.resized.connect(func() -> void: griglia.columns = 2 if griglia.size.x >= 650 and esiti.size() > 1 else 1)
	var ordine := esiti.duplicate()
	ordine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gain"] > b["gain"])
	for r in ordine:
		var p: Dictionary = r["p"]
		var pann := PanelContainer.new()
		pann.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#20334d"), TemaPixel.BORDO, 1, Vector2(6, 3)))
		pann.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		griglia.add_child(pann)
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		pann.add_child(riga)
		riga.add_child(Ritratti.controllo(p, 38, squadra))
		var dati := VBoxContainer.new()
		dati.add_theme_constant_override("separation", -2)
		dati.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riga.add_child(dati)
		dati.add_child(testo(Notizie.pname(p), 18, TemaPixel.INK))
		var dettagli: PackedStringArray = []
		for x in r["changes"]:
			dettagli.append("%s %d → %d" % [Traduttore.tr_testo(Overall.LBL[x["k"]]), x["from"], x["to"]])
		if riposo:
			dettagli.append("%s +%d" % [Traduttore.tr_testo("Condizione"), r["rest"]])
			if r.get("heal"):
				dettagli.append(Traduttore.tr_testo("Stop ridotto di una partita"))
		elif r.get("finta"):
			dettagli.append(Traduttore.tr_testo("Foto falsa"))
		elif dettagli.is_empty():
			dettagli.append(Traduttore.tr_testo("Nessun aumento"))
		if r.has("hurt"):
			dettagli.append("%s · %d" % [Traduttore.tr_testo("Infortunio"), r["hurt"]])
		dati.add_child(testo("   ·   ".join(dettagli), 16, TemaPixel.BAD if r.has("hurt") or r.get("finta") else TemaPixel.INTESTAZIONE))
		if r["gain"] > 0:
			riga.add_child(_fisso("+%d" % r["gain"], 22, TemaPixel.GOOD))
	return col
