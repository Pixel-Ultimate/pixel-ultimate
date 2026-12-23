class_name GiroStagione
extends RefCounted
## Il ciclo di una stagione di carriera: partita dopo partita, playoff, fine stagione e stagione nuova. PWA: nextMatch, simPower, beginSeason, poBegin, poRecord (30-carriera/22-playoff.js), endSeason, agePlayers,
## newSeason, recordResult, totalRounds (30-carriera/03-calendario-stagione.js), offTrainSessions (30-carriera/28-allenamenti-fuori-stagione.js), fatShare (10-sim/12-allenamenti-rose.js).
## Solo il campionato italiano. Ganci del contesto (vuoti = spenti): `mercato` (buildMarket), `eu_campo` (euField), `eu_blocca` (euBeforeNewSeason), `salva` (persist). L'EUCF non c'e' ancora (M9):
## una partita europea non si registra qui; starsRetire (i giocatori internazionali che smettono) arriva con il mercato.

const T16_MAX_GAMES: int = 7


static func total_rounds(sv: StatoCarriera) -> int:
	return (sv.d["sched"] as Array).size()


## PWA: nextMatch(). L'avversaria della prossima partita: {name, roster, label} (null se il campionato e' chiuso).
static func next_match(sv: StatoCarriera) -> Variant:
	var rost: Dictionary = sv.d.get("rost", {})
	var po: Variant = sv.d.get("po")
	if sv.event == "camp" and po is Dictionary and po.get("on"):
		return {"name": po["opp"], "roster": rost.get(po["opp"]), "label": Playoff.label(sv)}
	if sv.event == "eu":
		return Eucf.eu_opponent(sv)
	if sv.event == "camp":
		if sv.d.get("done", false):
			return null
		if Mondo.is_us(sv) and StagioneUsa.cross_pending(sv):
			return StagioneUsa.cross_match(sv)   # USA: interregionale
		var names: Array = sv.d["mem"][sv.sr]
		var ui: int = names.find(sv.team)
		var pr: Array = []
		for m in sv.d["sched"][sv.round]:
			if m[0] == ui or m[1] == ui:
				pr = m
				break
		var on: String = names[pr[1] if pr[0] == ui else pr[0]]
		return {"name": on, "roster": rost.get(on), "label": "Giornata %d di %d%s" % [sv.round + 1, total_rounds(sv), " · Derby" if on == sv.d.get("riv") else ""]}
	return null


## PWA: euGamesPlayed(). Le partite europee giocate nell'edizione (anche per le edizioni salvate senza il contatore).
static func eu_games_played(sv: StatoCarriera) -> int:
	if sv.d.get("seu") != null:
		return int(sv.d["seu"])
	var eu: Variant = sv.d.get("eu")
	var N: Variant = eu.get("nat") if eu is Dictionary else null
	if not (N is Dictionary):
		return 0
	var p: int = Torneo16.pool_of(N, sv.team)
	if p < 0:
		return 0
	var tab: Dictionary = N["tabs"][p][sv.team]
	var n: int = int(tab["w"]) + int(tab["l"])
	for turno in N["ko"]:
		for m in turno:
			if Js.vero(m[4]) and [m[0], m[1]].has(sv.team):
				n += 1
	return n


## PWA: fatShare(p,tot). La quota di punti giocati in una partita (per la fatica).
static func fat_share(p: Dictionary, tot: int) -> float:
	var m: Variant = p.get("m")
	if not (m is Dictionary):
		return 0.0
	if m.get("sh") != null:
		return float(m["sh"])
	return minf(1.0, float(int(m.get("pts", 0))) / maxf(1.0, float(tot)))


