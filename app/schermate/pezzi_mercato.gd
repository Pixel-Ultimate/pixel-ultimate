class_name PezziMercato
extends RefCounted
## I pezzi grafici del Mercato (PWA: .mcard, .rchk e i dettagli .mdt di renderMarket): disegnano, non decidono nulla. I pulsanti `dettagli`, `compra` e
## `osserva` si collegano da chi li chiede.

const LARGA: float = 230.0
const FONDO: Color = Color("#2b405e")

## PWA: MK_INFO.
const INFO: Array[String] = [
	"Tutti giocatori veri, presi dalle rose: giovani promesse e giocatori in vendita dalle altre squadre del tuo campionato (costano il 20% in più: chi compri lascia la sua squadra), svincolati lasciati liberi dai club e internazionali (le stelle e giocatori dei club stranieri). Del potenziale vedi solo un intervallo: ogni osservazione lo stringe. I più forti arrivano solo con abbastanza reputazione.",
	"L’elenco si rinnova ogni 5 giornate. Per cedere un giocatore apri la sua scheda in Squadra."]


## `c`: {m, sv, volto, perche (vuoto = si puo' comprare), pot, scarto, al_posto_di}.
## `scarto` e' la differenza di Overall con il piu' debole della rosa nello stesso ruolo (`al_posto_di`): «▼ -4 rispetto a Solmi».
static func carta(c: Dictionary) -> PanelContainer:
	var m: Dictionary = c["m"]
	var o: Dictionary = m["o"]
	var sv: StatoCarriera = c["sv"]
	var pos: String = c["pos"]
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(LARGA, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tinta := CartaGiocatore.tinta(pos)
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(CartaGiocatore.FONDO, Color("#122138"), 2, Vector2(3, 3)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var linea := ColorRect.new()
	linea.color = tinta
	linea.custom_minimum_size.y = 4
	v.add_child(linea)
	var identita := PanelContainer.new()
	var fondo := Color(CartaGiocatore.FASCE.get(pos, "#314b73")).darkened(0.35)
	identita.add_theme_stylebox_override("panel", TemaPixel.riquadro(fondo, Color.TRANSPARENT, 0, Vector2(4, 3)))
	v.add_child(identita)
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 6)
	identita.add_child(testa)
	var foto := PanelContainer.new()
	foto.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#192236"), Color.TRANSPARENT, 0, Vector2.ZERO))
	foto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foto.add_child(Ritratti.controllo(c["volto"], 67, sv.team))
	testa.add_child(foto)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_theme_constant_override("separation", 1)
	testa.add_child(t)
	var nome := _due_righe("%s%s" % [str(o.get("label", o.get("n"))), "  ★" if m.get("star") else ""], 19, TemaPixel.INK)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.add_child(nome)
	t.add_child(_testo("%s · %s" % [Traduttore.tr_testo(Overall.POS_NAME[pos]), Traduttore.tr_testo("%d anni" % int(o["age"]))], 16, tinta.lightened(0.42)))
	var voto := HBoxContainer.new()
	voto.add_theme_constant_override("separation", 9)
	t.add_child(voto)
	voto.add_child(TemaPixel.etichetta(str(c["ovr"]), 17, Color.WHITE, true))
	voto.add_child(_fisso("POT  %s" % c["pot"], 15, TemaPixel.INTESTAZIONE))
	var confronto_ruolo := VBoxContainer.new()
	confronto_ruolo.custom_minimum_size.y = 28
	confronto_ruolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	confronto_ruolo.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(confronto_ruolo)
	if c.has("scarto"):
		var d: int = c["scarto"]
		var cambio := _testo("%s %s%d %s %s" % ["▲" if d > 0 else ("▼" if d < 0 else "="), "+" if d > 0 else "", d, Traduttore.tr_testo("rispetto a"), c["al_posto_di"]], 16, Color("#51e4c4") if d > 0 else (Color("#ff8a8d") if d < 0 else TemaPixel.INK))
		cambio.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color.TRANSPARENT, Color.TRANSPARENT, 0, Vector2(6, 1)))
		confronto_ruolo.add_child(cambio)
	var conto := PanelContainer.new()
	conto.add_theme_stylebox_override("panel", TemaPixel.riquadro(FONDO, Color.TRANSPARENT, 0, Vector2(7, 5)))
	v.add_child(conto)
	var soldi := HBoxContainer.new()
	conto.add_child(soldi)
	var prezzo := VBoxContainer.new()
	prezzo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	soldi.add_child(prezzo)
	prezzo.add_child(_fisso("PREZZO", 13, TemaPixel.INTESTAZIONE))
	prezzo.add_child(_fisso("%d %s" % [int(m["price"]), TraduzioneGioco.MONETA], 21, TemaPixel.ACCENT))
	var paga := VBoxContainer.new()
	soldi.add_child(paga)
	var stipendio: String = Js.stringa(Js.arrotonda(Economia.wage_of(o) / 1.5) / 10.0).replace(".", ",")
	for l in [_fisso("STIPENDIO", 13, TemaPixel.INTESTAZIONE), _fisso(Traduttore.tr_testo("%s / partita") % stipendio, 16, TemaPixel.INK)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		paga.add_child(l)
	var spazio := Control.new()
	spazio.custom_minimum_size.y = 6
	v.add_child(spazio)
	var azioni: HBoxContainer = HBoxContainer.new()
	azioni.add_theme_constant_override("separation", 6)
	v.add_child(azioni)
	var dettagli: Button = TemaPixel.pulsante("Dettagli", "sec")
	dettagli.name = "dettagli"
	var perche: String = c["perche"]
	var compra: Button = TemaPixel.pulsante("Acquista" if perche == "" else perche, "go" if perche == "" else "sec")
	compra.name = "compra"
	compra.disabled = perche != ""
	compra.size_flags_stretch_ratio = 1.9
	for b in [dettagli, compra]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 16)
		azioni.add_child(b)
	return p


