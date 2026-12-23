class_name SchermataCarrieraMercato
extends GuscioCarriera
## Il mercato (PWA: schermata «market», renderMarket in 50-schermate/03-mercato.js): giovani promesse, club alla tua portata, internazionali veri, svincolati. Per ognuno forza, eta', potenziale (che si
## stringe osservando il giocatore), prezzo, motivazione e perche' non si puo' comprare; acquisto con riepilogo e conferma. Carte come nella web (volto, Overall,
## chi sostituirebbe, stipendio). Si ordina e si filtra come nella web; «Dettagli» apre la scheda del giocatore con il rapporto dell’osservatore e il confronto con il titolare.

const SCHEDE: Array = [["all", "Tutti"], ["int", "Internazionali"], ["you", "Giovani"], ["free", "Svincolati"], ["sale", "In vendita"]]

## PWA: MK_SORT (le chiavi di mkSort e i nomi nel menu «Ordina per»). Ordine e filtro restano finche' l'app e' aperta, come mkSort e mkOnly.
const ORDINI: Array = [["def", "Categoria"], ["price", "Prezzo"], ["ovr", "Overall"], ["pot", "Potenziale"], ["age", "Età"], ["val", "Qualità/prezzo"]]

static var ordine: String = "def"
static var solo_possibili: bool = false

var _scheda: String = "all"
var _nota: String = ""
var _info: bool = false
var _novita: bool = false   # la riga delle notizie di mercato aperta (PWA: details.mknews)
var _scorri: ScrollContainer
var _righe: CostruzioneProgressiva
var _ripristina: int
static var _carriera_vista: int = 0
static var _scheda_salvata: String = "all"
static var _posizione_salvata: int = 0


func _ready() -> void:
	if not CarrieraApp.attiva():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "market"
	costruisci("Mercato")
	aiuto("Mercato")
	var id: int = CarrieraApp.sv.get_instance_id()
	if id == _carriera_vista:
		_scheda = _scheda_salvata
		_ripristina = _posizione_salvata
	_carriera_vista = id
	_righe = CostruzioneProgressiva.new()
	_righe.completata.connect(_torna)
	add_child(_righe)
	if Consigli.mercato_nuovo(CarrieraApp.sv):   # PWA: showScreen('market'): il mercato nuovo ora e' visto
		CarrieraApp.sv.d["mkSeen"] = CarrieraApp.sv.d.get("mkN")
		CarrieraApp.salva()
	_mostra()
	fumetto.call_deferred("market")


## PWA: mkCat(m).
func _categoria(m: Dictionary) -> String:
	if m.get("star") or m.get("fc"):
		return "int"
	if m.get("kind") == "Giovane promessa":
		return "you"
	return "sale" if Js.vero(m.get("from")) else "free"


func _pot_txt(o: Dictionary) -> String:
	var r: Array = Progressione.pot_range(o)
	return str(int(r[0])) if r[0] == r[1] else "%d–%d" % [int(r[0]), int(r[1])]


func _breve(perche: String) -> String:
	if perche.contains("Rosa"):
		return "Rosa piena"
	if perche.contains("Fondi"):
		return "Fondi insufficienti"
	if perche.contains("titolare"):
		return "Vuole giocare"
	if perche.contains("Serie C"):
		return "Punta più in alto"
	return "Poca reputazione"


