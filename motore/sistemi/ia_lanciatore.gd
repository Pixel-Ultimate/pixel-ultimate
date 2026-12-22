class_name IaLanciatore
extends SistemaSim
## IA del lanciatore (avversario; nei test anche per la tua squadra) e pull. PWA: 09-ia-lanciatore-pull.js.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID
const SPARO_D: float = Campo.SPARO_D
const PULL_TH: float = 0.88
const PULL_SPEED: float = 1.12   # velocita' del disco in volo al pull (1 = com'era)
## Un buon pull e un gran pull devono costare fatica: PULL_ERR moltiplica l'errore del colpo, PULL_GD metri dentro la meta di chi riceve e PULL_GM metri dalla linea
## laterale per il gran pull. L'IA mira a PULL_AIM metri dentro la meta.
const PULL_ERR: float = 1.3
const PULL_GD: float = 9.0
const PULL_GM: float = 5.5
const PULL_AIM: float = 10.0
## Solo per chi gioca: le barre vanno piu' in fretta (PULL_PER) e il colpo ha un errore in piu' (PULL_HUM = [moltiplicatore, metri minimi, gradi minimi]).
const PULL_PER: float = 0.5
const PULL_HUM: Array = [1.5, 2.0, 1.0]
## La zona verde di chi gioca e' piu' stretta: PULL_HQ = [metri minimi dentro la meta per un Buon pull, metri minimi dalla linea laterale per un Buon pull, per un Gran pull].
const PULL_HQ: Array = [4.0, 5.0, 7.0]
const PULL_G0: float = 0.74
const PULL_SW: float = 0.42
## Alla presa, per ciascun livello di qualita' del pull: stall di partenza di chi riceve, quanto aspettano i tagliatori (moltiplicatore), +k alla velocita' dei difensori
## (k > 0) o dei ricevitori (k < 0) per PULL_EDGE_T secondi, thr punti in piu' (o in meno) ai lanci di chi riceve.
const PULL_EDGE_T: float = 6.0
const PULL_OOB_GAIN: float = 6.0
## Solo nell'app (docs/DIFFERENZE-NOTE.md, «Volo del pull»): l'errore sta nelle condizioni di lancio (velocita' in frazione, angoli in gradi), non nel punto d'arrivo.
## [errore fisso, errore per punto di bravura sotto 100], moltiplicati per PULL_ERR_UMANO (e la difficolta') o PULL_ERR_IA. PULL_ERR_MAX: oltre questi scarti non si va.
const PULL_ERR_VEL: Array = [0.009, 0.0006]
const PULL_ERR_ANG: Array = [0.5, 0.035]
const PULL_ERR_UMANO: Array = [2.3, 2.2]
const PULL_ERR_IA: Array = [1.3, 1.3]
const PULL_ERR_MAX: float = 2.2
const PULL_AIM_APP: Array = [8.0, 0.35]   # l'IA mira a 8 m dentro la meta, 0,35 m in meno per ogni m/s di vento a favore
const PULL_ARIA_BRAVURA: float = 0.002    # chi e' piu' bravo tiene il disco piu' in aria: per punto di bravura sopra o sotto 60
const PULL_LATO_APP: float = 0.5          # il disco si raccoglie dove cade, fino a mezzo metro dalla linea laterale (PWA 3 m)
const PULL_EDGE: Array = [{"stall": 0.0, "cut": 0.6, "k": -0.05, "thr": 6.0}, {"stall": 0.0, "cut": 0.8, "k": -0.03, "thr": 3.5}, {"stall": 1.5, "cut": 1.15, "k": 0.03, "thr": -3.0}, {"stall": 3.0, "cut": 1.7, "k": 0.07, "thr": -12.0}]


