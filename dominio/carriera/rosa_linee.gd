class_name RosaLinee
extends RefCounted
## La rosa e le linee d'attacco e di difesa. PWA: byFull, idsOf, namesOf, suggestedLines, autoLines, fixLines, matchLine (30-carriera/04-rosa-linee.js).
## La rosa e' `sv.squad` (schede-giocatore); l'`id` di un giocatore e' la sua posizione nella lista. Le linee (`lineO`, `lineD`) sono liste ordinate di nomi completi (`full`).

const SQ_MIN: int = 12   # rosa minima e massima (PWA: SQ_MIN, SQ_MAX in 04-rosa-linee.js)
const SQ_MAX: int = 28
## Solo app: la rosa a cui il vivaio riporta la squadra dopo ritiri e scadenze (14 = due linee da 7). Con 12 due giocatori dovevano giocare in doppia linea (con la stanchezza che ne segue), cosa che il computer non subisce.
const SQ_COMODA: int = 14


static func _inj(p: Dictionary) -> bool:
	return int(p.get("inj", 0)) != 0


static func _cond(p: Dictionary) -> float:
	return 100.0 if p.get("cond") == null else float(p["cond"])


## PWA: byFull(f). Posizione del giocatore con quel nome completo, -1 se non c'e'.
static func by_full(sv: StatoCarriera, nome: String) -> int:
	for i in sv.squad.size():
		if sv.squad[i]["full"] == nome:
			return i
	return -1


## PWA: idsOf(names).
static func ids_of(sv: StatoCarriera, nomi: Array) -> Array:
	var ids: Array = []
	for n in nomi:
		var i: int = by_full(sv, str(n))
		if i >= 0:
			ids.append(i)
	return ids


static func _ef(p: Dictionary, r: String) -> float:
	return Overall.rate(p["s"], r) - RoseSim.COND_PEN * (100.0 - _cond(p))


