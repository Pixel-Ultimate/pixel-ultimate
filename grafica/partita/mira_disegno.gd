class_name MiraDisegno
extends RefCounted
## Cio' che si disegna per giocare: l'elastico del lancio, l'arco della mira con il cono del marcatore, la gittata e il rischio d'intercetto, l'aggancio
## del compagno, le linee dei tagli, il corridore sotto lo sparo, i cerchi a tempo del tuffo e dell'handblock, le barre del pull a tempo.
## PWA: drawSling (05-input-impostazioni.js), drawAim, aimAssist, drawRoutes, drawSprint, timingRing, drawDiveWin, drawHb (02-pixel-art.js),
## pullLand, pullKind, drawPull (09-difesa-pull.js). Legge il motore (planThrow, aimThreat, hbWindow, pullPlan: funzioni pure) e non lo modifica:
## l'aggancio del compagno (aimSnap, che scrive G.snapQ) lo calcola l'app nello stesso punto del fotogramma e lo passa qui.

const PM_COL: Array = ["#3b4263", "gold", "green", "red"]
const PM_N: int = 42
const PULL_CAMPIONI: int = 14   # voli calcolati per colorare una barra: tra uno e l'altro si interpola

var p: Pittore
var cam: CameraPartita
var movimento: MovimentoVisivo
var pal: Dictionary = {}
var aim_kind: String = "backhand"
var aim_f: float = 0.0
var aim_tgt: GiocatoreSim = null
var _pull_chiave: Array = [null, null]   # per barra (potenza, direzione): lanciatore, vento e carica con cui sono stati calcolati i suoi punti d'arrivo
var _pull_arrivi: Array = [PackedVector2Array(), PackedVector2Array()]
var _pull_punti := PackedVector3Array()   # la traiettoria dell'anteprima, riusata a ogni fotogramma
var pxs: float = 2.0   # pixel logici per pixel di gioco (PXS/DPR della PWA): le misure dei pulsanti in basso sono in pixel logici


func _init(pittore: Pittore, camera: CameraPartita) -> void:
	p = pittore
	cam = camera


# I segnali seguono lo sprite. La scelta del bersaglio usa le coordinate del motore.
func _centro(q: GiocatoreSim) -> Vector2i:
	if movimento == null:
		return Vector2i(cam.sxw(q.x), cam.syw(q.y))
	var pos := movimento.posizione(q)
	return Vector2i(cam.sxw(pos.x), cam.syw(pos.y))


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


func _c(nome: String) -> String:
	return pal.get(nome, nome)


## PWA: drawSling(x0,y0,x1,y1,cancel). L'elastico sotto il dito (in pixel del buffer).
func draw_sling(a: Vector2, b: Vector2, cancel: bool) -> void:
	p.pline(a.x, a.y, b.x, b.y, Pittore.OUT, 3, 3)
	p.pline(a.x, a.y, b.x, b.y, _c("red") if cancel else "#ffffff", 1, 3)
	p.pring(a.x, a.y, 4, 4, Pittore.OUT, 3)
	p.pring(a.x, a.y, 4, 4, "#ffffff", 1)
	p.px(b.x - 3, b.y - 3, 6, 6, Pittore.OUT)
	p.px(b.x - 2, b.y - 2, 4, 4, _c("red") if cancel else _c("gold"))
	if cancel:
		p.ptext("ANNULLA", a.x, a.y - 16, {"f": "t", "c": _c("red")})


