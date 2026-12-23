class_name LegaIncrociata
extends RefCounted
## Offerte tra le leghe: lavoro e scambi di giocatori. PWA: crossLgOffer, crossLgTrade, crossLgTick, crossLgAnswer, switchLeague, clubLeagueTxt, tradeClubs, tradeRoster (35-usa/05-lega-incrociata.js).
## Chi gioca in una lega puo' ricevere offerte da tutte le altre, in ogni direzione:
## - OFFERTA DI LAVORO (`job`): a inizio stagione, se la carriera va bene, un club di un'altra lega ti vuole come allenatore. Accettando cambia la lega (nuovo club, nuova rosa); allenatore, storico,
##   trofei, traguardi e impostazioni restano tuoi; la reputazione scende un po'.
## - SCAMBIO (`trade`): ogni tanto un club propone un suo giocatore per uno tuo, di livello simile. Accettando i due si scambiano.
## Le offerte arrivano come Avvisi (act «job» / «trade») e scadono alla prossima partita.


## Ganci del contesto: offerte di lavoro e scambi (crossLgOffer, crossLgTick). Senza questo passo la carriera non riceve offerte (i test di parita' delle altre parti li tengono spenti, come la PWA di prova).
static func collega(ctx: ContestoCarriera) -> void:
	ctx.lega_offerta = Callable(LegaIncrociata, "offer")
	ctx.lega_tick = Callable(LegaIncrociata, "tick")


## PWA: clubLeagueTxt(n). Dove gioca un club (lega e Conference, o serie).
static func club_league_txt(n: String) -> String:
	var us: Variant = ClubUsa.team().get(n)
	if us != null:
		return "%s, %s" % [StagioneUsa.league_name(Mondo.club_lega(n)), StagioneUsa.conf_name(us["conf"])]
	var b: Variant = FormatiLeghe.by().get(n)
	if b != null:
		return str(Campionato.SERIES_NAME[FormatiLeghe.key(b["lk"], b["t"])])
	return str(Campionato.SERIES_NAME[Dati.italia()["team"][n]["series"]])


## PWA: abroadDrop(ro). Toglie da una rosa straniera chi e' gia' arrivato da noi.
static func abroad_drop(sv: StatoCarriera, ro: Array) -> Array:
	var ab: Array = sv.d.get("abroad", [])
	if ab.is_empty():
		return ro
	return ro.filter(func(o: Dictionary) -> bool: return not ab.has(o.get("full")))


