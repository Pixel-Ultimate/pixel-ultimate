class_name Tribune
extends RefCounted
## Le tribune e il paesaggio sopra il campo. PWA: 20-ui/23-tribune.js. Il livello dell'impianto (vnLv, 0-5) decide che cosa c'e' oltre i cartelloni:
## 0 campo comunale (rete, gente in piedi, alberi, spogliatoi), 1 tribunetta in tubi, 2 gradoni di cemento, 3 seggiolini e pensilina, 4 stadio con anello
## superiore, LED e tetto, 5 grande stadio con tetto, fari e piloni. Lo Stadio d'Oro e' in stadio_oro.gd; cartelloni, cameraman e neve spalata
## sono in cartelloni.gd e bordocampo.gd.

const SKY: Array = ["#8fd0f2", "#8f9cad", "#c9d3df"]
const STEP_LV: Array = [null, null, ["#7c8396", "#6e7588"], ["#7a8194", "#6b7285"], ["#737a8d", "#646b7e"], ["#6f7689", "#60677a"]]
const STEP_US: Array = ["#aeb6c2", "#99a2af"]   # negli USA le tribune basse sono in alluminio
const STAND_ROWS: Array = [0, 3, 3, 4, 12, 15]
const BLEACH_HALF: float = 13.0
const NEAR_RMAX: int = 3   # la tribuna vicina, oltre NEAR_RMAX file, e' una trama
const STAND_LO: Array = [0, 0, 3, 4, 7, 7]
const STAND_UP: Array = [0, 0, 0, 0, 5, 8]
const AISLE_STEP: float = 14.0
const AISLE_OFF: float = 7.0
const AISLE_W: float = 1.3
const HOUSE: Dictionary = {"IT": ["#e9d3a6", "#c0562f"], "UK": ["#a5523a", "#4a4f5c"], "US": ["#ece7dc", "#5a5f6a"], "DE": ["#dcd6c8", "#7a3a2a"], "FR": ["#e6dcc6", "#8a4a33"], "BE": ["#d6cbb8", "#5f3a2c"], "EU": ["#dcd6c8", "#7a3a2a"]}
const CT_W: int = 60
const CT_H: int = 20

var sc: Scena
var pub: Pubblico
## Quale parte si disegna: il cielo con le nuvole (strato a parte, si muove) o le tribune (si ridisegnano solo se serve).
var solo_cielo: bool = false
var senza_cielo: bool = false
var _tiles: Dictionary = {}
## Il LED del parapetto (livelli 4-5): riga in pixel e colori, per StratoLed. Vuoto se non c'e'.
var led: Dictionary = {}


## Lo Stadio d'Oro: il cielo stellato largo quanto lo schermo, a partire da questo punto dello strato (0 = tutto lo strato).
var cielo_x: int = 0
var cielo_w: int = 0


func _init(scena: Scena, pubblico: Pubblico) -> void:
	sc = scena
	pub = pubblico


## PWA: drawStands(y0). y0 = bordo alto del campo sullo schermo.
func draw_stands(y0: int) -> void:
	if not solo_cielo:
		led = {}
	if y0 <= sc.bar():
		return   # la fascia e' sotto la barra: non si vede
	var lv: int = sc.lv
	var wx: int = sc.wx
	var land: String = sc.land
	var front: int = y0 - 3
	var rows: int = STAND_ROWS[lv]
	# sopra le tribune basse (o dietro la rete) si vede il paesaggio: cielo, alberi, spogliatoi
	if lv <= 1:
		var yb: int = y0 - 12
		if yb > sc.bar():
			if not senza_cielo:
				sc.px(0, sc.bar(), sc.vw(), yb - sc.bar() + 2, SKY[wx])
				draw_clouds(yb, wx)
			if not solo_cielo:
				draw_trees(yb + 2, land, wx)
				clubhouse(yb + 2, land, wx)
	if solo_cielo and lv <= 1:
		return
	if lv == 0:
		standing_fans(y0, null)
		draw_fence_top(y0, null)
	elif lv == 1:
		var a: float = Campo.FIELD_L / 2.0 - BLEACH_HALF
		var b: float = Campo.FIELD_L / 2.0 + BLEACH_HALF
		standing_fans(y0, [a - 1.0, b + 1.0])
		draw_fence_top(y0, [a, b])
		bleacher(front, a, b, land)
	else:
		concrete_stand(front, lv, land, wx)
	# striscione, cartelloni, cameraman e neve: cartelloni.gd e bordocampo.gd (li chiama la scenografia dopo le tribune)


