class_name SchermataCarrieraRosa
extends GuscioCarriera
## La rosa della carriera (PWA: schermata «roster», renderRoster): i giocatori con forza, condizione e infortuni, le due linee (attacco e difesa) da modificare, e le azioni sul singolo (riposo, colloquio,
## vendita con conferma). Due viste come nella web: «Carte» (si tocca una carta per la scheda) e «Tabella». Mancano i rinnovi.

const SPAZIO_CARTE := 10

## La vista scelta: «carte» o «tabella». Resta quella finche' l'app e' aperta (PWA: rView).
static var vista: String = "carte"

static var _carriera_vista: int = 0
static var _ordine_salvato: String = "ovr"
static var _posizione_salvata: int = 0

var _scorri: ScrollContainer
var _riepilogo_linee: HFlowContainer
var _eccesso: PanelContainer
var _avviso_linee: PanelContainer
var _tasti_linee: Dictionary = {}
var _righe: CostruzioneProgressiva
var _ripristina: int
var _nota: String = ""
var _ordine: String = "ovr"   # PWA: rSort
var _info: bool = false   # le spiegazioni dietro la «i»


func _ready() -> void:
	if not CarrieraApp.attiva():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "roster"
	costruisci("Squadra")
	aiuto("Rosa")
	var id: int = CarrieraApp.sv.get_instance_id()
	if id == _carriera_vista:
		_ordine = _ordine_salvato
		_ripristina = _posizione_salvata
	_carriera_vista = id
	_righe = CostruzioneProgressiva.new()
	_righe.completata.connect(_torna)
	add_child(_righe)
	_mostra()
	fumetto.call_deferred("roster")


func _mostra() -> void:
	if is_instance_valid(_scorri) and _scorri.scroll_vertical > 0:
		_ripristina = _scorri.scroll_vertical
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	_nota = CarrieraApp.messaggio
	CarrieraApp.messaggio = ""
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tasti_linee.clear()
	_eccesso = TestataRosa.riga_avviso("")
	_avviso_linee = TestataRosa.riga_avviso("")
	_aggiorna_avvisi(sv)
	corpo.add_child(_eccesso)
	corpo.add_child(scorri)
	_scorri = scorri
	scorri.name = "scorrimento_rosa"
	if _ripristina > 0:
		# le righe arrivano poche per fotogramma: la posizione di prima si ritrova solo alla fine,
		# e fino ad allora si vedeva la cima e poi un salto. La lista resta invisibile e compare già al suo posto
		scorri.modulate.a = 0.0
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	scorri.add_child(lista)
	lista.add_child(_testata_rosa(sv))
	if _info:
		for paragrafo in TestataRosa.INFO:
			lista.add_child(TestiManuale.testo_ricco(Traduttore.tr_testo(paragrafo), 16, TemaPixel.MUTE))
	lista.add_child(_avviso_linee)

	var ordine: Array = TestataRosa.ordinati(sv, _ordine)
	if vista == "tabella":
		lista.add_child(_intestazione_tabella())
		_righe.avvia(ordine.size(), func(i: int) -> bool:
			lista.add_child(_riga(sv, ordine[i]))
			return true, 8)
		return
	# Il flusso può restringersi fino a una carta senza imporre al pannello
	# la somma delle larghezze della riga precedente quando cambiano i margini.
	var griglia := HFlowContainer.new()
	griglia.resized.connect(func() -> void:
		griglia.add_theme_constant_override("h_separation", _spazio_carte(griglia.size.x))
		var larghezza := _larghezza_carta(griglia.size.x)
		for figlio in griglia.get_children():
			var carta := figlio as CartaGiocatore
			carta.larghezza_colonna(larghezza))
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	griglia.add_theme_constant_override("h_separation", _spazio_carte(griglia.size.x))
	griglia.add_theme_constant_override("v_separation", SPAZIO_CARTE)
	lista.add_child(griglia)
	_righe.avvia(ordine.size(), func(indice: int) -> bool:
		var i: int = ordine[indice]
		var c: CartaGiocatore = SchedaGiocatore.carta(sv, sv.squad[i])
		c.name = "carta%d" % i
		c.larghezza_colonna(_larghezza_carta(griglia.size.x))
		c.pressed.connect(_scheda.bind(sv, i))
		c.linea_premuta.connect(_linea.bind(sv, sv.squad[i]))
		for chiave in ["lineO", "lineD"]:
			_registra_tasto(sv.squad[i], chiave, c.find_child(chiave, true, false) as Button)
		griglia.add_child(c)
		return true, 8)


