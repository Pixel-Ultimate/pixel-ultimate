class_name SchermataCarrieraAllenamento
extends GuscioCarriera
## Gli allenamenti della carriera (PWA: schermata «train», renderTrain in 50-schermate/02-allenamenti.js): una seduta per tutta la squadra e fino a tre lavori individuali per giornata,
## con anteprima di crescita, condizione e rischio prima di avviare, intensita' e programma automatico.
const SOTTO: Dictionary = {"tec": "Lancio, Buco, Sparo, Presa", "atl": "Velocità, Scatto, Agilità, Salto, Resistenza", "dif": "Difesa, Tuffo", "tat": "Visione, affiatamento di squadra", "rec": "Ridà condizione, nessuna crescita"}

var _modo: String = "squadra"
var _scelta: String = "tec"
var _selezionati: Array = []
var _esiti: Array = []
var _nota: String = ""
var _scorri_giocatori: ScrollContainer



func _ready() -> void:
	if not CarrieraApp.attiva():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "train"
	costruisci("Allena")
	aiuto("Allenamenti")
	var sv: StatoCarriera = CarrieraApp.sv
	_modo = "squadra" if (AllenamentiCarriera.train_open(sv) and not sv.d.get("tTeam", false)) or _restanti(sv) == 0 else "individuali"
	_mostra()
	fumetto.call_deferred("train")


func _restanti(sv: StatoCarriera) -> int:
	return 3 - sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("tr"))).size()


func _opzione(id: String) -> Dictionary:
	for c in AllenamentiCarriera.TR_OPTS:
		if c["id"] == id:
			return c
	return {}


## PWA: renderTrain.
func _mostra() -> void:
	var dove := _scorri_giocatori.scroll_vertical if is_instance_valid(_scorri_giocatori) else 0
	svuota()
	var sv := CarrieraApp.sv
	var aperto := AllenamentiCarriera.train_open(sv)
	var left := _restanti(sv)
	var singolo := _modo == "individuali"
	var auto := _modo == "auto"
	corpo.add_child(_striscia(sv, aperto, left))
	var riga := HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 10)
	corpo.add_child(riga)
	var lista := _colonna_scorribile(riga, "scorri_giocatori" if singolo or auto else "scorri_indirizzi")
	lista.size_flags_stretch_ratio = 1.07
	var elenco := VBoxContainer.new()
	elenco.name = "elenco"
	elenco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elenco.add_theme_constant_override("separation", 4)
	lista.add_child(elenco)
	if singolo or auto:
		_scorri_giocatori = lista
		var forze: Array = sv.squad.map(Overall.ovr_x)
		var compatta := get_viewport_rect().size.x - Layout.margine("left") - Layout.margine("right") < 780
		var ordine := Js.ordina_stabile(range(sv.squad.size()), func(a: int, b: int) -> float: return forze[b] - forze[a])
		var stato := Traduttore.tr_testo("Priorità individuali") + "  %d/3" % _priorita_totali(sv) if auto else Traduttore.tr_testo("Selezionati") + "  %d/%d" % [_selezionati.size(), left]
		elenco.add_child(PezziAllenamento.testo(stato, 17, TemaPixel.ACCENT))
		for i in ordine:
			var p: Dictionary = sv.squad[i]
			var bloccato := not auto and (Js.vero(p.get("tr")) or not aperto or (_selezionati.size() >= left and not _selezionati.has(i)))
			var voce := PezziAllenamento.giocatore(p, _selezionati.has(i), bloccato, _priorita.bind(sv, i), sv.team, auto, compatta)
			voce.name = "giocatore%d" % i
			voce.pressed.connect(_priorita.bind(sv, i) if auto else _tocca.bind(i))
			elenco.add_child(voce)
		lista.set_deferred("scroll_vertical", dove)
	else:
		var icone := {"tec": "disco", "atl": "fulmine", "dif": "scudo", "tat": "occhio", "rec": "sonno"}
		for c: Dictionary in AllenamentiCarriera.TR_OPTS:
			var id: String = c.id
			var b := PezziAllenamento.esercizio(c.name, SOTTO[id], icone[id], _scelta == id)
			b.name = "indirizzo_" + id
			b.disabled = not aperto or Js.vero(sv.d.get("tTeam"))
			b.pressed.connect(func() -> void:
				_scelta = id
				_mostra())
			elenco.add_child(b)
	var scorri := _colonna_scorribile(riga, "scorri_seduta")
	var pan := PezziAllenamento.pannello(false)
	pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.add_child(pan)
	var col: VBoxContainer = pan.get_child(0)
	col.add_theme_constant_override("separation", 6)
	if _nota != "":
		col.add_child(PezziAllenamento.testo(_nota, 15, TemaPixel.AVVISO))
	if auto:
		_programma(sv, col)
	else:
		_seduta(sv, col, singolo, aperto, left)


