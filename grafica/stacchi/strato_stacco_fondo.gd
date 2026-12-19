class_name StratoStaccoFondo
extends Node2D
## Tribuna e cartelloni su strati distinti. Sul telefono si spostano i nodi
## senza ricomporre le file del pubblico mentre il giocatore mira.

const SCORRIMENTO: float = 3.2   # 2,4 s per il tocco + 0,45 di blocco + 0,25 di frenata, con margine
const FPS_FESTA: float = 15.0

var disegno: DisegnoStacco
var _dati: Array = []     ## [w, y, altezza dei cartelloni, u, scorrimento, esultanza, tempo]
var _chiave: Array = []
var _fascia: Fascia = Fascia.new()
var _cartelloni_x: int = 0
var _pittore: Pittore = Pittore.new(self)


func _ready() -> void:
	add_child(_fascia)


func chiedi(dati: Array, scossa: Vector2) -> void:
	position = scossa
	var mobile: bool = disegno != null and disegno.mobile
	if mobile:
		var u: float = dati[3]
		var viaggio: float = dati[4]
		var passo: float = u * (0.95 if disegno.sc.lv <= 1 else 0.75)
		var dx: int = Scena.ri(-viaggio * passo)
		position.x += dx
		# La fascia è figlia della tribuna e ha già un cartellone in più a destra.
		_cartelloni_x = Scena.ri(-viaggio * u * 1.6) - dx
		_fascia.position.x = _cartelloni_x
		dati[0] += ceili(maxf(SCORRIMENTO, viaggio) * passo)
		dati[4] = 0.0
		if dati[5]:
			dati[6] = floorf(dati[6] * FPS_FESTA) / FPS_FESTA
	var chiave: Array = dati.slice(0, 7 if dati[5] else 6)
	if disegno != null and StadioOro.attivo(disegno.sc.v):
		# Sul telefono le stelle tornano ad animarsi dopo il tocco.
		if not mobile:
			chiave.append(disegno.sc.tick)
		elif not disegno.barra_separata:
			chiave.append(floori(disegno.sc.tick * FPS_FESTA))
	if chiave == _chiave and not (mobile and disegno.tribune.completa_file):
		return
	_chiave = chiave
	_dati = dati
	queue_redraw()


## Una scena nuova: lo sfondo di prima non vale piu'.
func azzera() -> void:
	_chiave = []
	_dati = []


func _draw() -> void:
	if disegno == null or _dati.is_empty():
		return
	var prima: Pittore = disegno.sc.p
	disegno.sc.p = _pittore
	_fascia.tribune = disegno.tribune
	disegno.tribune.cartelloni_a_parte = _fascia.scorri
	disegno.tribune.disegna(_dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5], _dati[6])
	if disegno.mobile:
		_fascia.position.x = _cartelloni_x
	disegno.tribune.cartelloni_a_parte = Callable()
	disegno.sc.p = prima


## Loghi e scritte restano sul nodo. Il passo dei cartelloni è intero, perciò
## basta arrotondare una volta sola lo spostamento di tutta la fascia.
class Fascia extends Node2D:
	var tribune: TribuneStacco
	var _dati: Array = []
	var _pittore: Pittore = Pittore.new(self)

	func scorri(w: float, y: float, bw: int, h: int, offset: float, seq: Array) -> void:
		var tratto: int = maxi(1, bw)
		var inizio: int = floori(offset / tratto) * tratto
		position.x = inizio + Scena.ri(-offset)
		var dati: Array = [w + tratto, y, bw, h, inizio, seq, tribune.sc.lv]
		if dati != _dati:
			_dati = dati
			queue_redraw()

	func _draw() -> void:
		if _dati.is_empty():
			return
		var prima: Pittore = tribune.sc.p
		tribune.sc.p = _pittore
		tribune.disegna_cartelloni(_dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5])
		tribune.sc.p = prima
