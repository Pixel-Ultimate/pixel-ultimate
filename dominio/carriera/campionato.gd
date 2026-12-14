class_name Campionato
extends RefCounted
## Le altre serie che giocano in parallelo alla tua, le storie, la rivalita' e il derby. PWA: SERIES_NAME, PROMO (30-carriera/01-salvataggio-squadre.js); simPower, simSeasonOrder (30-carriera/03-calendario-stagione.js);
## story, leagueBegin, leagueNote, leagueAdvance, lgTab, leagueHalf, leagueEndStories, pickRival, derbyAfter (30-carriera/13-campionati.js).
## Solo il campionato italiano (Serie A, B, C): i rami USA ed Europa arrivano con la tappa M9.

## Il nome di ogni serie; per le leghe europee una voce per livello («Belgio · N1»). PWA: SERIES_NAME e lnRegTier.
static var SERIES_NAME: Dictionary = _nomi_serie()

static func _nomi_serie() -> Dictionary:
	var out: Dictionary = {"A": "Serie A", "B": "Serie B", "C": "Serie C", "U": "USA Men’s Club", "UW": "USA Women’s Club", "UM": "USA Mixed Club"}   # UM: solo app
	var liv: Dictionary = FormatiLeghe.livelli_registrati()
	for k in liv:
		out[k] = str(FormatiLeghe.def(liv[k]["lk"])["cc"]) + " · " + str(liv[k]["t"]["name"])
	return out


const PROMO: int = 2
const SERIE: Array[String] = ["A", "B", "C"]


## PWA: simPower(a,b). Una partita simulata tra due squadre alla loro potenza: [punti di a, punti di b]. Stesse regole delle partite vere.
static func sim_power(sv: StatoCarriera, ctx: ContestoCarriera, a: String, b: String) -> Array:
	var r: Dictionary = PartiteSimulate.sim_match(ctx.rng, Forza.match_pow(sv, a), Forza.match_pow(sv, b), 0, Forza.car_len(sv))
	return [r["a"], r["b"]]


## PWA: simSeasonOrder(names). La classifica di un intero girone simulato in un colpo.
static func sim_season_order(sv: StatoCarriera, ctx: ContestoCarriera, nomi: Array) -> Array:
	var t: Dictionary = Calendario.fresh_tab(nomi)
	for i in nomi.size():
		for j in range(i + 1, nomi.size()):
			var r: Array = sim_power(sv, ctx, nomi[i], nomi[j])
			Calendario.add_res(t, nomi[i], nomi[j], r[0], r[1])
	return Calendario.ranking(t, nomi)


## PWA: story(txt,toNews). Le storie della stagione (al massimo 24).
static func story(sv: StatoCarriera, txt: String, to_news: bool) -> void:
	var lista: Array = sv.d.get("story", [])
	lista.push_front({"s": sv.season, "r": sv.round + 1, "txt": txt})
	if lista.size() > 24:
		lista.resize(24)
	sv.d["story"] = lista
	if to_news:
		Notizie.news(sv, txt)


## PWA: leagueBegin(). Le altre due serie hanno un calendario vero.
static func league_begin(sv: StatoCarriera, ctx: ContestoCarriera = null) -> void:
	if Mondo.is_us(sv):
		StagioneUsa.league_begin(sv, ctx)
		return
	if Mondo.is_ln(sv):
		StagioneLega.league_begin(sv, ctx)
		return
	var lg: Dictionary = {}
	var mem: Dictionary = sv.d.get("mem", {})
	for sr in SERIE:
		if sr != sv.sr and mem.has(sr) and not (mem[sr] as Array).is_empty():
			var n: Array = mem[sr]
			lg[sr] = {"sched": Calendario.round_robin(n.size()), "round": 0, "tab": Calendario.fresh_tab(n), "last": [], "streak": {}}
	sv.d["lg"] = lg


## PWA: leagueNote(sr,L,a,b,sa,sb). Una vittoria: serie di vittorie e sorprese.
static func league_note(sv: StatoCarriera, ctx: ContestoCarriera, sr: String, L: Dictionary, a: String, b: String, sa: int, sb: int) -> void:
	var w: String = a if sa > sb else b
	var l: String = b if sa > sb else a
	var gap: float = Forza.team_pow(sv, l) - Forza.team_pow(sv, w)
	L["streak"][w] = int(L["streak"].get(w, 0)) + 1
	L["streak"][l] = 0
	if gap >= 9.0 and ctx.rng.prossimo() < 0.6:
		story(sv, "Sorpresa in %s: %s batte %s %d–%d." % [SERIES_NAME[sr], w, l, maxi(sa, sb), mini(sa, sb)], ctx.rng.prossimo() < 0.3)
	if L["streak"][w] == 5:
		story(sv, "%s è a cinque vittorie di fila in %s." % [w, SERIES_NAME[sr]], false)


