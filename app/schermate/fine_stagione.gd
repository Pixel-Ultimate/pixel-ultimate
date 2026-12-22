class_name SchedaFineStagione
extends RefCounted
## La scheda di fine stagione in cima alla Lega, una sola per tutti i campionati. PWA: endSeasonHTML(o) (50-schermate/25-fine-stagione.js).
## Com'e' andata (titolo e pastiglie), il grande tasto per ripartire (o per l'EUCF), poi i premi e la squadra ideale dietro una riga che si apre.


## `ridisegna` si chiama dopo che e' partita la stagione nuova o l'EUCF. Sotto la scheda: la spiegazione della «i» e i premi, che si aprono sul posto.
static func pulsante_avanti(sv: StatoCarriera, ridisegna: Callable) -> Button:
	var europa: bool = Eucf.eu_before_new_season(sv)
	var avanti: Button = TemaPixel.pulsante(("Vai all’EUCF" if Eucf.eu_active(sv) else "Gioca l’EUCF") if europa else "Inizia la nuova stagione", "go")
	avanti.name = "avanti"
	avanti.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	avanti.custom_minimum_size.y = 54.0
	avanti.add_theme_font_size_override("font_size", 23)
	avanti.pressed.connect(func() -> void:
		avanti.disabled = true   # un solo tocco: la nuova stagione richiede qualche istante
		if europa:
			Eucf.open_season_europe(sv, CarrieraApp.ctx)
		else:
			if not await CarrieraApp.nuova_stagione(avanti.get_tree()):
				if is_instance_valid(avanti):
					avanti.disabled = false
				return
			CarrieraApp.messaggio = "Comincia la stagione %d." % sv.season
		CarrieraApp.salva()
		if is_instance_valid(avanti) and avanti.is_inside_tree():
			ridisegna.call())
	return avanti


static func crea(sv: StatoCarriera, _ridisegna: Callable) -> VBoxContainer:
	var nx: Dictionary = sv.d["next"]
	var storia: Array = sv.d.get("hist", [])
	var hx: Variant = storia[0] if not storia.is_empty() else null
	var europa: bool = Eucf.eu_before_new_season(sv)
	var usa: bool = Mondo.is_us(sv)
	var titolo_lega: String = StagioneUsa.conf_name(str(sv.d["us"]["cf"])) if usa else str(Campionato.SERIES_NAME.get(sv.sr, ""))   # PWA: o.awTitle, o.rl
	var tutto: VBoxContainer = VBoxContainer.new()
	tutto.name = "fine_stagione"
	tutto.add_theme_constant_override("separation", 8)
	var p: PanelContainer = PanelContainer.new()
	var vinta: bool = Js.vero(nx.get("tit"))
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#2a2410") if vinta else Color("#304564"), TemaPixel.ACCENT if vinta else Color.BLACK, 3, Vector2(10, 4))
	p.add_theme_stylebox_override("panel", stile)
	if not vinta:   # .endc: senza titolo solo il bordo sinistro e' oro
			p.draw.connect(func() -> void: p.draw_rect(Rect2(0, 0, 3, p.size.y), TemaPixel.ACCENT))
	tutto.add_child(p)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 16)
	p.add_child(riga)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(col)
	var occhiello: Label = _testo("Stagione %d conclusa · %s" % [sv.season, titolo_lega], 16, Color("#d1deec"))
	occhiello.uppercase = true
	col.add_child(occhiello)
	col.add_child(_testo(str(nx.get("short", "")).replace(" Per la prossima stagione si sblocca il Campionato europeo.", ""), 24, TemaPixel.ACCENT))
	var pastiglie: HFlowContainer = HFlowContainer.new()
	pastiglie.add_theme_constant_override("h_separation", 6)
	pastiglie.add_theme_constant_override("v_separation", 6)
	col.add_child(pastiglie)
	if Js.vero(nx.get("rank")):
		pastiglie.add_child(_pastiglia("Conference" if usa else "Classifica", Traduttore.posto(int(nx["rank"])), TemaPixel.INK))
	if Js.vero(nx.get("qual")):
		pastiglie.add_child(_pastiglia("Qualificazione", "EUCF", TemaPixel.GOOD))
	if nx.get("prize") != null:
		pastiglie.add_child(_pastiglia("Premio", "+%d crediti" % int(nx["prize"]), TemaPixel.INK))
		if sv.d.get("obj") is Dictionary:
			var preso: bool = Js.vero(nx.get("objOk"))
			pastiglie.add_child(_pastiglia("Sponsor", ("+%d crediti" % int(nx.get("objPay", sv.d["obj"]["reward"]))) if preso else "nessun bonus", TemaPixel.GOOD if preso else Color("#ff9a8a")))
	pastiglie.add_child(_pastiglia("Saldo attuale", "%d crediti" % int(Js.arrotonda(float(sv.cash))), TemaPixel.INK))
	var destra: VBoxContainer = VBoxContainer.new()
	destra.custom_minimum_size.x = 220.0
	destra.alignment = BoxContainer.ALIGNMENT_CENTER
	destra.add_theme_constant_override("separation", 6)
	riga.add_child(destra)
	if hx is Dictionary and Js.vero(hx.get("mvp")):
		var mvp := _pastiglia("MVP", "%s (%s)" % [hx["mvp"], Traduttore.tr_testo(str(hx.get("mvpS", "")))], TemaPixel.INK)
		var valore: Label = mvp.get_child(0).get_child(1)
		valore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		destra.add_child(mvp)
	var nota: HBoxContainer = HBoxContainer.new()
	nota.alignment = BoxContainer.ALIGNMENT_CENTER
	nota.add_theme_constant_override("separation", 6)
	destra.add_child(nota)
	var detto: Label = _testo("Concludi l’EUCF per iniziare il prossimo campionato." if europa else "Tutti invecchiano di un anno", 16, Color("#d1deec"))
	detto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nota.add_child(detto)
	if not europa:
		var i: Button = TemaPixel.pulsante("i", "sec")
		i.name = "info_fine"
		i.add_theme_font_size_override("font_size", 14)
		i.custom_minimum_size = Vector2(24, 0)
		nota.add_child(i)
		var spiegazione: VBoxContainer = VBoxContainer.new()
		spiegazione.visible = false
		spiegazione.add_child(_testo("La rosa torna in piena forma. Le giornate senza partita diventano allenamenti e in Posta trovi i maggiori progressi dell’estate.", 16, TemaPixel.MUTE))
		spiegazione.add_child(_testo("Tutti invecchiano di un anno e il mercato si rinnova.", 16, TemaPixel.MUTE))
		tutto.add_child(spiegazione)
		i.pressed.connect(func() -> void: spiegazione.visible = not spiegazione.visible)
	if hx is Dictionary and ha_premi(hx):
		tutto.add_child(premi(hx, titolo_lega, "Premi e squadra ideale"))
	return tutto