func _priorita_totali(sv: StatoCarriera) -> int:
	return sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("pri"))).size()


## Le stelle marcano fino a tre giocatori per il programma automatico.
func _priorita(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	if Js.vero(p.get("pri")):
		p["pri"] = 0
	elif _priorita_totali(sv) >= 3:
		_nota = "Le priorità di allenamento sono già 3: togline una prima di aggiungerne un’altra."
		_mostra()
		return
	else:
		p["pri"] = 1
	_nota = ""
	CarrieraApp.salva()
	_mostra()


func _colonna_scorribile(riga: HBoxContainer, nome: String) -> ScrollContainer:
	var scorrimento: ScrollContainer = ScrollContainer.new()
	scorrimento.name = nome
	scorrimento.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorrimento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga.add_child(scorrimento)
	return scorrimento


func _tocca(i: int) -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	if _selezionati.has(i):
		_selezionati.erase(i)
	elif _selezionati.size() < _restanti(sv):
		_selezionati.append(i)
	_esiti.clear()
	_nota = ""
	_mostra()


func _striscia(sv: StatoCarriera, aperto: bool, left: int) -> Control:
	var r := HBoxContainer.new()
	var prog := AllenamentiCarriera.prog_of(sv)
	for voce in [["squadra", "Squadra", "1/1" if sv.d.get("tTeam") else "0/1"], ["individuali", "Individuali", "%d/3" % (3-left)], ["auto", "Programma automatico", ""]]:
		var id: String = voce[0]
		var stato: String = voce[2] if aperto else "–"
		var nome := Traduttore.tr_testo(voce[1]) + ("  " + stato if id != "auto" else ("  ●" if prog.on else ""))
		var b := TemaPixel.pulsante(nome, "acceso" if _modo == id else "sec")
		b.name = "apri_programma" if id == "auto" else "linguetta_" + id
		b.custom_minimum_size.y = 36
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.2 if id == "auto" else 1.0
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			if _modo == id:
				return
			_modo = id
			_scelta = "tec"
			_selezionati.clear()
			_nota = ""
			_mostra())
		r.add_child(b)
	return r


func _intensita(sv: StatoCarriera) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	for k in AllenamentiCarriera.TR_INT.size():
		var b: Button = TemaPixel.pulsante(str(AllenamentiCarriera.TR_INT[k]["n"]), "acceso" if int(sv.d.get("tInt", 1)) == k else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			sv.d["tInt"] = k
			_esiti.clear()
			_nota = ""
			CarrieraApp.salva()
			_mostra())
		r.add_child(b)
	return r


