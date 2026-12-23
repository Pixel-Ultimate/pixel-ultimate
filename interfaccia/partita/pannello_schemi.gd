class_name PannelloSchemi
extends RefCounted
## Il menu «Schemi»: intestazione col punteggio, una carta col disegnino per ogni schema, «Fatto» in basso. PWA: openSchemes e buildOpts (20-ui/08-schemi-fine-partita.js), #menu e .opt.

const COL_ATT: Color = Color("#2f7bff")
const COL_DEF: Color = Color("#ff4b4b")
const LARGA: float = 96.0   # PWA: #menu .opts, minmax(96px,1fr) sugli schermi bassi
const SPAZIO: float = 6.0


## `carriera`: gli schemi si sbloccano con l'analista e la scelta resta nel salvataggio (PWA: career = !QM.on && !G.drill && G.inMatch).
static func costruisci(p: PannelliPartita, da_timeout: bool, carriera: bool, prima_partita: bool = false) -> void:
	var g: StatoPartita = p.ses.sim.g
	var ruolo: String = "both"
	if da_timeout:
		ruolo = "att"   # il timeout cambia solo lo schema d'attacco
	elif g.in_match and g.mode == "ready":
		ruolo = "def" if int(g.pull_team) == 0 else "att"
	var vista: Vector2 = p.get_viewport_rect().size
	var largo: float = minf(800.0, vista.x - 28.0)
	largo = Layout.larghezza_finestra(largo, vista.x, TemaPixel.pannello_cornice())   # la stessa che usera' _apri: le colonne delle carte si contano su questa
	var col: VBoxContainer = p._apri("", "", largo)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 14)
	testa.add_child(TemaPixel.titolo_in_cima("Schemi", 20))
	var punti: Label = TemaPixel.etichetta(p._punteggio(), 12, Color.WHITE, true)
	punti.uppercase = true
	punti.autowrap_mode = TextServer.AUTOWRAP_OFF
	punti.clip_text = true
	punti.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	punti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	punti.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	testa.add_child(punti)
	col.add_child(testa)
	var stile: String = _stile_avversari(g)
	var nota: String = Traduttore.tr_testo("Timeout: il nuovo schema d'attacco vale da subito." if da_timeout else ("In questa meta difendi: scegli lo schema difensivo." if ruolo == "def" else ("In questa meta attacchi: scegli lo schema d'attacco." if ruolo == "att" else "Restano quelli scelti finché non li cambi.")))
	col.add_child(TemaPixel.fascia_riepilogo(_nota(nota if stile == "" else "%s %s" % [nota, Traduttore.tr_testo(stile)])))
	var tab: Dictionary = Dati.tabella("grafica")
	var livello: int = CarrieraApp.sv.staff_lv("ana") if carriera and CarrieraApp.attiva() else 0
	for lato in ["att", "def"]:
		if ruolo != "both" and ruolo != lato:
			continue
		var scelta := TemaPixel.intestazione("Attacco" if lato == "att" else "Difesa")
		col.add_child(scelta)
		var dettaglio := _nota("")
		dettaglio.add_theme_color_override("font_color", TemaPixel.ACCENT)
		var lista: Array = tab["schemi_att" if lato == "att" else "schemi_def"]
		if lato == "def" and g.opt.get("difesa_torneo", false):
			lista = lista.filter(func(o: Dictionary) -> bool: return o["id"] != "zone")
		var griglia: GridContainer = GridContainer.new()
		griglia.columns = clampi(int((largo - 32.0 + SPAZIO) / (LARGA + SPAZIO)), 2, lista.size())
		griglia.add_theme_constant_override("h_separation", int(SPAZIO))
		griglia.add_theme_constant_override("v_separation", int(SPAZIO))
		col.add_child(griglia)
		col.add_child(dettaglio)
		var carte: Dictionary = {}
		for o in lista:
			var lv: int = int(Tattica.SCHEME_LV[o["id"]])
			var chiuso: bool = carriera and lv > livello
			var b: Button = _carta(o, COL_ATT if lato == "att" else COL_DEF, "Richiede analista di livello %d" % lv if chiuso else str(o["desc"]), vista.y)
			b.disabled = chiuso
			if chiuso:
				b.modulate.a = 0.5
			_stile(b, g.sch[lato] == o["id"])
			carte[o["id"]] = b
			var id: String = o["id"]
			var quale: String = lato
			var testo: String = Traduttore.tr_testo(str(o["name"])) + "  ·  " + Traduttore.tr_testo(str(o["desc"]))
			if g.sch[lato] == id:
				dettaglio.text = testo
			b.pressed.connect(func() -> void:
				dettaglio.text = testo
				p.ses.comando("schema", [quale, id])
				if carriera and CarrieraApp.attiva():
					CarrieraApp.sv.d["scheme"] = g.sch.duplicate()
				for k in carte:
					_stile(carte[k], k == id))
			griglia.add_child(b)
	if prima_partita:   # PWA: #mTip
		col.add_child(_nota("Nelle prime partite il gioco si ferma per darti qualche consiglio. Apri la guida dal menu di pausa (II)."))
	var piede: HBoxContainer = HBoxContainer.new()
	piede.alignment = BoxContainer.ALIGNMENT_END
	var fatto: Button = TemaPixel.pulsante("Fatto", "go")
	fatto.custom_minimum_size = Vector2(145, 40)
	fatto.pressed.connect(p.chiudi_scelta.bind(fatto, da_timeout))
	piede.add_child(fatto)
	col.add_child(piede)


static func _nota(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _stile_avversari(g: StatoPartita) -> String:
	if not g.in_match or g.idn.size() < 2 or not (g.idn[1] is Dictionary):
		return ""
	var tags: Array = g.idn[1].get("tags", [])
	if tags.is_empty():
		return ""
	return "Stile degli avversari: %s." % ", ".join(tags.map(func(t: Variant) -> String: return Traduttore.tr_testo(str(t))))


static func _carta(o: Dictionary, colore: Color, desc: String, alto_vista: float) -> Button:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = Traduttore.tr_testo(desc)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_FILL
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 5
	v.offset_bottom = -5
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(IconaSchema.new(o["pos"], colore, clampf(alto_vista * 0.105, 34.0, 54.0)))
	var nome: Label = TemaPixel.etichetta(str(o["name"]), 16, Color.WHITE)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	if desc.begins_with("Richiede analista"):
		var d: Label = TemaPixel.etichetta(desc, 15, TemaPixel.MUTE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
	var misura: Callable = func() -> void: b.custom_minimum_size.y = v.get_combined_minimum_size().y + 10.0
	v.minimum_size_changed.connect(misura)
	misura.call_deferred()
	return b


static func _stile(b: Button, scelto: bool) -> void:
	var s: StyleBoxFlat = TemaPixel.riquadro(Color("#554726") if scelto else Color("#22324e"), TemaPixel.ACCENT if scelto else TemaPixel.LINE, 3 if scelto else 1, Vector2.ZERO)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(k, s)
