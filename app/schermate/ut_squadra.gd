class_name SchermataUtSquadra
extends GuscioSchermata
## Rosa di Ultimate Team a carte o in tabella. Dal dettaglio si gestiscono il posto da titolare, la vendita e i potenziamenti.

static var vista: String = "carte"
var _righe: CostruzioneProgressiva
var _scorrimento: ScrollContainer
var _msg: String = ""


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("La tua squadra", UtApp.casa())
	var migliori: Button = TemaPixel.pulsante("Migliori linee", "sec")
	migliori.name = "migliori"
	migliori.add_theme_font_size_override("font_size", 15)
	migliori.pressed.connect(func() -> void:
		UtApp.ut["manual"] = false
		UltimateTeam.auto(UtApp.ut)
		salva_e_continua(UtApp.salva, _mostra))
	_testata.add_child(migliori)
	_righe = CostruzioneProgressiva.new()
	add_child(_righe)
	_mostra()


func _mostra() -> void:
	var posizione: int = _scorrimento.scroll_vertical if is_instance_valid(_scorrimento) else 0
	svuota()
	var ut: Dictionary = UtApp.ut
	var col: Array = ut["col"]
	var barra: HBoxContainer = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	corpo.add_child(barra)
	for m in [["carte", "Carte"], ["tabella", "Tabella"]]:
		var b: Button = TemaPixel.pulsante(m[1], "acceso" if vista == m[0] else "sec")
		b.name = "vista_" + str(m[0])
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			vista = m[0]
			_mostra())
		barra.add_child(b)
	var soldi: String = "%s %d" % [TraduzioneGioco.MONETA, int(ut["coins"])]
	var info: Array[String] = ["ATT %d/7 · DIF %d/7" % [ut.sel.size(), UltimateTeam.difesa(ut).size()], "Forza: %d" % UltimateTeam.power(ut)]
	var stato: Label = TemaPixel.etichetta(" · ".join(info.map(Traduttore.tr_testo)) + " · " + soldi, 16, TemaPixel.MUTE)
	stato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stato.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	barra.add_child(stato)
	if _msg != "":
		corpo.add_child(TemaPixel.etichetta(_msg, 15, TemaPixel.AVVISO))
	var scorri: ScrollContainer = ScrollContainer.new()
	_scorrimento = scorri
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var lista: Container = HFlowContainer.new() if vista == "carte" else VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(lista)
	if vista == "tabella":
		lista.add_child(CartaGiocatore.riepilogo(_riga_ut()))
	else:
		lista.resized.connect(func() -> void:
			lista.add_theme_constant_override("h_separation", SchermataCarrieraRosa._spazio_carte(lista.size.x))
			for carta in lista.get_children():
				carta.larghezza_colonna(SchermataCarrieraRosa._larghezza_carta(lista.size.x)))
		lista.add_theme_constant_override("v_separation", SchermataCarrieraRosa.SPAZIO_CARTE)
	var indici: Array = _ordinati(col)
	# Al ritorno servono subito tutte le righe per ripristinare lo scorrimento.
	if posizione == 0 and indici.size() > 20:
		_righe.avvia(indici.size(), func(k: int) -> bool:
			lista.add_child(_giocatore(ut, indici[k], lista.size.x, k))
			return true, 8)
		return
	if _righe.in_corso():
		_righe.avvia(0, Callable())
	for i in indici:
		lista.add_child(_giocatore(ut, i, lista.size.x, lista.get_child_count()))
	if posizione > 0:
		scorri.set_deferred("scroll_vertical", posizione)


func _ordinati(col: Array) -> Array:
	return Js.ordina_stabile(range(col.size()), func(a: int, b: int) -> float: return float(col[b]["ovr"] - col[a]["ovr"]))


