class_name Pittore
extends RefCounted
## Le primitive di disegno a pixel della PWA (20-ui/02-pixel-art.js, 22-campo-retro.js) su un CanvasItem, dentro il suo _draw():
## tutto a coordinate intere, niente curve morbide. Stessi nomi in snake_case, stessi parametri. I colori della PWA sono testi CSS
## («#3d5779», «rgba(22,26,43,.55)»): si convertono una volta e restano in memoria.
## Le trame (patFill) sono agganciate al mondo: `trama_o` e' dove cade, sulla tela, l'origine delle trame (in uno strato che si muove con la
## camera e' (0, 0); su una tela grande come lo schermo e' (-CX, OYi), come nella PWA).

const OUT: String = "#161a2b"   # PAL.out: il contorno quasi nero
const OUT8: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
## Font a pixel della PWA (PFONT): t = Tiny5 8 px (etichette), p = Press Start 2P 8 px (testo), P = 16 px (titoli), B = 32 px (titoloni).
const FONT_FILE: Dictionary = {"t": "res://assets/fonti/tiny5.woff2", "p": "res://assets/fonti/press_start_2p.woff2", "P": "res://assets/fonti/press_start_2p.woff2", "B": "res://assets/fonti/press_start_2p.woff2"}
const FONT_PX: Dictionary = {"t": 8, "p": 8, "P": 16, "B": 32}

static var _colori: Dictionary = {}
static var _font: Dictionary = {}

## Dove si disegna: un CanvasItem dentro il suo _draw(), oppure un RegistroDisegno che conserva i rettangoli per ridisegnarli dopo (strati trattenuti).
var tela: Object
var trama_o: Vector2i = Vector2i.ZERO
var _anelli: Dictionary = {}


## ctx.globalAlpha della PWA: moltiplica l'opacita' di tutto cio' che si disegna (dissolvenze delle scene laterali). 1 = niente.
var alfa_globale: float = 1.0


func _init(su: Object) -> void:
	tela = su


## Il colore di un testo CSS con l'opacita' globale.
func _col(css: String) -> Color:
	var k: Color = colore(css)
	if alfa_globale != 1.0:
		k.a *= alfa_globale
	return k


## Colore da testo CSS: #rgb, #rrggbb, rgb(r,g,b), rgba(r,g,b,a) (anche «.5» senza lo zero).
static func colore(css: String) -> Color:
	var c: Variant = _colori.get(css)
	if c != null:
		return c
	var col: Color
	if css.begins_with("#"):
		var h: String = css.substr(1)
		if h.length() == 3:
			h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2]
		col = Color.html(h.substr(0, 6))
	elif css.begins_with("rgb"):
		var v: PackedStringArray = css.substr(css.find("(") + 1).trim_suffix(")").split(",")
		col = Color8(int(v[0]), int(v[1]), int(v[2]), int(round(float(v[3].strip_edges()) * 255.0)) if v.size() > 3 else 255)
	else:
		col = Color.from_string(css, Color.MAGENTA)
	_colori[css] = col
	return col


## Il font a pixel di una sigla di PFONT, senza antialiasing.
static func font(f: String) -> FontFile:
	if not _font.has(f):
		var ff: FontFile = load(FONT_FILE[f])
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.hinting = TextServer.HINTING_NONE
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		ff.generate_mipmaps = false
		_font[f] = ff
	return _font[f]


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


## PWA: px(x,y,w,h,c) -> fillRect(ri(x), ri(y), w, h).
func px(x: float, y: float, w: float, h: float, c: String) -> void:
	if w <= 0.0 or h <= 0.0:
		return
	tela.draw_rect(Rect2(_ri(x), _ri(y), w, h), _col(c))


## Rettangolo con un Color gia' pronto (per i cicli caldi).
func rett(x: float, y: float, w: float, h: float, c: Color) -> void:
	tela.draw_rect(Rect2(x, y, w, h), c)


