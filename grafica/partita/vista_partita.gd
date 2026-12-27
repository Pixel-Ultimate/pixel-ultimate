class_name VistaPartita
extends Node2D
## La vista della partita dentro il buffer a pixel (SubViewport VW x VH): campo, linee dei tagli, omini, disco, effetti, barra in alto.
## PWA: render(dt) (90-avvio/01-ciclo-principale.js). Legge lo stato della partita e non lo modifica. Per ora si ridisegna tutto a ogni fotogramma;
## gli strati trattenuti del piano (sezione 3.5) arrivano con la misura C3 sul telefono, se servono.

var sim: MatchSim
var cam: CameraPartita
var p: Pittore
var campo: DisegnoCampo
static var _obiettivo_rx: RegEx = RegEx.create_from_string("^(8|11)")   # una volta sola, non a ogni fotogramma
var omini: DisegnoOmini
var _punto_visto: float = -1.0   # il numero del punto gia' disegnato: quando cambia la fase della corsa riparte da zero (PWA: placeTeams azzera p.ph)
var effetti: Effetti = Effetti.new()
var eroi: EroiEffetti   ## fumo, onde, combo dei Superpoteri
var messaggi: MessaggiPartita
var mira: MiraDisegno
var comandi: ComandiGiocatore
## Dall'app: il gesto di mira ({o, f, dir_ok, was, x, y, fc} nel buffer) o null, l'aggancio del compagno (aimSnap) e l'elastico della difesa manuale.
var gesto_mira: Variant = null
var aggancio: Variant = null
var elastico_difesa: Variant = null
var look: Dictionary = {}
var _chiave_look: int = 0
var _sigla_mia: String
var _sigla_avversaria: String
var _squadra_look: Variant
var _avversaria_look: Variant
var _meteo_look: int = -1
var _in_partita_look: bool = false
var _impianto_look: Dictionary = {}
var _kit_ut_look: Dictionary = {}
var _kit_premi_look: Dictionary = {}
## Dall'interfaccia: {mira, ang, kind, pow, tgt} (vedi DisegnoOmini.disegna_giocatori) e se la tua squadra difende.
var ingresso: Dictionary = {}
var dt_disegno: float = 0.0
var inizio_meta: float = 12.0   ## Margine sinistro della meta in pixel logici, inclusa la zona sicura.
var sopra: Sopra
var tabellone: Tabellone
var strato_campo: StratoCampo
var _bandiere: StratoBandiere
var _gocce: StratoGocce
var strato_tagli: StratoTagli
var strato_oro: StratoOro
var strato_scenario: StratoScenario
var strato_cartelloni: StratoCartelloni
var meteo: Meteo
var strato_lato_vicino: StratoLatoVicino
var strato_lato_lontano: StratoLatoLontano
var strato_fondi: StratoFondi
var strato_replay: StratoReplay
var replay_frame: Variant = null   # {p, d, h, kind} del replay in corso (ReplayMeta.interpola) o null
var replay_etichetta: String = ""
var invasione: ScenaInvasione
## Solo lo stadio, senza giocatori, disco e barra: lo sfondo della schermata del titolo (PWA: titleBg). Si imposta prima del primo `aggiorna()`.
var solo_scenario: bool = false
var stato: StatoPartita
## Dall'app: la scena laterale a tempo in corso (Stacco.cine) o null. Con una scena si disegna solo quella (PWA: render() esce dopo drawCine).
var cine: Variant = null
## Dall'allenamento: i testi della barra in alto ([sinistra, centro]); vuoto = il punteggio e il numero della meta.
var testi_barra: Array = []
var stacchi_mobili: bool = OS.has_feature("mobile")
var _prepara_pubblico: bool = true
var barra_stacco: BarraStacco
var strato_stacco: StratoStacco
var strato_stacco_fondo: StratoStaccoFondo
var _prato_stacco: PratoStacco
var _stacco: DisegnoStacco
var _scena_stacco: Scena
var _paralleli: AtletiInParallelo = AtletiInParallelo.new()
var _cine_attivo: bool = false
var _fotogramma_budget: int = -1
var _budget_us: int = 0
const BUDGET_ZOOM_US: int = 9000   # al massimo circa 9 ms di ridisegni dovuti allo zoom in un fotogramma: gli altri strati aspettano il fotogramma dopo (uno scatto solo invece di due)
## Quanto e' costato allo script l'ultimo disegno (microsecondi): per la misura C3.
var ultimo_disegno_us: int = 0
var profila: bool = false
## Look, aggiornamento della scena laterale, omini, aggiornamento degli strati, disegno degli effetti.
var tempi_us: PackedInt64Array = PackedInt64Array([0, 0, 0, 0, 0])


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le trame del prato si ripetono (patFill)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func prepara(partita: MatchSim, camera: CameraPartita, cmd: ComandiGiocatore) -> void:
	sim = partita
	stato = partita.g
	cam = camera
	comandi = cmd
	_prepara_strati()
	strato_tagli = StratoTagli.new()
	strato_tagli.vista = self
	add_child(strato_tagli)
	omini = DisegnoOmini.new(p, cam, effetti)
	eroi = EroiEffetti.new(effetti, cam)
	strato_replay = StratoReplay.new()
	strato_replay.vista = self
	add_child(strato_replay)
	var scia: StratoScia = StratoScia.new()   # la scia del tuffo di festa: sotto i giocatori
	scia.vista = self
	add_child(scia)
	omini.esultanze.allunga_banner = comandi.allunga_banner
	var cont: Node2D = Node2D.new()   # i giocatori sopra il campo; sopra di loro la vista «sopra» (disco, effetti, mira, messaggi)
	add_child(cont)
	omini.contenitore = cont
	sopra = Sopra.new()
	sopra.vista = self
	add_child(sopra)
	tabellone = Tabellone.new()
	tabellone.vista = self
	sopra.add_child(tabellone)
	strato_stacco_fondo = StratoStaccoFondo.new()   # lo sfondo della scena laterale, sotto gli omini
	strato_stacco_fondo.visible = false
	add_child(strato_stacco_fondo)
	_prato_stacco = PratoStacco.new()
	_prato_stacco.visible = false
	add_child(_prato_stacco)
	strato_stacco = StratoStacco.new()   # la scena laterale: sopra a tutto, copre il campo (e gli altri strati si nascondono)
	strato_stacco.vista = self
	strato_stacco.visible = false
	add_child(strato_stacco)
	barra_stacco = BarraStacco.new()
	barra_stacco.visible = false
	strato_stacco.add_child(barra_stacco)
	messaggi = MessaggiPartita.new(p, cam, effetti)
	meteo = Meteo.new(p, cam)
	mira = MiraDisegno.new(p, cam)
	mira.movimento = omini.movimento


