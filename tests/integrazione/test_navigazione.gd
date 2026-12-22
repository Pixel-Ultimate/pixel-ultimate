extends Collaudo
## La navigazione usa il caricatore nativo, anche nel collaudo senza finestra.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _attendi(percorso: String) -> bool:
	for i in 300:
		await albero.process_frame
		if albero.current_scene != null and albero.current_scene.scene_file_path == percorso:
			return true
	return false


func test_caricamento_e_ritorno() -> void:
	const GUIDA: String = "res://app/schermate/guida.tscn"
	const TUTORIAL: String = "res://app/schermate/tutorial.tscn"
	const ASSENTE: String = "res://app/schermate/inesistente.tscn"
	ReteApp.collegata = true
	var stato_precedente: StatoCarriera = CarrieraApp.sv
	var stato: StatoCarriera = StatoCarriera.new()
	stato.team = "Grem"
	CarrieraApp.sv = stato
	var chiamate: Array[String] = []
	Navigazione._precarica_da = 0
	Navigazione.apri(GUIDA, func() -> void: chiamate.append("prima"))
	Navigazione.apri(GUIDA, func() -> void: chiamate.append("duplicata"))
	ok("si apre la Guida chiesta a freddo", await _attendi(GUIDA))
	uguale("la richiesta duplicata non viene applicata", ["prima"], chiamate)
	var id: int = albero.current_scene.get_instance_id()
	Navigazione.apri(TUTORIAL, func() -> void: chiamate.append("annullata"))
	Navigazione.annulla()
	await albero.process_frame
	uguale("annullare lascia la schermata attuale", id, albero.current_scene.get_instance_id())
	uguale("annullare non applica la configurazione", ["prima"], chiamate)
	# Anticipa solo la scadenza del timer, passando comunque dal caricatore nativo.
	Navigazione._precarica_da = 0
	for i in 300:
		if Navigazione._cache.has(TUTORIAL):
			break
		await albero.process_frame
	ok("la Guida precarica il Tutorial", Navigazione._cache.has(TUTORIAL))
	Navigazione.apri(TUTORIAL)
	ok("il Tutorial precaricato si apre", await _attendi(TUTORIAL))
	uguale("il Tutorial era già pronto al clic", 0, Navigazione.ultimi_tempi.get("richiesta_risorse_us"))
	var errori: Array[String] = []
	var segnala: Callable = func(p: String) -> void: errori.append(p)
	Navigazione.fallita.connect(segnala)
	Navigazione.apri(ASSENTE)
	for i in 5:
		await albero.process_frame
	Navigazione.fallita.disconnect(segnala)
	uguale("un percorso inesistente segnala l'errore", [ASSENTE], errori)
	uguale("l'errore lascia la scena attuale", TUTORIAL, albero.current_scene.scene_file_path)
	Navigazione.apri(GUIDA)
	ok("si può tornare alla schermata precedente", await _attendi(GUIDA))
	ok("il ritorno non trattiene i vecchi controlli", id != albero.current_scene.get_instance_id())
	ok("la navigazione conserva la carriera", is_same(stato, CarrieraApp.sv))
	Navigazione._prevedo("res://app/main.tscn")
	ok("dal titolo il campo viene preparato dopo i menu", Navigazione._previsti.front() == Navigazione.VELOCE and Navigazione._previsti.back() == Navigazione.PARTITA)
	var scena: PackedScene = PackedScene.new()
	Navigazione._memorizza(Navigazione.PARTITA, scena)
	Navigazione._prevedo(Navigazione.PARTITA)
	ok("la partita conserva la scena impacchettata per un nuovo ingresso", Navigazione._cache.has(Navigazione.PARTITA))
	ok("la partita sospende i caricamenti predittivi", Navigazione._previsti.is_empty())
	for i in range(Navigazione.LIMITE_CACHE + 1):
		Navigazione._memorizza("prova%d" % i, scena)
	uguale("la cache ha un tetto", Navigazione.LIMITE_CACHE, Navigazione._cache.size())
	ok("la risorsa meno recente esce dalla cache", not Navigazione._cache.has("prova0"))
	ok("anche la scena di partita viene rimossa dalla cache quando è meno recente", not Navigazione._cache.has(Navigazione.PARTITA))
	Navigazione._richiesta = "prova3"
	Navigazione._notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	uguale("la memoria ridotta protegge la richiesta in corso", ["prova3"], Navigazione._ordine)
	Navigazione._prevedo("res://app/schermate/main.tscn")
	ok("la memoria ridotta sospende le previsioni", Navigazione._previsti.is_empty())
	Navigazione._richiesta = ""
	Navigazione._memoria_ridotta = false
	Navigazione._cache.clear()
	Navigazione._ordine.clear()
	Navigazione._previsti.clear()
	albero.unload_current_scene()
	CarrieraApp.sv = stato_precedente
	await albero.process_frame


