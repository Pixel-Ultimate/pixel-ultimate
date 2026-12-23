class_name RoseVere
extends RefCounted
## Rose dei club veri: da una riga di dati (cognome, nome, assist, mete, eta', Overall assegnato...) a un giocatore completo con 12 statistiche, talenti, tratto e velocita'
## di crescita. Se la rosa vera e' troppo corta, i riempitivi sono inventati ma coerenti con i compagni. Stesso seme = stessa rosa.
## PWA: REAL_MIN, REAL_MAX, REAL_TK, realGap, flavorAge, shortSur, realRoster (10-sim/12-allenamenti-rose.js).
## realRoster usa la «precocita'» dei giovani (realPrec, che sta in dominio/): il motore non puo' chiamare il dominio, quindi la riceve come funzione
## `prec(full, age)` che restituisce un numero tra 0 e 1 oppure null (come typeof realPrec==='function' nella PWA).

const REAL_MIN: int = 14
const REAL_MAX: int = 55
const REAL_TK: int = 0


## PWA: realGap(age, r). Margine di crescita: base per eta' e fascia (r tra 0 e 1, fissa per giocatore).
static func real_gap(age: int, r: float) -> float:
	var base: float
	if age <= 19:
		base = minf(13, 9 + 19 - age)
	elif age <= 21:
		base = 7
	elif age <= 23:
		base = 5
	elif age <= 26:
		base = 3
	elif age <= 29:
		base = 1.5
	elif age <= 32:
		base = 0
	else:
		base = -1
	var sc: float = 1.0 if age <= 23 else (0.7 if age <= 29 else 0.4)
	var bande: Array = [[0.14, -5, -1], [0.58, -1, 3], [0.86, 3, 7], [0.97, 7, 12], [1, 12, 18]]
	var lo: float = 0.0
	for b in bande:
		var t: float = b[0]
		if r < t:
			return base + sc * (b[1] + (b[2] - b[1]) * (r - lo) / (t - lo))
		lo = t
	return base


## PWA: flavorAge(fl, rng)
static func flavor_age(fl: String, rng: Rng) -> int:
	if fl == "u17":
		return 15 + int(floorf(rng.prossimo() * 3))
	if fl == "u20":
		return 17 + int(floorf(rng.prossimo() * 3))
	if fl == "newgen":
		return 17 + int(floorf(rng.prossimo() * 5))
	if fl == "wise":
		return 35 + int(floorf(rng.prossimo() * 20))
	return 19 + int(floorf(rng.prossimo() * 12))


## PWA: shortSur. I doppi cognomi lunghi sul campo coprono i compagni: si tiene la prima parola, se da sola e' un cognome.
static func short_sur(sur: String) -> String:
	if sur.is_empty() or sur.length() <= 13:
		return sur
	var w: PackedStringArray = sur.split(" ")
	return w[0] if w.size() > 1 and w[0].length() >= 4 else sur


static func _primo(o: Dictionary) -> String:
	return (o["nm"] as String).split(" ")[0]


static func _sn(o: Dictionary) -> String:
	var s: String = short_sur(o["sur"])
	return s if not s.is_empty() else _primo(o)