static func _colonne_carte(spazio: float) -> int:
	return clampi(int((spazio + 6.0) / (CartaGiocatore.MISURA.x + 6.0)), 1, 4)


# Riduci il margine prima di perdere una colonna sugli schermi stretti.
static func _spazio_carte(spazio: float) -> int:
	var colonne := _colonne_carte(spazio)
	if colonne == 1:
		return SPAZIO_CARTE
	return clampi(floori((spazio - colonne * CartaGiocatore.MISURA.x) / (colonne - 1)), 6, SPAZIO_CARTE)


static func _larghezza_carta(spazio: float) -> float:
	var margine := _spazio_carte(spazio)
	return maxf(CartaGiocatore.MISURA.x, floorf((spazio + margine) / _colonne_carte(spazio)) - margine)


func _torna() -> void:
	var ultimo: ScrollContainer = _scorri
	await get_tree().process_frame
	if is_instance_valid(ultimo) and _scorri == ultimo:
		if ultimo.scroll_vertical == 0:
			ultimo.scroll_vertical = _ripristina
		_ripristina = 0
		ultimo.modulate.a = 1.0


func _exit_tree() -> void:
	_ordine_salvato = _ordine
	if is_instance_valid(_scorri):
		_posizione_salvata = _scorri.scroll_vertical if _scorri.scroll_vertical > 0 else _ripristina


## PWA: .rtop. La «i», quanti in rosa, le due linee e le due azioni sulle linee.
func _aggiorna_riepilogo(sv: StatoCarriera) -> void:
	var riga := _riepilogo_linee
	for figlio in riga.get_children():
		riga.remove_child(figlio)
		figlio.queue_free()
	var info: Button = TemaPixel.pulsante("i", "acceso" if _info else "sec")
	info.name = "informazioni"
	info.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	info.add_theme_font_size_override("font_size", 9)
	info.custom_minimum_size = Vector2(26, 26)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.pressed.connect(func() -> void:
		_info = not _info
		_mostra())
	riga.add_child(info)
	for pezzo in ["Rosa", "%d/%d" % [sv.squad.size(), RosaLinee.SQ_MAX]]:
		var quanti: Label = TemaPixel.etichetta(pezzo, 17, TemaPixel.INTESTAZIONE if pezzo == "Rosa" else TemaPixel.ACCENT)
		quanti.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(quanti)
	riga.add_child(TestataRosa.linea(sv, "lineO", "Attacco"))
	riga.add_child(TestataRosa.linea(sv, "lineD", "Difesa"))
	var doppi: int = (sv.d["lineO"] as Array).filter(func(id: Variant) -> bool: return (sv.d["lineD"] as Array).has(id)).size()
	if doppi > 0:
		var avviso := TemaPixel.etichetta(Traduttore.tr_testo("%d in doppia linea · −%d e fatica x2") % [doppi, int(RoseSim.DBL_PEN)], 14, RiquadriCasa.ARANCIO)
		avviso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(avviso)
	if sv.squad.any(func(g: Dictionary) -> bool: return Contratti.in_scadenza(g)):   # solo app: il «!» rosso sulle carte senza spiegazione (era solo nel suggerimento al tocco)
		var segno: Label = TemaPixel.etichetta("!", 17, TemaPixel.BAD, true)
		segno.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(segno)
		var perche: Label = TemaPixel.etichetta("Contratto in scadenza", 14, TemaPixel.MUTE)
		perche.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(perche)
	if sv.squad.any(func(g: Dictionary) -> bool: return Contratti.ultima_stagione(g)):   # solo app: la stessa spiegazione per «ULT» sulle carte
		var sigla: Label = TemaPixel.etichetta("ULT", 12, TemaPixel.INTESTAZIONE, true)
		sigla.name = "legenda_ultima_stagione"
		sigla.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(sigla)
		var chi: Label = TemaPixel.etichetta("Ultima stagione", 14, TemaPixel.MUTE)
		chi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(chi)


