class_name RoseSim
extends SistemaSim
## Rose in partita: i 7 in campo, la rosa avversaria (OPP), la forma del giorno, gli infortuni, le due linee. PWA: 12-allenamenti-rose.js (parte che serve in partita) e 21-due-linee.js.
## Le voci della rosa avversaria (s.opp["list"]) sono Dictionary {n, full, f, r, age, tl, tf, tv, s, trait, st...}; le linee (s.opp["ln"]) {lo, ld, dbl}.

const INJ_K: float = 0.045
const COND_PEN: float = 0.04   # forza persa per ogni punto di condizione che manca (100 = in piena forma)
const DBL_PEN: float = 7.0     # chi gioca in attacco e in difesa non riposa mai tra una meta e l'altra e rende questi punti in meno (in entrambe le linee)


## PWA: ovrX(x). Overall (con decimali) nel ruolo migliore, per un giocatore in campo o per una voce di rosa.
func ovr_x(x: Variant) -> float:
	if x is GiocatoreSim:
		return Overall.ovr_x({"s": x.s, "role": x.role})
	return Overall.ovr_x(x)


## PWA: mean9(o). La forza di un giocatore = Overall nel suo ruolo.
func mean9(o: Variant) -> float:
	return ovr_x(o)


static func contiene(lista: Array, o: Variant) -> bool:
	for x in lista:
		if is_same(x, o):
			return true
	return false


## PWA: loadOpp(p,o,sub). Mette in campo (al posto di p) la voce o della rosa avversaria; sub: entra a partita in corso (pavimento, energia).
func load_opp(p: GiocatoreSim, o: Dictionary, sub: bool) -> void:
	var full: String = o["full"] if (o.get("full") != null and o["full"] != "") else o["n"]
	p.name = o["n"]
	p.look = Aspetto.make_look(full, bool(o.get("f", false)))
	p.age = o["age"]
	p.role = o["r"]
	p.tl = o["tl"]
	p.tf = o["tf"]
	p.tv = o["tv"]
	p.tal = Js.arrotonda((o["tl"] + o["tf"] + o["tv"]) / 3.0)
	p.ro = o
	if o.has("trait"):
		p.tratto = o["trait"]
	else:
		var tr: String = Tratti.trait_for(full, o["s"], o["r"])
		p.tratto = tr if tr != "" else null   # niente tratto = null, come in JavaScript
	var dp: float = 0.0
	var ln: Variant = s.opp.get("ln")
	if sub and ln != null and contiene(ln["dbl"], o):
		dp = DBL_PEN   # in entrambe le linee (21-due-linee.js): non riposa mai
	for k in Campo.KEYS:
		if sub:
			p.s[k] = Pavimento.flow_floor(k, clampf(o["s"][k] + g.opp_plus - dp, 1.0, 99.0))   # chi entra a partita in corso: anche lui con il pavimento (28-pavimento.js)
		else:
			p.s[k] = o["s"][k]
	if sub:
		p.b = p.s.duplicate()
		p.st = o["st"] if o.get("st") != null else 100.0
		p.run = 0.0
		p.miss = 0.0
		p.hot = false
		p.cold = false


## PWA: setLineup(ids). Formazione: 7 giocatori in campo (prima gli handler), gli altri in panchina. Nel Mixed (solo app) i 7 rispettano il rapporto della meta.
func set_lineup(ids: Array) -> void:
	if g.mixed:
		ids = con_rapporto(ids)
	var l: Array = []
	for id in ids:
		l.append(s.sq[int(id)])
	l = Js.ordina_stabile(l, func(a: GiocatoreSim, b: GiocatoreSim) -> float:
		var df: float = (0.0 if a.role == "H" else 1.0) - (0.0 if b.role == "H" else 1.0)
		return df if df != 0.0 else float(a.id - b.id))
	t[0] = l
	for i in l.size():
		l[i].t = 0
		l[i].i = i
		l[i].slot = i


## PWA: checkInjuries(). A fine meta chi e' in campo ed e' stanco (energia sotto 50) rischia; stop di 1-3 partite (ogni tanto 5-8, di piu' dopo i 32 anni).
func check_injuries() -> Array:
	var out: Array = []
	for p in t[0]:
		var cd: float = p.cond   # rischio: energia finita in partita (di piu' se la condizione e' bassa) e la fatica accumulata
		var f: float = (clampf((50.0 - p.st) / 50.0, 0.0, 1.0) * (1.0 + clampf((60.0 - cd) / 60.0, 0.0, 1.0)) + 0.25 * clampf((40.0 - cd) / 40.0, 0.0, 1.0)) * g.inj_k
		if f > 0.0 and s.rng.prossimo() < INJ_K * f:
			if s.rng.prossimo() < 0.1 + (0.07 if p.age >= 32.0 else 0.0):
				p.inj = 5.0 + floorf(s.rng.prossimo() * 4.0)
			else:
				p.inj = 1.0 + floorf(s.rng.prossimo() * 3.0)
			p.inj_new = true
			out.append(p)
	g.injured = out
	return out


