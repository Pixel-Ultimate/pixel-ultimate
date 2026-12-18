class_name TribuneStacco
extends RefCounted
## Lo sfondo delle scene laterali: cielo, alberi, tribuna e cartelloni visti di lato, con una prospettiva propria. PWA: 20-ui/26-stacchi-tribune.js (cineRepeat, cineLandscape,
## cineFans, cineOutdoor, cineGrandstand, drawCineStands). I tifosi sono quelli della tribuna in campo (Pubblico.fan_figure); i cartelloni i primi piani del LED (Cartelloni).
## Nello Stadio d'Oro (V.vip) ci sono il cielo di notte, il tetto dorato e, alle mete, fari e fuochi (StadioOro).

const ROWS: Array = [[], [3], [4], [5], [4, 4], [5, 7]]
const TOP: Array = [0.0, 0.0, 0.43, 0.29, 0.2, 0.12]
const SKY: Array = ["#729bbb", "#677487", "#8b9aad"]
const CONCRETE: Array = [["#737989", "#858b9a"], ["#7e8c98", "#909eab"]]
const EDGE: String = "#292f42"

var sc: Scena
var pub: Pubblico
var trib: Tribune
var cart: Cartelloni
var cartelloni_a_parte: Callable
## Al primo disegno del fondale largo si colorano solo i posti visibili.
## Il fotogramma successivo completa le stesse texture sul lato destro.
var completa_file: bool = false
var _file: Dictionary = {}
var _figure_per_fila: Dictionary = {}
var _aspetto: Array = []
var _divise: Array = []
var _fila_da_preparare: int = 0
var _posto_da_preparare: int = 0
const POSTI_PER_FRAME: int = 6


func _init(scena: Scena, pubblico: Pubblico, tribune: Tribune, cartelloni: Cartelloni) -> void:
	sc = scena
	pub = pubblico
	trib = tribune
	cart = cartelloni


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


## PWA: cineRepeat(width,gap,offset,draw). Ripete un disegno a passo gap lungo la larghezza, spostato di offset.
func _ripeti(width: float, gap: float, offset: float, disegna: Callable) -> void:
	var primo: int = int(floor((offset - gap) / gap))
	var ultimo: int = int(ceil((offset + width + gap) / gap))
	for i in range(primo, ultimo + 1):
		disegna.call(_ri(i * gap - offset), i)


## PWA: cineLandscape(w,h,y,shift,land,wx).
func paesaggio(w: float, h: float, y: float, shift: float, land: String, wx: int) -> void:
	var p: Scena = sc
	p.px(-5, -5, w + 10, h + 10, SKY[wx])
	var nuvola: String = "#798594" if wx == 1 else "#a6b8c8"
	_ripeti(w, maxf(110.0, sc.vw() * 0.34), shift * 0.17, func(x: int, i: int) -> void:
		var cy: int = _ri(h * (0.13 + (sc.ihash(i, 2) % 4) * 0.065))
		p.px(x, cy + 4, 36, 5, nuvola)
		p.px(x + 7, cy + 1, 22, 3, nuvola)
		p.px(x + 15, cy - 2, 8, 3, nuvola))
	if y < 20.0:
		return
	p.px(-5, y - 18, w + 10, 25, "#a4b3bd" if wx == 2 else "#61766c")
	var passo: float = maxf(30.0, h * 0.36)
	_ripeti(w, passo, shift * 0.4, func(x: int, i: int) -> void:
		var seed_: int = sc.ihash(i, 48)
		var kind: String = trib.tree_kind(land, seed_)
		var alto: int = _ri(h * (0.23 + (seed_ % 4) * 0.045))
		var basso: float = y - 2.0 - seed_ % 5
		var top: float = basso - alto
		var foglia: String = "#617c77" if wx == 2 else "#41645b"
		var luce: String = "#81968e" if wx == 2 else "#527664"
		if kind == "abete":
			for r in 3:
				var span: float = alto * (0.23 + r * 0.1)
				var hy: float = top + _ri(alto * r * 0.23)
				var k: int = 0
				while k < _ri(alto * 0.48):
					var half: int = _ri(span * k / (alto * 0.48))
					p.px(x - half, hy + k, half * 2 + 1, 2, "#c4cfd9" if (k == 0 and wx == 2) else foglia)
					k += 2
		else:
			var alta: bool = kind == "cipresso" or kind == "pioppo"
			var rx: int = _ri(alto * 0.17) if alta else _ri(alto * 0.44)
			var ry: int = _ri(alto * 0.48) if alta else _ri(alto * 0.22)
			p.px(x - 1, top + ry, 3, alto - ry, "#665b51")
			p.pell(x, top + ry, rx, ry, foglia)
			p.pell(x - 2, top + ry - 2, maxi(2, rx - 4), maxi(1, ry - 3), luce)
			if wx == 2:
				p.px(x - 3, top + 1, 6, 2, "#c4cfd9"))


