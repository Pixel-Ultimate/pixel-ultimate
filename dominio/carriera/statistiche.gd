class_name Statistiche
extends RefCounted
## Le statistiche individuali della carriera. PWA: carOf, addStats, seasonScore, simMatchStats, BLK_MATCH (30-carriera/07-obiettivi-statistiche-premi.js); LS_TOP, lsOf, lsMatch, lsSeasonStart, lsLive, lsAll
## (30-carriera/17-statistiche-campionato.js). Le tue statistiche sono in `p.car`; quelle degli avversari in `o.ss` (stagione) e `o.cs` (carriera).
## recordMatchStats (le statistiche vere di una partita giocata: p.m) arriva con il collegamento tra partita e carriera.

const BLK_MATCH: int = 5
const LS_TOP: int = 11   # i giocatori che ruotano in una partita


## PWA: carOf(p). Le statistiche di carriera del giocatore (le crea se mancano).
static func car_of(p: Dictionary) -> Dictionary:
	if not (p.get("car") is Dictionary):
		p["car"] = {"mp": 0, "g": 0, "a": 0, "b": 0, "ss": {"mp": 0, "g": 0, "a": 0, "b": 0}, "yrs": 0}
	return p["car"]


## PWA: addStats(p,g,a,b).
static func add_stats(p: Dictionary, g: int, a: int, b: int) -> void:
	var c: Dictionary = car_of(p)
	c["mp"] += 1
	c["g"] += g
	c["a"] += a
	c["b"] += b
	var ss: Dictionary = c["ss"]
	ss["mp"] += 1
	ss["g"] += g
	ss["a"] += a
	ss["b"] += b


## PWA: seasonScore(c). Il punteggio della stagione: mete e assist 2, difese 3.
static func season_score(c: Variant) -> int:
	return int(c["ss"]["g"]) * 2 + int(c["ss"]["a"]) * 2 + int(c["ss"]["b"]) * 3 if c is Dictionary else 0


## Una scelta pesata: pesi minimi 0,1; un numero a caso (r) estrae l'elemento.
static func _wp(rng: Rng, arr: Array, w: Callable) -> Variant:
	var t: float = 0.0
	var ws: Array = []
	for x in arr:
		var v: float = maxf(0.1, w.call(x))
		t += v
		ws.append(v)
	var r: float = rng.prossimo() * t
	for i in arr.size():
		r -= ws[i]
		if r <= 0.0:
			return arr[i]
	return arr[0]


## Solo app: la parte di mete e di assist che va agli Handler nelle partite simulate, la stessa misurata in campo (4,3% e 28%, su 15.000 mete). Con i pesi della PWA erano il 30% e il 69%:
## chi alternava partite giocate e simulate vedeva due sport diversi. La quota e' del ruolo intero, cosi' non dipende da quanti Handler ci sono in rosa ne' da quanto sono forti.
const QUOTA_H: Dictionary = {"g": 0.045, "a": 0.28}


## I pesi con cui si sceglie chi segna («g») o chi serve l'assist («a»). `chi`: le schede; `salta`: l'indice di chi ha segnato, o -1; `panchina`: true se dall'ottavo in poi si gioca meno.
static func pesi_simulata(chi: Array, cosa: String, salta: int, panchina: bool) -> Array:
	var pesi: Array = []
	var tot: Dictionary = {"H": 0.0, "C": 0.0}
	for i in chi.size():
		var ruolo: String = "H" if Overall.role_r(chi[i]) == "H" else "C"
		var v: float = 0.0
		if i != salta:
			v = maxf(0.1, _peso_ruolo_pwa(ruolo, cosa) * (Overall.rate(chi[i]["s"], "C" if cosa == "g" else "H") - 30.0)) * (0.45 if panchina and i >= 7 else 1.0)
		pesi.append(v)
		tot[ruolo] += v
	if RegolePwa.solo_pwa or tot["H"] <= 0.0 or tot["C"] <= 0.0:
		return pesi
	for i in chi.size():
		var h: bool = Overall.role_r(chi[i]) == "H"
		pesi[i] = pesi[i] * (QUOTA_H[cosa] / tot["H"] if h else (1.0 - QUOTA_H[cosa]) / tot["C"])
	return pesi


## Chi esce con quei pesi: un numero a caso solo, come nella PWA. Ritorna l'indice.
static func estrai(rng: Rng, pesi: Array) -> int:
	var tot: float = 0.0
	for v in pesi:
		tot += v
	var r: float = rng.prossimo() * tot
	for i in pesi.size():
		r -= pesi[i]
		if r <= 0.0:
			return i
	return 0


static func _peso_ruolo_pwa(ruolo: String, cosa: String) -> float:
	if cosa == "g":
		return 0.5 if ruolo == "H" else 1.5
	return 1.6 if ruolo == "H" else 0.6


