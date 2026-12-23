class_name DisegnoCampo
extends RefCounted
## Il campo della partita, dal basso verso l'alto: bordo campo, prato tagliato, mete piene, trame (ciuffi d'erba, terra battuta), scritte a blocchi
## nelle mete, linee ogni 8 m e tacche ogni 2 m, numeri delle distanze, perimetro, linee di meta, brick, coni e bandierine. PWA: drawField
## (20-ui/02-pixel-art.js), drawMow, cornerFlag (17-stadi-pubblico.js), tuftPattern, dirtPattern, patFill (22-campo-retro.js), blockFit,
## paintBlocks, ezPaintName, paintYardNum, ezMow (25b-scritte-dipinte.js), ramp16 (02c-ombre-16bit.js).
## I dettagli del prato (usura, erbacce, pozzanghere, ombra della tribuna, stemma di centrocampo) sono in PratoDettagli; tribune, bordocampo e fondo campo
## (23, 24, 24b, 15) nella scenografia (grafica/scenario/). Dello Stadio d'Oro qui ci sono i fili d'oro ai lati; la festa alle mete la disegna StratoOro.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID
const NUM_C: float = 0.34

var p: Pittore
var cam: CameraPartita
var pal: Dictionary = {}
var uni: Array = []
var prato: PratoDettagli
var _trame: Dictionary = {}
var _blocchi: Dictionary = {}
## Nella schermata del titolo le mete restano senza nomi (PWA: titleBg in drawField).
var senza_scritte: bool = false


func _init(pittore: Pittore, camera: CameraPartita) -> void:
	p = pittore
	cam = camera
	prato = PratoDettagli.new(pittore, camera)


