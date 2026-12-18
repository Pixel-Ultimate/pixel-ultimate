class_name SchermataCarrieraSquadra
extends GuscioSchermata
## La scelta della squadra con cui iniziare la carriera (PWA: «Scegli la divisione», «Scegli il campionato» sulle bandiere, «Scegli la tua squadra» a griglia con
## l'anteprima della rosa, la squadra del cuore e il subentro; 50-schermate/16-scelta-campionato.js, 12-allenatore-scelta.js, 15-usa-schermate.js, 19-leghe-schermate.js).

## PWA: IT_FMT. Il formato di ogni serie italiana.
const FORMATO_IT: Dictionary = {
	"A": "Serie A: girone unico, sola andata (15 partite); playoff fra le prime 4. Retrocedono le ultime 2. Prime 3 all’EUCF.",
	"B": "Serie B: girone unico, sola andata (13 partite); 1ª promossa, 2ª-5ª spareggio per la promozione. Retrocedono le ultime 2.",
	"C": "Serie C: girone unico, sola andata (15 partite); 1ª promossa, 2ª-5ª spareggio per la promozione.",
}
const NOTA_LEGHE: String = "Dove vuoi allenare? Poi scegli la squadra: prima di sceglierla puoi vederne il roster. Più avanti puoi ricevere offerte anche dagli altri campionati."
const NOTA_SUBENTRO: String = "Scegli la serie: una squadra in crisi ti chiama a una giornata dalla fine. Hai una sola partita per salvarla; poi comincia l’estate."

## Dove si era quando si e' passati all'allenatore: «‹ Indietro» da li' torna alla stessa pagina. {div, lega, gruppo}.
static var ripresa: Dictionary = {}
static var _forze: Dictionary = {}   # forza con cui si parte davvero (la rosa dell'anteprima)

var _div: String = ""   # "" = da scegliere, "m" maschile, "w" femminile, "x" Mixed (solo app)
var _lega: String = ""   # id del campionato scelto
var _gruppo: String = ""   # serie, Conference o livello mostrato
var _modo: String = "cuore"
var _relief: String = ""
var _passi: Passi

var _schede_club: CostruzioneProgressiva
var _rose_anteprima: Dictionary[String, Array] = {}


func _ready() -> void:
	_schede_club = CostruzioneProgressiva.new()
	add_child(_schede_club)
	costruisci("Scegli la divisione", "res://app/schermate/carriera_slot.tscn")
	al_indietro = _indietro
	_passi = Passi.new(1)
	in_testata(_passi)
	if not ripresa.is_empty():
		_div = ripresa["div"]
		_lega = ripresa["lega"]
		_gruppo = ripresa["gruppo"]
		ripresa = {}
	_mostra()


func _indietro() -> void:
	if _lega != "":
		_lega = ""
	elif _div != "":
		_div = ""
	else:
		Navigazione.apri("res://app/schermate/carriera_slot.tscn")
		return
	_mostra()


## Il campionato e' femminile?
func _donne(lk: String) -> bool:
	return Mondo.lega_donne(lk)


## I campionati di una divisione: quelli della PWA nel loro ordine, poi i Mixed (solo app).
func _leghe_di(div: String) -> Array:
	return SchermataPartitaVeloce.leghe(div)


## PWA: LEAGUES[].name.
func _nome_lega(lk: String, divisione_visibile: bool = false) -> String:
	if lk == "IT":
		return "Campionato italiano"
	if (lk == "UW" or lk == "UM") and divisione_visibile:
		return "USA"
	if Mondo.us_league(lk):
		return StagioneUsa.league_name(lk)
	var nome: String = str(FormatiLeghe.def(lk)["name"])
	return nome.trim_suffix(" · Women").trim_suffix(" · Mixed") if divisione_visibile and (_donne(lk) or Mondo.lega_mixed(lk)) else nome