## PWA: drawAim(). m: {o, f (buffer), dir_ok, was, x, y (punto mirato nel buffer)} o null; snap: risultato di aimSnap o null.
func draw_aim(s: MatchSim, m: Variant, snap: Variant, mostra_compagni: bool = true) -> void:
	var g: StatoPartita = s.g
	aim_tgt = null
	var h: GiocatoreSim = g.holder
	if m == null or h == null or h.t != 0 or g.flight != null:
		return
	if m.get("sl", true):   # l'elastico sta sotto il dito: con tastiera e controller non c'e'
		draw_sling(m["o"], m["f"], not m["dir_ok"] and m["was"])
	if not m["dir_ok"]:
		return
	var sc: float = cam.s
	var w: Vector2 = cam.to_world(m["x"], m["y"])
	var origine := _centro(h)
	var hx: int = origine.x + int(m.get("fc", 1)) * 5
	var hy: int = origine.y - 9
	var gx: int = origine.x
	var gy: int = origine.y
	var dist: float = Vector2(w.x - h.x, w.y - h.y).length()
	var pl: Dictionary = s.lanci.plan_throw(h, w.x, w.y, g.high)
	var kd: String = pl["kind"]
	var mk: GiocatoreSim = g.marker
	aim_kind = kd
	aim_f = clampf(dist / 45.0, 0.0, 1.0)
	if mk != null and Vector2(mk.x - h.x, mk.y - h.y).length() < 4.0:   # cono chiuso dal marcatore
		var ang: float = atan2(mk.y - h.y, mk.x - h.x)
		var half: float = 55.0 * PI / 180.0
		var rr: int = _ri(16.0 * sc)
		for a in [ang - half, ang + half]:
			p.pline(gx, gy, gx + cos(a) * rr, gy + sin(a) * rr, _c("red"), 1, 3)
		p.pring(gx, gy, rr, rr, _c("red"), 1, 3, ang - half, ang + half)
		var r: float = rr * 0.25
		while r < rr:
			p.pring(gx, gy, r, r, "rgba(255,90,90,.5)", 1, 2, ang - half, ang + half)
			r += rr * 0.25
	var ex: int = m["x"] + _ri((pl["tx"] - w.x) * sc)   # punto d'arrivo vero: quello mirato piu' la deriva del vento
	var ey: int = m["y"] + _ri((pl["ty"] - w.y) * sc)
	var dpx: float = Vector2(ex - gx, ey - gy).length()
	var n: int = maxi(3, _ri(dpx / 7.0))
	var hi: bool = pl["sp"]["hi"]
	var arc: float = minf(52.0, dpx * 0.3) if hi else (minf(22.0, dpx * 0.17) if kd == "scoober" else minf(9.0, dpx * 0.06))
	var col: String = _c("gold") if (hi or kd == "scoober") else "#ffffff"
	var cxp: float = float(pl["cx"]) * sc
	var cyp: float = float(pl["cy"]) * sc
	var flow: float = fmod(float(g.tick) * 1.6, 1.0)
	var lim: float = minf(1.0, (3.0 + 0.12 * dist) / maxf(dist, 0.01)) if g.xtr else 1.0
	for i in n:
		var u: float = (i + flow) / n
		if u > lim:
			break
		var b: float = 4.0 * u * (1.0 - u)
		p.px(lerpf(gx, ex, u) + cxp * b, lerpf(gy, ey, u) + cyp * b, 2, 1, "#4f7a3f")
	for i in n:
		var u2: float = (i + flow) / n
		if u2 > lim:
			break
		var b2: float = 4.0 * u2 * (1.0 - u2)
		var x: int = _ri(lerpf(hx, ex, u2) + cxp * b2)
		var y: int = _ri(lerpf(hy, ey, u2) + cyp * b2 - arc * b2)
		p.px(x - 2, y - 2, 4, 4, Pittore.OUT)
		p.px(x - 1, y - 1, 2, 2, col)
	if g.xtr:
		return
	if pl["short"] or pl["dist"] > pl["mx"] * 0.72:   # gittata: l'arco del limite (il disco non va oltre)
		var rg: int = _ri(pl["mx"] * sc)
		var an: float = atan2(w.y - h.y, w.x - h.x)
		p.pring(gx, gy, rg, rg, Pittore.OUT, 3, 3, an - 0.2, an + 0.2)
		p.pring(gx, gy, rg, rg, _c("red") if pl["short"] else "#ff9a8a", 1, 3, an - 0.2, an + 0.2)
	var tr: Variant = s.intercetti.aim_threat(h, pl)   # rischio d'intercetto: il difensore che fa in tempo lampeggia, con una croce
	if tr != null:
		var difensore := _centro(tr["q"])
		var qx: int = difensore.x
		var qy: int = difensore.y
		var cx2: int = cam.sxw(tr["x"])
		var cy2: int = cam.syw(tr["y"]) - 6
		var bl: bool = sin(float(g.tick) * 14.0) > 0.0
		p.pring(qx, qy, 9, 4, Pittore.OUT, 3)
		p.pring(qx, qy, 9, 4, _c("red") if bl else "#ffffff", 1)
		p.px(cx2 - 3, cy2 - 3, 7, 7, Pittore.OUT)
		for k in range(-2, 3):
			p.px(cx2 + k, cy2 + k, 1, 1, _c("red"))
			p.px(cx2 + k, cy2 - k, 1, 1, _c("red"))
	var ur: int = clampi(_ri(1.5 * pl["sig"] * sc), 5, 80)   # dove puo' finire il disco
	p.pring(ex, ey, ur, ur, Pittore.OUT, 3, 2)
	p.pring(ex, ey, ur, ur, col, 1, 2)
	p.px(ex - 1, ey - 1, 3, 3, Pittore.OUT)
	p.px(ex, ey, 1, 1, "#ffffff")
	if mostra_compagni:
		_aim_assist(s, m, dist, pl, snap)


