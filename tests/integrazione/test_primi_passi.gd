extends Collaudo
## I Primi passi della PWA (nel gioco li sostituiscono i consigli in partita, che qui si accendono solo per costruirli): partono nella prima partita, ogni prova si puo' superare coi comandi del giocatore, un errore fa riprovare,
## «Esci dal tutorial» e la fine delle prove rimettono la partita com'era. Poi Tutorial e Guida: capitoli, lezioni lette, schede.

const PASSO: float = 1.0 / 60.0

var _partita: PartitaApp
var _primi: PrimiPassi


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## La parte della partita che le prove non devono toccare.
func _impronta() -> String:
	var g: StatoPartita = _partita.sim.g
	var out: Array = [g.mode, g.score, g.tmo, g.poss, g.point_no, g.pull_team, g.sch, g.st, g.primi, g.paused, g.scheme_open, g.stall_t]
	for squadra in _partita.sim.t:
		for p in squadra:
			out.append([p.get_instance_id(), p.x, p.y, p.st])
	return str(out)


## Un fotogramma come PartitaApp._process, ma a passo fisso.
func _fotogramma() -> void:
	_primi.fotogramma(not _partita.pannelli.aperto(), true)
	_partita.sessione.fotogramma(PASSO, _partita)
	_partita.cam.aggiorna(_partita.sim.g, PASSO, null)   # senza, col disco in mano il campo aspetta lo zoom per sempre


## Quello che fa il giocatore in un fotogramma della prova.
func _gioca(id: String, n: int) -> void:
	var s: SessioneMotore = _partita.sessione
	var sim: MatchSim = _partita.sim
	var g: StatoPartita = sim.g
	var h: GiocatoreSim = g.holder
	var mio: bool = g.mode == "play" and h != null and h.t == 0 and g.flight == null
	match id:
		"pull":
			if n % 40 == 0:
				s.comando("pull")
		"throw", "stall":
			if mio and n % 30 == 5:
				sim.lanci.do_throw(h, sim.t[0][1].x, sim.t[0][1].y, sim.t[0][1], 0)
		"calls":
			if mio and n == 20:
				s.comando("chiamata", [sim.t[0][3].x, sim.t[0][3].y - 1.4, false])
		"alto":
			if mio and n % 30 == 5:
				var q: GiocatoreSim = sim.t[0][1]
				sim.lanci.do_throw(h, q.x, q.y, q, 1)
		"catchDive":
			var c: Variant = s.stacco.cine
			if c != null and c["phase"] == "aim" and absf(float(c["pos"]) - 0.5) <= float(c["hw"]):
				s.comando("stacco_tocco")
		"handblock":
			var w: Variant = sim.lanci.hb_window()
			if w != null and g.hb_att == null and (float(w["remain"]) - 0.12) / (float(w["tot"]) - 0.12) <= 0.05:
				s.comando("pulsante_difesa", [false])
		"defDive":
			var dw: Variant = g.dive_win
			if dw != null and not dw["done"] and float(dw["t"]) >= float(dw["tp"]) - 0.05:   # il cerchio sull'anello interno
				s.comando("pulsante_difesa", [true])
		"score":
			if mio and n % 40 == 5:
				var q: GiocatoreSim = sim.t[0][1]
				sim.lanci.do_throw(h, q.x, q.y, q, 0)
		"next":
			if n == 20:
				s.comando("timeout")
			elif n == 40:
				s.comando("fine_timeout")
		"schemi":
			if n == 20:
				_primi.evento("schemi")
				s.comando("apri_finestra")
			elif n == 40:
				s.comando("chiudi_finestra")


