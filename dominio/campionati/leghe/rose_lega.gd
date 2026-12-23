class_name RoseLega
extends RefCounted
## Le rose dei club delle leghe europee (maschili). PWA: LN_STAR_CLUB, lnDual, lnCtxOvr, lnShape, lnRoster, lnRosterNames (37-leghe/02-roster-lega.js).
## La rosa di un club e' fatta come quella dei club USA: i giocatori veri delle tabelle, le stelle del mercato che ci giocano (tengono l'Overall del mercato), un riempimento con nomi del paese
## fino a 16 giocatori; poi si sposta il livello di tutti tranne le stelle finche' la media dei 7 migliori e' quella del club. `stagione` e' SV.season (le stelle invecchiano di una stagione per stagione).
## Le rose delle leghe femminili (womenRoster) sono in `RoseDonne`.

# Indici delle tabelle fisse, nello stesso ordine dei dati originali.
static var _esclusi: Dictionary = {}
static var _stelle_per_club: Dictionary = {}
static var _dual: Dictionary = {}
static var _key_club: Dictionary = {}
static var _key_club_pronto: bool = false
static var _ctx_ro: Dictionary = {}


static func chiave_stella(r: Array) -> String:
	return str(r[0]) + "|" + str(r[1])


## PWA: lnDual(sur,nm). L'Overall europeo di chi gioca in due leghe (0 = nessuno).
static func ln_dual(sur: String, nm: String) -> int:
	if _dual.is_empty():
		var d: Dictionary = Dati.leghe()["dual"]
		for n in d:
			_dual[GiocatoriVeri.name_key(n)] = d[n]
	return int(_dual.get(GiocatoriVeri.name_key(nm + " " + sur), 0))


## LN_OUT: chi non compare nei club europei.
static func ln_out(k: String) -> bool:
	if _esclusi.is_empty():
		for n in Dati.leghe()["out"]:
			_esclusi[GiocatoriVeri.name_key(str(n))] = true
	return _esclusi.has(k)


## PWA: lnCtxOvr(k). L'Overall che un giocatore ha davvero nel suo club europeo (0 se non gioca in Europa). I nomi comuni non si uniscono.
static func ln_ctx_ovr(k: String, stagione: int) -> int:
	if GiocatoriVeri.omonimi().has(k):
		return 0
	if not _key_club_pronto:
		_key_club_pronto = true
		var leghe: Dictionary = Dati.leghe()
		for lk in FormatiLeghe.ids():
			if FormatiLeghe.donne(lk):
				continue
			var cl: Dictionary = leghe["pl"][lk]
			for club in cl:
				for r in cl[club]:
					var key: String = GiocatoriVeri.name_key(str(r[1]) + " " + str(r[0]))
					if not _key_club.has(key) and not ln_out(key):
						_key_club[key] = club
		for r in Dati.stelle():
			var c: Variant = leghe["star_club"].get(chiave_stella(r))
			if c != null:
				_key_club[GiocatoriVeri.name_key(str(r[1]) + " " + str(r[0]))] = c
	if not _key_club.has(k):
		return 0
	var club2: String = _key_club[k]
	if not _ctx_ro.has(club2):
		_ctx_ro[club2] = ln_roster(club2, "ctx", {}, stagione)
	for x in _ctx_ro[club2]:
		var nome: String = str(x["label"]) if Js.vero(x.get("label")) else str(x["n"])
		if GiocatoriVeri.name_key(nome) == k:
			return Overall.ovr(x)
	return 0


## PWA: lnShape(j). Il giocatore al posto j (0 = il migliore) sta a P + lnShape(j): i primi 7 hanno media 0.
static func ln_shape(j: int) -> float:
	return 4.2 - 1.45 * float(j) if j < 7 else -4.5 - 0.65 * float(j - 6)


## PWA: lnRosterNames(out). Due compagni con lo stesso cognome: si aggiunge l'iniziale.
static func ln_roster_names(out: Array) -> Array:
	var cnt: Dictionary = {}
	for o in out:
		cnt[o["n"]] = int(cnt.get(o["n"], 0)) + 1
	for o in out:
		if cnt[o["n"]] > 1:
			var lb: String = str(o["label"]) if Js.vero(o.get("label")) else "?"
			o["n"] = str(o["sur"]) + " " + lb.left(1) + "."
	return out


static func _pivot(specs: Array, cond: Callable) -> int:
	var n: int = 0
	for s in specs:
		if cond.call(s):
			n += 1
	return n


