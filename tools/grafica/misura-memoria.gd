extends SceneTree
## Apre le stesse schermate a rotazione, con rilevazioni sempre sulla Guida.

const SCHERMATE: Array[String] = ["main", "partita_veloce", "carriera_rosa", "carriera_mercato", "torneo", "tutorial", "guida"]
const GIRI: int = 15
const PARTITA: String = "res://app/partita/partita.tscn"
const LIMITE_PARTITA: int = 54000   # fino a 15 minuti di simulazione a 60 Hz
const SCADENZA_US: int = 10000000


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	ReteApp.collegata = true
	ArchivioCarriera.cartella = "user://misura_memoria/"
	CarrieraApp.slot = 1
	CarrieraApp.ctx = CarrieraApp._nuovo_contesto()
	CarrieraApp.ctx.rng = Rng.new(2026)
	CarrieraApp.sv = AvvioCarriera.inizia("BFD La Fotta Offence", CarrieraApp.ctx, {"slot": 1})
	CarrieraApp.sv.d["diff"] = "easy"
	CarrieraApp.salva()
	PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
	var impostazioni: Node = root.get_node("Impostazioni")
	impostazioni.call("imposta", "lingua_chiedi", false)
	impostazioni.call("imposta", "stat_scelta", true)
	impostazioni.call("imposta", "statistiche", false)
	var nav: Node = root.get_node("Navigazione")
	for giro in range(1, GIRI + 1):
		for nome in SCHERMATE:
			var percorso: String = "res://app/main.tscn" if nome == "main" else "res://app/schermate/%s.tscn" % nome
			nav.call("apri", percorso)
			var scadenza: int = Time.get_ticks_usec() + SCADENZA_US
			while current_scene == null or current_scene.scene_file_path != percorso:
				if Time.get_ticks_usec() >= scadenza:
					printerr("Scena non aperta durante la misura: " + percorso)
					quit(1)
					return
				await process_frame
			for f in 12:
				await process_frame
		if giro == 1 or giro % 5 == 0:
			for f in 45:
				await process_frame
			_rileva("%d cambi" % (giro * SCHERMATE.size()), nav)
	unload_current_scene()
	for f in 45:
		await process_frame
	_rileva("senza scena", nav)
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	var complete: bool = argomenti.has("--partite-complete")
	if complete or argomenti.has("--dieci-partite"):
		var script_partita: GDScript = load("res://app/partita/partita.gd") as GDScript
		for giro: int in range(1, 11):
			nav.call("apri", PARTITA, func() -> void:
				script_partita.set("misura", true)
				script_partita.set("livello_stadio", 1 if giro % 2 == 1 else 5))
			var scadenza: int = Time.get_ticks_usec() + SCADENZA_US
			while current_scene == null or current_scene.scene_file_path != PARTITA:
				if Time.get_ticks_usec() >= scadenza:
					printerr("Partita non aperta durante la prova di memoria.")
					quit(1)
					return
				await process_frame
			if complete:
				# La configurazione C3 fissa il seme. Si toglie il limite del
				# campionatore e si lascia la partita proseguire col ciclo dell'app.
				script_partita.set("misura", false)
				if not await _gioca_fino_in_fondo(current_scene):
					printerr("Partita %d ancora in corso al limite della prova: %s %s." % [
						giro, current_scene.sim.g.mode, str(current_scene.sim.g.score)])
					quit(1)
					return
				print("PARTITA CONCLUSA %d %s" % [giro, str(current_scene.sim.g.score)])
			else:
				for f: int in 120:
					await process_frame
			_rileva("partita %d" % giro, nav)
			unload_current_scene()
			for f: int in 12:
				await process_frame
			_rileva("dopo partita %d" % giro, nav)
	quit()


func _gioca_fino_in_fondo(partita: Node) -> bool:
	var stato: StatoPartita = partita.sim.g
	var sessione: SessioneMotore = partita.sessione
	for f: int in LIMITE_PARTITA:
		if stato.mode == "over":
			return true
		if stato.mode == "half":
			partita.pannelli._chiudi()
			sessione.comando("secondo_tempo")
		elif stato.scheme_open:
			sessione.comando("cambio_automatico")
			sessione.comando("chiudi_finestra")
			partita.pannelli._chiudi()
		elif stato.paused == true:
			sessione.comando("riprendi")
			partita.pannelli._chiudi()
		await process_frame
	return stato.mode == "over"


func _rileva(etichetta: String, nav: Node) -> void:
	var lavori: Node = nav.get("lavori") if "lavori" in nav else null
	var attivi: String = str((lavori.get("_turni") as Array).size()) if lavori != null else "n/d"
	var dati: Dictionary = CampioniPrestazioni.memoria()
	dati["campione"] = etichetta
	dati["scene_in_cache"] = (nav.get("_cache") as Dictionary).size()
	dati["lavori"] = attivi
	print("MEMORIA ", JSON.stringify(dati))
