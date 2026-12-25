class_name SchermataPartitaVeloce
extends GuscioSchermata
## La partita veloce (PWA: schermata «quick», 03-ultimate-team-veloce.html, renderQuick, updateQuick, qDivSet): in alto la divisione, i riquadri della tua squadra (blu) e dell'avversaria
## (rossa) con «Cambia» e lo scambio, poi difficolta', durata e chi inizia in attacco, e «Gioca». Le squadre sono quelle di tutti i campionati (PWA: qLgs, qDivAll, qGrps), le rose quelle di
## qRoster: la tua con 9 giocatori almeno, l'avversaria con 7, con lo stesso seme «qm|club».

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
const NOTE_DIFFICOLTA: Array = ["", "Avversari con +2 a tutte le statistiche.", "Avversari con +4 a tutte le statistiche.", "Traiettoria del lancio solo all’inizio. Avversari con +6 a tutte le statistiche."]

const LEGHE_ORDINE: Array = ["IT", "US", "BE", "FR", "DE", "UK", "IW", "UKW", "BEW", "FRW", "DEW", "UW"]   # come LEAGUES della PWA

## PWA: QM. Le scelte restano finche' il gioco e' aperto. {div, a, b, d, len, s}; s: chi inizia in attacco (0 = tua/blu, 1 = avversaria/rossa).
static var scelte: Dictionary = {"div": "", "a": "", "b": "", "d": 0, "len": 7, "s": 1}
static var _lega_per_club: Dictionary = {}
static var _forze: Dictionary = {}      # forza di ogni club (cache, come qPowCache)

var _col: VBoxContainer
var _gioca: Button
var _div_tasti: HBoxContainer
var _divisione_visibile: String = ""
var _riquadro_impostazioni: Control
var _impostazioni: VBoxContainer
var _nota_difficolta: Label
var _preparazione: PreparazioneDivisione
var _rosa_a: Array = []
var _rosa_b: Array = []
var _tasti_rosa: Array[Button] = []


const LIMITE_ROSE: int = 8
static var _rose: Dictionary[String, Array] = {}
static var _stagione_cache: int = -1
static var _revisione_cache: int = -1
static var _regole_pwa_cache: bool = false


static func _verifica_cache() -> void:
	var stagione: int = CarrieraApp.sv.season if CarrieraApp.attiva() else 1
	if _stagione_cache != stagione or _revisione_cache != Precocita.revisione or _regole_pwa_cache != RegolePwa.solo_pwa:
		_rose.clear()
		_forze.clear()
		_stagione_cache = stagione
		_revisione_cache = Precocita.revisione
		_regole_pwa_cache = RegolePwa.solo_pwa
		# Nelle build le forze della stagione 1 arrivano già calcolate (CalcoliPronti): Torneo e Partita veloce non rifanno le rose
		# di tutti i club. Le rose delle due squadre in campo si preparano comunque prima di «Gioca».
		if stagione == 1 and Precocita.revisione == 0:
			_forze = CalcoliPronti.forze()


static func _chiave_rosa(nome: String, minimo: int) -> String:
	var rose_reali: Dictionary = Dati.italia()["real"]
	var reali: Array = rose_reali.get(nome, [])
	# Solo i club italiani con una rosa reale usano il minimo. A rosa già
	# completa la generazione è identica anche cambiando il limite.
	var misura: int = minimo if rose_reali.has(nome) and reali.size() < minimo else 0
	return "%s|%d" % [nome, misura]


static func _rosa_cache(nome: String, minimo: int) -> Array:
	_verifica_cache()
	var chiave: String = _chiave_rosa(nome, minimo)
	var pronta: Array
	if _rose.has(chiave):
		pronta = _rose[chiave]
		_rose.erase(chiave)   # il dizionario conserva l'ordine di inserimento
	else:
		pronta = _genera_rosa(nome, minimo)
		if _rose.size() >= LIMITE_ROSE:
			_rose.erase(_rose.keys()[0])
	_rose[chiave] = pronta
	return pronta


static func rosa(nome: String, minimo: int) -> Array:
	return _rosa_cache(nome, minimo).duplicate(true)


static func _genera_rosa(nome: String, minimo: int) -> Array:
	return Mondo.q_roster(nome, minimo, _stagione_cache)