func test_primi_passi_in_partita() -> void:
	PrimiPassi.percorso = "user://prova_primi.json"
	Salvataggi.elimina(PrimiPassi.percorso)
	PartitaApp.veloce = {}
	_partita = (load("res://app/partita/partita.tscn") as PackedScene).instantiate() as PartitaApp
	RegolePwa.solo_pwa = true   # le prove guidate restano solo come nella PWA: nel gioco ci sono i consigli in partita (test_consigli_partita.gd)
	albero.root.add_child(_partita)
	RegolePwa.solo_pwa = false
	_partita.set_process(false)   # i fotogrammi li da' la prova, a passo fisso
	_primi = _partita.primi
	ok("la partita giocata ha i Primi passi", _primi != null)
	if _primi == null:
		_partita.queue_free()
		return
	var sim: MatchSim = _partita.sim
	var g: StatoPartita = sim.g
	g.mode = "ready"
	var prima: String = _impronta()
	var caso: int = sim.rng.stato()
	_primi.fotogramma(true, false)
	ok("coi Suggerimenti spenti non partono", not _primi.attivo())
	_primi.fotogramma(true, true)
	ok("alla prima partita si aprono a gioco fermo sul primo passo", _primi.attivo() and _primi.spiega() and g.paused == true and str(_primi.passo["id"]) == "goal" and _primi.numero() == 1)
	var superati: Array = []
	var bloccati: Array = []
	var giri: int = 0
	var voli_visti: Dictionary = {}
	while _primi.passo != null and giri < 20:
		giri += 1
		var id: String = _primi.passo["id"]
		if not _primi.ha_prova():
			_primi.azione()   # «Capito»
			superati.append(id)
			continue
		_primi.azione()   # «Prova»
		var n: int = 0
		while n < 20000 and _primi.passo != null and str(_primi.passo["id"]) == id:
			if _primi.in_attesa():
				if _primi.testo_azione() == "Avanti":
					for i in 150:
						_fotogramma()
					ok("%s aspetta Avanti dopo la riuscita" % id, _primi.passo["id"] == id and g.paused == true)
				_primi.azione()
				continue
			if g.paused != true or id == "next" or id == "schemi":
				_gioca(id, n % 600)
			_fotogramma()
			if (id == "pull" and g.pull != null) or (id == "alto" and g.flight != null):
				voli_visti[id] = not _primi.in_attesa()
			n += 1
		if _primi.passo != null and str(_primi.passo["id"]) == id:
			bloccati.append(id)
			_primi.chiudi(false)
		else:
			superati.append(id)
	ok("tutte le prove si superano coi comandi del giocatore", bloccati.is_empty() and superati.size() == TestiManuale.passi().size(), "superati %d, bloccati %s" % [superati.size(), str(bloccati)])
	ok("pull e lancio alto non si fermano con il disco ancora in volo", voli_visti.get("pull", false) and voli_visti.get("alto", false))
	ok("finiti i passi la partita torna com'era", not _primi.attivo() and _impronta() == prima and sim.rng.stato() == caso)
	ok("e non ripartono piu'", PrimiPassi.spento and not PrimiPassi.da_fare(true))
	PrimiPassi.carica()
	ok("i progressi restano sul dispositivo", PrimiPassi.spento and PrimiPassi.fatti.size() == TestiManuale.passi().size())
	# uscire a meta' di una prova
	PrimiPassi.azzera()
	g.mode = "ready"
	_primi.fotogramma(true, true)
	_primi.azione()
	_primi.azione()   # il pull in prova
	_primi.azione()   # «Salta questo passo»
	ok("«Salta questo passo» passa al successivo", str(_primi.passo["id"]) == "throw")
	_primi.azione()
	for i in 30:
		_fotogramma()
	_primi.chiudi(true)
	ok("«Esci dal tutorial» a meta' prova rimette la partita", not _primi.attivo() and _impronta() == prima and PrimiPassi.spento)
	# un errore fa riprovare dalla stessa situazione
	PrimiPassi.azzera()
	PrimiPassi.fatti = ["goal", "pull"]
	g.mode = "ready"
	_primi.fotogramma(true, true)
	_primi.azione()
	await albero.process_frame
	await albero.process_frame
	var spazio: float = _partita._spazio_primi
	var barra: Control = _partita.pannello_primi._radice
	sim.prese.turnover(1, 50.0, 18.0, null, "", 1)
	_fotogramma()
	ok("persa la prova resta in vista l’esito, senza subire mete", _primi.testo_azione() == "Riprova" and g.paused == true and g.score == [0, 0])
	await albero.process_frame
	ok("l’esito mantiene la stessa barra e la stessa inquadratura", _partita.pannello_primi._radice == barra and is_equal_approx(_partita._spazio_primi, spazio))
	_primi.azione()
	ok("«Riprova» rimette il disco al lanciatore", str(_primi.passo["id"]) == "throw" and int(g.poss) == 0 and g.holder != null)
	await albero.process_frame
	ok("durante la prova la barra stringe il campo e lascia i tocchi al campo sopra", _partita.pannello_primi.copre(Vector2(10, _partita.size.y - 2)) and not _partita.pannello_primi.copre(Vector2(10, 10)))
	_partita.queue_free()
	await albero.process_frame
	Salvataggi.elimina(PrimiPassi.percorso)
	PrimiPassi.percorso = PrimiPassi.PERCORSO
	PrimiPassi.fatti = []
	PrimiPassi.spento = false