# ---------------------------------------------------------------- paesaggio

## PWA: treeKind(land,h). Alberi del paese: pini e cipressi in Italia, conifere negli USA, chioma tonda nel resto d'Europa.
func tree_kind(land: String, h: int) -> String:
	if land == "IT":
		return "pino" if h % 5 < 3 else "cipresso"
	if land == "US":
		return "abete" if h % 4 != 0 else "tondo"
	if land == "UK":
		return "tondo" if h % 5 != 0 else "pioppo"
	return "tondo" if h % 3 != 0 else "pioppo"


## PWA: drawTrees(yb,land,wx).
func draw_trees(yb: int, land: String, wx: int) -> void:
	var step: float = 6.5
	var k0: int = int(floor((sc.x_lo - 12.0) / step))
	var k1: int = int(ceil((sc.x_hi + 12.0) / step))
	var dk: float = -0.14 if wx == 1 else 0.0
	var g1: String = sc.shade("#2f6a2c", dk)
	var g2: String = sc.shade("#3f8138", dk)
	var g3: String = sc.shade("#24502a", dk)
	var tr: String = "#5a3c24"
	var sn: String = "#f4f8fc"
	var sn2: String = "#d5e0ec"
	for pas in 2:   # due file: quella lontana piu' scura e piu' in alto
		for k in range(k0, k1 + 1):
			var h: int = sc.ihash(k, pas * 91 + 17)
			if pas == 0 and h % 3 == 0:
				continue
			var x: int = sc.sxw(k * step + (h % 50) / 10.0 + (3.0 if pas == 1 else 0.0))
			var y: int = yb - (0 if pas == 1 else 3)
			var kd: String = tree_kind(land, h >> 4)
			var sz: float = 0.8 + ((h >> 9) % 5) * 0.1
			var far: bool = pas == 0
			var c1: String = sc.shade(g1, -0.12) if far else g1
			var c2: String = sc.shade(g2, -0.12) if far else g2
			var c3: String = sc.shade(g3, -0.12) if far else g3
			if kd == "pino":
				var th: int = Scena.ri(10.0 * sz)
				var rx: int = Scena.ri(9.0 * sz)
				var ry: int = 3
				sc.px(x, y - th, 2, th, tr)
				sc.pell(x + 1, y - th - 1, rx, ry, c3)
				sc.pell(x, y - th - 2, rx - 1, ry - 1, c1)
				sc.pell(x - 2, y - th - 3, Scena.ri(rx * 0.6), 1, c2)
				if wx == 2:
					sc.px(x - rx + 2, y - th - 4, 2 * rx - 3, 1, sn)
					sc.px(x - Scena.ri(rx * 0.6), y - th - 5, Scena.ri(rx * 1.1), 1, sn)
			elif kd == "cipresso" or kd == "pioppo":
				var ry2: int = Scena.ri((11.0 if kd == "cipresso" else 9.0) * sz)
				var rx2: int = 2 if kd == "cipresso" else 3
				sc.px(x, y - 2, 1, 3, tr)
				sc.pell(x, y - ry2 - 1, rx2 + 1, ry2, c3)
				sc.pell(x - 1, y - ry2 - 2, rx2, ry2 - 1, c3 if kd == "cipresso" else c1)
				sc.px(x - 1, y - 2 * ry2 + 1, 1, Scena.ri(ry2 * 0.8), c2)
				if wx == 2:
					sc.px(x - 1, y - 2 * ry2 - 1, 2, 2, sn)
					sc.px(x - rx2, y - ry2 - 2, 1, 2, sn2)
			elif kd == "abete":
				var hh: int = Scena.ri(16.0 * sz)
				sc.px(x, y - 3, 1, 4, tr)
				for i in hh:
					var w: int = 1 + Scena.ri((hh - i) * 0.55) + (1 if i % 4 == 0 else 0)
					sc.px(x - w, y - 3 - i, 2 * w + 1, 1, c2 if i % 4 == 0 else c3)
					if wx == 2 and i % 4 == 0:
						sc.px(x - w + 1, y - 3 - i, w, 1, sn)
			else:
				var r: int = Scena.ri(5.5 * sz)
				sc.px(x, y - 4, 2, 5, tr)
				sc.pell(x + 1, y - r - 3, r + 1, r, c3)
				sc.pell(x, y - r - 4, r, r - 1, c1)
				sc.pell(x - Scena.ri(r * 0.4), y - r - Scena.ri(r * 0.6) - 4, Scena.ri(r * 0.5), Scena.ri(r * 0.4), c2)
				if wx == 2:
					sc.pell(x, y - 2 * r - 2, Scena.ri(r * 0.8), 1, sn)
					sc.px(x - Scena.ri(r * 0.5), y - 2 * r - 1, r, 1, sn2)