## PWA: cineFans(a,b,y,row,offset,V,{standing,seated,aisle,mosaic,cheer,t}).
## Le figure non dipendono dalla posizione dei cartelloni. Si possono preparare
## prima del primo duello senza anticipare l'animazione né consumare numeri casuali.
func _controlla_divise() -> void:
	var divise: Array = [sc.lv, sc.wx, sc.land, sc.v.get("big"), sc.v.get("vip"), sc.uni[0]["shirt"], sc.uni[1]["shirt"],
		sc.uni[0].get("shorts"), sc.uni[1].get("shorts")]
	if divise != _divise:
		_divise = divise
		_figure_per_fila.clear()
		_fila_da_preparare = 0
		_posto_da_preparare = 0


func prepara_posti() -> bool:
	if sc.lv < 2 or pub.diretto or sc.vw() <= 0:
		return false
	_controlla_divise()
	var fila: int = _fila_da_preparare
	if fila >= ROWS[sc.lv][0] + (ROWS[sc.lv][1] if sc.lv >= 4 else 0):
		return false
	var x: int = _posto_da_preparare * 10 - 5
	tifosi(x, x + POSTI_PER_FRAME * 10 - 1, 0, fila, 0, {"prepara": true})
	_posto_da_preparare += POSTI_PER_FRAME
	if x + POSTI_PER_FRAME * 10 > sc.vw() + 5:
		_posto_da_preparare = 0
		_fila_da_preparare += 1
	return true


