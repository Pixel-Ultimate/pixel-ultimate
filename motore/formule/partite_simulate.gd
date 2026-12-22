class_name PartiteSimulate
extends RefCounted
## Partite simulate (carriera, tornei, Ultimate Team): stessa scala di forza delle partite giocate. PWA: 13-partite-simulate.js.
## Ricalibrato dopo la P1: una sola pendenza spiega tutto, 0,185 per punto di forza. Difficolta' dell'IA misurata su circa 1200 punti per livello: Medio vale 1,5 punti di forza, Difficile 2,7.

const SIM_K: float = 0.185
const SIM_KS: float = 0.185
const SIM_CAP: float = 12.0
const SIM_DIFF: Array = [0.0, -1.5, -2.7, -3.9]


## PWA: simPointP(diff). Probabilita' di vincere un punto, dato lo scarto di forza.
static func sim_point_p(diff: float) -> float:
	var c: float = clampf(diff, -SIM_CAP, SIM_CAP)
	return 1.0 / (1.0 + MathJs.exp(-(SIM_K * c + SIM_KS * (diff - c))))


## PWA: simMatch(myP,oppP,dlv,tgt). Una partita simulata a punti, fino a tgt (predefinito 7). Ritorna {a, b, p}.
static func sim_match(rng: Rng, my_p: float, opp_p: float, dlv: int, tgt: int = 0) -> Dictionary:
	var p: float = sim_point_p(my_p - opp_p + (SIM_DIFF[dlv] if (dlv >= 0 and dlv < SIM_DIFF.size()) else 0.0))
	var n: int = tgt if tgt != 0 else Campo.MATCH_TARGET
	var a: int = 0
	var b: int = 0
	while a < n and b < n:
		if rng.prossimo() < p:
			a += 1
		else:
			b += 1
	return {"a": a, "b": b, "p": p}


## PWA: simInjP(cond,inj). Rischio di infortunio di una partita simulata: basso finche' la condizione resta sopra 55, poi sale fino al 3% sotto 25.
static func sim_inj_p(cond: float, inj: Variant = null) -> float:
	return (0.0018 + 0.028 * clampf((55.0 - cond) / 30.0, 0.0, 1.0)) * (1.0 if inj == null else float(inj))


## PWA: matchWinP(p,tgt). Probabilita' di vincere la partita (ai tgt punti) data quella di vincere un punto.
static func match_win_p(p: float, tgt: int = 0) -> float:
	var n: int = tgt if tgt != 0 else Campo.MATCH_TARGET
	var f: Array = []
	for a in n + 1:
		var riga: Array = []
		for b in n + 1:
			riga.append(0.0)
		f.append(riga)
	for a in range(n, -1, -1):
		for b in range(n, -1, -1):
			if a == n and b == n:
				continue
			f[a][b] = 1.0 if a == n else (0.0 if b == n else p * f[a + 1][b] + (1.0 - p) * f[a][b + 1])
	return f[0][0]
