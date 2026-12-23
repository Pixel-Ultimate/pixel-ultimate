class_name RoseUsa
extends RefCounted
## Le rose dei club USA maschili. PWA: usFFof, usFFval, usFFabs, usAbP, usFl, usFFrole, usFFsplit, usFFextra, usFFskew, usRoster (35-usa/02-roster-usa.js).
## I giocatori veri dei Nationals 2026 (US_CORE), le stelle del mercato che ci giocano (US_STAR_CLUB), i dati Fantasy Ultimate (livello assoluto e ruolo dal rendimento), il riempimento generato:
## poi il livello di tutti tranne le stelle si sposta finche' la media dei 7 migliori e' quella del club (con un po' di spinta dal talento vero dei suoi migliori). `stagione` e' SV.season.

static var _ff_map: Dictionary = {}
static var _ff_map_pronto: bool = false
static var _ff_dev: Dictionary = {}
static var _ff_dev_pronto: bool = false


static func _chiave(s: String) -> String:
	return GiocatoriVeri.name_key(s)


## PWA: usFFof(club,sur,nm). La voce Fantasy di un giocatore di un club (null se non c'e').
static func ff_of(club: String, sur: String, nm: String) -> Variant:
	if not _ff_map_pronto:
		_ff_map_pronto = true
		var ff: Dictionary = Dati.usa()["ff"]
		for t in ff:
			var trovato: String = ""
			for n in ClubUsa.names():
				if (n as String).ends_with(t):
					trovato = n
					break
			if trovato == "":
				continue
			_ff_map[trovato] = {}
			for f in ff[t]:
				_ff_map[trovato][_chiave(str(f[0]))] = f
	var m: Variant = _ff_map.get(club)
	if m == null:
		return null
	return m.get(_chiave(nm + " " + sur))


## PWA: usFFval(f). Valore 0..1,3: meta' rendimento (punti a partita) e meta' costo (la stima di prima del torneo); il costo e' anche un pavimento (90%).
static func ff_val(f: Array) -> float:
	var pg: float = float(f[3]) / maxf(1.0, float(f[2]))
	var perf: float = sqrt(pg / 15.0) if pg > 0.0 else pg / 20.0
	var cost: float = minf(1.3, sqrt(maxf(0.0, float(f[1]) - 3.0) / 19.0))
	return maxf(0.5 * minf(1.1, perf) + 0.5 * cost, 0.9 * cost)


## PWA: usFFabs(f,m,aw). Overall assoluto (uguale per tutti i club): m e' l'Overall di mercato (pavimento -3), aw il livello minimo dai premi.
static func ff_abs(f: Array, m: float, aw: float) -> float:
	var a: float = 62.0 + 30.0 * ff_val(f)
	return clampf(maxf(maxf(a, m - 3.0 if m != 0.0 else 0.0), float(int(aw))), 40.0, 98.0)


static func ab_p(f: Array) -> float:
	return ff_abs(f, 0.0, 0.0)


## PWA: usFl(m,aw).
static func fl(m: float, aw: float) -> float:
	return maxf(m - 3.0 if m != 0.0 else 0.0, float(int(aw)))


## PWA: usFFrole(f). Il ruolo dai punteggi per ruolo: si cambia solo se uno e' nettamente avanti e il campione non e' minuscolo (null se no).
static func ff_role(f: Array) -> Variant:
	var a: Array = [["C", f[4]], ["H", f[5]], ["D", f[6]]]
	a = Js.ordina_stabile(a, func(x: Array, y: Array) -> float: return float(y[1] - x[1]))
	return a[0][0] if (a[0][1] >= 10 and float(a[0][1]) >= 1.4 * float(a[1][1])) else null