## PWA: aimAssist(h,w,dist,pl). Compagno agganciato (anello e freccia; tratteggiato = chiamato), distanza e tipo di lancio.
func _aim_assist(s: MatchSim, m: Dictionary, dist: float, pl: Dictionary, snap: Variant) -> void:
	var g: StatoPartita = s.g
	var best: Variant = snap["best"] if snap != null else null
	var q: Variant = best if best != null else (g.call["q"] if g.call != null else null)
	var locked: bool = best != null
	aim_tgt = q
	var col: String = "#ffffff"
	if locked and g.hint:
		var w: Vector2 = cam.to_world(m["x"], m["y"])
		var a: Dictionary = s.lanci.compute_aim(g.holder, w.x, w.y, Js.vero(g.high), true)
		var pr: float = s.lanci.estimate_throw(g.holder, a["x"], a["y"], a["intended"], g.high)["p"]
		col = _c("green") if pr >= 0.75 else (_c("gold") if pr >= 0.5 else _c("red"))
	if q != null:
		var bersaglio := _centro(q)
		var x: int = bersaglio.x
		var y: int = bersaglio.y
		var pu: int = 1 if sin(float(g.tick) * 10.0) > 0.0 else 0
		p.pring(x, y, 10 + pu, 4, Pittore.OUT, 3, 0 if locked else 2)
		p.pring(x, y, 10 + pu, 4, col, 1, 0 if locked else 2)
		if locked:
			var ay: int = y - DisegnoOmini.PH - 17 - pu
			p.parrow(x, ay - 1, 1, Pittore.OUT, 5)
			p.parrow(x, ay, 1, col, 4)
	var txt: String = ("MAX %d m: CORTO" % _ri(pl["mx"])) if pl["short"] else ("%d m %s" % [_ri(dist), str(pl["sp"]["name"]).to_upper()])
	var tw: int = Pittore.ptw(txt, "p") + 6
	var bx: float = clampf(m["x"] - tw / 2.0, 2.0, cam.vw - tw - 2.0)
	var by: float = clampf(m["y"] - 26.0, cam.bar + 2.0, cam.vh - 14.0 - _ri(36.0 / pxs))   # sopra la fila dei pulsanti in basso
	p.pbox(bx, by, tw, 12, "#000000")
	p.ptext(txt, bx + 3, by + 2, {"f": "p", "a": "l", "c": _c("red") if pl["short"] else (_c("gold") if (pl["sp"]["hi"] or pl["kind"] == "scoober") else "#ffffff"), "o": false})


