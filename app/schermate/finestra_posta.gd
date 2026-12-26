class_name FinestraPosta
extends Control
## La Posta e le notizie: il riquadro che si apre sopra la schermata Partita, da «Questa settimana» o da solo per decisioni ed emergenze.
## PWA: renderAlerts, alLine, alActs, openAlerts, closeAlerts (50-schermate/05-avvisi-opzioni-guida-pausa.js).

signal chiusa

# nome e colore dell'etichetta di ogni avviso (PWA: AL_KIND)
const ATTIVITA: Dictionary = {
		"train": ["Allenamento", "#ffb347"], "roster": ["Squadra", "#c9a0ff"], "club": ["Società", "#7fd8ff"],
		"sponsor": ["Sponsor", "#ffd23f"], "market": ["Mercato", "#8fe3b0"],
	}
const AL_KIND: Dictionary = {"ret": ["Ritiro", "#c9a0ff"], "inj": ["Infortunio", "#ffa3a6"], "ok": ["Rientro", "#4fe58f"], "mood": ["Spogliatoio", "#ff9a3a"], "off": ["Offerta", "#ffd23f"], "dec": ["Declino", "#9fb0de"],
	"up": ["Crescita", "#4fe58f"], "bye": ["Addio", "#e8ecf8"], "dir": ["Dirigenza", "#ffa3a6"], "goal": ["Obiettivo", "#7fd8ff"], "ach": ["Traguardo", "#ffd23f"], "club": ["Club", "#5ac8ff"],
	"evt": ["Imprevisto", "#ffb347"], "tired": ["Fatica", "#ff9a3a"], "staff": ["Staff", "#7fd8ff"], "mkt": ["Mercato", "#8fe3b0"]}
const AL_GO_TXT: Dictionary = {"roster": "Vai alla Squadra", "club": "Vai alla Società", "market": "Vai al Mercato"}
const SCENE_GO: Dictionary = {"roster": "res://app/schermate/carriera_rosa.tscn", "club": "res://app/schermate/carriera_club.tscn", "market": "res://app/schermate/carriera_mercato.tscn"}

var _scheda: String = "posta"
var _aperti: Dictionary = {}   # id dell'avviso -> testo intero aperto (PWA: alExp)
var _archivio: bool = false
var _margini: MarginContainer
var _colonna: VBoxContainer
var _scorri: ScrollContainer
var _corpo: VBoxContainer
var _attivita: Array = []
var _vai_attivita: Callable
var _in_settimana: Dictionary = {}
var _stretto: bool = false   # schermo stretto: i pulsanti di una riga vanno sotto il titolo


## PWA: openAlerts(tab).
func _init(scheda: String = "posta", attivita: Array = [], vai_attivita: Callable = Callable()) -> void:
	_scheda = scheda if scheda in ["notizie", "decisioni", "settimana"] else "posta"
	_attivita = attivita
	_vai_attivita = vai_attivita


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(TemaPixel.velo())
	_margini = MarginContainer.new()
	_margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Layout.applica(_margini)
	add_child(_margini)
	for a in CarrieraApp.sv.d.get("alerts", []):
		if _scheda == "decisioni" and not Posta.al_open(CarrieraApp.sv, a):
			continue
		a["sh"] = 1   # gia' mostrato: l'apertura automatica avviene una volta sola
	CarrieraApp.salva()
	_mostra()
	resized.connect(_limita)


## La misura minima vera del contenuto (la larghezza del riquadro e' solo quella preferita: si adatta allo schermo).
func _get_minimum_size() -> Vector2:
	if _colonna == null or not is_instance_valid(_colonna):
		return Vector2.ZERO
	return _colonna.get_combined_minimum_size() + Vector2(28.0 + Layout.margine("left") + Layout.margine("right"), 16.0 + Layout.margine("top") + Layout.margine("bottom"))


