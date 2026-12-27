extends Node
## Tiene solo PackedScene. L'albero, i controlli e lo stato delle schermate restano sul thread principale.

const SCHERMATE: String = "res://app/schermate/"
const VELOCE: String = SCHERMATE + "partita_veloce.tscn"
const PREPARAZIONE_CLUB: Array[String] = ["carriera_slot", "carriera_squadra", "carriera_allenatore", "torneo", "ut_modalita", "ut_pacchetto"]
const PARTITA: String = "res://app/partita/partita.tscn"
const LIMITE_CACHE: int = 5
const ATTESA_VISIBILE_US: int = 100000
const ATTESA_PRECARICA_US: int = 350000
const PREVISIONI: Dictionary = {
	"main": ["partita_veloce", "carriera_slot", "torneo", "ut_modalita"],
	"carriera_allenatore": ["carriera_squadra", "carriera_home"],
	"carriera_squadra": ["carriera_home"],
	"carriera_campionato": ["carriera_home", "carriera_rosa"],
	"carriera_allenamento": ["carriera_home", "carriera_rosa"],
	"carriera_club": ["carriera_home", "carriera_mercato"],
	"ut_squadra": ["ut_equipaggiamento", "ut_negozio"],
	"ut_negozio": ["ut_pacchetto", "ut_squadra"],
	"carriera_slot": ["carriera_home", "carriera_squadra"],
	"carriera_home": ["carriera_rosa", "carriera_mercato", "carriera_campionato"],
	"carriera_rosa": ["carriera_home", "carriera_mercato"],
	"carriera_mercato": ["carriera_home", "carriera_rosa"],
	"guida": ["tutorial"],
	"ut_modalita": ["ut_pacchetto", "ut_computer", "ut_real"],
	"ut_computer": ["ut_pacchetto", "ut_negozio", "ut_squadra"],
	"ut_real": ["ut_pacchetto", "ut_squadra"],
}
## GDScript compila ogni script la prima volta che serve, sotto un blocco unico per tutto il processo. Dopo il primo disegno,
## quando il caricatore è libero, gli script si compilano in sottofondo uno alla volta, dal livello più basso dell'architettura
## al più alto: le dipendenze sono quasi sempre già pronte e ogni passo occupa il blocco per poco tempo.
## I precaricamenti previsti per la schermata hanno sempre la precedenza: la prossima schermata probabile è pronta al tocco come
## senza compilazione anticipata. Nel tempo libero che resta si compilano prima i livelli di base (LIVELLI_BASE), poi interfaccia e app.
## Il dominio non fa da punto di partenza: si compila con gli script di servizi, interfaccia e app che lo usano, come
## nel gioco senza compilazione anticipata. Entrare nel suo ciclo di dipendenze da uno script del dominio (per esempio
## cruscotto.gd) fa terminare Godot 4.7.2 con «double free» all'uscita dopo aver aperto una carriera (docs/AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md).
const LIVELLI: PackedStringArray = ["nucleo", "dati", "motore", "servizi", "grafica", "interfaccia", "app"]
const LIVELLI_BASE: int = 5

signal fallita(percorso: String)
## Tempi dell'ultimo cambio, misurati dal clic. Le attese di caricamento e disegno includono la cadenza dei fotogrammi.
var ultimi_tempi: Dictionary = {}
var profila: bool = false
var _registrazione: RegistrazionePrestazioni
var _risorsa_pronta_us: int = 0

var _cache: Dictionary[String, PackedScene] = {}
var _ordine: Array[String] = []
var _in_corso: Array[String] = []
var _previsti: Array[String] = []
var _richiesta: String = ""
var _cambio: String = ""
var _origine: Node
var _prima: Callable
var _inizio: int
var _inizio_risorse: int
var _in_pausa: bool = false
var _memoria_ridotta: bool = false
var _precarica_da: int
var _generazione: int = 0
var _livello: CanvasLayer
var _testo: Label
var _bottone: Button

