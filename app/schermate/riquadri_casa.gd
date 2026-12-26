class_name RiquadriCasa
extends RefCounted
## I riquadri della schermata «Partita» della carriera (PWA: renderHome, .hdash): la prossima partita con la linea delle giornate, le righe di classifica, le barre di Tifosi, Morale e Affiatamento
## e i pulsanti grandi. Qui si costruiscono i nodi; che cosa succede al tocco lo decide SchermataCarrieraHome.

const FONDO: Color = Color("#304564")
const SCRITTA: Color = Color("#dde6f1")
const PICCOLA: Color = Color("#d1deec")
const ARANCIO: Color = Color("#ffb83f")
const TURNI_USA: Dictionary = {"reg": "Stagione regolare", "pin": "Play-in", "nat": "Nationals", "done": "Stagione conclusa"}   # PWA: US_PHASE_NAME
const CAMPO_BREVE: Dictionary = {"H": "In casa", "A": "Trasferta", "N": "Neutro"}   # PWA: VENUE_SHORT


static func riquadro() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(FONDO, Color.BLACK, 3, Vector2(8, 4)))
	return p


static func _riga(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## La forza dell'avversaria che si mostra: `base` e' la forza della sua rosa (lo stesso numero della scelta della squadra), `plus` il bonus della difficolta' della carriera,
## che la partita aggiunge ma che la scelta della squadra non puo' conoscere (si sceglie la difficolta' dopo). Mostrarli separati evita che lo stesso club abbia due numeri diversi.
static func forza_avversaria(sv: StatoCarriera, m: Dictionary) -> Dictionary:
	var base: float = Potenza.roster_power(m["roster"]) if m.get("roster") != null else float(m["power"]) - Potenza.PW_LV
	return {"base": base, "plus": int(Js.arrotonda(float(Forza.car_diff(sv)["plus"])))}


## Il riquadro in alto a sinistra: linea delle giornate, avversaria con le forze, meteo e pubblico; senza partita, com'e' finita e dove si va. PWA: #hNext.
static func prossima(sv: StatoCarriera, ctx: ContestoCarriera, m: Variant, meteo: bool) -> PanelContainer:
	var p: PanelContainer = riquadro()
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", -1)
	p.add_child(col)
	col.add_child(LineaGiornate.crea(Cruscotto.linea(sv, ctx)))
	if m == null:
		_senza_partita(col, sv)
		return p
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 5)
	var nome: Label = _riga(str(m["name"]), 22, TemaPixel.INK)
	nome.name = "avversaria"
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stemma: Control = StemmaClub.accanto(str(m["name"]), 26, nome)
	stemma.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(stemma)
	var loro: Dictionary = forza_avversaria(sv, m)
	var pezzi: Array = [["Forza", 14, PICCOLA], ["tu", 16, PICCOLA], [str(int(Js.arrotonda(Forza.squad_power(sv)))), 22, TemaPixel.ACCENT], ["·", 22, TemaPixel.ACCENT], [str(int(Js.arrotonda(float(loro["base"])))), 22, TemaPixel.ACCENT]]
	if int(loro["plus"]) > 0:
		pezzi.append(["+%d" % int(loro["plus"]), 16, ARANCIO])   # il bonus della difficolta': il numero base e' quello della scelta della squadra
	pezzi.append(["loro", 16, PICCOLA])
	for pezzo in pezzi:
		var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], pezzo[2])
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(l)
	col.add_child(riga)
	if meteo:
		var tempo: Label = TemaPixel.etichetta("Meteo: %s" % meteo_txt(sv, m), 16, SCRITTA)
		tempo.name = "meteo"
		tempo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # si legge tutto, anche con pioggia e vento: tagliato non si poteva aprire
		col.add_child(tempo)
	var pubblico: String = PartitaCarriera.crowd_txt(sv, ctx, m)
	if pubblico != "":
		col.add_child(_riga(pubblico, 16, SCRITTA))
	return p