## PWA: renderAlerts.
func _mostra() -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	var scorso: int = _scorri.scroll_vertical if _scorri != null else 0
	for c in _margini.get_children():
		_margini.remove_child(c)
		c.queue_free()
	var larghezza: float = minf(760.0, get_viewport_rect().size.x - Layout.margine("left") - Layout.margine("right") - 16.0)
	_stretto = larghezza < 720.0 or Traduttore.lingua != "it"   # le altre lingue hanno scritte piu' lunghe
	var centro: CenterContainer = CenterContainer.new()
	_margini.add_child(centro)
	var pannello: PanelContainer = TemaPixel.pannello()
	pannello.custom_minimum_size.x = larghezza
	centro.add_child(pannello)
	_colonna = VBoxContainer.new()
	_colonna.add_theme_constant_override("separation", 6)
	pannello.add_child(_colonna)
	var lista: Array = sv.d.get("alerts", [])
	var posta: Array = lista.filter(func(a: Dictionary) -> bool: return Posta.al_posta(a))
	var notizie: Array = lista.filter(func(a: Dictionary) -> bool: return not Posta.al_posta(a))
	var non_letti: Callable = func(a: Dictionary) -> bool: return not Js.vero(a.get("seen"))
	var n_posta: int = posta.filter(non_letti).size()
	var n_notizie: int = notizie.filter(non_letti).size()
	_testata(sv, posta, notizie, n_posta)
	if _scheda in ["posta", "notizie"]:
		_schede(n_posta, n_notizie)
	_scorri = ScrollContainer.new()
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_colonna.add_child(_scorri)
	_corpo = VBoxContainer.new()
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 0)
	_scorri.add_child(_corpo)
	_corpo.minimum_size_changed.connect(_limita, CONNECT_DEFERRED)
	if _scheda == "settimana":
		_settimana(sv, lista)
	elif _scheda == "notizie":
		_notizie(sv, notizie)
		for a in notizie:
			a["seen"] = 1   # le notizie si leggono tutte insieme: aprire la scheda basta
		CarrieraApp.salva()
	elif _scheda == "decisioni":
		var aperte: Array = posta.filter(func(a: Dictionary) -> bool: return Posta.al_open(sv, a))
		if aperte.is_empty():
			_corpo.add_child(_nota("Non ci sono altre decisioni da prendere."))
		for g in Posta.al_groups(aperte):
			_corpo.add_child(_riga(sv, g))
	else:
		_posta(sv, posta)
	_limita.call_deferred()
	_scorri.set_deferred("scroll_vertical", scorso)


func _testata(sv: StatoCarriera, posta: Array, notizie: Array, n_posta: int) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	_colonna.add_child(riga)
	var testi: VBoxContainer = VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", 0)
	riga.add_child(testi)
	var titolo: String = {"decisioni": "Decisioni da prendere", "settimana": "Questa settimana"}.get(_scheda, "Posta")
	testi.add_child(TemaPixel.titolo(titolo, 23))
	var sotto: String
	if _scheda == "notizie":
		sotto = "Le notizie su giocatori, club e mercato, per giornata" if not notizie.is_empty() else "Qui compaiono crescite, rientri, traguardi e mercato."
	elif posta.any(func(a: Dictionary) -> bool: return Posta.al_open(sv, a)):
		sotto = "Le decisioni restano qui finché non rispondi"
	elif n_posta > 0:
		sotto = "%d %s" % [n_posta, "avvisi da leggere" if n_posta > 1 else "avviso da leggere"]
	else:
		sotto = "Niente da sistemare"
	if _scheda in ["posta", "notizie"]:
		var s: Label = TemaPixel.etichetta(sotto, 18, TemaPixel.MUTE)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		testi.add_child(s)
	if _scheda == "posta":
		var tutto: Button = TemaPixel.pulsante("Segna tutto come letto (%d)" % n_posta if n_posta > 0 else "Tutto letto", "sec")
		tutto.name = "segna_letto"
		tutto.autowrap_mode = TextServer.AUTOWRAP_OFF   # in tedesco la scritta supera i 30 caratteri: se andasse a capo, nella riga si ridurrebbe a una colonna di lettere
		tutto.disabled = n_posta == 0
		tutto.add_theme_font_size_override("font_size", 17)
		tutto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tutto.pressed.connect(_segna_tutto)
		riga.add_child(tutto)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.add_theme_font_size_override("font_size", 22)
	chiudi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chiudi.pressed.connect(chiudi_posta)
	riga.add_child(chiudi)


func _schede(n_posta: int, n_notizie: int) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	_colonna.add_child(riga)
	for x in [["posta", "Posta", n_posta], ["notizie", "Notizie", n_notizie]]:
		var b: Button = TemaPixel.pulsante("", "acceso" if _scheda == x[0] else "sec")
		b.name = "scheda_" + str(x[0])
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.text = tr(x[1]) + ("  %d" % x[2] if x[2] > 0 and _scheda != x[0] else "")   # sulla scheda scelta il numero non si vede
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size.y = 36
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_scheda = x[0]
			_scorri = null
			_mostra())
		riga.add_child(b)


