class_name IaAttacco
extends SistemaSim
## IA d'attacco: i compagni senza disco (formazione, tagli, liberarsi, evitare le linee di passaggio) e la coordinazione (tagli in coppia, give-and-go, isolamento).
## PWA: 04-ia-attacco.js e 04b-ia-coordinazione.js. Lo stato dei giocatori (cs, cut_t, tx, ty, cmd, sx, sy, fx, fy, dz...) sta nei giocatori stessi.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID
const WALK_V: float = 0.8   # chi ha raccolto il disco in meta lo porta alla linea a questa frazione della sua velocita' massima
const RZ_CUT: float = 22.0   # da quanti metri dalla linea di meta i tagli dei cutter vanno dentro la meta
const CUT_CAP: Array = [2, 3]   # quanti tagli possono essere in corso insieme: visione alta 2, altrimenti 3
const MIN_ATT: float = 10.0   # distanza minima dal portatore: i compagni e i difensori (tranne il suo marcatore) non si ammassano sul disco
const SPREAD_R: float = 7.0   # distanza di rispetto tra compagni (attaccanti / difensori a zona)
const SPREAD_K: float = 0.7
const SPREAD_DR: float = 6.0
const SPREAD_DK: float = 0.6
const SKIRT_R: float = 5.5   # raggio che il percorso aggira attorno al portatore
const TEAM_R: float = 3.2    # distanza sotto cui la guardia finale spinge fuori i compagni
const LANE_HW: float = 5.5
const OUT_DY: Array = [3, 5]
const OUT_WIN: Array = [0.35, 0.7]
const OUT_T: float = 1.8
const DODGE_D: float = 3.0
const DODGE_M: float = 1.5
const DODGE_T: float = 1.6
const DODGE_V: float = 1.0   # e' un passo di lato, non uno scatto
const PULL_BACK: int = 3
const PULL_FW: float = 8.0
const PULL_OUT: float = 3.0
const PAIR_GAP: float = 4.0   # secondi minimi tra due tagli in coppia della stessa squadra

# contesto del fotogramma (nella PWA erano variabili locali di updateAttackers catturate da mvA)
var _fw: Variant = null
var _fw_x: float = 0.0
var _hh: GiocatoreSim = null
var _dir: float = 1.0


## PWA: visOf(p).
func vis_of(p: GiocatoreSim) -> float:
	return p.s.vis / 100.0


## PWA: wanderW(p). Quanto si muove a caso (visione bassa).
func wander_w(p: GiocatoreSim) -> float:
	var hh: GiocatoreSim = g.holder
	return clampf((0.5 - vis_of(p)) * 0.6, 0.0, 1.0) * s.punto.aik(p.t)["wander"] * (0.5 if (hh != null and hh.t == p.t and hh.tratto == "general") else 1.0)


## PWA: cutCap(v).
func cut_cap(v: float) -> int:
	return CUT_CAP[0] if v > 0.7 else CUT_CAP[1]


## PWA: pickCut(p,H,d,sch,w). Sceglie dove tagliare.
func pick_cut(p: GiocatoreSim, h: Variant, d: float, sch: String, w: float) -> Dictionary:
	if s.rng.prossimo() < w:
		return {"x": s.rng.intervallo(6.0, FIELD_L - 6.0), "y": s.rng.intervallo(3.0, FIELD_W - 3.0)}
	var hand: bool = p.role == "H"
	var speedy: float = (p.s.vel + s.atl.ath_stat(p, "sal")) / 2.0
	# velocita' e salto alti: il giocatore tende ad andare lungo (piu' spari, meno passaggi per fare meta)
	var th: GiocatoreSim = h if h is GiocatoreSim else null   # in volo H e' solo il punto d'arrivo: nessuna stima del lanciatore
	var base: float = 0.24 if (sch == "vert" or sch == "t1" or sch == "side" or sch == "i34") else (0.22 if sch == "horz" else 0.18)
	var deep_p: float = 0.05 if hand else clampf(clampf(base + (speedy - 55.0) / 100.0 * 0.8, 0.05, 0.8) * s.gittata.deep_appetite(p, th), 0.03, 0.85)   # chi lancia non spara: pochi tagli lunghi
	if not RegolePwa.solo_pwa and th != null and not hand:
		deep_p = LetturaGioco.profondita(s, p, th, deep_p)
	# Legge la posizione al momento della scelta, mai il comando del giocatore.
	if th != null and not hand and p == s.ia_def.avversario_duello():
		var dif: GiocatoreSim = g.ctrl
		var distanza: float = MathJs.hypot(p.x - dif.x, p.y - dif.y)
		var lato: float = clampf((p.x - dif.x) * d, -1.0, 1.0)
		var vicinanza: float = clampf((4.0 - distanza) / 2.0, 0.0, 1.0)
		deep_p = clampf(deep_p + 0.22 * lato * vicinanza, 0.03, 0.85)
	var tx: float
	var ty: float
	var deep: bool = false
	if s.rng.prossimo() < deep_p:
		deep = true
		var dm: float = s.gittata.deep_run(p, th)
		tx = h.x + d * s.rng.intervallo(minf(24.0, dm * 0.8), maxf(24.0, dm))
		ty = s.rng.intervallo(4.0, FIELD_W - 4.0)
	else:
		var dx: float = s.rng.intervallo(-6.0, 4.0) if hand else s.rng.intervallo(8.0, 14.0)
		# il lato dei tagli successivi resta lo stesso piu' spesso: meno andirivieni da un lato all'altro
		var cs_old: float = 0.0 if p.c_side == null else p.c_side
		var sg: float
		if cs_old != 0.0 and s.rng.prossimo() < 0.68:
			sg = cs_old
		else:
			sg = -(cs_old if cs_old != 0.0 else (1.0 if s.rng.prossimo() < 0.5 else -1.0))
		tx = h.x + d * dx
		ty = h.y + sg * s.rng.intervallo(5.0 if hand else 4.0, 10.0 if hand else 12.0)
	var gl: float = FIELD_L - EZ if d > 0.0 else EZ
	if not hand and (gl - h.x) * d < RZ_CUT:
		if deep:
			tx = gl + d * s.rng.intervallo(9.0, EZ - Playbook.RZ_BACK)
		else:
			tx = maxf(tx, gl + 1.5) if d > 0.0 else minf(tx, gl - 1.5)   # vicino alla meta i tagli finiscono dentro la meta
	if not deep:
		if not RegolePwa.solo_pwa and th != null:
			ty = _lato_libero(p, th, clampf(tx, 1.0, FIELD_L - 1.0), ty)
		p.c_side = signf(ty - h.y)
	return {"x": clampf(tx, 1.0, FIELD_L - 1.0), "y": clampf(ty, 2.5, FIELD_W - 2.5), "deep": deep}