func test_tutorial_e_guida() -> void:
	TestiManuale.percorso = "user://prova_tutorial.json"
	Salvataggi.elimina(TestiManuale.percorso)
	ok("sei capitoli, 27 lezioni, 16 passi, sette schede di Guida", TestiManuale.capitoli().size() == 6 and TestiManuale.lezioni().size() == 27 and TestiManuale.passi().size() == 16 and TestiManuale.schede_guida().size() == 7)
	var prove: Array = TestiManuale.passi().filter(func(s: Dictionary) -> bool: return s.has("a"))
	var testi_guida: String = JSON.stringify(TestiManuale.schede_guida())
	ok("la Guida spiega i replay senza suggerire la segnalazione rimossa", testi_guida.contains("Salti, tuffi e replay") and not testi_guida.contains("Segnala un problema"))
	ok("isolamento e difesa manuale si leggono senza prova", prove.size() == 11 and not prove.any(func(s: Dictionary) -> bool: return s["id"] in ["iso", "def"]))
	var t: SchermataTutorial = (load("res://app/schermate/tutorial.tscn") as PackedScene).instantiate() as SchermataTutorial
	albero.root.add_child(t)
	await albero.process_frame
	var male: Array = []
	for x in TestiManuale.lezioni():
		t.mostra(x["c"]["id"], x["l"]["id"])
		if t.lezione != x["l"]["id"]:
			male.append(x["l"]["id"])
	ok("ogni lezione si apre", male.is_empty(), str(male))
	TestiManuale.carica()
	uguale("le lezioni aperte risultano lette", 27, TestiManuale.lette.size())
	t.mostra("inesistente", "x")
	ok("un capitolo che non c'e' porta all'indice", t.capitolo == "" and t.lezione == "")
	TestiManuale.azzera()
	uguale("«Azzera i progressi» le dimentica", 0, TestiManuale.lette.size())
	t.queue_free()
	var senza_marche: bool = true
	for scheda in TestiManuale.schede_guida():
		for voce in scheda["v"]:
			var b: String = TestiManuale.bbcode(str(voce["x"]))
			senza_marche = senza_marche and not b.contains("<span") and not b.contains("</")
	ok("nella Guida non resta HTML", senza_marche)
	var guida: SchermataGuida = SchermataGuida.new()
	guida.sovrapposta = true
	albero.root.add_child(guida)
	await albero.process_frame
	for i in 7:
		guida.mostra(i)
	ok("la Guida sopra la partita mostra sei schede (senza «Inizio») e «Chiudi»", guida.scheda == 6 and guida._schede.filter(func(b: Button) -> bool: return b.visible).size() == 6 and guida.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Chiudi"))
	guida.queue_free()
	await albero.process_frame
	Salvataggi.elimina(TestiManuale.percorso)
	TestiManuale.percorso = TestiManuale.PERCORSO


## PWA: lgRuns / LANG_BLK. I paragrafi con grassetti sono voci a se' del dizionario: senza, restavano in italiano.
func test_paragrafi_con_grassetti_tradotti() -> void:
	var originale: String = "<b>Handler</b> lancia, <b>Cutter</b> taglia e riceve, <b>Defender</b> difende."
	var prima: String = Traduttore.lingua
	ServizioLingua.applica("de")
	var r: RichTextLabel = TestiManuale.testo_ricco(originale, 18, TemaPixel.INK, "• ")
	ok("in tedesco il paragrafo e' tradotto e tiene i grassetti", r.text.begins_with("• Der [b]Handler[/b]"), r.text)
	r.free()
	ServizioLingua.applica("it")
	r = TestiManuale.testo_ricco(originale)
	ok("in italiano resta com'e'", r.text.begins_with("[b]Handler[/b] lancia"), r.text)
	r.free()
	ServizioLingua.applica(prima)


func test_consigli_e_monete_nelle_tre_lingue() -> void:
	var prima: String = Traduttore.lingua
	var tutorial: SchermataTutorial = SchermataTutorial.new()
	for codice in ServizioLingua.COLONNE:
		ServizioLingua.applica(codice)
		var errori: Array[String] = []
		for voce in TestiManuale.lezioni():
			var lezione: Dictionary = voce["l"]
			if not lezione.has("tip"):
				continue
			var r: RichTextLabel = tutorial._trucco(lezione["tip"])
			if r.text.contains(lezione["tip"]) or not r.text.contains("[b]") or r.text.contains("<span"):
				errori.append(lezione["id"])
			r.free()
		ok("%s: i consigli del tutorial sono tradotti, anche quelli con il titolo incluso" % codice, errori.is_empty(), str(errori))
		var intro: RichTextLabel = TestiManuale.testo_ricco("Ogni schermata ha la stessa cornice: in alto stemma, crediti, Posta e Menu; a sinistra la colonna con le sei sezioni.")
		ok("%s: la moneta resta un’icona anche nel tutorial tradotto" % codice, intro.text.contains(TraduzioneGioco.MONETA) and not intro.text.contains("Ogni schermata") and not intro.text.contains("<span"), intro.text)
		intro.free()
	tutorial.free()
	ServizioLingua.applica(prima)
