extends Collaudo
## Parita' P0 dei potenziali dei giovani e del freno alla crescita con la PWA (30-carriera/29-potenziali.js): riferimento del potenziale, estrazioni con il seme, adulti del mercato,
## carGrowK con la sua cache a giornata, notizie delle sorprese di crescita. Riferimento: tests/riferimenti/carriera_potenziali.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _stato(pr: Dictionary) -> StatoCarriera:
	var mem: Dictionary = pr["mem"]
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": pr["rosa"], "lineO": pr["lineO"], "lineD": pr["lineD"], "rost": pr["rost"], "team": pr["team"], "rep": pr["rep"], "chem": pr["chem"], "mor": pr["mor"],
			"season": pr["season"], "played": pr["played"], "sr": pr["sr"], "mem": mem, "round": 0})
	return sv


func _rng(seme: int) -> Callable:
	var r: Rng = Rng.new(seme)
	return func() -> float: return r.prossimo()


func test_potenziali() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_potenziali")
	var male: Array[String] = []
	for i in r["prove"].size():
		var pr: Dictionary = r["prove"][i]
		var sv: StatoCarriera = _stato(pr)
		var ctx: ContestoCarriera = ContestoCarriera.new(1)
		if not Riferimenti.conferma(Potenziali.series_pow(sv), pr, "seriesPow"):
			male.append("%d seriesPow" % i)
		for c in pr["refs"]:
			if not Riferimenti.conferma(Potenziali.pot_ref(sv, c["k"]), c, "v"):
				male.append("%d potRef %s" % [i, c["k"]])
		for c in pr["draws"]:
			var R: Callable = _rng(int(c["seme"]))
			var out: Array = []
			for j in 6:
				var d: Dictionary = Potenziali.pot_draw(c["k"], 60.0 + i, R, float(c["viv"]))
				out.append([d["p"], d["band"]])
			if not Riferimenti.conferma(out, c, "r"):
				male.append("%d potDraw %s" % [i, c["k"]])
		for c in pr["potB"]:
			if not Riferimenti.conferma(Potenziali.pot_b(float(c["x"])), c, "v"):
				male.append("potB %s" % c["x"])
		for c in pr["srGrow"]:
			if not Riferimenti.conferma(Potenziali.sr_grow_k(c["x"]), c, "v"):
				male.append("srGrowK %s" % c["x"])
		if Potenziali.eu_tier(sv) != pr["euTier"] or not Riferimenti.conferma(Potenziali.eu_top(sv), pr, "euTop"):
			male.append("%d euTier/euTop" % i)
		var g1: float = Potenziali.car_grow_k(sv, ctx)
		sv.squad[0]["s"]["lan"] = 99
		var g2: float = Potenziali.car_grow_k(sv, ctx)
		sv.d["played"] = sv.int0("played") + 1
		var g3: float = Potenziali.car_grow_k(sv, ctx)
		if not Riferimenti.conferma([g1, g2, g3], pr, "grow"):
			male.append("%d carGrowK %s invece di %s" % [i, str([g1, g2, g3]), str(pr["grow"])])
		sv.d["alerts"] = []
		sv.d["news"] = []
		sv.d["alN"] = 0
		Potenziali.pot_news(sv)
		if not Riferimenti.conferma(sv.d["alerts"], pr, "dopoAlerts") or not Riferimenti.conferma(sv.d["news"], pr, "dopoNews"):
			male.append("%d potNews" % i)
	ok("potenziali, estrazioni, adulti, freno alla crescita e notizie identici alla PWA su %d carriere" % r["prove"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