## Confronta i due lati solo alla partenza del taglio corto. Chi legge meno il gioco
## cambia lato soltanto se il vantaggio è evidente. La corsa più lunga ha un costo.
func _lato_libero(p: GiocatoreSim, h: GiocatoreSim, x: float, y: float) -> float:
	var altro: float = 2.0 * h.y - y
	if altro < 2.5 or altro > FIELD_W - 2.5 or not space_clear(p, x, altro, t[p.t]):
		return y
	var spazio: float = 9.0
	var alternativo: float = 9.0
	var base: float = clampf(y, 2.5, FIELD_W - 2.5)
	for q in t[1 - p.t]:
		spazio = minf(spazio, MathJs.hypot(q.x - x, q.y - base))
		alternativo = minf(alternativo, MathJs.hypot(q.x - x, q.y - altro))
	var lettura: float = LetturaGioco.lettura(s, p)
	if lettura >= 0.45:
		if not LetturaGioco.corsia_libera(s, p, h, x, altro):
			return y
		if not LetturaGioco.corsia_libera(s, p, h, x, base):
			alternativo += 3.0
	var soglia: float = lerpf(6.0, 1.0, clampf(lettura, 0.0, 1.0))
	if alternativo - spazio <= soglia:
		return y
	var ritardo: float = maxf(0.0, s.mov.ttr(p, x, altro) - s.mov.ttr(p, x, base))
	return altro if alternativo - spazio > soglia + 2.0 * ritardo else y


## PWA: settleTgt(p,x,y,dt). Filtro sul punto di formazione: scorre piano verso il nuovo punto, un salto grande lo porta subito.
func settle_tgt(p: GiocatoreSim, x: float, y: float, dt: float) -> Dictionary:
	if p.sx == null or MathJs.hypot(p.sx - x, p.sy - y) > 16.0:
		p.sx = x
		p.sy = y
	else:
		var k: float = 1.0 - MathJs.exp(-dt * 2.6)
		p.sx += (x - p.sx) * k
		p.sy += (y - p.sy) * k
	return {"x": p.sx, "y": p.sy}


## PWA: spaceClear(p,tx,ty,mates).
func space_clear(p: GiocatoreSim, tx: float, ty: float, mates: Array) -> bool:
	for q in mates:
		if q == p or q == g.holder:
			continue
		if (q.cs == "cut" or q.cs == "finta") and MathJs.hypot(q.tx - tx, q.ty - ty) < 10.0:
			return false
		if MathJs.hypot(q.x - tx, q.y - ty) < 7.0:
			return false
	return true


## PWA: spreadFrom(p,x,y,mates,R,k). Il punto viene spinto via da chi e' troppo vicino (spinta morbida, solo sotto R).
func spread_from(p: GiocatoreSim, x: float, y: float, mates: Array, r: float, k: float) -> Dictionary:
	var px: float = x
	var py: float = y
	for q in mates:
		if q == p or q == g.holder:
			continue
		var mx: float = q.tx if (q.cs == "cut") else q.x
		var my: float = q.ty if (q.cs == "cut") else q.y
		var dx: float = px - mx
		var dy: float = py - my
		if absf(dx) >= r or absf(dy) >= r:
			continue   # la distanza non e' minore di uno dei due scarti: chi e' lontano si salta senza calcolarla
		var d: float = MathJs.hypot(dx, dy)
		if d >= r:
			continue
		if d < 0.3:
			var an: float = p.slot * 0.9 + 0.4
			dx = MathJs.cos(an)
			dy = MathJs.sin(an)
			d = 1.0
		var push: float = (r - d) * k
		px += dx / d * push
		py += dy / d * push
	return {"x": clampf(px, 1.0, FIELD_L - 1.0), "y": clampf(py, 2.5, FIELD_W - 2.5)}


## PWA: skirt(p,H,x,y,R). Aggira chi ha il disco: tappa sul percorso, spinta fuori dal raggio.
func skirt(p: GiocatoreSim, h: GiocatoreSim, x: float, y: float, r: float) -> Dictionary:
	var vx: float = x - p.x
	var vy: float = y - p.y
	var l2: float = vx * vx + vy * vy
	if l2 < 1.0:
		return {"x": x, "y": y}
	var t0: float = ((h.x - p.x) * vx + (h.y - p.y) * vy) / l2
	if t0 <= 0.0:
		return {"x": x, "y": y}   # si allontana dal portatore: niente da aggirare
	var tt: float = minf(t0, 1.0)
	var cx: float = p.x + vx * tt
	var cy: float = p.y + vy * tt
	if MathJs.hypot(cx - h.x, cy - h.y) >= r:
		return {"x": x, "y": y}
	return away_from(h, cx, cy, r)