## PWA: clubhouse(yb,land,wx). Gli spogliatoi del campo: intonaco e coppi in Italia, mattoni in Inghilterra, legno bianco negli USA.
func clubhouse(yb: int, land: String, wx: int) -> void:
	var hc: Array = HOUSE.get(land, HOUSE["IT"])
	var wall: String = hc[0]
	var roof: String = hc[1]
	var a: int = sc.sxw(Campo.FIELD_L * 0.74)
	var b: int = sc.sxw(Campo.FIELD_L * 0.74 + 13.0)
	if b < 0 or a > sc.vw():
		return
	var w: int = b - a
	sc.px(a - 1, yb - 9, w + 2, 10, Pittore.OUT)
	sc.px(a, yb - 8, w, 8, wall)
	var x: int = a + 3
	while x < b - 3:   # finestre
		sc.px(x, yb - 6, 3, 2, "#2b3c5a")
		sc.px(x, yb - 6, 3, 1, "#5c7fa8")
		x += 6
	sc.px(a + Scena.ri(w * 0.45), yb - 5, 3, 5, "#5a3c24")   # porta
	for i in 4:
		sc.px(a - 2 + i, yb - 10 - i, w + 4 - 2 * i, 1, Pittore.OUT if i == 0 else (("#f4f8fc" if i > 1 else "#dfe8f2") if wx == 2 else roof))
	sc.px(a + 1, yb - 14, w - 2, 1, Pittore.OUT)


# ---------------------------------------------------------------- campo comunale: rete e gente in piedi

## PWA: drawFenceTop(y0,gap). gap = [a, b] in metri: la tribunetta, dove la rete non c'e'.
func draw_fence_top(y0: int, gap: Variant) -> void:
	var t: int = y0 - 15
	var k0: int = int(floor(sc.x_lo / 3.0)) - 1
	var k1: int = int(ceil(sc.x_hi / 3.0)) + 1
	var ga: int = sc.sxw(gap[0]) if gap != null else -1
	var gb: int = sc.sxw(gap[1]) if gap != null else -1
	if gap != null:
		_rete(0, ga, t, y0)
		_rete(gb, sc.vw(), t, y0)
	else:
		_rete(0, sc.vw(), t, y0)
	for k in range(k0, k1 + 1):
		var x: int = sc.sxw(k * 3.0)
		if gap != null and x >= ga and x <= gb:
			continue
		sc.px(x, t, 1, y0 - 3 - t, "#4a5062")
		sc.px(x, t, 1, 1, "#9aa2b2")


