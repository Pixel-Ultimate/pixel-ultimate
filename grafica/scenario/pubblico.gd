class_name Pubblico
extends RefCounted
## I tifosi: come sono vestiti, a che squadra tengono, le file sedute e in piedi, le bandiere. PWA: fanTeam, crowdRow, fanFigure, flagPx (20-ui/23-tribune.js),
## FAN_C e FAN_S (02-pixel-art.js). Nello Stadio d'Oro (V.vip) i seggiolini sono viola e oro e alle mete si accendono le torce dei telefoni.

const FAN_C: Array = ["#2f7bff", "#ff4b4b", "#ffd23f", "#f4f4f4", "#3fd183", "#b36bff", "#ff9a3a", "#273043"]
const FAN_S: Array = ["#f0c9a4", "#d9a47a", "#a56e45", "#f6d7ba"]
const COAT_C: Array = ["#f2c230", "#1f3a6b", "#c8343a", "#2f7d4b", "#e86a2a", "#6b4aa8"]   # impermeabili e giacconi
const UMB_C: Array = ["#d93b3b", "#2f6fd6", "#f2c230", "#2fa84f", "#f4f4f4", "#1f2740", "#e86a2a", "#b34fd1"]
const HAIR_C: Array = ["#2b1b12", "#7a4a21", "#101010", "#c9964a", "#8a2f1c"]

var sc: Scena
## Se non e' null le file di crowd_row non si disegnano ma si raccolgono qui, [{yb, row, o}], per il pubblico alla GPU (PubblicoGpu).
var raccolta: Variant = null
## Per le prove di parita': i tifosi si disegnano direttamente (rettangolo per rettangolo, come nella PWA) invece che con le texture.
var diretto: bool = false


func _init(scena: Scena) -> void:
	sc = scena


## PWA: fanTeam(V,wx,h). A che squadra tiene il tifoso al posto wx: gli ospiti (quota V.my) in un angolo in fondo a destra; in campo neutro le due tifoserie si dividono la tribuna.
func fan_team(wxm: float, h: int) -> int:
	return squadra_posto(wxm, h, sc.side(), confine_tifoserie())


func confine_tifoserie() -> float:
	var v: Dictionary = sc.v
	var quota: float = float(v.get("my", 0.12))
	return -10.0 + (Campo.FIELD_L + 20.0) * quota if v.get("v") == "N" else Campo.FIELD_L + 10.0 - clampf(quota * 1.6, 0.06, 0.6) * (Campo.FIELD_L + 20.0)


static func squadra_posto(wxm: float, h: int, casa: int, confine: float) -> int:
	if ((h >> 11) % 10) < 3:
		return -1   # non tutti vestono i colori
	return casa if wxm < confine else 1 - casa


const BLOCCO: int = 64   # tifosi per blocco di fila memorizzato
var _righe: Dictionary = {}   # per ogni blocco di una fila: cio' che non dipende dal tempo ne' dallo zoom (chi siede dove, che squadra, che texture)


## Un blocco di BLOCCO tifosi di una fila: posizione, hash, squadra, posto vuoto e chiavi delle texture. Il tratto visibile, i corridoi e lo zoom si controllano al disegno.
func _prepara_blocco(row: int, blocco: int, o: Dictionary, fill: float) -> Dictionary:
	var step: float = 1.55
	var w: PackedFloat64Array = PackedFloat64Array()
	var hh: PackedInt64Array = PackedInt64Array()
	var tt: PackedInt64Array = PackedInt64Array()
	var kk: PackedInt64Array = PackedInt64Array()
	var kb: PackedInt64Array = PackedInt64Array()
	var vuoto: PackedByteArray = PackedByteArray()
	var dark: float = float(o.get("dark", 0.0))
	for k in range(blocco * BLOCCO, (blocco + 1) * BLOCCO):
		var h: int = sc.ihash(k, row * 131 + 7)
		var wxm: float = k * step + (step / 2.0 if (row & 1) == 1 else 0.0) + ((h >> 3) % 5) * 0.1
		var t: int = fan_team(wxm, h)
		w.append(wxm)
		hh.append(h)
		tt.append(t)
		vuoto.append(1 if (h % 1000) / 1000.0 >= fill else 0)
		kk.append(chiave_fan(h, t, false, o.get("back", false), row >= 2, false, dark))
		kb.append(chiave_fan(h, t, false, o.get("back", false), row >= 2, true, dark))
	return {"w": w, "h": hh, "t": tt, "k": kk, "kb": kb, "vuoto": vuoto}


