class_name PannelloCambi
extends RefCounted
## Il pannello «Cambi» (anche quello obbligato dopo un infortunio): chi e' in campo e la panchina, a carte. Tocca un giocatore in campo e uno in panchina: si scambiano.
## PWA: #subs e renderLineupBox (50-schermate/01-cruscotto-rosa.js).


static func costruisci(p: PannelliPartita, infortunati: Array) -> void:
	var s: MatchSim = p.ses.sim
	var g: StatoPartita = s.g
	var largo: float = minf(800.0, p.get_viewport_rect().size.x - 28.0)
	var col: VBoxContainer = p._apri("", "", largo)
	var in_campo: Array = []
	for q in s.t[0]:
		in_campo.append(q.id)
	var ha_inf: bool = s.t[0].any(func(q: GiocatoreSim) -> bool: return q.inj > 0.0)
	# cambio obbligato: finche' c'e' un infortunato in campo e in panchina c'e' qualcuno che puo' entrare (mustSub)
	var deve: bool = p._forzato and ha_inf and s.sq.any(func(q: GiocatoreSim) -> bool: return not (q.inj > 0.0) and not in_campo.has(q.id))
	col.add_child(_testata(p, infortunati, ha_inf, deve))
	if p._forzato:
		col.add_child(_nota("Infortunio: scegli chi entra in campo."))
	if g.mixed:   # solo app: la regola 4-3 delle partite Mixed
		var uomini: int = s.rose.maschi_ora()
		col.add_child(_nota("Mixed: in questa meta %d uomini e %d donne. Si cambia solo tra lo stesso genere." % [uomini, 7 - uomini]))
	var scelto: Variant = p.ses.comandi.swap_sel
	if scelto != null:
		for q in s.sq:
			if q.id == int(scelto):
				col.add_child(_nota("%s · scegli chi inserire al suo posto" % q.name))
	var titolo_campo: HFlowContainer = HFlowContainer.new()
	var qui: Label = _sezione("In campo", TemaPixel.GOOD)
	qui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titolo_campo.add_child(qui)
	if s.rose.block_ids(p.ses.comandi.block_def()) != null:
		var tutti: Button = TemaPixel.pulsante("Cambia tutti e 7", "sec")
		tutti.add_theme_font_size_override("font_size", 17)
		tutti.pressed.connect(func() -> void:
			p.ses.comando("cambia_tutti")
			p._ricostruisci_cambi(infortunati))
		titolo_campo.add_child(tutti)
	col.add_child(titolo_campo)
	var sani: int = s.sq.filter(func(q: GiocatoreSim) -> bool: return q.inj <= 0.0).size()
	if sani >= 7:
		for def in [false, true]:
			var b: Button = TemaPixel.pulsante("Migliori 7 difensori" if def else "Migliori 7 attaccanti", "sec")
			b.add_theme_font_size_override("font_size", 17)
			b.pressed.connect(func() -> void:
				p.ses.comando("cambia_tutti", [def])
				p._ricostruisci_cambi(infortunati))
			titolo_campo.add_child(b)
	var prima: Array = []
	for q in s.t[0]:
		prima.append(q)
	var panchina: Array = s.sq.filter(func(q: GiocatoreSim) -> bool: return not in_campo.has(q.id))
	for gruppo in [prima, panchina]:
		if gruppo == panchina:
			col.add_child(_sezione("Panchina", TemaPixel.INTESTAZIONE))
		var fila: GridContainer = GridContainer.new()
		fila.columns = clampi(int((largo - 16.0) / (CartaCambio.MISURA + 5.0)), 1, 4)
		fila.resized.connect(func() -> void:
			fila.columns = clampi(int((fila.size.x + 5.0) / (CartaCambio.MISURA + 5.0)), 1, 4))
		fila.add_theme_constant_override("h_separation", 5)
		fila.add_theme_constant_override("v_separation", 5)
		col.add_child(fila)
		for q in gruppo:
			fila.add_child(_carta(p, q, in_campo, scelto, infortunati))


