class_name AtletiInParallelo
extends RefCounted
## Rasterizza gli omini del fotogramma sui worker. Il disegno usa la posa di questo fotogramma: mani, disco e scie avanzano insieme come nella PWA.

const MAX_MEMORIA: int = 400
## La corsa avanza di 11 radianti/s. Sedici fasi danno circa 28 pose al
## secondo, mentre anca, disco e cursore continuano a seguire ogni frame.
const FASI: int = 16

var _memoria: Dictionary = {}   # chiave -> geometria e immagine
var _texture: Array[ImageTexture] = []
var _immagini: Array[Image] = []
var _prossima: int = 0
var _atleti: Array[Atleta] = []
var _lavoro: Array = []
var _risultati: Array[Dictionary] = []
var _kits: Array = []
var thread: bool = true


static func chiave(kits: Array, face: int, pose: Variant, rot: float, tt: float, hu: float, ghost: bool, who: Variant) -> int:
	# Solo corsa e molleggio dipendono da tt. Le pose già calcolate e quelle ferme si possono riusare senza arrotondarle.
	var fase: float = tt if pose is String and (pose == "run" or pose == "ready") else 0.0
	return hash([kits[who.t], face, pose, rot, fase, hu, ghost, who.t, who.look])


## Solo le pose cicliche durante la rincorsa. Le altre, in particolare la
## mano a contatto col disco, restano quelle dell'istante esatto.
static func _fase(r: Array, i: int) -> float:
	return i * TAU / (FASI * (6.0 if r[1] == "ready" else 1.0))


## Quando la posa corrente è già pronta, sfrutta l'attesa iniziale per
## completare il ciclo. Al massimo una nuova immagine a testa per frame.
func _anticipa(r: Array, kits: Array, indice: int) -> void:
	for passo in range(1, FASI):
		var tt: float = _fase(r, (indice + passo) % FASI)
		var k: int = chiave(kits, r[0], r[1], r[2], tt, r[4], r[5], r[6])
		if not _memoria.has(k):
			var prossima: Array = r.duplicate()
			prossima[3] = tt
			_lavoro.append([k, prossima, true])
			return


## richieste: [[face, pose, rot, tt, hu, ghost, who]], raccolte durante il disegno.
func prepara(richieste: Array, kits: Array, cicli: bool = false, anticipa: bool = false) -> void:
	_prossima = 0
	_lavoro.clear()
	var visti: Dictionary = {}
	for r in richieste:
		var indice: int = -1
		# Il lampo della divisa Oro Nero ha una fase propria, non fa parte del ciclo.
		if cicli and r[1] is String and r[1] in ["run", "ready"] and float(kits[r[6].t].get("lp", -1.0)) < 0.0:
			indice = posmod(roundi(r[3] / _fase(r, 1)), FASI)
			r[3] = _fase(r, indice)
		var k: int = chiave(kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		if visti.has(k):
			continue
		visti[k] = true
		if _memoria.has(k):
			# Dictionary conserva l’ordine di inserimento. Le pose usate vanno in fondo.
			var posa: Dictionary = _memoria[k]
			_memoria.erase(k)
			_memoria[k] = posa
			if anticipa and indice >= 0:
				_anticipa(r, kits, indice)
		else:
			_lavoro.append([k, r, indice >= 0])
	_libera_spazio(_lavoro.size())
	if _lavoro.is_empty():
		return
	_kits = kits
	while _atleti.size() < _lavoro.size():
		_atleti.append(Atleta.new())
	_risultati.resize(_lavoro.size())
	if thread and _lavoro.size() > 1:
		var gruppo: int = WorkerThreadPool.add_group_task(_calcola, _lavoro.size(), -1, true, "omini delle scene")
		WorkerThreadPool.wait_for_group_task_completion(gruppo)
	else:
		for i in _lavoro.size():
			_calcola(i)
	for i in _lavoro.size():
		var e: Dictionary = _risultati[i]
		# La texture del ciclo si invia una volta sola. Per le pose non
		# ripetute restano le texture aggiornabili di corpo e scie.
		if _lavoro[i][2]:
			e["tex"] = ImageTexture.create_from_image(e["img"])
			e.erase("img")
			e.erase("data")
		_memoria[_lavoro[i][0]] = e


func _libera_spazio(nuove: int) -> void:
	var eccedenza: int = _memoria.size() + nuove - MAX_MEMORIA
	if eccedenza <= 0:
		return
	var vecchie: Array[int] = []
	for k in _memoria:
		vecchie.append(k)
		if vecchie.size() == eccedenza:
			break
	for k in vecchie:
		_memoria.erase(k)


func _calcola(i: int) -> void:
	var r: Array = _lavoro[i][1]
	_risultati[i] = _atleti[i].rasterizza(_kits, r[0], r[1], r[2], r[3], r[4], r[5], r[6])


## Ogni corpo o scia ha una texture distinta nel fotogramma. Al prossimo
## disegno si aggiornano solo quelle la cui immagine è cambiata.
func _carica(img: Image) -> ImageTexture:
	var i: int = _prossima
	_prossima += 1
	if i == _texture.size():
		_texture.append(ImageTexture.create_from_image(img))
		_immagini.append(img)
	elif _immagini[i] != img:
		if _immagini[i].get_size() == img.get_size():
			_texture[i].update(img)
		else:
			_texture[i].set_image(img)
		_immagini[i] = img
	return _texture[i]


func disegna(atleta: Atleta, p: Pittore, kits: Array, x: float, gy: float, hip_h: float, face: int, pose: Variant, rot: float, tt: float, hu: float, alpha: Variant, ghost: bool, who: Variant) -> void:
	var k: int = chiave(kits, face, pose, rot, tt, hu, ghost, who)
	var e: Variant = _memoria.get(k)
	if e == null:
		e = atleta.rasterizza(kits, face, pose, rot, tt, hu, ghost, who)
		_libera_spazio(1)
		_memoria[k] = e
	# Il registro fuori schermo legge una copia dei pixel con get_image().
	# Senza renderer quella lettura non riflette ImageTexture.update().
	var tex: ImageTexture = e.get("tex")
	if tex == null:
		tex = _carica(e["img"]) if p.tela is CanvasItem else ImageTexture.create_from_image(e["img"])
	e.erase("data")
	Atleta.ombra(p, x, gy, hip_h, hu, ghost)
	Atleta.disegna_immagine(p, tex, e["n"], e["c0"], x, gy, hip_h, hu, alpha, ghost)
