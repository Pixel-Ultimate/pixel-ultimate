class_name CarrieraUsa
extends RefCounted
## La carriera USA: avvio, obiettivi della dirigenza, fine stagione e offerte. PWA: usStartCareer, usRepStart, usObjective, usObjOk, usEndSeason, usOfferTeams, usExpectStage (35-usa/04-carriera-usa.js);
## US_RUNG, usRungBal, usObjFor (30-carriera/27-obiettivi-sponsor.js). Per il resto (rosa, mercato, allenamenti, economia, staff, progressione) usa le stesse funzioni della carriera italiana.

const US_PRIZE: Array = [3, 6, 10, 15, 20, 27, 35, 68]   # premi per i traguardi di US_STAGE, prima del moltiplicatore SR_K.U
const US_RUNG: Array = [   # la scala va dalla Conference ai Nationals
	{"id": "c5", "lvl": 0, "cr": 5, "txt": "Prime 5 della Conference", "tgt": 5, "rw": 14},
	{"id": "c4", "lvl": 0, "cr": 4, "txt": "Prime 4 della Conference", "tgt": 4, "rw": 20},
	{"id": "c3", "lvl": 0, "cr": 3, "txt": "Prime 3 della Conference", "tgt": 3, "rw": 26},
	{"id": "pin", "lvl": 1, "txt": "Play-in (i posti dipendono dalla regione)", "tgt": 3, "rw": 30},
	{"id": "nat", "lvl": 2, "txt": "Qualificazione ai Nationals", "tgt": 4, "rw": 44},
	{"id": "qf", "lvl": 4, "txt": "Quarti di finale ai Nationals", "tgt": 3, "rw": 54},
	{"id": "sf", "lvl": 5, "txt": "Semifinale ai Nationals", "tgt": 2, "rw": 62},
	{"id": "tit", "lvl": 7, "txt": "Titolo nazionale", "tgt": 1, "rw": 90},
]


## PWA: usRungBal(exp). Il gradino equilibrato secondo la posizione attesa tra i 48 club.
static func rung_bal(exp: int) -> int:
	return 6 if exp <= 2 else (5 if exp <= 6 else (4 if exp <= 14 else (3 if exp <= 24 else (2 if exp <= 36 else 1))))


## PWA: usObjFor(k,exp). L'obiettivo del contratto k secondo la posizione attesa.
static func obj_for(_sv: StatoCarriera, k: String, exp: int) -> Dictionary:
	var j: int = clampi(rung_bal(exp) + (-1 if k == "sic" else (1 if k == "amb" else 0)), 0, US_RUNG.size() - 1)
	var o: Dictionary = US_RUNG[j]
	var out: Dictionary = {"id": o["id"], "lvl": o["lvl"], "tgt": o["tgt"], "txt": o["txt"], "exp": exp, "reward": int(Js.arrotonda(float(o["rw"]) * float(Economia.SR_K["U"]) / 1.65 * float(Sponsor.SP_KIND[k]["rw"])))}
	if o.has("cr"):
		out["cr"] = o["cr"]
	return out


## PWA: usRepStart(). I club piu' prestigiosi partono con piu' reputazione (da 21 a 60).
static func rep_start(sv: StatoCarriera) -> int:
	var n: int = ClubUsa.clubs(str(sv.d["lk"])).size()
	return int(Js.arrotonda(20.0 + float(n - int(ClubUsa.team()[sv.team]["rank"])) / float(n - 1) * 40.0))


## PWA: usObjective(). Obiettivi della dirigenza secondo il livello del club tra i 48.
static func objective(sv: StatoCarriera) -> void:
	var cl: Array = ClubUsa.clubs(str(sv.d["lk"]))
	var team: Dictionary = ClubUsa.team()
	var exp: int = Obiettivi.obj_last(sv, Obiettivi.obj_exp(sv, cl, func(n: String) -> float: return -float(team[n]["rank"]), func(n: String) -> float: return Forza.team_pow(sv, n)), cl.size())
	sv.d["obj"] = obj_for(sv, "bal", maxi(1, exp - Ambizione.scatti(sv)))