static func _sezione(testo: String, colore: Color) -> Label:
	var titolo: Label = TemaPixel.etichetta(testo, 20, colore)
	var stile: StyleBoxFlat = TemaPixel.riquadro(TemaPixel.BORDO, colore, 0, Vector2(9, 2))
	stile.border_width_left = 4
	titolo.add_theme_stylebox_override("normal", stile)
	return titolo


static func _testata(p: PannelliPartita, infortunati: Array, ha_inf: bool, deve: bool) -> HFlowContainer:
	var testa: HFlowContainer = HFlowContainer.new()
	testa.add_theme_constant_override("h_separation", 10)
	var t: Label = TemaPixel.titolo("Infortunio" if p._forzato else "Cambi", 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(t)
	if p.ses.sim.g.lines != null and not p._forzato:
		var linea: Label = TemaPixel.intestazione("Attacco" if str(p.ses.sim.g.line_k) == "o" else "Difesa")
		linea.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.BORDO, TemaPixel.LINE, 1, Vector2(8, 2)))
		linea.tooltip_text = "Linea %s: i cambi che fai valgono anche per le prossime mete di questa linea." % ("d'attacco" if str(p.ses.sim.g.line_k) == "o" else "di difesa")
		testa.add_child(linea)
	if ha_inf:
		var auto: Button = TemaPixel.pulsante("Cambio automatico", "sec")
		auto.add_theme_font_size_override("font_size", 17)
		auto.pressed.connect(func() -> void:
			p.ses.comando("cambio_automatico")
			p._ricostruisci_cambi(infortunati))
		testa.add_child(auto)
	var fatto: Button = TemaPixel.pulsante("Fatto", "go")
	fatto.add_theme_font_size_override("font_size", 18)
	fatto.custom_minimum_size = Vector2(80, 34)
	fatto.disabled = deve
	fatto.pressed.connect(p.chiudi_scelta.bind(fatto))
	testa.add_child(fatto)
	return testa


static func _nota(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Le statistiche vere, senza la forma del giorno (PWA: p.b||p.s).
static func _vere(q: GiocatoreSim) -> Dictionary:
	return q.b if q.b is Dictionary else q.s


static func _carta(p: PannelliPartita, q: GiocatoreSim, in_campo: Array, scelto: Variant, infortunati: Array) -> CartaCambio:
	var campo: bool = in_campo.has(q.id)
	var inj: bool = q.inj > 0.0
	var stato: String = ""   # PWA: swapRole: 'sel' scelto, 'tgt' si puo' scambiare con lui, 'dim' non c'entra
	if scelto != null:
		if int(scelto) == q.id:
			stato = "sel"
		else:
			stato = "tgt" if in_campo.has(int(scelto)) != campo and (campo or not inj) else "dim"
	var sotto: String = "handler" if q.role == "H" else "cutter"
	if inj:
		var stato_assenza: String = "indisponibile" if Js.vero(q.abs) else ("infortunata" if q.f else "infortunato")
		sotto = "%s, %d %s" % [stato_assenza, int(q.inj), "partite" if q.inj > 1.0 else "partita"]
	var volto: TextureRect = Ritratti.controllo({"look": q.look if not q.look.is_empty() else null, "label": q.label, "full": q.full, "name": q.name, "gen": q.gen, "f": q.f}, 55, str(p.ses.sim.g.my_name))
	var c: CartaCambio = CartaCambio.new({"ruolo": q.role, "nome": q.name, "sotto": sotto, "ovr": Overall.ovr({"s": _vere(q), "role": q.role}), "energia": q.st, "stato": stato, "in_campo": campo, "infortunato": inj}, volto)
	c.disabled = inj and not campo
	var id: int = q.id
	c.pressed.connect(func() -> void:
		p.ses.comando("cambio", [id])
		p._ricostruisci_cambi(infortunati))
	return c
