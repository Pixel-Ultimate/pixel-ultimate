class_name Ritratti
extends RefCounted
## I ritratti dei giocatori, stile «retro 32»: volto a blocchi 32x32 su sfondo blu notte, contorno scuro, maglia di due toni. PWA: 30-carriera/10c-avatar-retro.js (avKey, avFind, avShirt, avMix, avGrid, avLook, avatar)
## e 10b-avatar-dati.js (il foglio dei ritratti e gli indici, ora in `dati/json/ritratti.json` e `assets/immagini/ritratti.png`).
## I giocatori veri dei roster hanno il loro ritratto disegnato a mano (841 sprite 32x32 nel foglio): si trovano per nome e cognome, in qualunque ordine e senza badare agli accenti. Tutti gli altri (giovani generati,
## rincalzi, allenatori, staff, giocatrici) si disegnano qui con lo stesso stile: l'aspetto (capelli, pelle, barba, fascia) e' quello che il giocatore ha anche in campo (look), i piccoli tratti del volto vengono dal nome,
## la maglia dalla squadra. Il disegno e' deterministico: la stessa persona ha sempre lo stesso volto. Il testo dei colori resta come nella PWA («#rrggbb» o «rgb(r,g,b)»): gli uguali si riconoscono dal testo.

const N: int = 32
const BG: String = "#182132"
const OL: String = "#201d24"
const WH: String = "#f4ebd6"
const SP: Array = [null, null, null, null, [11, 20], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22], [9, 22], [9, 22], [10, 21], [10, 21]]

static var _indice: Dictionary = {}
static var _foglio: Texture2D = null
static var _ritagli: Dictionary = {}
static var _cache: Dictionary = {}
static var _re_chiave: RegEx = RegEx.create_from_string("[^a-z0-9]+")


## PWA: avKey(s). «Nome Cognome» senza accenti, minuscolo, solo lettere e cifre separate da uno spazio.
static func chiave(s: Variant) -> String:
	var t: String = "" if (s == null or (s is String and s == "")) else (s if s is String else (Js.stringa(s) if (s is int or s is float) else str(s)))
	var norm: Dictionary = Dati.tabella("stemmi")["norm"]   # NFKD senza i segni combinanti: solo le lettere che si scompongono (la «Ø» o la «Ł» restano com'e': per la chiave diventano uno spazio)
	var d: String = ""
	for c in t:
		d += str(norm[c]) if norm.has(c) else c
	d = d.to_lower().replace("ß", "ss")
	return _re_chiave.sub(d, " ", true).strip_edges()


static func _tabella() -> Dictionary:
	return Dati.tabella("ritratti")


## PWA: avIndex(). Chiave «nome cognome» e «cognome nome» -> numero dello sprite (si costruisce alla prima richiesta).
static func indice() -> Dictionary:
	if _indice.is_empty():
		var nomi: Array = _tabella()["names"]
		for i in nomi.size():
			var p: PackedStringArray = (nomi[i] as String).split("|")
			var a: String = p[0] + " " + p[1]
			_indice[a] = i
			var b: String = p[1] + " " + p[0]
			if not _indice.has(b):
				_indice[b] = i
	return _indice


## PWA: avFind(p). Il numero dello sprite del giocatore vero, o -1 (i generati e le giocatrici non hanno un ritratto disegnato: possono avere lo stesso nome di uno vero).
static func trova(p: Dictionary) -> int:
	if Js.vero(p.get("gen")) or Js.vero(p.get("f")):
		return -1
	var ix: Dictionary = indice()
	for s in [p.get("label"), p.get("full"), p.get("name")]:
		var k: String = chiave(s)
		if ix.has(k):
			return int(ix[k])
	return -1


## PWA: avShirt(club). La maglia e le spalline: quella vera per le squadre del foglio, per le altre una stabile dal nome.
static func maglia(club: String) -> Array:
	var t: Dictionary = _tabella()
	var club_ix: Dictionary = t["club"]
	var shirt: Array = t["shirt"]
	var i: int = int(club_ix[club]) if club_ix.has(club) else Js.hash_str("av|" + (club if club != "" else "-")) % shirt.size()
	return shirt[i]


