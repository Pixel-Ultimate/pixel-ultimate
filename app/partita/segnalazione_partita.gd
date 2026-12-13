class_name SegnalazionePartita
extends RefCounted
## «Segnala un problema» nella partita dell'app: collega il registratore (RegistroSegnalazione) alla sessione, all'immagine di gioco, al tasto «!» e alla pausa.
## PWA: i gestori di bSeg e paSeg (20-ui/29-segnala.js).

var registro: RegistroSegnalazione
var _partita: PartitaApp
var _occupato: bool = false


func _init(partita: PartitaApp) -> void:
	_partita = partita
	registro = RegistroSegnalazione.new(partita.sessione)
	registro.immagine = _immagine
	partita.sessione.a_passo = registro.passo
	partita.hud.segnala_chiesta.connect(_dal_campo)
	partita.pannelli.segnala_chiesto.connect(_dalla_pausa)


func fotogramma(dt: float) -> void:
	registro.fotogramma(dt)


func chiudi() -> void:
	registro.chiudi()
	_partita = null


## L'immagine di gioco com'e' sullo schermo (senza i pulsanti, come la tela della PWA). Senza schermo (prove) non c'e'.
func _immagine() -> Image:
	if _partita == null or DisplayServer.get_name() == "headless":
		return null
	return _partita.viewport_gioco.get_texture().get_image()


func _contesto() -> Dictionary:
	var info: Dictionary = {}
	var build: Node = _partita.get_node_or_null("/root/Build")
	if build != null:
		info = build.get("info")
	var schermo: Vector2 = _partita.get_viewport_rect().size
	var c: Dictionary = {"build": "%s %s" % [info.get("versione", "?"), str(info.get("commit", "")).left(7)], "schermo": [int(schermo.x), int(schermo.y)], "modo": "fuori carriera", "lega": null, "serie": null}
	if _partita.alle != null:
		c["modo"] = "allenamento"
	elif _partita.carriera and CarrieraApp.attiva():
		c.merge({"modo": "carriera", "lega": CarrieraApp.sv.d.get("lk"), "serie": CarrieraApp.sv.sr}, true)
	return c


## Dove scrivere per le segnalazioni (indirizzo pubblico del gioco, dato dal proprietario).
const CONTATTO: String = "pix3l.ultimate@gmail.com"


## Il tasto «!»: ferma la partita (se si puo': non durante salti, tuffi e replay) con il solo riquadro della segnalazione, e salva subito.
func _dal_campo() -> void:
	var g: StatoPartita = _partita.sim.g
	if (g.mode == "play" or g.mode == "ready") and not _partita.pannelli.aperto():
		_partita.pannelli.apri_segnalazione(CONTATTO)
	_salva()


func _dalla_pausa() -> void:
	_salva()


func _salva() -> void:
	if _occupato:
		return
	_occupato = true
	_partita.pannelli.di_segnalazione("Preparo il file")
	await _partita.get_tree().process_frame   # il messaggio si vede prima della compressione delle immagini
	await _partita.get_tree().process_frame
	if _partita == null:
		return
	var messaggio: String = registro.salva(_contesto())
	if registro.ultimo_file != "":
		_partita.pannelli.offri_copia(func() -> void:
			_partita.pannelli.di_segnalazione(Condivisione.copia_testo(registro.ultimo_file)))
	if not _partita.pannelli.di_segnalazione(messaggio):
		var vista: VistaPartita = _partita.vista
		vista.messaggi.toast(_partita.sim.g, vista.look.get("pal", Stadio.PAL_BASE), TranslationServer.translate(messaggio.get_slice(":", 0)), null, null)
	_occupato = false
