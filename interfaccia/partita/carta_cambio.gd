class_name CartaCambio
extends Button
## La carta di un giocatore nei Cambi: ritratto, nome, ruolo, Overall e barra dell'energia. PWA: chip in renderLineupBox, .lu button.
## Riceve tutto gia' pronto da chi la crea.

const MISURA: float = 92.0
const ALTEZZA: float = 98.0

var _tratteggio: bool = false


## `d`: {ruolo, nome, sotto, ovr, energia, stato ('' | 'sel' | 'tgt' | 'dim'), in_campo, infortunato}. `volto`: il ritratto gia' pronto.
func _init(d: Dictionary, volto: Control) -> void:
	focus_mode = Control.FOCUS_NONE
	tooltip_text = str(d["nome"]) + " · " + str(d["sotto"])
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # il suggerimento contiene il nome
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(MISURA, ALTEZZA)
	var scelto: bool = d["stato"] == "sel"
	var inchiostro: Color = Color("#1d1700") if scelto else Color.WHITE
	var ruolo: Color = Color(CartaGiocatore.COL_RUOLO.get(d["ruolo"], "#2f7bff"))
	var fondo: Color = Color("#23585a") if d["in_campo"] else Color("#22324e")
	var bordo: Color = TemaPixel.BAD if d["infortunato"] else (TemaPixel.ACCENT if scelto else (TemaPixel.GOOD if d["in_campo"] else TemaPixel.LINE))
	var s: StyleBoxFlat = TemaPixel.riquadro(TemaPixel.ACCENT if scelto else fondo, bordo, 2, Vector2.ZERO)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(k, s)
	var v: VBoxContainer = VBoxContainer.new()
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS   # i testi della carta restano traducibili
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.offset_top = 3
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	var testa: PanelContainer = PanelContainer.new()
	testa.add_theme_stylebox_override("panel", TemaPixel.riquadro(ruolo.lerp(Color("#141a28"), 0.42), Color.TRANSPARENT, 0, Vector2(2, 0)))
	v.add_child(testa)
	var r: HBoxContainer = HBoxContainer.new()
	testa.add_child(r)
	var sigla: Label = TemaPixel.etichetta(CartaGiocatore.ABB_RUOLO.get(d["ruolo"], ""), 8, Color.WHITE, true)
	sigla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(sigla)
	r.add_child(CartaGiocatore.bollo_ovr(int(d["ovr"]), 9))
	var faccia: PanelContainer = PanelContainer.new()
	faccia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	faccia.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#1a2234"), Color.BLACK, 2, Vector2.ZERO))
	volto.custom_minimum_size = Vector2(34, 34)
	faccia.add_child(volto)
	v.add_child(faccia)
	if d["infortunato"]:
		var dd: Label = TemaPixel.etichetta("!", 14)
		dd.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#ba303a"), Color.BLACK, 1, Vector2(3, 0)))
		dd.position = Vector2(26, 17)
		volto.add_child(dd)
	var nome: Label = TemaPixel.etichetta(str(d["nome"]), 16, inchiostro)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.clip_text = true
	v.add_child(nome)
	var stato: Label = TemaPixel.etichetta(str(d["sotto"]) if d["infortunato"] else "%d%%" % roundi(d["energia"]), 14, inchiostro)
	stato.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(stato)
	var energia: ColorRect = ColorRect.new()
	energia.color = Color.BLACK
	energia.custom_minimum_size = Vector2(0, 5)
	var piena: ColorRect = ColorRect.new()
	piena.color = SegniGiocatore.colore_barra(float(d["energia"]))
	piena.anchor_right = clampf(float(d["energia"]) / 100.0, 0.0, 1.0)
	piena.anchor_bottom = 1.0
	energia.add_child(piena)
	v.add_child(energia)
	_tratteggio = d["stato"] == "tgt"
	if d["stato"] == "dim":
		modulate.a = 0.38
	elif d["infortunato"]:
		modulate.a = 0.8
	_ignora_tocco(v)
	var misura: Callable = func() -> void: custom_minimum_size = v.get_combined_minimum_size().max(Vector2(MISURA - 8.0, ALTEZZA - 7.0)) + Vector2(8, 7)
	v.minimum_size_changed.connect(misura)
	misura.call_deferred()


## .lu button.tgt: il bordo giallo tratteggiato sopra chi si puo' scambiare con quello scelto.
func _notification(cosa: int) -> void:
	if cosa != NOTIFICATION_DRAW or not _tratteggio:
		return
	var a: Array = [Vector2(1, 1), Vector2(size.x - 1, 1), Vector2(size.x - 1, size.y - 1), Vector2(1, size.y - 1)]
	for i in 4:
		draw_dashed_line(a[i], a[(i + 1) % 4], TemaPixel.ACCENT, 2.0, 6.0)


## Il tocco deve arrivare alla carta, non ai pezzi che ci sono sopra.
func _ignora_tocco(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignora_tocco(c)
