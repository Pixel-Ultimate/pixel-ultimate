class_name LetturaGioco
extends RefCounted
## Valutazioni locali, senza stato condiviso e senza estrazioni casuali.
## I tratti specializzano il comportamento anche fra giocatori di pari Overall.


static func lettura(s: MatchSim, p: GiocatoreSim) -> float:
	return clampf(p.s.vis * 0.007 + s.punto.aik(p.t)["smart"] * 0.2, 0.0, 1.0)


## Il contropiede lungo è meno invitante contro una difesa che protegge il fondo.
static func profondita(s: MatchSim, p: GiocatoreSim, h: GiocatoreSim, base: float) -> float:
	var stile: float = s.punto.id_of(p.t)["deep"]
	var anticipo: bool = s.g.dmode[1 - p.t] == 1
	var delta: float = stile * 0.12 + (0.09 if anticipo else -0.035)
	if p.tratto == "deep" or p.tratto == "sky":
		delta += 0.12
	if h.tratto == "general" or s.g.stall_t > 5.0:
		delta -= 0.08
	return clampf(base + delta * lettura(s, p), 0.03, 0.85)


## Un taglio prenota anche il corridoio verso il disco. Si confrontano i segmenti
## solo quando si sceglie una nuova destinazione, mai a ogni passo di corsa.
static func corsia_libera(s: MatchSim, p: GiocatoreSim, h: GiocatoreSim, x: float, y: float) -> bool:
	for q in s.t[p.t]:
		if q == p or q == h or not s.ia_att.cutting(q):
			continue
		var fine: Variant = q.cmd if q.cmd != null else q.rt
		var fx: float = fine.x if fine != null else q.tx
		var fy: float = fine.y if fine != null else q.ty
		if Campo.seg_dist(fx, fy, h.x, h.y, x, y) < 3.2 or Campo.seg_dist(x, y, h.x, h.y, fx, fy) < 3.2:
			return false
	return true


## Una finta breve ha senso contro un uomo vicino e con tempo per ripartire.
static func puo_fintare(s: MatchSim, p: GiocatoreSim, h: GiocatoreSim) -> bool:
	if p.role == "H" or s.g.stall_t >= 4.0 or p.st < 35.0 or absf(p.tx - p.x) < 6.0:
		return false
	var verso: float = signf(p.tx - p.x)
	if p.x - verso * 2.0 < 1.0 or p.x - verso * 2.0 > Campo.FIELD_L - 1.0 or p.vx * verso > 2.5:
		return false
	var abilita: float = lettura(s, p) + (p.s.agi + p.s.sca - 120.0) * 0.004
	if p.tratto == "explosive":
		abilita += 0.18
	if abilita < 0.55 or MathJs.hypot(p.x - h.x, p.y - h.y) < 9.0:
		return false
	var q: GiocatoreSim = s.mov.nearest_to(s.t[1 - p.t], p.x, p.y)
	return MathJs.hypot(q.x - p.x, q.y - p.y) < 3.0 and (q.x - p.x) * verso > 0.0


## Anticipa la prossima ricezione. Un appoggio corto è utile solo se libero
## e raggiungibile. Un avversario a metà della linea ne riduce il valore.
static func continuazione(s: MatchSim, h: GiocatoreSim, r: GiocatoreSim, difesa: Array) -> float:
	var d: float = s.g.dir[h.t]
	var tempo: float = minf(1.4, MathJs.hypot(r.x - h.x, r.y - h.y) / 23.0)
	var x: float = r.x + r.vx * tempo * 0.8
	var y: float = r.y + r.vy * tempo * 0.8
	if (x if d > 0.0 else Campo.FIELD_L - x) >= Campo.FIELD_L - Campo.EZ:
		return 0.0
	var migliore: float = -0.6
	for a in s.t[h.t]:
		if a == h or a == r:
			continue
		var ax: float = a.x + a.vx * tempo
		var ay: float = a.y + a.vy * tempo
		var dist: float = MathJs.hypot(ax - x, ay - y)
		if dist < 5.0 or dist > 20.0 or ax < 0.0 or ax > Campo.FIELD_L or ay < 0.0 or ay > Campo.FIELD_W:
			continue
		var spazio: float = 6.0
		for q in difesa:
			var dx: float = q.x + q.vx * tempo * 0.6
			var dy: float = q.y + q.vy * tempo * 0.6
			spazio = minf(spazio, MathJs.hypot(dx - ax, dy - ay))
			if Campo.seg_dist(dx, dy, x, y, ax, ay) < 1.4 and MathJs.hypot(dx - x, dy - y) > 2.5:
				spazio = 0.0
				break
		var valore: float = (spazio - 3.0) * 0.28 + clampf((ax - x) * d * 0.03, -0.2, 0.4)
		migliore = maxf(migliore, valore)
	var regia: float = 1.25 if h.tratto == "general" else 1.0
	return migliore * lettura(s, h) * regia * (0.65 + r.s.lan * 0.005)


## In zona, una minaccia per settore. Gli attaccanti più vicini alla meta
## e i tagli in corso hanno priorità. Ricalcolo insieme ai posti, non per frame.
static func minacce(s: MatchSim) -> Array:
	var g := s.g
	var d: float = g.dir[g.poss]
	var candidati := []
	var esito := []
	for i in SchemiDati.ZSLOTS.size():
		esito.append(null)
		var posto: Array = SchemiDati.ZSLOTS[i]
		var x := clampf(g.ref.x + d * posto[0], 1.0, Campo.FIELD_L - 1.0)
		var y := clampf(g.ref.y + posto[1], 3.0, Campo.FIELD_W - 3.0)
		for a in s.t[g.poss]:
			if a == g.holder:
				continue
			var dist := MathJs.hypot(a.x - x, a.y - y)
			if dist < 22.0:
				candidati.append([dist - (3.0 if Campo.in_ez(a, d) else 0.0) - (1.5 if s.ia_att.cutting(a) else 0.0), i, a])
	var presi := {}
	for e in Js.ordina_stabile(candidati, func(a: Array, b: Array) -> float: return a[0] - b[0]):
		if esito[e[1]] == null and not presi.has(e[2]):
			esito[e[1]] = e[2]
			presi[e[2]] = true
	return esito
