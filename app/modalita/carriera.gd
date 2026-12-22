class_name CarrieraApp
extends RefCounted
## La carriera in corso nell'app: lo stato (StatoCarriera) e il suo contesto (il caso e i ganci), condivisi dalle schermate della carriera e dalla partita. Si apre da uno slot di ArchivioCarriera
## o si inizia con la scelta della squadra; ogni modifica importante passa da `salva()` (il gancio `persist()` del dominio). Il caso della carriera e' quello dell'interfaccia: un Rng a parte,
## con un seme preso dall'orologio (non e' quello della simulazione di gioco).

static var sv: StatoCarriera = null
static var ctx: ContestoCarriera = null
static var slot: int = 0
static var errore_salvataggio: Error = OK
## L'ultimo messaggio da mostrare nella schermata principale (risultato della partita, avvisi).
static var messaggio: String = ""
static var _compito_stagione: int = -1   # il calcolo della nuova stagione in corso nel thread (-1 = nessuno)
static var stampa: Variant = null   # il contesto della conferenza stampa dopo l'ultima partita giocata (PWA: pressNext)


static func _seme() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) & 0x7FFFFFFF


static func _nuovo_contesto() -> ContestoCarriera:
	var c: ContestoCarriera = ContestoCarriera.new(_seme())
	c.salva = Callable(CarrieraApp, "salva")
	# Metodi e non funzioni anonime: una lambda rimasta per ultima a tenere vivo il suo script fa andare in errore Godot 4.7.2 mentre l'app si chiude (visto su iPad)
	c.riconoscimento = Callable(CarrieraApp, "_riconoscimento")   # i badge del menu iniziale
	c.stadio_oro = Callable(CarrieraApp, "_stadio_oro")   # lo Stadio d'Oro dei sostenitori
	Mercato.collega(c)   # il mercato del giocatore e la ricerca all'estero
	Eucf.collega(c)   # il campo dell'EUCF e il blocco della nuova stagione
	LegaIncrociata.collega(c)   # offerte di lavoro e scambi con le altre leghe
	return c


static func _riconoscimento(comp: String) -> void:
	RiconoscimentiApp.carriera(sv, comp)


static func _stadio_oro() -> bool:
	return Premi.stadio_acceso(PremiApp.stato())


static func attiva() -> bool:
	return sv != null and ctx != null


## PWA: startCareer(name, opt). Inizia una carriera nuova nello slot e la salva.
## `diff`: la difficolta' (si sceglie con l'allenatore e si cambia poi dalle Impostazioni, con cambia_difficolta); `relief`: partenza da subentrato (solo Italia).
static func nuova(nome: String, slot_n: int, coach: Variant = null, diff: String = "easy", relief: bool = false) -> void:
	ctx = _nuovo_contesto()
	slot = slot_n
	sv = AvvioCarriera.inizia(nome, ctx, {"coach": coach, "slot": slot_n, "relief": relief})
	sv.d["diff"] = diff if Forza.CAR_DIFF.has(diff) else "easy"   # scelta con l'allenatore
	if sv.d["diff"] == Forza.DYN:
		sv.d["dynP"] = Forza.DYN_INIZIO   # la Dinamica parte da Medio
	messaggio = ""
	stampa = null
	salva()


## Comincia la nuova stagione senza fermare lo schermo: il calcolo (rinnovi, ritiri, crescita, mercato del computer: logica pura) gira in un thread mentre un velo mostra
## «Prepariamo la nuova stagione…». Il salvataggio resta sul thread principale: durante il calcolo il gancio `salva` e' spento e chi chiama salva a lavoro finito.
## Ritorna true se la stagione e' cominciata. Prima del thread, con le schermate bloccate dal velo, nessuno legge lo stato mentre cambia.
static func nuova_stagione(albero: SceneTree) -> bool:
	if not attiva():
		return false
	var velo: VeloAttesa = VeloAttesa.apri(albero, "Prepariamo la nuova stagione")
	var gancio_salva: Callable = ctx.salva
	var gancio_ric: Callable = ctx.riconoscimento
	var gancio_oro: Callable = ctx.stadio_oro
	ctx.salva = Callable()
	ctx.riconoscimento = Callable()
	ctx.stadio_oro = Callable()
	var esito: Array = [false]
	var stato: StatoCarriera = sv
	var contesto: ContestoCarriera = ctx
	var compito: int = WorkerThreadPool.add_task(func() -> void: esito[0] = GiroStagione.new_season(stato, contesto), false, "nuova stagione")
	_compito_stagione = compito
	while _compito_stagione == compito and not WorkerThreadPool.is_task_completed(compito):
		await albero.process_frame
	_attendi_stagione()
	contesto.salva = gancio_salva
	contesto.riconoscimento = gancio_ric
	contesto.stadio_oro = gancio_oro
	velo.chiudi()
	return esito[0]


