class_name SchermataTorneo
extends GuscioSchermata
## Il torneo personalizzato (PWA: schermata «tourn», renderTourn in 40-modalita/03-torneo.js): si crea (filtri per trovare la tua squadra, quante squadre, da dove arrivano le
## avversarie, difficolta' e durata) e poi si gioca turno per turno sul tabellone; «Simula» gioca la partita al posto tuo.

const DIFFICOLTA: Array = ["Facile", "Medio", "Difficile", "Estrema"]
## [valore, testo, riga sotto] dei tasti di scelta.
const SQUADRE: Array = [[4, "4 squadre", "dalle semifinali"], [8, "8 squadre", "dai quarti"], [16, "16 squadre", "dagli ottavi"]]
const AVVERSARIE: Array = [["lg", "Campionato", "il suo"], ["grp", "Serie", "la sua"], ["all", "Tutti", "i campionati"]]
const DURATE: Array = [[7, "7 punti", "Arcade"], [11, "11 punti", "Competitiva"], [15, "15 punti", "Lunga"]]
const INTRO: String = "Crea un torneo a eliminazione diretta con le squadre vere: scegli la tua (di qualsiasi campionato), quante partecipano e da dove arrivano le avversarie: le squadre femminili giocano solo tra loro. Le tue partite le giochi (o le simuli), le altre vengono simulate. Il torneo resta salvato finché non ne crei un altro."

## PWA: TN_SET. Le scelte restano finche' il gioco e' aperto.
static var scelte: Dictionary = {"team": "", "size": 8, "pool": "lg", "d": 0, "len": 7}

var _filtri: Dictionary = {"div": "", "lg": "", "grp": "", "cerca": ""}
var _tendine: Dictionary = {}   # i filtri della finestra «Cambia squadra»
var _nota: Label
var _vai: Button
var _forza_scelta: Label = null   # la forza sulla scheda della tua squadra
var _elenco: VBoxContainer = null   # l'elenco della finestra «Cambia squadra»
var _righe: Array = []   # [nome, etichetta della forza] per ogni riga dell'elenco
var _costruzione: CostruzioneProgressiva = null
var _senza_forza: Array[int] = []   # le righe che aspettano la forza (-1 la scheda della squadra), prese dal fondo: si calcola un poco a fotogramma


func _ready() -> void:
	costruisci("Torneo")
	_carica()


func _carica() -> void:
	if Torneo.errore_salvataggio != OK:
		_dopo_scrittura()
	elif Torneo.carica() != OK:
		errore_archivio(_carica, true, func() -> void: Navigazione.apri("res://app/main.tscn"))
	else:
		_mostra()


func _dopo_scrittura() -> void:
	if Torneo.errore_salvataggio != OK:
		errore_archivio(salva_e_continua.bind(Torneo.salva, _mostra))
	else:
		_mostra()


## La forza di ogni club costa qualche millisecondo: si scrive nell'elenco della finestra «Cambia squadra» (e sulla scheda della squadra) poco alla volta, senza fermare il telefono.
func _prepara_forze() -> int:
	if _senza_forza.is_empty():
		return LavoriInterfaccia.Esito.FINITO
	var i: int = _senza_forza.back()
	var n: String = str(scelte["team"]) if i < 0 else str(_righe[i][0])
	if not SchermataPartitaVeloce.prepara_forza(n):
		return LavoriInterfaccia.Esito.ATTESA
	_senza_forza.pop_back()
	var l: Variant = _forza_scelta if i < 0 else _righe[i][1]
	if is_instance_valid(l):   # la riga puo' essere gia' sparita (finestra chiusa, schermata rifatta)
		(l as Label).text = ("Forza %d" if i < 0 else "%d") % SchermataPartitaVeloce.forza(n)
	return LavoriInterfaccia.Esito.AVANZATO


func _exit_tree() -> void:
	Navigazione.lavori.annulla(get_instance_id())

## PWA: femNow (tourn): il torneo di una squadra femminile.
func _dichiara_genere() -> void:
	var T: Dictionary = Torneo.attuale
	ContestoTesti.dichiara(self, Mondo.club_donne(str(scelte["team"] if T.is_empty() else T["team"])))