func _testata_rosa(sv: StatoCarriera) -> Control:
	_riepilogo_linee = HFlowContainer.new()
	_riepilogo_linee.add_theme_constant_override("h_separation", 8)
	_riepilogo_linee.add_theme_constant_override("v_separation", 4)
	_aggiorna_riepilogo(sv)
	var consigliate: Button = TemaPixel.pulsante("Linee consigliate", "sec")
	consigliate.add_theme_font_size_override("font_size", 16)
	consigliate.pressed.connect(func() -> void:
		var nuove: Dictionary = RosaLinee.suggested_lines(sv)
		conferma("Applicare le linee consigliate?", "", "Applica linee", false, func() -> void:
			for k in nuove:
				sv.d[k] = nuove[k]
			RosaLinee.fix_lines(sv)
			CarrieraApp.salva()
			CarrieraApp.messaggio = "Linee aggiornate."
			_mostra(), TestataRosa.cambi(sv, nuove)))
	# i due pulsanti stanno in un blocco unico: se non c'e' posto vanno a capo insieme e restano affiancati
	# (prima «Cambi intelligenti» scendeva da solo alla riga sotto, lontano da «Linee consigliate»)
	var pulsanti: HBoxContainer = HBoxContainer.new()
	pulsanti.add_theme_constant_override("separation", 8)
	var blocco := VBoxContainer.new()
	blocco.add_child(CartaGiocatore.riepilogo(_riepilogo_linee))
	var strumenti := HFlowContainer.new()
	strumenti.add_theme_constant_override("h_separation", 12)
	blocco.add_child(strumenti)
	var viste := _barra_viste()
	viste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strumenti.add_child(viste)
	strumenti.add_child(pulsanti)
	pulsanti.add_child(consigliate)
	var cambi: Button = TemaPixel.pulsante("Cambi intelligenti: sì" if Js.vero(sv.d.get("autoSub")) else "Cambi intelligenti: no", "sec")
	cambi.name = "cambi_intelligenti"
	cambi.add_theme_font_size_override("font_size", 16)
	cambi.pressed.connect(func() -> void:
		sv.d["autoSub"] = not Js.vero(sv.d.get("autoSub"))
		CarrieraApp.salva()
		_mostra())
	pulsanti.add_child(cambi)
	var da_rinnovare: int = Contratti.da_rinnovare(sv).size()
	if da_rinnovare > 0:   # solo app: i contratti in scadenza, tutti in una finestra
		var rinnovi: Button = TemaPixel.pulsante("Rinnovi · %d" % da_rinnovare, "acceso")
		rinnovi.name = "rinnovi"
		rinnovi.add_theme_font_size_override("font_size", 16)
		rinnovi.pressed.connect(_rinnovi.bind(sv))
		pulsanti.add_child(rinnovi)
	return blocco


## PWA: .rbar. «Carte» o «Tabella» e «Ordina per».
func _barra_viste() -> Control:
	var barra: HBoxContainer = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 4)
	for w in [["carte", "Carte"], ["tabella", "Tabella"]]:
		var bv: Button = TemaPixel.pulsante(w[1], "acceso" if vista == w[0] else "sec")
		bv.add_theme_font_size_override("font_size", 17)
		bv.custom_minimum_size = Vector2(70, 32)
		bv.pressed.connect(func() -> void:
			vista = w[0]
			_mostra())
		barra.add_child(bv)
	var spazio: Control = Control.new()
	spazio.custom_minimum_size = Vector2(8, 0)
	barra.add_child(spazio)
	var scelta: Tendina = Tendina.new()
	scelta.name = "ordina"
	scelta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scelta.custom_minimum_size = Vector2(130, 32)
	scelta.riempi(TestataRosa.ORDINI, _ordine)
	scelta.scelta.connect(func(v: Variant) -> void:
		_ordine = str(v)
		_mostra())
	barra.add_child(scelta)
	return barra