## PWA: avMix(a,b,k). Miscela due colori «#rrggbb».
static func mix(a: String, b: String, k: float) -> String:
	var x: int = a.substr(1).hex_to_int()
	var y: int = b.substr(1).hex_to_int()
	var f: Callable = func(s: int) -> int: return int(Js.arrotonda(float((x >> s) & 255) * (1.0 - k) + float((y >> s) & 255) * k))
	return "rgb(%d,%d,%d)" % [f.call(16), f.call(8), f.call(0)]


## PWA: avLook(p). I tratti del volto, dal nome e dall'aspetto: lo stesso volto per la stessa persona.
static func look(p: Dictionary, club_carriera: String = "") -> Dictionary:
	var lk: Dictionary = p.get("look") if p.get("look") is Dictionary else Aspetto.DEF_LOOK
	var nome: String = ""
	for k in ["full", "label", "name"]:
		if Js.vero(p.get(k)):
			nome = p[k] if p[k] is String else Js.stringa(p[k])
			break
	var key: String = "%s|%s|%s|%d|%d|%s%s" % [Identita.seme(nome), lk["hair"], lk["skin"], int(lk.get("style", 0)), int(lk.get("beard", 0)), str(lk["band"]) if Js.vero(lk.get("band")) else "", "|f" if Js.vero(p.get("f")) else ""]
	var r: Rng = Rng.new(Js.hash_str("avr|" + key))
	var st0: int = int(lk.get("style", 0))
	var st: String = (["short", "medium", "long", "tail", "bald"] as Array)[st0] if (st0 >= 0 and st0 < 5) else "short"
	var fm: bool = Js.vero(p.get("f"))
	if fm:
		var q0: float = r.prossimo()   # acconciature femminili sobrie: la mascella resta incorniciata dai capelli
		if st0 == 3:
			st = "tail" if q0 < 0.65 else "bun"
		elif st0 == 2:
			st = "wlong" if q0 < 0.35 else ("bob" if q0 < 0.65 else ("curtain" if q0 < 0.85 else "bangs"))
		elif st0 == 4:
			st = "bob"
		else:
			st = "bob" if q0 < 0.4 else ("curtain" if q0 < 0.7 else ("bangs" if q0 < 0.9 else "pixie"))
	if st == "short":
		var q1: float = r.prossimo()
		st = "short" if q1 < 0.5 else ("quiff" if q1 < 0.72 else ("crop" if q1 < 0.9 else "curl"))
	var dark: bool = String(lk["skin"]).substr(3, 2).hex_to_int() < 0xb8   # pelle scura: i ricci sono piu' frequenti
	if st == "crop" and dark and r.prossimo() < 0.4:
		st = "curl"
	var q: float = r.prossimo()
	var qm: float = r.prossimo()
	var bd: int = 0
	if Js.vero(lk.get("beard")) and not fm:
		bd = 1 if r.prossimo() < 0.2 else (2 if r.prossimo() < 0.45 else 3)
	var band: String = str(lk["band"]) if Js.vero(lk.get("band")) else ""
	var o: Dictionary = {"fm": fm}
	o["er"] = 1 if r.prossimo() < 0.15 else 0
	o["sk"] = lk["skin"]
	o["hr"] = lk["hair"]
	o["st"] = st
	o["band"] = band
	o["bn"] = band
	o["bd"] = bd
	o["br"] = int(floorf(r.prossimo() * 3.0))
	o["bt"] = 1 if r.prossimo() < 0.25 else 0
	o["mo"] = 0 if qm < 0.5 else (1 if qm < 0.78 else 2)
	o["no"] = 1 if r.prossimo() < 0.25 else 0
	o["eye"] = -1 if r.prossimo() < 0.14 else 0
	o["fr"] = 1 if (r.prossimo() < 0.09 and String(lk["skin"]).substr(1, 2).hex_to_int() > 0xc0) else 0
	o["gl"] = 1 if q < 0.06 else 0
	o["cap"] = 1 if (q >= 0.06 and q < 0.1 and (not fm) and ["short", "quiff", "crop", "curl", "medium", "tail"].has(st)) else 0
	var club: String = str(p["club"]) if Js.vero(p.get("club")) else club_carriera
	o["sh"] = maglia(club)
	return o


