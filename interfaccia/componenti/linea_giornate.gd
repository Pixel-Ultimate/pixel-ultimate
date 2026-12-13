class_name LineaGiornate
extends RefCounted
## La striscia con l'ultima partita, quella di adesso e la prossima (PWA: .tline, timelineHTML): un riquadro scuro, tre quadratini su una riga e sotto le scritte. I nodi li prepara `Cruscotto.linea`: [tipo, sopra, sotto].

const FONDO: Color = Color("#273852")
const FILO: Color = Color("#405c82")
const SCRITTA: Color = Color("#dde6f1")
const PICCOLA: Color = Color("#c5d1df")
const PALLINI: Dictionary = {"w": TemaPixel.GOOD, "l": TemaPixel.BAD, "n": Color.WHITE, "f": FILO}
const SOPRA: Dictionary = {"w": TemaPixel.GOOD, "l": Color("#ff8a8a"), "n": Color.WHITE, "f": SCRITTA}


static func crea(nodi: Array) -> PanelContainer:
	var pan: PanelContainer = PanelContainer.new()
	pan.add_theme_stylebox_override("panel", TemaPixel.riquadro(FONDO, Color.BLACK, 3, Vector2(6, 5)))
	var r: HBoxContainer = HBoxContainer.new()
	r.name = "linea"
	r.add_theme_constant_override("separation", 4)
	pan.add_child(r)
	# la riga che unisce i tre quadratini sta dietro (il riquadro si disegna prima, i figli dopo)
	pan.draw.connect(func() -> void: pan.draw_rect(Rect2(pan.size.x * 0.08, 12.0, pan.size.x * 0.84, 3.0), FILO))
	for n in nodi:
		var v: VBoxContainer = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = 1.0
		v.add_theme_constant_override("separation", -2)
		v.add_child(_quadratino(str(n[0])))
		for k in 2:
			var l: Label = TemaPixel.etichetta(str(n[k + 1]), 17 if k == 0 else 15, SOPRA[n[0]] if k == 0 else (SCRITTA if n[0] == "n" else PICCOLA))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		r.add_child(v)
	return pan


static func _quadratino(tipo: String) -> Control:
	var q: Control = Control.new()
	q.custom_minimum_size = Vector2(18, 20)
	q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	q.draw.connect(func() -> void:
		if tipo == "n":   # quella di adesso ha il contorno dorato
			q.draw_rect(Rect2(-2, -1, 22, 22), TemaPixel.ACCENT)
		q.draw_rect(Rect2(0, 1, 18, 18), Color.BLACK)
		q.draw_rect(Rect2(3, 4, 12, 12), PALLINI[tipo]))
	return q
