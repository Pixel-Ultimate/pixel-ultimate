class_name CartaCambio
extends Button
## La carta di un giocatore nei Cambi: ritratto, nome, ruolo, Overall e barra dell'energia. PWA: chip in renderLineupBox, .lu button.
## Riceve tutto gia' pronto da chi la crea.

const MISURA: float = 165.0
const ALTEZZA: float = 91.0

var _tratteggio: bool = false


## `d`: {ruolo, nome, sotto, ovr, energia, stato ('' | 'sel' | 'tgt' | 'dim'), in_campo, infortunato}. `volto`: il ritratto gia' pronto.
func _init(d: Dictionary, volto: Control) -> void:
	focus_mode = Control.FOCUS_NONE
	tooltip_text = str(d["nome"]) + " · " + str(d["sotto"])
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(MISURA, ALTEZZA)
	var scelto: bool = d["stato"] == "sel"
	var fondo := Color("#294463") if d["in_campo"] else CartaGiocatore.FONDO
	var bordo := TemaPixel.BAD if d["infortunato"] else (TemaPixel.ACCENT if scelto else CartaGiocatore.tinta(d["ruolo"]))
	var s := TemaPixel.riquadro(Color("#59481e") if scelto else fondo, bordo, 3 if scelto else 2, Vector2.ZERO)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(k, s)
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.offset_top = 3
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	v.add_child(CartaGiocatore.identita(d, volto))
	v.add_child(CartaGiocatore.energia(float(d["energia"])))
	var stato := HBoxContainer.new()
	stato.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(stato)
	if d["infortunato"]:
		var nota := TemaPixel.etichetta("!", 14, TemaPixel.BAD, true)
		stato.add_child(nota)
		var assenza := TemaPixel.etichetta(str(d["sotto"]), 14, TemaPixel.INK)
		assenza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		assenza.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stato.add_child(assenza)
	else:
		stato.add_child(TemaPixel.etichetta("In campo" if d["in_campo"] else "Panchina", 14, TemaPixel.GOOD if d["in_campo"] else TemaPixel.INTESTAZIONE))
		stato.add_child(TemaPixel.etichetta("· %d%%" % roundi(d["energia"]), 14, TemaPixel.INK))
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
