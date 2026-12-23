class_name CarrieraLega
extends RefCounted
## Leghe europee: avvio della carriera e fine stagione. PWA: lnStartCareer, lnRepStart, lnOfferTeams (37-leghe/04-carriera-lega.js); lnRest, lnCompOrder, lnSimComp, lnTierOrder, lnMoves,
## lnRegroup, lnEndSeason (37-leghe/03-stagione-lega.js). Le regole della stagione stanno in `StagioneLega`. Il resto (rosa, mercato, allenamenti, economia, staff, progressione)
## e' lo stesso dell'Italia e degli USA. (lnObjective della PWA non e' mai chiamata: gli obiettivi passano da obj_ctx.)


## PWA: lnStartCareer(name,opt). Inizia una carriera in una lega europea con il club scelto. opt: {coach, slot, help, season, carry}.
static func start_career(nome: String, ctx: ContestoCarriera, opt: Dictionary = {}) -> StatoCarriera:
	var sv: StatoCarriera = StatoCarriera.new()
	var season: int = int(opt.get("season", 1))
	var B: Dictionary = FormatiLeghe.by()[nome]
	var lk: String = B["lk"]
	sv.d = {"v": StatoCarriera.SALVATAGGIO_V, "team": nome, "seed": int(floorf(ctx.rng.prossimo() * 1.0e9)), "sr": FormatiLeghe.key(lk, B["t"]), "lk": lk, "season": season, "event": "camp",
			"eu": {"s": season, "state": "on", "nat": null, "it": null, "cash": 0}, "help": bool(opt.get("help", false)), "mem": {}, "realAB": 1, "rv": 3, "realv": 2, "realAI": 1, "slot": int(opt.get("slot", 1))}
	sv.d["coach"] = Allenatore.norm(opt.get("coach"), func() -> float: return ctx.rng.prossimo())
	sv.d["start"] = "cuore"
	sv.d["ln"] = {"tier": B["t"], "T": null}
	var seed: String = Js.stringa(sv.d["seed"])
	var rost: Dictionary = {}
	for n in Mondo.ln_clubs(lk):
		if n != nome:
			rost[n] = RoseLega.ln_roster(n, seed, {}, season)
	sv.d["rost"] = rost
	sv.d["squad"] = RoseLega.ln_roster(nome, "preview|" + nome, {}, season).map(func(o: Dictionary) -> Dictionary: return AvvioCarriera.da_voce_roster(o))   # la tua rosa: quella del club, come per le avversarie
	RosaLinee.apply_surnames(sv)
	RicambioEstero.porta_a_oggi(sv, opt)
	GiroStagione.begin_season(sv, ctx)
	sv.d.merge(opt.get("carry", {}), true)   # se arrivi da un altro campionato: allenatore, storico e traguardi restano tuoi
	AvvioCarriera.career_init(sv, ctx)
	Notizie.news(sv, "Inizia la carriera con %s in %s. In panchina: %s." % [nome, Campionato.SERIES_NAME[sv.sr], Allenatore.nome(sv)])
	return sv


## PWA: lnRepStart(). Reputazione di partenza: i club piu' forti del paese partono con piu' reputazione (da 21 a 60).
static func rep_start(sv: StatoCarriera) -> int:
	var by: Dictionary = FormatiLeghe.by()
	var all: Array = (sv.d["rost"] as Dictionary).keys()
	all.append(sv.team)
	all = Js.ordina_stabile(all, func(a: String, b: String) -> float: return float(by[b]["p"]) - float(by[a]["p"]))
	var i: int = all.find(sv.team)
	return int(Js.arrotonda(20.0 + (1.0 - float(i) / float(maxi(1, all.size() - 1))) * 40.0))


## PWA: lnOfferTeams(). Offerte per i tuoi giocatori: dai club piu' forti della stessa lega.
static func offer_teams(sv: StatoCarriera) -> Array:
	var by: Dictionary = FormatiLeghe.by()
	var rost: Dictionary = sv.d.get("rost", {})
	var me: float = float(by[sv.team]["p"])
	var names: Array = FormatiLeghe.names()
	var libero: Callable = func(n: String) -> bool: return by[n]["lk"] == sv.d["lk"] and n != sv.team and rost.has(n) and Js.vero(rost[n]) and rost[n].size() < 22
	var up: Array = names.filter(func(n: String) -> bool: return by[n]["lk"] == sv.d["lk"] and n != sv.team and float(by[n]["p"]) > me and rost.has(n) and Js.vero(rost[n]) and rost[n].size() < 22)
	return up if not up.is_empty() else names.filter(libero)


