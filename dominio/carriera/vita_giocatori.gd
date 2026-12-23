class_name VitaGiocatori
extends RefCounted
## La vita dei giocatori: ritiro, infortuni seri, minutaggio e umore, offerte, sbalzi d'estate. PWA: retBase, retAnchor, retScore, aiRetScore, retireCheck, stayCost, retPersuade, leagueRetAnnounce, healed,
## leaveSquad, lifeAfterMatch, offerAnswer, unhappyAnswer, summerChanges, retireOwn (30-carriera/09-vita-giocatori.js); keepFormer, sellPlayer (30-carriera/06-mercato-internazionali.js).
## Non portati qui: starLimit e starsRetire (dipendono dall'elenco STARS dei giocatori internazionali, tappa del mercato). Il mescolamento dei campi di healed e summerChanges usa
## Js.ordina_v8, che rifa gli stessi confronti di V8 con un comparatore casuale. Chi lascia la squadra esce dalla lista: l'`id` di un giocatore e' la sua posizione.


# Solo app: un buon giocatore che e' titolare in una squadra del computer (almeno al livello della rosa) smette un anno dopo; chi non gioca smette come prima (docs/DIFFERENZE-NOTE.md).
const RITIRO_IA_RINVIO: float = 1.0


static func _chiave(x: Dictionary) -> String:
	for k in ["full", "name", "n"]:
		if x.get(k):
			return str(x[k])
	return ""


## PWA: retBase(x). L'eta' base di soglia del ritiro (33-39).
static func ret_base(x: Dictionary) -> int:
	return 33 + Js.hash_str("rit|" + Identita.seme(_chiave(x))) % 7


## PWA: retAnchor(x). Mai prima dell'eta' a cui gia' giocava: chi a 45 anni gioca ancora non smette domani.
static func ret_anchor(x: Dictionary) -> int:
	if x.get("ra") == null:
		x["ra"] = maxi(ret_base(x), int(x["age"]) + 1 + Js.hash_str("ra|" + Identita.seme(_chiave(x))) % 4)
	return int(x["ra"])


## PWA: retScore(p). Sopra zero: e' il momento in cui pensa di smettere.
static func ret_score(sv: StatoCarriera, p: Dictionary) -> float:
	var c: Variant = p.get("car")
	var rel: float = Overall.ovr_x(p) - Forza.squad_level(sv)
	var sched: Variant = sv.d.get("sched")
	var tot: int = sched.size() if sched is Array else 15
	var half: bool = sv.event == "camp" and sv.round >= int(floorf(tot / 2.0))
	var st: Variant = null
	if c is Dictionary:
		st = c["ss"] if half else c.get("ls")
	var share: float = 0.5
	if st is Dictionary:
		share = float(st["mp"]) / maxf(1.0, float(sv.round if half else tot))
	var thr: float = float(ret_anchor(p)) + clampf(rel / 3.0, -2.5, 3.0) + (2.0 if p.get("trait") == "iron" else 0.0) + (1.0 if share >= 0.7 else (-1.5 if share <= 0.25 else 0.0)) - float(int(p.get("injC", 0))) * 0.7 + clampf((sv.mor - 60.0) / 40.0, -0.7, 0.7)
	if st is Dictionary and st["mp"] >= 4 and float(st["g"] * 2 + st["a"] * 2 + st["b"] * 3) / float(st["mp"]) >= 3.2:
		thr += 1.0
	return float(p["age"]) - maxf(30.0, thr)


## PWA: aiRetScore(o,pw,starter). Il punteggio di ritiro di un giocatore del computer.
static func ai_ret_score(o: Dictionary, pw: float, starter: bool) -> float:
	var rinvio: float = RITIRO_IA_RINVIO if not RegolePwa.solo_pwa and starter and Overall.ovr_x(o) >= pw else 0.0
	return float(o["age"]) - maxf(30.0, float(ret_anchor(o)) + clampf((Overall.ovr_x(o) - pw) / 3.0, -2.5, 3.0) + (2.0 if o.get("trait") == "iron" else 0.0) + (0.7 if starter else -1.2) + rinvio)