static func _senza_partita(col: VBoxContainer, sv: StatoCarriera) -> void:
	var titolo: String = ""
	var sotto: String = ""
	if sv.event == "camp":
		var nx: Variant = sv.d.get("next")
		if nx is Dictionary:
			titolo = str(nx.get("short", "")).replace(" Per la prossima stagione si sblocca il Campionato europeo.", "")
		sotto = "Concludi l’EUCF per iniziare il prossimo campionato." if Eucf.eu_before_new_season(sv) else "Premi e riepilogo in Lega: da lì parte la nuova stagione"
	else:
		titolo = Eucf.eu_end_txt(sv)
		sotto = "Torna al riepilogo del campionato in Lega" if Js.vero(sv.d.get("done")) else "Si torna al campionato: la prossima edizione è tra una stagione, se vi qualificate"
	for pezzo in [[titolo, 21, TemaPixel.INK], [sotto, 16, SCRITTA]]:
		var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], pezzo[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)


## PWA: meteoTxt(m).
static func meteo_txt(sv: StatoCarriera, m: Dictionary) -> String:
	var sim: MatchSim = MatchSim.new()
	var vento: Array = PartitaCarriera.career_wind(sv, sim, m)
	var tempo: int = PartitaCarriera.career_weather(sv, sim, m)
	sim.chiudi()
	var pezzi: Array[String] = []
	if tempo != 0:
		pezzi.append(Traduttore.tr_testo(str(Vento.WX_N[tempo])).to_lower() + " (prese più difficili)")
	if int(vento[0]) != 0:
		pezzi.append(Traduttore.tr_testo(str(Vento.WIND_N[int(vento[0])])).to_lower() + (": lanci lunghi più difficili" if int(vento[0]) >= 2 else ""))
	return ", ".join(pezzi) if not pezzi.is_empty() else "sereno"


## Le righe del riquadro «classifica»: [nome, valore a destra, e' la tua]. PWA: #hTab, usHomeTab, lnHomeTab, euHomeTab.
static func righe_classifica(sv: StatoCarriera, ctx: ContestoCarriera) -> Array:
	var finita: bool = Js.vero(sv.d.get("done"))
	if Mondo.is_us(sv) and not finita and sv.d["us"]["ph"] != "reg":
		var U: Dictionary = sv.d["us"]
		var N: Variant = U.get("nat")
		if U["ph"] == "nat" and N is Dictionary and not Js.vero(N.get("ord")) and Torneo16.pool_of(N, sv.team) >= 0:
			return _girone(N, Torneo16.pool_of(N, sv.team), sv.team)
		var po: Variant = sv.d.get("po")
		return [[StagioneUsa.label(sv) if po is Dictionary and Js.vero(po.get("on")) else str(TURNI_USA[U["ph"]]), "", true]]
	if Mondo.is_ln(sv) and sv.event == "camp" and not finita and sv.d["ln"]["ph"] != "grp":
		var F: Variant = sv.d["ln"].get("F")
		var po_l: Variant = sv.d.get("po")
		if not (F is Dictionary) or not (po_l is Dictionary and Js.vero(po_l.get("on"))):
			return [["Stagione conclusa" if sv.d["ln"]["ph"] == "done" else "Fase finale", "", true]]
		var li: int = int(po_l["li"])
		var posti: String = ""
		if li < (F["lv"] as Array).size():
			var lv: Dictionary = F["lv"][li]
			posti = "%s-%s" % [Traduttore.posto(int(lv["base"])), Traduttore.posto(int(lv["base"]) + (lv["T"] as Array).size() - 1)]
		return [[StagioneLega.label(sv), "", true], ["Posti in palio", posti, false]]
	if sv.event == "camp":
		var ord: Array = Calendario.ranking(sv.d["tab"], sv.d["mem"][sv.sr])
		var a: int = clampi(ord.find(sv.team) - 1, 0, maxi(0, ord.size() - 3))
		var righe: Array = []
		for i in range(a, mini(a + 3, ord.size())):
			righe.append(["%d. %s" % [i + 1, ord[i]], str(int(sv.d["tab"][ord[i]]["pts"])), ord[i] == sv.team])
		return righe
	var E: Dictionary = sv.d["eu"]
	if E["state"] == "champ":
		return [["%s d’Europa" % Eucf.champions(sv), "", true]]
	var vecchio: Variant = E.get("nat")
	if E["state"] == "out" and vecchio is Dictionary and int(vecchio["rd"]) >= 3 and not Js.vero(vecchio.get("out")):
		return [["Torneo in corso senza di voi", "", true]]
	var torneo: Dictionary = Eucf.eu_ensure(sv, ctx)
	E = sv.d["eu"]
	if E["state"] == "on" and int(torneo["rd"]) <= 2 and not Js.vero(torneo.get("ord")) and Torneo16.pool_of(torneo, sv.team) >= 0:
		return _girone(torneo, Torneo16.pool_of(torneo, sv.team), sv.team)
	return [[str(E["cur"]["label"]) if E["state"] == "on" and E.get("cur") is Dictionary else "Eliminati", "", true]]