func _riga_ut(p: Dictionary = {}, titolare: bool = false) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var titolo := p.is_empty()
	var pos := "" if titolo else Overall.pos_of(p)
	var tinta := CartaGiocatore.tinta(pos)
	if not titolo:
		var lato := ColorRect.new()
		lato.color = tinta
		lato.custom_minimum_size.x = 6
		r.add_child(lato)
		r.add_child(Ritratti.controllo(p, 32))
	var nome := TemaPixel.etichetta("Giocatore" if titolo else str(p.n), 15 if titolo else 17, TemaPixel.MUTE if titolo else TemaPixel.INK)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(nome)
	var testi := ["Ruolo", "OVR", "Formazione", ""] if titolo else [Overall.POS_NAME[pos], str(p.ovr), "Titolare" if titolare else "Riserva", "▾"]
	for j in 4:
		var l := TemaPixel.etichetta(testi[j], 12 if j == 1 and not titolo else 15, TemaPixel.MUTE, j == 1 and not titolo)
		l.custom_minimum_size.x = [86, 54, 100, 34][j]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not titolo:
			l.add_theme_color_override("font_color", [Color("#101d31"), CartaGiocatore.colore_ovr(p.ovr), TemaPixel.ACCENT if titolare else TemaPixel.MUTE, TemaPixel.INK][j])
			if j == 0:
				l.add_theme_stylebox_override("normal", TemaPixel.riquadro(tinta, Color.TRANSPARENT, 0, Vector2(3, 5)))
		r.add_child(l)
		if j == 2:
			var nuovo := TemaPixel.etichetta("NEW" if p.get("isNew", false) else "", 12, TemaPixel.GOOD)
			nuovo.custom_minimum_size.x = 36
			r.add_child(nuovo)
	return r


func _giocatore(ut: Dictionary, i: int, spazio: float, indice: int) -> Button:
	var p: Dictionary = ut["col"][i]
	var titolare: bool = ut.sel.has(i)
	var b: Button
	if vista == "carte":
		var carta := CartaGiocatore.new({"ruolo": Overall.pos_of(p), "nome": p.n, "ovr": p.ovr, "cond": 100, "attacco": titolare, "difesa": UltimateTeam.difesa(ut).has(i), "nuovo": Js.vero(p.get("isNew"))}, Ritratti.controllo(p, 55))
		carta.larghezza_colonna(SchermataCarrieraRosa._larghezza_carta(spazio))
		carta.linea_premuta.connect(func(k: String) -> void: _cambia(i, "sel" if k == "lineO" else "selD"))
		b = carta
	else:
		var r := _riga_ut(p, titolare)
		_senza_tocco(r)
		var stato := r.get_child(-3)
		stato.hide()
		for k in ["sel", "selD"]:
			var tasto := TemaPixel.pulsante("ATT" if k == "sel" else "DIF", "sec")
			tasto.add_theme_font_size_override("font_size", 14)
			CartaGiocatore.evidenzia_linea(tasto, titolare if k == "sel" else UltimateTeam.difesa(ut).has(i))
			tasto.pressed.connect(func() -> void: _cambia(i, k))
			r.add_child(tasto)
			r.move_child(tasto, r.get_child_count() - 2)
		b = SchedaScelta.new(r, "", Vector2(0, 1), 34)
		b.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#2b4364") if indice % 2 == 0 else Color("#223852"), Color.TRANSPARENT, 0))
	b.name = "carta_%d" % i
	b.pressed.connect(func() -> void:
		if Js.vero(p.get("isNew")):
			p["isNew"] = false
			salva_e_continua(UtApp.salva, func() -> void:
				_mostra()
				_dettaglio(i))
		else:
			_dettaglio(i))
	return b


func _cambia(i: int, linea: String) -> void:
	_msg = UltimateTeam.titolare(UtApp.ut, i, linea)
	salva_e_continua(UtApp.salva, _mostra)


func _senza_tocco(nodo: Control) -> void:
	nodo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for figlio in nodo.get_children():
		if figlio is Control:
			_senza_tocco(figlio)