## PWA: LEAGUES[].ser().
func _serie_lega(lk: String) -> String:
	if lk == "IT":
		return "Serie A · Serie B · Serie C"
	if Mondo.us_league(lk):
		return "%d Conference" % StagioneUsa.ck().size()
	return " · ".join((FormatiLeghe.def(lk)["tiers"] as Array).map(func(t: Dictionary) -> String: return str(t["name"])))


## I gruppi in cui si divide l'elenco dei club: [chiave, nome].
func _gruppi(lk: String) -> Array:
	if lk == "IT":
		return ["A", "B", "C"].map(func(s: String) -> Array: return [s, Campionato.SERIES_NAME[s]])
	if Mondo.us_league(lk):
		return StagioneUsa.ck().map(func(c: String) -> Array: return [c, str(Dati.usa()["conf"][c])])
	return (FormatiLeghe.def(lk)["tiers"] as Array).map(func(t: Dictionary) -> Array: return [t["id"], t["name"]])


## I nomi dei club di un gruppo, nell'ordine della PWA (serie italiana come nei dati, USA per ranking, leghe per forza). La squadra del cuore va in cima.
func _club(lk: String, g: String) -> Array:
	var out: Array = []
	if lk == "IT":
		out = (Dati.italia()["serie"][g] as Array).duplicate()
	elif Mondo.us_league(lk):
		var team: Dictionary = ClubUsa.team()
		out = ClubUsa.clubs(lk).filter(func(n: String) -> bool: return team[n]["conf"] == g)
		out = Js.ordina_stabile(out, func(a: String, b: String) -> float: return float(team[a]["rank"]) - float(team[b]["rank"]))
	else:
		var by: Dictionary = FormatiLeghe.by()
		out = Mondo.ln_clubs(lk).filter(func(n: String) -> bool: return by[n]["t"] == g)
		out = Js.ordina_stabile(out, func(a: String, b: String) -> float: return float(by[b]["p"]) - float(by[a]["p"]))
	var cuore: String = _cuore(lk)
	if out.has(cuore):
		out.erase(cuore)
		out.push_front(cuore)
	return out


func _tutti_i_club(lk: String) -> Array:
	var out: Array = []
	for g in _gruppi(lk):
		out.append_array(_club(lk, g[0]))
	return out


## PWA: LEAGUES[].roster(n): la rosa con cui partiresti.
static func rosa_anteprima(lk: String, n: String) -> Array:
	if lk == "IT":
		return Italia.rosa_anteprima(n)
	if Mondo.us_league(lk):
		return RoseUsa.us_roster(n, "preview|" + n, {}, 1)
	return RoseLega.ln_roster(n, "preview|" + n, {}, 1)


## PWA: previewPower, usPreview, lnPreview.
func _forza(lk: String, n: String) -> int:
	if not _forze.has(n):
		_forze[n] = int(Js.arrotonda(Potenza.roster_power(_anteprima(lk, n))))
	return _forze[n]


func _anteprima(lk: String, n: String) -> Array:
	var chiave: String = lk + "|" + n
	if not _rose_anteprima.has(chiave):
		if _rose_anteprima.size() == 8:
			_rose_anteprima.erase(_rose_anteprima.keys()[0])
		_rose_anteprima[chiave] = rosa_anteprima(lk, n)
	return _rose_anteprima[chiave]


## PWA: favGet, favSet. La squadra del cuore del campionato ("" se non c'e').
func _cuore(lk: String) -> String:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	return "" if imp == null else str((imp.ottieni("cuore") as Dictionary).get(lk, ""))


func _cambia_cuore(lk: String, n: String) -> void:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	if imp == null:
		return
	var tutti: Dictionary = (imp.ottieni("cuore") as Dictionary).duplicate()
	if str(tutti.get(lk, "")) == n:
		tutti.erase(lk)
	else:
		tutti[lk] = n
	imp.imposta("cuore", tutti)


