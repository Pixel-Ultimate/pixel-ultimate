class_name SchermataImpostazioni
extends GuscioSchermata
## Le impostazioni (PWA: schermata «settings», 02-menu-impostazioni.html, syncToggles): schede piatte (Partita, Comandi, Schermo e audio, Generali) con i riquadri e gli interruttori.
## Aperte dal menu della carriera hanno in testa anche la scheda «Carriera» (OpzioniCarriera: difficolta', durata, salvataggi), che prima era una voce a parte.
## La Diagnostica (misure sul telefono) non e' piu' una scheda: si apre toccando 7 volte la versione in fondo alla scheda «Generali».

## Sotto questa larghezza le cinque misure dei pulsanti di gioco vanno su due righe.
const LARGHEZZA_CINQUE_SCELTE: float = 760.0
const SCHEDE: Array = [["game", "Partita"], ["ctl", "Comandi"], ["scr", "Schermo e audio"], ["gen", "Generali"]]
const CARRIERA: Array = ["car", "Carriera"]
## Caricata per percorso: chi apre le Impostazioni dal titolo non compila salvataggi e condivisione.
const OPZIONI_CARRIERA: String = "res://app/schermate/opzioni_carriera.gd"
## Quante volte toccare la versione per aprire la Diagnostica.
const TOCCHI_DIAGNOSTICA: int = 7
const DIFESA: Array = ["Manuale", "Saltata"]
## PWA: DEF_TXT.
const DIFESA_TXT: Array = ["guidi un difensore: handblock e tuffi a ogni occasione", "il possesso avversario si risolve in un istante"]

## Dove porta «Indietro»: chi apre le impostazioni da un'altra schermata lo scrive qui.
static var ritorno: String = "res://app/main.tscn"
## La scheda aperta (resta finche' il gioco e' aperto).
static var scheda: String = "game"
## Aperte dal menu della carriera: c'e' la scheda «Carriera». Chi le apre da li' lo scrive qui; uscendo torna falso.
static var dalla_carriera: bool = false
## Nelle prove: 1 = tastiera o controller collegati, 0 = solo tocco, -1 = si chiede al dispositivo.
static var prova_fisici: int = -1

var _imp: Node
var _col: VBoxContainer
var _opzioni: RefCounted = null   # OpzioniCarriera, tenuta fra un ridisegno e l'altro (ricorda l'esito di esporta e importa)
var _tocchi: int = 0


func _ready() -> void:
	_imp = get_node_or_null("/root/Impostazioni")
	senza_fascia = true
	costruisci("Impostazioni", ritorno)
	al_indietro = func() -> void: esci_verso(ritorno)
	if not _con_carriera() and scheda == CARRIERA[0]:
		scheda = "game"
	_mostra()


## Esce dalle Impostazioni verso `dove` e rimette le scelte di chi le ha aperte come all'inizio.
func esci_verso(dove: String) -> void:
	azzera()
	Navigazione.apri(dove)


## Le scelte di chi apre le Impostazioni tornano quelle del titolo.
static func azzera() -> void:
	ritorno = "res://app/main.tscn"
	scheda = "game"
	dalla_carriera = false


## Rifa' la scheda aperta (dopo una scelta).
func ridisegna() -> void:
	_mostra()


func _con_carriera() -> bool:
	return dalla_carriera and CarrieraApp.attiva()


func _schede() -> Array:
	return ([CARRIERA] if _con_carriera() else []) + SCHEDE


