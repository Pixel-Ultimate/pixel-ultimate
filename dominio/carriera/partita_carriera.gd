class_name PartitaCarriera
extends RefCounted
## L'avvio di una partita di carriera. PWA: startMatch (30-carriera/10-partita-avvio.js), careerVenue e gli impianti (30-carriera/30-stadi.js), careerWind e careerWeather (20-ui/10-vento.js).
## Prepara il MatchSim con la tua rosa, l'avversaria, la forma del giorno, le linee, gli schemi, il campo e il meteo. NON apre schermate: la presentazione (schemi la prima volta, cartello delle partite
## che contano) la mostra l'interfaccia con quello che questa funzione restituisce. Solo il campionato italiano: gli impianti di USA e leghe europee arrivano con M9.

# ---- impianti (30-stadi.js) ----

## Posizione del tuo livello nella lega europea (0 = il piu' alto): serve a impianto e stadio tipici.
static func _indice_livello(sv: StatoCarriera) -> int:
	var t: Array = StagioneLega.tiers(sv)
	for i in t.size():
		if t[i]["id"] == sv.d["ln"]["tier"]:
			return i
	return -1


## PWA: lgStadTier(). Impianto tipico della serie: 0 campo comunale, 1 con tribuna, 2 stadio.
static func lg_stad_tier(sv: StatoCarriera) -> int:
	if Mondo.is_us(sv):
		return 1
	if Mondo.is_ln(sv):
		var i: int = _indice_livello(sv)
		return 2 if i <= 0 else (1 if i == 1 else 0)
	return 2 if sv.sr == "A" else (1 if sv.sr == "B" else 0)


## PWA: myStadTier(). Il tuo impianto cresce con le Tribune: gradoni dal livello 2, stadio dal 4.
static func my_stad_tier(sv: StatoCarriera) -> int:
	var l: int = sv.fac_lv("stad")
	return 2 if l >= 4 else (1 if l >= 2 else 0)


## PWA: lgStadLv(). Livello dell'impianto in partita (0-5) tipico della serie.
static func lg_stad_lv(sv: StatoCarriera) -> int:
	if Mondo.is_us(sv):
		return 3
	if Mondo.is_ln(sv):
		var i: int = _indice_livello(sv)
		return 4 if i <= 0 else (2 if i == 1 else 0)
	return 4 if sv.sr == "A" else (2 if sv.sr == "B" else 0)


## PWA: myStadLv().
static func my_stad_lv(sv: StatoCarriera) -> int:
	return clampi(sv.fac_lv("stad"), 0, 5)


## PWA: neutralName(). Il nome della manifestazione a centrocampo nei campi neutri.
static func neutral_name(sv: StatoCarriera) -> String:
	return "EUCF" if sv.event == "eu" else ("NATIONALS" if Mondo.is_us(sv) else ("FINALI" if Mondo.is_ln(sv) else "FINALE"))