## Un tratto di rete tra a e b (in pixel), evitando la tribunetta (il seg di drawFenceTop).
func _rete(a: int, b: int, t: int, y0: int) -> void:
	if b <= a:
		return
	sc.px(a, t + 1, b - a, 1, "rgba(52,58,74,.8)")
	sc.px(a, y0 - 4, b - a, 1, "rgba(52,58,74,.7)")
	var x: int = -posmod(sc.cx(), 4)
	x += ((maxi(a, sc.sxw(sc.x_lo)) - x) / 4) * 4   # solo il tratto disegnato (la PWA disegna quello che si vede)
	var x_fine: int = mini(b, sc.sxw(sc.x_hi) + 4)
	while x < x_fine:
		var y: int = t + 2
		while y < y0 - 4:
			var xx: int = x + ((y >> 1) & 1) * 2
			if xx >= a and xx < b:   # il ritaglio rect(a, t+2, b-a, ...) della PWA
				sc.px(xx, y, 1, 1, "rgba(215,222,234,.28)")
			y += 3
		x += 4


## PWA: standingFans(y0,V,skip).
func standing_fans(y0: int, skip: Variant) -> void:
	var step: float = 1.9
	var k0: int = int(floor((sc.x_lo - 2.0) / step))
	var k1: int = int(ceil((sc.x_hi + 2.0) / step))
	var feet: int = y0 - 5
	var fill: float = float(sc.v["fill"])
	for k in range(k0, k1 + 1):
		var h: int = sc.ihash(k, 5)
		var wxm: float = k * step + ((h >> 3) % 7) * 0.1
		if skip != null and wxm > skip[0] and wxm < skip[1]:
			continue
		if (h % 1000) / 1000.0 >= fill * 0.8:
			continue
		pub.fan_figure(sc.sxw(wxm), feet, h, pub.fan_team(wxm, h), true)


# ---------------------------------------------------------------- livello 1: tribunetta in tubi

## PWA: bleacher(front,a,b,V,land).
func bleacher(front: int, a: float, b: float, land: String) -> void:
	var aa: int = sc.sxw(a)
	var bb: int = sc.sxw(b)
	if bb < 0 or aa > sc.vw():
		return
	var us: bool = land == "US"
	var pl: String = "#c3cbd6" if us else "#b8925e"
	var pl2: String = "#8b95a3" if us else "#8a6a40"
	for r in [2, 1, 0]:
		var y: int = front - 5 * r
		sc.px(aa, y - 1, bb - aa, 2, pl)
		sc.px(aa, y + 1, bb - aa, 1, pl2)   # asse del gradino
		pub.crowd_row(y, r, {"a": a, "b": b, "seat": false})
	if pub.raccolta == null:
		sostegni(sc.p, front, aa, bb)


## Con la MultiMesh i sostegni vanno disegnati dopo le istanze del pubblico.
static func sostegni(p: Pittore, front: int, aa: int, bb: int) -> void:
	var fr: String = "#5f6676"
	for x in [aa, bb - 1, Scena.ri((aa + bb) / 2.0)]:
		p.px(x, front - 14, 1, 15, fr)
	p.pline(aa, front + 1, aa + 8, front - 13, fr, 1)   # controventi
	p.pline(bb - 1, front + 1, bb - 9, front - 13, fr, 1)


# ---------------------------------------------------------------- livelli 2-5