## PWA: tradeClubs(). Altre leghe e club della tua lega (le loro rose sono quelle di adesso).
static func trade_clubs(sv: StatoCarriera) -> Array:
	var out: Array = Mondo.foreign_clubs(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	for n in rost:
		if n != sv.team and Js.vero(rost[n]) and rost[n].size() >= 8:
			out.append(n)
	return out


## PWA: tradeRoster(n,seed).
static func trade_roster(sv: StatoCarriera, n: String, seed_str: String) -> Array:
	var rost: Dictionary = sv.d.get("rost", {})
	if Mondo.club_lega(n) == Mondo.lg_now(sv) and rost.has(n) and Js.vero(rost[n]):
		return (rost[n] as Array).filter(func(o: Dictionary) -> bool: return not int(o.get("inj", 0)) and o.get("ret") != 1)
	return abroad_drop(sv, RicambioEstero.rosa(sv, n, Mondo.foreign_roster(n, seed_str, sv.season)))


## PWA: crossLgOffer(). A inizio stagione: l'offerta di lavoro di un club di un'altra lega.
static func offer(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var hist: Array = sv.d.get("hist", [])
	if hist.is_empty() or Js.vero(sv.d.get("job")) or (Js.vero(sv.d.get("jobLast")) and sv.season - int(sv.d["jobLast"]) < 3):
		return
	var h: Dictionary = hist[0]
	var good: bool = Js.vero(h.get("obj")) or int(h.get("rank", 0)) <= 2
	var nxt: Variant = sv.d.get("next")
	var tit: bool = nxt is Dictionary and bool(nxt.get("tit", false))
	var p: float = clampf(0.05 + (sv.rep - 40.0) / 250.0 + (0.1 if good else 0.0) + (0.15 if tit else 0.0), 0.03, 0.45)
	if ctx.rng.prossimo() > p:
		return
	var me: float = Mondo.club_lvl(sv.team)
	var pool: Array = Mondo.foreign_clubs(sv).filter(func(n: String) -> bool:
		var l: float = Mondo.club_lvl(n)
		return l >= me - 0.2 and l <= me + 0.35)
	if pool.is_empty():
		return
	var club: String = pool[int(floorf(ctx.rng.prossimo() * pool.size()))]
	var lk: String = Mondo.club_lega(club)
	sv.d["job"] = {"club": club, "lk": lk, "season": sv.season, "round": sv.round}
	sv.d["jobLast"] = sv.season
	Notizie.alert_add(sv, "club", "%s (%s) vuole %s come nuovo allenatore. Accettare significa lasciare %s: la rosa resta lì, tu riparti con un altro club e un’altra lega. L’offerta vale fino alla prossima partita." % [club, club_league_txt(club), Allenatore.nome(sv), sv.team], {"act": "job"})


## PWA: crossLgTrade(). Uno scambio usa un solo tiro della carriera, anche quando cambia il numero di club.
static func trade(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if Js.vero(sv.d.get("trade")) or Js.vero(sv.d.get("job")) or sv.event != "camp" or sv.d.get("done", false) or sv.squad.size() <= RosaLinee.SQ_MIN + 1:
		return
	var random: Rng = Rng.new(int(floorf(ctx.rng.prossimo() * 4294967296.0)))
	var pick: Callable = func(lista: Array) -> Variant:
		var i: int = int(floorf(random.prossimo() * lista.size()))   # il tiro si consuma anche con la lista vuota, come nella PWA
		return lista[i] if i < lista.size() else null
	var liv: float = Forza.squad_level(sv)
	var mine: Variant = pick.call(sv.squad.filter(func(p: Dictionary) -> bool: return not int(p.get("inj", 0)) and p.get("ret") != 1 and p["age"] <= 33 and Overall.ovr(p) >= liv - 14.0))
	if mine == null:
		return
	var clubs: Array = trade_clubs(sv)
	var i: int = clubs.size() - 1
	while i > 0:
		var j: int = int(floorf(random.prossimo() * float(i + 1)))
		var t: String = clubs[i]
		clubs[i] = clubs[j]
		clubs[j] = t
		i -= 1
	for club in clubs.slice(0, 6):
		var ro: Array = trade_roster(sv, club, "%s|x|%d|%d" % [Js.stringa(sv.d.get("seed")), sv.season, sv.int0("played")])
		var cand: Variant = pick.call(ro.filter(func(o: Dictionary) -> bool: return absf(Overall.ovr_x(o) - float(Overall.ovr(mine))) <= 4.0 and not sv.squad.any(func(p: Dictionary) -> bool: return p["full"] == o["full"])))
		if cand == null:
			continue
		sv.d["trade"] = {"club": club, "mine": mine["full"], "theirs": cand, "season": sv.season, "round": sv.round}
		Notizie.alert_add(sv, "club", "%s (%s) propone uno scambio: %s (%d anni, Overall %d, %s) per %s (Overall %d). L’offerta vale fino alla prossima partita." % [club, club_league_txt(club), cand.get("label") if cand.get("label") else cand.get("n"), cand["age"], int(Js.arrotonda(Overall.ovr_x(cand))), Overall.POS_NAME[Overall.pos_of(cand)], Notizie.pname(mine), Overall.ovr(mine)], {"act": "trade", "full": mine["full"]})
		return


## PWA: crossLgTick(). Dopo ogni partita: scadenza delle offerte e, ogni tanto, una proposta di scambio.
static func tick(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	for k in ["job", "trade"]:
		var o: Variant = sv.d.get(k)
		if o is Dictionary and (o["season"] != sv.season or sv.round > int(o["round"]) or sv.d.get("done", false)):
			for a in sv.d.get("alerts", []):
				if a.get("act") == k and not Js.vero(a.get("done")):
					a["done"] = 1
					a["res"] = "Offerta scaduta."
					break
			sv.d[k] = null
	if not Js.vero(sv.d.get("trade")) and ctx.rng.prossimo() < 0.05:
		trade(sv, ctx)


## PWA: crossLgAnswer(a,d). La risposta a un'offerta: ritorna {msg, sv} (sv e' lo stato nuovo se si cambia lega, altrimenti lo stesso).
static func answer(sv: StatoCarriera, ctx: ContestoCarriera, act: String, yes: bool) -> Dictionary:
	if act == "job":
		var j: Variant = sv.d.get("job")
		sv.d["job"] = null
		if not (j is Dictionary):
			return {"msg": "L’offerta non è più valida.", "sv": sv}
		if not yes:
			return {"msg": "Hai rifiutato %s: resti a %s." % [j["club"], sv.team], "sv": sv}
		return switch_league(sv, ctx, j["club"], false)
	var t: Variant = sv.d.get("trade")
	sv.d["trade"] = null
	if not (t is Dictionary):
		return {"msg": "L’offerta non è più valida.", "sv": sv}
	var i: int = RosaLinee.by_full(sv, str(t["mine"]))
	if i < 0:
		return {"msg": "Il giocatore non c’è più: scambio saltato.", "sv": sv}
	var p: Dictionary = sv.squad[i]
	if not yes:
		return {"msg": "Scambio rifiutato: %s resta." % Notizie.pname(p), "sv": sv}
	var rost: Dictionary = sv.d.get("rost", {})
	var own: bool = Mondo.club_lega(t["club"]) == Mondo.lg_now(sv) and rost.has(t["club"]) and Js.vero(rost[t["club"]])
	var ex_i: int = -1
	if own:
		for k in rost[t["club"]].size():
			if rost[t["club"]][k]["full"] == t["theirs"]["full"]:
				ex_i = k
				break
	if own and ex_i < 0:
		return {"msg": "Il giocatore non è più in quel club: scambio saltato.", "sv": sv}
	VitaGiocatori.keep_former(sv, p)
	var rec: Dictionary = (t["theirs"] as Dictionary).duplicate(true)
	rec["sk"] = 1
	rec["cond"] = 100
	rec["car"] = null
	rec.erase("ss")
	rec.erase("cs")
	if own:
		var mio: Dictionary = p.duplicate(true)   # il tuo giocatore passa nella loro rosa: lo ritroverai da avversario
		mio["car"] = null
		for k in ["ret", "mood", "idle", "prom"]:
			mio.erase(k)
		rost[t["club"]][ex_i] = mio
	else:
		CampionatoIA.abroad_add(sv, rec)
	var lO: Array = sv.d.get("lineO", [])
	var lD: Array = sv.d.get("lineD", [])
	sv.d["squad"] = sv.squad.filter(func(o: Dictionary) -> bool: return o["full"] != p["full"])
	GiocatoriGenerati.aggiungi_a_rosa(sv, AvvioCarriera.da_voce_roster(rec))
	sv.d["lineO"] = lO
	sv.d["lineD"] = lD
	RosaLinee.fix_lines(sv)
	sv.d["chem"] = maxf(0.0, sv.chem - 3.0)
	var nome_nuovo: String = str(rec.get("label") if rec.get("label") else rec.get("n"))
	Notizie.news(sv, "Scambio con %s: %s parte, arriva %s." % [t["club"], Notizie.pname(p), nome_nuovo])
	return {"msg": "Scambio fatto: %s passa a %s, arriva %s." % [Notizie.pname(p), t["club"], nome_nuovo], "sv": sv}


## PWA: switchLeague(club,fired). Cambio di lega: accetti l'offerta di un club dell'altra lega (fired: esonerato, la reputazione scende di piu').
## Ritorna {msg, sv}: sv e' la carriera nuova (la PWA sostituisce lo stato globale).
static func switch_league(sv: StatoCarriera, ctx: ContestoCarriera, club: String, fired: bool) -> Dictionary:
	var vecchio: String = sv.team
	var s: int = sv.season
	var carry: Dictionary = {}
	for k in ["hist", "hof", "troph", "ach", "alb", "usAlb", "lnAlb", "rec", "tips", "diff", "diffMin", "dynP", "dynGare", "dynVinte", "dynScarto", "len", "autoSub", "played", "jobLast"]:   # diffMin: solo app (CarrieraApp.cambia_difficolta)
		if sv.d.has(k):
			carry[k] = sv.d[k]
	carry["rep"] = int(Js.arrotonda(sv.rep * (0.65 if fired else 0.85)))
	var nuovo: StatoCarriera = AvvioCarriera.inizia(club, ctx, {"coach": sv.d.get("coach"), "season": s, "carry": carry, "slot": sv.d.get("slot", 1), "help": sv.d.get("help", false), "mondo": RicambioEstero.eredita(sv)})
	if s > 1 and RegolePwa.solo_pwa:   # PWA: le rose nuove sono quelle di inizio carriera e invecchiano soltanto (nell'app le porta a oggi l'avvio: RicambioEstero.porta_a_oggi)
		for n in nuovo.d["rost"]:
			for y in range(1, s):
				for o in nuovo.d["rost"][n]:
					Progressione.age_player(ctx.rng, o)
		for y in range(1, s):
			for o in nuovo.squad:
				Progressione.age_player(ctx.rng, o)
		RosaLinee.fix_lines(nuovo)
	var lg: String = Mondo.lg_name(Mondo.lg_now(nuovo))
	Notizie.news(nuovo, ("Esonerato da %s: riparti da %s (%s)." % [vecchio, club, lg]) if fired else ("Lasci %s e accetti %s (%s)." % [vecchio, club, lg]))
	return {"msg": "Benvenuto a %s: da ora alleni nel %s." % [club, lg], "sv": nuovo}