func _mostra() -> void:
	_senza_forza.clear()
	Navigazione.lavori.annulla(get_instance_id())
	if Torneo.attuale.is_empty() and (str(scelte["team"]) == "" or not Torneo.club().has(scelte["team"])):
		scelte["team"] = CarrieraApp.sv.team if CarrieraApp.attiva() and Torneo.club().has(CarrieraApp.sv.team) else "Grem"
	_dichiara_genere()
	for c in corpo.get_children():
		corpo.remove_child(c)
		c.queue_free()
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	if Torneo.attuale.is_empty():
		_creazione(col)
	else:
		_tabellone(col)


func _nota_in(dove: Container, testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dove.add_child(l)
	return l


# ---------------------------------------------------------------- creazione

## La creazione come in un gioco: a sinistra la tua squadra (stemma grande, «Cambia squadra»), a destra le scelte a tasti grandi (quante squadre, da dove
## arrivano le avversarie, difficolta' a colori, durata), in fondo «Crea il torneo». La spiegazione lunga e' dietro «Come funziona»; cerca e filtri sono
## nella finestra «Cambia squadra».
func _creazione(col: VBoxContainer) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	col.add_child(riga)
	riga.add_child(_scheda_squadra())
	var destra: VBoxContainer = VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.add_theme_constant_override("separation", 7)
	riga.add_child(destra)
	var difficolta: Array = range(4).map(func(i: int) -> Array: return [i, DIFFICOLTA[i], "", SceltaATasti.COLORI_DIFFICOLTA[i]])
	for v in [["size", "Squadre", SQUADRE], ["pool", "Avversarie", AVVERSARIE], ["d", "Difficoltà", difficolta], ["len", "Durata", DURATE]]:
		var chiave: String = v[0]
		var s: SceltaATasti = SceltaATasti.new("scelta_" + chiave, v[1], v[2], scelte[chiave])
		s.scelta.connect(func(valore: Variant) -> void:
			scelte[chiave] = valore
			_aggiorna_nota())
		destra.add_child(s)
	var basso: HBoxContainer = HBoxContainer.new()
	basso.add_theme_constant_override("separation", 10)
	col.add_child(basso)
	_nota = TemaPixel.etichetta("", 16, TemaPixel.MUTE)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nota.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	basso.add_child(_nota)
	_vai = TemaPixel.pulsante("Crea il torneo", "go")
	_vai.name = "crea"
	_vai.custom_minimum_size = Vector2(200, 46)
	_vai.pressed.connect(func() -> void:
		Torneo.crea(Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF), scelte["team"], scelte["size"], scelte["pool"], scelte["d"], scelte["len"])
		_dopo_scrittura())
	basso.add_child(_vai)
	VisteTorneo.info(col, INTRO)
	_aggiorna_nota()


## La tua squadra in grande: stemma, nome, campionato e serie, forza; «Cambia squadra» apre la ricerca.
func _scheda_squadra() -> Control:
	var n: String = str(scelte["team"])
	var p: PanelContainer = PanelContainer.new()
	p.name = "la_tua_squadra"
	p.custom_minimum_size.x = 230
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.ACCENT, 3, Vector2(12, 10)))
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var titolo: Label = TemaPixel.etichetta("La tua squadra", 10, TemaPixel.ACCENT)
	titolo.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_NUMERI))
	titolo.uppercase = true
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titolo)
	var stemma: StemmaClub = StemmaClub.new(n, 72)
	stemma.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(stemma)
	var nome: Label = TemaPixel.etichetta(n, 24, TemaPixel.INK)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nome)
	var dove: Label = TemaPixel.etichetta("%s · %s" % [SchermataPartitaVeloce.linguetta(SchermataPartitaVeloce.lega_di(n)), Torneo.serie_di(n)], 15, TemaPixel.MUTE)
	dove.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dove.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dove)
	_forza_scelta = TemaPixel.etichetta("Forza …", 18, TemaPixel.ACCENT, true)
	_forza_scelta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_forza_scelta)
	_senza_forza.append(-1)   # -1: la forza della scheda (si scrive appena pronta)
	Navigazione.lavori.accoda(get_instance_id(), _prepara_forze)
	var cambia: Button = TemaPixel.pulsante("Cambia squadra", "sec")
	cambia.name = "cambia_squadra"
	cambia.add_theme_font_size_override("font_size", 18)
	cambia.pressed.connect(_scegli_squadra)
	v.add_child(cambia)
	return p