func _mostra() -> void:
	svuota()
	if _imp == null:
		corpo.add_child(TemaPixel.etichetta("Le impostazioni non sono disponibili in questa esecuzione.", 20, TemaPixel.BAD_TESTO))
		return
	var linguette: GridContainer = GridContainer.new()
	linguette.columns = _schede().size()
	linguette.add_theme_constant_override("h_separation", 6)
	for s in _schede():
		var b: Button = TemaPixel.pulsante(s[1], "acceso" if scheda == s[0] else "sec")
		b.name = "scheda_" + str(s[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 18)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var quale: String = s[0]
		b.pressed.connect(func() -> void:
			scheda = quale
			_mostra())
		linguette.add_child(b)
	corpo.add_child(linguette)
	var scorri: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi le schede si scorrono
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.size_flags_vertical = Control.SIZE_EXPAND_FILL   # i riquadri arrivano in fondo allo schermo invece di restare schiacciati in alto
	scorri.add_child(_col)
	var blocchi: HBoxContainer = HBoxContainer.new()
	blocchi.add_theme_constant_override("separation", 10)
	blocchi.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(blocchi)
	match scheda:
		"car":
			if _opzioni == null:
				_opzioni = (load(OPZIONI_CARRIERA) as GDScript).new(self)
			_opzioni.call("costruisci", blocchi)
		"game":
			_partita(blocchi)
		"ctl":
			_comandi(blocchi)
		"scr":
			var schermo: VBoxContainer = blocco(blocchi, "Schermo", 1.25)
			_prestazioni(schermo)
			_grandezza(schermo)
			_colonna(schermo)
			var audio: VBoxContainer = blocco(blocchi, "Audio", 1.0)
			_interruttore(audio, "musica", "Musica", "Musica di sottofondo", "Spento")
			_interruttore(audio, "effetti", "Effetti sonori", "Suoni di gioco e pubblico", "Spento")
			_interruttore(audio, "movimento_ridotto", "Riduci movimento", "Animazioni ridotte", "Come sul dispositivo")
			_interruttore(audio, "scosse", "Scosse dello schermo", "Disattivate con movimento ridotto", "Spento")
			_interruttore(audio, "vibrazione", "Vibrazione", "Se disponibile", "Spento")
		"gen":
			_generale(blocchi)


## Un riquadro con il titolino oro (PWA: .scard, .sgh).
func blocco(dove: Container, titolo: String, quota: float) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, Color("#192a41"), 2, Vector2(12, 10)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = quota
	dove.add_child(p)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var t: Label = TemaPixel.etichetta(titolo, 10, TemaPixel.ACCENT, true)
	t.uppercase = true
	col.add_child(t)
	var filo: ColorRect = ColorRect.new()
	filo.color = Color("#4a6383")
	filo.custom_minimum_size = Vector2(0, 2)
	col.add_child(filo)
	return col


func nota(dove: Container, testo: String) -> void:
	var n: Label = TemaPixel.etichetta(testo, 16, TemaPixel.MUTE)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dove.add_child(n)


## Solo cio' che cambia come si gioca una partita: la difesa e l'esperienza in campo. Lingua e suggerimenti valgono per tutto il gioco e stanno in «Generali».
func _partita(dove: Container) -> void:
	var difesa: VBoxContainer = blocco(dove, "Difesa", 1.0)
	var quale: int = int(_imp.ottieni("difesa")) - 1
	nota(difesa, "%s: %s" % [Traduttore.tr_testo(DIFESA[quale]), Traduttore.tr_testo(DIFESA_TXT[quale])])
	_scelte(difesa, "difesa", DIFESA, 1, Callable(), 1)
	var esperienza: VBoxContainer = blocco(dove, "Esperienza di gioco", 1.25)
	_interruttore(esperienza, "meteo", "Meteo", "Vento, pioggia e neve a ogni partita", "Sempre sereno e calmo")
	_interruttore(esperienza, "stacchi", "Salti, tuffi e replay", "Primo piano con tocco a tempo sui salti e sui tuffi, replay delle mete spettacolari", "Spento: salti e tuffi si risolvono da soli")


## Lingua, aiuti e privacy: valgono per tutto il gioco. In fondo la versione, che apre la Diagnostica dopo TOCCHI_DIAGNOSTICA tocchi.
func _generale(blocchi: HBoxContainer) -> void:
	var lingua: VBoxContainer = blocco(blocchi, "Lingua e aiuti", 1.25)
	_lingua(lingua)
	_interruttore(lingua, "suggerimenti", "Suggerimenti", "Fumetti alla prima visita e consigli nelle prime partite", "Spenti: riaccendendoli si rivedono tutti")
	var privacy: VBoxContainer = blocco(blocchi, "Privacy", 1.0)
	_interruttore(privacy, "statistiche", "Statistiche facoltative", "Conteggi giornalieri con ID tecnico separato", "Spente: nessun conteggio inviato. Le sfide online usano comunque la rete")
	var regole := TemaPixel.pulsante("Privacy e regole", "sec")
	regole.name = "privacy_regole"
	regole.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/informativa.tscn"))
	privacy.add_child(regole)
	var crediti := TemaPixel.pulsante("Autori e licenze", "sec")
	crediti.name = "crediti_licenze"
	crediti.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/crediti.tscn"))
	privacy.add_child(crediti)
	var profilo: Dictionary = UtApp.online.profilo_per_premi()
	if not profilo.is_empty():
		var elimina := TemaPixel.pulsante("Elimina profilo online", "pericolo")
		elimina.name = "elimina_online"
		elimina.pressed.connect(_elimina_online.bind(str(profilo["id"])))
		privacy.add_child(elimina)
	var versione: Label = TemaPixel.etichetta("Versione " + Build.descrizione(), 14, TemaPixel.MUTE)   # come nel titolo
	versione.name = "versione"
	versione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	versione.mouse_filter = Control.MOUSE_FILTER_STOP
	versione.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_tocca_versione())
	privacy.add_child(versione)
	if not _con_carriera():
		if _opzioni == null:
			_opzioni = (load(OPZIONI_CARRIERA) as GDScript).new(self)
		_opzioni.call("accesso", privacy)