## Spenta senza schermo: le prove headless la accendono quando la verificano.
var compila_in_anticipo: bool = DisplayServer.get_name() != "headless"
var _da_compilare_base: Array[String] = []
var _da_compilare: Array[String] = []
var _compilazione_preparata: bool = false
var _compilazione: String = ""

var lavori: LavoriInterfaccia = LavoriInterfaccia.new()
var _precocita: Thread
var _revisione_precocita: int


func avvia_precocita() -> void:
	if _precocita != null or Precocita.usa_preparata():
		return
	# La copia è privata. Nel lavoro non si accede a Dati, ai nodi o al renderer.
	var italia: Dictionary = Dati.italia().duplicate(true)
	var nomi: Array = Dati.generazione()["nomi"].duplicate()
	var filo: Thread = Thread.new()
	_revisione_precocita = Precocita.revisione
	if filo.start(Precocita.calcola.bind(italia, nomi)) == OK:
		_precocita = filo
		set_process(true)


func _exit_tree() -> void:
	if _registrazione != null:
		RenderingServer.frame_post_draw.disconnect(_registra_fotogramma)
		_registrazione.sospendi()
	# Al termine raccogli anche le richieste che non avranno un altro _process.
	if not _compilazione.is_empty():
		ResourceLoader.load_threaded_get(_compilazione)
		_compilazione = ""
	for percorso in _in_corso:
		ResourceLoader.load_threaded_get(percorso)
	_in_corso.clear()
	_cache.clear()
	_ordine.clear()
	if _precocita != null:
		_precocita.wait_to_finish()
		_precocita = null
	CarrieraApp.chiudi()
	UtApp.chiudi()
	TestiManuale.chiudi()
	FiguraSerie.chiudi()
	TemaPixel.chiudi()
	Ritratti.chiudi()
	Pittore.chiudi()
	ArchivioCarriera.chiudi()


## Il tasto Indietro di Android (o il gesto dal bordo): senza questo Godot chiuderebbe il gioco da qualsiasi schermata. Ogni schermata dice se ha un passo
## indietro (`indietro_android`); in partita la pausa la apre la partita stessa (partita.gd); le schermate senza risposta tornano al titolo.
func _indietro_android() -> void:
	if get_tree().root.get_node_or_null("velo_attesa") != null:
		return
	var scena: Node = get_tree().current_scene
	if scena == null or scena.scene_file_path == PARTITA or not _richiesta.is_empty():
		return
	if scena.has_method("indietro_android") and scena.call("indietro_android"):
		return
	if scena.scene_file_path != "res://app/main.tscn":
		apri("res://app/main.tscn")   # una schermata che non sa dove tornare porta al titolo (anche la Guida, che ha un «Chiudi» suo)


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_WM_GO_BACK_REQUEST:
		_indietro_android()
	elif cosa == NOTIFICATION_APPLICATION_PAUSED:
		_in_pausa = true
		if _registrazione != null:
			_registrazione.sospendi()
	elif cosa == NOTIFICATION_APPLICATION_RESUMED or (cosa == NOTIFICATION_APPLICATION_FOCUS_IN and _in_pausa):
		# iOS non manda RESUMED se l'app ha gia' ripreso il fuoco: vale anche il ritorno del fuoco, altrimenti i precaricamenti resterebbero spenti
		_in_pausa = false
		_precarica_da = Time.get_ticks_usec() + ATTESA_PRECARICA_US
		set_process(true)
	elif cosa == NOTIFICATION_OS_MEMORY_WARNING:
		# Scarta solo risorse ricreabili. La scena viva e la richiesta
		# esplicita restano valide, anche durante il cambio di schermata.
		_memoria_ridotta = true
		_previsti.clear()
		_da_compilare.clear()
		_da_compilare_base.clear()
		for percorso in _ordine.duplicate():
			if percorso != _richiesta:
				_ordine.erase(percorso)
				_cache.erase(percorso)


func registra_sessione() -> bool:
	return _registrazione != null


func _registra_fotogramma() -> void:
	_registrazione.fotogramma(get_tree().current_scene)