## PWA: renderMarket.
func _mostra() -> void:
	if is_instance_valid(_scorri) and _scorri.scroll_vertical > 0:
		_ripristina = _scorri.scroll_vertical
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	Tifosi.mk_reprice(sv)
	var mercato: Array = sv.d.get("market", [])
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_linguette(mercato))
	corpo.add_child(scorri)
	_scorri = scorri
	if _ripristina > 0:
		# le righe arrivano poche per fotogramma: la posizione di prima si ritrova solo alla fine,
		# e fino ad allora si vedeva la cima e poi un salto. La lista resta invisibile e compare già al suo posto
		scorri.modulate.a = 0.0
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 8)
	scorri.add_child(colonna)
	if _info:
		for testo in PezziMercato.INFO:
			colonna.add_child(_riga_testo(testo, 15, RiquadriCasa.SCRITTA))
	var notizie: Control = _notizie(sv)
	if notizie != null:
		colonna.add_child(notizie)
	if _nota != "":
		colonna.add_child(TestataRosa.riga_avviso(_nota))
	var esiti: Dictionary = {}
	var possibili: int = 0
	for i in mercato.size():
		if _scheda == "all" or _categoria(mercato[i]) == _scheda:
			var motivo: String = Mercato.can_sign(sv, mercato[i])
			esiti[i] = motivo
			possibili += int(motivo.is_empty())
	corpo.add_child(CartaGiocatore.riepilogo(_testata_mercato(sv, possibili)))
	corpo.move_child(scorri, -1)
	var griglia: GridContainer = GridContainer.new()
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 8)
	var colonne: Callable = func() -> void: griglia.columns = clampi(int((scorri.size.x - 6.0) / (PezziMercato.LARGA + 8.0)), 1, 3)
	scorri.resized.connect(colonne)
	var visibili: Array = righe(sv, mercato, esiti)
	var deboli: Dictionary = _deboli_per_ruolo(sv)
	colonna.add_child(griglia)
	colonne.call_deferred()
	_righe.avvia(visibili.size(), func(i: int) -> bool:
		var k: int = visibili[i]
		griglia.add_child(_carta(sv, k, esiti[k], deboli))
		return true, 4)
	if visibili.is_empty():
		var vuoto: String = "Nessun giocatore in questa categoria: il mercato si rinnova ogni 5 giornate."
		if solo_possibili:
			vuoto = "Nessun acquisto disponibile con questi filtri. Prova un’altra categoria o togli «Solo disponibili»."
		colonna.add_child(_riga_testo(vuoto, 16, TemaPixel.MUTE))


func _torna() -> void:
	var ultimo: ScrollContainer = _scorri
	await get_tree().process_frame
	if is_instance_valid(ultimo) and _scorri == ultimo:
		if ultimo.scroll_vertical == 0:
			ultimo.scroll_vertical = _ripristina
		_ripristina = 0
		ultimo.modulate.a = 1.0


func _exit_tree() -> void:
	_scheda_salvata = _scheda
	if is_instance_valid(_scorri):
		_posizione_salvata = _scorri.scroll_vertical if _scorri.scroll_vertical > 0 else _ripristina


## PWA: .rtop del mercato: la «i», quanti in rosa e fin dove arriva la reputazione (scritte separate, come i nodi di testo del web).
func _testata_mercato(sv: StatoCarriera, possibili: int) -> Control:
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 5)
	var info: Button = TemaPixel.pulsante("i", "acceso" if _info else "sec")
	info.name = "informazioni"
	info.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	info.add_theme_font_size_override("font_size", 9)
	info.custom_minimum_size = Vector2(26, 26)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.pressed.connect(func() -> void:
		_info = not _info
		_mostra())
	r.add_child(info)
	for coppia in [["Rosa", "%d/%d" % [sv.squad.size(), RosaLinee.SQ_MAX]], ["Reputazione", str(int(Js.arrotonda(sv.rep)))], ["Fino a OVR", str(int(floorf(Economia.rep_cap(sv))))]]:
		var settore := HBoxContainer.new()
		settore.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		settore.alignment = BoxContainer.ALIGNMENT_CENTER
		settore.add_child(TemaPixel.etichetta(coppia[0], 15, TemaPixel.INTESTAZIONE))
		settore.add_child(TemaPixel.etichetta(coppia[1], 15, TemaPixel.INTESTAZIONE))
		if coppia[0] != "Rosa":
			settore.add_child(TemaPixel.etichetta("·", 15, TemaPixel.MUTE))
			settore.move_child(settore.get_child(-1), 0)
		r.add_child(settore)
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(spazio)
	r.add_child(_barra_scelte(possibili))
	return r


