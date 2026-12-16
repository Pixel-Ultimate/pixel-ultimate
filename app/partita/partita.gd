class_name PartitaApp
extends Control
## La partita giocata nell'app: possiede la sessione del motore (SessioneMotore), la camera, la vista a pixel e i gesti. A ogni fotogramma fa quello che
## fa frame() della PWA (90-avvio/02-audio-ciclo.js): la sessione simula, la camera segue, la vista si ridisegna. A fine partita (o uscendo dalla scena)
## chiama SessioneMotore.chiudi() (contratto C4). Per ora parte una partita di prova con rose generate (la partita veloce con le squadre vere: tappa M6).

const MISURA_FOTOGRAMMI: int = 3600   # misura C3: un minuto a 60 Hz

## Misura C3 del cancello G3: l'IA gioca da sola (G.auto) e si misura ogni fotogramma (motore, disegno, durata). Si accende prima di aprire la scena.
static var misura: bool = false
## Livello dello stadio per le prove (0-5); -1 = quello che viene dai nomi. Serve a misurare il caso peggiore (stadio grande).
static var livello_stadio: int = -1
## Partita veloce con le squadre vere (schermata di scelta): {a, b, rosa_a, rosa_b, d, len, s}; vuoto = la partita di prova con rose generate.
static var veloce: Dictionary = {}
## Il campo di allenamento (schermata «Allenamento»): {genere: «tut», «free» o la chiave di una sfida, lezione}; vuoto = niente allenamento.
static var allenamento_cfg: Dictionary = {}
## Il tuo prossimo incontro del torneo (schermata «Torneo»): vale una volta sola. Il risultato si registra nel torneo a fine partita.
static var torneo_attivo: bool = false
## La tua prossima partita di Ultimate Team (torneo contro il computer): vale una volta sola. A fine partita il risultato entra nel torneo (`UltimateTeam.record`), che si salva.
static var ut_attivo: bool = false
## Carriera: la partita che si gioca e' la ripresa di una sospesa (PWA: resumeMatch).
static var riprendi_carriera: bool = false
## La tua prossima partita di campionato (schermata della carriera): vale una volta sola. La partita si prepara con PartitaCarriera e a fine partita il risultato entra nella carriera (che si salva).
static var carriera_attiva: bool = false

var sim: MatchSim
var scossa: Scossa = Scossa.new()
var sessione: SessioneMotore
var cam: CameraPartita = CameraPartita.new()
var gesti: GestiPartita
var fisici: ComandiFisici   # tastiera e controller
var vista: VistaPartita
var viewport_gioco: SubViewport
var contenitore: SubViewportContainer
var _pxs: float = 2.0
var hud: HudPartita
var _prestazioni_mobile: PrestazioniMobile
var pannelli: PannelliPartita
## I Primi passi (solo nelle partite giocate): la logica e il suo riquadro.
var primi: PrimiPassi
## Al posto delle prove dei Primi passi, i consigli nella partita vera (fuori dalle prove di parita' con la PWA).
var consigli: ConsigliPartita
var pannello_primi: PannelloPrimi
var _guida: Control
var _spazio_primi: float = 0.0
var _imp: Node = null
var _mis: Dictionary = {}
var avvio_us: Dictionary[String, int] = {}
var motore_us: int = 0
var hud_us: int = 0
var _profila: bool = false
var _campione_veloce: bool = false
var _seme_profilazione: int = 0
var audio: ServizioAudio = null
var alle: Allenamento = null
var torneo: bool = false
var ut: bool = false
var online: bool = false   # la partita di Ultimate Team e' una sfida online (Real player o Superpoteri)
var _inizio_online: Error = OK
var _esito: EsitoPartita = EsitoPartita.new()
var _festa_mostrata: bool = false
var _coppa: Control
var _errore_automatico: PannelliPartita
var _sospesa: bool = false
var carriera: bool = false
var _invasione: InvasioneCampo
var _premio_invasione: bool = false
var _avvio_carriera: Dictionary = {}   # cio' che PartitaCarriera.avvia ha risposto, per quello che si apre prima del pull
var _coach: RiquadroAllenatore
var _fine_velo: Control
var _fine_testi: Array[Label] = []
var _fine_riprova: Button


static func configura_veloce(configurazione: Dictionary) -> void:
	veloce = configurazione
	misura = false
	livello_stadio = -1


func _ready() -> void:
	_profila = misura or Navigazione.profila
	var t0: int = Time.get_ticks_usec() if _profila else 0
	_crea_partita()
	var t1: int = _fase_avvio("partita", t0)
	ContestoTesti.dichiara(self, _al_femminile())
	_crea_vista()
	vista.profila = _profila
	if not misura and OS.has_feature("mobile"):
		_prestazioni_mobile = PrestazioniMobile.new(vista.meteo, get_node("/root/Impostazioni"))
		add_child(_prestazioni_mobile)
	if Navigazione.registra_sessione():
		vista.omini.misura_pose = MisuraPose.new()
		vista.strato_scenario.gpu.profila_costruzione = true
	var t2: int = _fase_avvio("vista_e_hud", t1)
	_crea_primi()
	if carriera and sim.g.vn is Dictionary:
		_invasione = InvasioneCampo.new(CarrieraApp.sv, sim.g.vn, str(sim.g.opp_name))
	get_viewport().size_changed.connect(_ridimensiona)
	_ridimensiona()
	cam.snap = true
	_prima_del_pull()
	if carriera and CarrieraApp.errore_salvataggio != OK:
		_avvisa_automatico()
	_fase_avvio("primi_layout_e_pull", t2)


func _fase_avvio(nome: String, inizio: int) -> int:
	if not _profila:
		return 0
	var ora: int = Time.get_ticks_usec()
	avvio_us[nome] = ora - inizio
	return ora


## PWA: le ultime righe di startMatch. Nella primissima partita della carriera gli schemi (se non partono i Primi passi);
## poi, nelle partite che contano, il cartello di presentazione. Una partita ripresa non si presenta.
func _prima_del_pull() -> void:
	if _avvio_carriera.is_empty():
		return
	if bool(_avvio_carriera["prima"]):
		if _imp == null or not RegolePwa.solo_pwa or not PrimiPassi.da_fare(bool(_imp.ottieni("suggerimenti"))):   # i consigli in partita non coprono gli schemi
			pannelli.apri_schemi(false, true)
	elif bool(_avvio_carriera["presenta"]):
		var cartello: Variant = Presentazioni.match_stakes(CarrieraApp.sv, _avvio_carriera["m"])
		if cartello != null:
			pannelli.apri_presentazione(str(sim.g.my_name), str(sim.g.opp_name), cartello)


