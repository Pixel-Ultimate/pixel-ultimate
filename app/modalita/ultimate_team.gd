class_name UtApp
extends RefCounted
## Ultimate Team nell'app: la squadra in memoria (una alla volta, come `UT` della PWA: «utUse» salva quella caricata e legge l'altra), il caso dell'interfaccia (un Rng a parte, come in `CarrieraApp`)
## e il passaggio tra le tre modalita': torneo contro il computer, Real player e Superpoteri. La logica e' in `dominio/ultimate_team/`, il salvataggio in `ArchivioUt`.

static var ut: Dictionary = {}
static var errore_salvataggio: Error = OK
static var _rng: Rng = null
## Il servizio online (Real player e Superpoteri) e la sfida scelta (avversario + squadra scaricata) per la partita che sta per cominciare.
static var online: UtOnline = _online_dell_app()
static var sfida: Dictionary = {}
## La lettura del catalogo preparato nella build: si fa una volta, in un thread, così l'apertura di Ultimate Team non si ferma.
static var _catalogo_cercato: bool = false
static var _lettura_catalogo: int = -1
static var _catalogo_letto: Array = []


## Il servizio online con il tubo di ReteApp, se l'app si è già collegata. Le prove lasciano ReteApp scollegata e restano senza rete.
static func _online_dell_app() -> UtOnline:
	var o: UtOnline = UtOnline.new()
	if ReteApp.trasporto != null:
		o.fb.trasporto = ReteApp.trasporto
	return o


## Il catalogo dei giocatori veri: nelle build arriva già calcolato (CalcoliPronti) e si legge in un thread; senza file si costruisce
## a passi come prima (CarteUt.prepara). Vero quando è pronto. Le schermate la chiamano a ogni fotogramma finché serve.
static func prepara_catalogo(quanti: int) -> bool:
	if CarteUt.pronto():
		return true
	if not _catalogo_cercato:
		_catalogo_cercato = true
		var commit: String = CalcoliPronti.commit_build()   # letto qui: il thread non tocca stati condivisi
		_lettura_catalogo = WorkerThreadPool.add_task(func() -> void: _catalogo_letto = CalcoliPronti.catalogo(commit), false, "catalogo di Ultimate Team")
		return false
	if _lettura_catalogo >= 0:
		if not WorkerThreadPool.is_task_completed(_lettura_catalogo):
			return false
		WorkerThreadPool.wait_for_task_completion(_lettura_catalogo)
		_lettura_catalogo = -1
		CarteUt.usa_catalogo(_catalogo_letto)
		_catalogo_letto = []
		if CarteUt.pronto():
			return true
	return CarteUt.prepara(quanti)


static func rng() -> Rng:
	if _rng == null:
		_rng = Rng.new(int(Time.get_unix_time_from_system() * 1000.0) & 0x7FFFFFFF)
	return _rng


static func caricata() -> bool:
	return not ut.is_empty()


## PWA: utUse(rp, hm). Passa a una modalita': salva quella caricata e legge l'altra dal suo salvataggio. rp = Real player, hm = Superpoteri.
static func usa(rp: bool, hm: bool) -> Error:
	var rp2: bool = rp or hm
	if caricata() and bool(ut.get("rp", false)) == rp2 and bool(ut.get("hm", false)) == hm:
		if errore_salvataggio != OK:
			return salva()
		return ArchivioUt.aggiorna_cosmetici(ut)
	if caricata() and salva() != OK:
		return errore_salvataggio
	var nuova: Dictionary = ArchivioUt.carica(rp2, hm, rng())
	if nuova.is_empty():
		return ERR_FILE_CANT_READ
	ut = nuova
	return OK


## PWA: utSave().
static func salva() -> Error:
	errore_salvataggio = ArchivioUt.salva(ut) if caricata() else ERR_UNCONFIGURED
	return errore_salvataggio


## PWA: utEnter(). Entrando nel torneo contro il computer la prima volta: il primo pacchetto e il primo torneo.
static func entra() -> Error:
	UltimateTeam.enter(ut)
	return salva()


## PWA: uoEnter(hm). Entrando in Real player o Superpoteri: la squadra e il profilo di quella modalita'; la prima volta arriva il pacchetto iniziale.
static func entra_online(eroi: bool) -> Error:
	var e: Error = usa(true, eroi)
	if e != OK:
		return e
	online.dai_badge = Callable(RiconoscimentiApp, "mese")   # il badge del mese chiuso entra nei Riconoscimenti
	e = online.usa_profilo(eroi)
	if e != OK:
		return e
	errore_salvataggio = online.entra(ut)
	return errore_salvataggio


## La schermata «di casa» della modalita' caricata: da li' si va alla squadra, al Negozio, all'equipaggiamento e li' si torna (il torneo contro il computer o Real player/Superpoteri).
static func casa() -> String:
	return "res://app/schermate/ut_real.tscn" if (caricata() and Js.vero(ut.get("rp"))) else "res://app/schermate/ut_computer.tscn"


## Dimentica lo stato in memoria (senza toccare i file).
static func chiudi() -> void:
	ut = {}
	errore_salvataggio = OK