## PWA: qPower(n), con i decimali (serve a trovare l'avversaria piu' vicina).
static func forza_vera(nome: String) -> float:
	_verifica_cache()
	if not _forze.has(nome):
		_forze[nome] = Potenza.roster_power(_rosa_cache(nome, 7)) if RegolePwa.solo_pwa else Mondo.q_power(nome, _stagione_cache)
	return float(_forze[nome])


## La forza come si legge nelle schermate.
static func forza(nome: String) -> int:
	return int(Js.arrotonda(forza_vera(nome)))


## La divisione di un campionato: «m» Open, «w» Women, «x» Mixed (solo app).
static func divisione(lk: String) -> String:
	if Mondo.lega_mixed(lk):
		return "x"
	return "w" if Mondo.lega_donne(lk) else "m"


## Tutti i campionati: quelli della PWA nel loro ordine, poi i Mixed (solo app) in fondo,
## cosi' gli elenchi e le estrazioni della PWA restano identici. USA Mixed gioca nel formato USA, non sta fra le leghe europee.
static func tutte_leghe() -> Array:
	var out: Array = LEGHE_ORDINE + FormatiLeghe.ids_mixed()
	if not ClubUsa.m_names().is_empty():
		out.append("UM")
	return out


## PWA: qLgs(d). I campionati della divisione.
static func leghe(div: String) -> Array:
	return tutte_leghe().filter(func(lk: String) -> bool: return divisione(lk) == div)


## PWA: LEAGUES[].clubs(), tutti o di una categoria.
static func club(lk: String, gruppo: String = "") -> Array:
	var tutti: Array
	if lk == "IT":
		tutti = Dati.italia()["serie"]["A"] + Dati.italia()["serie"]["B"] + Dati.italia()["serie"]["C"]
	elif Mondo.us_league(lk):
		tutti = ClubUsa.clubs(lk)
	else:
		tutti = Mondo.ln_clubs(lk)
	return tutti if gruppo == "" else tutti.filter(func(n: String) -> bool: return gruppo_di(n) == gruppo)


## PWA: qCatMap, qLgOf.
static func lega_di(n: String) -> String:
	if _lega_per_club.is_empty():
		for lk in tutte_leghe():
			for nome in club(lk):
				if not _lega_per_club.has(nome):
					_lega_per_club[nome] = lk
	return _lega_per_club.get(n, "IT")


## PWA: qGrp(n). «Serie A», «N1», «Northeast Conference».
static func gruppo_di(n: String) -> String:
	var t: String = LegaIncrociata.club_league_txt(n)
	var virgola: int = t.rfind(", ")
	var punto: int = t.rfind(" · ")
	var i: int = maxi(virgola + 2 if virgola >= 0 else 0, punto + 3 if punto >= 0 else 0)
	return t.substr(i) if i > 0 else t


## PWA: qGrps(l). Le categorie di un campionato, nell'ordine dei club.
static func gruppi(lk: String) -> Array:
	var out: Array = []
	for n in club(lk):
		var g: String = gruppo_di(n)
		if not out.has(g):
			out.append(g)
	return out


## PWA: qLgTab. Il nome breve di un campionato nelle linguette.
static func linguetta(lk: String) -> String:
	match lk:
		"IT":
			return "Italia"
		"US":
			return "USA"
		"UW":
			return "USA Women"
		"UM":
			return "USA Mixed"
		_:
			return str(FormatiLeghe.def(lk)["cc"])


static func _di_divisione(div: String) -> Array:
	var out: Array = []
	for lk in leghe(div):
		out.append_array(club(lk))
	return out


