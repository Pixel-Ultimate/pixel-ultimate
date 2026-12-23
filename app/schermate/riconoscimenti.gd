class_name SchermataRiconoscimenti
extends GuscioSchermata
## I Riconoscimenti dal titolo: a sinistra il campionato scelto nelle linguette (all'apertura quello della carriera in corso), a destra il podio dell'EUCF; colonne: la
## difficolta' della carriera. Poi Ultimate Team (primi 10 del mese) e Altro (assegnati dall'amministratore). PWA: renderRic, ricOpen, ricClose (34-riconoscimenti.js).

const LATO: int = 54   # il badge a schermo (PWA: 54px sugli schermi bassi)

var scheda: String = "IT"
var scelto: String = ""
var registro: Dictionary = {}
var premi: Dictionary = {}
var _sotto: Label
var _gruppi: HFlowContainer
var _linguette: HFlowContainer
var _griglia: HFlowContainer
var _info: Label
var _codice_premi: VBoxContainer
var _campo_codice: LineEdit
var _copia_codice: Button
var _scorri: ScrollContainer
var _cornice: MarginContainer


func _ready() -> void:
	registro = RegistroRiconoscimenti.carica()
	premi = PremiApp.stato()
	var lk: Variant = CarrieraApp.sv.d.get("lk") if CarrieraApp.attiva() else null
	scheda = str(lk) if Riconoscimenti.campionati().any(func(l: Dictionary) -> bool: return l["k"] == lk) else "IT"
	var testi: VBoxContainer = costruisci_finestra("Riconoscimenti", "res://app/main.tscn")
	_sotto = TemaPixel.etichetta("", 17, TemaPixel.MUTE)
	_sotto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testi.add_child(_sotto)
	_gruppi = HFlowContainer.new()   # Open, Women, Mixed, Ultimate Team, Altro
	_gruppi.add_theme_constant_override("h_separation", 3)
	_gruppi.add_theme_constant_override("v_separation", 3)
	corpo.add_child(_gruppi)
	_linguette = HFlowContainer.new()   # i campionati del gruppo scelto
	_linguette.add_theme_constant_override("h_separation", 3)
	_linguette.add_theme_constant_override("v_separation", 3)
	corpo.add_child(_linguette)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_scorri = scorri
	_cornice = MarginContainer.new()   # il margine sopra tiene il contenuto a meta' altezza quando avanza spazio
	_cornice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(_cornice)
	_griglia = HFlowContainer.new()
	_griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_griglia.alignment = FlowContainer.ALIGNMENT_CENTER
	_griglia.add_theme_constant_override("h_separation", 18)
	_cornice.add_child(_griglia)
	_info = TemaPixel.etichetta("", 16, Color("#c9d6ea"))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 40)
	corpo.add_child(_info)
	_codice_premi = VBoxContainer.new()
	corpo.add_child(_codice_premi)
	var riga_codice: HBoxContainer = HBoxContainer.new()
	riga_codice.add_theme_constant_override("separation", 8)
	riga_codice.add_child(TemaPixel.etichetta("Il tuo codice", 16, TemaPixel.MUTE))
	_campo_codice = LineEdit.new()
	_campo_codice.name = "codice_dispositivo"
	_campo_codice.editable = false
	_campo_codice.select_all_on_focus = true
	_campo_codice.expand_to_text_length = true
	_campo_codice.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	_campo_codice.add_theme_font_size_override("font_size", 16)
	riga_codice.add_child(_campo_codice)
	_copia_codice = TemaPixel.pulsante("Copia", "sec")
	_copia_codice.add_theme_font_size_override("font_size", 16)
	_copia_codice.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_campo_codice.text)
		_copia_codice.text = "Copiato")
	riga_codice.add_child(_copia_codice)
	_codice_premi.add_child(riga_codice)
	_codice_premi.add_child(TemaPixel.etichetta("Comunicalo a chi gestisce il gioco per ricevere i premi.", 16, TemaPixel.MUTE))
	mostra()
	_leggi_premi()