func _mostra() -> void:
	_schede_club.avvia(0, Callable())
	ContestoTesti.dichiara(self, _div == "w")
	svuota()
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	var squadre: bool = _lega != ""
	imposta_titolo("Scegli la tua squadra" if squadre else ("Scegli il campionato" if _div != "" else "Scegli la divisione"))
	_passi.queue_free()
	_passi = Passi.new(2 if squadre else 1)
	in_testata(_passi)
	if squadre:
		_mostra_squadre(col)
	elif _div != "":
		_mostra_leghe(col)
	else:
		_mostra_divisione(col)


func _nota(col: Container, testo: String) -> void:
	var n: Label = TemaPixel.etichetta(testo, 18, TemaPixel.MUTE)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_constant_override("line_spacing", -4)
	col.add_child(n)


func _griglia(col: Container, colonne: int) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = colonne
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	col.add_child(g)
	return g


## Quante colonne di larghezza almeno `minima` stanno nello schermo.
func _colonne(minima: float, massimo: int) -> int:
	return clampi(int(get_viewport_rect().size.x / minima), 1, massimo)


func _mostra_divisione(col: Container) -> void:
	var divisioni: Array = [["m", "Maschile"], ["w", "Femminile"]]
	if not _leghe_di("x").is_empty():
		divisioni.append(["x", "Mixed"])
	_nota(col, "Vuoi allenare una squadra maschile, femminile o Mixed? Le divisioni sono separate: le squadre femminili e quelle Mixed giocano solo tra loro." if divisioni.size() > 2
		else "Vuoi allenare una squadra maschile o femminile? Le due divisioni sono separate: le squadre femminili giocano solo tra loro.")
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL   # le due schede riempiono lo spazio sotto la nota
	var g: GridContainer = _griglia(col, _colonne(400.0 if divisioni.size() == 2 else 260.0, divisioni.size()))
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	for d in divisioni:
		var leghe: Array = _leghe_di(d[0])
		var s: SchedaScelta = SchedaScelta.new(null, "", Vector2(16, 12), 150.0)
		s.name = "divisione_" + str(d[0])
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
		(s.contenuto as VBoxContainer).add_theme_constant_override("separation", 6)
		var testata: HBoxContainer = HBoxContainer.new()   # «Maschile» e, a destra, quanti campionati e squadre ci sono
		testata.mouse_filter = Control.MOUSE_FILTER_IGNORE
		testata.add_theme_constant_override("separation", 10)
		var titolo: Label = TemaPixel.etichetta(d[1], 36, TemaPixel.ACCENT)
		titolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testata.add_child(titolo)
		var conti: Label = TemaPixel.etichetta("1 campionato" if leghe.size() == 1 else "%d campionati" % leghe.size(), 18, TemaPixel.MUTE)
		conti.mouse_filter = Control.MOUSE_FILTER_IGNORE
		conti.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		testata.add_child(conti)
		# La testata può essere più larga dell'elenco, soprattutto in «Femminile».
		# Si misura la scheda esterna, perché il contenuto ha già la larghezza minima del testo.
		s.resized.connect(func() -> void:
			var compatta: bool = s.size.x < 270
			titolo.add_theme_font_size_override("font_size", 28 if compatta else 36)
			conti.add_theme_font_size_override("font_size", 16 if compatta else 18))
		s.contenuto.add_child(testata)
		var linea: ColorRect = ColorRect.new()   # separa il titolo dall'elenco
		linea.color = TemaPixel.BORDO
		linea.custom_minimum_size.y = 2
		linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.contenuto.add_child(linea)
		var elenco: VBoxContainer = VBoxContainer.new()   # una riga per campionato, con la sua bandiera: si vede subito cosa c'è dentro
		elenco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elenco.add_theme_constant_override("separation", 6)
		elenco.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for lk in leghe:
			elenco.add_child(_riga_lega(lk, divisioni.size() > 2))
		s.contenuto.add_child(elenco)
		var scegli: Label = TemaPixel.etichetta("Scegli ›", 20, TemaPixel.ACCENT)   # dice che la scheda intera si tocca
		scegli.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scegli.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s.contenuto.add_child(scegli)
		s.pressed.connect(func() -> void:
			_div = d[0]
			_mostra())
		g.add_child(s)