## PWA: aiProb(th,q). Probabilita' di completare un lancio piatto verso il compagno (dove sta andando).
func ai_prob(th: GiocatoreSim, q: GiocatoreSim) -> float:
	var dist: float = MathJs.hypot(q.x - th.x, q.y - th.y)
	var tt: float = s.lanci.flight_time(dist, false, dist >= SPARO_D)
	return s.lanci.estimate_throw(th, clampf(q.x + q.vx * tt * 0.8, 0.5, FIELD_L - 0.5), clampf(q.y + q.vy * tt * 0.8, 0.5, FIELD_W - 0.5), q, 0)["p"]


## PWA: aiPick(th,refine). Sceglie il compagno a cui lanciare; con refine, tra i 3 migliori vince chi ha la probabilita' di completare piu' alta. Ritorna {best, open}.
func ai_pick(th: GiocatoreSim, refine: bool = false) -> Dictionary:
	var pp: int = th.t
	var d: float = dir_of(pp)
	var defs: Array = s.eroi.hero_seen(1 - pp)   # con la copia del clone avversario, che chi lancia non riconosce
	var mates: Array = []
	for q in t[pp]:
		if q != th:
			mates.append(q)
	# Prima di vincolare la scelta allo schema, conserva le alternative giocabili.
	# Se sono tutti lontani resta la valutazione normale, anche a fine stall.
	var mr: float = s.gittata.throw_max(th)
	var cr: float = s.gittata.throw_comf(th)
	if not RegolePwa.solo_pwa:
		var raggiungibili: Array = []
		for q in mates:
			var distanza: float = MathJs.hypot(q.x - th.x, q.y - th.y)
			if distanza >= 3.5 and distanza <= mr:
				raggiungibili.append(q)
		if not raggiungibili.is_empty():
			mates = raggiungibili
	var al: Variant = s.playbook.pb_allowed(th)
	if al != null:
		var fr: float = Playbook.PB_FREE - Playbook.PB_FREE_D * clampf((s.ia_att.vis_of(th) - 0.5) / 0.3, 0.0, 1.0)
		var m2: Array = []
		for q in mates:
			if al.has(q) or s.eroi.hero_on(q):
				var libero: bool = true
				for df in defs:
					if not (MathJs.hypot(df.x - q.x, df.y - q.y) >= fr):
						libero = false
						break
				if libero:
					m2.append(q)
		if not m2.is_empty():
			mates = m2   # schema a sequenza: il lancio va a chi e' previsto, se e' libero; se lo schema e' chiuso si gioca libero
	var best: GiocatoreSim = null
	var bs: float = -1e9
	var lv: Dictionary = s.punto.aik(pp)
	var idn: Dictionary = s.punto.id_of(pp)
	var dm_d: float = g.dmode[1 - pp]
	var cands: Array = []
	# LETTURA DELLA PARTITA: chi e' avanti di 2 o sta per chiudere non regala il disco; chi e' sotto di 3 rischia di piu'
	var gap: float = g.score[pp] - g.score[1 - pp]
	var late: bool = g.score[pp] >= g.target - 2.0
	var risk: float = lv["smart"] * ((1.0 if gap >= 2.0 else (-0.8 if gap <= -3.0 else 0.0)) + (0.5 if (late and gap >= 0.0) else 0.0))
	var w: Variant = g.wind if (not g.wind.is_empty() and g.wind["lv"] != 0) else null
	for q in mates:
		var dx: float = q.x - th.x
		var dy: float = q.y - th.y
		var dist: float = MathJs.hypot(dx, dy)
		if dist < 3.5:
			continue
		var open: float = 99.0
		var lane: float = 99.0
		for df in defs:
			open = minf(open, MathJs.hypot(df.x - q.x, df.y - q.y))
			lane = minf(lane, Campo.seg_dist(df.x, df.y, th.x, th.y, q.x, q.y))
		var fwd: float = dx * d
		var c: float = s.lanci.closedness(th, dx, dy)
		# SPAZIO DAVANTI AL RICEVITORE: conta anche quanto sara' libero il punto in cui il disco arrivera', non solo dov'e' adesso
		if lv["smart"] >= 0.6:
			var tt: float = s.lanci.flight_time(dist, dist >= SPARO_D, dist >= SPARO_D)
			var lx: float = q.x + q.vx * tt * 0.8
			var ly: float = q.y + q.vy * tt * 0.8
			var o2: float = 99.0
			for df in defs:
				o2 = minf(o2, MathJs.hypot(df.x + df.vx * tt * 0.6 - lx, df.y + df.vy * tt * 0.6 - ly))
			open = lerpf(open, minf(o2, 12.0), 0.45 * lv["smart"])
		var sc: float = minf(open, 9.0) + minf(lane, 6.0) * 0.8 + fwd * 0.11 * (1.0 + 0.4 * idn["deep"]) - dist * 0.06 - c * 4.0 + s.rng.intervallo(0.0, maxf(1.0, 3.8 + (0.6 - th.s.vis / 100.0) * 9.0)) * lv["noise"]
		if dist > cr:
			sc -= (dist - cr) * 0.15
		if dist > mr:
			sc -= 40.0   # oltre la gittata comoda cala il punteggio; oltre il massimo il disco non arriva
		sc += s.eroi.hero_pass(th, q, dist, fwd)   # superpoteri: si cercano i compagni trasformati
		if dist >= SPARO_D:
			sc += (th.s.spa - 55.0) * 0.05 - 1.5 + (1.5 if open >= 5.0 else 0.0) + idn["deep"] * 1.6   # sparo: conviene se sei bravo e il compagno e' libero
		if risk != 0.0:
			if dist >= SPARO_D:
				sc -= risk * 1.3
			if open < 4.5:
				sc -= risk * 0.9
		if w != null and dist >= 22.0:
			sc += clampf((dx * w["x"] + dy * w["y"]) / dist, -6.5, 6.5) * 0.22 * lv["smart"]   # VENTO: lungo con il vento alle spalle, corto e basso controvento
		if dist < 10.0:
			sc -= clampf(1.0 + idn["deep"] * 0.8, 0.0, 2.0)   # evita il gioco troppo vicino al portatore
		# MISMATCH: cerca il compagno che ha un vantaggio sul suo marcatore (velocita', salto sul lungo, agilita' sul corto) e mani sicure
		var mq: GiocatoreSim = null
		for df in defs:
			if df.mark == q:
				mq = df
				break
		if mq != null:
			sc += clampf((q.s.vel - mq.s.vel) * 0.025 + ((s.atl.ath_stat(q, "sal") - s.atl.ath_stat(mq, "sal")) * 0.025 if dist >= 20.0 else (q.s.agi - mq.s.agi) * 0.015) + (q.s.pre - 65.0) * 0.012, -1.5, 1.5) * lv["smart"]
		# lettura della marcatura: contro l'anticipo conviene il lungo, contro il contenimento il taglio di rientro
		if lv["smart"] > 0.5:
			if dm_d == 1.0 and fwd > 18.0:
				sc += 0.9 * lv["smart"]
			elif dm_d == 0.0 and fwd > 4.0 and fwd < 16.0:
				sc += 0.5 * lv["smart"]
		# gestione dello stall: piu' il conteggio sale, piu' cerca un passaggio corto e sicuro e rinuncia al lungo
		if g.stall_t > 5.0:
			var u: float = g.stall_t - 5.0
			if open > 4.0 and dist < 16.0:
				sc += u * 0.7
			if dist > 20.0:
				sc -= u * 0.6
		if Campo.in_ez(q, dir_of(pp)):
			sc += 3.0
		var own: float = q.x if d > 0.0 else FIELD_L - q.x
		if own < EZ + 10.0 and open < 5.0:
			sc -= 8.0   # vicino alla propria meta un intercetto regala il punto all'avversario: prudenza
		if fwd < -3.0:
			sc -= 2.0   # un lancio all'indietro serve solo se non c'e' di meglio
		if g.open and g.poss == pp:
			sc += clampf(fwd, -6.0, 18.0) * 0.18 + clampf(3.0 - absf(q.y - MID) * 0.2, -2.0, 3.0) + (0.8 if q.role == "H" else 0.0)   # passaggio d'apertura dopo il pull
		if g.stall_t > 6.5 and fwd < 0.0:
			sc += 3.0
		# Una linea chiusa manualmente pesa anche se il marcatore è già vicino al lanciatore.
		var difensore: GiocatoreSim = g.ctrl
		if pp == 1 and difensore != null and (s.ia_def.copre_linea(difensore) or s.ia_def.in_anticipo(difensore)):
			var lungo: float = ((difensore.x - th.x) * dx + (difensore.y - th.y) * dy) / dist
			if lungo > Intercetti.LANE_END and lungo < dist:
				var laterale: float = absf((difensore.x - th.x) * dy - (difensore.y - th.y) * dx) / dist
				sc -= 5.0 * clampf(1.0 - laterale / 1.5, 0.0, 1.0)
		if not RegolePwa.solo_pwa:
			if g.iso != null and g.iso.p == q and open >= 2.5:
				sc += 2.0 * lv.smart
			if q.cmd != null and q.cmd.k == "reset" and g.stall_t > 5.0 and open >= 2.0:
				sc += (g.stall_t - 5.0) * (1.0 + lv.smart * 0.4)
			if q.cs == "finta":
				sc -= lv.smart * 2.0
			if q.tratto == "hands" and g.stall_t > 4.5:
				sc += 0.8 * lv.smart
		if sc > bs:
			bs = sc
			best = q
		cands.append([sc, q])
	if refine and lv["smart"] >= 0.7 and cands.size() > 1:
		cands = Js.ordina_stabile(cands, func(a: Array, b: Array) -> float: return b[0] - a[0])
		var bv: float = -1e9
		var wk: float = 8.0 * lv["smart"]
		for i in mini(3, cands.size()):
			var v: float = cands[i][0] + wk * ai_prob(th, cands[i][1])
			if not RegolePwa.solo_pwa and g.stall_t < 6.5:
				v += LetturaGioco.continuazione(s, th, cands[i][1], defs)
			if v > bv:
				bv = v
				best = cands[i][1]
	if best == null:
		best = s.mov.nearest_to(mates, th.x, th.y)
	var op: float = 99.0
	for df in defs:
		op = minf(op, MathJs.hypot(df.x - best.x, df.y - best.y))
	return {"best": best, "open": op}