static func _girone(N: Dictionary, p: int, mia: String) -> Array:
	var tab: Dictionary = N["tabs"][p]
	var righe: Array = []
	var ord: Array = TabelleUsa.ranking(tab, N["pools"][p])
	for i in ord.size():
		righe.append(["%d. %s" % [i + 1, ord[i]], "%d–%d" % [int(tab[ord[i]]["w"]), int(tab[ord[i]]["l"])], ord[i] == mia])
	return righe


## Il riquadro della classifica: si tocca per aprire la Lega.
static func classifica(sv: StatoCarriera, ctx: ContestoCarriera) -> SchedaScelta:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	var interno: HBoxContainer = HBoxContainer.new()
	interno.add_theme_constant_override("separation", 6)
	interno.add_child(col)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scheda: SchedaScelta = SchedaScelta.new(interno, "", Vector2(8, 5))
	scheda.name = "classifica"
	for stato in ["normal", "hover", "pressed"]:
		scheda.add_theme_stylebox_override(stato, TemaPixel.riquadro(FONDO if stato != "pressed" else TemaPixel.CHIP, Color.BLACK, 3))
	if sv.event == "camp" and sv.round == 0 and not Js.vero(sv.d.get("done")):
		col.add_child(_riga("Classifica provvisoria", 15, PICCOLA))
	for r in righe_classifica(sv, ctx):
		var fascia: PanelContainer = PanelContainer.new()
		fascia.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var stile: StyleBoxFlat = TemaPixel.riquadro(Color(1.0, 0.824, 0.247, 0.16) if r[2] else Color(0, 0, 0, 0), TemaPixel.ACCENT, 0, Vector2(0, 0))
		if r[2]:
			stile.border_width_left = 3
			stile.content_margin_left = 7
		fascia.add_theme_stylebox_override("panel", stile)
		var riga: HBoxContainer = HBoxContainer.new()
		fascia.add_child(riga)
		var nome: Label = _riga(str(r[0]), 19, TemaPixel.INK if r[2] else SCRITTA)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		riga.add_child(nome)
		var punti: Label = TemaPixel.etichetta(str(r[1]), 19, TemaPixel.ACCENT)
		punti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		riga.add_child(punti)
		col.add_child(fascia)
	for n in interno.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return scheda


## Le tre barre sotto la classifica. PWA: #hBars, statBar.
static func barre(sv: StatoCarriera) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.name = "barre"
	col.add_theme_constant_override("separation", 0)
	var tifosi: int = int(Js.arrotonda(Tifosi.fans_of(sv)))
	col.add_child(_barra("Tifosi", Tifosi.fans_of(sv), Color("#ff9a3a"), TemaPixel.etichetta("%d%%" % tifosi, 18)))
	col.add_child(_barra("Morale", sv.mor, colore_morale(sv.mor), TemaPixel.etichetta(str(int(Js.arrotonda(sv.mor))), 18)))
	col.add_child(_barra("Affiatamento", sv.chem, Color("#5ac8ff"), TemaPixel.etichetta(str(int(Js.arrotonda(sv.chem))), 18), _tasto_info()))
	return col