## PWA: awayFrom(H,x,y,R). Spinge il punto fuori dal raggio R dal portatore.
func away_from(h: Variant, x: float, y: float, r: float) -> Dictionary:
	var dx: float = x - h.x
	var dy: float = y - h.y
	if absf(dx) >= r or absf(dy) >= r:
		return {"x": x, "y": y}
	var d: float = MathJs.hypot(dx, dy)
	if d >= r:
		return {"x": x, "y": y}
	if d < 0.2:
		dx = 0.0
		dy = 1.0 if y >= MID else -1.0
		d = 1.0
	return {"x": clampf(h.x + dx / d * r, 1.0, FIELD_L - 1.0), "y": clampf(h.y + dy / d * r, 2.5, FIELD_W - 2.5)}


# ---------------------------------------------------------------- chiamate rapide

## PWA: callCut(p,kind). Taglio profondo, di rientro o scarico chiamato su un compagno ('auto' sceglie).
func call_cut(p: GiocatoreSim, kind: String) -> Variant:
	var h: GiocatoreSim = g.holder
	if h == null or h.t != p.t or p == h or g.flight != null or g.walk != null:
		return null
	var d: float = dir_of(p.t)
	var fw: float = (p.x - h.x) * d
	if kind == "auto":
		kind = "reset" if (p.role == "H" and fw < 6.0) else ("under" if fw > 15.0 else "deep")   # l'handler alle spalle offre lo scarico
	var x: float
	var y: float
	if kind == "deep":
		x = h.x + d * clampf(maxf(fw + 16.0, 30.0), 26.0, maxf(26.0, minf(60.0, s.gittata.deep_run(p, h) + 4.0)))
		y = clampf(p.y + (-2.0 if p.y < MID else 2.0), 4.0, FIELD_W - 4.0)
	elif kind == "reset":
		var open: float = -g.closed_side if g.marker != null else (-1.0 if p.y < h.y else 1.0)
		x = h.x - d * s.rng.intervallo(3.5, 5.5)
		y = clampf(h.y + open * s.rng.intervallo(6.0, 8.0), 3.0, FIELD_W - 3.0)   # scarico: un passo dietro al disco, sul lato che il marcatore lascia aperto
	else:
		var open2: float = -g.closed_side if g.marker != null else (-1.0 if p.y < h.y else 1.0)
		x = h.x + d * s.rng.intervallo(8.0, 11.0)
		y = clampf(h.y + open2 * s.rng.intervallo(5.0, 9.0), 3.0, FIELD_W - 3.0)   # di rientro: verso il lato aperto dal marcatore
	x = clampf(x, 2.0, FIELD_L - 2.0)
	p.cmd = {"k": kind, "x": x, "y": y, "t": 4.5 if kind == "deep" else 3.0}
	p.cs = "cut"
	p.tx = x
	p.ty = y
	p.cut_t = p.cmd["t"]
	p.called_t = g.tick
	return kind


## PWA: callIso(p). Isolamento: il compagno taglia e gli altri gli liberano il corridoio.
func call_iso(p: GiocatoreSim) -> Variant:
	var k: Variant = call_cut(p, "auto")
	if k == null:
		return null
	_interrompi_sequenza(p.t)
	g.iso = {"p": p, "t": 3.5}
	for q in t[p.t]:
		if q == p or q == g.holder:
			continue
		q.cmd = null
		q.cs = "clear"
		q.cut_t = 3.0
	return k


## ISO e CLEAR sostituiscono la sequenza in corso. Rimane la formazione scelta.
func _interrompi_sequenza(team: int) -> void:
	if not RegolePwa.solo_pwa and g.pb.size() > team and g.pb[team] != null:
		g.pb[team]["active"] = false


## PWA: callClear(team). Tutti tornano in formazione e ripartono con tagli nuovi.
func call_clear(team: int) -> bool:
	if g.holder == null or g.holder.t != team or g.flight != null:
		return false
	_interrompi_sequenza(team)
	for q in t[team]:
		if q == g.holder:
			continue
		q.cmd = null
		q.cs = "clear"
		q.cut_t = s.rng.intervallo(0.3, 0.9)
	g.iso = null
	return true


# ---------------------------------------------------------------- taglio a liberare

## PWA: laneOut(p,H,d). Un taglio che non riceve il disco non deve restare nella corsia davanti al portatore: esce di lato.
func lane_out(p: GiocatoreSim, h: GiocatoreSim, d: float) -> Variant:
	var dy: float = p.y - h.y
	if absf(dy) >= LANE_HW or (p.x - h.x) * d < 2.0:
		return null   # fuori dalla corsia (o dietro al portatore): niente da liberare
	var sg: float = signf(dy)
	if sg == 0.0:
		sg = 1.0 if h.y < MID else -1.0
	var y: float = h.y + sg * (LANE_HW + s.rng.intervallo(OUT_DY[0], OUT_DY[1]))
	if y < 2.5 or y > FIELD_W - 2.5:
		sg = -sg
		y = h.y + sg * (LANE_HW + s.rng.intervallo(OUT_DY[0], OUT_DY[1]))   # la corsia e' contro la linea laterale: esce dall'altra parte
	# continua un poco nel verso in cui correva: uscire di lato non e' un'inversione di corsa
	return {"x": clampf(p.x + clampf(p.vx * 0.35, -2.5, 2.5), 1.0, FIELD_L - 1.0), "y": clampf(y, 2.5, FIELD_W - 2.5)}