## PWA: avGrid(L). La griglia 32x32 di colori (testo) del volto.
static func griglia(L: Dictionary) -> Array:
	var G: Array = []
	for y in N:
		var riga: Array = []
		riga.resize(N)
		riga.fill(BG)
		G.append(riga)
	var R: Callable = func(x: int, y: int, w: int, h: int, c: String) -> void:
		for j in range(y, y + h):
			for i in range(x, x + w):
				if i >= 0 and i < N and j >= 0 and j < N:
					G[j][i] = c
	var P: Callable = func(x: int, y: int, c: String) -> void: R.call(x, y, 1, 1, c)
	var O: String = OL
	var sk: String = L["sk"]
	var skG: String = Pittore.shade(sk, -0.2)
	var skE: String = Pittore.shade(sk, 0.12)
	var hr: String = L["hr"]
	var hrL: String = Pittore.shade(hr, 0.3)
	var hrD: String = Pittore.shade(hr, -0.25)
	var sh: String = L["sh"][0]
	var shL: String = L["sh"][1]
	var stub: String = mix(sk, hr, 0.45)
	var FM: bool = L["fm"]
	var SPx: Array = _sp_f() if FM else SP
	var st: String = L["st"]
	var bn: String = L["bn"] if L["bn"] != "" else ""
	# capelli dietro la testa (lunghi, coda, ricci)
	if ["long", "wlong", "bangs", "curtain"].has(st):
		R.call(5, 6, 22, 19, O)
		R.call(6, 6, 20, 19, hr)
		R.call(6, 8, 1, 15, hrL)
		R.call(25, 8, 1, 16, hrD)
	if st == "tail":
		if FM:
			R.call(24, 8, 4, 13, hr)
			R.call(27, 10, 1, 10, hrD)
			R.call(24, 8, 4, 1, bn if bn != "" else hrD)
		else:
			R.call(24, 9, 3, 10, hr)
			R.call(26, 10, 1, 8, hrD)
			R.call(24, 9, 3, 1, bn if bn != "" else "#d15e55")
	if st == "curl":
		R.call(7, 2, 18, 9, O)
		R.call(8, 3, 16, 8, hr)
	# busto e collo
	R.call(11, 24, 2, 1, O)
	R.call(19, 24, 2, 1, O)
	R.call(13, 24, 1, 1, skG)
	R.call(14, 24, 4, 1, sk)
	R.call(18, 24, 1, 1, skG)
	R.call(8, 25, 4, 1, O)
	R.call(20, 25, 4, 1, O)
	P.call(12, 25, sh)
	P.call(19, 25, sh)
	P.call(13, 25, skG)
	R.call(14, 25, 4, 1, sk)
	P.call(18, 25, skG)
	R.call(4, 26, 4, 1, O)
	R.call(8, 26, 3, 1, shL)
	P.call(11, 26, sh)
	P.call(12, 26, O)
	P.call(13, 26, skG)
	R.call(14, 26, 4, 1, sk)
	P.call(18, 26, skG)
	P.call(19, 26, O)
	R.call(20, 26, 2, 1, sh)
	R.call(22, 26, 2, 1, shL)
	R.call(24, 26, 4, 1, O)
	P.call(4, 27, O)
	R.call(5, 27, 3, 1, shL)
	R.call(8, 27, 4, 1, sh)
	P.call(12, 27, O)
	R.call(13, 27, 6, 1, sh)
	P.call(19, 27, O)
	R.call(20, 27, 4, 1, sh)
	R.call(24, 27, 3, 1, shL)
	P.call(27, 27, O)
	R.call(1, 28, 4, 1, O)
	R.call(5, 28, 8, 1, sh)
	R.call(13, 28, 6, 1, O)
	R.call(19, 28, 8, 1, sh)
	R.call(27, 28, 4, 1, O)
	R.call(1, 29, 30, 1, sh)
	P.call(1, 29, O)
	P.call(30, 29, O)
	R.call(0, 30, 32, 1, sh)
	R.call(0, 30, 2, 1, O)
	R.call(30, 30, 2, 1, O)
	R.call(1, 31, 30, 1, sh)
	P.call(0, 31, O)
	P.call(31, 31, O)
	# testa: contorno e pelle (il mento non ha contorno ai lati)
	for y in range(4, 24):
		var a: int = SPx[y][0]
		var b: int = SPx[y][1]
		if y == 4 or y == 23:
			R.call(a, y, b - a + 1, 1, O)
			continue
		if y == 22:
			R.call(a, y, b - a + 1, 1, sk)
			continue
		P.call(a, y, O)
		P.call(b, y, O)
		R.call(a + 1, y, b - a - 1, 1, sk)
	# ombra a destra e orecchie
	for y in range(11, (18 if FM else 22) + 1):
		P.call((int(SPx[y][1]) - 1) if FM else (20 if (y >= 19 and y <= 20) else 21), y, skG)
	if FM:
		for y in range(13, 16):
			P.call(8, y, sk)
			P.call(23, y, skG)
		P.call(8, 14, skG)   # orecchie piccole
		if L["er"] != 0 and ["tail", "bun", "pixie"].has(st):
			P.call(8, 16, "#e8c35a")
			P.call(23, 16, "#e8c35a")   # orecchini
	else:
		for y in range(12, 17):
			R.call(7, y, 2, 1, sk)
			P.call(22, y, sk)
			R.call(23, y, 2, 1, skG)
		P.call(8, 14, skG)
		P.call(8, 15, skG)   # orecchie e incavo
	# fronte: la luce sul lato sinistro
	R.call(11, 8, 4, 1, skE)
	# capelli sopra la testa
	var cap: Callable = func(top: int, fx: int, sides: int) -> void:   # calotta: contorno, riflesso, laterali e frangia fino a x=fx (riga 8)
		R.call(11, top, 10, 1, O)
		P.call(10, top + 1, hr)
		R.call(11, top + 1, 10, 1, hrL)
		P.call(21, top + 1, hr)
		R.call(9, top + 2, 14, 1, hr)
		for y in range(top + 3, 8):
			R.call(8, y, 16, 1, hr)
		if fx >= 11:
			R.call(8, 8, 3, 1, hr)
			R.call(11, 8, fx - 10, 1, hrL)
			R.call(fx + 1, 8, 23 - fx - 3, 1, sk)
			R.call(21, 8, 3, 1, hr)
		else:
			R.call(8, 8, 3, 1, hr)
			R.call(21, 8, 3, 1, hr)
		R.call(8, 9, 3, 1, hr)
		R.call(21, 9, 3, 1, hr)
		if sides > 0:
			R.call(8, 10, 2, 1, hr)
			R.call(22, 10, 2, 1, hr)
		var y2: int = top + 3
		while y2 <= 7:
			var x2: int = 9 + (y2 % 3)
			while x2 < 22:
				P.call(x2, y2, hrD)   # qualche ciocca piu' scura
				x2 += 5
			y2 += 2
	match st:
		"quiff":
			cap.call(3, 17, 1)
			R.call(12, 2, 8, 1, O)
		"crop":
			R.call(11, 5, 10, 1, O)
			R.call(10, 6, 12, 1, hr)
			R.call(9, 7, 14, 1, hr)
			R.call(8, 8, 16, 1, hr)
			R.call(11, 6, 10, 1, hrL)
			R.call(8, 9, 3, 1, hr)
			R.call(21, 9, 3, 1, hr)
			R.call(11, 8, 4, 1, hrL)
			R.call(15, 8, 6, 1, hr)
		"medium":
			cap.call(4, 19, 1)
			R.call(6, 8, 3, 9, hr)
			R.call(23, 8, 3, 9, hr)
			R.call(6, 8, 1, 9, hrL)
			P.call(7, 16, hrD)
			P.call(24, 16, hrD)
		"long":
			cap.call(4, 19, 1)
			R.call(6, 9, 3, 16, hr)
			R.call(23, 9, 3, 16, hr)
			R.call(7, 10, 1, 13, hrL)
			R.call(25, 10, 1, 14, hrD)
			P.call(15, 8, hrD)
			P.call(16, 8, hrD)
		"tail", "short":
			cap.call(4, 14, 1)
		"bob":
			cap.call(4, 19, 1)
			R.call(7, 8, 4, 12, hr)
			R.call(21, 8, 4, 12, hr)
			R.call(8, 20, 4, 1, hr)
			R.call(20, 20, 4, 1, hr)
			R.call(7, 9, 1, 10, hrL)
			R.call(24, 10, 1, 10, hrD)
			P.call(15, 8, hrD)   # le ciocche coprono gli angoli della mascella e si arricciano in dentro
		"wlong":
			cap.call(4, 19, 1)
			R.call(6, 9, 5, 17, hr)
			R.call(21, 9, 5, 17, hr)
			R.call(7, 10, 1, 15, hrL)
			R.call(25, 10, 1, 15, hrD)
			P.call(15, 8, hrD)
			P.call(16, 8, hrD)
		"bangs":
			cap.call(4, -1, 1)
			R.call(9, 8, 14, 2, hr)
			R.call(11, 8, 4, 1, hrL)
			R.call(6, 9, 5, 17, hr)
			R.call(21, 9, 5, 17, hr)
			R.call(7, 10, 1, 15, hrL)
			R.call(25, 10, 1, 15, hrD)
			P.call(15, 9, hrD)
			P.call(16, 9, hrD)
		"curtain":
			cap.call(4, -1, 1)
			R.call(9, 8, 5, 2, hr)
			R.call(9, 10, 3, 1, hr)
			R.call(18, 8, 5, 2, hr)
			R.call(20, 10, 3, 1, hr)
			R.call(11, 8, 3, 1, hrL)
			R.call(6, 9, 5, 17, hr)
			R.call(21, 9, 5, 17, hr)
			R.call(7, 10, 1, 15, hrL)
			R.call(25, 10, 1, 15, hrD)
		"bun":
			cap.call(4, 14, 1)
			R.call(9, 10, 2, 3, hr)
			R.call(21, 10, 2, 3, hr)
			R.call(14, 0, 4, 1, O)
			P.call(13, 1, O)
			R.call(14, 1, 4, 1, hr)
			P.call(18, 1, O)
			P.call(12, 2, O)
			R.call(13, 2, 6, 1, hr)
			P.call(19, 2, O)
			R.call(12, 3, 8, 1, hr)
			R.call(14, 1, 2, 1, hrL)
			R.call(13, 3, 6, 1, bn if bn != "" else hrD)
		"pixie":
			cap.call(3, 16, 0)
			R.call(12, 2, 8, 1, O)
			R.call(9, 9, 2, 4, hr)
			R.call(21, 9, 2, 3, hr)
		"curl":
			R.call(8, 2, 16, 1, O)
			for y in range(3, 11):
				var a2: int = 8 if y < 5 else 7
				var b2: int = 23 if y < 5 else 24
				R.call(a2, y, b2 - a2 + 1, 1, hr)
			R.call(9, 8, 14, 1, hr)
			R.call(9, 9, 14, 1, hr)
			R.call(7, 10, 2, 1, hr)
			R.call(23, 10, 2, 1, hr)
			R.call(7, 11, 2, 2, hr)
			R.call(23, 11, 2, 2, hr)
			for y in range(3, 10):
				for x in range(8, 25):
					if (x * 3 + y * 5) % 7 == 0 and G[y][x] == hr:
						G[y][x] = hrL
			R.call(11, 10, 10, 1, sk)
		_:   # rasato: la testa mostra solo l'ombra dei capelli
			R.call(11, 5, 10, 3, stub)
			R.call(10, 6, 12, 1, stub)
			R.call(11, 5, 10, 1, skE)
			R.call(9, 8, 2, 1, stub)
			R.call(21, 8, 2, 1, stub)
			var x3: int = 11
			while x3 <= 20:
				P.call(x3, 7, sk)
				x3 += 2
	if L["cap"] != 0:   # berretto blu con visiera
		var c1: String = "#3a4a6a"
		var c2: String = "#2b3550"
		var c3: String = "#5a6c92"
		R.call(11, 4, 10, 1, O)
		R.call(10, 5, 12, 1, c1)
		R.call(11, 5, 10, 1, c3)
		R.call(9, 6, 14, 2, c1)
		R.call(8, 8, 16, 1, c2)
		R.call(6, 8, 2, 1, O)
		R.call(24, 8, 2, 1, O)
		R.call(7, 9, 18, 1, O)
		P.call(16, 6, WH)
		R.call(8, 7, 16, 1, c1)
		R.call(9, 9, 14, 1, c2)
	if L["band"] != "":
		R.call(8, 8, 16, 1, L["band"])
		R.call(8, 9, 16, 1, Pittore.shade(L["band"], -0.28))
	# sopracciglia
	var br: String = hrD
	var ty: int = 10 if L["br"] == 2 else 11
	if FM:
		if L["br"] == 2:
			R.call(12, 10, 2, 1, br)
			R.call(18, 10, 2, 1, br)
		else:
			R.call(11, 10, 3, 1, br)
			R.call(18, 10, 3, 1, br)   # sopracciglia sottili e alte
	else:
		if L["br"] == 1:
			R.call(11, ty, 3, 1, br)
			R.call(18, ty, 3, 1, br)
		else:
			R.call(12, ty, 2, 1, br)
			R.call(18, ty, 2, 1, br)
		if L["bt"] != 0:
			R.call(12, ty + 1, 2, 1, br)
			R.call(18, ty + 1, 2, 1, br)
	# occhi: bianco, pupilla, bianco
	var ey: int = 13 if (L["eye"] < 0 and not FM) else 12
	for x in [11, 18]:
		R.call(x, ey, 3, 1 if (L["eye"] < 0 and not FM) else 2, WH)
		P.call(x + 1, ey, O)
		if L["eye"] >= 0 or FM:
			P.call(x + 1, ey + 1, O)
	if FM:
		var lid: String = Pittore.shade(sk, -0.55)
		R.call(11, 11, 3, 1, lid)
		R.call(18, 11, 3, 1, lid)
		P.call(10, 12, O)
		P.call(21, 12, O)   # palpebra e ciglia
	# naso
	if FM:
		P.call(15, 15, skE)
		P.call(16, 15, skG)
		R.call(15, 16, 2, 1, skG)   # naso piccolo
	else:
		P.call(16, 14, skG)
		P.call(15, 15, skE)
		P.call(16, 15, skG)
		P.call(16, 16, skG)
		R.call(15, 17, 4 if L["no"] != 0 else 3, 1, skG)
	# lentiggini
	if L["fr"] != 0:
		for xy in [[11, 15], [13, 16], [19, 15], [12, 16], [20, 16]]:
			P.call(xy[0], xy[1], skG)
	elif FM:
		var bl: String = mix(sk, "#e0707a", 0.25)
		R.call(11, 16, 2, 1, bl)
		R.call(19, 16, 2, 1, bl)   # guance rosate
	# barba: 1 = ombra della barba, 2 = pizzetto, 3 = piena
	if L["bd"] == 1:
		for y in range(17, 23):
			var a3: int = SP[y][0]
			var b3: int = SP[y][1]
			for x in range(a3 + 1, b3):
				if (x + y) % 2 == 0 and not (y <= 19 and x >= 14 and x <= 17) and G[y][x] == sk:
					G[y][x] = stub
	if L["bd"] == 2:
		R.call(13, 18, 6, 1, hr)
		R.call(14, 20, 4, 3, hr)
		P.call(14, 22, hrD)
		P.call(17, 22, hrD)
		R.call(15, 22, 2, 1, hrD)
	if L["bd"] >= 3:
		for y in range(16, 23):
			var a4: int = SP[y][0]
			var b4: int = SP[y][1]
			for x in range(maxi(a4, 9), mini(b4, 22) + 1):
				var hole: bool = y <= 19 and absf(float(x) - 15.5) < 3.2 and y >= 18
				if (y >= 19 or x <= 11 or x >= 20) and not hole and G[y][x] != O:
					G[y][x] = hrL if (x + y) % 4 == 0 else hr
		R.call(12, 18, 8, 1, hr)
		R.call(8, 16, 1, 1, hr)
		R.call(23, 16, 1, 1, hr)
		R.call(10, 22, 12, 1, hrD)
	# bocca (0 = linea, 1 = sorriso con i denti, 2 = piccola); nel volto femminile le labbra sono rosa
	if FM:
		var lD: String = "#b35c68"
		var lL: String = "#cf8a92"
		if L["mo"] == 1:
			R.call(13, 19, 6, 1, lD)
			R.call(14, 20, 4, 1, WH)
			R.call(15, 21, 2, 1, lL)
		elif L["mo"] == 2:
			R.call(14, 19, 4, 1, lD)
			R.call(15, 20, 2, 1, lL)
			P.call(13, 18, skG)
			P.call(18, 18, skG)
		else:
			R.call(14, 19, 4, 1, lD)
			R.call(14, 20, 4, 1, lL)
	elif L["bd"] >= 3:
		R.call(14, 19, 4, 1, O)
		if L["mo"] == 1:
			R.call(14, 20, 4, 1, WH)
	elif L["mo"] == 1:
		R.call(13, 19, 6, 1, O)
		R.call(14, 20, 4, 1, WH)
	elif L["mo"] == 2:
		R.call(14, 19, 4, 1, O)
		P.call(13, 18, skG)
		P.call(18, 18, skG)
	else:
		R.call(14, 19, 4, 1, O)
	# occhiali
	if L["gl"] != 0:
		for x in [10, 17]:
			R.call(x, 11, 5, 1, O)
			R.call(x, 14, 5, 1, O)
			R.call(x, 12, 1, 2, O)
			R.call(x + 4, 12, 1, 2, O)
		R.call(15, 12, 2, 1, O)
	return G


