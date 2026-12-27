class_name Schieramento
extends SistemaSim
## Inizio del punto: marcature, disposizione delle squadre, riposo, scelta degli schemi dell'IA, linee d'attacco e difesa. PWA: 03-movimento-schemi.js (seconda parte).

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID


## PWA: assignMarks(). Ogni difensore marca l'attaccante piu' vicino (coppie in ordine di distanza).
func assign_marks() -> void:
	var atk: Array = t[g.poss]
	var def: Array = t[1 - g.poss]
	var pairs: Array = []
	for a in atk:
		for q in def:
			pairs.append([MathJs.hypot(a.x - q.x, a.y - q.y), a, q])
	pairs = Js.ordina_stabile(pairs, func(u: Array, v: Array) -> float: return u[0] - v[0])
	var ua: Dictionary = {}
	var ud: Dictionary = {}
	for e in pairs:
		var a: GiocatoreSim = e[1]
		var q: GiocatoreSim = e[2]
		if ua.has(a) or ud.has(q):
			continue
		ua[a] = true
		ud[q] = true
		q.mark = a
	danger_mark(atk, def)


## PWA: dangerMark(atk,def). La difesa dell'IA mette il suo difensore migliore sull'attaccante che in questa partita le sta facendo piu' male.
## Succede a ogni ripresa con probabilita' pari a quanto l'IA e' attenta (smart): al livello facile di rado, al difficile quasi sempre.
func danger_mark(atk: Array, def: Array) -> void:
	if def.is_empty():
		return
	var d_t: int = def[0].t
	if not s.punto.ai_team(d_t) or s.rng.prossimo() > s.punto.aik(d_t)["smart"] * 0.7:
		return
	var ta: GiocatoreSim = null
	var tv: float = 2.5
	for a in atk:
		if a == g.holder:
			continue
		var v: float = a.m["g"] * 3.0 + a.m["cut"] + a.m["pre"] + a.m["sal"] * 0.5
		if v > tv:
			tv = v
			ta = a
	if ta == null:
		return
	var cand: Array = []
	for q in def:
		if not (g.holder != null and q.mark == g.holder):
			cand.append(q)
	cand = Js.ordina_stabile(cand, func(x: GiocatoreSim, y: GiocatoreSim) -> float: return (s.atl.ath_stat(y, "dif") * 0.6 + y.s.vel * 0.4) - (s.atl.ath_stat(x, "dif") * 0.6 + x.s.vel * 0.4))
	var best: GiocatoreSim = cand[0] if cand.size() > 0 else null
	var cur: GiocatoreSim = null
	for q in def:
		if q.mark == ta:
			cur = q
			break
	if best == null or cur == null or best == cur:
		return
	cur.mark = best.mark
	best.mark = ta
	g.st["dm"][d_t] += 1


