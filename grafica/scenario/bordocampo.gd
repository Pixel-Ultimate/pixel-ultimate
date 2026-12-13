class_name Bordocampo
extends RefCounted
## Il bordocampo: chi sta attorno al campo, i fondi campo dietro le mete e la neve spalata. PWA: 20-ui/24-bordocampo-persone.js (telecamere, panchine, staff, segnapunti,
## cameraman, fotografi, neve), 24b-fondi-campo.js (erba, terra, sentiero, rete, siepe, ringhiera, gazebo e oggetti per terra), drawStreamer e drawConfetti
## (17-stadi-pubblico.js). Le persone sono sprite a righe di caratteri (dati/json/sprite.json) colorati con le ombre a 16 bit (Ombre16). Disegna sul pittore di `Scena`
## (sc.p) in coordinate di strato. Chi segue l'azione (telecamera centrale del grande stadio, steadicam, carrello) ha uno stato suo, come `bcFol` della PWA: la grafica lo
## tiene, non il motore.

const END_D: float = 6.0   # metri oltre la linea di fondo che si disegnano (la camera ne mostra al massimo 5)
const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const MID: float = Campo.MID

var sc: Scena
var campo: DisegnoCampo
var _t: Dictionary = {}
var _fol: Dictionary = {}
var _colori_staff: Dictionary = {}
var _sprite_cache: Dictionary = {}


func _init(scena: Scena, disegno_campo: DisegnoCampo) -> void:
	sc = scena
	campo = disegno_campo
	azzera_chi_segue()


## PWA: bcFol. Dove sono (in metri) la telecamera centrale, la steadicam e il carrello, e quando sono stati aggiornati.
func azzera_chi_segue() -> void:
	_fol = {"n": {"x": FIELD_L / 2.0, "t": -1.0}, "f": {"x": FIELD_L / 2.0, "t": -1.0}, "d": {"x": FIELD_L / 2.0, "t": -1.0}}


func _sp() -> Dictionary:
	if _t.is_empty():
		_t = Dati.tabella("sprite")
	return _t


## PWA: followX(k,off,v). Chi segue l'azione si muove lungo il lato a passo d'uomo (al massimo v metri al secondo).
func segui_x(k: String, off: float, v: float) -> float:
	var s: Dictionary = _fol[k]
	var g: StatoPartita = sc.g
	var dt: float = 1.0 if float(s["t"]) < 0.0 else clampf(float(g.tick) - float(s["t"]), 0.0, 0.1)
	s["t"] = float(g.tick)
	var base: float
	if g.flight != null:
		base = float(g.flight["tx"])
	elif g.holder != null:
		base = float(g.holder.x)
	else:
		base = float(g.disc["x"])
	if base == 0.0 or is_nan(base):
		base = FIELD_L / 2.0   # «|| FIELD_L/2» della PWA
	var tx: float = clampf(base + off, -2.0, FIELD_L + 2.0)
	s["x"] = float(s["x"]) + clampf(tx - float(s["x"]), -v * dt, v * dt)
	if absf(tx - float(s["x"])) > 60.0:
		s["x"] = tx
	return float(s["x"])


## PWA: crewMap(h,jacket). I colori di una persona dello staff: giacca della squadra (o nera per la TV), pelle e capelli dal numero.
func mappa_staff(h: int, giacca: String) -> Dictionary:
	var chiave: Array = [h % 4, (h >> 3) % 5, giacca]
	if _colori_staff.has(chiave):
		return _colori_staff[chiave]
	var m: Dictionary = (_sp()["crew_p"] as Dictionary).duplicate()
	m["s"] = Pubblico.FAN_S[h % 4]
	m["h"] = Pubblico.HAIR_C[(h >> 3) % 5]
	m["j"] = giacca
	m["b"] = giacca
	m["B"] = sc.shade(giacca, 0.3)
	m.make_read_only()
	if _colori_staff.size() < 128:
		_colori_staff[chiave] = m
	return m


## Uno sprite colorato con le ombre a 16 bit. Su una tela vera (un nodo) ogni sprite diverso si calcola una volta e diventa una texture: il calcolo (una griglia di materiali,
## ombre e contorni) a ogni fotogramma costerebbe troppo. Su un pittore di prova (i test) si disegna a rettangoli, per confrontarlo con la PWA.
func _spr(nome: String, x: float, y: float, m: Dictionary, fl: bool = false) -> void:
	var rows: Array = _sp()[nome]
	if not (sc.p.tela is CanvasItem):
		Ombre16.spr_shade(sc.p, x, y, rows, m, fl)
		return
	var chiave: Array = [nome, fl, m]
	var e: Variant = _sprite_cache.get(chiave)
	if e == null:
		var reg: RegistroDisegno = RegistroDisegno.new()
		Ombre16.spr_shade(Pittore.new(reg), 0, 0, rows, m, fl)
		e = _texture_da_registro(reg)
		if _sprite_cache.size() >= 600:
			_sprite_cache.erase(_sprite_cache.keys()[0])
		# La chiave conservata non deve seguire cambiamenti della tavolozza.
		if not m.is_read_only():
			chiave[2] = m.duplicate()
		_sprite_cache[chiave] = e
	if e["tex"] != null:
		(sc.p.tela as CanvasItem).draw_texture(e["tex"], Vector2(Scena.ri(x) + e["ox"], Scena.ri(y) + e["oy"]))