## PWA: drawRoutes(). Le linee dei tagli dei compagni quando hai il disco (verde = taglio, azzurro = chiamato da te).
func draw_routes(s: MatchSim) -> void:
	var g: StatoPartita = s.g
	var h: GiocatoreSim = g.holder
	if not g.routes or g.mode != "play" or h == null or h.t != 0 or g.flight != null or g.pull != null or g.walk != null:
		return
	var sc: float = cam.s
	for q in s.t[0]:
		if q == h or q.rt == null:
			continue
		var called: bool = g.call != null and g.call["q"] == q
		var inizio_taglio := _centro(q)
		var x0: float = inizio_taglio.x
		var y0: float = inizio_taglio.y - 2
		var x1: float = cam.sxw(q.rt["x"])
		var y1: float = cam.syw(q.rt["y"]) - 2
		var d: float = Vector2(x1 - x0, y1 - y0).length()
		if d < 9.0:
			continue
		var c: String = _c("sky") if called else "#3ddc5a"
		var ux: float = (x1 - x0) / d
		var uy: float = (y1 - y0) / d
		var l: float = minf(d, clampf(d * 0.4, 4.5 * sc, 7.5 * sc))   # solo il primo tratto del taglio
		var xe: float = x0 + ux * l
		var ye: float = y0 + uy * l
		if l < 12.0:
			continue
		p.pline(x0 + ux * 6, y0 + uy * 6, xe, ye, Pittore.OUT, 4)
		p.pline(x0 + ux * 6, y0 + uy * 6, xe, ye, c, 2)
		var ax: bool = absf(ux) > absf(uy)
		var px0: float = xe + ((1.0 if ux > 0 else -1.0) if ax else 0.0)
		var py0: float = ye + (0.0 if ax else (1.0 if uy > 0 else -1.0))
		var dir: int = (0 if ux > 0 else 2) if ax else (1 if uy > 0 else 3)
		p.parrow(px0, py0, dir, Pittore.OUT, 5)
		p.parrow(px0, py0, dir, c, 4)


static func bar_color(st: float) -> String:
	return Stadio.hsl2hex(Js.arrotonda(clampf(st, 0.0, 100.0) * 1.2), 0.7, 0.45)


## PWA: drawSprint(). Sparo in volo: il tuo corridore ha un anello, una freccia e la barra dell'energia.
func draw_sprint(g: StatoPartita) -> void:
	var r: Variant = g.sprint
	if r == null or g.flight == null or not Js.vero(g.flight.get("sparo")):
		return
	var q: GiocatoreSim = r["p"]
	var corridore := _centro(q)
	var x: int = corridore.x
	var y: int = corridore.y
	var tk: float = float(g.tick)
	var on: bool = g.hold and q.st > 3.0
	var pu: int = 1 if sin(tk * 12.0) > 0.0 else 0
	var c: String = _c("gold") if on else _c("sky")
	p.pring(x, y, 11 + pu, 4, Pittore.OUT, 3)
	p.pring(x, y, 11 + pu, 4, c, 1)
	var ay: int = y - DisegnoOmini.PH - 19 - (0 if on else pu)
	p.parrow(x, ay - 1, 1, Pittore.OUT, 5)
	p.parrow(x, ay, 1, c, 4)
	p.px(x - 9, ay - 8, 18, 4, Pittore.OUT)
	p.px(x - 8, ay - 7, _ri(16.0 * clampf(q.st / 100.0, 0.0, 1.0)), 2, bar_color(q.st))
	if on:
		var sg: int = -1 if q.vx >= 0.0 else 1
		for k in 4:
			var yy: int = y - 4 - k * 4
			var xx: int = x + sg * (8 + int(fmod(tk * 40.0 + k * 5, 7.0)))
			p.px(xx if sg > 0 else xx - 6, yy, 6, 1, "#ffffff")


## Segni a pixel dell'esito del tempismo (ACCESSIBILITA' iOS: il colore da solo non basta a chi non distingue verde, giallo e rosso).
## Perfetto = spunta, buono = trattino, mancato = croce. Righe di 5 colonne: "X" e' un pixel pieno.
const SEGNI_ESITO: Dictionary = {
	"green": ["....X", "...X.", "X.X..", ".X..."],
	"yellow": ["XXXXX", "XXXXX"],
	"red": ["X...X", ".X.X.", "..X..", ".X.X.", "X...X"],
}
const SEGNO_CELLA: int = 3   # lato di un pixel del segno, in pixel di gioco (leggibile accanto a un anello spesso 3)


