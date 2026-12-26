class_name CartaUt
extends PanelContainer
## Una carta di Ultimate Team (PWA: utCard, eqCard, heroUCard in 40-modalita/): l'Overall in grande, il nome, il ruolo con la rarita' e il tratto; i colori seguono la rarita'
## (Comune, Non comune, Raro, Epico, Leggenda). Per gli accessori e gli eroi un'altra forma, con lo stesso contorno. `faccia_giu`: si vede il dorso (il disco), `gira()` la scopre.

const COLORI_RARITA: Dictionary = {"com": Color("#9aa8a0"), "unc": Color("#6fd08a"), "rar": Color("#4da3ff"), "epi": Color("#b36bff"), "leg": Color("#ffd23f")}

var _fronte: Control
var _dorso: Control
var rarita: String = "com"
## Vero quando la carta si vede (di faccia in su, o girata).
var girata: bool = true
var _stile_rarita: StyleBox


## Una carta giocatore.
static func giocatore(p: Dictionary, grande: bool = false) -> CartaUt:
	var c: CartaUt = CartaUt.new()
	var rar: Array = CarteUt.ut_rar(int(p["ovr"]))
	c.rarita = rar[1]
	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	var testa := HBoxContainer.new()
	testa.alignment = BoxContainer.ALIGNMENT_CENTER
	testa.add_theme_constant_override("separation", 7)
	testa.add_child(Ritratti.controllo(p, 88 if grande else 40))
	var voto := TemaPixel.etichetta(str(p["ovr"]), 36 if grande else 20, COLORI_RARITA[c.rarita], true)
	voto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	testa.add_child(voto)
	col.add_child(testa)
	var nome: Label = TemaPixel.etichetta(str(p["n"]), 23 if grande else 13, TemaPixel.INK)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.clip_text = true
	col.add_child(nome)
	var ruolo: String = Overall.POS_NAME[Overall.pos_of(p)]
	var r: Label = TemaPixel.etichetta("%s · %s" % [ruolo, rar[0]], 16 if grande else 11, TemaPixel.MUTE)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(r)
	if Js.vero(p.get("cl")):
		var cl: Label = TemaPixel.etichetta(str(p["cl"]), 16 if grande else 11, TemaPixel.MUTE)
		cl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.clip_text = true
		col.add_child(cl)
	var tr: String = str(p.get("trait", "")) if p.get("trait") != null else ""
	if tr != "" and Tratti.TRAITS.has(tr):
		var t: Label = TemaPixel.etichetta(str(Tratti.TRAITS[tr][0]), 16 if grande else 11, Color("#e0b3ff"))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
	c._imposta(col)
	if grande:
		c.custom_minimum_size = Vector2(280, 202)
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		r.add_theme_color_override("font_color", COLORI_RARITA[c.rarita])
	return c


## Una carta accessorio (equipaggiamento).
static func accessorio(o: Dictionary) -> CartaUt:
	var c: CartaUt = CartaUt.new()
	var it: Dictionary = EquipaggiamentoUt.eq_item(o["k"])
	var rar: Array = EquipaggiamentoUt.EQ_RAR[int(o["r"])]
	c.rarita = rar[1]
	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.add_child(TemaPixel.etichetta("+%d" % int(EquipaggiamentoUt.EQ_PLUS[int(o["r"])]), 30, COLORI_RARITA[c.rarita], true))
	var n: Label = TemaPixel.etichetta(str(it["n"]), 15, TemaPixel.INK)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	col.add_child(n)
	var st: Label = TemaPixel.etichetta("%s · %s" % [Overall.LBL[it["st"]], rar[0]], 13, TemaPixel.MUTE)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(st)
	var info: String = ("doppione: +%d gettoni" % int(EquipaggiamentoUt.EQ_DUP[int(o["r"])])) if Js.vero(o.get("dup")) else ("equipaggiato" if Js.vero(o.get("wear")) else "nella collezione")
	var i2: Label = TemaPixel.etichetta(info, 12, TemaPixel.MUTE)
	i2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(i2)
	c._imposta(col)
	return c


## Una carta eroe (Superpoteri).
static func eroe(o: Dictionary) -> CartaUt:
	var c: CartaUt = CartaUt.new()
	c.rarita = "leg" if Js.vero(o.get("nw")) else "epi"
	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	var icona: IconaEroe = IconaEroe.new(str(o["hk"]), Vector2(44, 36))
	icona.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icona)
	var n: Label = TemaPixel.etichetta(str(Superpoteri.HERO[o["hk"]]["n"]), 15, TemaPixel.INK)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	col.add_child(n)
	var testo: String = "Nuovo eroe!" if Js.vero(o.get("nw")) else (("Livello massimo · +%d gettoni" % EroiUt.HERO_DUP) if Js.vero(o.get("max")) else "Sale al livello %d" % int(o["lv"]))
	var l: Label = TemaPixel.etichetta(testo, 12, TemaPixel.MUTE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	var lv: Label = TemaPixel.etichetta("●".repeat(int(o["lv"])) + "○".repeat(Superpoteri.HERO_LV_MAX - int(o["lv"])), 12, COLORI_RARITA["leg"])
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lv)
	c._imposta(col)
	return c


func _imposta(contenuto: Control) -> void:
	custom_minimum_size = Vector2(100, 84)
	_stile_rarita = TemaPixel.riquadro(TemaPixel.PANEL, COLORI_RARITA[rarita], 3, Vector2(4, 5))
	add_theme_stylebox_override("panel", _stile_rarita)
	_fronte = contenuto
	add_child(_fronte)


## Mostra il dorso (un disco) al posto della carta, finche' non si chiama `gira()` o non la si tocca. Il bordo e' neutro: il colore della rarita' si scopre solo girando (suspense).
func faccia_giu(_qualita: int) -> void:
	girata = false
	_fronte.visible = false
	add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.BORDO, 3, Vector2(4, 5)))
	var retro := TemaPixel.etichetta("?", 42, TemaPixel.MUTE, true)
	retro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dorso = retro
	_dorso.custom_minimum_size = Vector2(80, 64)
	add_child(_dorso)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			gira())   # un tocco sulla carta coperta la gira subito


## Gira la carta: si stringe di lato, si scopre e si riapre con un rimbalzo; le carte rare, epiche e leggendarie fanno uno scoppio del loro colore. Senza animazioni (accessibilita') compare e basta.
func gira() -> void:
	if girata:
		return
	girata = true
	if not is_inside_tree() or Animazioni.ridotto():
		_scopri()
		return
	pivot_offset = size / 2.0
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale:x", 0.0, 0.09)
	tw.tween_callback(_scopri)
	tw.tween_property(self, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if rarita == "rar" or rarita == "epi" or rarita == "leg":
		tw.tween_callback(_festa)


## Lo scoppio di quadratini del colore della rarita' e, per Epico e Leggenda, un salto della carta.
func _festa() -> void:
	var s: ScoppioUt = ScoppioUt.new()
	add_child(s)
	s.avvia(COLORI_RARITA[rarita], 14 if rarita == "rar" else (38 if rarita == "epi" else 62), 120.0 if rarita == "rar" else (255.0 if rarita == "epi" else 340.0))
	if rarita != "rar":
		var salto: Tween = create_tween()
		salto.tween_property(self, "scale:y", 1.18, 0.1)
		salto.tween_property(self, "scale:y", 1.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _scopri() -> void:
	if _dorso != null:
		_dorso.queue_free()
		_dorso = null
	_fronte.visible = true
	add_theme_stylebox_override("panel", _stile_rarita)
