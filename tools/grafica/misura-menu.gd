extends SceneTree
## Misura da riga di comando, con renderer attivo e una cartella dati temporanea.
## Il caricamento sincrono di riferimento si usa solo nel checkout privo di Navigazione.

const FOTOGRAMMI: int = 180
const SCADENZA: int = 600
const ASSESTAMENTO: int = 30
const FREDDO_E_RITORNI: int = 4

var _pronta: int = 0
var _approfondita: bool = false
var _nav: Node


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	if argomenti.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Indicare una schermata dopo -- e avviare Godot con un renderer.")
		quit(1)
		return
	var menu: String = argomenti[0]
	_nav = root.get_node_or_null("Navigazione")
	_approfondita = argomenti.has("--profila-prestazioni")
	var giri: int = maxi(1, _opzione("giri", FREDDO_E_RITORNI))
	var fotogrammi: int = clampi(_opzione("fotogrammi", FOTOGRAMMI), 1, SCADENZA)
	if _approfondita:
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if menu == "partita":
		PubblicoGpu.attivo = not argomenti.has("--pubblico-diretto")
		await _misura_c3(giri, fotogrammi, _opzione("stadio", 5), _opzione("meteo", -1), _opzione("riempimento", -1))
		return
	ReteApp.collegata = true
	var impostazioni: Node = root.get_node("Impostazioni")
	impostazioni.set("primo_avvio", false)
	impostazioni.call("imposta", "lingua_chiedi", false)
	impostazioni.call("imposta", "stat_scelta", true)
	impostazioni.call("imposta", "statistiche", false)
	impostazioni.call("imposta", "suggerimenti", false)
	if menu.begins_with("carriera_"):
		ArchivioCarriera.cartella = "user://misura_menu/"
		CarrieraApp.slot = 1
		CarrieraApp.ctx = CarrieraApp._nuovo_contesto()
		CarrieraApp.ctx.rng = Rng.new(2026)
		CarrieraApp.sv = AvvioCarriera.inizia("BFD La Fotta Offence", CarrieraApp.ctx, {"slot": 1})
		CarrieraApp.sv.d["diff"] = "easy"
		CarrieraApp.salva()
		PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
		Sponsor.sp_choose(CarrieraApp.sv, 1)
		for avviso: Dictionary in CarrieraApp.sv.d.get("alerts", []):
			avviso["sh"] = true
	var percorso: String = "res://app/main.tscn" if menu == "main" else "res://app/schermate/%s.tscn" % menu
	if not ResourceLoader.exists(percorso, "PackedScene"):
		printerr("Scena non trovata: " + percorso)
		quit(1)
		return
	scene_changed.connect(func() -> void: _pronta = Time.get_ticks_usec())
	var servizio: Node = _nav
	for giro in giri:
		await RenderingServer.frame_post_draw
		var inizio: int = Time.get_ticks_usec()
		var precedente: int = inizio
		var primo: int = 0
		var interattiva: int = 0
		var caricamento: int = 0
		var istanza: int = 0
		var misure: Dictionary = {}
		_pronta = 0
		if _approfondita and servizio != null:
			servizio.lavori.statistiche.clear()
		if servizio == null:
			var scena: PackedScene = load(percorso) as PackedScene
			caricamento = Time.get_ticks_usec() - inizio
			var ora: int = Time.get_ticks_usec()
			change_scene_to_packed(scena)
			istanza = Time.get_ticks_usec() - ora
		else:
			servizio.call("apri", percorso)
		var completa: int = 0
		var stabile: int = 0
		var frame_completa: int = -1
		var lavori: Array[Node] = []
		for f in SCADENZA:
			await RenderingServer.frame_post_draw
			var ora: int = Time.get_ticks_usec()
			_aggiungi(misure, "intervalli_ms", (ora - precedente) / 1000.0)
			if _approfondita:
				_campiona_renderer(misure)
			precedente = ora
			if _pronta > 0 and primo == 0:
				primo = ora
				for n: Node in current_scene.get_children():
					if n.has_signal("completata"):
						lavori.append(n)
			if primo == 0:
				continue
			if interattiva == 0 and _comandi(current_scene, menu):
				interattiva = ora
				if menu == "partita_veloce" and argomenti.has("--avvio-immediato"):
					print("GIOCA ABILITATO %.1f ms" % ((ora - inizio) / 1000.0))
					quit(await _avvia_partita(fotogrammi if _approfondita else 0))
					return
			if interattiva > 0 and completa == 0 and _finita(current_scene, lavori, menu):
				completa = ora
				frame_completa = f
			if frame_completa >= 0 and f - frame_completa >= ASSESTAMENTO and stabile == 0:
				stabile = ora
			if f >= fotogrammi - 1 and stabile != 0:
				break
		if primo == 0:
			printerr("Scena non aperta durante la misura: " + percorso)
			quit(1)
			return
		var attesa_processo: int = 0
		if servizio != null:
			var tempi: Dictionary = servizio.get("ultimi_tempi")
			caricamento = tempi.get("attesa_risorse_us", 0)
			istanza = tempi.get("istanza_us", 0)
			attesa_processo = tempi.get("richiesta_risorse_us", 0)
		var tempi_menu: Dictionary = {
			"menu": menu, "giro": giro, "invio_ms": attesa_processo / 1000.0, "risorsa_e_attesa_ms": caricamento / 1000.0,
			"cambio_packed_ms": istanza / 1000.0, "pronta_ms": (_pronta - inizio) / 1000.0,
			"visibile_ms": (primo - inizio) / 1000.0,
			"interattiva_ms": (interattiva - inizio) / 1000.0 if interattiva > 0 else null,
			"completa_ms": (completa - inizio) / 1000.0 if completa > 0 else null,
			"stabile_ms": (stabile - inizio) / 1000.0 if stabile > 0 else null,
			"misure": _riassunto(misure), "memoria": CampioniPrestazioni.memoria(),
		}
		if _approfondita and servizio != null:
			tempi_menu["navigazione"] = servizio.ultimi_tempi
			tempi_menu["lavori_in_attesa"] = servizio.lavori.get("_turni")
			print("LAVORI ", JSON.stringify(servizio.lavori.statistiche))
		print("MENU ", JSON.stringify(tempi_menu))
		if menu == "main":
			await _misura_altro(giro)
		var partite: int = _opzione("partite", int(argomenti.has("--avvio")))
		if menu == "partita_veloce" and giro < partite and interattiva > 0:
			var esito: int = await _avvia_partita(fotogrammi if _approfondita else 0)
			if esito != 0:
				quit(esito)
				return
		unload_current_scene()
		await process_frame
	quit()


