class_name SchermataCarrieraHome
extends GuscioCarriera
## La schermata «Partita» della carriera (PWA: «home», renderHome): la prossima partita, le righe di classifica, le barre della squadra e i pulsanti; qui si aprono anche le scelte che aspettano
## (sponsor, imprevisti, esonero, conferenza stampa). I riquadri li costruisce RiquadriCasa; premi e ripartenza a fine stagione stanno in Lega.

const TESTO_SPONSOR: String = "Tre aziende vogliono il loro marchio sui cartelloni del tuo campo. Scegli il contratto: la quota fissa si paga durante il campionato. I bonus dipendono dai risultati di fine stagione."

## Il navigatore riusa l'esito già calcolato per il pulsante principale.
var partita_disponibile: bool = false

var _stampa: Variant = null   # la conferenza stampa che aspetta, dopo una partita giocata


func _ready() -> void:
	if not CarrieraApp.attiva():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	costruisci("")
	_testata.visible = false   # la schermata Partita non ha una testata: il club e' nella barra in alto, la Guida nel «Menu»
	_stampa = CarrieraApp.stampa
	CarrieraApp.stampa = null
	_mostra()


## PWA: renderHome. Due colonne: a sinistra la prossima partita, la classifica e le barre; a destra i pulsanti.
func _mostra() -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	var m: Variant = GiroStagione.next_match(sv)
	if CarrieraApp.errore_salvataggio != OK:
		errore_archivio(salva_e_continua.bind(CarrieraApp.salva, _mostra))
		return
	# Come nella PWA, all’arrivo l'analista scrive il consiglio per il derby e si controlla la nuova sessione, prima di mostrare le attività.
	if m != null and not Sospensione.valida(sv):
		var posta: bool = Tattica.staff_scout_mail(sv, m)
		var allenata: bool = AllenamentiCarriera.auto_train(sv, CarrieraApp.ctx) != ""
		if (posta or allenata) and CarrieraApp.salva() != OK:
			errore_archivio(salva_e_continua.bind(CarrieraApp.salva, _mostra))
			return
	svuota()
	if CarrieraApp.messaggio != "":
		var avviso: Label = TemaPixel.etichetta(CarrieraApp.messaggio, 17, TemaPixel.ACCENT)
		avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(avviso)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_theme_constant_override("separation", 18)
	scorri.add_child(riga)
	partita_disponibile = m != null
	var sinistra: VBoxContainer = _mezza(riga)
	sinistra.add_theme_constant_override("separation", 6)
	sinistra.add_child(RiquadriCasa.prossima(sv, CarrieraApp.ctx, m, _meteo_acceso()))
	var classifica: SchedaScelta = RiquadriCasa.classifica(sv, CarrieraApp.ctx)
	classifica.size_flags_vertical = Control.SIZE_EXPAND_FILL
	classifica.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/carriera_campionato.tscn"))
	sinistra.add_child(classifica)
	sinistra.add_child(RiquadriCasa.barre(sv))
	_pulsanti(_mezza(riga), sv, m)
	_decisioni.call_deferred()


func _mezza(riga: HBoxContainer) -> VBoxContainer:
	var c: VBoxContainer = VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riga.add_child(c)
	return c


func _meteo_acceso() -> bool:
	var imp: Node = get_node_or_null("/root/Impostazioni")
	return imp == null or bool(imp.ottieni("meteo"))