## PWA: mkTabs. Le cinque categorie con quanti giocatori hanno.
func _linguette(mercato: Array) -> Control:
	var tab: HBoxContainer = HBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	var conteggi: Dictionary = {"all": mercato.size()}
	for m: Dictionary in mercato:
		var c: String = _categoria(m)
		conteggi[c] = int(conteggi.get(c, 0)) + 1
	for s in SCHEDE:
		var n: int = conteggi.get(s[0], 0)
		var b: Button = TemaPixel.pulsante("%s %d" % [s[1], n], "acceso" if _scheda == s[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			_scheda = s[0]
			_nota = ""
			_mostra())
		tab.add_child(b)
	return tab


## PWA: mkNewsHTML. Che cosa ha fatto il mercato delle altre squadre in questa stagione: una riga che si apre.
func _notizie(sv: StatoCarriera) -> Control:
	var trovate: Array = (sv.d.get("alerts", []) as Array).filter(func(x: Dictionary) -> bool: return x.get("k") == "mkt" and x.get("s") == sv.season)
	if trovate.is_empty():
		return null
	var a: Dictionary = trovate[0]
	var p: PanelContainer = PanelContainer.new()
	p.name = "notizie_mercato"
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(0, 0, 0, 0.25), Color.BLACK, 2, Vector2(10, 4)))
	var v: VBoxContainer = VBoxContainer.new()
	p.add_child(v)
	var titolo: Button = Button.new()
	titolo.flat = true
	titolo.alignment = HORIZONTAL_ALIGNMENT_LEFT
	titolo.focus_mode = Control.FOCUS_NONE
	titolo.clip_text = true
	titolo.text = "%s %s" % ["▾" if _novita else "▸", Posta.al_short(a)]
	titolo.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	titolo.add_theme_font_size_override("font_size", 16)
	titolo.pressed.connect(func() -> void:
		_novita = not _novita
		_mostra())
	v.add_child(titolo)
	if _novita:
		var dati: Variant = a.get("data")
		for t in ((dati as Dictionary).get("mv", []) if dati is Dictionary else []):
			v.add_child(_riga_testo("• %s" % str(t), 15, RiquadriCasa.SCRITTA))
	return p


## PWA: le righe di renderMarket: gli indici del mercato nella categoria scelta, filtrati e ordinati.
func righe(sv: StatoCarriera, mercato: Array, esiti: Dictionary = {}) -> Array:
	var out: Array = []
	for i in mercato.size():
		if _scheda != "all" and _categoria(mercato[i]) != _scheda:
			continue
		if not solo_possibili or (esiti[i] if esiti.has(i) else Mercato.can_sign(sv, mercato[i])) == "":
			out.append(i)
	if ordine == "def":
		return out
	# Calcola Overall e potenziale una volta per giocatore, anche se il
	# confronto dell'ordinamento richiama lo stesso giocatore più volte.
	var valori: PackedFloat64Array = PackedFloat64Array()
	valori.resize(mercato.size())
	for i in out:
		valori[i] = _valore_ordine(mercato[i])
	return Js.ordina_stabile(out, func(a: int, b: int) -> float: return valori[a] - valori[b])


func _valore_ordine(m: Dictionary) -> float:
	var o: Dictionary = m["o"]
	match ordine:
		"price":
			return float(m["price"])
		"ovr":
			return -float(Overall.ovr_x(o))
		"pot":
			var limiti: Array = Progressione.pot_range(o)
			return -float(limiti[0] + limiti[1])
		"age":
			return float(o["age"])
		"val":
			return -float(Overall.ovr_x(o)) / maxf(1.0, float(m["price"]))
	return 0.0


## PWA: .rbar: «Solo chi posso prendere» (la casella) e «Ordina per» (la tendina).
func _barra_scelte(possibili: int) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var solo: Button = PezziMercato.casella(Traduttore.tr_testo("Solo disponibili (%d)") % possibili, solo_possibili)
	solo.name = "solo_possibili"
	solo.pressed.connect(func() -> void:
		solo_possibili = not solo_possibili
		_mostra())
	r.add_child(solo)
	var scelta: Tendina = Tendina.new()
	scelta.name = "ordina"
	scelta.custom_minimum_size = Vector2(130, 34)
	scelta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scelta.riempi(ORDINI, ordine)
	scelta.scelta.connect(func(v: Variant) -> void:
		ordine = str(v)
		_mostra.call_deferred())
	r.add_child(scelta)
	return r