## Esito del tempismo come nome del colore: "green", "yellow" o "red" (stesse soglie con cui si sceglie il colore dell'anello).
static func esito_da_qualita(qu: float) -> String:
	return "green" if qu >= 0.6 else ("yellow" if qu >= 0.25 else "red")


## Disegna il segno dell'esito sopra l'anello: bordo scuro come il resto del disegno, poi il colore.
func draw_segno_esito(x: float, y: float, esito: String, col: String) -> void:
	var righe: Array = SEGNI_ESITO.get(esito, [])
	if righe.is_empty():
		return
	var larghezza: int = (righe[0] as String).length() * SEGNO_CELLA
	var x0: float = x - larghezza * 0.5
	var y0: float = y - SEGNO_CELLA * righe.size() * 0.5
	for passo in 2:
		for j in righe.size():
			var riga: String = righe[j]
			for i in riga.length():
				if riga[i] != "X":
					continue
				if passo == 0:
					p.px(x0 + i * SEGNO_CELLA - 1, y0 + j * SEGNO_CELLA - 1, SEGNO_CELLA + 2, SEGNO_CELLA + 2, Pittore.OUT)
				else:
					p.px(x0 + i * SEGNO_CELLA, y0 + j * SEGNO_CELLA, SEGNO_CELLA, SEGNO_CELLA, col)


## PWA: timingRing(x,y,R,R0,col,done). Con `esito` ("green", "yellow", "red") a cerchio concluso aggiunge il segno a pixel sopra l'anello:
## e' l'unica differenza dalla PWA (docs/DIFFERENZE-NOTE.md); anelli, tempi e fotogrammi restano identici.
func timing_ring(x: float, y: float, r: float, r0: float, col: String, done: bool, esito: String = "") -> void:
	p.pring(x, y, r0, r0, Pittore.OUT, 3)
	p.pring(x, y, r0, r0, "#d9ecc8", 1, 2)
	p.pring(x, y, r, r, Pittore.OUT, 5 if done else 4)
	p.pring(x, y, r, r, col, 3 if done else 2)
	if done and esito != "":
		draw_segno_esito(x, y - r - 9, esito, col)


## PWA: drawDiveWin(). Tuffo difensivo a tempo: velo scuro del rallentatore e cerchio che si stringe sul difensore.
func draw_dive_win(g: StatoPartita) -> void:
	var w: Variant = g.dive_win
	var a: float = clampf((1.0 - g.slow_k) / 0.7, 0.0, 1.0)
	if a > 0.01:
		p.px(0, 0, cam.vw, cam.vh, "rgba(5,10,30,%s)" % Js.to_fixed(0.28 * a, 3))
	if w == null:
		return
	var q: GiocatoreSim = w["p"]
	var r0: int = 11
	var k: float = clampf((w["tp"] - w["t"]) / w["tp"], 0.0, 1.0)
	var col: String = "#ffffff"
	if w.get("anticipo", false) and absf(w["t"] - w["tp"]) <= 0.4 * w["tol"]:
		col = _c("green")
	if w["done"]:
		col = _c("green") if w["color"] == "green" else (_c("gold") if w["color"] == "yellow" else _c("red"))
	var presa := _centro(q)
	timing_ring(presa.x, presa.y - 10, r0 + 2 if w["done"] else _ri(r0 * (1.0 + 2.2 * k)), r0, col, w["done"], str(w["color"]) if w["done"] else "")