## PWA: placeTeams(rec). Dispone le squadre per il pull: i ricevitori sulla propria linea di meta, i lanciatori sull'altra.
func place_teams(rec: int) -> void:
	g.goal_wait = null
	g.dive_goal = null   # presa in tuffo in meta in attesa (08-prese-duelli.js): non passa al punto dopo
	s.poser.poser_reset()   # nessuna statistica maggiorata (Poser) resta da un punto all'altro
	s.eroi.hero_reset()   # ne' una trasformazione dei superpoteri (27-superpoteri.js)
	g.poss = rec
	var d: float = dir_of(rec)
	var atk: Array = t[rec]
	var def: Array = t[1 - rec]
	var pt: int = 1 - rec
	var hx: float = EZ if d > 0.0 else FIELD_L - EZ
	var px: float = EZ if dir_of(pt) > 0.0 else FIELD_L - EZ
	g.ref = {"x": hx, "y": MID}
	# al pull i ricevitori partono tutti sulla propria linea di meta, sparsi in larghezza: poi corrono a disporsi nello schema
	var ly: Array = [MID, MID - 5.0, MID + 5.0, MID - 15.0, MID - 10.0, MID + 10.0, MID + 15.0]   # handler al centro, cutter verso le linee laterali, a 5 m l'uno dall'altro
	for p in atk:
		p.x = hx
		p.y = ly[p.slot % ly.size()]
	var ord: Array = Js.ordina_stabile(def, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return b.s.spa - a.s.spa)
	var puller: GiocatoreSim = ord[0]
	var ys: Array = [4.0, 9.0, 14.0, 23.0, 28.0, 33.0]
	var k: int = 0
	for q in def:
		q.x = px
		if q == puller:
			q.y = MID
		else:
			q.y = ys[k]
			k += 1
	for p in atk + def:
		p.vx = 0.0
		p.vy = 0.0
		p.fl = null
		p.fl_d = 0.0
		p.boost = 0.0
		p.cs = "set"
		p.cut_t = s.rng.intervallo(0.6, 2.0)
		p.mark = null
		p.ph = 0.0
		p.w_t = 0.0
		p.n_t = 0.0
		p.nx = 0.0
		p.ny = 0.0
		p.cmd = null
		p.dv = null   # anche il tuffo: nessuno resta a terra da un punto all'altro
	g.puller = puller
	g.pull_team = pt
	g.pull = null
	g.holder = null
	g.flight = null
	g.marker = null
	g.edge = null
	g.stall_t = 0.0
	g.zone_h = null
	g.zone_t = 0.0
	g.call = null
	g.side_a = null
	g.snap_q = null
	g.iso = null
	g.ctrl = null
	g.cdir = null
	g.ctrl_h = null
	g.hold = false
	g.sprint = null
	g.ai_sprint = []
	g.brick = false
	g.open = false
	g.walk = null
	g.dive_win = null
	g.dive = null
	g.slow_tail = 0.0
	g.pb = [null, null]
	g.disc["x"] = puller.x
	g.disc["y"] = puller.y
	g.disc["z"] = 1.0
	g.ready_t = 0.3 if g.auto else 3.2
	g.freeze = 0.0
	g.high = false
	g.mode = "ready"
	assign_marks()


## PWA: restPlayers(). Tra una meta e l'altra si recupera: in panchina molto di piu'. Gli avversari ruotano i giocatori stanchi.
func _recupero(res: float, consecutivo: bool) -> float:
	if consecutivo and g.opt.get("ultimate_team", false):
		return 3.0 + 0.05 * res
	return Movimento.REST_FIELD + 0.1 * res


func rest_players(rec: int = -1) -> void:
	var prossima: Array = g.lines["o" if rec == 0 else "d"] if rec >= 0 and g.lines != null else []
	var avversari: Array = s.opp.ln["ld" if rec == 0 else "lo"] if rec >= 0 and s.opp.get("ln") != null else []
	var on: Dictionary = {}
	for p in t[0]:
		on[p.id] = true
	for p in s.sq:
		p.st = minf(100.0, p.st + (_recupero(p.s.res, prossima.has(p.id)) if on.has(p.id) else Movimento.REST_BENCH + 0.2 * p.s.res))
	# avversari: stesso recupero dei tuoi (in campo poco, in panchina di piu'); chi e' stanco esce davvero per il compagno piu' fresco dello stesso ruolo
	var on_o: Array = []
	for q in t[1]:
		if q.ro != null:
			on_o.append(q.ro)
	var lista: Array = s.opp["list"]
	for o in lista:
		if not Js.contiene(on_o, o):
			o["st"] = minf(100.0, (100.0 if o.get("st") == null else o["st"]) + Movimento.REST_BENCH + 0.2 * o["s"]["res"])
	for q in t[1]:
		if g.opt.get("ultimate_team", false) and Js.contiene(avversari, q.ro):
			q.st = minf(100.0, q.st + _recupero(q.s.res, true))
		else:
			# Conservare l'ordine delle somme della simulazione di riferimento.
			q.st = minf(100.0, q.st + Movimento.REST_FIELD + 0.1 * q.s.res)
		if q.ro != null:
			q.ro["st"] = q.st
	for q in t[1]:
		if q.st >= 52.0 or q.ro == null or not Js.contiene(on_o, q.ro):
			continue
		var cand: Array = []
		for o in lista:
			if not Js.contiene(on_o, o) and (o["st"] if o.get("st") != null else 0.0) >= 75.0:
				cand.append(o)
		var rl: String = q.role
		cand = Js.ordina_stabile(cand, func(a: Dictionary, b: Dictionary) -> float:
			var df: float = (1.0 if b.get("r") == rl else 0.0) - (1.0 if a.get("r") == rl else 0.0)
			return df if df != 0.0 else s.rose.mean9(b) - s.rose.mean9(a))
		if cand.is_empty():
			continue
		var best: Dictionary = cand[0]
		for i in on_o.size():
			if is_same(on_o[i], q.ro):
				on_o.remove_at(i)
				break
		on_o.append(best)
		s.rose.load_opp(q, best, true)