## PWA: qDivSet(d). Stesso ordine dei club e primo minimo in caso di parità.
class PreparazioneDivisione:
	var div: String
	var a: String
	var b: String
	var candidati: Array
	var indice: int = 0
	var distanza: float = INF
	var forza_a: float
	var forza_a_pronta: bool = false
	var forze_pronte: bool = false
	var rosa_a: Array = []
	var rosa_b: Array = []

	func _init(divisione: String) -> void:
		div = divisione
		var tutti: Array = SchermataPartitaVeloce._di_divisione(div)
		a = SchermataPartitaVeloce.scelte["a"]
		b = SchermataPartitaVeloce.scelte["b"]
		if not tutti.has(a):
			var mia: String = CarrieraApp.sv.team if CarrieraApp.attiva() else ""
			a = mia if tutti.has(mia) else (str(tutti[1]) if div == "w" else (str(tutti[0]) if div == "x" else "Grem"))
		if not tutti.has(b) or b == a:
			var lega: String = SchermataPartitaVeloce.lega_di(a)
			var altri: Array = tutti.filter(func(n: String) -> bool: return n != a)
			var vicini: Array = altri.filter(func(n: String) -> bool: return SchermataPartitaVeloce.lega_di(n) == lega)
			candidati = vicini if not vicini.is_empty() else altri

	func completata() -> bool:
		return forze_pronte

	func passo(progressivo: bool = true) -> bool:
		if not forza_a_pronta:
			if progressivo and not SchermataPartitaVeloce.prepara_forza(a):
				return false
			forza_a = SchermataPartitaVeloce.forza_vera(a)
			rosa_a = SchermataPartitaVeloce._rose.get(SchermataPartitaVeloce._chiave_rosa(a, 9), [])
			forza_a_pronta = true
			return true
		if indice == candidati.size():
			if progressivo and not SchermataPartitaVeloce.prepara_forza(b):
				return false
			SchermataPartitaVeloce.forza_vera(b)
			rosa_b = SchermataPartitaVeloce._rose.get(SchermataPartitaVeloce._chiave_rosa(b, 7), [])
			forze_pronte = true
			return true
		var nome: String = candidati[indice]
		if progressivo and not SchermataPartitaVeloce.prepara_forza(nome):
			return false
		var costo: float = absf(SchermataPartitaVeloce.forza_vera(nome) - forza_a)
		if costo < distanza:
			b = nome
			distanza = costo
			# Le altre rose possono uscire dalla cache mentre si cerca la rivale.
			rosa_b = SchermataPartitaVeloce._rose.get(SchermataPartitaVeloce._chiave_rosa(b, 7), [])
		indice += 1
		forze_pronte = indice == candidati.size()
		return true

	func applica() -> void:
		SchermataPartitaVeloce.scelte["div"] = div
		SchermataPartitaVeloce.scelte["a"] = a
		SchermataPartitaVeloce.scelte["b"] = b


## Si può riprendere la stessa preparazione da Partita veloce, Torneo e selettore squadre.
static func prepara_forza(nome: String) -> bool:
	_verifica_cache()
	if _forze.has(nome) or Precocita.pronta() or not Dati.italia()["real"].has(nome):
		return true
	Navigazione.avvia_precocita()
	return not Navigazione.precocita_in_corso() and Precocita.prepara_passo()


static func prepara_divisione(div: String) -> void:
	var lavoro: PreparazioneDivisione = PreparazioneDivisione.new(div)
	while not lavoro.completata():
		lavoro.passo(false)
	lavoro.applica()


func _ready() -> void:
	_prepara_schermata("Partita veloce")


func _prepara_schermata(titolo_pagina: String) -> void:
	var divisione: String = scelte["div"]
	if divisione == "":
		divisione = "x" if CarrieraApp.attiva() and Mondo.mixed_ora(CarrieraApp.sv) else ("w" if CarrieraApp.attiva() and Mondo.donne_ora(CarrieraApp.sv) else "m")
	costruisci(titolo_pagina)
	_div_tasti = HBoxContainer.new()
	_div_tasti.add_theme_constant_override("separation", 6)
	in_testata(_div_tasti)
	var scorri: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi le scelte scorrono, «Gioca» resta sempre in vista sotto
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.alignment = BoxContainer.ALIGNMENT_CENTER   # le scelte stanno al centro dell'altezza, non schiacciate in alto
	_col.add_theme_constant_override("separation", 16)
	scorri.add_child(_col)
	_gioca = TemaPixel.pulsante("Gioca", "go")
	_gioca.name = "gioca"
	_gioca.custom_minimum_size = Vector2(280, 52)
	_gioca.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_gioca.pressed.connect(_avvia)
	var azioni := HBoxContainer.new()
	azioni.alignment = BoxContainer.ALIGNMENT_CENTER
	azioni.add_theme_constant_override("separation", 14)
	corpo.add_child(azioni)
	azioni.add_child(_gioca)
	if titolo_pagina == "Partita veloce":
		var wifi := TemaPixel.pulsante("1vs1 Wi-Fi", "sec")
		wifi.custom_minimum_size.x = 168
		azioni.add_child(wifi)
		wifi.pressed.connect(_duello_wifi)
	_imposta_divisione(divisione)