## PWA: femNow (in partita): mai in allenamento e in Ultimate Team; in carriera conta il campionato, nella partita veloce e nel torneo la tua squadra.
func _al_femminile() -> bool:
	if alle != null or ut or misura:
		return false
	if carriera:
		return Mondo.donne_ora(CarrieraApp.sv)
	return sim.g.my_name != null and Mondo.club_donne(str(sim.g.my_name))


## Una partita di prova: due rose generate, la tua squadra la guidi tu (come startMatch con G.auto = false).
func _crea_partita() -> void:
	var t0: int = Time.get_ticks_usec() if _profila else 0
	sim = MatchSim.new()
	var seme: int = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	if misura:
		seme = 2026
	elif _profila and OS.get_cmdline_user_args().has("--seme-prova"):
		seme = 2026
	sim.rng = Rng.new(seme)   # nella misura C3 il seme e' fisso: due misure sono confrontabili
	_seme_profilazione = seme
	var g: StatoPartita = sim.g
	var imp: Node = null if misura else get_node_or_null("/root/Impostazioni")   # le scelte del giocatore: meteo e difesa valgono dall'inizio, le scene laterali dopo
	if imp != null:
		g.opt["wind"] = bool(imp.ottieni("meteo"))
		g.opt["def"] = int(imp.ottieni("difesa"))
	Stadio.kit_ut = {}
	if not misura:
		var cosmetici: Dictionary = ArchivioUt.cosmetici()
		if cosmetici.get("skin", "blu") != "blu":
			Stadio.kit_ut = Stadio.divisa_ut(cosmetici)
	Stadio.kit_premi = {} if misura else PremiApp.divisa_campo()   # la divisa Oro Nero dei sostenitori vale in tutte le modalita'
	var t1: int = _fase_avvio("motore_e_impostazioni", t0)
	if not allenamento_cfg.is_empty() and not misura:
		alle = Allenamento.new()
		alle.avvia(sim, str(allenamento_cfg["genere"]), int(allenamento_cfg.get("lezione", 0)))
		allenamento_cfg = {}   # vale una volta sola: la prossima partita non e' piu' un allenamento
		sim.ganci.drill = alle.gancio
		g.auto = false
	elif carriera_attiva and not misura and CarrieraApp.attiva():
		carriera = true
		carriera_attiva = false
		var riprende: bool = riprendi_carriera and Sospensione.valida(CarrieraApp.sv)
		riprendi_carriera = false
		var avvio: Dictionary = PartitaCarriera.avvia(CarrieraApp.sv, CarrieraApp.ctx, sim, riprende)
		carriera = bool(avvio["pronta"])
		if carriera:
			_avvio_carriera = avvio
		Sospensione.punto = null
		if carriera and riprende:
			Sospensione.riprendi(CarrieraApp.sv, sim)   # PWA: resumeMatch: punteggio, energie, statistiche, schemi e infortuni di prima
		g.auto = false
	elif ut_attivo and not misura and UtApp.caricata():
		ut = true
		ut_attivo = false
		var u: Dictionary = UtApp.ut
		var r_ut: int = mini(int(u["round"]), 5)
		var opp: Dictionary = u["opp"][r_ut] if r_ut < (u["opp"] as Array).size() else {"name": ""}
		var mia: Array = (u["col"] as Array).map(func(c: Dictionary) -> Dictionary: return EquipaggiamentoUt.eq_apply(c, u["eq"]))   # l'equipaggiamento vale solo in partita
		Stadio.kit_premi = {}   # in Ultimate Team vale la skin scelta nel Negozio
		g.opt["divisa_ut"] = true
		Stadio.kit_ut = Stadio.divisa_ut(u["eq"])
		if not UtApp.sfida.is_empty():   # Real player o Superpoteri: la squadra di un altro giocatore (PWA: uoLaunch)
			var sf: Dictionary = UtApp.sfida
			UtApp.sfida = {}
			online = true
			var onl: UtOnline = UtApp.online
			_inizio_online = onl.segna_inizio(sf["opp"])
			var eroi: Variant = null
			if Js.vero(u.get("hm")):
				eroi = {"hc": u["hc"], "hk": (u["col"] as Array).map(func(c: Dictionary) -> Variant: return c.get("hk")), "titolari": u["sel"]}
			sim.prep.avvia_ut(mia, u["sel"], sf["ros"], str(sf["opp"]["n"]), "%s · %d punti" % [onl.modo(), int(onl.p["p"])], ClassificaUt.UTO_DIFF, str(onl.p["name"]), eroi)
		else:
			sim.prep.avvia_ut(mia, u["sel"], CarteUt.ut_opp_roster(float(UltimateTeam.UT_POWERS[r_ut]), "ut|%d|%d" % [int(u["tid"]), r_ut]), str(opp["name"]), "Ultimate Team · %s" % UltimateTeam.UT_ROUNDS[r_ut], int(u["d"]))
		g.auto = false
	elif torneo_attivo and not misura and not Torneo.attuale.is_empty():
		torneo = true
		torneo_attivo = false
		g.opt["difesa_torneo"] = true
		g.opt["def"] = 1
		var a: String = Torneo.attuale["team"]
		var b: String = Torneo.avversario()
		sim.prep.avvia_veloce(a, b, SchermataPartitaVeloce.rosa(a, 9), SchermataPartitaVeloce.rosa(b, 7), int(Torneo.attuale["d"]), int(Torneo.attuale["len"]), 1, Mondo.club_mixed(a))
		g.match_label = "Torneo · " + Torneo.nome_turno((Torneo.turno_corrente() as Array).size())   # PWA: matchLabel
		g.auto = false
	elif not veloce.is_empty() and not misura:
		_campione_veloce = Navigazione.registra_sessione() and bool(ProjectSettings.get_setting("diagnostica/campione_veloce", false))
		if _campione_veloce:
			_seme_profilazione = int(ProjectSettings.get_setting("diagnostica/seme", 2026))
			sim.rng = Rng.new(_seme_profilazione)
		sim.prep.avvia_veloce(veloce["a"], veloce["b"], veloce["rosa_a"], veloce["rosa_b"], int(veloce["d"]), int(veloce["len"]), int(veloce["s"]), Mondo.club_mixed(str(veloce["a"])))
		g.match_label = "Partita veloce"
		g.auto = false
	else:
		sim.prep.prepara_test(GenerazioneRose.make_roster(64, "prova-A"), GenerazioneRose.make_roster(62, "prova-B"), {"rec": 0, "lvl": 1})
		g.auto = misura   # nella misura C3 gioca l'IA anche per te: nessun tocco serve
	if not misura:   # statistiche anonime: una partita giocata in questa modalita' (PWA: HOOKS.newMatch -> uosCount)
		var modo_stat: String = "allenam" if alle != null else ("torneo" if torneo else ("poteri" if (ut and Js.vero(UtApp.ut.get("hm"))) else ("sfide" if online else ("utteam" if ut else ("carriera" if carriera else "veloce")))))
		StatisticheAnonime.istanza.conta(modo_stat, false, int(g.opt.get("def", 0)), imp == null or bool(imp.ottieni("stacchi")))
	g.opt["cine"] = not misura and (imp == null or bool(imp.ottieni("stacchi")))   # «Salti, tuffi e replay»: acceso di serie come nella PWA; nella misura C3 resta spento (nessuno tocca la barra: le misure restano confrontabili)
	g.tick = 0.0
	if (veloce.is_empty() and alle == null and not torneo and not carriera and g.draft_eroi.is_empty()) or misura:   # la partita veloce e l'allenamento hanno gia' fatto partire il punto
		sim.schier.start_point(int(g.start_rec))
	if livello_stadio >= 0:
		g.my_name = "Pixel FC"
		g.opp_name = "Ospiti"
	Stadio.venue_now(g)   # G.vn come al primo disegno della PWA
	if livello_stadio >= 0:
		g.vn["lv"] = livello_stadio
		g.vn["tier"] = 2 if livello_stadio >= 4 else (1 if livello_stadio >= 2 else 0)
		g.vn["big"] = livello_stadio >= 4
		g.vn["fill"] = 0.85
	if _campione_veloce:
		_prepara_campione_veloce(g)
	var t2: int = _fase_avvio("rose_punto_e_stadio", t1)
	sessione = SessioneMotore.new(sim)
	var fermo: bool = Animazioni.ridotto()   # «riduci animazioni» del sistema
	sessione.imposta_riduci_animazioni(fermo)
	scossa.ridotta = fermo or (imp != null and not bool(imp.ottieni("scosse")))
	StadioOro.fermo = fermo
	sim.ganci.shake = scossa.colpo
	if not misura and imp != null and bool(imp.ottieni("vibrazione")):
		sim.ganci.vibe = func(ms: int) -> void: Input.vibrate_handheld(ms)   # PWA: HOOKS.vibe (su computer non fa niente)
	gesti = GestiPartita.new(sessione, cam)
	var scelte: Node = null if misura else get_node_or_null("/root/Impostazioni")
	if scelte != null:
		gesti.sensibilita = clampi(int(scelte.ottieni("sensibilita")), 0, GestiPartita.SL_SENS.size() - 1)
		gesti.velocita_carica = clampi(int(scelte.ottieni("carica_velocita")), 0, GestiPartita.CH_SPEEDS.size() - 1)
		gesti.rallentamento = clampi(int(scelte.ottieni("carica_rallentamento")), 0, GestiPartita.CH_SLOWS.size() - 1)
	fisici = ComandiFisici.new(sessione, gesti)
	fisici.finestra_aperta = func() -> bool: return pannelli.aperto() or (primi != null and (primi.spiega() or primi.in_attesa()))
	fisici.pausa = _tasto_pausa
	audio = null if misura else get_node_or_null("/root/Audio") as ServizioAudio   # la misura C3 non suona (i tempi restano confrontabili con le precedenti); senza l'autoload (prove da riga di comando) neppure
	if audio != null:
		sim.ganci.sfx = audio.sfx
		var venue: Dictionary = Stadio.venue_now(g)
		audio.sincronizza("match", Stadio.vn_lv(venue) if g.drill == null else 0, float(venue.get("fill", 1.0)) if g.drill == null else 1.0)
	sim.ganci.menu = func() -> void: cam.snap = true
	sim.ganci.snap = func() -> void: cam.snap = true
	sim.ganci.azzera_input = _azzera_gesti
	sessione.verso = func(q: GiocatoreSim) -> int: return int(vista.omini._a(q)["fc"]) if vista != null else 1
	_fase_avvio("sessione_comandi_e_audio", t2)


