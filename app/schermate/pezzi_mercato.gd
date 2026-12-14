class_name PezziMercato
extends RefCounted
## I pezzi grafici del Mercato (PWA: .mcard, .rchk e i dettagli .mdt di renderMarket): disegnano, non decidono nulla. I pulsanti `dettagli`, `compra` e
## `osserva` si collegano da chi li chiede.

# Stili immutabili condivisi fra le carte (tre ruoli).
static var _bordi: Dictionary = {}
static var _cornice: StyleBoxFlat
static var _scarto: StyleBoxFlat

const LARGA: float = 240.0   # PWA: .mgrid, colonne di almeno 250px
const FONDO: Color = Color("#374f70")

## PWA: MK_INFO.
const INFO: Array[String] = [
	"Tutti giocatori veri, presi dalle rose: giovani promesse e giocatori in vendita dalle altre squadre del tuo campionato (costano il 20% in più: chi compri lascia la sua squadra), svincolati lasciati liberi dai club e internazionali (le stelle e giocatori dei club stranieri). Del potenziale vedi solo un intervallo: ogni osservazione lo stringe. I più forti arrivano solo con abbastanza reputazione.",
	"L’elenco si rinnova ogni 5 giornate. Per cedere un giocatore apri la sua scheda in Squadra."]


## `c`: {m, sv, volto, perche (vuoto = si puo' comprare), pot, scarto, al_posto_di}.
static func carta(c: Dictionary) -> PanelContainer:
	var m: Dictionary = c["m"]
	var o: Dictionary = m["o"]
	var sv: StatoCarriera = c["sv"]
	var pos: String = c["pos"]
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(LARGA, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _bordi.has(pos):
		var stile: StyleBoxFlat = TemaPixel.riquadro(FONDO, Color(CartaGiocatore.COL_RUOLO.get(pos, "#2f7bff")), 2, Vector2(7, 4))
		stile.border_width_top = 4
		stile.shadow_color = Color.BLACK
		stile.shadow_size = 1
		stile.shadow_offset = Vector2(0, 3)
		_bordi[pos] = stile
	p.add_theme_stylebox_override("panel", _bordi[pos])
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 5)
	var identita := PanelContainer.new()
	var tinta: Color = Color(CartaGiocatore.COL_RUOLO.get(pos, "#2f7bff"))
	identita.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.BORDO.lerp(tinta, 0.18), tinta, 0, Vector2(3, 2)))
	v.add_child(identita)
	identita.add_child(testa)
	var cornice: PanelContainer = PanelContainer.new()
	if _cornice == null:
		_cornice = TemaPixel.riquadro(Color(0, 0, 0, 0.25), Color.BLACK, 2, Vector2.ZERO)
	cornice.add_theme_stylebox_override("panel", _cornice)
	cornice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cornice.add_child(Ritratti.controllo(c["volto"], 46, sv.team))
	testa.add_child(cornice)
	var t: VBoxContainer = VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", -3)
	testa.add_child(t)
	var nome_giocatore: Label = _due_righe("%s%s" % [str(o.get("label", o.get("n"))), "  ★" if m.get("star") else ""], 19, TemaPixel.INK)
	nome_giocatore.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.add_child(nome_giocatore)
	t.add_child(_testo("%s · %d" % [Traduttore.tr_testo(Overall.POS_NAME[pos]), int(o["age"])], 16, TemaPixel.INTESTAZIONE))
	testa.add_child(CartaGiocatore.bollo_ovr(c["ovr"], 22))
	# la griglia dà a tutte le carte di una riga l'altezza della più alta (nome o motivazione su più righe):
	# lo spazio elastico porta potenziale, prezzo e pulsanti in fondo, allineati da una carta all'altra
	var spinta: Control = Control.new()
	spinta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(spinta)
	var dati: HFlowContainer = HFlowContainer.new()
	dati.add_theme_constant_override("h_separation", 10)
	v.add_child(dati)
	dati.add_child(_fisso("Pot.", 15, RiquadriCasa.SCRITTA))
	dati.add_child(_fisso(str(c["pot"]), 15, TemaPixel.ACCENT))
	if c.has("scarto"):
		var d: int = c["scarto"]
		var cambio: Label = _fisso("%s %s%d su %s" % ["▲" if d > 0 else ("▼" if d < 0 else "="), "+" if d > 0 else "", d, c["al_posto_di"]], 14, Color("#8cf0a8") if d > 0 else (Color("#ff8a8d") if d < 0 else TemaPixel.INK))
		if _scarto == null:
			_scarto = TemaPixel.riquadro(Color("#1d293c"), Color.BLACK, 2, Vector2(6, 1))
		cambio.add_theme_stylebox_override("normal", _scarto)
		dati.add_child(cambio)
	var soldi: HBoxContainer = HBoxContainer.new()
	v.add_child(soldi)
	var paga: Label = _fisso("stip. %s/partita" % Js.stringa(Js.arrotonda(Economia.wage_of(o) / 1.5) / 10.0).replace(".", ","), 13, Color("#d1deec"))
	paga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	soldi.add_child(paga)
	soldi.add_child(_fisso("%d %s" % [int(m["price"]), TraduzioneGioco.MONETA], 19, TemaPixel.ACCENT))
	var azioni: HBoxContainer = HBoxContainer.new()
	azioni.add_theme_constant_override("separation", 6)
	v.add_child(azioni)
	var dettagli: Button = TemaPixel.pulsante("Dettagli", "sec")
	dettagli.name = "dettagli"
	var perche: String = c["perche"]
	var compra: Button = TemaPixel.pulsante("Acquista" if perche == "" else perche, "go" if perche == "" else "sec")
	compra.name = "compra"
	compra.disabled = perche != ""
	for b in [dettagli, compra]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 16)
		azioni.add_child(b)
	return p


