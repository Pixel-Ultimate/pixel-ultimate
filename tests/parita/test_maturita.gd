extends Collaudo
## Parita' P0 di StatoCarriera, avvisi, notizie e maturita' (talentGrow) con la PWA: 240 prove con seme proprio, scheda del giocatore, avvisi e notizie dopo la chiamata identici.
## Riferimento: tests/riferimenti/carriera_maturita.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_talent_grow() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_maturita")
	var male: Array[String] = []
	var saliti: int = 0
	for pr in r["prove"]:
		var sv: StatoCarriera = StatoCarriera.da_dizionario({"staff": pr["staff"], "fac": pr["fac"], "season": pr["season"], "round": pr["round"], "alN": pr["alN"], "alerts": [], "news": []})
		var ctx: ContestoCarriera = ContestoCarriera.new(int(pr["seme"]))
		var p: Dictionary = (pr["prima"] as Dictionary).duplicate(true)
		for k in p.keys():
			if p[k] == null:
				p.erase(k)
		var esito: bool = Maturita.talent_grow(sv, ctx, p)
		var quando: String = "seme %d" % pr["seme"]
		if esito != pr["esito"]:
			male.append(quando + " esito")
			continue
		if esito:
			saliti += 1
		var dopo: Dictionary = pr["dopo"]
		for k in dopo.keys():
			if dopo[k] != null and not Riferimenti.conferma(p.get(k), dopo, k):
				male.append("%s %s: %s invece di %s" % [quando, k, str(p.get(k)), str(dopo[k])])
		if not Riferimenti.conferma(sv.d["alerts"], pr, "alerts") or not Riferimenti.conferma(sv.d["news"], pr, "news"):
			male.append(quando + " avvisi o notizie")
	ok("talentGrow identico alla PWA su %d prove (%d salite di talento)" % [r["prove"].size(), saliti], male.is_empty(), "; ".join(male.slice(0, 4)))
	ok("la prova copre anche i casi in cui il talento sale", saliti >= 8)


func test_stato() -> void:
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"team": "Grem", "cash": 150.0, "rep": 60, "staff": {"fit": 2.0}})
	uguale("il contante torna intero dopo la lettura JSON", TYPE_INT, typeof(sv.cash))
	uguale("rep decimale", 60.0, sv.rep)
	uguale("staff_lv", 2, sv.staff_lv("fit"))
	uguale("staff_lv di chi non c'e'", 0, sv.staff_lv("xxx"))
	uguale("fac_lv senza strutture", 0, sv.fac_lv("camp"))
	uguale("int0 di un campo che manca", 0, sv.int0("alN"))
	sv.cash += 10
	uguale("la proprieta' scrive nel dizionario", 160, sv.d["cash"])
	var copia: Dictionary = sv.a_dizionario()
	copia["team"] = "Altra"
	uguale("a_dizionario e' una copia", "Grem", sv.team)
	Notizie.news(sv, "prova")
	for i in 50:
		Notizie.news(sv, "n%d" % i)
	uguale("le notizie sono al massimo 40, l'ultima in cima", 40, sv.d["news"].size())
	uguale("la piu' recente per prima", "n49", sv.d["news"][0]["txt"])