## Il titolo condivide gli strati di scenario con la partita.
func prepara_scenario(sfondo: StatoPartita, camera: CameraPartita) -> void:
	stato = sfondo
	cam = camera
	solo_scenario = true
	_prepara_strati()
	campo.senza_scritte = true


func _prepara_strati() -> void:
	p = Pittore.new(self)
	strato_campo = StratoCampo.new()
	strato_campo.vista = self
	add_child(strato_campo)
	campo = DisegnoCampo.new(Pittore.new(strato_campo), strato_campo.cam_strato)
	_bandiere = StratoBandiere.new()   # sopra il campo, sotto tutto il resto
	_bandiere.vista = self
	add_child(_bandiere)
	_gocce = StratoGocce.new()
	_gocce.vista = self
	add_child(_gocce)
	strato_scenario = StratoScenario.new()
	strato_scenario.vista = self
	add_child(strato_scenario)
	var tifosi: PubblicoGpu = PubblicoGpu.new()   # il pubblico seduto, subito dopo la scenografia
	add_child(tifosi)
	strato_scenario.gpu = tifosi
	strato_lato_vicino = StratoLatoVicino.new()   # panchine e staff: prima dei cartelloni in basso, che stanno davanti
	strato_lato_vicino.vista = self
	add_child(strato_lato_vicino)
	strato_cartelloni = StratoCartelloni.new()   # i cartelloni stanno sopra il pubblico: ne coprono i piedi
	strato_cartelloni.vista = self
	add_child(strato_cartelloni)
	strato_lato_lontano = StratoLatoLontano.new()   # telecamere davanti ai cartelloni in alto
	strato_lato_lontano.vista = self
	add_child(strato_lato_lontano)
	strato_fondi = StratoFondi.new()   # il fondo dietro le mete, dopo tutto il resto (come drawEnds)
	strato_fondi.vista = self
	add_child(strato_fondi)
	strato_oro = StratoOro.new()   # la festa dello Stadio d'Oro alle mete, sopra il campo e il bordo campo
	strato_oro.vista = self
	strato_oro.visible = false
	add_child(strato_oro)