static func _texture_da_registro(reg: RegistroDisegno) -> Dictionary:
	if reg.rett.is_empty():
		return {"tex": null, "ox": 0, "oy": 0}
	var minx: int = 1 << 30
	var miny: int = 1 << 30
	var maxx: int = -(1 << 30)
	var maxy: int = -(1 << 30)
	for r in reg.rett:
		minx = mini(minx, int(r.position.x))
		miny = mini(miny, int(r.position.y))
		maxx = maxi(maxx, int(r.end.x))
		maxy = maxi(maxy, int(r.end.y))
	var im: Image = Image.create_empty(maxx - minx, maxy - miny, false, Image.FORMAT_RGBA8)
	for i in reg.rett.size():
		var r: Rect2 = reg.rett[i]
		im.fill_rect(Rect2i(int(r.position.x) - minx, int(r.position.y) - miny, int(r.size.x), int(r.size.y)), reg.colori[i])
	return {"tex": ImageTexture.create_from_image(im), "ox": minx, "oy": miny}


## PWA: rainCover(x,y,w,h). Telo trasparente sulle telecamere con la pioggia.
func telo_pioggia(x: float, y: float, w: float, h: float) -> void:
	sc.px(x, y, w, h, "rgba(206,228,255,.42)")
	sc.px(x, y, w, 1, "rgba(240,248,255,.7)")


## PWA: umbrellaOver(x,feet,hh,c). Ombrellone sopra lo staff.
func ombrellone(x: float, feet: float, hh: float, c: String) -> void:
	_spr("umb", x, feet - hh + 1, {"o": Pittore.OUT, "u": c, "U": sc.shade(c, 0.35)})


# ---------------------------------------------------------------- lato lontano: telecamere davanti ai cartelloni

## PWA: farCrew(y0). Telecamere della TV: una dal livello 2, due dal 3, tre dal 4; nel grande stadio quella centrale segue l'azione.
func squadra_lontana(y0: int) -> void:
	var lv: int = Stadio.vn_lv(sc.v)
	if lv < 2 or not sc.g.in_match or sc.g.drill != null:
		return
	var wx: int = sc.wx
	var feet: int = y0 - 2
	var xs: Array
	if lv == 2:
		xs = [FIELD_L / 2.0]
	elif lv == 3:
		xs = [FIELD_L / 2.0 - 22.0, FIELD_L / 2.0 + 22.0]
	else:
		xs = [FIELD_L * 0.22, FIELD_L / 2.0, FIELD_L * 0.78]
	if lv >= 5:
		xs[1] = segui_x("f", 0.0, 6.0)   # nel grande stadio la telecamera centrale segue il gioco
	for i in xs.size():
		var x: int = sc.sxw(xs[i])
		if x < -10 or x > sc.vw() + 10:
			continue
		_spr("cam_f", x, feet, mappa_staff(sc.ihash(i, 3), "#2a2f3d"))
		if wx == 1:
			telo_pioggia(x - 4, feet - 9, 10, 5)
			if i != 1 or lv < 4:
				ombrellone(x - 1, feet, 14, "#1f2740")


# ---------------------------------------------------------------- lato vicino: panchine, staff, segnapunti, cameraman

## Un elemento da disegnare in ordine di profondita': {y, f (Callable)}.
static func _ordina(lista: Array) -> void:
	for i in range(1, lista.size()):   # inserimento: stabile come l'ordinamento di JavaScript
		var x: Dictionary = lista[i]
		var j: int = i - 1
		while j >= 0 and int(lista[j]["y"]) > int(x["y"]):
			lista[j + 1] = lista[j]
			j -= 1
		lista[j + 1] = x


## PWA: nearSide(y1). Panchine, staff, segnapunti e cameraman sul lato basso.
func lato_vicino(y1: int) -> void:
	var g: StatoPartita = sc.g
	var lv: int = Stadio.vn_lv(sc.v)
	var wx: int = sc.wx
	var fy: int = y1 + 11
	var mid: float = FIELD_L / 2.0
	var on: bool = g.in_match and g.drill == null
	var panca_s: Array = [mid - 15.0, mid - 5.0]
	var panca_d: Array = [mid + 5.0, mid + 15.0]
	var blu_sx: bool = float(g.dir[0]) > 0.0
	if lv >= 5 and on:   # binario del carrello lungo tutto il lato
		sc.px(0, fy + 1, sc.vw(), 1, "#5d6375")
		sc.px(0, fy + 3, sc.vw(), 1, "#5d6375")
		var x: int = -posmod(sc.cx(), 5)
		while x < sc.vw():
			sc.px(x, fy + 1, 1, 3, "#3b4252")
			x += 5
	var cose: Array = []   # tutto cio' che sta a terra, ordinato per profondita' alla fine
	for par in [[panca_s, 0 if blu_sx else 1], [panca_d, 1 if blu_sx else 0]]:
		_panchina(par[0], int(par[1]), fy, lv, wx, cose)
	if on:
		_tavolo_segnapunti(sc.sxw(mid), fy, lv, blu_sx)
	if on and lv >= 3:
		var hs: Array = [mid - 26.0, mid + 26.0]
		for i in 2:
			var x2: int = sc.sxw(hs[i])
			if x2 > -10 and x2 < sc.vw() + 10:
				cose.append({"y": fy, "f": _f_cameraman.bind(x2, fy, i, wx)})
	if on and lv >= 4:   # steadicam: cammina lungo il lato seguendo il disco (giacca gialla, si vede bene)
		var xs: int = sc.sxw(segui_x("n", -5.0, 5.5))
		cose.append({"y": fy + 1, "f": _f_steadicam.bind(xs, fy, wx)})
	if on and lv >= 5:
		var xd: int = sc.sxw(segui_x("d", -3.0, 6.0))
		cose.append({"y": fy + 3, "f": _f_carrello.bind(xd, fy, wx)})
	_ordina(cose)
	for c in cose:
		(c["f"] as Callable).call()


