class_name StratoStaccoFondo
extends Node2D
## Tribuna e cartelloni su uno strato proprio. Riusa lo sfondo fermo; durante la corsa o l’esultanza segue il fotogramma del prato.

var disegno: DisegnoStacco
var _dati: Array = []     ## [w, y, altezza dei cartelloni, u, scorrimento, esultanza, tempo]
var _chiave: Array = []
var _fascia: Fascia = Fascia.new()


func _ready() -> void:
	add_child(_fascia)


func chiedi(dati: Array, scossa: Vector2) -> void:
	position = scossa
	var chiave: Array = dati.slice(0, 7 if dati[5] else 6)
	if disegno != null and StadioOro.attivo(disegno.sc.v):
		chiave.append(disegno.sc.tick)   # le stelle si muovono anche se la tribuna è ferma
	if chiave == _chiave:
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
	disegno.sc.p = Pittore.new(self)
	_fascia.tribune = disegno.tribune
	disegno.tribune.cartelloni_a_parte = _fascia.scorri
	disegno.tribune.disegna(_dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5], _dati[6])
	disegno.tribune.cartelloni_a_parte = Callable()
	disegno.sc.p = prima


## Loghi e scritte restano sul nodo. Il passo dei cartelloni è intero, perciò
## basta arrotondare una volta sola lo spostamento di tutta la fascia.
class Fascia extends Node2D:
	var tribune: TribuneStacco
	var _dati: Array = []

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
		tribune.sc.p = Pittore.new(self)
		tribune.disegna_cartelloni(_dati[0], _dati[1], _dati[2], _dati[3], _dati[4], _dati[5])
		tribune.sc.p = prima
