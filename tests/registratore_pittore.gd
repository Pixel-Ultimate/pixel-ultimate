class_name RegistratorePittore
extends Pittore
## Un Pittore che registra le chiamate invece di disegnare, nello stesso formato dei riferimenti generati dalla PWA (tools/parita/genera-grafica.js):
## ["px", x, y, w, h, colore] (x e y gia' arrotondati), ["ptext", testo, x, y, font, colore, allineamento, contorno], ["stemma", cx, cy, w, nome, alpha].
## Serve ai test che confrontano le chiamate di disegno del porting con quelle della PWA completa.

var chiamate: Array = []


## La tela condivide solo le chiamate, evitando un riferimento circolare al pittore.
class Tela:
	var chiamate: Array

	func _init(registro: Array) -> void:
		chiamate = registro

	func draw_rect(r: Rect2, c: Color, _pieno: bool = true, _spessore: float = -1.0, _aa: bool = false) -> void:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return
		chiamate.append(["px", r.position.x, r.position.y, r.size.x, r.size.y, c])


func _init(_su: Object = null) -> void:
	super(Tela.new(chiamate))


func px(x: float, y: float, w: float, h: float, c: String) -> void:
	if w <= 0.0 or h <= 0.0:
		return
	chiamate.append(["px", Pittore._ri(x), Pittore._ri(y), w, h, c])


func rett(x: float, y: float, w: float, h: float, c: Color) -> void:
	if w <= 0.0 or h <= 0.0:
		return
	chiamate.append(["px", x, y, w, h, c])


func immagine(tex: Texture2D, x: float, y: float, alfa: float = 1.0) -> void:
	var im: Image = (tex as ImageTexture).get_image()
	chiamate.append(["img", im.get_width(), im.get_height(), fnv_byte(im.get_data()), x, y, alfa])


## Una texture ridimensionata: come drawImage(canvas,x,y,w,h); si registrano anche la larghezza e l'altezza di destinazione.
func immagine_scalata(tex: Texture2D, x: float, y: float, w: float, h: float, alfa: float = 1.0) -> void:
	var im: Image = (tex as ImageTexture).get_image()
	chiamate.append(["img", im.get_width(), im.get_height(), fnv_byte(im.get_data()), x, y, alfa, w, h])


## FNV-1a a 32 bit dei byte di un'immagine (RGBA): la stessa somma dei pixel di tools/parita/genera-grafica.js.
static func fnv_byte(dati: PackedByteArray) -> int:
	var h: int = 2166136261
	for b in dati:
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h


func ptext(txt: String, x: float, y: float, o: Dictionary = {}) -> int:
	var oc: Variant = o.get("o")
	chiamate.append(["ptext", txt, x, y, o.get("f"), o.get("c"), o.get("a"), "no" if (oc is bool and oc == false) else ("undefined" if oc == null else str(oc))])
	return 0


func poligono(punti: PackedVector2Array, css: String, alfa: float, area: Rect2) -> void:
	var xy: Array = []
	for v in punti:
		xy.append_array([v.x, v.y])
	chiamate.append(["poly", xy, css, alfa, [area.position.x, area.position.y, area.size.x, area.size.y]])


func fascio(x0: float, y0: float, x1: float, y1: float, half: float, css: String, al: float) -> void:
	chiamate.append(["fascio", x0, y0, x1, y1, half, css, al])


func stemma(cx: float, cy: float, w: float, nome: Variant, alpha: float = 1.0) -> void:
	chiamate.append(["stemma", cx, cy, w, nome, alpha])


func pat_fill(_trama: Texture2D, x: float, y: float, w: float, h: float, sz: int) -> void:
	chiamate.append(["patfill", x, y, w, h, sz])


## Il colore come lo legge il pittore, scritto r.g.b.a (testo CSS o Color): serve a confrontare le somme di controllo con quelle della PWA.
static func colore_norm(c: Variant) -> String:
	var col: Color = c if c is Color else Pittore.colore(str(c))
	return "%d.%d.%d.%d" % [col.r8, col.g8, col.b8, col.a8]


static func _fmt(v: Variant) -> String:
	if v == null:
		return ""
	if v is int or v is float:
		var f: float = float(v)
		return str(int(f)) if f == floorf(f) else "%.6f" % f
	return str(v)


## FNV-1a a 32 bit del testo: la stessa somma di controllo di tools/parita/genera-grafica.js.
static func fnv(t: String) -> int:
	var h: int = 2166136261
	for b in t.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h


## Una chiamata nel testo canonico dei riferimenti (colori come r.g.b.a, numeri interi senza decimali).
func canonica(c: Array) -> String:
	var campi: PackedStringArray = PackedStringArray()
	for k in c.size():
		campi.append(colore_norm(c[k]) if (k == 5 and c[0] == "px") else _fmt(c[k]))
	return ",".join(campi)


## Una somma di controllo ogni 25 chiamate, nel formato dei riferimenti del bordocampo.
func somme() -> Array:
	var out: Array = []
	var i: int = 0
	while i < chiamate.size():
		var righe: PackedStringArray = PackedStringArray()
		for c in chiamate.slice(i, i + 25):
			righe.append(canonica(c))
		out.append(fnv(";".join(righe)))
		i += 25
	return out