## PWA: ricOpen, premiSync(): se dal database arriva qualcosa di nuovo la schermata si ridisegna.
func _leggi_premi() -> void:
	if await PremiApp.sincronizza() and is_inside_tree():
		registro = RegistroRiconoscimenti.carica()
		premi = PremiApp.stato()
		mostra()


## PWA: ricClose. Quelli nuovi smettono di brillare quando li hai visti.
func _exit_tree() -> void:
	var r: Dictionary = RegistroRiconoscimenti.carica()
	if Riconoscimenti.segna_visti(r):
		RegistroRiconoscimenti.salva(r)
	PremiApp.visti()


## Il gruppo della scheda aperta: «open», «women», «mixed», oppure «UT» e «AL» (che non hanno campionati sotto).
func _gruppo_aperto() -> String:
	return scheda if scheda == "UT" or scheda == "AL" else Riconoscimenti.gruppo(scheda)


## I campionati di un gruppo, nell'ordine di Riconoscimenti.campionati().
func _campionati_del(gruppo: String) -> Array:
	return Riconoscimenti.campionati().filter(func(l: Dictionary) -> bool: return Riconoscimenti.gruppo(str(l["k"])) == gruppo)


## Quanti badge ha vinto un gruppo.
func _contati_gruppo(gruppo: String) -> int:
	var n: int = 0
	for l: Dictionary in _campionati_del(gruppo):
		n += _contati(l)
	return n


## Il pulsante di un gruppo: apre il primo campionato del gruppo (o la scheda di Ultimate Team o di Altro).
func _pulsante_gruppo(gruppo: String, nome: String) -> void:
	var n: int = _contati(Riconoscimenti.ut()) if gruppo == "UT" else (_contati(Riconoscimenti.altro()) if gruppo == "AL" else _contati_gruppo(gruppo))
	var b: Button = TemaPixel.pulsante(nome + (" %d" % n if n > 0 else ""), "acceso" if gruppo == _gruppo_aperto() else "sec")
	b.name = "gruppo_" + gruppo
	b.add_theme_font_size_override("font_size", 16)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 40
	var prima: String = gruppo if gruppo == "UT" or gruppo == "AL" else str(_campionati_del(gruppo)[0]["k"])
	b.pressed.connect(func() -> void:
		if gruppo != _gruppo_aperto():
			apri_scheda(prima))
	_gruppi.add_child(b)


## Quanti badge ci sono in una linguetta.
func _contati(l: Dictionary) -> int:
	if l["k"] == "AL":
		return Premi.quanti(premi)
	var n: int = 0
	for c in l["comps"]:
		if l["k"] == "UT":
			n += int((registro.get(c["k"], {}) as Dictionary).get("n", 0))
		else:
			n += Riconoscimenti.DIFFICOLTA.filter(func(d: String) -> bool: return registro.has(c["k"] + ":" + d)).size()
	return n


func apri_scheda(k: String) -> void:
	scheda = k
	scelto = ""
	mostra()


func scegli(id: String) -> void:
	scelto = id
	mostra()