## PWA: aiThrow(th). L'IA lancia: sceglie il compagno, il punto d'arrivo nello spazio e lo stile.
func ai_throw(th: GiocatoreSim) -> void:
	var pp: int = th.t
	var defs: Array = t[1 - pp]
	var pk: Dictionary = ai_pick(th, true)
	var best: GiocatoreSim = pk["best"]
	var open: float = pk["open"]
	var lv: Dictionary = s.punto.aik(pp)
	var dist: float = MathJs.hypot(best.x - th.x, best.y - th.y)
	var lead: Callable = func(st: int) -> Array:
		var tt: float = s.lanci.flight_time(dist, st == 1, dist >= SPARO_D)
		return [clampf(best.x + best.vx * tt * 0.8, 0.5, FIELD_L - 0.5), clampf(best.y + best.vy * tt * 0.8, 0.5, FIELD_W - 0.5)]
	# PUNTO D'ARRIVO NELLO SPAZIO: oltre a dove sta andando il compagno prova qualche punto piu' lontano dal difensore che gli e' piu' vicino e sceglie quello in cui
	# il compagno arriva prima di lui (e dove il lancio ha piu' probabilita' di completarsi): meno duelli a due su un disco contestato
	var space: Callable = func(st: int) -> Dictionary:
		var a0: Array = lead.call(st)
		if lv["smart"] < 0.7:
			return {"a": a0, "v": 0.0}
		var nd: GiocatoreSim = s.mov.nearest_to(defs, a0[0], a0[1])
		var ux: float = a0[0] - nd.x
		var uy: float = a0[1] - nd.y
		var ul: float = MathJs.hypot(ux, uy)
		if ul < 0.3:
			ux = 0.0
			uy = -1.0 if a0[1] < MID else 1.0
		else:
			ux /= ul
			uy /= ul
		var bv: float = -1e9
		var ba: Array = a0
		for sv in [0.0, 1.5, 3.0, 4.5]:
			var x: float = clampf(a0[0] + ux * sv, 0.5, FIELD_L - 0.5)
			var y: float = clampf(a0[1] + uy * sv, 0.5, FIELD_W - 0.5)
			var e: float = s.lanci.estimate_throw(th, x, y, best, st)["p"]
			var dm: float = 1e9
			for q in defs:
				dm = minf(dm, s.mov.ttr(q, x, y))
			var v: float = e + 0.12 * clampf(dm - s.mov.ttr(best, x, y), -1.5, 1.5) - 0.02 * sv
			if v > bv:
				bv = v
				ba = [x, y]
		return {"a": ba, "v": bv}
	var style: int = 0
	var mira: Array = []
	if dist < SPARO_D:
		if lv["smart"] >= 0.7:   # SCELTA DEL LANCIO: prova gli stili che sa fare e tira quello che ha piu' probabilita' di arrivare
			var bp: float = -1.0
			for st in [0, 1]:
				var prova: Dictionary = space.call(st)
				var e2: float = prova["v"] + (0.03 if st == 0 else 0.0) + s.rng.intervallo(0.0, 0.05)
				if e2 > bp:
					bp = e2
					style = st
					mira = prova["a"]
		else:   # livello facile: regole semplici
			var lb: Variant = s.lanci.lane_block(th, best.x, best.y, s.lanci.plan_throw(th, best.x, best.y, 0))
			if open < 4.0 and dist > 14.0 and s.rng.prossimo() < 0.4:
				style = 1
			elif lb != null and lb["prob"] > 0.14 and s.rng.prossimo() < 0.35 + th.s.vis * 0.004:
				style = 1
	var a: Array = space.call(style)["a"] if mira.is_empty() else mira
	s.lanci.do_throw(th, a[0], a[1], best, style)