func _dettaglio(i: int) -> void:
	var ut: Dictionary = UtApp.ut
	var p: Dictionary = ut["col"][i]
	chiudi_finestra()
	var ruolo: String = Overall.pos_of(p)
	var tinta: Color = Color(CartaGiocatore.COL_RUOLO.get(ruolo, "#2f7bff"))
	var f: FinestraGiocatore = FinestraGiocatore.new(Rect2(Vector2.ZERO, size), tinta)
	f.name = "scheda_giocatore_ut"
	f.chiusa.connect(chiudi_finestra)
	var collezione: Array = ut["col"]
	var ordine: Array = _ordinati(collezione)
	f.vicino.connect(func(passo: int) -> void: _dettaglio(ordine[posmod(ordine.find(i) + passo, ordine.size())]))
	f.testata.add_child(Ritratti.controllo(p, 54))
	var profilo: VBoxContainer = VBoxContainer.new()
	profilo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.testata.add_child(profilo)
	var nome: Label = TemaPixel.etichetta(str(p["n"]), 24, Color.WHITE)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	profilo.add_child(nome)
	var dati: HBoxContainer = HBoxContainer.new()
	profilo.add_child(dati)
	dati.add_child(TemaPixel.etichetta(Overall.POS_NAME[ruolo], 17, Color.WHITE))
	dati.add_child(CartaGiocatore.bollo_ovr(int(p["ovr"]), 14))
	var v: VBoxContainer = f.corpo
	if _msg != "":
		v.add_child(TestataRosa.riga_avviso(_msg))
	for attributi in SchedaGiocatore.gruppi_attributi(p):
		v.add_child(attributi)
	var azioni: HFlowContainer = HFlowContainer.new()
	v.add_child(azioni)
	var parte: bool = ut.sel.has(i) or UltimateTeam.difesa(ut).has(i)
	for k in ["sel", "selD"]:
		var att: bool = k == "sel"
		var scelto: bool = ut.sel.has(i) if att else UltimateTeam.difesa(ut).has(i)
		var tasto := _azione(f.comandi, "Attacco" if att else "Difesa", "acceso" if scelto else "sec")
		tasto.name = "titolare" if att else "difesa"
		tasto.pressed.connect(func() -> void:
			_msg = UltimateTeam.titolare(ut, i, k)
			salva_e_continua(UtApp.salva, func() -> void:
				_mostra()
				_dettaglio(i)))
	var valore: int = int(UltimateTeam.UT_SELL[CarteUt.ut_rar(int(p["ovr"]))[1]])
	var vendi: Button = _azione(azioni, "Vendi (+%d)" % valore)
	vendi.name = "vendi_giocatore"
	vendi.disabled = parte or (ut["col"] as Array).size() <= 7
	if vendi.disabled:
		v.add_child(TemaPixel.etichetta("Puoi vendere una riserva se hai più di 7 giocatori.", 14, TemaPixel.MUTE))
	vendi.pressed.connect(func() -> void:
		conferma("Vendere %s?" % p["n"], "Ricevi %d gettoni." % valore, "Vendi", true, func() -> void:
			_msg = UltimateTeam.scarta(ut, i)
			salva_e_continua(UtApp.salva, _mostra)))
	var potenzia: Button = _azione(azioni, "Potenzia")
	potenzia.name = "potenzia_giocatore"
	potenzia.disabled = UltimateTeam.up_lock(ut)
	potenzia.pressed.connect(_potenziamenti.bind(i))
	if potenzia.disabled:
		v.add_child(TemaPixel.etichetta("I potenziamenti si sbloccano a 1100 punti.", 14, TemaPixel.MUTE))
	aggiungi_finestra(f)


func _azione(dove: Container, testo: String, tipo: String = "sec") -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.add_theme_font_size_override("font_size", 16)
	dove.add_child(b)
	return b


func _potenziamenti(i: int) -> void:
	var ut: Dictionary = UtApp.ut
	var p: Dictionary = ut["col"][i]
	var c: int = PacchettiUt.ut_up_cost(p)
	var v: VBoxContainer = finestra("Potenzia", "Ogni potenziamento alza un gruppo di statistiche. Massimo 4 per giocatore e 2 per categoria.")
	v.add_child(TemaPixel.etichetta("Potenziamenti %d/%d · prezzo %d gettoni" % [int(p.get("up", 0)), PacchettiUt.UT_UP_MAX, c], 16, TemaPixel.ACCENT))
	for l in PacchettiUt.UT_LINES:
		var linea: Dictionary = PacchettiUt.UT_LINES[l]
		var statistiche: Array = linea["keys"].map(func(k: String) -> String: return Traduttore.tr_testo(Overall.LBL[k]))
		var perche: String = PacchettiUt.ut_up_why(p, l)
		var b: Button = _azione(v, "%s +%d · %s" % [Traduttore.tr_testo(linea["n"]), int(linea["g"]), ", ".join(statistiche)])
		b.name = "potenzia_" + str(l)
		b.disabled = perche != "" or int(ut["coins"]) < c
		if b.disabled:
			b.tooltip_text = Traduttore.tr_testo(perche if perche != "" else "Fondi insufficienti")
		b.pressed.connect(func() -> void:
			conferma(str(linea["n"]), "Prezzo %d gettoni." % c, "Potenzia", false, func() -> void:
				_msg = UltimateTeam.potenzia(ut, i, l)
				salva_e_continua(UtApp.salva, func() -> void:
					_mostra()
					_dettaglio(i))))
	var indietro: Button = _azione(v, "Indietro")
	indietro.pressed.connect(_dettaglio.bind(i))