## PWA: leagueAdvance(). Porta le altre serie al punto della stagione che hai raggiunto tu.
static func league_advance(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if Mondo.is_us(sv):
		StagioneUsa.league_advance(sv, ctx)
		return
	if Mondo.is_ln(sv):
		StagioneLega.league_advance(sv, ctx)
		return
	var lg: Variant = sv.d.get("lg")
	var sched: Variant = sv.d.get("sched")
	if not (lg is Dictionary) or not (sched is Array):
		return
	var R: int = sched.size()
	var mem: Dictionary = sv.d.get("mem", {})
	for sr in lg:
		var L: Dictionary = lg[sr]
		var n: Array = mem[sr]
		var total: int = L["sched"].size()
		var upto: int = total if (sv.d.get("done", false) or sv.round >= R) else mini(total, int(floorf(float(sv.round * total) / float(R))))
		while L["round"] < upto:
			var last: Array = []
			for pair in L["sched"][L["round"]]:
				var a: String = n[pair[0]]
				var b: String = n[pair[1]]
				var r: Array = sim_power(sv, ctx, a, b)
				Calendario.add_res(L["tab"], a, b, r[0], r[1])
				ProvePotenziale.partita_ia(sv, a, b, r[0] + r[1], L["round"], total)
				ProvePotenziale.partita_ia(sv, b, a, r[0] + r[1], L["round"], total)
				last.append([a, b, r[0], r[1]])
				league_note(sv, ctx, sr, L, a, b, r[0], r[1])
			L["last"] = last
			L["round"] += 1


## PWA: lgTab(sr). La tabella della serie (la tua, o quella delle altre).
static func lg_tab(sv: StatoCarriera, sr: String) -> Variant:
	if sr == sv.sr:
		return sv.d.get("tab")
	var lg: Variant = sv.d.get("lg")
	return lg[sr]["tab"] if (lg is Dictionary and lg.has(sr)) else null


## PWA: leagueHalf(). Giro di boa: la fotografia delle tre serie.
static func league_half(sv: StatoCarriera) -> void:
	var mem: Dictionary = sv.d.get("mem", {})
	for sr in SERIE:
		var t: Variant = lg_tab(sv, sr)
		if t == null:
			continue
		var o: Array = Calendario.ranking(t, mem[sr])
		story(sv, "Giro di boa in %s: capolista %s (%d punti), ultima %s." % [SERIES_NAME[sr], o[0], t[o[0]]["pts"], o[o.size() - 1]], false)


## PWA: leagueEndStories(order,res). A fine stagione: chi vince le serie in cui non giochi.
static func league_end_stories(sv: StatoCarriera, order: Dictionary, res: Variant) -> void:
	for sr in SERIE:
		if sr == sv.sr:
			continue
		var o: Variant = order.get(sr)
		if o == null:
			continue
		var w0: String = res["A"]["win"] if (sr == "A" and res != null and res.get("A") != null) else o[0]
		if res != null and res.get(sr) != null:
			var x: Dictionary = res[sr]
			if sr == "A":
				story(sv, "%s è campione d’Italia: batte %s in finale %d–%d." % [x["win"], x["runner"], maxi(x["fin"][2], x["fin"][3]), mini(x["fin"][2], x["fin"][3])], false)
			else:
				story(sv, "Spareggio promozione in %s: sale %s." % [SERIES_NAME[sr], x["win"]], false)
		var t: String = "%s vince la %s; %s%s" % [w0, SERIES_NAME[sr], "" if sr == "A" else ("sale con " + " e ".join((o as Array).slice(1, PROMO)) + ". "), "" if sr == "C" else ("In coda: " + " e ".join((o as Array).slice(-PROMO)) + ".")]
		var i: int = t.find("; . ")
		if i >= 0:
			t = t.substr(0, i) + ". " + t.substr(i + 4)
		i = t.find(" con .")
		if i >= 0:
			t = t.substr(0, i) + "." + t.substr(i + 6)
		story(sv, t, false)


## PWA: pickRival(). La rivalita' e' con una delle tre squadre del girone piu' vicine per forza; le rivalita' durano (75%).
static func pick_rival(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var mem: Dictionary = sv.d.get("mem", {})
	var names: Array = []
	for n in mem.get(sv.sr, []):
		if n != sv.team:
			names.append(n)
	var riv: Variant = sv.d.get("riv")
	if riv and names.has(riv) and ctx.rng.prossimo() < 0.75:
		return
	var me: float = Forza.team_pow(sv, sv.team)
	var ord: Array = Js.ordina_stabile(names, func(a: String, b: String) -> float: return absf(Forza.team_pow(sv, a) - me) - absf(Forza.team_pow(sv, b) - me))
	var k: int = int(floorf(ctx.rng.prossimo() * 3.0))
	sv.d["riv"] = ord[k] if k < ord.size() else null
	sv.d["rivRec"] = {"w": 0, "l": 0}
	if sv.d["riv"]:
		Notizie.news(sv, "Nasce una rivalità con %s: sfidarla vale di più." % sv.d["riv"])


## PWA: derbyAfter(opp,win). Dopo una partita del tuo campionato: incasso, morale e reputazione. Ritorna il testo da aggiungere al messaggio.
static func derby_after(sv: StatoCarriera, opp: String, win: bool) -> String:
	var riv: Variant = sv.d.get("riv")
	if not riv or opp != riv:
		return ""
	if not (sv.d.get("rivRec") is Dictionary):
		sv.d["rivRec"] = {"w": 0, "l": 0}
	if win:
		sv.d["rivRec"]["w"] += 1
		sv.rep = clampf(sv.rep + 1.5, 0.0, 100.0)
		sv.mor = clampf(sv.mor + 4.0, 0.0, 100.0)
		var c: int = int(Js.arrotonda(10.0 * float(Economia.SR_K[sv.sr])))
		sv.cash += c
		story(sv, "Derby vinto contro %s: +%d crediti, morale e reputazione in crescita." % [opp, c], true)
		return " Derby vinto: +%d crediti." % c
	sv.d["rivRec"]["l"] += 1
	sv.mor = clampf(sv.mor - 3.0, 0.0, 100.0)
	story(sv, "Derby perso contro %s: lo spogliatoio ci è rimasto male." % opp, true)
	return " Derby perso: morale in calo."


## PWA: myRank() (30-carriera/03-calendario-stagione.js). La tua posizione in classifica (1 = primo).
static func my_rank(sv: StatoCarriera) -> int:
	var mem: Dictionary = sv.d.get("mem", {})
	return Calendario.ranking(sv.d["tab"], mem[sv.sr]).find(sv.team) + 1