## PWA: lnRest(ord,used). Le squadre fuori dalle fasi finali, per posizione nel girone (1ª A, 1ª B, 2ª A...).
static func rest(ord: Array, used: Dictionary) -> Array:
	var out: Array = []
	var mx: int = 0
	for o in ord:
		mx = maxi(mx, o.size())
	for r in mx:
		for o in ord:
			if r < o.size() and not used.has(o[r]):
				out.append(o[r])
	return out


## PWA: lnCompOrder(ord,F). La classifica completa di una competizione.
static func comp_order(ord: Array, F: Variant) -> Array:
	var pre: Array = []
	if F != null and int(F["f0"]) > 1 and ord.size() == 1:
		pre = (ord[0] as Array).slice(0, int(F["f0"]) - 1)   # chi non entra nelle fasi finali perche' gia' sopra (la prima promossa direttamente) sta davanti
	var head: Array = pre.duplicate()
	if F != null and F.get("order") != null:
		head.append_array(F["order"])
	var used: Dictionary = {}
	for n in head:
		used[n] = true
	head.append_array(rest(ord, used))
	return head


## PWA: lnSimComp(tr,comp). Simula una competizione intera: gironi, fasi finali, classifica.
static func sim_comp(sv: StatoCarriera, ctx: ContestoCarriera, tr: Dictionary, comp: Dictionary) -> Dictionary:
	var g: int = PartiteMinime.comp_min(tr, comp)
	var results: Array = []
	var ord: Array = []
	for p in comp["pools"]:
		var t: Dictionary = TabelleUsa.fresh_tab(p)
		var calendario: Array = PartiteMinime.grp_sched(p.size(), g)
		for giornata: int in calendario.size():
			for ij in calendario[giornata]:
				var a: String = p[ij[0]]
				var b: String = p[ij[1]]
				var r: Array = Campionato.sim_power(sv, ctx, a, b)
				StagioneLega.add_group_result(t, a, b, r[0], r[1], results)
				ProvePotenziale.partita_ia(sv, a, b, r[0] + r[1], giornata, calendario.size())
				ProvePotenziale.partita_ia(sv, b, a, r[0] + r[1], giornata, calendario.size())
		ord.append(TabelleUsa.ranking(t, p))
	var F: Variant = null
	if not (tr["fin"] as Array).is_empty():
		F = StagioneLega.fin_build(sv, tr["fin"], ord, StagioneLega.fin_tag(sv, tr), results)
		while not F["done"] and F["rd"] < F["rounds"]:
			StagioneLega.fin_round_f(sv, ctx, F, null)
			F = StagioneLega.playoff_after_pools(sv, F)
	return {"ord": ord, "F": F, "order": comp_order(ord, F)}


## PWA: lnTierOrder(tr,orders). Un solo elenco per livello: le prime di ogni competizione per prime, a parita' la piu' forte.
static func tier_order(sv: StatoCarriera, orders: Array) -> Array:
	if orders.size() == 1:
		return orders[0]
	var out: Array = []
	var mx: int = 0
	for o in orders:
		mx = maxi(mx, o.size())
	for r in mx:
		var col: Array = []
		for o in orders:
			if r < o.size():
				col.append(o[r])
		out.append_array(Js.ordina_stabile(col, func(a: String, b: String) -> float: return StagioneLega.lp(sv, b) - StagioneLega.lp(sv, a)))
	return out


## PWA: lnMoves(lk,tierOrders). La nuova composizione: le ultime n di un livello scambiano con le prime n del successivo.
static func moves(sv: StatoCarriera, lk: String, tier_orders: Dictionary) -> Dictionary:
	var d: Dictionary = FormatiLeghe.season_def(lk, sv.d["ln"].get("T") if sv.d.get("ln") is Dictionary else null)   # il formato della stagione che finisce
	var tiers: Array = d["tiers"]
	var mv: Array = d["mv"]
	var nm: Dictionary = {}
	for t in tiers:
		nm[t["id"]] = (tier_orders[t["id"]] as Array).duplicate()
	for i in tiers.size() - 1:
		var hi: String = tiers[i]["id"]
		var lo: String = tiers[i + 1]["id"]
		var n: int = mini(int(mv[i]), mini(int(floorf(float(tier_orders[hi].size()) / 2.0)), int(floorf(float(tier_orders[lo].size()) / 2.0))))
		var down: Array = (tier_orders[hi] as Array).slice(tier_orders[hi].size() - n) if n > 0 else []
		var up: Array = (tier_orders[lo] as Array).slice(0, n)
		nm[hi] = (nm[hi] as Array).filter(func(c: String) -> bool: return not down.has(c)) + up
		nm[lo] = (nm[lo] as Array).filter(func(c: String) -> bool: return not up.has(c)) + down
	return nm


