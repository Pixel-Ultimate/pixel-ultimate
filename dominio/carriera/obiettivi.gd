class_name Obiettivi
extends RefCounted
## L'obiettivo stagionale della dirigenza e dello sponsor. PWA: setObjective, setObjectiveBase (30-carriera/07-obiettivi-statistiche-premi.js); objExp, objTargets, euOn, euStageNow, objCtx, objMk, objFor,
## OBJ_LAST_UP/DN, objLast, objBase, objMet (30-carriera/27-obiettivi-sponsor.js). Solo il campionato italiano: USA ed Europa arrivano con la tappa M9.

const OBJ_LAST_UP: float = 0.65
const OBJ_LAST_DN: float = 0.35


## PWA: objExp(names,cat,pow). La posizione attesa: mescola forza vera della rosa e ordine «da catalogo» (sempre meno, stagione dopo stagione).
static func obj_exp(sv: StatoCarriera, names: Array, cat: Callable, pw: Callable) -> int:
	var w: float = maxf(0.0, 0.5 - 0.1 * float(sv.season - 1))
	var zf: Callable = func(f: Callable) -> Callable:
		var v: Array = names.map(func(n: String) -> float: return f.call(n))
		var m: float = 0.0
		for x in v:
			m += x
		m /= v.size()
		var q: float = 0.0
		for x in v:
			q += (x - m) * (x - m)
		var s: float = sqrt(q / v.size())
		if s == 0.0 or is_nan(s):
			s = 1.0
		return func(n: String) -> float: return (f.call(n) - m) / s
	var zr: Callable = zf.call(pw)
	var zc: Callable = zf.call(func(n: String) -> float:
		var c: float = cat.call(n)
		return c if is_finite(c) else pw.call(n))
	var sc: Callable = func(n: String) -> float: return w * zc.call(n) + (1.0 - w) * zr.call(n)
	var ord: Array = Js.ordina_stabile(names, func(a: String, b: String) -> float: return sc.call(b) - sc.call(a))
	return ord.find(sv.team) + 1


## PWA: objTargets(exp,n,safe). I tre traguardi (posizioni) per un club che ci si aspetta chiuda `exp`-esimo su n.
static func obj_targets(exp: int, n: int, safe: int) -> Dictionary:
	var amb: int = maxi(1, int(Js.arrotonda(float(exp) * (0.5 + 0.2 * float(exp) / float(n)))))
	var bal: int = exp + (1 if exp >= 5 else 0)
	var sic: int = mini(exp + maxi(2, int(Js.arrotonda(float(exp) * 0.3))), safe)
	bal = maxi(bal, amb + 1)
	sic = maxi(sic, bal + 1)
	sic = mini(sic, n - 1)
	bal = mini(bal, sic - 1)
	amb = maxi(1, mini(amb, bal - 1))
	return {"sic": sic, "bal": bal, "amb": amb}


## PWA: euOn(). L'Europa e' in corso per chi gioca nella serie piu' alta.
static func eu_on(sv: StatoCarriera) -> bool:
	var eu: Variant = sv.d.get("eu")
	var alto: bool = (StagioneLega.tiers(sv)[0]["id"] == sv.d["ln"]["tier"]) if Mondo.is_ln(sv) else sv.sr == "A"
	return bool(sv.d.get("euUnlocked", false)) and eu is Dictionary and eu.get("state") == "on" and not Mondo.is_us(sv) and alto


## PWA: euStageNow(). 0 girone, 1 prequarti, 2 quarti, 3 semifinale, 4 finale (e titolo); -1 senza edizione.
static func eu_stage_now(sv: StatoCarriera) -> int:
	var eu: Variant = sv.d.get("eu")
	return int(eu.get("stage", 0)) if (eu is Dictionary and eu.get("nat")) else -1


## PWA: objCtx(). Com'e' fatta la divisione in cui giochi (Italia).
static func obj_ctx(sv: StatoCarriera) -> Dictionary:
	if Mondo.is_ln(sv):
		var cp: Dictionary = StagioneLega.comp(sv)
		var D: Dictionary = FormatiLeghe.season_def(str(sv.d["lk"]), sv.d["ln"].get("T"))
		var tiers: Array = D["tiers"]
		var ti: int = 0
		for i in tiers.size():
			if tiers[i]["id"] == sv.d["ln"]["tier"]:
				ti = i
		var n: int = (cp["clubs"] as Array).size()
		var down: int = int(D["mv"][ti]) if ti < tiers.size() - 1 else 0
		var up: int = int(D["mv"][ti - 1]) if ti > 0 else 0
		var by: Dictionary = FormatiLeghe.by()
		return {"names": cp["clubs"], "n": n,
			"cat": func(x: String) -> float: return float(by[x]["p"]) if by.has(x) else NAN,
			"pow": func(x: String) -> float: return StagioneLega.lp(sv, x),
			"up": up, "safe": n - (down if down != 0 else 1),
			"title": ("Titolo %s" % D["de"]) if ti == 0 else ("Primo posto in %s" % tiers[ti]["name"]),
			"upTxt": ("Promozione in %s" % tiers[ti - 1]["name"]) if ti > 0 else "",
			"eu": int(D["eu"]) if ti == 0 else 0,
			"low": func(_t: int) -> String: return ("Salvezza (non tra le ultime %d)" % down) if down != 0 else "Non chiudere ultimi"}
	var names: Array = sv.d["mem"][sv.sr]
	var n2: int = names.size()
	var top: bool = sv.sr == "A"
	var team: Dictionary = Dati.italia()["team"]
	return {"names": names, "n": n2,
		"cat": func(x: String) -> float: return float(team[x]["power"]) if team.has(x) else NAN,
		"pow": func(x: String) -> float: return Forza.team_pow(sv, x),
		"up": 0 if top else Campionato.PROMO, "safe": n2 - Campionato.PROMO,
		"title": "Scudetto" if top else "Primo posto in %s" % Campionato.SERIES_NAME[sv.sr],
		"upTxt": "Promozione in %s" % Campionato.SERIES_NAME["B" if sv.sr == "C" else "A"],
		"eu": 3 if top else 0,
		"low": func(t: int) -> String:
			if t >= n2 - 1:
				return "Non chiudere ultimi"
			return ("Fuori dalle ultime %d" % Campionato.PROMO) if sv.sr == "C" else ("Salvezza (non tra le ultime %d)" % Campionato.PROMO)}