## Condizioni iniziali ripetibili per una partita veloce giocata su una build diagnostica.
func _prepara_campione_veloce(g: StatoPartita) -> void:
	var stadio: int = int(ProjectSettings.get_setting("diagnostica/stadio", -1))
	var meteo: int = int(ProjectSettings.get_setting("diagnostica/meteo", -1))
	var riempimento: int = int(ProjectSettings.get_setting("diagnostica/riempimento", -1))
	if stadio in [0, 1, 2, 3, 4, 5]:
		g.vn["lv"] = stadio
		g.vn["tier"] = 2 if stadio >= 4 else (1 if stadio >= 2 else 0)
		g.vn["big"] = stadio >= 4
	if meteo in [0, 1, 2]:
		sim.vento.set_wx(meteo)
	if riempimento >= 0:
		g.vn["fill"] = clampf(riempimento / 100.0, 0.0, 1.0)


func _crea_interfaccia() -> void:
	hud = HudPartita.new()
	hud.ses = sessione
	add_child(hud)
	if vista != null:
		vista.inizio_meta = Layout.dal_bordo("left", Layout.DISTANZA_TASTI)
	pannelli = PannelliPartita.new()
	pannelli.ses = sessione
	add_child(pannelli)
	hud.pausa_chiesta.connect(pannelli.apri_pausa)
	hud.schemi_chiesti.connect(func() -> void:
		if primi != null and primi.attivo():
			primi.evento("schemi")
		pannelli.apri_schemi(false))
	hud.cambi_chiesti.connect(func() -> void: pannelli.apri_cambi(false))
	hud.timeout_chiesto.connect(pannelli.apri_timeout)
	pannelli.esci_dalla_partita.connect(_dopo_la_partita)
	if online:
		_controlla_inizio()
	pannelli.puo_sospendere = carriera
	pannelli.schemi_carriera = carriera
	if carriera:
		pannelli.scelta_conclusa.connect(func() -> void:
			if sim.g.mode == "ready":
				Sospensione.punto = Sospensione.fotografia(CarrieraApp.sv, sim))
	pannelli.sospendi_chiesto.connect(_sospendi)
	pannelli.guida_chiesta.connect(_apri_guida)
	sim.ganci.half = pannelli.apri_intervallo
	_esito.collega(self)
	sessione.a_injury = func(lista: Array) -> void: pannelli.apri_cambi(true, lista)


func _riprova_inizio() -> void:
	Navigazione.annulla()
	_inizio_online = UtApp.online.segna_inizio(UtApp.online.opp)
	_controlla_inizio()


func _controlla_inizio() -> void:
	set_process(_inizio_online == OK)
	set_process_input(_inizio_online == OK)
	if _inizio_online == OK:
		pannelli.perdita_online = UtApp.online.perdita_abbandono()
		pannelli._chiudi()
	elif _inizio_online == ERR_FILE_CANT_READ:
		pannelli.avviso("Lettura non riuscita", "Non riesco ad aprire i dati salvati. Il file è rimasto invariato.", "Riprova", _riprova_inizio, "Indietro", _esci)
	else:
		pannelli.errore_salvataggio(_riprova_inizio, _esci)