# ---------------------------------------------------------------- pull

## PWA: pullPeriod(p,k). Secondi per una spazzata: 0 potenza (Sparo), 1 direzione (Lancio).
func pull_period(p: GiocatoreSim, k: int) -> float:
	return (0.36 + p.s.lan * 0.0112 if k == 1 else 0.42 + p.s.spa * 0.0128) * PULL_PER


## PWA: pullSkill(p). La bravura nel pull: soprattutto Sparo (distanza), poi Lancio (precisione).
func pull_skill(p: GiocatoreSim) -> float:
	return clampf(p.s.spa * 0.6 + p.s.lan * 0.4, 20.0, 99.0)


## PWA: pullWave(t,T). 0..1..0 a velocita' costante.
func pull_wave(tt: float, big_t: float) -> float:
	var u: float = fmod(tt / big_t, 2.0)
	return u if u < 1.0 else 2.0 - u


## PWA: pullAngle(team,ang).
func pull_angle(team: int, ang: float) -> float:
	var fwd: float = 0.0 if dir_of(team) > 0.0 else PI
	var rel: float = MathJs.atan2(MathJs.sin(ang - fwd), MathJs.cos(ang - fwd))
	rel = clampf(rel, -1.3, 1.3)
	return fwd + rel


## PWA: pullPlan(p,team,charge,ang). La distanza cresce con la carica fino alla tacca (78 m: dentro la meta avversaria); oltre il disco va ancora piu' lungo e il controllo cala.
## Solo per il confronto con la PWA: nell'app il disco vola davvero (pull_volo).
func pull_plan(p: GiocatoreSim, team: int, charge: float, ang: float) -> Dictionary:
	var c: float = clampf(charge, 0.0, 1.0)
	var over: float = clampf((c - PULL_TH) / (1.0 - PULL_TH), 0.0, 1.0)
	var w: Dictionary = g.wind
	var skill: float = pull_skill(p)
	var wk: float = 1.0 + 0.15 * w["lv"]   # il vento sposta il punto d'arrivo e rende il pull un po' meno preciso
	return {"c": c, "over": over, "dist": 20.0 + 58.0 * minf(c, PULL_TH) / PULL_TH + 7.0 * over, "a": pull_angle(team, ang),
		"wx": w["x"] * Vento.PULL_WK, "wy": w["y"] * Vento.PULL_WK,
		"sa": (0.6 + (100.0 - skill) * 0.06) * (1.0 + 2.2 * over * over) * wk * PULL_ERR * PI / 180.0,
		"sd": (0.7 + (100.0 - skill) * 0.09) * (1.0 + 2.0 * over) * wk * PULL_ERR}


