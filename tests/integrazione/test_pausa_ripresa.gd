extends Collaudo
## Uscire dall'app a partita in corso (pausa automatica) e poi toccare «Riprendi» deve riportare al gioco, in qualunque istante sia successo.
## Segnalazione del 20/12/2026: «sono uscito mentre la partita andava, si è messa in pausa, ma con Riprendi la partita restava ferma».
## Qui la partita vera (scena completa, fotogrammi veri) gioca da sola con chi pulla e un tocco ogni tanto; a istanti casuali si esce dall'app e si riprende.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


var _p: PartitaApp
var _invasioni: int = 0   # quante volte la scena dell'invasione era in corso nell'istante dell'uscita


func _tasto(testo: String) -> Button:
	if _p.pannelli.aperto():
		for b: Button in _p.pannelli._aperto.find_children("*", "Button", true, false):
			if b.text == testo and not b.disabled:
				return b
	return null


func _tasti() -> Array:
	var t: Array = []
	if _p.pannelli.aperto():
		for b: Button in _p.pannelli._aperto.find_children("*", "Button", true, false):
			t.append(b.text)
	return t


func _firma() -> String:
	var g: StatoPartita = _p.sim.g
	var s: Array = [g.mode, g.score]
	for sq in 2:
		for a: GiocatoreSim in _p.sim.t[sq]:
			s.append(Vector2(snappedf(a.x, 0.01), snappedf(a.y, 0.01)))
	if _p.vista.invasione != null:
		s.append(snappedf(_p.vista.invasione.t, 0.01))
	s.append(Vector2(snappedf(g.disc["x"], 0.01), snappedf(g.disc["y"], 0.01)))
	return str(s)


## Un fotogramma vero, con le azioni minime di chi gioca (il pull a tempo e basta).
func _frame() -> void:
	var fatto: Button = _tasto("Fatto")
	if fatto != null:
		fatto.pressed.emit()   # gli schemi d'attacco all'inizio di un punto della Carriera
	var c: ComandiGiocatore = _p.sessione.comandi
	if c.pm != null and c.pull_mine_now() and float(_p.sim.g.tick) >= float(c.pm["t0"]):
		c.pull_tocco()
	_p._process(1.0 / 60.0)


## Un dito che tocca, trascina e (forse) si alza: il tocco vero attraverso la finestra, come sul telefono.
func _dito(rng: RandomNumberGenerator, alza: bool) -> void:
	var dim: Vector2 = _p.get_viewport_rect().size
	var o := Vector2(rng.randf_range(0.1, 0.9) * dim.x, rng.randf_range(0.2, 0.9) * dim.y)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = o
	t.pressed = true
	albero.root.push_input(t)
	for k in rng.randi_range(0, 6):
		_frame()
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = o + Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80)) * (k + 1) / 3.0
		d.relative = d.position - o
		albero.root.push_input(d)
	if alza:
		var u := InputEventScreenTouch.new()
		u.index = 0
		u.position = o
		u.pressed = false
		albero.root.push_input(u)


## Le notifiche come le manda Godot sul telefono: distribuite a tutto l'albero (mentre si distribuiscono, chi le riceve non puo' aggiungersi nodi).
## La tendina e il Centro di controllo tolgono solo il fuoco; uscire dall'app manda anche PAUSED e poi RESUMED.
func _interrompi(sfondo: bool) -> void:
	albero.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if sfondo:
		albero.root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)


func _rientra(sfondo: bool) -> void:
	albero.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	if sfondo:
		albero.root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)