## PWA: retireCheck(when). A inizio e a meta' stagione: chi ci sta pensando lo fa sapere, chi ha deciso lo annuncia.
static func retire_check(sv: StatoCarriera, ctx: ContestoCarriera, when: String) -> void:
	var n: int = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("ret", 0)) == 1).size()
	var ord: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return ret_score(sv, b) - ret_score(sv, a))
	for p in ord:
		if int(p.get("ret", 0)) == 1 or p.get("retHold") == sv.season:
			continue
		var sc: float = ret_score(sv, p)
		if sc > 0.0 and n < 3 and ctx.rng.prossimo() < clampf(0.3 + sc * 0.3, 0.0, 0.97):
			p["ret"] = 1
			n += 1
			Notizie.alert_add(sv, "ret", "%s (%d anni, Overall %d) ha annunciato che questa sarà la sua ultima stagione." % [Notizie.pname(p), p["age"], Overall.ovr(p)], {"full": p["full"], "act": "stay"})
		elif when == "start" and sc > -1.5 and not p.get("rw"):
			p["rw"] = 1
			Notizie.alert_add(sv, "ret", "%s (%d anni) comincia a pensare al ritiro: se gioca poco o cala, potrebbe smettere già a fine stagione." % [Notizie.pname(p), p["age"]], {"full": p["full"]})


## PWA: stayCost(p). Il premio di permanenza.
static func stay_cost(p: Dictionary) -> int:
	return int(Js.arrotonda(Economia.wage_of(p) * 0.5)) + 5


## PWA: retPersuade(p). Un solo tentativo: piu' facile se rende ancora e se l'ambiente e' buono. Ritorna {ok, again?, txt}.
static func ret_persuade(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary) -> Dictionary:
	var cost: int = stay_cost(p)
	if sv.cash < cost:
		return {"ok": false, "again": true, "txt": "Servono %d crediti per il premio di permanenza." % cost}
	var sc: float = ret_score(sv, p)
	var ch: float = clampf(0.6 - sc * 0.18 + (0.15 if Overall.ovr_x(p) >= Forza.squad_level(sv) else 0.0) + (sv.mor - 60.0) / 200.0, 0.08, 0.92)
	if ctx.rng.prossimo() < ch:
		sv.cash -= cost
		p["ret"] = 0
		p["retHold"] = sv.season + 1
		Notizie.news(sv, "%s ci ripensa: giocherà un’altra stagione." % Notizie.pname(p))
		return {"ok": true, "txt": "%s ci ripensa: resta ancora una stagione (premio di %d crediti)." % [Notizie.pname(p), cost]}
	return {"ok": false, "txt": "%s ringrazia ma ha deciso: a fine stagione smette." % Notizie.pname(p)}


## PWA: leagueRetAnnounce(). Anche nelle altre squadre del tuo campionato i titolari piu' anziani annunciano l'addio.
static func league_ret_announce(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var out: Array = []
	var rost: Dictionary = sv.d.get("rost", {})
	for n in sv.d["mem"][sv.sr]:
		if n == sv.team:
			continue
		var ro: Array = rost.get(n, [])
		var pw: float = Potenza.roster_level(ro) if not ro.is_empty() else 0.0
		var top: Array = Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, 7)
		for o in top:
			if not o.get("ret") and ai_ret_score(o, pw, true) > 0.5 and ctx.rng.prossimo() < 0.6:
				o["ret"] = 1
				out.append("%s (%s, %d anni)" % [o.get("label") if o.get("label") else o.get("n"), n, o["age"]])
	if not out.is_empty():
		Notizie.news(sv, "Annunciano il ritiro a fine stagione: %s%s." % [", ".join(out.slice(0, 4)), " e altri" if out.size() > 4 else ""])


## PWA: healed(p). Rientro da un infortunio; dopo uno stop lungo si puo' perdere un po' di smalto.
static func healed(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary) -> void:
	var extra: String = ""
	if p.get("injBig"):
		p["injBig"] = 0
		var ks: Array = Js.ordina_v8(["vel", "sca", "agi", "sal"], func(_a: String, _b: String) -> float: return ctx.rng.prossimo() - 0.5).slice(0, 2)
		var loss: Array = []
		for k in ks:
			var d: int = 1 + (1 if ctx.rng.prossimo() < 0.4 else 0)
			p["s"][k] = maxi(25, int(p["s"][k]) - d)
			loss.append("%s −%d" % [Overall.LBL[k], d])
		extra = " Lo stop lungo ha lasciato il segno: %s." % ", ".join(loss)
	Notizie.alert_add(sv, "ok", "%s è guarit%s ed è di nuovo disponibile.%s" % [Notizie.pname(p), Notizie.oa(p), extra], {"full": p["full"]})