## PWA: clearOut(q,H,arr). Prova il taglio a liberare: true se q esce di lato (arr: e' arrivato in fondo al taglio).
func clear_out(q: GiocatoreSim, h: Variant, arr: bool) -> bool:
	var o: Variant = null
	if h != null and g.flight == null and s.rng.prossimo() < clampf(0.6 + vis_of(q) * 0.6, 0.0, 1.0):
		o = lane_out(q, h, dir_of(q.t))
	if o == null:
		return false
	q.cs = "out"
	q.o_d = s.rng.intervallo(OUT_WIN[0], OUT_WIN[1]) if arr else 0.0
	q.tx = o["x"]
	q.ty = o["y"]
	q.cut_t = q.o_d + OUT_T
	g.st["clr"][q.t] += 1   # le partite sospese prima di questo contatore non lo hanno
	return true


## PWA: cutting(q). Sta tagliando: taglio libero, chiamata rapida o movimento dello schema a sequenza.
func cutting(q: GiocatoreSim) -> bool:
	return q.cs == "cut" or q.cs == "finta" or q.cmd != null or (q.sq != null and q.sq != 0)


## PWA: laneDodge(p,H,atk). Chi non taglia e sta sulla linea di passaggio verso un compagno che taglia fa un passo di lato.
func lane_dodge(p: GiocatoreSim, h: Variant, atk: Array) -> Variant:
	if h == null or g.flight != null or g.walk != null:
		p.dz = null
		return null
	if p.dz != null:
		if p.dz["h"] != h:
			p.dz = null
		else:
			p.dz["t"] -= 1.0 / 60.0
			if p.dz["t"] <= 0.0:
				p.dz = null
	# Nell'app le linee attuali hanno precedenza su quelle future, anche se
	# il ricevitore viene dopo nell'ordine della rosa. Nessun array per bersaglio.
	var n := atk.size()
	var storico := RegolePwa.solo_pwa
	var margine := DODGE_D if storico else DODGE_D + 1.2 * vis_of(p)
	for i in n * 2:
		var c: GiocatoreSim = atk[(i >> 1) if storico else i % n]
		if c == p or c == h or not cutting(c):
			continue
		var futuro: bool = i % 2 == 1 if storico else i >= n
		var vx: float = c.x - h.x
		var vy: float = c.y - h.y
		if futuro:
			var meta: Variant = c.cmd if c.cmd != null else (c.rt if c.sq != null and c.sq != 0 else null)
			vx = (meta.x if meta != null else c.tx) - h.x
			vy = (meta.y if meta != null else c.ty) - h.y
		var l2: float = vx * vx + vy * vy
		if l2 < 25.0:
			continue
		var u: float = ((p.x - h.x) * vx + (p.y - h.y) * vy) / l2
		if u < 0.1 or u > 0.95:
			continue
		var qx: float = h.x + vx * u
		var qy: float = h.y + vy * u
		if MathJs.hypot(p.x - qx, p.y - qy) >= margine:
			continue
		var l: float = sqrt(l2)
		var nx: float = -vy / l
		var ny: float = vx / l
		var vp: float = p.vx * nx + p.vy * ny
		var k: float = DODGE_D + DODGE_M
		# il lato resta quello scelto la prima volta; la prima volta chi corre esce dalla parte verso cui va, chi e' fermo da quella dove si trova
		var sg: float
		if p.dz != null and (RegolePwa.solo_pwa or p.dz.get("id") == c.id):
			sg = p.dz["s"]
		elif MathJs.hypot(p.vx, p.vy) > 2.5 and absf(vp) > 0.3:
			sg = signf(vp)
		else:
			sg = 1.0 if ((p.x - qx) * nx + (p.y - qy) * ny) >= 0.0 else -1.0
		if qy + ny * sg * k < 2.0 or qy + ny * sg * k > FIELD_W - 2.0:
			sg = -sg   # contro la linea laterale: dall'altra parte
		p.dz = {"x": clampf(qx + nx * sg * k, 1.0, FIELD_L - 1.0), "y": clampf(qy + ny * sg * k, 2.0, FIELD_W - 2.0), "t": DODGE_T, "h": h, "s": sg}
		if not RegolePwa.solo_pwa:
			p.dz["id"] = c.id
		return p.dz
	return p.dz   # fuori dalla linea: resta ancora un po' dove si e' spostato, poi torna al suo posto


# ---------------------------------------------------------------- pull

## PWA: pullFwX(P,d).
func pull_fw_x(_p: int, d: float) -> float:
	var hx: float = EZ if d > 0.0 else FIELD_L - EZ
	return hx + d * maxf((g.ref["x"] - hx) * d + PULL_FW, PULL_OUT)


## PWA: pullFwd(P,atk,d,side,sch). Quali ricevitori salgono (gli altri, al massimo PULL_BACK, restano dietro). La scelta si fa una volta per pull.
func pull_fwd(_p: int, atk: Array, d: float, side: float, sch: String) -> Array:
	var pu: Dictionary = g.pull
	if not pu.has("fw") or pu["fw"] == null:
		var ci: int = atk.find(pu["catcher"])
		var pr: Array = []
		for i in atk.size():
			pr.append({"i": i, "v": -1e9 if i == ci else (s.playbook.anchor(sch, atk[i].slot, g.ref, d, side)["x"] - g.ref["x"]) * d})
		pr = Js.ordina_stabile(pr, func(a: Dictionary, b: Dictionary) -> float: return a["v"] - b["v"])
		var fw: Array = []
		for k in range(PULL_BACK, pr.size()):
			fw.append(pr[k]["i"])
		pu["fw"] = fw
	var r: Array = []
	for i in pu["fw"]:
		if int(i) < atk.size():
			r.append(atk[int(i)])
	return r


## Movimento dei compagni (mvA in updateAttackers): al pull chi sale non resta dietro la linea, e si aggira chi ha il disco.
func _mva(q: GiocatoreSim, x: float, y: float, dt0: float, am: float = 1.0, vm: float = 1.0) -> void:
	if _fw != null and _fw.has(q) and (x - _fw_x) * _dir < 0.0:
		x = _fw_x
	var tg: Dictionary = {"x": x, "y": y}
	if _hh != null and g.flight == null and g.walk == null:
		tg = skirt(q, _hh, x, y, SKIRT_R)
	s.mov.move_to(q, tg["x"], tg["y"], dt0, am, vm)   # i compagni aggirano chi ha il disco


