class_name CartaGiocatore
extends Button
## La carta di un giocatore nella rosa (PWA: cardHTML e .pcard): ruolo colorato e Overall, ritratto, nome, condizione, umore, le due linee e l'eventuale avviso. Si tocca per aprire la scheda.
## Riceve tutto gia' pronto da chi la crea: qui non si legge lo stato della carriera.

signal linea_premuta(chiave: String)

const MISURA := Vector2(165, 100)
const COL_RUOLO := {"H": "#42aa9f", "C": "#efb13e", "D": "#9a6bdc"}
const ABB_RUOLO := {"H": "HAN", "C": "CUT", "D": "DEF"}
const FASCE := {"H": "#225c56", "C": "#805c24", "D": "#553977"}
const FONDO := Color("#172840")


var _contenuto: VBoxContainer
var _larghezza := MISURA.x


static func riepilogo(contenuto: Control) -> PanelContainer:
	var base := PanelContainer.new()
	base.add_theme_stylebox_override("panel", TemaPixel.riquadro(FONDO, Color.TRANSPARENT, 0, Vector2(6, 2)))
	base.add_child(contenuto)
	return base


static func tinta(pos: String) -> Color:
	return Color(COL_RUOLO.get(pos, "#76acff"))


static func energia(valore: float) -> ColorRect:
	var base := ColorRect.new()
	base.color = Color("#0d192d")
	base.custom_minimum_size.y = 4
	var piena := ColorRect.new()
	piena.color = Color("#51e4c4") if valore >= 50.0 else SegniGiocatore.colore_barra(valore)
	piena.anchor_right = clampf(valore / 100.0, 0.0, 1.0)
	piena.anchor_bottom = 1.0
	base.add_child(piena)
	return base


## Stessa composizione orizzontale per rosa e cambi. La fascia passa dietro al ritratto.
static func identita(d: Dictionary, volto: Control, sobria: bool = false) -> PanelContainer:
	var pos: String = d["ruolo"]
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var fascia := ColorRect.new()
	fascia.color = Color(FASCE.get(pos, "#314b73"))
	fascia.custom_minimum_size.y = 22
	fascia.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.add_child(fascia)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 3)
	box.add_child(riga)
	var foto := PanelContainer.new()
	foto.size_flags_vertical = Control.SIZE_SHRINK_END
	foto.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#192236"), Color.TRANSPARENT, 0, Vector2.ZERO))
	volto.custom_minimum_size = Vector2(55, 55)
	foto.add_child(volto)
	riga.add_child(foto)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	riga.add_child(col)
	var nome := TemaPixel.etichetta(str(d["nome"]), 17, Color.WHITE)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.custom_minimum_size.y = 22
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.clip_text = true
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	TemaPixel.fai_entrare(nome, 13)
	col.add_child(nome)
	var ruolo: String = Traduttore.tr_testo(str(Overall.POS_NAME.get(pos, pos)))
	if int(d.get("eta", 0)) > 0:
		ruolo += " · %d" % int(d["eta"])
	col.add_child(TemaPixel.etichetta(ruolo, 14, TemaPixel.INTESTAZIONE if sobria else tinta(pos).lightened(0.28)))
	var voto := HBoxContainer.new()
	voto.add_theme_constant_override("separation", 7)
	col.add_child(voto)
	voto.add_child(TemaPixel.etichetta(str(d["ovr"]), 14, TemaPixel.INK if sobria else colore_ovr(int(d["ovr"])), true))
	voto.add_child(TemaPixel.etichetta("OVR", 13, TemaPixel.INTESTAZIONE))
	return box


## PWA: ovrCls(v). Il colore del riquadro dell'Overall.
static func colore_ovr(v: int) -> Color:
	return Color("#ff8a5c") if v >= 80 else (Color("#ffd23f") if v >= 70 else (Color("#5ac8ff") if v >= 60 else (Color("#8fd6a0") if v >= 50 else Color("#c99b72"))))


static func bollo_ovr(v: int, dimensione: int = 10) -> Label:
	var l: Label = TemaPixel.etichetta(str(v), dimensione, Color("#1f2b3f"), true)
	l.add_theme_stylebox_override("normal", TemaPixel.riquadro(colore_ovr(v), Color.BLACK, 2, Vector2(4, 2)))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func larghezza_colonna(larghezza: float) -> void:
	_larghezza = larghezza
	_misura()


