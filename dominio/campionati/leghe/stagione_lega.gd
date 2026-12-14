class_name StagioneLega
extends RefCounted
## Leghe europee: la stagione. Motore comune a Belgio, Francia, Germania, Regno Unito e alle leghe Women (i formati stanno in `FormatiLeghe`). PWA: 37-leghe/03-stagione-lega.js (fino a lnClose).
## Le funzioni di carriera (beginSeason, recordResult, endSeason, nextMatch...) lo chiamano solo quando la lega e' una di quelle europee; il resto del gioco e' lo stesso.
## Stato: sv.d["ln"] = {tier, ci, pi, T, ph, F, ord, nT, nTier, stage, groupResults}. T[livello] = lista di competizioni {id, clubs, pools}; ph = grp | fin | done;
## F = fasi finali {lv:[livelli], rd, rounds, order, done, f0}. sv.d["mem"][sv.sr] = il tuo girone; sched, tab e round sono quelli del tuo girone; sv.d["lg"]["i"] = gli altri gironi della tua competizione.
## Una fase finale ha una partita per squadra a ogni turno (classifica completa: nessuno e' eliminato). Il fine stagione (promozioni, premi) sta in `CarrieraLega`.

const PO_NAME_LN: String = "Fase finale"


static func ln(sv: StatoCarriera) -> Dictionary:
	return sv.d["ln"]


## PWA: lnTiers(lk). I livelli della stagione in corso.
static func tiers(sv: StatoCarriera) -> Array:
	var T: Variant = ln(sv).get("T") if sv.d.get("ln") is Dictionary else null
	return FormatiLeghe.season_def(str(sv.d["lk"]), T)["tiers"]


## PWA: lnTierDef(). Il livello in cui giochi.
static func tier_def(sv: StatoCarriera) -> Dictionary:
	for t in tiers(sv):
		if t["id"] == ln(sv)["tier"]:
			return t
	return {}


## PWA: lnComp(). La tua competizione.
static func comp(sv: StatoCarriera) -> Dictionary:
	var L: Dictionary = ln(sv)
	return L["T"][L["tier"]][int(L["ci"])]


## PWA: lnBasePower(club). La forza dei club senza rosa in gioco, dai dati.
static func base_power(club: String) -> float:
	var by: Variant = FormatiLeghe.by().get(club)
	var lk: Variant = by["lk"] if by != null else null
	var pl: Dictionary = Dati.leghe()["pl"]
	if lk != null and FormatiLeghe.mixed(lk):   # solo app: [cognome, nome, eta', ruolo, Overall, donna]
		return Potenza.power_of_vals(((Dati.mixed()["pl"][lk] as Dictionary).get(club, []) as Array).map(func(r: Array) -> float: return float(r[4])))
	if lk == "IW":
		return Potenza.power_of_vals((pl["IW"][club] as Array).map(func(r: Array) -> float: return float(r[5])))
	if lk != null and FormatiLeghe.donne(lk):
		return Potenza.power_of_vals((pl[lk][club] as Array).map(func(r: Array) -> float: return float(r[2])))
	return float(by["p"]) - Potenza.PW_LV if by != null else 50.0


## PWA: lnP(n). La potenza di un club: la rosa in gioco, o i dati.
static func lp(sv: StatoCarriera, n: String) -> float:
	var rost: Variant = sv.d.get("rost")
	if (rost is Dictionary and rost.get(n) != null) or n == sv.team:
		return Forza.team_pow(sv, n)
	return base_power(n)


## PWA: lnSnake(clubs,k). k gironi con le teste di serie a serpentina secondo la forza.
static func snake(sv: StatoCarriera, clubs: Array, k: int) -> Array:
	var s: Array = Js.ordina_stabile(clubs, func(a: String, b: String) -> float:
		var d: float = lp(sv, b) - lp(sv, a)
		if d != 0.0:
			return d
		return -1.0 if a < b else 1.0)
	var pl: Array = []
	for i in k:
		pl.append([])
	for i in s.size():
		var r: int = i / k
		var c: int = i % k
		pl[(k - 1 - c) if r % 2 != 0 else c].append(s[i])
	return pl


## PWA: lnBuildT(lk). La composizione iniziale (dai dati).
static func build_t(lk: String) -> Dictionary:
	var T: Dictionary = {}
	var clubs: Array = FormatiLeghe.club_rows(lk)
	for tr in FormatiLeghe.def(lk)["tiers"]:
		var rows: Array = clubs.filter(func(r: Array) -> bool: return r[1] == tr["id"])
		if int(tr["comps"]) > 1:
			var gs: Array = []
			for r in rows:
				if not gs.has(r[2]):
					gs.append(r[2])
			T[tr["id"]] = gs.map(func(g: Variant) -> Dictionary: return {"id": g, "clubs": rows.filter(func(r: Array) -> bool: return r[2] == g).map(func(r: Array) -> String: return r[0])})
		else:
			var g: Dictionary = {}
			for r in rows:
				g[r[0]] = r[2]
			T[tr["id"]] = [{"id": "", "clubs": rows.map(func(r: Array) -> String: return r[0]), "g": g}]
	return T