## PWA: lnRoster(club,seedStr,opt). opt: {p: forza, n: giocatori}. Vedi il commento del file.
static func ln_roster(club: String, seed_str: String, opt: Dictionary, stagione: int) -> Array:
	var B: Dictionary = FormatiLeghe.by()[club]
	if FormatiLeghe.donne(B["lk"]):
		return RoseDonne.women_roster(club, seed_str, stagione)
	if FormatiLeghe.mixed(B["lk"]):   # solo app
		return RoseMixed.rosa(club, seed_str, stagione)
	var leghe: Dictionary = Dati.leghe()
	var P: float = float(opt["p"]) if opt.has("p") else float(B["p"])
	var rg: Rng = Rng.new(Js.hash_str(seed_str + "|lnr|" + club))
	var specs: Array = []
	if _stelle_per_club.is_empty():
		for r in Dati.stelle():
			var nome: Variant = leghe["star_club"].get(chiave_stella(r))
			if nome != null:
				_stelle_per_club.get_or_add(nome, []).append(r)
	for r in _stelle_per_club.get(club, []):
		specs.append({"k": "s", "row": r})
	var star: Dictionary = {}
	for s in specs:
		star[GiocatoriVeri.name_key(str(s["row"][1]) + " " + str(s["row"][0]))] = true   # chi e' gia' una stella non si ripete dalle tabelle
	var gone: Dictionary = RevisioneOvr.out_set(club)
	var real: Array = []
	var bonus: Dictionary = leghe["bonus_fix"].get(club, {})
	for r in leghe["pl"][B["lk"]].get(club, []):
		var k: String = GiocatoriVeri.name_key(str(r[1]) + " " + str(r[0]))
		if star.has(k) or ln_out(k) or gone.has(k):
			continue
		var full: String = str(r[1]) + " " + str(r[0])
		var ag: Array = GiocatoriVeri.ln_club_age(club, full, GiocatoriVeri.ln_age_of(full, int(r[2]), int(r[3])))
		var base: float = -1.0 + (float(bonus[full]) if bonus.has(full) else float(r[5]))
		real.append({"k": "r", "row": [r[0], r[1], ag[0], r[4], 0], "ex": ag[1], "base": base, "fx": ln_dual(str(r[0]), str(r[1]))})
	real = Js.ordina_stabile(real, func(a: Dictionary, b: Dictionary) -> float: return (100.0 if b["fx"] > 0 else b["base"]) - (100.0 if a["fx"] > 0 else a["base"]))
	for s in real.slice(0, maxi(0, 20 - specs.size())):   # una rosa ha al massimo 20 giocatori
		specs.append(s)
	var roster_max: int = 23 if club == "M.U.C." else 20   # conserva anche i rinforzi documentati rimasti fuori dopo l'integrazione Mixed
	var N: int = mini(roster_max, maxi(int(opt["n"]) if opt.has("n") else (roster_max if club == "M.U.C." else 16), specs.size()))
	var used: Dictionary = {}
	for s in specs:
		used[str(s["row"][0]) + str(s["row"][1])] = true
	var pool: Dictionary = leghe["pool"][B["lk"]]
	var fonti: Variant = GiocatoriVeri.fonti_rosa(B["lk"])
	var extras: Array = fonti["names"].get(club, []) if fonti != null else []
	var have: Dictionary = {}
	if not extras.is_empty():
		for s in specs:
			have[GiocatoriVeri.name_key(str(s["row"][1]) + " " + str(s["row"][0]))] = true
	var additions: Array = []
	for e in extras:
		var k2: String = GiocatoriVeri.name_key(str(e[1]) + " " + str(e[0]))
		if have.has(k2) or gone.has(k2) or ln_out(k2):
			continue
		have[k2] = true
		additions.append(e)
	var i: int = 0
	while specs.size() < N:   # riempimento: nomi del paese, ruoli bilanciati (almeno 6 handler), livello decrescente
		var name: Variant = additions[i] if i < additions.size() else null
		var sur: String
		var nm: String
		while true:
			sur = pool["l"][int(floorf(rg.prossimo() * pool["l"].size()))]
			nm = pool["f"][int(floorf(rg.prossimo() * pool["f"].size()))]
			if not (used.has(sur + nm) or (name == null and not additions.is_empty() and have.has(GiocatoriVeri.name_key(nm + " " + sur)))):
				break
		used[sur + nm] = true
		var h: int = _pivot(specs, func(s: Dictionary) -> bool: return s["row"][3] == "H")
		var role: String = "H" if h < 6 else ("D" if rg.prossimo() < 0.2 else "C")
		var age: int = 19 + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 4.0))
		var base2: float = -2.0 - float(i) * 1.3 - rg.prossimo() * 3.0
		if name == null:
			specs.append({"k": "g", "row": [sur, nm, age, role], "base": base2})
			i += 1
			continue
		var slot_seed: String = sur + nm   # l'iscrizione conferma il nome; il posto in rosa conserva il profilo di gioco
		sur = name[0]
		nm = name[1]
		var full2: String = nm + " " + sur
		var ag2: Array = GiocatoriVeri.ln_club_age(club, full2, GiocatoriVeri.ln_age_of(full2, 0, 0))
		specs.append({"k": "g", "row": [sur, nm, ag2[0], role], "base": base2, "ex": ag2[1], "slotSeed": slot_seed})
		i += 1
	# posti: i fissi (stelle e doppioni) tengono il loro livello; gli altri si ordinano per rendimento (base) e prendono il livello del loro posto, a partire da meta' dei fissi
	var fisso: Callable = func(s: Dictionary) -> bool: return s["k"] == "s" or int(s.get("fx", 0)) > 0
	var jr: Rng = Rng.new(Js.hash_str(seed_str + "|jit|" + club))
	var n_fix: int = _pivot(specs, fisso)
	var j0: int = n_fix / 2
	var rl: Array = specs.filter(func(s: Dictionary) -> bool: return not fisso.call(s) and s["k"] == "r")
	var kn: int = _pivot(rl, func(s: Dictionary) -> bool: return s["base"] > -4.0)
	var sc: float = 1.0 if kn >= 5 else 0.5 + 0.1 * float(kn)
	for s in rl:
		s["jk"] = s["base"] + (0.0 if s["base"] > -4.0 else 3.0 * (jr.prossimo() - 0.5))
	var free: Array = Js.ordina_stabile(rl, func(a: Dictionary, b: Dictionary) -> float: return b["jk"] - a["jk"])
	for s in specs:
		if s["k"] == "g":
			free.append(s)
	var boost: Array = leghe["boost"].get(club, [])
	for j in free.size():
		var s: Dictionary = free[j]
		var jj: int = j0 + j
		s["lv"] = (sc if jj < 7 else 1.0) * ln_shape(jj) + (clampf(0.12 * s["base"], -1.0, 1.0) if (jj < 7 and s["k"] == "r" and s["base"] > -4.0) else 0.0) + (float(boost[j]) if j < boost.size() else 0.0)
	# la stella migliore del club resta la migliore: chi non e' fisso non la supera
	var cap_free: float = 99.0
	if n_fix > 0:
		var m: float = -INF
		for s in specs:
			if fisso.call(s):
				m = maxf(m, maxf(Js.arrotonda(float(s["row"][4])), minf(95.0, Js.arrotonda(P + 1.0))) if s["k"] == "s" else float(s["fx"]))
		cap_free = m - 1.0
	var off: float = 0.0
	var out: Array = []
	for it in 7:
		out = []
		for s in specs:
			var sur2: String = s["row"][0]
			var nm2: String = s["row"][1]
			var age2: int = int(s["row"][2])
			var role2: String = str(s["row"][3])
			var rng: Rng = Rng.new(Js.hash_str(seed_str + "|" + club + "|" + (str(s["slotSeed"]) if Js.vero(s.get("slotSeed")) else Identita.seme(sur2 + nm2))))
			if s["k"] == "s":   # una stella tiene l'Overall del mercato, ma in un club forte non sta sotto la media dei compagni
				var row: Array = (s["row"] as Array).duplicate()
				row[4] = maxf(Js.arrotonda(float(row[4])), minf(95.0, Js.arrotonda(P + 1.0)))
				var o: Dictionary = GiocatoriVeri.star_player(row, rng, stagione)
				o["nat"] = club
				o["n"] = o["sur"]   # in partita si legge il cognome
				out.append(o)
				continue
			if int(s.get("fx", 0)) > 0:
				out.append(GiocatoriVeri.us_card(sur2, nm2, age2, role2, float(s["fx"]), rng, {} if s.get("ex") else {"ae": 1}))
				continue
			var lvl: float = minf(cap_free, maxf(clampf(P + s["lv"] + off, 36.0, 95.0), float(GiocatoriVeri.us_award(sur2, nm2))))
			var extra: Dictionary = {"gen": true} if (s["k"] == "g" and not Js.vero(s.get("slotSeed"))) else ({} if s.get("ex") else {"ae": 1})
			out.append(GiocatoriVeri.us_card(sur2, nm2, age2, role2, lvl, rng, extra))
		var d: float = P - Potenza.roster_level(out)
		if absf(d) < 0.35:
			break
		off = clampf(off + d, 0.0, 4.0) if n_fix > 0 else clampf(off + d, -8.0, 8.0)   # con i fissi si puo' solo alzare
	out = RevisioneOvr.fix(club, out, seed_str, "LN", stagione)   # rosa del foglio di revisione 2026
	RevisioneOvr.applica_tornei(club, out)
	return SostituzioniAtleti.rosa(club, ln_roster_names(out))