## PWA: concreteStand(front,lv,V,land,wx). Gradoni con i corridoi, anello superiore, tetto sui pali.
func concrete_stand(front: int, lv: int, land: String, wx: int) -> void:
	var us: bool = land == "US" and lv <= 3
	var vip: bool = StadioOro.attivo(sc.v)
	var cc: Array = StadioOro.ORO_STEP if vip else (STEP_US if us else STEP_LV[lv])
	var hs: int = sc.side()
	var seat: bool = lv >= 3
	var home: String = sc.uni[hs]["shirt"]
	var gap: int = 7
	var n_lo: int = STAND_LO[lv]
	var n_up: int = STAND_UP[lv]
	var n_all: int = n_lo + n_up
	var row_y: Callable = func(r: int) -> int: return front - 5 * r - (gap if r >= n_lo else 0)
	var top_band: int = row_y.call(n_all - 1) - 4
	var roof_h: int = [0, 0, 0, 5, 7, 9][lv]
	var roof_b: int = top_band - 9
	var roof_t: int = roof_b - roof_h
	var back_top: int = top_band - 5 if lv == 2 else roof_t
	if vip:   # di notte: il cielo stellato (e i fuochi alle mete) al posto di nuvole, alberi e piloni
		if back_top > sc.bar() and not senza_cielo:
			StadioOro.cielo(sc, sc.bar(), back_top + 2, cielo_w if cielo_w > 0 else sc.vw(), cielo_x)
	elif back_top > sc.bar():
		if not senza_cielo:
			sc.px(0, sc.bar(), sc.vw(), back_top - sc.bar() + 2, SKY[wx])
			draw_clouds(back_top, wx)
		if not solo_cielo:
			if lv <= 4:
				draw_trees(back_top + 2, land, wx)
			else:
				flood_masts(back_top + 2, wx)
	if solo_cielo:
		return
	if lv == 2:   # muro in cima ai gradoni, dietro l'ultima fila
		sc.px(0, top_band - 5, sc.vw(), 6, "#8a90a0")
		sc.px(0, top_band - 5, sc.vw(), 1, "#b5bbc8")
		if wx == 2:
			sc.px(0, top_band - 6, sc.vw(), 1, "#f4f8fc")
	var step_row: Callable = func(r: int, dk: float) -> void:
		var y: int = row_y.call(r)
		if y < sc.bar() - 6 or y - 14 > sc.vh():
			return
		sc.px(0, y - 4, sc.vw(), 5, sc.shade(cc[r % 2], dk) if dk != 0.0 else cc[r % 2])
		sc.px(0, y - 4, sc.vw(), 1, "#eef4fa" if wx == 2 else ("#e5b53a" if vip else ("#d7dde6" if us else "#a7adbb")))   # gradino con lo spigolo chiaro (con la neve, bianco)
		pub.crowd_row(y, r, {"seat": seat, "mosaic": lv >= 5, "dark": dk, "aisle": true})
	if n_up > 0:
		for r in range(n_all - 1, n_lo - 1, -1):
			step_row.call(r, -0.05)   # anello superiore, appena piu' lontano
		aisles(row_y.call(n_all - 1) - 4, row_y.call(n_lo), wx)
		var yp: int = row_y.call(n_lo) + 1   # parapetto dell'anello superiore con il LED che scorre
		if yp + gap > sc.bar():
			sc.px(0, yp, sc.vw(), gap, "#232838")
			sc.px(0, yp, sc.vw(), 1, "#3b4252")
			if vip:   # il nastro copre il LED del parapetto
				StadioOro.nastro(sc, yp + 1, gap - 2, sc.vw(), sc.cx())
			else:
				led = {"y": yp + 2, "home": home, "gold": sc.pal["gold"]}   # le strisce che scorrono le disegna StratoLed a ogni fotogramma: le tribune non si ridisegnano per questo
			sc.px(0, yp + gap - 1, sc.vw(), 1, "#161a2b")
			if wx == 2:
				sc.px(0, yp - 1, sc.vw(), 1, "#f4f8fc")
	for r in range(n_lo - 1, -1, -1):
		step_row.call(r, 0.0)
	aisles(row_y.call(n_lo - 1) - 4, front, wx)
	if vip:
		StadioOro.tetto(sc, roof_t, roof_b, front)
	elif lv >= 3:
		stand_roof(roof_t, roof_b, front, lv, home, wx)


