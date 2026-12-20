class_name SchermataUtEroi
extends GuscioSchermata
## La collezione conserva i premi ricevuti. Per giocare, scegli gli eroi nel draft della partita.


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("hm")):
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("I tuoi eroi", "res://app/schermate/ut_real.tscn")
	_mostra()


## PWA: renderUtHero.
func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	var hc: Dictionary = ut["hc"]
	var info: Label = TemaPixel.etichetta("Scegli gli eroi nel draft. Tocca il loro pulsante in partita quando la carica è pronta.", 17, TemaPixel.INK)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(info)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 10)
	scorri.add_child(colonna)
	var largo: float = minf(820.0, get_viewport_rect().size.x - Layout.margine("left") - Layout.margine("right") - 40.0)
	var riquadro: PanelContainer = PanelContainer.new()   # PWA: .qhero
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#304564"), Color.BLACK, 3, Vector2(12, 8))
	stile.shadow_color = Color.BLACK
	stile.shadow_size = 1
	stile.shadow_offset = Vector2(4, 4)
	riquadro.add_theme_stylebox_override("panel", stile)
	colonna.add_child(riquadro)
	var eroi: GridContainer = _griglia(clampi(int(largo / 232.0), 1, 3), 14, 5)
	riquadro.add_child(eroi)
	for k in Superpoteri.HERO_K:
		eroi.add_child(_scheda_eroe(str(k), int(hc.get(k, 0))))


func _griglia(colonne: int, tra_colonne: int, tra_righe: int) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = colonne
	g.add_theme_constant_override("h_separation", tra_colonne)
	g.add_theme_constant_override("v_separation", tra_righe)
	return g


func _scheda(nome: String, interno: Container, fondo: String, bordo: Color, margine: Vector2) -> SchedaScelta:
	var s: SchedaScelta = SchedaScelta.new(interno, "", margine)
	s.name = nome
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	for stato in ["normal", "hover", "pressed", "disabled"]:
		s.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color(fondo), bordo, 2))
	return s


## PWA: .qhe. L'icona, il nome con i pallini del livello e che cosa fa.
func _scheda_eroe(k: String, lv: int) -> SchedaScelta:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var bordo: Color = TemaPixel.ACCENT if lv > 0 else Color("#3e597d")
	var s: SchedaScelta = _scheda("eroe_" + k, riga, "#3c5677" if lv > 0 else "#233148", bordo, Vector2(8, 5))
	riga.add_child(IconaEroe.new(k))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", -2)
	riga.add_child(testi)
	var h: Dictionary = Superpoteri.HERO[k]
	var nome: HBoxContainer = HBoxContainer.new()
	nome.add_theme_constant_override("separation", 6)
	testi.add_child(nome)
	var n: Label = TemaPixel.etichetta(str(h["n"]), 16, TemaPixel.INK)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.add_child(n)
	if lv > 0:
		nome.add_child(_pallini(lv))
	var sotto: String = "Nella collezione" if lv > 0 else "Non ancora trovato"
	for pezzo in [sotto, DraftEroi.ABILITA[k]]:
		var t: Label = TemaPixel.etichetta(pezzo, 15, Color("#dde6f1"))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_theme_constant_override("line_spacing", -4)
		testi.add_child(t)
	for x in s.contenuto.find_children("*", "Control", true, false):
		(x as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.focus_mode = Control.FOCUS_NONE
	return s


## PWA: heroLvDots. Cinque quadratini, pieni fino al livello.
func _pallini(lv: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 2)
	for i in DraftEroi.LV_MAX:
		var q: Panel = Panel.new()
		q.custom_minimum_size = Vector2(8, 8)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.ACCENT if i < lv else Color("#3e597d"), Color.BLACK, 1))
		r.add_child(q)
	return r
