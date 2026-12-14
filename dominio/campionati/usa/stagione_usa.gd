class_name StagioneUsa
extends RefCounted
## La stagione del campionato USA (maschile, Women e, solo app, Mixed). PWA: 35-usa/03-stagione-usa.js.
## 1) STAGIONE REGOLARE: 5 giornate nella propria Conference (6 club, sola andata) e 7 interregionali (una contro ogni altra Conference). Classifica: vittorie, scontri diretti, differenza mete.
## 2) PLAY-IN: da 1 a 4 posti per regione secondo il ranking, con accessi diretti e spareggi (usBidSplit).
## 3) NATIONALS: 16 club in 4 gironi da 4 (`Torneo16`). Le prime ai quarti, le seconde e le terze ai prequarti, le quarte fuori.
## 4) RANKING NAZIONALE (SV.us.pr): punteggio Elo aggiornato dopo ogni partita ufficiale. 5) INTERREGIONALI: 7 «strati» (usCrossPlan) che legano le Conference nel ranking; contano solo per il ranking.
## Stato: SV.us = {cf, conf, ph, pr, pr0, fin, pin, bids, q, nat, stage, ci, xn, xp, xl, lp, bq, pl}. SV.sr = U, UW o UM, SV.mem[SV.sr] = i club della tua Conference, SV.lg = le altre sette Conference.
## ph: reg (stagione regolare), pin (Play-in), nat (Nationals), done.

const US_POOL: Array = ["A", "B", "C", "D"]
const US_CAL: Array = ["c", "x", "x", "c", "x", "c", "x", "x", "c", "x", "x", "c"]   # 5 giornate di Conference e 7 interregionali; finisce con una giornata di Conference


static func ck() -> Array:
	return Dati.usa()["ck"]


static func conf_name(c: String) -> String:
	return str(Dati.usa()["conf"][c]) + " Conference"


## PWA: usConfOf(n).
static func conf_of(n: String) -> Variant:
	var t: Variant = ClubUsa.team().get(n)
	return t["conf"] if t != null else null


## PWA: usLeagueName(lk). Solo app: «UM», USA Mixed.
static func league_name(lk: String) -> String:
	return str(Campionato.SERIES_NAME[ClubUsa.serie(lk)])


static func _clubs(sv: StatoCarriera) -> Array:
	return ClubUsa.clubs(str(sv.d["lk"]))


# ---- ranking nazionale (Elo) ----

## PWA: usBaseRating(n). La forza attuale della rosa (la tua compresa).
static func base_rating(sv: StatoCarriera, n: String) -> float:
	return 1500.0 + (Forza.team_pow(sv, n) - (82.0 - Potenza.PW_LV)) * 18.0


## PWA: usRate(a,b,sa,sb). Dopo ogni partita ufficiale: conta chi hai battuto e di quanto.
static func rate(sv: StatoCarriera, a: String, b: String, sa: int, sb: int) -> void:
	var U: Dictionary = sv.d["us"]
	var P: Dictionary = U["pr"]
	if not P.has(a) or not P.has(b):
		return
	var e: float = 1.0 / (1.0 + MathJs.pow(10.0, float(P[b] - P[a]) / 400.0))
	var w: float = 1.0 if sa > sb else 0.0
	var k: float = (32.0 if U["ph"] == "reg" else 22.0) * (1.0 + minf(10.0, float(absi(sa - sb))) / 10.0)
	P[a] += k * (w - e)
	P[b] -= k * (w - e)


## PWA: usRankList(). I club del ranking nazionale, dal primo.
static func rank_list(sv: StatoCarriera) -> Array:
	var P: Dictionary = sv.d["us"]["pr"]
	return Js.ordina_stabile(_clubs(sv), func(a: String, b: String) -> float:
		var d: float = P[b] - P[a]
		return d if d != 0.0 else (-1.0 if a < b else 1.0))


