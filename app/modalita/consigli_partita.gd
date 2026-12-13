class_name ConsigliPartita
extends RefCounted
## I consigli nella partita vera, al posto delle prove guidate dei Primi passi (scelta dell'app, docs/DIFFERENZE-NOTE.md): quando capita per la prima volta
## una situazione (il pull, il disco in mano, lo stall alto, la difesa, la meta vicina...) il gioco si ferma e un riquadro spiega cosa fare. Riparte appena
## il giocatore tocca lo schermo, e quel tocco vale gia' come inizio dell'azione: si impara giocando, senza un percorso fisso.
## I testi sono quelli dei Primi passi (dati/json/manuale.json); i consigli visti stanno nello stesso file dei Primi passi, sul dispositivo.

## Il riquadro va mostrato, cambiato o tolto.
signal cambiato

## In ordine di importanza: se due situazioni capitano insieme, vince la prima.
const ELENCO: Array = ["pull", "throw", "stall", "score", "calls", "alto", "def", "schemi"]
## Quelli in cui il tocco che fa ripartire e' gia' il gesto suggerito (trascinare, toccare un compagno, il doppio tocco). Negli altri il tocco fa
## solo ripartire: il pull e' a tempo (l'indicatore fermo verrebbe fermato dove sta), «Schemi» e' un tasto.
const PASSANO_IL_TOCCO: Array = ["throw", "stall", "score", "calls", "alto", "def"]
## Passaggi completati prima di suggerire il taglio e il lancio alto: prima si impara il passaggio.
const PASSAGGI_PER_TAGLIO: int = 1
const PASSAGGI_PER_ALTO: int = 3
## Secondi di stall oltre i quali si suggerisce di passare (il conteggio arriva a 10).
const STALL_CONSIGLIO: float = 4.0
## Metri dalla meta avversaria entro cui si suggerisce di servire un compagno dentro.
const METRI_DALLA_META: float = 20.0

var sessione: SessioneMotore
## Il consiglio in vista (un passo di TestiManuale.passi()) o null.
var _ultimo_possesso: GiocatoreSim
var _ultimo_punto: float = -1.0
var attuale: Variant = null


func _init(ses: SessioneMotore) -> void:
	sessione = ses


## Resta almeno un consiglio da vedere e i suggerimenti sono accesi.
static func da_fare(suggerimenti: bool) -> bool:
	if PrimiPassi.spento or not suggerimenti:
		return false
	return ELENCO.any(func(id: String) -> bool: return not PrimiPassi.consigli.has(id))


func attivo() -> bool:
	return attuale != null


func passa_il_tocco() -> bool:
	return attuale != null and PASSANO_IL_TOCCO.has(str(attuale["id"]))


## A ogni fotogramma, prima del motore. `libero`: nessuna finestra aperta sopra il campo.
func fotogramma(libero: bool, suggerimenti: bool) -> void:
	var g: StatoPartita = sessione.sim.g
	if attuale != null:
		if g.paused != true:   # qualcos'altro ha fatto ripartire il gioco (la pausa chiusa, la partita finita): il consiglio e' visto
			_togli()
		return
	if not libero or not da_fare(suggerimenti):
		return
	if g.mode == "play":
		if g.holder == null:
			_ultimo_possesso = null
		elif g.holder == _ultimo_possesso and _ultimo_punto == g.point_no:
			return
	var id: String = situazione()
	if id != "":
		_mostra(id)


## Il consiglio che la situazione di adesso chiede, o "" (gia' visti, o nulla da suggerire).
func situazione() -> String:
	var sim: MatchSim = sessione.sim
	var g: StatoPartita = sim.g
	if not g.in_match or g.auto or g.drill != null or Js.vero(g.skip) or g.paused == true or g.scheme_open or sessione.replay.on != null:
		return ""
	var adatti: Array = []
	if g.mode == "ready" and g.pull == null:
		if int(g.pull_team) == 0 and g.puller != null:
			adatti.append("pull")
		if int(g.score[0]) + int(g.score[1]) > 0:
			adatti.append("schemi")
	elif g.mode == "play" and g.pull == null and g.flight == null and g.freeze <= 0.0 and g.walk == null and g.zoom_hold != true and g.holder != null:
		var h: GiocatoreSim = g.holder
		if h.t == 0:
			var completati: int = int(g.st["cmp"][0])
			adatti.append("throw")
			if g.stall_t > STALL_CONSIGLIO:
				adatti.append("stall")
			if _dalla_meta(h) < METRI_DALLA_META:
				adatti.append("score")
			if completati >= PASSAGGI_PER_TAGLIO:
				adatti.append("calls")
			if completati >= PASSAGGI_PER_ALTO:
				adatti.append("alto")
		elif sim.defman():
			adatti.append("def")
	for id in ELENCO:
		if adatti.has(id) and not PrimiPassi.consigli.has(id):
			return id
	return ""


## Metri tra il portatore e la meta che la sua squadra attacca.
func _dalla_meta(h: GiocatoreSim) -> float:
	var g: StatoPartita = sessione.sim.g
	if float(g.dir[h.t]) > 0.0:
		return Campo.FIELD_L - Campo.EZ - h.x
	return h.x - Campo.EZ


func _mostra(id: String) -> void:
	for s in TestiManuale.passi():
		if s["id"] == id:
			attuale = s
	if attuale == null:
		return
	if sessione.sim.g.mode == "play":
		_ultimo_possesso = sessione.sim.g.holder
		_ultimo_punto = sessione.sim.g.point_no
	PrimiPassi.consigli.append(id)
	PrimiPassi.salva()   # visto appena compare: se si esce dalla partita non si ripete
	sessione.sim.g.paused = true
	cambiato.emit()


## Il giocatore ha toccato: il riquadro sparisce e il gioco riparte.
func riprendi() -> void:
	if attuale == null:
		return
	sessione.sim.g.paused = false
	_togli()


## «Niente consigli»: spenti tutti, come «Esci dal tutorial» dei Primi passi.
func spegni() -> void:
	PrimiPassi.spento = true
	PrimiPassi.salva()
	riprendi()


func _togli() -> void:
	attuale = null
	cambiato.emit()