func _f_cameraman(x: int, fy: int, i: int, wx: int) -> void:
	_spr("cam_b", x, fy, mappa_staff(sc.ihash(i, 9), "#2a2f3d"))
	if wx == 1:
		telo_pioggia(x - 1, fy - 11, 4, 5)


func _f_steadicam(x: int, fy: int, wx: int) -> void:
	_spr("cam_b", x, fy + 1, mappa_staff(77, "#d9a21b"))
	if wx == 1:
		ombrellone(x + 3, fy + 1, 11, "#2a2f3d")


func _f_carrello(x: int, fy: int, wx: int) -> void:
	_spr("dolly", x, fy + 4, mappa_staff(78, "#2a2f3d"))
	if wx == 1:
		telo_pioggia(x - 3, fy - 3, 8, 3)


## PWA: benchArea(r,t,fy,lv,wx,items). La panchina di una squadra: legno o seggiolini coperti, chi siede (esulta alla meta), l'allenatore, il fisioterapista, borse e borracce.
func _panchina(r: Array, t: int, fy: int, lv: int, wx: int, cose: Array) -> void:
	var a: int = sc.sxw(r[0])
	var b: int = sc.sxw(r[1])
	if b < -20 or a > sc.vw() + 20:
		return
	var g: StatoPartita = sc.g
	var un: Dictionary = sc.uni[t]
	var n: int = maxi(3, mini(7, int(float(b - a) / 7.0)))
	var dug: bool = lv >= 3
	var on: bool = g.in_match and g.drill == null
	var seat_y: int = fy - 3
	# panca: legno sui campi piccoli, seggiolini nel colore della squadra nelle panchine coperte
	if dug:
		sc.px(a - 2, seat_y - 1, b - a + 4, 4, Pittore.OUT)
		sc.px(a - 1, seat_y, b - a + 2, 2, sc.shade(un["shirt"], -0.25))
	else:
		sc.px(a - 1, seat_y - 1, b - a + 2, 3, Pittore.OUT)
		sc.px(a, seat_y, b - a, 1, "#a07a4c")
		sc.px(a + 1, seat_y + 1, 1, 3, Pittore.OUT)
		sc.px(b - 2, seat_y + 1, 1, 3, Pittore.OUT)
	for i in n:   # chi siede in panchina, visto da dietro (esulta alla meta della sua squadra)
		var x: int = Scena.ri(a + (b - a) * (i + 0.5) / n)
		var h: int = sc.ihash(t * 13 + i, 41)
		var bob: int = 2 if (g.mode == "banner" and g.banner != null and int(g.banner["team"]) == t and sin(float(g.tick) * 11.0 + i) > 0.2) else 0
		var y: int = seat_y - bob
		var pelle: String = Pubblico.FAN_S[h % 4]
		sc.px(x - 2, y - 9, 5, 9, Pittore.OUT)
		sc.px(x - 1, y - 8, 3, 2, Pubblico.HAIR_C[(h >> 3) % 5])
		sc.px(x - 1, y - 6, 3, 1, pelle)
		sc.px(x - 1, y - 5, 3, 3, Pubblico.COAT_C[h % 6] if (wx == 1 and not dug) else un["shirt"])
		sc.px(x - 1, y - 2, 3, 1, un["shorts"])
		if wx == 2:
			sc.px(x - 1, y - 9, 3, 2, un["shirt"] if i % 2 == 1 else "#f4f4f4")   # cuffie con la neve
		if bob != 0:
			sc.px(x - 2, y - 9, 1, 2, pelle)
			sc.px(x + 2, y - 9, 1, 2, pelle)
	if dug:   # panchina coperta: guscio trasparente con il telaio
		sc.px(a - 3, fy - 15, b - a + 6, 1, "#c9d3df")
		sc.px(a - 3, fy - 14, b - a + 6, 9, "rgba(186,214,236,.26)")
		sc.px(a - 3, fy - 14, 1, 12, "#9aa4b4")
		sc.px(b + 2, fy - 14, 1, 12, "#9aa4b4")
		sc.px(a - 2, fy - 14, b - a + 4, 1, "rgba(255,255,255,.4)")
		if wx == 2:
			sc.px(a - 3, fy - 16, b - a + 6, 1, "#f4f8fc")
	if not on:
		return
	# allenatore in piedi davanti alla panchina, con la cartellina; un aiutante; borse e borracce per terra
	var sinistra: bool = t == (0 if float(g.dir[0]) > 0.0 else 1)
	var cx: int = a - 6 if sinistra else b + 6
	var h0: int = sc.ihash(t, 99)
	var jk: String = sc.shade(un["shirt"], -0.15)
	cose.append({"y": fy + 1, "f": _f_allenatore.bind(cx, fy, h0, jk, sinistra, wx, dug, un["shirt"])})
	if lv >= 2:
		cose.append({"y": fy, "f": _f_fisio.bind(a - 12 if sinistra else b + 12, fy, h0 >> 4, "#c8343a" if lv >= 3 else jk)})   # fisioterapista (rosso) negli impianti piu' grandi
	cose.append({"y": fy + 2, "f": _f_borse.bind(b + 3 if sinistra else a - 4, a + 4 if sinistra else b - 5, fy, un["shirt"])})