## PWA: leaveSquad(list). Chi se ne va esce dalla rosa; le linee si sistemano.
static func leave_squad(sv: StatoCarriera, fulls: Array) -> void:
	if fulls.is_empty():
		return
	sv.d["squad"] = sv.squad.filter(func(o: Dictionary) -> bool: return not fulls.has(o["full"]))
	for o in sv.squad:
		RosaLinee.normalizza_scheda(o)
	RosaLinee.apply_surnames(sv)
	RosaLinee.fix_lines(sv)


## PWA: keepFormer(p). Chi lascia la squadra (ceduto o ritirato) resta nelle classifiche di sempre del club.
static func keep_former(sv: StatoCarriera, p: Dictionary) -> void:
	var c: Variant = p.get("car")
	if not (c is Dictionary) or not c.get("mp"):
		return
	var f: Array = sv.d.get("former", [])
	f.append({"name": str(p.get("label") if p.get("label") else (p.get("name") if p.get("name") else p.get("n"))) + (" «%s»" % p["nick"] if p.get("nick") else ""), "mp": c["mp"], "g": c["g"], "a": c["a"], "b": c["b"], "aw": (p.get("aw", []) as Array).size()})
	if f.size() > 80:
		f = Js.ordina_stabile(f, func(a: Dictionary, b: Dictionary) -> float: return float((b["g"] + b["a"] + b["b"]) - (a["g"] + a["a"] + a["b"]))).slice(0, 80)
	sv.d["former"] = f


## PWA: sellPlayer(id). La cessione immediata.
static func sell_player(sv: StatoCarriera, id: int) -> bool:
	if id < 0 or id >= sv.squad.size() or sv.squad.size() <= RosaLinee.SQ_MIN:
		return false
	var p: Dictionary = sv.squad[id]
	keep_former(sv, p)
	var v: int = Economia.sell_value(sv, p)
	sv.cash += v
	sv.d["sellN"] = sv.int0("sellN") + 1
	leave_squad(sv, [p["full"]])
	Forza.cambia_chem(sv, -2.0)
	Notizie.news(sv, "Ceduto %s per %d crediti." % [p.get("label") if p.get("label") else p.get("name"), v])
	return true