## Il riepilogo usa la media della rosa e la previsione dei soli partecipanti.
func _seduta(sv: StatoCarriera, col: VBoxContainer, singolo: bool, aperto: bool, left: int) -> void:
	var opt := _opzione(_scelta)
	var lista: Array = _selezionati.map(func(i: int) -> Dictionary: return sv.squad[i]) if singolo else sv.squad
	var f := AllenamentiCarriera.train_forecast(sv, CarrieraApp.ctx, lista, opt, singolo)
	if singolo:
		var scelta := Tendina.new()
		scelta.name = "scelta_individuale"
		scelta.custom_minimum_size.y = 32
		scelta.riempi(AllenamentiCarriera.TR_OPTS.map(func(c: Dictionary) -> Array: return [c.id, c.name]), _scelta)
		scelta.scelta.connect(func(valore: Variant) -> void:
			_scelta = str(valore)
			_mostra())
		col.add_child(scelta)
		col.add_child(PezziAllenamento.testo(SOTTO[_scelta] if _scelta not in ["tat", "rec"] else ("Visione" if _scelta == "tat" else "Recupero"), 15, TemaPixel.INTESTAZIONE))
	else:
		col.add_child(PezziAllenamento.testo(Traduttore.tr_testo(opt.name) + "  ·  %d " % f.n + Traduttore.tr_testo("Giocatori"), 21, TemaPixel.INK))
	if not aperto or (singolo and left == 0) or (not singolo and sv.d.get("tTeam")):
		var msg := "Seduta di squadra già fatta in questa giornata." if not singolo else "Hai già usato i 3 lavori individuali: tornano dopo la prossima partita."
		if not aperto:
			var n := AllenamentiCarriera.train_wait(sv)
			msg = "Bloccati in questa difficoltà: la prossima sessione è tra %d %s." % [n, "partite" if n > 1 else "partita"]
		col.add_child(PezziAllenamento.testo(msg, 17, TemaPixel.ACCENT))
		col.add_child(PezziAllenamento.energia(sv.squad))
		return
	if _scelta != "rec":
		col.add_child(_intensita(sv))
	col.add_child(PezziAllenamento.energia(sv.squad))
	if not singolo:
		var stanchi := sv.squad.filter(func(p: Dictionary) -> bool: return float(p.get("cond", 100)) < AllenamentiCarriera.PROG_LOW).size()
		if stanchi > 0:
			col.add_child(PezziAllenamento.testo(Traduttore.tr_testo("Sotto il 48% di energia") + "  ·  %d" % stanchi, 15, TemaPixel.AVVISO))
	if lista.is_empty():
		col.add_child(PezziAllenamento.testo("Scegli fino a tre giocatori. La stella indica la priorità automatica.", 16, TemaPixel.MUTE))
		return
	if f.n == 0:
		col.add_child(PezziAllenamento.testo("Gli infortunati possono fare solo Recupero.", 16, TemaPixel.AVVISO))
		return
	var stima := PezziAllenamento.pannello(false)
	stima.name = "conferma_seduta"
	col.add_child(stima)
	var dati: VBoxContainer = stima.get_child(0)
	if _scelta != "rec":
		var quanti := "%.1f" % f.pts
		if Traduttore.lingua != "en":
			quanti = quanti.replace(".", ",")
		dati.add_child(PezziAllenamento.testo(Traduttore.tr_testo("Punti attributo stimati in totale") + "  +" + quanti, 17, TemaPixel.GOOD))
	var effetto := Traduttore.tr_testo("Variazione media condizione") + "  %+d" % roundi(f.cond)
	if not singolo and _scelta in ["rec", "tat"]:
		effetto += "  ·  " + (Traduttore.tr_testo("Morale") + " +2" if _scelta == "rec" else Traduttore.tr_testo("Affiatamento") + " +3")
	dati.add_child(PezziAllenamento.testo(effetto, 16, TemaPixel.INK))
	if f.risk >= 0.005:
		dati.add_child(PezziAllenamento.testo(Traduttore.tr_testo("Rischio di infortunio") + "  %d%%" % roundi(f.risk*100), 15, TemaPixel.AVVISO))
	if singolo and f.n < lista.size():
		dati.add_child(PezziAllenamento.testo("Gli infortunati possono fare solo Recupero.", 15, TemaPixel.AVVISO))
	var b := TemaPixel.pulsante("Avvia seduta individuale" if singolo else "Avvia seduta di squadra", "go")
	b.name = "avvia_seduta"
	b.custom_minimum_size.y = 37
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(_avvia.bind(sv, CarrieraApp.ctx, opt, singolo))
	col.add_child(b)


