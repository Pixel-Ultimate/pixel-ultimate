class_name Ombre16
extends RefCounted
## Ombre a 16 bit: toni e contorno pixel per pixel. PWA: 20-ui/02c-ombre-16bit.js. Per le persone a bordo campo (sprShade) e i toni della vernice sul prato (ramp16).
## Una griglia di materiali si colora come negli sprite delle console a 16 bit: luce fissa in alto a sinistra (bordo esterno chiaro), ombra sul bordo in basso a destra e
## sotto le parti che stanno sopra, contorno nel tono piu' scuro del colore che tocca invece del nero pieno. Un rettangolo e' [x, y, w, h, colore, fl, gruppo]:
## fl&3 = profondita' (0 normale, 1 lontano = un tono piu' scuro, 2 vicino = un tono piu' chiaro), fl&4 = piatto (colore esatto, senza ombre).

const PS_FLAT: int = 4

static var _rampe: Dictionary = {}


## PWA: hueTo(h,t,d). Sposta la tinta h verso t di al massimo d gradi.
static func hue_to(h: float, t: float, d: float) -> float:
	var x: float = fmod(t - h + 540.0, 360.0) - 180.0
	return h + signf(x) * minf(absf(x), d)


## PWA: ramp16(c,dep). I quattro toni di un colore: [luce, base, ombra, contorno]. dep 1 = parte lontana (un tono piu' scuro e piu' freddo), -1 = parte vicina.
static func ramp16(c: String, dep: int) -> Array:
	var key: String = "%s|%d" % [c, dep]
	if _rampe.has(key):
		return _rampe[key]
	var hsl: Array = Stadio.rgb2hsl(Pittore.c_rgb(c))
	var h: float = hsl[0]
	var s: float = hsl[1]
	var l: float = hsl[2]
	if dep > 0:
		l = maxf(0.04, l * 0.8 - 0.02)
		h = hue_to(h, 235.0, 6.0)
		s = minf(1.0, s * 1.05)
	elif dep < 0:
		l = minf(0.97, l + (1.0 - l) * 0.16)
	var grey: bool = s < 0.12
	var hs: float = 222.0 if grey else h
	var ss: float = maxf(s, 0.16) if grey else s
	var hi: String = Stadio.hsl2hex(hue_to(h, 52.0, 0.0 if grey else 6.0), s * 0.95, l + minf(0.14, (1.0 - l) * 0.3))
	var warm: bool = not grey and h >= 8.0 and h <= 50.0 and s > 0.25
	var lo: String = Stadio.hsl2hex(hue_to(h, 350.0, 10.0), s * 0.62, l * 0.78) if warm else Stadio.hsl2hex(hue_to(hs, 235.0, 9.0), minf(1.0, ss * 1.02 + 0.02), l * (0.84 if l > 0.8 else 0.76))
	var out: String = Pittore.c_mix(Stadio.hsl2hex(hue_to(hs, 240.0, 22.0), minf(1.0, ss * 0.85 + 0.12), l * 0.3), Pittore.OUT, 0.5)
	var r: Array = [hi, Stadio.hsl2hex(h, s, l), lo, out]
	if _rampe.size() > 600:
		_rampe.clear()
	_rampe[key] = r
	return r


