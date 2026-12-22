class_name VisteTorneo
extends RefCounted
## Le viste del campionato che si ripetono tra Nationals USA ed EUCF e quelle delle Conference (PWA: 50-schermate/15-usa-schermate.js e 18-eucf-schermate.js): tabelle con la forza,
## elenchi di partite, gironi, tabellone, Play-in, ranking nazionale. Leggono soltanto lo stato della carriera. Provvisorie nella veste (tappa M6).

const EU_WHO_TXT: String = "Prime 3 delle classifiche finali di Italia, Belgio, Francia, Germania e Regno Unito, più la quarta più forte fra questi campionati."
const TURNI: Array = ["Prequarti", "Quarti", "Semifinali", "Finale"]


static func colonna() -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	return v


static func titolo(col: Container, testo: String) -> void:
	col.add_child(TemaPixel.etichetta(testo, 18, TemaPixel.ACCENT))


static func nota(col: Container, testo: String, colore: Color = TemaPixel.MUTE) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 15, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(l)
	return l


## PWA: infoB/infoX. Una «i» che apre e chiude la spiegazione.
static func info(col: Container, testo: String) -> void:
	var b: Button = TemaPixel.pulsante("i  Come funziona", "sec")
	b.name = "info"
	b.add_theme_font_size_override("font_size", 14)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(b)
	var l: Label = nota(col, testo)
	l.visible = false
	b.pressed.connect(func() -> void: l.visible = not l.visible)


## PWA: usRow/usHead. «Squadra e forza», giocate, vinte, perse, differenza mete. `colori` ha il colore della zona per posizione (INK: nessuna zona).
static func tabella(sv: StatoCarriera, nomi: Array, tab: Dictionary, colori: Array) -> Control:
	var g: TabellaClassifica = TabellaClassifica.new(["Squadra e forza", Traduttore.sigla_giocate(), Traduttore.sigla("V"), Traduttore.sigla("S"), "Diff"])
	for i in nomi.size():
		var n: String = nomi[i]
		var t: Dictionary = tab[n]
		var c: Color = colori[i] if i < colori.size() else TemaPixel.INK
		var mia: bool = n == sv.team
		var zona: bool = c != TemaPixel.INK and not (mia and c == TemaPixel.ACCENT)
		var diff: int = int(t["pf"]) - int(t["pa"])
		g.riga(0, n, int(Js.arrotonda(EconomiaPartita.opp_pow_of(sv, n))), [int(t["w"]) + int(t["l"]), int(t["w"]), int(t["l"]), ("+%d" % diff) if diff > 0 else str(diff)], c if zona else Color.TRANSPARENT, mia)
	return g


const VINTA: Color = Color("#8dffbd")   # PWA: .elist li.w
const PERSA: Color = Color("#ff9a9a")   # PWA: .elist li.l


## PWA: .elist li. Una riga a riquadro: a sinistra che cos'e', a destra il risultato o lo stato; la prossima ha il filo giallo.
static func riga_esito(sinistra: String, destra: String, colore: Color = RiquadriCasa.PICCOLA, prossima: bool = false) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, TemaPixel.ACCENT if prossima else Color.BLACK, 2, Vector2(10, 5)))
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	p.add_child(riga)
	var chi: Label = TemaPixel.etichetta(sinistra, 16, TemaPixel.INK)
	chi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(chi)
	var esito: Label = TemaPixel.etichetta(destra, 16, colore)
	esito.autowrap_mode = TextServer.AUTOWRAP_OFF
	riga.add_child(esito)
	return p


## Una partita [a, b, mete a, mete b, vincente] (mete null = da giocare): verde se l'hai vinta, rossa se l'hai persa (PWA: usMatchRow).
static func partita(sv: StatoCarriera, col: Container, m: Array, prima: String = "", da_fare: String = "da giocare") -> void:
	var mia: bool = m[0] == sv.team or m[1] == sv.team
	var giocata: bool = m.size() > 2 and m[2] != null
	var c: Color = RiquadriCasa.PICCOLA
	if giocata and mia:
		c = VINTA if m[4] == sv.team else PERSA
	col.add_child(riga_esito("%s%s – %s" % [prima, m[0], m[1]], ("%d – %d" % [int(m[2]), int(m[3])]) if giocata else da_fare, c, mia and not giocata))