## PWA: usObjOk(rank).
static func obj_ok(sv: StatoCarriera, rank: int) -> bool:
	var o: Variant = sv.d.get("obj")
	return o is Dictionary and int(sv.d["us"].get("stage", 0)) >= int(o["lvl"]) and (not Js.vero(o.get("cr")) or rank <= int(o["cr"]))


## PWA: usExpectStage(rank). Fase che ci si aspetta di raggiungere con la posizione di adesso: 1ª Nationals, 2ª-3ª Play-in, poi fuori.
static func expect_stage(rank: int) -> int:
	return 3 if rank == 1 else (1 if rank <= 3 else 0)


## PWA: usOfferTeams(). Offerte per i tuoi giocatori: dai club della stessa lega piu' forti del tuo.
static func offer_teams(sv: StatoCarriera) -> Array:
	var team: Dictionary = ClubUsa.team()
	var me: int = int(team[sv.team]["rank"])
	var rost: Dictionary = sv.d.get("rost", {})
	var clubs: Array = ClubUsa.clubs(str(sv.d["lk"]))
	var up: Array = clubs.filter(func(n: String) -> bool: return n != sv.team and int(team[n]["rank"]) < me and rost.has(n) and Js.vero(rost[n]) and rost[n].size() < 22)
	return up if not up.is_empty() else clubs.filter(func(n: String) -> bool: return n != sv.team and rost.has(n) and Js.vero(rost[n]) and rost[n].size() < 22)


## PWA: usStartCareer(name,opt). Inizia una carriera USA con il club scelto. opt: {coach, slot, help, season, carry}.
static func start_career(nome: String, ctx: ContestoCarriera, opt: Dictionary = {}) -> StatoCarriera:
	var sv: StatoCarriera = StatoCarriera.new()
	var season: int = int(opt.get("season", 1))
	var team: Dictionary = ClubUsa.team()
	var lk: String = Mondo.club_lega(nome)
	sv.d = {"v": StatoCarriera.SALVATAGGIO_V, "team": nome, "seed": int(floorf(ctx.rng.prossimo() * 1.0e9)), "sr": team[nome]["series"], "lk": lk, "season": season, "event": "camp",
			"eu": {"s": season, "state": "on", "nat": null, "it": null, "cash": 0}, "help": bool(opt.get("help", false)), "mem": {}, "realAB": 1, "rv": 3, "realv": 2, "realAI": 1, "slot": int(opt.get("slot", 1))}
	sv.d["coach"] = Allenatore.norm(opt.get("coach"), func() -> float: return ctx.rng.prossimo())
	sv.d["start"] = "cuore"
	StagioneUsa.init(sv, nome)
	var seed: String = Js.stringa(sv.d["seed"])
	var rost: Dictionary = {}
	for n in ClubUsa.clubs(lk):
		if n != nome:
			rost[n] = RoseUsa.us_roster(n, seed, {}, season)
	sv.d["rost"] = rost
	sv.d["squad"] = RoseUsa.us_roster(nome, "preview|" + nome, {}, season).map(func(o: Dictionary) -> Dictionary: return AvvioCarriera.da_voce_roster(o))   # la tua rosa: quella del club, come per le avversarie
	RosaLinee.apply_surnames(sv)
	RicambioEstero.porta_a_oggi(sv, opt)
	GiroStagione.begin_season(sv, ctx)
	sv.d.merge(opt.get("carry", {}), true)   # se arrivi da un altro campionato: allenatore, storico e traguardi restano tuoi
	AvvioCarriera.career_init(sv, ctx)
	Notizie.news(sv, "Inizia la carriera con %s nella %s di %s. In panchina: %s." % [nome, StagioneUsa.conf_name(team[nome]["conf"]), StagioneUsa.league_name(lk), Allenatore.nome(sv)])
	return sv