## Solo nell'app: dove cade e quanto vola (secondi veri) il pull con questa carica e questa direzione, vento compreso e senza errore: (x, y, secondi) dal lanciatore.
## `punti` (PackedVector3Array) riceve la traiettoria. La usano l'anteprima, le barre e la mira dell'IA.
func pull_volo(team: int, carica: float, ang: float, punti: Variant = null) -> Vector3:
	return VoloPull.vola(VoloPull.velocita(carica), pull_angle(team, ang), g.wind["x"], g.wind["y"], 0.0, 0.0, punti)


## Un errore normale che non supera PULL_ERR_MAX volte la sua misura: nessuno sbaglia un pull di 40 metri.
func _errore_pull() -> float:
	var n: float = s.rng.normale()
	while absf(n) > PULL_ERR_MAX:
		n = s.rng.normale()
	return n


## Il pull della PWA: punto d'arrivo piu' errore, volo in linea retta.
func _lancio_pwa(p: GiocatoreSim, pt: int, charge: float, ang: float, hum: Variant) -> Dictionary:
	var hk: float = hum[0] if hum != null else 1.0
	var hd: float = hum[1] if hum != null else 0.0
	var ha: float = hum[2] * PI / 180.0 if hum != null else 0.0
	var pp: Dictionary = pull_plan(p, pt, charge, ang)
	var dist: float = pp["dist"] + s.rng.normale() * (pp["sd"] * hk + hd)
	var a: float = pp["a"] + s.rng.normale() * (pp["sa"] * hk + ha)
	var tx: float = p.x + MathJs.cos(a) * dist + pp["wx"]
	var ty: float = p.y + MathJs.sin(a) * dist + pp["wy"]
	var dl: float = MathJs.hypot(tx - p.x, ty - p.y)
	return {"tx": tx, "ty": ty, "T": (1.8 + dl / 40.0) / PULL_SPEED, "H": clampf(dl * 0.16, 5.0, 12.0)}