static func ha_premi(stagione: Dictionary) -> bool:
	return not (stagione.get("aw", []) as Array).is_empty() or not (stagione.get("best7", []) as Array).is_empty()


## PWA: .endtog. I premi si aprono sul posto. L’archivio costruisce le carte solo quando si apre una stagione.
static func premi(stagione: Dictionary, titolo_lega: String, titolo: String) -> VBoxContainer:
	var gruppo: VBoxContainer = VBoxContainer.new()
	var riga: Button = TemaPixel.pulsante(titolo, "sec")
	riga.name = "premi_stagione"
	riga.alignment = HORIZONTAL_ALIGNMENT_LEFT
	riga.add_theme_font_size_override("font_size", 20)
	var segno: Label = TemaPixel.etichetta("▼", 19, TemaPixel.ACCENT)
	segno.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	segno.offset_left = -26.0
	segno.offset_right = -12.0
	segno.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(segno)
	var chiusa: StyleBoxFlat = TemaPixel.riquadro(Color("#304564"), Color.BLACK, 3, Vector2(12, 7))
	var aperta: StyleBoxFlat = TemaPixel.riquadro(Color("#304564"), TemaPixel.ACCENT, 3, Vector2(12, 7))
	for stato in ["normal", "hover", "pressed"]:
		riga.add_theme_stylebox_override(stato, chiusa)
	gruppo.add_child(riga)
	var elenco: VBoxContainer = VBoxContainer.new()
	elenco.visible = false
	elenco.add_theme_constant_override("separation", 10)
	gruppo.add_child(elenco)
	riga.pressed.connect(func() -> void:
		if elenco.get_child_count() == 0:
			_contenuto_premi(elenco, stagione, titolo_lega)
		elenco.visible = not elenco.visible
		segno.text = "▲" if elenco.visible else "▼"
		for stato in ["normal", "hover", "pressed"]:
			riga.add_theme_stylebox_override(stato, aperta if elenco.visible else chiusa))
	return gruppo