func test_righe_incrementali() -> void:
	var righe: CostruzioneProgressiva = CostruzioneProgressiva.new()
	albero.root.add_child(righe)
	var risultato: Array[int] = []
	var scrivi: Callable = func(i: int) -> bool:
		risultato.append(i)
		return true
	righe.avvia(40, scrivi, 3)
	uguale("le prime righe sono visibili subito", [0, 1, 2], risultato)
	await righe.completata
	uguale("le righe si completano tutte, in ordine", range(40), risultato)
	risultato.clear()
	righe.avvia(40, scrivi)
	righe.avvia(5, scrivi)
	await righe.completata
	uguale("un filtro nuovo sostituisce le righe pendenti", range(5), risultato)
	await albero.process_frame
	righe.avvia(10, scrivi)
	albero.root.remove_child(righe)
	righe.queue_free()
	await albero.process_frame
	uguale("chiudendo la schermata non si eseguono altri callback", range(5), risultato)


func test_lavori_condivisi_e_precocita() -> void:
	var turni: Array[String] = []
	var scheduler: LavoriInterfaccia = LavoriInterfaccia.new()
	albero.root.add_child(scheduler)
	scheduler.accoda(1, func() -> int:
		turni.append("a")
		return LavoriInterfaccia.Esito.AVANZATO)
	scheduler.accoda(2, func() -> int:
		turni.append("b")
		return LavoriInterfaccia.Esito.ATTESA)
	scheduler.accoda(3, func() -> int:
		turni.append("c")
		scheduler.annulla(1)
		return LavoriInterfaccia.Esito.FINITO)
	for i in 10:
		if turni.size() >= 3:
			break
		await albero.process_frame
	uguale("il lavoro in attesa cede il turno e gli altri avanzano in ordine", ["a", "b", "c"], turni.slice(0, 3))
	scheduler.annulla(2)
	scheduler.queue_free()
	await albero.process_frame
	ok("annullare un lavoro pronto interrompe anche i turni successivi", turni.count("a") == 1)

	Precocita.azzera()
	while not Precocita.prepara_passo():
		pass
	var seriale: Dictionary = Precocita._mappa
	Precocita.azzera()
	Navigazione.avvia_precocita()
	for i in 600:
		if Precocita.pronta():
			break
		await albero.process_frame
	ok("la preparazione indipendente pubblica tutti i valori esatti", Precocita.pronta() and Precocita._mappa == seriale)
	var versione: int = Precocita.revisione
	Precocita.azzera()
	Precocita.pubblica(seriale, versione)
	ok("un calcolo di una revisione precedente non ripopola la mappa", not Precocita.pronta())
	Precocita.pubblica(seriale, Precocita.revisione)


func test_compilazione_anticipata() -> void:
	# Senza schermo è spenta: si accende solo qui, su un elenco preparato davvero da get_global_class_list.
	ok("senza schermo la compilazione anticipata parte spenta", not Navigazione.compila_in_anticipo)
	Navigazione._prepara_compilazione()
	var base: Array[String] = Navigazione._da_compilare_base.duplicate()
	var resto: Array[String] = Navigazione._da_compilare.duplicate()
	var tutti: Array[String] = base + resto
	var livelli: Array[int] = []
	for p: String in tutti:
		livelli.append(Navigazione.LIVELLI.find(p.trim_prefix("res://").get_slice("/", 0)))
	var ordinati: Array[int] = livelli.duplicate()
	ordinati.sort()
	ok("l'elenco va dal livello più basso al più alto", not tutti.is_empty() and livelli == ordinati)
	ok("i livelli di base precedono interfaccia e app", base.all(func(p: String) -> bool: return Navigazione.LIVELLI.find(p.trim_prefix("res://").get_slice("/", 0)) < Navigazione.LIVELLI_BASE) \
		and resto.all(func(p: String) -> bool: return Navigazione.LIVELLI.find(p.trim_prefix("res://").get_slice("/", 0)) >= Navigazione.LIVELLI_BASE))
	ok("il dominio e la diagnostica non fanno da punto di partenza", not tutti.any(func(p: String) -> bool: return p.begins_with("res://dominio/") or p.contains("/diagnostica/")))
	ok("l'elenco contiene la partita e le classi del motore", tutti.has("res://app/partita/partita.gd") and tutti.has("res://nucleo/rng.gd"))
	# Un passo vero, con il caricatore a thread, su uno script non ancora in memoria (se il collaudo li ha già caricati tutti, si dice).
	var libero: String = ""
	for p: String in tutti:
		if not ResourceLoader.has_cached(p):
			libero = p
			break
	Navigazione._da_compilare_base.clear()
	Navigazione._da_compilare.clear()
	var scena: Node = Node.new()
	albero.root.add_child(scena)
	albero.current_scene = scena
	if libero.is_empty():
		salta("compila in sottofondo uno script non ancora caricato", "il collaudo aveva già caricato tutti gli script")
	else:
		Navigazione._da_compilare.append(libero)
		Navigazione._precarica_da = 0
		Navigazione.set_process(true)
		for i in 600:
			if not Navigazione._compila_ancora():
				break
			await albero.process_frame
		ok("compila in sottofondo uno script non ancora caricato", ResourceLoader.has_cached(libero) and not Navigazione._compila_ancora(), libero)
	# Una richiesta di schermata ha la precedenza: con una richiesta aperta non parte nessuna compilazione.
	Navigazione._da_compilare.append("res://app/main.gd")
	Navigazione._richiesta = "res://app/schermate/guida.tscn"
	Navigazione._compila_in_anticipo()
	uguale("durante una richiesta non si compila", "", Navigazione._compilazione)
	Navigazione._richiesta = ""
	Navigazione._da_compilare.clear()
	Navigazione._compilazione_preparata = false
	albero.current_scene = null
	scena.queue_free()
	await albero.process_frame