## PWA: usEndSeason(). Fine stagione (chiamata da endSeason quando i Nationals sono finiti).
static func end_season(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var U: Dictionary = sv.d["us"]
	var rank: int = Calendario.ranking(sv.d["tab"], sv.d["mem"][sv.sr]).find(sv.team) + 1
	var st: int = int(U.get("stage", 0))
	var champ: Variant = U["nat"]["champ"] if (U.get("nat") != null and Js.vero(U["nat"].get("champ"))) else null
	var tit: bool = champ == sv.team
	Dinamica.chal_eval(sv)   # la sfida della dirigenza si giudica prima dei premi
	var short: String
	if tit:
		short = "Siete campionesse dei Nationals!" if Mondo.donne_ora(sv) else "Siete campioni degli Stati Uniti!"
	elif st == 0:
		short = "Fuori dai Play-in (%d° nella %s)." % [rank, StagioneUsa.conf_name(U["cf"])]
	else:
		short = {1: "Eliminati ai Play-in.", 2: "Eliminati nel girone dei Nationals.", 3: "Eliminati ai prequarti dei Nationals.", 4: "Eliminati ai quarti dei Nationals.", 5: "Eliminati in semifinale ai Nationals.", 6: "Finale dei Nationals persa."}[st]
	var prize: int = int(Js.arrotonda(float(US_PRIZE[st]) * float(Economia.SR_K[sv.sr])))
	var ok: bool = obj_ok(sv, rank)
	sv.d["cash"] = sv.cash + prize
	var obj_pay: int = Sponsor.sp_payout(sv, ok, tit)
	sv.d["cash"] = sv.cash + obj_pay
	var clubs: Array = ClubUsa.clubs(str(sv.d["lk"]))
	sv.d["lastRk"] = {"s": sv.season, "t": sv.team, "lk": sv.d["lk"], "sr": sv.sr, "rank": 1 if tit else StagioneUsa.pos(sv, sv.team), "n": clubs.size()}   # per gli obiettivi della stagione dopo: posizione nel ranking nazionale, il campione e' primo
	var obj: Variant = sv.d.get("obj")
	if obj is Dictionary:
		if ok or obj_pay != 0:
			sv.d["rep"] = clampf(sv.rep + 3.0 + minf(4.0, maxf(0.0, float(st - int(obj["lvl"])))), 0.0, 100.0)
		else:
			sv.d["rep"] = clampf(sv.rep - 4.0, 0.0, 100.0)
	if tit:
		sv.d["rep"] = clampf(sv.rep + 6.0, 0.0, 100.0)
	sv.d["fans"] = clampf(Tifosi.fans_of(sv) + [-3.0, -1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 6.0][st], 0.0, 100.0)
	sv.d["done"] = true
	sv.d["po"] = null
	sv.d["poRes"] = null
	sv.d["next"] = {"mem": sv.d["mem"], "sr": sv.sr, "rank": rank, "short": short, "qual": false, "tit": tit, "champs": {sv.sr: champ}, "po": null, "prize": prize, "objOk": obj_pay != 0, "objPay": obj_pay,
			"us": {"stage": st, "champ": champ, "conf": U["cf"], "pos": StagioneUsa.pos(sv, sv.team)}}
	if champ != null and U.get("nat") != null:
		var ko: Array = U["nat"]["ko"]
		var fin: Variant = ko[3][0] if (ko.size() > 3 and ko[3] != null) else null
		if fin != null:
			var alb: Array = [{"s": sv.season, "champ": champ, "run": fin[1] if fin[0] == champ else fin[0], "sc": [maxi(fin[2], fin[3]), mini(fin[2], fin[3])]}]
			alb.append_array(sv.d.get("usAlb", []))
			sv.d["usAlb"] = alb.slice(0, 60)
	Dinamica.season_end_dyn(sv, rank)   # sfida della dirigenza e obiettivi personali
	PremiStagione.season_awards(sv, ctx, rank, null)
	var hist: Array = sv.d.get("hist", [])
	if not hist.is_empty() and hist[0].get("season") == sv.season:
		hist[0]["us"] = {"stage": st, "champ": champ, "conf": U["cf"], "pos": StagioneUsa.pos(sv, sv.team)}
	Traguardi.ach_check(sv)
	Notizie.news(sv, "Stagione %d conclusa: %s Premio di %d crediti%s." % [sv.season, short, prize, (", bonus dello sponsor (+%d)" % obj_pay if obj_pay != 0 else ", lo sponsor non paga il bonus") if obj is Dictionary else ""])