## PWA: lifeAfterMatch(). Dopo ogni partita: minutaggio e umore, offerte di altre squadre.
static func life_after_match(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	AzioniGiocatore.talk_cool(sv)
	var offer: Variant = sv.d.get("offer")
	if offer is Dictionary and sv.round > offer["round"]:
		for a in sv.d.get("alerts", []):
			if a.get("act") == "offer" and not a.get("done") and a.get("full") == offer["full"]:
				a["done"] = 1
				a["res"] = "Offerta scaduta."
				break
		sv.d["offer"] = null
	var ref: float = Forza.squad_level(sv)
	var gone: Array = []
	var scontenti: Array = []   # chi comincia a lamentarsi in questa giornata: un avviso solo per tutti
	for p in sv.squad:
		var m: Variant = p.get("m")
		if m is Dictionary and m.get("pts", 0) > 0:
			if p.get("mood"):
				Notizie.alert_add(sv, "mood", "%s è tornat%s in campo e ha ritrovato il sorriso." % [Notizie.pname(p), Notizie.oa(p)], {"full": p["full"], "seen": true})
			p["idle"] = 0
			p["mood"] = 0
			p["prom"] = 0
			continue
		if int(p.get("inj", 0)) != 0:
			continue
		p["idle"] = int(p.get("idle", 0)) + 1
		if not (Overall.ovr_x(p) >= ref - 5.0 and p["age"] < 34 and int(p.get("ret", 0)) != 1):
			continue
		var mood: int = int(p.get("mood", 0))
		if p["idle"] >= 6 and mood == 0:
			p["mood"] = 1
			if not RegolePwa.solo_pwa:
				scontenti.append(p)
				continue
			Notizie.alert_add(sv, "mood", "%s (Overall %d) non gioca da %d partite ed è scontent%s: inserisci il nome in una linea o finirà per chiedere la cessione." % [Notizie.pname(p), Overall.ovr(p), p["idle"], Notizie.oa(p)], {"full": p["full"], "imp": true})
		elif p["idle"] >= 10 and mood == 1:
			if p.get("prom") and sv.squad.size() - gone.size() > RosaLinee.SQ_MIN:
				gone.append(p)
			elif not p.get("prom"):
				p["mood"] = 2
				Notizie.alert_add(sv, "mood", "%s chiede di essere cedut%s: non gioca da %d partite." % [Notizie.pname(p), Notizie.oa(p), p["idle"]], {"full": p["full"], "act": "unhappy"})
		elif p["idle"] >= 14 and mood == 2 and sv.squad.size() - gone.size() > RosaLinee.SQ_MIN:
			gone.append(p)
	_avviso_panchina(sv, scontenti)
	if sv.squad.any(func(p: Dictionary) -> bool: return int(p.get("mood", 0)) == 2):
		sv.mor = clampf(sv.mor - 1.0, 0.0, 100.0)
	for p in gone:
		keep_former(sv, p)
		sv.mor = clampf(sv.mor - 4.0, 0.0, 100.0)
		Notizie.alert_add(sv, "bye", "%s ha lasciato la squadra senza indennizzo: non trovava spazio%s." % [Notizie.pname(p), " nonostante la promessa" if p.get("prom") else ""])
	leave_squad(sv, gone.map(func(p: Dictionary) -> String: return p["full"]))
	# offerte: ogni tanto una squadra di serie superiore (o della Serie A) chiede uno dei tuoi migliori
	if sv.event == "camp" and not sv.d.get("done", false) and not (sv.d.get("offer") is Dictionary) and sv.squad.size() > RosaLinee.SQ_MIN + 1 and ctx.rng.prossimo() < 0.07:
		var c: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0 and int(p.get("ret", 0)) != 1 and p["age"] <= 31 and p.get("car") is Dictionary and p["car"]["ss"]["mp"] >= 3)
		c = Js.ordina_stabile(c, func(a: Dictionary, b: Dictionary) -> float: return float(Statistiche.season_score(b["car"]) - Statistiche.season_score(a["car"]))).slice(0, 4)
		var up: String = "B" if sv.sr == "C" else "A"
		var rost: Dictionary = sv.d.get("rost", {})
		var teams: Array = (CarrieraUsa.offer_teams(sv) if Mondo.is_us(sv) else (CarrieraLega.offer_teams(sv) if Mondo.is_ln(sv) else sv.d["mem"][up])).filter(func(n: String) -> bool: return n != sv.team and rost.has(n) and rost[n].size() < 22)
		if not c.is_empty() and not teams.is_empty():
			var p: Dictionary = c[int(floorf(ctx.rng.prossimo() * c.size()))]
			var team: String = teams[int(floorf(ctx.rng.prossimo() * teams.size()))]
			var price: int = int(Js.arrotonda(Economia.price_of(p) * 1.35)) + 5
			sv.d["offer"] = {"full": p["full"], "team": team, "price": price, "round": sv.round}
			Notizie.alert_add(sv, "off", "%s (%s) offre %d crediti per %s (Overall %d). L’offerta vale fino alla prossima partita." % [team, StagioneUsa.conf_name(StagioneUsa.conf_of(team)) if Mondo.is_us(sv) else (Campionato.SERIES_NAME[FormatiLeghe.key(sv.d["lk"], FormatiLeghe.by()[team]["t"])] if Mondo.is_ln(sv) else Campionato.SERIES_NAME[up]), price, Notizie.pname(p), Overall.ovr(p)], {"full": p["full"], "act": "offer", "data": {"team": team, "price": price}})