func _f_allenatore(cx: int, fy: int, h0: int, jk: String, sinistra: bool, wx: int, dug: bool, maglia: String) -> void:
	_spr("coach_b", cx, fy + 1, mappa_staff(h0, jk), not sinistra)
	if wx == 1 and not dug:
		ombrellone(cx, fy + 1, 9, maglia)


func _f_fisio(x: int, fy: int, h: int, giacca: String) -> void:
	_spr("man_b", x, fy, mappa_staff(h, giacca))


func _f_borse(x_frigo: int, x_borsa: int, fy: int, maglia: String) -> void:
	_spr("cooler", x_frigo, fy + 2, _sp()["crew_p"])
	_spr("bag", x_borsa, fy + 3, {"o": Pittore.OUT, "b": maglia, "B": sc.shade(maglia, 0.3)})


## PWA: digits35(n,x,y,c). Cifre 3x5 a pixel (DIG35); restituisce la larghezza.
func cifre35(n: int, x: float, y: float, c: String) -> int:
	var s: String = str(n)
	var dig: Array = Dati.tabella("grafica")["dig35"]
	for i in s.length():
		var d: String = str(dig[int(s[i])])
		for k in 15:
			if d[k] == "1":
				sc.px(x + i * 4 + k % 3, y + k / 3, 1, 1, c)
	return s.length() * 4 - 1


## PWA: scoreTable(cx,fy,lv,blueLeft). Tavolo del segnapunti a centrocampo: cartellini sui campi piccoli, tabellone a LED negli stadi (il punteggio e' quello vero).
func _tavolo_segnapunti(cx: int, fy: int, lv: int, blu_sx: bool) -> void:
	if cx < -20 or cx > sc.vw() + 20:
		return
	var g: StatoPartita = sc.g
	var sl: int = int(g.score[0 if blu_sx else 1])
	var sr: int = int(g.score[1 if blu_sx else 0])
	sc.px(cx - 11, fy - 6, 22, 4, Pittore.OUT)
	sc.px(cx - 10, fy - 5, 20, 1, "#2b3142" if lv >= 3 else "#f4f4f4")
	sc.px(cx - 10, fy - 4, 20, 1, "#1d212b" if lv >= 3 else "#d9dde6")
	sc.px(cx - 9, fy - 2, 1, 2, Pittore.OUT)
	sc.px(cx + 8, fy - 2, 1, 2, Pittore.OUT)
	if lv >= 4:   # tabellone: fondo nero, cifre arancioni, le due strisce nei colori delle squadre
		sc.px(cx - 12, fy - 15, 24, 10, Pittore.OUT)
		sc.px(cx - 11, fy - 14, 22, 8, "#0d1018")
		sc.px(cx - 11, fy - 14, 2, 8, sc.uni[0 if blu_sx else 1]["shirt"])
		sc.px(cx + 9, fy - 14, 2, 8, sc.uni[1 if blu_sx else 0]["shirt"])
		cifre35(sl, cx - 8 + (2 if sl < 10 else 0), fy - 13, "#ffb02e")
		cifre35(sr, cx + 1 + (2 if sr < 10 else 0), fy - 13, "#ffb02e")
		sc.px(cx, fy - 11, 1, 1, "#ffb02e")
		if sc.wx == 2:
			sc.px(cx - 12, fy - 16, 24, 1, "#f4f8fc")
	else:   # cartellini da sfogliare
		for par in [[cx - 10, sl], [cx + 1, sr]]:
			var x: int = par[0]
			var s: int = par[1]
			sc.px(x, fy - 15, 9, 9, Pittore.OUT)
			sc.px(x + 1, fy - 14, 7, 7, "#f4f4f4")
			sc.px(x + 1, fy - 11, 7, 1, "#c9ced8")
			cifre35(s, x + (3 if s < 10 else 1), fy - 13, "#1a1c2c")


# ---------------------------------------------------------------- dietro le mete (24b-fondi-campo.js)

## PWA: endX(side,d). La x del mondo a d metri oltre la linea di fondo (side 0 a sinistra, 1 a destra).
static func fondo_x(side: int, d: float) -> float:
	return FIELD_L + d if side == 1 else -d


## PWA: endBand(side,d0,d1). [x, larghezza] in pixel della fascia tra d0 e d1 metri oltre la linea di fondo.
func fascia(side: int, d0: float, d1: float) -> Array:
	var a: int = sc.sxw(fondo_x(side, d0))
	var b: int = sc.sxw(fondo_x(side, d1))
	return [mini(a, b), absi(b - a)]


## PWA: endRows(). Le righe dalla tribuna al lato vicino.
func righe_fondo() -> Array:
	return [maxi(sc.bar(), sc.syw(-1.5)), mini(sc.vh(), sc.syw(FIELD_W + 1.2))]


## PWA: nz(t,seed). Rumore morbido: altezze dei cumuli e dei bordi che cambiano piano lungo il lato.
func rumore(t: float, seed: int) -> float:
	var i: int = int(floor(t))
	var f: float = t - i
	var a: float = (Pittore.ihash(i, seed) % 1000) / 1000.0
	var b: float = (Pittore.ihash(i + 1, seed) % 1000) / 1000.0
	var s: float = f * f * (3.0 - 2.0 * f)
	return a + (b - a) * s


