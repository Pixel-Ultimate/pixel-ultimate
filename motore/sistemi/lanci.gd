class_name Lanci
extends SistemaSim
## Lanci: progetto del lancio (tipo, rilascio, dispersione, tempo), mira, handblock, volo del disco e assegnazione dei corridori. PWA: 07-lanci.js.
## g.flight e' un Dictionary con: sx, sy (partenza), tx, ty (arrivo), t (tempo trascorso), T (durata), H (altezza), high, team, thrower, intended, sparo, info, cat,
## kind, sp (tipo di lancio, tabella THROWS), duo_l, e (frenata in volo), err, cx, cy (curva laterale), stall, brk; piu' lnm e _offer (creati in volo).

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const SPARO_D: float = Campo.SPARO_D
const SCOOB_D: float = 14.0
const CALL_DEAD: float = 3.0     # il punto della chiamata segue il dito solo oltre 3 m di spostamento
const CALL_GRACE: float = 0.45   # se il mirino esce dalla zona per un attimo la chiamata non cade subito
const ZONE_LANE_K: float = 2.0   # la zona chiude le linee di passaggio: i difensori leggono il lancio basso
const ZONE_LANE_W: float = 2.8
const HB_AI: Array = [0.01, 0.05, 0.12]   # il marcatore avversario non tocca: valori fissi
const PULL_FUORI_T: float = 0.4   # solo app: secondi in cui il pull uscito resta dove e' caduto, prima di ripartire dal segno
## Solo app: oltre i 30 m chi ha poco Sparo sbaglia di più la misura. Da LUNGO_SPARO in su la precisione resta quella della PWA; sotto, la dispersione cresce
## fino a +LUNGO_ERR (Sparo più basso di LUNGO_SCALA punti, disco LUNGO_RAMPA metri oltre lo sparo), senza scalini.
const LUNGO_SPARO: float = 80.0
const LUNGO_SCALA: float = 25.0
const LUNGO_RAMPA: float = 6.0
const LUNGO_ERR: float = 0.7
const HB_K: float = 0.85   # handblock un po' piu' rari: tutte le probabilita' (tue e avversarie) valgono l'85% delle tabelle

## Tipi di lancio. v = velocita' media (m/s), sig = dispersione, hb = handblock del marcatore, lane = intercetto lungo la linea, curve = curvatura laterale,
## ease = quanto rallenta in volo, cd = difficolta' della presa, hi = arriva dall'alto (si salta)
const THROWS: Dictionary = {
	"backhand": {"name": "Rovescio", "v": 23, "sig": 1, "hb": 1, "lane": 1, "curve": 0.085, "ease": 1.12, "cd": 0, "hi": false},
	"forehand": {"name": "Dritto", "v": 26.5, "sig": 1.03, "hb": 0.85, "lane": 1, "curve": 0.06, "ease": 1.06, "cd": 0.012, "hi": false},
	"scoober": {"name": "Scoober", "v": 19, "sig": 1.3, "hb": 0.35, "lane": 0.45, "curve": 0.03, "ease": 1, "cd": 0.035, "hi": false},
	"hammer": {"name": "Hammer", "v": 17.9, "sig": 1.6, "hb": 0.5, "lane": 0, "curve": 0, "ease": 1.08, "cd": 0.06, "hi": true},
	"huck": {"name": "Huck", "v": 23.4, "sig": 1, "hb": 1, "lane": 0, "curve": 0.1, "ease": 1.45, "cd": 0.025, "hi": true}}
## Probabilita' di handblock, a Difesa pari al Buco del lanciatore. Colonne: lancio fuori dal cono rosso, a meta' cono, in pieno cono.
const HB_TAB: Dictionary = {"green": [0.06, 0.20, 0.35], "yellow": [0.03, 0.10, 0.17], "red": [0.0, 0.02, 0.08]}


# ---------------------------------------------------------------- geometria del volo

## PWA: throwH(kind,d). Altezza massima del volo.
func throw_h(kind: String, d: float) -> float:
	if kind == "backhand" or kind == "forehand":
		return clampf(d * 0.06, 0.6, 2.4)
	if kind == "scoober":
		return clampf(d * 0.2, 2.0, 3.4)
	return clampf(d * 0.17, 4.5, 9.0)


## PWA: flightTime(dist,high,sparo).
func flight_time(dist: float, high: bool, sparo: bool) -> float:
	return maxf(0.45, dist / (23.4 if sparo else ((19.0 if dist < SCOOB_D else 17.9) if high else 23.0)))


## PWA: flightAt(f,s). Punto del disco lungo il volo (s = 0..1): linea retta piu' la curva laterale (o dritto dal punto st: disco guidato dal telecinetico).
func flight_at(f: Dictionary, sv: float) -> Dictionary:
	var st: Variant = f.get("st")
	if st != null and sv >= st["s"]:
		return {"x": lerpf(st["x"], f["tx"], (sv - st["s"]) / (1.0 - st["s"])), "y": lerpf(st["y"], f["ty"], (sv - st["s"]) / (1.0 - st["s"]))}
	return {"x": lerpf(f["sx"], f["tx"], sv) + f["cx"] * 4.0 * sv * (1.0 - sv), "y": lerpf(f["sy"], f["ty"], sv) + f["cy"] * 4.0 * sv * (1.0 - sv)}


## PWA: flightS(f,u).
func flight_s(f: Dictionary, u: float) -> float:
	return 1.0 - MathJs.pow(1.0 - u, f["e"]) if f["e"] >= 1.0 else MathJs.pow(u, 1.0 / f["e"])