## PWA: lnPools(T,lk,real). I gironi: i veri dove si conoscono (prima stagione), altrimenti a serpentina.
static func pools(sv: StatoCarriera, T: Dictionary, lk: String, real: bool) -> void:
	for tr in FormatiLeghe.season_def(lk, T)["tiers"]:
		for c in T[tr["id"]]:
			if int(tr["pools"]) <= 1:
				c["pools"] = [Js.ordina_stabile(c["clubs"], func(a: String, b: String) -> float:
					var d: float = lp(sv, b) - lp(sv, a)
					if d != 0.0:
						return d
					return -1.0 if a < b else 1.0)]
				continue
			if Js.vero(tr.get("geo")):   # da ovest a est
				var o: Array = Js.ordina_stabile(c["clubs"], func(a: String, b: String) -> float:
					var d: float = FormatiLeghe.geo_x(a) - FormatiLeghe.geo_x(b)
					if d != 0.0:
						return d
					return -1.0 if a < b else 1.0)
				var h: int = int(ceilf(float(o.size()) / 2.0))
				c["pools"] = [o.slice(0, h), o.slice(h)]
				continue
			var A: Array = []
			var B: Array = []
			if Js.vero(c.get("g")) and real:
				A = c["clubs"].filter(func(n: String) -> bool: return c["g"].get(n) == "A")
				B = c["clubs"].filter(func(n: String) -> bool: return c["g"].get(n) == "B")
			c["pools"] = [A, B] if (not A.is_empty() and not B.is_empty() and A.size() + B.size() == c["clubs"].size()) else snake(sv, c["clubs"], int(tr["pools"]))


## PWA: lnLocate(club). Dove sta un club: {tier, ci, pi} (null se non c'e').
static func locate(sv: StatoCarriera, club: String) -> Variant:
	var L: Dictionary = ln(sv)
	for tr in tiers(sv):
		var cs: Array = L["T"][tr["id"]]
		for ci in cs.size():
			var ps: Array = cs[ci]["pools"]
			for pi in ps.size():
				if ps[pi].has(club):
					return {"tier": tr["id"], "ci": ci, "pi": pi}
	return null


## PWA: lnPrepSeason(). All'inizio di ogni stagione (da beginSeason): applica promozioni e retrocessioni, rifa' i gironi e mette te nel tuo.
static func prep_season(sv: StatoCarriera) -> void:
	var L: Dictionary = ln(sv)
	var first: bool = L.get("T") == null
	if first:
		L["T"] = build_t(str(sv.d["lk"]))
	elif L.get("nT") != null:
		L["T"] = L["nT"]
		L["nT"] = null
	pools(sv, L["T"], str(sv.d["lk"]), first)
	var at: Dictionary = locate(sv, sv.team)
	L["tier"] = at["tier"]
	L["ci"] = at["ci"]
	L["pi"] = at["pi"]
	sv.d["sr"] = FormatiLeghe.key(str(sv.d["lk"]), L["tier"])
	sv.d["mem"] = {sv.sr: (L["T"][L["tier"]][L["ci"]]["pools"][L["pi"]] as Array).duplicate()}


## PWA: lnUpgradeFormat(). A inizio stagione: se la composizione del salvataggio e' nel formato vecchio, passa a quello nuovo (i club tengono il livello dove li hanno portati
## promozioni e retrocessioni, tradotto con `map`; i gironi si rifanno da soli).
static func upgrade_format(sv: StatoCarriera) -> void:
	var L: Variant = sv.d.get("ln")
	var lk: String = str(sv.d["lk"])
	var old: Variant = FormatiLeghe.old(lk)
	var T: Variant = L.get("nT") if L is Dictionary else null
	if old == null or T == null or not FormatiLeghe.is_old(lk, T):
		return
	var d: Dictionary = FormatiLeghe.def(lk)
	var nT: Dictionary = {}
	for t in d["tiers"]:
		nT[t["id"]] = [{"id": "", "clubs": []}]
	for id in T:
		var to: Variant = old["map"].get(id)
		if Js.vero(to):
			for c in T[id]:
				nT[to][0]["clubs"].append_array(c["clubs"])
		elif lk == "UK":
			for c in T[id]:
				nT["N1"][0]["clubs"].append_array(c["clubs"])
	var n_tier: Variant = old["map"].get(L["nTier"])
	if not Js.vero(n_tier):
		n_tier = "N1" if lk == "UK" else null
	if n_tier == null:   # eri nel livello che sparisce: il tuo club passa al livello piu' basso rimasto
		n_tier = d["tiers"][d["tiers"].size() - 1]["id"]
		nT[n_tier][0]["clubs"].append(sv.team)
	L["nT"] = nT
	L["nTier"] = n_tier
	var active: Dictionary = {}
	for id in nT:
		for c in nT[id]:
			for n in c["clubs"]:
				active[n] = true
	var rost: Dictionary = sv.d["rost"]
	for club in rost.keys():
		if not active.has(club):
			rost.erase(club)
	sv.d["next"]["sr"] = FormatiLeghe.key(lk, n_tier)
	sv.d["next"]["mem"] = {sv.d["next"]["sr"]: []}
	Notizie.news(sv, "Nuovo formato del campionato %s: %s" % [d["de"], d["txt"]])