## PWA: endGround(side,V,lv,wx). Terreno dietro una meta: erba, terra, sentiero e quello che chiude il fondo (rete, siepe, ringhiera).
func terreno_fondo(side: int, lv: int, wx: int) -> void:
	var fk: int = Stadio.field_kind(sc.g, sc.v)
	var xw: Array = fascia(side, 0.25, END_D)
	var X: int = xw[0]
	var W: int = xw[1]
	var rr: Array = righe_fondo()
	var y0: int = rr[0]
	var y1: int = rr[1]
	if X + W < 0 or X > sc.vw() or y1 <= y0:
		return
	if wx != 2:
		campo.p = sc.p
		campo.pal = sc.pal
		campo.uni = sc.uni
		sc.p.trama_o = Vector2i(-sc.cx(), sc.oyi())
		sc.p.pat_fill(campo.tuft_pattern(0 if fk == 0 else lv, 0.75 if fk == 0 else (0.3 if fk == 1 else 0.0)), X, y0, W, y1 - y0, 24)   # ciuffi d'erba (e terra che si vede, sui campi poveri)
		if fk == 0:
			_terra_fondo(side)
		elif fk == 2:
			var ab: Array = fascia(side, 0.25, 3.5)   # stadio: fascia di prato piu' scura dove stanno i fotografi
			sc.px(ab[0], y0, ab[1], y1 - y0, "rgba(16,40,28,.12)")
	if fk == 0:
		_sentiero(side, wx)
		_rete(side, 4.7, wx)
	elif lv == 2:
		_siepe(side, 4.4, wx)
	elif lv == 3:
		_ringhiera(side, 4.5, wx)


## PWA: endDirt(side). Chiazze di terra nell'erba rada: ovali sfrangiati, sempre negli stessi posti.
func _terra_fondo(side: int) -> void:
	for i in 7:
		var h: int = sc.ihash(i, side * 17 + 5)
		var d: float = 0.9 + (h % 100) / 100.0 * 2.2
		var wy: float = ((h >> 8) % 1000) / 1000.0 * (FIELD_W + 2.0) - 1.0
		var r: float = 0.5 + ((h >> 18) % 100) / 100.0 * 0.9
		var x: int = sc.sxw(fondo_x(side, d))
		var y: int = sc.syw(wy)
		var rx: int = maxi(2, Scena.ri(r * sc.s()))
		var ry: int = maxi(1, Scena.ri(r * sc.s() * 0.55))
		if x < -rx or x > sc.vw() + rx:
			continue
		sc.pell(x, y, rx, ry, "#9b8358")
		sc.pell(x - 1, y - 1, maxi(1, rx - 2), maxi(1, ry - 1), "#a8915f")
		for k in 4:
			var q: int = sc.ihash(i * 7 + k, side + 91)   # sassolini
			sc.px(x - rx + (q % (2 * rx + 1)), y - ry + ((q >> 8) % (2 * ry + 1)), 1, 1, "#7c6a47" if k % 2 == 1 else "#c2ad7e")


## PWA: endPath(side,wx). Sentiero di terra battuta lungo il fondo, con i bordi irregolari.
func _sentiero(side: int, wx: int) -> void:
	var rr: Array = righe_fondo()
	var y0: int = rr[0]
	var y1: int = rr[1]
	var c: Color = Pittore.colore("#d9e2ec" if wx == 2 else ("#7e6b4a" if wx == 1 else "#a38c60"))
	var c2: String = "#c9d4e0" if wx == 2 else ("#6d5c3f" if wx == 1 else "#8f7a52")
	var p: Pittore = sc.p
	var oyi: int = sc.oyi()
	var s: float = sc.s()
	var y: int = y0
	while y < y1:
		var w: float = (y - oyi) / s
		var j: float = rumore(w * 0.7, side * 13 + 2) * 0.5
		var k: float = rumore(w * 0.9, side * 13 + 7) * 0.4
		var a: int = sc.sxw(fondo_x(side, 3.2 + j))
		var b: int = sc.sxw(fondo_x(side, 4.05 + k))
		var L: int = mini(a, b)
		var R: int = maxi(a, b)
		if R - L > 0:
			p.rett(L, y, R - L, 2, c)
		if Pittore.ihash(y, side + 3) % 5 == 0:
			p.px(L + 1 + (Pittore.ihash(y, side) % maxi(1, R - L - 2)), y, 1, 1, c2)
		y += 2


## PWA: endFence(side,d,wx). Rete metallica verde: maglie a rombi, pali ogni 2,5 m con il tappo, corrimano in alto.
func _rete(side: int, d: float, wx: int) -> void:
	var rr: Array = righe_fondo()
	var y0: int = rr[0]
	var y1: int = rr[1]
	var x: int = sc.sxw(fondo_x(side, d))
	if x < -4 or x > sc.vw() + 4:
		return
	var mesh: Color = Pittore.colore("rgba(230,238,246,.75)" if wx == 2 else "rgba(176,196,180,.55)")
	var p: Pittore = sc.p
	for y in range(y0, y1):
		p.rett(x + (0 if ((y >> 1) & 1) == 1 else 2), y, 1, 1, mesh)
		if (y & 3) == 0:
			p.rett(x + 1, y, 1, 1, mesh)
	sc.px(x + 3, y0, 1, y1 - y0, "rgba(20,40,30,.25)")   # ombra della rete sull'erba
	var wy: float = -1.5
	while wy <= FIELD_W + 1.2:
		var yy: int = sc.syw(wy)
		if not (yy < y0 - 4 or yy > y1):
			sc.px(x - 1, yy - 3, 4, 6, Pittore.OUT)
			sc.px(x, yy - 2, 2, 4, "#4f7a5a")
			sc.px(x, yy - 2, 1, 4, "#6f9a78")   # pali verdi
		wy += 2.5
	sc.px(x + 1, y0, 1, y1 - y0, "rgba(90,120,100,.55)")


