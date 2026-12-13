class_name SchermataCarrieraAllenamento
extends GuscioCarriera
## Gli allenamenti della carriera (PWA: schermata «train», renderTrain in 50-schermate/02-allenamenti.js): una seduta per tutta la squadra e fino a tre lavori individuali per giornata,
## con anteprima di crescita, condizione e rischio prima di avviare, intensita' e programma automatico.
## A sinistra il riquadro della seduta, a destra i giocatori; i pezzi grafici sono in PezziAllenamento.

const SOTTO: Dictionary = {"tec": "Lancio, Buco, Sparo, Presa", "atl": "Velocità, Scatto, Agilità, Salto, Resistenza", "dif": "Difesa, Tuffo", "tat": "Visione; di squadra anche affiatamento", "rec": "Ridà condizione, nessuna crescita"}

var _modo: String = "squadra"
var _scelta: String = ""
var _selezionati: Array = []
var _esiti: Array = []
var _nota: String = ""
var _info: bool = false   # le spiegazioni dietro la «i»
var _scorri_giocatori: ScrollContainer
var _scorri: ScrollContainer   # la pagina si ricostruisce a ogni tocco: si ricorda dove si era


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
	var dove: int = _scorri.scroll_vertical if _scorri != null and is_instance_valid(_scorri) else 0
	var dove_giocatori: int = _scorri_giocatori.scroll_vertical if is_instance_valid(_scorri_giocatori) else 0
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	var aperto: bool = AllenamentiCarriera.train_open(sv)
	var left: int = _restanti(sv)
	var singolo: bool = _modo == "individuali"
	corpo.add_child(_striscia(sv, aperto, left))
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 14)
	corpo.add_child(riga)
	_scorri = _colonna_scorribile(riga, "scorri_seduta")
	_scorri.size_flags_stretch_ratio = 1.0
	var sinistra: VBoxContainer = VBoxContainer.new()
	sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sinistra.add_theme_constant_override("separation", 6)
	_scorri.add_child(sinistra)
	sinistra.add_child(_riquadro_singoli(sv, left) if singolo else _riquadro_squadra(sv, aperto))
	if singolo:
		sinistra.add_child(_indirizzi(sv, aperto, true))
		if not _selezionati.is_empty():
			var conferma_s: Control = _conferma_seduta(sv, true)
			if conferma_s != null:
				sinistra.add_child(conferma_s)
	if not _esiti.is_empty() or _nota != "":
		sinistra.add_child(PezziAllenamento.riepilogo(_esiti, _nota))
	_scorri_giocatori = _colonna_scorribile(riga, "scorri_giocatori")
	_scorri_giocatori.size_flags_stretch_ratio = 1.15
	var elenco: VBoxContainer = VBoxContainer.new()
	elenco.name = "elenco"
	elenco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elenco.add_theme_constant_override("separation", 6)
	_scorri_giocatori.add_child(elenco)
	var forze: Array = sv.squad.map(Overall.ovr_x)
	var ordine: Array = Js.ordina_stabile(range(sv.squad.size()), func(a: int, b: int) -> float: return forze[b] - forze[a])
	var compatta: bool = get_viewport_rect().size.x - Layout.margine("left") - Layout.margine("right") < 780
	for i in ordine:
		var voce: SchedaScelta = PezziAllenamento.giocatore(sv.squad[i], _selezionati.has(i), Js.vero(sv.squad[i].get("tr")) or not aperto, _priorita.bind(sv, i), compatta)
		voce.name = "giocatore%d" % i
		voce.pressed.connect(_tocca.bind(i))
		elenco.add_child(voce)
	_scorri_giocatori.set_deferred("scroll_vertical", dove_giocatori)
	_torna.call_deferred(dove)