## Solo app: chi comincia a lamentarsi perche' non gioca. Uno solo: il suo avviso, con parole diverse da un giocatore all'altro; piu' d'uno nella stessa giornata: un avviso unico con tutti i nomi.
## Chi si era gia' lamentato in questa stagione ha un promemoria breve, senza finestra: la notizia si legge nella posta. Le conseguenze (umore, richiesta di cessione) restano per tutti quelle di prima.
static func _avviso_panchina(sv: StatoCarriera, chi: Array) -> void:
	if chi.is_empty():
		return
	var nuovi: Array = chi.filter(func(p: Dictionary) -> bool: return int(p.get("lagS", 0)) != sv.season)
	for p in chi:
		p["lagS"] = sv.season
	if chi.size() > 1:
		var nomi: String = ", ".join(chi.map(func(p: Dictionary) -> String: return "%s (%d)" % [Notizie.pname(p), Overall.ovr(p)]))
		Notizie.alert_add(sv, "mood", "Vogliono più spazio: %s. Non giocano da %d partite. Fai ruotare le linee o qualcuno chiederà la cessione." % [nomi, chi[0]["idle"]], {"full": chi[0]["full"], "imp": not nuovi.is_empty()})
		return
	var p: Dictionary = chi[0]
	if nuovi.is_empty():
		Notizie.alert_add(sv, "mood", "%s è di nuovo in panchina da %d partite e l’umore scende." % [Notizie.pname(p), p["idle"]], {"full": p["full"]})
		return
	var dati: Array = [Notizie.pname(p), Overall.ovr(p), p["idle"]]
	var testo: String
	match Js.hash_str("panchina|%s|%d" % [Identita.seme(str(p["full"])), sv.season]) % 3:
		0: testo = "%s (Overall %d) non gioca da %d partite ed è scontent%s: inserisci il nome in una linea o finirà per chiedere la cessione." % (dati + [Notizie.oa(p)])
		1: testo = "%s (Overall %d) è in panchina da %d partite e comincia a innervosirsi: serve qualche punto in campo, o chiederà la cessione." % dati
		_: testo = "%s (Overall %d) vuole più spazio dopo %d partite senza giocare. Basta un posto in una linea." % dati
	Notizie.alert_add(sv, "mood", testo, {"full": p["full"], "imp": true})


## PWA: offerAnswer(yes). La risposta a un'offerta di un altro club.
static func offer_answer(sv: StatoCarriera, ctx: ContestoCarriera, yes: bool) -> String:
	var of: Variant = sv.d.get("offer")
	var i: int = RosaLinee.by_full(sv, str(of["full"])) if of is Dictionary else -1
	sv.d["offer"] = null
	if not (of is Dictionary) or i < 0:
		return "L’offerta non è più valida."
	var p: Dictionary = sv.squad[i]
	var rost: Dictionary = sv.d.get("rost", {})
	if yes:
		if sv.squad.size() <= RosaLinee.SQ_MIN:
			return "La rosa è al minimo: non puoi cedere nessuno."
		sv.cash += of["price"]
		keep_former(sv, p)
		var rec: Dictionary = p.duplicate(true)
		if rost.has(of["team"]):
			rec["car"] = null
			for k in ["ret", "mood", "idle", "prom"]:
				rec.erase(k)
			rost[of["team"]].append(rec)   # lo ritroverai da avversario
		leave_squad(sv, [p["full"]])
		Forza.cambia_chem(sv, -3.0)
		Notizie.news(sv, "%s passa a %s per %d crediti." % [Notizie.pname(p), of["team"], of["price"]])
		return "Affare fatto: %s passa a %s per %d crediti." % [Notizie.pname(p), of["team"], of["price"]]
	var t: Variant = Dati.italia()["team"].get(of["team"])
	if t != null and t["series"] < sv.sr and p["age"] < 29 and ctx.rng.prossimo() < 0.3:
		p["mood"] = 1
		p["idle"] = maxi(int(p.get("idle", 0)), 4)
		Notizie.alert_add(sv, "mood", "%s ci è rimast%s male per il no a %s: vuole sentirsi importante." % [Notizie.pname(p), Notizie.oa(p), of["team"]], {"full": p["full"], "seen": true})
		return "Offerta rifiutata. %s sperava di salire di categoria e ci è rimast%s male." % [Notizie.pname(p), Notizie.oa(p)]
	return "Offerta rifiutata: %s resta." % Notizie.pname(p)


## PWA: unhappyAnswer(p,sell). Un giocatore scontento: cederlo o chiedergli di aspettare.
static func unhappy_answer(sv: StatoCarriera, p: Dictionary, sell: bool) -> String:
	if sell:
		var nm: String = Notizie.pname(p)
		var v: int = Economia.sell_value(sv, p)
		if not sell_player(sv, RosaLinee.by_full(sv, str(p["full"]))):
			return "La rosa è al minimo: non puoi cederlo."
		return "%s: cessione conclusa per %d crediti." % [nm, v]
	p["mood"] = 1
	p["prom"] = 1
	p["idle"] = 5
	return "%s accetta di aspettare: se entro 5 partite non gioca, se ne andrà." % Notizie.pname(p)