## PWA: pathDist(q,f). Distanza minima di q dalla traiettoria.
func path_dist(q: GiocatoreSim, f: Dictionary) -> float:
	var b: float = 1e9
	for i in range(1, 10):
		var pt: Dictionary = flight_at(f, i / 10.0)
		b = minf(b, MathJs.hypot(q.x - pt["x"], q.y - pt["y"]))
	return b


# ---------------------------------------------------------------- qualita' del lancio

## PWA: streakMod(p). Serie positiva (+5) o negativa (-5).
func streak_mod(p: GiocatoreSim) -> float:
	return 5.0 if p.hot else (-5.0 if p.cold else 0.0)


## PWA: closedness(th,vx,vy). Quanto il marcatore chiude la direzione del lancio (0..1).
func closedness(th: GiocatoreSim, vx: float, vy: float) -> float:
	var mk: GiocatoreSim = g.marker
	if mk == null or mk.t == th.t:
		return 0.0
	var mx: float = mk.x - th.x
	var my: float = mk.y - th.y
	var md: float = MathJs.hypot(mx, my)
	var vd: float = MathJs.hypot(vx, vy)
	if md > 4.0 or md < 0.01 or vd < 0.01:
		return 0.0
	var ang: float = MathJs.acos(clampf((mx * vx + my * vy) / (md * vd), -1.0, 1.0))
	return clampf(1.0 - ang / (55.0 * PI / 180.0), 0.0, 1.0)


## PWA: throwInfo(th,vx,vy,dist).
func throw_info(th: GiocatoreSim, vx: float, vy: float, dist: float) -> Dictionary:
	var sparo: bool = dist >= SPARO_D
	var m: float = streak_mod(th)
	var base: float = (th.s.spa if sparo else th.s.lan) + m
	var c: float = closedness(th, vx, vy)
	var skill: float = base * (1.0 - 0.65 * c) + (th.s.buc + m) * 0.65 * c
	if c > 0.0 and g.marker != null:
		skill -= (8.0 + (s.atl.ath_stat(g.marker, "dif") - 60.0) * 0.1) * c * (0.5 if th.tratto == "break" else 1.0)
	skill -= maxf(0.0, g.stall_t - 6.0) * 2.2 * (0.55 if th.tratto == "general" else 1.0)
	if g.edge != null and g.edge["t"] > 0.0 and th.t == int(g.edge["rec"]):
		skill += g.edge["thr"]   # il pull appena tirato pesa sui primi lanci di chi riceve (PULL_EDGE)
	skill = clampf(skill, 20.0, 99.0)
	var keys: Array = ["spa" if sparo else "lan"]
	if c > 0.15:
		keys.append("buc")
	var label: String = ("Buco" if c > 0.15 else ("Sparo" if sparo else "Lancio")) + (" + sparo" if (c > 0.15 and sparo) else "")
	return {"skill": skill, "c": c, "sparo": sparo, "keys": keys, "label": label}


## PWA: sigmaOf(skill,dist).
func sigma_of(skill: float, dist: float) -> float:
	return (100.0 - skill) / 100.0 * (0.8 + dist * 0.14)


## Solo app: quanto si allarga la dispersione di un lancio lungo per chi ha poco Sparo (1 = come la PWA). La leggono anche il cerchio della mira e la stima dell'IA.
static func lungo_k(spa: float, dist: float) -> float:
	if RegolePwa.solo_pwa:
		return 1.0
	return 1.0 + LUNGO_ERR * clampf((LUNGO_SPARO - spa) / LUNGO_SCALA, 0.0, 1.0) * clampf((dist - SPARO_D) / LUNGO_RAMPA, 0.0, 1.0)


