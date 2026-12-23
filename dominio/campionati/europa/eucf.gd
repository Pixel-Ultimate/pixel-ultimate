class_name Eucf
extends RefCounted
## L'EUCF, il campionato europeo per club. PWA: euCountry, euPowOf, euRate, euPlay, euCtx, euBronzeMe, euLabelAt, euPick, euField, euEnsure, euAdvance, euOpponent, euRecord, euEndTxt, euPlace
## (36-europa/01-eucf.js); euActive, euQualifiedPending, euBeforeNewSeason, openSeasonEurope (36-europa/02-fine-campionato.js).
## 16 club in 4 gironi da 4 formati con le fasce del ranking, 3 partite a girone, le prime ai quarti, le seconde e le terze ai prequarti, poi quarti, semifinali, finale e finale per il 3° posto: lo stesso
## motore dei Nationals USA (`Torneo16`). Chi partecipa (euField, deciso alla fine del campionato): le prime 3 dopo i playoff di Italia, Belgio, Francia, Germania e Regno Unito e, come sedicesima, la
## quarta classificata piu' forte. Il tuo campionato usa la classifica vera; per gli altri contano i club piu' forti del livello piu' alto, con un po' di caso (euPick); la loro forza cambia da
## un'edizione all'altra (SV.eup). Stato: SV.eu = {s, state: on|out|champ, it (i 16 club), nat (stato del torneo), rk (ranking), cur, stage, cash, lastRes}.

const EU_LK: Array = ["IT", "BE", "FR", "DE", "UK"]
const EU_WOMEN_LK: Array = ["IW", "BEW", "FRW", "DEW", "UKW"]
const US_POOL: Array = ["A", "B", "C", "D"]
const EU_PRIZE: Array = [12, 16, 22, 34, 60]   # crediti (per il coefficiente della Serie A): qualificazione ai quarti o ai prequarti, poi prequarti, quarti, semifinale, finale vinti
const EU_BRONZE: int = 18   # finale per il 3° posto vinta
const EU_PLACE_TXT: Array = ["Fuori dall’EUCF.", "Siete campioni d’Europa!", "Secondo posto all’EUCF.", "Terzo posto all’EUCF: siete sul podio!", "Quarto posto all’EUCF."]

## Il contesto con cui lavora `next_match` (che non lo riceve): lo mette `collega`. Serve per le estrazioni del torneo.
static var contesto_attivo: ContestoCarriera = null


## Ganci del contesto: il campo dell'EUCF (euField) e il blocco della nuova stagione (euBeforeNewSeason).
static func collega(ctx: ContestoCarriera) -> void:
	contesto_attivo = ctx
	ctx.eu_campo = Callable(Eucf, "eu_field")
	ctx.eu_blocca = Callable(Eucf, "eu_before_new_season")


static func champions(sv: StatoCarriera) -> String:
	return "Campionesse" if Mondo.donne_ora(sv) else "Campioni"


## PWA: newEu(season). Una nuova edizione (la lista dei club si costruisce al primo uso).
static func new_eu(sv: StatoCarriera, season: int) -> Dictionary:
	var nx: Variant = sv.d.get("next")
	return {"s": season, "state": "on", "nat": null, "it": nx.get("euQ") if (nx is Dictionary and Js.vero(nx.get("euQ"))) else null, "cash": 0}


## PWA: euCountry(n). Il paese (per tenere i connazionali in gironi diversi).
static func eu_country(n: String) -> String:
	var by: Variant = FormatiLeghe.by().get(n)
	if by != null:
		return str(Dati.europa()["cc"][by["lk"]])
	var vecchi: Variant = _vecchio(n)
	return str(vecchi[1]) if vecchi != null else "ITA"


## EU_BY[n]: i club inventati del vecchio campo (solo per le edizioni gia' sorteggiate nei salvataggi vecchi): [nome, paese, forza].
static func _vecchio(n: String) -> Variant:
	for r in Dati.europa()["clubs"]:
		if r[0] == n:
			return r
	return null