## PWA: careerVenue(m). Chi gioca in casa, l'impianto e il pubblico: il G.vn della partita. null se non c'e' una partita.
## Chi ha il premio Sostenitore e un impianto di livello 6 gioca nello Stadio d'Oro (`vip`).
static func career_venue(sv: StatoCarriera, ctx: ContestoCarriera, m: Variant) -> Variant:
	if m == null:
		m = GiroStagione.next_match(sv)
	if m == null:
		return null
	var v: String = EconomiaPartita.venue_of(sv)
	var K: float = sqrt(EconomiaPartita.eco_k(sv, ctx))
	var imp: float = EconomiaPartita.phase_imp(sv)
	var derby: bool = v != "N" and m["name"] == sv.d.get("riv") and sv.event == "camp"
	var o: Dictionary = {"v": v, "home": null, "tier": 0, "n": 0, "cap": 0, "my": 0.5, "big": derby or imp > 1.0, "ev": "", "spon": "", "comp": "", "care": -1}
	var sp: Variant = sv.d.get("sp")
	if v == "H":
		var a: Dictionary = EconomiaPartita.attendance(sv, ctx, m)
		o.merge({"home": sv.team, "tier": my_stad_tier(sv), "lv": my_stad_lv(sv), "n": a["att"], "cap": a["cap"], "my": 0.1, "care": sv.fac_lv("camp")}, true)
		if sp is Dictionary and Js.vero(sp.get("name")):
			o["spon"] = sp["name"]   # il tuo sponsor sui cartelloni di casa
	elif v == "A":
		var lv: float = clampf(CampionatoIA.club_lvl(m["name"]), 0.0, 1.0)
		var tier: int = clampi(lg_stad_tier(sv) + (1 if lv > 0.75 else 0) - (1 if lv < 0.25 else 0), 0, 2)
		var cap: int = int(Js.arrotonda(450.0 * K * (1.0 + 0.8 * float(tier))))
		var n: int = int(Js.arrotonda(float(cap) * clampf(0.3 + 0.45 * lv + (EconomiaPartita.interest_of(sv, ctx, m) - 1.0) * 0.9, 0.2, 1.0)))
		o.merge({"home": m["name"], "tier": tier, "lv": clampi(lg_stad_lv(sv) + (1 if lv > 0.75 else 0) - (1 if lv < 0.25 else 0), 0, 5), "n": n, "cap": cap,
				"my": clampf(0.05 + Tifosi.fans_of(sv) / 100.0 * 0.22, 0.05, 0.27)}, true)   # i tuoi tifosi in trasferta: pochi, di piu' con tanti tifosi
	else:
		var cap2: int = int(Js.arrotonda(450.0 * K * 3.2))
		var fill: float = clampf(0.5 + 0.22 * (imp - 1.0), 0.5, 1.0)
		o.merge({"tier": 2, "lv": 5 if imp > 1.0 else 4, "cap": cap2, "n": int(Js.arrotonda(float(cap2) * fill)), "my": clampf(0.3 + Tifosi.fans_of(sv) / 100.0 * 0.25, 0.3, 0.55), "ev": neutral_name(sv)}, true)
		if sp is Dictionary and Js.vero(sp.get("name")):
			o["spon"] = sp["name"]   # in campo neutro il tuo sponsor e' tra quelli della manifestazione
	o["comp"] = "EUCF" if sv.event == "eu" else str(Campionato.SERIES_NAME.get(sv.sr, ""))
	o["fill"] = clampf(float(o["n"]) / float(o["cap"]), 0.04, 1.0) if o["cap"] != 0 else 0.4
	if int(o.get("lv", -1)) == 5 and ctx.stadio_oro.is_valid() and ctx.stadio_oro.call():
		o["vip"] = true
	return o


## Nella PWA la rosa della carriera e la rosa della partita sono la stessa lista: dopo la forma del giorno il pubblico, le linee di oggi e il resto si calcolano con le statistiche di oggi.
## Qui si prestano per un istante alle schede della carriera (e si restituiscono alla fine di `avvia`).
static func _presta_forma(sv: StatoCarriera, sim: MatchSim) -> Array:
	var originali: Array = []
	for i in sv.squad.size():
		originali.append(sv.squad[i]["s"])
		sv.squad[i]["s"] = sim.sq[i].s
	return originali


static func _restituisci_forma(sv: StatoCarriera, originali: Array) -> void:
	for i in sv.squad.size():
		sv.squad[i]["s"] = originali[i]


## PWA: crowdTxt(m). La riga «Pubblico» della schermata Partita.
static func crowd_txt(sv: StatoCarriera, ctx: ContestoCarriera, m: Variant) -> String:
	var c: Variant = career_venue(sv, ctx, m)
	if c == null:
		return ""
	if c["v"] == "H":
		return "Pubblico: circa %d su %d posti%s" % [c["n"], c["cap"], " (tutto esaurito)" if c["n"] >= c["cap"] else ""]
	if c["v"] == "A":
		return "Pubblico: circa %d, di cui %d tuoi tifosi" % [c["n"], maxi(1, int(Js.arrotonda(float(c["n"]) * float(c["my"]))))]
	return "Pubblico: circa %d (campo neutro)" % c["n"]