## PWA: qDivSet dal selettore in alto.
func _imposta_divisione(d: String) -> void:
	if _preparazione != null and _preparazione.div == d:
		return
	_verifica_cache()
	_preparazione = PreparazioneDivisione.new(d)
	# Con tutte le forze già note, seleziona subito la rivale senza costruire
	# una schermata di attesa ed eseguire un callback per ciascun club.
	var candidati: Array = _preparazione.candidati
	if _forze.has(_preparazione.a) and (_forze.has(_preparazione.b) if candidati.is_empty() else _forze.has_all(candidati)):
		while not _preparazione.completata():
			_preparazione.passo(false)
		_concludi_preparazione()
		return
	_disegna()
	Navigazione.lavori.accoda(get_instance_id(), _prepara_divisione)


func _exit_tree() -> void:
	Navigazione.lavori.annulla(get_instance_id())


func _prepara_divisione() -> int:
	if not _preparazione.passo():
		return LavoriInterfaccia.Esito.ATTESA
	if not _preparazione.completata():
		return LavoriInterfaccia.Esito.AVANZATO
	_concludi_preparazione()
	return LavoriInterfaccia.Esito.FINITO


func _concludi_preparazione() -> void:
	var scelta: PreparazioneDivisione = _preparazione
	_preparazione.applica()
	_preparazione = null
	_disegna(scelta.rosa_a, scelta.rosa_b)


func _disegna_divisioni(div: String) -> void:
	if div == _divisione_visibile:
		return
	_divisione_visibile = div
	ContestoTesti.dichiara(self, div == "w")
	for c in _div_tasti.get_children():
		_div_tasti.remove_child(c)
		c.queue_free()
	for d in [["m", "Maschile"], ["w", "Femminile"], ["x", "Mixed"]]:
		var b: Button = TemaPixel.pulsante(d[1], "acceso" if div == d[0] else "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(_imposta_divisione.bind(d[0]))
		_div_tasti.add_child(b)


func _svuota_colonna() -> void:
	for c in _col.get_children():
		if c == _riquadro_impostazioni:
			continue
		_col.remove_child(c)
		c.queue_free()


func _disegna(rosa_a_pronta: Array = [], rosa_b_pronta: Array = []) -> void:
	var pronta: bool = _preparazione == null
	if pronta:
		Navigazione.lavori.annulla(get_instance_id())
	_disegna_divisioni(scelte["div"] if pronta else _preparazione.div)
	if _impostazioni == null:
		_impostazioni = _riquadro(_col, "Impostazioni della partita", TemaPixel.ACCENT)
		_riquadro_impostazioni = _col.get_child(-1) as Control
		_nota_difficolta = _riga(_impostazioni, "Difficoltà", "d", DIFFICOLTA.map(func(t: String) -> Array: return [DIFFICOLTA.find(t), t]))
		_riga(_impostazioni, "Durata", "len", Durata.scelte())
	var vecchio_attacco: Node = _impostazioni.get_node_or_null("attacco")
	if vecchio_attacco != null:
		_impostazioni.remove_child(vecchio_attacco)
		vecchio_attacco.queue_free()
	_svuota_colonna()
	if pronta:
		_disegna_squadre()
	else:
		_col.add_child(TemaPixel.etichetta("Preparazione delle squadre…", 18, TemaPixel.MUTE))
	_col.move_child(_riquadro_impostazioni, -1)
	_nota_difficolta.text = NOTE_DIFFICOLTA[scelte["d"]]
	_nota_difficolta.visible = not _nota_difficolta.text.is_empty()
	var pari: bool = pronta and scelte["a"] == scelte["b"]
	_gioca.disabled = true
	if pronta:
		_riga(_impostazioni, "Inizia in attacco", "s", [[0, scelte["a"]], [1, scelte["b"]]])
		_impostazioni.get_child(-1).name = "attacco"
		if not pari:
			_prepara_avvio(rosa_a_pronta, rosa_b_pronta)
	_gioca.text = "Scegli due squadre diverse" if pari else "Gioca"


func _disegna_squadre() -> void:
	_tasti_rosa.clear()
	var squadre: HBoxContainer = HBoxContainer.new()
	squadre.add_theme_constant_override("separation", 8)
	_col.add_child(squadre)
	_squadra(squadre, "a", "La tua squadra", Color("#6fa8f0"))
	var scambia: Button = TemaPixel.pulsante("⇄", "sec")
	scambia.name = "scambia"
	scambia.tooltip_text = "Scambia le squadre"
	scambia.custom_minimum_size = Vector2(38, 38)
	scambia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scambia.pressed.connect(func() -> void:
		var a: String = scelte["a"]
		scelte["a"] = scelte["b"]
		scelte["b"] = a
		_disegna())
	squadre.add_child(scambia)
	_squadra(squadre, "b", "Avversaria", Color("#ff6b70"))


## Un riquadro con la fascia del suo colore (PWA: .qpan). Ritorna la colonna del contenuto.
func _riquadro(dove: Container, titolo: String, colore: Color) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, Color.BLACK, 3, Vector2(3, 3)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dove.add_child(p)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	p.add_child(col)
	var fascia: PanelContainer = PanelContainer.new()
	fascia.add_theme_stylebox_override("panel", TemaPixel.riquadro(colore, colore, 0, Vector2(9, 3)))
	col.add_child(fascia)
	var t: Label = TemaPixel.etichetta(titolo, 9, Color("#14202f"), true)
	t.uppercase = true
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fascia.add_child(t)
	var m: MarginContainer = MarginContainer.new()
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, 6)
	col.add_child(m)
	var dentro: VBoxContainer = VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 5)
	m.add_child(dentro)
	return dentro