func precocita_in_corso() -> bool:
	return _precocita != null


## Le liste che scorrono mostrano l'indizio in fondo (IndizioScorrimento): Scorrimento, nei servizi, avvisa; il disegno e' dell'interfaccia. Dopo: l'autoload
## Scorrimento viene caricato dopo questo.
func _collega_indizi() -> void:
	var s: Node = get_node_or_null("/root/Scorrimento")
	if s != null and not s.is_connected("lista_nuova", IndizioScorrimento.aggiungi):
		s.connect("lista_nuova", IndizioScorrimento.aggiungi)


func _ready() -> void:
	_collega_indizi.call_deferred()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if OS.is_debug_build() and DisplayServer.get_name() != "headless" and (
			args.has("--profila-sessione") or bool(ProjectSettings.get_setting("diagnostica/profila_sessione", false))):
		_registrazione = RegistrazionePrestazioni.new()
		if _registrazione.apri():
			RenderingServer.frame_post_draw.connect(_registra_fotogramma)
			lavori.passo_lento.connect(_registra_passo_lento)
		else:
			_registrazione = null
	profila = OS.is_debug_build() and (args.has("--profila-prestazioni") or _registrazione != null)
	lavori.profila = profila
	if profila:
		get_tree().node_added.connect(_misura_ingresso)
	add_child(lavori)
	get_tree().node_added.connect(_nodo_aggiunto)
	get_tree().scene_changed.connect(_scena_cambiata)
	set_process(false)
	_osserva_avvio.call_deferred()


## Il clic dei menu: ogni pulsante che entra nell'albero suona «ui» quando si preme (i menu prima erano muti). Un controllo per nodo, nessuna
## ricerca nell'albero. In partita no: li' il suono lo decidono i gesti e il motore (una volta sola, senza doppioni).
func _nodo_aggiunto(nodo: Node) -> void:
	if nodo is BaseButton and not (nodo as BaseButton).pressed.is_connected(_clic):
		(nodo as BaseButton).pressed.connect(_clic)


func _clic() -> void:
	var scena: Node = get_tree().current_scene
	if scena != null and scena.scene_file_path == PARTITA:
		return
	Audio.sfx("ui")


func _osserva_avvio() -> void:
	if _richiesta.is_empty() and _cambio.is_empty() and get_tree().current_scene != null:
		_prevedo(get_tree().current_scene.scene_file_path)


func apri(percorso: String, prima: Callable = Callable()) -> void:
	if percorso == _richiesta or not _cambio.is_empty():
		return
	_richiesta = percorso
	_origine = get_tree().current_scene
	_prima = prima
	_inizio = Time.get_ticks_usec()
	_inizio_risorse = 0
	_risorsa_pronta_us = _inizio if _cache.has(percorso) else 0
	_nascondi()
	set_process(true)
	# Il cambio è differito anche a caldo: può essere richiesto da un segnale o da _ready().
	_avanza_richiesta.call_deferred()


func sta_aprendo(percorso: String) -> bool:
	return _richiesta == percorso or _cambio == percorso


func annulla() -> void:
	_richiesta = ""
	_origine = null
	_prima = Callable()
	_nascondi()
	# ResourceLoader non annulla un lavoro già avviato. Lo si raccoglie senza cambiare scena.


func _avvia(percorso: String) -> Error:
	var errore: Error = ResourceLoader.load_threaded_request(percorso, "PackedScene")
	if errore == OK:
		_in_corso.append(percorso)
	return errore