## PWA: crowdRow(yb,row,V,o). Fila di tifosi seduti con i piedi a yb. o: {a, b (tratto di tribuna in metri), seat (seggiolini colorati se il posto e' vuoto), mosaic, dark, aisle, back}.
func crowd_row(yb: int, row: int, o: Dictionary = {}) -> void:
	if raccolta != null:   # pubblico alla GPU: la fila non si disegna qui, si registra per la MultiMesh (PubblicoGpu)
		raccolta.append({"yb": yb, "row": row, "o": o})
		return
	if yb - 14 > sc.vh() or yb < sc.bar() - 1:
		return   # fila fuori dallo schermo
	controlla_aspetto()
	var step: float = 1.55
	var lo: float = o["a"] if o.has("a") else sc.x_lo - 2.0
	var hi: float = o["b"] if o.has("b") else sc.x_hi + 2.0
	var k0: int = int(floor(lo / step))
	var k1: int = int(ceil(hi / step))
	var bt: int = sc.banner_team()
	var hs: int = sc.side()
	var v: Dictionary = sc.v
	var fill: float = float(v["fill"]) * (1.0 - 0.05 * minf(row, 6))
	var lv: int = sc.lv
	var vip: bool = StadioOro.attivo(v)
	var seat_c: String = ("#4a2f95" if vip else sc.shade(sc.uni[hs]["shirt"], -0.3)) if o.get("seat", false) else ""
	var seat_w: String = "#e5b53a" if vip else sc.shade("#e9edf3", -0.15)
	var torce: bool = vip and StadioOro.festa(sc.g)
	var tk: float = sc.tick
	var wave: float = -999.0
	if lv >= 3 and sc.g.mode == "ready" and v.get("big") != true:
		wave = fmod(tk * 15.0, Campo.FIELD_L + 70.0) - 35.0   # la ola tra un punto e l'altro
	if PubblicoGpu.fermi:   # confronto pixel con la GPU: tutti fermi
		bt = -9
		wave = -999.0
	var dark: float = float(o.get("dark", 0.0))
	var tela: CanvasItem = sc.p.tela
	var vw: int = sc.vw()
	var seat: bool = o.get("seat", false)
	var mosaic: bool = o.get("mosaic", false)
	var aisle: bool = o.get("aisle", false)
	var aw: float = sc.aisle_hw() + 3 if aisle else 0.0
	var sc_s: float = sc.s()
	var back: bool = o.get("back", false)
	for blocco in range(floori(float(k0) / BLOCCO), floori(float(k1) / BLOCCO) + 1):
		var ck: String = "%d|%d|%d|%s|%s|%d" % [row, blocco, lv, fill, back, int(dark * 100.0)]
		var rd: Variant = _righe.get(ck)
		if rd == null:
			rd = _prepara_blocco(row, blocco, o, fill)
			if _righe.size() > 600:
				_righe.clear()
			_righe[ck] = rd
		var w: PackedFloat64Array = rd["w"]
		var hh: PackedInt64Array = rd["h"]
		var tt: PackedInt64Array = rd["t"]
		var kk: PackedInt64Array = rd["k"]
		var kb: PackedInt64Array = rd["kb"]
		var vuoto: PackedByteArray = rd["vuoto"]
		for i in w.size():
			var wxm: float = w[i]
			if wxm < lo or wxm > hi:
				continue
			var x: int = sc.sxw(wxm)
			if x < -6 or x > vw + 6:
				continue
			if aisle and sc.aisle_near(wxm) * sc_s < aw:
				continue   # nei corridoi non si siede nessuno
			var h: int = hh[i]
			if vuoto[i] == 1:   # posto vuoto: il seggiolino (a mosaico nel grande stadio)
				if seat:
					var k: int = blocco * BLOCCO + i
					var c: String = seat_w if (mosaic and ((k >> 2) + row) % 3 == 0) else seat_c
					sc.px(x - 2, yb - 3, 5, 3, Pittore.OUT)
					sc.px(x - 1, yb - 2, 3, 2, sc.shade(c, dark) if dark != 0.0 else c)
				continue
			var t: int = tt[i]
			var up: bool = absf(wxm - wave) < 1.6
			var hop: int = 0
			if bt != -9:
				hop = 2 if ((t == bt or (t < 0 and h % 4 == 0)) and sin(tk * 11.0 + h) > 0.2) else 0
			elif up:
				hop = 2
			elif sin(tk * 1.3 + h) > 0.96 and not PubblicoGpu.fermi:
				hop = 1
			var braccia: bool = (bt != -9 and hop != 0 and t == bt) or up
			fan_figure_k(tela, x, yb - hop, h, t, false, kb[i] if braccia else kk[i], {"far": row >= 2, "back": back, "dark": dark, "arms": braccia})
			if torce and sc.ihash(h, int(floor(float(sc.g.tick) * 5.0))) % 23 == 0:   # le torce dei telefoni
				sc.px(x - 1, yb - hop - 9, 2, 3, "#ffffff")
				sc.px(x - 2, yb - hop - 8, 4, 1, StadioOro.neon(h))
			if lv >= 4 and bt != -9 and sc.ihash(h, int(floor(tk * 9.0))) % 97 == 0:
				sc.px(x - 1, yb - hop - 7, 3, 2, "#ffffff")   # flash delle macchine fotografiche alla meta