func _tocca(indice: int, pos: Vector2, premuto: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = indice
	t.position = pos
	t.pressed = premuto
	_p._input(t)


## Una partita di Carriera pronta a giocare, con il disco in mano a un tuo giocatore.
func _in_attacco() -> void:
	primi_passi_gia_fatti()
	PartitaApp.torneo_attivo = false
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	PartitaApp.carriera_attiva = true
	_p = (load(Navigazione.PARTITA) as PackedScene).instantiate()
	albero.root.add_child(_p)
	await albero.process_frame
	_p.set_process(false)
	if _p.pannelli.aperto():
		_p.pannelli._chiudi()
	var g: StatoPartita = _p.sim.g
	g.scheme_open = false
	g.paused = false
	g.mode = "play"
	g.pull = null
	g.flight = null
	g.walk = null
	g.freeze = 0.0
	g.zoom_hold = false
	g.poss = 0
	g.holder = _p.sim.t[0][0]


func _fine_prova() -> void:
	_p.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()


## Il salvataggio automatico non riesce proprio mentre si tira giu' la tendina: prima la partita restava ferma per sempre, senza avviso ne' pulsanti.
func test_salvataggio_fallito_durante_l_interruzione() -> void:
	await _in_attacco()
	_p.sim.g.mode = "ready"
	_p.sim.g.holder = null
	_p.set_process(true)
	var blocco: String = ProjectSettings.globalize_path(ArchivioCarriera.percorso_indice() + ".tmp")
	uguale("il salvataggio e' impedito", OK, DirAccess.make_dir_absolute(blocco))
	_interrompi(true)
	_rientra(true)
	await albero.process_frame
	ok("il salvataggio e' davvero fallito", CarrieraApp.errore_salvataggio != OK, error_string(CarrieraApp.errore_salvataggio))
	ok("al ritorno l'avviso c'e' e si vede", _p._errore_automatico != null and _p._errore_automatico.is_inside_tree() and _p._errore_automatico.is_visible_in_tree())
	DirAccess.remove_absolute(blocco)
	var indietro: Button = null
	if _p._errore_automatico != null:
		for b: Button in _p._errore_automatico.find_children("*", "Button", true, false):
			if b.text == "Indietro":
				indietro = b
	ok("l'avviso si puo' chiudere", indietro != null)
	if indietro != null:
		indietro.pressed.emit()
	ok("chiuso l'avviso la partita e' di nuovo viva, in pausa", _p.is_processing() and _p.is_processing_input() and _tasto("Riprendi") != null)
	await _fine_prova()


## iOS dimentica le dita appoggiate senza dire che si sono alzate. Quando la pausa non si puo' aprire (l'annuncio della meta) il gesto di prima restava «preso».
func test_dita_dimenticate_quando_la_pausa_non_si_apre() -> void:
	await _in_attacco()
	var centro: Vector2 = _p.get_viewport_rect().size / 2.0
	_tocca(1, centro, true)
	ok("il dito sta mirando", _p.gesti.drag != null)
	_p.gesti.avvia_scatto(2)
	_p.sim.g.mode = "banner"
	_interrompi(false)
	_rientra(false)
	ok("durante l'annuncio la pausa non si apre", not _p.pannelli.aperto() and _p.sim.g.paused != true)
	ok("i gesti di prima sono annullati", not _p.gesti.occupato(), "drag=%s scatti=%s hold=%s" % [_p.gesti.drag, _p.gesti.scatti, _p.sim.g.hold])
	await _fine_prova()


## Un tocco che iOS si riprende arriva come un rilascio in (-1, -1): tirare giu' la tendina mentre si mira non deve lanciare il disco.
func test_tocco_ripreso_da_ios_non_lancia() -> void:
	await _in_attacco()
	var g: StatoPartita = _p.sim.g
	var centro: Vector2 = _p.get_viewport_rect().size / 2.0
	for vero in [false, true]:
		_tocca(0, centro, true)
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = centro + Vector2(-90, 0)
		_p._input(d)
		ok("la mira e' pronta", _p.gesti.drag != null and _p.gesti.drag["dir_ok"])
		_tocca(0, d.position if vero else Vector2(-1, -1), false)
		ok("un rilascio vero lancia" if vero else "un tocco ripreso dal sistema non lancia", (g.flight != null) == vero and _p.gesti.drag == null)
	await _fine_prova()


## Su iOS RESUMED manca se l'app ha gia' ripreso il fuoco: il suono e i precaricamenti ripartono lo stesso.
func test_ritorno_senza_resumed() -> void:
	var principale: int = AudioServer.get_bus_index(&"Master")
	_interrompi(true)
	ok("in secondo piano il gioco e' muto", AudioServer.is_bus_mute(principale))
	_rientra(false)
	ok("al ritorno del fuoco il suono torna", not AudioServer.is_bus_mute(principale))
	ok("e i precaricamenti ripartono", not Navigazione._in_pausa)


## Il secondo dito dimenticato da iOS teneva aperto il «contatto»: se stava fermando una lista, ogni tocco successivo veniva scartato.
func test_scorrimento_dimentica_le_dita() -> void:
	var s: Node = albero.root.get_node("Scorrimento")
	for i in 2:
		var t := InputEventScreenTouch.new()
		t.index = i
		t.pressed = true
		s._input(t)
	s._ferma = true
	_interrompi(false)
	ok("nessun dito in elenco e nessun tocco da scartare", s._dita.is_empty() and not s._contatto and not s._ferma)
	_rientra(false)


## Duello Wi-Fi: la mira e la leva non restano prese dalle dita perse.
func test_duello_wifi_lascia_i_comandi() -> void:
	var d: Control = (load("res://app/schermate/duello_wifi.gd") as GDScript).new()
	d.dito_mira = 1
	d.dito = 2
	d.leva = Vector2.ONE
	d.dita = {3: null}
	d.pressione = 5
	d.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok("mira, leva e pulsanti lasciati", d.dito_mira == -1 and d.dito == -1 and d.leva == Vector2.ZERO and d.dita.is_empty() and d.pressione == -1)
	_libera_duello(d)


func _libera_duello(d: Control) -> void:
	for c in [d.sala, d.nota, d.invito, d.pin_grande, d.manuale, d.ip_manual, d.pannello_ip, d.indirizzo, d.crea, d.entra, d.esci, d.titolo, d.ancora, d.cambio, d.stick, d.anticipa, d.mano, d.alto]:
		if is_instance_valid(c) and c.get_parent() == null:
			c.free()
	d.free()


func test_uscire_e_riprendere_in_istanti_casuali() -> void:
	await _prova(false, false)


func test_uscire_e_riprendere_con_tocchi_e_dito_ancora_giu() -> void:
	await _prova(true, false)


func test_uscire_e_riprendere_in_carriera() -> void:
	await _prova(true, true)


func test_uscire_e_riprendere_nel_torneo_con_la_difesa_manuale() -> void:
	ArchivioUt.cartella = "user://prova_pausa/"
	Torneo.percorso = ArchivioUt.cartella + "torneo.json"
	Torneo.nuovo()
	Torneo.crea(Rng.new(7), "Grem", 4, "lg", 1, 7)
	await _prova(true, false, false, true)
	Torneo.nuovo()
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_uscire_e_riprendere_durante_l_invasione_di_campo() -> void:
	_invasioni = 0
	await _prova(false, true, true)
	ok("la prova ha davvero interrotto la scena almeno una volta", _invasioni > 0, str(_invasioni))


func _prova(con_tocchi: bool, in_carriera: bool, con_invasione: bool = false, in_torneo: bool = false) -> void:
	var casuali: Array[String] = []
	for seme in 12:
		primi_passi_gia_fatti()
		PartitaApp.torneo_attivo = in_torneo
		if in_carriera:
			CarrieraApp.nuova("BFD La Fotta Offence", 1)
			PartitaApp.carriera_attiva = true
		_p = (load(Navigazione.PARTITA) as PackedScene).instantiate()
		albero.root.add_child(_p)
		await albero.process_frame
		_p.set_process(false)
		if con_invasione and _p._invasione != null:
			_p._invasione.pronto = true   # il tifoso entra in campo appena si puo' (di norma e' un'estrazione rara)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + seme
		for giro in 6:
			for i in rng.randi_range(20, 900):
				_frame()
				if con_tocchi and rng.randi() % 40 == 0:
					_dito(rng, true)
			var g: StatoPartita = _p.sim.g
			if g.mode == "over" or g.recorded:
				break
			if con_tocchi and rng.randi() % 2 == 0:
				_dito(rng, false)   # il dito e' ancora sullo schermo quando si esce
			if _p.vista.invasione != null:
				_invasioni += 1
			var prima: String = "%s (seme %d, giro %d)" % [g.mode, seme, giro]
			var sfondo: bool = (seme + giro) % 2 == 0   # uscita vera dall'app, oppure solo la tendina o il Centro di controllo
			_interrompi(sfondo)
			for i in rng.randi_range(1, 120):
				_frame()
			_rientra(sfondo)
			var b: Button = _tasto("Riprendi")
			if b == null:
				if not _p.pannelli.aperto() and g.paused != true:
					continue   # l'uscita e' avvenuta in un momento in cui la pausa non si puo' dare (annuncio della meta): la partita non si e' fermata
				casuali.append("%s: nessun pulsante Riprendi (modo dopo l'uscita: %s, pannello aperto: %s, paused=%s, tasti: %s)" % [prima, g.mode, _p.pannelli.aperto(), g.paused, _tasti()])
				continue
			b.pressed.emit()
			var firma: String = _firma()
			var mosso: bool = false
			for i in 900:
				_frame()
				if _firma() != firma:
					mosso = true
					break
			if g.paused == true or g.scheme_open or _p.pannelli.aperto() or not mosso:
				casuali.append("%s: bloccata (paused=%s scheme=%s pannello=%s mosso=%s mode=%s)" % [prima, g.paused, g.scheme_open, _p.pannelli.aperto(), mosso, g.mode])
		_p.queue_free()
		await albero.process_frame
		if in_carriera:
			CarrieraApp.chiudi()
	ok("la partita riparte sempre dopo Riprendi", casuali.is_empty(), "\n  ".join(casuali))


## «Simula» la meta in corso e si esce dall'app: la pausa non si da' (la meta si simula comunque, e' un calcolo) e alla fine il gioco torna com'era, senza pannelli ne' pausa rimaste.
func test_uscire_durante_la_simulazione_della_meta() -> void:
	primi_passi_gia_fatti()
	PartitaApp.torneo_attivo = false
	_p = (load(Navigazione.PARTITA) as PackedScene).instantiate()
	albero.root.add_child(_p)
	await albero.process_frame
	_p.set_process(false)
	_p.hud._inizia_simulazione()
	ok("la simulazione e' partita", _p.hud.simulando)
	_p._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_p._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	ok("uscendo non si apre la pausa sopra la simulazione", not _p.pannelli.aperto() and _p.sim.g.paused != true)
	var fotogrammi: int = 0
	while _p.hud.simulando and fotogrammi < 3000:
		_p._process(1.0 / 60.0)
		fotogrammi += 1
	var g: StatoPartita = _p.sim.g
	ok("la simulazione finisce da sola", not _p.hud.simulando, "dopo %d fotogrammi" % fotogrammi)
	ok("dopo la simulazione non restano pausa, schemi aperti o pannelli", g.paused != true and not g.scheme_open and (g.mode in ["ready", "play", "banner", "over", "half"]), str(g.mode))
	_p.queue_free()
	await albero.process_frame