# ---- vento e meteo (10-vento.js) ----

## PWA: careerWind(m). Il vento annunciato per la partita: sempre lo stesso per la stessa carriera, stagione e partita.
static func career_wind(sv: StatoCarriera, sim: MatchSim, m: Dictionary) -> Array:
	var r: Rng = Rng.new(Js.hash_str("vento|%s|%d|%s|%s" % [Js.stringa(sv.d.get("seed")), sv.season, m["label"], m["name"]]))
	return sim.vento.wind_for(Callable(r, "prossimo"))


## PWA: careerWeather(m).
static func career_weather(sv: StatoCarriera, sim: MatchSim, m: Dictionary) -> int:
	var r: Rng = Rng.new(Js.hash_str("meteo|%s|%d|%s|%s" % [Js.stringa(sv.d.get("seed")), sv.season, m["label"], m["name"]]))
	return sim.vento.weather_for(Callable(r, "prossimo"))


# ---- avvio della partita ----

## Una scheda-giocatore della carriera nella forma di setSquad (squadData: n, r, nk, ex, hi al posto di name, role, nick, ext, hist).
static func voce_di_rosa(p: Dictionary) -> Dictionary:
	var o: Dictionary = p.duplicate(true)
	o["n"] = p.get("name")
	o["r"] = p.get("role")
	o["nk"] = p.get("nick", "")
	o["ex"] = p.get("ext", 0)
	o["hi"] = p.get("hist", [])
	return o