## PWA: lnLeagueBegin(). Chiamata da leagueBegin() a ogni inizio stagione: calendario del girone (piu' giri se servono per arrivare ad almeno 11 partite) e gli altri gironi.
static func league_begin(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var L: Dictionary = ln(sv)
	var cp: Dictionary = comp(sv)
	var g: int = PartiteMinime.comp_min(tier_def(sv), cp)
	sv.d["lg"] = {}
	sv.d["sched"] = PartiteMinime.grp_sched((sv.d["mem"][sv.sr] as Array).size(), g)
	sv.d["round"] = 0
	var ps: Array = cp["pools"]
	for i in ps.size():
		if i != int(L["pi"]):
			sv.d["lg"][str(i)] = {"sched": PartiteMinime.grp_sched(ps[i].size(), g), "round": 0, "tab": TabelleUsa.fresh_tab(ps[i]), "last": [], "streak": {}}
	L["ph"] = "grp"
	L["F"] = null
	L["ord"] = null
	L["stage"] = 0
	L["groupResults"] = [] if (tier_def(sv)["fin"] as Array).any(func(sp: Dictionary) -> bool: return sp["m"] == "cross") else null
	skip_bye(sv, ctx)


## PWA: lnLeagueAdvance(). Gli altri gironi della tua competizione giocano la loro giornata quando giochi la tua.
static func league_advance(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var lg: Variant = sv.d.get("lg")
	var sched: Variant = sv.d.get("sched")
	if not (lg is Dictionary) or not (sched is Array):
		return
	var R: int = sched.size()
	var cp: Dictionary = comp(sv)
	var L: Dictionary = ln(sv)
	for i in lg:
		var G: Dictionary = lg[i]
		var n: Array = cp["pools"][int(i)]
		var total: int = G["sched"].size()
		var upto: int = total if (sv.d.get("done", false) or sv.round >= R or L["ph"] != "grp") else mini(total, int(floorf(float(sv.round * total) / float(R))))
		while G["round"] < upto:
			var last: Array = []
			for pr in G["sched"][G["round"]]:
				var x: String = n[pr[0]]
				var y: String = n[pr[1]]
				var r: Array = Campionato.sim_power(sv, ctx, x, y)
				add_group_result(G["tab"], x, y, r[0], r[1], L.get("groupResults"))
				ProvePotenziale.partita_ia(sv, x, y, r[0] + r[1], G["round"], total)
				ProvePotenziale.partita_ia(sv, y, x, r[0] + r[1], G["round"], total)
				last.append([x, y, r[0], r[1]])
				var w: String = x if r[0] > r[1] else y
				var l: String = y if r[0] > r[1] else x
				G["streak"][w] = int(G["streak"].get(w, 0)) + 1
				G["streak"][l] = 0
				if Forza.team_pow(sv, l) - Forza.team_pow(sv, w) >= 9.0 and ctx.rng.prossimo() < 0.5:
					Campionato.story(sv, "Sorpresa nel %s: %s batte %s %d–%d." % [Campionato.SERIES_NAME[sv.sr], w, l, maxi(r[0], r[1]), mini(r[0], r[1])], ctx.rng.prossimo() < 0.3)
			G["last"] = last
			G["round"] += 1


## PWA: lnPoolTab(i). La tabella di un girone della tua competizione.
static func pool_tab(sv: StatoCarriera, i: int) -> Variant:
	if i == int(ln(sv)["pi"]):
		return sv.d["tab"]
	var lg: Variant = sv.d.get("lg")
	return lg[str(i)]["tab"] if (lg is Dictionary and lg.has(str(i))) else null


## PWA: lnHalf(). Il giro di boa di ogni girone.
static func half(sv: StatoCarriera) -> void:
	var cp: Dictionary = comp(sv)
	var ps: Array = cp["pools"]
	for i in ps.size():
		var t: Variant = pool_tab(sv, i)
		if t == null:
			continue
		var o: Array = TabelleUsa.ranking(t, ps[i])
		Campionato.story(sv, "Giro di boa%s: capolista %s (%d–%d), ultima %s." % [" nel girone " + FormatiLeghe.pool_name(tier_def(sv), i) if ps.size() > 1 else "", o[0], t[o[0]]["w"], t[o[0]]["l"], o[o.size() - 1]], false)


## PWA: lnSkipBye(). Gironi con numero dispari di squadre: nei turni di riposo si gioca solo il resto del girone.
static func skip_bye(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var L: Variant = sv.d.get("ln")
	if not (L is Dictionary) or L.get("ph") != "grp" or not (sv.d.get("sched") is Array):
		return
	var names: Array = sv.d["mem"][sv.sr]
	var ui: int = names.find(sv.team)
	while sv.round < sv.d["sched"].size() and not (sv.d["sched"][sv.round] as Array).any(func(m: Array) -> bool: return m[0] == ui or m[1] == ui):
		for pr in sv.d["sched"][sv.round]:
			var a: String = names[pr[0]]
			var b: String = names[pr[1]]
			var r: Array = Campionato.sim_power(sv, ctx, a, b)
			add_group_result(sv.d["tab"], a, b, r[0], r[1], L.get("groupResults"))
		sv.d["round"] = sv.round + 1
		Campionato.league_advance(sv, ctx)


## PWA: lnRecord(win,su,so). Una tua partita (giocata o simulata).
static func record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	if ln(sv)["ph"] == "grp":
		return grp_record(sv, ctx, win, su, so)
	return fin_record(sv, ctx, win, su, so)


## PWA: lnAddGroupResult(tab,a,b,sa,sb,results).
static func add_group_result(tab: Dictionary, a: String, b: String, sa: int, sb: int, results: Variant) -> void:
	TabelleUsa.add_res(tab, a, b, sa, sb)
	if results is Array:
		results.append([a, b, sa, sb])


## PWA: lnGrpRecord(win,su,so).
static func grp_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var L: Dictionary = ln(sv)
	var results: Variant = L.get("groupResults")
	var names: Array = sv.d["mem"][sv.sr]
	var ui: int = names.find(sv.team)
	var opp0: String = ""
	var live: bool = Statistiche.ls_live(sv)
	for pr in sv.d["sched"][sv.round]:
		var a: String = names[pr[0]]
		var b: String = names[pr[1]]
		if pr[0] == ui:
			add_group_result(sv.d["tab"], a, b, su, so, results)
			sv.d["res"].append({"opp": b, "su": su, "so": so})
			opp0 = b
			ProvePotenziale.partita_ia(sv, b, a, su + so, sv.round, sv.d["sched"].size())
			if live:
				Statistiche.ls_match(sv, ctx, b, so)
		elif pr[1] == ui:
			add_group_result(sv.d["tab"], a, b, so, su, results)
			sv.d["res"].append({"opp": a, "su": su, "so": so})
			opp0 = a
			ProvePotenziale.partita_ia(sv, a, b, su + so, sv.round, sv.d["sched"].size())
			if live:
				Statistiche.ls_match(sv, ctx, a, so)
		else:
			var r: Array = Campionato.sim_power(sv, ctx, a, b)
			add_group_result(sv.d["tab"], a, b, r[0], r[1], results)
			ProvePotenziale.partita_ia(sv, a, b, r[0] + r[1], sv.round, sv.d["sched"].size())
			ProvePotenziale.partita_ia(sv, b, a, r[0] + r[1], sv.round, sv.d["sched"].size())
			if live:
				Statistiche.ls_match(sv, ctx, a, r[0])
				Statistiche.ls_match(sv, ctx, b, r[1])
	sv.d["round"] = sv.round + 1
	Campionato.league_advance(sv, ctx)
	var riv: Variant = sv.d.get("riv")
	Tifosi.fans_bump(sv, win, (1.5 if win else -1.0) if (Js.vero(riv) and opp0 == riv) else 0.0)
	var dby: String = Campionato.derby_after(sv, opp0, win)
	if sv.round == int(floorf(float(sv.d["sched"].size()) / 2.0)):
		VitaGiocatori.retire_check(sv, ctx, "mid")
		VitaGiocatori.league_ret_announce(sv, ctx)
		half(sv)
	skip_bye(sv, ctx)
	if sv.round >= sv.d["sched"].size():
		return grp_end(sv, ctx, dby)
	return "Giornata %d di %d conclusa: %d° nel girone. Prossima: %s.%s" % [sv.round, sv.d["sched"].size(), Campionato.my_rank(sv), GiroStagione.next_match(sv)["name"], dby]


## PWA: lnGrpEnd(dby). Fine dei gironi: classifiche e, se il livello ha fasi finali, il tabellone.
static func grp_end(sv: StatoCarriera, ctx: ContestoCarriera, dby: String) -> String:
	var L: Dictionary = ln(sv)
	var tr: Dictionary = tier_def(sv)
	var cp: Dictionary = comp(sv)
	Campionato.league_advance(sv, ctx)
	var ps: Array = cp["pools"]
	L["ord"] = []
	for i in ps.size():
		L["ord"].append(TabelleUsa.ranking(pool_tab(sv, i), ps[i]))
	var r: int = (L["ord"][L["pi"]] as Array).find(sv.team) + 1
	if (tr["fin"] as Array).is_empty():
		return close(sv, ctx, "Girone concluso al %d° posto.%s" % [r, dby])
	L["ph"] = "fin"
	L["F"] = fin_build(sv, tr["fin"], L["ord"], fin_tag(sv, tr), L.get("groupResults"))
	var t: String = fin_next(sv, ctx)
	return "Gironi conclusi: %d° posto%s. %s%s" % [r, " nel girone " + FormatiLeghe.pool_name(tr, int(L["pi"])) if ps.size() > 1 else "", t, dby]


# ---- fasi finali: tabelloni con classifica completa ----

## PWA: lnFinTag(tr).
static func fin_tag(sv: StatoCarriera, tr: Dictionary) -> String:
	return "Playoff" if tiers(sv)[0]["id"] == tr["id"] else "Promozione"


## PWA: lnMk(a,b). Una partita del tabellone [a, b, sa, sb, vincitore]; una squadra sola passa il turno.
static func mk(a: Variant, b: Variant) -> Array:
	if a == null and b == null:
		return [null, null, null, null, null]
	if a == null or b == null:
		return [a, b, null, null, b if a == null else a]
	return [a, b, null, null, null]


static func win_of(m: Array) -> Variant:
	return m[4]


## PWA: lnLos(m).
static func los_of(m: Array) -> Variant:
	if m[4] == null or m[0] == null or m[1] == null:
		return null
	return m[1] if m[4] == m[0] else m[0]


## PWA: lnPad(a,n).
static func pad(a: Array, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(a[i] if i < a.size() else null)
	return out


## PWA: lnLvInit(sp,pools,base,groupResults). Un livello di una fase finale: il primo turno.
static func lv_init(sp: Dictionary, ps: Array, base: int, group_results: Variant) -> Dictionary:
	var m: String = sp["m"]
	var A: Array = pad(ps[0] if ps.size() > 0 else [], 4 if ((m == "c8" or m == "x8") and ps.size() > 1) else maxi(2, ps[0].size()))
	var B: Array = pad(ps[1], A.size()) if ps.size() > 1 else pad([], A.size())
	var T: Array = []
	for p in ps:
		T.append_array(p)
	var lv: Dictionary = {"m": m, "base": base, "R": [], "order": null, "rounds": 0, "T": T}
	if m == "c8" and ps.size() == 1 and Js.vero(sp.get("seeded")):
		var S: Array = ps[0]
		lv["rounds"] = 3
		var r0: Array = []
		for i in 4:
			r0.append(mk(S[i], S[7 - i] if 7 - i < S.size() else null))
		lv["R"].append(r0)
	elif m == "c8" and ps.size() == 1:
		var S2: Array = pad(ps[0], 8)
		lv["rounds"] = 3
		lv["R"].append([mk(S2[0], S2[7]), mk(S2[3], S2[4]), mk(S2[1], S2[6]), mk(S2[2], S2[5])])   # girone unico: 1ª-8ª, 4ª-5ª, 2ª-7ª, 3ª-6ª
	elif m == "b6":
		var S3: Array = pad(ps[0], 6)
		lv["rounds"] = 3
		lv["R"].append([mk(S3[0], null), mk(S3[1], null), mk(S3[2], S3[5]), mk(S3[3], S3[4])])   # 1ª e 2ª dirette in semifinale
	elif m == "c8":
		lv["rounds"] = 3
		lv["R"].append([mk(A[0], B[3]), mk(A[3], B[0]), mk(A[1], B[2]), mk(B[1], A[2])])
	elif m == "x8":
		lv["rounds"] = 2
		lv["R"].append([mk(A[0], B[1]), mk(B[0], A[1]), mk(A[2], B[3]), mk(B[2], A[3])])
	elif m == "c4" or m == "k4":
		lv["rounds"] = 2
		lv["R"].append([mk(A[0], B[1]), mk(B[0], A[1])] if ps.size() > 1 else [mk(A[0], A[3]), mk(A[1], A[2])])
	elif m == "p":
		lv["rounds"] = 1
		var t: Array = ps[0]
		var R1: Array = []
		var k: int = 0
		while k < t.size():
			R1.append(mk(t[k], t[k + 1] if k + 1 < t.size() else null))
			k += 2
		lv["R"].append(R1)
	else:
		lv["tab"] = TabelleUsa.fresh_tab(T)
		if m == "cross":
			lv["sched"] = [[[0, 2], [1, 3]], [[3, 0], [2, 1]]]
			lv["carried"] = (group_results as Array).filter(func(r: Array) -> bool: return T.has(r[0]) and T.has(r[1]))
			for r in lv["carried"]:
				TabelleUsa.add_res(lv["tab"], r[0], r[1], r[2], r[3])
		else:
			lv["sched"] = PartiteMinime.grp_sched(T.size(), (T.size() - 1) * (int(sp["legs"]) if Js.vero(sp.get("legs")) else 1))
			if sp.get("legs") == 2:
				lv["doubleRound"] = true
		lv["rounds"] = lv["sched"].size()
		if lv["rounds"] != 0:
			lv["R"].append((lv["sched"][0] as Array).map(func(ij: Array) -> Array: return mk(T[ij[0]], T[ij[1]])))
		else:
			lv["order"] = T.duplicate()
	return lv


## PWA: lnFinBuild(fin,ord,tag,groupResults). Le fasi finali di un livello: un livello di tabellone per ogni voce di `fin`.
static func fin_build(sv: StatoCarriera, fin: Array, ord: Array, tag: Variant, group_results: Variant = null) -> Dictionary:
	var gr: Variant = group_results if group_results != null else []
	var F: Dictionary = {"lv": [], "rd": 0, "rounds": 0, "order": null, "done": false, "f0": int(fin[0]["f"]) if not fin.is_empty() else 1}
	var base: int = F["f0"]   # f0: prima posizione che entra nella fase (2 = la prima e' gia' promossa)
	for sp in fin:
		var ps: Array = []
		for o in ord:
			var s: Array = o.slice(int(sp["f"]) - 1, int(sp["t"]))
			if not s.is_empty():
				ps.append(s)
		if ps.is_empty():
			continue
		var lv: Dictionary = lv_init(sp, [ord[0].slice(int(sp["f"]) - 1, int(sp["t"]))] if sp["m"] == "p" else ps, base, gr)
		if Js.vero(sp.get("independent")):
			lv["independent"] = true
		if Js.vero(sp.get("tag")):
			lv["tag"] = sp["tag"]
		elif Js.vero(tag) and base == 1 and (sp["m"] == "c4" or sp["m"] == "b6"):
			lv["tag"] = tag
		F["lv"].append(lv)
		for p in ps:
			base += p.size()
	var mx: int = 0
	for l in F["lv"]:
		mx = maxi(mx, int(l["rounds"]))
	F["rounds"] = mx
	return F


## PWA: lnPlay(a,b,rec,independent). Una partita del tabellone: la tua (rec) o simulata.
## Le simulazioni del Lower pool UK hanno un seme proprio: i risultati del tabellone del titolo e l'economia delle carriere gia' qualificate non dipendono da queste gare.
static func play(sv: StatoCarriera, ctx: ContestoCarriera, a: String, b: String, rec: Variant, independent: bool) -> Array:
	if rec is Array and ((rec[0] == a and rec[1] == b) or (rec[0] == b and rec[1] == a)):
		return rec if rec[0] == a else [a, b, rec[3], rec[2], rec[4]]
	var salvato: Rng = ctx.rng
	if independent:
		ctx.rng = Rng.new(Js.hash_str("%s|lower|%d|%s|%s" % [Js.stringa(sv.d["seed"]), sv.season, a, b]))
	var r: Array = Campionato.sim_power(sv, ctx, a, b)
	ctx.rng = salvato
	return [a, b, r[0], r[1], a if r[0] > r[1] else b]


static func _sort_by_t(lst: Array, T: Array) -> Array:
	return Js.ordina_stabile(lst, func(a: String, b: String) -> float: return float(T.find(a) - T.find(b)))


## PWA: lnLvNext(lv,rd). Dopo un turno: prepara il successivo di un livello, oppure ne fissa la classifica.
static func lv_next(lv: Dictionary, rd: int) -> void:
	var R: Array = lv["R"][rd]
	var W: Array = R.map(win_of)
	var Lo: Array = R.map(los_of)
	var m: String = lv["m"]
	if rd + 1 >= lv["rounds"]:   # classifica del livello
		if m == "k4":   # finale (vincente e perdente), poi le due perdenti delle semifinali in ordine di classifica
			var sl: Array = _sort_by_t((lv["R"][0] as Array).map(los_of).filter(func(x: Variant) -> bool: return x != null), lv["T"])
			var o: Array = [win_of(R[0]), los_of(R[0])].filter(func(x: Variant) -> bool: return x != null)
			o.append_array(sl)
			lv["order"] = o
			return
		if m == "b6":   # finale, finale per il 3° posto, poi chi ha perso i quarti in ordine di classifica
			var o2: Array = [win_of(R[0]), los_of(R[0]), win_of(R[1]), los_of(R[1])].filter(func(x: Variant) -> bool: return x != null)
			o2.append_array(_sort_by_t((lv["R"][0] as Array).slice(2).map(los_of).filter(func(x: Variant) -> bool: return x != null), lv["T"]))
			lv["order"] = o2
			return
		if m == "c8" or m == "x8" or m == "c4" or m == "p":
			var o3: Array = []
			for mm in R:
				for x in [win_of(mm), los_of(mm)]:
					if x != null:
						o3.append(x)
			lv["order"] = o3
		else:
			lv["order"] = TabelleUsa.ranking(lv["tab"], lv["T"])
		return
	if m == "c8":
		if rd == 0:
			lv["R"].append([mk(W[0], W[3]), mk(W[1], W[2]), mk(Lo[0], Lo[3]), mk(Lo[1], Lo[2])])
		else:
			lv["R"].append([mk(W[0], W[1]), mk(Lo[0], Lo[1]), mk(W[2], W[3]), mk(Lo[2], Lo[3])])
	elif m == "b6":
		if rd == 0:
			lv["R"].append([mk(W[0], W[3]), mk(W[1], W[2])])
		else:
			lv["R"].append([mk(W[0], W[1]), mk(Lo[0], Lo[1])])
	elif m == "x8":
		lv["R"].append([mk(W[0], W[1]), mk(Lo[0], Lo[1]), mk(W[2], W[3]), mk(Lo[2], Lo[3])])
	elif m == "c4":
		lv["R"].append([mk(W[0], W[1]), mk(Lo[0], Lo[1])])
	elif m == "k4":
		lv["R"].append([mk(W[0], W[1])])
	else:
		lv["R"].append((lv["sched"][rd + 1] as Array).map(func(ij: Array) -> Array: return mk(lv["T"][ij[0]], lv["T"][ij[1]])))


## PWA: lnFinRoundF(F,rec). Gioca il turno in corso di tutti i livelli: la tua partita (rec) e le altre, simulate.
static func fin_round_f(sv: StatoCarriera, ctx: ContestoCarriera, F: Dictionary, rec: Variant) -> void:
	var rd: int = F["rd"]
	for lv in F["lv"]:
		if rd >= lv["rounds"]:
			continue
		var R: Array = lv["R"][rd]
		for k in R.size():
			var m: Array = R[k]
			if m[4] != null or m[0] == null or m[1] == null:
				continue
			R[k] = play(sv, ctx, m[0], m[1], rec, Js.vero(lv.get("independent")))
			if lv.get("tab") != null:
				TabelleUsa.add_res(lv["tab"], R[k][0], R[k][1], R[k][2], R[k][3])
		lv_next(lv, rd)
	F["rd"] = rd + 1
	if F["rd"] >= F["rounds"]:
		F["done"] = true
		var o: Array = []
		for l in F["lv"]:
			if l.get("order") != null:
				o.append_array(l["order"])
		F["order"] = o


## PWA: lnPlayoffAfterPools(F). I quattro pool tedeschi determinano il seeding dei due tabelloni di piazzamento.
static func playoff_after_pools(sv: StatoCarriera, F: Dictionary) -> Dictionary:
	if not F["done"] or F["lv"].is_empty() or F["lv"][0]["m"] != "cross":
		return F
	var bracket: Dictionary = fin_build(sv, [{"f": 1, "t": 8, "m": "c8", "seeded": true}, {"f": 9, "t": 16, "m": "c8", "seeded": true}], [F["order"]], null)
	bracket["pools"] = F["lv"]
	return bracket


## PWA: lnFinRound(rec).
static func fin_round(sv: StatoCarriera, ctx: ContestoCarriera, rec: Variant) -> void:
	var L: Dictionary = ln(sv)
	fin_round_f(sv, ctx, L["F"], rec)
	L["F"] = playoff_after_pools(sv, L["F"])


## PWA: lnFinUser(). La tua partita del turno: {opp, li, k} (null se non giochi).
static func fin_user(sv: StatoCarriera) -> Variant:
	var F: Dictionary = ln(sv)["F"]
	var rd: int = F["rd"]
	if rd >= F["rounds"]:
		return null
	for li in F["lv"].size():
		var lv: Dictionary = F["lv"][li]
		if rd >= lv["rounds"]:
			continue
		var R: Array = lv["R"][rd]
		for k in R.size():
			var m: Array = R[k]
			if m[4] == null and (m[0] == sv.team or m[1] == sv.team):
				return {"opp": m[1] if m[0] == sv.team else m[0], "li": li, "k": k}
	return null


## PWA: lnLvLabel(lv,rd,k). L'etichetta di una partita di un livello.
static func lv_label(lv: Dictionary, rd: int, k: int) -> String:
	var b: int = int(lv["base"])
	var pl: Callable = func(j: int) -> String: return "%d°-%d° posto" % [b + j, b + j + 1]
	var m: String = lv["m"]
	if m == "c8":
		if rd == 0:
			return "Quarti di finale"
		if rd == 1:
			return "Semifinale" if k < 2 else "Semifinale %d°-%d° posto" % [b + 4, b + 7]
		return "Finale " + pl.call(2 * k)
	if m == "x8":
		return "Turno incrociato" if rd == 0 else "Finale " + pl.call(2 * k)
	var tg: String = (str(lv["tag"]) + " · ") if Js.vero(lv.get("tag")) else ""   # Playoff (livello piu' alto) o Promozione
	if m == "b6":
		return tg + ("Quarti di finale" if rd == 0 else ("Semifinale" if rd == 1 else ("Finale per il 3° posto" if k != 0 else "Finale")))
	if m == "c4":
		return tg + ("Semifinale" if rd == 0 else ("Finale per il 3° posto" if k != 0 else "Finale"))
	if m == "k4":
		return ("Spareggio promozione" if b > 1 else "Playoff scudetto") + " · " + ("Semifinale" if rd == 0 else "Finale")
	if m == "p":
		return "Finale " + pl.call(2 * k)
	if Js.vero(lv.get("tag")):
		return "%s · partita %d di %d" % [lv["tag"], rd + 1, lv["rounds"]]
	return "Posti %d°-%d° · partita %d di %d" % [b, b + lv["T"].size() - 1, rd + 1, lv["rounds"]]


## PWA: lnLabel(). L'etichetta della tua partita di fase finale.
static func label(sv: StatoCarriera) -> String:
	var L: Variant = sv.d.get("ln")
	var po: Variant = sv.d.get("po")
	if not (L is Dictionary) or not (po is Dictionary) or L.get("F") == null:
		return "Fase finale"
	var lv: Variant = L["F"]["lv"][po["li"]] if int(po["li"]) < L["F"]["lv"].size() else null
	if lv == null:
		return "Fase finale"
	return lv_label(lv, int(po["round"]), int(po["k"]))


## PWA: lnFinNext(). Prepara la tua prossima partita delle fasi finali, simulando i turni in cui non giochi; se non ne hai piu' chiude la stagione.
static func fin_next(sv: StatoCarriera, ctx: ContestoCarriera) -> String:
	var L: Dictionary = ln(sv)
	while L["F"]["rd"] < L["F"]["rounds"]:
		var u: Variant = fin_user(sv)
		if u != null:
			var po: Variant = sv.d.get("po")
			sv.d["po"] = {"on": true, "kind": "ln", "round": L["F"]["rd"], "opp": u["opp"], "li": u["li"], "k": u["k"], "last": po["last"] if (po is Dictionary and Js.vero(po.get("last"))) else null}
			L["stage"] = maxi(int(L.get("stage", 0)), 1)
			return "%s: %s." % [label(sv), u["opp"]]
		fin_round(sv, ctx, null)
	return close(sv, ctx, "")


## PWA: lnFinRecord(win,su,so).
static func fin_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var po: Dictionary = sv.d["po"]
	var opp: String = po["opp"]
	var lab: String = label(sv)
	var rec: Array = [sv.team, opp, su, so, sv.team if win else opp]
	po["on"] = false
	po["last"] = {"opp": opp, "su": su, "so": so, "win": win, "label": lab}
	fin_round(sv, ctx, rec)
	return "%s: %s contro %s (%d–%d). %s" % [lab, "vittoria" if win else "sconfitta", opp, su, so, fin_next(sv, ctx)]


## PWA: lnClose(txt). Girone o fasi finali concluse: si chiude la stagione.
static func close(sv: StatoCarriera, ctx: ContestoCarriera, txt: String) -> String:
	sv.d["po"] = null
	ln(sv)["ph"] = "done"
	GiroStagione.end_season(sv, ctx)
	return (txt + " " if txt != "" else "") + str(sv.d["next"]["short"])
