class_name EconomiaPartita
extends RefCounted
## L'economia di una partita: dove si gioca, spettatori, biglietti, premio vittoria, trasferta, conto della giornata, registro e conti in rosso.
## PWA: ECO_REF, ecoPeers, w16, ecoK, wOv, ecoCurve, ECO, venueAlt, venueOf, phaseImp, oppPowOf, STAD_SEATS, stadCap, stadRentYear, stadiumRent, tixPrice, interestOf, attendance, demandExp, winBonus,
## travelCost, matchMoney, ledgerAdd, perfScore, bonusRoll, redLimit, redPen, redUpdate, redFire, econAfterMatch (30-carriera/26-economia-partita.js).
## Vale per tutte le leghe: `opp_pow_of` conosce le squadre dell'EUCF (`Eucf.eu_pow_of`) e le offerte di lavoro dopo l'esonero (`fired_offers`) usano i club di tutte le leghe (`Mondo.all_clubs`). Il giocatore premiato da bonusRoll si prepara come imprevisto (SV.evt): testo, scelta ed effetto sono in `Dinamica`.

const ECO_REF: Array = [[84.0, 1.0], [253.0, 1.3], [511.0, 1.65]]
const ECO_RS: int = 16
const ECO_OWN: float = 0.8
const ECO_SHARE_N: float = 0.5   # a campo neutro meta' dei biglietti che avresti in casa
const ECO_WB: float = 4.0        # premio della lega per una vittoria normale (prima di K e dell'importanza)
const ECO_TRV: float = 2.2       # costo fisso di una trasferta (prima di K)
const STAD_SEATS: Array[int] = [450, 490, 530, 570, 610, 650]
const PERF_MIN: int = 14
const RED_MSG: Array = [
	[1, "La dirigenza è preoccupata: i conti sono in rosso. Finché non rientri il mercato è fermo, niente strutture né staff, e il morale ne risente. Vendi una riserva o aspetta i prossimi incassi."],
	[0.5, "La dirigenza protesta: il rosso dura da troppo. Lo spogliatoio è nervoso e il morale cala a ogni partita. Serve rientrare subito."],
	[-2, "Ultimo avvertimento della dirigenza: se i conti non rientrano nelle prossime partite sarai esonerato."],
]


## PWA: w16(ro). Il costo medio di una rosa da 16 giocatori (i 16 stipendi piu' alti, riportati a 16).
static func w16(ro: Array) -> float:
	var v: Array = ro.map(func(o: Dictionary) -> float: return Economia.wage_of(o))
	v = Js.ordina_stabile(v, func(a: float, b: float) -> float: return b - a)
	var n: int = mini(ECO_RS, v.size())
	var s: float = 0.0
	for i in n:
		s += v[i]
	return s * ECO_RS / n if n != 0 else 0.0


## PWA: wOv(v). Lo stipendio di wageOf per un Overall dato.
static func w_ov(v: float) -> float:
	var x: float = maxf(0.0, v - 40.0)
	return 4.0 + x * x / 50.0


## PWA: ecoCurve(W). Dal costo medio di una rosa da 16 al peso economico: interpolazione sui punti italiani.
static func eco_curve(W: float) -> float:
	var R: Array = ECO_REF
	var k: float
	if W <= R[0][0]:
		k = R[0][1] + (W - R[0][0]) * (R[1][1] - R[0][1]) / (R[1][0] - R[0][0])
	elif W >= R[2][0]:
		k = R[2][1] + (W - R[2][0]) * (R[2][1] - R[1][1]) / (R[2][0] - R[1][0])
	else:
		var i: int = 0 if W < R[1][0] else 1
		k = R[i][1] + (W - R[i][0]) * (R[i + 1][1] - R[i][1]) / (R[i + 1][0] - R[i][0])
	return clampf(k, 0.6, 2.4)


## PWA: ecoPeers(). I club con cui si confronta il peso economico: negli USA tutta la lega, altrove la tua serie.
static func eco_peers(sv: StatoCarriera) -> Array:
	if Mondo.is_us(sv):
		return ClubUsa.clubs(str(sv.d["lk"]))
	var L: Variant = sv.d.get("ln")
	if Mondo.is_ln(sv) and L is Dictionary and L.get("T") is Dictionary and L["T"].get(L.get("tier")) is Array:   # leghe europee: tutto il livello
		var out: Array = []
		for c in L["T"][L["tier"]]:
			if Js.vero(c.get("pools")):
				for p in c["pools"]:
					out.append_array(p)
			else:
				out.append_array(c.get("clubs", []))
		return out
	return sv.d.get("mem", {}).get(sv.sr, [])