## PWA: beginSeason(). Calendario nuovo, tabella a zero, le altre serie, statistiche del girone, gerarchie di inizio stagione, obiettivo e sponsor.
static func begin_season(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if Mondo.is_ln(sv):
		StagioneLega.prep_season(sv)   # leghe europee: promozioni e retrocessioni, gironi, il tuo girone
	var names: Array = sv.d["mem"][sv.sr]
	sv.d["sched"] = Calendario.round_robin(names.size())
	sv.d["round"] = 0
	sv.d["tab"] = TabelleUsa.fresh_tab(names) if (Mondo.is_us(sv) or Mondo.is_ln(sv)) else Calendario.fresh_tab(names)
	sv.d["res"] = []
	sv.d["done"] = false
	sv.d["next"] = null
	sv.d["sgp"] = 0
	sv.d["seu"] = 0
	sv.d["sellN"] = 0
	Contratti.assegna_iniziali(sv)
	Contratti.avvisa(sv, false)
	Campionato.league_begin(sv, ctx)
	if sv.d.get("rost") != null:
		Statistiche.ls_season_start(sv)
		sv.d["expOrd"] = Js.ordina_stabile(names.duplicate(), func(a: String, b: String) -> float: return Forza.team_pow(sv, b) - Forza.team_pow(sv, a))
	if sv.d.get("cash") != null:
		Obiettivi.set_objective(sv, ctx)
		for p in sv.squad:
			var c: Variant = p.get("car")
			if c is Dictionary:   # chi non ha mai giocato non ha statistiche: niente da riportare
				c["yrs"] = int(c.get("yrs", 0)) + (1 if c["ss"]["mp"] > 0 else 0)
				c["ls"] = c["ss"]
				c["ss"] = {"mp": 0, "g": 0, "a": 0, "b": 0}


## PWA: poBegin(). Fine delle giornate: se sei nella zona playoff parte il tabellone, altrimenti si chiude la stagione.
static func po_begin(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var names: Array = sv.d["mem"][sv.sr]
	var order: Dictionary = {sv.sr: Calendario.ranking(sv.d["tab"], names)}
	var z: Variant = Playoff.zone(sv.sr, order)
	if z == null or not (z["teams"] as Array).has(sv.team):
		end_season(sv, ctx)
		return
	var t: Array = z["teams"]
	var me: int = t.find(sv.team)
	var mi: int = 0 if (me == 0 or me == 3) else 1
	var pair: Array = [t[0], t[3]] if mi == 0 else [t[1], t[2]]
	var other: Array = [t[1], t[2]] if mi == 0 else [t[0], t[3]]
	var opp: String = pair[1] if pair[0] == sv.team else pair[0]
	sv.d["po"] = {"on": true, "kind": z["kind"], "teams": t, "round": 0, "mi": mi, "opp": opp, "other": Playoff.play(sv, ctx, other[0], other[1]), "semi": [null, null], "fin": null, "last": null, "need": ""}
	sv.d["poRes"] = null
	Notizie.news(sv, "%s: %dª in classifica, la semifinale è contro %s." % [Playoff.PO_NAME[z["kind"]], me + (1 if z["kind"] == "tit" else 2), opp])


## PWA: poRecord(win,su,so). Il risultato di una tua partita di playoff (giocata o simulata); ritorna il messaggio.
static func po_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var po: Dictionary = sv.d["po"]
	var opp: String = po["opp"]
	var rec: Array = [sv.team, opp, su, so, sv.team if win else opp]
	po["last"] = {"opp": opp, "su": su, "so": so, "win": win, "label": Playoff.PO_RD[po["round"]]}
	if po["round"] == 0:
		po["semi"][po["mi"]] = rec
		po["semi"][1 - po["mi"]] = po["other"]
		if win:
			po["round"] = 1
			po["opp"] = po["other"][4]
			return "Semifinale vinta contro %s: finale %s contro %s." % [opp, "per lo scudetto" if po["kind"] == "tit" else "per la promozione", po["opp"]]
		if po["kind"] == "tit":
			po["round"] = 2
			po["opp"] = Playoff.loser(po["other"])
			return "Semifinale persa contro %s: finale per il 3° posto contro %s. Chi vince va all’EUCF." % [opp, po["opp"]]
		po["on"] = false
		sv.d["poRes"] = Playoff.sim_final(sv, ctx, po["semi"], po["kind"], po["teams"])
		end_season(sv, ctx)
		return "Semifinale persa contro %s: %s. Stagione conclusa: %d° posto. %s" % [opp, "lo scudetto sfuma" if po["kind"] == "tit" else "niente promozione tramite spareggio", sv.d["next"]["rank"], sv.d["next"]["short"]]
	po["on"] = false
	if po["round"] == 2:
		sv.d["poRes"] = Playoff.sim_final(sv, ctx, po["semi"], po["kind"], po["teams"], rec)
		end_season(sv, ctx)
		return "Finale per il 3° posto %s contro %s: %s dopo i playoff. %s" % ["vinta" if win else "persa", opp, "terzi" if win else "quarti", sv.d["next"]["short"]]
	var f: Array = rec
	sv.d["poRes"] = {"kind": po["kind"], "teams": po["teams"], "semi": po["semi"], "fin": f, "win": f[4], "runner": Playoff.loser(f),
			"third": Playoff.play(sv, ctx, Playoff.loser(po["semi"][0]), Playoff.loser(po["semi"][1])) if po["kind"] == "tit" else null}
	if win:
		sv.d["po"]["wasFinal"] = true
	end_season(sv, ctx)
	if win:
		return "%s %s" % ["Siete campioni d’Italia!" if po["kind"] == "tit" else "Spareggio vinto: siete promossi!", sv.d["next"]["short"]]
	return "Finale persa contro %s. Stagione conclusa: %d° posto. %s" % [opp, sv.d["next"]["rank"], sv.d["next"]["short"]]


## PWA: endSeason(). Fine stagione: le altre serie finiscono, promozioni e retrocessioni, premi, reputazione, tifosi, premi individuali, traguardi.
static func end_season(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if Mondo.is_us(sv):
		CarrieraUsa.end_season(sv, ctx)   # campionato USA
		return
	if Mondo.is_ln(sv):
		CarrieraLega.end_season(sv, ctx)   # leghe europee
		return
	var order: Dictionary = {}
	Campionato.league_advance(sv, ctx)
	var lg: Variant = sv.d.get("lg")
	var mem: Dictionary = sv.d["mem"]
	for sr in Campionato.SERIE:
		if sr == sv.sr:
			order[sr] = Calendario.ranking(sv.d["tab"], mem[sr])
		elif lg is Dictionary and lg.has(sr) and lg[sr]["round"] >= lg[sr]["sched"].size():
			order[sr] = Calendario.ranking(lg[sr]["tab"], mem[sr])
		else:
			order[sr] = Campionato.sim_season_order(sv, ctx, mem[sr])
	var res: Dictionary = {}
	for sr in Campionato.SERIE:
		res[sr] = Playoff.resolve(sv, ctx, sr, order)
	Campionato.league_end_stories(sv, order, res)
	var rank: int = (order[sv.sr] as Array).find(sv.team) + 1
	var P: int = Campionato.PROMO
	var nm: Dictionary = {}
	var up_b: Array = [order["B"][0], res["B"]["win"] if res["B"] != null else order["B"][1]]
	var up_c: Array = [order["C"][0], res["C"]["win"] if res["C"] != null else order["C"][1]]
	var dn_a: Array = (order["A"] as Array).slice(-P)
	var dn_b: Array = (order["B"] as Array).slice(-P)
	nm["A"] = (order["A"] as Array).filter(func(t: String) -> bool: return not dn_a.has(t)) + up_b
	nm["B"] = (order["B"] as Array).filter(func(t: String) -> bool: return not up_b.has(t) and not dn_b.has(t)) + dn_a + up_c
	nm["C"] = (order["C"] as Array).filter(func(t: String) -> bool: return not up_c.has(t)) + dn_b
	var champ_a: String = res["A"]["win"] if res["A"] != null else order["A"][0]
	var tit: bool = (champ_a == sv.team) if sv.sr == "A" else rank == 1
	if res["A"] != null:
		var a: Dictionary = res["A"]
		var alb: Array = [{"s": sv.season, "champ": a["win"], "run": a["runner"], "sc": [a["fin"][2], a["fin"][3]], "ft": [a["fin"][2], a["fin"][3]] if a["fin"][4] == a["fin"][0] else [a["fin"][3], a["fin"][2]]}]
		alb.append_array(sv.d.get("alb", []))
		sv.d["alb"] = alb.slice(0, 60)
	var nsr: String = sv.sr
	for sr in Campionato.SERIE:
		if (nm[sr] as Array).has(sv.team):
			nsr = sr
	var short: String
	if tit and sv.sr == "A":
		short = "Siete campioni d’Italia!"
	elif nsr < sv.sr:
		short = "Promossi in %s!" % Campionato.SERIES_NAME[nsr]
	elif nsr > sv.sr:
		short = "Retrocessi in %s." % Campionato.SERIES_NAME[nsr]
	else:
		short = "Restate in %s." % Campionato.SERIES_NAME[nsr]
	var ta: Variant = res["A"].get("third") if res["A"] != null else null
	var po_a: Array = []
	if res["A"] != null:
		po_a = [res["A"]["win"], res["A"]["runner"]]
		if ta != null:
			po_a.append(ta[4])
			po_a.append(Playoff.loser(ta))
	var ord_a: Array = po_a + (order["A"] as Array).filter(func(t: String) -> bool: return not po_a.has(t))
	var eu_q: Array = []
	if sv.sr == "A":
		eu_q = ctx.eu_campo.call(sv, "IT", ord_a.slice(0, 3), ord_a[3] if ord_a.size() > 3 else null) if ctx.eu_campo.is_valid() else ord_a.slice(0, 3)
	var qual: bool = eu_q.has(sv.team)
	Dinamica.chal_eval(sv)
	sv.d["done"] = true
	var champs: Dictionary = {"A": champ_a, "B": order["B"][0], "C": order["C"][0]}
	sv.d["next"] = {"euQ": eu_q, "mem": nm, "sr": nsr, "rank": rank, "short": short, "qual": qual, "tit": tit, "champs": champs, "po": res.get(sv.sr)}
	sv.d["po"] = null
	sv.d["poRes"] = null
	var n: int = (mem[sv.sr] as Array).size()
	var prize: int = int(Js.arrotonda(float(n - rank + 1) * 3.0 * float(Economia.SR_K[sv.sr])))
	sv.cash += prize
	sv.d["lastRk"] = {"s": sv.season, "t": sv.team, "lk": sv.d.get("lk"), "sr": sv.sr, "rank": 1 if tit else rank, "n": n}
	var ok: bool = Obiettivi.obj_met(sv, rank, {"promoted": nsr < sv.sr, "tit": tit})
	var obj_pay: int = Sponsor.sp_payout(sv, ok, tit)
	sv.cash += obj_pay
	var obj: Variant = sv.d.get("obj")
	if obj is Dictionary:
		if ok or obj_pay != 0:
			sv.rep = clampf(sv.rep + 3.0 + minf(4.0, maxf(0.0, float(obj["tgt"] - rank)) * 0.5), 0.0, 100.0)
		else:
			sv.rep = clampf(sv.rep - 5.0, 0.0, 100.0)
	if nsr < sv.sr:
		sv.rep = clampf(sv.rep + 6.0, 0.0, 100.0)
		var pp: int = Economia.promo_prize(nsr)
		sv.cash += pp
		sv.d["next"]["promoP"] = pp
		Notizie.news(sv, "Premio della lega per la promozione: +%d crediti per rinforzarvi in %s." % [pp, Campionato.SERIES_NAME[nsr]])
	elif nsr > sv.sr:
		sv.rep = clampf(sv.rep - 8.0, 0.0, 100.0)
	if tit and sv.sr == "A":
		sv.rep = clampf(sv.rep + 6.0, 0.0, 100.0)
	Tifosi.fans_season(sv, 1 if (tit and sv.sr == "A") else rank, nsr, sv.sr)
	sv.d["next"]["prize"] = prize
	sv.d["next"]["objOk"] = obj_pay != 0
	sv.d["next"]["objPay"] = obj_pay
	Dinamica.season_end_dyn(sv, rank)
	PremiStagione.season_awards(sv, ctx, rank, order)
	Traguardi.ach_check(sv)
	var bonus: String
	if obj is Dictionary:
		bonus = (", bonus dello sponsor (+%d)" % obj_pay) if obj_pay != 0 else ", lo sponsor non paga il bonus"
	else:
		bonus = ""
	Notizie.news(sv, "Stagione %d conclusa al %d° posto: premio di %d crediti%s." % [sv.season, rank, prize, bonus])


## PWA: offTrainSessions(). Quante sedute estive spettano: le date libere dopo l'eliminazione.
static func off_train_sessions(sv: StatoCarriera) -> int:
	if sv.d.get("sgp") == null:
		return 0
	var nxt: Variant = sv.d.get("next")
	var finals: int
	if Mondo.is_us(sv):
		var U: Dictionary = sv.d["us"]
		var pin: Variant = U["pin"].get(U["cf"]) if U.get("pin") != null else null
		var direct: bool = U.get("fin") != null and (U["fin"][U["cf"]] as Array).slice(0, int(pin["d"]) if (pin != null and Js.vero(pin["d"])) else 0).has(sv.team)
		var bye: bool = U.get("nat") != null and U["nat"].get("ord") != null and (U["nat"]["ord"] as Array).any(func(pool: Array) -> bool: return pool[0] == sv.team)
		finals = T16_MAX_GAMES - (1 if bye else 0) + (1 if (pin != null and not (pin["m"] as Array).is_empty() and not direct) else 0)
	elif Mondo.is_ln(sv):
		var fin: Array = StagioneLega.tier_def(sv)["fin"]
		var promoted_directly_l: bool = not fin.is_empty() and int(fin[0]["f"]) > 1 and nxt is Dictionary and nxt.get("rank") == 1
		finals = 0 if promoted_directly_l else int(StagioneLega.fin_build(sv, fin, StagioneLega.comp(sv)["pools"], null)["rounds"])
	else:
		var promoted_directly: bool = sv.sr != "A" and nxt is Dictionary and nxt.get("rank") == 1
		finals = 2 if (not promoted_directly and Playoff.zone(sv.sr, {sv.sr: sv.d["mem"][sv.sr]}) != null) else 0
	var domestic: int = maxi(FuoriStagione.SEASON_MIN, Stagione.regular_games(sv) + finals)
	var eu_n: Variant = sv.d["eu"].get("nat") if sv.d.get("eu") is Dictionary else null
	var eu_bye: bool = eu_n is Dictionary and eu_n.get("ord") is Array and (eu_n["ord"] as Array).any(func(pool: Array) -> bool: return pool[0] == sv.team)   # offGroupBye: prima del girone, diretta ai quarti
	var europe: int = (T16_MAX_GAMES - (1 if eu_bye else 0)) if Potenziali.eu_tier(sv) else 0
	var missed: int = maxi(0, domestic - sv.int0("sgp")) + maxi(0, europe - sv.int0("seu"))
	var played: int = sv.int0("played")
	return FuoriStagione.sess_for(sv, played + missed) - FuoriStagione.sess_for(sv, played)


## PWA: newSeason(). Passa alla stagione nuova (false se non si puo' ancora).
static func new_season(sv: StatoCarriera, ctx: ContestoCarriera) -> bool:
	var nxt: Variant = sv.d.get("next")
	if not sv.d.get("done", false) or not (nxt is Dictionary) or (ctx.eu_blocca.is_valid() and ctx.eu_blocca.call(sv)):
		return false
	var sessions: int = off_train_sessions(sv)
	for p: Dictionary in sv.squad:
		if ProvePotenziale.valuta(p, sv.season):
			Notizie.alert_add(sv, "up", "%s ha mostrato di poter crescere più del previsto." % Notizie.pname(p), {"full": p["full"]})
	sv.d["season"] = sv.season + 1
	VitaGiocatori.retire_own(sv)
	Contratti.fine_stagione(sv)
	Contratti.completa_rosa(sv, ctx)
	FuoriStagione.season_ready(sv)
	var before_summer: Dictionary = {}
	for p in sv.squad:
		before_summer[p["full"]] = Overall.ovr_x(p)
	FuoriStagione.off_train(sv, ctx, sessions)
	if Mondo.is_ln(sv):
		StagioneLega.upgrade_format(sv)
	sv.d["mem"] = nxt["mem"]
	sv.d["sr"] = nxt["sr"]
	sv.d["euUnlocked"] = false
	sv.d["eu"] = {"s": sv.season, "state": "on", "nat": null, "it": nxt.get("euQ"), "cash": 0}
	sv.d["event"] = "camp"
	Staff.year(sv)
	Traguardi.ach_check(sv)
	for p in sv.squad:
		var h: Array = p.get("hist", [])
		h.append([sv.season - 1, Overall.ovr(p)])
		if h.size() > 14:
			h.pop_front()
		p["hist"] = h
	var was: Dictionary = {}
	for p in sv.squad:
		was[p["full"]] = Overall.ovr(p)
	CampionatoIA.age_players(sv, ctx)
	CampionatoIA.fa_year(sv, ctx)
	Potenziali.pot_news(sv)
	for p in sv.squad:
		p["sk"] = mini(3, int(p.get("sk", 0)) + 1)
	VitaGiocatori.summer_changes(sv, ctx, was)
	CampionatoIA.evolve_league(sv, ctx)
	var aim: Array = MercatoIA.ai_market(sv, ctx)
	sv.chem = clampf(50.0 + (sv.chem - 50.0) * 0.6, 0.0, 100.0)
	sv.mor = clampf(60.0 + (sv.mor - 60.0) * 0.5, 0.0, 100.0)
	Ambizione.aggiorna(sv)
	begin_season(sv, ctx)
	if ctx.mercato.is_valid():
		ctx.mercato.call(sv, ctx)
	Campionato.pick_rival(sv, ctx)
	MercatoIA.ai_market_news(sv, aim)
	Dinamica.season_start_dyn(sv, ctx)
	FuoriStagione.off_train_mail(sv, before_summer, sessions)
	Tendenza.osserva_rosa(sv)   # l'estate (eta', preparazione) conta come una partita nella freccia di tendenza
	Bilancio.wage_warn(sv, ctx)
	VitaGiocatori.retire_check(sv, ctx, "start")
	ctx.salva_ora()
	return true


## PWA: recordResult(win,su,so). Il risultato di una tua partita: tabella, soldi, fatica, infortuni, umore, mercato, traguardi. Ritorna il messaggio.
static func record_result(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int, salva: bool = true) -> String:
	sv.d["susp"] = null
	var msg: String = ""
	sv.d["played"] = sv.int0("played") + 1
	var inc_pre: Dictionary = EconomiaPartita.match_money(sv, ctx, win, next_match(sv))
	if sv.event == "camp":
		sv.d["sgp"] = sv.int0("sgp") + 1
	elif sv.event == "eu":
		sv.d["seu"] = eu_games_played(sv) + 1
	var xm: bool = Mondo.is_us(sv) and sv.event == "camp" and StagioneUsa.cross_pending(sv)   # interregionale USA: conta come le altre (conti, allenamento, eventi) ma non per la Conference e non fa girare il mercato
	var po: Variant = sv.d.get("po")
	if Mondo.is_us(sv) and sv.event == "camp":
		Tifosi.fans_bump(sv, win, 1.0 if win else 0.0)
		msg = StagioneUsa.record(sv, ctx, win, su, so)   # campionato USA: stagione regolare, Play-in, Nationals
	elif Mondo.is_ln(sv) and sv.event == "camp":
		Tifosi.fans_bump(sv, win, 1.0 if win else 0.0)
		msg = StagioneLega.record(sv, ctx, win, su, so)   # leghe europee: gironi e fasi finali
	elif sv.event == "camp" and po is Dictionary and po.get("on"):
		Tifosi.fans_bump(sv, win, 1.0 if win else 0.0)
		msg = po_record(sv, ctx, win, su, so)
	elif sv.event == "camp":
		var names: Array = sv.d["mem"][sv.sr]
		var ui: int = names.find(sv.team)
		var opp0: String = ""
		var live: bool = Statistiche.ls_live(sv)
		for pair in sv.d["sched"][sv.round]:
			var a: String = names[pair[0]]
			var b: String = names[pair[1]]
			if pair[0] == ui:
				Calendario.add_res(sv.d["tab"], a, b, su, so)
				sv.d["res"].append({"opp": b, "su": su, "so": so})
				opp0 = b
				ProvePotenziale.partita_ia(sv, b, a, su + so, sv.round, sv.d["sched"].size())
				if live:
					Statistiche.ls_match(sv, ctx, b, so)
			elif pair[1] == ui:
				Calendario.add_res(sv.d["tab"], a, b, so, su)
				sv.d["res"].append({"opp": a, "su": su, "so": so})
				opp0 = a
				ProvePotenziale.partita_ia(sv, a, b, su + so, sv.round, sv.d["sched"].size())
				if live:
					Statistiche.ls_match(sv, ctx, a, so)
			else:
				var r: Array = Campionato.sim_power(sv, ctx, a, b)
				Calendario.add_res(sv.d["tab"], a, b, r[0], r[1])
				ProvePotenziale.partita_ia(sv, a, b, r[0] + r[1], sv.round, sv.d["sched"].size())
				ProvePotenziale.partita_ia(sv, b, a, r[0] + r[1], sv.round, sv.d["sched"].size())
				if live:
					Statistiche.ls_match(sv, ctx, a, r[0])
					Statistiche.ls_match(sv, ctx, b, r[1])
		sv.d["round"] = sv.round + 1
		Campionato.league_advance(sv, ctx)
		var riv: Variant = sv.d.get("riv")
		Tifosi.fans_bump(sv, win, (1.5 if win else -1.0) if (riv and opp0 == riv) else 0.0)
		var dby: String = Campionato.derby_after(sv, opp0, win)
		if sv.round == int(floorf(total_rounds(sv) / 2.0)):
			VitaGiocatori.retire_check(sv, ctx, "mid")
			VitaGiocatori.league_ret_announce(sv, ctx)
			Campionato.league_half(sv)
		if sv.round >= total_rounds(sv):
			po_begin(sv, ctx)
			var po2: Variant = sv.d.get("po")
			if po2 is Dictionary and po2.get("on"):
				msg = "Stagione regolare conclusa: %d° posto. %s: semifinale contro %s.%s" % [Campionato.my_rank(sv), Playoff.PO_NAME[po2["kind"]], po2["opp"], dby]
			else:
				msg = "Stagione %d conclusa: %d° posto. %s%s" % [sv.season, sv.d["next"]["rank"], sv.d["next"]["short"], dby]
		else:
			msg = "Giornata %d di %d conclusa: %d° in classifica. Prossima: %s.%s" % [sv.round, total_rounds(sv), Campionato.my_rank(sv), next_match(sv)["name"], dby]
	else:
		Tifosi.fans_bump(sv, win, 1.0 if win else 0.0)   # anche la coppa europea muove i tifosi
		msg = Eucf.eu_record(sv, ctx, win, su, so)   # EUCF: gironi, prequarti, quarti, semifinali, finale
	for p in sv.squad:
		p["tr"] = false
		if p.get("injNew"):
			var days: int = int(p["inj"])
			var big: bool = days >= 5
			p["inj"] = Staff.injury_stop(sv, days)
			var shield: int = int(ceilf(days / 2.0))
			if sv.int0("fisShield") > 0 and p["inj"] > shield:
				p["inj"] = shield
				sv.d["fisShield"] = sv.int0("fisShield") - 1
			if big:
				p["injC"] = int(p.get("injC", 0)) + 1
				p["injBig"] = 1
			Notizie.alert_add(sv, "inj", "%s si è infortunat%s%s: %d %s di stop." % [Notizie.pname(p), Notizie.oa(p), " in modo serio" if big else "", p["inj"], "partite" if p["inj"] > 1 else "partita"], {"full": p["full"]})
		elif int(p.get("inj", 0)) > 0:
			p["inj"] = int(p["inj"]) - 1
			if p["inj"] == 0:
				if p.get("abs"):
					p["abs"] = 0
				else:
					VitaGiocatori.healed(sv, ctx, p)
		p["injNew"] = false
		p["hang"] = 0
	sv.d["tTeam"] = false
	sv.cash += inc_pre["net"]
	sv.d["lastInc"] = inc_pre["net"]
	sv.d["lastWage"] = inc_pre["wage"]
	sv.d["lastUp"] = inc_pre["up"] + inc_pre["stf"]
	EconomiaPartita.econ_after_match(sv, ctx, inc_pre)
	Forza.spogliatoio_dopo_partita(sv, win)
	for p in sv.squad:
		var sh: float = fat_share(p, su + so)
		var cond: float = 100.0 if p.get("cond") == null else float(p["cond"])
		p["cond"] = clampf(cond - (2.0 * sh * maxf(5.0, 12.0 - float(p["s"]["res"]) * 0.06) if sh > 0.0 else 0.0) + 10.0 + float(Economia.fac_recovery(sv)) + float(Staff.phys_recovery(sv)), 0.0, 100.0)
	VitaGiocatori.life_after_match(sv, ctx)
	Dinamica.dyn_after_match(sv, ctx)
	var po3: Variant = sv.d.get("po")
	if sv.event == "camp" and not sv.d.get("done", false) and not (po3 is Dictionary and po3.get("on")) and sv.round % 5 == 0 and not xm:
		if ctx.mercato.is_valid():
			ctx.mercato.call(sv, ctx)
	Traguardi.ach_check(sv)
	if salva:
		ctx.salva_ora()
	return msg