func tifosi(a: float, b: float, y: float, row: int, offset: float, o: Dictionary) -> void:
	var V: Dictionary = sc.v
	var standing: bool = o.get("standing", false)
	var seated: bool = o.get("seated", false)
	var aisle: float = float(o.get("aisle", 0))
	var mosaic: bool = o.get("mosaic", false)
	var cheer: bool = o.get("cheer", false)
	var t: float = float(o.get("t", 0.0))
	var gap: float = 21.0 if standing else 10.0
	var stagger: float = gap / 2.0 if row % 2 != 0 else 0.0
	var seat: String = "#4a2f95" if Js.vero(V.get("vip")) else Pittore.c_shade(sc.uni[sc.side()]["shirt"], -0.44)
	var fill: float = float(V.get("fill", 0.45))
	# Il confine resta fermo sullo schermo mentre i posti scorrono. Solo la posizione
	# e il salto dipendono dal fotogramma, le opzioni sono comuni all'intera fila.
	var casa: int = sc.side()
	var confine: float = pub.confine_tifoserie()
	var larghezza: float = sc.vw()
	var buio: float = -0.39 if row > 5 else -0.26
	var riposo: Dictionary = {"dark": buio, "far": row >= 3, "arms": false}
	var esulta: Dictionary = {"dark": buio, "far": row >= 3, "arms": true}
	var tela: CanvasItem = sc.p.tela as CanvasItem if sc.p != null else null
	var fila: Fila
	var larghezza_fila: int = maxi(int(larghezza), ceili(b - 5.0))
	var prepara: bool = o.get("prepara", false)
	if prepara:
		if not _figure_per_fila.has(row):
			_figure_per_fila[row] = {}
		fila = Fila.new(_figure_per_fila[row])
	elif tela != null and not pub.diretto:
		if completa_file:
			b = minf(b, larghezza + 5.0 - (tela as Node2D).position.x)
		var origine: int = _ri(stagger - offset)
		var primo: int = ceili((a - origine) / gap)
		var ultimo: int = floori((b - origine) / gap)
		var cambio: int = floori((confine * larghezza / Campo.FIELD_L - origine) / gap)
		if ((origine + cambio * gap) / larghezza) * Campo.FIELD_L < confine:
			cambio += 1
		# Larghezza dei corridoi e distanze tra i posti sono intere. Al bordo
		# del corridoio conta da quale lato del pixel cade lo scorrimento.
		var bordo: int = int(signf(origine + offset - stagger)) if aisle > 0 else 0
		# I bordi sinistro, destro e allineato al pixel condividono le figure.
		var indice: int = -1 if standing else row * 3 + 1 + bordo
		fila = _file.get(indice)
		if fila == null:
			var id_fila: int = -1 if standing else row
			if not _figure_per_fila.has(id_fila):
				_figure_per_fila[id_fila] = {}
			fila = Fila.new(_figure_per_fila[id_fila])
			_file[indice] = fila
		if fila.trasla(tela, origine, int(y), [primo, ultimo, cambio], cheer, sc.tick):
			return
	var i: int = int(floor((a + offset - stagger) / gap))
	while true:
		var x: int = _ri(i * gap - offset + stagger)
		if x > b:
			break
		if x < a:
			i += 1
			continue
		if aisle != 0.0 and absf(x + offset - _ri((x + offset) / aisle) * aisle) < 8.0:
			i += 1
			continue
		var seed_: int = Pittore.ihash(i, row + 801)
		if seed_ % 1000 >= 1000.0 * fill * (0.72 if standing else 0.88):
			if seated:
				var paint: String = ("#e5b53a" if Js.vero(V.get("vip")) else "#8997ad") if (mosaic and ((i >> 2) + row) % 3 == 0) else seat
				if fila != null:
					fila.seggiolino(x, paint)
				else:
					_seggiolino(sc.p, x, y, paint)
			i += 1
			continue
		var salto: int = 2 if (cheer and seed_ % 3 == 0 and sin(t * 26.0 + seed_) > 0.0) else 0
		var wxm: float = clampf((float(x) / larghezza) * Campo.FIELD_L, 0.0, Campo.FIELD_L + 10.0)
		var squadra: int = Pubblico.squadra_posto(wxm, seed_, casa, confine)
		var opzioni: Dictionary = esulta if salto != 0 else riposo
		if fila != null:
			fila.tifoso(pub, i, x, seed_, squadra, standing, salto, opzioni)
		else:
			pub.fan_figure(x, int(y - salto), seed_, squadra, standing, opzioni)
		i += 1
	if fila != null and not prepara:
		# Il confine delle tifoserie è nel campo visibile. Per la texture
		# occorre anche il tratto che entrerà da destra durante la corsa.
		fila.disegna(tela, int(y), larghezza_fila)


static func _seggiolino(p: Pittore, x: int, y: float, colore: String) -> void:
	p.px(x - 3, y - 4, 7, 4, EDGE)
	p.px(x - 2, y - 4, 5, 2, colore)
	p.px(x - 2, y - 1, 5, 1, colore)


