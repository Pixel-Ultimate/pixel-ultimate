class_name ProgressioneClub
extends RefCounted
## L'intesa tra coppie, gli obiettivi personali dei giocatori e il bersaglio dei confronti. PWA: duoBump, duoMap, duoDecay, duoList, GOALS, goalFor, capOvr, goalsAssign, goalOk, goalsEnd,
## progAfterMatch, progSeasonStart, cmpTarget (30-carriera/12-progressione-club.js). Lo staff e gli allenamenti sono in Staff e AllenamentiCarriera; i riquadri HTML sono interfaccia.

const GOAL_IDS: Array[String] = ["play", "g", "a", "b", "grow"]


# ---- intesa ----

## PWA: duoKey(a,b) (10-sim/11c-intesa.js). La chiave di una coppia: i due nomi in ordine alfabetico.
static func duo_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## PWA: duoBump(). Dopo ogni partita: le coppie handler-cutter in campo guadagnano intesa.
static func duo_bump(sv: StatoCarriera) -> void:
	if not (sv.d.get("duo") is Dictionary):
		sv.d["duo"] = {}
	var duo: Dictionary = sv.d["duo"]
	for k in ["lineO", "lineD"]:
		var in_campo: Array = []
		for id in RosaLinee.match_line(sv, k):
			var p: Dictionary = sv.squad[id]
			if int(p.get("inj", 0)) == 0:
				in_campo.append(p)
		var H: Array = in_campo.filter(func(p: Dictionary) -> bool: return Overall.pos_of(p) == "H")
		var C: Array = in_campo.filter(func(p: Dictionary) -> bool: return Overall.pos_of(p) != "H")
		for h in H:
			for c in C:
				var key: String = duo_key(h["full"], c["full"])
				duo[key] = mini(int(Intesa.DUO_FULL) * 2, int(duo.get(key, 0)) + 1)


## PWA: duoMap(). {coppia: intesa 0-1} per chi ha giocato almeno 2 partite insieme.
static func duo_map(sv: StatoCarriera) -> Dictionary:
	var m: Dictionary = {}
	var duo: Variant = sv.d.get("duo")
	if duo is Dictionary:
		for k in duo:
			var n: int = int(duo[k])
			if n >= 2:
				m[k] = clampf(float(n) / Intesa.DUO_FULL, 0.0, 1.0)
	return m


## PWA: duoDecay(). D'estate l'intesa si raffredda; chi non c'e' piu' sparisce.
static func duo_decay(sv: StatoCarriera) -> void:
	var duo: Variant = sv.d.get("duo")
	if not (duo is Dictionary):
		return
	var names: Array = sv.squad.map(func(p: Dictionary) -> String: return p["full"])
	for k in duo.keys():
		var ab: PackedStringArray = str(k).split("|")
		var n: int = int(floorf(float(int(duo[k])) * 0.7))
		if n <= 0 or not names.has(ab[0]) or not names.has(ab[1]):
			duo.erase(k)
		else:
			duo[k] = n


## PWA: duoList(p). I compagni con cui ha piu' intesa: [{q: indice del compagno, n}] (al massimo 2).
static func duo_list(sv: StatoCarriera, p: Dictionary) -> Array:
	var out: Array = []
	var duo: Variant = sv.d.get("duo")
	if duo is Dictionary:
		for k in duo:
			var ab: PackedStringArray = str(k).split("|")
			var o: String = ab[1] if ab[0] == p["full"] else (ab[0] if ab[1] == p["full"] else "")
			var n: int = int(duo[k])
			if o != "" and n >= 3:
				var q: int = RosaLinee.by_full(sv, o)
				if q >= 0:
					out.append({"q": q, "n": n})
	return Js.ordina_stabile(out, func(x: Dictionary, y: Dictionary) -> float: return float(y["n"] - x["n"])).slice(0, 2)


# ---- obiettivi personali ----

## PWA: GOALS[id].txt(g). Il testo dell'obiettivo.
static func goal_txt(g: Dictionary) -> String:
	match g["id"]:
		"play":
			return "giocare almeno %d partite" % g["tgt"]
		"g":
			return "segnare almeno %d mete" % g["tgt"]
		"a":
			return "servire almeno %d assist" % g["tgt"]
		"b":
			return "fare almeno %d difese" % g["tgt"]
	return "arrivare a Overall %d" % g["tgt"]


## PWA: GOALS[id].cur(p). A che punto e' l'obiettivo.
static func goal_cur(p: Dictionary, id: String) -> float:
	var c: Variant = p.get("car")
	match id:
		"play":
			return float(c["ss"]["mp"]) if c is Dictionary else 0.0
		"g":
			return float(c["ss"]["g"]) if c is Dictionary else 0.0
		"a":
			return float(c["ss"]["a"]) if c is Dictionary else 0.0
		"b":
			return float(c["ss"]["b"]) if c is Dictionary else 0.0
	return Overall.ovr_x(p)


## PWA: capOvr(p). Overall massimo raggiungibile (a statistiche tutte al massimo).
static func cap_ovr(p: Dictionary) -> float:
	var c: Dictionary = {}
	for k in Overall.KEYS:
		c[k] = maxf(p["s"][k], Progressione.cap_x(p, k))
	return Overall.rate(c, Overall.pos_of(p))