func _misura_altro(giro: int) -> void:
	var pulsante: Button = current_scene.find_child("altro", true, false) as Button
	var menu: Control = current_scene.find_child("menu_altro", true, false) as Control
	if pulsante == null or menu == null or menu.visible:
		return
	var inizio: int = Time.get_ticks_usec()
	pulsante.pressed.emit()
	await RenderingServer.frame_post_draw
	if menu.is_visible_in_tree():
		print("ALTRO ", JSON.stringify({"giro": giro, "visibile_ms": (Time.get_ticks_usec() - inizio) / 1000.0}))


func _avvia_partita(fotogrammi: int) -> int:
	var gioca: Button = current_scene.find_child("gioca", true, false) as Button
	var istante: int = Time.get_ticks_usec()
	gioca.pressed.emit()
	return await _attendi_partita(istante, fotogrammi)


func _attendi_partita(istante: int, fotogrammi: int) -> int:
	for i in SCADENZA:
		await RenderingServer.frame_post_draw
		if current_scene != null and current_scene.scene_file_path == "res://app/partita/partita.tscn":
			var prima: int = Time.get_ticks_usec()
			print("AVVIO PARTITA %.1f ms" % ((prima - istante) / 1000.0))
			if fotogrammi > 0:
				await _campiona_partita(current_scene, fotogrammi, prima)
			return 0
	printerr("La partita non si è aperta durante la misura.")
	return 1


## Elementi principali delle fixture. Controlla che il tasto sia presente,
## visibile e abilitato, e che le liste abbiano già una prima scelta.
func _comandi(scena: Node, menu: String) -> bool:
	if scena.has_method("finestra_aperta") and scena.call("finestra_aperta"):
		return false
	match menu:
		"partita_veloce":
			return _tasto(scena, "gioca") and _tasto(scena, "scegli_a")
		"carriera_mercato":
			return _tasto(scena, "solo_possibili") and _tasto(scena, "dettagli")
		"carriera_rosa":
			return _tasto(scena, "carta*")
		"carriera_campionato":
			return _tasto(scena, "linguetta_*")
		"carriera_club":
			return _tasto(scena, "info_*")
		"carriera_home":
			return _tasto(scena, "gioca")
		"torneo":
			return _tasto(scena, "crea")
		"ut_modalita":
			return _tasto(scena, "mod_computer") and _tasto(scena, "mod_online")
		"guida":
			return scena.get("_lista").get_child_count() > 0 and scena.get("_schede").size() > 0
		"tutorial":
			return _tasto(scena, "capitolo_*")
		"main":
			return scena.get_node_or_null("scelta_lingua") == null and _tasto(scena, "altro")
	return false


func _tasto(scena: Node, nome: String) -> bool:
	var b: BaseButton = scena.find_child(nome, true, false) as BaseButton
	return b != null and b.is_visible_in_tree() and not b.disabled