## Durante la corsa i posti traslano insieme. Una sola immagine per fila,
## ricomposta solo se cambiano posti visibili, maglie, bandiere o salti.
class Fila:
	# La bandiera del tifoso in piedi arriva 18 pixel sopra i piedi, 20 se salta.
	const PIEDI: int = 20
	const CELLA: Rect2i = Rect2i(0, 0, 11, PIEDI + 1)
	var _figure: Dictionary
	var _posti: Array[Image] = []
	var _ascisse: PackedInt32Array = []
	var _n: int
	var _x: int
	var _cambiata: bool
	var _immagine: Image
	var _texture: ImageTexture

	var _origine: int
	var _assetto: Array = []
	var _bandiere: PackedInt64Array = []
	var _tick: float

	func _init(figure: Dictionary) -> void:
		_figure = figure

	func trasla(tela: CanvasItem, origine: int, y: int, assetto: Array, esulta: bool, tick: float) -> bool:
		if not esulta and assetto == _assetto and not _mosse(tick):
			if _n > 0:
				tela.draw_texture(_texture, Vector2(_x - _origine + origine - 3, y - PIEDI))
			return true
		_assetto = [] if esulta else assetto
		_tick = tick
		_bandiere.clear()
		_origine = origine
		_n = 0
		_cambiata = false
		return false

	func _mosse(tick: float) -> bool:
		for seme in _bandiere:
			if (sin(tick * 5.0 + seme) > 0.0) != (sin(_tick * 5.0 + seme) > 0.0):
				return true
		return false

	func _posto(x: int, figura: Image) -> void:
		if _n == 0:
			_x = x
		if _n == _posti.size():
			_posti.append(figura)
			_ascisse.append(x - _x)
			_cambiata = true
		elif _posti[_n] != figura or _ascisse[_n] != x - _x:
			_posti[_n] = figura
			_ascisse[_n] = x - _x
			_cambiata = true
		_n += 1

	func seggiolino(x: int, colore: String) -> void:
		var figura: Image = _figure.get(colore)
		if figura == null:
			var reg: RegistroDisegno = RegistroDisegno.new()
			TribuneStacco._seggiolino(Pittore.new(reg), 0, 0, colore)
			figura = _scrivi(reg, 0)
			_figure[colore] = figura
		_posto(x, figura)

	func tifoso(pub: Pubblico, i: int, x: int, seme: int, squadra: int, in_piedi: bool, salto: int, opzioni: Dictionary) -> void:
		var bandiera: bool = pub.ha_bandiera(seme, squadra)
		if bandiera and not PubblicoGpu.fermi:
			_bandiere.append(seme)
		var mossa: bool = bandiera and not PubblicoGpu.fermi and sin(pub.sc.tick * 5.0 + seme) > 0.0
		var chiave: int = (i << 4) | ((squadra + 1) << 2) | salto | int(mossa)
		var figura: Image = _figure.get(chiave)
		if figura == null:
			var reg: RegistroDisegno = pub.disegna_registro(seme, squadra, in_piedi, opzioni, bandiera)
			figura = _scrivi(reg, salto)
			_figure[chiave] = figura
		_posto(x, figura)

	func _scrivi(reg: RegistroDisegno, salto: int) -> Image:
		var img: Image = Image.create_empty(CELLA.size.x, CELLA.size.y, false, Image.FORMAT_RGBA8)
		for j in reg.rett.size():
			var r: Rect2i = Rect2i(reg.rett[j])
			r.position += Vector2i(3, PIEDI - salto)
			img.fill_rect(r, reg.colori[j])
		return img

	func disegna(tela: CanvasItem, y: int, larghezza: int) -> void:
		if _n < _posti.size():
			_posti.resize(_n)
			_ascisse.resize(_n)
			_cambiata = true
		if _n == 0:
			return
		if _cambiata:
			# Margine di 5 per lato, più una cella. Le bandiere si sovrappongono
			# al posto successivo nello stesso ordine del disegno diretto.
			if _immagine == null:
				_immagine = Image.create_empty(larghezza + 10 + CELLA.size.x, CELLA.size.y, false, Image.FORMAT_RGBA8)
			else:
				_immagine.fill(Color(0, 0, 0, 0))
			for j in _n:
				_immagine.blit_rect_mask(_posti[j], _posti[j], CELLA, Vector2i(_ascisse[j], 0))
			if _texture == null:
				_texture = ImageTexture.create_from_image(_immagine)
			else:
				_texture.update(_immagine)
		tela.draw_texture(_texture, Vector2(_x - 3, y - PIEDI))