## Il pull dell'app: l'errore cambia velocita', direzione, salita e inclinazione, poi il disco vola nell'aria. La velocita' non supera quella di un braccio a tutta forza:
## per questo contro un vento medio o forte il disco non puo' arrivare oltre il fondo.
func _lancio_volo(p: GiocatoreSim, pt: int, charge: float, ang: float, hum: Variant) -> Dictionary:
	var livello: float = hum[0] / PULL_HUM[0] if hum != null else 1.0
	var k: Array = PULL_ERR_UMANO if hum != null else PULL_ERR_IA
	var manca: float = 100.0 - pull_skill(p)
	var meteo: float = Vento.WX_SIG[int(g.wx)] * livello
	var ev: float = (PULL_ERR_VEL[0] + manca * PULL_ERR_VEL[1]) * k[0] * meteo
	var ea: float = (PULL_ERR_ANG[0] + manca * PULL_ERR_ANG[1]) * k[1] * meteo * PI / 180.0
	var v: float = minf(VoloPull.V_MAX, VoloPull.velocita(charge) * (1.0 + _errore_pull() * ev))
	var a: float = pull_angle(pt, ang) + _errore_pull() * ea
	var punti := PackedVector3Array()
	var fine: Vector3 = VoloPull.vola(v, a, g.wind["x"], g.wind["y"], _errore_pull() * ea * 0.8, _errore_pull() * ea * 0.8, punti)
	return {"tx": p.x + fine.x, "ty": p.y + fine.y, "T": fine.z / VoloPull.RITMO * (1.0 + (pull_skill(p) - 60.0) * PULL_ARIA_BRAVURA), "H": 0.0, "punti": punti, "durata": fine.z}


