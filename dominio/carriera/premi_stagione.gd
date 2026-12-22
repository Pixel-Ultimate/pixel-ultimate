class_name PremiStagione
extends RefCounted
## I premi di fine stagione: le statistiche di tutto il campionato, i premi individuali, la squadra ideale, i record, la bacheca e la storia delle stagioni. PWA: AW_LIST, seriesStats, seasonAwards
## (30-carriera/07-obiettivi-statistiche-premi.js). Il riconoscimento del menu iniziale (ricGive) e' un gancio del contesto (`ctx.riconoscimento`, Callable(sr)): arriva con l'interfaccia.

const AW_LIST: Array[String] = ["MVP del campionato", "Attaccante dell’anno", "Difensore dell’anno", "Capocannoniere", "Re degli assist", "Rivelazione dell’anno", "Allenatore dell’anno"]


## PWA: seriesStats(sr). Le statistiche di tutti i giocatori del campionato: quelle vere se la stagione le ha raccolte, altrimenti ricostruite dai risultati.
static func series_stats(sv: StatoCarriera, sr: String) -> Array:
	if Statistiche.ls_live(sv) and sr == sv.sr:
		return Statistiche.ls_all(sv, sr)
	var out: Array = []
	var rost: Dictionary = sv.d.get("rost", {})
	var tab: Dictionary = sv.d["tab"]
	for n in sv.d["mem"][sr]:
		var t: Dictionary = tab.get(n, {"pf": 0, "w": 0, "l": 0})
		var mp: int = int(t.get("w", 0)) + int(t.get("l", 0))
		if n == sv.team:
			for p in sv.squad:
				var c: Variant = p.get("car")
				if c is Dictionary and c["ss"]["mp"] > 0:
					out.append({"name": p.get("label") if p.get("label") else p.get("name"), "team": n, "age": p["age"], "pos": Overall.pos_of(p), "g": c["ss"]["g"], "a": c["ss"]["a"], "b": c["ss"]["b"], "mine": true, "full": p["full"]})
			continue
		var ro: Array = Js.ordina_stabile(rost.get(n, []), func(x: Dictionary, y: Dictionary) -> float: return Overall.ovr_x(y) - Overall.ovr_x(x)).slice(0, 11)
		if ro.is_empty():
			continue
		var R: Rng = Rng.new(Js.hash_str("%s|st|%d|%s" % [Js.stringa(sv.d.get("seed")), sv.season, n]))
		var st: Array = ro.map(func(_o: Dictionary) -> Dictionary: return {"g": 0, "a": 0, "b": 0})
		var pick: Callable = func(w: Callable, skip: int) -> int:
			var tot: float = 0.0
			var ws: Array = []
			for i in ro.size():
				var v: float = 0.0 if i == skip else maxf(0.1, w.call(ro[i])) * (1.0 if i < 7 else 0.45)
				tot += v
				ws.append(v)
			var r: float = R.prossimo() * tot
			for i in ro.size():
				r -= ws[i]
				if r <= 0.0:
					return i
			return 0
		for i in int(t.get("pf", 0)):
			var sc: int = pick.call(func(o: Dictionary) -> float: return (0.5 if str(o.get("r")) == "H" else 1.5) * (Overall.rate(o["s"], "C") - 30.0), -1)
			st[sc]["g"] += 1
			st[pick.call(func(o: Dictionary) -> float: return (1.6 if str(o.get("r")) == "H" else 0.6) * (Overall.rate(o["s"], "H") - 30.0), sc)]["a"] += 1
		for i in int(Js.arrotonda(float(mp * Statistiche.BLK_MATCH * Forza.car_len(sv)) / float(Campo.MATCH_TARGET))):
			st[pick.call(func(o: Dictionary) -> float: return Overall.rate(o["s"], "D") - 35.0, -1)]["b"] += 1
		for i in ro.size():
			var o: Dictionary = ro[i]
			out.append({"name": o.get("label") if o.get("label") else o.get("n"), "team": n, "age": o["age"], "pos": Overall.pos_of(o), "g": st[i]["g"], "a": st[i]["a"], "b": st[i]["b"], "mine": false})
	return out


## Solo app: «1 meta» e «1 difesa» al singolare (nella PWA «1 mete, 1 difese»).
static func _quanti(n: int, uno: String, molti: String) -> String:
	return "%d %s" % [n, uno if n == 1 and not RegolePwa.solo_pwa else molti]


## Mete, assist e difese di un giocatore in una riga.
static func numeri(x: Dictionary) -> String:
	return "%s, %d assist, %s" % [_quanti(x["g"], "meta", "mete"), x["a"], _quanti(x["b"], "difesa", "difese")]


