class_name SchermataUtEquipaggiamento
extends GuscioSchermata
## Il manichino di Ultimate Team mostra i sei accessori e permette di scegliere la rarità da indossare.

const EQ_SIDE: Array = [["coach", "band", "glove"], ["prep", "drink", "boot"]]   # a sinistra e a destra del manichino
const FONDO_POSTO: Color = Color("#3a5374")
const COLORI_NOMI: Dictionary = {"#2f7bff": "blu", "#e8383d": "rosso", "#ff8a1f": "arancione", "#2fbf5a": "verde", "#9be22d": "verde lime", "#ffd23f": "giallo", "#8a4dff": "viola", "#f2f5fa": "bianco", "#8d97ab": "grigio", "#101827": "nero"}

var _sel: String = "boot"
var _msg: String = ""
var _scorri: ScrollContainer


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("Equipaggiamento", UtApp.casa())
	_carica()


func _carica() -> void:
	if ArchivioUt.aggiorna_cosmetici(UtApp.ut) != OK:
		errore_archivio(_carica, true, func() -> void: Navigazione.apri(UtApp.casa()))
		return
	_mostra()


func _mostra() -> void:
	var posizione: int = _scorri.scroll_vertical if is_instance_valid(_scorri) else 0
	svuota()
	var ut: Dictionary = UtApp.ut
	var e: Dictionary = ut["eq"]
	var b: Dictionary = EquipaggiamentoUt.eq_bonus(e)
	var parti: Array = []
	for k in Overall.SHOW:
		if b.has(k):
			parti.append("%s +%d" % [Traduttore.tr_testo(Overall.LBL[k]), int(b[k])])
	var info: Label = TemaPixel.etichetta("Bonus a tutta la squadra: %s · %s %d" % [" · ".join(parti) if not parti.is_empty() else "nessun accessorio: li trovi nei pacchetti equipaggiamento", TraduzioneGioco.MONETA, int(ut["coins"])], 15, TemaPixel.MUTE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(info)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 10)
	corpo.add_child(riga)
	# il manichino con i sei posti attorno (.eqdoll)
	var manichino: PanelContainer = _riquadro()
	manichino.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	riga.add_child(manichino)
	var attorno: HBoxContainer = HBoxContainer.new()
	attorno.add_theme_constant_override("separation", 8)
	manichino.add_child(attorno)
	var man: ManichinoUt = ManichinoUt.new()
	man.name = "manichino_ut"
	if e["skin"] != "blu":
		man.divisa_campo = Stadio.divisa_ut(e)
	man.on = e["on"]
	# Il manichino fisso deve stare anche nel paesaggio più basso, con i margini di sicurezza.
	var altezza_utile: float = get_viewport_rect().size.y - Layout.margine("top") - Layout.margine("bottom")
	var compatto: bool = altezza_utile < 350.0
	man.custom_minimum_size = Vector2(112, 162 if compatto else 224)
	attorno.add_child(_posti(e, EQ_SIDE[0], compatto))
	attorno.add_child(man)
	attorno.add_child(_posti(e, EQ_SIDE[1], compatto))
	_scorri = ScrollContainer.new()
	_scorri.name = "scorri_accessori"
	_scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga.add_child(_scorri)
	var lato: VBoxContainer = VBoxContainer.new()
	lato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lato.add_theme_constant_override("separation", 10)
	_scorri.add_child(lato)
	# la rarita' da indossare per il posto scelto (.eqpick)
	var it_s: Dictionary = EquipaggiamentoUt.eq_item(_sel)
	var col: VBoxContainer = _blocco(lato, "%s · %s" % [it_s["n"], Overall.LBL[it_s["st"]]])
	var rs: HFlowContainer = HFlowContainer.new()
	rs.add_theme_constant_override("h_separation", 8)
	rs.add_theme_constant_override("v_separation", 6)
	col.add_child(rs)
	var cur: Variant = e["on"].get(_sel)
	for r in 3:
		rs.add_child(_rarita(e, it_s, r, cur != null and int(cur) == r))
	if cur != null:
		var off: Button = TemaPixel.pulsante("Togli", "sec")
		off.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		off.pressed.connect(func() -> void:
			e["on"].erase(_sel)
			_msg = "Hai tolto: %s." % it_s["n"]
			salva_e_continua(UtApp.salva, _mostra))
		col.add_child(off)
	if e["skin_own"].has("colori"):
		_colori_divisa(lato, e)
	if _msg != "":
		var m2: Label = TemaPixel.etichetta(_msg, 15, TemaPixel.GOOD)
		m2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(m2)
	_scorri.set_deferred("scroll_vertical", posizione)