## PWA: cardPanel(p). La scheda del giocatore: testata con le linee, le tre parti e, in fondo, le azioni. `nota`: l'esito dell'ultima azione.
func _scheda(sv: StatoCarriera, i: int, nota: String = "") -> void:
	var p: Dictionary = sv.squad[i]
	chiudi_finestra()
	var contenuto: Control = corpo.get_parent() as Control   # titolo compreso: restano visibili la barra in alto e le sezioni
	var area: Rect2 = Rect2(contenuto.global_position - global_position, contenuto.size)
	var f: FinestraGiocatore = FinestraGiocatore.new(area, Color(str(CartaGiocatore.COL_RUOLO.get(Overall.pos_of(p), "#2f7bff"))))
	f.chiusa.connect(chiudi_finestra)
	f.vicino.connect(_vicino.bind(sv, i))
	for pezzo in SchedaGiocatore.testata(sv, p):
		f.testata.add_child(pezzo)
	var messaggio_linea := TestataRosa.riga_avviso(nota)
	messaggio_linea.visible = nota != ""
	for k in [["lineO", "ATT"], ["lineD", "DIF"]]:
		var dentro: bool = (sv.d[k[0]] as Array).has(p["full"])
		var b: Button = TemaPixel.pulsante(k[1], "acceso" if dentro else "sec")
		b.name = str(k[0])
		b.custom_minimum_size = Vector2(50, 34)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func() -> void:
			_linea(k[0], sv, p)
			var attivo: bool = (sv.d[k[0]] as Array).has(p["full"])
			TemaPixel.stile_pulsante(b, "acceso" if attivo else "sec")
			b.add_theme_font_size_override("font_size", 18)
			_scrivi_avviso(messaggio_linea, TestataRosa.avviso_eccesso(sv)))
		f.comandi.add_child(b)
	var col: VBoxContainer = f.corpo
	col.add_child(messaggio_linea)
	if not RegolePwa.solo_pwa:
		col.add_child(_azioni_scheda(sv, i))   # solo app: le azioni (colloquio, rinnovo, cessione...) in cima, prima di dati e confronto
	var parti: HBoxContainer = HBoxContainer.new()
	parti.add_theme_constant_override("separation", 6)
	col.add_child(parti)
	var aperta: String = SchedaGiocatore.scelta(p)
	for l in SchedaGiocatore.LINGUETTE:
		var chiave: String = l[0]
		var b: Button = TemaPixel.pulsante(l[1], "acceso" if aperta == chiave else "sec")
		b.name = "linguetta_%s" % chiave
		b.custom_minimum_size = Vector2(134, 32)
		b.add_theme_font_size_override("font_size", 18)
		TemaPixel.stringi_se_tradotto(b, 15)
		b.pressed.connect(func() -> void:
			SchedaGiocatore.linguetta[p["full"]] = chiave
			_scheda(sv, i))
		parti.add_child(b)
	var pezzi: Array = []
	match aperta:
		"pre":
			pezzi = SchedaGiocatore.prestazioni(sv, p)
		"svi":
			pezzi = SchedaGiocatore.sviluppo(sv, p, func(id: String) -> void:
				CarrieraApp.messaggio = Staff.set_spec(sv, p, id)
				CarrieraApp.salva()
				_mostra()
				_scheda(sv, i, _nota))

		_:
			pezzi = SchedaGiocatore.attributi(sv, p, _scheda.bind(sv, i))
	for nodo in pezzi:
		col.add_child(nodo)
	if RegolePwa.solo_pwa:
		col.add_child(_azioni_scheda(sv, i))   # PWA: .dact in fondo alla scheda
	aggiungi_finestra(f)