## PWA: planThrow(th,ax,ay,style,exec). Progetto del lancio: tipo, lato del rilascio, dispersione, tempo. Lo usano il lancio vero, l'anteprima della mira e le scelte dell'IA.
func plan_throw(th: GiocatoreSim, ax: float, ay: float, style: Variant = 0, exec: float = 0.0) -> Dictionary:
	var stile: int = 1 if ((style is bool and style) or ((style is int or style is float) and style != 0)) else 0   # 0 piatto, 1 alto
	# gittata: oltre la distanza massima che il suo Sparo permette il disco non arriva, cade corto (vedi gittata.gd)
	var mx_r: float = s.gittata.throw_max(th)
	var d0: float = MathJs.hypot(ax - th.x, ay - th.y)
	var short: bool = d0 > mx_r
	if short:
		var fk: float = mx_r / d0
		ax = th.x + (ax - th.x) * fk
		ay = th.y + (ay - th.y) * fk
	var dx: float = ax - th.x
	var dy: float = ay - th.y
	var dist: float = maxf(1.5, MathJs.hypot(dx, dy))
	var info: Dictionary = throw_info(th, dx, dy, dist)
	var rx: float = -dy / dist   # la destra del lanciatore
	var ry: float = dx / dist
	var side: float = -1.0
	var mk: GiocatoreSim = g.marker
	if mk != null and mk.t != th.t and MathJs.hypot(mk.x - th.x, mk.y - th.y) < 4.0:
		side = -1.0 if ((mk.x - th.x) * rx + (mk.y - th.y) * ry) > 0.0 else 1.0   # rilascio dal lato opposto al marcatore
	else:
		var bd: float = 4.0
		var bq: GiocatoreSim = null
		for q in t[1 - th.t]:
			var d: float = Campo.seg_dist(q.x, q.y, th.x, th.y, ax, ay)
			if d < bd:
				bd = d
				bq = q
		if bq != null:
			side = -1.0 if ((bq.x - th.x) * rx + (bq.y - th.y) * ry) > 0.0 else 1.0
	var kind: String
	if stile == 1:
		kind = "scoober" if dist < SCOOB_D else ("huck" if info["sparo"] else "hammer")
	else:
		kind = "huck" if info["sparo"] else ("forehand" if side > 0.0 else "backhand")
	var sp: Dictionary = THROWS[kind]
	var k: float = sp["sig"]
	if kind == "forehand":
		k *= 1.0 + 0.012 * maxf(0.0, dist - 16.0)
	if kind == "scoober":
		k *= 1.0 + 0.1 * maxf(0.0, dist - 11.0)
	var hw: float = s.eroi.hero_wind(th.t)
	var wn: Variant = null if hw > 0.0 else s.vento.wind_on(info["skill"], dx, dy, dist, maxf(0.45, dist / sp["v"]), sp["hi"], kind == "scoober")   # vento: deriva, dispersione, gittata
	var comf: float = s.gittata.throw_comf(th) + (wn["along"] * Vento.WIND_RANGE if wn != null else 0.0)
	if dist > comf:
		k *= 1.0 + 0.09 * (dist - comf)   # gittata comoda: oltre la distanza che il lanciatore regge la precisione crolla
	k *= lungo_k(th.s.spa, dist)
	if wn != null:
		k *= wn["k"]
	if hw != 0.0:
		k *= Superpoteri.VENTO_OK if hw > 0.0 else Superpoteri.VENTO_KO
	k *= s.eroi.hero_aim_k(th.t)   # signore del tempo del computer in attacco: lanci piu' precisi
	var wxk: float = Vento.WX_SIG[int(g.wx)]
	k *= wxk if wxk != 0.0 else 1.0   # pioggia e neve: lancio meno preciso
	var near: int = 0
	for q in t[1 - th.t]:
		if q != mk and MathJs.hypot(q.x - th.x, q.y - th.y) < 3.0:
			near += 1
	if near > 0:
		k *= 1.06   # un secondo difensore addosso disturba
	k *= exec if exec != 0.0 else 1.0   # qualita' dell'esecuzione: un lancio affrettato e' meno preciso
	var vm: float = 0.95 + 0.1 * (th.s.spa if info["sparo"] else th.s.lan) / 100.0   # chi ha piu' Lancio (o Sparo, da lontano) lo fa viaggiare piu' veloce
	return {"kind": kind, "sp": sp, "info": info, "dist": dist, "short": short, "mx": mx_r, "vm": vm, "side": side, "sig": sigma_of(info["skill"], dist) * k,
		"T": maxf(0.45, dist / (sp["v"] * vm)), "H": throw_h(kind, dist), "sx": th.x, "sy": th.y,
		"tx": ax + (wn["x"] if wn != null else 0.0), "ty": ay + (wn["y"] if wn != null else 0.0),
		"cx": rx * side * sp["curve"] * dist, "cy": ry * side * sp["curve"] * dist, "e": sp["ease"]}


# ---------------------------------------------------------------- mira

## PWA: aimSnap(th,wx,wy,high). Aggancia il compagno piu' vicino alla linea di mira (ellisse attorno alla linea).
func aim_snap(th: GiocatoreSim, wx: float, wy: float, high: bool) -> Dictionary:
	var dx: float = wx - th.x
	var dy: float = wy - th.y
	var d0: float = MathJs.hypot(dx, dy)
	var ux: float = dx / d0 if d0 > 0.01 else 1.0
	var uy: float = dy / d0 if d0 > 0.01 else 0.0
	var skill: float = (th.s.spa if d0 >= SPARO_D else th.s.lan) + streak_mod(th)
	var snap_r: float = 1.2 + skill * 0.012
	var rb: float = snap_r + 0.03 * d0
	var ra: float = 2.0 + skill * 0.02 + 0.18 * d0   # semiassi: di lato / lungo la linea di mira
	var best: GiocatoreSim = null
	var bm: float = 1.0
	for q in t[th.t]:
		if q == th:
			continue
		var dd: float = MathJs.hypot(q.x - th.x, q.y - th.y)
		var tt: float = flight_time(dd, high or dd >= SPARO_D, dd >= SPARO_D)
		for k in 2:
			var qx: float = q.x + (q.vx * tt * 0.8 if k == 1 else 0.0)
			var qy: float = q.y + (q.vy * tt * 0.8 if k == 1 else 0.0)
			var rx: float = qx - th.x
			var ry: float = qy - th.y
			var m: float = MathJs.hypot((-rx * uy + ry * ux) / rb, (rx * ux + ry * uy - d0) / ra)
			if m < bm:
				bm = m
				best = q
	# isteresi: il compagno gia' agganciato resta agganciato finche' e' appena fuori dall'ellisse
	var sq: Variant = g.snap_q
	if sq != null and sq != th and sq.t == th.t and sq != best:
		var dd2: float = MathJs.hypot(sq.x - th.x, sq.y - th.y)
		var tt2: float = flight_time(dd2, high or dd2 >= SPARO_D, dd2 >= SPARO_D)
		var mq: float = 9.0
		for k in 2:
			var qx2: float = sq.x + (sq.vx * tt2 * 0.8 if k == 1 else 0.0)
			var qy2: float = sq.y + (sq.vy * tt2 * 0.8 if k == 1 else 0.0)
			var rx2: float = qx2 - th.x
			var ry2: float = qy2 - th.y
			mq = minf(mq, MathJs.hypot((-rx2 * uy + ry2 * ux) / rb, (rx2 * ux + ry2 * uy - d0) / ra))
		if mq < 1.3 and mq < bm + 0.3:
			best = sq
			bm = minf(bm, mq)
	g.snap_q = best
	return {"best": best, "snap_r": snap_r, "m": bm}