## PWA: cineOutdoor(w,h,shift,V,lv,land,wx,cheer,t). Campetti: rete, tifosi in piedi e una piccola tribuna.
func _aperto(w: float, h: float, shift: float, lv: int, land: String, wx: int, cheer: bool, t: float) -> void:
	var p: Scena = sc
	var floor_: float = h - 5.0
	var back: int = _ri(h * 0.81)
	paesaggio(w, h, back, shift, land, wx)
	var hc: Array = Tribune.HOUSE.get(land, Tribune.HOUSE["IT"])
	var wall: String = hc[0]
	var roof: String = hc[1]
	var ax: int = _ri(sc.vw() * (0.68 if lv == 0 else 0.12) - shift * 0.24)
	var wide: int = _ri(maxf(52.0, h * 0.66))
	var roof_y: int = back - _ri(h * 0.21)
	p.px(ax, roof_y, wide, back - roof_y, EDGE)
	p.px(ax + 2, roof_y + 2, wide - 4, back - roof_y - 2, Pittore.c_shade(wall, -0.22))
	for sl in 6:
		p.px(ax - 7 + sl * 2, roof_y - 1 - sl, wide + 14 - sl * 4, 1, "#d9e1e9" if wx == 2 else Pittore.c_shade(roof, -0.1))
	var x: int = ax + 10
	while x < ax + wide - 10:
		p.px(x, roof_y + 7, 8, 6, "#46596a")
		p.px(x + 1, roof_y + 8, 6, 2, "#7891a3")
		x += 16
	p.px(ax + wide - 12, back - 10, 7, 10, "#5e554d")
	p.px(-5, back, w + 10, h - back, "#697e6e")
	var offset: float = shift * 0.95
	tifosi(-5, w + 5, floor_, 0, offset, {"standing": true, "cheer": cheer, "t": t})
	var fence_top: float = floor_ - _ri(h * 0.17)
	var post_gap: float = maxf(29.0, _ri(h * 0.31))
	var y: float = fence_top + 3.0
	while y < floor_:
		var start: int = -((_ri(offset) + int(y)) % 8)
		var xx: int = start
		while xx < w + 6:
			p.px(xx, y, 1, 1, "rgba(209,222,227,.37)")
			xx += 8
		y += 4.0
	p.px(-5, fence_top, w + 10, 2, "#526268")
	p.px(-5, floor_ - 1, w + 10, 2, "#526268")
	_ripeti(w, post_gap, offset, func(px_: int, _i: int) -> void:
		p.px(px_, fence_top - 2, 3, floor_ - fence_top + 4, "#43565e")
		p.px(px_, fence_top - 2, 1, floor_ - fence_top + 4, "#86999d"))
	if lv == 0:
		return
	var span: int = _ri(sc.vw() * 0.53)
	var a: int = _ri((sc.vw() - span) / 2.0 - shift * 0.69)
	var b: int = a + span
	var steps: int = ROWS[1][0]
	var rise: int = maxi(11, _ri(h * 0.1))
	var top: float = floor_ - (steps - 1) * rise
	var deck: String = "#9da8b6" if land == "US" else "#9c8f76"
	p.px(a - 3, top - 7, span + 6, floor_ - top + 9, "#526268")
	for row in range(steps - 1, -1, -1):
		var yy: float = floor_ - row * rise
		p.px(a, yy - rise + 5, span, rise + 2, Pittore.c_shade(deck, -0.30))
		p.px(a, yy - 2, span, 3, deck)
		p.px(a, yy + 1, span, 2, "#4b535d")
		tifosi(a + 6, b - 6, yy - 2, row, offset, {"cheer": cheer, "t": t})
	for xs in [a, _ri((a + b) / 2.0), b]:
		p.p.pline(xs - 3, floor_ + 2, xs + 5, top - 7, "#3d4854", 2)
		p.px(xs, top - 6, 2, floor_ - top + 8, "#a4aeb5")