func _riquadro() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, Color.BLACK, 3, Vector2(8, 8)))
	return p


## PWA: .eqpick e .eqkit, col titolo giallo a pixel (.eqph).
func _blocco(dove: VBoxContainer, titolo: String) -> VBoxContainer:
	var p: PanelContainer = _riquadro()
	dove.add_child(p)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var t: Label = TemaPixel.etichetta(titolo, 10, TemaPixel.ACCENT)
	t.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.uppercase = true
	v.add_child(t)
	return v


## Una scheda con icona, nome e riga sotto (un posto o una rarita'); il bordo e' del colore della rarita', quella scelta ha il bordo giallo.
func _scheda(nome: String, icona: IconaAccessorio, titolo: String, sotto: String, bordo: Color, scelta: bool, altezza: float) -> SchedaScelta:
	var interno: HBoxContainer = HBoxContainer.new()
	interno.add_theme_constant_override("separation", 6)
	var b: SchedaScelta = SchedaScelta.new(interno, "", Vector2(6, 5), altezza)
	b.name = nome
	var fondo: Color = Color("#425e86") if scelta else FONDO_POSTO
	for stato in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(stato, TemaPixel.riquadro(fondo, TemaPixel.ACCENT if scelta else bordo, 3, Vector2.ZERO))
	interno.add_child(icona)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", -2)
	testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interno.add_child(testi)
	var piu_lunga: int = 0
	for parola in Traduttore.tr_testo(titolo).split(" "):
		piu_lunga = maxi(piu_lunga, parola.length())
	var corpo: int = 15 if piu_lunga <= 8 else 12   # «Preparatore» non ci sta a 15: si rimpicciolisce invece di spezzarsi a meta' parola
	for pezzo in [[titolo, corpo, TemaPixel.INK], [sotto, 12, RiquadriCasa.PICCOLA]]:
		var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], pezzo[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		testi.add_child(l)
	return b


## Una colonna di tre posti accanto al manichino (.eqslots).
func _posti(e: Dictionary, chiavi: Array, compatto: bool) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.custom_minimum_size = Vector2(122, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5 if compatto else 8)
	for k in chiavi:
		var it: Dictionary = EquipaggiamentoUt.eq_item(k)
		var r: Variant = e["on"].get(k)
		var rar: int = int(r) if r != null else -1
		var sotto: String = ("+%d %s" % [int(EquipaggiamentoUt.EQ_PLUS[rar]), Overall.LBL[it["st"]]]) if rar >= 0 else ("%s · vuoto" % Overall.LBL[it["st"]])
		var bordo: Color = Color(str(ManichinoUt.COLORI_RARITA[rar])) if rar >= 0 else Color("#405b82")
		var b: SchedaScelta = _scheda("posto_%s" % k, IconaAccessorio.new(k, rar, 25.0 if compatto else 30.0), str(it["n"]), sotto, bordo, k == _sel, 47.0 if compatto else 58.0)
		var chiave: String = k
		b.pressed.connect(func() -> void:
			_sel = chiave
			_msg = ""
			_mostra())
		v.add_child(b)
	return v


## Una delle tre rarita' del posto scelto (.eqr): indossata, da equipaggiare o ancora da trovare.
func _rarita(e: Dictionary, it: Dictionary, r: int, indossata: bool) -> SchedaScelta:
	var ha: bool = EquipaggiamentoUt.eq_has(e, _sel, r)
	var rar: Array = EquipaggiamentoUt.EQ_RAR[r]
	var sotto: String = "+%d · %s" % [int(EquipaggiamentoUt.EQ_PLUS[r]), "indossato" if indossata else ("equipaggia" if ha else "da trovare")]
	var b: SchedaScelta = _scheda("rarita_%d" % r, IconaAccessorio.new(_sel, r if ha else -1, 24.0), str(rar[0]), sotto, Color(str(ManichinoUt.COLORI_RARITA[r])) if ha else Color("#405b82"), indossata, 46.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 98.0
	b.disabled = not ha
	if not ha:
		b.modulate.a = 0.45
	b.pressed.connect(func() -> void:
		e["on"][_sel] = r
		_msg = "%s %s: +%d %s a tutta la squadra." % [it["n"], str(rar[0]).to_lower(), int(EquipaggiamentoUt.EQ_PLUS[r]), Overall.LBL[it["st"]]]
		salva_e_continua(UtApp.salva, _mostra))
	return b


func _colori_divisa(lato: VBoxContainer, e: Dictionary) -> void:
	var col: VBoxContainer = _blocco(lato, "Colori divisa")
	col.get_parent().name = "colori_divisa"
	if e["skin"] == "blu":
		var indossa: Button = TemaPixel.pulsante("Indossa", "sec")
		indossa.pressed.connect(func() -> void:
			if EquipaggiamentoUt.scegli_skin(e, "colori"):
				salva_e_continua(UtApp.salva, _mostra))
		col.add_child(indossa)
	col.add_child(_riga_colori(e, "s", "Maglia"))
	if str(e["kit"]["m"]) != "uni":
		col.add_child(_riga_colori(e, "b", "Secondo colore della maglia"))
	var pat: HFlowContainer = HFlowContainer.new()
	pat.add_theme_constant_override("h_separation", 4)
	for m in EquipaggiamentoUt.EQ_KIT_PAT:
		var bm: Button = TemaPixel.pulsante(str(m[1]), "acceso" if e["kit"]["m"] == m[0] else "sec")
		bm.add_theme_font_size_override("font_size", 14)
		bm.pressed.connect(func() -> void:
			e["kit"]["m"] = m[0]
			if e["skin"] == "blu":
				EquipaggiamentoUt.scegli_skin(e, "colori")
			salva_e_continua(UtApp.salva, _mostra))
		pat.add_child(bm)
	col.add_child(TemaPixel.etichetta("Motivo della maglia", 14, TemaPixel.MUTE))
	col.add_child(pat)
	col.add_child(_riga_colori(e, "p", "Pantaloncini"))
	col.add_child(_riga_colori(e, "c", "Calzettoni"))
	if EquipaggiamentoUt.EQ_KIT_HOT.has(e["kit"]["s"]):
		var h: Label = TemaPixel.etichetta("La divisa avversaria si adatta ai tuoi colori.", 14, TemaPixel.MUTE)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(h)


func _riga_colori(e: Dictionary, z: String, nome: String) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_child(TemaPixel.etichetta(nome, 14, TemaPixel.MUTE))
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 4)
	r.add_theme_constant_override("v_separation", 4)
	for c in EquipaggiamentoUt.EQ_KIT_COL:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(29, 28)
		b.tooltip_text = Traduttore.tr_testo(str(COLORI_NOMI.get(c, "")))
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(c)
		sb.set_border_width_all(4 if e["kit"][z] == c else 2)
		sb.border_color = TemaPixel.ACCENT if e["kit"][z] == c else Color.BLACK
		for s in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(s, sb)
		b.pressed.connect(func() -> void:
			e["kit"][z] = c
			if e["skin"] == "blu":
				EquipaggiamentoUt.scegli_skin(e, "colori")
			salva_e_continua(UtApp.salva, _mostra))
		r.add_child(b)
	v.add_child(r)
	return v
