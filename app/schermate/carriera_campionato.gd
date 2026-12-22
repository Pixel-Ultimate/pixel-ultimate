class_name SchermataCarrieraCampionato
extends GuscioCarriera
## Il campionato (PWA: schermata «event», renderEvent). Pagine comuni: Classifica (le tre serie italiane, i gironi della tua lega europea o le Conference degli USA), Calendario e Statistiche; poi la
## fase finale (playoff italiani, fasi finali europee, Nationals), i livelli o il ranking nazionale; in cima le due schede Campionato ed EUCF (PWA: .ecard). Le viste
## sono in VisteLega e VisteTorneo.

var _scheda: String = ""
var _serie: String = ""   # la serie italiana guardata
var _girone: int = -1   # il girone europeo guardato
var _conf: String = ""   # la Conference guardata (carriere USA)


func _ready() -> void:
	if not CarrieraApp.attiva():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "event"
	costruisci("Lega")
	aiuto("Campionati")
	_mostra()
	fumetto.call_deferred("event")


## Le linguette: [chiave, etichetta].
func _voci(sv: StatoCarriera) -> Array:
	var voci: Array = [["tab", "Conference" if Mondo.is_us(sv) else "Classifica"], ["cal", "Calendario"], ["stat", "Statistiche"]]
	if Mondo.is_us(sv):
		voci.append_array([["nat", "Nationals"], ["rank", "Ranking nazionale"]])
	elif Mondo.is_ln(sv):
		voci.append_array([["fin", "Fase finale"], ["liv", "Livelli" if StagioneLega.tiers(sv).size() > 1 else "Club"]])
	else:
		voci.append(["fin", "Fase finale"])
	return voci


## La pagina con cui si apre: la fase in corso.
func _iniziale(sv: StatoCarriera) -> String:
	if Mondo.is_us(sv) and sv.d["us"]["ph"] in ["nat", "done"]:
		return "nat"
	if Js.vero(sv.d.get("done")):
		return "tab"
	if Mondo.is_ln(sv) and sv.d["ln"]["ph"] != "grp":
		return "fin"
	return "tab"


## Le schede e il passaggio di stagione restano sopra il contenuto scorrevole.
func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	corpo.add_child(barra)
	var dentro: VBoxContainer = VBoxContainer.new()
	dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dentro.add_theme_constant_override("separation", 8)
	var aria: MarginContainer = MarginContainer.new()   # un filo d'aria a destra: la barra di scorrimento non copre l'ultima colonna
	aria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aria.add_theme_constant_override("margin_right", 8)
	scorri.add_child(aria)
	aria.add_child(dentro)
	var schede: Control = _schede_competizioni(sv)
	if schede != null:
		schede.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barra.add_child(schede)
	var europa: bool = _europa_aperta(sv) and sv.event == "eu"
	var riepilogo: bool = not europa and sv.event == "camp" and Js.vero(sv.d.get("done")) and sv.d.get("next") is Dictionary
	var voci: Array = _voci(sv)
	if not voci.any(func(v: Array) -> bool: return v[0] == _scheda):
		_scheda = _iniziale(sv)
	if europa:
		_scheda = "eu"
	elif riepilogo:
		var avanti := SchedaFineStagione.pulsante_avanti(sv, _mostra)
		avanti.custom_minimum_size = Vector2(220, 36)
		avanti.add_theme_font_size_override("font_size", 17)
		barra.add_child(avanti)
		if _scheda == ("rank" if Mondo.is_us(sv) else "tab"):
			dentro.add_child(SchedaFineStagione.crea(sv, _mostra))
	if not europa:
		corpo.add_child(_linguette(voci, _scheda, func(k: String) -> void: _scheda = k))
		if _scheda == "tab":
			var seconda: Control = _scelta_girone(sv)
			if seconda != null:
				corpo.add_child(seconda)
	corpo.add_child(scorri)
	barra.visible = barra.get_child_count() > 0
	var pagina: Control = _pagina(sv)
	pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dentro.add_child(pagina)
	if not europa and _scheda == ("rank" if Mondo.is_us(sv) else "tab"):
		_archivio_premi(dentro, sv, 1 if riepilogo else 0)


func _archivio_premi(dove: VBoxContainer, sv: StatoCarriera, da: int) -> void:
	var storia: Array = sv.d.get("hist", [])
	var stagioni: Array = storia.slice(da).filter(func(x: Dictionary) -> bool: return SchedaFineStagione.ha_premi(x))
	if stagioni.is_empty():
		return
	var apri: Button = TemaPixel.pulsante("Archivio premi", "sec")
	apri.toggle_mode = true
	dove.add_child(apri)
	var archivio: VBoxContainer = VBoxContainer.new()
	archivio.visible = false
	dove.add_child(archivio)
	for x: Dictionary in stagioni:
		var lega: String = BachecaCarriera.nomi_stagione(sv, x)["league"]
		archivio.add_child(SchedaFineStagione.premi(x, lega, "Stagione %d · %s" % [int(x["season"]), lega]))
	apri.toggled.connect(func(aperto: bool) -> void: archivio.visible = aperto)


func _europa_aperta(sv: StatoCarriera) -> bool:
	return Js.vero(sv.d.get("euUnlocked")) and sv.d.get("eu") is Dictionary