## Le decisioni da prendere, gli avvisi di adesso e, chiuso, l'archivio.
func _posta(sv: StatoCarriera, posta: Array) -> void:
	var aperte: Array = posta.filter(func(a: Dictionary) -> bool: return Posta.al_open(sv, a))
	var adesso: Array = posta.filter(func(a: Dictionary) -> bool: return not Posta.al_open(sv, a) and (not Js.vero(a.get("seen")) or Posta.al_now(sv, a)))
	var vecchie: Array = posta.filter(func(a: Dictionary) -> bool: return not Posta.al_open(sv, a) and Js.vero(a.get("seen")) and not Posta.al_now(sv, a))
	if aperte.is_empty() and adesso.is_empty() and vecchie.is_empty():
		_corpo.add_child(_nota("Nessun avviso: le notizie stanno nella scheda accanto."))
		return
	for x in [["Da decidere", aperte], ["Avvisi", adesso]]:
		if (x[1] as Array).is_empty():
			continue
		_corpo.add_child(_gruppo_titolo(x[0], (x[1] as Array).size()))
		for g in Posta.al_groups(x[1]):
			_corpo.add_child(_riga(sv, g))
	if not vecchie.is_empty():
		var arch: Button = TemaPixel.pulsante("", "sec")
		arch.name = "archivio"
		arch.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		arch.text = "%s %s  %d" % ["▾" if _archivio else "▸", tr("Archivio"), vecchie.size()]
		arch.add_theme_font_size_override("font_size", 15)
		arch.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		arch.pressed.connect(func() -> void:
			_archivio = not _archivio
			_mostra())
		_corpo.add_child(arch)
		if _archivio:
			for g in Posta.al_groups(vecchie.slice(0, 30)):
				_corpo.add_child(_riga(sv, g))


func _settimana(sv: StatoCarriera, lista: Array) -> void:
	var decisioni: Array = []
	var notizie: Array = []
	var vecchie: Array = []
	for a: Dictionary in lista:
		if Posta.al_open(sv, a):
			decisioni.append(a)
		elif Posta.al_now(sv, a) or not Js.vero(a.get("seen")) or _in_settimana.has(a["id"]):
			notizie.append(a)
			_in_settimana[a["id"]] = true
		else:
			vecchie.append(a)
	if not decisioni.is_empty():
		_corpo.add_child(_gruppo_titolo("Decisioni da prendere", decisioni.size()))
		for a in decisioni:
			_corpo.add_child(_riga(sv, [a], true))
	var mercato_nelle_notizie: bool = notizie.any(func(a: Dictionary) -> bool: return a["k"] == "mkt")
	var da_fare: Array = _attivita.filter(func(r: Array) -> bool:
		return r[2] not in ["alerts", "news"] and (r[2] != "market" or not mercato_nelle_notizie))
	if not da_fare.is_empty():
		_corpo.add_child(_gruppo_titolo("Da fare", -1))
		var griglia: GridContainer = GridContainer.new()
		griglia.columns = 1 if da_fare.size() == 1 or get_viewport_rect().size.x < 560 else 2
		griglia.add_theme_constant_override("h_separation", 8)
		griglia.add_theme_constant_override("v_separation", 7)
		_corpo.add_child(griglia)
		for r in da_fare:
			griglia.add_child(_carta_attivita(r))
	_corpo.add_child(_gruppo_titolo("Avvisi", -1))
	if notizie.is_empty():
		_corpo.add_child(_nota("Nessun avviso."))
	else:
		_notizie(sv, notizie, true)
		for a in notizie:
			a["seen"] = 1
		CarrieraApp.salva()
	if not vecchie.is_empty():
		var b: Button = _piccolo("Nascondi l’archivio" if _archivio else "Mostra l’archivio", "sec")
		b.name = "archivio_settimana"
		b.pressed.connect(func() -> void:
			_archivio = not _archivio
			_mostra())
		_corpo.add_child(b)
		if _archivio:
			_notizie(sv, vecchie, true)