## PWA: usFFsplit(full). Cognome e nome da «nome cognome»: il cognome parte da una particella (van, de, di...) oppure e' l'ultima parola.
static func ff_split(full: String) -> Array:
	var w: PackedStringArray = full.split(" ")
	var re: RegEx = RegEx.create_from_string("(?i)^(van|von|de|del|della|da|di|le|la|st)$")
	var i: int = -1
	for k in range(1, w.size()):
		if re.search(w[k]) != null:
			i = k
			break
	var k2: int = i if i > 0 else w.size() - 1
	# solo app: «Alan Walker II» ha cognome «Walker II», non «II» (il numero d'ordine fa parte del cognome)
	if i <= 0 and k2 > 1 and not RegolePwa.solo_pwa and RegEx.create_from_string("^(II|III|IV|Jr\\.?|Sr\\.?)$").search(w[k2]) != null:
		k2 -= 1
	return [" ".join(w.slice(k2)), " ".join(w.slice(0, k2))]


static func _stelle_del_club(club: String) -> Array:
	var sc: Dictionary = Dati.usa()["star_club"]
	return Dati.stelle().filter(func(r: Array) -> bool: return sc.get(str(r[0]) + "|" + str(r[1])) == club)


static func _ff_chiave_club(club: String) -> Variant:
	for t in Dati.usa()["ff"]:
		if club.ends_with(t):
			return t
	return null


## PWA: usFFextra(club). Chi e' nei dati Fantasy del club ma non tra i giocatori che abbiamo gia' (stelle del mercato o US_CORE): [{f, sur, nm}].
static func ff_extra(club: String) -> Array:
	var t: Variant = _ff_chiave_club(club)
	if t == null:
		return []
	var have: Dictionary = {}
	for r in _stelle_del_club(club) + Dati.usa()["core"].get(club, []):
		have[_chiave(str(r[1]) + " " + str(r[0]))] = true
	var out: Array = []
	for f in Dati.usa()["ff"][t]:
		var k: String = _chiave(str(f[0]))
		if have.has(k) or GiocatoriVeri.us_out_chiave(k):
			continue
		var sn: Array = ff_split(str(f[0]))
		out.append({"f": f, "sur": sn[0], "nm": sn[1]})
	return out


## PWA: usEuCtx(sur,nm). Chi gioca anche in un club europeo e li' e' un punto di riferimento ha come livello minimo quello europeo (piu' 2).
static func eu_ctx(sur: String, nm: String, stagione: int) -> int:
	var e: int = RoseLega.ln_ctx_ovr(_chiave(nm + " " + sur), stagione)
	return e + 2 if e > 0 else 0


## PWA: usFFskew(club). Quanto i migliori 7 di un club (Overall assoluto dei dati Fantasy) stanno sopra o sotto il suo rating, meno la media di tutti i club con dati.
static func ff_skew(club: String, stagione: int) -> float:
	if not _ff_dev_pronto:
		_ff_dev_pronto = true
		var somma: float = 0.0
		var n: int = 0
		var usa: Dictionary = Dati.usa()
		for c in ClubUsa.names():
			var ab: Array = []
			for r in _stelle_del_club(c):
				var f: Variant = ff_of(c, r[0], r[1])
				if f != null:
					ab.append(ff_abs(f, float(r[4]), float(GiocatoriVeri.us_award(r[0], r[1]))))
			for r in usa["core"].get(c, []):
				if GiocatoriVeri.us_out(r[0], r[1]):
					continue
				var f2: Variant = ff_of(c, r[0], r[1])
				if f2 != null:
					ab.append(ff_abs(f2, 0.0, float(GiocatoriVeri.us_award(r[0], r[1]))))
			for x in ff_extra(c):
				ab.append(ff_abs(x["f"], 0.0, float(GiocatoriVeri.us_award(x["sur"], x["nm"]))))
			ab = ab.filter(func(a: float) -> bool: return a != 0.0)
			ab = Js.ordina_stabile(ab, func(a: float, b: float) -> float: return b - a)
			if ab.size() >= 7:
				var s7: float = ab[0]
				for i in range(1, 7):
					s7 += ab[i]
				_ff_dev[c] = s7 / 7.0 - float(ClubUsa.team()[c]["power"])
				somma += _ff_dev[c]
				n += 1
		for c in _ff_dev:
			_ff_dev[c] -= somma / float(n)
	return float(_ff_dev.get(club, 0.0))


static func _soft(x: float) -> float:
	return minf(94.0, 90.0 + (x - 90.0) * 0.5) if x > 90.0 else x


