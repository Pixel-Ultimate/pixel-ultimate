class_name IconaSchema
extends Control
## Il disegnino di uno schema: il campo verde con la posizione dei sette. PWA: icon(o,col) (20-ui/08-schemi-fine-partita.js), un disegno 100 x 50 stirato nel riquadro.

var _posizioni: Array
var _colore: Color


func _init(posizioni: Array, colore: Color, alta: float) -> void:
	_posizioni = posizioni
	_colore = colore
	custom_minimum_size = Vector2(0, alta)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var k: Vector2 = Vector2(size.x / 100.0, size.y / 50.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#47865d"))
	for x in [0.0, 0.84]:
		draw_rect(Rect2(size.x * x, 0, size.x * 0.16, size.y), Color("#315e51"))
	for x in [0.16, 0.5, 0.84]:
		draw_line(Vector2(x * size.x, 0), Vector2(x * size.x, size.y), Color(1, 1, 1, 0.5))
	draw_rect(Rect2(Vector2(1, 1) * k, Vector2(98, 48) * k), Color(1, 1, 1, 0.55), false, 1.0)
	for p in _posizioni:
		var r: Rect2 = Rect2(Vector2(float(p[0]) * 100.0 - 2.6, float(p[1]) * 50.0 - 4.2) * k, Vector2(5.2, 8.4) * k)
		draw_rect(r.grow(1.0), Color.WHITE)
		draw_rect(r, _colore)
		draw_rect(r, Color("#10131f"), false, 1.2)