## PWA: la chiave di matchLook: si ricalcola solo quando cambiano squadre, stadio o tempo.
func _aggiorna_look() -> void:
	var g: StatoPartita = stato
	var impianto: Dictionary = Stadio.venue_now(g)
	var uk: Dictionary = Stadio.kit_ut
	var premi: Dictionary = Stadio.kit_premi
	if _chiave_look != 0 and _squadra_look == g.my_name and _avversaria_look == g.opp_name and _meteo_look == int(g.wx) \
			and _in_partita_look == g.in_match and _impianto_look == impianto and _kit_ut_look == uk and _kit_premi_look == premi:
		return
	# Prepara le sigle col resto della grafica, prima di disegnare campo o duelli.
	if not solo_scenario:
		_sigla_mia = IdentitaClub.sigla(g.my_name if Js.vero(g.my_name) else Traduttore.tr_testo("Blu"))
		_sigla_avversaria = IdentitaClub.sigla(g.opp_name if Js.vero(g.opp_name) else Traduttore.tr_testo("Rossi"))
	_squadra_look = g.my_name
	_avversaria_look = g.opp_name
	_meteo_look = int(g.wx)
	_in_partita_look = g.in_match
	_impianto_look = impianto.duplicate(true)
	_kit_ut_look = uk.duplicate(true)
	_kit_premi_look = premi.duplicate(true)
	_chiave_look += 1
	look = Stadio.match_look(g)
	# Le bandierine possono essere disegnate anche prima dello strato del campo.
	campo.pal = look["pal"]
	campo.uni = look["uni"]


## Dal ciclo dell'app, prima del disegno: i giocatori (animazione e nodi trattenuti) si aggiornano qui, cosi' il disco trova la mano di questo
## fotogramma. aim_kind e aim_tgt sono quelli del disegno della mira del fotogramma prima, come nella PWA (drawAim viene dopo drawPlayers).
func aggiorna() -> void:
	var t0: int = Time.get_ticks_usec()
	_aggiorna_look()
	var t1: int = Time.get_ticks_usec() if profila else 0
	if profila:
		tempi_us[0] = t1 - t0
		tempi_us[2] = 0
		tempi_us[3] = 0
		tempi_us[4] = 0
	if solo_scenario:
		_aggiorna_strati()
		return
	if stacchi_mobili and _prepara_pubblico and cine == null and sim.g.opt.get("cine", false) and sim.g.in_match and cam.vw > 0:
		_prepara_stacco()
		_prepara_pubblico = _stacco.tribune.prepara_posti()
	var cine_attiva: bool = _aggiorna_cine()
	if profila:
		tempi_us[1] = Time.get_ticks_usec() - t1
	if cine_attiva:
		ultimo_disegno_us = Time.get_ticks_usec() - t0
		return
	ingresso["kind"] = mira.aim_kind
	ingresso["tgt"] = mira.aim_tgt
	var t_omini: int = Time.get_ticks_usec() if profila else 0
	if float(sim.g.point_no) != _punto_visto:
		_punto_visto = float(sim.g.point_no)
		omini.nuovo_punto()
	var in_replay: bool = replay_frame != null
	omini.disegna_giocatori(sim, dt_disegno, look, ingresso, ingresso.get("difesa", false), in_replay)
	if invasione != null and invasione.sta_lanciando() and omini.nodi.has(sim.g.holder):
		omini.nodi[sim.g.holder].hide()
	var t_strati: int = Time.get_ticks_usec() if profila else 0
	_aggiorna_strati()
	if profila:
		tempi_us[2] = t_strati - t_omini
		tempi_us[3] = Time.get_ticks_usec() - t_strati
	omini.contenitore.visible = not in_replay
	strato_tagli.visible = not in_replay
	strato_replay.visible = in_replay
	if in_replay:
		strato_replay.queue_redraw()
	if omini.VERIFICA_POSE:
		_conta_v += 1
		if _conta_v % 600 == 0:
			printerr("VERIFICA_POSE controlli %d errori %d" % [omini.verifica_controlli, omini.verifica_errori])
	ultimo_disegno_us = Time.get_ticks_usec() - t0
	if not in_replay:
		strato_tagli.queue_redraw()
	tabellone.aggiorna()
	sopra.queue_redraw()


func _aggiorna_strati() -> void:
	_bandiere.aggiorna()
	_gocce.aggiorna()
	strato_campo.aggiorna()
	strato_scenario.aggiorna()
	strato_lato_vicino.aggiorna()
	strato_cartelloni.aggiorna()
	strato_lato_lontano.aggiorna()
	strato_fondi.aggiorna()
	strato_oro.aggiorna()


## Uno strato vuole ridisegnarsi per lo zoom (costo stimato in microsecondi): si' se in questo fotogramma c'e' ancora posto (il primo passa sempre).
func posto_per_ridisegno(costo_us: int) -> bool:
	var n: int = Engine.get_process_frames()
	if n != _fotogramma_budget:
		_fotogramma_budget = n
		# Riserva quasi metà del frame al resto della partita, anche a 90 e 120 Hz.
		var fps: int = Engine.max_fps if Engine.max_fps > 0 else 120
		_budget_us = mini(BUDGET_ZOOM_US, int(540000.0 / fps)) - costo_us
		return true
	if costo_us <= _budget_us:
		_budget_us -= costo_us
		return true
	return false