## I pulsanti a destra: l'azione che serve adesso (con «Simula» accanto), poi «Consiglio» e «Questa settimana».
func _pulsanti(col: VBoxContainer, sv: StatoCarriera, m: Variant) -> void:
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	var sospesa: bool = m != null and Sospensione.valida(sv)
	var testi: Array = _azione(sv, m, sospesa)
	var alto: HBoxContainer = HBoxContainer.new()
	alto.add_theme_constant_override("separation", 10)
	col.add_child(alto)
	var gioca: SchedaScelta = RiquadriCasa.tasto("gioca", "disco", testi[0], testi[1], true, false, 94.0)
	gioca.size_flags_stretch_ratio = 1.9
	gioca.pressed.connect(_avanti.bind(sv, sospesa))
	alto.add_child(gioca)
	if m != null and not sospesa:   # una partita sospesa si riprende, non si simula
		var simula: SchedaScelta = RiquadriCasa.tasto("simula", "avanti", "Simula", "partita", false, true, 94.0)
		simula.custom_minimum_size.x = simula.contenuto.get_combined_minimum_size().x + 20
		simula.pressed.connect(func() -> void:
			if sv.event == "eu" or sv.round >= Stagione.regular_games(sv) - 1:
				conferma("Simulare la partita?", "Il risultato sarà definitivo.", "Simula", true, _simula.bind(sv))
			else:
				_simula(sv))
		alto.add_child(simula)
	var consigliami := TemaPixel.pulsante("Consiglio", "sec")
	consigliami.name = "consiglio"
	consigliami.custom_minimum_size.y = 46
	consigliami.pressed.connect(consiglio)
	col.add_child(consigliami)
	var righe: Array = _righe_settimana(sv)
	var elenco := VBoxContainer.new()
	elenco.add_theme_constant_override("separation", 2)
	var settimana := SchedaScelta.new(elenco, "", Vector2(12, 6), 64)
	settimana.name = "settimana"
	settimana.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.LINE, 2))
	settimana.riga("Questa settimana", 21, TemaPixel.ACCENT)
	var voci := _etichette(sv, righe)
	if voci.is_empty():
		settimana.riga("Tutto in ordine", 16)
	var griglia := GridContainer.new()
	griglia.columns = 2 if voci.size() > 1 else 1
	griglia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	griglia.add_theme_constant_override("h_separation", 6)
	griglia.add_theme_constant_override("v_separation", 5)
	elenco.add_child(griglia)
	for voce in voci.slice(0, 4):
		var targa := PanelContainer.new()
		targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		targa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		targa.custom_minimum_size.y = 31
		targa.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(voce[1]), TemaPixel.BORDO, 1, Vector2(6, 1)))
		var nome := TemaPixel.etichetta(voce[0], 16, TemaPixel.ACCENT_INK)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		targa.add_child(nome)
		griglia.add_child(targa)
	settimana.pressed.connect(_settimana.bind(sv))
	RiquadriCasa.segnalino(settimana, righe, voci.size())
	col.add_child(settimana)


func _etichette(sv: StatoCarriera, righe: Array) -> Array:
	var voci: Array = []
	var avvisi: Array = []
	for a in sv.d.get("alerts", []):
		var tipo: Array = FinestraPosta.AL_KIND.get(a["k"], ["Avviso", "#c2cbe6"])
		if Posta.al_open(sv, a):
			voci.append(tipo)
		elif Posta.al_now(sv, a) or not Js.vero(a.get("seen")):
			avvisi.append(tipo)
	for r in righe:
		if FinestraPosta.ATTIVITA.has(r[2]):
			var voce: Array = FinestraPosta.ATTIVITA[r[2]]
			if r[2] != "market" or not avvisi.has(voce):
				voci.append([voce[0], "#ff8186"] if r[0] == "bad" else voce)
	voci.append_array(avvisi)
	return voci


## PWA: hPlayT, hPlayS. [titolo, riga sotto] dell'azione principale.
func _azione(sv: StatoCarriera, m: Variant, sospesa: bool) -> Array:
	if sospesa:
		var sc: Array = sv.d["susp"]["score"]
		return ["Riprendi la partita", "Sospesa sul %d–%d contro %s" % [int(sc[0]), int(sc[1]), m["name"]]]
	if m != null:
		return ["Inizia partita", "Contro %s · %s · %s" % [m["name"], RiquadriCasa.CAMPO_BREVE[EconomiaPartita.venue_of(sv)], Forza.car_diff(sv)["name"]]]
	if sv.event == "eu" and not Js.vero(sv.d.get("done")):
		return ["Torna al campionato", "Giornata %d di %d" % [sv.round + 1, GiroStagione.total_rounds(sv)]]
	if Eucf.eu_before_new_season(sv):
		return ["Gioca l’EUCF", "Prima del prossimo campionato"]
	return ["Nuova stagione", "Riepilogo, premi e ripartenza"]


## PWA: il gestore di #hPlay: riprende, gioca, apre l'EUCF, torna al campionato oppure porta in Lega (premi e ripartenza).
func _avanti(sv: StatoCarriera, sospesa: bool) -> void:
	if GiroStagione.next_match(sv) != null:
		Navigazione.apri(Navigazione.PARTITA, func() -> void:
			PartitaApp.carriera_attiva = true
			PartitaApp.riprendi_carriera = sospesa
			PartitaApp.veloce = {}
			PartitaApp.torneo_attivo = false
			PartitaApp.misura = false
			PartitaApp.livello_stadio = -1
			CarrieraApp.messaggio = "")
	elif Eucf.open_season_europe(sv, CarrieraApp.ctx):
		salva_e_continua(CarrieraApp.salva, _mostra)
	elif sv.event == "eu" and not Js.vero(sv.d.get("done")):
		sv.d["event"] = "camp"
		salva_e_continua(CarrieraApp.salva, _mostra)
	else:
		Navigazione.apri("res://app/schermate/carriera_campionato.tscn", func() -> void:
			sv.d["event"] = "camp")


