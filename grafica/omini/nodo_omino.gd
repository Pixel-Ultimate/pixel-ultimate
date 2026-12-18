class_name NodoOmino
extends Sprite2D
## Un giocatore in campo come strato trattenuto (piano, sezione 3.5): ogni posa (ombra, cerchi, omino, barretta dell'energia) viene disegnata una volta in
## una piccola texture e poi riusata finche' si ripresenta la stessa posa (corsa a 6 fotogrammi, di lato, di schiena...): per Godot e' solo una
## texture da mostrare, senza costo di script. Quando il giocatore si sposta soltanto cambia la posizione del nodo.

const MAX_POSE: int = 200

var chiave: Variant = null
var mano: Vector2i = Vector2i.ZERO     # la mano vicina, relativa ai piedi (il disco in mano la segue)
var pose: Dictionary = {}              # chiave -> {tex, origine, mano}: le pose gia' disegnate di questo giocatore


func _init() -> void:
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Mostra una posa gia' disegnata. Restituisce false se non c'e'.
func mostra_posa(k: Variant) -> bool:
	var e: Variant = pose.get(k)
	if e == null:
		return false
	pose.erase(k)
	pose[k] = e
	_applica(e)
	return true


func _applica(e: Dictionary) -> void:
	texture = e["tex"]
	offset = Vector2(e["origine"])
	mano = e["mano"]


## Conserva la posa appena registrata (rettangoli relativi ai piedi in (ax, ay)) come texture.
func salva_posa(k: Variant, registro: RegistroDisegno, ax: int, ay: int, m: Vector2i) -> void:
	if registro.rett.is_empty():
		texture = null
		mano = m
		return
	var limiti: Rect2 = registro.rett[0]
	for r: Rect2 in registro.rett:
		limiti = limiti.merge(r)
	var minx: int = int(limiti.position.x)
	var miny: int = int(limiti.position.y)
	var maxx: int = int(limiti.end.x)
	var maxy: int = int(limiti.end.y)
	var im: Image = Image.create_empty(maxx - minx, maxy - miny, false, Image.FORMAT_RGBA8)
	for i in registro.rett.size():
		var r: Rect2 = registro.rett[i]
		im.fill_rect(Rect2i(int(r.position.x) - minx, int(r.position.y) - miny, int(r.size.x), int(r.size.y)), registro.colori[i])
	var e: Dictionary = {"tex": ImageTexture.create_from_image(im), "origine": Vector2i(minx - ax, miny - ay), "mano": m}
	if k != null:
		pose.erase(k)
		if pose.size() >= MAX_POSE:
			pose.erase(pose.keys()[0])
		pose[k] = e
	_applica(e)


## I due sette sono già in una lista temporanea. Ordinamento stabile sul posto,
## senza duplicarla e senza chiamare una funzione di confronto per ogni coppia.
static func ordina_in_campo(tutti: Array) -> void:
	for i in range(1, tutti.size()):
		var q: GiocatoreSim = tutti[i]
		var j: int = i
		while j > 0 and (tutti[j - 1] as GiocatoreSim).y > q.y:
			tutti[j] = tutti[j - 1]
			j -= 1
		tutti[j] = q
