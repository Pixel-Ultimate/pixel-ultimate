class_name Meteo
extends RefCounted
## Vento e tempo sullo schermo. PWA: wxShow, wxChipW, wxIcon, drawWind, drawWeather (20-ui/10-vento.js). L'etichetta in alto a destra (freccia del vento, nome, icona di pioggia o neve)
## e, con la pioggia o la neve, un velo sul campo con gocce o fiocchi che cadono: le posizioni si calcolano dal tempo, niente stato (il vento le spinge di lato). Attorno al disco
## niente gocce (i due bianchi si confondevano). Le regole del vento (sorteggio, effetto sui lanci) sono nel motore (motore/sistemi/vento.gd): qui si disegna soltanto.

var dettaglio: int = 1
var p: Pittore
var cam: CameraPartita
var pal: Dictionary = {}


func _init(pittore: Pittore, camera: CameraPartita) -> void:
	p = pittore
	cam = camera


## PWA: wxShow().
static func mostra(g: StatoPartita) -> bool:
	return g.in_match and (g.mode == "play" or g.mode == "ready" or g.mode == "banner")


## PWA: wxChipW(). Larghezza dell'etichetta di vento e tempo (0 se non c'e' niente da mostrare: calma e sereno).
static func larghezza_etichetta(g: StatoPartita) -> int:
	var lv: int = int(g.wind.get("lv", 0))
	var wx: int = int(g.wx)
	if lv == 0 and wx == 0:
		return 0
	return (Pittore.ptw(str(Vento.WIND_N[lv]).to_upper(), "t") + 24 if lv != 0 else 6) + ((10 if lv != 0 else Pittore.ptw(str(Vento.WX_N[wx]).to_upper(), "t") + 14) if wx != 0 else 0)


## PWA: wxIcon(x,y,wx). Goccia o fiocco a pixel, 5x6.
func icona(x: float, y: float, wx: int) -> void:
	if wx == 1:
		var c: String = "#9fc4ff"
		p.px(x + 2, y, 1, 1, c)
		p.px(x + 1, y + 1, 3, 1, c)
		p.px(x, y + 2, 5, 3, c)
		p.px(x + 1, y + 5, 3, 1, c)
		p.px(x + 1, y + 2, 1, 1, "#ffffff")
	else:
		var c2: String = "#e8f2ff"
		p.px(x + 2, y, 1, 6, c2)
		p.px(x, y + 1, 1, 1, c2)
		p.px(x + 4, y + 1, 1, 1, c2)
		p.px(x, y + 4, 1, 1, c2)
		p.px(x + 4, y + 4, 1, 1, c2)
		p.px(x + 1, y + 2, 3, 2, c2)


## PWA: drawWind(). In alto a destra, sotto la barra: una sola etichetta per vento e tempo. Vento: freccia nella direzione in cui soffia e nome; pioggia o neve: un'icona
## (con il nome solo se non c'e' vento). Con calma e sereno non compare nulla.
func vento(g: StatoPartita) -> void:
	if not mostra(g):
		return
	var w: int = larghezza_etichetta(g)
	if w == 0:
		return
	var W: Dictionary = g.wind
	var lv: int = int(W.get("lv", 0))
	var wx: int = int(g.wx)
	var x: int = cam.vw - w - 4
	var y: int = cam.bar + 4
	p.px(x - 1, y - 1, w + 2, 16, Pittore.OUT)
	p.px(x, y, w, 14, "#000000")
	var cx: int = x + 6
	if lv != 0:
		var txt: String = str(Vento.WIND_N[lv]).to_upper()
		var col: String = str(pal["red"]) if lv >= 3 else (str(pal["gold"]) if lv == 2 else "#ffffff")
		var ax0: int = x + 10
		var ay0: int = y + 7
		var a: float = float(W["a"])
		var ux: float = MathJs.cos(a)
		var uy: float = MathJs.sin(a)
		var sw: float = MathJs.sin(float(g.tick) * (2 + lv)) * 0.6   # la freccia oscilla un poco, piu' in fretta col vento forte
		var ax: float = ax0 - ux * 5
		var ay: float = ay0 - uy * 5
		var bx: float = ax0 + ux * (5 + sw)
		var by: float = ay0 + uy * (5 + sw)
		p.pline(ax, ay, bx, by, col, 1)
		p.pline(bx, by, bx - ux * 3 - uy * 3, by - uy * 3 + ux * 3, col, 1)
		p.pline(bx, by, bx - ux * 3 + uy * 3, by - uy * 3 - ux * 3, col, 1)
		p.ptext(txt, x + 19, y + 3, {"f": "t", "a": "l", "c": col, "o": false})
		cx = x + 19 + Pittore.ptw(txt, "t") + 5
	if wx != 0:
		icona(cx, y + 4, wx)
		if lv == 0:
			p.ptext(str(Vento.WX_N[wx]).to_upper(), cx + 9, y + 3, {"f": "t", "a": "l", "c": "#9fc4ff" if wx == 1 else "#e8f2ff", "o": false})