## PWA: lnRegroup(lk,T,nm). Le competizioni separate (N2 francese, 2. Liga...) tengono i loro club; i nuovi arrivati vanno dove c'e' posto.
static func regroup(lk: String, T: Dictionary, nm: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for tr in FormatiLeghe.season_def(lk, T)["tiers"]:
		var old: Array = T[tr["id"]]
		var set_: Dictionary = {}
		for n in nm[tr["id"]]:
			set_[n] = true
		if int(tr["comps"]) <= 1:
			out[tr["id"]] = [{"id": old[0]["id"], "clubs": (nm[tr["id"]] as Array).duplicate()}]
			continue
		var comps: Array = old.map(func(c: Dictionary) -> Dictionary: return {"id": c["id"], "clubs": c["clubs"].filter(func(n: String) -> bool: return set_.has(n))})
		var placed: Dictionary = {}
		for c in comps:
			for n in c["clubs"]:
				placed[n] = true
		var target: Array = old.map(func(c: Dictionary) -> int: return c["clubs"].size())
		for n in nm[tr["id"]]:
			if not placed.has(n):
				var bi: int = 0
				var bd: int = -1000000000
				for i in comps.size():
					var dd: int = int(target[i]) - comps[i]["clubs"].size()
					if dd > bd:
						bd = dd
						bi = i
				comps[bi]["clubs"].append(n)
		out[tr["id"]] = comps
	return out


## PWA: LN_PRIZE(n).
static func ln_prize(n: float) -> int:
	return int(Js.arrotonda(n * 1.0))


## PWA: lnEndSeason(). Chiamata da endSeason: classifiche, simulazione delle altre competizioni, promozioni e retrocessioni, premi, reputazione, tifosi.
static func end_season(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var L: Dictionary = sv.d["ln"]
	var lk: String = str(sv.d["lk"])
	var tiers: Array = StagioneLega.tiers(sv)
	var tr: Dictionary = StagioneLega.tier_def(sv)
	var cp: Dictionary = StagioneLega.comp(sv)
	Dinamica.chal_eval(sv)   # la sfida della dirigenza si giudica prima dei premi
	var mine: Array = comp_order(L["ord"] if L.get("ord") != null else [(cp["pools"][L["pi"]] as Array).duplicate()], L.get("F"))
	var rank: int = mine.find(sv.team) + 1
	var n: int = mine.size()
	# tutte le altre competizioni (stesso livello e altri livelli) si giocano adesso
	var tier_orders: Dictionary = {}
	for t in tiers:
		var orders: Array = []
		var cs: Array = L["T"][t["id"]]
		for ci in cs.size():
			if t["id"] == L["tier"] and ci == int(L["ci"]):
				orders.append(mine)
			else:
				orders.append(sim_comp(sv, ctx, t, cs[ci])["order"])
		tier_orders[t["id"]] = tier_order(sv, orders)
	var nm: Dictionary = moves(sv, lk, tier_orders)
	var T2: Dictionary = regroup(lk, L["T"], nm)
	var n_tier: String = ""
	for t in tiers:
		if (nm[t["id"]] as Array).has(sv.team):
			n_tier = t["id"]
			break
	var ni: int = 0
	var ci_: int = 0
	for i in tiers.size():
		if tiers[i]["id"] == n_tier:
			ni = i
		if tiers[i]["id"] == L["tier"]:
			ci_ = i
	L["nT"] = T2
	L["nTier"] = n_tier
	var top: String = tiers[0]["id"]
	var champ: Variant = tier_orders[top][0]
	var tit: bool = L["tier"] == top and rank == 1 and (not mine.is_empty() and mine[0] == sv.team)
	var run: Variant = tier_orders[top][1] if tier_orders[top].size() > 1 else null
	var alb: Array = [{"s": sv.season, "champ": champ, "run": run, "lk": lk, "tier": top}]
	alb.append_array(sv.d.get("lnAlb", []))
	sv.d["lnAlb"] = alb.slice(0, 60)
	var short: String
	var de: String = FormatiLeghe.def(lk)["de"]
	if tit:
		short = "Siete %s %s!" % ["campionesse" if FormatiLeghe.donne(lk) else "campioni", de]
		if not RegolePwa.solo_pwa and lk in ["IW", "IM"]:   # nella PWA «Siete campionesse italiano femminile!»
			short = "Siete campionesse d’Italia!" if lk == "IW" else "Siete campioni d’Italia Mixed!"
	elif ni < ci_:
		short = "Promossi in %s!" % tiers[ni]["name"]
	elif ni > ci_:
		short = "Retrocessi in %s." % tiers[ni]["name"]
	else:
		short = "Restate in %s: %d° su %d." % [tr["name"], rank, n]
	# premio, obiettivo, reputazione e tifosi
	var prize: int = int(Js.arrotonda(float(ln_prize(float(maxi(1, n - rank + 1) * 3))) * float(Economia.SR_K[sv.sr])))
	var ok: bool = Obiettivi.obj_met(sv, rank, {"promoted": ni < ci_, "tit": tit})
	sv.d["cash"] = sv.cash + prize
	var obj_pay: int = Sponsor.sp_payout(sv, ok, tit and L["tier"] == top)
	sv.d["cash"] = sv.cash + obj_pay
	sv.d["lastRk"] = {"s": sv.season, "t": sv.team, "lk": sv.d["lk"], "sr": sv.sr, "rank": 1 if tit else rank, "n": n}   # per gli obiettivi della stagione dopo (objLast)
	var obj: Variant = sv.d.get("obj")
	if obj is Dictionary:
		if ok or obj_pay != 0:
			sv.d["rep"] = clampf(sv.rep + 3.0 + minf(4.0, maxf(0.0, float(obj["tgt"] - rank)) * 0.5), 0.0, 100.0)
		else:
			sv.d["rep"] = clampf(sv.rep - 5.0, 0.0, 100.0)
	if ni < ci_:
		sv.d["rep"] = clampf(sv.rep + 6.0, 0.0, 100.0)
		var nk: String = FormatiLeghe.key(lk, n_tier)
		var pp: int = Economia.promo_prize(nk)
		sv.d["cash"] = sv.cash + pp
		Notizie.news(sv, "Premio della lega per la promozione: +%d crediti per rinforzarvi in %s." % [pp, tiers[ni]["name"]])
	elif ni > ci_:
		sv.d["rep"] = clampf(sv.rep - 8.0, 0.0, 100.0)
	if tit:
		sv.d["rep"] = clampf(sv.rep + 6.0, 0.0, 100.0)
	Tifosi.fans_season(sv, rank, n_tier, str(L["tier"]))
	if tit:
		sv.d["fans"] = clampf(Tifosi.fans_of(sv) + 6.0, 0.0, 100.0)
	var eu: int = int(FormatiLeghe.def(lk).get("eu", 0))
	var eu_q: Array = []
	if L["tier"] == top and eu != 0:   # le prime eu dopo le fasi finali; la successiva puo' prendere il sedicesimo posto
		var primi: Array = mine.slice(0, eu)
		var quarta: Variant = mine[eu] if eu < mine.size() else null
		eu_q = ctx.eu_campo.call(sv, lk, primi, quarta) if ctx.eu_campo.is_valid() else primi
	var qual: bool = eu_q.has(sv.team)
	sv.d["done"] = true
	sv.d["po"] = null
	sv.d["poRes"] = null
	var nk2: String = FormatiLeghe.key(lk, n_tier)
	sv.d["next"] = {"mem": {nk2: []}, "sr": nk2, "rank": rank, "short": short, "qual": qual, "euQ": eu_q, "tit": tit, "champs": {lk: champ}, "po": null, "prize": prize, "objOk": obj_pay != 0, "objPay": obj_pay,
			"ln": {"tier": L["tier"], "n": n, "champ": champ, "nTier": n_tier}}
	Dinamica.season_end_dyn(sv, rank)   # sfida della dirigenza e obiettivi personali
	PremiStagione.season_awards(sv, ctx, rank, null)
	var hist: Array = sv.d.get("hist", [])
	if not hist.is_empty() and hist[0].get("season") == sv.season:
		hist[0]["ln"] = {"tier": L["tier"], "rank": rank, "n": n, "champ": champ}
	Traguardi.ach_check(sv)
	Notizie.news(sv, "Stagione %d conclusa: %s Premio di %d crediti%s." % [sv.season, short, prize, (", bonus dello sponsor (+%d)" % obj_pay if obj_pay != 0 else ", lo sponsor non paga il bonus") if obj is Dictionary else ""])