## PWA: drawField(). look = Stadio.match_look(g) (si ricalcola solo quando cambiano squadre, stadio o tempo).
func disegna(g: StatoPartita, look: Dictionary) -> void:
	pal = look["pal"]
	uni = look["uni"]
	var v: Dictionary = Stadio.venue_now(g)
	var lv: int = Stadio.vn_lv(v)
	var wx: int = int(g.wx)
	var x0: int = cam.sxw(0.0)
	var x1: int = cam.sxw(FIELD_L)
	var y0: int = cam.syw(0.0)
	var y1: int = cam.syw(FIELD_W)
	var h: int = y1 - y0
	var gl: int = cam.sxw(EZ)
	var gr: int = cam.sxw(FIELD_L - EZ)
	var vw: int = cam.vw
	var vh: int = cam.vh
	p.trama_o = Vector2i(-cam.cx, cam.oyi)
	p.px(0, 0, vw, vh, pal["apron"])
	p.px(0, y1 + 21, vw, vh, pal["apron2"])   # bordo campo: fascia piu' scura in basso, dietro le panchine
	var fw: float = Stadio.field_wear(g, v)
	var fk: int = Stadio.field_kind(g, v)
	if wx != 2 and fk < 2:
		p.pat_fill(tuft_pattern(lv, fw), 0, y1, vw, vh - y1, 24)   # erba alta attorno ai campi poveri
	draw_mow(g, v, y0, h)
	var blue_right: bool = g.dir[0] > 0
	p.px(x0, y0, gl - x0, h, pal["redZ"] if blue_right else pal["blueZ"])
	p.px(gr, y0, x1 - gr, h, pal["blueZ"] if blue_right else pal["redZ"])
	if fk > 0:
		ez_mow(g, v, x0, y0, gl - x0, h, true)
		ez_mow(g, v, gr, y0, x1 - gr, h, false)
	if fk == 0:
		p.pat_fill(dirt_pattern(Stadio.turf_cover(v)), x0, y0, x1 - x0, h, 40)   # terra battuta: granelli, sassolini, qualche filo d'erba
	elif Stadio.mow_kind(g, v) != 3:
		p.pat_fill(tuft_pattern(lv, 0.0 if wx == 2 else fw), gl, y0, gr - gl, h, 24)
	prato.p = p   # erba consumata (fango con la pioggia), ombra della tribuna con il sole, stemma a centrocampo (25-prato-dettagli.js, 22-campo-retro.js, 17-stadi-pubblico.js)
	prato.cam = cam
	prato.pal = pal
	prato.usura(g, v)
	prato.ombra_tribuna(g, v, y0)
	prato.centro_campo(g, v)
	# il nome della squadra che segna in quella meta, dipinto a blocchi lungo la meta
	var nm_b: String = str(g.my_name) if (g.in_match and Js.vero(g.my_name)) else Traduttore.tr_testo("BLU")
	var nm_r: String = str(g.opp_name) if (g.in_match and Js.vero(g.opp_name)) else Traduttore.tr_testo("ROSSI")
	for z in [[EZ / 2.0, nm_r if blue_right else nm_b, -1, pal["redZ"] if blue_right else pal["blueZ"]], [FIELD_L - EZ / 2.0, nm_b if blue_right else nm_r, 1, pal["blueZ"] if blue_right else pal["redZ"]]]:
		if not senza_scritte:
			ez_paint_name(g, _senza_serie(z[1]), z[0], z[2], z[3], 1.0 if fk == 0 else fw)
	# linee ogni 8 m e tacche ogni 2 m (non sulla terra battuta); i numeri delle distanze solo negli stadi e nelle prove; sui campi poveri le linee sono di gesso
	var chalk: bool = fw > 0.6
	var nums: bool = fk == 2 or g.drill != null
	if fk > 0:
		for k in range(1, 8):
			var x: int = cam.sxw(EZ + k * 8)
			if chalk:
				var yy: int = y0
				while yy < y1:
					var buco: bool = Pittore.ihash(k, yy - y0) % 5 == 0
					p.px(x, yy, 1, 3 if buco else 6, pal["dim"])
					yy += 6
			else:
				p.px(x, y0, 1, h, pal["dim"])
			if nums:
				paint_yard_num(mini(k, 8 - k) * 8, EZ + k * 8)
		var m: float = EZ + 2.0
		while m < FIELD_L - EZ:
			var x2: int = cam.sxw(m)
			p.px(x2, y0 + 2, 1, 2, pal["tick"])
			p.px(x2, y1 - 4, 1, 2, pal["tick"])
			p.px(x2, cam.syw(FIELD_W / 3.0) - 1, 1, 2, pal["tick"])
			p.px(x2, cam.syw(FIELD_W * 2.0 / 3.0) - 1, 1, 2, pal["tick"])
			m += 2.0
	# perimetro e linee di meta
	p.px(x0 - 1, y0 - 1, x1 - x0 + 2, 2, pal["line"])
	p.px(x0 - 1, y1 - 1, x1 - x0 + 2, 2, pal["line"])
	p.px(x0 - 1, y0, 2, h, pal["line"])
	p.px(x1 - 1, y0, 2, h, pal["line"])
	p.px(gl - 1, y0, 2, h, pal["line"])
	p.px(gr - 1, y0, 2, h, pal["line"])
	if chalk:   # gesso consumato
		for yy2 in [y0 - 1, y1 - 1]:
			var xx: int = x0
			while xx < x1:
				if Pittore.ihash(xx - x0, yy2) % 6 == 0:
					p.px(xx, yy2, 1, 2, pal["grass2"])
				xx += 7
	for bx in [EZ + 18.0, FIELD_L - EZ - 18.0]:   # brick
		var bxs: int = cam.sxw(bx)
		var bys: int = cam.syw(MID)
		for i in range(-2, 3):
			p.px(bxs + i, bys + i, 1, 1, pal["line"])
			p.px(bxs + i, bys - i, 1, 1, pal["line"])
	if wx == 1:
		prato.pozzanghere(g, v, 1)   # l'acqua copre anche le linee (i cerchi delle gocce li disegna StratoGocce a ogni fotogramma)
	var fl: bool = g.in_match and g.drill == null and (lv >= 4 or v.get("big") == true)   # cornerFlags: bandierine negli stadi e nelle partite importanti
	for c in [[0.0, 0.0], [0.0, FIELD_W], [FIELD_L, 0.0], [FIELD_L, FIELD_W], [EZ, 0.0], [EZ, FIELD_W], [FIELD_L - EZ, 0.0], [FIELD_L - EZ, FIELD_W]]:
		if fl and (c[0] == 0.0 or c[0] == FIELD_L):
			continue   # la bandierina sventola: la disegna StratoBandiere a ogni fotogramma, senza ridisegnare il campo
		cone(cam.sxw(c[0]), cam.syw(c[1]))
	if StadioOro.attivo(v):
		var sc: Scena = Scena.new()
		sc.p = p
		sc.cam = cam
		StadioOro.campo_fermo(sc, x0, x1, y0, y1)


