extends Collaudo
## Parita' P0 di piano tattico, schemi della carriera e bilancio previsionale con la PWA (25-staff-persone.js, 08-schemi-fine-partita.js, 16-bilancio.js): schemi sbloccati dall'analista, schemi migliori contro
## ogni avversaria, consiglio in Posta, previsione dei conti da qui a fine campionato, avviso d'inizio stagione. Riferimento: tests/riferimenti/carriera_bilancio.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


## Il confronto di una previsione: tutti i campi esatti, tranne `winP`, che puo' differire di un bit tra due motori JavaScript (Math.exp nel calcolo della probabilita' di un punto): lo si confronta a 1e-12.
func _prev_uguali(mia: Dictionary, rif: Dictionary) -> bool:
	for k in rif:
		if k == "winP":
			if absf(float(mia.get(k, 0.0)) - float(rif[k])) > 1e-12:
				return false
		elif not Riferimenti.conferma(mia.get(k), rif, k):
			return false
	return true


func test_bilancio() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_bilancio")
	var base: Dictionary = r["base"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": base["rosa"], "lineO": base["lineO"], "lineD": base["lineD"], "rost": base["rost"], "team": base["team"], "chem": base["chem"], "mor": base["mor"],
			"mem": base["mem"], "sched": base["sched"], "seed": base["seed"], "sr": "A", "season": 2, "round": 0})
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var male: Array[String] = []
	var rost_nomi: Array = sv.d["rost"].keys()
	for pr in r["prove"]:
		var e: Dictionary = pr["ent"]
		var q: String = "prova %d " % pr["i"]
		for k in ["season", "round", "sgp", "played", "event", "done", "diff", "len", "cash", "fans", "rep", "chem", "mor", "riv"]:
			sv.d[k] = e[k]
		sv.d["po"] = null
		sv.d["fac"] = (e["fac"] as Dictionary).duplicate(true)
		sv.d["staff"] = (e["staff"] as Dictionary).duplicate(true)
		sv.d["stp"] = (e["stp"] as Dictionary).duplicate(true)
		sv.d["sp"] = (e["sp"] as Dictionary).duplicate(true)
		sv.d["obj"] = (e["obj"] as Dictionary).duplicate(true)
		sv.d["res"] = []
		sv.d["news"] = []
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		sv.d.erase("staffMail")
		sv.d.erase("fired")
		if e["wWarn"] != null:
			sv.d["wWarn"] = e["wWarn"]
		else:
			sv.d.erase("wWarn")
		sv.d["tab"] = (e["tab"] as Dictionary).duplicate(true)
		ctx.cgk = {"key": "", "v": 1.0}
		ctx.eco_kc = {"key": "", "v": 1.0}
		while sv.squad.size() > e["nsq"]:
			sv.squad.pop_back()
		for j in sv.squad.size():
			sv.squad[j]["inj"] = e["sq"][j]["inj"]
			sv.squad[j]["cond"] = e["sq"][j]["cond"]
			sv.squad[j]["raise"] = 0
			sv.squad[j]["hang"] = 0
		for j in pr["piani"].size():
			var c: Dictionary = pr["piani"][j]
			var n: String = rost_nomi[j]
			var t: Dictionary = Tattica.tactic_plan(sv, {"name": n, "roster": sv.d["rost"][n]})
			if n != c["n"] or t["att"] != c["att"] or t["def"] != c["def"] or t["oppD"] != c["oppD"] or not Riferimenti.conferma(t["edge"], c, "edge") or Tattica.ATT_NAME[t["att"]] != c["att_n"] or Tattica.DEF_SCHEMA[t["def"]] != c["def_n"]:
				male.append(q + "tacticPlan %s: %s invece di %s" % [n, str(t), str(c)])
		var sr: Dictionary = pr["senzaRosa"]
		var t2: Dictionary = Tattica.tactic_plan(sv, {"name": "Sconosciuta"})
		if t2["att"] != sr["att"] or t2["def"] != sr["def"] or t2["oppD"] != sr["oppD"] or not Riferimenti.conferma(t2["edge"], sr, "edge"):
			male.append(q + "tacticPlan senza rosa")
		var lv: Array = [0, 1, 2, 3].map(func(l: int) -> Array: return [Tattica.career_schemes(sv, Tattica.ATTS, l), Tattica.career_schemes(sv, Tattica.DEFS, l)])
		if not Riferimenti.conferma(lv, pr, "lv"):
			male.append(q + "careerSchemes")
		var use: Array = [{"att": "t1", "def": "zone"}, {"att": "vert", "def": "man_poach"}, {"att": "xx"}, null, null].map(func(x: Variant) -> Dictionary: return Tattica.use_career_schemes(sv, x))
		if not Riferimenti.conferma(use, pr, "use"):
			male.append(q + "useCareerSchemes")
		var k: int = 0
		for mm in pr["mail"]:
			var res: bool
			if k < 3:
				res = Tattica.staff_scout_mail(sv, {"name": sv.d["riv"], "label": "Giornata %d" % (k % 2), "roster": sv.d["rost"].get(sv.d["riv"])})
				if sv.d.get("staffMail", []).size() != mm["mailLen"]:
					male.append(q + "staffMail lunghezza")
			elif k == 3:
				res = Tattica.staff_scout_mail(sv, null)
			else:
				res = Tattica.staff_scout_mail(sv, {"name": "Altra", "label": "x"})
			if res != mm["r"]:
				male.append(q + "staffScoutMail %d" % k)
			k += 1
		if not Riferimenti.conferma(sv.d["alerts"], pr, "alertsMail"):
			male.append(q + "avvisi dello staff")
		sv.d["alerts"] = []
		sv.d["news"] = []
		sv.d["alN"] = 0
		var f: Dictionary = Bilancio.budget_forecast(sv, ctx)
		if not _prev_uguali(f, pr["f"]):
			var dif: Array = []
			for kk in pr["f"]:
				if not Riferimenti.conferma(f.get(kk), pr["f"], kk):
					dif.append("%s: %s invece di %s" % [kk, str(f.get(kk)), str(pr["f"][kk])])
			male.append(q + "budgetForecast " + "; ".join(dif))
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		Bilancio.wage_warn(sv, ctx)
		if not Riferimenti.conferma(sv.d["alerts"], pr["warn"], "alerts") or not Riferimenti.conferma(sv.d.get("wWarn"), pr["warn"], "wWarn"):
			male.append(q + "wageWarn")
		var r0: int = sv.round
		sv.d["round"] = 0
		sv.d.erase("wWarn")
		sv.d["alerts"] = []
		sv.d["alN"] = 0
		var f0: Dictionary = Bilancio.budget_forecast(sv, ctx)
		Bilancio.wage_warn(sv, ctx)
		if not _prev_uguali(f0, pr["warn0"]["f"]) or not Riferimenti.conferma(sv.d["alerts"], pr["warn0"], "alerts") or not Riferimenti.conferma(sv.d.get("wWarn"), pr["warn0"], "wWarn"):
			var dd: Array = []
			for kk in pr["warn0"]["f"]:
				if not Riferimenti.conferma(f0.get(kk), pr["warn0"]["f"], kk):
					dd.append("%s: %s invece di %s" % [kk, str(f0.get(kk)), str(pr["warn0"]["f"][kk])])
			male.append(q + "wageWarn a inizio stagione " + "; ".join(dd) + " / " + str(sv.d["alerts"].size()) + " " + str(sv.d.get("wWarn")))
		sv.d["round"] = r0
	ok("piano tattico, schemi, bilancio previsionale e avviso dei conti identici alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
