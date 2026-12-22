class_name Bandiere
extends RefCounted
## Le bandiere disegnate dietro le schede dei campionati, con il velo scuro che tiene leggibili le scritte bianche (PWA: 10-css/23-bandiere-campionati.css).
## Gli id sono quelli dei campionati: le divisioni femminili e Mixed hanno la bandiera del loro paese. «ES» serve solo alla scelta della lingua (nel gioco non c'e' un campionato spagnolo).

const VELO: Color = Color(20 / 255.0, 30 / 255.0, 46 / 255.0, 0.6)
const BIANCO: Color = Color("#f4f5f0")
const _VERTICALI: Dictionary = {
	"IT": [Color("#009246"), BIANCO, Color("#ce2b37")],
	"FR": [Color("#0055a4"), BIANCO, Color("#ef4135")],
	"BE": [Color("#111111"), Color("#fdda24"), Color("#ef3340")],
}
## L'altezza delle schede dei campionati della PWA, a cui si riferiscono le larghezze delle croci del Regno Unito.
const ALTEZZA_UK: float = 132.0
const _PAESE: Dictionary = {"IW": "IT", "FRW": "FR", "BEW": "BE", "DEW": "DE", "UKW": "UK", "UW": "US", "IM": "IT", "UM": "US"}


static func paese(lega: String) -> String:
	return str(_PAESE.get(lega, lega))


## Disegna la bandiera di `lega` nel rettangolo `r` e sopra il velo. Senza `velo` (bandierine accanto al testo) i colori restano pieni.
static func disegna(ci: CanvasItem, r: Rect2, lega: String, velo: bool = true) -> void:
	var p: String = paese(lega)
	if _VERTICALI.has(p):
		var terzo: float = r.size.x / 3.0
		for i in 3:
			ci.draw_rect(Rect2(r.position.x + terzo * i, r.position.y, terzo, r.size.y), _VERTICALI[p][i])
	elif p == "DE":
		var banda: float = r.size.y / 3.0
		var colori: Array = [Color("#111111"), Color("#dd0000"), Color("#ffce00")]
		for i in 3:
			ci.draw_rect(Rect2(r.position.x, r.position.y + banda * i, r.size.x, banda), colori[i])
	elif p == "ES":   # la striscia gialla e' alta il doppio delle rosse
		ci.draw_rect(r, Color("#aa151b"))
		ci.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.25, r.size.x, r.size.y * 0.5), Color("#f1bf00"))
	elif p == "US":
		var striscia: float = r.size.y / 13.0
		for i in 13:
			ci.draw_rect(Rect2(r.position.x, r.position.y + striscia * i, r.size.x, striscia), Color("#b22234") if i % 2 == 0 else BIANCO)
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x * 0.4, r.size.y * 0.539)), Color("#3c3b6e"))
	elif p == "UK":
		_regno_unito(ci, r)
	if velo:
		ci.draw_rect(r, VELO)


## Le larghezze delle croci sono quelle della PWA per le schede alte 132 px; sotto quell'altezza calano in proporzione: con le misure fisse,
## su una bandierina o un tasto basso la croce rossa copriva quasi tutto il blu.
static func _regno_unito(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Color("#012169"))
	var k: float = minf(1.0, r.size.y / ALTEZZA_UK)   # dalle schede alte in su restano le misure della PWA
	for strato in [[18.0, BIANCO], [6.0, Color("#c8102e")]]:
		var l: float = maxf(1.0, float(strato[0]) * k)
		_banda_obliqua(ci, r, r.position, r.end, l, strato[1])
		_banda_obliqua(ci, r, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), l, strato[1])
	var c: Vector2 = r.get_center()
	for strato in [[24.0, BIANCO], [14.0, Color("#c8102e")]]:
		var l: float = maxf(1.0, roundf(float(strato[0]) * k))
		ci.draw_rect(Rect2(c.x - l / 2.0, r.position.y, l, r.size.y), strato[1])
		ci.draw_rect(Rect2(r.position.x, c.y - l / 2.0, r.size.x, l), strato[1])


## Una diagonale larga `spessore` tagliata ai bordi della scheda.
static func _banda_obliqua(ci: CanvasItem, r: Rect2, da: Vector2, a: Vector2, spessore: float, colore: Color) -> void:
	var n: Vector2 = (a - da).normalized().orthogonal() * spessore / 2.0
	var banda: PackedVector2Array = PackedVector2Array([da + n, a + n, a - n, da - n])
	var bordo: PackedVector2Array = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for pezzo in Geometry2D.intersect_polygons(banda, bordo):
		ci.draw_colored_polygon(pezzo, colore)


## Una linguetta di campionato con la bandiera dietro il testo: il bordo e il testo diventano oro sul campionato scelto. `altezza`: l'altezza minima del pulsante.
static func linguetta(b: Button, lega: String, scelta: bool, altezza: float = 44.0) -> void:
	for stato in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(stato, TemaPixel.riquadro(Color(0, 0, 0, 0), TemaPixel.ACCENT if scelta else TemaPixel.BORDO, 4 if scelta else 2, Vector2(10, 3)))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, TemaPixel.ACCENT if scelta else Color.WHITE)
	b.add_theme_color_override("font_shadow_color", Color.BLACK)
	b.add_theme_constant_override("shadow_offset_x", 2)
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.custom_minimum_size.y = altezza
	var fondo: Control = Control.new()   # la bandiera sta dietro il testo del pulsante
	fondo.show_behind_parent = true
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.draw.connect(func() -> void: disegna(fondo, Rect2(Vector2(2, 2), fondo.size - Vector2(4, 4)), lega))
	b.add_child(fondo)