## Restituisce true se la scena laterale è in corso e copre il campo.
func _aggiorna_cine() -> bool:
	var g: StatoPartita = sim.g
	var attiva: bool = cine != null and g.mode == "cine" and replay_frame == null
	if attiva != _cine_attivo:
		_cine_attivo = attiva
		for n in get_children():
			if n != strato_stacco and n != strato_stacco_fondo and n != _prato_stacco:
				(n as CanvasItem).visible = not attiva
		strato_stacco.visible = attiva
		strato_stacco_fondo.visible = attiva
		_prato_stacco.visible = attiva
		strato_stacco_fondo.azzera()
		if not attiva:
			cam.snap = true
	if not attiva:
		return false
	_prepara_stacco()
	_stacco.mobile = stacchi_mobili
	_stacco.barra_separata = stacchi_mobili and cine["timing"] and cine["phase"] == "aim" and not cine["locked"]
	barra_stacco.visible = _stacco.barra_separata
	if barra_stacco.visible:
		barra_stacco.aggiorna(cine, cam.vw, cam.vh)
	strato_stacco.queue_redraw()
	return true


func _prepara_stacco() -> void:
	var g: StatoPartita = sim.g
	if _stacco == null:
		_scena_stacco = Scena.new()
		_scena_stacco.cam = cam
		_scena_stacco.fx = effetti
		var pub: Pubblico = Pubblico.new(_scena_stacco)
		var trib: Tribune = Tribune.new(_scena_stacco, pub)
		var cart: Cartelloni = Cartelloni.new(_scena_stacco)
		_stacco = DisegnoStacco.new(p, _scena_stacco, TribuneStacco.new(_scena_stacco, pub, trib, cart), cam, effetti)
		_stacco.fornitore = _paralleli
		strato_stacco_fondo.disegno = _stacco
		_stacco.sfondo_a_parte = strato_stacco_fondo.chiedi
		_prato_stacco.disegno = _stacco
		_stacco.prato_a_parte = _prato_stacco.chiedi
	var s: Scena = _scena_stacco
	s.g = g
	s.pal = look["pal"]
	s.uni = look["uni"]
	s.v = Stadio.venue_now(g)
	s.lv = Stadio.vn_lv(s.v)
	s.wx = int(g.wx)
	s.land = str(s.v.get("land", "IT"))
	s.tick = float(g.tick)
	_stacco.g = g
	_stacco.pal = look["pal"]
	_stacco.kits = [(look["uni"][0] as Dictionary).duplicate(), (look["uni"][1] as Dictionary).duplicate()]
	for t in 2:   # divisa Oro Nero: il riflesso che scorre (la fase entra nella chiave delle immagini gia' calcolate)
		if Js.vero((_stacco.kits[t] as Dictionary).get("oro")):
			_stacco.kits[t]["lp"] = DisegnoOmini.oro_lampo(float(g.tick) * 0.8, t * 0.9)


## Disegna la scena laterale sul suo strato (dentro _draw()).
func disegna_stacco(nodo: CanvasItem) -> void:
	if cine == null or _stacco == null:
		return
	var t0: int = Time.get_ticks_usec()
	var pit: Pittore = pittore_strato(nodo)
	_scena_stacco.p = pit
	_stacco.p = pit
	_stacco.disegna(cine)
	ultimo_disegno_us += Time.get_ticks_usec() - t0


## PWA: render(dt), nello stesso ordine, diviso in strati (figli di questa vista, nell'ordine): campo trattenuto, linee dei tagli, giocatori
## trattenuti, «sopra» (disco, effetti, mira, messaggi, barra). La vista non disegna niente di suo.
func _disegna_tagli(tela: CanvasItem) -> void:
	var t0: int = Time.get_ticks_usec()
	var vero: Object = p.tela
	p.tela = tela
	mira.pal = look["pal"]
	mira.draw_routes(sim)
	p.tela = vero
	ultimo_disegno_us += Time.get_ticks_usec() - t0


