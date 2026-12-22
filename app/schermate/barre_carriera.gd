class_name BarreCarriera
extends RefCounted
## La cornice comune delle schermate della carriera: la barra in alto (stemma, club, serie e stagione, saldo, allenatore, menu) e la colonna con le sei sezioni, a sinistra o a destra.
## PWA: 20-html/04b-guscio-carriera.html, 50-schermate/24-guscio-carriera.js, i segnalini di renderHome (01-cruscotto-rosa.js).

const ALTA: int = 46
const LARGA: int = 62
const FONDO: Color = Color("#293b56")
const SEZIONI: Array = [["home", "Partita"], ["roster", "Squadra"], ["train", "Allena"], ["market", "Mercato"], ["event", "Lega"], ["club", "Società"]]
const SCENE: Dictionary = {"home": "carriera_home", "roster": "carriera_rosa", "train": "carriera_allenamento", "market": "carriera_mercato", "event": "carriera_campionato", "club": "carriera_club"}


static func scena(sezione: String) -> String:
	return "res://app/schermate/%s.tscn" % SCENE[sezione]


## Il fondo di una barra: colore pieno, bordo nero verso il contenuto e margini che comprendono quelli sicuri del telefono (lo sfondo arriva al bordo, i pulsanti no).
static func _fascia(lato_bordo: Side, margini: Array) -> PanelContainer:
	var s: StyleBoxFlat = TemaPixel.riquadro(FONDO, Color.BLACK, 0, Vector2.ZERO)
	s.set_border_width(lato_bordo, 3)
	s.content_margin_left = margini[0]
	s.content_margin_top = margini[1]
	s.content_margin_right = margini[2]
	s.content_margin_bottom = margini[3]
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", s)
	return p


static func alta(sv: StatoCarriera, allenatore: Callable, menu: Callable) -> Control:
	var sicuri: Dictionary = Layout.sicuri()
	# stemma, club e «Menu» lontani dai bordi come gli altri tasti in alto (Layout.DISTANZA_TASTI): vicino al bordo si toccavano male
	var p: PanelContainer = _fascia(SIDE_BOTTOM, [Layout.dal_bordo("left", Layout.DISTANZA_TASTI), 6 + int(sicuri["top"]), Layout.dal_bordo("right", Layout.DISTANZA_TASTI), 6])
	p.name = "barra"
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.custom_minimum_size = Vector2(0, ALTA - 12)
	p.add_child(r)
	var stemma: StemmaClub = StemmaClub.new(sv.team, 28)
	stemma.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(stemma)
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.add_theme_constant_override("separation", -2)
	nomi.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(nomi)
	for l in [TemaPixel.titolo(sv.team, 11), TemaPixel.etichetta(info(sv), 14, TemaPixel.MUTE)]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nomi.add_child(l)
	var cassa: PanelContainer = PanelContainer.new()
	cassa.name = "cassa"
	cassa.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#1d293c"), Color.BLACK, 2, Vector2(8, 0)))
	cassa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cassa.add_child(TemaPixel.etichetta("%d %s" % [sv.cash, TraduzioneGioco.MONETA], 18, TemaPixel.BAD_TESTO if sv.cash < 0 else TemaPixel.ACCENT))
	r.add_child(cassa)
	if sv.d.get("coach") is Dictionary:
		var c: Button = TemaPixel.pulsante("", "sec")
		c.name = "allenatore"
		c.tooltip_text = Allenatore.titolo(sv)
		c.custom_minimum_size = Vector2(34, 32)
		var centro: CenterContainer = CenterContainer.new()
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var volto: TextureRect = Ritratti.controllo({"look": (sv.d["coach"] as Dictionary).get("lk")}, 26)
		volto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centro.add_child(volto)
		c.add_child(centro)
		c.pressed.connect(allenatore)
		r.add_child(c)
	var m: Button = TemaPixel.pulsante("Menu", "sec")
	m.name = "menu"
	m.add_theme_font_size_override("font_size", 18)
	for stato in ["normal", "hover", "pressed", "disabled"]:
		TemaPixel.riquadro_personale(m, stato).content_margin_left = 28   # il posto per le tre righe del disegno
	var righe: IconaSezione = IconaSezione.new("menu", 16.0, TemaPixel.INK)
	righe.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	righe.position = Vector2(8, -8)
	righe.size = Vector2(16, 16)
	m.add_child(righe)
	m.pressed.connect(menu)
	r.add_child(m)
	return p