## PWA: drawHb(). Handblock a tempo (difesa manuale): il cerchio sul tuo marcatore.
func draw_hb(s: MatchSim) -> void:
	var g: StatoPartita = s.g
	if g.ctrl != null and (s.ia_def.in_anticipo(g.ctrl) or g.opt.get("scatto_remoto", false)):
		var perfetto: bool = s.ia_def.passo_perfetto(g.ctrl) or g.opt.get("perfetto_remoto", false)
		var asse := Vector2(g.ctrl.vx, g.ctrl.vy).normalized()
		var marcatore := _centro(g.ctrl)
		var centro := Vector2(marcatore.x, marcatore.y - 8.0)
		if perfetto:
			# Segnale leggibile anche a zoom basso e con animazioni ridotte.
			p.pring(marcatore.x, marcatore.y + 3, 13, 6, Pittore.OUT, 4)
			p.pring(marcatore.x, marcatore.y + 3, 13, 6, "#55ff8b", 2)
		if not Animazioni.ridotto():
			var lati := [-1, 0, 1] if perfetto else [-1, 1]
			for lato in lati:
				var da: Vector2 = centro + asse.orthogonal() * lato * (5.0 if perfetto else 3.0) - asse * 6.0
				var fine: Vector2 = da - asse * ((21.0 if lato == 0 else 16.0) if perfetto else (12.0 if lato == 1 else 8.0))
				if perfetto:
					p.pline(da.x, da.y, fine.x, fine.y, Pittore.OUT, 5)
					p.pline(da.x, da.y, fine.x, fine.y, "#55ff8b", 3)
				else:
					p.pline(da.x, da.y, fine.x, fine.y, "#63e6ff", 2)
	var uomo: GiocatoreSim = s.ia_def.avversario_duello()
	if uomo != null:
		var avversario := _centro(uomo)
		var ux: float = avversario.x
		var uy: float = avversario.y - 22.0
		for lato in [-1, 1]:
			p.pline(ux + lato * 4, uy - 3, ux, uy, Pittore.OUT, 4)
			p.pline(ux + lato * 4, uy - 3, ux, uy, "#63e6ff", 2)
	var wifi: bool = g.opt.get("due_umani", false)
	if wifi and g.poss == g.opt.get("lato_locale", 0):
		return
	var w: Variant = s.lanci.hb_window()
	var r0: int = 11
	if w != null:
		var q: GiocatoreSim = w["q"]
		var k: float = 0.45 if wifi else clampf((w["remain"] - 0.12) / (w["tot"] - 0.12), 0.0, 1.0)
		var r: int = _ri(r0 * (1.0 + 1.8 * k))
		var qu: float = w["qual"]
		var esito: String = esito_da_qualita(qu)
		var col: String = (_c("green") if esito == "green" else (_c("gold") if esito == "yellow" else _c("red"))) if w["done"] else "#ffffff"
		if g.opt.get("difesa_torneo", false) and not w["done"]:
			col = "#ff6767"
		var blocco := _centro(q)
		timing_ring(blocco.x, blocco.y - 10, r, r0, col, w["done"])
	elif s.ia_def.anticipo_pronto():
		var d: Vector2 = s.ia_def.direzione_anticipo().normalized()
		var controllato := _centro(g.ctrl)
		var base: Vector2 = Vector2(controllato.x, controllato.y - 9)
		var punta: Vector2 = base + d * 23.0
		for spessore in [4, 2]:
			var colore: String = Pittore.OUT if spessore == 4 else "#63e6ff"
			for da in [base + d * 13.0, punta - d.rotated(0.65) * 6.0, punta - d.rotated(-0.65) * 6.0]:
				p.pline(da.x, da.y, punta.x, punta.y, colore, spessore)


## PWA: pullLand(p,c,a). Dove cadrebbe il pull con questa potenza e questo angolo (vento compreso, senza l'errore casuale). Nell'app e' il volo vero:
## `punti`, se c'e', ne riceve la traiettoria.
static func pull_land(s: MatchSim, q: GiocatoreSim, c: float, a: float, punti: Variant = null) -> Vector2:
	if not RegolePwa.solo_pwa:
		var f: Vector3 = s.ia_lanc.pull_volo(0, c, a, punti)
		return Vector2(q.x + f.x, q.y + f.y)
	var pl: Dictionary = s.ia_lanc.pull_plan(q, 0, c, a)
	return Vector2(q.x + cos(pl["a"]) * pl["dist"] + pl["wx"], q.y + sin(pl["a"]) * pl["dist"] + pl["wy"])