## PWA: endHedge(side,d,wx). Siepe: cespugli scuri con le foglie chiare, il bordo verso il campo a festoni.
func _siepe(side: int, d: float, wx: int) -> void:
	var rr: Array = righe_fondo()
	var y0: int = rr[0]
	var y1: int = rr[1]
	var sg: int = 1 if side == 1 else -1
	var y: int = y0
	while y < y1:
		var w: float = (y - sc.oyi()) / sc.s()
		var e: float = rumore(w * 1.3, side * 5 + 11) * 0.45
		var a: int = sc.sxw(fondo_x(side, d + e))
		var b: int = sc.sxw(fondo_x(side, d + 1.3))
		var L: int = mini(a, b)
		var R: int = maxi(a, b)
		if R < 0 or L > sc.vw():
			y += 2
			continue
		sc.px(L, y, R - L, 2, "#2f5a3c" if wx == 2 else "#2d5a33")
		var lit: int = L if sg > 0 else R - 2
		sc.px(lit, y, 2, 2, "#e9f0f7" if wx == 2 else "#3f7a45")   # il lato verso il campo prende luce (o neve)
		for k in 2:
			var q: int = sc.ihash(y * 3 + k, side + 57)
			var xx: int = L + 2 + (q % maxi(1, R - L - 3))
			sc.px(xx, y + (k & 1), 1, 1, "#f4f8fc" if wx == 2 else ("#4f8a52" if (q & 8) != 0 else "#22472a"))
		y += 2


## PWA: endRail(side,d,wx). Ringhiera del campo comunale: due tubi azzurri sui paletti.
func _ringhiera(side: int, d: float, wx: int) -> void:
	var rr: Array = righe_fondo()
	var y0: int = rr[0]
	var y1: int = rr[1]
	var x: int = sc.sxw(fondo_x(side, d))
	if x < -4 or x > sc.vw() + 4:
		return
	sc.px(x - 1, y0, 4, y1 - y0, Pittore.OUT)
	sc.px(x, y0, 2, y1 - y0, "#8fb3cc")
	sc.px(x, y0, 1, y1 - y0, "#c6dcea")
	var wy: float = -1.5
	while wy <= FIELD_W + 1.2:
		var y: int = sc.syw(wy)
		if not (y < y0 or y > y1):
			sc.px(x - 1, y - 1, 4, 3, Pittore.OUT)
			sc.px(x, y, 2, 1, "#6d8ea6")
		wy += 2.0
	if wx == 2:
		sc.px(x, y0, 1, y1 - y0, "#f4f8fc")


## PWA: endObj(x,y,sp,m,fl). Un oggetto per terra, di lato, con la sua ombra.
func oggetto_fondo(x: float, y: float, nome: String, m: Dictionary, fl: bool) -> void:
	if x < -12 or x > sc.vw() + 12:
		return
	var sp: Array = _sp()[nome]
	sc.pell(x, y + 1, maxi(2, str(sp[0]).length() >> 1), 1, "rgba(10,30,10,.22)")
	var mm: Dictionary = (_sp()["end_c"] as Dictionary).duplicate()
	mm.merge(m, true)
	_spr(nome, x, y, mm, fl)   # su una tela vera lo sprite colorato e' una texture (calcolata una volta); sui pittori di prova si disegna a rettangoli


## PWA: gazebo3q(x,y,c,wx). Gazebo pieghevole della squadra, di tre quarti: quattro gambe, tetto a piramide nel colore della squadra, balza bianca a festoni.
func gazebo(x: float, y: float, c: String, wx: int) -> void:
	var w: int = maxi(16, Scena.ri(3.0 * sc.s()))
	var hl: int = 12
	var hr: int = 6
	var dk: int = 5
	if x + w < -4 or x - w > sc.vw() + 4:
		return   # y = piedi delle gambe davanti
	var X: int = Scena.ri(x - w / 2.0)
	var r: Array = Ombre16.ramp16(c, 0)
	var top: String = "#f4f8fc" if wx == 2 else r[0]
	sc.pell(Scena.ri(x), y - 1, Scena.ri(w / 2.0) + 2, 3, "rgba(10,30,10,.25)")   # ombra del tetto
	for lx in [X + 2, X + w - 3]:
		sc.px(lx, y - dk - hl, 1, hl, "#5d6375")   # gambe dietro
	for lx in [X, X + w - 1]:
		sc.px(lx - 1, y - hl - 1, 3, hl + 2, Pittore.OUT)
		sc.px(lx, y - hl, 1, hl, "#9aa4b4")   # gambe davanti
	var yb: int = y - hl - 1   # fondo della balza
	for k in hr + dk:   # tetto: dalla punta (in alto) alla gronda
		var t: float = float(k) / (hr + dk - 1)
		var ww: int = maxi(2, Scena.ri(4.0 + (w + 2) * t))
		var xx: int = Scena.ri(x - ww / 2.0)
		var yy: int = yb - 3 - (hr + dk) + k
		sc.px(xx - 1, yy, ww + 2, 1, Pittore.OUT)
		sc.px(xx, yy, Scena.ri(ww / 2.0), 1, top if k == 0 else r[0])
		sc.px(xx + Scena.ri(ww / 2.0), yy, ww - Scena.ri(ww / 2.0), 1, r[1])
		if k > 1:
			sc.px(Scena.ri(x) - 1, yy, 1, 1, r[2])   # costola centrale
	sc.px(X - 2, yb - 3, w + 4, 4, Pittore.OUT)
	sc.px(X - 1, yb - 2, w + 2, 2, "#f4f4f4")   # balza
	var xf: int = X - 1
	while xf < X + w + 1:
		sc.px(xf, yb, 2, 1, "#f4f4f4")   # festoni
		xf += 3
	sc.px(X - 1, yb - 2, w + 2, 1, sc.shade(c, 0.1))


