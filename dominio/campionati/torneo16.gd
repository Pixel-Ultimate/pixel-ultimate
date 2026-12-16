class_name Torneo16
extends RefCounted
## Torneo a 16 squadre: gironi da 4, prequarti, quarti, semifinali, finale. PWA: t16Perms, t16Begin, t16Pool, t16User, t16Round, t16Quarters (34-torneo16/01-torneo16.js).
## Motore comune ai Nationals USA e agli EUCF europei: 16 squadre in 4 fasce di ranking, ogni girone ne prende una per fascia; 3 partite a girone; le prime ai quarti, le seconde e le terze ai prequarti
## (2ª contro 3ª di un altro girone), le quarte fuori dalla corsa al titolo. Nessun accoppiamento duplicato.
## Stato N: {seed, pools, tabs, sched, pg, rd, ord, ko, champ, out, br?}: rd = turno (0-2 gironi, 3 prequarti, 4 quarti, 5 semifinali, 6 finale, 7 concluso); ko[0..3] = prequarti, quarti, semifinali, finale;
## ogni partita e' [a, b, punti a, punti b, vincitrice]. Con br (solo EUCF) ko[3] ha due partite: la finale e la finale per il 3° posto.
## Il contesto ctx collega il torneo al campionato: {rate: Callable(t) -> forza, grp: Callable(t) -> gruppo da tenere in gironi diversi, play: Callable(a, b) -> partita simulata, bronze: bool}.

static var _perms: Array = []


## PWA: t16Perms(n). Tutte le permutazioni di 0..n-1, nell'ordine in cui le costruisce la PWA.
static func perms(n: int) -> Array:
	if n == 1:
		return [[0]]
	var out: Array = []
	for p in perms(n - 1):
		for i in range(p.size() + 1):
			out.append((p as Array).slice(0, i) + [n - 1] + (p as Array).slice(i))
	return out


static func _t16_perms() -> Array:
	if _perms.is_empty():
		_perms = perms(4)
	return _perms


## PWA: t16Begin(ctx,q,me). Sorteggia i gironi: quattro fasce del ranking, ogni girone ne prende una per fascia; tra tutti i sorteggi possibili si sceglie quello con meno squadre dello stesso gruppo
## nello stesso girone e, a parita', i gironi piu' bilanciati.
static func begin(ctx: Dictionary, q: Array, me: String) -> Dictionary:
	var rate: Callable = ctx["rate"]
	var grp: Callable = ctx["grp"]
	var seed: Array = Js.ordina_stabile(q, func(x: String, y: String) -> float:
		var d: float = float(rate.call(y)) - float(rate.call(x))
		return d if d != 0.0 else (-1.0 if x < y else 1.0))
	var pools: Array = []
	var bs: float = INF
	var tutte: Array = _t16_perms()
	var forze: Dictionary = {}
	for t in seed:
		forze[t] = float(rate.call(t))
	var gruppi: Dictionary = {}
	for t in seed:
		gruppi[t] = grp.call(t)
	for a in tutte:
		for b in tutte:
			for c in tutte:
				var pl: Array = [[seed[0]], [seed[1]], [seed[2]], [seed[3]]]
				var fp: Array = [[1, a], [2, b], [3, c]]
				for e in fp:
					var f: int = e[0]
					var pm: Array = e[1]
					for i in 4:
						pl[pm[i]].append(seed[f * 4 + i])
				var conf: int = 0
				for p in pl:
					var visti: Dictionary = {}
					for t in p:
						visti[gruppi[t]] = true
					conf += p.size() - visti.size()
				var sums: Array = []
				for p in pl:
					var s: float = 0.0
					for t in p:
						s += forze[t]
					sums.append(s)
				var m: float = (sums[0] + sums[1] + sums[2] + sums[3]) / 4.0
				var v: float = 0.0
				for y in sums:
					v += (y - m) * (y - m)
				var sc: float = float(conf) * 1.0e9 + v
				if sc < bs:
					bs = sc
					pools = pl
	var N: Dictionary = {"seed": seed, "pools": pools, "tabs": pools.map(func(pl: Array) -> Dictionary: return TabelleUsa.fresh_tab(pl)), "sched": Calendario.round_robin(4), "pg": pools.map(func(_pl: Array) -> Array: return []),
			"rd": 0, "ord": null, "ko": [], "champ": null, "out": not q.has(me)}
	if ctx.get("bronze"):
		N["br"] = true
	return N


## PWA: t16Pool(N,t). Il girone di una squadra (-1 se non c'e').
static func pool_of(N: Dictionary, t: String) -> int:
	for i in (N["pools"] as Array).size():
		if (N["pools"][i] as Array).has(t):
			return i
	return -1


## PWA: t16User(N,me). La tua partita nel turno in corso: {opp} oppure null.
static func user(N: Dictionary, me: String) -> Variant:
	var rd: int = N["rd"]
	if rd > 6 or N["out"]:
		return null
	if rd < 3:
		var p: int = pool_of(N, me)
		if p < 0:
			return null
		var pl: Array = N["pools"][p]
		for e in N["sched"][rd]:
			if pl[e[0]] == me or pl[e[1]] == me:
				return {"opp": pl[e[1]] if pl[e[0]] == me else pl[e[0]]}
		return null
	var ko: Array = N["ko"]
	if rd - 3 >= ko.size() or ko[rd - 3] == null:
		return null
	for m in ko[rd - 3]:
		if m[0] == me or m[1] == me:
			return {"opp": m[1] if m[0] == me else m[0]}
	return null


