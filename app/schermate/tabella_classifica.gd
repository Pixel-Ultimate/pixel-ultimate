class_name TabellaClassifica
extends GridContainer
## La classifica come nel web (PWA: table.rt, righe .me, .up, .dn, .pi): una riga sottile sotto ogni squadra, il filo colorato a sinistra per le zone e la
## propria riga evidenziata. Le righe si disegnano dietro le celle.

const PODIO := [Color("#ffda64"), Color("#d5e0ef"), Color("#eca373")]

var _righe: Array = []   # per ogni squadra: {barra, mia}


func _init(titoli: Array) -> void:
	columns = titoli.size()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation", 14)
	add_theme_constant_override("v_separation", 6)
	for i in titoli.size():
		_cella(_scritta(str(titoli[i]), 14, Color(1, 1, 1, 0.65)), i == 0)
	sort_children.connect(queue_redraw)
	draw.connect(_disegna)


## `barra`: il colore della zona (trasparente: nessuna). La prima colonna ha posizione, stemma, nome e forza.
func riga(posto: int, club: String, forza: int, valori: Array, barra: Color, mia: bool) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	if mia:
		r.name = "mia"
	if posto > 0:   # le tabelle americane ed europee non numerano le righe (PWA: usRow)
		r.add_child(_posizione(posto, TemaPixel.INK))
	r.add_child(StemmaClub.new(club, 15))
	var nome: Label = _scritta(club, 17, TemaPixel.INK)
	nome.name = "nome"
	r.add_child(nome)
	var f: Label = _scritta(str(forza), 14, TemaPixel.ACCENT)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(f)
	_cella(r, true)
	for v in valori:
		_cella(_scritta(str(v), 17, TemaPixel.INK), false)
	_righe.append({"barra": barra, "mia": mia})


## La riga del ranking nazionale (PWA: usRankView): posizione, stemma e nome, poi le celle [testo, colore].
func riga_ranking(posto: int, club: String, colore: Color, celle: Array, mia: bool) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	if mia:
		r.name = "mia"
	r.add_child(_posizione(posto, colore))
	r.add_child(StemmaClub.new(club, 15))
	var nome: Label = _scritta(club, 17, colore)
	nome.name = "nome"
	r.add_child(nome)
	_cella(r, true)
	for x in celle:
		_cella(_scritta(str(x[0]), 17, x[1]), false)
	_righe.append({"barra": Color.TRANSPARENT, "mia": mia})


static func _posizione(posto: int, colore: Color) -> Label:
	var podio := posto >= 1 and posto <= PODIO.size()
	var l := _scritta(str(posto) if podio else "%d." % posto, 17, Color("#15243a") if podio else colore)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 24
	if podio:
		l.name = "podio_%d" % posto
		l.add_theme_stylebox_override("normal", TemaPixel.riquadro(PODIO[posto - 1], Color("#15243a"), 1, Vector2(2, 0)))
	return l


static func _scritta(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _cella(c: Control, larga: bool) -> void:
	if larga:
		var m: MarginContainer = MarginContainer.new()
		m.add_theme_constant_override("margin_left", 9)
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.clip_contents = true
		m.add_child(c)
		add_child(m)
		return
	(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.custom_minimum_size = Vector2(30, 0)
	add_child(c)


func _disegna() -> void:
	var mezzo: float = get_theme_constant("v_separation") / 2.0
	for k in int(get_child_count() / float(columns)):
		var prima: Control = get_child(k * columns)
		var alta: float = 0.0
		for i in columns:
			alta = maxf(alta, (get_child(k * columns + i) as Control).size.y)
		var area: Rect2 = Rect2(0, prima.position.y - mezzo, size.x, alta + mezzo * 2.0)
		if k > 0:
			var voce: Dictionary = _righe[k - 1]
			if voce["mia"]:
				draw_rect(area, Color(1.0, 0.82, 0.25, 0.14))
			if (voce["barra"] as Color).a > 0.0:
				draw_rect(Rect2(0, area.position.y, 3, area.size.y), voce["barra"])
		draw_rect(Rect2(0, area.end.y - 1.0, size.x, 1), Color(1, 1, 1, 0.1))