static func _senza_serie(nome: String) -> String:
	var r: RegEx = RegEx.create_from_string(" \\([ABC]\\)$")
	return r.sub(nome, "")


## PWA: drawMow(y0,H). Prato tagliato secondo il club di casa: strisce, strisce larghe, quadri o sintetico.
func draw_mow(g: StatoPartita, v: Dictionary, y0: int, h: int) -> void:
	var k: int = Stadio.mow_kind(g, v)
	var g1: String = pal["grass"]
	var g2: String = pal["grass2"]
	if Stadio.field_kind(g, v) == 0:
		p.px(cam.sxw(EZ), y0, cam.sxw(FIELD_L - EZ) - cam.sxw(EZ), h, g1)   # terra battuta: niente taglio
		return
	if k == 2:   # a quadri: 8 m per un quarto di larghezza
		var qh: float = FIELD_W / 4.0
		for i in 8:
			var a: int = cam.sxw(EZ + i * 8)
			var b: int = cam.sxw(EZ + i * 8 + 8)
			for j in 4:
				var c: int = cam.syw(j * qh)
				var d: int = cam.syw((j + 1) * qh)
				p.px(a, c, b - a, d - c, g2 if (i + j) % 2 else g1)
		return
	var w: int = 8 if k == 1 else 4
	for i in 64 / w:
		var a2: int = cam.sxw(EZ + i * w)
		var b2: int = cam.sxw(EZ + i * w + w)
		p.px(a2, y0, b2 - a2, h, g2 if i % 2 else g1)


## PWA: ezMow(x,y,w,h,zl). Righe del taglio dentro le mete: si continua l'alternanza del campo oltre la linea di meta.
func ez_mow(g: StatoPartita, v: Dictionary, x: int, y: int, w: int, h: int, zl: bool) -> void:
	var k: int = Stadio.mow_kind(g, v)
	if k == 3 or Stadio.field_kind(g, v) == 0 or w <= 0:
		return
	var sw: int = 8 if k == 1 else 4
	var a0: float = 0.0 if zl else FIELD_L - EZ
	var dk: String = "rgba(12,20,44,.09)"
	for i in ceili(EZ / sw):
		var m: float = EZ - (i + 1) * sw if zl else a0 + i * sw
		var odd: bool = (i % 2 == 0) if zl else (i % 2 == 1)
		var a: int = maxi(x, cam.sxw(m))
		var b: int = mini(x + w, cam.sxw(m + sw))
		if b <= a:
			continue
		if k == 2:
			var qh: float = FIELD_W / 4.0
			for j in 4:
				if (i + j + (1 if odd else 0)) % 2:
					p.px(a, cam.syw(j * qh), b - a, cam.syw((j + 1) * qh) - cam.syw(j * qh), dk)
		elif odd:
			p.px(a, y, b - a, h, dk)


## PWA: cone(x,y). Il cono arancione agli angoli e sulle linee di meta.
func cone(x: int, y: int) -> void:
	p.px(x - 2, y - 1, 5, 2, Pittore.OUT)
	p.px(x - 1, y - 4, 3, 4, Pittore.OUT)
	p.px(x - 1, y - 1, 3, 1, "#ff7a1a")
	p.px(x, y - 3, 1, 2, "#ff9a3a")
	p.px(x - 1, y - 2, 3, 1, "#ffffff")


## PWA: cornerFlag(x,y). Bandierina d'angolo nel colore della squadra di casa, che sventola.
func corner_flag(g: StatoPartita, v: Dictionary, x: int, y: int, pit: Pittore = null) -> void:
	var q: Pittore = pit if pit != null else p
	var c: String = pal["gold"] if v.get("v") == "N" else uni[1 if v.get("v") == "A" else 0]["shirt"]
	var w: int = 1 if sin(float(g.tick) * 4.0 + x * 0.1) > 0.0 else 0
	q.px(x - 1, y - 10, 3, 11, Pittore.OUT)
	q.px(x, y - 9, 1, 10, "#f4f4f4")
	q.px(x + 1, y - 11 + w, 6, 6, Pittore.OUT)
	q.px(x + 1, y - 10 + w, 5, 4, c)
	q.px(x + 1, y - 10 + w, 5, 1, "rgba(255,255,255,.35)")