## PWA: pline(x0,y0,x1,y1,c,t,dash). Linea a pixel (Bresenham), spessore t, tratteggio facoltativo.
func pline(x0f: float, y0f: float, x1f: float, y1f: float, c: String, t: int = 1, dash: int = 0) -> void:
	var x0: int = _ri(x0f)
	var y0: int = _ri(y0f)
	var x1: int = _ri(x1f)
	var y1: int = _ri(y1f)
	t = maxi(t, 1)
	var col: Color = _col(c)
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var o: int = t >> 1
	var e: int = dx - dy
	var n: int = 0
	while n < 3000:
		if dash == 0 or ((n / dash) & 1) == 0:
			tela.draw_rect(Rect2(x0 - o, y0 - o, t, t), col)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * e
		if e2 > -dy:
			e -= dy
			x0 += sx
		if e2 < dx:
			e += dx
			y0 += sy
		n += 1


## PWA: pring(cx,cy,rx,ry,c,t,dash,a0,a1). Contorno di un'ellisse a pixel (o un arco tra a0 e a1).
func pring(cxf: float, cyf: float, rx: float, ry: float, c: String, t: int = 1, dash: int = 0, a0: Variant = null, a1: Variant = null) -> void:
	var cx: int = _ri(cxf)
	var cy: int = _ri(cyf)
	t = maxi(t, 1)
	var col: Color = _col(c)
	var n: int = maxi(16, ceili((rx + ry) * 3.4))
	var o: int = t >> 1
	# Cerchi di mira, possesso e arrivo del disco. Conserva anche le ripetizioni
	# dei pixel per rispettare la trasparenza e il passo del tratteggio.
	if a0 == null and a1 == null and rx >= 0 and ry >= 0 and rx <= 32 and ry <= 32 and rx == int(rx) and ry == int(ry):
		var chiave := Vector2i(int(rx), int(ry))
		var punti: PackedVector2Array = _anelli.get(chiave, PackedVector2Array())
		if punti.is_empty():
			punti.resize(n + 1)
			for i in n + 1:
				var angolo := 6.2832 * i / n
				punti[i] = Vector2(_ri(cos(angolo) * rx), _ri(sin(angolo) * ry))
			if _anelli.size() < 64:
				_anelli[chiave] = punti
		var origine := Vector2(cx - o, cy - o)
		var lato := Vector2(t, t)
		for i in n + 1:
			if dash == 0 or ((i / dash) & 1) == 0:
				tela.draw_rect(Rect2(origine + punti[i], lato), col)
		return
	var s: float = 0.0 if a0 == null else float(a0)
	var e: float = 6.2832 if a1 == null else float(a1)
	for i in n + 1:
		if dash != 0 and ((i / dash) & 1) != 0:
			continue
		var a: float = s + (e - s) * i / n
		tela.draw_rect(Rect2(cx + _ri(cos(a) * rx) - o, cy + _ri(sin(a) * ry) - o, t, t), col)


## PWA: pell(cx,cy,rx,ry,c). Ellisse piena a pixel.
func pell(cxf: float, cyf: float, rxf: float, ryf: float, c: String) -> void:
	var cx: int = _ri(cxf)
	var cy: int = _ri(cyf)
	var rx: int = _ri(rxf)
	var ry: int = _ri(ryf)
	var col: Color = _col(c)
	for y in range(-ry, ry + 1):
		var w: int = _ri(rx * sqrt(maxf(0.0, 1.0 - float(y * y) / (ry * ry + 0.3))))
		tela.draw_rect(Rect2(cx - w, cy + y, 2 * w + 1, 1), col)


## Un poligono pieno (non a pixel) con opacita', ritagliato dentro `area` (i riflessi dello Stadio d'Oro: ctx.clip e ctx.fill).
func poligono(punti: PackedVector2Array, css: String, alfa: float, area: Rect2) -> void:
	var col: Color = _col(css)
	col.a *= alfa
	var dentro: PackedVector2Array = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	for pezzo in Geometry2D.intersect_polygons(punti, dentro):
		(tela as CanvasItem).draw_colored_polygon(pezzo, col)