## Compatibilità tattica, motivazione e rapporto dell’osservatore.
static func dettagli(sv: StatoCarriera, m: Dictionary) -> Control:
	var o: Dictionary = m["o"]
	var col: VBoxContainer = PezziClub.scheda("Rapporto dell’osservatore")
	var pannello: PanelContainer = col.get_parent() as PanelContainer
	pannello.name = "rapporto_mercato"
	var compatibilita: int = Mercato.fit_of(sv, o)
	var giudizio: String = "Buona: inserimento rapido." if compatibilita > 0 else ("Bassa: serve più tempo per inserirsi." if compatibilita < 0 else "Neutra.")
	col.add_child(_testo("%s: %s" % [Traduttore.tr_testo("Compatibilità tattica"), Traduttore.tr_testo(giudizio)], 15, RiquadriCasa.SCRITTA))
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		col.add_child(_testo("%s: %s (%s)." % [Traduttore.tr_testo("Motivazione"), Traduttore.tr_testo(Tifosi.MOT[m["mot"]][0]).to_lower(), Traduttore.tr_testo(Tifosi.MOT[m["mot"]][1])], 15, RiquadriCasa.SCRITTA))
	var osservazioni: int = int(o.get("sk", 0))
	if osservazioni == 0:
		col.add_child(_testo("Fai una prima osservazione per sbloccare il rapporto.", 15, TemaPixel.INK))
	else:
		for riga in RapportoGiocatore.righe_osservatore(sv, o):
			col.add_child(RapportoGiocatore.riga(riga, TemaPixel.INK, 15))
	var al_massimo: bool = osservazioni >= 3
	var osserva: Button = TemaPixel.pulsante("Osservato al massimo" if al_massimo else "Osserva · %d crediti" % Mercato.scout_cost(sv, o), "sec")
	osserva.name = "osserva"
	osserva.disabled = al_massimo or sv.cash < Mercato.scout_cost(sv, o)
	osserva.add_theme_font_size_override("font_size", 15)
	col.add_child(osserva)
	col.add_child(_testo("Ogni osservazione riduce l’incertezza sul potenziale.", 13, RiquadriCasa.PICCOLA))
	return pannello


static func confronto(sv: StatoCarriera, o: Dictionary) -> Control:
	var titolare: Variant = ProgressioneClub.cmp_target(sv, o)
	var col: VBoxContainer = PezziClub.scheda("Attributi")
	if titolare == null:
		for pezzo in SchedaGiocatore.gruppi_attributi(o):
			col.add_child(pezzo)
	else:
		var nome: String = Notizie.pname(titolare)
		col.add_child(_testo("%s %s, %s" % [Traduttore.tr_testo("Confronto con"), nome, Traduttore.tr_testo("il titolare più debole nel ruolo")], 15, TemaPixel.MUTE))
		var tabella: GridContainer = RapportoGiocatore.confronto(o, titolare, str(o.get("label", o.get("n"))), nome, true)
		for i in range(0, tabella.get_child_count(), tabella.columns):
			(tabella.get_child(i) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(tabella)
	return col.get_parent() as Control


## PWA: .rchk. La casella con la scritta accanto, tutta da toccare.
static func casella(testo: String, spuntata: bool) -> Button:
	var b: Button = Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = testo
	b.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	b.add_theme_font_size_override("font_size", 16)
	var spazio: StyleBoxEmpty = StyleBoxEmpty.new()
	spazio.content_margin_left = 30.0
	for stato in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(stato, spazio)
	b.custom_minimum_size = Vector2(0, 34)
	b.draw.connect(func() -> void:
		var r: Rect2 = Rect2(0, (b.size.y - 20.0) / 2.0, 20, 20)
		b.draw_rect(r, TemaPixel.ACCENT if spuntata else Color.WHITE)
		if spuntata:
			b.draw_polyline(PackedVector2Array([r.position + Vector2(4, 10), r.position + Vector2(8, 14), r.position + Vector2(16, 6)]), Color("#1d1700"), 3.0))
	return b


static func _testo(s: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(s, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## PWA: .mn b, .mn small: al massimo due righe.
static func _due_righe(s: String, dimensione: int, colore: Color) -> Label:
	var l: Label = _testo(s, dimensione, colore)
	l.max_lines_visible = 2
	l.add_theme_constant_override("line_spacing", -3)
	return l


static func _fisso(s: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(s, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l