## La finestra per cambiare squadra: cerca, filtri (divisione, campionato, serie) e l'elenco a gruppi, con lo stemma e la forza di ogni club.
func _scegli_squadra() -> void:
	var col: VBoxContainer = finestra("Scegli la tua squadra", "", minf(660.0, get_viewport_rect().size.x - 40.0))
	var cerca: LineEdit = LineEdit.new()
	cerca.name = "cerca"
	cerca.placeholder_text = "Cerca squadra"
	cerca.text = str(_filtri["cerca"])
	cerca.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
	cerca.add_theme_font_size_override("font_size", 18)
	cerca.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.CHIP, Color.BLACK, 3, Vector2(8, 4)))
	cerca.custom_minimum_size.y = 36
	cerca.text_changed.connect(func(t: String) -> void:
		_filtri["cerca"] = t
		_filtra())
	col.add_child(cerca)
	var g: GridContainer = GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	col.add_child(g)
	_tendine = {}
	var leghe: Array = [["", "Tutti"]]
	for lk in SchermataPartitaVeloce.LEGHE_ORDINE:
		leghe.append([lk, _nome_lega(lk)])
	for v in [["div", "Divisione", [["", "Tutte"], ["m", "Open e Men"], ["w", "Women"]], _filtri["div"]], ["lg", "Campionato", leghe, _filtri["lg"]], ["grp", "Serie o livello", [["", "Tutte"]], ""]]:
		var t: Tendina = Tendina.new()
		t.name = "tendina_" + str(v[0])
		t.riempi(v[2], v[3])
		_tendine[v[0]] = t
		var chiave: String = v[0]
		t.scelta.connect(func(valore: Variant) -> void:
			_filtri[chiave] = valore
			_filtra())
		_campo(g, v[1], t)
	_elenco = VBoxContainer.new()
	_elenco.name = "elenco_squadre"
	_elenco.add_theme_constant_override("separation", 4)
	col.add_child(_elenco)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chiudi.pressed.connect(chiudi_finestra)
	col.add_child(chiudi)
	if _costruzione == null:
		_costruzione = CostruzioneProgressiva.new()
		add_child(_costruzione)
	_filtra()


func _campo(dove: GridContainer, titolo: String, controllo: Control) -> void:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	v.add_child(TemaPixel.etichetta(titolo, 16, TemaPixel.ACCENT))
	controllo.custom_minimum_size.y = 36
	v.add_child(controllo)
	dove.add_child(v)


## PWA: LEAGUES[].name.
static func _nome_lega(lk: String) -> String:
	match lk:
		"IT":
			return "Campionato italiano"
		"US":
			return "USA Men’s Club"
		"UW":
			return str(Campionato.SERIES_NAME["UW"])
		_:
			return str(FormatiLeghe.def(lk)["name"])


## PWA: tnFilterTeams(). Le categorie e le squadre che restano con i filtri scelti: l'elenco si rifa' a pezzi (poche righe per fotogramma).
func _filtra() -> void:
	if not is_instance_valid(_elenco):
		return
	var categorie: Array = []
	for n in Torneo.catalogo(_filtri["div"], _filtri["lg"]):
		if not categorie.has(Torneo.serie_di(n)):
			categorie.append(Torneo.serie_di(n))
	if not categorie.has(_filtri["grp"]):
		_filtri["grp"] = ""
	(_tendine["grp"] as Tendina).riempi([["", "Tutte"]] + categorie.map(func(c: String) -> Array: return [c, c]), _filtri["grp"])
	var nomi: Array = Torneo.catalogo(_filtri["div"], _filtri["lg"], _filtri["grp"], _filtri["cerca"])
	for c in _elenco.get_children():
		_elenco.remove_child(c)
		c.queue_free()
	_righe.clear()
	var scheda_in_attesa: bool = _senza_forza.has(-1)   # la forza della scheda della tua squadra resta da scrivere
	_senza_forza.clear()
	if scheda_in_attesa:
		_senza_forza.append(-1)
	if nomi.is_empty():
		_elenco.add_child(TemaPixel.etichetta("Nessuna squadra trovata.", 17, TemaPixel.MUTE))
	var voci: Array = []   # [null, titolo del gruppo] o [nome, ""]
	var ultimo: String = ""
	for n in nomi:
		var titolo: String = "%s · %s" % [SchermataPartitaVeloce.linguetta(SchermataPartitaVeloce.lega_di(n)), Torneo.serie_di(n)]
		if titolo != ultimo:
			voci.append([null, titolo])
			ultimo = titolo
		voci.append([n, ""])
	_costruzione.avvia(voci.size(), func(k: int) -> bool:
		_riga_squadra(voci[k])
		return true, 12)