var _cache: Dictionary = {}   # tifosi gia' disegnati: chiave -> {tex, ox, oy}
var _look_cache: String = ""


## La chiave intera della texture di un tifoso: solo cio' che cambia i pixel (non x ne' y).
func chiave_fan(h: int, t: int, stand: bool, back: bool, far: bool, arms: bool, dk: float) -> int:
	# Condividi le celle che _corpo disegna identiche. Per esempio al sereno
	# né il colore dell'ombrello né quello del berretto cambiano il tifoso.
	var ombrello := sc.wx == 1 and (h >> 6) % 100 < 46
	var cappuccio := sc.wx == 1 and not ombrello
	var berretto := sc.wx == 2 and (h >> 7) % 100 < 64
	var k: int = (h % 4) | ((t + 1) << 21) | (int(stand) << 23) | (int(back) << 24) | (int(far) << 25) | (int(arms) << 26) | (int(dk * 100.0) << 27) | (sc.wx << 34)
	if cappuccio:
		return k | (((h >> 9) % 6) << 14)
	if t < 0:
		k |= ((h >> 2) % 8) << 2
	k |= ((h >> 5) % 5) << 8
	if ombrello:
		k |= (1 << 11) | (((h >> 10) % 8) << 17)
	if berretto:
		k |= 1 << 12
		k |= (1 << 20) if t >= 0 and h % 3 != 0 else (((h >> 3) % 8) << 5)
	if sc.wx == 2 and t >= 0 and (h >> 8) % 100 < 55:
		k |= 1 << 13
	return k


## PWA: fanFigure(x,y,h,V,t,stand,o). Un tifoso: seduto (5x9) o in piedi (5x12, con le gambe). Il tempo decide come e' vestito.
## Ogni tifoso diverso si disegna una volta in una piccola texture (migliaia di rettangoli a ogni ridisegno costavano troppo sul telefono); la bandiera,
## che sventola, resta disegnata a parte.
func fan_figure(x: int, y: int, h: int, t: int, stand: bool, o: Dictionary = {}) -> void:
	controlla_aspetto()
	if diretto or not (sc.p.tela is CanvasItem):   # su un registro di rettangoli (la trama della tribuna vicina) o nelle prove di parita': il tifoso come nella PWA, rettangolo per rettangolo, senza la texture
		_corpo(x, y, h, t, stand, o)
		_bandiera(x, y, h, t, stand)
		return
	var dk: float = float(o.get("dark", 0.0))
	fan_figure_k(sc.p.tela, x, y, h, t, stand, chiave_fan(h, t, stand, o.get("back", false), o.get("far", false), o.get("arms", false), dk), o)


## Divise o tempo cambiati: i tifosi gia' disegnati non valgono piu'.
func controlla_aspetto() -> void:
	var ck: String = "%s|%s|%s|%d" % [sc.uni[0]["shirt"], sc.uni[1]["shirt"], sc.wx, sc.lv]
	if ck != _look_cache:
		_look_cache = ck
		_cache.clear()
		_righe.clear()