## PWA: ecoK() / ECO.K(). Il peso economico della serie: le entrate seguono quanto costano in stipendi le rose delle altre squadre. Calcolato una volta a stagione (cache nel contesto).
static func eco_k(sv: StatoCarriera, ctx: ContestoCarriera) -> float:
	if sv.d.get("sr") == null:
		return 1.0
	var key: String = "%s|%d|%s" % [sv.team, sv.season, sv.sr]
	if ctx.eco_kc["key"] == key:
		return ctx.eco_kc["v"]
	var rost: Dictionary = sv.d.get("rost", {})
	var ns: Array = []
	for n in eco_peers(sv):
		if n != sv.team and rost.has(n) and not (rost[n] as Array).is_empty():
			ns.append(n)
	if ns.is_empty():
		ctx.eco_kc = {"key": key, "v": float(Economia.SR_K.get(sv.sr, 1.0))}
		return ctx.eco_kc["v"]
	var W: float = 0.0
	var lp: float = 0.0
	for n in ns:
		W += w16(rost[n])
	W /= ns.size()
	for n in ns:
		lp += Forza.team_level(sv, n)
	lp /= ns.size()
	var me: float = Forza.squad_level(sv) if not sv.squad.is_empty() else lp
	ctx.eco_kc = {"key": key, "stipendi_rivali": W / 15.0, "v": eco_curve(W * MathJs.pow(maxf(1.0, w_ov(me) / w_ov(lp)), ECO_OWN))}
	return ctx.eco_kc["v"]


## PWA: venueAlt(r). In campionato casa e trasferta si alternano a ogni giornata (r -1 = la giornata attuale).
static func venue_alt(sv: StatoCarriera, r: int = -1) -> String:
	var g: int = sv.round if r < 0 else r
	return "H" if (g + (Js.hash_str("%s|%d" % [sv.team, sv.season]) & 1)) % 2 == 0 else "A"


## PWA: venueOf(). Dove si gioca la prossima partita: H casa, A trasferta, N campo neutro.
static func venue_of(sv: StatoCarriera) -> String:
	if sv.event == "eu":
		return "N"
	if Mondo.is_us(sv):
		var U: Dictionary = sv.d["us"]
		if U["ph"] == "reg":
			return venue_alt(sv, sv.int0("sgp"))   # casa e trasferta si alternano a ogni partita, interregionali comprese
		if U["ph"] == "pin":   # Play-in: gara secca in casa della meglio piazzata
			var P: Variant = U["pin"].get(U["cf"]) if U.get("pin") != null else null
			var m: Variant = P["m"][sv.d["po"]["mi"]] if (P != null and sv.d.get("po") != null) else null
			return "H" if (m != null and m[0] == sv.team) else "A"
		return "N"   # Nationals
	if Mondo.is_ln(sv):
		if sv.d["ln"]["ph"] == "grp":
			return venue_alt(sv)
		var po_l: Variant = sv.d.get("po")
		var F: Variant = sv.d["ln"].get("F")
		var lv: Variant = F["lv"][po_l["li"]] if (po_l is Dictionary and F is Dictionary and int(po_l["li"]) < F["lv"].size()) else null
		if lv is Dictionary and Js.vero(lv.get("doubleRound")):
			return "H" if lv["R"][po_l["round"]][po_l["k"]][0] == sv.team else "A"
		return "N"
	var po: Variant = sv.d.get("po")
	if po is Dictionary and po.get("on"):
		return "N" if po["round"] != 0 else "H"
	return venue_alt(sv)


## PWA: phaseImp(). Quanto vale la partita per la lega: moltiplica il premio vittoria.
static func phase_imp(sv: StatoCarriera) -> float:
	if sv.event == "eu":
		return 2.0
	if Mondo.is_us(sv):
		return 1.0 if sv.d["us"]["ph"] == "reg" else 2.0
	if Mondo.is_ln(sv):
		return 1.0 if sv.d["ln"]["ph"] == "grp" else 1.8
	var po: Variant = sv.d.get("po")
	if po is Dictionary and po.get("on"):
		return 2.5 if po["round"] != 0 else 2.0
	return 1.0