func _riga_squadra(voce: Array) -> void:
	if not is_instance_valid(_elenco) or _elenco.is_queued_for_deletion():   # la finestra e' stata chiusa: l'elenco non serve piu'
		_costruzione.avvia(0, Callable())
		return
	if voce[0] == null:
		var t: Label = TemaPixel.etichetta(str(voce[1]), 15, TemaPixel.INTESTAZIONE)
		_elenco.add_child(t)
		return
	var n: String = voce[0]
	var b: Button = TemaPixel.pulsante("", "acceso" if n == scelte["team"] else "sec")
	b.custom_minimum_size.y = 34
	var h: HBoxContainer = HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -10
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(StemmaClub.new(n, 22))
	var inchiostro: Color = TemaPixel.ACCENT_INK if n == scelte["team"] else TemaPixel.INK
	var l: Label = TemaPixel.etichetta(n, 18, inchiostro)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	var f: Label = TemaPixel.etichetta("…", 16, inchiostro, true)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(f)
	b.pressed.connect(func() -> void:
		scelte["team"] = n
		chiudi_finestra()
		_mostra())
	_elenco.add_child(b)
	_righe.append([n, f])
	_senza_forza.insert(0, _righe.size() - 1)   # le prime righe prima: si prendono dal fondo
	Navigazione.lavori.accoda(get_instance_id(), _prepara_forze)


## PWA: tnPoolPreview(). Da dove arrivano le avversarie, in numeri.
func _aggiorna_nota() -> void:
	var resto: int = int(scelte["size"]) - 1
	var parti: PackedStringArray = PackedStringArray()
	for g in Torneo.gruppi(scelte["team"], scelte["pool"]):
		var n: int = mini(resto, (g[0] as Array).size())
		if n > 0:
			parti.append("%d %s" % [n, g[1]])
		resto -= n
	_nota.text = "Avversarie: " + " · ".join(parti)


# ---------------------------------------------------------------- tabellone

func _tabellone(col: VBoxContainer) -> void:
	var T: Dictionary = Torneo.attuale
	if T["st"] == "play":
		var opp: String = Torneo.avversario()
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var gioca: SchedaScelta = _grande("gioca", "Gioca: %s" % Torneo.nome_turno((Torneo.turno_corrente() as Array).size()), "Contro %s · forza %d (tu %d)" % [opp, SchermataPartitaVeloce.forza(opp), SchermataPartitaVeloce.forza(T["team"])], true)
		gioca.pressed.connect(func() -> void:
			Navigazione.apri(Navigazione.PARTITA, func() -> void:
				PartitaApp.torneo_attivo = true
				PartitaApp.veloce = {}
				PartitaApp.allenamento_cfg = {}
				PartitaApp.misura = false
				PartitaApp.livello_stadio = -1))
		r.add_child(gioca)
		var sim: SchedaScelta = _grande("simula", "Simula", "partita", false)
		sim.size_flags_stretch_ratio = 0.35
		var esegui: Callable = func() -> void:
			if Navigazione.sta_aprendo(Navigazione.PARTITA):
				return
			StatisticheAnonime.istanza.conta("torneo", true)
			var x: Dictionary = Torneo.simula_la_tua(Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF))
			Torneo.messaggio = "%s %d – %d %s. %s" % [T["team"], x["su"], x["so"], x["contro"], x["messaggio"]]
			_dopo_scrittura()
		sim.pressed.connect(func() -> void:
			conferma("Simulare la partita?", "Se perdi, il torneo finisce qui.", "Simula", true, esegui))
		r.add_child(sim)
		col.add_child(r)
		_nota_in(col, "Trascina il difensore e tocca Anticipo con un altro dito. Serve una direzione e devi attendere il recupero. Marcatura cambia la tattica.")
	else:
		col.add_child(_finale(T))
	if Torneo.messaggio != "":
		var m: Label = _nota_in(col, Torneo.messaggio)
		m.add_theme_color_override("font_color", TemaPixel.ACCENT)
	var scorri: ScrollContainer = ScrollContainer.new()   # il tabellone scorre di lato (in alto e in basso scorre la pagina)
	scorri.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scorri)
	scorri.add_child(_disegna_tabellone(T))
	var basso: HBoxContainer = HBoxContainer.new()
	basso.add_theme_constant_override("separation", 12)
	var nuovo: Button = TemaPixel.pulsante("Nuovo torneo", "sec")
	nuovo.name = "nuovo"
	nuovo.pressed.connect(_chiedi_nuovo)
	basso.add_child(nuovo)
	var info: Label = TemaPixel.etichetta("Difficoltà: %s · si vince a %d punti" % [DIFFICOLTA[clampi(int(T["d"]), 0, 3)], int(T["len"])], 16, TemaPixel.MUTE)
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	basso.add_child(info)
	col.add_child(basso)