func test_tasto_indietro_android() -> void:
	const GUIDA: String = "res://app/schermate/guida.tscn"
	const TUTORIAL: String = "res://app/schermate/tutorial.tscn"
	ReteApp.collegata = true
	Navigazione._precarica_da = 0
	Navigazione.apri(GUIDA)
	ok("si apre la Guida", await _attendi(GUIDA))
	var guida: GuscioSchermata = albero.current_scene as GuscioSchermata
	guida.conferma("Prova", "Si chiude con Indietro?", "Vai", false, func() -> void: pass)
	ok("la conferma e' aperta", guida.finestra_aperta())
	Navigazione._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await albero.process_frame
	ok("Indietro chiude la finestra e resta nella schermata", not guida.finestra_aperta() and albero.current_scene == guida)
	Navigazione._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ok("senza finestre Indietro torna alla schermata prima (il titolo)", await _attendi("res://app/main.tscn"))
	var titolo: Node = albero.current_scene
	Navigazione._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await albero.process_frame
	ok("sul titolo il primo Indietro non esce: avvisa", albero.current_scene == titolo and titolo.get_node_or_null("avviso_uscita") != null)
	# Cambio immediato senza rimuovere a mano l'avviso. Il timer deve scadere a scena già liberata.
	var avviso: WeakRef = weakref(titolo.get_node("avviso_uscita"))
	Navigazione.apri(TUTORIAL)
	ok("si apre il Tutorial", await _attendi(TUTORIAL))
	await albero.create_timer(2.1).timeout
	ok("l'avviso è uscito insieme al titolo", avviso.get_ref() == null)
	Navigazione._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ok("dal Tutorial Indietro torna al titolo", await _attendi("res://app/main.tscn"))


## Uscendo dalla Carriera la schermata resta toccabile finche' il titolo si carica: la carriera deve restare aperta fino al cambio, altrimenti un tocco in quell'attimo trovava dati mancanti.
func test_uscita_dalla_carriera() -> void:
	const HOME: String = "res://app/schermate/carriera_home.tscn"
	primi_passi_gia_fatti()
	ReteApp.collegata = true
	ArchivioCarriera.cartella = "user://prova_uscita_carriera/"
	for modo: String in ["menu", "indietro"]:
		ArchivioCarriera.elimina(1)
		CarrieraApp.nuova("Mooncatchers", 1)
		Navigazione.apri(HOME)
		ok("si apre la Carriera (%s)" % modo, await _attendi(HOME))
		var home: GuscioCarriera = albero.current_scene as GuscioCarriera
		if home.finestra_aperta():
			home.chiudi_finestra()
		if modo == "menu":
			home._menu()
			var esci: Array = home.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Menu principale")
			(esci[0] as Button).pressed.emit()
		else:
			Navigazione._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		ok("finche' si vede la Carriera i dati ci sono (%s)" % modo, albero.current_scene != home or CarrieraApp.attiva())
		ok("si arriva al titolo (%s)" % modo, await _attendi("res://app/main.tscn"))
		ok("sul titolo la carriera non e' piu' in memoria (%s)" % modo, not CarrieraApp.attiva())
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func test_clic_dei_menu() -> void:
	var b: Button = Button.new()
	albero.root.add_child(b)
	ok("un pulsante nuovo e' collegato al clic dei menu", b.pressed.is_connected(Navigazione._clic))
	var n: int = b.pressed.get_connections().size()
	albero.root.remove_child(b)
	albero.root.add_child(b)
	uguale("rimetterlo nell'albero non lo collega due volte (un solo suono)", n, b.pressed.get_connections().size())
	b.free()