## PWA: usPos(n).
static func pos(sv: StatoCarriera, n: String) -> int:
	return rank_list(sv).find(n) + 1


## PWA: usPosMap().
static func pos_map(sv: StatoCarriera) -> Dictionary:
	var m: Dictionary = {}
	var l: Array = rank_list(sv)
	for i in l.size():
		m[l[i]] = i + 1
	return m


## PWA: usOfficial(a,b). Una partita ufficiale che non e' la tua: simulata e conta nel ranking.
static func official(sv: StatoCarriera, ctx: ContestoCarriera, a: String, b: String) -> Array:
	var r: Array = Campionato.sim_power(sv, ctx, a, b)
	rate(sv, a, b, r[0], r[1])
	return [a, b, r[0], r[1], a if r[0] > r[1] else b]


# ---- inizio carriera e inizio stagione ----

## PWA: usInit(club).
static func init(sv: StatoCarriera, club: String) -> void:
	var lk: String = str(sv.d["lk"])
	var conf: Dictionary = {}
	var gr: Dictionary = ClubUsa.groups(lk)
	for c in ck():
		conf[c] = (gr[c] as Array).duplicate()
	var pr: Dictionary = {}
	for n in ClubUsa.clubs(lk):
		var t: Dictionary = ClubUsa.team()[n]
		pr[n] = 1500.0 + (float(t["rating"]) - 1350.0) * 0.18 if lk == "UW" else 1500.0 + (float(t["power"]) - 82.0) * 18.0
	var cf: String = ClubUsa.team()[club]["conf"]
	sv.d["us"] = {"cf": cf, "conf": conf, "ph": "reg", "pr": pr, "pr0": pr.duplicate(), "fin": null, "pin": null, "q": null, "nat": null, "stage": 0}
	sv.d["mem"] = {sv.sr: (conf[cf] as Array).duplicate()}