## Il riquadro dell'allenatore, i testi della barra e il riquadro finale dell'allenamento (PWA: #coach, drHud, #drEnd).
func _crea_allenamento_ui() -> void:
	_coach = RiquadroAllenatore.new()
	_coach.visible = false
	add_child(_coach)
	_fine_velo = Control.new()
	_fine_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fine_velo.add_child(TemaPixel.velo())
	var pan: PanelContainer = TemaPixel.pannello()
	pan.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pan.custom_minimum_size = Vector2(480, 0)
	pan.position = Vector2(-240, -90)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pan.add_child(col)
	for i in 3:
		var l2: Label = TemaPixel.etichetta("", [28, 20, 17][i], [TemaPixel.ACCENT, TemaPixel.INK, TemaPixel.MUTE][i])
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l2)
		_fine_testi.append(l2)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	riga.add_theme_constant_override("separation", 10)
	_fine_riprova = TemaPixel.pulsante("Riprova", "go")
	_fine_riprova.pressed.connect(func() -> void: alle.riprova())
	riga.add_child(_fine_riprova)
	var ok: Button = TemaPixel.pulsante("OK", "go")
	ok.pressed.connect(_esci)
	riga.add_child(ok)
	col.add_child(riga)
	_fine_velo.add_child(pan)
	_fine_velo.visible = false
	add_child(_fine_velo)


func _aggiorna_allenamento() -> void:
	var q: Dictionary = alle.riquadro()
	_coach.visible = not q.is_empty() and alle.fine == null
	if _coach.visible:
		_coach.mostra([q["titolo"], q["testo"], q["nota"]], size.x)
	vista.testi_barra = alle.barra()
	var f: Variant = alle.fine
	_fine_velo.visible = f != null
	if f != null:
		_fine_testi[0].text = str(f["titolo"])
		_fine_testi[1].text = str(f["sotto"])
		_fine_testi[2].text = str(f["messaggio"])
		_fine_riprova.visible = bool(f["ripeti"])


func _crea_vista() -> void:
	var t0: int = Time.get_ticks_usec() if _profila else 0
	contenitore = SubViewportContainer.new()
	contenitore.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	contenitore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenitore)
	viewport_gioco = SubViewport.new()
	viewport_gioco.handle_input_locally = false
	contenitore.add_child(viewport_gioco)
	vista = VistaPartita.new()
	viewport_gioco.add_child(vista)
	vista.prepara(sim, cam, sessione.comandi)
	var t1: int = _fase_avvio("viewport_e_strati", t0)
	sessione.replay.cattura = func() -> Dictionary: return vista.omini.cattura(sim)
	_crea_interfaccia()
	if alle != null:
		_crea_allenamento_ui()
	sessione.a_toast = func(t: Variant = null, b: Variant = null, ex: Variant = null) -> void: vista.messaggi.toast(sim.g, vista.look.get("pal", Stadio.PAL_BASE), "" if t == null else str(t), b, ex)
	sim.ganci.band = func(txt: String, durata: float, colore: String) -> void: vista.messaggi.fascia(txt, durata, colore, vista.look.get("pal", Stadio.PAL_BASE))
	sim.ganci.floater = func(txt: String, x: float, y: float, c: String, f: String) -> void: vista.messaggi.add_floater(txt, x, y, vista.look.get("pal", {}).get(c, c), f)
	sim.ganci.hero = _eroe_trasformato
	sim.ganci.combo = _combo_riuscita
	hud.combo_mancata.connect(func() -> void: sessione.a_toast.call("Combo mancata: tocca quando l’anello arriva sul pulsante"))
	_fase_avvio("hud_e_ganci", t1)


## PWA: HOOKS.hero (superpoteri): la nuvola, la scossa, il suono e il nome dell'eroe.
func _eroe_trasformato(p: GiocatoreSim, k: String, acceso: bool) -> void:
	if sim.g.draft_eroi.is_empty():
		vista.eroi.trasformazione(sim.g, p, k, acceso)
	if not acceso:
		sim.ganci.emetti("sfx", ["poof", 0])
		return
	sim.ganci.emetti("shake", [3])
	sim.ganci.emetti("sfx", ["poof", 1])
	if k == "ghiaccio":
		vista.eroi.gelo(sim.t[1 - p.t])
	if p.t == 0 or sim.g.auto:
		sessione.a_toast.call(str(Superpoteri.HERO[k]["n"]) + "!")


## PWA: HOOKS.combo.
func _combo_riuscita(squadra: int, k: String, p: GiocatoreSim) -> void:
	vista.eroi.combo_partita(sim, squadra, k, p)
	sim.ganci.emetti("shake", [6])
	sim.ganci.emetti("sfx", ["goal"])


## I Primi passi partono nella prima partita giocata, se i Suggerimenti sono accesi (PWA: ppTick).
func _crea_primi() -> void:
	_imp = null if misura else get_node_or_null("/root/Impostazioni")
	if _imp == null or alle != null or not sim.g.draft_eroi.is_empty():
		return
	PrimiPassi.carica()
	pannello_primi = PannelloPrimi.new()
	add_child(pannello_primi)
	move_child(pannello_primi, pannelli.get_index())   # sopra l'HUD, sotto le finestre della partita
	if not RegolePwa.solo_pwa:
		consigli = ConsigliPartita.new(sessione)
		consigli.cambiato.connect(_disegna_consiglio)
		pannello_primi.spegni_chiesto.connect(consigli.spegni)
		return
	primi = PrimiPassi.new(sessione)
	primi.pulisci = func() -> void:
		_azzera_gesti()
		vista.messaggi.toasts.clear()
		vista.messaggi.floaters.clear()
		vista.messaggi.band = null
		cam.snap = true
	primi.cambiato.connect(_disegna_primi)
	pannello_primi.azione_chiesta.connect(primi.azione)
	pannello_primi.uscita_chiesta.connect(primi.chiudi.bind(true))
	pannello_primi.spazio_cambiato.connect(func(h: float) -> void:
		_spazio_primi = h
		hud.offset_bottom = -h
		_ridimensiona())
	sim.ganci.tut_ev = primi.evento


func _disegna_consiglio() -> void:
	if consigli.attuale == null:
		pannello_primi.nascondi()
		return
	_azzera_gesti()   # un gesto a meta' non riparte da solo alla ripresa
	var s: Dictionary = consigli.attuale
	pannello_primi.mostra_consiglio(str(s["t"]), str(s["x"]), "Tocca il campo per provare." if consigli.passa_il_tocco() else "Tocca lo schermo per continuare.")