# ---------------------------------------------------------------- trame (22-campo-retro.js)

static func _immagine(lato: int) -> Image:
	return Image.create_empty(lato, lato, false, Image.FORMAT_RGBA8)


## PWA: tuftPattern(lv,w). Ciuffi d'erba sparsi: piu' fitti sui campi poveri; la terra si vede tra l'erba secondo l'usura.
func tuft_pattern(lv: int, w: float) -> Texture2D:
	var k: String = "t|%s|%d|%d" % [pal["grass"], lv, int(Js.arrotonda(w * 10.0))]
	if _trame.has(k):
		return _trame[k]
	var im: Image = _immagine(24)
	var n: int = [16, 13, 10, 8, 6, 5][lv] if lv >= 0 and lv < 6 else 8
	var lt: Color = Pittore.colore(pal["dot"])
	var dk: Color = Pittore.colore(Pittore.c_shade(pal["grass"], -0.16))
	for i in n:
		var hh: int = Pittore.ihash(i, lv * 31 + 3)
		var x: int = hh % 24
		var y: int = (hh >> 8) % 24
		im.fill_rect(Rect2i(x, y, 1, 2 if i % 3 else 1), lt if i % 3 else dk)
		if i % 4 == 0:
			im.set_pixel((x + 1) % 24, (y + 1) % 24, lt)
	var nd: int = int(Js.arrotonda(w * 9.0))
	for i in nd:
		var hh2: int = Pittore.ihash(i, 977)
		var x2: int = hh2 % 24
		var y2: int = (hh2 >> 8) % 24
		var largo: int = 1 if (hh2 >> 16) % 3 else 2
		for dx in largo:
			if x2 + dx < 24:
				im.set_pixel(x2 + dx, y2, Pittore.colore("#8f7a52" if i % 2 else "#a8925f"))
	var t: ImageTexture = ImageTexture.create_from_image(im)
	_trame[k] = t
	return t


## PWA: dirtPattern(cover). Terra battuta: granelli chiari, puntini scuri, sassolini con l'ombra e qualche filo d'erba.
func dirt_pattern(cover: float) -> Texture2D:
	var k: String = "d|%s|%d" % [pal["grass"], int(Js.arrotonda(cover * 20.0))]
	if _trame.has(k):
		return _trame[k]
	var im: Image = _immagine(40)
	var put: Callable = func(x: int, y: int, col: String) -> void: im.set_pixel(posmod(x, 40), posmod(y, 40), Pittore.colore(col))
	var lt: String = pal["dot"]
	var dk: String = Pittore.c_shade(pal["grass"], -0.16)
	var dk2: String = Pittore.c_shade(pal["grass"], -0.08)
	var tu: String = pal.get("turf", "#5a8a3c")
	var tu2: String = Pittore.c_shade(tu, 0.18)
	for i in 70:
		var hh: int = Pittore.ihash(i, 515)
		put.call(hh % 40, (hh >> 8) % 40, dk2 if i % 3 == 0 else lt)
		if i % 7 == 0:
			put.call(hh % 40 + 1, (hh >> 8) % 40, lt)
	for i in 34:
		var hh: int = Pittore.ihash(i, 616)
		put.call(hh % 40, (hh >> 8) % 40, dk)
	for i in 7:   # sassolini
		var hh: int = Pittore.ihash(i, 717)
		var x: int = hh % 40
		var y: int = (hh >> 8) % 40
		put.call(x, y, "#ddd2b8")
		put.call(x + 1, y, "#cfc3a6")
		put.call(x, y + 1, dk)
		put.call(x + 1, y + 1, dk)
	for i in int(Js.arrotonda(10.0 * cover)):   # fili d'erba
		var hh: int = Pittore.ihash(i, 818)
		var x: int = hh % 40
		var y: int = (hh >> 8) % 40
		put.call(x, y, tu)
		put.call(x, y - 1, tu2)
		if hh & 1024:
			put.call(x + 1, y, tu)
	var t: ImageTexture = ImageTexture.create_from_image(im)
	_trame[k] = t
	return t


# ---------------------------------------------------------------- scritte dipinte a blocchi (25b-scritte-dipinte.js)

