class_name MercatoIA
extends RefCounted
## Il mercato d'estate tra le squadre del computer: acquisti, scambi Handler/Cutter, svincolati, e le rivali che ti inseguono quando domini. PWA: AIM, aimTop, aimReb, aimTopTier, aimChase, aimPow, aimWage,
## aimRoleOk, aimWeak, aiMarket, aiMarketNews (30-carriera/31-mercato-ia.js). La tua squadra non e' mai coinvolta.
## Il giocatore straniero che le inseguitrici cercano all'estero (mkAbroad) arriva con i dati degli altri campionati (tappa M9): finche' non c'e', `ctx.estero` (Callable(t, rng, visti) -> {o, club} o null)
## e' vuoto e quel ramo non trova nessuno.

const AIM: Dictionary = {
	"act": 0.28, "actTop": 0.2, "actReb": 0.08, "max": 2, "again": 0.3, "cap": 4,
	"gain": 0.3, "loss": 0.15, "vetLoss": 1.2, "vetAge": 30, "tradeG": 0.2, "dPow": 12.0,
	"bud": 0.22, "budLv": 0.3, "budTop": 1.25, "wUp": 0.1, "wUpLv": 0.08,
	"fa": 2, "faLv": 9, "minRo": 12, "minRole": 4, "maxRo": 20, "show": 4,
	"chGap": 3.0, "chN": 3, "chBud": 0.35, "chBudMax": 3.0, "chWage": 0.25, "chFa": 0.5, "chMax": 6.0, "chMoves": 3,
}


## Solo app (docs/DIFFERENZE-NOTE.md): un club sceso di almeno RINFORZO_SOTTO punti sotto il suo blasone va sul mercato per rinforzarsi: si muove piu' spesso,
## ha un budget piu' alto e passa prima degli altri. Cosi' le squadre storiche non restano deboli per anni quando smette una generazione di veterani.
const RINFORZO_SOTTO: float = 2.5
const RINFORZO_ATTIVO: float = 0.45   # probabilita' in piu' di muoversi sul mercato
const RINFORZO_BUDGET: float = 1.5    # budget moltiplicato


static func _has(lista: Array, o: Dictionary) -> bool:
	for x in lista:
		if is_same(x, o):
			return true
	return false


## PWA: aimTop(n). Punta al vertice: in un ciclo buono o tra i club piu' importanti.
static func aim_top(sv: StatoCarriera, n: String) -> bool:
	var cyc: Variant = sv.d.get("cyc")
	return (float(cyc.get(n, 0.0)) if (cyc is Dictionary and cyc.get(n) != null) else 0.0) >= 1.0 or CampionatoIA.club_lvl(n) >= 0.8


## PWA: aimReb(n). In ricostruzione: vende volentieri i veterani.
static func aim_reb(sv: StatoCarriera, n: String) -> bool:
	var cyc: Variant = sv.d.get("cyc")
	return (float(cyc.get(n, 0.0)) if (cyc is Dictionary and cyc.get(n) != null) else 0.0) <= -1.5


## PWA: aimPow(ro,add,rem). Potenza della rosa con un giocatore in piu' (add) e/o in meno (rem).
static func aim_pow(ro: Array, add: Variant, rem: Variant) -> float:
	var v: Array = []
	for o in ro:
		if rem == null or not is_same(o, rem):
			v.append(Potenza.mean9(o))
	if add != null:
		v.append(Potenza.mean9(add))
	return Potenza.power_of_vals(v)


## PWA: aimWage(ro,add,rem). Monte stipendi della rosa (il quarto oltre il ventesimo vale solo per la tua rosa).
static func aim_wage(ro: Array, add: Variant, rem: Variant) -> float:
	var v: Array = []
	for o in ro:
		if rem == null or not is_same(o, rem):
			v.append(Economia.wage_of(o))
	if add != null:
		v.append(Economia.wage_of(add))
	return _somma_stipendi(Js.ordina_stabile(v, func(a: float, b: float) -> float: return b - a))