func _carta_attivita(r: Array) -> Control:
	var dove: String = r[2]
	var voce: Array = ATTIVITA[dove]
	var interno: VBoxContainer = VBoxContainer.new()
	interno.alignment = BoxContainer.ALIGNMENT_CENTER
	interno.add_theme_constant_override("separation", 5)
	var carta: SchedaScelta = SchedaScelta.new(interno, "", Vector2(10, 7), 64.0)
	carta.name = "attivita_" + dove
	var colore: Color = Color("#ff8186") if r[0] == "bad" else Color(voce[1])
	var targa: PanelContainer = PanelContainer.new()
	targa.add_theme_stylebox_override("panel", TemaPixel.riquadro(colore, TemaPixel.BORDO, 2, Vector2(9, 3)))
	targa.custom_minimum_size = Vector2(74, 25)
	targa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titolo: Label = TemaPixel.etichetta(voce[0], 17, TemaPixel.ACCENT_INK)
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titolo.autowrap_mode = TextServer.AUTOWRAP_OFF
	titolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	targa.add_child(titolo)
	interno.add_child(targa)
	carta.riga(str(r[1]), 17)
	carta.pressed.connect(_vai_attivita.bind(dove))
	return carta


func _notizie(sv: StatoCarriera, notizie: Array, formato_esteso: bool = false) -> void:
	var giorni: Array = []
	var per_chiave: Dictionary = {}
	for a in (notizie if formato_esteso else notizie.slice(0, 40)):
		var k: String = "%d|%d" % [int(a["s"]), int(a["r"])]
		if not per_chiave.has(k):
			per_chiave[k] = {"s": int(a["s"]), "r": int(a["r"]), "l": []}
			giorni.append(per_chiave[k])
		(per_chiave[k]["l"] as Array).append(a)
	if giorni.is_empty():
		_corpo.add_child(_nota("Ancora nessuna notizia."))
		return
	for d in giorni:
		var t: String = "Giornata %d" % d["r"] if d["s"] == sv.season else "Stagione %d · Giornata %d" % [d["s"], d["r"]]
		_corpo.add_child(_gruppo_titolo(t, -1, true))
		for g in Posta.al_groups(d["l"]):
			_corpo.add_child(_riga(sv, g, formato_esteso))


## Gli avvisi salvano la frase italiana. Ogni obiettivo va tradotto prima di ricomporre l’elenco.
static func _testo_obiettivi(testo: String) -> String:
	const INIZIO: String = "Obiettivi personali di questa stagione: "
	const FINE: String = ". Se li raggiungono sono più motivati; se restano delusi più volte, chiederanno di andare via."
	if Traduttore.lingua == "it" or not testo.begins_with(INIZIO) or not testo.ends_with(FINE):
		return testo
	var obiettivi: PackedStringArray = testo.trim_prefix(INIZIO).trim_suffix(FINE).split("; ")
	for i in obiettivi.size():
		var parti: PackedStringArray = obiettivi[i].rsplit(" vuole ", true, 1)
		if parti.size() == 2:
			obiettivi[i] = Traduttore.tr_testo("%s vuole %s") % [parti[0], Traduttore.tr_testo(parti[1])]
	return Traduttore.tr_testo(INIZIO + "%s" + FINE) % "; ".join(obiettivi)