## PWA: oroBeam(x0,y0,x1,y1,half,c,al). Un fascio di luce: il trapezio dalla lampada a terra e la macchia a ellisse (piu' forte).
func fascio(x0: float, y0: float, x1: float, y1: float, half: float, css: String, al: float) -> void:
	if half < 1.0:
		return
	var col: Color = _col(css)
	var cono: Color = col
	cono.a *= al
	if absf(y1 - y0) >= 1.0:
		var trapezio: PackedVector2Array = PackedVector2Array([Vector2(x0 - 2, y0), Vector2(x0 + 2, y0), Vector2(x1 + half, y1), Vector2(x1 - half, y1)])
		if not Geometry2D.triangulate_polygon(trapezio).is_empty():
			(tela as CanvasItem).draw_colored_polygon(trapezio, cono)
	col.a *= minf(1.0, al * 1.5)
	var ellisse: PackedVector2Array = PackedVector2Array()
	for i in 24:
		var an: float = i * TAU / 24.0
		ellisse.append(Vector2(x1 + cos(an) * half, y1 + sin(an) * half * 0.4))
	if half * 0.4 >= 1.0:
		(tela as CanvasItem).draw_colored_polygon(ellisse, col)


## PWA: drawImage(canvas,x,y) con globalAlpha. Disegna una texture (uno sprite fatto una volta) con l'angolo alto a sinistra in (x, y).
func immagine(tex: Texture2D, x: float, y: float, alfa: float = 1.0) -> void:
	(tela as CanvasItem).draw_texture(tex, Vector2(x, y), Color(1, 1, 1, alfa))


## Una texture ridimensionata (a pixel vicini) in un rettangolo: lo stemma di centrocampo durante uno zoom, finche' non si ferma e si rifa' esatto.
func immagine_scalata(tex: Texture2D, x: float, y: float, w: float, h: float, alfa: float = 1.0) -> void:
	(tela as CanvasItem).draw_texture_rect(tex, Rect2(x, y, w, h), false, Color(1, 1, 1, alfa))


## PWA: crestPx(cx,cy,w,name,alpha). Lo stemma di un club, largo w pixel con il centro in (cx, cy) (20-ui/02-pixel-art.js, 02b-identita-club.js).
func stemma(cx: float, cy: float, w: float, nome: Variant, alpha: float = 1.0) -> void:
	IdentitaClub.disegna(self, cx, cy, w, nome, alpha)


## PWA: ptw(txt,f). Larghezza del testo in pixel.
static func ptw(txt: String, f: String = "t", letterale: bool = false) -> int:
	if not letterale:
		txt = Traduttore.campo(txt)   # PWA: lgC (i testi dipinti non passano dalle etichette)
	var w: int = ceili(font(f).get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX[f]).x)
	# Chromium misura il carattere del font grande a 16,00003 px (e a 32,00006 px il grandissimo): ceil() da' sempre un pixel in piu' (PWA: ptw e ptext centrato)
	return w + 1 if (w > 0 and (f == "P" or f == "B")) else w