## Il «?» accanto ad Affiatamento apre la guida su morale, affiatamento e litigi.
static func _tasto_info() -> Button:
	var b: Button = TemaPixel.pulsante("?", "hud")
	b.name = "info_affiatamento"
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(32, 24)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/guida_squadra.tscn"))
	return b


## Il colore della barra del morale: rosso al minimo, verde al massimo, passando dal giallo.
static func colore_morale(valore: float) -> Color:
	return Color.from_hsv(0.36 * clampf(valore, 0.0, 100.0) / 100.0, 0.72, 0.95)


static func _barra(nome: String, valore: float, colore: Color, coda: Control, aiuto: Button = null) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	var l: Label = _riga(nome, 18, SCRITTA)
	l.custom_minimum_size = Vector2(98, 0)
	r.add_child(l)
	var b: Control = Control.new()
	b.custom_minimum_size = Vector2(40, 9)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color.BLACK)
		b.draw_rect(Rect2(1, 1, (b.size.x - 2.0) * clampf(roundf(valore), 0.0, 100.0) / 100.0, b.size.y - 2.0), colore))
	r.add_child(b)
	var fondo: CenterContainer = CenterContainer.new()
	fondo.custom_minimum_size = Vector2(36, 0)
	fondo.add_child(coda)
	r.add_child(fondo)
	if aiuto == null:
		var spazio: Control = Control.new()
		spazio.custom_minimum_size.x = 32
		r.add_child(spazio)
	else:
		r.add_child(aiuto)
	return r


## Un pulsante grande con disegno, titolo e riga sotto. PWA: .hbtn (.hp quello giallo). Con `in_colonna` il disegno sta sopra (il tasto «Simula»).
static func tasto(nome: String, disegno: String, titolo: String, sotto: String, principale: bool, in_colonna: bool, altezza: float) -> SchedaScelta:
	var inchiostro: Color = TemaPixel.ACCENT_INK if principale else TemaPixel.INK
	var secondo: Color = Color("#4a3d00") if principale else SCRITTA
	var interno: BoxContainer = VBoxContainer.new() if in_colonna else HBoxContainer.new()
	interno.alignment = BoxContainer.ALIGNMENT_CENTER
	interno.add_theme_constant_override("separation", 3 if in_colonna else 10)
	var scheda: SchedaScelta = SchedaScelta.new(interno, "", Vector2(10, 6), altezza)
	scheda.name = nome
	if principale:
		TemaPixel.stile_pulsante(scheda, "go")
	interno.add_child(IconaSezione.new(disegno, 26.0, inchiostro))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", -4)
	if not in_colonna:
		testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	interno.add_child(testi)
	for pezzo in [[titolo, 24 if principale else 21, inchiostro], [sotto, 15, secondo]]:
		var l: Label = TemaPixel.etichetta(pezzo[0], pezzo[1], pezzo[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
		if in_colonna:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
		testi.add_child(l)
	for n in interno.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return scheda


## Il quadratino con il numero sopra «Questa settimana», del colore della cosa piu' urgente. PWA: .hpn.
static func segnalino(su: Control, righe: Array, totale: int) -> void:
	if totale == 0:
		return
	var colore: Color = TemaPixel.GOOD
	if righe.any(func(x: Array) -> bool: return x[0] == "bad"):
		colore = TemaPixel.BAD
	elif righe.any(func(x: Array) -> bool: return x[0] == "warn"):
		colore = ARANCIO
	var p: PanelContainer = PanelContainer.new()
	p.name = "segnalino"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(colore, Color.BLACK, 2, Vector2(6, 3)))
	var l: Label = TemaPixel.etichetta(str(totale), 9, Color("#233148"), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -17
	p.offset_right = 5
	p.offset_top = -7
	su.add_child(p)