## Le misure sul telefono servono a chi sviluppa, non a chi gioca: la Diagnostica resta raggiungibile, ma nascosta.
func _tocca_versione() -> void:
	_tocchi += 1
	if _tocchi >= TOCCHI_DIAGNOSTICA:
		_tocchi = 0
		esci_verso("res://app/schermate/diagnostica.tscn")


## PWA: la scheda «Comandi» (sDs, sBsz, sGoPos, sSumP e la colonna «Tastiera e controller»: sSpd, sSlow, sTest, sPrev).
func _comandi(blocchi: HBoxContainer) -> void:
	var dove: VBoxContainer = VBoxContainer.new()
	dove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dove.add_theme_constant_override("separation", 10)
	blocchi.add_child(dove)
	var lancio: VBoxContainer = blocco(dove, "Lancio con il dito", 1.0)
	lancio.add_child(TemaPixel.etichetta("Sensibilità del trascinamento", 18, TemaPixel.INTESTAZIONE))
	nota(lancio, "Aumentala per lanciare lontano con un gesto più corto.")
	_scelte(lancio, "sensibilita", ["Molto bassa", "Bassa", "Media", "Alta"])
	var pulsanti: VBoxContainer = blocco(dove, "Pulsanti di gioco", 1.25)
	pulsanti.add_child(TemaPixel.etichetta("Dimensione", 18, TemaPixel.INTESTAZIONE))
	nota(pulsanti, "Handblock, tuffo e scatto: compaiono in difesa e sui lanci lunghi")
	# cinque scelte in fila non entrano negli schermi stretti (667 punti, es. iPhone SE): lì vanno su due righe
	var per_riga: int = 5 if get_viewport_rect().size.x >= LARGHEZZA_CINQUE_SCELTE else 3
	_scelte(pulsanti, "pulsanti", ["Molto piccoli", "Piccoli", "Medi", "Grandi", "Molto grandi"], per_riga)
	var prova: HBoxContainer = HBoxContainer.new()
	prova.add_theme_constant_override("separation", 12)
	pulsanti.add_child(prova)
	var tb: float = PulsanteGioco.lato(get_viewport_rect().size.y, int(_imp.ottieni("pulsanti")))
	for v in [["Handblock", PulsanteGioco.MANO, PulsanteGioco.ROSSO], ["Tuffo", PulsanteGioco.TUFFO, PulsanteGioco.ROSSO], ["Scatto", PulsanteGioco.FULMINE, PulsanteGioco.SCURO]]:
		var b: PulsanteGioco = PulsanteGioco.new(v[0], v[1], v[2])
		b.custom_minimum_size = Vector2(tb, tb)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prova.add_child(b)
	var sposta: VBoxContainer = VBoxContainer.new()
	sposta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prova.add_child(sposta)
	var vai: Button = TemaPixel.pulsante("Sposta i pulsanti", "sec")
	vai.name = "sposta_pulsanti"
	vai.pressed.connect(func() -> void:
		var editor: EditorPulsanti = EditorPulsanti.new(_imp)
		editor.name = "editor_pulsanti"
		editor.chiuso.connect(_mostra)
		add_child(editor))
	sposta.add_child(vai)
	nota(sposta, "Posizione predefinita" if (_imp.ottieni("posizioni") as Dictionary).is_empty() else "Posizione personalizzata")
	if comandi_fisici():
		# negli schermi stretti due colonne non entrano (in tedesco soprattutto): il riquadro va sotto gli altri
		_tastiera(blocco(blocchi if get_viewport_rect().size.x >= LARGHEZZA_CINQUE_SCELTE else dove, "Tastiera e controller", 1.0))


