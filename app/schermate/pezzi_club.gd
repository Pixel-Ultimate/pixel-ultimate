class_name PezziClub
extends RefCounted
## I pezzi grafici della Società (PWA: .ccard, statBar, .dcash e la striscia dello sponsor spStripHTML): disegnano, non decidono nulla.


## PWA: .ccard con il titolo a pixel. Torna la colonna dove mettere il contenuto; il riquadro e' il suo genitore.
static func scheda(titolo: String) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, Color("#3f5a7f"), 2, Vector2(10, 4)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	if titolo != "":
		v.add_child(titolo_pixel(titolo))
	return v


static func titolo_pixel(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 11, TemaPixel.INTESTAZIONE)
	l.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	l.uppercase = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## PWA: statBar(l,v,c,u). Nome, barra colorata su fondo scuro e a destra il valore (una scritta o un disegno).
static func barra(nome: String, quanto: float, colore: Color, destra: Control) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var l: Label = TemaPixel.etichetta(nome, 16, RiquadriCasa.SCRITTA)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(88, 0)
	r.add_child(l)
	var b: Control = Control.new()
	b.custom_minimum_size = Vector2(40, 9)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color.BLACK)
		b.draw_rect(Rect2(1, 1, (b.size.x - 2.0) * clampf(quanto, 0.0, 100.0) / 100.0, b.size.y - 2.0), colore))
	r.add_child(b)
	destra.custom_minimum_size.x = maxf(destra.custom_minimum_size.x, 34.0)
	destra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if destra is Label:
		(destra as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(destra)
	return r


static func valore(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 16, TemaPixel.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## PWA: spStripHTML(n). Il cartellone in piccolo: marchio a pixel, nome e slogan nei colori dello sponsor.
static func striscia_sponsor(nome: String) -> Control:
	var tab: Dictionary = Dati.tabella("sponsor")
	var m: Dictionary = (tab["marchi"] as Dictionary).get(nome, Cartelloni.SP_DEFAULT)
	var p: PanelContainer = PanelContainer.new()
	p.name = "striscia_sponsor"
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var s: StyleBoxFlat = TemaPixel.riquadro(Color(str(m["bg"])), Color("#2e4361"), 2, Vector2(6, 4))
	s.content_margin_right = 10.0
	s.content_margin_top = 7.0
	s.content_margin_bottom = 5.0
	p.add_theme_stylebox_override("panel", s)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	var logo: Control = Control.new()
	logo.custom_minimum_size = Vector2(24, 24)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icone: Dictionary = tab["icone"]
	var righe: Array = icone.get(m.get("ic"), icone["disc"])
	logo.draw.connect(func() -> void:
		var q: float = 24.0 / 7.0
		logo.draw_rect(Rect2(0, 0, 24, 24), Color(str(m["bg"])).darkened(0.2))
		for y in 5:
			for x in 5:
				var ch: String = str(righe[y])[x]
				if ch != ".":
					logo.draw_rect(Rect2((x + 1) * q, (y + 1) * q, q + 0.2, q + 0.2), Color(str(m["ink" if ch == "a" else "ac"]))))
	r.add_child(logo)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.add_theme_constant_override("separation", 1)
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(testi)
	var n: Label = valore(Cartelloni.upc(nome))
	n.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	n.add_theme_font_size_override("font_size", 9)
	n.add_theme_color_override("font_color", Color(str(m["ink"])))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testi.add_child(n)
	if str(m.get("sl", "")) != "":
		var sl: Label = valore(str(m["sl"]))
		sl.add_theme_font_size_override("font_size", 15)
		sl.add_theme_color_override("font_color", Color(str(m["ac"])))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		testi.add_child(sl)
	return p


## PWA: tick(lv,max). Le tacche del livello di una struttura.
static func tacche(livello: int, massimo: int) -> Control:
	var c: Control = Control.new()
	c.name = "tacche"
	c.tooltip_text = "livello %d su %d" % [livello, massimo]
	c.custom_minimum_size = Vector2(massimo * 17.0 - 3.0, 14.0)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func() -> void:
		for i in massimo:
			c.draw_rect(Rect2(i * 17.0, 0, 14, 14), Color.BLACK)
			c.draw_rect(Rect2(i * 17.0 + 2.0, 2, 10, 10), TemaPixel.ACCENT if i < livello else Color("#273852")))
	return c


## PWA: .scard. La scheda di una persona dello staff; il posto vacante ha il bordo smorzato. Torna la colonna interna.
static func scheda_persona(occupata: bool) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 1.0
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO.darkened(0.12), Color("#1c2a40") if occupata else Color("#405c82"), 2, Vector2(8, 8)))
	var v: VBoxContainer = VBoxContainer.new()
	v.custom_minimum_size = Vector2(150, 0)
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	return v


## PWA: .spav. Il volto della persona (48x48), o il riquadro vuoto del posto vacante.
static func volto(lk: Variant) -> Control:
	if lk == null:
		var vuoto: Panel = Panel.new()
		vuoto.custom_minimum_size = Vector2(48, 48)
		vuoto.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		vuoto.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#22324c"), Color("#405c82"), 2, Vector2.ZERO))
		return vuoto
	var t: TextureRect = Ritratti.controllo({"look": lk}, 48)
	t.custom_minimum_size = Vector2(48, 48)
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return t