## PWA: aisles(yt,yb,wx). Corridoi tra i settori: scale di cemento, senza nessuno seduto (i pali del tetto salgono qui).
func aisles(yt: int, yb: int, wx: int) -> void:
	if yb < sc.bar():
		return
	yt = maxi(yt, sc.bar())
	var hw: int = sc.aisle_hw()
	var k0: int = int(floor((sc.x_lo - AISLE_OFF) / AISLE_STEP)) - 1
	var k1: int = int(ceil((sc.x_hi - AISLE_OFF) / AISLE_STEP)) + 1
	for k in range(k0, k1 + 1):
		var x: int = sc.sxw(AISLE_OFF + k * AISLE_STEP)
		if x < -8 or x > sc.vw() + 8:
			continue
		sc.px(x - hw, yt, 2 * hw + 1, yb - yt + 1, "#9aa1b0")
		sc.px(x - hw, yt, 1, yb - yt + 1, "#6d7486")
		sc.px(x + hw, yt, 1, yb - yt + 1, "#6d7486")
		var y: int = yb - 4
		while y >= yt:   # gradini, allineati alle file
			sc.px(x - hw + 1, y, 2 * hw - 1, 1, "#f4f8fc" if wx == 2 else "#c3c8d3")
			y -= 5


## PWA: standRoof. I pali nei corridoi, la falda che va indietro e la fronte (grigia sulla pensilina, nei colori del club negli stadi).
func stand_roof(roof_t: int, roof_b: int, front: int, lv: int, home: String, wx: int) -> void:
	if roof_b < sc.bar() - 2:
		return
	var k0: int = int(floor((sc.x_lo - AISLE_OFF) / AISLE_STEP)) - 1
	var k1: int = int(ceil((sc.x_hi - AISLE_OFF) / AISLE_STEP)) + 1
	var ev: int = 2 if lv >= 4 else 1
	for k in range(k0, k1 + 1):
		if posmod(k, ev) != 0:
			continue
		var x: int = sc.sxw(AISLE_OFF + k * AISLE_STEP)
		if x < -6 or x > sc.vw() + 6:
			continue
		var y0: int = maxi(sc.bar(), roof_b)
		sc.px(x - 1, y0, 2, front - y0, "#d5dae3")
		sc.px(x + 1, y0, 1, front - y0, "#5d6375")
		sc.px(x - 2, roof_b, 5, 2, "#5d6375")   # palo con la staffa in cima
	var deck: int = 4 if lv >= 5 else (3 if lv >= 4 else 2)
	var fas: String = home if lv >= 4 else "#aab2c0"
	sc.px(0, roof_t, sc.vw(), deck, "#4a5163")
	sc.px(0, roof_t, sc.vw(), 1, "#f4f8fc" if wx == 2 else "#5d6375")
	sc.px(0, roof_t + deck, sc.vw(), roof_b - roof_t - deck, fas)
	sc.px(0, roof_t + deck, sc.vw(), 1, sc.shade(fas, 0.3))
	sc.px(0, roof_b - 1, sc.vw(), 1, sc.shade(fas, -0.4))
	if wx == 2:
		sc.px(0, roof_t - 1, sc.vw(), 1, "#f4f8fc")   # neve sul tetto
	if lv >= 5:
		var x2: int = -posmod(sc.cx(), 10)
		while x2 < sc.vw():   # i fari sotto la fronte del tetto
			sc.px(x2, roof_b - 3, 3, 1, "#fff4c2")
			x2 += 10