## PWA: updateAttackers(dt). Muove tutti i compagni del portatore (in volo: attorno al punto d'arrivo).
func update_attackers(dt: float) -> void:
	var pp: int = g.poss
	var atk: Array = t[pp]
	var d: float = dir_of(pp)
	var hh: GiocatoreSim = g.holder
	var fl0: Variant = g.flight
	var h: Variant = hh
	if h == null:
		h = {"x": fl0["tx"], "y": fl0["ty"]} if (fl0 != null and fl0["team"] == pp) else g.ref   # in volo: ci si dispone attorno al punto d'arrivo
	# il lato in cui si dispone l'attacco cambia solo quando il portatore supera il centro di piu' di 2 m
	if g.side_a == null or absf(h.y - MID) >= 2.0:
		g.side_a = 1.0 if h.y < MID else -1.0
	var side: float = g.side_a
	var sch: String = g.sch["att"] if pp == 0 else g.opp["att"]
	var active: int = 0
	for p in atk:
		if p != hh and (p.cs == "cut" or p.cs == "finta"):
			active += 1
	if g.iso != null:
		g.iso["t"] -= dt
		if g.iso["t"] <= 0.0 or hh == null or g.flight != null or g.iso["p"].cmd == null:
			g.iso = null
	# Lo scarico vale per una singola ricezione, anche dopo un dai e vai o un timeout.
	if not RegolePwa.solo_pwa and (g.reset_h != hh or g.stall_t <= 4.5):
		g.reset_h = null
	if hh != null and g.flight == null and g.stall_t > 4.5 and g.reset_h != hh and (RegolePwa.solo_pwa or g.iso == null):
		if RegolePwa.solo_pwa:
			g.reset_h = hh
		var b: GiocatoreSim = null
		var bd: float = 1e9
		for p in atk:
			if p == hh or p.cmd != null or p.role != "H":
				continue
			var dd: float = MathJs.hypot(p.x - hh.x, p.y - hh.y)
			if dd < bd:
				bd = dd
				b = p
		if b != null:
			var open: float = -g.closed_side if g.marker != null else (1.0 if hh.y < MID else -1.0)
			b.cmd = {"k": "reset", "x": clampf(hh.x - d * 4.5, 2.0, FIELD_L - 2.0), "y": clampf(hh.y + open * 6.5, 3.0, FIELD_W - 3.0), "t": 3.0}
			b.cs = "cut"
			if not RegolePwa.solo_pwa:
				g.reset_h = hh
				b.tx = b.cmd["x"]
				b.ty = b.cmd["y"]
	if RegolePwa.solo_pwa or (g.stall_t <= 4.5 and (g.pb.size() <= pp or g.pb[pp] == null or not g.pb[pp]["active"])):
		ai_iso(pp, hh, dt)   # l'IA isola il cutter che ha un vantaggio sul suo marcatore
	_fw = pull_fwd(pp, atk, d, side, sch) if g.pull != null else null   # al pull restano dietro al massimo PULL_BACK ricevitori: gli altri salgono
	_fw_x = pull_fw_x(pp, d) if _fw != null else 0.0
	_hh = hh
	_dir = d
	var iso_t: Variant = null
	if g.iso != null and g.iso["p"].t == pp:
		iso_t = g.iso["p"].cmd   # corridoio da lasciare libero
	for p in atk:
		p.rt = null
		p.sq = 0.0   # dove sta andando (solo per disegnare la linea del taglio); sq: corre un movimento dello schema a sequenza
		if p == hh:
			if g.walk != null:
				var tg: Variant = g.walk["line"] if g.walk.get("stage", 0) != 0 else g.walk["pick"]
				if g.walk.get("stage", 0) != 0:
					s.mov.move_to(p, tg.x, tg.y, dt, 0.9, WALK_V)
				else:
					s.mov.move_to(p, tg.x, tg.y, dt)   # corre a prendere il disco, poi lo porta alla linea di corsa leggera
			else:
				s.mov.move_to(p, p.x, p.y, dt)
			continue
		if g.pull != null and g.pull.get("landed", false) and g.pull.get("picker") == p:
			s.mov.move_to(p, g.disc["x"], g.disc["y"], dt, 0.55, 0.4)   # disco a terra: va a prenderlo camminando
			continue
		if p.fl != null:
			var sp: bool = s.mov.sprinting(p)
			var dt2: bool = g.flight != null and g.flight.get("sparo", false) and p.tratto == "deep"
			_mva(p, p.fl["x"], p.fl["y"], dt, (Movimento.SPRINT_AM if sp else 1.0) * (1.1 if dt2 else 1.0), (Movimento.SPRINT_VM if sp else 1.0) * (1.04 if dt2 else 1.0))
			continue
		if g.call != null and g.call["q"] == p and hh != null and g.flight == null:
			p.rt = {"x": g.call["x"], "y": g.call["y"]}
			s.mov.move_to(p, g.call["x"], g.call["y"], dt, 1.1, 1.0)
			continue
		if p.cmd != null:   # chiamata rapida: corre al punto indicato, piu' deciso di un taglio normale
			var c: Dictionary = p.cmd
			c["t"] -= dt
			var go: bool = c["k"] == "go" and g.flight != null and g.flight["team"] == pp   # give-and-go: si continua a correre mentre il disco e' in volo
			if c["t"] <= 0.0 or (hh == null and not go) or (g.flight != null and not go) or MathJs.hypot(p.x - c["x"], p.y - c["y"]) < 1.5:
				p.cmd = null
				p.cs = "hold"
				p.cut_t = s.rng.intervallo(0.5, 0.9)
			else:
				p.rt = {"x": c["x"], "y": c["y"]}
				_mva(p, c["x"], c["y"], dt, 1.15, 1.0)
				continue
		var tg2: Variant = s.playbook.pb_target(pp, p)   # schema a sequenza
		if tg2 != null:
			if tg2.has("hold"):
				var o: Variant = lane_dodge(p, hh, atk)
				if o != null:
					_mva(p, o["x"], o["y"], dt, 1.0, DODGE_V)
				else:
					_mva(p, p.x, p.y, dt)
			elif tg2.has("free"):   # non ha un movimento previsto: prova comunque a liberarsi con piccoli tagli attorno al suo posto (fuori e dentro)
				p.f_t = (0.0 if p.f_t == null else p.f_t) - dt
				if p.f_t <= 0.0 or p.fx == null:
					var tight: float = 99.0
					for q in t[1 - pp]:
						tight = minf(tight, MathJs.hypot(q.x - p.x, q.y - p.y))
					var out: bool = not (p.f_out == true)
					p.f_out = out
					var fs_old: float = 0.0 if p.fs == null else p.fs
					if fs_old == 0.0 or s.rng.prossimo() < 0.3:
						p.fs = -(fs_old if fs_old != 0.0 else 1.0)   # il lato resta lo stesso per piu' tagli
					var big: float = 1.4 if tight < 2.5 else 1.0
					var post: Dictionary = tg2["post"]
					if out:
						p.fx = clampf(post["x"] + d * s.rng.intervallo(3.0, 7.0) * big, 1.0, FIELD_L - 1.0)
						p.fy = clampf(post["y"] + p.fs * s.rng.intervallo(3.0, 6.0) * big, 2.5, FIELD_W - 2.5)
					else:
						p.fx = post["x"]
						p.fy = post["y"]
					p.f_t = s.rng.intervallo(4.5, 7.0)   # un nuovo piccolo taglio ogni 5-6 secondi circa
					if s.rng.prossimo() < 0.5:
						p.fx = p.x
						p.fy = p.y   # ogni tanto resta dov'e': un momento fermo tra un movimento e l'altro
				var o2: Variant = lane_dodge(p, hh, atk)
				if o2 != null:
					_mva(p, o2["x"], o2["y"], dt, 1.0, DODGE_V)
				else:
					_mva(p, p.fx, p.fy, dt)
			else:
				p.rt = {"x": tg2["x"], "y": tg2["y"]}
				p.sq = 1.0 if g.pb[pp]["stage"] != "set" else 0.0
				_mva(p, tg2["x"], tg2["y"], dt, tg2["am"], tg2["vm"])
			continue
		var v: float = vis_of(p)
		var w: float = wander_w(p)
		p.cut_t -= dt
		if g.flight != null and p.cs == "cut" and v >= 0.55 and g.flight["team"] == pp and MathJs.hypot(p.tx - g.flight["tx"], p.ty - g.flight["ty"]) < 7.0:
			p.cs = "clear"   # disco partito per un altro: libera lo spazio solo se il suo taglio finisce dove sta per arrivare il disco
		if p.cs == "set":
			var a: Dictionary = s.playbook.anchor(sch, p.slot, h, d, side)
			p.w_t -= dt
			if p.w_t <= 0.0:
				p.wx = s.rng.intervallo(6.0, FIELD_L - 6.0)
				p.wy = s.rng.intervallo(3.0, FIELD_W - 3.0)
				p.w_t = s.rng.intervallo(0.9, 2.2)
			var st0: Dictionary = spread_from(p, lerpf(a["x"], p.wx, w), lerpf(a["y"], p.wy, w), atk, SPREAD_R, SPREAD_K)
			var sg0: Dictionary = away_from(h, st0["x"], st0["y"], MIN_ATT)
			var sg1: Dictionary = away_from(iso_t, sg0["x"], sg0["y"], 10.0) if iso_t != null else sg0
			var dz: Variant = lane_dodge(p, hh, atk)
			var sg: Dictionary = dz if dz != null else settle_tgt(p, sg1["x"], sg1["y"], dt)
			var close: bool = MathJs.hypot(p.x - h.x, p.y - h.y) < MIN_ATT
			_mva(p, sg["x"], sg["y"], dt, 1.7 if (close or dz != null) else 0.85, 1.2 if close else 1.0)
			var hc: bool = s.eroi.hero_cut_on(p)
			if hc:
				p.cut_t -= dt * 1.5   # superpoteri: il compagno trasformato riparte prima e non aspetta il suo turno
			if p.cut_t <= 0.0 and hh != null and g.flight == null and iso_t == null:
				var tight_d: float = 99.0
				for q in t[1 - pp]:
					tight_d = minf(tight_d, MathJs.hypot(q.x - p.x, q.y - p.y))
				var tight2: bool = tight_d < 2.2 and g.hold_t > 0.8   # marcato stretto: deve liberarsi, non aspettare
				if v >= 0.5 and g.hold_t < 0.5:
					p.cut_t = 0.15   # aspetta che il lanciatore sia pronto
				else:
					var tg3: Variant = s.eroi.hero_cut(p, h, d)
					if tg3 == null:
						tg3 = pick_cut(p, h, d, sch, w)
					var aspetta: bool = false
					if not RegolePwa.solo_pwa and not hc and (active >= cut_cap(v) or not LetturaGioco.corsia_libera(s, p, hh, tg3.x, tg3.y)):
						aspetta = true
					elif not tight2 and not hc:
						if active >= cut_cap(v):
							aspetta = true
						elif s.rng.prossimo() < clampf(0.12 + v * 1.1, 0.0, 1.0) and not space_clear(p, tg3["x"], tg3["y"], atk):
							aspetta = true
					if aspetta:
						p.cut_t = s.rng.intervallo(0.3, 0.7)   # aspetta che i compagni liberino lo spazio: tetto ai tagli contemporanei
					else:
						p.cs = "cut"
						var tg2b: Dictionary = spread_from(p, tg3["x"], tg3["y"], atk, SPREAD_R, SPREAD_K)
						var tc: Dictionary = away_from(h, tg2b["x"], tg2b["y"], MIN_ATT)
						p.tx = tc["x"]
						p.ty = tc["y"]
						p.cut_t = 3.8 if tg3.get("deep", false) else 2.4
						if not RegolePwa.solo_pwa and not hc and tight2 and LetturaGioco.puo_fintare(s, p, hh):
							p.cs = "finta"
							p.cut_t = 0.32 - p.s.agi * 0.001
						active += 1
						if iso_t == null and w < 0.5 and (RegolePwa.solo_pwa or (active < cut_cap(v) and not hc)):
							var n0: float = g.st["pair"][pp]
							pair_cut(p, bool(tg3.get("deep", false)), h, d, atk)   # taglio in coppia
							if g.st["pair"][pp] > n0:
								active += 1
		elif p.cs == "finta":
			# Destinazione riservata durante il primo passo in direzione opposta.
			if p.cut_t <= 0.0 or hh == null or g.stall_t >= 4.0:
				p.cs = "cut"
				p.cut_t = 3.8 if (p.tx - h.x) * d >= 22.0 else 2.4
				_mva(p, p.tx, p.ty, dt)
			else:
				_mva(p, p.x - signf(p.tx - p.x) * 2.0, p.y, dt, 1.1)
		elif p.cs == "cut":
			p.rt = {"x": p.tx, "y": p.ty}
			_mva(p, p.tx, p.ty, dt)
			var arr: bool = MathJs.hypot(p.x - p.tx, p.y - p.ty) < 1.2
			if arr or p.cut_t <= 0.0:
				if not clear_out(p, hh, arr):
					p.cs = "hold"
					p.cut_t = s.rng.intervallo(1.2, 2.2)   # fuori dalla corsia si ferma un momento
		elif p.cs == "out":
			if p.o_d > 0.0:
				p.o_d -= dt
				_mva(p, p.x, p.y, dt)   # ancora libero per ricevere: un attimo fermo
			else:
				p.rt = {"x": p.tx, "y": p.ty}
				_mva(p, p.tx, p.ty, dt, 1.1, 1.0)
			if p.o_d <= 0.0 and (MathJs.hypot(p.x - p.tx, p.y - p.ty) < 1.5 or p.cut_t <= 0.0):
				p.cs = "clear"   # fuori dalla corsia: torna nella formazione
		elif p.cs == "hold":
			var o3: Variant = lane_dodge(p, hh, atk)
			if o3 != null:
				_mva(p, o3["x"], o3["y"], dt, 1.0, DODGE_V)
			else:
				_mva(p, p.x, p.y, dt)
			if p.cut_t <= 0.0:
				if s.rng.prossimo() < clampf(v * 1.15, 0.0, 1.0):
					p.cs = "clear"
				else:
					p.cs = "set"
					p.cut_t = s.rng.intervallo(1.5 + 0.9 * v, 4.0)
		else:   # clear: torna nella formazione dello schema
			var a0: Dictionary = s.playbook.anchor(sch, p.slot, h, d, side)
			var a1: Dictionary = spread_from(p, a0["x"], a0["y"], atk, SPREAD_R, SPREAD_K)
			var a2: Dictionary = away_from(h, a1["x"], a1["y"], MIN_ATT)
			var a3: Dictionary = away_from(iso_t, a2["x"], a2["y"], 10.0) if iso_t != null else a2
			var devia: Variant = lane_dodge(p, hh, atk) if not RegolePwa.solo_pwa else null
			var a: Dictionary = devia if devia != null else settle_tgt(p, a3["x"], a3["y"], dt)
			var close2: bool = MathJs.hypot(p.x - h.x, p.y - h.y) < MIN_ATT
			_mva(p, a["x"], a["y"], dt, 1.7 if close2 else 1.0, 1.2 if close2 else 1.0)
			if MathJs.hypot(p.x - a["x"], p.y - a["y"]) < 2.5:
				p.cs = "set"
				p.cut_t = s.rng.intervallo(1.5 + 0.9 * v, 4.0)   # in formazione si aspetta di piu' prima del taglio successivo
	# guardia finale: chi si ritrova comunque troppo vicino al portatore viene spinto fuori e perde la velocita' verso di lui
	if hh != null and g.flight == null and g.walk == null and g.mode == "play":
		for q in atk:
			if q == hh:
				continue
			var dx: float = q.x - hh.x
			var dy: float = q.y - hh.y
			var dd: float = MathJs.hypot(dx, dy)
			if dd >= TEAM_R:
				continue
			if dd < 0.2:
				dx = 0.0
				dy = 1.0 if q.y >= MID else -1.0
				dd = 1.0
			var ux: float = dx / dd
			var uy: float = dy / dd
			var step: float = minf(TEAM_R - dd, 14.0 * dt)
			q.x = clampf(q.x + ux * step, 1.0, FIELD_L - 1.0)
			q.y = clampf(q.y + uy * step, 1.0, FIELD_W - 1.0)
			var vin: float = q.vx * ux + q.vy * uy
			if vin < 0.0:
				q.vx -= vin * ux
				q.vy -= vin * uy