func _nota(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 16, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## L'intestazione di un gruppo (PWA: .alg), con il numero in un riquadrino. `sotto`: la giornata dentro un gruppo, in azzurro e
## piu' vicina alle sue righe; i gruppi veri (Decisioni, Da fare, Avvisi) si staccano di piu' da quello che hanno sopra
## (solo app: prima «Avvisi» e «Giornata 1» erano due titoli uguali attaccati).
func _gruppo_titolo(testo: String, quanti: int, sotto: bool = false) -> Control:
	var m: MarginContainer = MarginContainer.new()
	var primo: bool = _corpo.get_child_count() == 0
	m.add_theme_constant_override("margin_top", 6 if primo or sotto or RegolePwa.solo_pwa else 14)
	m.add_theme_constant_override("margin_bottom", 4)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	m.add_child(r)
	var t: Label = TemaPixel.etichetta(testo, 11, TemaPixel.INTESTAZIONE if sotto and not RegolePwa.solo_pwa else TemaPixel.ACCENT, true)
	t.uppercase = true
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_child(t)
	if quanti >= 0:
		var q: PanelContainer = PanelContainer.new()
		q.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#1d293c"), Color.BLACK, 2, Vector2(6, 1)))
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var numero: Label = TemaPixel.etichetta(str(quanti), 11, Color.WHITE, true)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.add_child(numero)
		r.add_child(q)
	return m


## PWA: alLine(g). Etichetta, titolo corto (al tocco il testo intero) e il pulsante che serve.
func _riga(sv: StatoCarriera, g: Array, formato_esteso: bool = false) -> Control:
	var a: Dictionary = g[0]
	var nuovo: bool = g.any(func(x: Dictionary) -> bool: return not Js.vero(x.get("seen")))
	var aperto: bool = _aperti.has(int(a["id"]))
	var fondo: PanelContainer = PanelContainer.new()
	fondo.name = "avviso_%d" % int(a["id"])
	var stile: StyleBoxFlat = StyleBoxFlat.new()
	stile.bg_color = Color(1.0, 210 / 255.0, 63 / 255.0, 0.07) if nuovo else Color(0, 0, 0, 0)
	stile.border_color = Color(0, 0, 0, 0.45)
	stile.border_width_top = 2
	stile.content_margin_top = 6
	stile.content_margin_bottom = 6
	fondo.add_theme_stylebox_override("panel", stile)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	fondo.add_child(riga)
	var tipo: Array = AL_KIND.get(a["k"], ["Avviso", "#c2cbe6"])
	var targa: PanelContainer = PanelContainer.new()
	targa.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(str(tipo[1])), Color.BLACK, 2, Vector2(4, 2)))
	targa.custom_minimum_size.x = 86
	targa.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var nome: Label = TemaPixel.etichetta(tipo[0], 16, Color("#1f2b3f"))
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	targa.add_child(nome)
	riga.add_child(targa)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 4)
	riga.add_child(col)
	var dati_lite: Variant = a.get("data")
	if dati_lite is Dictionary and dati_lite.has("faseLite"):
		var fase: String = FinestreEventi.fase_lite(dati_lite["faseLite"], int(dati_lite["numero"]))
		col.add_child(RapportoGiocatore.riga(fase, TemaPixel.ACCENT, 18))
		if dati_lite.has("motivo"):
			col.add_child(RapportoGiocatore.riga(dati_lite["coppia"]))
			col.add_child(FinestreEventi.riepilogo_lite(dati_lite))
			return fondo
	var titolo: String = str(a["txt"]) if formato_esteso and g.size() == 1 else Posta.al_group_title(sv, g)
	var colpi: Array = _colpi(a)
	var altro: bool = g.size() > 1 or titolo != str(a.get("txt", "")).strip_edges() or not colpi.is_empty()
	if formato_esteso and not altro:
		var testo: Label = TemaPixel.etichetta(_testo_obiettivi(titolo), 19, TemaPixel.INK)
		testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(testo)
	else:
		if altro:
			riga.remove_child(targa)
			var corto: String = Posta.al_short(a, true) if g.size() == 1 else ""
			if corto.ends_with(" comincia a pensare al ritiro"):
				titolo = corto.trim_suffix(" comincia a pensare al ritiro") + " · " + Traduttore.tr_testo("Possibile ritiro")
			if a.get("act") == "trade" and corto.ends_with(" propone uno scambio"):
				titolo = corto.trim_suffix(" propone uno scambio") + " · " + Traduttore.tr_testo("Proposta di scambio")
		col.add_child(_titolo_riga(g, _testo_obiettivi(titolo), nuovo, targa if altro else null, aperto))
	if aperto:
		for x in g:
			if not formato_esteso or g.size() > 1:
				var t: Label = TemaPixel.etichetta(_testo_obiettivi(str(x["txt"])), 18, TemaPixel.INK)
				t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				col.add_child(t)
			for c in _colpi(x):
				var l: Label = TemaPixel.etichetta("· " + str(c), 16, Color("#e5ecf4"))
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				col.add_child(l)
	if Js.vero(a.get("res")):
		var res: Label = TemaPixel.etichetta(str(a["res"]), 17, TemaPixel.ACCENT)
		res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(res)
	var azioni: Array = _azioni(sv, a) if g.size() == 1 else []
	if azioni.is_empty() and (_scheda == "posta" or (_scheda == "settimana" and a["k"] == "mkt")) and Posta.AL_GO.has(a["k"]):
		var dove: String = Posta.AL_GO[a["k"]]
		var vai: Button = _piccolo(AL_GO_TXT[dove], "sec")
		vai.pressed.connect(_vai.bind(g, dove))
		azioni = [vai]
	if not azioni.is_empty():
		var sotto: bool = altro or _stretto or azioni.size() >= 3
		var pulsanti: Container = HFlowContainer.new() if sotto else HBoxContainer.new()
		pulsanti.add_theme_constant_override("h_separation" if sotto else "separation", 8)
		for b in azioni:
			pulsanti.add_child(b)
		pulsanti.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		(col if sotto else riga).add_child(pulsanti)
	return fondo