## Una riga dell'elenco di una divisione: la bandierina a colori pieni, il nome del campionato e, a destra, quante squadre ha.
## `breve`: con tre divisioni affiancate i campionati maschili si chiamano solo con il paese (il nome intero non ci starebbe).
func _riga_lega(lk: String, breve: bool = false) -> Control:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 10)
	var bandierina: Control = Control.new()
	bandierina.custom_minimum_size = Vector2(36, 24)
	bandierina.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bandierina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bandierina.draw.connect(func() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, bandierina.size)
		Bandiere.disegna(bandierina, r.grow(-1.0), lk, false)
		bandierina.draw_rect(r, Color("#14202e"), false, 1.0))   # un filo scuro: i bianchi delle bandiere non si confondono con la scheda
	riga.add_child(bandierina)
	var nome: Label = TemaPixel.etichetta(SchermataPartitaVeloce.linguetta(lk) if breve and SchermataPartitaVeloce.divisione(lk) == "m" else _nome_lega(lk, true), 22)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var quante: Label = TemaPixel.etichetta(("%d" if breve else "%d squadre") % _tutti_i_club(lk).size(), 17, TemaPixel.MUTE)
	quante.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(quante)
	return riga


func _mostra_leghe(col: Container) -> void:
	_nota(col, NOTA_LEGHE)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL   # le schede dei campionati si distribuiscono su tutta l'altezza
	var g: GridContainer = _griglia(col, _colonne(260.0, 3))
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for lk in _leghe_di(_div):
		var s: SchedaScelta = SchedaScelta.new(null, lk, Vector2(16, 14), 132.0)
		s.name = "lega_" + str(lk)
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
		(s.contenuto as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		s.riga(_nome_lega(lk, true), 28)
		s.riga(_serie_lega(lk), 22)
		s.riga("%d squadre" % _tutti_i_club(lk).size(), 22)
		s.pressed.connect(_scegli_lega.bind(lk))
		g.add_child(s)


## PWA: selectLeague(l). Dove ci sono giocatori generati lo si dice prima di entrare.
func _scegli_lega(lk: String) -> void:
	_lega = lk
	_gruppo = _gruppi(lk)[0][0]
	_modo = "cuore"
	_relief = ""
	if _ha_generati(lk):
		_avviso_generati()
	else:
		_mostra()


func _ha_generati(lk: String) -> bool:
	if lk == "IT":
		var reali: Dictionary = Dati.italia()["real"]
		return _tutti_i_club(lk).any(func(n: String) -> bool: return (reali.get(n, []) as Array).size() < 9)
	return _tutti_i_club(lk).any(func(n: String) -> bool: return rosa_anteprima(lk, n).any(func(o: Dictionary) -> bool: return Js.vero(o.get("gen"))))


func _avviso_generati() -> void:
	var col: VBoxContainer = finestra("Attenzione: roster non completamente reali", "In questo campionato alcune squadre hanno giocatori generati dal gioco, perché non erano disponibili roster completi o fonti affidabili.", 570.0)
	_nota(col, "Questi giocatori e alcuni dei loro dati potrebbero non corrispondere a persone reali. Se hai informazioni più precise, aiutaci a migliorare i roster.")
	_nota(col, "Scrivici: pix3l.ultimate@gmail.com")
	var ok: Button = TemaPixel.pulsante("Ho capito, continua", "go")
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	col.add_child(ok)


## Una fila di linguette larghe uguali (PWA: .qtabs).
func _linguette(col: Container, voci: Array, scelta: String, azione: Callable) -> void:
	var g: GridContainer = _griglia(col, mini(voci.size(), _colonne(150.0, 8)))
	for v in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "acceso" if v[0] == scelta else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(azione.bind(v[0]))
		g.add_child(b)


func _mostra_squadre(col: Container) -> void:
	col.add_child(TemaPixel.etichetta(_nome_lega(_lega), 19))
	if _lega == "IT":   # «Scegli la squadra» o «Subentrato» (una squadra in crisi ti chiama a una giornata dalla fine)
		_linguette(col, [["cuore", "Scegli la squadra"], ["sub", "Subentrato"]], _modo, func(m: String) -> void:
			_modo = m
			_relief = ""
			_mostra())
	_linguette(col, _gruppi(_lega), _gruppo, func(g: String) -> void:
		_gruppo = g
		_relief = ""
		_mostra())
	if _lega == "IT" and _modo == "sub":
		_mostra_subentro(col)
		return
	var tr: Dictionary = {}
	if _lega == "IT":
		_nota(col, str(FORMATO_IT[_gruppo]) + " Tocca una squadra per vederne la rosa. Il numero accanto al nome è la forza della squadra (contano soprattutto i 7 migliori, poi la panchina).")
	elif Mondo.us_league(_lega):
		_nota(col, StagioneUsa.league_name(_lega) + " · 48 club veri in 8 Conference da 6. Giochi 5 partite nella tua Conference e 7 contro le altre (interregionali), poi Play-in e Nationals. Niente promozioni né retrocessioni. Il numero accanto al nome è la forza del club.")
	else:
		for t in FormatiLeghe.def(_lega)["tiers"]:
			if t["id"] == _gruppo:
				tr = t
		_nota(col, "%s: %s. %s" % [tr["name"], VisteLega.formato_txt(_lega, tr), VisteLega.movimenti_txt(_lega, tr)])
	var g: GridContainer = _griglia(col, clampi(_colonne(250.0, 4), 2, 3))
	var club: Array = _club(_lega, _gruppo)
	_schede_club.avvia(club.size(), func(i: int) -> bool:
		var n: String = club[i]
		var sotto: String = ""
		if Mondo.us_league(_lega):
			var t: Dictionary = ClubUsa.team()[n]
			sotto = ("%s · " % t["city"] if Js.vero(t.get("city")) else "") + "n° %d" % int(t["rank"])
		elif _lega != "IT":
			sotto = "%s · %s · n° %d" % [FormatiLeghe.def(_lega)["cc"], tr["name"], i + 1]
		g.add_child(_scheda_club(n, sotto))
		return true, 3)


func _scheda_club(n: String, sotto: String) -> SchedaScelta:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	var s: SchedaScelta = SchedaScelta.new(riga, "", Vector2(10, 6), 66.0)
	s.name = "club"
	s.set_meta("club", n)
	riga.add_child(StemmaClub.new(n, 36))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", 0)
	testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(testi)
	var nome: Label = TemaPixel.etichetta(("★ " if n == _cuore(_lega) else "") + n, 20)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.add_theme_constant_override("line_spacing", -6)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	testi.add_child(nome)
	if sotto != "":
		var c: Label = TemaPixel.etichetta(sotto, 14, TemaPixel.MUTE)
		c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		testi.add_child(c)
	var forza: Label = TemaPixel.etichetta(str(_forza(_lega, n)), 26, TemaPixel.ACCENT)
	forza.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(forza)
	for e in riga.find_children("*", "Control", true, false):
		(e as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.pressed.connect(_apri_rosa.bind(n))
	return s


## PWA: openRosterPreview(n).
func _apri_rosa(n: String) -> void:
	var rosa: Array = Js.ordina_stabile(_anteprima(_lega, n), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var eta: float = 0.0
	for o in rosa:
		eta += float(o["age"])
	var dove: String
	if _lega == "IT":
		dove = str(Campionato.SERIES_NAME[Dati.italia()["team"][n]["series"]])
	elif _lega == "US" or _lega == "UM":
		dove = "%s · %s" % [ClubUsa.team()[n]["city"], StagioneUsa.conf_name(ClubUsa.team()[n]["conf"])]
	elif _lega == "UW":
		dove = StagioneUsa.conf_name(ClubUsa.team()[n]["conf"])
	else:
		var tier: String = str(FormatiLeghe.by()[n]["t"])
		var nome_tier: String = tier
		for t in FormatiLeghe.def(_lega)["tiers"]:
			if t["id"] == tier:
				nome_tier = str(t["name"])
		dove = "%s · %s" % [FormatiLeghe.def(_lega)["cc"], nome_tier]
	var sotto: String = "%s · forza %d · %d giocatori · età media %d" % [dove, _forza(_lega, n), rosa.size(), int(Js.arrotonda(eta / maxf(1.0, rosa.size())))]
	var a: AnteprimaRosa = AnteprimaRosa.new(n, sotto, rosa, n == _cuore(_lega), _lega == "UW")
	a.name = "anteprima_rosa"
	a.cuore_chiesto.connect(func() -> void:
		_cambia_cuore(_lega, n)
		a.imposta_cuore(n == _cuore(_lega))
		_mostra()
		move_child(a, -1))
	a.scelta.connect(func() -> void: _inizia(n))
	add_child(a)


## PWA: la scheda «Subentrato»: una delle cinque squadre piu' deboli della serie; hai una sola partita per salvarla.
func _mostra_subentro(col: Container) -> void:
	_nota(col, NOTA_SUBENTRO)
	var serie: Dictionary = Dati.italia()["team"]
	if _relief == "" or not serie.has(_relief) or serie[_relief]["series"] != _gruppo:
		_relief = Allenatore.relief_offer(_gruppo, null, ContestoCarriera.new(randi() & 0x7FFFFFFF))
	var n: String = _relief
	var pan: PanelContainer = TemaPixel.pannello()
	col.add_child(pan)
	var dentro: VBoxContainer = VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 6)
	pan.add_child(dentro)
	var testa: VBoxContainer = VBoxContainer.new()
	testa.add_child(TemaPixel.etichetta(n, 24, TemaPixel.ACCENT))
	testa.add_child(TemaPixel.etichetta("%s · forza %d" % [Campionato.SERIES_NAME[_gruppo], int(Js.arrotonda(Torneo.forza(n)))], 17, TemaPixel.INK))
	dentro.add_child(StemmaClub.accanto(n, 48, testa))
	_nota(dentro, "La squadra è in piena crisi e lotta per non retrocedere. Il presidente cerca un nuovo allenatore: hai una sola partita per salvarla, poi comincia l’estate.")
	var tasti: HBoxContainer = HBoxContainer.new()
	tasti.add_theme_constant_override("separation", 10)
	dentro.add_child(tasti)
	var acc: Button = TemaPixel.pulsante("Accetta", "go")
	acc.pressed.connect(func() -> void: _inizia(n, true))
	tasti.add_child(acc)
	var alt: Button = TemaPixel.pulsante("Un’altra squadra", "sec")
	alt.pressed.connect(func() -> void:
		_relief = Allenatore.relief_offer(_gruppo, n, ContestoCarriera.new(randi() & 0x7FFFFFFF))
		_mostra())
	tasti.add_child(alt)


func _inizia(nome: String, subentro: bool = false) -> void:
	ripresa = {"div": _div, "lega": _lega, "gruppo": _gruppo}
	SchermataCarrieraAllenatore.apri_nuova(nome, subentro)   # prima l'allenatore e la difficolta': la carriera nasce con «Inizia la carriera»
	Navigazione.apri("res://app/schermate/carriera_allenatore.tscn")