## PWA: oppPowOf(n). La potenza dell'avversaria (con il vantaggio della difficolta').
static func opp_pow_of(sv: StatoCarriera, n: String) -> float:
	var rost: Dictionary = sv.d.get("rost", {})
	if n == sv.team:
		return Forza.squad_power(sv)
	if rost.has(n) and not (rost[n] as Array).is_empty():
		return Potenza.roster_power(rost[n]) + float(Forza.car_diff(sv)["plus"])
	var e: float = Eucf.eu_pow_of(sv, n)   # i club delle altre leghe (EUCF): la forza dell'edizione
	if Eucf.usa_rosa_estera(sv, n):
		return e + float(Forza.car_diff(sv)["plus"])
	if e != 0.0:
		return e
	var t: Variant = Dati.italia()["team"].get(n)
	return float(t["power"]) - Potenza.PW_LV if t != null else Forza.squad_power(sv)


## PWA: stadCap(lv). La capienza dello stadio (lv -1 = il livello attuale delle Tribune).
static func stad_cap(sv: StatoCarriera, ctx: ContestoCarriera, lv: int = -1) -> int:
	return int(Js.arrotonda(float(STAD_SEATS[sv.fac_lv("stad") if lv < 0 else lv]) * sqrt(eco_k(sv, ctx))))


## PWA: stadRentYear(lv).
static func stad_rent_year(sv: StatoCarriera, lv: int = -1) -> int:
	return int(Js.arrotonda(0.52 * float(Economia.fac_total_cost(sv.fac_lv("stad") if lv < 0 else lv))))


## PWA: stadiumRent(game,total,lv). L'affitto dell'impianto di una giornata (la somma delle giornate fa l'annuale).
static func stadium_rent(sv: StatoCarriera, game: int, total: int, lv: int = -1) -> int:
	var l: int = sv.fac_lv("stad") if lv < 0 else lv
	if total == 0 or game >= total or l == 0:
		return 0
	var rent: int = stad_rent_year(sv, l)
	return int(floorf(float(rent * (game + 1)) / float(total))) - int(floorf(float(rent * game) / float(total)))


## PWA: tixPrice(). Crediti per spettatore.
static func tix_price(sv: StatoCarriera, ctx: ContestoCarriera) -> float:
	return 0.07 * sqrt(eco_k(sv, ctx))


## PWA: interestOf(m). L'interesse per la partita: derby, posta in gioco, avversaria di nome e forma recente (niente meteo).
static func interest_of(sv: StatoCarriera, ctx: ContestoCarriera, m: Dictionary) -> float:
	var x: float = 1.0
	var reg: bool = venue_of(sv) != "N"
	if reg and m["name"] == sv.d.get("riv"):
		x += 0.3
	elif Presentazioni.match_stakes(sv, m) != null:
		x += 0.15
	x += clampf((opp_pow_of(sv, m["name"]) - Forza.squad_power(sv)) * 0.015, -0.05, 0.15)
	var w: float = 0.0
	var res: Array = sv.d.get("res", [])
	for r in res.slice(maxi(0, res.size() - 3)):
		w += 1.0 if r["su"] > r["so"] else -0.6
	return x + clampf(w * 0.05, -0.1, 0.15)


## Una parte del pubblico segue il campionato, il resto segue la squadra.
## I biglietti costano come prima. La domanda massima resta invariata.
static func fattore_pubblico(sv: StatoCarriera) -> float:
	var tifo: float = Tifosi.fans_of(sv)
	if RegolePwa.solo_pwa:
		return 0.35 + 1.3 * tifo / 100.0
	return (0.85 + 0.8 * tifo / 100.0) * Ambizione.pubblico(sv)