func _titolo_riga(g: Array, titolo: String, nuovo: bool, targa: PanelContainer, aperto: bool) -> Control:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 9)
	var b: SchedaScelta = SchedaScelta.new(r, "", Vector2(9, 4), 42 if targa != null else 28)
	b.name = "titolo"
	b.pressed.connect(_apri.bind(g))
	if targa != null:
		targa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(targa)
	else:
		b.flat = true
	if nuovo:
		var punto: ColorRect = ColorRect.new()
		punto.color = TemaPixel.ACCENT
		punto.custom_minimum_size = Vector2(8, 8)
		punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(punto)
	var testo: Label = b.riga(titolo, 19)
	testo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if targa != null:
		var freccia: Label = TemaPixel.etichetta("▲" if aperto else "▼", 19, TemaPixel.ACCENT)
		freccia.name = "freccia"
		freccia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		freccia.custom_minimum_size = Vector2(32, 29)
		freccia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		freccia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		freccia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		freccia.add_theme_stylebox_override("normal", TemaPixel.riquadro(Color("#20334d"), TemaPixel.BORDO, 2))
		r.add_child(freccia)
	return b


func _colpi(a: Dictionary) -> Array:
	var dati: Variant = a.get("data")
	if a.get("k") == "mkt" and dati is Dictionary and dati.get("mv") is Array:
		return dati["mv"]
	return []


func _piccolo(testo: String, tipo: String) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.add_theme_font_size_override("font_size", 18)
	return b


## PWA: alActs(a), crossLgButtons(a). I pulsanti di una decisione ancora aperta.
func _azioni(sv: StatoCarriera, a: Dictionary) -> Array:
	if not Posta.al_open(sv, a):
		return []
	var i: int = RosaLinee.by_full(sv, str(a["full"])) if Js.vero(a.get("full")) else -1
	var voci: Array = []
	match str(a["act"]):
		"job":
			var j: Variant = sv.d.get("job")
			if j is Dictionary:
				voci = [["Accetta: vai a %s" % j["club"], "go", "yes"], ["Resta qui", "sec", "no"]]
		"trade":
			if sv.d.get("trade") is Dictionary:
				voci = [["Accetta lo scambio", "go", "yes"], ["Rifiuta", "sec", "no"]]
		"stay":
			voci = [["Proponi un’altra stagione (%d crediti)" % VitaGiocatori.stay_cost(sv.squad[i]), "sec", "stay"], ["Lascia che si ritiri", "sec", "declina_ritiro"]]
		"offer":
			voci = [["Accetta (+%d)" % int(sv.d["offer"]["price"]), "go", "yes"], ["Rifiuta", "sec", "no"]]
		"unhappy":
			voci = [["Prometti spazio in campo", "sec", "prom"], ["Cedi (+%d)" % Economia.sell_value(sv, sv.squad[i]), "sec", "sell"], ["Non intervenire", "sec", "declina_malumore"]]
		"rinnovo":
			var r: Dictionary = Contratti.richiesta(sv, sv.squad[i])
			if bool(r["ok"]):
				voci = [["Rinnova · %d %s · +%d%%" % [int(r["anni"]), "stagioni" if int(r["anni"]) > 1 else "stagione", int(Js.arrotonda(float(r["aumento"]) * 100.0))], "go", "rinnova"], ["Più avanti", "sec", "declina_rinnovo"]]
			else:
				voci = [["Più avanti", "sec", "declina_rinnovo"]]
		"lite":
			var id: String = Litigi.intervento(sv)   # una sola proposta, solo nei litigi seri e gravissimi
			if id != "":
				var c: int = Litigi.costo(sv, id)
				voci.append([str(Litigi.INTERVENTI[id]["n"]) + (" · %d" % c if c > 0 else ""), "sec", "lite_" + id])
	var out: Array = []
	for v in voci:
		var b: Button = _piccolo(v[0], v[1])
		b.name = "risposta_" + str(v[2])
		if str(v[2]).begins_with("lite_"):
			b.disabled = Litigi.perche_no(sv, str(v[2]).trim_prefix("lite_")) != ""
		b.pressed.connect(_rispondi.bind(a, v[2]))
		out.append(b)
	return out