## PWA: computeAim(th,wx,wy,high,nc). Dove va il disco: sul compagno agganciato (con anticipo), sulla zona chiamata o dove hai indicato.
func compute_aim(th: GiocatoreSim, wx: float, wy: float, high: bool, nc: bool = false) -> Dictionary:
	if _mira_fuori(wx, wy):
		return {"x": wx, "y": wy, "intended": null, "snap_r": 0.0}
	var sn: Dictionary = aim_snap(th, wx, wy, high)
	var best: GiocatoreSim = sn["best"]
	if best == null:
		var c: Variant = g.call
		if not nc and c != null and c["q"] != null and c["q"].t == th.t and c["q"] != th:
			# zona libera: il compagno chiamato corre li', ma il disco va esattamente dove hai indicato (nessuna correzione)
			return {"x": c["x"], "y": c["y"], "intended": c["q"], "snap_r": sn["snap_r"], "called": true}
		return {"x": wx, "y": wy, "intended": null, "snap_r": sn["snap_r"]}
	var dd: float = MathJs.hypot(best.x - th.x, best.y - th.y)
	var tt: float = flight_time(dd, high or dd >= SPARO_D, dd >= SPARO_D)
	return {"x": clampf(best.x + best.vx * tt * 0.8, 0.5, FIELD_L - 0.5), "y": clampf(best.y + best.vy * tt * 0.8, 0.5, FIELD_W - 0.5), "intended": best, "snap_r": sn["snap_r"]}


## Una mira fuori campo resta libera: non aggancia giocatori e non chiama un taglio verso la linea.
func _mira_fuori(x: float, y: float) -> bool:
	return not RegolePwa.solo_pwa and (x < 0.0 or x > FIELD_L or y < 0.0 or y > FIELD_W)


## PWA: callMax(th). Distanza massima (m) tra la zona indicata e il compagno che viene chiamato a correrci.
func call_max(th: GiocatoreSim) -> float:
	return clampf(10.0 + (th.s.vis - 40.0) * 0.2, 10.0, 20.0)


## PWA: endCall(). Il compagno chiamato smette di correre verso la zona: si ferma un attimo dov'e' e poi riprende il suo gioco.
func end_call() -> void:
	var c: Variant = g.call
	if c == null:
		return
	g.call = null
	if c["q"].fl == null:
		c["q"].cs = "hold"
		c["q"].cut_t = s.rng.intervallo(0.5, 0.9)


## PWA: updateCall(th,wx,wy,high,exact). Il mirino punta una zona senza compagni vicini: e' come dire al compagno piu' vicino di correre li'.
func update_call(th: GiocatoreSim, wx: float, wy: float, high: bool, exact: bool = false) -> void:
	var lose: Callable = func() -> void:
		var c: Variant = g.call
		if c == null:
			return
		if exact:
			end_call()
			return
		if c.get("off") == null:
			c["off"] = g.tick   # un tentennamento del mirino non fa fermare chi sta correndo
		# senza l'orologio dell'interfaccia (G.tick undefined nella PWA) la differenza e' NaN: la chiamata non cade
		if g.tick != null and c["off"] != null and float(g.tick) - float(c["off"]) > CALL_GRACE:
			end_call()
	if g.flight != null or g.holder != th or _mira_fuori(wx, wy):
		end_call()
		return
	if MathJs.hypot(wx - th.x, wy - th.y) < 6.0 or compute_aim(th, wx, wy, high, true)["intended"] != null:
		lose.call()
		return
	# un solo compagno e' chiamato: tra quelli entro la portata, chi arriva per primo alla zona
	var best: GiocatoreSim = null
	var bt: float = 1e9
	var rmax: float = call_max(th)
	for q in t[th.t]:
		if q == th or MathJs.hypot(q.x - wx, q.y - wy) > rmax:
			continue
		var tm: float = s.mov.ttr(q, wx, wy)
		if tm < bt:
			bt = tm
			best = q
	if best == null:
		lose.call()   # zona lontana da tutti i compagni: lancio libero, nessuno viene chiamato
		return
	var cur: Variant = g.call["q"] if g.call != null else null
	if cur != null and cur != best and MathJs.hypot(cur.x - wx, cur.y - wy) <= rmax and s.mov.ttr(cur, wx, wy) < bt + 0.6:
		best = cur   # isteresi: non cambia compagno per un soffio (meno di 0,6 s)
	if cur != null and cur != best:
		end_call()
	var px: float = clampf(wx, 1.0, FIELD_L - 1.0)
	var py: float = clampf(wy, 1.5, FIELD_W - 1.5)
	var c2: Variant = g.call
	if c2 != null and c2["q"] == best:
		c2["off"] = null
		var dd: float = MathJs.hypot(px - c2["x"], py - c2["y"])
		if exact or dd > CALL_DEAD * 3.0:
			c2["x"] = px
			c2["y"] = py   # zona cambiata di molto (o rilascio): nuovo punto
		elif dd > CALL_DEAD:
			var k: float = (dd - CALL_DEAD) / dd * 0.18
			c2["x"] += (px - c2["x"]) * k
			c2["y"] += (py - c2["y"]) * k   # il punto insegue il dito piano, solo per la parte oltre la tolleranza
	else:
		g.call = {"q": best, "x": px, "y": py}


