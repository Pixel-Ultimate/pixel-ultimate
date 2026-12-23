class_name AvvioCarriera
extends RefCounted
## L'inizio di una carriera. PWA: startCareer (30-carriera/03-calendario-stagione.js), careerInit (30-carriera/04-rosa-linee.js), newPlayer e setSquad (10-sim/01-nucleo.js, 12-allenamenti-rose.js).
## Solo il campionato italiano, partenza «dal cuore» (la partenza da subentrato, reliefOffer e reliefStart, arriva con la scelta della squadra) e carriera nuova: i rami per i salvataggi della PWA
## (che non si importano) non ci sono. Ganci del contesto: `mercato` (buildMarket) e `salva`.


## setSquad(list): da una voce di rosa (come la danno Italia.rosa_anteprima e simili) al giocatore della carriera, con i valori predefiniti di newPlayer e setSquad.
static func da_voce_roster(o: Dictionary) -> Dictionary:
	var nome: Variant = o.get("full") if o.get("full") else o["n"]
	var p: Dictionary = {"name": o["n"], "label": o.get("label") if o.get("label") else o["n"], "full": nome, "sur": o.get("sur", ""), "gen": bool(o.get("gen", false)), "f": bool(o.get("f", false)),
			"role": o["r"], "r": o["r"], "tl": o["tl"], "tf": o["tf"], "tv": o["tv"], "age": o["age"], "tal": int(Js.arrotonda(float(o["tl"] + o["tf"] + o["tv"]) / 3.0)), "tr": false,
			"trait": o["trait"] if o.has("trait") else Tratti.trait_for(str(nome), o["s"], o["r"]), "dev": o["dev"] if o.get("dev") else Tratti.dev_of(str(nome)),
			"cond": o["cond"] if o.get("cond") != null else 100, "sk": o["sk"] if o.get("sk") != null else 1, "car": o.get("car"), "s": (o["s"] as Dictionary).duplicate(), "inj": 0, "abs": 0, "hang": 0.0, "raise": 0.0,
			"aw": [], "ret": 0, "retHold": 0, "injC": 0, "injBig": 0, "idle": 0, "mood": 0, "prom": 0, "rw": 0, "sad": 0, "ext": 0, "nick": "", "lm": null, "ti": 0, "tk": 0.0, "pri": 0, "hist": [], "injNew": false,
			"look": Aspetto.make_look(str(nome), bool(o.get("f", false)))}
	if o.get("pos") != null:
		p["pos"] = o["pos"]
	if o.get("ae"):
		p["ae"] = 1
	if o.get("star") == true:
		p["star"] = true
		p["nat"] = o.get("nat")
	_porta_storia(o, p)
	for campo: String in ProfiliPotenziale.CAMPI:
		if o.has(campo):
			var valore: Variant = o[campo]
			p[campo] = valore.duplicate(true) if valore is Dictionary else valore
	return p


## setSquad, seconda parte: chi arriva da un'altra squadra tiene la sua storia (nella voce di rosa nk, ex e hi sono soprannome, anni di contratto in piu' e storico).
## `ra`, l'eta' a cui pensa di smettere, e' calcolata una volta sola: ricalcolarla dopo la sposterebbe in avanti.
static func _porta_storia(o: Dictionary, p: Dictionary) -> void:
	for k in ["inj", "abs", "ret", "retHold", "injC", "injBig", "idle", "mood", "prom", "rw", "sad", "ti"]:
		p[k] = int(o[k]) if o.get(k) != null else 0
	for k in ["hang", "raise", "tk"]:
		p[k] = float(o[k]) if o.get(k) != null else 0.0
	p["tr"] = Js.vero(o.get("tr"))
	p["pri"] = 1 if Js.vero(o.get("pri")) else 0
	p["ext"] = int(o["ex"]) if o.get("ex") != null else 0
	p["nick"] = str(o["nk"]) if Js.vero(o.get("nk")) else ""
	p["lm"] = o["lm"] if Js.vero(o.get("lm")) else null
	p["aw"] = (o["aw"] as Array).duplicate(true) if o.get("aw") is Array else []
	p["hist"] = (o["hi"] as Array).duplicate(true) if o.get("hi") is Array else []
	for k in ["ra", "spec", "goal"]:
		if o.get(k) != null:
			p[k] = o[k]


## PWA: startCareer(name,opt) (parte). Sceglie l'avvio secondo la lega del club: USA, lega europea o Italia.
static func inizia(nome: String, ctx: ContestoCarriera, opt: Dictionary = {}) -> StatoCarriera:
	if ClubUsa.team().has(nome):
		return CarrieraUsa.start_career(nome, ctx, opt)   # campionato USA
	if FormatiLeghe.by().has(nome):
		return CarrieraLega.start_career(nome, ctx, opt)   # leghe europee
	return avvia(nome, ctx, opt)