## Le stelle marcano fino a tre giocatori per il programma automatico.
func _priorita(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	if Js.vero(p.get("pri")):
		p["pri"] = 0
	elif sv.squad.filter(func(q: Dictionary) -> bool: return Js.vero(q.get("pri"))).size() >= 3:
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


## Dopo la ricostruzione si torna dov'era; se c'e' una conferma da leggere la si porta in vista (PWA: trCfShow).
func _torna(dove: int) -> void:
	await get_tree().process_frame
	if _scorri == null or not is_instance_valid(_scorri):
		return
	_scorri.scroll_vertical = dove
	var conferma_s: Control = _scorri.find_child("conferma_seduta", true, false)
	if conferma_s != null:
		_scorri.ensure_control_visible(conferma_s)


## PWA: il gestore di #tList: toccare un giocatore apre i lavori individuali; al massimo quanti ne restano.
func _tocca(i: int) -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	if _modo != "individuali":
		_modo = "individuali"
		_scelta = ""
	if _selezionati.has(i):
		_selezionati.erase(i)
	elif _selezionati.size() < _restanti(sv):
		_selezionati.append(i)
	if _selezionati.is_empty():
		_scelta = ""
	_esiti.clear()
	_nota = ""
	_mostra()


## PWA: .tstrip. Lo stato della settimana, che fa anche da linguette, e la riga che spiega che cosa fare.
func _striscia(sv: StatoCarriera, aperto: bool, left: int) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var fatta: bool = Js.vero(sv.d.get("tTeam"))
	for v in [["squadra", "Squadra", "bloccata" if not aperto else ("fatta" if fatta else "da fare"), not aperto, fatta], ["individuali", "Individuali", "%d/3" % (3 - left), not aperto, left == 0]]:
		var chiave: String = v[0]
		var colore: Color = Color("#456189") if v[3] else (TemaPixel.GOOD if v[4] else RiquadriCasa.ARANCIO)
		var b: SchedaScelta = PezziAllenamento.linguetta(v[1], v[2], colore, _modo == chiave)
		b.name = "linguetta_%s" % chiave
		b.pressed.connect(func() -> void:
			if _modo == chiave:
				return
			_modo = chiave
			_scelta = ""
			_selezionati.clear()
			_esiti.clear()
			_nota = ""
			_mostra())
		r.add_child(b)
	var spiega: Label = PezziAllenamento.testo(_suggerimento(sv, aperto, left), 15, RiquadriCasa.PICCOLA)
	spiega.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spiega.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(spiega)
	return r


## PWA: hint in renderTrain.
func _suggerimento(sv: StatoCarriera, aperto: bool, left: int) -> String:
	var attesa: int = AllenamentiCarriera.train_wait(sv)
	var bloccati: String = "Bloccati in questa difficoltà: la prossima sessione è tra %d %s." % [attesa, "partite" if attesa > 1 else "partita"]
	if _modo != "individuali":
		if aperto and not Js.vero(sv.d.get("tTeam")):
			return "Scegli un indirizzo per tutta la squadra, poi tocca Avvia. Per i lavori individuali apri la scheda «Individuali»."
		return bloccati if not aperto else "Seduta di squadra già fatta in questa giornata."
	if not aperto:
		return bloccati
	if left == 0:
		return "Hai già usato i 3 lavori individuali: tornano dopo la prossima partita."
	if not _selezionati.is_empty():
		var costo: int = int(Js.arrotonda(Allenamenti.TRAIN_COST1 * float(AllenamentiCarriera.tr_int(sv)["c"])))
		return "%d %s: scegli l’indirizzo (+50%% di crescita, %d di condizione)." % [_selezionati.size(), "selezionati" if _selezionati.size() > 1 else "selezionato", costo]
	return "Seleziona fino a %d giocatori per il lavoro individuale: i giovani crescono di più. Sotto 45 di condizione allenarsi può causare infortuni." % left


func _intensita(sv: StatoCarriera) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var l: Label = TemaPixel.etichetta("Intensità", 17)
	l.custom_minimum_size = Vector2(64, 0)
	r.add_child(l)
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


## «Tutta la squadra»: intensita', indirizzi, conferma e programma automatico.
func _riquadro_squadra(sv: StatoCarriera, aperto: bool) -> Control:
	var p: PanelContainer = PezziAllenamento.pannello(false)
	var col: VBoxContainer = p.get_child(0)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	col.add_child(testa)
	testa.add_child(TemaPixel.etichetta("Tutta la squadra", 21))
	var info: Button = TemaPixel.pulsante("i", "acceso" if _info else "sec")
	info.name = "informazioni"
	info.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	info.add_theme_font_size_override("font_size", 9)
	info.custom_minimum_size = Vector2(26, 26)
	info.pressed.connect(func() -> void:
		_info = not _info
		_mostra())
	testa.add_child(info)
	if not aperto:
		var attesa: int = AllenamentiCarriera.train_wait(sv)
		col.add_child(PezziAllenamento.testo("Bloccato: prossima sessione tra %d %s." % [attesa, "partite" if attesa > 1 else "partita"], 15, RiquadriCasa.SCRITTA))
	elif Js.vero(sv.d.get("tTeam")):
		col.add_child(PezziAllenamento.testo("Già fatto in questa giornata.", 15, RiquadriCasa.SCRITTA))
	if _info:
		var somma: float = 0.0
		for q in sv.squad:
			somma += float(q.get("cond", 100))
		var it: Dictionary = AllenamentiCarriera.tr_int(sv)
		col.add_child(PezziAllenamento.testo("Una volta a giornata. Ogni seduta costa %d di condizione a tutti (media attuale %d); il Recupero ne ridà %d. %s: %s." % [int(Js.arrotonda(Allenamenti.TRAIN_COST * float(it["c"]))), int(Js.arrotonda(somma / maxf(1.0, sv.squad.size()))), int(Allenamenti.REST_GAIN), it["n"], PezziAllenamento.INTENSITA[clampi(int(sv.d.get("tInt", 1)), 0, 2)]], 15, RiquadriCasa.SCRITTA))
	col.add_child(_intensita(sv))
	col.add_child(_indirizzi(sv, aperto, false))
	var conferma_s: Control = _conferma_seduta(sv, false)
	if conferma_s != null:
		col.add_child(conferma_s)
	elif aperto and not Js.vero(sv.d.get("tTeam")):
		col.add_child(PezziAllenamento.testo("Tocca un indirizzo per vedere che cosa cambia, poi avvia la seduta.", 15, RiquadriCasa.PICCOLA))
	col.add_child(_programma(sv))
	return p


func _riquadro_singoli(sv: StatoCarriera, left: int) -> Control:
	var p: PanelContainer = PezziAllenamento.pannello(true)
	var col: VBoxContainer = p.get_child(0)
	col.add_child(TemaPixel.etichetta("Lavoro individuale: %d su 3 rimasti" % left, 19))
	col.add_child(_intensita(sv))
	return p


## Le cinque carte degli indirizzi, con l'anteprima di cio' che succede.
const TESSERA_MIN: float = 150.0   # larghezza minima di una tessera degli indirizzi


func _indirizzi(sv: StatoCarriera, aperto: bool, singolo: bool) -> Control:
	var g: GridContainer = GridContainer.new()
	# le colonne dalla larghezza della colonna di sinistra (circa 1/2,15 dello spazio, accanto all'elenco dei giocatori), non da quella dello schermo:
	# con 4 tessere su un telefono i nomi si spezzavano a meta' parola («Atletism-o», «Recuper-o»)
	var colonna: float = (get_viewport_rect().size.x - 110.0) / 2.15
	g.columns = clampi(int(colonna / TESSERA_MIN), 2, 4)
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 8)
	var scelti: Array = _selezionati.map(func(i: int) -> Dictionary: return sv.squad[i]) if singolo else sv.squad
	var possibile: bool = aperto and (not scelti.is_empty() if singolo else not Js.vero(sv.d.get("tTeam")))
	for c in AllenamentiCarriera.TR_OPTS:
		var id: String = c["id"]
		var righe: Array = []
		if singolo:
			righe.append([str(SOTTO[id]), RiquadriCasa.SCRITTA])
			if _selezionati.size() == 1 and not (c["keys"] as Array).is_empty():
				righe.append(["livello %d" % PezziAllenamento.livello(scelti[0], c), TemaPixel.ACCENT])
		if possibile:
			righe.append([PezziAllenamento.previsione(AllenamentiCarriera.train_forecast(sv, CarrieraApp.ctx, scelti, c, singolo), c), TemaPixel.ACCENT])
		var carta: SchedaScelta = PezziAllenamento.indirizzo(str(c["name"]), righe, _scelta == id, possibile)
		carta.name = "indirizzo_%s" % id
		carta.pressed.connect(func() -> void:
			_scelta = "" if _scelta == id else id
			_esiti.clear()
			_nota = ""
			_mostra())
		g.add_child(carta)
	return g