func _finita(scena: Node, lavori: Array[Node], menu: String) -> bool:
	for lavoro: Node in lavori:
		if bool(lavoro.call("in_corso")) if lavoro.has_method("in_corso") else lavoro.is_processing():
			return false
	if menu == "torneo":
		return scena.get("_senza_forza").is_empty()
	if menu == "ut_modalita":
		return CarteUt.pronto()
	return true


func _opzione(nome: String, predefinito: int) -> int:
	var prefisso: String = "--" + nome + "="
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefisso) and a.trim_prefix(prefisso).is_valid_int():
			return a.trim_prefix(prefisso).to_int()
	return predefinito


func _misura_c3(giri: int, fotogrammi: int, livello: int, meteo: int, riempimento: int) -> void:
	if meteo in [0, 1, 2] or riempimento >= 0:
		scene_changed.connect(func() -> void:
			var stato: StatoPartita = current_scene.sim.g
			if meteo in [0, 1, 2]:
				stato.wx = meteo
			if riempimento >= 0:
				stato.vn["fill"] = clampf(riempimento / 100.0, 0.0, 1.0))
	for giro: int in giri:
		await RenderingServer.frame_post_draw
		var istante: int = Time.get_ticks_usec()
		_nav.call("apri", "res://app/partita/partita.tscn", func() -> void:
			var script_partita: GDScript = load("res://app/partita/partita.gd") as GDScript
			script_partita.set("misura", true)
			script_partita.set("livello_stadio", clampi(livello, 0, 5)))
		var esito: int = await _attendi_partita(istante, fotogrammi)
		if esito != 0:
			quit(esito)
			return
		unload_current_scene()
		await process_frame
	quit()


func _campiona_partita(partita: Node, fotogrammi: int, prima: int) -> void:
	var vp: RID = partita.viewport_gioco.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var misure: Dictionary = {}
	var primi: Dictionary = {}
	var precedente: int = prima
	var voci: Array[String] = ["look_ms", "cine_ms", "omini_ms", "aggiorna_strati_ms", "effetti_ms"]
	for f: int in fotogrammi:
		await RenderingServer.frame_post_draw
		var ora: int = Time.get_ticks_usec()
		var campione: Dictionary = primi if f < 30 else misure
		_aggiungi(campione, "intervalli_ms", (ora - precedente) / 1000.0)
		precedente = ora
		_aggiungi(campione, "motore_script_ms", partita.motore_us / 1000.0)
		_aggiungi(campione, "hud_script_ms", partita.hud_us / 1000.0)
		_aggiungi(campione, "disegno_script_ms", partita.vista.ultimo_disegno_us / 1000.0)
		for i: int in voci.size():
			_aggiungi(campione, voci[i], partita.vista.tempi_us[i] / 1000.0)
		_campiona_renderer(campione, vp)
	print("PARTITA ", JSON.stringify({
		"navigazione": _nav.get("ultimi_tempi"), "avvio_us": partita.avvio_us,
		"squadre": [partita.sim.g.my_name, partita.sim.g.opp_name], "meteo": partita.sim.g.wx,
		"stadio": Stadio.vn_lv(partita.sim.g.vn), "riempimento": partita.sim.g.vn.get("fill"),
		"inizio": _riassunto(primi), "regime": _riassunto(misure), "memoria": CampioniPrestazioni.memoria(),
		"pubblico": {"costruzioni": partita.vista.strato_scenario.gpu.costruzioni,
			"costruzione_us": partita.vista.strato_scenario.gpu.costruzione_us},
	}))


func _campiona_renderer(misure: Dictionary, campo: RID = RID()) -> void:
	_aggiungi(misure, "processo_godot_ms", 1000.0 * Performance.get_monitor(Performance.TIME_PROCESS))
	_aggiungi(misure, "draw_calls", float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	_campiona_viewport(misure, root.get_viewport_rid(), "finestra")
	if campo.is_valid():
		_campiona_viewport(misure, campo, "campo")


func _campiona_viewport(misure: Dictionary, viewport: RID, nome: String) -> void:
	var cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(viewport)
	var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	if cpu > 0.0:
		_aggiungi(misure, nome + "_renderer_cpu_ms", cpu)
	if gpu > 0.0:
		_aggiungi(misure, nome + "_renderer_gpu_ms", gpu)


func _aggiungi(misure: Dictionary, nome: String, valore: float) -> void:
	if not misure.has(nome):
		misure[nome] = PackedFloat64Array()
	misure[nome].append(valore)


func _riassunto(misure: Dictionary) -> Dictionary:
	var risultato: Dictionary = {}
	for nome: String in misure:
		risultato[nome] = CampioniPrestazioni.statistiche(misure[nome])
	var intervalli: Dictionary = risultato.get("intervalli_ms", {})
	if intervalli.get("media", 0.0) > 0.0:
		risultato["fps"] = 1000.0 / float(intervalli["media"])
	return risultato