## I due grandi pulsanti sopra il tabellone (.hbtn): titolo e riga sotto.
func _grande(nome: String, titolo: String, sotto: String, dorato: bool) -> SchedaScelta:
	var b: SchedaScelta = SchedaScelta.new(null, "", Vector2(14, 5), 56.0)
	b.name = nome
	if dorato:
		TemaPixel.stile_pulsante(b, "go")
	var inchiostro: Color = TemaPixel.ACCENT_INK if dorato else TemaPixel.INK
	b.riga(titolo, 22, inchiostro)
	b.riga(sotto, 15, inchiostro if dorato else TemaPixel.MUTE)
	return b


## Misure del tabellone: ogni partita e' un riquadro di misura fissa, cosi' posizioni e linee si calcolano una volta, senza aspettare l'impaginazione.
const RIQ: Vector2 = Vector2(196, 50)
const PASSO_Y: float = 58.0   # distanza tra due partite del primo turno
const PASSO_X: float = 232.0  # distanza tra due turni
const TESTA: float = 24.0     # lo spazio del nome del turno


## Il tabellone visivo: tutti i turni, anche quelli da giocare (riquadri vuoti), con le linee che portano ogni vincente al turno dopo e, in fondo,
## la coppa con la vincitrice. Il cammino della tua squadra e' in oro. Il disegno delle linee si fa una volta: il tabellone non cambia finche' resta aperto.
func _disegna_tabellone(T: Dictionary) -> Control:
	var mio: String = str(T["team"])
	var primo: Array = T["rounds"][0]
	var turni: int = 1
	while (1 << turni) < primo.size():
		turni += 1
	var tela: Control = Control.new()
	tela.name = "tabellone"
	var altezza: float = TESTA + float(primo.size() / 2) * PASSO_Y
	tela.custom_minimum_size = Vector2(float(turni) * PASSO_X + 170.0, altezza)
	var linee: Array = []   # [da, a, oro]
	for r in turni:
		var squadre: int = primo.size() >> r
		var t: Array = T["rounds"][r] if r < (T["rounds"] as Array).size() else []
		var res: Variant = T["res"][r] if r < (T["res"] as Array).size() else null
		var nome: Label = TemaPixel.titolo(Torneo.nome_turno(squadre), 9)
		nome.position = Vector2(float(r) * PASSO_X, 0)
		tela.add_child(nome)
		for i in squadre / 2:
			var a: String = str(t[i * 2]) if not t.is_empty() else ""
			var b: String = str(t[i * 2 + 1]) if not t.is_empty() else ""
			var p: Control = _partita(a, b, res[i] if res != null else null, mio)
			p.position = Vector2(float(r) * PASSO_X, _centro_y(r, i) - RIQ.y / 2.0)
			p.size = RIQ
			tela.add_child(p)
			var avanti: Array = T["rounds"][r + 1] if r + 1 < (T["rounds"] as Array).size() else []
			var oro: bool = (a == mio or b == mio) and (avanti.has(mio) or (r == turni - 1 and T["st"] == "won"))
			var da: Vector2 = Vector2(float(r) * PASSO_X + RIQ.x, _centro_y(r, i))
			var a_y: float = _centro_y(r + 1, i / 2) if r < turni - 1 else _centro_y(r, 0)
			linee.append([da, Vector2(float(r + 1) * PASSO_X, a_y), oro])
	tela.add_child(_coppa(T, Vector2(float(turni) * PASSO_X, _centro_y(turni - 1, 0))))
	tela.draw.connect(func() -> void:
		for l in linee:
			var c: Color = TemaPixel.ACCENT if l[2] else TemaPixel.LINE
			var meta: float = ((l[0] as Vector2).x + (l[1] as Vector2).x) / 2.0
			tela.draw_polyline(PackedVector2Array([l[0], Vector2(meta, (l[0] as Vector2).y), Vector2(meta, (l[1] as Vector2).y), l[1]]), c, 3.0 if l[2] else 2.0))
	return tela