## PWA: oppLine(rec). A ogni meta entra la linea giusta: se ricevi tu, l'avversario difende.
func opp_line(rec: int) -> void:
	var ln: Variant = s.opp.get("ln")
	if ln == null:
		return
	var want: Array = ln["ld"] if rec == 0 else ln["lo"]
	for i in mini(7, want.size()):
		if not is_same(t[1][i].ro, want[i]):
			load_opp(t[1][i], want[i], true)


## PWA: twoLines(list). Le due linee di una rosa: i 7 migliori in attacco, i 7 migliori dei rimasti in difesa; chi manca viene preso dai migliori in difesa e gioca in entrambe (dbl).
static func two_lines(lista: Array) -> Dictionary:
	var lo: Array = Potenza.best_seven(lista)
	var rest: Array = []
	for o in lista:
		if not contiene(lo, o):
			rest.append(o)
	var ld: Array = Potenza.best_seven(rest)
	var dbl: Array = []
	if ld.size() < 7:
		var ord: Array = Js.ordina_stabile(lo, func(a: Dictionary, b: Dictionary) -> float: return Overall.rate(b["s"], "D") - Overall.rate(a["s"], "D"))
		for o in ord:
			if ld.size() >= 7:
				break
			ld.append(o)
			dbl.append(o)
	return {"lo": lo, "ld": ld, "dbl": dbl}


## PWA: oppLinesSet(). Partita giocata: le linee dell'avversario per questa partita (le chiama l'avvio della partita di carriera, dopo applyRoster).
func opp_lines_set() -> void:
	s.opp["ln"] = two_lines(s.opp["list"]) if not (s.opp["list"] as Array).is_empty() else null


## PWA: fixLineup(). Cambio automatico: al posto di ogni infortunato in campo entra il migliore disponibile dello stesso ruolo.
func fix_lineup() -> void:
	var ids: Array = lineup_ids().duplicate()
	var healthy: Array = []
	for p in s.sq:
		if not (p.inj > 0.0):
			healthy.append(p)
	for i in ids.size():
		var id: int = ids[i]
		if not (s.sq[id].inj > 0.0):
			continue
		var role: Variant = s.sq[id].role
		var cand: Array = []
		for q in healthy:
			if not ids.has(q.id):
				cand.append(q)
		cand = Js.ordina_stabile(cand, func(a: GiocatoreSim, b: GiocatoreSim) -> float:
			var d: float = float(b.role == role) - float(a.role == role)
			if d != 0.0:
				return d
			d = b.st - a.st
			if d != 0.0:
				return d
			return b.tal - a.tal)
		if not cand.is_empty():
			ids[i] = cand[0].id
	set_lineup(ids)


## PWA: lineupIds(). Gli id dei 7 in campo.
func lineup_ids() -> Array:
	var ids: Array = []
	for p in t[0]:
		ids.append(p.id)
	return ids


## PWA: blockIds(def). «Cambia tutti e 7»: al posto della formazione entrano i 7 migliori sani della panchina (3 handler e 4 cutter se ci sono; in difesa conta la Difesa).
## Con meno di 7 in panchina entrano tutti e gli altri posti restano ai migliori che erano in campo. Ritorna gli id, oppure null.
func block_ids(def: bool) -> Variant:
	var on: Array = lineup_ids()
	var sc: Callable = func(p: GiocatoreSim) -> float: return Overall.rate(p.s, "D") if def else ovr_x(p)
	var pool: Array = []
	for p in s.sq:
		if not (p.inj > 0.0) and not on.has(p.id):
			pool.append(p)
	if pool.is_empty():
		return null
	var pick: Array = pick_seven(pool, sc)
	if pick.size() < 7:
		var sani: Array = []
		for p in t[0]:
			if not (p.inj > 0.0):
				sani.append(p)
		sani = Js.ordina_stabile(sani, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return sc.call(b) - sc.call(a))
		pick = pick + sani.slice(0, 7 - pick.size())
	if pick.size() != 7:
		return null
	var ids: Array = []
	for p in pick:
		ids.append(p.id)
	return ids


## PWA: dTop. Valutazione difensiva della rosa, senza la forma temporanea.
func migliori_difensori() -> Array:
	var sani: Array = s.sq.filter(func(p: GiocatoreSim) -> bool: return p.inj <= 0.0)
	return Js.ordina_stabile(sani, func(a: GiocatoreSim, b: GiocatoreSim) -> float:
		return Overall.rate(b.b if b.b is Dictionary else b.s, "D") - Overall.rate(a.b if a.b is Dictionary else a.s, "D")
	).slice(0, 7).map(func(p: GiocatoreSim) -> int: return p.id)


func migliori_attaccanti() -> Array:
	var sani: Array = s.sq.filter(func(p: GiocatoreSim) -> bool: return p.inj <= 0.0)
	return pick_seven(sani, ovr_x).map(func(p: GiocatoreSim) -> int: return p.id)