func _process(_delta: float) -> void:
	if _precocita != null and not _precocita.is_alive():
		var mappa: Dictionary = _precocita.wait_to_finish()
		_precocita = null
		Precocita.pubblica(mappa, _revisione_precocita)
	if not _richiesta.is_empty() and not is_same(_origine, get_tree().current_scene):
		annulla()
	for indice in range(_in_corso.size() - 1, -1, -1):
		var percorso: String = _in_corso[indice]
		var stato: int = ResourceLoader.load_threaded_get_status(percorso)
		if stato == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_in_corso.remove_at(indice)
		if stato == ResourceLoader.THREAD_LOAD_LOADED:
			var scena: PackedScene = ResourceLoader.load_threaded_get(percorso) as PackedScene
			if scena != null:
				_memorizza(percorso, scena)
				if profila and percorso == _richiesta:
					_risorsa_pronta_us = Time.get_ticks_usec()
				continue
		if percorso == _richiesta:
			_errore(percorso)
	if not _richiesta.is_empty():
		_avanza_richiesta()
		if not _richiesta.is_empty() and Time.get_ticks_usec() - _inizio >= ATTESA_VISIBILE_US:
			if _livello == null or not _livello.visible:
				_messaggio("Caricamento…", "Annulla")
	elif not _in_pausa and _cambio.is_empty() and _in_corso.is_empty() and Time.get_ticks_usec() >= _precarica_da and _compilazione.is_empty():
		# Si aspetta solo lo script in compilazione: un precaricamento lo chiederebbe di nuovo e resterebbe fermo sul blocco.
		while not _previsti.is_empty():
			var percorso: String = _previsti.pop_front()
			if not _cache.has(percorso) and _avvia(percorso) == OK:
				break
	_compila_in_anticipo()
	if _richiesta.is_empty() and _in_corso.is_empty() and _previsti.is_empty() and _precocita == null and (not _compila_ancora() or _in_attesa_in_partita()):
		set_process(false)


## Uno script alla volta, solo quando non ci sono richieste, cambi o precaricamenti in corso e mai durante la partita,
## dove un caricamento sincrono aspetterebbe il blocco della compilazione.
func _compila_in_anticipo() -> void:
	if not _compilazione.is_empty():
		var stato: int = ResourceLoader.load_threaded_get_status(_compilazione)
		if stato == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if stato == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(_compilazione)   # chiude la richiesta: lo script resta nella cache di GDScript
		_compilazione = ""
	if _in_pausa or _memoria_ridotta or not _compila_ancora() or not _richiesta.is_empty() or not _cambio.is_empty() \
			or not _in_corso.is_empty() or not _previsti.is_empty() or Time.get_ticks_usec() < _precarica_da:
		return
	var scena: Node = get_tree().current_scene
	if scena == null or scena.scene_file_path == PARTITA:
		return
	if not _compilazione_preparata:
		_prepara_compilazione()
		return
	var elenco: Array[String] = _da_compilare_base if not _da_compilare_base.is_empty() else _da_compilare
	while not elenco.is_empty():
		var percorso: String = elenco.pop_front()
		if not ResourceLoader.has_cached(percorso) and ResourceLoader.load_threaded_request(percorso) == OK:
			_compilazione = percorso
			return


## In partita la compilazione aspetta il prossimo cambio di scena, che riaccende l'elaborazione.
func _in_attesa_in_partita() -> bool:
	var scena: Node = get_tree().current_scene
	return _compilazione.is_empty() and scena != null and scena.scene_file_path == PARTITA


func _compila_ancora() -> bool:
	if not _compilazione.is_empty():
		return true
	if not _compilazione_preparata:
		return compila_in_anticipo and not _memoria_ridotta
	return not _da_compilare_base.is_empty() or not _da_compilare.is_empty()


## Gli script con un nome di classe, in ordine di livello e poi di percorso. La Diagnostica resta fuori: si apre di rado.
func _prepara_compilazione() -> void:
	_compilazione_preparata = true
	var per_livello: Array[Array] = []
	for i in LIVELLI.size():
		per_livello.append([])
	for classe: Dictionary in ProjectSettings.get_global_class_list():
		var percorso: String = str(classe["path"])
		var livello: int = LIVELLI.find(percorso.trim_prefix("res://").get_slice("/", 0))
		if livello >= 0 and not percorso.contains("/diagnostica/"):
			per_livello[livello].append(percorso)
	for i in LIVELLI.size():
		per_livello[i].sort()
		(_da_compilare_base if i < LIVELLI_BASE else _da_compilare).append_array(per_livello[i])