## PWA: attendance(m,v). Gli spettatori: {dem, cap, att, full}.
static func attendance(sv: StatoCarriera, ctx: ContestoCarriera, m: Dictionary) -> Dictionary:
	var K: float = eco_k(sv, ctx)
	var cap: int = stad_cap(sv, ctx)
	var dem: float = 300.0 * sqrt(K) * fattore_pubblico(sv) * interest_of(sv, ctx, m)
	var R: Rng = Rng.new(Js.hash_str("%s|att|%d|%d" % [Js.stringa(sv.d.get("seed")), sv.season, sv.int0("played")]))
	dem *= 0.95 + R.prossimo() * 0.1
	var d: int = int(Js.arrotonda(dem))
	return {"dem": d, "cap": cap, "att": mini(cap, d), "full": d >= cap}


## PWA: demandExp(n). Spettatori attesi, senza forma, posta in gioco e variazione: servono al bilancio previsionale.
static func demand_exp(sv: StatoCarriera, ctx: ContestoCarriera, n: String) -> int:
	var riv: Variant = sv.d.get("riv")
	var opp: float = opp_pow_of(sv, n) if n != "" else Forza.squad_power(sv)
	return int(Js.arrotonda(300.0 * sqrt(eco_k(sv, ctx)) * fattore_pubblico(sv) * (1.0 + (0.3 if (n != "" and n == riv) else 0.0) + clampf((opp - Forza.squad_power(sv)) * 0.015, -0.05, 0.15))))


## PWA: winBonus(m,v). Il premio vittoria della lega: {v, tag}.
static func win_bonus(sv: StatoCarriera, ctx: ContestoCarriera, m: Dictionary, v: String) -> Dictionary:
	var my: float = Forza.squad_power(sv)
	var op: float = opp_pow_of(sv, m["name"])
	var up: float = clampf((op - my - 2.0) / 10.0, 0.0, 0.8)
	var derby: bool = v != "N" and m["name"] == sv.d.get("riv") and sv.event == "camp"
	var eu: Variant = sv.d.get("eu")
	var phase: float = 1.5 if (sv.event == "eu" and eu is Dictionary and eu.get("postSeason")) else phase_imp(sv)
	var imp: float = phase * (1.5 if derby else 1.0) * (1.0 + up)
	var tag: String = "derby" if derby else ("impresa" if up >= 0.3 else ("partita decisiva" if phase_imp(sv) > 1.0 else ""))
	return {"v": int(Js.arrotonda(ECO_WB * eco_k(sv, ctx) * imp)), "tag": tag}


## PWA: travelCost().
static func travel_cost(sv: StatoCarriera, ctx: ContestoCarriera) -> int:
	return int(Js.arrotonda(ECO_TRV * eco_k(sv, ctx)))


## PWA: matchMoney(win,m). Il conto di una partita.
static func match_money(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, m: Dictionary) -> Dictionary:
	var v: String = venue_of(sv)
	var a: Dictionary = attendance(sv, ctx, m)
	var pr: float = tix_price(sv, ctx)
	var gate: int = int(Js.arrotonda(a["att"] * pr)) if v == "H" else (int(Js.arrotonda(a["dem"] * pr * ECO_SHARE_N)) if v == "N" else 0)
	var eu: Variant = sv.d.get("eu")
	var end_europe: bool = sv.event == "eu" and eu is Dictionary and bool(eu.get("postSeason", false))
	var sp: Variant = sv.d.get("sp")
	var spon: int = 0 if end_europe else (int(sp.get("fix", 0)) if sp is Dictionary else 0)
	var w: Dictionary = win_bonus(sv, ctx, m, v) if win else {"v": 0, "tag": ""}
	var rent: int = stadium_rent(sv, sv.int0("sgp"), Stagione.regular_games(sv)) if (Stagione.regular_phase(sv) and sv.fac_lv("stad") != 0) else 0
	var trv: int = 0 if v == "H" else travel_cost(sv, ctx)
	var wage: int = Economia.wage_bill(sv)
	var up: int = Economia.fac_upkeep(sv)
	var stf: int = Staff.wage(sv)
	return {"v": v, "opp": m["name"], "win": win, "att": a["att"] if v == "H" else 0, "cap": a["cap"] if v == "H" else 0, "dem": a["dem"], "full": v == "H" and a["full"], "gate": gate, "rent": rent, "spon": spon,
		"wb": w["v"], "wbTag": w["tag"], "trv": trv, "wage": wage, "up": up, "stf": stf, "net": gate + rent + spon + w["v"] - trv - wage - up - stf}