## PWA: la carta di renderMarket (.mcard).
func _carta(sv: StatoCarriera, i: int, perche: String, deboli: Dictionary) -> Control:
	var m: Dictionary = sv.d["market"][i]
	var o: Dictionary = m["o"]
	var c: Dictionary = {"m": m, "sv": sv, "volto": _per_ritratto(m), "perche": _breve(perche) if perche != "" else "", "pot": _pot_txt(o)}
	var pos: String = Overall.pos_of(o)
	c["pos"] = pos
	c["ovr"] = Overall.ovr(o)
	if deboli.has(pos):
		c["scarto"] = c["ovr"] - deboli[pos][0]
		c["al_posto_di"] = deboli[pos][1]
	var p: PanelContainer = PezziMercato.carta(c)
	p.name = "carta%d" % i
	var dettagli: Button = p.find_child("dettagli", true, false) as Button
	dettagli.pressed.connect(_scheda_giocatore.bind(sv, m))
	(p.find_child("compra", true, false) as Button).pressed.connect(_riepilogo.bind(sv, m))
	return p


func _scheda_giocatore(sv: StatoCarriera, m: Dictionary) -> void:
	chiudi_finestra()
	var o: Dictionary = m["o"]
	var contenuto: Control = corpo.get_parent() as Control
	var area: Rect2 = Rect2(contenuto.global_position - global_position, contenuto.size)
	var colore: Color = Color(str(CartaGiocatore.COL_RUOLO.get(Overall.pos_of(o), "#2f7bff")))
	var f: FinestraGiocatore = FinestraGiocatore.new(area, colore, false)
	f.name = "scheda_mercato"
	f.chiusa.connect(chiudi_finestra)
	var club: String = str(m.get("from", "")) if Js.vero(m.get("from")) else str(m.get("nat", ""))
	var provenienza: String = Traduttore.tr_testo(str(m["kind"]))
	if club != "":
		provenienza += " · " + club
	for pezzo in SchedaGiocatore.testata(sv, _per_ritratto(m), provenienza):
		f.testata.add_child(pezzo)
	var azioni: HBoxContainer = HBoxContainer.new()
	f.corpo.add_child(azioni)
	var prezzo: Label = TemaPixel.etichetta("%d %s" % [int(m["price"]), TraduzioneGioco.MONETA], 19, TemaPixel.ACCENT)
	prezzo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	azioni.add_child(prezzo)
	var blocco: String = Mercato.can_sign(sv, m)
	var compra: Button = TemaPixel.pulsante("Acquista" if blocco == "" else _breve(blocco), "go" if blocco == "" else "sec")
	compra.name = "compra"
	compra.disabled = blocco != ""
	compra.pressed.connect(_riepilogo.bind(sv, m))
	azioni.add_child(compra)
	if Js.vero(o.get("trait")) and Tratti.TRAITS.has(o["trait"]):
		var tratto := RapportoGiocatore.riga(Tratti.TRAITS[o["trait"]][0], TemaPixel.ACCENT)
		tratto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		azioni.add_child(tratto)
	# Una sola sezione per volta, con tutto lo spazio per le colonne dei valori.
	var barra := HBoxContainer.new()
	f.corpo.add_child(barra)
	var dettagli: Control = PezziMercato.dettagli(sv, m)
	var confronto: Control = PezziMercato.confronto(sv, o)
	f.corpo.add_child(dettagli)
	confronto.name = "attributi_mercato"
	f.corpo.add_child(confronto)
	confronto.hide()
	var rapporto := TemaPixel.pulsante("Rapporto dell’osservatore", "acceso")
	var attributi := TemaPixel.pulsante("Attributi", "sec")
	rapporto.name = "mostra_rapporto"
	attributi.name = "mostra_attributi"
	for b in [rapporto, attributi]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 36
		b.add_theme_font_size_override("font_size", 18)
		barra.add_child(b)
		b.pressed.connect(func() -> void:
			dettagli.visible = b == rapporto
			confronto.visible = b == attributi
			for tasto in [rapporto, attributi]:
				TemaPixel.stile_pulsante(tasto, "acceso" if b == tasto else "sec")
				tasto.add_theme_font_size_override("font_size", 18))
	var osserva: Button = dettagli.find_child("osserva", true, false) as Button
	osserva.pressed.connect(func() -> void:
		if Mercato.scout_player(sv, o):
			_nota = "Osservato %s: potenziale %s." % [str(o.get("label", o.get("n"))), _pot_txt(o)]
			CarrieraApp.salva()
		_mostra()
		_scheda_giocatore(sv, m))
	aggiungi_finestra(f)


