extends SceneTree
## Misura l'apertura di tre partite consecutive con i pulsanti dell'app.
## Il primo frame di partita è la fine del primo disegno dopo scene_changed.

const VELOCE: String = "res://app/schermate/partita_veloce.tscn"
const CARRIERA: String = "res://app/schermate/carriera_home.tscn"
const TITOLO: String = "res://app/main.tscn"
const PARTITA: String = "res://app/partita/partita.tscn"
const SCADENZA_US: int = 15000000

var _nav: Node
var _headless: bool


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	if not OS.is_debug_build():
		quit(1)
		return
	_nav = root.get_node("Navigazione")
	_headless = DisplayServer.get_name() == "headless"
	var imp: Node = root.get_node("Impostazioni")
	imp.set("percorso", "user://misura_accesso/impostazioni.json")
	ReteApp.collegata = true
	imp.set("primo_avvio", false)
	imp.call("imposta", "lingua_chiedi", false)
	imp.call("imposta", "stat_scelta", true)
	imp.call("imposta", "statistiche", false)
	imp.call("imposta", "suggerimenti", false)
	var carriera: bool = OS.get_cmdline_user_args().has("--carriera")
	var menu: String = CARRIERA if carriera else VELOCE
	if carriera:
		ArchivioCarriera.cartella = "user://misura_accesso/"
		CarrieraApp.slot = 1
		CarrieraApp.ctx = CarrieraApp._nuovo_contesto()
		CarrieraApp.ctx.rng = Rng.new(2026)
		CarrieraApp.sv = AvvioCarriera.inizia("BFD La Fotta Offence", CarrieraApp.ctx, {"slot": 1})
		CarrieraApp.sv.d["diff"] = "easy"
		PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
		Sponsor.sp_choose(CarrieraApp.sv, 1)
		for avviso: Dictionary in CarrieraApp.sv.d.get("alerts", []):
			avviso["sh"] = true
	var attesa: float = 0.0 if OS.get_cmdline_user_args().has("--immediato") else 1.5
	if not await _apri(TITOLO):
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--attendi-titolo"):
		await create_timer(3.0).timeout
	for giro in range(1, 4):
		var inizio: int = Time.get_ticks_usec()
		if not await _apri(menu):
			quit(1)
			return
		var tasto: BaseButton = await _comando()
		if tasto == null:
			printerr("Gioca non disponibile.")
			quit(1)
			return
		var pronto: int = Time.get_ticks_usec()
		if attesa > 0.0:
			await create_timer(attesa).timeout
		var clic: int = Time.get_ticks_usec()
		tasto.pressed.emit()
		if not await _attendi(PARTITA):
			quit(1)
			return
		var partita: int = Time.get_ticks_usec()
		var squadre: Array = current_scene.get("sim").get("t")
		if squadre.size() != 2 or squadre[0].size() != 7 or squadre[1].size() != 7:
			printerr("La partita è aperta, ma le due formazioni non sono in campo.")
			quit(1)
			return
		var tempi: Dictionary = _nav.get("ultimi_tempi")
		print("ACCESSO %d menu=%.1f partita=%.1f risorse=%.1f invio=%.1f nodi=%d risorse_attive=%d heap_kib=%d" % [
			giro, (pronto - inizio) / 1000.0, (partita - clic) / 1000.0,
			int(tempi.get("attesa_risorse_us", 0)) / 1000.0, int(tempi.get("richiesta_risorse_us", 0)) / 1000.0,
			get_node_count(), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), OS.get_static_memory_usage() / 1024])
		for i in 12:
			await process_frame
		if not await _apri(TITOLO):
			quit(1)
			return
		print("RITORNO %d oggetti=%d heap_kib=%d" % [
			giro, int(Performance.get_monitor(Performance.OBJECT_COUNT)), OS.get_static_memory_usage() / 1024])
	# Al terzo ritorno è appena ripartita la musica del titolo. Lascia che il
	# mixer completi la dissolvenza prima di chiudere il processo di misura.
	root.get_node("Audio").call("sincronizza", "none")
	await create_timer(1.0).timeout
	quit()


func _apri(percorso: String) -> bool:
	_nav.call("apri", percorso)
	return await _attendi(percorso)


func _attendi(percorso: String) -> bool:
	var scadenza: int = Time.get_ticks_usec() + SCADENZA_US
	while Time.get_ticks_usec() < scadenza:
		await _fotogramma()
		if current_scene != null and current_scene.scene_file_path == percorso:
			return true
	printerr("Scena non aperta durante la misura: " + percorso)
	return false


func _comando() -> BaseButton:
	var scadenza: int = Time.get_ticks_usec() + SCADENZA_US
	while Time.get_ticks_usec() < scadenza:
		var tasto: BaseButton = current_scene.find_child("gioca", true, false) as BaseButton
		if tasto != null and tasto.is_visible_in_tree() and not tasto.disabled and not current_scene.call("finestra_aperta"):
			return tasto
		await _fotogramma()
	return null


func _fotogramma() -> void:
	if _headless:
		await process_frame
	else:
		await RenderingServer.frame_post_draw