## Cambia la difficolta' a carriera in corso (scelta dell'app, docs/DIFFERENZE-NOTE.md): vale dalla prossima partita, perche' il motore la legge a ogni partita.
## Per i Riconoscimenti si ricorda la piu' bassa giocata nella stagione (`diffMin`): chi gioca in Facile e alza a Estremo prima della finale
## prende il riconoscimento del Facile. Prima della prima giornata la stagione non e' ancora cominciata e conta solo la nuova.
static func cambia_difficolta(k: String) -> void:
	if not attiva() or not Forza.CAR_DIFF.has(k):
		return
	if sv.round == 0 and not bool(sv.d.get("done", false)) and not Sospensione.valida(sv):
		sv.d.erase("diffMin")
	else:
		sv.d["diffMin"] = {"s": sv.season, "k": RiconoscimentiApp.piu_bassa(RiconoscimentiApp.difficolta(sv), k)}
	if k == Forza.DYN and not sv.d.has("dynP"):
		sv.d["dynP"] = Forza.dyn_punti(sv)   # la prima volta in Dinamica si parte dal livello della difficolta' fissa; poi si riprende da dove eri rimasto
	sv.d["diff"] = k
	salva()


## L'avviso da mostrare prima di cambiare difficolta' a stagione in corso, quando il cambio sposta i Riconoscimenti della stagione; "" se non serve.
## Chi alza (per esempio da Facile a Estremo prima della finale) deve sapere che il badge di quest'anno resta quello della difficolta' piu' bassa giocata;
## chi abbassa, che il badge della stagione scende anche se poi rialza. Prima della prima giornata non serve: conta solo la nuova (cambia_difficolta).
static func avviso_difficolta(k: String) -> String:
	if not attiva() or not Forza.CAR_DIFF.has(k) or k == str(sv.d.get("diff")):
		return ""
	if sv.round == 0 and not bool(sv.d.get("done", false)):
		return ""
	var adesso: String = RiconoscimentiApp.difficolta(sv)
	var dopo: String = RiconoscimentiApp.piu_bassa(adesso, k)
	var nuova: String = str(Forza.CAR_DIFF[k]["name"])
	if k == Forza.DYN and adesso != Forza.DYN:
		return "In Dinamica non si vincono riconoscimenti: se passi ora, questa stagione non ne darà, anche se più avanti torni a una difficoltà fissa."
	if adesso == Forza.DYN:
		return "In questa stagione hai già giocato in Dinamica, quindi non darà riconoscimenti. Con %s li vinci dalla prossima stagione." % nuova if k != Forza.DYN else ""
	if dopo != k:
		return "In questa stagione hai già giocato in %s: se vinci un campionato, il badge di questa stagione sarà quello di %s, non quello di %s. Il badge di %s vale dalla prossima stagione." % [Forza.CAR_DIFF[dopo]["name"], Forza.CAR_DIFF[dopo]["name"], nuova, nuova]
	if dopo != adesso:
		return "Il badge di questa stagione sarà quello di %s, anche se più avanti torni a una difficoltà più alta." % nuova
	return ""


## Dopo un cambio di lega (accettata un'offerta di lavoro o ripartenza dopo l'esonero) la carriera continua con lo stato nuovo, nello stesso slot.
static func sostituisci(nuovo: StatoCarriera) -> void:
	sv = nuovo
	messaggio = ""
	stampa = null
	salva()


## PWA: loadSave. Apre lo slot; ritorna {ok, avviso, errore}.
static func apri(slot_n: int) -> Dictionary:
	var r: Dictionary = ArchivioCarriera.carica(slot_n)
	if not r["ok"]:
		return r
	ctx = _nuovo_contesto()
	slot = slot_n
	sv = r["stato"]
	errore_salvataggio = OK
	messaggio = ""
	stampa = null
	return r


## PWA: il gestore di «clBak». La carriera torna com'era prima dell'ultimo salvataggio (e quella di adesso diventa la copia). Ritorna il messaggio d'errore, vuoto se e' andata.
static func ripristina_copia() -> String:
	var r: Dictionary = ArchivioCarriera.carica_copia(slot)
	if not r["ok"]:
		return "Nessuna copia precedente disponibile."
	sostituisci(r["stato"])
	return "" if errore_salvataggio == OK else "Salvataggio non riuscito"


## PWA: persist(). Salva la carriera nello slot (se ce n'e' una).
static func salva() -> int:
	if not attiva() or slot < 1:
		return ERR_UNCONFIGURED
	errore_salvataggio = ArchivioCarriera.salva(sv, slot, _descrizione_build())
	return errore_salvataggio


## L'identita' della build (autoload «Build»), cercata a runtime cosi' la carriera funziona anche nelle prove da riga di comando che non hanno gli autoload.
static func _descrizione_build() -> String:
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	var b: Node = albero.root.get_node_or_null("Build") if albero != null else null
	return str(b.descrizione()) if b != null else ""


## Se l'app si chiude mentre la nuova stagione si calcola, il thread deve finire prima che Godot smonti gli script (altrimenti l'app va in errore).
static func _attendi_stagione() -> void:
	if _compito_stagione >= 0:
		WorkerThreadPool.wait_for_task_completion(_compito_stagione)
		_compito_stagione = -1


## Torna al titolo: la carriera non resta in memoria.
static func chiudi() -> void:
	_attendi_stagione()
	sv = null
	ctx = null
	slot = 0
	errore_salvataggio = OK
	messaggio = ""
	stampa = null
	Eucf.contesto_attivo = null
	Sospensione.punto = null