## PWA: floodMasts(yb,wx). Grande stadio: i piloni dei fari dietro la tribuna.
func flood_masts(yb: int, wx: int) -> void:
	for mx in [-4.0, Campo.FIELD_L / 3.0, Campo.FIELD_L * 2.0 / 3.0, Campo.FIELD_L + 4.0]:
		var x: int = sc.sxw(mx)
		if x < -10 or x > sc.vw() + 10:
			continue
		var top: int = maxi(sc.bar(), yb - 34)
		sc.px(x - 1, top + 5, 3, yb - top - 5, "#6d7486")
		var y: int = top + 7
		while y < yb:   # traliccio
			sc.px(x - 1, y, 3, 1, "#9aa1b0")
			y += 4
		sc.px(x - 5, top, 11, 6, Pittore.OUT)
		sc.px(x - 4, top + 1, 9, 4, "#3b4252")
		for i in 3:
			sc.px(x - 3 + i * 3, top + 2, 2, 2, "#fff4c2")   # la batteria di fari
		if wx == 2:
			sc.px(x - 5, top - 1, 11, 1, "#f4f8fc")


## PWA: drawClouds(yb,wx). Nuvole a pixel nel cielo dei campi senza tribuna alta.
func draw_clouds(yb: int, wx: int) -> void:
	var top: int = sc.bar() + 2
	if yb - top < 14:
		return
	var c1: String = ["#ffffff", "#a9b3bf", "#e8edf3"][wx]
	var c2: String = ["#dcecf8", "#8d97a5", "#d3dbe5"][wx]
	var n: int = 7 if wx == 1 else 4
	for i in n:
		var h: int = sc.ihash(i, 301)
		var y: int = top + ((h >> 8) % maxi(1, Scena.ri((yb - top) * 0.55)))
		var sp: float = 1.5 + (h % 5) * 0.6
		var w: int = 18 + ((h >> 4) % 22)
		var span: int = sc.vw() + w * 2
		var x: float = fposmod(fposmod(float((h >> 12) % span) + sc.tick * sp - sc.cx() * 0.15, span) + span, span) - w   # si muovono piano e scorrono poco con la camera
		sc.pell(x, y + 2, Scena.ri(w * 0.5), 3, c2)
		sc.pell(x - Scena.ri(w * 0.15), y, Scena.ri(w * 0.3), 3, c1)
		sc.pell(x + Scena.ri(w * 0.2), y + 1, Scena.ri(w * 0.28), 2, c1)


# ---------------------------------------------------------------- tribuna vicina (sugli schermi alti)

## PWA: nearStand(y1). La tribuna vicina vista da dietro, sotto i cartelloni in basso.
func near_stand(y1: int) -> void:
	var lv: int = sc.lv
	var ys: int = y1 + 30
	if ys - 12 > sc.vh():
		return
	var fill: float = float(sc.v["fill"])
	if lv <= 1:
		var step: float = 2.3
		var k0: int = int(floor((sc.x_lo - 2.0) / step))
		var k1: int = int(ceil((sc.x_hi + 2.0) / step))
		for k in range(k0, k1 + 1):
			var h: int = sc.ihash(k, 611)
			if (h % 1000) / 1000.0 >= fill * 0.45:
				continue
			var wxm: float = k * step + ((h >> 3) % 9) * 0.12
			pub.fan_figure(sc.sxw(wxm), ys + ((h >> 9) % 3) * 3, h, pub.fan_team(wxm, h), true, {"back": true})
		return
	var cc: Array = StadioOro.ORO_STEP if StadioOro.attivo(sc.v) else STEP_LV[maxi(2, lv)]
	var n_r: int = int(ceil((sc.vh() - ys) / 5.0)) + 2
	sc.px(0, ys - 8, sc.vw(), 2, "#5d6375")   # il parapetto della tribuna vicina, subito sotto i cartelloni
	var r: int = 0
	while r < mini(n_r, NEAR_RMAX) and ys + 5 * r - 12 < sc.vh():
		var y: int = ys + 5 * r
		sc.px(0, y - 4, sc.vw(), 5, sc.shade(cc[r % 2], -0.1))
		sc.px(0, y - 4, sc.vw(), 1, "#8d93a3")
		pub.crowd_row(y, r + 20, {"seat": lv >= 3, "mosaic": lv >= 5, "back": true})
		r += 1
	if n_r > NEAR_RMAX:
		var y2: int = ys + 5 * NEAR_RMAX
		if y2 - 9 < sc.vh():
			crowd_far(y2 - 9, sc.vh(), true, -0.1, 0, y2)