## PWA: trCfHTML. Che cosa succede, poi «Annulla» e «Avvia»; null se non c'e' un indirizzo scelto che si possa avviare.
func _conferma_seduta(sv: StatoCarriera, singolo: bool) -> Control:
	var opt: Dictionary = _opzione(_scelta)
	var lista: Array = _selezionati.map(func(i: int) -> Dictionary: return sv.squad[i]) if singolo else sv.squad
	if opt.is_empty() or lista.is_empty() or not AllenamentiCarriera.train_open(sv) or (not singolo and Js.vero(sv.d.get("tTeam"))):
		return null
	var ctx: ContestoCarriera = CarrieraApp.ctx
	var f: Dictionary = AllenamentiCarriera.train_forecast(sv, ctx, lista, opt, singolo)
	var chi: String = "tutta la squadra"
	if singolo:
		chi = Notizie.pname(lista[0]) if lista.size() == 1 else "%d giocatori" % lista.size()
	var note: String = PezziAllenamento.previsione(f, opt)
	if not singolo:
		note += " · affiatamento +3" if opt["id"] == "tat" else (" · morale +2" if opt["id"] == "rec" else "")
	if int(f["atRisk"]) > 0:
		note += " · %d %s: rischio di infortunio" % [int(f["atRisk"]), "giocatori stanchi" if int(f["atRisk"]) > 1 else "giocatore stanco"]
	return PezziAllenamento.conferma(str(opt["name"]), "per %s" % chi, note, opt["id"] != "rec" and float(f["risk"]) >= 0.03,
		func() -> void:
			_scelta = ""
			_mostra(),
		func() -> void: _avvia(sv, ctx, opt, singolo))