## PWA: laneBlock(th,tx,ty,f). Il difensore con la maggior probabilita' di intercettare un lancio verso (tx,ty); f = volo o progetto (con la sua curva).
func lane_block(th: GiocatoreSim, tx: float, ty: float, f: Variant = null) -> Variant:
	var zone: bool = (g.opp["def"] if th.t == 0 else g.sch["def"]) == "zone"
	var ox: float = f["sx"] if f != null else th.x
	var oy: float = f["sy"] if f != null else th.y
	var lk: float = f["sp"]["lane"] if f != null else 1.0
	if lk <= 0.0:
		return null
	var best: GiocatoreSim = null
	var bp: float = 0.0
	for q in t[1 - th.t]:
		if MathJs.hypot(q.x - ox, q.y - oy) < 2.5 or MathJs.hypot(q.x - tx, q.y - ty) < 2.5:
			continue
		var fd: float = 0.55 + 0.5 * clampf((s.atl.ath_stat(q, "dif") - 40.0) / 60.0, 0.0, 1.0)   # piu' Difesa, piu' intercetti
		var dd: float = path_dist(q, f) if f != null else Campo.seg_dist(q.x, q.y, ox, oy, tx, ty)
		var pr: float = 0.36 * lk * (ZONE_LANE_K if zone else 1.0) * fd * clampf(1.0 - dd / (ZONE_LANE_W if zone else 1.4), 0.0, 1.0)
		if pr > bp:
			bp = pr
			best = q
	return {"q": best, "prob": bp} if best != null else null


## PWA: estimateThrow(th,ax,ay,intended,high). Stima la probabilita' di riuscita di un lancio (per la mira e per l'IA).
func estimate_throw(th: GiocatoreSim, ax: float, ay: float, intended: Variant, high: Variant = 0) -> Dictionary:
	var pl: Dictionary = plan_throw(th, ax, ay, high)
	var info: Dictionary = pl["info"]
	var sg: float = pl["sig"]
	ax = pl["tx"]
	ay = pl["ty"]   # con il vento il disco arriva spostato: e' li' che vanno contati difensori e ricevitori
	var p: float = 1.0 - MathJs.exp(-(3.2 * 3.2) / (2.0 * sg * sg))
	var near: GiocatoreSim = s.mov.nearest_to(t[1 - th.t], ax, ay)
	var nd: float = MathJs.hypot(near.x - ax, near.y - ay)
	if nd < 2.2:
		p *= 0.5
	elif nd < 4.0:
		p *= 0.78
	var lb: Variant = lane_block(th, ax, ay, pl)
	if lb != null:
		p *= 1.0 - lb["prob"]
	if intended != null:
		if s.mov.ttr(intended, ax, ay) > pl["T"] + 0.4:
			p *= 0.5
		p *= 1.0 - s.prese.drop_prob(intended, pl["sp"]["cd"] + 0.05)
	else:
		var b: float = 1e9
		for q in t[th.t]:
			if q != th:
				b = minf(b, s.mov.ttr(q, ax, ay))
		if b > pl["T"] + 0.3:
			p *= 0.2
	return {"p": clampf(p, 0.02, 0.99), "info": info, "dist": pl["dist"], "sig": sg, "plan": pl}


# ---------------------------------------------------------------- handblock

## PWA: hbColor(q).
func hb_color(q: float) -> String:
	return "green" if q >= 0.6 else ("yellow" if q >= 0.25 else "red")


## PWA: hbSkill(th). Il lanciatore si libera del marcatore con il Buco.
func hb_skill(th: GiocatoreSim) -> float:
	return th.s.buc + streak_mod(th)


## PWA: hbCurve(a,c).
func hb_curve(a: Array, c: float) -> float:
	c = clampf(c, 0.0, 1.0)
	return lerpf(a[0], a[1], c / 0.5) if c <= 0.5 else lerpf(a[1], a[2], (c - 0.5) / 0.5)


## PWA: hbRel(th,mk). +20 di Difesa sul Buco = +40% di probabilita', -20 = -40%.
func hb_rel(th: GiocatoreSim, mk: GiocatoreSim) -> float:
	return clampf(1.0 + 0.02 * (s.atl.ath_stat(mk, "dif") - hb_skill(th)), 0.3, 2.0)


## PWA: hbProb(th,info,mk,ha). Probabilita' di handblock del marcatore sul rilascio.
func hb_prob(th: GiocatoreSim, info: Dictionary, mk: GiocatoreSim, ha: Variant) -> float:
	if (mk.t == 1 and not g.opt.get("due_umani", false)) or g.auto or g.skip == true or not s.defman():
		return clampf(hb_curve(HB_AI, info["c"]) * hb_rel(th, mk) * s.punto.aik(mk.t)["hb"] * HB_K, 0.0, 0.9)   # marcatore avversario, prova automatica o difesa automatica: decidono le statistiche
	if ha == null:
		return 0.0   # il tuo marcatore senza tocco: 0%
	return clampf(hb_curve(HB_TAB[hb_color(ha["qual"])], info["c"]) * hb_rel(th, mk) * HB_K, 0.0, 0.9)


## PWA: hbDur(h,mk). Durata del cerchio: piu' e' bravo il lanciatore (Buco) piu' va veloce, piu' e' alta la Difesa del marcatore piu' va piano.
func hb_dur(h: GiocatoreSim, mk: GiocatoreSim) -> float:
	return clampf(0.85 + (s.atl.ath_stat(mk, "dif") - hb_skill(h)) * 0.0102, 0.5, 1.3)


## PWA: hbWindow(). La finestra per l'handblock quando difendi e l'avversario sta per lanciare (null se non c'e').
func hb_window() -> Variant:
	var h: GiocatoreSim = g.holder
	var mk: GiocatoreSim = g.marker
	if g.mode != "play" or g.flight != null or g.walk != null or h == null or mk == null or mk.t == h.t or (h.t != 1 and not g.opt.get("due_umani", false)) or not s.defman() or g.skip == true:
		return null
	if g.opt.get("difesa_torneo", false) and mk != g.ctrl:
		return null
	if g.opt.get("due_umani", false):
		if g.hb_wifi.is_empty() or g.hb_wifi.q != mk or MathJs.hypot(mk.x - h.x, mk.y - h.y) >= 3.8:
			return null
		return {"q": mk, "done": g.hb_att != null or g.recupero_hb[mk.t] > 0.000001, "qual": g.hb_att.qual if g.hb_att != null else 0.0}
	if MathJs.hypot(mk.x - h.x, mk.y - h.y) > 3.8 or g.think <= 0.0:
		return null
	var wd: float = hb_dur(h, mk)
	var rem: float = g.think / (g.k if g.k != 0.0 else Punto.K_DEF)   # secondi reali al lancio
	if rem > wd:
		return null   # il cerchio compare quando mancano Wd secondi al lancio: la velocita' dipende solo dalle statistiche
	return {"q": mk, "remain": rem, "tot": wd, "done": g.hb_att != null, "qual": g.hb_att["qual"] if g.hb_att != null else 0.0}


