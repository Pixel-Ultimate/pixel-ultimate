class_name Bilancio
extends RefCounted
## Il bilancio previsionale, l'avviso d'inizio stagione e il preventivo dei contratti dello staff. PWA: budgetForecast, wageWarn (30-carriera/16-bilancio.js), staffQuoteHTML (50-schermate/13-staff.js, solo i numeri);
## il riquadro HTML (budgetHTML) e' interfaccia.


## PWA: budgetForecast(). Che cosa succede ai conti da qui alla fine del campionato (una stima, non una promessa).
static func budget_forecast(sv: StatoCarriera, ctx: ContestoCarriera) -> Dictionary:
	var out: Dictionary = {"left": 0, "inc": 0, "gate": 0.0, "rent": 0.0, "spon": 0.0, "wb": 0.0, "trv": 0.0, "wage": 0, "up": 0, "stf": 0, "prize": 0, "obj": 0, "now": sv.cash, "winP": 0.0}
	if sv.event == "eu" or not (sv.d.get("sched") is Array) or sv.d.get("done", false):
		return out
	var names: Array = sv.d["mem"][sv.sr]
	var ui: int = names.find(sv.team)
	var me: float = Forza.match_pow(sv, sv.team) + Forza.team_form_b(sv) * 0.8
	var pr: float = EconomiaPartita.tix_price(sv, ctx)
	var cap: int = EconomiaPartita.stad_cap(sv, ctx)
	var pw: float = 0.0
	var rest: Array = []
	var sched: Array = sv.d["sched"]
	if Mondo.is_us(sv) and sv.d["us"]["ph"] == "reg":   # USA: giornate di Conference e interregionali nel loro ordine (US_CAL), casa e trasferta si alternano a ogni partita
		var nc: int = sv.round
		var nx: int = int(sv.d["us"].get("xn", 0))
		var k: int = sv.int0("sgp")
		for i in range(int(sv.d["us"].get("ci", 0)), StagioneUsa.US_CAL.size()):
			if StagioneUsa.US_CAL[i] == "c":
				var pa: Variant = null
				if nc < sched.size():
					for m in sched[nc]:
						if m[0] == ui or m[1] == ui:
							pa = m
							break
				nc += 1
				if pa != null:
					rest.append([names[pa[1] if pa[0] == ui else pa[0]], EconomiaPartita.venue_alt(sv, k)])
			else:
				var o: String = StagioneUsa.cross_opp(sv, nx)
				nx += 1
				if o != "":
					rest.append([o, EconomiaPartita.venue_alt(sv, k)])
			k += 1
	else:
		for r in range(sv.round, sched.size()):
			var pa2: Variant = null
			for m in sched[r]:
				if m[0] == ui or m[1] == ui:
					pa2 = m
					break
			if pa2 == null:
				continue
			rest.append([names[pa2[1] if pa2[0] == ui else pa2[0]], EconomiaPartita.venue_alt(sv, r)])
	var n_reg: int = Stagione.regular_games(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	var diff_c: Dictionary = Forza.car_diff(sv)
	for x in rest:
		var on: String = x[0]
		var v: String = x[1]
		var edge: float = Tattica.tactic_plan(sv, {"name": on, "roster": rost.get(on)})["edge"]
		var divario: float = me + edge - Forza.match_pow(sv, on)
		var diff: float = divario - float(diff_c["plus"]) + PartiteSimulate.SIM_DIFF[int(diff_c["ai"])] if RegolePwa.solo_pwa else Forza.scarto_rapido(divario, diff_c, sv)
		var p: float = PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(diff), Forza.car_len(sv))
		out["rent"] += EconomiaPartita.stadium_rent(sv, sv.int0("sgp") + out["left"], n_reg)
		out["left"] += 1
		pw += p
		if v == "H":
			var d: int = EconomiaPartita.demand_exp(sv, ctx, on)
			out["gate"] += minf(float(cap), float(d)) * pr
		else:
			out["trv"] += EconomiaPartita.travel_cost(sv, ctx)
		var sp: Variant = sv.d.get("sp")
		out["spon"] += float(sp["fix"]) if sp is Dictionary else 0.0
		out["wb"] += p * float(EconomiaPartita.win_bonus(sv, ctx, {"name": on}, v)["v"])
	out["winP"] = pw / out["left"] if out["left"] != 0 else 0.0
	out["inc"] = int(Js.arrotonda(out["gate"] + out["rent"] + out["spon"] + out["wb"]))
	out["gate"] = int(Js.arrotonda(out["gate"]))
	out["wb"] = int(Js.arrotonda(out["wb"]))
	out["wage"] = Economia.wage_bill(sv) * out["left"]
	out["up"] = Economia.fac_upkeep(sv) * out["left"]
	var stf: int = 0
	for k in Staff.STAFF_ORDINE:
		stf += Staff.remaining(sv, k, out["left"])
	out["stf"] = stf
	var n: int = names.size()
	var rank: int = Campionato.my_rank(sv)
	out["prize"] = int(Js.arrotonda(float(n - rank + 1) * 3.0 * float(Economia.SR_K[sv.sr])))
	out["rank"] = rank
	out["obj"] = int(sv.d["obj"]["reward"]) if Obiettivi.obj_met(sv, rank) else 0
	if Mondo.is_ln(sv):   # leghe europee: come in Italia, secondo la posizione nel girone
		out["prize"] = int(Js.arrotonda(float(maxi(1, n - rank + 1)) * 3.0 * float(Economia.SR_K[sv.sr])))
	if Mondo.is_us(sv):   # USA: il premio dipende da quanto si va avanti, non dalla classifica
		var st: int = CarrieraUsa.expect_stage(rank)
		out["prize"] = int(Js.arrotonda(float(CarrieraUsa.US_PRIZE[st]) * float(Economia.SR_K["U"])))
		var ob: Variant = sv.d.get("obj")
		out["obj"] = int(ob["reward"]) if (ob is Dictionary and st >= int(ob["lvl"]) and (not Js.vero(ob.get("cr")) or rank <= int(ob["cr"]))) else 0
	out["end"] = int(Js.arrotonda(float(sv.cash + out["inc"] - out["trv"] - out["wage"] - out["up"] - out["stf"])))
	out["after"] = out["end"] + out["prize"] + out["obj"]
	return out