## PWA: summerChanges(was). Dopo l'estate: chi e' cresciuto, chi accusa l'eta', e ogni tanto un giovane che esplode. was: {nome completo: Overall di prima}.
static func summer_changes(sv: StatoCarriera, ctx: ContestoCarriera, was: Dictionary) -> void:
	for p in sv.squad:
		if RegolePwa.solo_pwa and p["age"] <= 22 and Progressione.pot_x(p) - Overall.ovr_x(p) >= 6.0 and ctx.rng.prossimo() < 0.1:
			var ks: Array = Js.ordina_v8(Overall.KEYS.duplicate(), func(_a: String, _b: String) -> float: return ctx.rng.prossimo() - 0.5).slice(0, 6)
			for k in ks:
				p["s"][k] = mini(int(Progressione.cap_x(p, k)), int(p["s"][k]) + 2)
			p["boom"] = 1
		if RegolePwa.solo_pwa:
			Maturita.talent_grow(sv, ctx, p)
		if not was.has(p["full"]):
			continue
		var a: int = was[p["full"]]
		var b: int = Overall.ovr(p)
		if p.get("boom"):
			p["boom"] = 0
			Notizie.alert_add(sv, "up", "%s (%d anni) è esplos%s durante l’estate: Overall da %d a %d." % [Notizie.pname(p), p["age"], Notizie.oa(p), a, b], {"full": p["full"]})
		elif a - b >= 2:
			Notizie.alert_add(sv, "dec", "%s (%d anni) accusa l’età: Overall da %d a %d." % [Notizie.pname(p), p["age"], a, b], {"full": p["full"]})


## PWA: retireOwn(). A fine stagione lascia chi aveva annunciato l'addio; chi ha lasciato il segno entra nella Hall of Fame.
static func retire_own(sv: StatoCarriera) -> void:
	var gone: Array = []
	var ord: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return float(b["age"] - a["age"]))
	for p in ord:
		if int(p.get("ret", 0)) != 1:
			continue
		if sv.squad.size() - gone.size() <= RosaLinee.SQ_MIN and (RegolePwa.solo_pwa or int(p["age"]) < Contratti.ETA_RITIRO_FORZATO):   # solo app: dai 40 anni si lascia comunque, i posti li riempie il vivaio
			p["ret"] = 0
			p["retHold"] = sv.season
			Notizie.alert_add(sv, "ret", "%s rimanda il ritiro di un anno: la rosa è troppo corta per lasciarla adesso." % Notizie.pname(p), {"full": p["full"]})
			continue
		gone.append(p)
	if gone.is_empty():
		return
	for p in gone:
		var c: Variant = p.get("car")
		var hof: bool = c is Dictionary and ((c["mp"] >= 60 and c["g"] + c["a"] >= 60) or c["g"] + c["a"] >= 150 or (p.get("aw", []) as Array).size() >= 2 or int(p.get("ti", 0)) >= 3)
		keep_former(sv, p)
		if hof:
			var h: Array = sv.d.get("hof", [])
			h.push_front({"name": Notizie.pname(p), "yrs": c["yrs"] + 1, "mp": c["mp"], "g": c["g"], "a": c["a"], "b": c["b"], "season": sv.season - 1, "aw": (p.get("aw", []) as Array).size(), "pos": Overall.pos_of(p), "v": Overall.ovr(p),
					"lk": p.get("look"), "t": int(p.get("t", 0)), "nk": p.get("nick") if p.get("nick") else "", "gn": 1 if (p.get("gen") or p.get("f")) else 0, "fe": 1 if p.get("f") else 0, "md": AzioniGiocatore.medals_of(p).slice(0, 4)})
			sv.d["hof"] = h
			sv.rep = clampf(sv.rep + 1.0, 0.0, 100.0)
		var det: String = ""
		if c is Dictionary and c.get("mp"):
			var una: bool = int(c["mp"]) == 1 and not RegolePwa.solo_pwa   # nella PWA «1 partite, 1 mete»
			det = " dopo %d %s, %d %s e %d assist con la squadra" % [c["mp"], "partita" if una else "partite", c["g"], "meta" if int(c["g"]) == 1 and not RegolePwa.solo_pwa else "mete", c["a"]]
		Notizie.alert_add(sv, "bye", "%s si è ritirat%s a %d anni%s%s" % [Notizie.pname(p), Notizie.oa(p), p["age"], det, ": entra nella Hall of Fame." if hof else "."])
	leave_squad(sv, gone.map(func(p: Dictionary) -> String: return p["full"]))