## Gli stipendi gia' in ordine decrescente: i primi WAGE_FULL per intero, gli altri a meta' (il quarto oltre il ventesimo vale solo per la tua rosa).
static func _somma_stipendi(ordinati: Array) -> float:
	var s: float = 0.0
	for i in ordinati.size():
		s += ordinati[i] if i < Economia.WAGE_FULL else ordinati[i] * 0.5
	return s


## Solo velocita', nessun effetto sui risultati: per ogni rosa i valori che `best` rilegge migliaia di volte nello stesso mercato (forza e stipendio di ogni giocatore,
## le due liste in ordine decrescente, quanti Handler, il 14º), calcolati una volta e rifatti solo per le due rose toccate da un'operazione. `p` e' il prezzo, calcolato
## alla prima richiesta (-1 = non ancora). Prima li ricalcolava da zero a ogni confronto e il cambio di stagione bloccava l'app per secondi (revisione dicembre 2026).
const SENZA: float = -1.0   # nessun giocatore da aggiungere o togliere


static func _scheda(ro: Array) -> Dictionary:
	var m: Array = []
	var w: Array = []
	var p: Array = []
	var h: int = 0
	for o in ro:
		m.append(Potenza.mean9(o))
		w.append(Economia.wage_of(o))
		p.append(-1)
		if o["r"] == "H":
			h += 1
	var s: Array = _decrescente(m)
	var ws: Array = _decrescente(w)
	return {"ro": ro, "m": m, "w": w, "p": p, "h": h, "s": s, "ws": ws, "weak": (s[13] if s.size() >= 14 else (s[s.size() - 1] if not s.is_empty() else 0.0))}


## I numeri in ordine decrescente (ordinamento di Js: lo stesso su ogni piattaforma).
static func _decrescente(valori: Array) -> Array:
	return Js.ordina_stabile(valori.duplicate(), func(a: float, b: float) -> float: return b - a)


## La lista in ordine decrescente senza il giocatore `rem` (SENZA = nessuno) e con `add` al posto giusto.
static func _con(ordinati: Array, rem: float, add: float) -> Array:
	var a: Array = ordinati.duplicate()
	if rem != SENZA:
		a.remove_at(a.find(rem))
	if add != SENZA:
		var i: int = 0
		while i < a.size() and a[i] >= add:
			i += 1
		a.insert(i, add)
	return a


## aimPow su una scheda: `add` e' la forza di chi arriva, `rem` l'indice di chi parte (-1 = nessuno).
static func _pow(sc: Dictionary, add: float, rem: int) -> float:
	return Potenza.power_of_sorted(_con(sc["s"], sc["m"][rem] if rem >= 0 else SENZA, add))


## aimWage su una scheda (stessi argomenti di _pow, ma con lo stipendio di chi arriva).
static func _stip(sc: Dictionary, add: float, rem: int) -> float:
	return _somma_stipendi(_con(sc["ws"], sc["w"][rem] if rem >= 0 else SENZA, add))


## aimRoleOk su una scheda: `add_r` e' il ruolo di chi arriva ("" = nessuno), `rem` l'indice di chi parte (-1 = nessuno).
static func _ruoli_ok(sc: Dictionary, add_r: String, rem: int) -> bool:
	var n: int = sc["ro"].size()
	var h: int = sc["h"]
	if rem >= 0:
		n -= 1
		if sc["ro"][rem]["r"] == "H":
			h -= 1
	if add_r != "":
		n += 1
		if add_r == "H":
			h += 1
	return n >= AIM["minRo"] and h >= AIM["minRole"] and n - h >= AIM["minRole"]


static func _prezzo(sc: Dictionary, i: int) -> int:
	if sc["p"][i] < 0:
		sc["p"][i] = Economia.price_of(sc["ro"][i])
	return sc["p"][i]


## PWA: aimRoleOk(ro,add,rem). La rosa resta valida: abbastanza giocatori, almeno 4 Handler e 4 Cutter.
static func aim_role_ok(ro: Array, add: Variant, rem: Variant) -> bool:
	var n: int = 0
	var h: int = 0
	for o in ro:
		if rem == null or not is_same(o, rem):
			n += 1
			if o["r"] == "H":
				h += 1
	if add != null:
		n += 1
		if add["r"] == "H":
			h += 1
	return n >= AIM["minRo"] and h >= AIM["minRole"] and n - h >= AIM["minRole"]