static func _gioca(ctx: Dictionary, rec: Variant, a: String, b: String) -> Array:
	if rec != null and ((rec[0] == a and rec[1] == b) or (rec[0] == b and rec[1] == a)):
		return rec if rec[0] == a else [a, b, rec[3], rec[2], rec[4]]   # l'ordine delle squadre resta quello del tabellone
	return (ctx["play"] as Callable).call(a, b)


## PWA: t16Round(ctx,N,rec). Gioca il turno in corso: la tua partita (rec, gia' giocata e gia' contata nel ranking) e tutte le altre, simulate.
static func gioca_turno(ctx: Dictionary, N: Dictionary, rec: Variant) -> void:
	var rd: int = N["rd"]
	if rd < 3:
		for p in (N["pools"] as Array).size():
			var pl: Array = N["pools"][p]
			var giorn: Array = []
			for e in N["sched"][rd]:
				var m: Array = _gioca(ctx, rec, pl[e[0]], pl[e[1]])
				TabelleUsa.add_res(N["tabs"][p], m[0], m[1], int(m[2]), int(m[3]))
				giorn.append(m)
			N["pg"][p].resize(maxi(N["pg"][p].size(), rd + 1))
			N["pg"][p][rd] = giorn
		if rd == 2:   # gironi finiti: prime ai quarti, seconde e terze ai prequarti (2ª contro 3ª di un altro girone), quarte fuori
			var ord: Array = []
			for p in (N["pools"] as Array).size():
				ord.append(TabelleUsa.ranking(N["tabs"][p], N["pools"][p]))
			N["ord"] = ord
			N["ko"] = [[[ord[0][1], ord[1][2], null, null, null], [ord[1][1], ord[2][2], null, null, null], [ord[2][1], ord[3][2], null, null, null], [ord[3][1], ord[0][2], null, null, null]]]
	else:
		var L: Array = N["ko"][rd - 3]
		for k in L.size():
			L[k] = _gioca(ctx, rec, L[k][0], L[k][1])
		var ko: Array = N["ko"]
		if rd == 3:
			quarters(ctx, N)
		elif rd == 4:
			ko.resize(3)
			ko[2] = [[ko[1][0][4], ko[1][1][4], null, null, null], [ko[1][2][4], ko[1][3][4], null, null, null]]
		elif rd == 5:
			ko.resize(4)
			ko[3] = [[ko[2][0][4], ko[2][1][4], null, null, null]]
			if N.get("br"):
				var perd: Array = (ko[2] as Array).map(func(m: Array) -> Variant: return m[1] if m[4] == m[0] else m[0])
				ko[3].append(perd + [null, null, null])   # finale per il 3° posto fra le perdenti
		else:
			N["champ"] = ko[3][0][4]
	N["rd"] = rd + 1


## PWA: t16Quarters(ctx,N). I quarti: le 4 prime dei gironi (teste di serie per punti e differenza mete) contro le vincitrici dei prequarti. Nessuna rivincita di girone; due vincitrici dei prequarti
## dello stesso girone finiscono in meta' tabellone diverse (non si incontrano prima della finale).
static func quarters(ctx: Dictionary, N: Dictionary) -> void:
	var rate: Callable = ctx["rate"]
	var pr: Dictionary = {}
	for t in N["seed"]:
		pr[t] = float(rate.call(t))
	var teste: Array = []
	for p in (N["ord"] as Array).size():
		var t: String = N["ord"][p][0]
		teste.append({"t": t, "p": p, "s": N["tabs"][p][t]})
	teste = Js.ordina_stabile(teste, func(a: Dictionary, b: Dictionary) -> float:
		var d: float = float(b["s"]["pts"] - a["s"]["pts"])
		if d != 0.0:
			return d
		d = float((b["s"]["pf"] - b["s"]["pa"]) - (a["s"]["pf"] - a["s"]["pa"]))
		if d != 0.0:
			return d
		return pr[b["t"]] - pr[a["t"]])
	var heads: Array = teste.map(func(x: Dictionary) -> String: return x["t"])
	var w: Array = (N["ko"][0] as Array).map(func(m: Array) -> String: return m[4])
	var best: Array = []
	var bs: float = INF
	var slot: Array = [0, 3, 2, 1]
	for pm in _t16_perms():   # pm[i] = quale vincitrice dei prequarti incontra la testa di serie i; slot del tabellone: 1ª, 4ª, 3ª, 2ª
		var c: float = 0.0
		for i in 4:
			if pool_of(N, heads[i]) == pool_of(N, w[pm[i]]):
				c += 1.0e6
			c += pr[heads[i]] * pr[w[pm[i]]] / 1.0e4
		for a in 4:
			for b in range(a + 1, 4):
				if pool_of(N, w[pm[a]]) == pool_of(N, w[pm[b]]) and ((slot[a] < 2) == (slot[b] < 2)):
					c += 1.0e3
		if c < bs:
			bs = c
			best = pm
	var q: Array = [null, null, null, null]
	for k in 4:
		var s: int = slot[k]
		q[k] = [heads[s], w[best[s]], null, null, null]   # slot 0: testa 1 · slot 1: testa 4 · slot 2: testa 3 · slot 3: testa 2
	(N["ko"] as Array).resize(2)
	N["ko"][1] = q
