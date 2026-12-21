class_name InsegnaTitolo
extends Control
## Insegna del menu e dell'immagine di avvio. Nel menu il disco lo disegna TuffoTitolo.

## Il disco: rettangoli [x, y, larghezza, altezza, colore] su una griglia di 240 x 120 (ttlDisc della PWA).
const DISCO: Array = [
	[48, 96, 144, 24, "#00000066"],
	[48, 0, 144, 24, "#10131f"], [0, 24, 24, 24, "#10131f"], [24, 24, 24, 24, "#eef3fa"], [48, 24, 24, 24, "#ffffff"], [72, 24, 96, 24, "#5f93e6"], [168, 24, 48, 24, "#eef3fa"], [216, 24, 24, 24, "#10131f"],
	[0, 48, 24, 24, "#10131f"], [24, 48, 24, 24, "#9cadc6"], [48, 48, 144, 24, "#cfdbeb"], [192, 48, 24, 24, "#9cadc6"], [216, 48, 24, 24, "#10131f"],
	[24, 72, 192, 24, "#10131f"],
]
var _corpo: int
var _disco_l: float
var _targa: Vector2
var disco_esterno: bool = false
var riflesso: float = -1.0

## schermo: la misura dello spazio utile; il carattere segue l'altezza (come 9.5vh), senza uscire in larghezza.
func _init(schermo: Vector2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corpo = int(clampf(schermo.y * 0.095, 22.0, 46.0))
	_corpo = mini(_corpo, int((schermo.x - 90.0) / 15.0))
	_disco_l = clampf(schermo.y * 0.16, 60.0 if schermo.y >= 320.0 else 36.0, 96.0)
	var f: Font = TemaPixel.font(TemaPixel.FONT_NUMERI)
	var larga: float = f.get_string_size("PIXEL ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo).x
	_targa = Vector2(larga + clampf(schermo.x * 0.06, 32.0, 60.0), _corpo + 2.0 * clampf(schermo.y * 0.035, 10.0, 18.0))
	custom_minimum_size = Vector2(_targa.x + 12.0, _targa.y + 8.0 + _disco_l * 0.5 + 12.0)


## Il fondo della targa, dall'alto di questo nodo.
func fondo_targa() -> float:
	return 6.0 + _targa.y + 3.0


func _draw() -> void:
	var o: Vector2 = Vector2(floorf((size.x - _targa.x) / 2.0), 6.0)
	var r: Rect2 = Rect2(o, _targa)
	draw_rect(Rect2(r.position + Vector2(-3, 8), r.size + Vector2(6, 0)), Color(0, 0, 0, 0.25))
	draw_rect(r, Color("#2f4463cc"))
	draw_rect(r.grow(-1.5), TemaPixel.BORDO, false, 3.0)
	draw_rect(r.grow(1.5), TemaPixel.ACCENT, false, 3.0)
	var f: Font = TemaPixel.font(TemaPixel.FONT_NUMERI)
	var primo: float = f.get_string_size("PIXEL ", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo).x
	var tutto: float = f.get_string_size("PIXEL ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo).x
	var base: Vector2 = Vector2(o.x + floorf((_targa.x - tutto) / 2.0), o.y + floorf((_targa.y + _corpo) / 2.0))
	var ombra: Vector2 = Vector2(4, 4)
	draw_string(f, base + ombra, "PIXEL", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, Color.BLACK)
	draw_string(f, base, "PIXEL", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, Color.WHITE)
	draw_string(f, base + Vector2(primo, 0) + ombra, "ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, Color.BLACK)
	draw_string(f, base + Vector2(primo, 0), "ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, _corpo, TemaPixel.ACCENT)
	if riflesso >= 0.0:
		# Il riflesso attraversa soltanto la targa, anche se cambia la lingua.
		var x: float = lerpf(r.position.x - 40.0, r.end.x + 40.0, riflesso)
		for y in range(0, int(r.size.y), 4):
			var sx: float = x - y * 0.5
			var fascia := Rect2(sx, r.position.y + y, 26, 4)
			for i in 2:
				var visibile: Rect2 = fascia.intersection(r)
				if visibile.has_area():
					draw_rect(visibile, Color("#fff9e42e"))
				fascia.position.x += 31
				fascia.size.x = 8
	if not disco_esterno:
		# L'immagine statica di avvio conserva il disco originale.
		var centro := Vector2(size.x / 2.0, r.end.y + 12.0 + _disco_l * 0.25)
		draw_set_transform(centro, 0.0, Vector2.ONE * (_disco_l / 240.0))
		for q in DISCO:
			draw_rect(Rect2(q[0] - 120, q[1] - 60, q[2], q[3]), Color(q[4]))