## PWA: ptext(txt,x,y,o). o: {f, c (colore), a («l», «c», «r»), o (colore del contorno; false = senza), sh (ombra in pixel)}. (x, y) e' l'alto del testo.
func ptext(txt: String, x: float, y: float, o: Dictionary = {}) -> int:
	if not o.get("letterale", false):
		txt = Traduttore.campo(txt)
	var f: String = o.get("f", "t")
	var ff: FontFile = font(f)
	var dim: int = FONT_PX[f]
	var w: int = ptw(txt, f, true)   # misura quello che disegniamo, senza tradurlo di nuovo
	var al: String = o.get("a", "c")
	var xi: int = _ri(x - w / 2.0 if al == "c" else (x - w if al == "r" else x))
	var yi: int = _ri(y) + roundi(ff.get_ascent(dim))   # textBaseline 'top' della PWA: Godot scrive sulla linea di base
	var contorno: Variant = o.get("o")
	if o.get("sh"):
		tela.draw_string(ff, Vector2(xi + int(o["sh"]), yi + int(o["sh"])), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, _col(OUT if contorno == null or contorno is bool else str(contorno)))   # PWA: o.o||PAL.out, anche con o:false
	elif not (contorno is bool and contorno == false):
		var cc: Color = _col(OUT if contorno == null else str(contorno))
		for d in OUT8:
			tela.draw_string(ff, Vector2(xi + d.x, yi + d.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, cc)
	tela.draw_string(ff, Vector2(xi, yi), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, _col(o.get("c", "#fff")))
	return w


## PWA: pbox(x,y,w,h,bg,bd). Riquadro con gli angoli smussati di un pixel.
func pbox(xf: float, yf: float, w: float, h: float, bg: String, bd: String = "") -> void:
	var x: int = _ri(xf)
	var y: int = _ri(yf)
	px(x + 1, y, w - 2, h, bg)
	px(x, y + 1, w, h - 2, bg)
	if bd != "":
		px(x + 1, y, w - 2, 1, bd)
		px(x + 1, y + h - 1, w - 2, 1, bd)
		px(x, y + 1, 1, h - 2, bd)
		px(x + w - 1, y + 1, 1, h - 2, bd)


## PWA: parrow(x,y,dir,c,s). Punta di freccia piena: dir 0 destra, 1 giu', 2 sinistra, 3 su.
func parrow(xf: float, yf: float, dir: int, c: String, s: int = 3) -> void:
	var x: int = _ri(xf)
	var y: int = _ri(yf)
	var col: Color = colore(c)
	for i in s:
		var l: int = 2 * (s - i) - 1
		if dir == 1:
			tela.draw_rect(Rect2(x - (s - i - 1), y + i, l, 1), col)
		elif dir == 3:
			tela.draw_rect(Rect2(x - (s - i - 1), y - i, l, 1), col)
		elif dir == 0:
			tela.draw_rect(Rect2(x + i, y - (s - i - 1), 1, l), col)
		else:
			tela.draw_rect(Rect2(x - i, y - (s - i - 1), 1, l), col)


## PWA: spanGrow(rows,g,c). Sagoma fatta di righe [x0, y, w] allargata di g pixel con gli angoli smussati (g=1 contorno, g=2 alone).
func span_grow(rows: Array, g: int, c: String) -> void:
	var col: Color = colore(c)
	for r in rows:
		tela.draw_rect(Rect2(r[0] - g, r[1], r[2] + 2 * g, 1), col)
	var t: Array = rows[0]
	var b: Array = rows[rows.size() - 1]
	for k in range(1, g + 1):
		tela.draw_rect(Rect2(t[0] - (g - k), t[1] - k, t[2] + 2 * (g - k), 1), col)
		tela.draw_rect(Rect2(b[0] - (g - k), b[1] + k, b[2] + 2 * (g - k), 1), col)


## PWA: sprDraw(x,y,rows,m,fl). Righe di caratteri, «.» trasparente; m = colore per carattere; (x, y) = piedi (al centro, in basso); fl = specchiato.
func spr_draw(x: float, y: float, rows: Array, m: Dictionary, fl: bool = false) -> void:
	var h: int = rows.size()
	var w: int = (rows[0] as String).length()
	var ox: int = _ri(x) - (w >> 1)
	var oy: int = _ri(y) - h + 1
	for r in h:
		var row: String = rows[r]
		var c: int = 0
		while c < w:
			var ch: String = row[w - 1 - c] if fl else row[c]
			var e: int = c + 1
			while e < w and (row[w - 1 - e] if fl else row[e]) == ch:
				e += 1
			if ch != ".":
				var col: Variant = m.get(ch)
				if col != null and str(col) != "":
					tela.draw_rect(Rect2(ox + c, oy + r, e - c, 1), colore(col))
			c = e


## PWA: patFill(p,x,y,w,h,sz). Riempie un rettangolo con una trama (texture di lato sz che si ripete) agganciata al mondo.
## La tela deve avere texture_repeat = TEXTURE_REPEAT_ENABLED.
func pat_fill(trama: Texture2D, x: float, y: float, w: float, h: float, sz: int) -> void:
	if trama == null or w <= 0.0 or h <= 0.0:
		return
	var ox: int = posmod(int(x) - trama_o.x, sz)
	var oy: int = posmod(int(y) - trama_o.y, sz)
	tela.draw_texture_rect_region(trama, Rect2(x, y, w, h), Rect2(ox, oy, w, h))


# ---------------------------------------------------------------- colori (22-campo-retro.js)

## PWA: shade(hex,k) (01-base-camera.js). Piu' scuro (k < 0) o piu' chiaro; restituisce «rgb(r,g,b)» con i valori troncati come r|0.
static func shade(hex: String, k: float) -> String:
	var chiave: String = hex + "|" + str(k)
	var m: Variant = _shade.get(chiave)
	if m != null:
		return m
	var r: String = _shade_calc(hex, k)
	if _shade.size() > 4000:
		_shade.clear()
	_shade[chiave] = r
	return r


static var _shade: Dictionary = {}


static func _shade_calc(hex: String, k: float) -> String:
	# la PWA legge solo «#rrggbb» (parseInt(hex.slice(1), 16)): su un «rgb(...)» (il risultato di un'altra shade) viene NaN e i tre canali valgono 0
	var c: Color = colore(hex) if hex.begins_with("#") else Color.BLACK
	var r: float = c.r8
	var g: float = c.g8
	var b: float = c.b8
	if k < 0.0:
		r *= 1.0 + k
		g *= 1.0 + k
		b *= 1.0 + k
	else:
		r += (255.0 - r) * k
		g += (255.0 - g) * k
		b += (255.0 - b) * k
	return "rgb(%d,%d,%d)" % [int(r), int(g), int(b)]

static var _mix: Dictionary = {}


## PWA: cRgb(h). Da testo CSS a [r, g, b].
static func c_rgb(h: String) -> Array:
	var c: Color = colore(h)
	return [c.r8, c.g8, c.b8]


## PWA: cHex(a).
static func c_hex(a: Array) -> String:
	var s: String = "#"
	for v in a:
		s += "%02x" % clampi(int(Js.arrotonda(v)), 0, 255)
	return s


## PWA: cMix(a,b,k). Miscela di due colori (con memoria, come nella PWA).
static func c_mix(a: String, b: String, k: float) -> String:
	var key: String = a + b + str(k)
	var r: Variant = _mix.get(key)
	if r == null:
		var aa: Array = c_rgb(a)
		var bb: Array = c_rgb(b)
		r = c_hex([aa[0] + (bb[0] - aa[0]) * k, aa[1] + (bb[1] - aa[1]) * k, aa[2] + (bb[2] - aa[2]) * k])
		if _mix.size() > 4000:
			_mix.clear()
		_mix[key] = r
	return r


## PWA: cShade(a,k). Piu' scuro (k < 0) o piu' chiaro (k > 0).
static func c_shade(a: String, k: float) -> String:
	return c_mix(a, "#000000" if k < 0.0 else "#ffffff", absf(k))


## PWA: cLum(a). Luminosita' 0..1.
static func c_lum(a: String) -> float:
	var c: Array = c_rgb(a)
	return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255.0


## PWA: ihash(a,b). Numero pseudo-casuale da due interi (posti in tribuna, ciuffi d'erba): non e' il caso della partita.
static func ihash(a: int, b: int) -> int:
	# stessi bit dell'originale (imul e spostamenti a 32 bit), con le operazioni a 64 bit di Godot mascherate a 32: tre volte piu' veloce, e' chiamata migliaia di volte per disegno
	var h: int = ((a & 0xFFFFFFFF) * 374761393 + ((b + 7) & 0xFFFFFFFF) * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return h ^ (h >> 16)


## Svuota i font statici alla chiusura dell'app per non lasciare risorse aperte.
static func chiudi() -> void:
	_font.clear()