func _righe_settimana(sv: StatoCarriera) -> Array:
	var righe: Array = Cruscotto.da_fare(sv)
	var allenamento_aperto: bool = AllenamentiCarriera.train_open(sv) and partita_disponibile and not Sospensione.valida(sv)
	var restano: bool = not Js.vero(sv.d.get("tTeam")) or sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("tr"))).size() < 3
	return righe.filter(func(r: Array) -> bool: return r[2] != "train" or (allenamento_aperto and restano))


## Riunisce attività, decisioni e notizie nello stesso riquadro.
func _settimana(sv: StatoCarriera) -> void:
	apri_posta("settimana", _righe_settimana(sv), _vai.bind(sv))


func _vai(dove: String, sv: StatoCarriera) -> void:
	chiudi_finestra()
	if dove == "sponsor":
		_sponsor(sv, sv.d["sp"])
		return
	var scena: String = {"club": "club", "roster": "rosa", "train": "allenamento", "market": "mercato"}[dove]
	Navigazione.apri("res://app/schermate/carriera_%s.tscn" % scena)


## PWA: openAlerts(tab). La Posta sopra la schermata Partita; chiudendola la schermata si ridisegna.
func apri_posta(tab: String = "decisioni", attivita: Array = [], vai: Callable = Callable()) -> void:
	chiudi_finestra()
	var p: FinestraPosta = FinestraPosta.new(tab, attivita, vai)
	p.chiusa.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	add_child(p)
	_finestra = p


## Quello che aspetta una risposta prima di andare avanti: l'esonero, la scelta dello sponsor (a inizio stagione) o un imprevisto (PWA: renderHome, openEvt, openFired).
func _decisioni() -> void:
	if finestra_aperta():
		return
	var sv: StatoCarriera = CarrieraApp.sv
	var stampa: Variant = _stampa   # PWA: pressNext vale solo per questo arrivo: se un'altra finestra e' aperta, la conferenza si perde
	_stampa = null
	if fumetto("home", _decisioni):   # prima il fumetto della schermata, poi le scelte
		return
	var sp: Variant = sv.d.get("sp")
	var esonerato: bool = sv.d.get("fired") is Dictionary
	if not esonerato and sv.d.get("esitoLite") is Dictionary:
		_esito_lite(sv)
	elif not esonerato and sp is Dictionary and sp.get("off") is Array:
		_sponsor(sv, sp)
	elif not esonerato and sv.d.get("evt") is Dictionary:
		_imprevisto(sv)
	elif not esonerato and sv.d.get("vig") is Dictionary:
		_vignetta(sv)
	elif stampa is Dictionary and not esonerato:
		conferenza(stampa, _mostra)
	elif Posta.urgenti(sv) > 0:
		var scelta_urgente: bool = sv.d.get("alerts", []).any(func(a: Dictionary) -> bool:
			return not Js.vero(a.get("sh")) and not Js.vero(a.get("seen")) and Posta.al_open(sv, a))
		if scelta_urgente:
			apri_posta("decisioni")
		else:
			_settimana(sv)
	elif esonerato:
		_esonero(sv)


func _esonero(sv: StatoCarriera) -> void:
	var f: Dictionary = sv.d["fired"]
	var offerte: Array = f.get("offers", [])
	var testo: String = "I conti sono rimasti in rosso troppo a lungo e la dirigenza ha perso la pazienza. " + ("La carriera continua, ma da un club meno forte: scegli quale. Storico, trofei e traguardi restano tuoi; la reputazione scende." if not offerte.is_empty() else "La carriera finisce qui; lo slot resta salvato.")
	var col: VBoxContainer = FinestreEventi.apri(self, "ESONERATO", "%s ti ha esonerato" % f["team"], testo)
	for club in offerte:   # PWA: openFired/firedAccept: si riparte da un altro club, in qualunque lega
		var bo: SchedaScelta = FinestreEventi.scelta_club(str(club), "%s · forza %d" % [LegaIncrociata.club_league_txt(club), int(Js.arrotonda(RicambioEstero.forza(CarrieraApp.sv, str(club))))])
		bo.name = "offerta_%d" % offerte.find(club)
		bo.pressed.connect(func() -> void:
			var r: Dictionary = EconomiaPartita.fired_accept(sv, CarrieraApp.ctx, club)
			if r["sv"] != sv:
				CarrieraApp.sostituisci(r["sv"])
				CarrieraApp.messaggio = str(r["msg"])
				chiudi_finestra()
				_mostra())
		col.add_child(bo)
	if offerte.is_empty():   # senza offerte la finestra non avrebbe uscita
		var b: Button = FinestreEventi.scelta("Torna al titolo", true)
		b.pressed.connect(func() -> void: Navigazione.apri("res://app/main.tscn", CarrieraApp.chiudi))
		col.add_child(b)