## Scheda squadra: stemma, divisa, nome, serie, forza, cambio e anteprima rosa.
func _squadra(dove: Container, lato: String, titolo: String, colore: Color) -> void:
	var dentro: VBoxContainer = _riquadro(dove, titolo, colore)
	var nome: String = scelte[lato]
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	# Il contenitore misura tutti i figli, anche quando il nome va a capo.
	var scheda := PanelContainer.new()
	scheda.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.BORDO, 2, Vector2(8, 5)))
	dentro.add_child(scheda)
	scheda.add_child(riga)
	riga.add_child(StemmaClub.new(nome, 48))
	var colori: VBoxContainer = VBoxContainer.new()
	colori.name = "divisa_" + lato
	colori.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colori.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	colori.alignment = BoxContainer.ALIGNMENT_CENTER
	colori.add_theme_constant_override("separation", 3)
	colori.tooltip_text = "Colori divisa: maglia, pantaloncini, calzettoni"
	var divisa: Dictionary = Stadio.divisa_club(nome, 0 if lato == "a" else 1)
	if lato == "a":
		var premio: Dictionary = PremiApp.divisa_campo()
		if not premio.is_empty():
			divisa = premio
	for parte in ["shirt", "shorts", "socks"]:
		var tinta: ColorRect = ColorRect.new()
		tinta.color = Color(divisa[parte])
		tinta.custom_minimum_size = Vector2(12, 8)
		tinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		colori.add_child(tinta)
	riga.add_child(colori)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", 0)
	riga.add_child(testi)
	var n: Label = TemaPixel.etichetta(nome, 20)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_constant_override("line_spacing", -6)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	testi.add_child(n)
	var sotto: Label = TemaPixel.etichetta("%s · forza %d" % [LegaIncrociata.club_league_txt(nome), forza(nome)], 16, TemaPixel.MUTE)
	sotto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sotto.add_theme_constant_override("line_spacing", -6)
	testi.add_child(sotto)
	var azioni := VBoxContainer.new()
	azioni.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	azioni.add_theme_constant_override("separation", 4)
	riga.add_child(azioni)
	var cambia := TemaPixel.pulsante("Cambia", "sec")
	cambia.name = "scegli_" + lato
	cambia.add_theme_font_size_override("font_size", 15)
	cambia.pressed.connect(_scegli.bind(lato))
	azioni.add_child(cambia)
	var vedi := TemaPixel.pulsante("Rosa", "sec")
	vedi.name = "rosa_" + lato
	vedi.add_theme_font_size_override("font_size", 15)
	vedi.disabled = true
	vedi.pressed.connect(_mostra_rosa.bind(lato))
	azioni.add_child(vedi)
	_tasti_rosa.append(vedi)
	# Conserva la selezione con un tocco sul resto della scheda.
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in riga.find_children("*", "Control", true, false):
		if e != azioni and not azioni.is_ancestor_of(e):
			(e as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	scheda.mouse_filter = Control.MOUSE_FILTER_STOP
	scheda.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed:
			_scegli(lato)
			scheda.accept_event())


func _abilita_avvio() -> void:
	_gioca.disabled = false
	for tasto in _tasti_rosa:
		tasto.disabled = false


