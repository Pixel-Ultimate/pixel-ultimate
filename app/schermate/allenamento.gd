class_name SchermataAllenamento
extends Control
## Il campo di allenamento (PWA: schermata «school», renderSchool in 40-modalita/02-campo-allenamento.js): sette lezioni sul campo, allenamento libero, quattro sfide di abilita' con
## medaglie. Provvisoria (tappa M6 la porta ai componenti definitivi). I progressi stanno in user://allenamento.json (Allenamento.progressi).


## Il tasto Indietro di Android fa quello che fa «‹ Indietro».
var _indietro: Button = null


func indietro_android() -> bool:
	if _indietro == null:
		return false
	_indietro.pressed.emit()
	return true


func _ready() -> void:
	Allenamento.carica()
	add_child(SfondoSchermata.new())
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(m)
	add_child(m)
	var esterno: VBoxContainer = VBoxContainer.new()
	esterno.add_theme_constant_override("separation", 6)
	m.add_child(esterno)
	var testa: HBoxContainer = HBoxContainer.new()
	var indietro: Button = TemaPixel.pulsante("‹ Indietro", "sec")
	indietro.pressed.connect(func() -> void: Navigazione.apri("res://app/main.tscn"))
	_indietro = indietro
	testa.add_child(indietro)
	var t: Label = TemaPixel.titolo("Allenamento")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(t)
	esterno.add_child(testa)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esterno.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	_lezioni(col)
	_libero(col)
	_sfide(col)



func _scheda(dove: VBoxContainer, titolo: String, testo: String) -> VBoxContainer:
	var p: PanelContainer = TemaPixel.pannello()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	v.add_child(TemaPixel.intestazione(titolo, 24))
	if testo != "":
		var l: Label = TemaPixel.etichetta(testo, 16, TemaPixel.MUTE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	dove.add_child(p)
	return v


func _avvia(genere: String, lezione: int = 0) -> void:
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		PartitaApp.allenamento_cfg = {"genere": genere, "lezione": lezione}
		PartitaApp.veloce = {}
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1)


func _lezioni(dove: VBoxContainer) -> void:
	var n: int = Allenamento.LEZIONI.size()
	var fatte: int = Allenamento.fatte()
	var v: VBoxContainer = _scheda(dove, "Lezioni sul campo", "Impara lancio, taglio e difesa in sette esercizi. Puoi riprendere da dove hai lasciato o scegliere una lezione.")
	v.add_child(TemaPixel.etichetta("Lezioni superate: %d/%d" % [fatte, n], 18, TemaPixel.GOOD))
	var testo: String = "Ripeti le lezioni" if fatte >= n else ("Riprendi: lezione %d" % (fatte + 1) if fatte > 0 else "Inizia la prima lezione")
	var b: Button = TemaPixel.pulsante(testo, "go")
	var da: int = fatte if (fatte > 0 and fatte < n) else 0
	b.pressed.connect(func() -> void: _avvia("tut", da))
	v.add_child(b)
	var obiettivo: Label = TemaPixel.etichetta(str(Allenamento.LEZIONI[da]["g"]), 16, TemaPixel.ACCENT)
	obiettivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(obiettivo)
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for i in n:
		var lb: Button = TemaPixel.pulsante(("✓ " if i < fatte else "") + str(Allenamento.LEZIONI[i]["t"]), "sec")
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.tooltip_text = str(Allenamento.LEZIONI[i]["g"])
		lb.pressed.connect(func() -> void: _avvia("tut", i))
		g.add_child(lb)
	v.add_child(g)


func _libero(dove: VBoxContainer) -> void:
	var v: VBoxContainer = _scheda(dove, "Allenamento libero", "Nessun punteggio e nessun cronometro: si riparte da fermo dopo ogni meta o turnover, con l’energia sempre piena.")
	var righe: Array = [["side", [["att", "Attacco"], ["def", "Difesa"]]], ["def", [["off", "Senza avversari"], ["mark", "Solo il marcatore"], ["on", "Difesa completa"]]]]
	var tutti: Dictionary = {}
	for r in righe:
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var bs: Array = []
		for voce in r[1]:
			var b: Button = TemaPixel.pulsante(str(voce[1]), "sec")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void:
				Allenamento.libero[r[0]] = voce[0]
				_colora(tutti))
			h.add_child(b)
			bs.append([b, r[0], voce[0]])
		tutti[r[0]] = bs
		v.add_child(h)
	_colora(tutti)
	var go: Button = TemaPixel.pulsante("Entra in campo", "go")
	go.pressed.connect(func() -> void: _avvia("free"))
	v.add_child(go)


func _colora(tutti: Dictionary) -> void:
	for k in tutti:
		for e in tutti[k]:
			TemaPixel.stile_pulsante(e[0], "acceso" if Allenamento.libero[e[1]] == e[2] else "sec")


func _sfide(dove: VBoxContainer) -> void:
	var v: VBoxContainer = _scheda(dove, "Sfide di abilità", "")
	for k in Allenamento.SFIDE:
		var c: Dictionary = Allenamento.SFIDE[k]
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 10)
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(TemaPixel.etichetta(str(c["name"]), 22, TemaPixel.INK))
		var d: Label = TemaPixel.etichetta(str(c["txt"]), 15, TemaPixel.MUTE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(d)
		var best: Variant = Allenamento.progressi["best"].get(k)
		var rec: String = "Mai provata" if best == null else "Record %d · %s" % [int(best), Allenamento.MEDAGLIE[Allenamento.medaglia(c, int(best))]]
		col.add_child(TemaPixel.etichetta("%s · bronzo %d, argento %d, oro %d" % [rec, c["medal"][0], c["medal"][1], c["medal"][2]], 15, TemaPixel.ACCENT))
		riga.add_child(col)
		var b: Button = TemaPixel.pulsante("Gioca", "go")
		b.pressed.connect(func() -> void: _avvia(k))
		riga.add_child(b)
		v.add_child(riga)