func _avanza_richiesta() -> void:
	if _richiesta.is_empty():
		return
	if not is_same(_origine, get_tree().current_scene):
		annulla()
	elif _cache.has(_richiesta):
		# La scelta del club in carriera e un torneo salvato possono leggere subito le rose.
		var nome: String = _richiesta.get_file().get_basename()
		if nome not in ["carriera_squadra", "carriera_allenatore", "torneo"] or Precocita.pronta():
			_passa(_richiesta)
		elif _precocita == null:
			avvia_precocita()
			if _precocita == null and Precocita.prepara_passo():
				_passa(_richiesta)
	elif not _in_corso.has(_richiesta) and _in_corso.size() < 2:
		if not ResourceLoader.exists(_richiesta, "PackedScene") or _avvia(_richiesta) != OK:
			_errore(_richiesta)
		else:
			_inizio_risorse = Time.get_ticks_usec()
			if _richiesta == VELOCE or _richiesta.get_file().get_basename() in PREPARAZIONE_CLUB:
				avvia_precocita()


func _memorizza(percorso: String, scena: PackedScene) -> void:
	_cache[percorso] = scena
	_ordine.erase(percorso)
	_ordine.append(percorso)
	if _ordine.size() > (2 if _memoria_ridotta else LIMITE_CACHE):
		_cache.erase(_ordine.pop_front())


func _passa(percorso: String) -> void:
	var scena: PackedScene = _cache[percorso]
	_memorizza(percorso, scena)
	# Il menu di Partita veloce è già pronto. Il caricatore può iniziare il
	# campo mentre si costruiscono i controlli e le due rose, senza aspettare
	# un altro fotogramma. Se è occupato, resta la previsione di _prevedo.
	if percorso == VELOCE and not _memoria_ridotta and not _in_pausa and not _cache.has(PARTITA) \
			and _in_corso.is_empty() and _compilazione.is_empty():
		_avvia(PARTITA)
	_cambio = percorso
	_generazione += 1
	ultimi_tempi = {
		"scena": percorso, "clic_us": _inizio,
		"attesa_risorse_us": Time.get_ticks_usec() - _inizio,
		"richiesta_risorse_us": _inizio_risorse - _inizio if _inizio_risorse > 0 else 0,
	}
	if profila:
		ultimi_tempi["risorsa_pronta_us"] = maxi(0, _risorsa_pronta_us - _inizio)
		ultimi_tempi["attesa_dati_us"] = maxi(0, Time.get_ticks_usec() - _risorsa_pronta_us) if _risorsa_pronta_us > 0 else 0
	_richiesta = ""
	_origine = null
	_previsti.clear()
	var avvio: int = Time.get_ticks_usec()
	var esito: Error = get_tree().change_scene_to_packed(scena)
	var prima: Callable = _prima
	_prima = Callable()
	ultimi_tempi["istanza_us"] = Time.get_ticks_usec() - avvio
	if esito != OK:
		_cambio = ""
		_errore(percorso)
	elif prima.is_valid():
		# La vecchia scena è stata staccata. I dati del percorso sono pronti prima del nuovo _ready().
		var inizio: int = Time.get_ticks_usec() if profila else 0
		prima.call()
		if profila:
			ultimi_tempi["callback_destinazione_us"] = Time.get_ticks_usec() - inizio


func _misura_ingresso(nodo: Node) -> void:
	if _cambio.is_empty() or nodo.get_parent() != get_tree().root or nodo.scene_file_path != _cambio:
		return
	var ingresso: int = Time.get_ticks_usec()
	ultimi_tempi["ingresso_us"] = ingresso - _inizio
	nodo.ready.connect(func() -> void:
		ultimi_tempi["ready_us"] = Time.get_ticks_usec() - ingresso, CONNECT_ONE_SHOT)


