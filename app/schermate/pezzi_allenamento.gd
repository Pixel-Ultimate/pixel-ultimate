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


## PWA: catLevel(p,c).
static func livello(p: Dictionary, c: Dictionary) -> int:
	var somma: float = 0.0
	for k in c["keys"]:
		somma += float(p["s"][k])
	return int(Js.arrotonda(somma / (c["keys"] as Array).size()))


## PWA: forecastTxt(f,opt).
static func previsione(f: Dictionary, opt: Dictionary) -> String:
	if int(f["n"]) == 0:
		return "nessuno disponibile"
	if opt["id"] == "rec":
		return "Condizione già al massimo" if float(f["cond"]) == 0.0 else "+%d condizione" % int(Js.arrotonda(f["cond"]))
	var punti: float = float(f["pts"])
	var quanti: String = ("%.1f" % punti).replace(".", ",") if punti < 9.95 else str(int(Js.arrotonda(punti)))
	var s: String = "+%s punti attesi totali · %d cond." % [quanti, int(Js.arrotonda(f["cond"]))]
	if float(f["risk"]) >= 0.005:
		s += " · rischio %d%%" % maxi(1, int(Js.arrotonda(float(f["risk"]) * 100.0)))
	return s


static func pannello(singoli: bool) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, TemaPixel.ACCENT if singoli else Color.BLACK, 2, Vector2(10, 8)))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	return p


## Lo stato della settimana, che fa da linguetta (.tch).
static func linguetta(nome: String, valore: String, spia_colore: Color, accesa: bool) -> SchedaScelta:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var b: SchedaScelta = SchedaScelta.new(r, "", Vector2(9, 3), 32.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var inchiostro: Color = TemaPixel.ACCENT_INK if accesa else RiquadriCasa.SCRITTA
	var stile: StyleBoxFlat = TemaPixel.riquadro(TemaPixel.ACCENT if accesa else RiquadriCasa.FONDO, Color.BLACK, 3)
	for stato in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(stato, stile)
	var spia: ColorRect = ColorRect.new()
	spia.color = spia_colore
	spia.custom_minimum_size = Vector2(8, 8)
	spia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(spia)
	var testi: Array = [_fisso(nome, 17, inchiostro), _fisso(valore, 17, inchiostro if accesa else TemaPixel.INK)]
	for l in testi:
		r.add_child(l)
	_ignora(r)
	_larga_come(b, r, 24.0)
	return b


## Una carta di indirizzo: nome e righe sotto (.ttype).
static func indirizzo(nome: String, righe: Array, scelto: bool, attiva: bool) -> SchedaScelta:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", -3)
	var b: SchedaScelta = SchedaScelta.new(col, "", Vector2(7, 5), 58.0)
	b.size_flags_vertical = Control.SIZE_FILL
	b.disabled = not attiva
	if scelto:
		var s: StyleBoxFlat = TemaPixel.riquadro(Color("#405b81"), TemaPixel.ACCENT, 3)
		for stato in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(stato, s)
	col.add_child(testo(nome, 19, TemaPixel.INK))
	for r in righe:
		var l: Label = testo(r[0], 14, r[1])
		l.add_theme_constant_override("line_spacing", -3)
		col.add_child(l)
	if not attiva:
		col.modulate.a = 0.55
	_ignora(col)
	return b


## Una riga dell'elenco dei giocatori (.prow): spunta, nome, ruolo, eta', Overall e potenziale, condizione.
static func giocatore(p: Dictionary, scelto: bool, bloccato: bool, priorita: Callable, compatta: bool = false) -> SchedaScelta:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 5 if compatta else 10)
	var b: SchedaScelta = SchedaScelta.new(r, "", Vector2(6 if compatta else 10, 7), 52.0)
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
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.add_theme_constant_override("separation", 0)
	r.add_child(nomi)
	var pot: Array = Progressione.pot_range(p)
	var potenziale: String = str(int(pot[0])) if pot[0] == pot[1] else "%d–%d" % [int(pot[0]), int(pot[1])]
	var intestazione: HBoxContainer = HBoxContainer.new()
	intestazione.add_theme_constant_override("separation", 6)
	nomi.add_child(intestazione)
	var nome: Label = _fisso(str(p.get("label", p["name"])), 17 if compatta else 21, TemaPixel.INK)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intestazione.add_child(nome)
	var dati: Label = _fisso("%s · %d anni · OVR %d · pot. %s" % [Overall.POS_NAME[Overall.pos_of(p)], int(p["age"]), Overall.ovr(p), potenziale], 15, Color(1, 1, 1, 0.85))
	dati.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nomi.add_child(dati)
	var stato_fisico: VBoxContainer = VBoxContainer.new()
	stato_fisico.alignment = BoxContainer.ALIGNMENT_CENTER
	stato_fisico.add_child(SegniGiocatore.barra(float(p.get("cond", 100)), 44.0, 8.0))
	if compatta:
		nomi.add_child(stato_fisico)
	else:
		r.add_child(stato_fisico)
	var segno: Array = []
	if int(p.get("inj", 0)) > 0:
		segno = ["Inf. %d" % int(p["inj"]), TemaPixel.BAD]
	elif Js.vero(p.get("tr")):
		segno = ["Fatto", TemaPixel.GOOD]
	if not segno.is_empty():
		stato_fisico.add_child(_fisso(segno[0], 14, segno[1]))
	if bloccato:
		for pezzo in [spunta, nome, dati]:
			pezzo.modulate.a = 0.55
	_ignora(r)
	var scelta_prioritaria: bool = Js.vero(p.get("pri"))
	var stella: Button = TemaPixel.pulsante("★", "sec")
	stella.name = "priorita"
	stella.flat = true
	stella.custom_minimum_size = Vector2(26, 26)
	stella.add_theme_font_size_override("font_size", 17)
	for stato in ["font_color", "font_hover_color", "font_pressed_color"]:
		stella.add_theme_color_override(stato, TemaPixel.ACCENT if scelta_prioritaria else TemaPixel.MUTE)
	stella.tooltip_text = Traduttore.tr_testo("Togli priorità" if scelta_prioritaria else "Segna come priorità")
	stella.pressed.connect(priorita)
	intestazione.add_child(stella)
	intestazione.move_child(stella, 0)
	return b