## PWA: #eCards. Il campionato e la coppa europea; nelle carriere USA non ci sono (c'e' solo il campionato, gia' scritto in cima).
func _schede_competizioni(sv: StatoCarriera) -> Control:
	if Mondo.is_us(sv):
		return null
	var def: Dictionary = FormatiLeghe.def(str(sv.d["lk"])) if Mondo.is_ln(sv) else {}
	var europa: String = "Campionato europeo" + (" Women" if Js.vero(def.get("w")) else "")
	var voci: Array = [["camp", str(def["name"]) if not def.is_empty() else "Campionato", true]]
	if _europa_aperta(sv) or Eucf.eu_before_new_season(sv):   # qualificata e campionato chiuso: la scheda si apre (prima restava bloccata accanto a «Gioca l'EUCF»)
		voci.append(["eu", europa + " (EUCF)", true])
	elif def.is_empty() or Js.vero(def.get("eu")):
		voci.append(["eu", europa, false])
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	for v in voci:
		var chiave: String = v[0]
		var attiva: bool = (sv.event == "eu") == (chiave == "eu")
		var b: Button = TemaPixel.pulsante(str(v[1]), "acceso" if attiva else "sec")
		b.name = "competizione_%s" % chiave
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.disabled = not v[2]
		b.pressed.connect(func() -> void:
			if chiave == "eu" and not _europa_aperta(sv):
				Eucf.open_season_europe(sv, CarrieraApp.ctx)   # come il grande tasto «Gioca l'EUCF»
			sv.d["event"] = chiave
			_scheda = ""
			CarrieraApp.salva()
			_mostra.call_deferred())
		if not v[2]:
			# il lucchetto segue il nome: qui la traduzione si fa a mano, o il disegno attaccato non la farebbe trovare
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.text = tr(str(v[1])) + "  " + Caratteri.LUCCHETTO
		r.add_child(b)
	return r


## La seconda fila della Classifica: la serie italiana, il girone europeo o la Conference.
func _scelta_girone(sv: StatoCarriera) -> Control:
	if Mondo.is_us(sv):
		var U: Dictionary = sv.d["us"]
		if not U["conf"].has(_conf):
			_conf = U["cf"]
		return _linguette(StagioneUsa.ck().map(func(c: String) -> Array: return [c, StagioneUsa.conf_name(c).trim_suffix(" Conference") + (" (tua)" if c == U["cf"] else "")]), _conf, func(k: String) -> void: _conf = k, true)
	if Mondo.is_ln(sv):
		var pools: Array = StagioneLega.comp(sv)["pools"]
		var mio: int = int(sv.d["ln"]["pi"])
		if _girone < 0 or _girone >= pools.size():
			_girone = mio
		if pools.size() < 2:
			return null
		var tr: Dictionary = StagioneLega.tier_def(sv)
		return _linguette(range(pools.size()).map(func(i: int) -> Array: return [str(i), "Girone %s%s" % [FormatiLeghe.pool_name(tr, i), " (tuo)" if i == mio else ""]]), str(_girone), func(k: String) -> void: _girone = int(k), true)
	if not Campionato.SERIE.has(_serie):
		_serie = sv.sr
	return _linguette(Campionato.SERIE.map(func(s: String) -> Array: return [s, str(Campionato.SERIES_NAME[s]) + (" (tua)" if s == sv.sr else "")]), _serie, func(k: String) -> void: _serie = k, true)


func _pagina(sv: StatoCarriera) -> Control:
	match _scheda:
		"cal":
			return VisteLega.calendario(sv)
		"stat":
			return VisteLega.statistiche(sv)
		"fin":
			return VisteLega.fasi_finali(sv) if Mondo.is_ln(sv) else VisteLega.playoff_italia(sv)
		"liv":
			return VisteLega.livelli(sv)
		"nat":
			return VisteTorneo.nationals(sv)
		"rank":
			return VisteTorneo.ranking(sv)
		"eu":
			var nuovo: bool = sv.d["eu"].get("nat") == null
			var vista: Control = VisteTorneo.eucf(sv, CarrieraApp.ctx)
			if nuovo:
				CarrieraApp.salva()   # il sorteggio si fa la prima volta che si guarda (come nella web)
			var torna: Button = vista.find_child("torna_campionato", true, false) as Button
			if torna != null:   # PWA: #eCamp
				torna.pressed.connect(func() -> void:
					sv.d["event"] = "camp"
					_scheda = ""
					CarrieraApp.salva()
					_mostra.call_deferred())
			return vista
	if Mondo.is_us(sv):
		return VisteTorneo.conference(sv, _conf)
	if Mondo.is_ln(sv):
		return VisteLega.girone_lega(sv, _girone)
	return VisteLega.classifica_italia(sv, _serie)


## Una fila di linguette a tutta larghezza (scorre se non ci stanno); `scelta` riceve la chiave toccata, poi la schermata si ridisegna.
func _linguette(voci: Array, attiva: String, scelta: Callable, piccole: bool = false) -> Control:
	var barra: ScrollContainer = ScrollContainer.new()
	barra.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	barra.custom_minimum_size = Vector2(0, 34)
	var tab: HBoxContainer = HBoxContainer.new()
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 6)
	barra.add_child(tab)
	for v in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "acceso" if attiva == v[0] else "sec")
		b.name = "linguetta_%s" % v[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 14 if piccole and voci.size() > 4 else 16)
		if piccole and voci.size() > 6:   # le otto Conference stanno in una fila (PWA: #usConfs, scritte piccole e strette)
			b.add_theme_font_size_override("font_size", 15)
			for stato in ["normal", "hover", "pressed"]:   # ogni pulsante ha i suoi riquadri: si stringono solo i margini ai lati
				var stile: StyleBox = TemaPixel.riquadro_personale(b, stato)
				stile.content_margin_left = 3
				stile.content_margin_right = 3
		var chiave: String = v[0]
		b.pressed.connect(func() -> void:
			scelta.call(chiave)
			_mostra())
		tab.add_child(b)
	return barra