func _scena_cambiata() -> void:
	var scena: Node = get_tree().current_scene
	var percorso: String = scena.scene_file_path if scena != null else ""
	if not _cambio.is_empty():
		_cambio = ""
		ultimi_tempi["pronta_us"] = Time.get_ticks_usec() - int(ultimi_tempi["clic_us"])
		_nascondi()
		if DisplayServer.get_name() != "headless":
			_primo_disegno(_generazione)
	_prevedo(percorso)


func _primo_disegno(generazione: int) -> void:
	await RenderingServer.frame_post_draw
	if generazione == _generazione:
		ultimi_tempi["disegnata_us"] = Time.get_ticks_usec() - int(ultimi_tempi["clic_us"])
		if _registrazione != null:
			_registrazione.evento("navigazione", ultimi_tempi.duplicate())


func _registra_passo_lento(id: int, nome: String, durata_us: int) -> void:
	var nodo: Node = instance_from_id(id) as Node
	_registrazione.evento("callback_lento", {"lavoro": str(nodo.get_path()) if nodo != null and nodo.is_inside_tree() else str(id),
		"metodo": nome, "durata_us": durata_us})


func _prevedo(percorso: String) -> void:
	_previsti.clear()
	if percorso == PARTITA or _memoria_ridotta:
		# La risorsa resta nella cache condivisa. La prossima partita crea
		# comunque una scena nuova, senza tenere in vita quella in campo.
		return
	var nome_scena: String = percorso.get_file().get_basename()
	for nome: String in PREVISIONI.get(nome_scena, []):
		_previsti.append(SCHERMATE + nome + ".tscn")
	# Al titolo lascia la precedenza ai quattro menu. Se si resta qui abbastanza
	# a lungo, prepara anche il campo, senza istanziarlo né aumentare la cache.
	if nome_scena == "main":
		_previsti.append(PARTITA)
	var partita_carriera_disponibile: bool = nome_scena == "carriera_home" and bool(get_tree().current_scene.get("partita_disponibile"))
	if partita_carriera_disponibile or nome_scena in ["partita_veloce", "torneo", "ut_computer", "ut_real", "allenamento"]:
		if _cache.has(PARTITA):
			_memorizza(PARTITA, _cache[PARTITA])
		else:
			_previsti.push_front(PARTITA)
		var audio: Node = get_node_or_null("/root/Audio")
		if audio != null:
			audio.prepara_partita()
	# Lascia tempo al primo disegno e anticipa le scelte
	# più frequenti senza aumentare il numero di risorse contemporanee.
	var attesa: int = ATTESA_PRECARICA_US
	if nome_scena in ["partita_veloce", "torneo"] or partita_carriera_disponibile:
		attesa = 0
	elif nome_scena in ["main", "carriera_home", "carriera_slot", "ut_modalita"]:
		attesa = 100000
	_precarica_da = Time.get_ticks_usec() + attesa
	# L'indice degli script è lavoro facoltativo. Lascia disegnare il titolo
	# e caricare le scene più probabili prima di ordinarlo.
	if not _previsti.is_empty() or _compila_ancora():
		set_process(true)


func _errore(percorso: String) -> void:
	annulla()
	_messaggio("Impossibile aprire la schermata.", "Chiudi")
	fallita.emit(percorso)


func _nascondi() -> void:
	if _livello != null:
		_livello.hide()


func _messaggio(messaggio: String, azione: String) -> void:
	if _livello == null:
		_livello = CanvasLayer.new()
		_livello.layer = 110
		add_child(_livello)
		var centro: CenterContainer = CenterContainer.new()
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_livello.add_child(centro)
		var pannello: PanelContainer = TemaPixel.pannello()
		centro.add_child(pannello)
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 14)
		pannello.add_child(riga)
		_testo = TemaPixel.etichetta("", 18)
		riga.add_child(_testo)
		_bottone = TemaPixel.pulsante("", "sec")
		_bottone.pressed.connect(annulla)
		riga.add_child(_bottone)
	_testo.text = Traduttore.tr_testo(messaggio)
	_bottone.text = Traduttore.tr_testo(azione)
	_livello.show()