## PWA: renderRic().
func mostra() -> void:
	_codice_premi.hide()
	_info.custom_minimum_size.y = 40
	for n in _gruppi.get_children() + _linguette.get_children() + _griglia.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	var vinti: int = registro.keys().filter(func(k: String) -> bool: return not Riconoscimenti.di_id(k).is_empty()).size()
	if scheda == "AL":
		_sotto.text = "Riconoscimenti speciali: li assegna chi gestisce il gioco al tuo profilo di Sfide online"
	elif scheda == "UT":
		_sotto.text = "Sfide online: i primi 10 della classifica di ogni mese (almeno %d partite giocate)" % ClassificaUt.UTO_SEASON_G
	else:
		_sotto.text = "%d su %d · per ogni campionato vinto un badge per difficoltà della carriera" % [vinti, Riconoscimenti.competizioni().size() * Riconoscimenti.DIFFICOLTA.size()]
	for g: Array in [["open", "Open"], ["women", "Women"], ["mixed", "Mixed"], ["UT", "Ultimate Team"], ["AL", "Altro"]]:
		_pulsante_gruppo(g[0], g[1])
	_linguette.visible = scheda != "UT" and scheda != "AL"
	for l in _campionati_del(_gruppo_aperto()):
		var n: int = _contati(l)
		var b: Button = TemaPixel.pulsante(str(l["name"]) + (" %d" % n if n > 0 else ""), "acceso" if l["k"] == scheda else "sec")
		b.add_theme_font_size_override("font_size", 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = l["k"]
		b.pressed.connect(func() -> void: apri_scheda(k))
		b.custom_minimum_size.y = 44
		if k != "UT" and k != "AL":   # i campionati hanno la loro bandiera dietro il nome; Ultimate Team e Altro restano pulsanti normali
			Bandiere.linguetta(b, k, k == scheda, 44.0)
		_linguette.add_child(b)
	if scheda == "AL":
		_mostra_altro()
	elif scheda == "UT":
		_mostra_ut()
	else:
		_mostra_campionato()
	_riempi.call_deferred()


## Con lo spazio avanzato i badge si distanziano e il contenuto scende a meta' altezza, invece di restare schiacciato in alto con il vuoto sotto.
func _riempi() -> void:
	await get_tree().process_frame
	if not is_inside_tree() or _scorri == null:
		return
	_cornice.add_theme_constant_override("margin_top", 0)
	var griglie: Array = _griglia.get_children().filter(func(n: Node) -> bool: return n is GridContainer)
	for g in griglie:
		(g as GridContainer).add_theme_constant_override("v_separation", 2)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var libero: float = _scorri.size.y - _cornice.get_combined_minimum_size().y
	if libero <= 8.0:
		return
	var righe: int = 1
	for g in griglie:
		righe = maxi(righe, ceili(float((g as GridContainer).get_child_count()) / float((g as GridContainer).columns)))
	var distanza: float = 2.0
	if righe > 1:
		distanza = clampf(2.0 + libero * 0.6 / float(righe - 1), 2.0, 30.0)
		for g in griglie:
			(g as GridContainer).add_theme_constant_override("v_separation", int(distanza))
		libero -= (distanza - 2.0) * float(righe - 1)
	_cornice.add_theme_constant_override("margin_top", int(clampf(libero * 0.4, 0.0, 60.0)))


func _mostra_campionato() -> void:
	var lega: Dictionary = {}
	for l in Riconoscimenti.campionati():
		if l["k"] == scheda:
			lega = l
	_blocco(str(lega["name"]), lega["comps"])
	var con_eucf: bool = RegolePwa.solo_pwa or Riconoscimenti.ha_eucf(scheda)   # i campionati USA non giocano l'EUCF (la PWA lo mostrava sempre)
	if con_eucf:
		_blocco("EUCF", Riconoscimenti.eu()["comps"])
	var c: Dictionary = Riconoscimenti.di_id(scelto) if scelto != "" else {}
	if c.is_empty():
		_info.text = "Conta la difficoltà minima della stagione. Sblocchi anche i livelli inferiori e, in EUCF, i gradini inferiori del podio." if con_eucf else "Conta la difficoltà minima della stagione. Sblocchi anche i livelli inferiori."
		return
	var d: String = scelto.get_slice(":", 1)
	var nome_d: String = Forza.CAR_DIFF[d]["name"]
	var w: Variant = registro.get(scelto)
	var testo: String
	if w is Dictionary:
		testo = "Ottenuto con %s nella stagione %d%s" % [w["t"], int(w["s"]), (" · " + data_lunga(int(w["at"]))) if Js.vero(w.get("at")) else ""]
	else:
		testo = "%s con una carriera a difficoltà %s." % [c["txt"], nome_d]
	_info.text = "%s · %s\n%s" % [c["name"], nome_d, testo]


func _blocco(titolo: String, comps: Array) -> void:
	var g: GridContainer = GridContainer.new()
	g.columns = 1 + Riconoscimenti.DIFFICOLTA.size()
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(TemaPixel.etichetta(titolo, 18, TemaPixel.ACCENT))
	for d in Riconoscimenti.DIFFICOLTA:
		var t: Label = TemaPixel.etichetta(str(Forza.CAR_DIFF[d]["name"]), 15, TemaPixel.INTESTAZIONE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(t)
	for c in comps:
		var nome: Label = TemaPixel.etichetta(str(c["short"]), 17)
		nome.custom_minimum_size = Vector2(70, 0)
		g.add_child(nome)
		for d in Riconoscimenti.DIFFICOLTA:
			var id: String = c["k"] + ":" + d
			var def: Dictionary = Riconoscimenti.def(c["k"])
			g.add_child(_badge(id, c["k"], d, "%s · %s%s" % [def["name"], Forza.CAR_DIFF[d]["name"], "" if registro.has(id) else " (da ottenere)"]))
	_griglia.add_child(g)


func _mostra_ut() -> void:
	var g: GridContainer = GridContainer.new()
	g.columns = (Riconoscimenti.ut()["comps"] as Array).size()
	g.add_theme_constant_override("h_separation", 18)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for c in Riconoscimenti.ut()["comps"]:
		var t: Label = TemaPixel.etichetta(str(c["short"]), 15, TemaPixel.MUTE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(t)
	for c in Riconoscimenti.ut()["comps"]:
		var w: Variant = registro.get(c["k"])
		var b: Button = _badge(c["k"], c["k"], "", str(c["name"]) + ("" if w is Dictionary else " (da ottenere)"), 64)
		if w is Dictionary and int(w.get("n", 0)) > 1:
			var x: Label = TemaPixel.etichetta("×%d" % int(w["n"]), 15, TemaPixel.ACCENT)
			x.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			x.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			x.grow_vertical = Control.GROW_DIRECTION_BEGIN
			b.add_child(x)
		g.add_child(b)
	_griglia.add_child(g)
	var c: Dictionary = Riconoscimenti.def(scelto)
	if c.is_empty():
		_info.text = "Tocca un badge per vedere come si ottiene. La classifica riparte ogni mese."
		return
	var w: Variant = registro.get(scelto)
	var testo: String
	if w is Dictionary:
		var mesi: Array = (w.get("m", []) as Array).map(func(s: String) -> String: return Traduttore.tr_testo(ClassificaUt.uto_season_name(s)))
		testo = ("Ottenuto %d volte: " % int(w["n"]) if int(w.get("n", 0)) > 1 else "Ottenuto a ") + ", ".join(mesi) + (" · " + str(w["t"]) if Js.vero(w.get("t")) else "")
	else:
		testo = "%s, con almeno %d partite nel mese." % [c["txt"], ClassificaUt.UTO_SEASON_G]
	_info.text = "%s\n%s" % [c["name"], testo]


## PWA: premiRender(). La divisa Oro Nero col manichino, lo Stadio d'Oro, i due badge e il codice da comunicare.
func _mostra_altro() -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var man: ManichinoUt = ManichinoUt.new()
	man.oro = true
	man.custom_minimum_size = Vector2(84, 148)
	man.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not Js.vero(premi.get("k")):
		man.modulate = Color(0.45, 0.45, 0.45)
	riga.add_child(man)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.custom_minimum_size.x = 250.0   # senza, la nota andava a capo ogni due parole
	col.add_child(TemaPixel.intestazione("Divisa Oro Nero", 17))
	if Js.vero(premi.get("k")):
		var addosso: bool = Premi.indossa_divisa(premi)
		col.add_child(_interruttore("indossa_oro", "Indossata" if addosso else "Indossa", addosso, func() -> void: PremiApp.vesti(not addosso)))
	else:
		col.add_child(TemaPixel.etichetta("Per i sostenitori", 14, TemaPixel.MUTE))
	col.add_child(TemaPixel.intestazione("Stadio d'Oro", 17))
	if Js.vero(premi.get("d")):
		var acceso: bool = Premi.stadio_acceso(premi)
		col.add_child(_interruttore("stadio_oro", "Acceso" if acceso else "Spento", acceso, func() -> void: PremiApp.accendi_stadio(not acceso)))
	else:
		col.add_child(TemaPixel.etichetta("Per i sostenitori", 14, TemaPixel.MUTE))
	var nota_campo: Label = TemaPixel.etichetta("In carriera, al posto del campo di livello 6", 15, TemaPixel.MUTE)
	nota_campo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota_campo)
	riga.add_child(col)
	_griglia.add_child(riga)
	for c in Riconoscimenti.altro()["comps"]:
		var v: VBoxContainer = VBoxContainer.new()
		v.add_child(_badge(c["k"], c["k"], "", str(c["name"]) + ("" if registro.has(c["k"]) else " (da ottenere)"), 80))
		var t: Label = TemaPixel.etichetta(str(c["short"]), 15, TemaPixel.MUTE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		_griglia.add_child(v)
	var c: Dictionary = Riconoscimenti.def(scelto)
	var testo: String = "La divisa vale in tutte le modalità: la indossa la tua squadra."
	if not c.is_empty():
		testo = "%s · %s" % [c["name"], "Ottenuto" if registro.has(scelto) else str(c["txt"]) + "."]
	var p: Dictionary = UtApp.online.profilo_per_premi()
	if p.is_empty():
		testo += "\nPer riceverli scegli il tuo nome in Ultimate Team › Sfide online e completa la squadra: qui comparirà il tuo codice."
	else:
		_campo_codice.text = Premi.codice(str(p["id"]))
		_copia_codice.text = "Copia"
		_codice_premi.show()
		_info.custom_minimum_size.y = 0
	_info.text = testo


func _interruttore(nome: String, testo: String, acceso: bool, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "acceso" if acceso else "sec")
	b.name = nome
	b.add_theme_font_size_override("font_size", 15)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func() -> void:
		azione.call()
		premi = PremiApp.stato()
		mostra())
	return b


## Un badge toccabile: il disegno a pixel, il bordo se e' scelto, il lampeggio se e' nuovo.
func _badge(id: String, comp: String, diff: String, descrizione: String, lato: int = LATO) -> Button:
	var b: Button = Button.new()
	b.name = "badge_" + id.replace(":", "_").replace(".", "_")
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = descrizione
	b.custom_minimum_size = Vector2(lato + 4, lato + 4)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var vuoto: StyleBox = StyleBoxEmpty.new()
	var bordo: StyleBox = TemaPixel.riquadro(Color(0, 0, 0, 0), TemaPixel.ACCENT, 2, Vector2.ZERO)
	for stato in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(stato, bordo if id == scelto else vuoto)
	var img: TextureRect = TextureRect.new()
	img.texture = ImageTexture.create_from_image(DisegnoBadge.immagine(comp, diff, not registro.has(id)))
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.offset_left = 2
	img.offset_top = 2
	img.offset_right = -2
	img.offset_bottom = -2
	b.add_child(img)
	var w: Variant = registro.get(id)
	if w is Dictionary and Js.vero(w.get("nw")):
		var lampo: Tween = img.create_tween().set_loops()
		lampo.tween_callback(func() -> void: img.modulate = Color(1.5, 1.5, 1.5)).set_delay(0.5)
		lampo.tween_callback(func() -> void: img.modulate = Color.WHITE).set_delay(0.5)
	b.pressed.connect(func() -> void: scegli(id))
	return b


## «30 novembre 2026» (PWA: toLocaleDateString con mese per esteso), nel fuso del telefono.
static func data_lunga(ms: int) -> String:
	var fuso: int = int(Time.get_time_zone_from_system()["bias"]) * 60
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(ms / 1000 + fuso)
	var mesi: Array = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]
	return "%d %s %d" % [d["day"], mesi[d["month"] - 1], d["year"]]