## PWA: euPowOf(n). La forza di un club in questa edizione.
static func eu_pow_of(sv: StatoCarriera, n: String) -> float:
	var rost: Variant = sv.d.get("rost")
	if n == sv.team or (rost is Dictionary and rost.get(n) != null and Js.vero(rost.get(n))):
		return Forza.team_pow(sv, n)
	if usa_rosa_estera(sv, n):
		# Si salvano solo le potenze delle partecipanti, mai copie dei giocatori.
		var forze: Dictionary = sv.d["eu"]["forzeEstere"]
		if not forze.has(n):
			forze[n] = Potenza.roster_power(_rosa_estera(sv, n))
		return float(forze[n])
	return _livello_estero(sv, n) - Potenza.PW_LV


## Le edizioni già sorteggiate prima dell'aggiornamento restano con le regole
## precedenti fino alla fine, anche alla ripresa di una partita sospesa.
static func usa_rosa_estera(sv: StatoCarriera, n: String) -> bool:
	var ed: Variant = sv.d.get("eu")
	if not (ed is Dictionary and ed.get("forzeEstere") is Dictionary and ed.get("s") == sv.season):
		return false
	return ed.get("it") is Array and ed["it"].has(n) and n != sv.team and not sv.d.get("rost", {}).has(n)


## Il generatore chiede il livello dei titolari. La potenza si misura solo
## dopo la generazione, sulla rosa disponibile, come per i club nazionali.
static func _livello_estero(sv: StatoCarriera, n: String) -> float:
	var eup: Variant = sv.d.get("eup")
	var v: Variant = eup.get(n) if eup is Dictionary else null
	if not Js.vero(v):
		var vecchio: Variant = _vecchio(n)
		v = float(vecchio[2]) if vecchio != null else 70.0
	return float(v)


static func _rosa_estera(sv: StatoCarriera, n: String) -> Array:
	var seme: String = Js.stringa(sv.d.get("seed")) + "|eu|" + str(sv.season)
	var livello: float = _livello_estero(sv, n)
	var rosa: Array
	if FormatiLeghe.by().has(n):
		rosa = RicambioEstero.rosa(sv, n, RoseLega.ln_roster(n, seme, {"p": livello}, sv.season), false)   # il livello dell'edizione e' gia' nella rosa
	elif Dati.italia()["real"].has(n):
		rosa = RicambioEstero.rosa(sv, n, Mondo.foreign_roster(n, seme, sv.season))
	else:
		return GenerazioneRose.make_roster(livello, seme + "|" + n)
	rosa = LegaIncrociata.abroad_drop(sv, rosa)
	# Anche dopo molte cessioni una gara giocata richiede sette avversari.
	if rosa.size() < 7:
		var riserve: Array = GenerazioneRose.make_roster(livello, seme + "|" + n)
		for i: int in (7 - rosa.size()):
			riserve[i]["f"] = Mondo.donne_ora(sv)
			riserve[i]["gen"] = true
			rosa.append(riserve[i])
	return rosa


## PWA: euRate(a,b,sa,sb). Il ranking del torneo (serve alle fasce e ai quarti).
static func eu_rate(sv: StatoCarriera, a: String, b: String, sa: int, sb: int) -> void:
	var P: Variant = sv.d["eu"].get("rk")
	if not (P is Dictionary) or not P.has(a) or not P.has(b):
		return
	var e: float = 1.0 / (1.0 + MathJs.pow(10.0, float(P[b] - P[a]) / 400.0))
	var w: float = 1.0 if sa > sb else 0.0
	var k: float = 22.0 * (1.0 + minf(10.0, float(absi(sa - sb))) / 10.0)
	P[a] += k * (w - e)
	P[b] -= k * (w - e)


## PWA: euPlay(a,b). Una partita del torneo che non e' la tua: simulata con la forza delle due squadre.
static func eu_play(sv: StatoCarriera, ctx: ContestoCarriera, a: String, b: String) -> Array:
	var r: Dictionary = PartiteSimulate.sim_match(ctx.rng, eu_pow_of(sv, a), eu_pow_of(sv, b), 0, Forza.car_len(sv))
	eu_rate(sv, a, b, r["a"], r["b"])
	return [a, b, r["a"], r["b"], a if r["a"] > r["b"] else b]