## Il centro, in altezza, della partita `i` del turno `r` (ogni turno sta a meta' tra le due partite da cui arriva).
func _centro_y(r: int, i: int) -> float:
	return TESTA + PASSO_Y * (float(1 << r) * float(i) + float((1 << r) - 1) / 2.0) + PASSO_Y / 2.0


## In fondo al tabellone: la coppa e la vincitrice (un punto di domanda finche' non c'e').
func _coppa(T: Dictionary, centro_sinistra: Vector2) -> Control:
	var p: PanelContainer = PanelContainer.new()
	p.name = "vincitrice"
	var vinta: bool = str(T["champ"]) != ""
	var mia: bool = str(T["champ"]) == str(T["team"])
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.ACCENT if mia else TemaPixel.PANEL, TemaPixel.ACCENT if vinta else TemaPixel.LINE, 3, Vector2(8, 4)))
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	var inchiostro: Color = TemaPixel.ACCENT_INK if mia else (TemaPixel.ACCENT if vinta else TemaPixel.MUTE)
	h.add_child(IconaSezione.new("coppa", 26.0, inchiostro))
	if vinta:
		h.add_child(StemmaClub.new(str(T["champ"]), 18))
	var l: Label = TemaPixel.etichetta(str(T["champ"]) if vinta else "?", 17, inchiostro)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	p.position = centro_sinistra - Vector2(0, 22)
	p.size = Vector2(150, 44)
	return p


## Il riquadro del torneo finito: la coppa se hai vinto, altrimenti chi ti ha eliminato e chi ha vinto.
func _finale(T: Dictionary) -> Control:
	var vinto: bool = T["st"] == "won"
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.GOOD if vinto else TemaPixel.BAD, 3, Vector2(12, 6)))
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(IconaSezione.new("coppa", 34.0, TemaPixel.ACCENT if vinto else TemaPixel.MUTE))
	var l: Label = TemaPixel.etichetta(("Hai vinto il torneo con %s!" % T["team"]) if vinto else ("Eliminati. Vince %s." % T["champ"]), 24, TemaPixel.GOOD if vinto else TemaPixel.BAD)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return p


## Una partita del tabellone: le due squadre con stemma e punti. La tua in oro; la partita che devi giocare ha il bordo d'oro; un turno ancora da giocare e' vuoto.
func _partita(a: String, b: String, r: Variant, mio: String) -> Control:
	var p: PanelContainer = PanelContainer.new()
	var corrente: bool = (a == mio or b == mio) and r == null and Torneo.attuale["st"] == "play"
	var vuota: bool = a == ""
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.CHIP if corrente else (TemaPixel.PANEL.darkened(0.15) if vuota else TemaPixel.PANEL), TemaPixel.ACCENT if corrente else (TemaPixel.PANEL if vuota else TemaPixel.LINE), 3 if corrente else 2, Vector2(8, 3)))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	for k in 2:
		var n: String = [a, b][k]
		var vinto: bool = r != null and int(r[k]) > int(r[1 - k])
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var l: Label = TemaPixel.etichetta(n if n != "" else "—", 16, TemaPixel.ACCENT if n == mio else (TemaPixel.INK if vinto or r == null else TemaPixel.MUTE))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if n != "":
			h.add_child(StemmaClub.new(n, 15))
		h.add_child(l)
		h.add_child(TemaPixel.etichetta("" if r == null else str(int(r[k])), 16, TemaPixel.INK if vinto else TemaPixel.MUTE, false))
		v.add_child(h)
	return p


## Un nuovo torneo cancella quello in corso: passa da una conferma nella schermata (mai dialoghi di sistema).
func _chiedi_nuovo() -> void:
	var in_corso: bool = Torneo.attuale["st"] == "play"
	conferma("Creare un nuovo torneo?", ("Perderai il turno in corso (%s) e i risultati del torneo." % Torneo.nome_turno((Torneo.turno_corrente() as Array).size())) if in_corso else "Il tabellone attuale sarà sostituito.", "Nuovo torneo", in_corso, func() -> void:
		salva_e_continua(Torneo.nuovo, func() -> void:
			Torneo.messaggio = ""
			_mostra()))