## PWA: crowdTilePat(V,back,dk). Una trama di 4 file x 12 tifosi, ripetuta senza cuciture (ogni tifoso e' disegnato anche spostato di una trama).
func crowd_tile(back: bool, dk: float) -> Texture2D:
	var lv: int = sc.lv
	var hs: int = sc.side()
	var vip: bool = StadioOro.attivo(sc.v)
	var chiave: String = "|".join([lv, vip, sc.wx, sc.uni[0]["shirt"], sc.uni[1]["shirt"], back, dk, Scena.ri(float(sc.v["fill"]) * 10.0), hs])
	if _tiles.has(chiave):
		return _tiles[chiave]
	var reg: RegistroDisegno = RegistroDisegno.new()
	var vero_p: Pittore = sc.p
	var vero_v: Dictionary = sc.v
	sc.p = Pittore.new(reg)
	sc.v = vero_v.duplicate()
	sc.v["big"] = false
	var cc: Array = StadioOro.ORO_STEP if vip else STEP_LV[maxi(2, lv)]
	var seat_c: String = "#4a2f95" if vip else sc.shade(sc.uni[hs]["shirt"], -0.3)
	var fill: float = float(vero_v["fill"])
	for yb in [5, 10, 15, 20, 25]:   # dall'alto in basso: la fila sotto copre la testa di quella sopra; 25 = la fila 5 della trama sotto
		var r: int = (yb / 5) % 4
		sc.px(0, yb - 4, CT_W, 5, sc.shade(cc[r % 2], dk - (0.1 if back else 0.0)))
		sc.px(0, yb - 4, CT_W, 1, sc.shade("#a7adbb", dk))
		for i in 12:
			var h: int = sc.ihash(i + r * 12, 977 + lv)
			var x: int = i * 5 + 2 + (2 if (r & 1) == 1 else 0)
			for ox in [0, -CT_W, CT_W]:
				if (h % 1000) / 1000.0 >= fill:
					if lv >= 3:
						sc.px(x + ox - 2, yb - 3, 5, 3, Pittore.OUT)
						sc.px(x + ox - 1, yb - 2, 3, 2, sc.shade(seat_c, dk))
					continue
				var t: int = -1 if ((h >> 11) % 10) < 3 else (hs if ((h >> 14) % 10) < 8 else 1 - hs)
				pub.fan_figure(x + ox, yb, h, t, false, {"dark": dk, "far": true, "back": back})
	sc.p = vero_p
	sc.v = vero_v
	var im: Image = Image.create_empty(CT_W, CT_H, false, Image.FORMAT_RGBA8)
	for i in reg.rett.size():
		var rc: Rect2 = reg.rett[i]
		im.fill_rect(Rect2i(int(rc.position.x), int(rc.position.y), int(rc.size.x), int(rc.size.y)), reg.colori[i])
	if _tiles.size() > 24:
		_tiles.clear()
	var t2: ImageTexture = ImageTexture.create_from_image(im)
	_tiles[chiave] = t2
	return t2


## PWA: crowdFar(ya,yb,V,back,dk,bounce,ref). Riempie [ya, yb) con la trama; la riga di base delle file coincide con quella delle file disegnate una per una.
func crowd_far(ya: int, yb: int, back: bool, dk: float, bounce: int, ref: int) -> void:
	if yb <= ya:
		return
	var tex: Texture2D = crowd_tile(back, dk)
	var ty: int = posmod(ref - CT_H, CT_H) + bounce
	var ox: int = posmod(sc.cx(), CT_W)   # l'origine della trama sta a -(CX mod CT_W) sullo schermo
	var oy: int = posmod(ya - (ty - CT_H), CT_H)
	sc.p.tela.draw_texture_rect_region(tex, Rect2(0, ya, sc.vw(), yb - ya), Rect2(ox, oy, sc.vw(), yb - ya))