## PWA: startMatch(resume). Prepara la partita di carriera nel `sim` (gia' creato, col suo caso). Ritorna {m, prima, pronta}: l'avversaria, se e' la prima partita (si aprono gli schemi con il rimando
## a tutorial e guida) e se la partita e' stata preparata (false se il campionato e' chiuso). `resume`: ripresa di una partita sospesa (niente presentazione).
static func avvia(sv: StatoCarriera, ctx: ContestoCarriera, sim: MatchSim, resume: bool = false) -> Dictionary:
	var m: Variant = GiroStagione.next_match(sv)
	if m == null:
		return {"m": null, "prima": false, "pronta": false}
	# Le opzioni e la rosa correnti restano disponibili per la giornata successiva.
	var sospesa: Dictionary = sv.d["susp"] if resume and Sospensione.valida(sv) else {}
	var attuali: Dictionary = sv.d
	if not sospesa.is_empty():
		sv.d = attuali.duplicate()
		if sospesa.get("inizio") is Dictionary:
			for chiave in ["diff", "dynP", "squad", "lineO", "lineD", "autoSub", "mor", "chem", "fac", "staff"]:
				if sospesa["inizio"].has(chiave):
					sv.d[chiave] = Sospensione._copia(sospesa["inizio"][chiave])
		sv.d["len"] = int(sospesa["tg"])
		sv.d["help"] = true
	var dati: Dictionary = {"len": Forza.car_len(sv), "diff": sv.d.get("diff", "easy")}
	for k in ["dynP", "squad", "lineO", "lineD", "autoSub", "mor", "chem", "fac", "staff"]:   # dynP: la Dinamica resta al livello d'inizio anche se riprendi la partita sospesa
		if sv.d.has(k):
			dati[k] = sv.d[k]
	sim.dati_iniziali = dati.duplicate(true)
	var prep: Preparazione = sim.prep
	var g: StatoPartita = sim.g
	# la tua rosa: la carriera la tiene come schede, il motore la vuole come giocatori in campo (setSquad, con le linee come in hydrateCareer)
	prep.init_avversari()
	prep.set_squad(sv.squad.map(func(p: Dictionary) -> Dictionary: return voce_di_rosa(p)))
	var linea: Array = RosaLinee.ids_of(sv, sv.d.get("lineO", [])).slice(0, 7)
	if linea.size() == 7:
		sim.rose.set_lineup(linea)
	prep.apply_roster(m["roster"] if m.get("roster") != null else GenerazioneRose.make_roster(float(m["power"]), Js.stringa(sv.d.get("seed")) + "|" + str(m["name"])))   # i club senza rosa vera (vecchio campo EUCF) ne hanno una generata
	var plus: float = float(Forza.car_diff(sv)["plus"])
	prep.opp_boost(plus)
	sim.rose.opp_lines_set()   # dal Medio in su avversarie piu' forti (DIFF_PLUS); due linee anche per loro
	for p in sim.sq:
		p.inj_new = false
	sim.rose.fix_lineup()   # gli infortunati non giocano
	var prima: bool = not bool(sv.d.get("help", false))
	if prima:
		sv.d["help"] = true
		ctx.salva_ora()   # si salva prima della forma del giorno
	RosaLinee.fix_lines(sv)
	var lo: Array = RosaLinee.match_line(sv, "lineO")
	g.form_b = Forza.team_form_b(sv)
	if not RegolePwa.solo_pwa:   # novita' dell'app: morale e affiatamento dentro la partita, litigi
		g.mor_car = sv.mor
		g.chem_car = sv.chem
		g.litigio = Litigi.coppia(sv)
		g.litigio_pena = Litigi.pena(sv)
	var in_entrambe: Array = RosaLinee.match_line(sv, "lineD").filter(func(id: int) -> bool: return lo.has(id))
	prep.apply_form(in_entrambe)   # chi sta in entrambe le linee rende DBL_PEN in meno
	g.opp_name = m["name"]
	g.my_name = sv.team
	g.match_label = m["label"]
	prep.new_game()
	g.mixed = Mondo.mixed_ora(sv)   # solo app: la regola 4-3 delle partite Mixed
	var originali: Array = _presta_forma(sv, sim)
	var cd: Dictionary = Forza.car_diff(sv)
	var diff: String = str(sv.d.get("diff")) if Js.vero(sv.d.get("diff")) else "easy"
	if cd.get("dyn", false):
		diff = Forza.CAR_DIFF_ORDINE[int(cd["ai"])]   # Dinamica: aiuti e traiettorie come la difficolta' fissa del livello intero
	g.target = float(Forza.car_len(sv))
	g.lvl = [0.0, float(int(cd["ai"]))]
	if cd.get("dyn", false):
		Difficolta.applica(g, float(cd["liv"]))
	g.opp_plus = plus
	g.idn = [null, Punto.team_identity(m["name"], sim.t[1])]
	g.xtr = diff == "xtr"
	g.hint = diff == "easy"
	g.routes = g.hint or diff == "med"
	g.in_match = true
	g.recorded = false
	g.duo = ProgressioneClub.duo_map(sv)   # intesa tra le coppie: vale solo in carriera
	g.vn = career_venue(sv, ctx, m)   # chi gioca in casa, impianto e pubblico
	var w: Array = career_wind(sv, sim, m)
	sim.vento.set_wind(float(w[0]), float(w[1]))
	sim.vento.set_wx(float(career_weather(sv, sim, m)))   # il meteo annunciato sul cruscotto
	g.sch = Tattica.use_career_schemes(sv, sv.d.get("scheme"))
	RosaLinee.fix_lines(sv)
	g.lines = {"o": RosaLinee.match_line(sv, "lineO"), "d": RosaLinee.match_line(sv, "lineD"), "auto": Js.vero(sv.d.get("autoSub"))}
	g.inj_k = Staff.staff_injury_k(sv)
	_restituisci_forma(sv, originali)
	sim.schier.start_point(int(g.next_rec))
	sv.d = attuali
	return {"m": m, "prima": prima, "pronta": true, "presenta": not prima and not resume}


# ---- fine della partita ----