## PWA: tryHandblock(). Tocco sul cerchio: il tempismo decide la qualita' (-1 se non c'e' la finestra o hai gia' provato).
func try_handblock() -> float:
	var w: Variant = hb_window()
	if w == null or g.hb_att != null or g.opt.get("due_umani", false):
		return -1.0
	# il momento perfetto e' quando il cerchio arriva sull'anello interno: con il cerchio piu' veloce la tolleranza in secondi si accorcia
	var e: float = (w["remain"] - 0.12) / (w["tot"] - 0.12)
	var qual: float = clampf(1.0 - absf(e) / 0.33, 0.0, 1.0)
	g.hb_att = {"q": w["q"], "qual": qual}
	s.ganci.emetti("sfx", ["timing", qual])
	return qual


## PWA: handblock(th,q,cat).
func handblock(th: GiocatoreSim, q: GiocatoreSim, cat: String) -> void:
	DraftEroi.azione(g, q, "handblock")
	register_throw(th, false, cat)
	q.m["dif"] += 1
	s.atl.ath_success(q, "dif")
	g.st["thr"][th.t] += 1
	g.st["blk"][q.t] += 1
	g.st["hb"][q.t] += 1
	s.ganci.emetti("vibe", [30])
	s.ganci.emetti("sfx", ["slap"])
	s.ganci.emetti("shake", [5])
	g.freeze = maxf(g.freeze, 0.08)
	s.prese.turnover(q.t, th.x, th.y, q, "Handblock!", q.t)


## Quanti lanci riusciti di fila servono per uscire da una serie negativa: due come nella PWA, ma nell'app (carriera) sono quattro, e con l'affiatamento alto tornano a tre e poi a due.
func _riuscite_per_uscire() -> float:
	if g.chem_car < 0.0:
		return 2.0
	return 4.0 if g.chem_car < 70.0 else (3.0 if g.chem_car < 85.0 else 2.0)


## PWA: registerThrow(p,ok,cat). Serie positiva (8 lanci riusciti di fila) e negativa (2 errori di fila).
func register_throw(p: GiocatoreSim, ok: bool, cat: String) -> void:
	if cat != "" and not p.m.is_empty():
		p.m[cat][0 if ok else 1] += 1
	if ok:
		p.run += 1.0
		p.miss = 0.0
		if p.cold and p.run >= _riuscite_per_uscire():
			p.cold = false   # lanci riusciti di fila: torna normale (due nella PWA, di piu' nell'app: vedi _riuscite_per_uscire)
		elif not p.cold and p.run >= 8.0:
			p.hot = true   # serie positiva
	else:
		p.hot = false
		p.run = 0.0
		p.miss += 1.0
		if p.miss >= 2.0:
			p.cold = true   # serie negativa


# ---------------------------------------------------------------- il lancio

## PWA: doThrow(th,ax,ay,intended,style,exec). Il lancio vero: handblock, dispersione, volo.
func do_throw(th: GiocatoreSim, ax: float, ay: float, intended: Variant, style: Variant = 0, exec: float = 0.0) -> void:
	if g.goal_wait != null:
		return   # presa in tuffo in meta: la meta e' gia' fatta, si aspetta solo che il tuffo finisca
	DraftEroi.azione(g, th, "lancio")
	end_call()
	g.snap_q = null
	var pl: Dictionary = plan_throw(th, ax, ay, style, exec)
	var info: Dictionary = pl["info"]
	var sp: Dictionary = pl["sp"]
	var cat: String = "buc" if info["c"] > 0.15 else ("spa" if info["sparo"] else "lan")   # categoria del lancio: buco, sparo o lancio
	if info["sparo"]:
		g.st["sp"][th.t] += 1
	if pl["dist"] < 10.0:
		g.st["sh"][th.t] += 1
	# handblock del marcatore sul rilascio: piu' probabile se il lancio passa nel cono rosso e se ha Difesa alta; i lanci sopra la testa lo scavalcano
	var mk: GiocatoreSim = g.marker
	var ha: Variant = g.hb_att if (g.hb_att != null and g.hb_att["q"] == mk) else null
	g.hb_att = null
	if mk != null and mk.t != th.t and MathJs.hypot(mk.x - th.x, mk.y - th.y) < 3.8:
		var blocked: bool
		if g.primi == "handblock":
			blocked = ha != null and ha["qual"] >= 0.6
		else:
			blocked = s.rng.prossimo() < hb_prob(th, info, mk, ha) * sp["hb"] * s.eroi.bonus_handblock(mk)
			s.eroi.fine_bonus(mk, "polpo")
		if blocked:
			handblock(th, mk, cat)
			return
	var dl_duo: float = s.intesa.duo_of(th, intended)
	var sg: float = pl["sig"] * (1.0 - Intesa.DUO_SIG * dl_duo)   # intesa con il compagno a cui lancia
	var lx: float = pl["tx"] + s.rng.normale() * sg
	var ly: float = pl["ty"] + s.rng.normale() * sg
	var dl: float = maxf(0.5, MathJs.hypot(lx - th.x, ly - th.y))
	var rx: float = -(ly - th.y) / dl
	var ry: float = (lx - th.x) / dl
	g.flight = {"sx": th.x, "sy": th.y, "tx": lx, "ty": ly, "t": 0.0, "T": maxf(0.45, dl / (sp["v"] * pl["vm"])), "H": throw_h(pl["kind"], dl), "high": sp["hi"], "team": th.t,
		"thrower": th, "intended": intended, "sparo": info["sparo"], "info": info, "cat": cat, "kind": pl["kind"], "sp": sp, "duo_l": dl_duo, "e": sp["ease"],
		"err": MathJs.hypot(lx - pl["tx"], ly - pl["ty"]), "cx": rx * pl["side"] * sp["curve"] * dl, "cy": ry * pl["side"] * sp["curve"] * dl, "stall": g.stall_t,
		"brk": g.marker != null and (ly - th.y) * g.closed_side > 1.5}
	g.holder = null
	g.stall_t = 0.0
	g.hold_t = 0.0
	g.st["thr"][th.t] += 1
	if g.kinds != null:
		g.kinds[pl["kind"]] = (g.kinds[pl["kind"]] if g.kinds.has(pl["kind"]) else 0) + 1
	assign_flight()
	s.ia_att.give_go(th, dl)   # passaggio corto: chi lancia riparte per ricevere di nuovo
	s.ganci.emetti("vibe", [14])
	s.ganci.emetti("sfx", ["throw", dl, sp["hi"]])