## Il volto femminile: stesso disegno, ma il capo e' piu' stretto (colonne 9-22) e la mascella scende a V fino a un mento piccolo (PWA: AVR_SPF).
static func _sp_f() -> Array:
	var out: Array = []
	for y in SP.size():
		if y >= 7 and y <= 16:
			out.append([9, 22])
		elif y == 17 or y == 18:
			out.append([10, 21])
		elif y == 19 or y == 20:
			out.append([11, 20])
		elif y == 21:
			out.append([12, 19])
		elif y >= 22:
			out.append([13, 18])
		else:
			out.append(SP[y])
	return out


# ---------------------------------------------------------------- le immagini

static func _foglio_tex() -> Texture2D:
	if _foglio == null:
		_foglio = load("res://assets/immagini/ritratti.png") as Texture2D
	return _foglio


## PWA: avatar(p,px) (la parte che sceglie il disegno). La texture 32x32 del giocatore: lo sprite a mano se e' un giocatore vero, altrimenti il volto disegnato. `club_carriera`: la squadra di chi e' ritratto
## se non e' scritta nel giocatore (la PWA usa quella della carriera in corso).
static func texture(p: Dictionary, club_carriera: String = "") -> Texture2D:
	var n: int = trova(p)
	if n >= 0:
		if not _ritagli.has(n):
			var cols: int = int(_tabella()["cols"])
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = _foglio_tex()
			at.region = Rect2(float((n % cols) * 32), float(int(floorf(float(n) / float(cols))) * 32), 32.0, 32.0)
			_ritagli[n] = at
		return _ritagli[n]
	var lk: Dictionary = p.get("look") if p.get("look") is Dictionary else Aspetto.DEF_LOOK
	var club: String = str(p["club"]) if Js.vero(p.get("club")) else club_carriera
	var key: String = "|".join([str(p.get("full", p.get("label", p.get("name", "")))), str(lk["hair"]), str(lk["skin"]), str(int(lk.get("style", 0))), str(int(lk.get("beard", 0))), str(lk["band"]) if Js.vero(lk.get("band")) else "", "f" if Js.vero(p.get("f")) else "", club])
	if _cache.has(key):
		return _cache[key]
	var g: Array = griglia(look(p, club_carriera))
	var img: Image = Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			img.set_pixel(x, y, Pittore.colore(g[y][x]))
	var t: ImageTexture = ImageTexture.create_from_image(img)
	if _cache.size() > 3000:
		_cache.clear()
	_cache[key] = t
	return t


## Un controllo che mostra il ritratto a `px` pixel (la scala e' a numeri interi di pixel quando si puo': niente sfocature).
static func controllo(p: Dictionary, px: int, club_carriera: String = "") -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = texture(p, club_carriera)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var z: int = 32 if px < 40 else (64 if px < 72 else 96)
	r.custom_minimum_size = Vector2(z, z)
	return r


## Libera le texture e il foglio dei ritratti alla chiusura dell'app.
static func chiudi() -> void:
	_ritagli.clear()
	_cache.clear()
	_foglio = null