## C'e' un controller o una tastiera vera? Su telefono e tablet si chiede al sistema; sul computer la tastiera c'e' sempre.
static func comandi_fisici() -> bool:
	if prova_fisici >= 0:
		return prova_fisici == 1
	return not Input.get_connected_joypads().is_empty() or DisplayServer.has_hardware_keyboard()


func _tastiera(dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.etichetta("Velocità di carica", 18, TemaPixel.INTESTAZIONE))
	nota(dove, "Regola la velocità all’inizio della carica.")
	_scelte(dove, "carica_velocita", ["Molto lento", "Lento", "Veloce", "Molto veloce"], 2)
	dove.add_child(TemaPixel.etichetta("Rallentamento", 18, TemaPixel.INTESTAZIONE))
	nota(dove, "Regola quanto rallenta sulle distanze lunghe.")
	_scelte(dove, "carica_rallentamento", ["Minimo", "Basso", "Alto", "Massimo"], 2)
	var prova: ProvaCarica = ProvaCarica.new(_imp)
	prova.name = "prova_carica"
	dove.add_child(prova)
	var premi: Label = TemaPixel.etichetta("Tieni premuto", 16, TemaPixel.MUTE)
	premi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dove.add_child(premi)
	nota(dove, anteprima_carica(int(_imp.ottieni("carica_velocita")), int(_imp.ottieni("carica_rallentamento"))))



## PWA: sPrev. In quanto tempo si caricano 20, 30, 40 e 55 metri.
static func anteprima_carica(ci: int, cs: int) -> String:
	var tempi: Array = [20.0, 30.0, 40.0, 55.0].map(func(d: float) -> String:
		var t: float = GestiPartita.tempo_carica(d, ci, cs)
		return Traduttore.tr_testo("oltre 9 s") if t < 0.0 else ("%.1f" % t).replace(".", ",") + " s")
	return "20 m in %s · 30 m in %s · 40 m in %s · 55 m in %s" % tempi


## Pulsanti affiancati per un'impostazione a numeri (0, 1, 2).
func _scelte(dove: Container, chiave: String, voci: Array, per_riga: int = 4, dopo: Callable = Callable(), base: int = 0) -> void:
	var r: GridContainer = GridContainer.new()
	r.columns = mini(per_riga, voci.size())
	r.add_theme_constant_override("h_separation", 4)
	r.add_theme_constant_override("v_separation", 4)
	for i in voci.size():
		var valore: int = i + base
		var b: Button = TemaPixel.pulsante(voci[i], "acceso" if int(_imp.ottieni(chiave)) == valore else "sec")
		b.name = "%s_%d" % [chiave, valore]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			_imp.imposta(chiave, valore)
			_mostra()
			if dopo.is_valid():
				dopo.call_deferred())
		r.add_child(b)
	dove.add_child(r)


## PWA: sUz. Cambiando, la schermata si rifa' alla nuova misura.
func _prestazioni(dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.etichetta("Fluidità in partita", 18, TemaPixel.INTESTAZIONE))
	_scelte(dove, "frequenza", ["30 FPS", "60 FPS", "Auto"], 3)
	nota(dove, "Auto arriva fino a 120 FPS se lo schermo e il sistema lo permettono. Il dettaglio resta quello scelto.")
	dove.add_child(TemaPixel.etichetta("Dettaglio di pioggia e neve", 18, TemaPixel.INTESTAZIONE))
	_scelte(dove, "dettaglio_meteo", ["Basso", "Normale", "Alto"], 3)


func _grandezza(dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.etichetta("Dimensione dell’interfaccia", 18, TemaPixel.INTESTAZIONE))
	var spazio: Vector2 = get_viewport_rect().size * get_tree().root.content_scale_factor
	var indice: int = clampi(int(_imp.ottieni("interfaccia")), 0, 3)
	var effettivo: float = ServizioImpostazioni.ingrandimento(indice, spazio)
	nota(dove, "Su questo schermo i livelli più grandi arrivano fino al massimo che ci sta." if effettivo < ServizioImpostazioni.INGRANDIMENTI[indice] else "Ingrandisci o riduci menu, pannelli e testi.")
	_scelte(dove, "interfaccia", ["Più piccola", "Automatica", "Più grande", "Molto più grande"], 2, func() -> void:
		if get_tree().current_scene == self:
			get_tree().reload_current_scene())


## PWA: sRl. Da che lato sta la colonna della carriera.
func _colonna(dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.etichetta("Colonna della carriera", 18, TemaPixel.INTESTAZIONE))
	nota(dove, "Scegli il lato del menu. In automatico si adatta al ritaglio dello schermo.")
	_scelte(dove, "colonna", ["Automatica", "A destra", "A sinistra"])