static func _contenuto_premi(elenco: VBoxContainer, stagione: Dictionary, titolo_lega: String) -> void:
	var awards: Array = stagione.get("aw", [])
	if not awards.is_empty():
		elenco.add_child(_testo("Premi della stagione · %s" % titolo_lega, 21, TemaPixel.ACCENT))
		var altri: HFlowContainer = _griglia()
		for a in awards:
			var mvp: bool = a["k"] == PremiStagione.AW_LIST[0]
			var colore: Color = TemaPixel.ACCENT if mvp or Js.vero(a.get("mine")) else TemaPixel.INTESTAZIONE
			var carta: PanelContainer = _carta("#373129" if mvp else "#263953", colore, 280)
			var col: VBoxContainer = _colonna(carta)
			col.add_child(_testo(str(a["k"]), 14, colore))
			col.add_child(_nome(str(a["name"]), 25 if mvp else 20, TemaPixel.INK, a["k"] != PremiStagione.AW_LIST[6]))
			col.add_child(_club(str(a["team"]), 17 if mvp else 13))
			if not str(a.get("txt", "")).is_empty():
				col.add_child(_testo(str(a["txt"]), 14, TemaPixel.MUTE))
			if mvp:
				elenco.add_child(carta)
			else:
				carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				altri.add_child(carta)
		if altri.get_child_count() > 0:
			elenco.add_child(altri)
	var migliori: Array = stagione.get("best7", [])
	if not migliori.is_empty():
		elenco.add_child(_squadra_ideale(migliori))


static func _squadra_ideale(migliori: Array) -> PanelContainer:
	var campo: PanelContainer = _carta("#193b39", Color("#609b8b"), 0)
	var dentro: VBoxContainer = _colonna(campo)
	var titolo: Label = _testo("Squadra ideale", 23, TemaPixel.ACCENT)
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(titolo)
	for handler: bool in [true, false]:
		var linea: HFlowContainer = _griglia()
		linea.alignment = FlowContainer.ALIGNMENT_CENTER
		for q: Dictionary in migliori:
			if (q.get("pos") == "H") != handler:
				continue
			var colore: Color = Color("#99dfd4") if handler else Color("#ffcf83")
			var carta: PanelContainer = _carta("#234f49", TemaPixel.ACCENT if Js.vero(q.get("mine")) else colore, 162)
			carta.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var col: VBoxContainer = _colonna(carta)
			var stemma: StemmaClub = StemmaClub.new(str(q["team"]), 30)
			stemma.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(stemma)
			var nome: Label = _nome(str(q["name"]), 17, TemaPixel.INK)
			nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(nome)
			var club: Label = _nome(str(q["team"]), 12, TemaPixel.MUTE)
			club.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(club)
			var ruolo: Label = _testo(Overall.POS_NAME.get(q.get("pos"), ""), 13, colore)
			ruolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(ruolo)
			linea.add_child(carta)
		if linea.get_child_count() > 0:
			dentro.add_child(linea)
	return campo


static func _griglia() -> HFlowContainer:
	var griglia: HFlowContainer = HFlowContainer.new()
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 8)
	return griglia


static func _carta(sfondo: String, bordo: Color, larghezza: int) -> PanelContainer:
	var carta: PanelContainer = PanelContainer.new()
	carta.custom_minimum_size.x = larghezza
	carta.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(sfondo), bordo, 2, Vector2(10, 7)))
	return carta


static func _colonna(carta: PanelContainer) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	carta.add_child(col)
	return col


static func _nome(testo: String, dim: int, colore: Color, nome_proprio: bool = true) -> Label:
	var l: Label = _testo(testo, dim, colore)
	if nome_proprio:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


static func _club(nome: String, dim: int) -> HBoxContainer:
	var l: Label = _nome(nome, dim, TemaPixel.MUTE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return StemmaClub.accanto(nome, dim + 6, l)


static func _testo(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _pastiglia(chiave: String, valore: String, colore: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#1d293c"), Color.BLACK, 2, Vector2(8, 2)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	var k: Label = TemaPixel.etichetta(chiave, 15, Color("#d1deec"))
	k.uppercase = true
	v.add_child(k)
	var cifra: Label = TemaPixel.etichetta(valore, 19, colore)
	cifra.autowrap_mode = TextServer.AUTOWRAP_OFF   # nella riga che va a capo un testo «a capo» si ridurrebbe a una lettera per riga
	v.add_child(cifra)
	return p
