class_name Movimento
extends SistemaSim
## Movimento dei giocatori: velocita' massima, accelerazione, frenata e cambi di direzione, scatti. PWA: 03-movimento-schemi.js (prima parte).

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const SPRINT_COST: float = 1.8   # con i cambi di direzione netti gli scatti sono piu' frequenti: ognuno costa un po' meno
const REST_FIELD: float = 5.0
const REST_BENCH: float = 12.0
# scatto sui lanci lunghi (sparo): il corridore (ricevitore in attacco, difensore piu' vicino in difesa) scatta tenendo premuto, ma si stanca in fretta
const SPRINT_VM: float = 1.15
const SPRINT_AM: float = 1.25
const SPRINT_DRAIN: float = 7.0
const AI_SPRINT_COST: float = 0.5   # chi e' guidato dall'IA consuma la meta' dell'energia nello scatto


## PWA: fatigue(p). Stanco = piu' lento.
func fatigue(p: GiocatoreSim) -> float:
	return 0.82 + 0.18 * clampf(p.st / 70.0, 0.0, 1.0)


## PWA: edgeOf(p). Vantaggio del pull per qualche secondo (PULL_EDGE).
func edge_of(p: GiocatoreSim) -> float:
	var e: Variant = g.edge
	if e != null and e["t"] > 0 and p.t == int(e["team"]):
		return 1.0 + e["k"]
	return 1.0


const RITMO_PULL := 1.05


func _ritmo_pull() -> float:
	return RITMO_PULL if g.pull != null and not RegolePwa.solo_pwa else 1.0


## PWA: vmaxOf(p). Velocita' massima: scatti lunghi.
func vmax_of(p: GiocatoreSim) -> float:
	return (5.2 + p.s.vel * 0.045) * fatigue(p) * edge_of(p) * s.eroi.hero_slow(p) * _ritmo_pull()


## PWA: accOf(p).
func acc_of(p: GiocatoreSim) -> float:
	return (3.5 + p.s.sca * 0.085) * fatigue(p) * (1.08 if p.tratto == "explosive" else 1.0) * s.eroi.hero_slow(p) * _ritmo_pull()


## PWA: sprinting(p).
func sprinting(p: GiocatoreSim) -> bool:
	if g.flight == null or not (p.st > 3.0):
		return false
	var sp: Variant = g.sprint
	if sp != null and sp["p"] == p and g.hold:
		return true
	return g.ai_sprint != null and g.ai_sprint.has(p)


## PWA: sprintCost(p). Scatto: accelerazione, scatti corti.
func sprint_cost(p: GiocatoreSim) -> float:
	return SPRINT_COST * (1.5 - p.s.res / 100.0) * (0.65 if p.tratto == "iron" else 1.0)


## PWA: moveTo(p,tx,ty,dt,am,vm). Muove p verso (tx,ty): accelerazione limitata, frenata in linea retta nei cambi di direzione netti.
func move_to(p: GiocatoreSim, tx: float, ty: float, dt: float, am: float = 1.0, vm: float = 1.0) -> void:
	var dx: float = tx - p.x
	var dy: float = ty - p.y
	var d: float = MathJs.hypot(dx, dy)
	# vmax_of(p) * vm e acc_of(p) * am, con la stanchezza e il gelo calcolati una volta sola (stessi fattori, stesso ordine)
	var ftg: float = fatigue(p)
	var gelo: float = s.eroi.hero_slow(p)
	var vmax: float = (5.2 + p.s.vel * 0.045) * ftg * edge_of(p) * gelo * vm
	var acc: float = (3.5 + p.s.sca * 0.085) * ftg * (1.08 if p.tratto == "explosive" else 1.0) * gelo * am
	if g.pull != null:
		var ritmo := _ritmo_pull()
		vmax *= ritmo
		acc *= ritmo
	var braking: bool = false
	# cambio di direzione netto: se la nuova direzione e' molto diversa da quella di corsa il giocatore frena in linea retta (senza curvare),
	# poi gira di colpo e riaccelera. Piu' e' ampio il cambio, piu' deve rallentare; con Scatto alto frena meglio e gira a velocita' piu' alta.
	var sp0: float = MathJs.hypot(p.vx, p.vy)
	if d > 1.2 and sp0 > 0.8:
		var ux: float = dx / d
		var uy: float = dy / d
		var cos_a: float = (p.vx * ux + p.vy * uy) / sp0
		if cos_a < 0.9:
			var c: float = maxf(0.0, cos_a)
			var v_allow: float = (0.3 + p.s.agi * 0.036) + (0.6 if p.tratto == "explosive" else 0.0) + c * c * vmax * 0.5   # Agilita' alta: gira a velocita' piu' alta e frena in meno spazio
			if sp0 > v_allow:
				var k: float = maxf(v_allow, sp0 - acc * (1.1 + p.s.agi * 0.026) * dt) / sp0
				p.vx *= k
				p.vy *= k
				braking = true
				if p._brk == null or p._brk == 0:
					p._brk = 1.0
					p.m["agi"] = p.m.get("agi", NAN) + 1   # la copia del clone ha m vuoto: in JavaScript undefined + 1 = NaN
			else:
				p.vx = ux * sp0
				p.vy = uy * sp0
				p._brk = 0.0   # abbastanza lento: cambio di direzione netto
	var spd2: float
	if braking:
		spd2 = MathJs.hypot(p.vx, p.vy)
	else:
		var dvx: float = 0.0
		var dvy: float = 0.0
		if d > 0.05:
			var spd: float = minf(vmax, sqrt(2.0 * acc * 0.8 * d))
			dvx = dx / d * spd
			dvy = dy / d * spd
		var ax: float = dvx - p.vx
		var ay: float = dvy - p.vy
		var al: float = MathJs.hypot(ax, ay)
		var md: float = acc * dt
		if al > md:
			ax *= md / al
			ay *= md / al
		p.vx += ax
		p.vy += ay
		spd2 = MathJs.hypot(p.vx, p.vy)
		if spd2 > vmax:
			var kv: float = vmax / spd2
			p.vx *= kv
			p.vy *= kv
			spd2 = MathJs.hypot(p.vx, p.vy)
	if not p.spr and spd2 > 0.78 * vmax:
		p.spr = true
		p.m["res"] = p.m.get("res", NAN) + 1
		p.st = maxf(0.0, p.st - sprint_cost(p) * s.eroi.hero_drain(p))   # inizia uno scatto (heroDrain: contro il mietitore costa di piu')
	elif p.spr and spd2 < 0.5 * vmax:
		p.spr = false
	p.x = clampf(p.x + p.vx * dt, 0.0, FIELD_L)
	p.y = clampf(p.y + p.vy * dt, 0.0, FIELD_W)


## PWA: ttr(p,x,y). Tempo che p impiega per arrivare in (x,y).
func ttr(p: GiocatoreSim, x: float, y: float) -> float:
	var d: float = MathJs.hypot(p.x - x, p.y - y)
	var v: float = vmax_of(p)
	var a: float = acc_of(p)
	var da: float = v * v / (2.0 * a)
	return sqrt(2.0 * d / a) if d <= da else v / a + (d - da) / v


## PWA: nearestTo(arr,x,y). Il piu' vicino a (x,y) (a parita' il primo).
func nearest_to(arr: Array, x: float, y: float) -> GiocatoreSim:
	var b: GiocatoreSim = null
	var bd: float = 1e9
	for q in arr:
		var d: float = MathJs.hypot(q.x - x, q.y - y)
		if d < bd:
			bd = d
			b = q
	return b