## PWA: usLeagueBegin(). A ogni inizio stagione: le altre Conference, il ranking si riavvicina alla forza delle rose, calendario interregionale.
static func league_begin(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var U: Dictionary = sv.d["us"]
	sv.d["lg"] = {}
	for c in ck():
		if c != U["cf"]:
			var n: Array = U["conf"][c]
			sv.d["lg"][c] = {"sched": Calendario.round_robin(n.size()), "round": 0, "tab": TabelleUsa.fresh_tab(n), "last": [], "streak": {}}
	if sv.season > 1:
		for n in _clubs(sv):
			U["pr"][n] = 0.5 * U["pr"][n] + 0.5 * base_rating(sv, n)   # d'estate il ranking si riavvicina alla forza delle rose
	U["ph"] = "reg"
	U["pin"] = null
	U["q"] = null
	U["nat"] = null
	U["fin"] = null
	U["bids"] = null
	U["stage"] = 0
	U["pr0"] = U["pr"].duplicate()
	U["ci"] = 0
	U["xn"] = 0
	U["xl"] = []
	U["lp"] = ""
	U["xp"] = cross_plan(sv, ctx)   # calendario: partita di adesso, strati interregionali giocati e loro accoppiamenti, tue interregionali
	U["bq"] = bids(sv)
	U["pl"] = pos_map(sv)


## PWA: usLeagueAdvance(). Le altre Conference giocano la loro giornata quando giochi la tua.
static func league_advance(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var lg: Variant = sv.d.get("lg")
	if not (lg is Dictionary) or not (sv.d.get("sched") is Array):
		return
	var U: Dictionary = sv.d["us"]
	var R: int = (sv.d["sched"] as Array).size()
	for c in lg:
		var L: Dictionary = lg[c]
		var n: Array = U["conf"][c]
		var tot: int = (L["sched"] as Array).size()
		var upto: int = tot if (sv.d.get("done", false) or sv.round >= R) else mini(tot, int(floorf(float(sv.round * tot) / float(R))))
		while L["round"] < upto:
			var last: Array = []
			for pair in L["sched"][L["round"]]:
				var a: String = n[pair[0]]
				var b: String = n[pair[1]]
				var r: Array = Campionato.sim_power(sv, ctx, a, b)
				TabelleUsa.add_res(L["tab"], a, b, r[0], r[1])
				ProvePotenziale.partita_ia(sv, a, b, r[0] + r[1], L["round"], tot)
				ProvePotenziale.partita_ia(sv, b, a, r[0] + r[1], L["round"], tot)
				rate(sv, a, b, r[0], r[1])
				last.append([a, b, r[0], r[1]])
				var w: String = a if r[0] > r[1] else b
				var l: String = b if r[0] > r[1] else a
				L["streak"][w] = int(L["streak"].get(w, 0)) + 1
				L["streak"][l] = 0
				if Forza.team_pow(sv, l) - Forza.team_pow(sv, w) >= 9.0 and ctx.rng.prossimo() < 0.5:
					Campionato.story(sv, "Sorpresa in %s: %s batte %s %d–%d." % [conf_name(c), w, l, maxi(r[0], r[1]), mini(r[0], r[1])], ctx.rng.prossimo() < 0.3)
			L["last"] = last
			L["round"] += 1


# ---- partite interregionali ----

## PWA: usCrossPlan(). 7 strati: in ognuno le 8 Conference si affrontano a coppie (metodo del cerchio); dentro la coppia i sei club dell'una giocano contro i sei dell'altra, accoppiati per ranking con un po' di caso.
static func cross_plan(sv: StatoCarriera, ctx: ContestoCarriera) -> Array:
	var U: Dictionary = sv.d["us"]
	var cs: Array = Js.ordina_v8(ck(), func(_a: String, _b: String) -> float: return ctx.rng.prossimo() - 0.5)
	var plan: Array = []
	for l in 7:
		var ms: Array = []
		for i in 4:
			var A: String = cs[i]
			var B: String = cs[7 - i]
			var ordina: Callable = func(c: String) -> Array:
				var v: Array = []
				for n in U["conf"][c]:
					v.append([n, U["pr"][n] + (ctx.rng.prossimo() - 0.5) * 160.0])
				v = Js.ordina_stabile(v, func(a: Array, b: Array) -> float: return b[1] - a[1])
				return v.map(func(x: Array) -> String: return x[0])
			var oa: Array = ordina.call(A)
			var ob: Array = ordina.call(B)
			for k in oa.size():
				ms.append([oa[k], ob[k]])
		plan.append(ms)
		cs.insert(1, cs.pop_back())   # il primo resta fermo, gli altri girano
	return plan


## PWA: usCrossOpp(l). La tua avversaria dello strato l ("" se non c'e').
static func cross_opp(sv: StatoCarriera, l: int) -> String:
	var xp: Variant = sv.d["us"].get("xp")
	if not (xp is Array) or l >= xp.size():
		return ""
	for x in xp[l]:
		if x[0] == sv.team or x[1] == sv.team:
			return x[1] if x[0] == sv.team else x[0]
	return ""


## PWA: usCrossPending(). La prossima partita e' un'interregionale? (solo in stagione regolare e con la stagione aperta)
static func cross_pending(sv: StatoCarriera) -> bool:
	var U: Variant = sv.d.get("us")
	if not (U is Dictionary) or U["ph"] != "reg" or sv.d.get("done", false):
		return false
	var ci: int = int(U.get("ci", 0))
	return ci < US_CAL.size() and US_CAL[ci] == "x" and cross_opp(sv, int(U.get("xn", 0))) != ""


## PWA: usCrossMatch().
static func cross_match(sv: StatoCarriera) -> Dictionary:
	var l: int = int(sv.d["us"].get("xn", 0))
	var o: String = cross_opp(sv, l)
	return {"name": o, "roster": sv.d["rost"].get(o), "label": "Interregionale %d di 7 · %s" % [l + 1, conf_name(conf_of(o))]}


## PWA: usCrossLayer(l,mine). Lo strato l: tutti i club giocano la loro partita (la tua, se c'e', con il risultato vero).
static func cross_layer(sv: StatoCarriera, ctx: ContestoCarriera, l: int, mine: Variant) -> void:
	for pair in sv.d["us"]["xp"][l]:
		var a: String = pair[0]
		var b: String = pair[1]
		if mine != null and mine[0] == a and mine[1] == b:
			rate(sv, a, b, mine[2], mine[3])
			continue
		var r: Array = Campionato.sim_power(sv, ctx, a, b)
		rate(sv, a, b, r[0], r[1])


# ---- posti ai Nationals ----

## PWA: usBids(). 16 posti: ogni regione ne ha 1 automatico, gli altri 8 sono posti di forza assegnati dal ranking nazionale (al massimo 4 per regione).
static func bids(sv: StatoCarriera) -> Dictionary:
	var b: Dictionary = {}
	for c in ck():
		b[c] = 1
	var seen: Dictionary = {}
	var extra: int = 8
	for t in rank_list(sv):
		var c2: String = conf_of(t)
		if not seen.has(c2):
			seen[c2] = 1
			continue
		if b[c2] >= 4:
			continue
		b[c2] += 1
		extra -= 1
		if extra <= 0:
			break
	return b


## PWA: usBidSplit(b). d = dirette, k = gare del Play-in.
static func bid_split(b: int) -> Dictionary:
	var d: int = 2 if b >= 4 else 1
	return {"d": d, "k": b - d}


## PWA: usPinPairs(o,s).
static func pin_pairs(o: Array, s: Dictionary) -> Array:
	var m: Array = []
	for i in int(s["k"]):
		m.append([o[int(s["d"]) + i], o[int(s["d"]) + 2 * int(s["k"]) - 1 - i]])
	return m


## PWA: usBidsReport(). Dopo una partita: i posti ai Nationals delle regioni che cambiano (notizie del campionato) e il testo per la tua Conference.
static func bids_report(sv: StatoCarriera) -> String:
	var U: Dictionary = sv.d["us"]
	var nb: Dictionary = bids(sv)
	var bq: Dictionary = U["bq"] if U.get("bq") != null else nb
	var out: Array = []
	for c in ck():
		if nb[c] != bq[c]:
			Campionato.story(sv, "Ranking: %s passa da %d a %d %s ai Nationals." % [conf_name(c), bq[c], nb[c], "posto" if nb[c] == 1 else "posti"], c == U["cf"])
	var pl: Dictionary = U["pl"] if U.get("pl") != null else {}
	var p: int = pos(sv, sv.team)
	var d: int = (int(pl[sv.team]) - p) if (pl.has(sv.team) and Js.vero(pl[sv.team])) else 0
	out.append("Ranking nazionale: %d°%s." % [p, " (%s%d)" % ["▲" if d > 0 else "▼", absi(d)] if d != 0 else ""])
	if nb[U["cf"]] != bq[U["cf"]]:
		out.append("%s: da %d a %d %s ai Nationals." % [conf_name(U["cf"]), bq[U["cf"]], nb[U["cf"]], "posto" if nb[U["cf"]] == 1 else "posti"])
	return " ".join(out)


## PWA: usCrossRecord(win,su,so). Una tua interregionale (giocata o simulata): conta solo per il ranking.
static func cross_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var U: Dictionary = sv.d["us"]
	var l: int = int(U.get("xn", 0))
	var opp: String = cross_opp(sv, l)
	U["bq"] = bids(sv)
	U["pl"] = pos_map(sv)
	cross_layer(sv, ctx, l, [sv.team, opp, su, so])
	if not (U.get("xl") is Array):
		U["xl"] = []
	U["xl"].append({"r": l + 1, "opp": opp, "su": su, "so": so})
	U["xn"] = l + 1
	U["ci"] = int(U.get("ci", 0)) + 1
	U["lp"] = "x"
	var nx: String = next_txt(sv)
	return "Interregionale %d di 7 %s contro %s %d–%d. %s %s" % [l + 1, "vinta" if win else "persa", opp, maxi(su, so), mini(su, so), bids_report(sv), nx]


## PWA: usNextTxt(). Il testo della prossima partita (giornata di Conference o interregionale).
static func next_txt(sv: StatoCarriera) -> String:
	var m: Variant = GiroStagione.next_match(sv)
	if m == null:
		return ""
	return "Prossima: %s%s." % [m["name"], " (interregionale)" if str(m.get("label", "")).begins_with("Interreg") else ""]


## PWA: usTab(c).
static func tab(sv: StatoCarriera, c: String) -> Variant:
	if c == sv.d["us"]["cf"]:
		return sv.d.get("tab")
	var lg: Variant = sv.d.get("lg")
	return lg[c]["tab"] if (lg is Dictionary and lg.has(c)) else null


## PWA: usConfOrder(c).
static func conf_order(sv: StatoCarriera, c: String) -> Array:
	var t: Variant = tab(sv, c)
	return TabelleUsa.ranking(t, sv.d["us"]["conf"][c]) if t != null else (sv.d["us"]["conf"][c] as Array).duplicate()


## PWA: usHalf(). Giro di boa: la fotografia delle otto Conference.
static func half(sv: StatoCarriera) -> void:
	for c in ck():
		var t: Variant = tab(sv, c)
		if t == null:
			continue
		var o: Array = TabelleUsa.ranking(t, sv.d["us"]["conf"][c])
		Campionato.story(sv, "Giro di boa in %s: capolista %s (%d–%d), ultima %s." % [conf_name(c), o[0], t[o[0]]["w"], t[o[0]]["l"], o[o.size() - 1]], false)


# ---- una tua partita ----

## PWA: usRecord(win,su,so). Una tua partita della stagione (giocata o simulata): stagione regolare, Play-in o Nationals. Ritorna il messaggio.
static func record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var U: Dictionary = sv.d["us"]
	if U["ph"] == "reg":
		return cross_record(sv, ctx, win, su, so) if cross_pending(sv) else reg_record(sv, ctx, win, su, so)
	if U["ph"] == "pin":
		return pin_record(sv, ctx, win, su, so)
	return nat_record(sv, ctx, win, su, so)


static func reg_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var names: Array = sv.d["mem"][sv.sr]
	var ui: int = names.find(sv.team)
	var opp0: String = ""
	var U: Dictionary = sv.d["us"]
	U["bq"] = bids(sv)
	U["pl"] = pos_map(sv)   # posti e posizioni prima di questa giornata: servono per mostrare cosa cambia
	var live: bool = Statistiche.ls_live(sv)
	for pair in sv.d["sched"][sv.round]:
		var a: String = names[pair[0]]
		var b: String = names[pair[1]]
		if pair[0] == ui:
			TabelleUsa.add_res(sv.d["tab"], a, b, su, so)
			rate(sv, a, b, su, so)
			sv.d["res"].append({"opp": b, "su": su, "so": so})
			opp0 = b
			ProvePotenziale.partita_ia(sv, b, a, su + so, sv.round, sv.d["sched"].size())
			if live:
				Statistiche.ls_match(sv, ctx, b, so)
		elif pair[1] == ui:
			TabelleUsa.add_res(sv.d["tab"], a, b, so, su)
			rate(sv, a, b, so, su)
			sv.d["res"].append({"opp": a, "su": su, "so": so})
			opp0 = a
			ProvePotenziale.partita_ia(sv, a, b, su + so, sv.round, sv.d["sched"].size())
			if live:
				Statistiche.ls_match(sv, ctx, a, so)
		else:
			var r: Array = Campionato.sim_power(sv, ctx, a, b)
			TabelleUsa.add_res(sv.d["tab"], a, b, r[0], r[1])
			rate(sv, a, b, r[0], r[1])
			ProvePotenziale.partita_ia(sv, a, b, r[0] + r[1], sv.round, sv.d["sched"].size())
			ProvePotenziale.partita_ia(sv, b, a, r[0] + r[1], sv.round, sv.d["sched"].size())
			if live:
				Statistiche.ls_match(sv, ctx, a, r[0])
				Statistiche.ls_match(sv, ctx, b, r[1])
	sv.d["round"] = sv.round + 1
	U["ci"] = int(U.get("ci", 0)) + 1
	U["lp"] = "c"
	Campionato.league_advance(sv, ctx)
	var riv: Variant = sv.d.get("riv")
	Tifosi.fans_bump(sv, win, (1.5 if win else -1.0) if (Js.vero(riv) and opp0 == riv) else 0.0)
	var dby: String = Campionato.derby_after(sv, opp0, win)
	var n: int = (sv.d["sched"] as Array).size()
	if sv.round == int(floorf(float(n) / 2.0)):
		VitaGiocatori.retire_check(sv, ctx, "mid")
		VitaGiocatori.league_ret_announce(sv, ctx)
		half(sv)
	if sv.round >= n:
		return reg_end(sv, ctx, dby + " " + bids_report(sv))
	return "Giornata %d di %d conclusa: %d° nella %s. %s %s%s" % [sv.round, n, rank_in_conference(sv), conf_name(U["cf"]), bids_report(sv), next_txt(sv), dby]


## PWA: myRank() nelle carriere USA: la tua posizione nella Conference (scontri diretti).
static func rank_in_conference(sv: StatoCarriera) -> int:
	return TabelleUsa.ranking(sv.d["tab"], sv.d["mem"][sv.sr]).find(sv.team) + 1


## PWA: usRegEnd(dby). Fine della stagione regolare: classifiche, posti per regione, Play-in (o direttamente Nationals / fine stagione).
static func reg_end(sv: StatoCarriera, ctx: ContestoCarriera, dby: String) -> String:
	var U: Dictionary = sv.d["us"]
	Campionato.league_advance(sv, ctx)
	U["fin"] = {}
	for c in ck():
		U["fin"][c] = conf_order(sv, c)
	U["bids"] = bids(sv)
	U["ph"] = "pin"
	U["pin"] = {}
	for c in ck():
		var o: Array = U["fin"][c]
		var s: Dictionary = bid_split(int(U["bids"][c]))
		var rr: Array = []
		rr.resize(int(s["k"]))
		U["pin"][c] = {"d": s["d"], "m": pin_pairs(o, s), "r": rr}
		if c != U["cf"]:
			for i in int(s["d"]):
				Campionato.story(sv, "%s chiude %dª la %s: diretta ai Nationals." % [o[i], i + 1, conf_name(c)], false)
	var mine: Array = U["fin"][U["cf"]]
	var r: int = mine.find(sv.team) + 1
	var P: Dictionary = U["pin"][U["cf"]]
	var b: int = U["bids"][U["cf"]]
	var bt: String = "%s: %d %s ai Nationals." % [conf_name(U["cf"]), b, "posto" if b == 1 else "posti"]
	var mi: int = -1
	for i in (P["m"] as Array).size():
		if (P["m"][i] as Array).has(sv.team):
			mi = i
			break
	if mi >= 0:
		var pair: Array = P["m"][mi]
		sv.d["po"] = {"on": true, "kind": "pin", "round": 0, "mi": mi, "opp": pair[1] if pair[0] == sv.team else pair[0], "last": null}
		U["stage"] = maxi(int(U["stage"]), 1)
		Notizie.news(sv, "Stagione regolare conclusa al %d° posto: Play-in contro %s. %s" % [r, sv.d["po"]["opp"], bt])
		return "Stagione regolare conclusa: %d° nella %s. %s Play-in: %s (gara secca, chi vince va ai Nationals).%s" % [r, conf_name(U["cf"]), bt, sv.d["po"]["opp"], dby]
	for c in ck():
		pin_play_all(sv, ctx, c)
	if r <= int(P["d"]):
		nat_begin(sv, ctx)
		var t: String = nat_next(sv, ctx)
		return "Stagione regolare conclusa: %d° posto, qualificati direttamente ai Nationals! %s%s" % [r, t, dby]
	return eliminated(sv, ctx, "Stagione regolare conclusa: %d° posto, fuori dai Play-in. %s%s" % [r, bt, dby])


# ---- Play-in ----

## PWA: usPinPlay(c,mi,rec).
static func pin_play(sv: StatoCarriera, ctx: ContestoCarriera, c: String, mi: int, rec: Variant) -> void:
	var P: Dictionary = sv.d["us"]["pin"][c]
	var m: Array = P["m"][mi]
	if P["r"][mi] == null:
		if rec != null:
			P["r"][mi] = rec if rec[0] == m[0] else [m[0], m[1], rec[3], rec[2], rec[4]]
		else:
			P["r"][mi] = official(sv, ctx, m[0], m[1])


## PWA: usPinPlayAll(c).
static func pin_play_all(sv: StatoCarriera, ctx: ContestoCarriera, c: String) -> void:
	var P: Dictionary = sv.d["us"]["pin"][c]
	for i in (P["m"] as Array).size():
		pin_play(sv, ctx, c, i, null)


static func pin_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var U: Dictionary = sv.d["us"]
	var po: Dictionary = sv.d["po"]
	var opp: String = po["opp"]
	var rec: Array = [sv.team, opp, su, so, sv.team if win else opp]
	rate(sv, sv.team, opp, su, so)
	po["on"] = false
	po["last"] = {"opp": opp, "su": su, "so": so, "win": win}
	pin_play(sv, ctx, U["cf"], po["mi"], rec)
	for c in ck():
		pin_play_all(sv, ctx, c)   # tutte le altre gare secche
	if not win:
		return eliminated(sv, ctx, "Play-in perso contro %s: la stagione finisce qui." % opp)
	nat_begin(sv, ctx)
	return "Play-in vinto contro %s: siete ai Nationals! %s" % [opp, nat_next(sv, ctx)]


# ---- Nationals ----

## PWA: usCtx(). Il contesto del torneo a 16.
static func nat_ctx(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	return {"rate": func(t: String) -> float: return float(sv.d["us"]["pr"][t]), "grp": func(t: String) -> String: return str(conf_of(t)), "play": func(a: String, b: String) -> Array: return official(sv, ctx, a, b), "bronze": false}


## PWA: usNatBegin(). Chi ha conquistato un posto: le dirette di ogni Conference e le vincitrici del Play-in.
static func nat_begin(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var U: Dictionary = sv.d["us"]
	var q: Array = []
	for c in ck():
		var o: Array = U["fin"][c]
		var P: Dictionary = U["pin"][c]
		q.append_array(o.slice(0, int(P["d"]) if Js.vero(P["d"]) else 1))
		for r in P["r"]:
			q.append(r[4])
	U["q"] = q
	U["ph"] = "nat"
	U["nat"] = Torneo16.begin(nat_ctx(sv, ctx), q, sv.team)
	if q.has(sv.team):
		Notizie.news(sv, "Nationals: il sorteggio vi mette nel girone %s." % US_POOL[Torneo16.pool_of(U["nat"], sv.team)])


## PWA: usLabel().
static func label(sv: StatoCarriera) -> String:
	var U: Variant = sv.d.get("us")
	var po: Variant = sv.d.get("po")
	if not (U is Dictionary) or not (po is Dictionary):
		return ""
	if po["kind"] == "pin":
		return "Play-in"
	var rd: int = int(U["nat"]["rd"]) if U.get("nat") != null else 0
	if rd < 3:
		return "Nationals · Girone %s · partita %d di 3" % [US_POOL[Torneo16.pool_of(U["nat"], sv.team)], rd + 1]
	return "Nationals · %s" % ["Prequarti", "Quarti di finale", "Semifinale", "Finale"][rd - 3]


## PWA: usNatNext(). Prepara la tua prossima partita dei Nationals, simulando i turni in cui non giochi; ritorna il messaggio. Se non hai altre partite, chiude Nationals e stagione.
static func nat_next(sv: StatoCarriera, ctx: ContestoCarriera) -> String:
	var U: Dictionary = sv.d["us"]
	var N: Dictionary = U["nat"]
	while N["rd"] <= 6:
		var u: Variant = Torneo16.user(N, sv.team)
		if u != null:
			var po0: Variant = sv.d.get("po")
			sv.d["po"] = {"on": true, "kind": "nat", "round": N["rd"], "opp": u["opp"], "last": po0.get("last") if (po0 is Dictionary and Js.vero(po0.get("last"))) else null}
			U["stage"] = maxi(int(U["stage"]), maxi(2, int(N["rd"])))
			return "%s: %s." % [label(sv), u["opp"]]
		Torneo16.gioca_turno(nat_ctx(sv, ctx), N, null)
	return season_close(sv, ctx)


## PWA: usSeasonClose(). Nationals conclusi (o tu non ci sei piu'): si chiude la stagione.
static func season_close(sv: StatoCarriera, ctx: ContestoCarriera) -> String:
	var U: Dictionary = sv.d["us"]
	var N: Dictionary = U["nat"]
	sv.d["po"] = null
	U["ph"] = "done"
	if N["champ"] == sv.team:
		U["stage"] = 7
	GiroStagione.end_season(sv, ctx)
	return str(sv.d["next"]["short"])


## PWA: usEliminated(txt). Fuori dai Nationals prima di cominciare: il torneo si gioca lo stesso, tra le altre.
static func eliminated(sv: StatoCarriera, ctx: ContestoCarriera, txt: String) -> String:
	var U: Dictionary = sv.d["us"]
	U["ph"] = "nat"
	sv.d["po"] = null
	if U.get("nat") == null:
		nat_begin(sv, ctx)
	U["nat"]["out"] = true
	while U["nat"]["rd"] <= 6:
		Torneo16.gioca_turno(nat_ctx(sv, ctx), U["nat"], null)
	return txt + " " + season_close(sv, ctx)


static func nat_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var U: Dictionary = sv.d["us"]
	var N: Dictionary = U["nat"]
	var po: Dictionary = sv.d["po"]
	var opp: String = po["opp"]
	var rd: int = N["rd"]
	var rec: Array = [sv.team, opp, su, so, sv.team if win else opp]
	var lab: String = label(sv)
	rate(sv, sv.team, opp, su, so)
	po["on"] = false
	po["last"] = {"opp": opp, "su": su, "so": so, "win": win, "label": lab}
	Torneo16.gioca_turno(nat_ctx(sv, ctx), N, rec)
	var pre: String = "%s: %s contro %s (%d–%d)." % [lab, "vittoria" if win else "sconfitta", opp, su, so]
	if rd == 2:   # ultimo turno dei gironi: dove si finisce
		var p: int = Torneo16.pool_of(N, sv.team)
		var ps: int = (N["ord"][p] as Array).find(sv.team) + 1
		if ps == 1:
			pre += " Primi nel girone %s: direttamente ai quarti." % US_POOL[p]
		elif ps <= 3:
			var m: Array = []
			for x in N["ko"][0]:
				if x[0] == sv.team or x[1] == sv.team:
					m = x
					break
			pre += " %d° nel girone %s: prequarti contro %s." % [ps, US_POOL[p], m[1] if m[0] == sv.team else m[0]]
		else:
			pre += " Ultimi nel girone %s: fuori dalla corsa al titolo." % US_POOL[p]
			N["out"] = true
	elif rd >= 3 and not win:
		N["out"] = true
		pre += " Eliminati dai Nationals."
	return pre + " " + nat_next(sv, ctx)