## La seconda parte di render(): tutto cio' che sta sopra i giocatori. La disegna il nodo «sopra» (figlio dopo i giocatori).
func disegna_sopra(tela: CanvasItem) -> void:
	var t0: int = Time.get_ticks_usec()
	if not _font_scaldati:
		_font_scaldati = true
		_scalda_font(tela)
	var vero: Object = p.tela
	p.tela = tela
	var g: StatoPartita = sim.g
	var pal: Dictionary = look["pal"]
	var dt: float = dt_disegno
	if replay_frame != null:
		_etichetta_replay()
	else:
		omini.esultanze.sopra(p, g)   # stelline, maglia che gira e fumetto del grido (celOverlay: prima dei nomi)
		if invasione == null:
			omini.disegna_nomi(sim, ingresso)
		if invasione == null or invasione.lancio < 0:
			omini.disegna_disco(sim)
		if invasione != null:
			if invasione.sta_lanciando() and g.holder != null:
				var h: GiocatoreSim = g.holder
				var direzione: int = 1 if invasione.bersaglio_lancio().x >= h.x else -1
				omini.puppet(cam.sxw(h.x), cam.syw(h.y), look["uni"][0], DisegnoOmini.look_of(h), direzione, "throw", 0.0, 0.0, 1.0 - (invasione.t - invasione.lancio), {})
			invasione.disegna(omini, cam)
			_scritte_invasione()
	var t_effetti: int = Time.get_ticks_usec() if profila else 0
	eroi.disegna(p, sim)
	effetti.update_fx(dt)
	effetti.draw_fx(p, cam, pal)
	meteo.pal = pal
	meteo.tempo(g, omini.disc_scr)   # pioggia o neve (drawWeather)
	if profila:
		tempi_us[4] = Time.get_ticks_usec() - t_effetti
	mira.draw_aim(sim, gesto_mira, aggancio, invasione == null)
	if elastico_difesa != null and comandi.in_defense():
		mira.draw_sling(elastico_difesa[0], elastico_difesa[1], false)
	mira.draw_sprint(g)
	mira.draw_hb(sim)
	mira.draw_dive_win(g)
	mira.draw_pull(sim, comandi)
	meteo.vento(g)   # l'etichetta del vento e del tempo (drawWind)
	messaggi.disc_scr = omini.disc_scr
	messaggi.draw_toasts(g, dt, pal)
	messaggi.draw_banner(g, dt, pal, omini.last_fl)
	p.tela = vero
	ultimo_disegno_us += Time.get_ticks_usec() - t0


func _scritte_invasione() -> void:
	var c: String = "#ffd23f"
	if invasione.t < 1.2:
		for squadra in sim.t:
			for q: GiocatoreSim in squadra:
				p.ptext("!?", cam.sxw(q.x) + 8, cam.syw(q.y) - DisegnoOmini.PH - 7, {"f": "t", "c": c})
	if invasione.premio:
		ScenaInvasione.disegna_premio(p, cam)
		return
	if invasione.t >= ScenaInvasione.VIA_LIBERA:
		return
	var avviso: String = "Invasione di campo!"
	var w: int = Pittore.ptw(avviso, "t") + 12
	p.px((cam.vw - w) / 2.0, cam.bar + 5, w, 14, "#161a2b")
	p.ptext(avviso, cam.vw / 2.0, cam.bar + 8, {"f": "t", "c": c})


## PWA: drawReplay(). Fascia nera con REPLAY lampeggiante, la didascalia dell'azione e l'invito a saltare.
func _etichetta_replay() -> void:
	var blink: bool = (int(float(sim.g.tick) * 3.0) & 1) == 1
	var y: int = cam.bar + 4
	p.px(0, y, cam.vw, 18, "rgba(0,0,0,.72)")
	if blink:
		p.pring(10, y + 9, 3, 3, "#ff6b70", 3)
	p.ptext("REPLAY", 18, y + 5, {"f": "p", "a": "l", "c": "#ffffff", "o": false})
	p.ptext(replay_etichetta, cam.vw / 2.0, y + 5, {"f": "p", "c": "#ffd23f", "o": false})
	p.ptext("tocca per saltare", cam.vw - 6, y + 6, {"f": "t", "a": "r", "c": "#c2cbe6", "o": false})