## PWA: pickSeven(list,p=>p.role,meanOf) per i giocatori in campo: i migliori 3 handler e i migliori 4 cutter (se ne mancano, i migliori rimasti).
func pick_seven(lista: Array, valore: Callable) -> Array:
	var by_m: Callable = func(a: GiocatoreSim, b: GiocatoreSim) -> float: return valore.call(b) - valore.call(a)
	var hs: Array = []
	var cs: Array = []
	for p in lista:
		if p.role == "H":
			hs.append(p)
		elif p.role == "C":
			cs.append(p)
	var pick: Array = Js.ordina_stabile(hs, by_m).slice(0, 3) + Js.ordina_stabile(cs, by_m).slice(0, 4)
	if pick.size() < 7:
		var resto: Array = []
		for p in lista:
			if not pick.has(p):
				resto.append(p)
		pick = pick + Js.ordina_stabile(resto, by_m).slice(0, 7 - pick.size())
	return pick


## Solo app (Mixed). Quanti uomini in campo nella meta in corso, con il rapporto a turni (ABBA): 4 uomini nella prima meta,
## poi 3 (cioe' 4 donne) nella seconda e nella terza, 4 nella quarta e nella quinta, e cosi' via.
func maschi_ora() -> int:
	return 4 if (int(g.point_no) / 2) % 2 == 0 else 3


## Solo app (Mixed). I 7 id portati al rapporto della meta: chi e' di troppo di un genere (il piu' debole) lascia il posto al migliore
## disponibile dell'altro (sano, poi riposato, poi dello stesso ruolo, poi piu' forte). Se in panchina manca l'altro genere, quel posto resta com'e'.
func con_rapporto(ids: Array) -> Array:
	var out: Array = ids.duplicate()
	if out.size() != 7:
		return out
	var uomini: int = out.filter(func(id: Variant) -> bool: return not s.sq[int(id)].f).size()
	var di_troppo: int = uomini - maschi_ora()
	if di_troppo == 0:
		return out
	var esce_donna: bool = di_troppo < 0   # troppe donne: esce una donna ed entra un uomo
	var uscenti: Array = out.filter(func(id: Variant) -> bool: return s.sq[int(id)].f == esce_donna)
	uscenti = Js.ordina_stabile(uscenti, func(a: Variant, b: Variant) -> float: return ovr_x(s.sq[int(a)]) - ovr_x(s.sq[int(b)]))
	for k in absi(di_troppo):
		var via: GiocatoreSim = s.sq[int(uscenti[k])]
		var cand: Array = s.sq.filter(func(q: GiocatoreSim) -> bool: return q.f != esce_donna and not (q.inj > 0.0) and not out.has(q.id))
		if cand.is_empty():
			break
		cand = Js.ordina_stabile(cand, func(a: GiocatoreSim, b: GiocatoreSim) -> float:
			var d: float = float(b.st >= 46.0) - float(a.st >= 46.0)
			if d == 0.0:
				d = float(b.role == via.role) - float(a.role == via.role)
			return d if d != 0.0 else ovr_x(b) - ovr_x(a))
		out[out.find(via.id)] = (cand[0] as GiocatoreSim).id
	return out


## Solo app (Mixed). L'avversario si adegua allo stesso rapporto: chi e' di troppo (il piu' debole) esce per il migliore riposato dell'altro genere.
func opp_rapporto() -> void:
	var lista: Array = s.opp.get("list", [])
	var dentro: Array = t[1].filter(func(q: GiocatoreSim) -> bool: return q.ro != null)
	if dentro.size() != 7:
		return
	var uomini: int = dentro.filter(func(q: GiocatoreSim) -> bool: return not Js.vero(q.ro.get("f"))).size()
	var di_troppo: int = uomini - maschi_ora()
	if di_troppo == 0:
		return
	var esce_donna: bool = di_troppo < 0
	var uscenti: Array = Js.ordina_stabile(dentro.filter(func(q: GiocatoreSim) -> bool: return Js.vero(q.ro.get("f")) == esce_donna), func(a: GiocatoreSim, b: GiocatoreSim) -> float: return mean9(a.ro) - mean9(b.ro))
	for k in absi(di_troppo):
		var in_campo: Array = t[1].map(func(q: GiocatoreSim) -> Variant: return q.ro)
		var cand: Array = lista.filter(func(o: Dictionary) -> bool: return Js.vero(o.get("f")) != esce_donna and not contiene(in_campo, o))
		if cand.is_empty():
			break
		cand = Js.ordina_stabile(cand, func(a: Dictionary, b: Dictionary) -> float:
			var d: float = float(float(b.get("st", 100.0)) >= 52.0) - float(float(a.get("st", 100.0)) >= 52.0)
			return d if d != 0.0 else mean9(b) - mean9(a))
		load_opp(uscenti[k], cand[0], true)