## PWA: spOffer/spChoose con il riquadro degli imprevisti (EVT.spons). Tre contratti: finche' non scegli vale quello equilibrato.
func _sponsor(sv: StatoCarriera, sp: Dictionary) -> void:
	var titolo: String = "Gli sponsor della stagione"
	var col: VBoxContainer = FinestreEventi.apri(self, "Sponsor", titolo, TESTO_SPONSOR)
	for i in (sp["off"] as Array).size():
		var b: SchedaScelta = FinestreEventi.scelta_sponsor(sp["off"][i], i == 0)
		b.pressed.connect(func() -> void:
			var res: String = Sponsor.sp_choose(sv, i)
			if res == "":
				return
			salva_e_continua(CarrieraApp.salva, _esito_imprevisto.bind(titolo, TESTO_SPONSOR, res)))
		col.add_child(b)


## PWA: openEvt/evtAnswer. Un imprevisto: le scelte, poi l'esito.
func _imprevisto(sv: StatoCarriera) -> void:
	var e: Dictionary = sv.d["evt"]
	var t: Array = Dinamica.evt_testo(sv, e["id"], e["a"])
	var col: VBoxContainer = FinestreEventi.apri(self, "Imprevisto", str(t[0]), str(t[1]))
	if str(e["id"]).begins_with("sc_"):   # una scusa: la vignetta con la battuta del giocatore
		var sc: String = str(e["id"]).trim_prefix("sc_")
		var chi: String = "Anonimo" if sc == "fumo" else Scuse.nome(sv, e["a"])
		var v: VBoxContainer = Vignetta.pannello(sc, [[chi, Scuse.frase(sc)]], Scuse.effetto(sc), _aspetti([] if sc == "fumo" else [str(e["a"].get("f", ""))]))
		col.add_child(v)
		col.move_child(v, 1)
	var ops: Array = Dinamica.evt_opzioni(sv, e["id"], e["a"])
	for i in ops.size():
		var b: Button = FinestreEventi.scelta(str(ops[i]["t"]) if ops[i]["ok"] else "%s · fondi insufficienti" % ops[i]["t"], i == 0)
		b.disabled = not ops[i]["ok"]
		b.pressed.connect(func() -> void:
			var res: String = Dinamica.evt_answer(sv, CarrieraApp.ctx, i)
			if res == "":
				return
			salva_e_continua(CarrieraApp.salva, _esito_imprevisto.bind(str(t[0]), str(t[1]), res)))
		col.add_child(b)


## Gli aspetti dei giocatori (dal nome completo) per gli omini della vignetta; un nome vuoto o sconosciuto da' l'omino qualunque.
func _aspetti(nomi: Array) -> Array:
	var out: Array = []
	for n: Variant in nomi:
		out.append(Aspetto.make_look(str(n), false) if str(n) != "" else Aspetto.DEF_LOOK)
	return out


func _esito_lite(sv: StatoCarriera) -> void:
	var d: Dictionary = sv.d["esitoLite"]
	var col: VBoxContainer = FinestreEventi.apri(self, "Spogliatoio", FinestreEventi.fase_lite(d["faseLite"], int(d["numero"])), d["coppia"])
	col.add_child(FinestreEventi.riepilogo_lite(d))
	var ok: Button = FinestreEventi.scelta("Continua", true)
	ok.pressed.connect(func() -> void:
		sv.d.erase("esitoLite")
		CarrieraApp.salva()
		chiudi_finestra()
		_mostra())
	col.add_child(ok)