## La barra nera in alto (PWA: #pt, #score e #possessionHud con 03-tema-retro.css e 27-hud-pixel.css): a sinistra la meta e il tipo di partita,
## al centro le sigle colorate con i numeri grandi e, accanto, chi ha il disco. Il pulsante di pausa appartiene all'HUD.
func _barra() -> void:
	var g: StatoPartita = sim.g
	if g.scheme_open or not (g.mode == "play" or g.mode == "banner" or g.mode == "ready"):
		return   # PWA: updateHUD nasconde tutta la barra sotto pannelli, intervallo e scene
	p.px(0, 0, cam.vw, cam.bar, "#000000")
	var scala: float = maxf(1.0, mira.pxs)
	var x: float = ceilf(inizio_meta / scala) if g.in_match else 6.0
	var y: int = int((cam.bar - 8) / 2.0)
	var pt: String = "Meta %d" % int(g.point_no)
	if g.target != Campo.MATCH_TARGET:
		pt += (" · agli " if _obiettivo_rx.search(Js.stringa(g.target)) != null else " · ai ") + Js.stringa(g.target)
	if Js.vero(g.match_label):
		pt += " · " + str(g.match_label)
	var s0: String = str(int(g.score[0]))
	var s1: String = str(int(g.score[1]))
	var fase: String = fase_possesso(g)
	var vuoto: int = maxi(2, roundi(7.0 / scala))
	if not testi_barra.is_empty():   # allenamento: al posto di sigle e punteggio quello che conta nella prova
		pt = str(testi_barra[0])
	# [testo, font, colore, larghezza minima]
	var pezzi: Array = [[_sigla_mia, "p", "#8db5ff", 0], [s0, "P", "#ffffff", 16], ["–", "p", "#c4cfda", 0],
		[s1, "P", "#ffffff", 16], [_sigla_avversaria, "p", "#ff9a9a", 0]]
	if not testi_barra.is_empty():
		pezzi = [[str(testi_barra[1]), "p", "#8db5ff", 0], [str(testi_barra[2]), "P", "#ffffff", 16], ["–", "p", "#c4cfda", 0], [str(testi_barra[3]), "P", "#ffffff", 16], [str(testi_barra[4]), "p", "#ff9a9a", 0]]
		fase = ""
	if fase != "":
		pezzi.append([fase, "t", "#b9c6dd", 0])
	var largo: int = vuoto * (pezzi.size() - 1)
	for q in pezzi:
		largo += maxi(Pittore.ptw(q[0], q[1]), int(q[3]))
	var da: int = int((cam.vw - largo) / 2.0)
	# l'etichetta di sinistra si taglia in fondo se arriverebbe sul punteggio
	var posto: int = da - int(x) - vuoto
	pt = Traduttore.campo(pt)   # prima di tagliare: una scritta tagliata non si traduce piu'
	if Pittore.ptw(pt, "t") > posto:
		while pt.length() > 1 and Pittore.ptw(pt + "…", "t") > posto:
			pt = pt.left(pt.length() - 1)
		pt += "…"
	p.ptext(pt, x, y, {"f": "t", "a": "l", "c": "#dde6f1", "o": false})
	for q in pezzi:
		var w: int = maxi(Pittore.ptw(q[0], q[1]), int(q[3]))
		p.ptext(q[0], da + w / 2.0, int((cam.bar - (16 if q[1] == "P" else 8)) / 2.0), {"f": q[1], "c": q[2], "o": false})
		da += w + vuoto


## PWA: updateHUD, la scritta accanto al punteggio: chi ha il disco durante l'azione.
static func fase_possesso(g: StatoPartita) -> String:
	if g.mode != "play" or g.drill != null:
		return ""
	var h: GiocatoreSim = g.holder
	var owner: Variant = g.flight["team"] if g.flight != null else (h.t if h != null else null)
	return "Pull" if g.pull != null else ("Attacco" if owner == g.opt.get("lato_locale", 0) else ("Difesa" if owner != null else "Disco libero"))


## Il nodo che disegna sopra i giocatori (disco, effetti, mira, messaggi): figlio della vista dopo il contenitore dei giocatori.
class Sopra:
	extends Node2D
	var vista: VistaPartita

	func _draw() -> void:
		if vista != null and vista.stato != null and not vista.look.is_empty():
			vista.disegna_sopra(self)


## Sopra i messaggi come prima. Godot conserva i comandi di disegno tra due cambi di stato.
class Tabellone:
	extends Node2D
	var vista: VistaPartita
	var _firma: Array = []

	func aggiorna() -> void:
		var g := vista.sim.g
		visible = not g.scheme_open and (g.mode == "play" or g.mode == "banner" or g.mode == "ready")
		if not visible:
			return
		var firma := [vista.cam.vw, vista.cam.bar, vista.mira.pxs, vista.inizio_meta, Traduttore.lingua,
			g.in_match, g.point_no, g.target, g.match_label, g.score[0], g.score[1], VistaPartita.fase_possesso(g),
			vista._sigla_mia, vista._sigla_avversaria]
		# L'allenamento può modificare i testi sul posto.
		firma.append_array(vista.testi_barra)
		if firma != _firma:
			_firma = firma
			queue_redraw()

	func _draw() -> void:
		if vista.solo_scenario or vista.look.is_empty():
			return
		var t0 := Time.get_ticks_usec()
		var vera := vista.p.tela
		vista.p.tela = self
		vista._barra()
		vista.p.tela = vera
		vista.ultimo_disegno_us += Time.get_ticks_usec() - t0