## PWA: usPoolHTML(p,N). Un girone del torneo a 16: la classifica (1ª ai quarti, 2ª e 3ª ai prequarti, 4ª fuori) e le partite.
static func girone(sv: StatoCarriera, col: Container, N: Dictionary, p: int) -> void:
	var pl: Array = N["pools"][p]
	var tab: Dictionary = N["tabs"][p]
	titolo(col, "Girone %s" % StagioneUsa.US_POOL[p])
	col.add_child(tabella(sv, TabelleUsa.ranking(tab, pl), tab, [TemaPixel.GOOD, TemaPixel.ACCENT, TemaPixel.ACCENT, TemaPixel.BAD_TESTO]))
	for turno in N["pg"][p]:
		for m in turno:
			partita(sv, col, m)


## PWA: usBracketHTML(N,champTxt) e poBracketHTML. Prequarti, quarti, semifinali e finale in colonne larghe uguali; nella colonna della finale la seconda partita e' il 3° posto.
static func tabellone(sv: StatoCarriera, col: Container, N: Dictionary, testo_campione: String, turni: Array = TURNI, col_terzo: int = 3) -> void:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.name = "tabellone"
	scorri.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(scorri)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 10)
	scorri.add_child(riga)
	var ko: Array = N["ko"]
	for i in ko.size():
		if ko[i] == null:
			continue
		var c: VBoxContainer = VBoxContainer.new()
		c.custom_minimum_size = Vector2(200, 0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		c.add_theme_constant_override("separation", 5)
		riga.add_child(c)
		_testa_turno(c, turni[i])
		for k in (ko[i] as Array).size():
			if i == col_terzo and k == 1:
				_testa_turno(c, "3° posto")
			c.add_child(_incontro(sv, ko[i][k]))
	if Js.vero(N.get("champ")):
		nota(col, "%s: %s" % [testo_campione, N["champ"]], TemaPixel.ACCENT)


## PWA: .tncol h3. Il nome del turno, piccolo, a pixel e oro.
static func _testa_turno(col: Container, testo: String) -> void:
	var t: Label = TemaPixel.etichetta(testo, 9, TemaPixel.ACCENT, true)
	t.uppercase = true
	col.add_child(t)


## PWA: .tnm. Un incontro [a, b, mete a, mete b, vincente]: bordo oro se e' ancora da giocare, bianco chi ha vinto, oro il nome della tua squadra.
static func _incontro(sv: StatoCarriera, m: Array) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#304564"), TemaPixel.ACCENT if m[2] == null else Color.BLACK, 2, Vector2(7, 4)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	for lato in 2:
		var n: String = str(m[lato]) if m[lato] != null else "?"
		var vince: bool = m.size() > 4 and m[4] != null and m[4] == m[lato]
		var colore: Color = Color.WHITE if vince else Color("#dde6f1")
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		var nl: Label = TemaPixel.etichetta(n, 17, TemaPixel.ACCENT if n == sv.team else colore)
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		nl.clip_text = true
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(nl if m[lato] == null else StemmaClub.accanto(n, 13, nl))
		r.add_child(TemaPixel.etichetta("" if m[2 + lato] == null else str(int(m[2 + lato])), 17, colore))
		v.add_child(r)
	return p


## PWA: usBidsShort/usBidsTxt. I posti ai Nationals della regione (provvisori fino alla fine della stagione regolare, con il confronto con prima).
static func _posti(sv: StatoCarriera, c: String) -> Array:
	var U: Dictionary = sv.d["us"]
	var tutti: Dictionary = U["bids"] if U.get("bids") is Dictionary else StagioneUsa.bids(sv)
	var b: int = int(tutti[c])
	var prima: int = int(U["bq"].get(c, 0)) if not Js.vero(U.get("bids")) and U.get("bq") is Dictionary else 0
	var breve: String = "%d %s ai Nationals" % [b, "posto" if b == 1 else "posti"]
	if prima != 0 and prima != b:
		breve += "  %s era %d" % ["▲" if b > prima else "▼", prima]
	var lungo: String = "%s (1 automatico%s%s) · i posti vanno alla regione: se li giocano le squadre della Conference" % [breve, (" + %d di forza" % (b - 1)) if b > 1 else "",
			", definitivi" if Js.vero(U.get("bids")) else ", si aggiornano dopo ogni partita dal ranking"]
	return [b, breve + (" · definitivi" if Js.vero(U.get("bids")) else ""), lungo]


## PWA: la testa di usConfView. Il titolo con la «i» accanto, poi i posti ai Nationals e la legenda dei tre colori.
static func _testa_conference(col: Container, titolo_conf: String, posti: String, spiegazione: String) -> void:
	var riga: HBoxContainer = _titolo_con_i(col, titolo_conf)
	legenda(col, [[TemaPixel.GOOD, "Nationals"], [TemaPixel.ACCENT, "Play-in"], [TemaPixel.BAD, "fuori"]], posti)
	_spiegazione(col, riga, spiegazione)


## PWA: .legrow. I quadratini di colore con il loro significato, dopo una eventuale scritta in giallo.
static func legenda(col: Container, voci: Array, davanti: String = "") -> HFlowContainer:
	var fila: HFlowContainer = HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", 12)
	col.add_child(fila)
	if davanti != "":
		fila.add_child(TemaPixel.etichetta(davanti, 17, TemaPixel.ACCENT))
	for voce in voci:
		var coppia: HBoxContainer = HBoxContainer.new()
		coppia.add_theme_constant_override("separation", 5)
		var q: Panel = Panel.new()
		q.add_theme_stylebox_override("panel", TemaPixel.riquadro(voce[0], Color.BLACK, 2))
		q.custom_minimum_size = Vector2(11, 11)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coppia.add_child(q)
		coppia.add_child(TemaPixel.etichetta(voce[1], 15, Color("#dde6f1")))
		fila.add_child(coppia)
	return fila


## PWA: .estat con infoB. Il titolo della pagina in bianco con la «i» accanto.
static func _titolo_con_i(col: Container, testo: String) -> HBoxContainer:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	col.add_child(riga)
	var t: Label = TemaPixel.etichetta(testo, 17, TemaPixel.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	riga.add_child(t)
	var i: Button = TemaPixel.pulsante("i", "sec")
	i.name = "info"
	i.add_theme_font_size_override("font_size", 14)
	i.custom_minimum_size = Vector2(26, 0)
	riga.add_child(i)
	return riga


## PWA: infoX. La spiegazione che la «i» del titolo apre e chiude, messa in fondo a quello che c'e' finora.
static func _spiegazione(col: Container, riga: HBoxContainer, testo: String) -> void:
	var l: Label = nota(col, testo)
	l.visible = false
	(riga.get_node("info") as Button).pressed.connect(func() -> void: l.visible = not l.visible)


## PWA: usPinHTML(c).
static func _play_in(sv: StatoCarriera, col: Container, c: String) -> void:
	var pin: Variant = sv.d["us"].get("pin")
	var P: Variant = pin.get(c) if pin is Dictionary else null
	if not (P is Dictionary):
		return
	var d: int = int(P.get("d", 1))
	var k: int = (P["m"] as Array).size()
	titolo(col, "Play-in · %s" % StagioneUsa.conf_name(c))
	for i in k:
		var etichetta: String = "%dª contro %dª: " % [d + i + 1, d + 2 * k - i]
		var r: Variant = P["r"][i] if i < (P["r"] as Array).size() else null
		if r is Array:
			partita(sv, col, r, etichetta)
		else:
			var m: Array = P["m"][i]
			partita(sv, col, [m[0], m[1], null], etichetta, "Prossima" if m.has(sv.team) else "da giocare")


## PWA: usConfView(). La Conference scelta: posti, classifica a zone, Play-in, ultima giornata e, per la tua, interregionali, partite e storie.
static func conference(sv: StatoCarriera, c: String) -> Control:
	var U: Dictionary = sv.d["us"]
	var col: VBoxContainer = colonna()
	var L: Variant = (sv.d.get("lg") as Dictionary).get(c) if c != U["cf"] and sv.d.get("lg") is Dictionary else null
	var posti: Array = _posti(sv, c)
	_testa_conference(col, "%s, stagione %d%s" % [StagioneUsa.conf_name(c), sv.season, (" · giornata %d di %d" % [int(L["round"]), (L["sched"] as Array).size()]) if L is Dictionary else ""], str(posti[1]),
			"%s\n\nVerde: Nationals diretti · Giallo: Play-in (gare secche, chi vince va ai Nationals) · Rosso: eliminate. A parità di vittorie contano gli scontri diretti, poi la differenza mete." % posti[2])
	var t: Variant = StagioneUsa.tab(sv, c)
	if t is Dictionary:
		var ord: Array = StagioneUsa.conf_order(sv, c)
		var sp: Dictionary = StagioneUsa.bid_split(posti[0])
		var colori: Array = []
		for i in ord.size():
			colori.append(TemaPixel.GOOD if i < int(sp["d"]) else (TemaPixel.ACCENT if i < int(sp["d"]) + 2 * int(sp["k"]) else TemaPixel.BAD))
		var classifica := tabella(sv, ord, t, colori)
		classifica.add_theme_constant_override("v_separation", 3)
		col.add_child(classifica)
	_play_in(sv, col, c)
	if L is Dictionary and not (L.get("last", []) as Array).is_empty():
		titolo(col, "Ultima giornata in %s" % StagioneUsa.conf_name(c))
		for m in L["last"]:
			col.add_child(riga_esito("%s – %s" % [m[0], m[1]], "%d – %d" % [int(m[2]), int(m[3])], VINTA if int(m[2]) > int(m[3]) else PERSA))
	if c != U["cf"]:
		return col
	var xl: Array = U.get("xl", [])
	var attesa: bool = StagioneUsa.cross_pending(sv)
	if (U["ph"] == "reg" or not xl.is_empty()) and (not xl.is_empty() or attesa):
		titolo(col, "Interregionali (7 a stagione, contano per il ranking)")
		for x in xl:
			col.add_child(riga_esito("Interregionale %s contro %s (%s)" % [str(int(x["r"])), x["opp"], StagioneUsa.conf_name(str(StagioneUsa.conf_of(x["opp"])))], "%d – %d" % [int(x["su"]), int(x["so"])], VINTA if int(x["su"]) > int(x["so"]) else PERSA))
		if attesa:
			var m: Dictionary = StagioneUsa.cross_match(sv)
			col.add_child(riga_esito("%s contro %s" % [m["label"], m["name"]], "Prossima", RiquadriCasa.PICCOLA, true))
	var storie: Array = sv.d.get("story", [])
	if not storie.is_empty():
		titolo(col, "Dal campionato")
		for x in storie.slice(0, 6):
			col.add_child(riga_esito(str(x["txt"]), Traduttore.stagione_e_giornata(int(x["s"]), int(x["r"]))))
	return col


## PWA: usNatView(). Prima dei Nationals i qualificati diretti (quando si conoscono), poi tabellone e gironi; sotto l'albo d'oro.
static func nationals(sv: StatoCarriera) -> Control:
	var U: Dictionary = sv.d["us"]
	var col: VBoxContainer = colonna()
	var N: Variant = U.get("nat")
	if not (N is Dictionary):
		_spiegazione(col, _titolo_con_i(col, "Nationals · 16 squadre"), "16 squadre: per ogni Conference le qualificate dirette e le vincitrici dei Play-in, secondo i posti della regione (da 1 a 4). 4 gironi da 4, formati con le fasce del ranking nazionale (se possibile senza club della stessa Conference nello stesso girone). Le prime vanno ai quarti, le seconde e le terze ai prequarti (2ª contro 3ª di un altro girone), le quarte sono eliminate. Poi quarti, semifinali e finale.")
		if U.get("fin") is Dictionary:
			for c in StagioneUsa.ck():
				var o: Array = U["fin"][c]
				titolo(col, StagioneUsa.conf_name(c))
				nota(col, "Diretta: %s%s" % [o[0], " · voi" if o[0] == sv.team else ""], TemaPixel.ACCENT if o[0] == sv.team else TemaPixel.INK)
		else:
			nota(col, "I qualificati si conoscono alla fine della stagione regolare.")
	else:
		var stato: String = "Nationals in corso"
		if Js.vero(N.get("out")):
			stato = "Nationals conclusi" if Js.vero(N.get("champ")) else "Non siete più in corsa"
		nota(col, "%s · verde: quarti · giallo: prequarti · rosso: fuori" % stato)
		if Js.vero(N.get("ord")) or int(N["rd"]) >= 3 or not (N["ko"] as Array).is_empty():
			tabellone(sv, col, N, "Campione degli Stati Uniti")
		for p in 4:
			girone(sv, col, N, p)
	var alb: Array = sv.d.get("usAlb", [])
	if not alb.is_empty():
		col.add_child(BachecaCarriera.albo(sv))
	return col


## PWA: usRankView(). Il ranking nazionale con il cambio dall'ultima giornata e da inizio stagione.
static func ranking(sv: StatoCarriera) -> Control:
	var U: Dictionary = sv.d["us"]
	var col: VBoxContainer = colonna()
	_spiegazione(col, _titolo_con_i(col, "Ranking nazionale"), "Sale con le vittorie (di più contro avversarie forti e con margini larghi) e scende con le sconfitte. Si aggiorna dopo ogni partita, comprese le 7 interregionali. Decide quanti posti ai Nationals ha ogni regione, le teste di serie e i gironi. E = Eastern, W = Western, C = Central, S = Southern; le frecce mostrano il cambio dall’ultima giornata e da inizio stagione.")
	var lista: Array = StagioneUsa.rank_list(sv)
	var pr0: Dictionary = U["pr0"]
	var inizio: Array = Js.ordina_stabile(lista.duplicate(), func(a: String, b: String) -> float:
		var d: float = float(pr0[b]) - float(pr0[a])
		return d if d != 0.0 else (-1.0 if a < b else 1.0))
	var pl: Variant = U.get("pl") if U["ph"] == "reg" else null
	var g: TabellaClassifica = TabellaClassifica.new(["Club", "Conf.", "Punti", "Giorn.", "Stag."])
	col.add_child(g)
	for i in lista.size():
		var n: String = lista[i]
		var c: Color = TemaPixel.ACCENT if n == sv.team else TemaPixel.INK
		var da_inizio: int = inizio.find(n) + 1 - (i + 1)
		var da_giornata: int = int(pl[n]) - (i + 1) if pl is Dictionary and Js.vero(pl.get(n)) else 0
		var celle: Array = [[str(StagioneUsa.conf_of(n)), c], [str(int(Js.arrotonda(float(U["pr"][n])))), c]]
		for d in [da_giornata, da_inizio]:
			celle.append([("▲%d" % d) if d > 0 else (("▼%d" % -d) if d < 0 else "–"), TemaPixel.GOOD if d > 0 else (TemaPixel.BAD_TESTO if d < 0 else c)])
		g.riga_ranking(i + 1, n, c, celle, n == sv.team)
	return col


## La «i» in coda a una legenda, con la sua spiegazione sotto.
static func con_i_in_fila(col: Container, fila: Container, testo: String) -> void:
	var i: Button = TemaPixel.pulsante("i", "sec")
	i.name = "info"
	i.add_theme_font_size_override("font_size", 14)
	i.custom_minimum_size = Vector2(26, 0)
	fila.add_child(i)
	var l: Label = nota(col, testo)
	l.visible = false
	i.pressed.connect(func() -> void: l.visible = not l.visible)


## PWA: euView(). L'EUCF: stato, tabellone, gironi e premi. Prepara il sorteggio se non c'e' ancora (euEnsure, come la web).
static func eucf(sv: StatoCarriera, ctx: ContestoCarriera) -> Control:
	var col: VBoxContainer = colonna()
	var N: Dictionary = Eucf.eu_ensure(sv, ctx)
	var E: Dictionary = sv.d["eu"]
	var stato: String = ""
	if E["state"] == "champ":
		stato = Eucf.eu_end_txt(sv)
	elif E["state"] == "out":
		stato = Eucf.EU_PLACE_TXT[Eucf.eu_place(N, sv.team)] if int(N["rd"]) >= 7 else "Eliminati."
	elif E.get("cur") is Dictionary:
		stato = "%s: %s." % [E["cur"]["label"], E["cur"]["opp"]]
	var testa: Label = TemaPixel.etichetta("EUCF · stagione %d · %s" % [int(E["s"]), stato], 17, TemaPixel.INK)
	testa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(testa)
	var fila: HFlowContainer = legenda(col, [[TemaPixel.GOOD, "quarti"], [TemaPixel.ACCENT, "prequarti"], [TemaPixel.BAD, "fuori"]])
	var come: String = "16 club in 4 gironi da 4 (fasce del ranking europeo): tre partite a girone, le prime vanno ai quarti, le seconde e le terze ai prequarti (2ª contro 3ª di un altro girone), le quarte sono fuori. Poi quarti, semifinali, finale e finale per il 3° posto fra chi perde la semifinale. " if E["state"] == "on" else ""
	con_i_in_fila(col, fila, come + (EU_WHO_TXT if E.get("it") is Array and (E["it"] as Array).size() >= 16 else "Edizione con il vecchio campo: 11 club veri e 5 club europei inventati."))
	if not (N["ko"] as Array).is_empty():
		tabellone(sv, col, N, "Campionessa d’Europa" if Mondo.donne_ora(sv) else "Campione d’Europa")
	for p in 4:
		girone(sv, col, N, p)
	if E["state"] != "on":
		if int(E.get("cash", 0)) != 0:
			nota(col, "Premi del torneo: %d crediti" % int(E["cash"]))
		var serie: String = str(FormatiLeghe.def(str(sv.d["lk"]))["tiers"][0]["name"]) if Mondo.is_ln(sv) else "la Serie A"
		nota(col, "Per giocare la prossima edizione, chiudete %s tra le prime 3 della classifica finale, o quarti ma più forti delle quarte degli altri campionati." % serie)
		var torna: Button = TemaPixel.pulsante("Torna al campionato", "go")
		torna.name = "torna_campionato"
		torna.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(torna)
	else:
		_premi_europei(col)
	return col


## PWA: infoB('eupr'). La «i» con quanto vale ogni turno.
static func _premi_europei(col: Container) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	col.add_child(riga)
	var i: Button = TemaPixel.pulsante("i", "sec")
	i.name = "info_premi"
	i.add_theme_font_size_override("font_size", 14)
	i.custom_minimum_size = Vector2(26, 0)
	riga.add_child(i)
	riga.add_child(TemaPixel.etichetta("Premi del torneo", 16, TemaPixel.MUTE))
	var k: float = float(Economia.SR_K["A"])
	var voci: Array = []
	var turni: Array = ["qualificazione ai quarti", "prequarti", "quarti", "semifinale", "finale"]
	for n in Eucf.EU_PRIZE.size():
		voci.append("%d crediti (%s)" % [int(Js.arrotonda(float(Eucf.EU_PRIZE[n]) * k)), turni[n]])
	var spiegazione: Label = nota(col, "%s, %d crediti (finale per il 3° posto). Una sola edizione a stagione." % [", ".join(voci), int(Js.arrotonda(float(Eucf.EU_BRONZE) * k))])
	spiegazione.visible = false
	i.pressed.connect(func() -> void: spiegazione.visible = not spiegazione.visible)