func _disegna_primi() -> void:
	if primi.passo == null:
		pannello_primi.nascondi()
		return
	var barra: bool = primi.fase == "play"
	var s: Dictionary = primi.passo
	pannello_primi.mostra("Primi passi · %d di %d" % [primi.numero(), TestiManuale.passi().size()], str(s["t"]), str(s["a"] if barra else s["x"]), primi.nota,
		primi.testo_azione(), barra, _figure_serie() if str(s["id"]) == "streaks" else [])


## Le tre figure del passo «Le serie», con la tua divisa e il volto del primo dei tuoi (PWA: ppDrawStreaks).
func _figure_serie() -> Array:
	var divise: Array = vista.look.get("uni", [])
	if divise.is_empty() or sim.t[0].is_empty():
		return []
	var aspetto: Dictionary = DisegnoOmini.look_of(sim.t[0][0])
	return range(3).map(func(i: int) -> Array: return [FiguraSerie.new(i, divise[0], aspetto), FiguraSerie.NOMI[i]])


## La Guida dalla pausa: sopra il campo, alla scheda di quello che stai facendo (PWA: paHelp).
func _apri_guida() -> void:
	if is_instance_valid(_guida):
		return
	var script_guida: GDScript = load("res://app/schermate/guida.gd") as GDScript
	script_guida.set("apri_scheda", 2 if sessione.comandi.in_defense() else 1)
	_guida = script_guida.new() as Control
	_guida.set("sovrapposta", true)
	add_child(_guida)


## PWA: resize(). Circa 224 pixel di gioco in altezza, ingrandimento intero sui pixel veri dello schermo (non sulle unita' logiche di Godot,
## altrimenti si vede meno campo che nella web e i pixel vengono irregolari). `_pxs` = unita' dell'interfaccia per pixel di gioco.
func _ridimensiona() -> void:
	var sz: Vector2 = get_viewport_rect().size
	sz.y -= _spazio_primi   # la barra dei Primi passi sta sotto il campo
	var dim: Dictionary = SchermoPixel.per_riquadro(sz, get_viewport().get_final_transform().get_scale().y)
	_pxs = dim["k"]
	contenitore.stretch = false
	viewport_gioco.size = Vector2i(dim["vw"], dim["vh"])
	contenitore.size = Vector2(dim["vw"], dim["vh"])
	contenitore.scale = Vector2(_pxs, _pxs)
	cam.dimensioni(dim["vw"], dim["vh"], SchermoPixel.altezza_barra(_pxs))
	vista.mira.pxs = _pxs
	gesti.altezza_logica = sz.y
	gesti.scala_buffer = 1.0 / _pxs


func _process(delta: float) -> void:
	if sessione == null:
		return
	if hud.simulando:
		hud.avanza_simulazione()
		return
	var dt: float = minf(0.05, maxf(0.0, delta))
	if misura:
		# Delta, disegno, HUD e motore appartengono al fotogramma precedente.
		_misura(delta, motore_us)
		if not misura:
			return
	if _fotogramma_invasione(dt):
		return
	var t0: int = Time.get_ticks_usec() if _profila else 0
	if sim.g.mode == "draft" and not pannelli.aperto():
		pannelli.apri_draft()
	if primi != null:
		primi.fotogramma(not pannelli.aperto(), bool(_imp.ottieni("suggerimenti")))
	if consigli != null:
		consigli.fotogramma(not gesti.occupato() and not pannelli.aperto() and not is_instance_valid(_guida), bool(_imp.ottieni("suggerimenti")))
	if not misura:
		fisici.fotogramma(fisici.leggi_controller())
	sessione.fotogramma(dt, self)
	if carriera and not sim.g.recorded and (primi == null or not primi.attivo()):
		Sospensione.controlla_punto(CarrieraApp.sv, sim)   # PWA: capturePointCheckpoint
	if _profila:
		motore_us = Time.get_ticks_usec() - t0
	var g: StatoPartita = sim.g
	var rp: Variant = sessione.ultimo_replay
	vista.omini.esultanze.replay_on = sessione.replay.on != null
	vista.omini.esultanze.riduci_animazioni = sessione.replay.riduci_animazioni
	if rp != null:   # renderReplay: la camera segue il disco registrato
		var fr: Dictionary = sessione.replay.interpola(rp)
		vista.replay_frame = fr
		vista.replay_etichetta = str(sessione.replay.on["lab"]) if sessione.replay.on != null else ""
		cam.aggiorna(g, dt, null, [fr["d"][0], fr["d"][1]])
	else:
		vista.replay_frame = null
		cam.aggiorna(g, dt, gesti.mira_camera())
	vista.dt_disegno = dt
	vista.position = scossa.passo(dt)
	vista.cine = sessione.stacco.cine
	if _prestazioni_mobile != null:
		_prestazioni_mobile.scena_laterale(vista.cine != null)
	if alle != null:
		alle.fotogramma()
		_aggiorna_allenamento()
	_aggiorna_mira()
	var th: int = Time.get_ticks_usec() if _profila else 0
	hud.aggiorna()
	if _profila:
		hud_us = Time.get_ticks_usec() - th
	vista.aggiorna()


func _aggiorna_mira(aggancia: bool = true) -> void:
	var g: StatoPartita = sim.g
	var dr: Variant = gesti.drag
	var h: GiocatoreSim = g.holder
	vista.gesto_mira = null
	vista.aggancio = null
	if dr != null and h != null and h.t == 0 and g.flight == null:
		gesti.sync_aim_point()
		vista.gesto_mira = {"o": dr["o"] * gesti.scala_buffer, "f": dr["f"] * gesti.scala_buffer, "dir_ok": dr["dir_ok"], "was": dr["was"], "sl": dr["sl"], "x": dr["x"], "y": dr["y"], "fc": vista.omini._a(h)["fc"] if vista.omini._a(h)["fc"] != 0 else 1}
		if aggancia and dr["dir_ok"] and not g.xtr:   # aimAssist della PWA: l'aggancio del compagno si ricalcola a ogni disegno e scrive G.snapQ
			var w: Vector2 = cam.to_world(dr["x"], dr["y"])
			vista.aggancio = sim.lanci.aim_snap(h, w.x, w.y, Js.vero(g.high))
	var dd: Variant = gesti.ddrag
	vista.elastico_difesa = [dd["o"] * gesti.scala_buffer, dd["f"] * gesti.scala_buffer] if (dd != null and dd["mv"] and not dd.get("leva", false)) else null
	vista.ingresso = {"mira": dr != null and dr["dir_ok"], "ang": dr["ang"] if dr != null else 0.0, "pow": vista.mira.aim_f, "difesa": sessione.comandi.in_defense()}