## PWA: usRoster(club,seedStr,opt). opt: {n: giocatori in rosa}. La tua rosa e' la stessa delle avversarie: nessun abbassamento di partenza.
static func us_roster(club: String, seed_str: String, opt: Dictionary, stagione: int) -> Array:
	var usa: Dictionary = Dati.usa()
	if usa["w_rosters"].has(club):
		return RoseDonne.uw_roster(club, seed_str, stagione)
	if ClubUsa.team()[club]["series"] == "UM":   # solo app: USA Mixed
		return RoseMixed.rosa(club, seed_str, stagione)
	var P: float = float(ClubUsa.team()[club]["power"])
	var rg: Rng = Rng.new(Js.hash_str(seed_str + "|usr|" + club))
	var specs: Array = []
	# le stelle del mercato che hanno i dati Fantasy (k: sf) prendono livello e ruolo dal rendimento come gli altri, ma restano loro; le altre (k: s) tengono l'Overall del mercato
	for r in _stelle_del_club(club):
		var f: Variant = ff_of(club, r[0], r[1])
		if f != null:
			specs.append({"k": "sf", "row": r, "ab": ab_p(f), "fl": fl(maxf(float(r[4]), float(eu_ctx(r[0], r[1], stagione))), float(GiocatoriVeri.us_award(r[0], r[1]))), "role": ff_role(f)})
		else:
			specs.append({"k": "s", "row": r})
	var real: Array = []
	var gone: Dictionary = RevisioneOvr.out_set(club)
	for r in usa["core"].get(club, []):
		if GiocatoriVeri.us_out(r[0], r[1]) or gone.has(_chiave(str(r[1]) + " " + str(r[0]))):
			continue
		var f2: Variant = ff_of(club, r[0], r[1])
		var ro: Variant = ff_role(f2) if f2 != null else null
		var ag: Array = GiocatoriVeri.us_age_of(r[0], r[1], int(r[2]))
		real.append({"k": "r", "row": [r[0], r[1], ag[0], ro if ro != null else r[3], r[4]], "ex": ag[1], "ab": ab_p(f2) if f2 != null else null,
				"fl": fl(float(eu_ctx(r[0], r[1], stagione)), float(GiocatoriVeri.us_award(r[0], r[1]))) if f2 != null else 0.0, "base": -1.0 + float(int(r[4]))})
	for x in ff_extra(club):
		var ag2: Array = GiocatoriVeri.us_age_of(x["sur"], x["nm"], 22 + Js.hash_str(Identita.seme(str(x["f"][0]))) % 12)
		var ro2: Variant = ff_role(x["f"])
		real.append({"k": "r", "row": [x["sur"], x["nm"], ag2[0], ro2 if ro2 != null else "C", 0], "ex": ag2[1], "ab": ab_p(x["f"]),
				"fl": fl(float(eu_ctx(x["sur"], x["nm"], stagione)), float(GiocatoriVeri.us_award(x["sur"], x["nm"]))), "base": 0.0})
	# una rosa ha al massimo 20 giocatori: le stelle restano sempre, poi i veri migliori
	var chiave_s: Callable = func(s: Dictionary) -> float: return maxf(float(s["ab"]), float(s["fl"])) if s["ab"] != null else P + float(s["base"])
	real = Js.ordina_stabile(real, func(a: Dictionary, b: Dictionary) -> float: return chiave_s.call(b) - chiave_s.call(a))
	for s in real.slice(0, maxi(0, 20 - specs.size())):
		specs.append(s)
	var N: int = mini(20, maxi(int(opt["n"]) if Js.vero(opt.get("n")) else 16, specs.size()))
	var have: Dictionary = {}
	for s in specs:
		have[_chiave(str(s["row"][1]) + " " + str(s["row"][0]))] = true
	var additions: Array = []
	for name in usa["roster_add"].get(club, []):
		var k: String = _chiave(str(name))
		if have.has(k) or GiocatoriVeri.us_out_chiave(k) or gone.has(_chiave(str(name))):
			continue
		have[k] = true
		additions.append(name)
	var used: Dictionary = {}
	for s in specs:
		used[str(s["row"][0]) + str(s["row"][1])] = true
	var ln: Array = usa["ln"]
	var fn: Array = usa["fn"]
	var i: int = 0
	while specs.size() < N:
		var name2: Variant = additions[i] if i < additions.size() else null
		var sur: String
		var nm: String
		while true:
			sur = ln[int(floorf(rg.prossimo() * ln.size()))]
			nm = fn[int(floorf(rg.prossimo() * fn.size()))]
			if not (used.has(sur + nm) or (name2 == null and have.has(_chiave(nm + " " + sur)))):
				break
		used[sur + nm] = true
		var h: int = specs.filter(func(s: Dictionary) -> bool: return s["row"][3] == "H").size()
		var role: String = "H" if h < 6 else ("D" if rg.prossimo() < 0.2 else "C")
		var age: int = 19 + int(floorf(rg.prossimo() * 13.0))
		var base: float = -2.0 - float(i) * 1.3 - rg.prossimo() * 3.0
		if name2 == null:
			specs.append({"k": "g", "row": [sur, nm, age, role], "base": base})
			i += 1
			continue
		# le iscrizioni documentano chi gioca; il profilo del posto in rosa conserva gli equilibri quando il club non ha dati sul rendimento dei singoli
		var slot_seed: String = sur + nm
		var sn: Array = ff_split(str(name2))
		sur = sn[0]
		nm = sn[1]
		var a2: Array = GiocatoriVeri.us_age_of(sur, nm, age)
		specs.append({"k": "r", "row": [sur, nm, a2[0], role], "base": base, "ex": a2[1], "slotSeed": slot_seed})
		i += 1
	# obiettivo del club: la sua forza spostata di meta' verso il talento vero dei suoi migliori 7 (al massimo 4 punti)
	var T: float = P + clampf(0.5 * ff_skew(club, stagione), -4.0, 4.0)
	var off: float = 0.0
	var out: Array = []
	for it in 7:
		out = []
		for s in specs:
			var sur2: String = s["row"][0]
			var nm2: String = s["row"][1]
			var rng: Rng = Rng.new(Js.hash_str(seed_str + "|" + club + "|" + (str(s["slotSeed"]) if Js.vero(s.get("slotSeed")) else Identita.seme(sur2 + nm2))))
			var lvl: float = _livello(s, P, off)
			if s["k"] == "s" or s["k"] == "sf":
				var row: Array = (s["row"] as Array).duplicate() if s["k"] == "sf" else s["row"]
				if s["k"] == "sf":
					row[3] = s["role"] if s["role"] != null else row[3]
					row[4] = Js.arrotonda(lvl)
				var o: Dictionary = GiocatoriVeri.star_player(row, rng, stagione)
				o["nat"] = club
				o["n"] = o["sur"]   # in partita si legge il cognome
				out.append(o)
				continue
			out.append(GiocatoriVeri.us_card(sur2, nm2, int(s["row"][2]), str(s["row"][3]), lvl, rng, {"gen": true} if s["k"] == "g" else ({} if s.get("ex") else {"ae": 1})))
		var d: float = T - Potenza.roster_level(out)
		if absf(d) < 0.35:
			break
		off = clampf(off + d, -34.0, 16.0)
	out = RevisioneOvr.fix(club, out, seed_str, "US", stagione)   # rosa del foglio di revisione 2026
	RevisioneOvr.applica_tornei(club, out)
	return SostituzioniAtleti.rosa(club, RoseLega.ln_roster_names(out))


## lv(s, off) di usRoster: livello di una voce: quello assoluto (con il minimo) o quello del club piu' il bonus del posto; mai sopra il limite di usCapOf.
static func _livello(s: Dictionary, P: float, off: float) -> float:
	var lv0: float
	if s["k"] == "s":
		lv0 = 0.0   # le stelle senza dati Fantasy tengono il loro Overall (non si usa)
	elif s.get("ab") != null:
		lv0 = maxf(float(s.get("fl", 0.0)), _soft(clampf(float(s["ab"]) + off, 36.0, 99.0)))
	else:
		lv0 = _soft(clampf(P + float(s["base"]) + off, 36.0, 99.0))
	return minf(float(GiocatoriVeri.us_cap_of(s["row"][0], s["row"][1])), lv0)