## PWA: hInfo (24-guscio-carriera.js), usInfo, lnInfo. La riga sotto il nome del club: serie o fase, stagione e posto.
static func info(sv: StatoCarriera) -> String:
	var finita: bool = Js.vero(sv.d.get("done"))
	var posto: String = " · " + Traduttore.tr_testo("%d° posto" % Campionato.my_rank(sv)) if sv.round > 0 else ""
	var serie: String = str(Campionato.SERIES_NAME.get(sv.sr, ""))
	if Mondo.is_us(sv):
		var U: Dictionary = sv.d["us"]
		var conf: String = StagioneUsa.conf_name(U["cf"])
		if finita:
			return "%s · Stagione %d · conclusa" % [conf, sv.season]
		if U["ph"] == "reg":
			return "%s · Stagione %d%s" % [conf, sv.season, posto]
		return "%s · Stagione %d" % [RiquadriCasa.TURNI_USA[U["ph"]], sv.season]
	if Mondo.is_ln(sv):
		if finita:
			return "%s · Stagione %d · conclusa" % [serie, sv.season]
		var coda: String = (" · %d° nel girone" % Campionato.my_rank(sv) if sv.round > 0 else "") if sv.d["ln"]["ph"] == "grp" else " · fase finale"
		return "%s · Stagione %d%s" % [serie, sv.season, coda]
	var dove: String = (" · conclusa" if finita else posto) if sv.event == "camp" else " · Campionato europeo"
	return "%s · Stagione %d%s" % [serie, sv.season, dove]


## I segnalini delle sezioni: [testo, colore] o niente.
static func segnalino(sv: StatoCarriera, sezione: String) -> Array:
	match sezione:
		"roster":
			var o: Array = sv.d.get("lineO", [])
			var d: Array = sv.d.get("lineD", [])
			if o.size() != 7 or d.size() != 7 or sv.squad.any(func(x: Dictionary) -> bool: return int(x.get("inj", 0)) != 0 and (o.has(x["full"]) or d.has(x["full"]))):
				return ["!", TemaPixel.BAD_TESTO]
		"train":
			var restano: int = 3 - sv.squad.filter(func(x: Dictionary) -> bool: return Js.vero(x.get("tr"))).size()
			if AllenamentiCarriera.train_open(sv) and (not Js.vero(sv.d.get("tTeam")) or restano > 0):
				return ["!", TemaPixel.GOOD]
		"market":
			if Consigli.mercato_nuovo(sv):
				return ["NEW", TemaPixel.GOOD]
	return []


## PWA: applyRail. A destra se lo dicono le impostazioni, o in automatico se il ritaglio dello schermo (isola, notch) sta a sinistra.
static func a_destra() -> bool:
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	var imp: Node = albero.root.get_node_or_null("Impostazioni") if albero != null else null
	var scelta: int = int(imp.ottieni("colonna")) if imp != null else 0
	var sicuri: Dictionary = Layout.sicuri()
	return scelta == 1 or (scelta == 0 and int(sicuri["left"]) > int(sicuri["right"]))


static func colonna(sv: StatoCarriera, attiva: String, vai: Callable) -> Control:
	var p: PanelContainer = _fascia(SIDE_LEFT, [6, 4, Layout.accanto_al_ritaglio("right", 3), Layout.dal_bordo("bottom", 4)]) if a_destra() else _fascia(SIDE_RIGHT, [Layout.accanto_al_ritaglio("left", 3), 4, 6, Layout.dal_bordo("bottom", 4)])
	p.name = "colonna"
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size = Vector2(LARGA - 9, 0)
	p.add_child(v)
	for x in SEZIONI:
		var accesa: bool = x[0] == attiva
		var b: Button = TemaPixel.pulsante("", "acceso" if accesa else "sec")
		b.name = "sez_" + x[0]
		b.tooltip_text = x[1]
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var tinta: Color = TemaPixel.ACCENT_INK if accesa else TemaPixel.MUTE
		var dentro: VBoxContainer = VBoxContainer.new()
		dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dentro.alignment = BoxContainer.ALIGNMENT_CENTER
		dentro.add_theme_constant_override("separation", 0)
		dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dentro.add_child(IconaSezione.new(x[0], 22, tinta))
		var nome: Label = TemaPixel.etichetta(x[1], 15, tinta)
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.clip_text = true
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		TemaPixel.fai_entrare(nome, 12)
		dentro.add_child(nome)
		b.add_child(dentro)
		var segno: Array = segnalino(sv, x[0])
		if not segno.is_empty():
			var bollo: Control = _bollo(segno[0], segno[1])
			b.add_child(bollo)
			bollo.anchor_left = 1.0
			bollo.anchor_right = 1.0
			bollo.offset_left = -bollo.custom_minimum_size.x - 1.0
			bollo.offset_right = -1.0
			bollo.offset_top = 1.0
			bollo.offset_bottom = 1.0 + bollo.custom_minimum_size.y
		b.pressed.connect(vai.bind(x[0]))
		v.add_child(b)
	return p


## Il segnalino nell'angolo di una sezione, disegnato: il carattere largo in un'etichetta occuperebbe piu' del riquadro.
static func _bollo(testo: String, colore: Color) -> Control:
	var c: Control = Control.new()
	c.name = "segno"
	c.set_meta("testo", testo)
	c.custom_minimum_size = Vector2(testo.length() * 7 + 7, 13)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), TemaPixel.BORDO)
		c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-2), colore)
		c.draw_string(TemaPixel.font(TemaPixel.FONT_NUMERI), Vector2(4, 10), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#233148")))
	return c