## PWA: recordMatchStats(). Dopo una partita giocata: mete, assist e difese vere di chi e' sceso in campo; `lm` e' l'ultima partita, per la scheda.
static func record_match_stats(sv: StatoCarriera) -> void:
	for p in sv.squad:
		var m: Variant = p.get("m")
		if m is Dictionary and int(m.get("pts", 0)) > 0:
			var g: int = int(m.get("g", 0))
			var a: int = int(m.get("a", 0))
			var b: int = int(m.get("dif", 0))
			Statistiche.add_stats(p, g, a, b)
			p["lm"] = {"g": g, "a": a, "b": b}
		else:
			p["lm"] = null



static func _livello_avversario(sv: StatoCarriera, partita: Dictionary) -> float:
	var rosa: Variant = partita.get("roster")
	if rosa is Array and not rosa.is_empty():
		return Potenza.roster_level(rosa)
	return float(partita.get("power", Forza.team_level(sv, str(partita.get("name", "")))))


static func _prove_partita(sv: StatoCarriera, avversario: float) -> void:
	if RegolePwa.solo_pwa:
		return
	var meta: int = ProvePotenziale.blocco(sv.int0("sgp"), Stagione.regular_games(sv))
	var durata: float = 15.0 / float(Forza.car_len(sv))
	var vivaio: int = sv.fac_lv("viv")
	for p: Dictionary in sv.squad:
		var m: Dictionary = p.get("m", {})
		var l: Variant = p.get("lm")
		if l is Dictionary:
			var punti: float = float(m.get("pts", 0))
			ProvePotenziale.partita(p, sv.season, meta, punti * durata, avversario, Vector3(l["a"], l["g"], l["b"]) * durata, vivaio)


## PWA: careerTitleAfter(wasDone,wasEuropeanChampion). Il titolo conquistato con questa partita ({text, kind}), null se non ne arriva uno.
static func career_title_after(sv: StatoCarriera, was_done: bool, was_eu_champion: bool) -> Variant:
	var eu: Variant = sv.d.get("eu")
	if sv.event == "eu" and not was_eu_champion and eu is Dictionary and eu.get("state") == "champ":
		return {"text": ("Campionesse" if Mondo.donne_ora(sv) else "Campioni") + " d\u2019Europa", "europe": true, "kind": "eu"}
	var nx: Variant = sv.d.get("next")
	if sv.event != "camp" or was_done or not bool(sv.d.get("done", false)) or not (nx is Dictionary and Js.vero(nx.get("tit"))):
		return null
	var donne: bool = Mondo.donne_ora(sv)
	if Mondo.is_us(sv):
		return {"text": "Campionesse dei Nationals" if donne else "Campioni dei Nationals", "kind": "us"}
	return {"text": ("Campionesse" if donne else "Campioni") + (" · " if Mondo.is_ln(sv) else " di ") + str(Campionato.SERIES_NAME[sv.sr]), "kind": "camp"}


## Nella PWA i giocatori della partita sono gli stessi oggetti della rosa della carriera: finita la partita, quello che e' cambiato (statistiche dopo la crescita, infortuni, contatori) si riporta alle schede.
static func _riporta_alla_rosa(sv: StatoCarriera, sim: MatchSim) -> void:
	for i in sv.squad.size():
		var o: Dictionary = sv.squad[i]
		var indice: int = i
		if i >= sim.sq.size() or sim.sq[i].full != o["full"]:
			indice = sim.sq.find_custom(func(q: GiocatoreSim) -> bool: return q.full == o["full"])
		if indice < 0:
			continue
		var p: GiocatoreSim = sim.sq[indice]
		var rosa: Array = sim.dati_iniziali.get("squad", [])
		if indice < rosa.size() and o["s"] != rosa[indice]["s"]:
			for k in p.s:
				if rosa[indice]["s"].has(k) and o["s"].has(k):
					o["s"][k] += p.s[k] - rosa[indice]["s"][k]
		else:
			o["s"] = p.s.duplicate()
		o["inj"] = int(p.inj)
		o["injNew"] = p.inj_new
		o["m"] = p.m.duplicate(true)