## Il campo resta fermo durante la scena, incluso il conteggio dello stall.
func _fotogramma_invasione(dt: float) -> bool:
	var scena: ScenaInvasione = vista.invasione
	if scena == null:
		if _invasione == null or pannelli.aperto() or is_instance_valid(_guida) or (primi != null and primi.attivo()) or sessione.ultimo_replay != null or not _invasione.entra(sim.g):
			return false
		var h: GiocatoreSim = sim.g.holder
		scena = ScenaInvasione.new(Vector2(h.x, h.y), 1.0 if h.y < Campo.MID else -1.0)
		vista.invasione = scena
		CarrieraApp.sv.d["invasione"] = _invasione.chiave   # si scrive su disco a scena finita (un salvataggio nel primo fotogramma fermerebbe l'animazione); la pausa e la fine partita lo salvano comunque
		_invasione = null
		_azzera_gesti()
		gesti.lancio_scena = _lancio_invasione
		vista.gesto_mira = null
		vista.aggancio = null
		vista.ingresso = {}
		hud.hide()
	scena.t += dt
	if scena.impatto >= 0.0 and scena.t >= scena.impatto and not _premio_invasione:
		_premio_invasione = true
		scena.premio = PremiApp.sblocca_tifoso()
	if scena.finita():
		if CarrieraApp.salva() != OK:
			_avvisa_automatico()
		vista.invasione = null
		gesti.lancio_scena = Callable()
		gesti.tempo_scena = 0.0
		_azzera_gesti()
		sessione.comando("alto", [false])
		hud.show()
		return false
	gesti.tempo_scena = scena.t
	if scena.pronto():
		fisici.fotogramma(fisici.leggi_controller())
	elif gesti.drag != null:
		_azzera_gesti()
		sessione.comando("alto", [false])
	_aggiorna_mira(false)
	vista.dt_disegno = 0.0
	vista.aggiorna()
	return true


func _lancio_invasione(punto: Vector2, direzione: bool) -> void:
	var scena: ScenaInvasione = vista.invasione
	if scena == null or not scena.pronto() or not direzione or punto.distance_to(scena.origine_disco) < 3.5:
		return
	var piano: Dictionary = sim.lanci.plan_throw(sim.g.holder, punto.x, punto.y, sim.g.high)
	scena.lancia(Vector2(piano["tx"], piano["ty"]))


# ---------------------------------------------------------------- la fonte del fotogramma (SessioneMotore.fotogramma)

func comandi_fase(n: int) -> void:
	if n == 2:
		gesti.fase2()


func mira() -> Variant:
	var g: StatoPartita = sim.g
	return gesti.mira() if (g.mode == "play" and g.holder != null and g.holder.t == 0) else (gesti.mira() if gesti.drag != null else null)


func attesa_zoom() -> bool:
	return cam.attesa_zoom(sim.g)


# ---------------------------------------------------------------- tocchi (anche il mouse, per le prove sul computer)