## PWA: aimWeak(ro). Il 14º della rosa: chi non lo supera cambia la potenza di meno di un decimo.
static func aim_weak(ro: Array) -> float:
	var v: Array = ro.map(func(o: Dictionary) -> float: return Potenza.mean9(o))
	v = Js.ordina_stabile(v, func(a: float, b: float) -> float: return b - a)
	if v.size() < 14:
		return v[v.size() - 1] if not v.is_empty() else 0.0
	return v[13]


## PWA: aimTopTier(). I club della serie piu' alta del tuo campionato: in Italia la Serie A, negli USA tutta la lega (nelle leghe europee il primo livello: tappa M9).
static func aim_top_tier(sv: StatoCarriera) -> Array:
	if Mondo.is_us(sv):
		return ClubUsa.clubs(str(sv.d["lk"]))
	if Mondo.is_ln(sv):
		var T: Variant = sv.d["ln"].get("T") if sv.d.get("ln") is Dictionary else null
		var top: Variant = T.get(FormatiLeghe.def(str(sv.d["lk"]))["tiers"][0]["id"]) if T is Dictionary else null
		var out: Array = []
		if top is Array:
			for c in top:
				if Js.vero(c.get("pools")):
					for p in c["pools"]:
						out.append_array(p)
				else:
					out.append_array(c.get("clubs", []))
		return out
	var mem: Variant = sv.d.get("mem")
	if mem is Dictionary and mem.get("A") != null:
		return mem["A"]
	return []   # senza `mem` la PWA ripiega sull'elenco statico della Serie A: nelle carriere in gioco `mem` c'e' sempre


## PWA: aimChase(names,pw). Chi ti insegue quest'estate: le piu' forti della serie piu' alta, se le stacchi di oltre chGap. Ritorna {set, lead}.
static func aim_chase(sv: StatoCarriera, names: Array, pw: Dictionary) -> Dictionary:
	if sv.team == "" or sv.squad.is_empty():
		return {"set": [], "lead": 0.0}
	var tt: Array = aim_top_tier(sv)
	var c: Array = names.filter(func(n: String) -> bool: return tt.has(n))
	c = Js.ordina_stabile(c, func(a: String, b: String) -> float: return pw[b] - pw[a])
	var lead: float = Forza.squad_power(sv) - pw[c[0]] if not c.is_empty() else 0.0
	return {"set": c.slice(0, int(AIM["chN"])) if lead > AIM["chGap"] else [], "lead": lead}


