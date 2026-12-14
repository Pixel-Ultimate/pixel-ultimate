class_name CartaGiocatore
extends Button
## La carta di un giocatore nella rosa (PWA: cardHTML e .pcard): ruolo colorato e Overall, ritratto, nome, condizione, umore, le due linee e l'eventuale avviso. Si tocca per aprire la scheda.
## Riceve tutto gia' pronto da chi la crea: qui non si legge lo stato della carriera.

signal linea_premuta(chiave: String)

const MISURA: Vector2 = Vector2(94, 146)
const COL_RUOLO: Dictionary = {"H": "#1f9e8f", "C": "#e8a020", "D": "#8a52d6"}
const ABB_RUOLO: Dictionary = {"H": "HAN", "C": "CUT", "D": "DEF"}
const FONDO: Color = Color("#253651")
const FONDO_IN_LINEA: Color = Color("#385579")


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


## `d`: {ruolo, ovr, nome, scadenza, cond, umore, attacco, difesa, avviso, grave}. `volto`: il ritratto gia' pronto.
func _init(d: Dictionary, volto: Control) -> void:
	custom_minimum_size = MISURA
	clip_contents = true   # niente deve uscire dalla carta e coprire quella accanto
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_NONE
	tooltip_text = str(d["nome"])
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # il suggerimento contiene il nome
	var ruolo: Color = Color(COL_RUOLO.get(d["ruolo"], "#2f7bff"))
	var fondo: Color = FONDO_IN_LINEA if d["attacco"] or d["difesa"] else FONDO
	for k in [["normal", fondo], ["hover", fondo.lightened(0.08)], ["pressed", fondo.darkened(0.1)]]:
		add_theme_stylebox_override(k[0], TemaPixel.blocco(k[1], ruolo, Vector2.ZERO, 3))
	var v: VBoxContainer = VBoxContainer.new()
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS   # i testi della carta restano traducibili
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 3
	v.offset_right = -3
	v.offset_top = 3
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	var testa: PanelContainer = PanelContainer.new()
	testa.add_theme_stylebox_override("panel", TemaPixel.riquadro(ruolo.lerp(Color("#141a28"), 0.34), Color.TRANSPARENT, 0, Vector2(3, 0)))
	v.add_child(testa)
	var r: HBoxContainer = HBoxContainer.new()
	testa.add_child(r)
	var sigla: Label = TemaPixel.etichetta(ABB_RUOLO.get(d["ruolo"], ""), 8, Color.WHITE, true)
	sigla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(sigla)
	r.add_child(bollo_ovr(int(d["ovr"])))
	var cornice: PanelContainer = PanelContainer.new()   # .pcav: il ritratto in un riquadro scuro col bordo nero
	cornice.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#1a2234"), Color.BLACK, 3, Vector2(3, 3)))
	cornice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	volto.custom_minimum_size = Vector2(42, 42)
	cornice.add_child(volto)
	if str(d["avviso"]) == "":
		v.add_child(cornice)
	else:   # l'avviso (INF, IND, ULT, −%) e' un bollino sul bordo alto del ritratto: nella riga di A e D non ci sta e la allargherebbe oltre la carta
		var foto: Control = Control.new()
		foto.custom_minimum_size = Vector2(0, cornice.get_combined_minimum_size().y)
		cornice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
		foto.add_child(cornice)
		var bollino: Label = TemaPixel.etichetta(str(d["avviso"]), 8, Color.WHITE, true)
		bollino.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bollino.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bollino.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.BAD if d["grave"] else Color("#7f9cc4"), Color.BLACK, 2, Vector2(3, 2)))
		bollino.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
		bollino.position.y -= 2.0   # sul bordo alto della cornice: il volto resta scoperto
		bollino.name = "avviso"
		foto.add_child(bollino)
		v.add_child(foto)
	var nome: Label = TemaPixel.etichetta(str(d["nome"]), 16, Color.WHITE)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # un cognome non si traduce
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	var cond: SegniGiocatore = SegniGiocatore.barra(float(d["cond"]), 48.0, 7.0)
	cond.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var riga_cond := HBoxContainer.new()
	riga_cond.alignment = BoxContainer.ALIGNMENT_CENTER
	riga_cond.add_theme_constant_override("separation", 3)
	cond.custom_minimum_size.x = 48
	cond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga_cond.add_child(cond)
	riga_cond.add_child(TemaPixel.etichetta("%d%%" % roundi(d["cond"]), 13, TemaPixel.MUTE))
	v.add_child(riga_cond)
	var sotto: HBoxContainer = HBoxContainer.new()
	sotto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sotto.alignment = BoxContainer.ALIGNMENT_CENTER
	sotto.add_theme_constant_override("separation", 4)
	v.add_child(sotto)
	sotto.add_child(SegniGiocatore.umore(str(d["umore"])))
	_ignora_tocco(v)
	sotto.add_child(_tasto_linea("A", "lineO", "Attacco", d["attacco"]))
	sotto.add_child(_tasto_linea("D", "lineD", "Difesa", d["difesa"]))

	if d["scadenza"]:
		var scadenza: Label = TemaPixel.etichetta("!", 16, TemaPixel.BAD, true)
		scadenza.name = "scadenza_contratto"
		scadenza.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		scadenza.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sotto.add_child(scadenza)
		tooltip_text += "\n" + Traduttore.tr_testo("Contratto in scadenza")


func _tasto_linea(testo: String, chiave: String, nome_linea: String, scelto: bool) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "acceso" if scelto else "sec")
	b.name = chiave
	b.tooltip_text = Traduttore.tr_testo(nome_linea)
	b.add_theme_font_size_override("font_size", 12)
	for stato in ["normal", "hover", "pressed"]:
		var riquadro: StyleBox = TemaPixel.riquadro(TemaPixel.ACCENT if scelto else TemaPixel.CHIP, Color.BLACK, 2, Vector2(5, 3))
		b.add_theme_stylebox_override(stato, riquadro)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: linea_premuta.emit(chiave))
	return b


## Il tocco deve arrivare alla carta, non ai pezzi che ci sono sopra.
func _ignora_tocco(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignora_tocco(c)