func _input(evento: InputEvent) -> void:
	if hud != null and hud.simulando:
		get_viewport().set_input_as_handled()
		return
	if vista != null and vista.invasione != null and not vista.invasione.pronto():
		get_viewport().set_input_as_handled()
		return
	if consigli != null and consigli.attivo() and not pannelli.aperto() and _riprende_dal_consiglio(evento):
		return
	if evento is InputEventKey:
		if sessione != null and not (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit) and fisici.tasto(evento):   # scrivendo, i tasti sono lettere
			get_viewport().set_input_as_handled()
		return
	if sessione == null or pannelli.aperto() or (primi != null and (primi.spiega() or primi.in_attesa())):
		return
	if (evento is InputEventMouse) and evento.device == InputEvent.DEVICE_ID_EMULATION:
		return   # il clic che Godot ricava da un tocco: il tocco e' gia' stato contato (altrimenti varrebbe come un secondo dito)
	if evento is InputEventScreenTouch:
		var t: InputEventScreenTouch = evento
		if t.canceled:
			gesti.annulla(t.index)
		elif t.pressed:
			if hud.su_scatto(t.position):
				gesti.avvia_scatto(t.index)
				get_viewport().set_input_as_handled()
				return
			if hud.tocco_anticipo(t.position):
				get_viewport().set_input_as_handled()
				return
			if _su_un_pulsante(t.position):
				return   # il tocco e' su un pulsante: lo gestisce lui
			gesti.giu(t.index, t.position, hud.centro_leva(t.position))
		else:
			gesti.su(t.index, t.position)
	elif evento is InputEventScreenDrag:
		var d: InputEventScreenDrag = evento
		gesti.muovi(d.index, d.position)
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m: InputEventMouseButton = evento
		if m.pressed:
			if _su_un_pulsante(m.position):
				return
			gesti.giu(100, m.position, hud.centro_leva(m.position))
		else:
			gesti.su(100, m.position)
	elif evento is InputEventMouseMotion and ((evento as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		gesti.muovi(100, (evento as InputEventMouseMotion).position)


## Un consiglio aspetta un tocco: il primo tocco (o tasto) fa ripartire il gioco. Ritorna true se il tocco finisce qui; altrimenti prosegue
## come un tocco normale (il gesto suggerito, o un tasto dell'HUD come «Schemi»).
func _riprende_dal_consiglio(evento: InputEvent) -> bool:
	var premuto: bool = (evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed) \
		or (evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed and evento.device != InputEvent.DEVICE_ID_EMULATION) \
		or (evento is InputEventKey and (evento as InputEventKey).pressed and not (evento as InputEventKey).echo) \
		or (evento is InputEventJoypadButton and (evento as InputEventJoypadButton).pressed)
	if not premuto:
		return false
	var pos: Vector2 = (evento as InputEventScreenTouch).position if evento is InputEventScreenTouch else ((evento as InputEventMouseButton).position if evento is InputEventMouseButton else Vector2(-1, -1))
	if pannello_primi.copre(pos):
		return false   # «Niente consigli»: lo gestisce il tasto
	var passa: bool = consigli.passa_il_tocco() or _su_un_pulsante(pos)
	consigli.riprendi()
	if passa:
		return false
	get_viewport().set_input_as_handled()
	return true


## Il gesto in corso e i tasti tenuti si dimenticano (ganci.azzera_input).
func _azzera_gesti() -> void:
	gesti.azzera()
	fisici.dimentica()


## PWA: Esc o P. Toglie la pausa se e' aperta, altrimenti la mette durante il gioco.
func _tasto_pausa() -> bool:
	if vista != null and vista.invasione != null:
		return false
	if (primi != null and primi.attivo()) or is_instance_valid(_guida):
		return false
	if pannelli.in_pausa():
		pannelli.riprendi_da_pausa()
		return true
	if not pannelli.aperto() and not sim.g.scheme_open and (sim.g.mode == "play" or sim.g.mode == "ready"):
		fisici.azzera()
		pannelli.apri_pausa()
		return true
	return false


func _su_un_pulsante(pos: Vector2) -> bool:
	return hud.copre(pos) or (pannello_primi != null and pannello_primi.copre(pos))


func fase_profilazione() -> String:
	if vista.replay_frame != null:
		return "replay"
	if vista.cine != null:
		var c: Dictionary = vista.cine
		if c.timing and c.phase == "aim" and not c.locked and c.t >= c.bar0 + 0.8:
			return "barra_presa"
		return "scena_laterale"
	if cam.z_p < 1.0:
		return "zoom"
	return str(sim.g.mode)


func campiona_profilazione(campioni: Dictionary, dati: Dictionary) -> void:
	RegistrazionePrestazioni.aggiungi(campioni, "motore_script_ms", motore_us / 1000.0)
	RegistrazionePrestazioni.aggiungi(campioni, "hud_script_ms", hud_us / 1000.0)
	RegistrazionePrestazioni.aggiungi(campioni, "disegno_script_ms", vista.ultimo_disegno_us / 1000.0)
	var voci: Array[String] = ["look_ms", "cine_ms", "omini_ms", "aggiorna_strati_ms", "effetti_ms"]
	for i: int in voci.size():
		RegistrazionePrestazioni.aggiungi(campioni, voci[i], vista.tempi_us[i] / 1000.0)
	var gpu: PubblicoGpu = vista.strato_scenario.gpu
	dati["campione_veloce"] = _campione_veloce
	dati["seme_iniziale"] = _seme_profilazione
	dati["stadio"] = Stadio.vn_lv(sim.g.vn)
	dati["meteo"] = sim.g.wx
	dati["riempimento"] = sim.g.vn.get("fill")
	dati["avvio_us"] = avvio_us
	dati["pubblico"] = {"costruzioni": gpu.costruzioni, "costruzione_us": gpu.costruzione_us,
		"celle_e_posti_us": gpu.celle_e_posti_us, "invio_atlante_us": gpu.invio_atlante_us,
		"buffer_istanze_us": gpu.buffer_istanze_us, "istanze": gpu.multimesh.instance_count}
	dati["pose"] = vista.omini.misura_pose.contatori()
	dati["ridisegni"] = {
		"campo": [vista.strato_campo.redraw_n, vista.strato_campo.redraw_us],
		"scenario": [vista.strato_scenario.redraw_n, vista.strato_scenario.redraw_us],
		"cartelloni": [vista.strato_cartelloni.redraw_n, vista.strato_cartelloni.redraw_us],
		"lato_vicino": [vista.strato_lato_vicino.redraw_n, vista.strato_lato_vicino.redraw_us],
		"lato_lontano": [vista.strato_lato_lontano.redraw_n, vista.strato_lato_lontano.redraw_us],
		"fondi": [vista.strato_fondi.redraw_n, vista.strato_fondi.redraw_us],
	}


# ---------------------------------------------------------------- misura C3 (motore e grafica insieme sul telefono)

## Il delta e i costi degli script sono quelli del fotogramma appena terminato.
func _misura(delta: float, motore_us: int) -> void:
	if _mis.is_empty():
		_mis = {"n": 0, "dur": PackedFloat64Array(), "mot": PackedFloat64Array(), "gra": PackedFloat64Array(), "hud": PackedFloat64Array(), "primi": PackedFloat64Array(), "lenti": [], "t0": Time.get_ticks_msec(), "etichetta": Label.new()}
		var l: Label = _mis["etichetta"]
		l.position = Vector2(8, 34)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 4)
		add_child(l)
	var n: int = _mis["n"]
	var dur: float = delta * 1000.0
	var mot: float = motore_us / 1000.0
	var gra: float = vista.ultimo_disegno_us / 1000.0
	if n > 0 and n <= 30:
		_mis["primi"].append(dur)
	if n > 30:   # campione a regime, separato dai primi 30 fotogrammi
		_mis["dur"].append(dur)
		_mis["mot"].append(mot)
		_mis["gra"].append(gra)
		_mis["hud"].append(hud_us / 1000.0)
		if dur > 16.7:
			_mis["lenti"].append("%d: %.1f ms (motore %.1f, disegno script %.1f, HUD %.1f, modo %s)" % [n, dur, mot, gra, hud_us / 1000.0, sim.g.mode])
	_mis["n"] = n + 1
	if n % 60 == 0:
		(_mis["etichetta"] as Label).text = "Misura C3 · fotogramma %d di %d" % [n, MISURA_FOTOGRAMMI]
	if n >= MISURA_FOTOGRAMMI or sim.g.mode == "over":
		_fine_misura()


func _fine_misura() -> void:
	var d: Dictionary = CampioniPrestazioni.statistiche(_mis["dur"])
	var m: Dictionary = CampioniPrestazioni.statistiche(_mis["mot"])
	var gr: Dictionary = CampioniPrestazioni.statistiche(_mis["gra"])
	var hd: Dictionary = CampioniPrestazioni.statistiche(_mis["hud"])
	var n: int = (_mis["dur"] as PackedFloat64Array).size()
	var lenti: Array = _mis["lenti"]
	var secondi: float = (Time.get_ticks_msec() - int(_mis["t0"])) / 1000.0
	var testo: String = "Misura C3 · %s · %s · buffer %dx%d (x%d)\n%d fotogrammi a regime (%.1f s di prova)" % [
		OS.get_name(), RenderingServer.get_video_adapter_name(), cam.vw, cam.vh, _pxs, n, secondi]
	if n > 0:
		testo += " · %.1f FPS" % (1000.0 / maxf(d["media"], 0.001))
		for campione: Array in [["Fotogramma", d], ["Motore", m], ["Disegno (script)", gr], ["Interfaccia (script)", hd]]:
			var stat: Dictionary = campione[1]
			testo += "\n%s: media %.2f ms · mediana %.2f ms · p95 %.2f ms · massimo %.2f ms" % [
				campione[0], stat["media"], stat["mediana"], stat["p95"], stat["max"]]
	else:
		testo += "\nCampioni a regime non disponibili."
	testo += "\nScenografia: %d ridisegni, %.2f ms l'uno" % [vista.strato_scenario.redraw_n,
		vista.strato_scenario.redraw_us / 1000.0 / maxf(1.0, vista.strato_scenario.redraw_n)]
	testo += "\nDistribuzione del delta (ms), a regime: %s" % JSON.stringify(d)
	testo += "\nPrimi 30 intervalli (ms): %s" % JSON.stringify(CampioniPrestazioni.statistiche(_mis["primi"]))
	testo += "\nPreparazione sul thread principale (µs): %s" % JSON.stringify(avvio_us)
	testo += "\nCampo: %d ridisegni, %.2f ms l'uno" % [vista.strato_campo.redraw_n, vista.strato_campo.redraw_us / 1000.0 / maxf(1.0, vista.strato_campo.redraw_n)]
	testo += "\nCartelloni: %d ridisegni, %.2f ms l'uno" % [vista.strato_cartelloni.redraw_n, vista.strato_cartelloni.redraw_us / 1000.0 / maxf(1.0, vista.strato_cartelloni.redraw_n)]
	for nome_b in [["Lato vicino", vista.strato_lato_vicino], ["Lato lontano", vista.strato_lato_lontano], ["Fondi", vista.strato_fondi]]:
		var nb: StratoMondo = nome_b[1]
		testo += "\n%s: %d ridisegni, %.2f ms l'uno" % [nome_b[0], nb.redraw_n, nb.redraw_us / 1000.0 / maxf(1.0, nb.redraw_n)]
	var f: FileAccess = FileAccess.open("user://misura_partita.txt", FileAccess.WRITE)
	if f != null:
		f.store_string(testo + "\n" + "\n".join(lenti) + "\n")
		f.close()
	else:
		push_warning("Impossibile scrivere user://misura_partita.txt.")
	(_mis["etichetta"] as Label).text = testo
	misura = false
	set_process(false)
	if OS.get_cmdline_user_args().has("--esci"):
		get_tree().quit()


# ---------------------------------------------------------------- uscita

## PWA: bAgain: con un titolo appena conquistato, prima di tornare c'e' la festa.
func _dopo_la_partita() -> void:
	var fin: Variant = sim.g.finish
	if not _esito.salvato() or is_instance_valid(_coppa):
		return
	if carriera and sim.g.recorded and fin is Dictionary and fin.get("title") is Dictionary and not _festa_mostrata:
		_festa_mostrata = true
		var script_coppa: GDScript = load("res://interfaccia/festa/schermata_coppa.gd") as GDScript
		_coppa = script_coppa.new(FestaTitolo.prepara(CarrieraApp.sv, fin["title"])) as Control
		var strato: CanvasLayer = CanvasLayer.new()
		strato.layer = 20
		add_child(strato)
		strato.add_child(_coppa)
		_coppa.connect("chiusa", _esci)
		return
	_esci()


## PWA: suspendMatch(). La partita si salva nella carriera e si torna alla schermata principale.
func _sospendi() -> void:
	_ferma_primi()
	# Conserva l'inizio della meta finché la partita è in scena, anche se si annulla il rientro.
	if not carriera or not Sospensione.salva_da_sola(CarrieraApp.sv, sim):
		pannelli.avviso("Partita in pausa", "In questo momento non puoi sospendere la partita.", "Indietro", pannelli.ridisegna_pausa)
		return
	_salva_sospensione()


func _salva_sospensione() -> void:
	if CarrieraApp.salva() != OK:
		pannelli.errore_salvataggio(_salva_sospensione, pannelli.ridisegna_pausa)
		return
	_sospesa = true
	pannelli.avviso("Partita sospesa", "Puoi riprenderla dalla Carriera.", "Continua", _esci, "Riprendi", func() -> void:
		Navigazione.annulla()
		_sospesa = false
		pannelli.riprendi_da_pausa())
	_esci()


## Un salvataggio automatico può interrompere anche schemi, intervallo o un cambio
## obbligato. L'avviso si sovrappone senza distruggere il pannello sottostante.
func _avvisa_automatico() -> void:
	if _errore_automatico == null:
		set_process(false)
		set_process_input(false)
		_errore_automatico = PannelliPartita.new()
		add_child(_errore_automatico)
	_errore_automatico.errore_salvataggio(func() -> void:
		if CarrieraApp.salva() == OK:
			_chiudi_avviso()
		else:
			_avvisa_automatico(), _chiudi_avviso)


func _chiudi_avviso() -> void:
	_errore_automatico.queue_free()
	_errore_automatico = null
	set_process(true)
	set_process_input(true)


## Le prove lasciano il posto alla partita vera (prima di salvarla, abbandonarla o chiuderla).
func _ferma_primi() -> void:
	if primi != null:
		primi.ferma()


func _esci() -> void:
	if not Navigazione.fallita.is_connected(_rientro_fallito):
		Navigazione.fallita.connect(_rientro_fallito)
	if alle != null:
		Navigazione.apri("res://app/schermate/allenamento.tscn")
	elif ut and not (UtApp.ut["packs"] as Array).is_empty():
		Navigazione.apri("res://app/schermate/ut_pacchetto.tscn", func() -> void: UtPacchetto.indietro = UtApp.casa())
	elif ut:
		Navigazione.apri(UtApp.casa())
	elif torneo:
		Navigazione.apri("res://app/schermate/torneo.tscn")
	elif carriera:
		Navigazione.apri("res://app/schermate/carriera_home.tscn")
	else:
		Navigazione.apri("res://app/main.tscn")


func _rientro_fallito(percorso: String) -> void:
	if percorso != "res://app/main.tscn" and _esito.salvato():
		pannelli.offri_menu(Navigazione.apri.bind("res://app/main.tscn"))


var _tick_sospensione: int = -1   # il passo della partita nell'ultima sospensione scritta da _notification
func _notification(what: int) -> void:
	# la partita ti aspetta: cambi app, torni indietro o perdi il fuoco -> pausa (PWA: visibilitychange)
	var interruzione: bool = what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST
	if interruzione and sessione != null:
		_esito.proteggi_uscita()
	# FOCUS_OUT e poi PAUSED arrivano uno dopo l'altro: se la partita non e' andata avanti la sospensione e' gia' scritta, non si riscrive (un salvataggio pesa)
	if interruzione and carriera and not sim.g.recorded and not _esito.abbandonata and not _sospesa and _errore_automatico == null and sessione != null and (primi == null or not primi.attivo()) and (int(sim.g.tick) if sim.g.tick != null else -2) != _tick_sospensione:
		if Sospensione.salva_da_sola(CarrieraApp.sv, sim):   # PWA: autoSusp (visibilitychange, pagehide): se poi continui a giocare non cambia nulla
			if CarrieraApp.salva() != OK:
				_avvisa_automatico()
			else:
				_tick_sospensione = (int(sim.g.tick) if sim.g.tick != null else -2)
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if sessione != null and fisici != null:
			fisici.azzera()
		if sessione != null and pannelli != null and not hud.simulando and not pannelli.aperto() and sim.g.mode != "over":
			pannelli.apri_pausa()


func _exit_tree() -> void:
	Stadio.kit_ut = {}
	Stadio.kit_premi = {}
	_ferma_primi()
	if sessione != null:
		_esito.proteggi_uscita()
	if online:
		UtApp.online.on = false   # uscire prima della fine: il risultato non c'e', alla prossima apertura la partita conta come persa (UtOnline.regola_partita_lasciata)
	if audio != null:
		audio.ferma()
	if sessione != null:
		sessione.chiudi()   # contratto C4: la partita non resta in memoria
		sessione = null