func fan_figure_k(tela: CanvasItem, x: int, y: int, h: int, t: int, stand: bool, kk: int, o: Dictionary) -> void:
	var e: Variant = _cache.get(kk)
	if e == null:
		e = _crea(h, t, stand, o)
		_cache[kk] = e
		if _cache.size() > 4000:
			_cache.clear()
	if e["tex"] != null:
		tela.draw_texture(e["tex"], Vector2(x + e["ox"], y + e["oy"]))
	_bandiera(x, y, h, t, stand)


## La bandiera che sventola sopra il tifoso: del club o del paese (solo negli stadi grandi).
func _bandiera(x: int, y: int, h: int, t: int, stand: bool) -> void:
	if sc.v.get("big") == true and t >= 0 and h % 9 == 0 and not _ombrello(h):
		var top: int = y - 11 if stand else y - 8
		var w: int = 1 if (sin(sc.tick * 5.0 + h) > 0.0 and not PubblicoGpu.fermi) else 0
		sc.px(x + 2, top - 7, 1, 8, Pittore.OUT)
		if h % 2 == 1 and t == sc.side():
			flag_px(x + 3, top - 7 + w, sc.land)
		else:
			sc.px(x + 3, top - 7 + w, 4, 3, sc.uni[t]["shirt"])
			sc.px(x + 3, top - 6 + w, 4, 1, "#f4f4f4")


func _ombrello(h: int) -> bool:
	return sc.wx == 1 and (h >> 6) % 100 < 46


## Il corpo del tifoso in (0, 0) su un registro di rettangoli (per l'atlante dei tifosi alla GPU).
func disegna_registro(h: int, t: int, stand: bool, o: Dictionary, con_bandiera: bool = false) -> RegistroDisegno:
	var reg: RegistroDisegno = RegistroDisegno.new()
	var vero: Pittore = sc.p
	sc.p = Pittore.new(reg)
	_corpo(0, 0, h, t, stand, o)
	if con_bandiera:
		_bandiera(0, 0, h, t, stand)
	sc.p = vero
	return reg


## La bandiera che sventola sopra un tifoso (fanFigure, V.big) in (0, 0): paese = bandiera nazionale invece dei colori della squadra; w = 0 o 1, un pixel piu' in basso.
func disegna_bandiera(t: int, paese: bool, w: int) -> RegistroDisegno:
	var reg: RegistroDisegno = RegistroDisegno.new()
	var vero: Pittore = sc.p
	sc.p = Pittore.new(reg)
	sc.px(2, -15, 1, 8, Pittore.OUT)
	if paese:
		flag_px(3, -15 + w, sc.land)
	else:
		sc.px(3, -15 + w, 4, 3, sc.uni[t]["shirt"])
		sc.px(3, -14 + w, 4, 1, "#f4f4f4")
	sc.p = vero
	return reg


## Il tifoso ha la bandiera? (grande stadio, tifoso di una squadra, senza ombrello)
func ha_bandiera(h: int, t: int) -> bool:
	return sc.v.get("big") == true and t >= 0 and h % 9 == 0 and not _ombrello(h)


## Disegna il tifoso in (0, 0) su un registro e ne fa una texture.
func _crea(h: int, t: int, stand: bool, o: Dictionary) -> Dictionary:
	var reg: RegistroDisegno = RegistroDisegno.new()
	var vero: Pittore = sc.p
	sc.p = Pittore.new(reg)
	_corpo(0, 0, h, t, stand, o)
	sc.p = vero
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