## La vignetta di un litigio (o dell'avvertimento prima dell'intervento del club): si apre da sola all'arrivo, una volta.
func _vignetta(sv: StatoCarriera) -> void:
	var v: Dictionary = sv.d["vig"]
	var litigio: bool = str(v["k"]).begins_with("litigio")
	var titolo: String = str(v["t"])
	if litigio and Litigi.attivo(sv) != null:
		var lite: Dictionary = Litigi.attivo(sv)
		titolo = FinestreEventi.fase_lite(Litigi.TITOLI_LITE[int(lite["t"])], int(lite.get("numero", 0)))
	var col: VBoxContainer = FinestreEventi.apri(self, "Spogliatoio", titolo, str(v["s"]))
	var effetti: Array = v.get("e", [])
	# Per i litigi la vignetta ha solo «Continua»: le conseguenze stanno nella finestra che segue (come si risolve e' nella pagina «?»).
	col.add_child(Vignetta.pannello(str(v["k"]), v["r"], [] if litigio else effetti, _aspetti(v.get("f", []))))
	var ok: Button = FinestreEventi.scelta("Continua", true)
	ok.pressed.connect(func() -> void:
		sv.d.erase("vig")
		if litigio and not effetti.is_empty():
			salva_e_continua(CarrieraApp.salva, _cosa_succede.bind(effetti, titolo))
			return
		chiudi_finestra()
		salva_e_continua(CarrieraApp.salva, _mostra))
	col.add_child(ok)


## La finestra «Cosa succede» dopo la vignetta di un litigio.
func _cosa_succede(righe: Array, titolo: String = "Spogliatoio") -> void:
	var col: VBoxContainer = FinestreEventi.apri(self, titolo, "Cosa succede", "")
	for r: Variant in righe:
		col.add_child(Vignetta.riga_effetto(str(r), 19))
	var ok: Button = FinestreEventi.scelta("Continua", true)
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	col.add_child(ok)


## Lo stesso riquadro, con l'esito al posto delle scelte e «Continua» (PWA: #evRes, #evOk).
func _esito_imprevisto(titolo: String, testo: String, risultato: String) -> void:
	var col: VBoxContainer = FinestreEventi.apri(self, "Imprevisto", titolo, testo)
	col.add_child(FinestreEventi.esito(risultato))
	var ok: Button = FinestreEventi.scelta("Continua", true)
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	col.add_child(ok)


## PWA: simCareerMatch + showSim. La partita si gioca da sola con la potenza di oggi; poi il risultato e i conti.
func _simula(sv: StatoCarriera) -> void:
	if Navigazione.sta_aprendo(Navigazione.PARTITA):
		return
	StatisticheAnonime.istanza.conta("carriera", true)
	var r: Dictionary = PartitaCarriera.simula(sv, CarrieraApp.ctx)
	if r.is_empty():
		return
	if CarrieraApp.errore_salvataggio != OK:
		errore_archivio(salva_e_continua.bind(CarrieraApp.salva, _fine_simulazione.bind(sv, r)))
		return
	_fine_simulazione(sv, r)


func _fine_simulazione(sv: StatoCarriera, r: Dictionary) -> void:
	var col: VBoxContainer = finestra("", "", minf(452.0, get_viewport_rect().size.x - 60.0))
	var titolo: Label = TemaPixel.titolo(str(r["title"]["text"]) if r["title"] is Dictionary else ("Vittoria!" if r["win"] else "Sconfitta"), 17)
	titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(titolo)
	var punteggio: Label = TemaPixel.etichetta("%s %d – %d %s" % [sv.team, r["su"], r["so"], r["m"]["name"]], 16, TemaPixel.MUTE)
	punteggio.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	punteggio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(punteggio)
	var detto: Label = TemaPixel.etichetta(str(r["msg"]), 16, TemaPixel.MUTE)
	detto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(detto)
	if str(r.get("dyn", "")) != "":   # la Dinamica ha cambiato livello: conta anche la partita simulata
		var dyn: Label = TemaPixel.etichetta(str(r["dyn"]), 16, TemaPixel.MUTE)
		dyn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(dyn)
	var mny: Variant = sv.d.get("lastMoney")
	if mny is Dictionary:
		col.add_child(PannelloFine.conti(mny))
	var nota: Label = TemaPixel.etichetta("Partita simulata in base alle statistiche delle due squadre.", 16, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota)
	var ok: Button = TemaPixel.pulsante("Continua", "go")
	ok.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ok.pressed.connect(func() -> void:
		chiudi_finestra()
		if r["title"] is Dictionary:   # PWA: simAfter = openCupScene(title, after)
			festa(r["title"])
		else:
			_mostra())
	col.add_child(ok)


## La festa del titolo sopra la schermata principale; con «Continua» si torna qui.
func festa(titolo: Dictionary) -> Control:
	var script_coppa: GDScript = load("res://interfaccia/festa/schermata_coppa.gd") as GDScript
	var coppa: Control = script_coppa.new(FestaTitolo.prepara(CarrieraApp.sv, titolo)) as Control
	coppa.connect("chiusa", _mostra)
	add_child(coppa)
	return coppa