## PWA: simMatchStats(goals). Dopo una partita simulata: mete e assist distribuiti tra chi sarebbe sceso in campo, secondo ruolo e qualita'.
static func sim_match_stats(sv: StatoCarriera, ctx: ContestoCarriera, goals: int) -> void:
	var ids: Array = RosaLinee.match_line(sv, "lineO") + RosaLinee.match_line(sv, "lineD")
	var set_: Array = []
	for id in ids:
		if not set_.has(id):
			set_.append(id)
	if set_.is_empty():
		return
	var pl: Array = set_.map(func(i: int) -> Dictionary: return sv.squad[i])
	var g: Dictionary = {}
	var a: Dictionary = {}
	var pesi_mete: Array = pesi_simulata(pl, "g", -1, false)
	for i in goals:
		var chi: int = estrai(ctx.rng, pesi_mete)
		var sc: Dictionary = pl[chi]
		var asi: Dictionary = pl[estrai(ctx.rng, pesi_simulata(pl, "a", chi, false))]
		g[sc["full"]] = int(g.get(sc["full"], 0)) + 1
		a[asi["full"]] = int(a.get(asi["full"], 0)) + 1
	var b: Dictionary = {}
	for i in int(Js.arrotonda(float(BLK_MATCH * Forza.car_len(sv)) / float(Campo.MATCH_TARGET))):
		var d: Dictionary = _wp(ctx.rng, pl, func(p: Dictionary) -> float: return Overall.rate(p["s"], "D") - 35.0)
		b[d["full"]] = int(b.get(d["full"], 0)) + 1
	for p in sv.squad:
		p["lm"] = null
	for p in pl:
		add_stats(p, int(g.get(p["full"], 0)), int(a.get(p["full"], 0)), int(b.get(p["full"], 0)))
		p["lm"] = {"g": int(g.get(p["full"], 0)), "a": int(a.get(p["full"], 0)), "b": int(b.get(p["full"], 0))}


static func _ls_of(o: Dictionary) -> Dictionary:
	if not (o.get("ss") is Dictionary):
		o["ss"] = {"mp": 0, "g": 0, "a": 0, "b": 0}
	return o["ss"]


## PWA: lsMatch(team,goals). Una partita del tuo girone assegna mete, assist e difese ai giocatori dell'altra squadra che scendono in campo.
static func ls_match(sv: StatoCarriera, ctx: ContestoCarriera, team: String, goals: int) -> void:
	var rost: Dictionary = sv.d.get("rost", {})
	var all: Variant = rost.get(team)
	if not (all is Array) or all.is_empty():
		return
	var ro: Array = Js.ordina_stabile(all.filter(func(o: Dictionary) -> bool: return not o.get("out")), func(x: Dictionary, y: Dictionary) -> float: return Overall.ovr_x(y) - Overall.ovr_x(x)).slice(0, LS_TOP)
	if ro.is_empty():
		return
	var pick: Callable = func(w: Callable, skip: int) -> int:
		var tot: float = 0.0
		var ws: Array = []
		for i in ro.size():
			var v: float = 0.0 if i == skip else maxf(0.1, w.call(ro[i])) * (1.0 if i < 7 else 0.45)
			tot += v
			ws.append(v)
		var r: float = ctx.rng.prossimo() * tot
		for i in ro.size():
			r -= ws[i]
			if r <= 0.0:
				return i
		return 0
	for o in ro:
		_ls_of(o)["mp"] += 1
	var pesi_mete: Array = pesi_simulata(ro, "g", -1, true)
	for i in goals:
		var sc: int = estrai(ctx.rng, pesi_mete)
		_ls_of(ro[sc])["g"] += 1
		var asi: int = estrai(ctx.rng, pesi_simulata(ro, "a", sc, true))
		_ls_of(ro[asi])["a"] += 1
	var nb: int = int(Js.arrotonda(float(BLK_MATCH * Forza.car_len(sv)) / float(Campo.MATCH_TARGET)))
	for i in nb:
		_ls_of(ro[pick.call(func(o: Dictionary) -> float: return Overall.rate(o["s"], "D") - 35.0, -1)])["b"] += 1


## PWA: lsSeasonStart(). Inizio stagione: la stagione appena finita entra nella carriera di ciascuno e il contatore riparte.
static func ls_season_start(sv: StatoCarriera) -> void:
	var rost: Dictionary = sv.d.get("rost", {})
	for n in rost:
		for o in rost[n]:
			if o.get("ss") is Dictionary:
				var ss: Dictionary = o["ss"]
				if ss.get("mp"):
					if not (o.get("cs") is Dictionary):
						o["cs"] = {"mp": 0, "g": 0, "a": 0, "b": 0, "yrs": 0}
					var c: Dictionary = o["cs"]
					c["mp"] += ss["mp"]
					c["g"] += ss["g"]
					c["a"] += ss["a"]
					c["b"] += ss["b"]
					c["yrs"] += 1
				o.erase("ss")
	sv.d["lsOn"] = sv.season


## PWA: lsLive().
static func ls_live(sv: StatoCarriera) -> bool:
	return sv.d.get("lsOn") != null and int(sv.d["lsOn"]) == sv.season


## PWA: lsAll(sr). L'elenco per le graduatorie del tuo campionato: i tuoi (statistiche vere) e gli avversari.
static func ls_all(sv: StatoCarriera, sr: String = "") -> Array:
	var out: Array = []
	var mem: Dictionary = sv.d.get("mem", {})
	var rost: Dictionary = sv.d.get("rost", {})
	for n in mem.get(sr if sr != "" else sv.sr, []):
		if n == sv.team:
			for p in sv.squad:
				var c: Variant = p.get("car")
				if c is Dictionary and c["ss"]["mp"] > 0:
					out.append({"name": p.get("label") if p.get("label") else (p.get("name") if p.get("name") else p.get("n")), "team": n, "age": p["age"], "pos": Overall.pos_of(p), "g": c["ss"]["g"], "a": c["ss"]["a"], "b": c["ss"]["b"], "mp": c["ss"]["mp"], "mine": true, "full": p["full"]})
			continue
		for o in rost.get(n, []):
			if o.get("ss") is Dictionary and o["ss"]["mp"] > 0:
				out.append({"name": o.get("label") if o.get("label") else o.get("n"), "team": n, "age": o["age"], "pos": Overall.pos_of(o), "g": o["ss"]["g"], "a": o["ss"]["a"], "b": o["ss"]["b"], "mp": o["ss"]["mp"], "mine": false})
	return out