## Compatibilità tattica, motivazione e rapporto dell’osservatore.
static func dettagli(sv: StatoCarriera, m: Dictionary) -> Control:
	var o: Dictionary = m["o"]
	var col: VBoxContainer = PezziClub.scheda("")
	col.add_theme_constant_override("separation", 7)
	var pannello: PanelContainer = col.get_parent() as PanelContainer
	pannello.name = "rapporto_mercato"
	var compatibilita: int = Mercato.fit_of(sv, o)
	var giudizio: String = "Buona: inserimento rapido." if compatibilita > 0 else ("Bassa: serve più tempo per inserirsi." if compatibilita < 0 else "Neutra.")
	col.add_child(_testo("%s: %s" % [Traduttore.tr_testo("Compatibilità tattica"), Traduttore.tr_testo(giudizio)], 18, RiquadriCasa.SCRITTA))
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		col.add_child(_testo("%s: %s (%s)." % [Traduttore.tr_testo("Motivazione"), Traduttore.tr_testo(Tifosi.MOT[m["mot"]][0]).to_lower(), Traduttore.tr_testo(Tifosi.MOT[m["mot"]][1])], 18, RiquadriCasa.SCRITTA))
	var osservazioni: int = int(o.get("sk", 0))
	if osservazioni == 0:
		col.add_child(_testo("Fai una prima osservazione per sbloccare il rapporto.", 18, TemaPixel.INK))
	else:
		for riga in RapportoGiocatore.righe_osservatore(sv, o):
			col.add_child(RapportoGiocatore.riga(riga, TemaPixel.INK, 18))
	var al_massimo: bool = osservazioni >= 3
	var osserva: Button = TemaPixel.pulsante("Osservato al massimo" if al_massimo else "Osserva · %d crediti" % Mercato.scout_cost(sv, o), "sec")
	osserva.name = "osserva"
	osserva.disabled = al_massimo or sv.cash < Mercato.scout_cost(sv, o)
	osserva.add_theme_font_size_override("font_size", 18)
	col.add_child(osserva)
	col.add_child(_testo("Ogni osservazione riduce l’incertezza sul potenziale.", 16, TemaPixel.MUTE))
	return pannello


static func confronto(sv: StatoCarriera, o: Dictionary) -> Control:
	var titolare: Variant = ProgressioneClub.cmp_target(sv, o)
	var col: VBoxContainer = PezziClub.scheda("")
	if titolare == null:
		for pezzo in SchedaGiocatore.gruppi_attributi(o):
			col.add_child(pezzo)
	else:
		var nome: String = Notizie.pname(titolare)
		col.add_child(_testo("%s %s, %s" % [Traduttore.tr_testo("Confronto con"), nome, Traduttore.tr_testo("il titolare più debole nel ruolo")], 18, TemaPixel.MUTE))
		var tabella: GridContainer = RapportoGiocatore.confronto(o, titolare, str(o.get("label", o.get("n"))), nome, false, 18)
		tabella.add_theme_constant_override("v_separation", 4)
		for i in range(0, tabella.get_child_count(), tabella.columns):
			var voce := tabella.get_child(i) as Label
			voce.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			voce.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			voce.custom_minimum_size.x = 94
		for i in [1, 2]:
			var intestazione := tabella.get_child(i) as Label
			intestazione.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			intestazione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			intestazione.custom_minimum_size.x = 84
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
	var spazio := TemaPixel.riquadro(TemaPixel.CHIP, TemaPixel.BORDO, 1, Vector2(6, 2))
	spazio.content_margin_left = 30.0
	for stato in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(stato, spazio)
	b.custom_minimum_size = Vector2(0, 34)
	b.draw.connect(func() -> void:
		var r: Rect2 = Rect2(5, (b.size.y - 20.0) / 2.0, 20, 20)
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