# ---------------------------------------------------------------- coordinazione dell'attacco (04b)

## PWA: pairCut(p,deep,H,d,atk). Tagli in coppia: quando un cutter va lungo, un compagno che legge il gioco viene sotto sul lato opposto (e viceversa).
func pair_cut(p: GiocatoreSim, deep: bool, h: Variant, d: float, atk: Array) -> void:
	if g.holder == null or g.flight != null:
		return
	if g.pair_t == null:
		g.pair_t = [-99.0, -99.0]
	if (0.0 if g.gt == null else g.gt) - g.pair_t[p.t] < PAIR_GAP:
		return
	var q: GiocatoreSim = null
	var pb: Variant = g.pb[p.t] if g.pb.size() > p.t else null
	var distanza: float = INF
	for candidato: GiocatoreSim in atk:
		if candidato == p or candidato == g.holder or candidato.cmd != null or candidato.fl != null \
				or (candidato.cs != "set" and candidato.cs != "hold") or candidato.role == "H" or not (vis_of(candidato) >= 0.45):
			continue
		if not RegolePwa.solo_pwa and pb != null and pb.active and pb.follow.get(candidato.id, false):
			continue
		var d0: float = MathJs.hypot(candidato.x - p.x, candidato.y - p.y)
		if q == null or d0 < distanza:   # a parità di distanza resta il primo nella formazione
			q = candidato
			distanza = d0
	if q == null:
		return
	var v: float = (vis_of(p) + vis_of(q)) / 2.0
	if s.rng.prossimo() > clampf(0.15 + v * 0.7, 0.0, 0.85):
		return
	var away: float = -1.0 if p.ty >= h.y else 1.0   # l'altro lato rispetto al primo taglio
	var tx: float
	var ty: float
	if deep:
		tx = h.x + d * s.rng.intervallo(8.0, 12.0)
		ty = h.y + away * s.rng.intervallo(5.0, 9.0)   # il primo va lungo: il secondo viene sotto
	else:
		tx = h.x + d * s.rng.intervallo(26.0, 32.0)
		ty = h.y + away * s.rng.intervallo(6.0, 11.0)   # il primo viene sotto: il secondo attacca la profondita'
	var tt: Dictionary = spread_from(q, clampf(tx, 1.0, FIELD_L - 1.0), clampf(ty, 3.0, FIELD_W - 3.0), atk, SPREAD_R, SPREAD_K)
	var tc: Dictionary = away_from(h, tt["x"], tt["y"], MIN_ATT)
	if not RegolePwa.solo_pwa:
		if not space_clear(q, tc.x, tc.y, atk) or not LetturaGioco.corsia_libera(s, q, h, tc.x, tc.y):
			return
		if MathJs.hypot(tc.x - h.x, tc.y - h.y) > s.gittata.throw_max(h):
			return
	q.cs = "cut"
	q.tx = tc["x"]
	q.ty = tc["y"]
	q.cut_t = 2.6 if deep else 3.6
	q.pair_t = g.tick
	g.st["pair"][q.t] += 1
	g.pair_t[p.t] = 0.0 if g.gt == null else g.gt