func _mostra_rosa(lato: String) -> void:
	if _gioca.disabled:
		return
	var nome: String = scelte[lato]
	var pronta: Array = _rosa_a if lato == "a" else _rosa_b
	var ordinata := Js.ordina_stabile(pronta, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var sotto := "%s · %d %s" % [LegaIncrociata.club_league_txt(nome), ordinata.size(), Traduttore.tr_testo("Giocatori")]
	var anteprima := AnteprimaRosa.new(nome, sotto, ordinata, false, true, true)
	anteprima.name = "anteprima_rosa"
	add_child(anteprima)


## PWA: openPick(side).
func _scegli(lato: String) -> void:
	var altro: String = "b" if lato == "a" else "a"
	var f: SceltaSquadra = SceltaSquadra.new("Tua squadra (blu)" if lato == "a" else "Avversaria (rossa)", scelte["div"], scelte[lato], scelte[altro])
	f.name = "scelta_squadra"
	f.scelta.connect(func(n: String) -> void:
		scelte[lato] = n
		_disegna())
	add_child(f)


## Una scelta a pulsanti affiancati (PWA: .qrow, .qseg). `voci`: [[valore, testo], ...].
func _riga(dove: Container, titolo: String, chiave: String, voci: Array) -> Label:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	dove.add_child(r)
	var l: Label = TemaPixel.etichetta(titolo, 18, TemaPixel.MUTE)
	l.custom_minimum_size = Vector2(140, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_child(l)
	var tasti: HFlowContainer = HFlowContainer.new()
	tasti.add_theme_constant_override("h_separation", 4)
	tasti.add_theme_constant_override("v_separation", 4)
	tasti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(tasti)
	for v in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "acceso" if scelte[chiave] == v[0] else "sec")
		b.name = "%s_%d" % [chiave, v[0]]
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			if scelte[chiave] == v[0]:
				return
			var precedente: Button = tasti.get_node("%s_%d" % [chiave, scelte[chiave]]) as Button
			TemaPixel.stile_pulsante(precedente, "sec")
			precedente.add_theme_font_size_override("font_size", 17)
			scelte[chiave] = v[0]
			TemaPixel.stile_pulsante(b, "acceso")
			b.add_theme_font_size_override("font_size", 17)
			if chiave == "d":
				_nota_difficolta.text = NOTE_DIFFICOLTA[scelte["d"]]
				_nota_difficolta.visible = not _nota_difficolta.text.is_empty())
		tasti.add_child(b)
	if chiave != "d":
		return null
	var nota: Label = TemaPixel.etichetta("", 15, TemaPixel.MUTE)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size = Vector2(220, 0)
	tasti.add_child(nota)
	return nota


func _prepara_avvio(rosa_a_pronta: Array, rosa_b_pronta: Array) -> void:
	var a: String = scelte["a"]
	var b: String = scelte["b"]
	_rosa_a = rosa_a_pronta if not rosa_a_pronta.is_empty() else _rose.get(_chiave_rosa(a, 9), [])
	_rosa_b = rosa_b_pronta if not rosa_b_pronta.is_empty() else _rose.get(_chiave_rosa(b, 7), [])
	if not _rosa_a.is_empty() and not _rosa_b.is_empty():
		_abilita_avvio()
		return
	Navigazione.lavori.accoda(get_instance_id(), func() -> int:
		if _rosa_a.is_empty():
			_rosa_a = _rosa_cache(a, 9)
			if _rosa_b.is_empty():
				return LavoriInterfaccia.Esito.AVANZATO
		else:
			_rosa_b = _rosa_cache(b, 7)
		_abilita_avvio()
		return LavoriInterfaccia.Esito.FINITO)


func _avvia() -> void:
	if _gioca.disabled:
		return
	_avvia_veloce(false)


func _avvia_veloce(eventi: bool) -> void:
	var configurazione: Dictionary = scelte.duplicate()
	if eventi:
		configurazione["eventi"] = true
	configurazione.erase("div")
	configurazione["rosa_a"] = _rosa_a.duplicate(true)
	configurazione["rosa_b"] = _rosa_b.duplicate(true)
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		# La scena è già caricata quando Navigazione esegue il callback.
		var script_partita: GDScript = load("res://app/partita/partita.gd") as GDScript
		script_partita.configura_veloce(configurazione))


func _duello_wifi() -> void:
	if _gioca.disabled or has_node("DuelloWifi"):
		return
	var sala := preload("res://app/schermate/duello_wifi.gd").new()
	sala.name = "DuelloWifi"
	sala.rose = [_rosa_a.duplicate(true), _rosa_b.duplicate(true)]
	sala.scelte = scelte.duplicate()
	add_child(sala)