## Il campo come strato trattenuto (piano, sezione 3.5): disegnato in coordinate del mondo con una camera tutta sua (stessa scala, origine fissa)
## e spostato con la camera di gioco. Si ridisegna solo quando cambiano la scala (zoom), lo stadio, il lato delle mete o le bandierine che sventolano.
## Le coordinate sono le stesse della PWA (round(x*S) - CX): spostare lo strato di un numero intero di pixel da' gli stessi pixel.
class StratoCampo:
	extends Node2D
	const MARGINE_X: float = 30.0   # metri disegnati oltre le mete e oltre le linee laterali: la camera non va mai piu' in la'
	const MARGINE_Y: float = 20.0
	const SOGLIA_ZOOM: float = 0.05   # durante lo zoom non si ridisegna per variazioni di scala sotto il 5%
	const ATTESA_ZOOM: int = 5        # ne' piu' di una volta ogni ATTESA_ZOOM + 1 fotogrammi
	var vista: VistaPartita
	var cam_strato: CameraPartita = CameraPartita.new()
	var _chiave: Array = []

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le trame del prato si ripetono (patFill)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var _s_disegnata: float = 0.0
	var _attesa: int = 0
	var redraw_n: int = 0
	var redraw_us: int = 0   # per la misura: quanti ridisegni dello strato del campo e quanto sono costati

	func aggiorna() -> void:
		var cam: CameraPartita = vista.cam
		var g: StatoPartita = vista.stato
		var c: CameraPartita = cam_strato
		var in_zoom: bool = cam.z_p < 1.0 or absf(cam.dz) > 0.0005
		var cambia_scala: bool = absf(cam.s - _s_disegnata) > 1e-6
		var ridisegna: bool = false
		if cambia_scala:
			if in_zoom and _s_disegnata > 0.0 and (absf(cam.s - _s_disegnata) < SOGLIA_ZOOM * _s_disegnata or _attesa < ATTESA_ZOOM):
				_attesa += 1   # durante lo zoom il campo si ridisegna solo se la scala e' cambiata di piu' di SOGLIA_ZOOM (e al piu' ogni ATTESA_ZOOM + 1 fotogrammi): nel frattempo lo strato si adatta alla scala; a zoom fermo e' esatto
			elif vista.posto_per_ridisegno(int(redraw_us / maxi(1, redraw_n)) if redraw_n > 0 else 8000):
				ridisegna = true
		var k: Array = [vista._chiave_look, g.dir[0], vista._bandiere.attive, g.my_name, g.opp_name, g.in_match]   # le bandierine d'angolo non sono nel campo (StratoBandiere): cambiare vento non lo ridisegna
		if k != _chiave:
			_chiave = k
			ridisegna = true
		if ridisegna:
			vista.campo.prato.zoom_in_corso = in_zoom
			_attesa = 0
			_s_disegnata = cam.s
			c.s = cam.s
			c.bar = cam.bar
			c.cx = int(Js.arrotonda(-MARGINE_X * cam.s))
			c.oyi = int(Js.arrotonda(MARGINE_Y * cam.s))
			c.vw = int(ceil((Campo.FIELD_L + 2.0 * MARGINE_X) * cam.s))
			c.vh = int(ceil((Campo.FIELD_W + 2.0 * MARGINE_Y) * cam.s))
			queue_redraw()
		var r: float = cam.s / _s_disegnata
		scale = Vector2(r, r)
		position = Vector2(int(Js.arrotonda(-MARGINE_X * cam.s)) - cam.cx, cam.oyi - int(Js.arrotonda(MARGINE_Y * cam.s)))

	func _draw() -> void:
		if vista == null or vista.stato == null or vista.look.is_empty():
			return
		var t0: int = Time.get_ticks_usec()
		vista.campo.disegna(vista.stato, vista.look)
		vista.ultimo_disegno_us += Time.get_ticks_usec() - t0
		redraw_n += 1
		redraw_us += Time.get_ticks_usec() - t0


## Le bandierine d'angolo (stadi e partite importanti): sventolano, quindi si disegnano a ogni fotogramma in un nodo a parte, subito sopra il campo (PWA: cornerFlag).
class StratoBandiere:
	extends Node2D
	var vista: VistaPartita
	var attive: bool = false
	var _luogo: Dictionary

	func aggiorna() -> void:
		var g: StatoPartita = vista.stato
		var ora: bool = false
		if g.in_match and g.drill == null:
			_luogo = Stadio.venue_now(g)
			ora = Stadio.vn_lv(_luogo) >= 4 or _luogo.get("big") == true
		if ora or attive:
			queue_redraw()
		attive = ora

	func _draw() -> void:
		if not attive or vista.look.is_empty():
			return
		var g: StatoPartita = vista.stato
		var cam: CameraPartita = vista.cam
		var pit: Pittore = vista.pittore_strato(self)
		for xw in [0.0, Campo.FIELD_L]:
			for yw in [0.0, Campo.FIELD_W]:
				vista.campo.corner_flag(g, _luogo, cam.sxw(xw), cam.syw(yw), pit)