## PWA: seasonAwards(rank,order). A fine stagione: premi del campionato, squadra ideale, MVP della tua squadra, record, bacheca, storia.
static func season_awards(sv: StatoCarriera, ctx: ContestoCarriera, rank: int, order: Variant) -> void:
	var mvp: Variant = null
	var bs: int = 0
	for p in sv.squad:
		var v: int = Statistiche.season_score(p.get("car"))
		if v > bs:
			bs = v
			mvp = p
	if not (sv.d.get("rec") is Dictionary):
		sv.d["rec"] = {}
	var rec: Dictionary = sv.d["rec"]
	for kl in [["g", "mete"], ["a", "assist"], ["b", "difese"]]:
		for p in sv.squad:
			var v2: int = int(p["car"]["ss"][kl[0]]) if p.get("car") is Dictionary else 0
			var cur: int = int(rec[kl[0]]["v"]) if (rec.get(kl[0]) is Dictionary and rec[kl[0]].get("v")) else 0
			if v2 > cur:
				rec[kl[0]] = {"v": v2, "name": p.get("label") if p.get("label") else p.get("name"), "season": sv.season, "lab": kl[1]}
	var t: Dictionary = sv.d["tab"].get(sv.team, {"w": 0, "l": 0})
	var names: Array = sv.d["mem"][sv.sr]
	var ord: Array = Calendario.ranking(sv.d["tab"], names)
	var n: int = names.size()
	var rk: Callable = func(x: String) -> int: return ord.find(x) + 1
	var all: Array = series_stats(sv, sv.sr)
	var aw: Array = []
	var val: Callable = func(x: Dictionary) -> float: return float(int(x["g"]) * 2 + int(x["a"]) * 2 + int(x["b"]) * 3) * (1.0 + 0.3 * float(n - rk.call(x["team"])) / maxf(1.0, float(n - 1)))
	var top: Callable = func(f: Callable, flt: Callable = Callable()) -> Variant:
		var c: Array = all.filter(func(x: Dictionary) -> bool: return (flt.is_null() or flt.call(x)) and f.call(x) > 0)
		c = Js.ordina_stabile(c, func(a: Dictionary, b: Dictionary) -> float:
			var d: float = float(f.call(b)) - float(f.call(a))
			if d != 0.0:
				return d
			return float(Js.confronta_locale(str(a["name"]), str(b["name"]))))
		return c[0] if not c.is_empty() else null
	var add: Callable = func(k: String, x: Variant, txt: String) -> void:
		if x != null:
			var voce_aw: Dictionary = {"k": k, "name": x["name"], "team": x["team"], "txt": txt, "mine": bool(x.get("mine", false))}
			if x.get("full") != null:
				voce_aw["full"] = x["full"]
			aw.append(voce_aw)
	var x: Variant = top.call(val)
	add.call(AW_LIST[0], x, numeri(x) if x != null else "")
	var mv: Variant = x
	var no_mv: Callable = func(q: Dictionary) -> bool: return mv == null or not is_same(q, mv)
	x = top.call(func(q: Dictionary) -> float: return float(q["g"] + q["a"]), no_mv)
	add.call(AW_LIST[1], x, ("%d tra mete e assist" % (x["g"] + x["a"])) if x != null else "")
	x = top.call(func(q: Dictionary) -> float: return float(q["b"] * 3 + (4 if q["pos"] == "D" else 0)), no_mv)
	add.call(AW_LIST[2], x, _quanti(x["b"], "difesa", "difese") if x != null else "")
	x = top.call(func(q: Dictionary) -> float: return float(q["g"]))
	add.call(AW_LIST[3], x, _quanti(x["g"], "meta", "mete") if x != null else "")
	x = top.call(func(q: Dictionary) -> float: return float(q["a"]))
	add.call(AW_LIST[4], x, ("%d assist" % x["a"]) if x != null else "")
	x = top.call(val, func(q: Dictionary) -> bool: return q["age"] <= 21)
	add.call(AW_LIST[5], x, ("%d anni: %s" % [x["age"], numeri(x)]) if x != null else "")
	# allenatore dell'anno: la squadra che ha superato di piu' le attese di inizio stagione
	var eo: Array = sv.d.get("expOrd", []) if (sv.d.get("expOrd") is Array and sv.d["expOrd"].size() == n) else Js.ordina_stabile(names.duplicate(), func(a: String, b: String) -> float: return Forza.team_pow(sv, b) - Forza.team_pow(sv, a))
	var cos: Array = Js.ordina_stabile(names.duplicate(), func(a: String, b: String) -> float:
		var d: float = float((eo.find(b) + 1 - rk.call(b)) - (eo.find(a) + 1 - rk.call(a)))
		if d != 0.0:
			return d
		return float(rk.call(a) - rk.call(b)))
	var co: Variant = cos[0] if not cos.is_empty() else null
	if co != null and eo.find(co) + 1 - rk.call(co) > 0:
		aw.append({"k": AW_LIST[6], "name": "Il tuo staff" if co == sv.team else "Staff tecnico", "team": co, "txt": "dal %d° posto previsto al %d°" % [eo.find(co) + 1, rk.call(co)], "mine": co == sv.team})
	# squadra ideale: tre handler e quattro tra cutter e defender
	var by: Array = Js.ordina_stabile(all.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return val.call(b) - val.call(a))
	var hh: Array = by.filter(func(q: Dictionary) -> bool: return q["pos"] == "H").slice(0, 3)
	var cc: Array = by.filter(func(q: Dictionary) -> bool: return q["pos"] != "H").slice(0, 4)
	var best7: Array = (hh + cc).map(func(q: Dictionary) -> Dictionary:
		var b7: Dictionary = {"name": q["name"], "team": q["team"], "pos": q["pos"], "mine": bool(q.get("mine", false))}
		if q.get("full") != null:
			b7["full"] = q["full"]
		return b7)
	# premi ai tuoi: restano nella scheda del giocatore, portano reputazione e un piccolo premio in crediti
	var mine: int = 0
	for a in aw:
		if a["mine"]:
			mine += 1
			sv.rep = clampf(sv.rep + 2.0, 0.0, 100.0)
			sv.cash += 10
			var i: int = RosaLinee.by_full(sv, str(a["full"])) if a.get("full") else -1
			if i >= 0:
				var p: Dictionary = sv.squad[i]
				if not (p.get("aw") is Array):
					p["aw"] = []
				p["aw"].append({"s": sv.season, "k": a["k"]})
	for q in best7:
		if q["mine"]:
			var i2: int = RosaLinee.by_full(sv, str(q["full"]))
			if i2 >= 0:
				var p2: Dictionary = sv.squad[i2]
				if not (p2.get("aw") is Array):
					p2["aw"] = []
				p2["aw"].append({"s": sv.season, "k": "Squadra ideale"})
	var nxt: Variant = sv.d.get("next")
	var tit: bool = nxt is Dictionary and bool(nxt.get("tit", false))
	if tit:
		for p in sv.squad:
			if p.get("car") is Dictionary and p["car"]["ss"]["mp"] >= 3:
				p["ti"] = int(p.get("ti", 0)) + 1
	var tr: Dictionary = sv.d.get("troph", {})
	sv.d["troph"] = tr
	if tit:
		tr[sv.sr] = int(tr.get(sv.sr, 0)) + 1
	if (tit or (Mondo.is_ln(sv) and rank == 1)) and ctx.riconoscimento.is_valid():
		ctx.riconoscimento.call(sv.sr)
	if nxt is Dictionary and nxt.get("sr") != null and str(nxt["sr"]) < sv.sr:
		tr["promo"] = int(tr.get("promo", 0)) + 1
	tr["aw"] = int(tr.get("aw", 0)) + mine
	tr["b7"] = int(tr.get("b7", 0)) + best7.filter(func(q: Dictionary) -> bool: return q["mine"]).size()
	var champs: Dictionary = (nxt["champs"] as Dictionary).duplicate() if (nxt is Dictionary and nxt.get("champs") is Dictionary) else {}
	if order is Dictionary:
		for sr in Campionato.SERIE:
			if not champs.get(sr):
				champs[sr] = order[sr][0]
	var hist: Array = sv.d.get("hist", [])
	var voce: Dictionary = {"season": sv.season, "sr": sv.sr, "rank": rank, "n": n, "w": t.get("w", 0), "l": t.get("l", 0), "mvp": (mvp.get("label") if mvp.get("label") else mvp.get("name")) if mvp != null else "",
			"mvpS": numeri(mvp["car"]["ss"]) if (mvp != null and mvp.get("car") is Dictionary) else "",
			"obj": (bool(nxt.get("objOk", false)) if nxt is Dictionary else false) if sv.d.get("obj") else false, "short": nxt["short"] if nxt is Dictionary else "", "aw": aw, "best7": best7, "champs": champs}
	if nxt is Dictionary and nxt.get("po") is Dictionary:
		voce["po"] = {"kind": nxt["po"]["kind"], "fin": nxt["po"]["fin"], "win": nxt["po"]["win"]}
	hist.push_front(voce)
	if hist.size() > 40:
		hist.resize(40)
	sv.d["hist"] = hist
	var w0: Variant = aw[0] if not aw.is_empty() else null
	if w0 != null:
		Notizie.news(sv, "MVP del campionato: %s (%s)." % [w0["name"], w0["team"]] + (" Premi vinti dai tuoi: %d." % mine if mine != 0 else ""))
	if mvp != null:
		Notizie.news(sv, "MVP della tua squadra: %s." % (mvp.get("label") if mvp.get("label") else mvp.get("name")))