## PWA: goalFor(p). L'obiettivo adatto al giocatore.
static func goal_for(sv: StatoCarriera, p: Dictionary) -> Dictionary:
	var sched: Variant = sv.d.get("sched")
	var R: int = sched.size() if sched is Array else 15
	var c: Variant = p.get("car")
	var ls: Variant = c.get("ls") if c is Dictionary else null
	var pos: String = Overall.pos_of(p)
	var top9: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, 9)
	var top: bool = false
	for q in top9:
		if is_same(q, p):
			top = true
	if p["age"] <= 24 and Overall.ovr_x(p) < cap_ovr(p) - 3.0:
		var salto: int = 3   # solo app: sopra 75 la crescita rallenta (lvl_f), quindi l'obiettivo e' piu' piccolo: +2 fino a 85, +1 oltre
		if not RegolePwa.solo_pwa:
			salto = 3 if Overall.ovr_x(p) < 75.0 else (2 if Overall.ovr_x(p) < 85.0 else 1)
		return {"id": "grow", "tgt": int(Js.arrotonda(Overall.ovr_x(p))) + salto}
	if not top:
		return {"id": "play", "tgt": int(ceilf(R * 0.6))}
	if pos == "H":
		return {"id": "a", "tgt": maxi(4, int(ceilf((float(ls["a"]) if ls is Dictionary else 3.0) * 1.15)) + 1)}
	if pos == "D":
		return {"id": "b", "tgt": maxi(4, int(ceilf((float(ls["b"]) if ls is Dictionary else 3.0) * 1.15)) + 1)}
	return {"id": "g", "tgt": maxi(3, int(ceilf((float(ls["g"]) if ls is Dictionary else 2.0) * 1.15)) + 1)}


## PWA: goalsAssign(). A inizio stagione: obiettivi ai due migliori e a un giovane.
static func goals_assign(sv: StatoCarriera) -> void:
	if not (sv.d.get("sched") is Array):
		return
	sv.d["goalsS"] = sv.season
	for p in sv.squad:
		p.erase("goal")
	var pick: Array = Js.ordina_stabile(sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0 and int(p.get("ret", 0)) != 1), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var chosen: Array = pick.slice(0, 2)
	var young: Variant = null
	for p in pick:
		if p["age"] <= 22 and not _in(chosen, p):
			young = p
			break
	if young != null:
		chosen.append(young)
	var lines: Array = []
	for p in chosen:
		var g: Dictionary = goal_for(sv, p)
		g["s"] = sv.season
		g["rw"] = int(Js.arrotonda(6.0 * float(Economia.SR_K[sv.sr])))
		p["goal"] = g
		lines.append("%s vuole %s" % [Notizie.pname(p), goal_txt(g)])
	if not lines.is_empty():
		Notizie.alert_add(sv, "goal", "Obiettivi personali di questa stagione: %s. Se li raggiungono sono più motivati; se restano delusi più volte, chiederanno di andare via." % "; ".join(lines))


static func _in(lista: Array, p: Dictionary) -> bool:
	for q in lista:
		if is_same(q, p):
			return true
	return false


## PWA: goalOk(p).
static func goal_ok(p: Dictionary) -> bool:
	var g: Variant = p.get("goal")
	return g is Dictionary and goal_cur(p, g["id"]) >= float(g["tgt"])


## PWA: goalsEnd(). Fine stagione: premio o delusione.
static func goals_end(sv: StatoCarriera) -> void:
	for p in sv.squad:
		var g: Variant = p.get("goal")
		if not (g is Dictionary) or g.get("done"):
			continue
		g["done"] = 1
		if goal_ok(p):
			p["sad"] = 0
			p["dev"] = minf(1.5, (float(p["dev"]) if p.get("dev") else 1.0) + 0.04)
			sv.cash += int(g["rw"])
			sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
			Notizie.alert_add(sv, "up", "%s ha raggiunto il suo obiettivo (%s): più motivat%s e +%d crediti di premio. La sua crescita ne beneficerà." % [Notizie.pname(p), goal_txt(g), Notizie.oa(p), g["rw"]], {"full": p["full"], "seen": true})
		else:
			p["sad"] = int(p.get("sad", 0)) + 1
			if p["sad"] >= 2 and not p.get("prom") and p.get("mood") != 2 and sv.squad.size() > RosaLinee.SQ_MIN + 1:
				p["mood"] = 2
				Notizie.alert_add(sv, "mood", "%s non ha raggiunto l’obiettivo per la seconda stagione di fila e chiede di essere cedut%s." % [Notizie.pname(p), Notizie.oa(p)], {"full": p["full"], "act": "unhappy"})
			else:
				Notizie.alert_add(sv, "mood", "%s ha mancato il suo obiettivo (%s) ed è delus%s%s." % [Notizie.pname(p), goal_txt(g), Notizie.oa(p), ": una terza delusione e se ne va" if p["sad"] >= 2 else ""], {"full": p["full"], "seen": true})


## PWA: progAfterMatch(). Dopo ogni partita: intesa.
static func prog_after_match(sv: StatoCarriera) -> void:
	duo_bump(sv)


## PWA: progSeasonStart(). A inizio stagione: l'intesa si raffredda, nuovi obiettivi personali.
static func prog_season_start(sv: StatoCarriera) -> void:
	duo_decay(sv)
	goals_assign(sv)


## PWA: cmpTarget(o). Il titolare piu' debole del ruolo (quello che il nuovo giocatore sostituirebbe), o il migliore se e' una riserva. Ritorna il giocatore o null.
static func cmp_target(sv: StatoCarriera, o: Dictionary) -> Variant:
	var pos: String = Overall.pos_of(o)
	var same: Array = Js.ordina_stabile(sv.squad.filter(func(p: Dictionary) -> bool: return Overall.pos_of(p) == pos), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var slot: int = 3 if pos == "H" else 4
	if same.is_empty():
		return null
	return same[mini(slot, same.size()) - 1]