## PWA: drawEnds(). Dietro le mete: il terreno e quello che c'e' per terra (campetti: la roba lasciata li'; club: il gazebo; stadi: i fotografi in ginocchio).
func fondi() -> void:
	var g: StatoPartita = sc.g
	var lv: int = Stadio.vn_lv(sc.v)
	var wx: int = sc.wx
	var on: bool = g.in_match and g.drill == null
	var lista: Array = []
	for side in [0, 1]:
		var ex: float = FIELD_L if side == 1 else 0.0
		var sg: int = 1 if side == 1 else -1
		var xs: int = sc.sxw(ex + sg * 3)
		if (xs > sc.vw() + 30) if side == 1 else (xs < -30):
			continue
		if (sc.x_lo > FIELD_L + END_D + 1.0) if side == 1 else (sc.x_hi < -END_D - 1.0):
			continue   # lo strato disegna un tratto largo di campo: il lato fuori dal tratto non si vede
		terreno_fondo(side, lv, wx)   # erba, terra, sentiero e rete, siepe, ringhiera o cartelloni secondo l'impianto
		if wx == 2:
			neve_verticale(ex + sg * 3.4, ex + sg * 5.5, side)
		if not on:
			continue
		var t: int = (0 if float(g.dir[0]) > 0.0 else 1) if side == 1 else (1 if float(g.dir[0]) > 0.0 else 0)
		var un: Dictionary = sc.uni[t]
		var sx: Callable = func(d: float) -> int: return sc.sxw(fondo_x(side, d))
		var sinistra: bool = side == 0
		var team: Dictionary = {"b": sc.shade(un["shirt"], -0.1), "B": sc.shade(un["shirt"], 0.25), "C": un["shirt"], "J": un["shirt"], "j": sc.shade(un["shirt"], -0.25)}
		if lv <= 1:   # campetto: la roba lasciata per terra
			for o in [[1.6, 4.2, "pack", team], [2.2, 5.6, "pack", {"b": "#2b3142", "B": "#4a5163"}], [1.4, 8.3, "hoodie", {"J": "#6b4aa8", "j": "#4d3480"}], [1.9, 12.5, "bottle", {"b": un["shirt"]}], [2.4, 13.1, "bottle", {"b": "#3fd183"}], [1.5, FIELD_W - 7.0, "discs", {}], [2.3, FIELD_W - 4.5, "hoodie", team]]:
				lista.append({"y": sc.syw(o[1]), "f": _f_oggetto.bind(sx.call(o[0]), sc.syw(o[1]), o[2], o[3], sinistra)})
			for wy in [0.4, FIELD_W - 0.4]:
				lista.append({"y": sc.syw(wy), "f": _f_cono.bind(sx.call(0.9), sc.syw(wy))})   # coni agli angoli della meta
		elif lv == 2:   # campo del club: il gazebo della squadra con il frigo e i borsoni
			lista.append({"y": sc.syw(9.5), "f": _f_gazebo.bind(sx.call(2.6), sc.syw(9.5), un["shirt"], wx)})
			lista.append({"y": sc.syw(9.7), "f": _f_oggetto.bind(sx.call(2.1), sc.syw(9.7), "cooler2", {"C": un["shirt"]}, false)})
			for o in [[1.7, 4.0, "duffel", team], [2.6, 5.3, "duffel", {"b": "#2b3142", "B": "#4a5163"}], [1.8, 14.5, "bottle", {"b": un["shirt"]}], [2.2, 15.0, "bottle", {"b": un["shirt"]}], [1.6, FIELD_W - 6.0, "discs", {}]]:
				lista.append({"y": sc.syw(o[1]), "f": _f_oggetto.bind(sx.call(o[0]), sc.syw(o[1]), o[2], o[3], sinistra)})
			for wy in [0.4, FIELD_W - 0.4]:
				lista.append({"y": sc.syw(wy), "f": _f_cono.bind(sx.call(0.9), sc.syw(wy))})
		else:   # stadi: fotografi in ginocchio lungo la linea di fondo
			var ys: Array = [5, 10, 15, 22, 27, 32] if lv >= 4 else [7, 13, 24, 30]
			for i in ys.size():
				var y: float = ys[i] + ((sc.ihash(i, side) % 10) - 5) * 0.08
				var x: int = sc.sxw(ex + sg * (1.7 + (i % 2) * 0.5))
				var h: int = sc.ihash(i + side * 20, 5)
				lista.append({"y": sc.syw(y), "f": _f_fotografo.bind(x, sc.syw(y), h, "#2a2f3d" if i % 3 != 0 else "#5a6275", side == 1, wx)})
			if lv >= 4:
				lista.append({"y": sc.syw(MID + 1.0), "f": _f_telecamera_fondo.bind(sc.sxw(ex + sg * 3.6), sc.syw(MID + 1.0), side, wx)})
	_ordina(lista)
	for it in lista:
		(it["f"] as Callable).call()