## PWA: .tcf. Il riquadro con «Annulla» e «Avvia».
static func conferma(nome: String, per_chi: String, note: String, rischio: bool, annulla: Callable, avvia: Callable) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.name = "conferma_seduta"
	var s: StyleBoxFlat = TemaPixel.riquadro(Color("#293b56"), Color.BLACK, 3, Vector2(10, 6))
	p.add_theme_stylebox_override("panel", s)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	var filo: ColorRect = ColorRect.new()
	filo.color = TemaPixel.BAD if rischio else TemaPixel.ACCENT
	filo.custom_minimum_size = Vector2(5, 0)
	r.add_child(filo)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(col)
	var titolo: HBoxContainer = HBoxContainer.new()   # due scritte, come nel web: si traducono una per una
	titolo.add_theme_constant_override("separation", 5)
	titolo.add_child(_fisso(nome, 17, TemaPixel.ACCENT))
	titolo.add_child(_fisso(per_chi, 17, TemaPixel.INK))
	col.add_child(titolo)
	col.add_child(testo(note, 14, RiquadriCasa.SCRITTA))
	for voce in [["Annulla", "sec", annulla], ["Avvia", "go", avvia]]:
		var b: Button = TemaPixel.pulsante(voce[0], voce[1])
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(80, 38)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(voce[2])
		r.add_child(b)
	return p


## PWA: .tres. Che cosa e' successo nella seduta.
static func riepilogo(esiti: Array, nota: String) -> PanelContainer:
	var p: PanelContainer = pannello(false)
	p.name = "risultati"
	var col: VBoxContainer = p.get_child(0)
	col.add_theme_constant_override("separation", 0)
	var recuperi: Array = []
	var fermi: Array = []
	for r in esiti:
		var nome: String = str(r["p"].get("label", r["p"]["name"]))
		if r.has("finta"):
			col.add_child(testo("%s ha mandato una foto finta: la società lo multa e il morale scende" % nome, 15, Color("#ff9a9a")))
			continue
		if int(r.get("gain", 0)) > 0:
			col.add_child(testo("%s: %s" % [nome, ", ".join((r["changes"] as Array).map(func(x: Dictionary) -> String: return "%s %d→%d" % [Overall.LBL.get(x["k"], x["k"]), int(x["from"]), int(x["to"])]))], 15, Color("#8dffbd")))
		if r.has("rest"):
			recuperi.append(r)
		elif int(r.get("gain", 0)) == 0 and not (r["c"]["keys"] as Array).is_empty():
			fermi.append(nome)
	if not recuperi.is_empty():
		var somma: float = 0.0
		for r in recuperi:
			somma += float(r["rest"])
		var chi: String = "%s +%d" % [recuperi[0]["p"].get("label", recuperi[0]["p"]["name"]), int(recuperi[0]["rest"])] if recuperi.size() == 1 else "%d giocatori, in media +%d" % [recuperi.size(), int(Js.arrotonda(somma / recuperi.size()))]
		var guarito: bool = recuperi.any(func(r: Dictionary) -> bool: return Js.vero(r.get("heal")))
		col.add_child(testo("Recupero: %s di condizione%s" % [chi, ", stop per infortunio accorciato di una partita" if guarito else ""], 15, Color("#9fd8ff")))
	if not fermi.is_empty():
		col.add_child(testo("%s in questa seduta" % ("%s: nessun progresso" % fermi[0] if fermi.size() == 1 else "%d giocatori senza progressi" % fermi.size()), 15, RiquadriCasa.PICCOLA))
	for r in esiti:
		if r.has("hurt"):
			var n: int = int(r["hurt"])
			col.add_child(testo("%s si è infortunato in allenamento: %d %s di stop" % [str(r["p"].get("label", r["p"]["name"])), n, "partite" if n > 1 else "partita"], 15, Color("#ff9a9a")))
	if nota != "":
		col.add_child(testo(nota, 15, Color("#9fd8ff")))
	return p


static func _larga_come(b: Button, interno: Control, margine: float) -> void:
	var misura: Callable = func() -> void: b.custom_minimum_size.x = interno.get_combined_minimum_size().x + margine
	interno.minimum_size_changed.connect(misura)
	b.ready.connect(misura)


static func _ignora(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignora(c)