func _deboli_per_ruolo(sv: StatoCarriera) -> Dictionary:
	var minimi: Dictionary = {}
	for p: Dictionary in sv.squad:
		var pos: String = Overall.pos_of(p)
		var forza: int = Overall.ovr(p)
		if not minimi.has(pos) or forza < minimi[pos][0]:
			minimi[pos] = [forza, _nome_breve(p)]
	return minimi


func _riga_testo(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _per_ritratto(m: Dictionary) -> Dictionary:
	var o: Dictionary = (m["o"] as Dictionary).duplicate()
	if not o.has("name"):
		o["name"] = o.get("n")
	return o


## I giocatori in rosa nello stesso ruolo, dal piu' debole.
func _stesso_ruolo(sv: StatoCarriera, pos: String) -> Array:
	return Js.ordina_stabile(sv.squad.filter(func(q: Dictionary) -> bool: return Overall.pos_of(q) == pos), func(a: Dictionary, b: Dictionary) -> float: return float(Overall.ovr(a) - Overall.ovr(b)))


func _nome_breve(p: Dictionary) -> String:
	return str(p.get("nick", "")) if Js.vero(p.get("nick")) else str(p["name"])


## PWA: mkBuySummary(m). Prezzo, crediti che restano, posto in rosa e chi sostituirebbe nel suo ruolo.
func _riepilogo(sv: StatoCarriera, m: Dictionary) -> void:
	var o: Dictionary = m["o"]
	var pos: String = Overall.pos_of(o)
	var stessi: Array = _stesso_ruolo(sv, pos)
	var dopo: int = sv.cash - int(m["price"])
	var prima: float = Economia.wage_season(sv.squad) / 15.0
	var con_lui: float = Economia.wage_season(sv.squad + [o]) / 15.0
	var testo: String = "%s · %s · %d anni · OVR %d · pot. %s\nPrezzo %d, ti restano %d crediti.\nStipendi a partita: %d → %d crediti (+%s).\nRosa %d → %d su %d." % [str(o.get("label", o.get("n"))), Overall.POS_NAME[pos], int(o["age"]), Overall.ovr(o), _pot_txt(o), int(m["price"]), dopo,
		int(Js.arrotonda(prima)), int(Js.arrotonda(con_lui)), Js.stringa(Js.arrotonda((con_lui - prima) * 10.0) / 10.0).replace(".", ","), sv.squad.size(), sv.squad.size() + 1, RosaLinee.SQ_MAX]
	if not RegolePwa.solo_pwa:   # solo app: contratto e costo degli stipendi fino a fine campionato
		var resto: int = int(Bilancio.budget_forecast(sv, CarrieraApp.ctx)["left"])
		testo += "\nContratto di %d %s; fino a fine campionato circa %d crediti di stipendi." % [Contratti.durata_per(null, o), "stagioni" if Contratti.durata_per(null, o) > 1 else "stagione", int(Js.arrotonda((con_lui - prima) * float(resto)))]
		var rosso: String = Bilancio.avviso_rosso(sv, CarrieraApp.ctx, float(m["price"]), con_lui - prima)
		if rosso != "":
			testo += "\n" + rosso
	if not stessi.is_empty():
		var d: int = Overall.ovr(o) - Overall.ovr(stessi[0])
		testo += "\nNel suo ruolo: %s%d sul più debole (%s)." % ["+" if d > 0 else "", d, _nome_breve(stessi[0])]
	if Js.vero(m.get("mot")) and Tifosi.MOT.has(m["mot"]):
		testo += "\nMotivazione: %s." % str(Tifosi.MOT[m["mot"]][0]).to_lower()
	conferma("Confermi l’acquisto?", testo, "Acquista per %d" % int(m["price"]), false, func() -> void:
		var k: int = (sv.d["market"] as Array).find(m)
		if k >= 0 and Mercato.sign_player(sv, CarrieraApp.ctx, k):
			_nota = "%s entra in rosa. Assegna una linea da Squadra." % str(o.get("label", o.get("n")))
			CarrieraApp.salva()
		_mostra())