## PWA: cineGrandstand(w,h,shift,V,lv,land,wx,cheer,t). La tribuna dei livelli 2-5, con il tetto, le due fasce e i tralicci.
func _tribuna(w: float, h: float, shift: float, lv: int, land: String, wx: int, cheer: bool, t: float) -> void:
	var p: Scena = sc
	var V: Dictionary = sc.v
	var vip: bool = Js.vero(V.get("vip"))
	var top: int = _ri(h * TOP[lv])
	var home: String = sc.uni[sc.side()]["shirt"]
	var col: Array = StadioOro.ORO_STEP if vip else CONCRETE[1 if (land == "US" and lv == 2) else 0]
	var rails: float = shift * 0.75
	var gap: float = maxf(100.0, _ri(h * 1.1))
	var two: bool = lv >= 4
	var roof: bool = lv >= 3
	var deck_gap: int = maxi(8, _ri(h * 0.09)) if two else 0
	var roof_h: int = maxi(6, _ri(h * (0.14 if lv == 5 else (0.105 if lv == 3 else 0.075)))) if roof else 0
	var front: float = h - 5.0
	var roof_y: int = top + roof_h
	if vip:
		StadioOro.cielo(p, -5, maxi(30, roof_y + 2), int(w) + 5)
	else:
		paesaggio(w, h, float(top) if lv <= 3 else 0.0, shift, land, wx)
	var support: String = "#e5b53a" if vip else ("#68748c" if lv == 5 else "#8d98a8")
	if lv == 5 and not vip:   # tralicci dietro il tetto e batterie di fari
		_ripeti(w, gap * 1.6, rails * 0.46, func(x: int, i: int) -> void:
			var y: int = 2 + (i & 1) * 4
			p.px(x - 2, y + 5, 5, top - y + 4, "#586478")
			var j: int = y + 6
			while j < top:
				p.px(x - 2, j, 5, 1, "#8892a3")
				j += 4
			p.px(x - 11, y, 23, 7, EDGE)
			for k in 4:
				p.px(x - 9 + k * 5, y + 2, 4, 2, "#fff1c1"))
	p.px(-5, roof_y, w + 10, front - roof_y, col[0])
	var lower_top: int = (_ri(roof_y + (front - roof_y) * 0.49) + deck_gap) if two else roof_y
	var gruppi: Array = [[roof_y, lower_top - deck_gap, ROWS[lv][1]], [lower_top, front, ROWS[lv][0]]] if two else [[lower_top, front, ROWS[lv][0]]]
	var index: int = 0
	for gr in gruppi:
		var start: float = gr[0]
		var end: float = gr[1]
		var rows: int = gr[2]
		var rise: float = (end - start) / rows
		for r in rows:
			var y0: int = _ri(start + r * rise)
			var y1: int = _ri(start + (r + 1) * rise)
			var shaded: bool = roof and start == roof_y and (two or r == 0)
			var paint: String = Pittore.c_shade(col[r % 2], -0.27 if shaded else -0.09)
			p.px(-5, y0, w + 10, y1 - y0, paint)
			p.px(-5, y1 - 2, w + 10, 1, "#bdcad6" if wx == 2 else Pittore.c_shade(paint, 0.30))
			tifosi(-5, w + 5, y1 - 2, index, rails, {"seated": roof, "aisle": gap, "mosaic": lv == 5, "cheer": cheer, "t": t})
			index += 1
		_ripeti(w, gap, rails, func(x: int, _i: int) -> void:
			p.px(x - 5, start, 11, end - start, "#788291")
			p.px(x - 5, start, 1, end - start, "#495567")
			p.px(x + 5, start, 1, end - start, "#a7b1bf")
			for rr in range(1, rows + 1):
				p.px(x - 3, _ri(start + rr * rise) - 2, 7, 1, "#a0acbb"))
	if two:
		var y: int = lower_top - deck_gap
		p.px(-5, y, w + 10, deck_gap, EDGE)
		p.px(-5, y, w + 10, 1, "#a2adba")
		p.px(-5, y + deck_gap - 1, w + 10, 1, "#141b2d")
		_ripeti(w, 27.0, shift * 1.1, func(x: int, i: int) -> void: p.px(x, y + _ri(deck_gap / 2.0), 25, 2, "#d2a65b" if i % 4 == 0 else Pittore.c_shade(home, -0.23)))
	if roof:
		_ripeti(w, gap, rails, func(x: int, _i: int) -> void:
			if lv == 3:
				p.px(x - 2, roof_y, 4, front - roof_y, "#566474")
				p.px(x - 2, roof_y, 2, front - roof_y, support)
				p.p.pline(x - 1, roof_y + 7, x + 9, roof_y - 2, "#566474", 2)
			else:
				p.px(x - 3, roof_y, 6, front - roof_y, "#454f65")
				p.px(x - 2, roof_y, 2, front - roof_y, support)
				if lv == 5:
					p.p.pline(x, roof_y + 2, x + 20, top + 4, "#8794a7", 2))
		var fascia: String = "#8091a2" if lv == 3 else Pittore.c_shade(home, -0.37)
		p.px(-5, top, w + 10, roof_h, EDGE)
		p.px(-5, top + 2, w + 10, maxi(2, roof_h - 5), fascia)
		p.px(-5, top + 1, w + 10, 1, "#dae5ea" if wx == 2 else "#a4b0bf")
		if lv == 3:
			p.px(-5, roof_y - 4, w + 10, 1, "#a7b4bd")
			p.px(-5, roof_y - 2, w + 10, 2, "#434e60")
		if lv == 5:
			_ripeti(w, 24.0, rails, func(x: int, _i: int) -> void: p.px(x, roof_y - 4, 8, 2, "#edd4a2"))
	else:
		p.px(-5, top - 5, w + 10, 6, "#9099a8")
		p.px(-5, top - 5, w + 10, 1, "#bec6cf")
	if vip:
		StadioOro.tetto_primo_piano(p, int(w), top, roof_h, int(front), shift)
	p.px(-5, front, w + 10, h - front, EDGE)