## PWA: euCtx(). Il contesto del torneo a 16.
static func eu_ctx(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	return {"rate": func(t: String) -> float: return float(sv.d["eu"]["rk"][t]), "grp": func(t: String) -> String: return eu_country(t), "play": func(a: String, b: String) -> Array: return eu_play(sv, ctx, a, b), "bronze": true}


## PWA: euBronzeMe(N). La tua partita del turno finale e' quella per il 3° posto (la seconda di ko[3])?
static func eu_bronze_me(sv: StatoCarriera, N: Variant) -> bool:
	if not (N is Dictionary) or not N.get("br") or N["rd"] != 6:
		return false
	var ko: Array = N["ko"]
	if ko.size() < 4 or ko[3] == null or (ko[3] as Array).size() < 2 or ko[3][1] == null:
		return false
	return [ko[3][1][0], ko[3][1][1]].has(sv.team)


## PWA: euLabelAt(N).
static func eu_label_at(sv: StatoCarriera, N: Dictionary) -> String:
	var rd: int = N["rd"]
	if rd < 3:
		return "Girone %s · partita %d di 3" % [US_POOL[Torneo16.pool_of(N, sv.team)], rd + 1]
	return "Finale per il 3° posto" if eu_bronze_me(sv, N) else ["Prequarti", "Quarti di finale", "Semifinale", "Finale"][rd - 3]


## PWA: euPick(lk,k,R). I k club piu' forti di un paese in questa edizione (la forza cambia un po' di anno in anno, in SV.eup). R: Rng.
static func eu_pick(sv: StatoCarriera, lk: String, k: int, R: Rng) -> Array:
	var pool: Array = []
	if lk == "IT":
		for n in Dati.italia()["serie"]["A"]:
			pool.append([n, float(Dati.italia()["team"][n]["power"])])
	else:
		var open: Dictionary = Dati.leghe()["eucs_open"]
		var primo: String = FormatiLeghe.def(lk)["tiers"][0]["id"]
		for r in Dati.leghe()["cl"][lk]:
			var t: String = FormatiLeghe.initial_tier(lk, str(r[1]))
			var giocabile: bool = false
			for tr in FormatiLeghe.def(lk)["tiers"]:
				if tr["id"] == t:
					giocabile = true
					break
			if giocabile and t == primo:
				pool.append([r[0], float(open[r[0]]) if open.has(r[0]) and open[r[0]] != null else float(r[3])])
	var eup: Dictionary = sv.d["eup"]
	var out: Array = []
	for e in pool:
		var base: float = float(e[1]) if not eup.has(e[0]) else float(eup[e[0]])
		var v: float = clampf(base + R.prossimo() * 5.0 - 2.5, 50.0, 96.0)
		eup[e[0]] = v
		out.append([e[0], v + R.prossimo() * 4.0 - 2.0])
	out = Js.ordina_stabile(out, func(a: Array, b: Array) -> float: return b[1] - a[1]).slice(0, k)
	return out.map(func(x: Array) -> String: return x[0])


## PWA: euLeagues(lk).
static func eu_leagues(lk: String) -> Array:
	return EU_WOMEN_LK if Mondo.lega_donne(lk) else EU_LK


## PWA: euField(lk,top,fourth). Il campo dell'EUCF alla fine del campionato: le prime 3 di ogni paese (top/fourth = classifica vera del tuo campionato) e la quarta piu' forte.
static func eu_field(sv: StatoCarriera, lk: String, top: Array, fourth: Variant) -> Array:
	if not (sv.d.get("eup") is Dictionary):
		sv.d["eup"] = {}
	var R: Rng = Rng.new(Js.hash_str(Js.stringa(sv.d.get("seed")) + "|euf|" + str(sv.season)))
	var teams: Array = []
	var cand: Array = []
	for c in eu_leagues(lk):
		var p: Array
		if c == lk:
			p = top.slice(0, 3)
			if Js.vero(fourth):
				p.append(fourth)
		else:
			p = eu_pick(sv, c, 4, R)
		teams.append_array(p.slice(0, 3))
		if p.size() > 3 and Js.vero(p[3]):
			cand.append(p[3])
	var ex: Array = cand.filter(func(n: String) -> bool: return not teams.has(n))
	ex = Js.ordina_stabile(ex, func(a: String, b: String) -> float: return eu_pow_of(sv, b) - eu_pow_of(sv, a))
	if not ex.is_empty():
		teams.append(ex[0])
	return teams


## PWA: euEnsure(). Costruisce l'edizione e sorteggia i gironi al primo uso.
static func eu_ensure(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	var E: Dictionary = sv.d["eu"]
	if E.get("nat") != null:
		return E["nat"]
	var old: Variant = {"state": E["state"], "cash": int(E.get("cash", 0))} if E["state"] != "on" else null   # salvataggio vecchio con coppa gia' conclusa: si conserva l'esito
	if not (sv.d.get("eup") is Dictionary):
		sv.d["eup"] = {}
	var lk: String = str(sv.d["lk"]) if Mondo.is_ln(sv) else "IT"
	var teams: Array = ((E.get("it") if E.get("it") != null else []) as Array).slice(0, 16)
	if teams.size() < 16:   # club del tuo paese e il resto con la regola nuova
		var pool: Array = []
		if Mondo.is_ln(sv):
			var primo: String = FormatiLeghe.def(lk)["tiers"][0]["id"]
			pool = Mondo.ln_clubs(lk).filter(func(n: String) -> bool: return FormatiLeghe.by()[n]["t"] == primo)
		else:
			pool = (sv.d.get("mem", {}) as Dictionary).get("A", [])
		var rost: Dictionary = sv.d.get("rost", {})
		pool = pool.filter(func(n: String) -> bool: return n == sv.team or (rost.has(n) and Js.vero(rost[n])))
		var resto: Array = pool.filter(func(n: String) -> bool: return not teams.has(n))
		resto = Js.ordina_stabile(resto, func(a: String, b: String) -> float: return Forza.team_pow(sv, b) - Forza.team_pow(sv, a))
		var mine: Array = teams + resto
		teams = eu_field(sv, lk, mine.slice(0, 3), mine[3] if mine.size() > 3 else null)
		if Mondo.lega_donne(lk):
			E["it"] = teams
	if not teams.has(sv.team):
		teams[teams.size() - 1] = sv.team
	if not RegolePwa.solo_pwa and old == null:
		E["it"] = teams
		E["forzeEstere"] = {}
	E["rk"] = {}
	for t in teams:
		E["rk"][t] = 1500.0 + (eu_pow_of(sv, t) - 82.0) * 18.0
	E["nat"] = Torneo16.begin(eu_ctx(sv, ctx), teams, sv.team)
	E["stage"] = 0
	E["cur"] = null
	if old != null:
		E["state"] = old["state"]
		E["cash"] = old["cash"]
		E["nat"]["rd"] = 7
	else:
		Notizie.news(sv, "EUCF: sorteggio fatto, siete nel girone %s." % US_POOL[Torneo16.pool_of(E["nat"], sv.team)])
		eu_advance(sv, ctx)
	return E["nat"]


## PWA: euAdvance(). Prepara la tua prossima partita, simulando i turni in cui non giochi; se non ne hai altre chiude il torneo.
static func eu_advance(sv: StatoCarriera, ctx: ContestoCarriera) -> bool:
	var E: Dictionary = sv.d["eu"]
	var N: Dictionary = E["nat"]
	while N["rd"] <= 6:
		var u: Variant = Torneo16.user(N, sv.team)
		if u != null:
			E["cur"] = {"opp": u["opp"], "label": eu_label_at(sv, N)}
			E["stage"] = maxi(int(E.get("stage", 0)), 0 if N["rd"] < 3 else (3 if eu_bronze_me(sv, N) else N["rd"] - 2))   # il 3° posto non e' la finale (obiettivi dello sponsor)
			return true
		Torneo16.gioca_turno(eu_ctx(sv, ctx), N, null)
	E["cur"] = null
	if N["champ"] == sv.team and E["state"] != "champ":
		E["state"] = "champ"
		if not (sv.d.get("troph") is Dictionary):
			sv.d["troph"] = {}
		sv.d["troph"]["eu"] = int(sv.d["troph"].get("eu", 0)) + 1
		sv.d["rep"] = clampf(sv.rep + 5.0, 0.0, 100.0)
		Notizie.news(sv, "%s d’Europa nella stagione %d! Premi del torneo: %d crediti." % [champions(sv), sv.season, int(E.get("cash", 0))])
		if ctx.riconoscimento.is_valid():
			ctx.riconoscimento.call("E1")
	elif E["state"] == "on":
		E["state"] = "out"
		var pl: int = eu_place(N, sv.team)
		if (pl == 2 or pl == 3) and ctx.riconoscimento.is_valid():   # podio: finale persa o 3° posto
			ctx.riconoscimento.call("E%d" % pl)
	return false


## PWA: euOpponent(). L'avversaria del turno, per nextMatch().
static func eu_opponent(sv: StatoCarriera, ctx: ContestoCarriera = null) -> Variant:
	var E: Dictionary = sv.d["eu"]
	if E["state"] != "on":
		return null
	var c0: ContestoCarriera = ctx if ctx != null else contesto_attivo
	eu_ensure(sv, c0)
	var c: Variant = E.get("cur")
	if c == null:
		return null
	var rost: Dictionary = sv.d.get("rost", {})
	if rost.has(c["opp"]) and Js.vero(rost[c["opp"]]):
		return {"name": c["opp"], "roster": rost[c["opp"]], "label": c["label"]}
	if usa_rosa_estera(sv, c["opp"]):
		return {"name": c["opp"], "roster": _rosa_estera(sv, c["opp"]), "label": c["label"]}
	# PWA ed edizioni già sorteggiate con il vecchio bonus per le coppe vinte.
	var pw: float = eu_pow_of(sv, c["opp"]) + float(Dinamica.eu_plus(sv))
	if FormatiLeghe.by().has(c["opp"]):
		var ab: Array = sv.d.get("abroad", [])
		var ro: Array = RoseLega.ln_roster(c["opp"], Js.stringa(sv.d.get("seed")) + "|eu|" + str(sv.season), {"p": pw}, sv.season)
		return {"name": c["opp"], "roster": ro.filter(func(o: Dictionary) -> bool: return not ab.has(o["full"])), "label": c["label"]}
	return {"name": c["opp"], "power": pw, "label": c["label"]}


## PWA: euRecord(win,su,so). Una tua partita europea (giocata o simulata): ritorna il messaggio.
static func eu_record(sv: StatoCarriera, ctx: ContestoCarriera, win: bool, su: int, so: int) -> String:
	var E: Dictionary = sv.d["eu"]
	var N: Dictionary = eu_ensure(sv, ctx)
	var c: Dictionary = E["cur"]
	var opp: String = c["opp"]
	var rd: int = N["rd"]
	var bz: bool = eu_bronze_me(sv, N)
	var rec: Array = [sv.team, opp, su, so, sv.team if win else opp]
	eu_rate(sv, sv.team, opp, su, so)
	Torneo16.gioca_turno(eu_ctx(sv, ctx), N, rec)
	E["lastRes"] = {"opp": opp, "su": su, "so": so, "win": win}
	var pre: String = "%s: %s contro %s (%d–%d)." % [c["label"], "vittoria" if win else "sconfitta", opp, su, so]
	var pz: int = 0
	var donne: bool = Mondo.donne_ora(sv)
	if rd == 2:
		var p: int = Torneo16.pool_of(N, sv.team)
		var pos: int = (N["ord"][p] as Array).find(sv.team) + 1
		if pos == 1:
			pre += " %s nel girone %s: direttamente ai quarti." % ["Prime" if donne else "Primi", US_POOL[p]]
			pz = EU_PRIZE[0]
		elif pos <= 3:
			var m: Array = []
			for x in N["ko"][0]:
				if x[0] == sv.team or x[1] == sv.team:
					m = x
					break
			pre += " %d° nel girone %s: prequarti contro %s." % [pos, US_POOL[p], m[1] if m[0] == sv.team else m[0]]
			pz = EU_PRIZE[0]
		else:
			pre += " %s nel girone %s: fuori dalla corsa al titolo." % ["Ultime" if donne else "Ultimi", US_POOL[p]]
			N["out"] = true
	elif bz:
		if win:
			pz = EU_BRONZE
		N["out"] = true   # il piazzamento lo dice euEndTxt
	elif rd >= 3:
		if win:
			pz = EU_PRIZE[rd - 2]
		elif not (rd == 5 and N.get("br")):
			N["out"] = true
			if rd < 6:
				pre += " Eliminati dal torneo."   # chi perde la semifinale gioca per il 3° posto
	if pz != 0:
		pz = int(Js.arrotonda(float(pz) * float(Economia.SR_K["A"])))
		sv.d["cash"] = sv.cash + pz
		E["cash"] = int(E.get("cash", 0)) + pz
	if eu_advance(sv, ctx):
		return pre + " Prossima: %s contro %s." % [E["cur"]["label"], E["cur"]["opp"]]
	return pre + " " + eu_end_txt(sv)


## PWA: euEndTxt().
static func eu_end_txt(sv: StatoCarriera) -> String:
	var E: Dictionary = sv.d["eu"]
	if E["state"] == "champ":
		return "Siete %s d’Europa!" % champions(sv).to_lower()
	if E["state"] == "out":
		var N: Variant = E.get("nat")
		return EU_PLACE_TXT[eu_place(N, sv.team)] if (N is Dictionary and N["rd"] >= 7) else "Eliminati."
	return ""


## PWA: euPlace(N,me). Il tuo piazzamento alla fine del torneo: 1 campione, 2 finale persa, 3 terzo posto, 4 quarto, 0 uscito prima. Nelle edizioni senza finale per il 3° posto e' terzo chi ha perso la semifinale.
static func eu_place(N: Variant, me: String) -> int:
	if not (N is Dictionary) or (N["ko"] as Array).size() < 4 or N["ko"][3] == null:
		return 0
	if N["champ"] == me:
		return 1
	var F: Variant = N["ko"][3][0] if (N["ko"][3] as Array).size() > 0 else null
	var B: Variant = N["ko"][3][1] if (N["ko"][3] as Array).size() > 1 else null
	if F != null and [F[0], F[1]].has(me):
		return 2
	if B != null and [B[0], B[1]].has(me):
		return 3 if B[4] == me else (4 if Js.vero(B[4]) else 0)
	if not N.get("br") and (N["ko"] as Array).size() > 2 and N["ko"][2] != null:
		for m in N["ko"][2]:
			if [m[0], m[1]].has(me):
				return 3
	return 0


## PWA: euActive().
static func eu_active(sv: StatoCarriera) -> bool:
	var eu: Variant = sv.d.get("eu")
	return bool(sv.d.get("euUnlocked", false)) and eu is Dictionary and eu.get("state") == "on"


## PWA: euQualifiedPending().
static func eu_qualified_pending(sv: StatoCarriera) -> bool:
	var nx: Variant = sv.d.get("next")
	var eu: Variant = sv.d.get("eu")
	return nx is Dictionary and Js.vero(nx.get("qual")) and not (eu is Dictionary and Js.vero(eu.get("postSeason")))


## PWA: euBeforeNewSeason(). L'EUCF da giocare blocca la nuova stagione.
static func eu_before_new_season(sv: StatoCarriera) -> bool:
	return bool(sv.d.get("done", false)) and (eu_active(sv) or eu_qualified_pending(sv))


## PWA: openSeasonEurope(). A campionato chiuso e qualificati, si apre l'EUCF. Ritorna false se non c'e' nulla da giocare.
static func open_season_europe(sv: StatoCarriera, ctx: ContestoCarriera) -> bool:
	if not eu_before_new_season(sv):
		return false
	if not eu_active(sv):
		var e: Dictionary = new_eu(sv, sv.season)
		e["postSeason"] = true
		sv.d["eu"] = e
		sv.d["euUnlocked"] = true
	sv.d["event"] = "eu"
	eu_ensure(sv, ctx)
	ctx.salva_ora()
	return true