## PWA: paintKey(s). Maiuscole senza accenti, solo lettere, cifre, spazio e trattino.
static func paint_key(s: String) -> String:
	var t: String = s.to_upper()
	for coppia in [["À", "A"], ["Á", "A"], ["Â", "A"], ["Ä", "A"], ["È", "E"], ["É", "E"], ["Ê", "E"], ["Ë", "E"], ["Ì", "I"], ["Í", "I"], ["Î", "I"], ["Ï", "I"],
			["Ò", "O"], ["Ó", "O"], ["Ô", "O"], ["Ö", "O"], ["Ù", "U"], ["Ú", "U"], ["Û", "U"], ["Ü", "U"], ["Ç", "C"], ["Ñ", "N"], ["ẞ", "SS"], ["SS", "SS"]]:
		t = t.replace(coppia[0], coppia[1])
	t = t.replace("ß", "SS")
	var r: RegEx = RegEx.create_from_string("[^A-Z0-9 -]")
	t = r.sub(t, " ", true)
	var sp: RegEx = RegEx.create_from_string("\\s+")
	return sp.sub(t, " ", true).strip_edges()


static func _lw(ls: Array) -> int:
	var m: int = 0
	for l in ls:
		m = maxi(m, (l as String).length())
	return m * 6 - 1


## PWA: blockFit(nm,len,dep,cap). Righe e lato del blocco (metri) perche' il nome stia in uno spazio lungo len e profondo dep (da una a tre righe).
func block_fit(nm: String, lunghezza: float, dep: float, cap: float) -> Dictionary:
	var key: String = "%s|%s|%s|%s" % [nm, lunghezza, dep, cap]
	if _blocchi.has(key):
		return _blocchi[key]
	var w: Array = []
	for x in paint_key(nm).split(" ", false):
		w.append(x)
	if w.is_empty():
		w.append("-")
	var best: Dictionary = {"ls": [" ".join(w)], "c": 0.0}
	for n in range(1, mini(3, w.size()) + 1):
		var stato: Dictionary = {"bl": null, "bm": 1e9}
		_righe(w, 0, n, [], stato)
		var c: float = minf(lunghezza / stato["bm"], dep / (n * 7 + (n - 1) * 3))
		if c > best["c"]:
			best = {"ls": stato["bl"], "c": c}
	if best["ls"].size() == 1 and best["c"] * _lw(best["ls"]) > lunghezza:
		best["c"] = lunghezza / _lw(best["ls"])   # una parola sola lunghissima: lettere piu' piccole
	best["c"] = minf(best["c"], cap)
	if _blocchi.size() > 200:
		_blocchi.clear()
	_blocchi[key] = best
	return best


## Le parole in k righe, con la riga piu' lunga piu' corta possibile (la funzione rec di blockFit).
func _righe(w: Array, i: int, k: int, acc: Array, stato: Dictionary) -> void:
	if k == 1:
		var ls: Array = acc.duplicate()
		ls.append(" ".join(w.slice(i)))
		var m: int = _lw(ls)
		if m < stato["bm"]:
			stato["bm"] = m
			stato["bl"] = ls
		return
	for j in range(i + 1, w.size() - k + 2):
		var a2: Array = acc.duplicate()
		a2.append(" ".join(w.slice(i, j)))
		_righe(w, j, k - 1, a2, stato)


## PWA: paintBlocks(ls,c,cx,cy,rot,col,sh). Righe di testo a blocchi centrate in (cx, cy) metri; rot: 0 dritto, 1 lungo +y, -1 lungo -y, 2 capovolto.
func paint_blocks(ls: Array, c: float, cx: float, cy: float, rot: int, col: String, sh: Variant) -> void:
	var ck: String = "|".join(ls)
	var runs: Array
	if _runs.has(ck):
		runs = _runs[ck]
	else:
		runs = _calcola_runs(ls)
		if _runs.size() > 100:
			_runs.clear()
		_runs[ck] = runs
	if sh != null:
		var cs: Color = Pittore.colore(sh)
		for r in runs:
			_blocco(r, c, cx, cy, rot, 1, 1, cs)
	var cc: Color = Pittore.colore(col)
	for r in runs:
		_blocco(r, c, cx, cy, rot, 0, 0, cc)