## PWA: pullKind(L,mg). 3 fuori, 2 almeno PULL_HQ[0] m dentro la meta avversaria, 1 poco dentro o a meno di 10 m prima, 0 corto.
static func pull_kind(s: MatchSim, l: Vector2, mg: float) -> int:
	if l.x < 0.0 or l.x > Campo.FIELD_L or l.y < mg or l.y > Campo.FIELD_W - mg:
		return 3
	var dep: float = l.x - (Campo.FIELD_L - Campo.EZ) if s.g.dir[0] > 0 else Campo.EZ - l.x
	return 2 if dep >= IaLanciatore.PULL_HQ[0] else (1 if dep >= -10.0 else 0)


## Punto d'arrivo per la posizione u (0..1) di una barra. Un volo costa troppo per rifarlo per ogni casella e fotogramma: i campioni si calcolano una volta
## e si rifanno solo se cambiano lanciatore, vento o carica fermata.
func _arrivo_barra(s: MatchSim, q: GiocatoreSim, quale: int, carica: float, fwd: float, u: float) -> Vector2:
	var w: Dictionary = s.g.wind
	var chiave: Array = [q, q.x, q.y, w["x"], w["y"], carica, fwd]
	if _pull_chiave[quale] != chiave:
		_pull_chiave[quale] = chiave
		var nuovi := PackedVector2Array()
		for i in PULL_CAMPIONI + 1:
			var ui: float = i / float(PULL_CAMPIONI)
			nuovi.append(pull_land(s, q, ui, fwd) if quale == 0 else pull_land(s, q, carica, fwd + (ui * 2.0 - 1.0) * IaLanciatore.PULL_SW))
		_pull_arrivi[quale] = nuovi
	var arrivi: PackedVector2Array = _pull_arrivi[quale]
	var k: float = clampf(u, 0.0, 1.0) * PULL_CAMPIONI
	var i0: int = mini(int(k), PULL_CAMPIONI - 1)
	return arrivi[i0].lerp(arrivi[i0 + 1], k - i0)