## PWA: giveGo(th,dist). Chi ha appena fatto un passaggio corto riparte subito in avanti sul lato libero, per ricevere di nuovo.
func give_go(th: GiocatoreSim, dist: float) -> void:
	if dist >= 14.0 or (th.t == 0 and not g.auto and g.holder == th):
		return
	if s.rng.prossimo() > clampf(0.2 + 0.55 * vis_of(th) + (0.1 if th.role == "H" else 0.0), 0.0, 0.85):
		return
	var d: float = dir_of(th.t)
	var mk: GiocatoreSim = null
	for q in t[1 - th.t]:
		if q.mark == th:
			mk = q
			break
	var side: float = (-1.0 if mk.y >= th.y else 1.0) if mk != null else (1.0 if th.y < MID else -1.0)   # riparte dal lato opposto al suo marcatore
	var x: float = clampf(th.x + d * s.rng.intervallo(10.0, 15.0), 2.0, FIELD_L - 2.0)
	var y: float = clampf(th.y + side * s.rng.intervallo(3.0, 7.0), 3.0, FIELD_W - 3.0)
	if not RegolePwa.solo_pwa and g.flight != null:
		# La continuazione si prepara rispetto alla ricezione, evitando di tornarci sopra.
		var f: Dictionary = g.flight
		if MathJs.hypot(x - f.tx, y - f.ty) < 6.0:
			y = clampf(f.ty - side * 8.0, 3.0, FIELD_W - 3.0)
		if MathJs.hypot(x - f.tx, y - f.ty) < 5.0 or not space_clear(th, x, y, t[th.t]):
			return
	th.cmd = {"k": "go", "x": x, "y": y, "t": 2.6}
	th.cs = "cut"
	th.tx = x
	th.ty = y
	g.st["gg"][th.t] += 1


## PWA: aiIso(P,Hh,dt). Se un suo cutter e' piu' veloce del proprio marcatore, l'IA gli libera il campo.
func ai_iso(pp: int, hh: Variant, dt: float) -> void:
	if not s.punto.ai_team(pp) or hh == null or g.flight != null or g.iso != null or g.walk != null or g.hold_t < 0.6:
		return
	var lv: Dictionary = s.punto.aik(pp)
	if s.rng.prossimo() > dt * 0.15 * lv["smart"]:
		return   # circa uno ogni 7-10 secondi di possesso al livello alto, se c'e' un mismatch
	var best: GiocatoreSim = null
	var bs: float = 10.0   # almeno 10 punti di Velocita' (o Scatto) in piu' del marcatore
	for q in t[pp]:
		if q == hh or q.cmd != null or q.fl != null:
			continue
		var mk: GiocatoreSim = null
		for x in t[1 - pp]:
			if x.mark == q:
				mk = x
				break
		if mk == null:
			continue
		var sc: float = maxf(q.s.vel - mk.s.vel, q.s.sca - mk.s.sca)
		if sc > bs:
			bs = sc
			best = q
	if best != null and call_iso(best) != null:
		g.st["iso"][pp] += 1