## I cerchi delle gocce nelle pozzanghere (pioggia): cambiano a ogni fotogramma, quindi stanno in un nodo a parte (le pozzanghere sono nel campo). PWA: drawPuddles.
class StratoStacco:
	extends Node2D
	var vista: VistaPartita

	func _draw() -> void:
		if vista != null and vista.stato != null:
			vista.disegna_stacco(self)


class StratoScia:
	extends Node2D
	var vista: VistaPartita
	var _attiva: bool = false

	func _process(_dt: float) -> void:
		if vista == null or vista.stato == null:
			return
		var ora: bool = vista.omini.esultanze.st != null
		if ora or _attiva:   # un ultimo disegno a fine esultanza, per cancellare la scia
			queue_redraw()
		_attiva = ora

	func _draw() -> void:
		if vista == null or vista.stato == null or vista.omini.esultanze.st == null:
			return
		vista.omini.esultanze.terreno(vista.pittore_strato(self), vista.stato)


class StratoGocce:
	extends Node2D
	var vista: VistaPartita
	var prato: PratoDettagli
	var _attive: bool = false

	func aggiorna() -> void:
		var ora: bool = int(vista.stato.wx) == 1
		if ora or _attive:
			queue_redraw()
		_attive = ora

	func _draw() -> void:
		if not _attive or vista.look.is_empty():
			return
		var g: StatoPartita = vista.stato
		if prato == null:
			prato = PratoDettagli.new(vista.pittore_strato(self), vista.cam)
		prato.p = vista.pittore_strato(self)
		prato.cam = vista.cam
		prato.pal = vista.look["pal"]
		prato.pozzanghere(g, Stadio.venue_now(g), 2)


## Le linee dei tagli: sopra il campo, sotto i giocatori.
class StratoTagli:
	extends Node2D
	var vista: VistaPartita

	func _draw() -> void:
		if vista != null and vista.stato != null and not vista.look.is_empty():
			vista._disegna_tagli(self)


var _font_scaldati: bool = false
var _pittori: Dictionary = {}


## Un Pittore che disegna su un nodo (uno per nodo, tenuto da parte).
func pittore_strato(nodo: CanvasItem) -> Pittore:
	if not _pittori.has(nodo):
		_pittori[nodo] = Pittore.new(nodo)
	return _pittori[nodo]
var _conta_v: int = 0


## Disegna una volta, fuori dallo schermo, tutti i caratteri dei quattro font a pixel: la prima volta che un carattere compare Godot ne prepara
## l'immagine, e farlo in mezzo alla partita causava i fotogrammi lenti dei primi secondi.
func _scalda_font(tela: CanvasItem) -> void:
	var testo: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzàèéìòùÀÈÉ0123456789 -–:.,!?+%/·'()"
	for f in ["t", "p", "P", "B"]:
		tela.draw_string(Pittore.font(f), Vector2(-5000, -5000), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, Pittore.FONT_PX[f], Color.WHITE)


## Il replay: gli omini e il disco registrati, disegnati al posto di quelli vivi (renderReplay della PWA).
class StratoReplay:
	extends Node2D
	var vista: VistaPartita

	func _draw() -> void:
		if vista == null or vista.replay_frame == null or vista.look.is_empty():
			return
		var t0 := Time.get_ticks_usec()
		var vero: Object = vista.p.tela
		vista.p.tela = self
		vista.omini.disegna_replay(vista.replay_frame, vista.look)
		vista.p.tela = vero
		vista.ultimo_disegno_us += Time.get_ticks_usec() - t0


class PratoStacco:
	extends Node2D
	## Conserva gli stessi comandi di disegno tra due spostamenti di un pixel.

	var disegno: DisegnoStacco
	var _dati: Array = []
	var _pittore: Pittore

	func _ready() -> void:
		_pittore = Pittore.new(self)

	func chiedi(dati: Array, scossa: Vector2) -> void:
		position = scossa
		if dati != _dati:
			_dati = dati
			queue_redraw()

	func _draw() -> void:
		if not _dati.is_empty():
			disegno.disegna_prato(_pittore, _dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5], _dati[6], _dati[7], _dati[8])