## Il punto in cui il pull ha lasciato il campo.
func _uscita_pull(p: GiocatoreSim, l: Dictionary) -> Dictionary:
	if l.has("punti"):   # l'ultimo punto della traiettoria sopra il campo
		var punti: PackedVector3Array = l["punti"]
		for i in range(punti.size() - 1, 0, -1):
			var q: Dictionary = {"x": p.x + punti[i].x, "y": p.y + punti[i].y}
			if s.prese.in_field(q):
				return q
		return {"x": p.x, "y": p.y}
	var lo: float = 0.0
	var hi: float = 1.0
	for i in 16:
		var m: float = (lo + hi) / 2.0
		if s.prese.in_field({"x": lerpf(p.x, l["tx"], m), "y": lerpf(p.y, l["ty"], m)}):
			lo = m
		else:
			hi = m
	return {"x": lerpf(p.x, l["tx"], lo), "y": lerpf(p.y, l["ty"], lo)}


## PWA: pullQuality(oob,spot,rec,h). 3 gran pull, 2 buon pull, 1 corto, 0 brick (fuori o cortissimo). h: pull di chi gioca (zona verde piu' stretta).
func pull_quality(oob: bool, spot: Dictionary, rec: int, h: bool) -> int:
	if oob:
		return 0
	var dr: float = dir_of(rec)
	var dep: float = ((EZ if dr > 0.0 else FIELD_L - EZ) - spot["x"]) * dr
	var sd: float = minf(spot["y"], FIELD_W - spot["y"])
	var bd: float = PULL_HQ[0] if h else 0.0
	var bm: float = PULL_HQ[1] if h else 0.0
	if dep < -20.0:
		return 0
	if dep < bd or sd < bm:
		return 1
	return 3 if (dep >= PULL_GD and sd >= (PULL_HQ[2] if h else PULL_GM)) else 2


## PWA: doPull(charge,ang,hum). hum = PULL_HUM per il pull di chi gioca; senza (null), solo l'errore della bravura (IA, prove).
func do_pull(charge: float, ang: float, hum: Variant = null) -> void:
	var pt: int = int(g.pull_team)
	var p: GiocatoreSim = g.puller
	var rec: int = g.poss
	var l: Dictionary = _lancio_pwa(p, pt, charge, ang, hum) if RegolePwa.solo_pwa else _lancio_volo(p, pt, charge, ang, hum)
	var tx: float = l["tx"]
	var ty: float = l["ty"]
	var oob: bool = tx < 0.0 or tx > FIELD_L or ty < 0.0 or ty > FIELD_W
	var spot: Dictionary
	var dr: float = dir_of(rec)
	var hx: float = EZ if dr > 0.0 else FIELD_L - EZ
	var bk: bool = false
	if oob:   # pull fuori senza che nessuno lo tocchi: chi riceve sceglie il brick (al centro, a 18 m dalla sua linea di meta) o il punto della zona centrale piu' vicino a dove e' uscito
		var ex: Dictionary = s.prese.out_restart(_uscita_pull(p, l))
		var br: Dictionary = {"x": hx + dr * 18.0, "y": MID}
		bk = (ex["x"] - br["x"]) * dr < PULL_OOB_GAIN
		spot = br if bk else ex
	else:
		var lato: float = 3.0 if RegolePwa.solo_pwa else PULL_LATO_APP
		spot = {"x": clampf(tx, 1.0, FIELD_L - 1.0), "y": clampf(ty, lato, FIELD_W - lato)}   # il pull si prende dove cade, anche dentro la meta
	var atk: Array = t[rec]
	for q in atk + t[pt]:
		q.fl = null
		q.fl_d = 0.0
		q.boost = 0.0
	var ord: Array = Js.ordina_stabile(atk, func(x: GiocatoreSim, y: GiocatoreSim) -> float: return s.mov.ttr(x, spot["x"], spot["y"]) - s.mov.ttr(y, spot["x"], spot["y"]))
	var catcher: GiocatoreSim = ord[0]
	catcher.fl = {"x": spot["x"], "y": spot["y"]}
	var q: int = pull_quality(oob, spot, rec, hum != null)
	g.pull = {"thrower": p, "sx": p.x, "sy": p.y, "tx": tx, "ty": ty, "t": 0.0, "T": l["T"], "H": l["H"], "team": pt, "oob": oob, "bk": bk,
		"landed": false, "spot": spot, "catcher": catcher, "lt": 0.0, "q": q}
	if l.has("punti"):
		g.pull["punti"] = l["punti"]
		g.pull["durata"] = l["durata"]
	g.ref = {"x": spot["x"], "y": spot["y"]}
	g.puller = null
	g.mode = "play"
	s.schier.assign_marks()
	s.ganci.emetti("vibe", [18])
	s.ganci.emetti("sfx", ["pull"])