## PWA: moneyRows(r). Le voci del conto di una partita ([etichetta, valore con segno]), solo quelle che ci sono.
static func money_rows(sv: StatoCarriera, r: Dictionary) -> Array:
	var x: Array = []
	if r["v"] == "H":
		x.append(["Biglietti (%d spettatori su %d%s)" % [r["att"], r["cap"], ", tutto esaurito" if r["full"] else ""], r["gate"]])
	elif r["v"] == "N":
		x.append(["Quota biglietti del torneo", r["gate"]])
	if r["rent"] != 0:
		x.append(["Affitti dell\u2019impianto", r["rent"]])
	if r["spon"] != 0:
		var sp: Variant = sv.d.get("sp")
		x.append(["Sponsor%s" % (" · " + str(sp["name"]) if (sp is Dictionary and Js.vero(sp.get("name"))) else ""), r["spon"]])
	if r["win"]:
		x.append(["Premio vittoria%s" % (" (%s)" % r["wbTag"] if r["wbTag"] != "" else ""), r["wb"]])
	if r["trv"] != 0:
		x.append(["Trasferta", -r["trv"]])
	x.append(["Stipendi", -r["wage"]])
	if r["up"] != 0:
		x.append(["Manutenzione", -r["up"]])
	if r["stf"] != 0:
		x.append(["Staff", -r["stf"]])
	return x


## PWA: ledgerAdd(r). Registro delle ultime partite (al massimo 30).
static func ledger_add(sv: StatoCarriera, r: Dictionary) -> void:
	var fin: Array = sv.d.get("fin", [])
	fin.push_front({"s": sv.season, "r": sv.int0("played"), "o": r["opp"], "v": r["v"], "w": 1 if r["win"] else 0, "n": r["net"], "c": sv.cash, "gt": r["gate"], "rt": r["rent"], "sp": r["spon"], "wb": r["wb"], "tr": r["trv"], "ex": r["wage"] + r["up"] + r["stf"]})
	if fin.size() > 30:
		fin.resize(30)
	sv.d["fin"] = fin


## PWA: perfScore(p). Il punteggio dell'ultima partita (mete e assist 2, difese 3).
static func perf_score(p: Dictionary) -> int:
	var lm: Variant = p.get("lm")
	return int(lm["g"]) * 2 + int(lm["a"]) * 2 + int(lm["b"]) * 3 if lm is Dictionary else 0