## Il corpo del tifoso di fanFigure (senza la bandiera): e' quello che finisce nella texture.
func _corpo(x: int, y: int, h: int, t: int, stand: bool, o: Dictionary) -> void:
	var wxm: int = sc.wx
	var sk: String = FAN_S[h % 4]
	var shirt0: String = sc.uni[t]["shirt"] if t >= 0 else FAN_C[(h >> 2) % 8]
	var dk: float = float(o.get("dark", 0.0))
	var umb: bool = wxm == 1 and (h >> 6) % 100 < 46
	var hood: bool = wxm == 1 and not umb
	var hat: bool = wxm == 2 and (h >> 7) % 100 < 64
	var scarf: bool = wxm == 2 and t >= 0 and (h >> 8) % 100 < 55
	var shirt: String = COAT_C[(h >> 9) % 6] if hood else (sc.shade(shirt0, -0.25) if (wxm == 2 and t < 0) else shirt0)
	var top: int = y - 11 if stand else y - 8
	var ht: int = 12 if stand else 9
	sc.px(x - 2, top, 5, ht, Pittore.OUT)
	sc.px(x - 1, top - 1, 3, 1, Pittore.OUT)
	# di fronte: capelli e viso; nelle file lontane il viso e' una riga sola; visto da dietro (tribuna vicina) solo capelli
	sc.px(x - 1, top, 3, 3, _col(sk, dk))
	sc.px(x - 1, top, 3, 3 if o.get("back", false) else (2 if o.get("far", false) else 1), _col(shirt if hood else HAIR_C[(h >> 5) % 5], dk))
	if hood:
		sc.px(x - 1, top + 1, 1, 2, _col(shirt, dk))
		sc.px(x + 1, top + 1, 1, 2, _col(shirt, dk))
	if hat:
		var hc: String = sc.uni[t]["shirt"] if (t >= 0 and h % 3 != 0) else FAN_C[(h >> 3) % 8]
		sc.px(x - 1, top - 1, 3, 2, _col(hc, dk))
		sc.px(x, top - 2, 1, 1, _col("#f4f4f4", dk))
	sc.px(x - 1, top + 3, 3, 5 if stand else 4, _col(shirt, dk))
	if scarf:
		var un: Dictionary = sc.uni[t]
		sc.px(x - 1, top + 3, 3, 1, _col("#f4f4f4" if un["shorts"] == un["shirt"] else un["shorts"], dk))
	if stand:
		sc.px(x - 1, top + 8, 3, 3, _col("#2b3142", dk))
		sc.px(x, top + 9, 1, 2, Pittore.OUT)
	if o.get("arms", false):
		var pelle := colore_braccia(h, dk)
		sc.px(x - 2, top, 1, 2, pelle)
		sc.px(x + 2, top, 1, 2, pelle)
	if umb:   # ombrello aperto sopra la testa
		var u: String = UMB_C[(h >> 10) % 8]
		var y0: int = top - 4   # quattro rettangoli soli: in tribuna sono centinaia
		sc.px(x - 2, y0 - 1, 5, 1, Pittore.OUT)
		sc.px(x - 3, y0, 7, 2, Pittore.OUT)
		sc.px(x - 2, y0, 5, 1, _col(u, dk))
		sc.px(x - 3, y0 + 1, 7, 1, _col(sc.shade(u, -0.18), dk))
		sc.px(x, y0 + 2, 1, 1, Pittore.OUT)


func colore_braccia(h: int, dk: float) -> String:
	return _col(FAN_S[h % 4], dk)


func _col(c: String, dk: float) -> String:
	return sc.shade(c, dk) if dk != 0.0 else c


## PWA: flagPx(x,y,land). Bandiere nazionali 4x3 (5x3 per USA e Regno Unito).
func flag_px(x: int, y: int, land: String) -> void:
	var v3: Callable = func(a: String, b: String, c: String) -> void:
		sc.px(x, y, 1, 3, a)
		sc.px(x + 1, y, 2, 3, b)
		sc.px(x + 3, y, 1, 3, c)
	var h3: Callable = func(a: String, b: String, c: String) -> void:
		sc.px(x, y, 4, 1, a)
		sc.px(x, y + 1, 4, 1, b)
		sc.px(x, y + 2, 4, 1, c)
	if land == "IT":
		v3.call("#1f9a4a", "#f4f4f4", "#d3343a")
	elif land == "FR":
		v3.call("#1f3fa0", "#f4f4f4", "#d3343a")
	elif land == "BE":
		v3.call("#1a1a1a", "#f2c230", "#d3343a")
	elif land == "DE":
		h3.call("#1a1a1a", "#d3343a", "#f2c230")
	elif land == "UK":
		sc.px(x, y, 5, 3, "#1f3a93")
		sc.px(x, y + 1, 5, 1, "#f4f4f4")
		sc.px(x + 2, y, 1, 3, "#f4f4f4")
		sc.px(x + 2, y + 1, 1, 1, "#d3343a")
	elif land == "US":
		sc.px(x, y, 5, 3, "#d3343a")
		sc.px(x, y + 1, 5, 1, "#f4f4f4")
		sc.px(x, y, 2, 2, "#1f3a93")
	else:
		sc.px(x, y, 4, 3, "#1f3a93")
		sc.px(x + 1, y + 1, 2, 1, "#f2c230")