## PWA: assignFlight(). Chi corre dove quando il disco parte: il ricevitore verso l'arrivo, i difensori che inseguono, gli scatti sui lanci lunghi.
func assign_flight() -> void:
	var f: Dictionary = g.flight
	var pp: int = f["team"]
	var atk: Array = t[pp]
	var def: Array = t[1 - pp]
	var land: Dictionary = {"x": f["tx"], "y": f["ty"]}
	for p in atk + def:
		p.fl = null
		p.boost = 0.0
		p.fl_d = 0.0
	for p in atk:
		p._t = 1e9 if p == f["thrower"] else s.mov.ttr(p, land["x"], land["y"])
	for q in def:
		q._t = s.mov.ttr(q, land["x"], land["y"])
	var rc: GiocatoreSim = f["intended"]
	if rc == null:
		var cand: Array = []
		for p in atk:
			if p != f["thrower"]:
				cand.append(p)
		cand = Js.ordina_stabile(cand, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return a._t - b._t)
		rc = cand[0]
	rc.fl = land
	var chase: Callable = func(q: GiocatoreSim) -> void:
		q.fl = land
		q.fl_d = maxf(0.05, (0.3 - s.atl.ath_stat(q, "dif") * 0.001 + s.rng.intervallo(0.0, 0.1) + maxf(0.0, 0.08 + (0.6 - q.s.vis / 100.0) * 0.5)) * s.punto.aik(q.t)["react"])
	var zone_d: bool = (g.opp["def"] if pp == 0 else g.sch["def"]) == "zone"
	# uomo: insegue il marcatore del ricevitore. Zona: converge sul disco chi e' piu' vicino al punto d'arrivo (e un secondo se e' ad appena un passo)
	if zone_d:
		var near: Array = Js.ordina_stabile(def, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return a._t - b._t)
		chase.call(near[0])
		if near.size() > 1 and near[1]._t < near[0]._t + 0.45:
			chase.call(near[1])
	else:
		for q in def:
			if q.mark == rc:
				chase.call(q)
				break
	s.intercetti.lane_read(f)   # gli altri difensori: chi vede passare il disco vicino prova a tagliargli la strada
	# sparo: i corridori sono scelti in automatico (il piu' vicino al punto d'arrivo). Il tuo scatta se tieni premuto, quelli avversari a volte da soli
	g.hold = false
	g.sprint = null
	g.ai_sprint = []
	if f["sparo"]:
		var runner_of: Callable = func(team: int) -> Variant:
			if team == f["team"]:
				return rc
			var c: Array = []
			for q in t[team]:
				if q.fl != null:
					c.append(q)
			c = Js.ordina_stabile(c, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return a._t - b._t)
			return c[0] if c.size() > 0 else null
		var me: Variant = runner_of.call(0)
		var op: Variant = runner_of.call(1)
		if me != null and not g.auto:
			g.sprint = {"p": me}
		var lista: Array = [me, op] if g.auto else [op]
		var ai: Array = []
		for q in lista:
			if q != null and s.rng.prossimo() < 0.3 + 0.5 * q.s.vis / 100.0 + s.punto.aik(q.t)["sprint"]:
				ai.append(q)
		g.ai_sprint = ai
	if pp == 1 and g.opt.get("difesa_torneo", false) and not g.auto:
		g.ctrl_f = f
		s.ia_def.auto_ctrl()


