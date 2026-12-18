class_name FiguraSerie
extends Control
## Una delle tre figure del passo «Le serie» dei Primi passi: su un quadretto di prato, un tuo giocatore fermo e uno che corre con la stella del lancio
## (arancione se positiva, azzurra se negativa) oppure, per la serie atletica, due che corrono con le lineette che si muovono. PWA: ppDrawStreaks
## (50-schermate/14-primi-passi.js), tela 92x37.

const LARGA: int = 92
const ALTA: int = 37
const NOMI: Array[String] = ["Lancio positivo", "Lancio negativo", "Serie atletica"]

static var _disegno: DisegnoOmini = null   # serve solo il suo «puppet»: uno per tutte le figure

var quale: int = 0
var divisa: Dictionary = {}
var aspetto: Dictionary = {}
var _fase: float = 3.6   # la corsa della figura atletica: le lineette si muovono
var _pittore: Pittore = Pittore.new(self)


static func chiudi() -> void:
	_disegno = null


func _init(i: int, uni: Dictionary, look: Dictionary) -> void:
	quale = i
	divisa = uni
	aspetto = look
	custom_minimum_size = Vector2(LARGA * 2, ALTA * 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(quale == 2)


func _process(delta: float) -> void:
	_fase = fmod(_fase + delta * 9.0, 40.0)
	queue_redraw()


func _draw() -> void:
	var k: float = minf(size.x / LARGA, size.y / ALTA)
	draw_set_transform(Vector2((size.x - LARGA * k) / 2.0, 0.0), 0.0, Vector2(k, k))
	var p: Pittore = _pittore
	p.px(0, 0, LARGA, ALTA, "#4b754f")
	for r in range(1, ALTA, 4):
		p.px(0, r, LARGA, 1, "#517d55")
	var x1: int = 31 if quale == 2 else 21   # la scia ha bisogno di posto dietro
	var x2: int = 73 if quale == 2 else 67
	if quale == 2:
		SerieATerra.atletica(p, x1, 26, 5.0, 0.0, _fase)
		SerieATerra.atletica(p, x2, 26, 5.0, 0.0, _fase + 1.7)
	else:
		SerieATerra.lancio(p, x1, 26, quale == 0)
		SerieATerra.lancio(p, x2, 26, quale == 0)
	if _disegno == null:
		_disegno = DisegnoOmini.new(p, null, null)
	var omini: DisegnoOmini = _disegno
	omini.p = p
	var corre: bool = quale == 2   # nella serie atletica corrono tutti e due: da fermi non si vedrebbe niente
	omini.a_ph_corrente = _fase if corre else 0.0
	omini.puppet(x1, 26, divisa, aspetto, 1, "run", _fase if corre else 0.0, 0.8 if corre else 0.0, 0.0, {})
	omini.a_ph_corrente = _fase + 1.7 if corre else 3.6
	omini.puppet(x2, 26, divisa, aspetto, 1, "run", _fase + 1.7 if corre else 3.6, 0.8, 0.0, {})
