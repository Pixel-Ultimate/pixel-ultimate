extends SceneTree
## Costo degli script di disegno di salti e tuffi, esclusi GPU, attesa dello schermo e input.
## godot --headless --path . --fixed-fps 60 --script res://tools/grafica/misura-stacchi.gd
## Aggiungere -- --mobile per usare il disegno dei telefoni anche su PC. Con --mobile --anticipa si misurano anche i lotti di preparazione del pubblico.
## La misura C3 ordinaria esclude queste scene. Qui si usa la stessa partita con un passo fisso
## per ripetere anche le pose e l'intero tragitto della barra in ogni prova.

const PASSO: float = 1.0 / 60.0


## Lo sfondo ha un proprio _draw, esterno a VistaPartita.ultimo_disegno_us.
class Fondo extends TribuneStacco:
	var tempo_us: int = 0

	func disegna(w: float, y: float, board_h: float, u: float, travel: float, cheer: bool, t: float) -> void:
		var inizio: int = Time.get_ticks_usec()
		super.disegna(w, y, board_h, u, travel, cheer, t)
		tempo_us += Time.get_ticks_usec() - inizio

	func disegna_cartelloni(w: float, y: float, bw: int, altezza: int, offset: float, seq: Array) -> void:
		var inizio: int = Time.get_ticks_usec()
		super.disegna_cartelloni(w, y, bw, altezza, offset, seq)
		tempo_us += Time.get_ticks_usec() - inizio


## Il prato si ridisegna solo quando cambia. Negli altri fotogrammi il costo resta zero.
class Prato extends VistaPartita.PratoStacco:
	var tempo_us: int = 0

	func _draw() -> void:
		var inizio: int = Time.get_ticks_usec()
		super._draw()
		tempo_us = Time.get_ticks_usec() - inizio


## Sul telefono anche la barra ha i suoi nodi. Il movimento del cursore è
## già compreso in aggiorna, qui si contano i ridisegni di ciascun elemento.
class Indicatore extends BarraStacco:
	var tempo_us: int = 0

	func _draw() -> void:
		var inizio: int = Time.get_ticks_usec()
		super._draw()
		tempo_us += Time.get_ticks_usec() - inizio

	func _disegna_cursore() -> void:
		var inizio: int = Time.get_ticks_usec()
		super._disegna_cursore()
		tempo_us += Time.get_ticks_usec() - inizio

	func _disegna_etichetta() -> void:
		var inizio: int = Time.get_ticks_usec()
		super._disegna_etichetta()
		tempo_us += Time.get_ticks_usec() - inizio


var prato: Prato
var indicatore: Indicatore


func _initialize() -> void:
	ReteApp.collegata = true
	_misura.call_deferred()


func _misura() -> void:
	for meteo: int in [0, 1]:
		var script: GDScript = load("res://app/partita/partita.gd")
		script.set("misura", true)
		script.set("livello_stadio", 5)
		var partita: Node = load("res://app/partita/partita.tscn").instantiate()
		root.add_child(partita)
		partita.set_process(false)
		await process_frame
		var vista: VistaPartita = partita.vista
		vista.stacchi_mobili = OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--mobile")
		vista.sim.g.vn["fill"] = 1.0
		vista.sim.g.wx = meteo
		vista.cam.dimensioni(480, 216, 14)
		vista._aggiorna_look()
		var nodo: Node = vista._prato_stacco
		prato = Prato.new()
		prato.visible = false
		vista.add_child(prato)
		vista.move_child(prato, nodo.get_index())
		vista._prato_stacco = prato
		nodo.free()
		vista.barra_stacco.free()
		indicatore = Indicatore.new()
		indicatore.visible = false
		vista.strato_stacco.add_child(indicatore)
		vista.barra_stacco = indicatore
		vista._prepara_stacco()
		var trib: TribuneStacco = vista._stacco.tribune
		var fondo: Fondo = Fondo.new(trib.sc, trib.pub, trib.trib, trib.cart)
		vista._stacco.tribune = fondo
		if OS.get_cmdline_user_args().has("--anticipa"):
			var tempi: PackedFloat64Array = []
			while true:
				var inizio: int = Time.get_ticks_usec()
				if not fondo.prepara_posti():
					break
				tempi.append((Time.get_ticks_usec() - inizio) / 1000.0)
				await process_frame
			tempi.sort()
			if not tempi.is_empty():
				print("POSTI n=%d p95_ms=%.3f max_ms=%.3f" % [tempi.size(), tempi[int(0.95 * tempi.size())], tempi[-1]])
		for tipo: String in ["dive2", "jump", "jump_fermo", "dive"]:
			await _scena(vista, fondo, partita.sessione.stacco, tipo)
		partita.queue_free()
		await process_frame
	quit()


func _scena(vista: VistaPartita, fondo: Fondo, stacco: Stacco, tipo: String) -> void:
	var a: GiocatoreSim = vista.sim.t[0][0]
	var d: GiocatoreSim = vista.sim.t[1][0]
	var corsa: bool = tipo == "jump"
	vista.sim.g.tick = 0.0
	vista.effetti.rng = Rng.new(2026)
	stacco.inizia({"kind": "jump" if tipo == "jump_fermo" else tipo, "a": a, "d": d,
		"diver": a, "att": true, "run_a": corsa, "run_d": corsa, "timing": true,
		"fixed": true if tipo == "dive" else "att", "apply": func(_esito: Variant) -> void: pass})
	var barra: PackedFloat64Array = []
	var sfondo: PackedFloat64Array = []
	var esito: PackedFloat64Array = []
	var primo_ms: float = 0.0
	var pose_barra: int = 0
	while stacco.cine != null:
		stacco.aggiorna(PASSO)
		vista.sim.g.tick += PASSO
		vista.cine = stacco.cine
		if vista.cine == null:
			break
		fondo.tempo_us = 0
		prato.tempo_us = 0
		indicatore.tempo_us = 0
		vista.aggiorna()
		await process_frame
		var totale: float = (vista.ultimo_disegno_us + fondo.tempo_us + prato.tempo_us + indicatore.tempo_us) / 1000.0
		if vista.cine.t == PASSO:
			primo_ms = totale
		if vista.cine.phase == "res":
			esito.append(totale)
		elif not vista.cine.locked and vista.cine.t >= 0.8:
			barra.append(totale)
			pose_barra += vista._paralleli._lavoro.size()
			sfondo.append(fondo.tempo_us / 1000.0)
	var dati: Dictionary = {"mobile": vista.stacchi_mobili, "meteo": fondo.sc.wx, "stadio": fondo.sc.lv, "tipo": tipo, "primo_ms": primo_ms,
		"barra_ms": CampioniPrestazioni.statistiche(barra), "di_cui_sfondo_ms": CampioniPrestazioni.statistiche(sfondo),
		"pose_nuove_barra": pose_barra, "esito_ms": CampioniPrestazioni.statistiche(esito)}
	print("STACCO ", JSON.stringify(dati))
	vista._aggiorna_cine()
	await process_frame
