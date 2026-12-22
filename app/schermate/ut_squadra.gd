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
	var migliori: Button = TemaPixel.pulsante("Migliori 7", "sec")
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
	var info: Array[String] = ["Titolari: %d/7" % (ut["sel"] as Array).size(), "Forza: %d" % UltimateTeam.power(ut)]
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
	var indici: Array = _ordinati(col)
	# Al ritorno servono subito tutte le righe per ripristinare lo scorrimento.
	if posizione == 0 and indici.size() > 20:
		_righe.avvia(indici.size(), func(k: int) -> bool:
			lista.add_child(_giocatore(ut, indici[k]))
			return true, 8)
		return
	if _righe.in_corso():
		_righe.avvia(0, Callable())
	for i in indici:
		lista.add_child(_giocatore(ut, i))
	if posizione > 0:
		scorri.set_deferred("scroll_vertical", posizione)


func _ordinati(col: Array) -> Array:
	return Js.ordina_stabile(range(col.size()), func(a: int, b: int) -> float: return float(col[b]["ovr"] - col[a]["ovr"]))


func _giocatore(ut: Dictionary, i: int) -> SchedaScelta:
	var p: Dictionary = ut["col"][i]
	var titolare: bool = (ut["sel"] as Array).has(i)
	var interno: Container = VBoxContainer.new() if vista == "carte" else HBoxContainer.new()
	interno.add_theme_constant_override("separation", 6)
	var volto: TextureRect = Ritratti.controllo(p, 40 if vista == "carte" else 32)
	volto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	volto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interno.add_child(volto)
	var nome: Label = TemaPixel.etichetta(str(p["n"]), 16, TemaPixel.INK)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vista == "carte":
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interno.add_child(nome)
	var dati: HBoxContainer = HBoxContainer.new()
	dati.alignment = BoxContainer.ALIGNMENT_CENTER
	var ruolo: Label = TemaPixel.etichetta(Overall.POS_NAME[Overall.pos_of(p)], 14, TemaPixel.MUTE)
	dati.add_child(ruolo)
	dati.add_child(CartaGiocatore.bollo_ovr(int(p["ovr"]), 10))
	interno.add_child(dati)
	var stato: Label = TemaPixel.etichetta("Titolare" if titolare else "Riserva", 15, TemaPixel.ACCENT if titolare else TemaPixel.MUTE)
	stato.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interno.add_child(stato)
	if Js.vero(p.get("isNew")):
		var nuovo: Label = TemaPixel.etichetta("NEW", 11, TemaPixel.GOOD)
		nuovo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		interno.add_child(nuovo)
	var b: SchedaScelta = SchedaScelta.new(interno, "", Vector2(8, 6), 34)
	b.name = "carta_%d" % i
	if vista == "carte":
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size.x = 112
	var bordo: Color = TemaPixel.ACCENT if titolare else TemaPixel.BORDO
	for modo in ["normal", "hover", "pressed"]:
		var sfondo: Color = TemaPixel.CHIP if modo == "normal" else TemaPixel.CHIP.lightened(0.08)
		b.add_theme_stylebox_override(modo, TemaPixel.riquadro(sfondo, bordo, 2))
	_senza_tocco(interno)
	b.pressed.connect(func() -> void:
		if Js.vero(p.get("isNew")):
			p["isNew"] = false
			salva_e_continua(UtApp.salva, func() -> void:
				_mostra()
				_dettaglio(i))
		else:
			_dettaglio(i))
	return b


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
	var parte: bool = (ut["sel"] as Array).has(i)
	var titolare: Button = _azione(f.comandi, "Titolare" if parte else "Riserva", "acceso" if parte else "sec")
	titolare.tooltip_text = Traduttore.tr_testo("Togli dai titolari" if parte else "Metti tra i titolari")
	titolare.name = "titolare"
	titolare.pressed.connect(func() -> void:
		_msg = UltimateTeam.titolare(ut, i)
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