## PWA: aiPull(). L'IA mira al centro della zona verde e al centro del campo, ma sbaglia come sbaglierebbe una persona.
func ai_pull() -> void:
	if not RegolePwa.solo_pwa:
		_ai_pull_volo()
		return
	var p: GiocatoreSim = g.puller
	var d: float = dir_of(int(g.pull_team))
	var w: Dictionary = g.wind
	var need: float = absf((FIELD_L - EZ + PULL_AIM if d > 0.0 else EZ - PULL_AIM) - p.x) - w["x"] * Vento.PULL_WK * d * 0.67
	var c0: float = clampf((need - 20.0) / 58.0 * PULL_TH, 0.5, PULL_TH - 0.03)
	var rel0: float = -MathJs.asin(clampf(w["y"] * Vento.PULL_WK * 0.67 / maxf(30.0, need), -0.4, 0.4)) * d
	var ps: float = pull_skill(p)
	var arg1: float = clampf(c0 + s.rng.normale() * (0.06 + (100.0 - ps) * 0.0021), 0.35, 0.99)
	var arg2: float = (0.0 if d > 0.0 else PI) + rel0 + s.rng.normale() * (0.08 + (100.0 - p.s.lan) * 0.0023)
	do_pull(arg1, arg2)


## Solo nell'app: l'IA cerca la carica e la direzione che portano il disco dove vuole, leggendo il vento tanto meglio quanto e' brava. Poi sbaglia come una persona.
func _ai_pull_volo() -> void:
	var p: GiocatoreSim = g.puller
	var pt: int = int(g.pull_team)
	var d: float = dir_of(pt)
	var ps: float = pull_skill(p)
	var legge: float = clampf(0.55 + ps * 0.004, 0.6, 0.95)
	var wx: float = g.wind["x"] * legge
	var wy: float = g.wind["y"] * legge
	var fwd: float = 0.0 if d > 0.0 else PI
	var meta: float = FIELD_L - EZ if d > 0.0 else EZ
	var serve: float = absf(meta - p.x) + PULL_AIM_APP[0] - PULL_AIM_APP[1] * clampf(wx * d, 0.0, 6.5)
	var lo: float = 0.45
	var hi: float = 1.0
	var c: float = 0.8
	var rel: float = 0.0
	for i in 6:   # la distanza cresce sempre con la carica: sei dimezzamenti bastano (meno di un metro)
		c = (lo + hi) / 2.0
		var f: Vector3 = VoloPull.vola(VoloPull.velocita(c), fwd + rel, wx, wy)
		rel -= MathJs.atan2(f.y, f.x * d) * d * 0.8   # toglie la deriva laterale un po' per volta
		if f.x * d < serve:
			lo = c
		else:
			hi = c
	var carica: float = clampf(c + s.rng.normale() * (0.035 + (100.0 - ps) * 0.0016), 0.35, 1.0)
	do_pull(carica, fwd + rel + s.rng.normale() * (0.05 + (100.0 - p.s.lan) * 0.0018))