## PWA: startCareer(name,opt). Una carriera nuova con la squadra scelta. opt: {coach, slot, help, season}. Ritorna lo stato (e il generatore del contesto avanza come nella PWA).
static func avvia(nome: String, ctx: ContestoCarriera, opt: Dictionary = {}) -> StatoCarriera:
	var it: Dictionary = Dati.italia()
	var team: Dictionary = it["team"]
	var sv: StatoCarriera = StatoCarriera.new()
	var season: int = int(opt.get("season", 1))
	sv.d = {"v": StatoCarriera.SALVATAGGIO_V, "team": nome, "seed": int(floorf(ctx.rng.prossimo() * 1.0e9)), "sr": team[nome]["series"] if team.has(nome) else "C", "season": season, "event": "camp",
			"eu": {"s": season, "state": "on", "nat": null, "it": null, "cash": 0}, "help": bool(opt.get("help", false)),
			"mem": {"A": (it["serie"]["A"] as Array).duplicate(), "B": (it["serie"]["B"] as Array).duplicate(), "C": (it["serie"]["C"] as Array).duplicate()}, "realAB": 1, "rv": 3, "slot": int(opt.get("slot", 1))}
	sv.d["coach"] = Allenatore.norm(opt.get("coach"), func() -> float: return ctx.rng.prossimo())
	sv.d["start"] = "sub" if opt.get("relief") else "cuore"
	var rost: Dictionary = {}
	for n in team:
		if n != nome:
			rost[n] = Italia.rosa_avversaria(n, str(sv.d["seed"]))
	sv.d["rost"] = rost
	if it["real"].has(nome):
		sv.d["realv"] = 2
		sv.d["squad"] = Italia.rosa_anteprima(nome).map(func(o: Dictionary) -> Dictionary: return da_voce_roster(o))
		RosaLinee.apply_surnames(sv)
	else:
		sv.d["squad"] = []   # senza giocatori veri la rosa parte dai nomi di base (carriere con club senza rosa vera: non in Italia)
	RicambioEstero.porta_a_oggi(sv, opt)
	GiroStagione.begin_season(sv, ctx)
	sv.d.merge(opt.get("carry", {}), true)   # se arrivi da un altro campionato: allenatore, storico e traguardi restano tuoi
	career_init(sv, ctx)
	if opt.get("relief"):
		Allenatore.relief_start(sv, ctx)
	else:
		Notizie.news(sv, "Inizia la carriera con %s in %s. In panchina: %s." % [nome, Campionato.SERIES_NAME[sv.sr], Allenatore.nome(sv)])
	return sv


## PWA: careerInit(), per una carriera nuova: i campi che mancano prendono il valore di partenza.
static func career_init(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if not RegolePwa.solo_pwa:
		sv.d["nomi_v"] = Identita.NOMI_V   # nasce gia' con i nomi nuovi: alla rilettura non c'e' niente da aggiornare
	if sv.d.get("cash") == null:
		sv.d["cash"] = maxi(int(Js.arrotonda(70.0 * float(Economia.SR_K[sv.sr]))), Economia.wage_bill(sv) * 4)
	if sv.d.get("rep") == null:
		sv.d["rep"] = CarrieraUsa.rep_start(sv) if Mondo.is_us(sv) else (CarrieraLega.rep_start(sv) if Mondo.is_ln(sv) else 60 if sv.sr == "A" else (40 if sv.sr == "B" else 20))
	for k in ["fac", "staff", "duo", "facKeep", "tips", "rec", "troph"]:
		if sv.d.get(k) == null:
			sv.d[k] = {}
	if sv.d.get("facDays") == null:
		sv.d["facDays"] = {}
	if sv.d.get("tInt") == null:
		sv.d["tInt"] = 1
	if sv.d.get("dom") == null:
		sv.d["dom"] = 0
	if sv.d.get("facRnd") == null:
		sv.d["facRnd"] = sv.round if sv.event == "camp" else 0
	if sv.d.get("fans") == null:
		sv.d["fans"] = sv.d["rep"]
	if sv.d.get("chem") == null:
		sv.d["chem"] = 50
	if sv.d.get("mor") == null:
		sv.d["mor"] = 60
	for k in ["alerts", "news", "hist", "hof", "former", "story"]:
		if sv.d.get(k) == null:
			sv.d[k] = []
	if sv.d.get("riv") == null and sv.d.get("mem") != null and sv.d.get("sched") != null:
		Campionato.pick_rival(sv, ctx)
	if sv.d.get("goalsS") != sv.season and sv.d.get("sched") != null and sv.d.get("cash") != null:
		ProgressioneClub.goals_assign(sv)
	if sv.d.get("autoSub") == null:
		sv.d["autoSub"] = true
	if not sv.d.get("lineO") or not sv.d.get("lineD"):
		RosaLinee.auto_lines(sv)
	RosaLinee.fix_lines(sv)
	if sv.d.get("obj") == null and sv.d.get("tab") != null:
		Obiettivi.set_objective(sv, ctx)
	if sv.d.get("sp") == null and sv.d.get("obj") != null:
		Sponsor.sp_default(sv, ctx)
	if sv.d.get("red") == null:
		sv.d["red"] = {"n": 0, "w": 0}
	for k in ["fin", "fa", "abroad"]:
		if sv.d.get(k) == null:
			sv.d[k] = []
	ProfiliPotenziale.inizializza_bacini(sv)
	if sv.d.get("market") == null or sv.d.get("mkStars") != 3:
		if ctx.mercato.is_valid():
			ctx.mercato.call(sv, ctx)
		sv.d["mkStars"] = 3
	CampionatoIA.league_anchors(sv)
	for p in sv.squad:
		VitaGiocatori.ret_anchor(p)
	Allenatore.init(sv)
	Staff.init(sv)
	if sv.d.get("ach") == null:
		sv.d["ach"] = {}
		if sv.d.get("sched") != null and sv.d.get("mem") != null:
			Traguardi.ach_check(sv, true)
	if sv.d.get("alb") == null:
		sv.d["alb"] = []
	if not sv.d.get("lifeV"):
		sv.d["lifeV"] = 1
		if sv.d.get("sched") != null:
			VitaGiocatori.retire_check(sv, ctx, "start")
	Bilancio.wage_warn(sv, ctx)