## PWA: recordFinishedMatch(), la parte di carriera. Chiude la partita: forma del giorno tolta, crescita in partita, statistiche, risultato (tabella, soldi, fatica, infortuni, umore, traguardi).
## Ritorna G.finish: {msg, grow: [{name, k, from, to}], mny (i conti della giornata), hurt: [{name, inj}], title, win}. Una partita si registra una volta sola.
static func chiudi(sv: StatoCarriera, ctx: ContestoCarriera, sim: MatchSim) -> Dictionary:
	var g: StatoPartita = sim.g
	if not g.in_match or Js.vero(g.recorded):
		return {}
	var win: bool = g.score[0] > g.score[1]
	var hurt: Array = []
	for p in sim.sq:
		if p.inj_new:
			hurt.append(p)
	g.recorded = true
	sim.prep.restore_form()
	var attuali: Dictionary = sv.d
	var opzioni: Dictionary = {}
	for k in ["len", "diff", "fac", "staff"]:
		if sim.dati_iniziali.has(k):
			if attuali.has(k):
				opzioni[k] = attuali[k]
			sv.d[k] = sim.dati_iniziali[k]
	var prossima: Variant = GiroStagione.next_match(sv)
	var avversario: float = _livello_avversario(sv, prossima) if prossima is Dictionary and not RegolePwa.solo_pwa else 0.0
	var sfida: Callable = Callable() if RegolePwa.solo_pwa else func(ovr: float) -> float: return ProvePotenziale.sfida(avversario - ovr)
	var crescita: Array = Progressione.match_growth(sim, 0, Potenziali.car_grow_k(sv, ctx), sfida)
	_riporta_alla_rosa(sv, sim)
	record_match_stats(sv)
	_prove_partita(sv, avversario)
	var was_done: bool = bool(sv.d.get("done", false))
	var eu: Variant = sv.d.get("eu")
	var was_eu_champion: bool = eu is Dictionary and eu.get("state") == "champ"
	# Il salvataggio aspetta la rimozione dei contatori transitori.
	var msg: String = GiroStagione.record_result(sv, ctx, win, int(g.score[0]), int(g.score[1]), false)
	var title: Variant = career_title_after(sv, was_done, was_eu_champion)
	var out: Dictionary = {"msg": msg, "grow": crescita.map(func(c: Dictionary) -> Dictionary: return {"name": c["p"].name, "k": c["k"], "from": c["from"], "to": c["to"]}),
			"mny": sv.d.get("lastMoney"), "hurt": hurt.map(func(p: GiocatoreSim) -> Dictionary: return {"name": p.name, "inj": int(p.inj)}), "title": title, "win": win}
	for o in sv.squad:
		o.erase("m")   # i contatori della partita non si salvano (squadData non li ha)
	g.finish = out
	for k in ["len", "diff", "fac", "staff"]:
		if opzioni.has(k):
			sv.d[k] = opzioni[k]
		elif sim.dati_iniziali.has(k):
			sv.d.erase(k)
	if str(sim.dati_iniziali.get("diff")) == Forza.DYN and not RegolePwa.solo_pwa:   # conta la difficolta' con cui la partita e' cominciata
		out["dyn"] = Forza.dyn_aggiorna(sv, int(sim.dati_iniziali.get("len", Forza.car_len(sv))), int(g.score[0]), int(g.score[1]))
	ctx.salva_ora()
	return out


# ---- partita simulata ----

## PWA: simInjuries(list,inj), sulle schede della carriera. Gli infortuni di una partita simulata: stessa durata di checkInjuries.
static func _infortuni_simulati(rng: Rng, lista: Array, k: float) -> void:
	for p in lista:
		if int(p.get("inj", 0)) != 0 or rng.prossimo() >= PartiteSimulate.sim_inj_p(float(p.get("cond", 100)), k):
			continue
		if rng.prossimo() < 0.1 + (0.07 if float(p["age"]) >= 32.0 else 0.0):
			p["inj"] = 5 + int(floorf(rng.prossimo() * 4.0))
		else:
			p["inj"] = 1 + int(floorf(rng.prossimo() * 3.0))
		p["injNew"] = true