## PWA: progHTML. Il programma automatico: acceso o spento, che cosa fa fare alla squadra e quante priorita'.
func _programma(sv: StatoCarriera) -> Control:
	var prog: Dictionary = AllenamentiCarriera.prog_of(sv)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var filo: ColorRect = ColorRect.new()
	filo.color = Color(1, 1, 1, 0.12)
	filo.custom_minimum_size = Vector2(0, 2)
	col.add_child(filo)
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 8)
	r.add_theme_constant_override("v_separation", 4)
	col.add_child(r)
	var l: Label = TemaPixel.etichetta("Programma automatico", 16)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_child(l)
	var acceso: Button = TemaPixel.pulsante("Acceso" if prog["on"] else "Spento", "acceso" if prog["on"] else "sec")
	acceso.name = "programma"
	acceso.add_theme_font_size_override("font_size", 16)
	acceso.custom_minimum_size = Vector2(86, 32)
	acceso.pressed.connect(func() -> void:
		prog["on"] = not prog["on"]
		_esiti.clear()
		_nota = AllenamentiCarriera.auto_train(sv, CarrieraApp.ctx) if prog["on"] else ""
		CarrieraApp.salva()
		_mostra())
	r.add_child(acceso)
	var sq: Label = TemaPixel.etichetta("Squadra", 15, RiquadriCasa.SCRITTA)
	r.add_child(sq)
	var voci: Array = [["auto", "Automatico"]]
	for c in AllenamentiCarriera.TR_OPTS:
		if c["id"] != "rec":
			voci.append([c["id"], c["name"]])
	var scelta: Tendina = Tendina.new()
	scelta.name = "programma_squadra"
	scelta.custom_minimum_size = Vector2(130, 32)
	scelta.riempi(voci, str(prog.get("team", "auto")))
	scelta.scelta.connect(func(v: Variant) -> void:
		prog["team"] = str(v)
		CarrieraApp.salva()
		_mostra())
	r.add_child(scelta)
	var priorita: int = sv.squad.filter(func(q: Dictionary) -> bool: return Js.vero(q.get("pri"))).size()
	var che_cosa: String = "Se lo accendi, a ogni sessione il gioco fa da solo la seduta di squadra e i 3 lavori individuali: Recupero se la squadra è scarica, altrimenti l’indirizzo scelto qui."
	if prog["on"]:
		che_cosa = "A ogni sessione il gioco fa da solo la seduta di squadra (adesso sceglierebbe %s) e i 3 lavori individuali, e te lo scrive nella Posta." % AllenamentiCarriera.prog_team_pick(sv, CarrieraApp.ctx)["name"]
	# Su due righe perché il programma e le priorità hanno modelli separati.
	che_cosa += "\nPriorità individuali: %s. Tocca la stella accanto al giocatore." % ("%d su 3" % priorita if priorita > 0 else "nessuna")
	col.add_child(PezziAllenamento.testo(che_cosa, 14, RiquadriCasa.SCRITTA))
	return col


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
	_scelta = ""
	RosaLinee.fix_lines(sv)
	CarrieraApp.salva()
	_mostra()