## PWA: .dact: le azioni sul giocatore, in fondo alla scheda.
func _azioni_scheda(sv: StatoCarriera, i: int) -> Control:
	var p: Dictionary = sv.squad[i]
	var azioni: HFlowContainer = HFlowContainer.new()
	azioni.add_theme_constant_override("h_separation", 8)
	azioni.add_theme_constant_override("v_separation", 6)
	var voce: Callable = func(nome: String, testo: String, azione: Callable, spenta: bool = false) -> Button:
		var b: Button = TemaPixel.pulsante(testo, "sec")
		b.name = nome
		b.disabled = spenta
		b.custom_minimum_size.y = 34.0
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(azione)
		azioni.add_child(b)
		return b
	var resta_aperta: Callable = func(id: int) -> void:
		_azione(sv, i, id)
		_scheda(sv, i, _nota)
	voce.call("riposo", "Riposo", resta_aperta.bind(0), Js.vero(p.get("inj")) or float(p.get("cond", 100)) >= 95.0)
	var inutile: bool = not Js.vero(p.get("mood")) and int(p.get("idle", 0)) < 2 and float(sv.d.get("mor", 0)) >= 40.0
	voce.call("colloquio", "Colloquio · %d" % AzioniGiocatore.TALK_COST, resta_aperta.bind(1), inutile or sv.cash < AzioniGiocatore.TALK_COST)
	voce.call("soprannome", "Soprannome", _soprannome.bind(sv, i))
	if (Contratti.in_scadenza(p) or Contratti.richiesta_aperta(sv, p)) and int(p.get("ret", 0)) != 1:
		voce.call("rinnova", "Rinnova", func() -> void:
			chiudi_finestra()
			_rinnovo(sv, i))
	if int(p.get("sk", 0)) < 3:
		voce.call("osserva", "Osserva (%d crediti)" % Mercato.scout_cost(sv, p), func() -> void:
			if Mercato.scout_player(sv, p):
				CarrieraApp.salva()
			_mostra()
			_scheda(sv, i), sv.cash < Mercato.scout_cost(sv, p))
	voce.call("cedi", "Cedi (+%d)" % Economia.sell_value(sv, p), func() -> void:
		chiudi_finestra()
		_azione(sv, i, 2), sv.squad.size() <= RosaLinee.SQ_MIN)
	return azioni


## Solo app: tutti i contratti da rinnovare in una finestra: per ognuno cosa chiede (o perche' non rinnova), il tasto per rinnovarlo e, in fondo, «Rinnova i consigliati» in un colpo solo.
func _rinnovi(sv: StatoCarriera) -> void:
	var lista: Array = Contratti.da_rinnovare(sv)
	var col: VBoxContainer = finestra("Rinnovi", "Chi è all’ultima stagione di contratto o ha chiesto di rinnovare. Rinnovare alza lo stipendio; chi non rinnova se ne va a fine stagione senza indennizzo.", 560.0)
	if lista.is_empty():
		col.add_child(TemaPixel.etichetta("Nessun contratto da rinnovare.", 18, TemaPixel.MUTE))
	var consigliati: int = 0
	for p in lista:
		var r: Dictionary = Contratti.richiesta(sv, p)
		var cons: bool = Contratti.consigliato(sv, p)
		consigliati += 1 if cons else 0
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		var testi: VBoxContainer = VBoxContainer.new()
		testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testi.add_child(TemaPixel.etichetta("%s · %s %d · %d anni" % [str(p.get("label", p["name"])), Overall.POS_NAME[Overall.pos_of(p)], Overall.ovr(p), int(p["age"])] + (" ★" if cons else ""), 17, TemaPixel.ACCENT if cons else TemaPixel.INK))
		var dettaglio: String
		if bool(r["ok"]):
			dettaglio = "%d %s · stipendio %d → %d a stagione" % [int(r["anni"]), "stagioni" if int(r["anni"]) > 1 else "stagione", int(Js.arrotonda(r["stip_ora"])), int(Js.arrotonda(r["stip_dopo"]))]
		else:
			dettaglio = "Non rinnova: %s" % r["motivo"]
		testi.add_child(TemaPixel.etichetta(dettaglio, 14, TemaPixel.MUTE if bool(r["ok"]) else TemaPixel.BAD))
		riga.add_child(testi)
		var b: Button = TemaPixel.pulsante("Rinnova", "go" if cons else "sec")
		b.name = "rinnova_%d" % sv.squad.find(p)
		b.disabled = not bool(r["ok"])
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			CarrieraApp.messaggio = Contratti.rinnova(sv, p)
			CarrieraApp.salva()
			_mostra()
			_rinnovi(sv))
		riga.add_child(b)
		col.add_child(riga)
	if consigliati > 0:
		col.add_child(TemaPixel.etichetta("★ = conviene: tra i migliori della rosa, o giovane con margine di crescita.", 14, TemaPixel.MUTE))
		var tutti: Button = TemaPixel.pulsante("Rinnova i consigliati · %d" % consigliati, "go")
		tutti.name = "rinnova_consigliati"
		tutti.pressed.connect(func() -> void:
			var a: Dictionary = Contratti.anteprima_consigliati(sv, int(Bilancio.budget_forecast(sv, CarrieraApp.ctx)["left"]))
			conferma("Rinnovare i consigliati?", "Rinnovi %d giocatori: %s.\nMonte stipendi a partita: %s → %s; fino a fine campionato circa %+d crediti." % [int(a["n"]), ", ".join(a["nomi"]), Js.stringa(Js.arrotonda(float(a["prima"]) * 10.0) / 10.0).replace(".", ","), Js.stringa(Js.arrotonda(float(a["dopo"]) * 10.0) / 10.0).replace(".", ","), int(Js.arrotonda(a["fino_fine"]))] + _rosso(sv, a), "Rinnova", false, func() -> void:
				var esito: Dictionary = Contratti.rinnova_consigliati(sv)
				CarrieraApp.messaggio = "Rinnovati %d contratti." % int(esito["n"])
				CarrieraApp.salva()
				_mostra()))
		col.add_child(tutti)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(chiudi_finestra)
	col.add_child(chiudi)


