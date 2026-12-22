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
	var forze: PackedFloat64Array = []
	var gruppi: PackedInt32Array = []   # un numero per gruppo: due squadre dello stesso gruppo hanno lo stesso numero
	var visti: Array = []
	for t in seed:
		forze.append(float(rate.call(t)))
		var gr: Variant = grp.call(t)
		if not visti.has(gr):
			visti.append(gr)
		gruppi.append(visti.find(gr))
	var pools: Array = _sorteggio(seed, forze, gruppi)
	var N: Dictionary = {"seed": seed, "pools": pools, "tabs": pools.map(func(pl: Array) -> Dictionary: return TabelleUsa.fresh_tab(pl)), "sched": Calendario.round_robin(4), "pg": pools.map(func(_pl: Array) -> Array: return []),
			"rd": 0, "ord": null, "ko": [], "champ": null, "out": not q.has(me)}
	if ctx.get("bronze"):
		N["br"] = true
	return N


## Il sorteggio migliore fra i 13.824 possibili (24 ordini per ognuna delle tre fasce dopo le teste di serie), nello stesso ordine di prova della PWA: a parita' resta il primo trovato.
## I gironi si completano una fascia alla volta: le coppie dello stesso gruppo e le somme parziali si calcolano una volta per fascia, e un ramo che ha gia' piu' coppie
## del migliore si salta (le coppie possono solo aumentare e pesano 1e9 l'una). Le squadre dei gironi si scrivono solo alla fine.
static func _sorteggio(seed: Array, forze: PackedFloat64Array, gruppi: PackedInt32Array) -> Array:
	var tutte: Array = _t16_perms()
	# posti[p][g]: il posto nella fascia di chi va nel girone g con l'ordine p
	var posti: Array[PackedInt32Array] = []
	for pm: Array in tutte:
		var riga: PackedInt32Array = [0, 0, 0, 0]
		for i in 4:
			riga[pm[i]] = i
		posti.append(riga)
	var bs: float = INF
	var scelta: Array[PackedInt32Array] = []
	for a in posti:
		var conf_a: int = 0
		for g in 4:
			if gruppi[4 + a[g]] == gruppi[g]:
				conf_a += 1
		if conf_a * 1.0e9 >= bs:
			continue
		var a0: float = forze[0] + forze[4 + a[0]]
		var a1: float = forze[1] + forze[4 + a[1]]
		var a2: float = forze[2] + forze[4 + a[2]]
		var a3: float = forze[3] + forze[4 + a[3]]
		for b in posti:
			var conf_b: int = conf_a
			for g in 4:
				var gb: int = gruppi[8 + b[g]]
				if gb == gruppi[g] or gb == gruppi[4 + a[g]]:
					conf_b += 1
			if conf_b * 1.0e9 >= bs:
				continue
			var b0: float = a0 + forze[8 + b[0]]
			var b1: float = a1 + forze[8 + b[1]]
			var b2: float = a2 + forze[8 + b[2]]
			var b3: float = a3 + forze[8 + b[3]]
			for c in posti:
				var conf: int = conf_b
				for g in 4:
					var gc: int = gruppi[12 + c[g]]
					if gc == gruppi[g] or gc == gruppi[4 + a[g]] or gc == gruppi[8 + b[g]]:
						conf += 1
				if conf * 1.0e9 >= bs:
					continue
				var s0: float = b0 + forze[12 + c[0]]
				var s1: float = b1 + forze[12 + c[1]]
				var s2: float = b2 + forze[12 + c[2]]
				var s3: float = b3 + forze[12 + c[3]]
				var m: float = (s0 + s1 + s2 + s3) / 4.0
				var sc: float = conf * 1.0e9 + ((s0 - m) * (s0 - m) + (s1 - m) * (s1 - m) + (s2 - m) * (s2 - m) + (s3 - m) * (s3 - m))
				if sc < bs:
					bs = sc
					scelta = [a, b, c]
	var pools: Array = []
	for g in 4:
		pools.append([seed[g], seed[4 + scelta[0][g]], seed[8 + scelta[1][g]], seed[12 + scelta[2][g]]])
	return pools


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