func _f_oggetto(x: int, y: int, nome: String, m: Dictionary, fl: bool) -> void:
	oggetto_fondo(x, y, nome, m, fl)


func _f_cono(x: int, y: int) -> void:
	campo.p = sc.p
	campo.cone(x, y)


func _f_gazebo(x: int, y: int, c: String, wx: int) -> void:
	gazebo(x, y, c, wx)


func _f_fotografo(x: int, y: int, h: int, giacca: String, fl: bool, wx: int) -> void:
	_spr("photo", x, y, mappa_staff(h, giacca), fl)
	if wx == 1:
		telo_pioggia(x - 3, y - 6, 7, 3)


func _f_telecamera_fondo(x: int, y: int, side: int, wx: int) -> void:
	_spr("cam_f", x, y, mappa_staff(side + 40, "#2a2f3d"))
	if wx == 1:
		telo_pioggia(x - 4, y - 8, 9, 5)


# ---------------------------------------------------------------- neve: cumuli spalati ai bordi

## PWA: snowBankH(yBase,hMin,hMax,seed).
func neve_orizzontale(y_base: float, h_min: float, h_max: float, seed: int) -> void:
	sc.px(0, y_base - 2, sc.vw(), 2, "#bccbdd")
	sc.px(0, y_base, sc.vw(), 1, "rgba(64,84,120,.35)")   # la base in ombra e' uguale dappertutto: due rettangoli soli
	var x: int = 0
	while x < sc.vw():
		var w: float = (x + sc.cx()) / sc.s()
		var h: int = Scena.ri(h_min + (h_max - h_min) * (0.6 * rumore(w * 0.45, seed) + 0.4 * rumore(w * 1.3, seed + 5)))
		var t: float = y_base - h
		sc.px(x, t - 1, 2, 1, "rgba(64,84,120,.72)")
		sc.px(x, t, 2, h - 2, "#eef3f9")
		x += 2


## PWA: snowBankV(xa,xb,side).
func neve_verticale(xa: float, xb: float, side: int) -> void:
	var y0: int = sc.syw(-2.0)
	var y1: int = sc.syw(FIELD_W + 2.0)
	var y: int = maxi(sc.bar(), y0)
	while y < mini(sc.vh(), y1):
		var w: float = (y - sc.oyi()) / sc.s()
		var k: float = 0.55 * rumore(w * 0.5, side * 7 + 3) + 0.45 * rumore(w * 1.4, side * 7 + 9)
		var a: int = sc.sxw(xa + (xb - xa) * (1.0 - k) * 0.6 if side == 1 else xa)
		var b: int = sc.sxw(xb if side == 1 else xa + (xb - xa) * (1.0 - k * 0.6))
		var L: int = mini(a, b)
		var R: int = maxi(a, b)
		sc.px(L, y, R - L, 2, "#e9f0f7")
		sc.px(L if side == 1 else R - 1, y, 1, 2, "#ffffff")
		sc.px(L - 1 if side == 1 else R, y, 1, 2, "rgba(80,100,132,.5)")
		y += 2


# ---------------------------------------------------------------- partite importanti

## PWA: drawStreamer(top). Striscione dietro la tribuna con il tifo della squadra di casa (o il nome della manifestazione).
func striscione(top: int) -> void:
	var v: Dictionary = sc.v
	var hs: int = sc.side()
	var txt: String = str(v["ev"]) if Js.vero(v.get("ev")) else ("FORZA " + (IdentitaClub.sigla(v["home"]) if Js.vero(v.get("home")) else ""))
	var a: int = sc.sxw(FIELD_L / 2.0 - 14.0)
	var b: int = sc.sxw(FIELD_L / 2.0 + 14.0)
	if b < 0 or a > sc.vw():
		return
	var c: String = "#1d2b53" if Js.vero(v.get("ev")) else str(sc.uni[hs]["shirt"])
	var ink: String = str(sc.pal["gold"]) if Js.vero(v.get("ev")) else "#ffffff"
	sc.px(a - 1, top, b - a + 2, 9, Pittore.OUT)
	sc.px(a, top + 1, b - a, 7, c)
	sc.px(a, top + 1, b - a, 1, "rgba(255,255,255,.25)")
	if b - a > Pittore.ptw(txt, "t") + 4:
		sc.p.ptext(txt, (a + b) / 2.0, top + 1, {"f": "t", "c": ink, "o": false})


## PWA: drawConfetti(top). Coriandoli sopra la tribuna quando si segna in una partita importante (posizioni dal tempo: niente stato da tenere).
func coriandoli(top: int) -> void:
	var cs: Array = ["#ffd23f", "#f4f4f4", "#ff6b70", "#4fe58f", "#7fd8ff", sc.uni[0]["shirt"], sc.uni[1]["shirt"]]
	for i in 46:
		var h: int = Js.hash_str("cor" + str(i))
		var sp: int = 10 + (h % 9)
		var x: float = ((h >> 4) % (sc.vw() + 40)) - 20 + sin(sc.tick * 3.0 + i) * 4.0
		var y: float = top - 4 + fmod(sc.tick * sp * 6.0 + (h >> 9) % 60, 48.0)
		sc.px(x, y, 2, 1 + ((h >> 6) & 1), cs[(h >> 2) % cs.size()])