## Solo app: il rinnovo del contratto. Mostra cosa chiede il giocatore e quanto cambia lo stipendio; se rifiuta, dice perche'.
func _rinnovo(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	var r: Dictionary = Contratti.richiesta(sv, p)
	var nome: String = str(p.get("label", p["name"]))
	if not r["ok"]:
		CarrieraApp.messaggio = "%s non rinnova: %s." % [nome, r["motivo"]]
		_mostra()
		return
	var prima: int = int(Js.arrotonda(r["stip_ora"]))
	var dopo: int = int(Js.arrotonda(r["stip_dopo"]))
	var anni: int = int(r["anni"])
	var costo: Dictionary = Contratti.impatto(sv, p, r, int(Bilancio.budget_forecast(sv, CarrieraApp.ctx)["left"]))
	var testo: String = "Chiede %d %s. Stipendio da %d a %d a stagione (%+d), dalla prossima partita.\nMonte stipendi a partita: %s → %s; fino a fine campionato circa %+d crediti." % [anni, "stagioni" if anni > 1 else "stagione", prima, dopo, dopo - prima,
		Js.stringa(Js.arrotonda(float(costo["prima"]) * 10.0) / 10.0).replace(".", ","), Js.stringa(Js.arrotonda(float(costo["dopo"]) * 10.0) / 10.0).replace(".", ","), int(Js.arrotonda(costo["fino_fine"]))] + _rosso(sv, costo)
	conferma("Rinnovare %s?" % nome, testo, "Rinnova", false, func() -> void:
		CarrieraApp.messaggio = Contratti.rinnova(sv, p)
		CarrieraApp.salva()
		_mostra())


## Prima di firmare un rinnovo: se con i nuovi stipendi i conti vanno in rosso, fra quante partite.
func _rosso(sv: StatoCarriera, costo: Dictionary) -> String:
	var t: String = Bilancio.avviso_rosso(sv, CarrieraApp.ctx, 0.0, float(costo["dopo"]) - float(costo["prima"]))
	return "\n" + t if t != "" else ""


## PWA: data-pcn: le frecce scorrono i giocatori nell'ordine in cui li vedi.
func _vicino(passo: int, sv: StatoCarriera, i: int) -> void:
	var ordine: Array = TestataRosa.ordinati(sv, _ordine)
	_scheda(sv, ordine[posmod(maxi(0, ordine.find(i)) + passo, ordine.size())])


## PWA: la riga del soprannome (nkIn) e il gestore di data-nkok. Nella finestra si scrive in alto: la tastiera del telefono copre la meta' bassa.
func _soprannome(sv: StatoCarriera, i: int) -> void:
	var p: Dictionary = sv.squad[i]
	var col: VBoxContainer = finestra("Soprannome", str(p.get("label", p["name"])), 420.0)
	var campo: LineEdit = LineEdit.new()
	campo.name = "campo_soprannome"
	campo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	campo.max_length = AzioniGiocatore.NICK_MAX
	campo.text = str(p.get("nick", ""))
	campo.placeholder_text = str(p.get("sur")) if Js.vero(p.get("sur")) else str(p["name"])
	campo.custom_minimum_size = Vector2(0, 44)
	col.add_child(campo)
	var conferma_nome: Callable = func(_t: String = "") -> void:
		AzioniGiocatore.set_nick(sv, p, campo.text)
		var n: String = Notizie.pname(p)
		CarrieraApp.messaggio = ("Da adesso %s è «%s» in campo." % [n, p["nick"]]) if Js.vero(p.get("nick")) else ("%s torna a chiamarsi per cognome." % n)
		CarrieraApp.salva()
		chiudi_finestra()
		_mostra()
	campo.text_submitted.connect(conferma_nome)
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	var annulla: Button = TemaPixel.pulsante("Annulla", "sec")
	annulla.pressed.connect(_scheda.bind(sv, i))
	r.add_child(annulla)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.name = "ok_soprannome"
	ok.pressed.connect(func() -> void: conferma_nome.call())
	r.add_child(ok)
	col.add_child(r)


## Le colonne della tabella (PWA: .rt): Giocatore, OVR, POT, Cond, Linee e il pulsante della scheda. Solo app: accanto all'OVR la freccia di tendenza.
const COLONNE: Array = [["OVR", 58.0], ["POT", 56.0], ["Cond", 52.0], ["Linee", 96.0], ["", 34.0]]


func _intestazione_tabella() -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var g: Label = TemaPixel.etichetta("Giocatore", 15, TemaPixel.MUTE)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(g)
	r.add_child(_cella("Ruolo", 86, TemaPixel.MUTE))
	r.add_child(_cella("Età", 36, TemaPixel.MUTE))
	for c in COLONNE:
		var l: Label = _cella(c[0], c[1], TemaPixel.MUTE)
		r.add_child(l)
	return CartaGiocatore.riepilogo(r)


func _riga(sv: StatoCarriera, i: int) -> Control:
	var p: Dictionary = sv.squad[i]
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var pos: String = Overall.pos_of(p)
	var tinta := CartaGiocatore.tinta(pos)
	var lato := ColorRect.new()
	lato.color = tinta
	lato.custom_minimum_size.x = 6
	r.add_child(lato)
	r.add_child(Ritratti.controllo(p, 32, sv.team))
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.add_theme_constant_override("separation", -3)
	r.add_child(nomi)
	var inj: int = int(p.get("inj", 0))
	var nome: Label = TemaPixel.etichetta(str(p.get("label", p["name"])) + (" «%s»" % p["nick"] if Js.vero(p.get("nick")) else ""), 17, TemaPixel.INK)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.clip_text = true
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nomi.alignment = BoxContainer.ALIGNMENT_CENTER
	nomi.add_child(nome)
	var ultima: bool = Contratti.ultima_stagione(p)
	if inj > 0 or ultima or Contratti.in_scadenza(p):
		var messaggio := "%s %d" % ["IND" if Js.vero(p.get("abs")) else "INF", inj] if inj > 0 else ("Ultima stagione" if ultima else "Contratto in scadenza")
		var nota := TemaPixel.etichetta(messaggio, 15, TemaPixel.INTESTAZIONE if ultima and inj == 0 else TemaPixel.BAD_TESTO)   # il ritiro non e' un guaio: stesso giallo di «ULT» sulle carte
		nota.clip_text = true
		nomi.add_child(nota)
	r.add_child(SegniGiocatore.umore(Tifosi.mood_key(sv, p)))
	var ruolo := _cella(Overall.POS_NAME[pos], 86, Color("#101d31"))
	ruolo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ruolo.add_theme_stylebox_override("normal", TemaPixel.riquadro(tinta, Color.TRANSPARENT, 0, Vector2(3, 5)))
	r.add_child(ruolo)
	r.add_child(_cella(str(int(p["age"])), 36, TemaPixel.INK))
	var voto: HBoxContainer = HBoxContainer.new()
	voto.alignment = BoxContainer.ALIGNMENT_CENTER
	voto.add_theme_constant_override("separation", 4)
	voto.custom_minimum_size = Vector2(COLONNE[0][1], 0)
	voto.add_child(TemaPixel.etichetta(str(Overall.ovr(p)), 12, CartaGiocatore.colore_ovr(Overall.ovr(p)), true))
	if not RegolePwa.solo_pwa:
		voto.add_child(SegniGiocatore.tendenza(Tendenza.verso(p), Tendenza.nome(p)))
	r.add_child(voto)
	var pot: Array = Progressione.pot_range(p)
	r.add_child(_cella(str(int(pot[0])) if pot[0] == pot[1] else "%d–%d" % [int(pot[0]), int(pot[1])], COLONNE[1][1], TemaPixel.INK))
	var cond := CartaGiocatore.energia(float(p.get("cond", 100)))
	cond.custom_minimum_size = Vector2(COLONNE[2][1], 7)
	cond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(cond)
	for k in [["lineO", "ATT"], ["lineD", "DIF"]]:
		var dentro: bool = (sv.d[k[0]] as Array).has(p["full"])
		var b: Button = TemaPixel.pulsante(k[1], "acceso" if dentro else "sec")
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2((COLONNE[3][1] - 6.0) / 2.0, 0)
		_registra_tasto(p, k[0], b)
		b.pressed.connect(_linea.bind(k[0], sv, p))
		r.add_child(b)
	var apri: Button = TemaPixel.pulsante("▾", "sec")
	apri.name = "apri%d" % i
	apri.custom_minimum_size = Vector2(COLONNE[4][1], 0)
	apri.pressed.connect(_scheda.bind(sv, i))
	r.add_child(apri)
	var pannello := PanelContainer.new()
	pannello.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#2b4364") if i % 2 == 0 else Color("#223852"), Color.TRANSPARENT, 0, Vector2(0, 1)))
	pannello.add_child(r)
	return pannello


func _cella(t: String, larghezza: float, c: Color) -> Label:
	var l: Label = TemaPixel.etichetta(t, 16, c)
	l.custom_minimum_size = Vector2(larghezza, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _registra_tasto(p: Dictionary, chiave: String, tasto: Button) -> void:
	if not _tasti_linee.has(p["full"]):
		_tasti_linee[p["full"]] = {}
	_tasti_linee[p["full"]][chiave] = tasto


func _scrivi_avviso(pannello: PanelContainer, testo: String) -> void:
	(pannello.get_child(0) as Label).text = testo
	pannello.visible = testo != ""


func _aggiorna_avvisi(sv: StatoCarriera) -> void:
	_scrivi_avviso(_eccesso, TestataRosa.avviso_eccesso(sv))
	_scrivi_avviso(_avviso_linee, _nota if _nota != "" else TestataRosa.avviso(sv, false))


## La selezione può superare i sette posti per permettere di aggiungere il sostituto prima di togliere il titolare.
func _linea(chiave: String, sv: StatoCarriera, p: Dictionary) -> void:
	var l: Array = sv.d[chiave]
	if l.has(p["full"]):
		l.erase(p["full"])
	else:
		l.append(p["full"])
	CarrieraApp.salva()
	# Mantieni la lista, lo scorrimento e l'eventuale scheda aperta.
	var tasto: Button = _tasti_linee.get(p["full"], {}).get(chiave)
	if is_instance_valid(tasto):
		if vista == "carte":
			CartaGiocatore.evidenzia_linea(tasto, l.has(p["full"]))
		else:
			TemaPixel.stile_pulsante(tasto, "acceso" if l.has(p["full"]) else "sec")
			tasto.add_theme_font_size_override("font_size", 16)
	_nota = ""
	_aggiorna_avvisi(sv)
	_aggiorna_riepilogo(sv)
	_programma_barre()


func _azione(sv: StatoCarriera, i: int, id: int) -> void:
	var p: Dictionary = sv.squad[i]
	match id:
		0:
			CarrieraApp.messaggio = AzioniGiocatore.rest_player(sv, p)
		1:
			CarrieraApp.messaggio = AzioniGiocatore.talk_player(sv, CarrieraApp.ctx, p)
		2:
			var valore: int = Economia.sell_value(sv, p)
			if sv.squad.size() <= RosaLinee.SQ_MIN:
				CarrieraApp.messaggio = "Servono almeno %d giocatori in rosa." % RosaLinee.SQ_MIN
			else:
				conferma("Vendere %s?" % str(p.get("label", p["name"])), "Incassi %d crediti e il giocatore lascia la squadra." % valore, "Vendi", true, func() -> void:
					if VitaGiocatori.sell_player(sv, i):
						CarrieraApp.messaggio = "Ceduto %s per %d crediti." % [str(p.get("label", p["name"])), valore]
						CarrieraApp.salva()
					_mostra())
				return
	CarrieraApp.salva()
	_mostra()