## PWA: realRoster(rows, seedStr, opt). opt: {min, flavor, target?, off?}. Con `target` il livello di tutti si sposta finche' la media dei 7 migliori e' quella voluta.
static func real_roster(rows: Array, seme: String, opt: Dictionary, prec: Callable = Callable()) -> Array:
	if opt.has("target") and not opt.has("off") and not (rows.size() > 0 and rows.all(func(r: Dictionary) -> bool: return int(r.get("ov", 0)) != 0)):
		var off0: float = 0.0
		var ris: Array = []
		for i in 4:
			var o0: Dictionary = opt.duplicate()
			o0["off"] = off0
			ris = real_roster(rows, seme, o0, prec)
			var d0: float = float(opt["target"]) - Potenza.roster_level(ris)
			if absf(d0) < 0.4:
				break
			off0 += d0
		return ris
	var lista: Array = []
	for r in rows:
		lista.append({"sur": r["sur"], "nm": r["nm"], "a": r["a"], "g": r["g"], "age": int(r.get("age", 0)), "f": bool(r.get("f", false)), "gen": false,
			"ov": int(r.get("ov", 0)), "rl": str(r.get("rl", "")), "ae": bool(r.get("ae", false)), "ld": bool(r.get("ld", false))})
	var eta: Array = []
	for o in lista:
		if o["age"] != 0:
			eta.append(o["age"])
	eta = Js.ordina_stabile(eta, func(a: Variant, b: Variant) -> float: return float(a) - float(b))
	var min_rosa: int = opt["min"]
	var flavor: String = str(opt.get("flavor", ""))
	# GIOCATORI INVENTATI: solo se il roster vero non arriva al minimo; coerenti con i compagni (eta' di un compagno piu' o meno uno, livello da riserva)
	if lista.size() < min_rosa:
		var rng: Rng = Rng.da_testo(seme + "|gen")
		var nomi: Array = opt["nomi"] if opt.has("nomi") else Dati.generazione()["nomi"]
		var pool: Array = nomi.duplicate()
		var presi: Dictionary = {}
		for o in lista:
			presi[_primo(o)] = true
		var tots: Array = []
		for o in lista:
			tots.append(o["a"] + o["g"])
		tots = Js.ordina_stabile(tots, func(a: Variant, b: Variant) -> float: return float(a) - float(b))
		var lo: int = tots[0] if tots.size() > 0 else 4
		var mid: int = tots[tots.size() >> 1] if tots.size() > 0 else 10
		while lista.size() < min_rosa:
			var tot: int = int(Js.arrotonda(lo + (mid - lo) * rng.prossimo()))
			var g: int = int(clampf(Js.arrotonda(tot * (0.5 + (rng.prossimo() - 0.5) * 0.5)), 0, tot))
			var a: int = tot - g
			var nm: String
			while true:
				nm = pool.pop_at(int(floorf(rng.prossimo() * pool.size())))
				if not (presi.has(nm) and pool.size() > 0):
					break
			presi[nm] = true
			var base: int
			if eta.size() > 0:
				var scelta: int = eta[int(floorf(rng.prossimo() * eta.size()))]
				base = scelta + int(Js.arrotonda(rng.prossimo() * 2 - 1))
			else:
				base = flavor_age(flavor, rng)
			lista.append({"sur": "", "nm": nm, "a": a, "g": g, "age": clampi(base, 14, 65), "f": false, "gen": true, "ov": 0, "rl": "", "ae": false, "ld": false})
	# in partita si legge il COGNOME; se due compagni lo condividono si aggiunge l'iniziale del nome
	var cnt: Dictionary = {}
	var usati: Dictionary = {}
	for o in lista:
		cnt[_sn(o)] = cnt.get(_sn(o), 0) + 1
	var fuori: Array = []
	for idx in lista.size():
		var o: Dictionary = lista[idx]
		var full: String = ((o["sur"] + " " + o["nm"]) as String).strip_edges() + (" (g%d)" % idx if o["gen"] else "")
		var rng: Rng = Rng.da_testo(seme + "|" + Identita.seme(full))   # un generatore per giocatore: il suo talento non cambia se cambia il resto del roster
		var tot: int = o["a"] + o["g"]
		var d: float = float(o["a"] - o["g"]) / tot if tot != 0 else 0.0
		var lvl: float = 44 + float(tot - REAL_MIN) / (REAL_MAX - REAL_MIN) * 22 + float(opt.get("off", 0))
		var ruolo: String
		if d > 0.15:
			ruolo = "H"
		elif d < -0.15:
			ruolo = "C"
		else:
			ruolo = "H" if rng.prossimo() < 0.5 else "C"
		var age: int = o["age"]
		if age == 0:
			age = eta[eta.size() >> 1] if eta.size() > 0 else flavor_age(flavor, rng)
		var h: float = Rng.da_testo(seme + "|tal|" + Identita.seme(full)).prossimo()
		var pc: Variant = null
		if not o["gen"] and prec.is_valid():
			pc = prec.call(full, age)
		var gp: float = real_gap(age, h if pc == null else MescolaPrecocita.mescola(pc, h))
		var disp: String = _sn(o)
		if cnt[disp] > 1:
			disp = _sn(o) + " " + _primo(o)[0] + "."
			if usati.has(disp):
				disp = _sn(o) + " " + _primo(o)
		usati[disp] = true
		var etichetta: String = _primo(o) if o["gen"] else (o["nm"] + " " + o["sur"])
		if o["ov"] != 0:
			# GIOCATORE CON OVERALL ASSEGNATO (revisione 2026): statistiche esatte per quel valore nel ruolo noto o in quello che dicono le sue statistiche
			var rl: String = o["rl"] if o["rl"] != "" else ruolo
			var st0: Dictionary = StatisticheDaOverall.ut_stats(rl, o["ov"], Rng.da_testo(seme + "|ov|" + Identita.seme(full)))
			if o["ld"] and rl == "H":
				StatisticheDaOverall.stats_linea_difesa(st0, o["ov"])
			var rr: String = "H" if rl == "H" else "C"
			var dd: float = 0.4 if rl == "H" else -0.4
			var tgf: Callable = func(x: float) -> int: return int(clampf(Js.arrotonda(o["ov"] + gp + x + (rng.intervallo(0, 12) - 6) / 3), 45, 99))
			var mx_l: int = maxi(st0["lan"], maxi(st0["buc"], st0["spa"]))
			var mx_f: int = 0
			for k in Overall.KEYS:
				if k != "lan" and k != "buc" and k != "spa" and k != "vis":
					mx_f = maxi(mx_f, st0[k])
			var tl: int = maxi(tgf.call(9 * dd), mx_l)
			var tv: int = maxi(tgf.call(3 * dd), st0["vis"])
			var tf: int = maxi(tgf.call(-7 * dd), mx_f)
			var od: Dictionary = {"n": disp, "label": etichetta, "full": full, "sur": o["sur"], "r": rr, "age": age, "tl": tl, "tf": tf, "tv": tv, "s": st0,
				"a": o["a"], "g": o["g"], "gen": false, "f": o["f"], "tot": tot, "trait": Tratti.trait_for(full, st0, rr), "dev": Tratti.dev_of(full)}
			if rl == "D":
				od["pos"] = "D"
			if o["ae"]:
				od["ae"] = 1
			fuori.append(od)
			continue
		var tg: Callable = func(x: float) -> int:
			var u: float = rng.intervallo(0, 12)   # R(0,12) resta: le statistiche usano lo stesso generatore e non devono cambiare
			return int(clampf(Js.arrotonda(lvl + REAL_TK + gp + x + (u - 6) / 3), 45, 99))
		var tl2: int = tg.call(9 * d)
		var tf2: int = tg.call(-7 * d)
		var tv2: int = tg.call(3 * d)
		var s: Dictionary = {}
		for k in Overall.KEYS:
			var gr: String = "L" if (k == "lan" or k == "buc" or k == "spa") else ("V" if k == "vis" else "F")
			var off: float = 9 * d if gr == "L" else (3 * d if gr == "V" else -7 * d)
			var cap: float = Progressione.cap_val(full, k, tl2 if gr == "L" else (tv2 if gr == "V" else tf2))
			s[k] = int(clampf(Js.arrotonda(lvl + off + rng.intervallo(-4, 4)), 28, cap))
		fuori.append({"n": disp, "label": etichetta, "full": full, "sur": o["sur"], "r": ruolo, "age": age, "tl": tl2, "tf": tf2, "tv": tv2, "s": s,
			"a": o["a"], "g": o["g"], "gen": o["gen"], "f": o["f"], "tot": tot, "trait": Tratti.trait_for(full, s, ruolo), "dev": Tratti.dev_of(full)})
	return fuori