## PWA: drawWeather(). Pioggia e neve: velo sul campo e gocce o fiocchi che cadono. Pioggia: righe oblique a due profondita' (le vicine piu' lunghe e chiare) e gli schizzi sul prato.
## Neve: fiocchi di tre grandezze che ondeggiano. disc_scr: dove sta il disco sullo schermo.
func tempo(g: StatoPartita, disc_scr: Vector2) -> void:
	var wx: int = int(g.wx)
	if wx == 0 or not mostra(g):
		return
	var t: float = float(g.tick)
	var VW: int = cam.vw
	var BAR: int = cam.bar
	var wxv: float = float(g.wind["x"]) if int(g.wind.get("lv", 0)) != 0 else 0.0
	var dr: float = wxv * (5.0 if wx == 1 else 3.0)
	var H: int = cam.vh - BAR
	var dx: float = disc_scr.x
	var dy: float = disc_scr.y
	if wx == 1:
		p.px(0, BAR, VW, H, "rgba(24,44,78,.13)")
		var sl: float = clampf(wxv * 0.35 - 0.12, -0.8, 0.6)   # inclinazione: il vento piega la pioggia
		# L'inclinazione e i colori sono uguali per tutte le gocce di questo fotogramma.
		var scarti: Vector4i = Vector4i(0, Scena.ri(sl), Scena.ri(sl * 2), Scena.ri(sl * 3))
		# Sulla tela accorpa solo i pixel contigui della stessa goccia.
		# Nei registri conserva la sequenza di primitive del riferimento.
		var unisci := p.tela is CanvasItem
		var lunghe := _tratti(scarti, 4, unisci)
		var corte := _tratti(scarti, 2, unisci)
		var vicina: Color = p._col("rgba(226,238,255,.8)")
		var lontana: Color = p._col("rgba(200,218,246,.55)")
		var spruzzo: Color = p._col("rgba(230,242,255,.75)")
		for i in (60 if dettaglio == 0 else (156 if dettaglio == 2 else 120)):
			var nr: bool = i % 3 == 0
			var sp: float = 150.0 if nr else 95.0 + (i % 4) * 12
			var x: float = fposmod(fmod(fmod(i * 97.3, VW) + t * (dr - 8.0), VW) + VW, VW)
			var y: float = BAR + fmod(fmod(i * 61.7, H) + t * sp, H)
			if absf(x - dx) < 12.0 and absf(y - dy) < 9.0:
				continue
			var c: Color = vicina if nr else lontana
			# Ogni scarto è intero. Arrotonda una sola volta per goccia.
			var px := Scena.ri(x)
			var py := Scena.ri(y)
			for tratto: Vector3i in (lunghe if nr else corte):
				p.rett(px + tratto.x, py + tratto.y, 1, tratto.z, c)
		for i in (12 if dettaglio == 0 else (44 if dettaglio == 2 else 34)):   # schizzi: una corona di tre pixel che dura un attimo, ognuno nel suo punto
			var ph: float = t * 2.2 + i * 0.61
			var cyc: int = int(floor(ph))
			var f: float = ph - cyc
			if f > 0.28:
				continue
			var h: int = Pittore.ihash(i, cyc)
			var x2: int = h % VW
			var y2: int = BAR + 12 + ((h >> 10) % maxi(1, H - 14))
			if absf(x2 - dx) < 12.0 and absf(y2 - dy) < 9.0:
				continue
			if f < 0.14:
				p.rett(x2, y2, 1, 1, spruzzo)
			else:
				p.rett(x2 - 1, y2, 1, 1, spruzzo)
				p.rett(x2 + 1, y2, 1, 1, spruzzo)
				p.rett(x2, y2 - 1, 1, 1, spruzzo)
	else:
		p.px(0, BAR, VW, H, "rgba(236,243,255,.11)")
		var vicino: Color = p._col("rgba(255,255,255,.95)")
		var medio: Color = p._col("rgba(255,255,255,.9)")
		var lontano: Color = p._col("rgba(240,246,255,.8)")
		for i in (38 if dettaglio == 0 else (98 if dettaglio == 2 else 78)):
			var sz: int = 2 if i % 7 == 0 else (1 if i % 3 == 0 else 0)
			var sp2: float = 8.0 + (i % 4) * 4 + sz * 5
			var x3: float = fposmod(fmod(fmod(i * 83.9, VW) + t * dr * (0.6 + sz * 0.3) + sin(t * 0.8 + i) * (4 + sz * 2), VW) + VW, VW)
			var y3: float = BAR + fmod(fmod(i * 57.3, H) + t * sp2, H)
			if sz == 2:   # i fiocchi vicini, a croce
				var px := Scena.ri(x3)
				var py := Scena.ri(y3)
				p.rett(px, py - 1, 1, 3, vicino)
				p.rett(px - 1, py, 3, 1, vicino)
			elif sz == 1:
				p.rett(Scena.ri(x3), Scena.ri(y3), 2, 2, medio)
			else:
				p.rett(Scena.ri(x3), Scena.ri(y3), 1, 1, lontano)


## Colonna, riga iniziale e lunghezza di ogni segmento verticale.
static func _tratti(scarti: Vector4i, lunghezza: int, unisci: bool) -> Array[Vector3i]:
	var tratti: Array[Vector3i] = []
	var da := 0
	for i in range(1, lunghezza + 1):
		if i == lunghezza or not unisci or scarti[i] != scarti[da]:
			tratti.append(Vector3i(scarti[da], da, i - da))
			da = i
	return tratti