## PWA: drawPull(). Il pull a tempo: arco verso il punto d'arrivo, che pull sarebbe, e le due barre (potenza, poi direzione).
func draw_pull(s: MatchSim, comandi: ComandiGiocatore) -> void:
	var g: StatoPartita = s.g
	var pm: Variant = comandi.pm
	if pm == null or g.puller == null:
		return
	var q: GiocatoreSim = g.puller
	var tk: float = float(g.tick)
	var fwd: float = 0.0 if g.dir[0] > 0 else PI
	var v: float = comandi.pm_val()
	var c: float = pm["c"] if pm["ph"] != 0 else v
	var a: float = fwd + (v * IaLanciatore.PULL_SW if pm["ph"] != 0 else 0.0)
	_pull_punti.clear()
	var l: Vector2 = pull_land(s, q, c, a, _pull_punti)
	var kd: int = pull_kind(s, l, 0.0)
	var out: bool = kd == 3
	var col: String = _c("red") if out else (_c("green") if kd == 2 else "#ffffff")
	var cx: int = cam.sxw(q.x)
	var cy: int = cam.syw(q.y) - 10
	var ex: int = cam.sxw(l.x)
	var ey: int = cam.syw(l.y)
	var dd: float = Vector2(ex - cx, ey - cy).length()
	var n: int = maxi(4, _ri(dd / 7.0))
	var arc: float = minf(46.0, dd * 0.25)
	var flow: float = fmod(tk * 1.6, 1.0)
	for i in range(1, n):
		var u: float = (i + flow) / n
		var x: int = _ri(lerpf(cx, ex, u))
		var y: int = _ri(lerpf(cy, ey, u) - arc * 4.0 * u * (1.0 - u))
		if not _pull_punti.is_empty():   # app: i punti stanno dove passera' il disco, quota compresa (come DisegnoOmini.disegna_disco)
			var k: float = u * (_pull_punti.size() - 1)
			var t: Vector3 = _pull_punti[int(k)].lerp(_pull_punti[mini(int(k) + 1, _pull_punti.size() - 1)], k - int(k))
			x = cam.sxw(q.x + t.x)
			y = cam.syw(q.y + t.y) - _ri(t.z * MovimentoVisivo.QUOTA_PULL * cam.s * 0.5)
		p.px(x - 2, y - 2, 4, 4, Pittore.OUT)
		p.px(x - 1, y - 1, 2, 2, col)
	p.pring(ex, ey, 7, 5, Pittore.OUT, 3)
	p.pring(ex, ey, 7, 5, col, 1)
	var rq: int = s.ia_lanc.pull_quality(out, {"x": l.x, "y": l.y}, 1, true)
	var dpt: float = l.x - (Campo.FIELD_L - Campo.EZ) if g.dir[0] > 0 else Campo.EZ - l.x
	var lab: String = "FUORI" if out else ((("DI LATO" if dpt >= IaLanciatore.PULL_HQ[0] else "CORTO")) if rq <= 1 else ("BUON PULL" if rq == 2 else "GRAN PULL"))
	p.ptext(lab, clampf(ex, 30.0, cam.vw - 30.0), clampf(ey - 20.0, cam.bar + 2.0, cam.vh - 12.0), {"f": "p", "c": _c("red") if out else (_c("gold") if rq == 3 else (_c("green") if rq == 2 else "#ffffff"))})
	# i due indicatori, in basso al centro, sopra la fila dei pulsanti; i colori vengono dal punto d'arrivo vero, campione per campione
	var wb: int = mini(168, cam.vw - 150)
	var x0: int = _ri(cam.vw / 2.0 - wb / 2.0)
	var hb: int = 7
	var y1: int = cam.vh - _ri(60.0 / pxs) - hb
	var y0: int = y1 - 17
	_barra(x0, wb, hb, y0, "POTENZA", func(u: float) -> int: return 3 if (RegolePwa.solo_pwa and u > IaLanciatore.PULL_TH) else pull_kind(s, _arrivo_barra(s, q, 0, 0.0, fwd, u), 0.0), c, pm["ph"] == 0, q.s.spa)
	if pm["ph"] != 0:
		var kind_dir: Callable = func(u: float) -> int:
			var arrivo: Vector2 = _arrivo_barra(s, q, 1, pm["c"], fwd, u)
			var k1: int = pull_kind(s, arrivo, 0.0)
			if k1 == 3:
				return 3
			return 1 if pull_kind(s, arrivo, IaLanciatore.PULL_HQ[1]) == 3 else 2
		_barra(x0, wb, hb, y1, "DIREZIONE", kind_dir, (v + 1.0) / 2.0, true, q.s.lan)


func _barra(x0: int, wb: int, hb: int, y: int, lab: String, kind_at: Callable, pos: float, on: bool, val: Variant) -> void:
	p.ptext(lab, x0 - 4, y - 1, {"f": "t", "a": "r", "c": "#ffffff" if on else "#9aa3b8"})
	if val != null:
		p.ptext(str(_ri(val)), x0 + wb + 7, y - 1, {"f": "t", "c": _c("gold")})
	p.px(x0 - 2, y - 2, wb + 4, hb + 4, Pittore.OUT)
	for i in PM_N:
		var xa: int = x0 + _ri(i * wb / float(PM_N))
		var xb: int = x0 + _ri((i + 1) * wb / float(PM_N))
		p.px(xa, y, xb - xa, hb, _c(PM_COL[kind_at.call((i + 0.5) / PM_N)]))
	var mx: int = x0 + _ri(clampf(pos, 0.0, 1.0) * wb)
	p.px(mx - 2, y - 4, 5, hb + 8, Pittore.OUT)
	p.px(mx - 1, y - 3, 3, hb + 6, "#ffffff" if on else "#c9cfdd")