## PWA: suggestedLines(). Attacco = 3 migliori handler + 4 migliori cutter; difesa = i 7 migliori difensori (almeno 2 handler). Ritorna {lineO, lineD} come nomi.
static func suggested_lines(sv: StatoCarriera) -> Dictionary:
	var sq: Array = sv.squad
	var ok: Array = []
	for p in sq:
		if not _inj(p):
			ok.append(p)
	var por: Callable = func(r: String) -> Callable:
		return func(a: Dictionary, b: Dictionary) -> float: return _ef(b, r) - _ef(a, r)
	var hh: Array = []
	var cc: Array = []
	for p in ok:
		if Overall.role_r(p) == "H":
			hh.append(p)
		else:
			cc.append(p)
	var H: Array = Js.ordina_stabile(hh, por.call("H"))
	var C: Array = Js.ordina_stabile(cc, por.call("C"))
	var o: Array = H.slice(0, 3) + C.slice(0, 4)
	if o.size() < 7:
		var altri: Array = []
		for p in ok:
			if not o.has(p):
				altri.append(p)
		altri = Js.ordina_stabile(altri, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
		o = o + altri.slice(0, 7 - o.size())
	var dv: Callable = func(p: Dictionary) -> float: return _ef(p, "D") - (2.0 * RoseSim.DBL_PEN + 2.0 if o.has(p) else 0.0)
	var by_d: Callable = func(a: Dictionary, b: Dictionary) -> float: return dv.call(b) - dv.call(a)
	var dh: Array = Js.ordina_stabile(H, by_d).slice(0, 2)
	var resto: Array = []
	for p in ok:
		if not dh.has(p):
			resto.append(p)
	var d: Array = dh + Js.ordina_stabile(resto, by_d).slice(0, 5)
	return {"lineO": o.map(func(p: Dictionary) -> String: return p["full"]), "lineD": d.map(func(p: Dictionary) -> String: return p["full"])}


## PWA: autoLines().
static func auto_lines(sv: StatoCarriera) -> void:
	var l: Dictionary = suggested_lines(sv)
	sv.d["lineO"] = l["lineO"]
	sv.d["lineD"] = l["lineD"]


## PWA: fixLines(). Completa le linee fino a 7 nomi presenti in rosa e conserva le selezioni in eccesso nell’app. Gli infortunati restano in linea: rientrano da soli quando guariscono.
static func fix_lines(sv: StatoCarriera) -> void:
	for k in ["lineO", "lineD"]:
		var L: Array = []
		for n in sv.d.get(k, []):
			if by_full(sv, str(n)) >= 0 and not L.has(n):
				L.append(n)
		var oth: Array = sv.d.get("lineD" if k == "lineO" else "lineO", [])
		var rest: Array = []
		for p in sv.squad:
			if not _inj(p) and not L.has(p["full"]):
				rest.append(p)
		rest = Js.ordina_stabile(rest, func(a: Dictionary, b: Dictionary) -> float:
			var dup: float = float((1 if oth.has(a["full"]) else 0) - (1 if oth.has(b["full"]) else 0))
			if dup != 0.0:
				return dup
			return Overall.rate(b["s"], "D") - Overall.rate(a["s"], "D") if k == "lineD" else Overall.ovr_x(b) - Overall.ovr_x(a))
		while L.size() < 7 and not rest.is_empty():
			L.append(rest.pop_front()["full"])
		sv.d[k] = L.slice(0, 7) if RegolePwa.solo_pwa else L


## PWA: matchLine(k). La linea di oggi: al posto di chi e' infortunato entra il migliore disponibile dello stesso ruolo (la linea salvata non cambia). Ritorna gli id.
static func match_line(sv: StatoCarriera, k: String) -> Array:
	var ids: Array = ids_of(sv, sv.d.get(k, [])).slice(0, 7)
	var out: Array = []
	var oth: Array = sv.d.get("lineD" if k == "lineO" else "lineO", [])
	for id in ids:
		var p: Dictionary = sv.squad[id]
		if not _inj(p):
			out.append(id)
			continue
		var cand: Array = []
		for i in sv.squad.size():
			if not _inj(sv.squad[i]) and not ids.has(i) and not out.has(i):
				cand.append(i)
		cand = Js.ordina_stabile(cand, func(a: int, b: int) -> float:
			var qa: Dictionary = sv.squad[a]
			var qb: Dictionary = sv.squad[b]
			var r: float = float((1 if Overall.role_r(qb) == Overall.role_r(p) else 0) - (1 if Overall.role_r(qa) == Overall.role_r(p) else 0))
			if r != 0.0:
				return r
			r = float((1 if oth.has(qa["full"]) else 0) - (1 if oth.has(qb["full"]) else 0))
			if r != 0.0:
				return r
			return Overall.rate(qb["s"], "D") - Overall.rate(qa["s"], "D") if k == "lineD" else Overall.ovr_x(qb) - Overall.ovr_x(qa))
		if not cand.is_empty():
			out.append(cand[0])
	return out


## PWA: applySurnames(SQ) (10-sim/12-allenamenti-rose.js). Il nome mostrato in partita e' il cognome (con l'iniziale se due compagni lo condividono); il soprannome scelto vale al posto del cognome.
static func apply_surnames(sv: StatoCarriera) -> void:
	var cnt: Dictionary = {}
	for p in sv.squad:
		if p.get("sur"):
			var ss: String = RoseVere.short_sur(p["sur"])
			cnt[ss] = int(cnt.get(ss, 0)) + 1
	var nomi: Dictionary = {}   # solo app: i nomi di battesimo di chi ha lo stesso cognome, per distinguere anche due «Laffi A.»
	for p in sv.squad:
		if cnt.get(RoseVere.short_sur(p["sur"]) if p.get("sur") else "", 0) > 1 and not p.get("nick"):
			var s0: String = RoseVere.short_sur(p["sur"])
			if not nomi.has(s0):
				nomi[s0] = []
			(nomi[s0] as Array).append(_nome_di_battesimo(p))
	for p in sv.squad:
		if p.get("nick"):
			p["name"] = p["nick"]
			continue
		if not p.get("sur"):
			continue
		var fn: String = _nome_di_battesimo(p)
		var s2: String = RoseVere.short_sur(p["sur"])
		if cnt[s2] > 1 and fn != "":
			p["name"] = s2 + " " + (_iniziale(fn, nomi[s2]) if not RegolePwa.solo_pwa else fn[0] + ".")
		else:
			p["name"] = s2


static func _nome_di_battesimo(p: Dictionary) -> String:
	var lb: String = str(p.get("label", ""))
	return (lb.left(lb.length() - p["sur"].length()) if lb.ends_with(p["sur"]) else lb).strip_edges().split(" ")[0]


## L'iniziale che distingue dai compagni con lo stesso cognome: «A.»; se anche l'iniziale e' uguale, piu' lettere («Al.» e «Ar.»), e se serve il nome intero.
static func _iniziale(fn: String, altri: Array) -> String:
	for n in range(1, fn.length() + 1):
		var uguali: int = 0
		for a in altri:
			if str(a).left(n) == fn.left(n):
				uguali += 1
		if uguali <= 1:
			return fn.left(n) + ("." if n < fn.length() else "")
	return fn


## L'effetto di squadData() seguito da setSquad() (04-rosa-linee.js, 12-allenamenti-rose.js) sui giocatori che restano: la condizione si arrotonda, i campi numerici mancanti diventano 0,
## il soprannome vuoto resta vuoto, l'infortunio appena avvenuto (injNew) e le statistiche dell'ultima partita (m) ripartono. Si usa dopo ogni cessione o ritiro.
static func normalizza_scheda(p: Dictionary) -> void:
	p["cond"] = int(Js.arrotonda(float(p["cond"]))) if p.get("cond") != null else 100
	for k in ["inj", "abs", "ret", "retHold", "injC", "injBig", "idle", "mood", "prom", "rw", "sad", "ext", "ti"]:
		p[k] = int(p.get(k, 0)) if p.get(k) != null else 0
	for k in ["hang", "raise", "tk"]:
		p[k] = float(p[k]) if p.get(k) else 0.0
	p["tr"] = bool(p.get("tr", false))
	p["pri"] = 1 if p.get("pri") else 0
	p["nick"] = str(p["nick"]) if p.get("nick") else ""
	p["injNew"] = false
	p.erase("m")