## PWA: simCareerMatch(). Simula la tua prossima partita con la potenza di oggi (infortunati fuori, linee, condizione, affiatamento e morale, schemi): vale come una giocata
## (esperienza, statistiche, fatica, infortuni, risultato). Ritorna {m, su, so, win, msg, title}; {} se il campionato e' chiuso.
static func simula(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	var m: Variant = GiroStagione.next_match(sv)
	if m == null:
		return {}
	for p in sv.squad:
		p["injNew"] = false
	RosaLinee.fix_lines(sv)
	var lo: Array = RosaLinee.match_line(sv, "lineO")
	var ld: Array = RosaLinee.match_line(sv, "lineD")
	var cd: Dictionary = Forza.car_diff(sv)
	var base: float = Potenza.roster_power(m["roster"]) if m.get("roster") != null else float(m["power"]) - Potenza.PW_LV   # la rosa avversaria, senza il bonus della difficolta'
	var mia: float = Forza.my_pow(sv, true) + Forza.team_form_b(sv) * 0.8 - Litigi.malus_simulata(sv) + float(Tattica.tactic_plan(sv, m)["edge"])
	var r: Dictionary = PartiteSimulate.sim_match(ctx.rng, Difficolta.sim_scarto(mia + ctx.vantaggio - base, float(cd["liv"])), 0.0, -1, Forza.car_len(sv)) if cd.get("dyn", false) \
			else PartiteSimulate.sim_match(ctx.rng, mia + ctx.vantaggio, base + float(cd["plus"]), int(cd["ai"]), Forza.car_len(sv))   # la difficolta' vale anche qui (Dinamica: col livello decimale)
	var win: bool = r["a"] > r["b"]
	var on: Array = lo.duplicate()
	for id in ld:
		if not on.has(id):
			on.append(id)
	var gk: float = Potenziali.car_grow_k(sv, ctx)
	var avversario: float = _livello_avversario(sv, m) if not RegolePwa.solo_pwa else 0.0
	for i in sv.squad.size():
		var p: Dictionary = sv.squad[i]
		p["m"] = Preparazione.new_counters()
		if on.has(i) and int(p.get("inj", 0)) == 0:
			p["m"]["pts"] = 1
			p["m"]["sh"] = float((1 if lo.has(i) else 0) + (1 if ld.has(i) else 0)) / 2.0   # quota di mete giocate (fatShare)
			var quota: float = 1.0 if RegolePwa.solo_pwa else float(p["m"]["sh"])
			var sfida: float = 1.0 if RegolePwa.solo_pwa else ProvePotenziale.sfida(avversario - Overall.rate(p["s"], Overall.pos_of(p)))
			Progressione.grow_by(ctx.rng, p, ctx.scala_xp(Progressione.sim_parts(ctx.rng, p, quota)), Progressione.XP_ROLE[Overall.pos_of(p)] * gk * sfida)
			if not RegolePwa.solo_pwa:
				p["m"]["pts"] = float(r["a"] + r["b"]) * quota
	Statistiche.sim_match_stats(sv, ctx, int(r["a"]))
	_prove_partita(sv, avversario)
	_infortuni_simulati(ctx.rng, on.map(func(id: int) -> Dictionary: return sv.squad[id]), Staff.staff_injury_k(sv))
	var was_done: bool = bool(sv.d.get("done", false))
	var eu: Variant = sv.d.get("eu")
	var was_eu_champion: bool = eu is Dictionary and eu.get("state") == "champ"
	var msg: String = GiroStagione.record_result(sv, ctx, win, int(r["a"]), int(r["b"]), false)
	for p in sv.squad:
		p.erase("m")
	var dyn: String = Forza.dyn_aggiorna(sv, Forza.car_len(sv), int(r["a"]), int(r["b"])) if cd.get("dyn", false) else ""   # anche la simulata muove la Dinamica
	ctx.salva_ora()
	return {"m": m, "su": int(r["a"]), "so": int(r["b"]), "win": win, "msg": msg, "title": career_title_after(sv, was_done, was_eu_champion), "dyn": dyn}