## PWA: updateDisc(dt). Muove il disco: il pull in volo e a terra, il disco in mano, il lancio.
func update_disc(dt: float) -> void:
	var f: Variant = g.flight
	var d: Dictionary = g.disc
	if g.pull != null:
		var pu: Dictionary = g.pull
		if not pu.get("landed", false):
			pu["t"] += dt
			var u: float = minf(1.0, pu["t"] / pu["T"])
			if pu.has("punti"):   # app: la traiettoria vera, calcolata al rilascio (VoloPull)
				var qui: Vector3 = VoloPull.punto(pu["punti"], pu["durata"], pu["durata"] * u)
				d["x"] = pu["sx"] + qui.x
				d["y"] = pu["sy"] + qui.y
				d["z"] = qui.z
			else:
				d["x"] = lerpf(pu["sx"], pu["tx"], u)
				d["y"] = lerpf(pu["sy"], pu["ty"], u)
				d["z"] = lerpf(1.2, 0.2, u) + 4.0 * pu["H"] * u * (1.0 - u)
			if pu["t"] >= pu["T"]:
				pu["landed"] = true
				pu["lt"] = 0.0
				d["z"] = 0.0
				var fuori_app: bool = pu["oob"] and pu.has("punti")   # app: il disco fuori si vede cadere dov'e' uscito, poi va al segno
				d["x"] = pu["tx"] if fuori_app else pu["spot"]["x"]
				d["y"] = pu["ty"] if fuori_app else pu["spot"]["y"]
				# la qualita' (pullQuality, ia_lanciatore.gd) decide anche che cosa succede alla presa
				if pu["oob"]:
					s.ganci.emetti("toast", ["Pull fuori! Si riparte dal brick" if pu["bk"] else "Pull fuori! Si riparte da dove è uscito", g.poss])
				elif pu["q"] == 3:
					s.ganci.emetti("toast", ["Gran pull! Difesa già in posizione", pu["team"]])
				elif pu["q"] == 2:
					s.ganci.emetti("toast", ["Buon pull", pu["team"]])
				else:
					s.ganci.emetti("toast", ["Pull corto: via libera all’attacco" if pu["q"] == 1 else "Pull cortissimo: attacco libero", g.poss])
		else:
			pu["lt"] += dt
			if pu["oob"] and pu.has("punti"):
				if pu["lt"] < PULL_FUORI_T:
					return
				d["x"] = pu["spot"]["x"]
				d["y"] = pu["spot"]["y"]
			# chi e' piu' vicino al disco (della squadra che riceve) lo prende: al volo se e' a portata nel momento in cui atterra, altrimenti
			# cammina fino al disco a terra e lo raccoglie li'. Nessun teletrasporto.
			var rc: Array = []
			for q in t[g.poss]:
				if not (q.inj > 0.0):
					rc.append(q)
			var near: GiocatoreSim = s.mov.nearest_to(rc, d["x"], d["y"])
			var pk: Variant = pu.get("picker")
			if pk == null or MathJs.hypot(pk.x - d["x"], pk.y - d["y"]) > MathJs.hypot(near.x - d["x"], near.y - d["y"]) + 2.0:
				pu["picker"] = near
			var c: GiocatoreSim = pu["picker"]
			var dist: float = MathJs.hypot(c.x - d["x"], c.y - d["y"])
			var in_air: bool = pu["lt"] < 0.3 and dist <= 1.5   # presa al volo solo se il disco atterra praticamente in mano
			if in_air or dist < 0.8 or pu["lt"] > 30.0 or pu["oob"]:   # brick: il disco e' gia' al segno, chi lo prende ci e' subito
				if in_air:
					d["x"] = c.x
					d["y"] = c.y   # presa al volo: il disco e' a pochi centimetri dalla mano
				c.vx = 0.0
				c.vy = 0.0
				s.prese.clear_fl()
				if not in_air:
					c.x = clampf(d["x"], 0.0, FIELD_L)
					c.y = clampf(d["y"], 0.0, FIELD_W)
				var qi: int = int(pu["q"])
				var eg: Dictionary = IaLanciatore.PULL_EDGE[qi] if (qi >= 0 and qi < IaLanciatore.PULL_EDGE.size()) else IaLanciatore.PULL_EDGE[2]   # vantaggio del pull: stall di partenza, partenza dei tagliatori, velocita' per qualche secondo
				g.holder = c
				g.pull = null
				g.stall_t = eg["stall"]
				g.hold_t = 0.0
				g.hb_att = null
				g.zone_h = null
				g.hb_ok = null
				g.think = s.punto.think_for(c.t, 0.9, 1.6, c)
				d["z"] = 1.0
				g.brick = bool(pu["oob"])
				g.open = false
				g.walk = null
				g.edge = {"team": pu["team"] if eg["k"] > 0.0 else g.poss, "rec": g.poss, "k": absf(eg["k"]), "thr": eg["thr"], "t": IaLanciatore.PULL_EDGE_T}
				for q in t[g.poss]:
					q.cs = "set"
					q.cut_t = s.rng.intervallo(0.5, 1.6) * eg["cut"]
				s.schier.assign_marks()
				# parte subito lo schema: tutti vanno nella formazione e, se chi ha preso il pull non e' al centro, il primo passaggio va all'handler centrale
				# (pb.prep in startPlay); i tagli partono solo dopo. Con il brick si riparte gia' dal segno, al centro
				s.playbook.start_play(g.poss)
				if pu["oob"]:
					s.playbook.brick_set()
		return
	if f == null:
		if g.walk != null and g.walk.get("stage", 0) == 0:
			d["x"] = g.walk["pick"].x
			d["y"] = g.walk["pick"].y
			d["z"] = 0.0
			return   # il disco resta a terra finche' non viene raccolto
		if g.holder != null:
			d["x"] = g.holder.x
			d["y"] = g.holder.y
			d["z"] = 1.0
		return
	f["t"] += dt * s.eroi.velocita_disco(f)
	var u2: float = minf(1.0, f["t"] / f["T"])
	var fs: float = flight_s(f, u2)
	var pt: Dictionary = flight_at(f, fs)   # il disco parte veloce e rallenta e segue la sua curva
	d["x"] = pt["x"]
	d["y"] = pt["y"]
	d["z"] = s.intercetti.disc_z(f, fs)
	if f.has("anticipo") and s.intercetti.verifica_anticipo(f, pt, d["z"]):
		return
	if f["t"] < f["T"] and g.primi != "defDive" and s.intercetti.lane_check(f, pt, d["z"]):
		return   # toccato da un difensore lungo il volo
	if f["t"] >= f["T"]:
		s.prese.land_disc()