## PWA: psShade(ops,st). `ops`: lista piatta di rettangoli (7 valori ciascuno). Disegna sul pittore i pixel colorati: i pixel vicini dello stesso colore in un solo rettangolo.
static func ps_shade(pit: Pittore, ops: Array, st: int = 7) -> void:
	if ops.is_empty():
		return
	var x0: int = 1000000000
	var y0: int = 1000000000
	var x1: int = -1000000000
	var y1: int = -1000000000
	var i: int = 0
	while i < ops.size():
		var a: int = ops[i]
		var b: int = ops[i + 1]
		if a < x0:
			x0 = a
		if b < y0:
			y0 = b
		if a + int(ops[i + 2]) > x1:
			x1 = a + int(ops[i + 2])
		if b + int(ops[i + 3]) > y1:
			y1 = b + int(ops[i + 3])
		i += st
	x0 -= 1
	y0 -= 1
	x1 += 1
	y1 += 1   # un pixel di margine per il contorno
	var W: int = x1 - x0
	var H: int = y1 - y0
	if W <= 0 or H <= 0 or W * H > 40000:
		return
	var griglia: PackedInt32Array = PackedInt32Array()
	griglia.resize(W * H)
	var mat: Array = [null]   # materiali: un indice per colore + profondita' + piatto; il gruppo decide dove nascono ombre e bordi
	var indici: Dictionary = {}
	i = 0
	while i < ops.size():
		var c: String = str(ops[i + 4])
		var fl: int = int(ops[i + 5])
		var chiave: String = "%s|%d" % [c, fl]
		var id: int = int(indici.get(chiave, -1))
		if id < 0:
			var dep: int = 1 if (fl & 3) == 1 else (-1 if (fl & 3) == 2 else 0)
			id = mat.size()
			indici[chiave] = id
			var piatto: bool = (fl & PS_FLAT) != 0
			var rampa: Array = [] if piatto else ramp16(c, dep)
			var gruppo: Variant = ops[i + 6] if Js.vero(ops[i + 6]) else chiave
			mat.append({"r": rampa, "c": c, "flat": piatto, "g": gruppo, "out": Pittore.OUT if piatto else ramp16(c, dep)[3]})
		var ax: int = int(ops[i]) - x0
		var ay: int = int(ops[i + 1]) - y0
		var w: int = ops[i + 2]
		var h: int = ops[i + 3]
		for y in range(ay, ay + h):
			var riga: int = y * W
			for x in range(ax, ax + w):
				griglia[riga + x] = id
		i += st
	var colori: Array = []
	colori.resize(W * H)
	for y in H:
		for x in W:
			var k: int = y * W + x
			var id: int = griglia[k]
			if id == 0:   # vuoto: e' contorno se tocca la figura (solo in croce: gli angoli restano smussati)
				var n: int = _at(griglia, W, H, x, y - 1)
				if n == 0:
					n = _at(griglia, W, H, x, y + 1)
				if n == 0:
					n = _at(griglia, W, H, x - 1, y)
				if n == 0:
					n = _at(griglia, W, H, x + 1, y)
				colori[k] = (mat[n] as Dictionary)["out"] if n != 0 else null
				continue
			var m: Dictionary = mat[id]
			if m["flat"]:
				colori[k] = m["c"]
				continue
			var g: Variant = m["g"]
			var up: int = _at(griglia, W, H, x, y - 1)
			var t: int = 1
			if _at(griglia, W, H, x + 1, y) == 0 or _at(griglia, W, H, x, y + 1) == 0:
				t = 2   # bordo in ombra (destra e sotto)
			elif up != 0 and not _stesso_gruppo(mat, up, g) and not (mat[up] as Dictionary)["flat"]:
				t = 2   # ombra portata dalla parte che sta sopra
			elif (up == 0 and _stesso_gruppo(mat, _at(griglia, W, H, x, y + 2), g)) or (_at(griglia, W, H, x - 1, y) == 0 and _stesso_gruppo(mat, _at(griglia, W, H, x + 2, y), g)):
				t = 0   # bordo verso la luce, solo dove la parte e' spessa almeno 3 pixel (sugli arti sottili sarebbe una riga di rumore)
			colori[k] = (m["r"] as Array)[t]
	for y in H:   # si disegna a tratti: i pixel vicini dello stesso colore in un solo rettangolo
		var x: int = 0
		var riga: int = y * W
		while x < W:
			var c: Variant = colori[riga + x]
			var e: int = x + 1
			while e < W and colori[riga + e] == c:
				e += 1
			if c != null:
				pit.px(x0 + x, y0 + y, e - x, 1, str(c))
			x = e


static func _at(griglia: PackedInt32Array, W: int, H: int, x: int, y: int) -> int:
	return 0 if (x < 0 or y < 0 or x >= W or y >= H) else griglia[y * W + x]


static func _stesso_gruppo(mat: Array, n: int, g: Variant) -> bool:
	return n != 0 and typeof((mat[n] as Dictionary)["g"]) == typeof(g) and (mat[n] as Dictionary)["g"] == g


## PWA: sprShade(x,y,rows,m,fl). Sprite a righe di caratteri colorato con le ombre a 16 bit: le «o» del disegno diventano il contorno automatico dove toccano un colore, e restano
## linee scure dove sono da sole. (x, y) = piedi, fl = specchiato. m: carattere -> colore.
static func spr_shade(pit: Pittore, x: float, y: float, rows: Array, m: Dictionary, fl: bool = false) -> void:
	var h: int = rows.size()
	var w: int = str(rows[0]).length()
	var ox: int = int(Js.arrotonda(x)) - (w >> 1)
	var oy: int = int(Js.arrotonda(y)) - h + 1
	var ops: Array = []
	for r in h:
		var c: int = 0
		while c < w:
			var ch: String = _car(rows, h, w, c, r, fl)
			var e: int = c + 1
			while e < w and _car(rows, h, w, e, r, fl) == ch:
				e += 1
			if _solido(m, ch):
				ops.append_array([ox + c, oy + r, e - c, 1, m[ch], 0, 0])
			elif ch == "o":
				for k in range(c, e):
					if not _solido(m, _car(rows, h, w, k - 1, r, fl)) and not _solido(m, _car(rows, h, w, k + 1, r, fl)) and not _solido(m, _car(rows, h, w, k, r - 1, fl)) and not _solido(m, _car(rows, h, w, k, r + 1, fl)):
						ops.append_array([ox + k, oy + r, 1, 1, Pittore.OUT, PS_FLAT, 0])
			c = e
	ps_shade(pit, ops, 7)


static func _car(rows: Array, h: int, w: int, c: int, r: int, fl: bool) -> String:
	if r < 0 or r >= h or c < 0 or c >= w:
		return "."
	var riga: String = str(rows[r])
	var i: int = w - 1 - c if fl else c
	return riga[i] if i < riga.length() else "."


static func _solido(m: Dictionary, ch: String) -> bool:
	return ch != "." and ch != "o" and m.has(ch) and Js.vero(m[ch])