## PWA: lgSeg(). Ogni tasto ha la bandiera della lingua dietro e il nome su una targhetta; i nomi sono sempre nella loro lingua.
func _lingua(dove: VBoxContainer) -> void:
	dove.add_child(TemaPixel.etichetta("Lingua", 18, TemaPixel.INTESTAZIONE))
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	dove.add_child(r)
	var bandiere: Dictionary = {"it": "IT", "en": "UK", "fr": "FR", "de": "DE", "es": "ES"}
	for l in Traduttore.LINGUE:
		var codice: String = l[0]
		var qui: bool = codice == str(_imp.ottieni("lingua"))
		var b: Button = Button.new()
		b.name = "lingua_%s" % codice
		b.text = l[1]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_override("font", TemaPixel.font(TemaPixel.FONT_TESTO))
		b.add_theme_font_size_override("font_size", 17)
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, TemaPixel.ACCENT if qui else Color.WHITE)
		b.add_theme_color_override("font_outline_color", Color("#141e2e"))
		b.add_theme_constant_override("outline_size", 10)
		for stato in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color(0, 0, 0, 0), TemaPixel.ACCENT if qui else TemaPixel.BORDO, 3 if qui else 2))
		var fondo: Control = Control.new()   # la bandiera sta dietro la scritta
		fondo.show_behind_parent = true
		fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paese: String = bandiere.get(codice, "IT")
		fondo.draw.connect(func() -> void: Bandiere.disegna(fondo, Rect2(Vector2(2, 2), fondo.size - Vector2(4, 4)), paese))
		b.add_child(fondo)
		b.pressed.connect(func() -> void:
			_imp.imposta("lingua", codice)
			_imp.imposta("lingua_chiedi", false)
			ServizioLingua.applica(codice)
			_mostra())
		r.add_child(b)


## PWA: sw(id, v, txt).
func _interruttore(dove: VBoxContainer, chiave: String, titolo: String, testo_acceso: String, testo_spento: String) -> void:
	var s: Interruttore = Interruttore.new(titolo, testo_acceso, testo_spento)
	s.name = "interruttore_" + chiave
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL   # con lo spazio avanzato le righe si allargano in parti uguali
	s.imposta(bool(_imp.ottieni(chiave)))
	s.pressed.connect(func() -> void:
		if chiave == "statistiche":
			StatisticheAnonime.istanza.imposta(not bool(_imp.ottieni(chiave)))   # spegnendo si cancella anche quello che non e' ancora partito
		else:
			_imp.imposta(chiave, not bool(_imp.ottieni(chiave)))
			if chiave == "suggerimenti" and bool(_imp.ottieni(chiave)):
				PrimiPassi.azzera()
				if CarrieraApp.attiva() and CarrieraApp.sv.d.get("tips") is Dictionary:   # PWA: SV.tips={}: i fumetti si rivedono
					CarrieraApp.sv.d["tips"] = {}
					CarrieraApp.salva()
		s.imposta(bool(_imp.ottieni(chiave))))
	dove.add_child(s)


func _elimina_online(id: String) -> void:
	conferma("Elimina profilo online", "Rimuoverai profilo, rose online, classifiche e premi dal server per entrambe le modalità. Carriera e collezioni locali restano sul dispositivo.", "Continua", false, func() -> void:
		conferma("Conferma eliminazione", "La richiesta è definitiva. Perderai l’accesso a questo profilo online. Vuoi procedere?", "Elimina", true, func() -> void:
			_invia_eliminazione(id)))


func _invia_eliminazione(id: String) -> void:
	finestra("Elimina profilo online", "Invio in corso…")
	var esito: String = await UtApp.online.richiedi_cancellazione(id)
	if not is_inside_tree():
		return
	chiudi_finestra()
	_mostra()
	var testo: String = "Richiesta non confermata. Controlla la connessione e riprova."
	if esito == "richiesta":
		testo = "Richiesta ricevuta. Il profilo è scollegato e la cancellazione dal server si completa entro 30 giorni."
	elif esito == "locale":
		testo = "Richiesta ricevuta. I dati di accesso rimasti sul dispositivo si tolgono disinstallando il gioco."
	var col := finestra("Elimina profilo online", testo)
	var chiudi := TemaPixel.pulsante("Chiudi", "go")
	chiudi.pressed.connect(chiudi_finestra)
	col.add_child(chiudi)
