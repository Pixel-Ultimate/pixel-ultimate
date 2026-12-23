class_name Tattica
extends RefCounted
## Gli schemi della carriera e il piano tattico contro un'avversaria. PWA: ATTS, DEFS (ordine), SCHEME_LV, careerSchemes, useCareerSchemes (20-ui/08-schemi-fine-partita.js); ATT_NAME, DEF_NAME (20-ui/04-hud.js);
## tacticPlan, staffScoutMail (30-carriera/25-staff-persone.js). Un abbinamento favorevole vale solo una piccola parte della forza, perche' la rivale alterna gli schemi durante la partita.

const ATTS: Array[String] = ["vert", "horz", "hex", "side", "weave", "t1", "i34"]   # l'ordine della PWA (a parita' di punteggio vince il primo)
const DEFS: Array[String] = ["man_out", "man_in", "zone", "man_poach"]
const SCHEME_LV: Dictionary = {"vert": 0, "horz": 0, "man_out": 0, "man_in": 0, "side": 1, "zone": 1, "hex": 2, "weave": 2, "man_poach": 2, "t1": 3, "i34": 3}
const ATT_NAME: Dictionary = {"vert": "Verticale", "horz": "Orizzontale", "hex": "Esagono", "side": "Stack laterale", "t1": "T1", "weave": "Weave", "i34": "1 in 3-4"}
const DEF_NAME: Dictionary = {"man_out": "Uomo, forza fuori", "man_in": "Uomo, forza dentro", "zone": "Zona", "man_poach": "Uomo con aiuti"}   # i nomi brevi del tabellone (20-ui/04-hud.js)
const DEF_SCHEMA: Dictionary = {"man_out": "Uomo, forza fuori", "man_in": "Uomo, forza dentro", "zone": "Zona a coppa", "man_poach": "Uomo con aiuti"}   # i nomi degli schemi (20-ui/08-schemi-fine-partita.js)


## PWA: careerSchemes(list,lv). Gli schemi sbloccati dall'analista (lv -1 = il livello attuale).
static func career_schemes(sv: StatoCarriera, lista: Array, lv: int = -1) -> Array:
	var l: int = sv.staff_lv("ana") if lv < 0 else lv
	return lista.filter(func(id: String) -> bool: return SCHEME_LV[id] <= l)


## PWA: useCareerSchemes(sch). Gli schemi che si usano davvero: quello scelto se e' sbloccato, altrimenti Verticale e Uomo forza fuori.
static func use_career_schemes(sv: StatoCarriera, sch: Variant) -> Dictionary:
	var att: Variant = sch.get("att") if sch is Dictionary else null
	var def: Variant = sch.get("def") if sch is Dictionary else null
	return {"att": att if (att != null and career_schemes(sv, ATTS).has(att)) else "vert", "def": def if (def != null and career_schemes(sv, DEFS).has(def)) else "man_out"}


## PWA: tacticPlan(m). m: {name, roster?}. Ritorna {att, def, oppD, edge}: gli schemi migliori contro la sua identita' e il vantaggio (al massimo 0,65 punti di forza).
static func tactic_plan(sv: StatoCarriera, m: Dictionary) -> Dictionary:
	var ro: Variant = m.get("roster")
	var id: Dictionary = Punto.team_identity(m["name"], Potenza.best_seven(ro)) if (ro is Array and not ro.is_empty()) else Punto.ID0
	var opp_a: String = "vert" if id["deep"] > 0.3 else ("hex" if id["deep"] < -0.3 else "horz")
	var opp_d: String = "man_poach" if id["poach"] > 0.75 else ("zone" if id["pat"] > 0.3 else ("man_in" if id["press"] > 0.55 else "man_out"))
	var attack: Callable = func(o: String) -> float: return float(SchemiApp.eff(o, opp_d))
	var defend: Callable = func(o: String) -> float: return -float(SchemiApp.eff(opp_a, o))
	var pick: Callable = func(lista: Array, score: Callable, lv: int) -> String:
		var cs: Array = career_schemes(sv, lista, lv)
		var best: String = cs[0]
		for o in cs.slice(1):
			if score.call(o) > score.call(best):
				best = o
		return best
	var att: String = pick.call(ATTS, attack, -1)
	var def: String = pick.call(DEFS, defend, -1)
	var gain: float = attack.call(att) - attack.call(pick.call(ATTS, attack, 0)) + defend.call(def) - defend.call(pick.call(DEFS, defend, 0))
	return {"att": att, "def": def, "oppD": opp_d, "edge": minf(0.65, gain * 0.027)}


## Solo app: che cosa da' davvero l'analista. Gli schemi sbloccati (nomi), quelli del livello dopo e il vantaggio medio contro le squadre del tuo
## campionato, calcolato con tactic_plan come nelle partite simulate (in punti di forza, al massimo 0,65). {schemi, prossimi, medio, massimo, rivali}
static func riepilogo_analista(sv: StatoCarriera) -> Dictionary:
	var lv: int = sv.staff_lv("ana")
	var nomi: Callable = func(l: int, solo: bool) -> Array:
		var out: Array = []
		for id: String in ATTS + DEFS:
			if (SCHEME_LV[id] == l) if solo else (SCHEME_LV[id] <= l):
				out.append(ATT_NAME[id] if ATT_NAME.has(id) else DEF_SCHEMA[id])
		return out
	var rost: Dictionary = sv.d.get("rost", {})
	var somma: float = 0.0
	var massimo: float = 0.0
	var n: int = 0
	for on: String in sv.d.get("mem", {}).get(sv.sr, []):
		if on == sv.team:
			continue
		var e: float = float(tactic_plan(sv, {"name": on, "roster": rost.get(on)})["edge"])
		somma += e
		massimo = maxf(massimo, e)
		n += 1
	return {"schemi": nomi.call(lv, false), "prossimi": nomi.call(lv + 1, true) if lv < Staff.STAFF_MAX else [], "medio": somma / n if n > 0 else 0.0, "massimo": massimo, "rivali": n}


## PWA: staffScoutMail(m). Con l'analista al massimo, un consiglio in Posta prima del derby. Ritorna true se l'ha scritto.
static func staff_scout_mail(sv: StatoCarriera, m: Variant) -> bool:
	if sv.staff_lv("ana") != Staff.STAFF_MAX or sv.d.get("fired") or m == null or m["name"] != sv.d.get("riv"):
		return false
	var key: String = "|".join([str(sv.season), sv.event, str(m.get("label", "")), m["name"]])
	var sent: Array = sv.d.get("staffMail", [])
	sv.d["staffMail"] = sent
	if sent.has(key):
		return false
	var plan: Dictionary = tactic_plan(sv, m)
	sent.append(key)
	Notizie.alert_add(sv, "staff", "Contro %s prova %s se partono con «%s». In difesa, parti con «%s»." % [m["name"], ATT_NAME[plan["att"]], DEF_NAME[plan["oppD"]], DEF_SCHEMA[plan["def"]]], {"quiet": true})
	return true