## PWA: seenTop(o). La chiave piu' vista (almeno 1 volta), la prima in caso di parita'.
func seen_top(o: Dictionary) -> Variant:
	var b: Variant = null
	var bn: float = 0.0
	for k in o:
		if o[k] > bn:
			bn = o[k]
			b = k
	return b if bn >= 1.0 else null


## PWA: oppSchemes(). L'avversario sceglie attacco e difesa: ricorda quelli che ti ha VISTO usare (G.seen), adatta la marcatura a cio' che osserva.
func opp_schemes() -> void:
	if g.fix != null:
		g.sch.merge(g.fix["sch"], true)
		g.opp.merge(g.fix["opp"], true)   # test: schemi fissati
		return
	var lv: Dictionary = s.punto.aik(1)
	var idn: Dictionary = s.punto.id_of(1)
	var sa: Variant = seen_top(g.seen["att"]) if g.seen.has("att") else null
	var sd: Variant = seen_top(g.seen["def"]) if g.seen.has("def") else null
	# schema d'attacco che in questa partita le fa perdere troppi dischi: l'IA lo usa sempre meno (G.aiRec: [mete, turnover] per schema)
	var rec: Dictionary = g.ai_rec
	var bad: Callable = func(k: String) -> bool:
		var r: Variant = rec.get(k)
		return r != null and r[1] - 2.0 * r[0] >= 3.0
	var w_a: Callable = func(k: String) -> float:
		var deep: float = idn["deep"] * 0.6
		return 1.0 + (deep if (k == "vert" or k == "t1" or k == "side" or k == "i34") else -deep)
	var w_d: Callable = func(k: String) -> float:
		if k == "man_poach":
			return 0.4 + idn["poach"]
		return 0.8 + maxf(0.0, idn["pat"]) * 0.5 if k == "zone" else 1.0
	var w_a2: Callable = func(k: String) -> float: return w_a.call(k) * (0.2 if bad.call(k) else 1.0)
	if sd != null and s.rng.prossimo() < lv["adapt"]:
		var ok: Array = []
		for k in SchemiDati.SCH_ATT:
			if not bad.call(k):
				ok.append(k)
		ok = Js.ordina_stabile(ok, func(a: String, b: String) -> float: return SchemiDati.SCH_EFF[b][sd] - SchemiDati.SCH_EFF[a][sd])
		g.opp["att"] = ok[0] if not ok.is_empty() else _wpick(SchemiDati.SCH_ATT, w_a2)
	else:
		g.opp["att"] = _wpick(SchemiDati.SCH_ATT, w_a2)
	# solo app: una difesa che il tuo schema sta bucando si cambia, invece di insistere
	var bucate: Array = [] if RegolePwa.solo_pwa or lv["adapt"] <= 0.0 else SchemiApp.bucate(g.pt_log, sa)
	if sa != null and s.rng.prossimo() < lv["adapt"]:
		var dl: Array = Js.ordina_stabile(SchemiDati.SCH_DEF, func(a: String, b: String) -> float: return SchemiDati.SCH_EFF[sa][a] - SchemiDati.SCH_EFF[sa][b])
		var tiene: Array = dl.filter(func(k: String) -> bool: return not bucate.has(k))
		g.opp["def"] = tiene[0] if not tiene.is_empty() else dl[0]
	else:
		g.opp["def"] = _wpick(SchemiDati.SCH_DEF, func(k: String) -> float: return w_d.call(k) * (SchemiApp.BUCATA_PESO if bucate.has(k) else 1.0))
	# marcatura dell'IA: parte dall'identita' e si corregge con cio' che ha osservato (tanti passaggi corti riusciti: anticipo; tanti lanci lunghi: contenimento)
	var pr: float = idn["press"]
	var o: Dictionary = g.obs
	if not o.is_empty() and o["n"] >= 5.0 and lv["adapt"] > 0.0:
		pr = clampf(pr + lv["adapt"] * ((o["u"] / o["n"] - 0.5) * 1.3 - (o["d"] / o["n"] - 0.15) * 2.2), 0.03, 0.95)
	if not g.opt.get("due_umani", false):
		g.dmode[1] = 1 if s.rng.prossimo() < pr else 0
	if g.auto:
		g.dmode[0] = 1 if s.rng.prossimo() < s.punto.id_of(0)["press"] else 0