## PWA: bonusRoll(). Dopo una partita: una prova straordinaria puo' dare un premio (imprevisto), al massimo ogni 6 giornate.
static func bonus_roll(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if sv.d.get("evt") or sv.event != "camp" or sv.d.get("done", false) or sv.d.get("fired"):
		return
	sv.d["bonusGap"] = sv.int0("bonusGap") + 1
	if sv.d["bonusGap"] < 6:
		return
	var soglia: float = float(PERF_MIN * Forza.car_len(sv)) / float(Campo.MATCH_TARGET)
	var L: Array = sv.squad.filter(func(p: Dictionary) -> bool: return float(perf_score(p)) >= soglia)
	L = Js.ordina_stabile(L, func(a: Dictionary, b: Dictionary) -> float: return float(perf_score(b) - perf_score(a)))
	if L.is_empty() or ctx.rng.prossimo() > 0.7:
		return
	var p: Dictionary = L[0]
	sv.d["evt"] = {"id": "bonus", "a": {"f": p["full"], "c": maxi(3, int(Js.arrotonda(Economia.wage_of(p) * 0.45)))}}
	sv.d["evtGap"] = 0
	sv.d["bonusGap"] = 0


## PWA: redLimit(). Quante partite di fila in rosso prima dell'esonero.
static func red_limit(sv: StatoCarriera) -> int:
	var sched: Variant = sv.d.get("sched")
	return clampi(int(Js.arrotonda(float(sched.size() if sched is Array else 15) * 0.55)), 6, 9)


## PWA: redPen(). Punti di morale persi a ogni partita: sempre di piu' finche' il rosso dura.
static func red_pen(sv: StatoCarriera) -> float:
	if sv.cash >= 0:
		return 0.0
	var red: Variant = sv.d.get("red")
	var n: int = int(red.get("n", 0)) if red is Dictionary else 0
	return minf(18.0, 3.0 + 2.0 * float((n if n != 0 else 1) - 1))


## PWA: qPowOf(n). La forza di un club di qualunque lega, sulla stessa scala (tutte le leghe sono tarate tra circa 50 e 91).
static func q_pow_of(n: String) -> float:
	var us: Variant = ClubUsa.team().get(n)
	if us != null:
		return float(us["power"])
	var b: Variant = FormatiLeghe.by().get(n)
	if b != null:
		return float(b["p"])
	var t: Variant = Dati.italia()["team"].get(n)
	return float(t["power"]) if t != null else 0.0


## PWA: firedOffers(). I club offerti dopo un esonero sono piu' scarsi di quello da cui vieni mandato via: in qualunque lega, mai lo stesso club.
static func fired_offers(sv: StatoCarriera) -> Array:
	var me: float = q_pow_of(sv.team)
	var by: Array = []
	for n in Mondo.all_clubs(sv):
		if n != sv.team:
			by.append({"n": n, "p": q_pow_of(n)})
	by = Js.ordina_stabile(by, func(a: Dictionary, b: Dictionary) -> float: return b["p"] - a["p"])
	var pool: Array = by.filter(func(x: Dictionary) -> bool: return x["p"] < me - 1.0)
	if pool.size() < 4:
		pool = by.slice(maxi(0, by.size() - 6))
	var R: Rng = Rng.new(Js.hash_str("%s|fire|%d|%d" % [Js.stringa(sv.d.get("seed")), sv.season, sv.int0("played")]))
	var out: Array = []
	while out.size() < 5 and not pool.is_empty():
		out.append(pool.pop_at(int(floorf(R.prossimo() * pool.size())))["n"])
	return Js.ordina_stabile(out, func(a: String, b: String) -> float: return q_pow_of(b) - q_pow_of(a))


## PWA: firedAccept(club). Dopo l'esonero si riparte da uno dei club offerti: ritorna {msg, sv} (stringa vuota se il club non e' tra le offerte).
static func fired_accept(sv: StatoCarriera, ctx: ContestoCarriera, club: String) -> Dictionary:
	var f: Variant = sv.d.get("fired")
	if not (f is Dictionary) or not (f["offers"] as Array).has(club):
		return {"msg": "", "sv": sv}
	return LegaIncrociata.switch_league(sv, ctx, club, true)


## PWA: redFire(). L'esonero, con i club da cui ripartire.
static func red_fire(sv: StatoCarriera) -> void:
	sv.d["fired"] = {"team": sv.team, "s": sv.season, "r": sv.round, "offers": fired_offers(sv)}
	Notizie.alert_add(sv, "dir", "%s ti ha esonerato: i conti sono rimasti in rosso troppo a lungo. Dovrai ripartire da un altro club, più modesto." % sv.team)


## PWA: redUpdate(net). Dopo una partita: la pazienza della dirigenza con i conti in rosso.
static func red_update(sv: StatoCarriera, net: int) -> void:
	if not (sv.d.get("red") is Dictionary):
		sv.d["red"] = {"n": 0, "w": 0}
	var R: Dictionary = sv.d["red"]
	if sv.cash >= 0:
		if R["n"] > 0:
			R["n"] -= 1
			if R["n"] == 0:
				R["w"] = 0
				Notizie.news(sv, "I conti sono tornati in positivo: la dirigenza si calma.")
		return
	if net < 0 or not R["n"]:
		R["n"] += 1
	var lim: int = red_limit(sv)
	var lv: int = 3 if R["n"] >= lim - 2 else (2 if R["n"] >= int(ceilf(lim / 2.0)) else 1)
	if lv > int(R.get("w", 0)):
		R["w"] = lv
		Notizie.alert_add(sv, "dir", RED_MSG[lv - 1][1])
	if R["n"] >= lim and not sv.d.get("fired"):
		red_fire(sv)


## PWA: econAfterMatch(mm). Dopo una partita: registro dei conti, avvisi del rosso, premio a chi ha giocato una partita straordinaria.
static func econ_after_match(sv: StatoCarriera, ctx: ContestoCarriera, mm: Dictionary) -> void:
	sv.d["lastMoney"] = mm
	ledger_add(sv, mm)
	red_update(sv, mm["net"])
	bonus_roll(sv, ctx)