func _programma(sv: StatoCarriera, col: VBoxContainer) -> void:
	var prog := AllenamentiCarriera.prog_of(sv)
	var r := HBoxContainer.new()
	col.add_child(r)
	var titolo := TemaPixel.etichetta("Squadra", 18, TemaPixel.INK)
	titolo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(titolo)
	var scelta := Tendina.new()
	scelta.name = "programma_squadra"
	scelta.custom_minimum_size.y = 34
	var voci: Array = [["auto", "Automatico"]]
	for c in Allenamenti.CATS:
		voci.append([c.id, c.name])
	scelta.riempi(voci, str(prog.get("team", "auto")))
	scelta.scelta.connect(func(valore: Variant) -> void:
		prog.team = str(valore)
		CarrieraApp.salva()
		_mostra())
	r.add_child(scelta)
	col.add_child(PezziAllenamento.energia(sv.squad))
	var opt := AllenamentiCarriera.prog_team_pick(sv, CarrieraApp.ctx)
	col.add_child(PezziAllenamento.testo(Traduttore.tr_testo("Scelta attuale") + "  ·  " + Traduttore.tr_testo(opt.name), 18, TemaPixel.ACCENT))
	col.add_child(PezziAllenamento.testo("Tocca la stella per dare la precedenza a un massimo di tre giocatori.", 15, TemaPixel.MUTE))
	col.add_child(PezziAllenamento.testo("Programma attivo. Trovi il resoconto nella Posta." if prog.on else "Attivando il programma esegui subito le sedute disponibili.", 15, TemaPixel.INK))
	var b := TemaPixel.pulsante("Disattiva programma" if prog.on else "Attiva programma", "sec" if prog.on else "go")
	b.name = "programma"
	b.custom_minimum_size.y = 36
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		prog.on = not prog.on
		_nota = ""
		if prog.on:
			AllenamentiCarriera.auto_train(sv, CarrieraApp.ctx)
		CarrieraApp.salva()
		_mostra())
	col.add_child(b)


## PWA: i due gestori di «Avvia» (squadra e individuali): la seduta su ognuno, poi le linee si sistemano e si salva.
func _avvia(sv: StatoCarriera, ctx: ContestoCarriera, opt: Dictionary, singolo: bool) -> void:
	_esiti.clear()
	_nota = ""
	if singolo:
		for i in _selezionati:
			var p: Dictionary = sv.squad[i]
			if Js.vero(p.get("tr")) or (int(p.get("inj", 0)) > 0 and opt["id"] != "rec"):
				continue
			_esiti.append(AllenamentiCarriera.train_apply(sv, ctx, p, opt, true))
			p["tr"] = true
		if _esiti.is_empty():
			_nota = "Gli infortunati possono fare solo Recupero."
		_selezionati.clear()
	else:
		for p in sv.squad:
			if int(p.get("inj", 0)) == 0 or opt["id"] == "rec":
				_esiti.append(AllenamentiCarriera.train_apply(sv, ctx, p, opt, false))
		sv.d["tTeam"] = true
		if opt["id"] == "tat":
			var prima: float = sv.chem
			Forza.cambia_chem(sv, 3.0)
			var guadagno: float = snappedf(sv.chem - prima, 0.1)
			_nota = "Affiatamento +%s." % [str(guadagno).replace(".", ",") if guadagno != floorf(guadagno) else str(int(guadagno))]
		if opt["id"] == "rec":
			sv.d["mor"] = clampf(sv.mor + 2.0, 0.0, 100.0)
			_nota = "Morale +2."
	_scelta = "tec"
	RosaLinee.fix_lines(sv)
	CarrieraApp.salva()
	_mostra()
	if not _esiti.is_empty():
		_mostra_esiti(sv)


func _mostra_esiti(sv: StatoCarriera) -> void:
	var col := finestra("", "", 740)
	col.name = "fine_allenamento"
	var testa := HBoxContainer.new()
	var titolo := PezziAllenamento.testo(Traduttore.tr_testo("Seduta conclusa") + " · " + Traduttore.tr_testo(_esiti[0]["c"]["name"]), 24, TemaPixel.ACCENT)
	titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(titolo)
	var chiudi := TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(chiudi_finestra)
	testa.add_child(chiudi)
	col.add_child(testa)
	var elenco := ScrollContainer.new()
	elenco.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(elenco)
	var risultati := PezziAllenamento.progressi(_esiti, _nota, sv.team)
	risultati.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elenco.add_child(risultati)
	var misura := func() -> void:
		elenco.custom_minimum_size.y = minf(risultati.get_combined_minimum_size().y, maxf(90, get_viewport_rect().size.y - 115))
	risultati.minimum_size_changed.connect(misura)
	misura.call()