## Scelta a caso pesata (wpick di oppSchemes): ogni voce pesa almeno 0,1.
func _wpick(arr: Array, w: Callable) -> String:
	var tot: float = 0.0
	var ws: Array = []
	for k in arr:
		var x: float = maxf(0.1, w.call(k))
		tot += x
		ws.append(x)
	var r: float = s.rng.prossimo() * tot
	for i in arr.size():
		r -= ws[i]
		if r <= 0.0:
			return arr[i]
	return arr[arr.size() - 1]


## PWA: useLines(rec). Carriera: la linea d'attacco gioca le mete in cui ricevi il pull, quella di difesa le altre; con i cambi intelligenti chi e' stanco esce.
func use_lines(rec: int) -> void:
	var lines: Variant = g.lines
	if lines == null:
		return
	s.rose.opp_line(rec)   # anche l'avversario alterna attacco e difesa (21-due-linee.js)
	g.line_k = "o" if rec == 0 else "d"
	var ids: Array = []
	for id in (lines["o"] if rec == 0 else lines["d"]):
		var pl: Variant = s.sq[int(id)] if int(id) < s.sq.size() else null
		if pl != null and not pl.inj:
			ids.append(id)
	var pool: Callable = func() -> Array:
		var r: Array = []
		for p in s.sq:
			if not p.inj and not ids.has(p.id):
				r.append(p)
		return r
	while ids.size() < 7:
		var l: Array = Js.ordina_stabile(pool.call(), func(a: GiocatoreSim, b: GiocatoreSim) -> float:
			var df: float = b.st - a.st
			return df if (df != 0.0 and not is_nan(df)) else s.rose.ovr_x(b) - s.rose.ovr_x(a))
		if l.is_empty():
			break
		ids.append(l[0].id)
	if lines.get("auto", false):
		var nuovi: Array = []
		for id in ids:
			var p: GiocatoreSim = s.sq[int(id)]
			if p.st >= 46.0:
				nuovi.append(id)
				continue
			var cand: Array = []
			for q in pool.call():
				if q.st >= 70.0:
					cand.append(q)
			var rl: String = p.role
			cand = Js.ordina_stabile(cand, func(a: GiocatoreSim, b: GiocatoreSim) -> float:
				var df: float = (1.0 if b.role == rl else 0.0) - (1.0 if a.role == rl else 0.0)
				return df if df != 0.0 else s.rose.ovr_x(b) - s.rose.ovr_x(a))
			if cand.is_empty():
				nuovi.append(id)
				continue
			var out: int = cand[0].id
			for j in ids.size():
				if ids[j] == id:
					ids[j] = out
			nuovi.append(out)
		ids = nuovi
	if ids.size() == 7:
		s.rose.set_lineup(ids.slice(0, 7))


## PWA: startPoint(rec). Comincia un punto: recupero, linee, schemi e disposizione.
func start_point(rec: int) -> void:
	s.eroi.hero_reset()   # prima dei cambi: un lupo mannaro torna com'era prima che un altro giocatore prenda il suo posto (loadOpp scrive in p.s)
	rest_players(rec)
	use_lines(rec)
	if g.mixed:   # Mixed (solo app): a ogni meta tutte e due le squadre con il rapporto giusto
		s.rose.set_lineup(s.rose.lineup_ids())
		s.rose.opp_rapporto()
	for p in t[0]:
		p.m["pts"] += 1
	for q in t[1]:
		q.m["pts"] += 1
	opp_schemes()
	place_teams(rec)
	DraftEroi.prossimo(s)