## Un tratto di blocchi -> rettangolo sullo schermo (gli spigoli arrotondati ai pixel: blocchi netti).
func _blocco(r: Array, c: float, cx: float, cy: float, rot: int, dx: int, dy: int, col: Color) -> void:
	var u0: float = r[0]
	var u1: float = r[1]
	var v: float = r[2]
	var xa: float
	var xb: float
	var ya: float
	var yb: float
	if rot == 0:
		xa = cx + u0 * c
		xb = cx + u1 * c
		ya = cy + v * c
		yb = ya + c
	elif rot == 2:
		xa = cx - u1 * c
		xb = cx - u0 * c
		yb = cy - v * c
		ya = yb - c
	elif rot == 1:
		ya = cy + u0 * c
		yb = cy + u1 * c
		xb = cx - v * c
		xa = xb - c
	else:
		ya = cy - u1 * c
		yb = cy - u0 * c
		xa = cx + v * c
		xb = xa + c
	var a: int = cam.sxw(xa)
	var b: int = cam.sxw(xb)
	var d: int = cam.syw(ya)
	var e: int = cam.syw(yb)
	if b > a and e > d:
		p.rett(a + dx, d + dy, b - a, e - d, col)


var _runs: Dictionary = {}


## I tratti di blocchi di un testo (u0, u1, v in blocchi, origine al centro del testo): non dipendono dalla camera, si calcolano una volta.
func _calcola_runs(ls: Array) -> Array:
	var font_b: Dictionary = Dati.tabella("grafica")["club_font"]
	var lh: int = 10
	var tw: int = _lw(ls)
	var th: int = ls.size() * lh - 3
	var runs: Array = []
	for li in ls.size():
		var l: String = ls[li]
		var x0: int = int(Js.arrotonda((tw - (l.length() * 6 - 1)) / 2.0))
		for ci in l.length():
			var gl: Variant = font_b.get(l[ci])
			if gl == null:
				continue
			for gy in 7:
				var row: String = gl[gy]
				var gx: int = 0
				while gx < 5:
					if row[gx] != "1":
						gx += 1
						continue
					var e: int = gx
					while e < 5 and row[e] == "1":
						e += 1
					runs.append([x0 + ci * 6 + gx - tw / 2.0, x0 + ci * 6 + e - tw / 2.0, li * lh + gy - th / 2.0])
					gx = e
	return runs


## PWA: ezPaintName(nm,zx,side,zc,fw). Il nome della squadra nella sua meta (il tetto delle lettere verso la linea di fondo).
func ez_paint_name(g: StatoPartita, nm: String, zx: float, side: int, zc: String, fw: float) -> void:
	var fit: Dictionary = block_fit(nm, FIELD_W * 0.84, EZ * 0.6, 0.75)
	var wx: int = int(g.wx)
	var col: String = "rgba(255,255,255,.72)" if wx == 2 else Pittore.c_mix("#ffffff", zc, 0.16 + 0.3 * fw)
	var sh: Variant = null if wx == 2 else ramp16(zc, 0)[2]
	paint_blocks(fit["ls"], fit["c"], zx, MID, -1 if side < 0 else 1, col, sh)


## PWA: paintYardNum(n,x). Numeri delle distanze a blocchi vicino alle due linee laterali (quelli in alto capovolti).
func paint_yard_num(n: int, x: float) -> void:
	var s: String = str(n)
	var col: String = pal["num"]
	var sh: String = Pittore.c_shade(pal["grass2"], -0.12)
	var y0: float = FIELD_W - 1.5 - 3.5 * NUM_C
	var y1: float = 1.5 + 3.5 * NUM_C
	if s.length() == 1:
		paint_blocks([s], NUM_C, x, y0, 0, col, sh)
		paint_blocks([s], NUM_C, x, y1, 2, col, sh)
		return
	var off: float = 3.5 * NUM_C   # ogni cifra a mezza cifra dalla linea
	for kd in [[-1, s[0]], [1, s[1]]]:
		paint_blocks([kd[1]], NUM_C, x + kd[0] * off, y0, 0, col, sh)
		paint_blocks([kd[1]], NUM_C, x - kd[0] * off, y1, 2, col, sh)


## PWA: ramp16(c,dep). I quattro toni di un colore: [luce, base, ombra, contorno] (la logica sta in Ombre16, condivisa con le persone a bordo campo).
func ramp16(c: String, dep: int) -> Array:
	return Ombre16.ramp16(c, dep)