## Solo app: dopo quante partite la cassa va sotto zero se si va avanti cosi', con una spesa subito (`ora`) e una in piu' a ogni partita (`a_partita`).
## -1 = non succede entro la prossima stagione; 0 = subito. Conta tutto cio' che il bilancio previsionale conosce, premi di fine stagione compresi.
static func rosso_fra(sv: StatoCarriera, ctx: ContestoCarriera, ora: float, a_partita: float = 0.0) -> int:
	var cassa: float = float(sv.cash) - ora
	if cassa < 0.0:
		return 0
	var f: Dictionary = budget_forecast(sv, ctx)
	var restano: int = int(f["left"])
	if restano == 0:
		return -1
	var perdita: float = a_partita - float(f["inc"] - f["trv"] - f["wage"] - f["up"] - f["stf"]) / float(restano)
	if perdita <= 0.0:
		return -1
	var n: int = int(floorf(cassa / perdita)) + 1
	if n <= restano:
		return n
	cassa += float(f["prize"] + f["obj"]) - perdita * float(restano)   # la stagione dopo, allo stesso ritmo
	n = int(floorf(cassa / perdita)) + 1
	return restano + n if n <= restano + sv.int0("sgp") else -1


## La frase da mostrare prima di firmare; vuota se i conti reggono.
static func avviso_rosso(sv: StatoCarriera, ctx: ContestoCarriera, ora: float, a_partita: float = 0.0) -> String:
	var n: int = rosso_fra(sv, ctx, ora, a_partita)
	if n < 0:
		return ""
	if n == 0:
		return "Attenzione: con questa spesa la cassa va subito in rosso."
	return "Attenzione: a questo ritmo sei in rosso fra una partita." if n == 1 else "Attenzione: a questo ritmo sei in rosso fra %d partite." % n


## PWA: staffQuoteHTML(k,level,cost). Le righe della conferma di un contratto: [voce, crediti]. `level` -1: lo stipendio di oggi; per la rescissione level e cost sono 0.
static func staff_quote(sv: StatoCarriera, ctx: ContestoCarriera, k: String, level: int, cost: int) -> Array:
	var f: Dictionary = budget_forecast(sv, ctx)
	var delta: int = cost - Staff.remaining(sv, k)
	var righe: Array = []
	if cost != 0:
		righe.append(["Costo della firma", cost])
	righe.append(["Stipendio a stagione", Staff.annual(sv, k, level)])
	if int(f["left"]) != 0:
		righe.append(["Cassa prevista prima dei premi", int(f["end"]) - delta])
		righe.append(["Cassa prevista dopo i premi", int(f["after"]) - delta])
	else:
		righe.append(["Cassa dopo la firma", sv.cash - cost])
	return righe


## PWA: wageWarn(). A inizio stagione: se con questa rosa i conti vanno sotto zero prima dei premi, la dirigenza lo scrive subito nella Posta (una volta per stagione).
static func wage_warn(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if sv.d.get("cash") == null or sv.d.get("wWarn") == sv.season or sv.squad.is_empty() or sv.round > 0 or sv.event == "eu":
		return
	var f: Dictionary = budget_forecast(sv, ctx)
	if f["left"] == 0 or f["end"] >= 0:
		return
	sv.d["wWarn"] = sv.season
	var lots: bool = sv.squad.size() > Economia.WAGE_FULL + 2
	var costo: String
	if f["wage"] > f["inc"]:
		costo = "Con %sgli stipendi (circa %d a partita) costano più di quanto entra dalle partite." % [("una rosa di %d giocatori " % sv.squad.size()) if lots else "questa rosa ", Economia.wage_bill(sv)]
	else:
		costo = "Le spese previste superano ciò che resta in cassa e che entrerà."
	Notizie.alert_add(sv, "dir", "Previsioni dei conti: a questo ritmo la stagione chiude in rosso, con la cassa intorno a %d crediti all’ultima giornata (prima dei premi). %s Con i conti sotto zero il mercato si ferma e il morale cala: %s" % [f["end"], costo, "valuta di cedere qualche riserva (le prime cessioni rendono di più)." if lots else "valuta una cessione o rimanda le spese."])