func _misura() -> void:
	custom_minimum_size = Vector2(_larghezza, MISURA.y).max(_contenuto.get_combined_minimum_size() + Vector2(4, 8))


func _init(d: Dictionary, volto: Control) -> void:
	custom_minimum_size = MISURA
	size_flags_horizontal = Control.SIZE_FILL
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "%s · %d%%" % [d["nome"], roundi(d["cond"])]
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for k in [["normal", FONDO], ["hover", FONDO.lightened(0.08)], ["pressed", FONDO.darkened(0.1)]]:
		add_theme_stylebox_override(k[0], TemaPixel.riquadro(k[1], Color("#445d79"), 1, Vector2.ZERO))
	var v := VBoxContainer.new()
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 2
	v.offset_right = -2
	v.offset_top = 2
	v.offset_bottom = -2
	v.add_theme_constant_override("separation", 0)
	v.add_child(identita(d, volto, true))
	if d.has("nuovo"):
		tooltip_text = d["nome"]
		var stato := HBoxContainer.new()
		stato.alignment = BoxContainer.ALIGNMENT_CENTER
		stato.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(stato)
		if d.nuovo:
			stato.add_child(TemaPixel.etichetta("NEW", 13, TemaPixel.GOOD))
		_ignora_tocco(v)
		stato.add_child(_tasto_linea("ATT", "lineO", "Attacco", d.attacco))
		stato.add_child(_tasto_linea("DIF", "lineD", "Difesa", d.difesa))
		_contenuto = v
		v.minimum_size_changed.connect(_misura)
		_misura()
		return
	var barra := energia(float(d["cond"]))
	barra.custom_minimum_size.y = 2
	if float(d["cond"]) >= 50.0:
		(barra.get_child(0) as ColorRect).color = Color("#58998f")
	v.add_child(barra)
	var sotto := HBoxContainer.new()
	sotto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sotto.alignment = BoxContainer.ALIGNMENT_CENTER
	sotto.add_theme_constant_override("separation", 5)
	v.add_child(sotto)
	sotto.add_child(SegniGiocatore.umore(str(d["umore"])))
	_ignora_tocco(v)
	sotto.add_child(_tasto_linea("ATT", "lineO", "Attacco", d["attacco"]))
	sotto.add_child(_tasto_linea("DIF", "lineD", "Difesa", d["difesa"]))
	if str(d["avviso"]) != "":
		var nota := TemaPixel.etichetta(str(d["avviso"]), 15, TemaPixel.BAD_TESTO if d["grave"] else TemaPixel.INTESTAZIONE)
		nota.name = "avviso"
		nota.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sotto.add_child(nota)
	if d["scadenza"]:
		var scadenza := TemaPixel.etichetta("!", 14, TemaPixel.BAD, true)
		scadenza.name = "scadenza_contratto"
		scadenza.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sotto.add_child(scadenza)
		tooltip_text += "\n" + Traduttore.tr_testo("Contratto in scadenza")
	if str(d["avviso"]) == "ULT":
		tooltip_text += "\n" + Traduttore.tr_testo("Ultima stagione: si ritira a fine stagione")
	_contenuto = v
	v.minimum_size_changed.connect(_misura)
	_misura()


static func evidenzia_linea(b: Button, scelto: bool) -> void:
	var fondo := Color("#344e6a") if scelto else Color("#1e324c")
	var testo := TemaPixel.ACCENT if scelto else TemaPixel.MUTE
	for stato in ["normal", "hover", "pressed"]:
		var stile := TemaPixel.riquadro(fondo.lightened(0.08) if stato == "pressed" else fondo, testo, 0, Vector2(3, 1))
		stile.border_width_bottom = 2 if scelto else 0
		b.add_theme_stylebox_override(stato, stile)
	for colore in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(colore, testo)


func _tasto_linea(testo: String, chiave: String, nome_linea: String, scelto: bool) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "acceso" if scelto else "sec")
	b.name = chiave
	b.tooltip_text = Traduttore.tr_testo(nome_linea)
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(41, 24)
	evidenzia_linea(b, scelto)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: linea_premuta.emit(chiave))
	return b


## Il tocco deve arrivare alla carta, non ai pezzi che ci sono sopra.
func _ignora_tocco(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignora_tocco(c)