## PWA: drawCineStands(w,y,boardH,u,travel,cheer,t). Lo sfondo: tribune o campetto e, davanti, i cartelloni che scorrono.
func disegna(w: float, y: float, board_h: float, u: float, travel: float, cheer: bool, t: float) -> void:
	var lv: int = sc.lv
	var land: String = sc.land
	var wx: int = sc.wx
	var aspetto: Array = [w, y, board_h, lv, wx, land, sc.v.get("v"), sc.v.get("my"), sc.v.get("big"), sc.v.get("fill"), sc.v.get("vip"), PubblicoGpu.fermi, sc.uni[0]["shirt"], sc.uni[1]["shirt"],
		sc.uni[0].get("shorts"), sc.uni[1].get("shorts")]
	completa_file = w > sc.vw() and aspetto != _aspetto and sc.p.tela is Node2D
	if aspetto != _aspetto:
		_aspetto = aspetto
		_file.clear()
		_controlla_divise()
	var shift: float = travel * u
	if lv <= 1:
		_aperto(w, y + board_h, shift, lv, land, wx, cheer, t)
	else:
		_tribuna(w, y, shift, lv, land, wx, cheer, t)
	var bw: int = _ri(u * (3.2 if lv <= 1 else 4.6))
	var altezza: int = _ri(board_h * (0.48 if lv == 0 else 0.64)) if lv <= 1 else int(board_h)
	var quota: float = y + board_h - altezza
	var seq: Array = cart.sequenza()
	if cartelloni_a_parte.is_valid():
		cartelloni_a_parte.call(w, quota, bw, altezza, shift * 1.6, seq)
	else:
		disegna_cartelloni(w, quota, bw, altezza, shift * 1.6, seq)


func disegna_cartelloni(w: float, y: float, bw: int, altezza: int, offset: float, seq: Array) -> void:
	var lv: int = sc.lv
	var spacing: float = bw * 3.0 if lv == 0 else (_ri(bw * 1.65) if lv == 1 else float(bw))
	_ripeti(w, spacing, offset, func(x: int, i: int) -> void:
		var index: int = posmod(i % seq.size(), seq.size())
		cart.cartellone_primo_piano(x, y, bw - 1 if lv >= 2 else bw, altezza, seq[index]))