## PWA: aiMarket(). Le operazioni dell'estate; ritorna l'elenco di quelle fatte: {k: buy|swap|fa|est, o, x?, a?, b, fee, fc?, g, ov}.
static func ai_market(sv: StatoCarriera, ctx: ContestoCarriera) -> Array:
	var R: Callable = func() -> float: return ctx.rng.prossimo()
	var rost: Dictionary = sv.d.get("rost", {})
	var names: Array = rost.keys().filter(func(n: String) -> bool: return n != sv.team and rost[n] is Array and rost[n].size() >= AIM["minRo"])
	if names.size() < 3:
		return []
	var st: Dictionary = {}
	var pw: Dictionary = {}
	var sch: Dictionary = {}
	for n in names:
		sch[n] = _scheda(rost[n])
		pw[n] = _pow(sch[n], SENZA, -1)
	var ch: Dictionary = aim_chase(sv, names, pw)
	var ch_k: float = minf(AIM["chBudMax"], 1.0 + AIM["chBud"] * maxf(0.0, ch["lead"] - AIM["chGap"]))
	for n in names:
		var w: float = _stip(sch[n], SENZA, -1)
		var lv: float = CampionatoIA.club_lvl(n)
		var c: bool = ch["set"].has(n)
		var rinf: bool = not RegolePwa.solo_pwa and CampionatoIA.sotto_blasone(sv, n) >= RINFORZO_SOTTO
		st[n] = {"bud": int(Js.arrotonda(w * (AIM["bud"] + AIM["budLv"] * lv) * (AIM["budTop"] if aim_top(sv, n) else 1.0) * (ch_k if c else 1.0) * (RINFORZO_BUDGET if rinf else 1.0))), "wcap": w * (1.0 + AIM["wUp"] + AIM["wUpLv"] * lv + (AIM["chWage"] if c else 0.0)), "mv": 0, "ch": c, "rinf": rinf}
	var moved: Array = []
	var cap: int = int(ceilf(float(names.size()) / float(AIM["cap"])))
	var done: Array = []
	var fa: Array = sv.d.get("fa", [])
	sv.d["fa"] = fa
	var est_seen: Array = []
	var act: Array = names.filter(func(n: String) -> bool: return st[n]["ch"] or R.call() < AIM["act"] + (AIM["actTop"] if aim_top(sv, n) else 0.0) + (AIM["actReb"] if aim_reb(sv, n) else 0.0) + (RINFORZO_ATTIVO if st[n]["rinf"] else 0.0))
	var i: int = act.size() - 1
	while i > 0:
		var j: int = int(floorf(R.call() * (i + 1)))
		var t: String = act[i]
		act[i] = act[j]
		act[j] = t
		i -= 1
	var libero: Callable = func(o: Dictionary) -> bool: return int(o.get("ret", 0)) != 1 and int(o.get("inj", 0)) == 0 and not _has(moved, o)
	var best: Callable = func(b: String) -> Variant:
		var rb: Array = rost[b]
		var scb: Dictionary = sch[b]
		var p0: float = pw[b]
		var sb: Dictionary = st[b]
		var pick: Array = [null]   # una lista, perche' le funzioni anonime copiano le variabili semplici invece di condividerle
		var take: Callable = func(m: Dictionary, g: float) -> void:
			if g > (pick[0]["g"] if pick[0] != null else -1.0):
				m["g"] = g
				pick[0] = m
		# PWA: aimWeak(rb,'H',M): il ruolo non conta, e' il 14º di tutta la rosa
		var wk: Dictionary = {"H": scb["weak"], "C": scb["weak"]}
		for a in names:
			if a == b or st[a]["mv"] >= AIM["max"] or (not sb["ch"] and absf(pw[a] - p0) > AIM["dPow"]) or st[a]["ch"]:
				continue
			var ra: Array = rost[a]
			var sca: Dictionary = sch[a]
			var pa: float = pw[a]
			var reb: bool = aim_reb(sv, a) or CampionatoIA.club_pol(a)[0] == "giovani"
			var wa: Dictionary = {"H": sca["weak"], "C": sca["weak"]}
			for io in ra.size():
				var o: Dictionary = ra[io]
				var mo: float = sca["m"][io]
				if not libero.call(o) or mo <= wk.get(o["r"], 0.0):
					continue
				var fee: int = _prezzo(sca, io)
				if fee > sb["bud"]:
					continue
				var g: float = _pow(scb, mo, -1) - p0
				if g < AIM["gain"] or _stip(scb, sca["w"][io], -1) > sb["wcap"] or not _ruoli_ok(sca, "", io) or not _ruoli_ok(scb, o["r"], -1):
					continue
				var loss: float = pa - _pow(sca, SENZA, io)
				if loss > AIM["loss"] and not (reb and o["age"] >= AIM["vetAge"] and loss <= AIM["vetLoss"]):
					continue
				take.call({"k": "buy", "o": o, "a": a, "b": b, "fee": fee}, g)
			for ix in rb.size():
				var x: Dictionary = rb[ix]
				if not libero.call(x) or scb["m"][ix] <= wa.get(x["r"], 0.0):
					continue
				for iy in ra.size():
					var y: Dictionary = ra[iy]
					if not libero.call(y) or y["r"] == x["r"] or sca["m"][iy] <= wk.get(y["r"], 0.0):
						continue
					if not _ruoli_ok(scb, y["r"], ix) or not _ruoli_ok(sca, x["r"], iy):
						continue
					var g2: float = _pow(scb, sca["m"][iy], ix) - p0
					if g2 < AIM["tradeG"]:
						continue
					var ga: float = _pow(sca, scb["m"][ix], iy) - pa
					if ga < AIM["tradeG"]:
						continue
					var d: int = _prezzo(sca, iy) - _prezzo(scb, ix)
					if d > sb["bud"] or -d > st[a]["bud"]:
						continue
					if _stip(scb, sca["w"][iy], ix) > sb["wcap"] or _stip(sca, scb["w"][ix], iy) > st[a]["wcap"]:
						continue
					take.call({"k": "swap", "o": y, "x": x, "a": a, "b": b, "fee": d}, minf(g2, ga))
		if not sb["ch"]:
			for o in fa:
				var mf: float = Potenza.mean9(o)
				if not libero.call(o) or mf <= wk.get(o["r"], 0.0) or mf > p0 - AIM["faLv"] + 5.0:
					continue
				var g3: float = _pow(scb, mf, -1) - p0
				if g3 >= AIM["gain"] and _stip(scb, Economia.wage_of(o), -1) <= sb["wcap"] and _ruoli_ok(scb, o["r"], -1):
					take.call({"k": "fa", "o": o, "b": b, "fee": 0}, g3)
		else:
			for k in int(AIM["fa"]):
				var l0: float = minf(CampionatoIA.TAL_AI, p0 + minf(AIM["chMax"], AIM["chFa"] * ch["lead"]) - 1.0 + R.call() * 3.0)
				var x2: Variant = ctx.estero.call(sv, l0, ctx.rng, est_seen) if ctx.estero.is_valid() else null
				if x2 == null:
					continue
				est_seen.append(x2["o"]["full"])
				var o3: Dictionary = x2["o"]
				var g4: float = _pow(scb, Potenza.mean9(o3), -1) - p0
				var fee3: int = int(Js.arrotonda(Economia.price_of(o3) * 0.5))
				if g4 >= AIM["gain"] and fee3 <= sb["bud"] and _stip(scb, Economia.wage_of(o3), -1) <= sb["wcap"] and _ruoli_ok(scb, o3["r"], -1):
					take.call({"k": "est", "o": o3, "b": b, "fee": fee3, "fc": x2["club"]}, g4)
		return pick[0]
	var trim: Callable = func(n: String, n0: int) -> void:
		var ro: Array = rost[n]
		while ro.size() > maxi(int(AIM["maxRo"]), n0):
			var ord: Array = Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return Potenza.mean9(a) - Potenza.mean9(b))
			var w: Variant = null
			for o in ord:
				if aim_role_ok(ro, null, o):
					w = o
					break
			if w == null:
				break
			ro.remove_at(CampionatoIA._indice(ro, w))
			CampionatoIA.fa_add(sv, w, n)
	act = Js.ordina_stabile(act, func(a: String, b: String) -> float: return float(int(st[b]["ch"]) - int(st[a]["ch"])))
	if not RegolePwa.solo_pwa:   # solo app: dopo le inseguitrici, prima chi si rinforza
		act = Js.ordina_stabile(act, func(a: String, b: String) -> float: return float(int(st[b]["ch"]) * 2 + int(st[b]["rinf"]) - int(st[a]["ch"]) * 2 - int(st[a]["rinf"])))
	var n_n: int = 0
	var lim: Callable = func(b: String) -> int: return int(AIM["chMoves"]) if st[b]["ch"] else int(AIM["max"])
	for b in act:
		if not st[b]["ch"] and n_n >= cap:
			break
		var t: int = 0
		while t < lim.call(b) and st[b]["mv"] < lim.call(b) and (st[b]["ch"] or n_n < cap):
			if t > 0 and not st[b]["ch"] and R.call() >= AIM["again"]:
				break
			var m: Variant = best.call(b)
			if m == null:
				break
			var rb2: Array = rost[b]
			var n0: int = rb2.size()
			if not st[b]["ch"]:
				n_n += 1
			if m["k"] == "fa" or m["k"] == "est":
				rb2.append(m["o"])
				if m["k"] == "fa":
					var k2: int = CampionatoIA._indice(fa, m["o"])
					if k2 >= 0:
						fa.remove_at(k2)
				else:
					CampionatoIA.abroad_add(sv, m["o"])
			else:
				var ra2: Array = rost[m["a"]]
				ra2.remove_at(CampionatoIA._indice(ra2, m["o"]))
				rb2.append(m["o"])
				if m["k"] == "swap":
					rb2.remove_at(CampionatoIA._indice(rb2, m["x"]))
					ra2.append(m["x"])
				st[m["a"]]["bud"] += m["fee"]
				st[m["a"]]["mv"] += 1
				sch[m["a"]] = _scheda(ra2)
				pw[m["a"]] = _pow(sch[m["a"]], SENZA, -1)
			st[b]["bud"] -= m["fee"]
			st[b]["mv"] += 1
			trim.call(b, n0)
			sch[b] = _scheda(rb2)
			pw[b] = _pow(sch[b], SENZA, -1)
			moved.append(m["o"])
			if m.get("x") != null:
				moved.append(m["x"])
			m["ov"] = maxi(Overall.ovr(m["o"]), Overall.ovr(m["x"]) if m.get("x") != null else 0)
			done.append(m)
			t += 1
	if not ch["set"].is_empty() and done.any(func(m: Dictionary) -> bool: return st[m["b"]]["ch"]):
		Notizie.news(sv, "Le rivali vi inseguono: %s investono sul mercato per accorciare il distacco." % ", ".join(ch["set"]))
	return done