## PWA: objMk(t,c,exp,k). Costruisce un obiettivo per il contratto k (sic, bal, amb).
static func obj_mk(sv: StatoCarriera, ctx: ContestoCarriera, t: int, c: Dictionary, exp: int, k: String) -> Dictionary:
	var o: Dictionary = {"tgt": t, "exp": exp}
	if t <= 1:
		o["txt"] = c["title"]
	elif c["up"] >= 2 and t == c["up"]:
		o["promo"] = 1
		o["txt"] = c["upTxt"]
	elif c["eu"] != 0 and t == c["eu"]:
		o["txt"] = "Posto all’EUCF (prime %d)" % t
	elif t >= c["safe"]:
		o["txt"] = c["low"].call(t)
	else:
		o["txt"] = "Prime %d in classifica" % t
	var rw: float = float(36 + (c["n"] - t) * 4) * EconomiaPartita.eco_k(sv, ctx) * float(Sponsor.SP_KIND[k]["rw"])
	if k == "amb" and eu_on(sv) and c["eu"] != 0:
		o["eu"] = 3 if exp <= 2 else 2
		o["txt"] += " + %s all’EUCF" % ("semifinale" if o["eu"] == 3 else "quarti di finale")
		rw *= 1.35
	o["reward"] = int(Js.arrotonda(rw))
	return o


## PWA: objFor(k,exp).
static func obj_for(sv: StatoCarriera, ctx: ContestoCarriera, k: String, exp: int) -> Dictionary:
	var c: Dictionary = obj_ctx(sv)
	var T: Dictionary = obj_targets(exp, c["n"], c["safe"])
	return obj_mk(sv, ctx, T[k], c, exp, k)


## PWA: objLast(exp,n). L'ultimo campionato conta: la posizione attesa si sposta verso dove sei arrivato.
static func obj_last(sv: StatoCarriera, exp: int, n: int) -> int:
	var L: Variant = sv.d.get("lastRk")
	if not (L is Dictionary) or int(L["s"]) != sv.season - 1 or L["t"] != sv.team or L.get("lk") != sv.d.get("lk") or L["sr"] != sv.sr or not (L["n"] > 1):
		return exp
	var r: int = clampi(int(Js.arrotonda(1.0 + float(L["rank"] - 1) * float(n - 1) / float(L["n"] - 1))), 1, n)
	return clampi(int(Js.arrotonda(float(exp) + float(r - exp) * (OBJ_LAST_UP if r < exp else OBJ_LAST_DN))), 1, n)


## PWA: objBase(). L'obiettivo della dirigenza = quello equilibrato.
static func obj_base(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if Mondo.is_us(sv):
		CarrieraUsa.objective(sv)   # obiettivi del campionato USA
		return
	var c: Dictionary = obj_ctx(sv)
	var exp: int = obj_last(sv, obj_exp(sv, c["names"], c["cat"], c["pow"]), c["n"])
	sv.d["obj"] = obj_for(sv, ctx, "bal", maxi(1, exp - Ambizione.scatti(sv)))


## PWA: setObjective(). L'obiettivo della dirigenza e' la base dei tre contratti di sponsor.
static func set_objective(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	obj_base(sv, ctx)
	Sponsor.sp_offer(sv, ctx)


## PWA: objMet(rank,x). Raggiunto? x: {promoted, tit}; null = nessuna informazione.
static func obj_met(sv: StatoCarriera, rank: int, x: Variant = null) -> bool:
	var o: Variant = sv.d.get("obj")
	if not (o is Dictionary):
		return false
	var ok: bool
	if o.get("title"):
		ok = x != null and bool(x.get("tit", false))
	elif o.get("promo"):
		ok = bool(x["promoted"]) if (x != null and x.has("promoted")) else rank <= o["tgt"]
	else:
		ok = rank <= o["tgt"] or (o["tgt"] == 1 and x != null and bool(x.get("tit", false)))
	if ok and o.get("eu"):
		ok = eu_stage_now(sv) >= int(o["eu"])
	return ok