## PWA: il gestore dei pulsanti degli avvisi con una decisione.
func _rispondi(a: Dictionary, d: String) -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	var ctx: ContestoCarriera = CarrieraApp.ctx
	a["seen"] = 1   # chi risponde l'ha letto
	if a.get("act") == "rinnovo":   # solo app: la richiesta di rinnovo di un giocatore contento (Contratti.richieste_spontanee)
		var q: int = RosaLinee.by_full(sv, str(a["full"]))
		if q < 0:
			return
		if d == "rinnova":
			a["res"] = Contratti.rinnova(sv, sv.squad[q])
		else:
			a["res"] = "Ne riparlerete più avanti: il contratto non è ancora in scadenza."
		a["done"] = 1
	elif a.get("act") == "lite":   # solo app: l'intervento nel litigio; l'avviso resta aperto finche' il litigio dura
		a["res"] = Litigi.intervieni(sv, d.trim_prefix("lite_"))
	elif a.get("act") == "job" or a.get("act") == "trade":
		var r: Dictionary = LegaIncrociata.answer(sv, ctx, str(a["act"]), d == "yes")
		a["res"] = r["msg"]
		a["done"] = 1
		if r["sv"] != sv:   # cambio di lega: la carriera continua con il club nuovo
			CarrieraApp.sostituisci(r["sv"])
			Navigazione.apri("res://app/schermate/carriera_home.tscn")
			return
	else:
		var i: int = RosaLinee.by_full(sv, str(a["full"])) if Js.vero(a.get("full")) else -1
		if i < 0:
			return
		if d == "declina_ritiro" or d == "declina_malumore":
			a["res"] = "Il ritiro resta confermato." if d == "declina_ritiro" else "Hai scelto di non intervenire."
			a["done"] = 1
		elif d == "stay":
			var res: Dictionary = VitaGiocatori.ret_persuade(sv, ctx, sv.squad[i])
			a["res"] = res["txt"]
			if not res.get("again", false):
				a["done"] = 1
		elif d == "yes" or d == "no":
			a["res"] = VitaGiocatori.offer_answer(sv, ctx, d == "yes")
			a["done"] = 1
		else:
			a["res"] = VitaGiocatori.unhappy_answer(sv, sv.squad[i], d == "sell")
			a["done"] = 1
	CarrieraApp.salva()
	_mostra()


## Toccare il titolo apre il testo intero e segna il messaggio come letto.
func _apri(g: Array) -> void:
	var id: int = int(g[0]["id"])
	if _aperti.has(id):
		_aperti.erase(id)
	else:
		_aperti[id] = true
	for a in g:
		a["seen"] = 1
	CarrieraApp.salva()
	_mostra()


func _segna_tutto() -> void:
	for a in CarrieraApp.sv.d.get("alerts", []):
		if Posta.al_posta(a):
			a["seen"] = 1
	CarrieraApp.salva()
	_mostra()


func _vai(g: Array, dove: String) -> void:
	for a in g:
		a["seen"] = 1
	CarrieraApp.salva()
	Navigazione.apri(SCENE_GO[dove])


## PWA: closeAlerts.
func chiudi_posta() -> void:
	CarrieraApp.salva()
	chiusa.emit()


## Il corpo scorre solo se il riquadro non sta nello schermo.
func _limita() -> void:
	if _scorri == null or not is_instance_valid(_scorri) or not is_instance_valid(_corpo):
		return
	var altro: float = 0.0
	for c in _colonna.get_children():
		if c != _scorri:
			altro += (c as Control).get_combined_minimum_size().y + 6.0
	var libero: float = get_viewport_rect().size.y - Layout.margine("top") - Layout.margine("bottom") - 44.0 - altro
	_scorri.custom_minimum_size.y = clampf(_corpo.get_combined_minimum_size().y, 0.0, maxf(60.0, libero))
	update_minimum_size()