## PWA: aiMarketNews(done). La notizia della Posta: le operazioni con l'Overall piu' alto, con un segno per la tua serie e la tua rivale.
static func ai_market_news(sv: StatoCarriera, done: Array) -> void:
	if done.is_empty():
		return
	var mine: Array = sv.d.get("mem", {}).get(sv.sr, [])
	var riv: Variant = sv.d.get("riv")
	var tag: Callable = func(cs: Array) -> String:
		return " (la tua rivale)" if cs.has(riv) else (" (tua serie)" if cs.any(func(c: String) -> bool: return mine.has(c)) else "")
	var who: Callable = func(o: Dictionary) -> String: return "%s (%s, %d)" % [Notizie.pname(o), Overall.POS_NAME[Overall.pos_of(o)], Overall.ovr(o)]
	var line: Callable = func(m: Dictionary) -> String:
		var o: Dictionary = m["o"]
		if m["k"] == "buy":
			return "Acquisto · %s (%s, %d, %d anni) da %s a %s per %d crediti%s" % [Notizie.pname(o), Overall.POS_NAME[Overall.pos_of(o)], Overall.ovr(o), o["age"], m["a"], m["b"], m["fee"], tag.call([m["a"], m["b"]])]
		if m["k"] == "swap":
			return "Scambio · %s va a %s, %s a %s%s" % [who.call(m["x"]), m["a"], who.call(o), m["b"], tag.call([m["a"], m["b"]])]
		if m["k"] == "est":
			return "Dall’estero · %s (%s, %d, %d anni)%s firma con %s per %d crediti%s" % [Notizie.pname(o), Overall.POS_NAME[Overall.pos_of(o)], Overall.ovr(o), o["age"], (" da " + m["fc"]) if m.get("fc") else "", m["b"], m["fee"], tag.call([m["b"]])]
		return "Svincolato · %s (%s, %d, %d anni) firma con %s%s" % [Notizie.pname(o), Overall.POS_NAME[Overall.pos_of(o)], Overall.ovr(o), o["age"], m["b"], tag.call([m["b"]])]
	var top: Array = Js.ordina_stabile(done, func(a: Dictionary, b: Dictionary) -> float: return float(b["ov"] - a["ov"])).slice(0, int(AIM["show"]))
	var n: int = done.size()
	var parti: Array = []
	for kk in [["buy", "acquisto", "acquisti"], ["swap", "scambio", "scambi"], ["fa", "svincolato", "svincolati"], ["est", "dall’estero", "dall’estero"]]:
		var c: int = done.filter(func(m: Dictionary) -> bool: return m["k"] == kk[0]).size()
		if c != 0:
			parti.append("%d %s" % [c, kk[1] if c == 1 else kk[2]])
	Notizie.alert_add(sv, "mkt", "Mercato d’estate: un’operazione tra le altre squadre." if n == 1 else "Mercato d’estate: %d operazioni tra le altre squadre (%s). I colpi più grandi:" % [n, ", ".join(parti)], {"data": {"mv": top.map(func(m: Dictionary) -> String: return line.call(m))}})
