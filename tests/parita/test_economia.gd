extends Collaudo
## Parita' P0 dell'economia di carriera con la PWA (30-carriera/05-economia.js): prezzo e valore di cessione, stipendi e quote pagate, strutture e acquisti, premio di promozione.
## Riferimento: tests/riferimenti/carriera_economia.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_prezzi_e_stipendi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_economia")
	var male: Array[String] = []
	var giocatori: int = 0
	for t in r["rose"].size():
		var c: Dictionary = r["rose"][t]
		var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": c["squad"], "sellN": c["sellN"], "rep": c["rep"]})
		giocatori += sv.squad.size()
		for i in sv.squad.size():
			var p: Dictionary = sv.squad[i]
			if Economia.price_of(p) != c["prezzi"][i]:
				male.append("rosa %d prezzo %d" % [t, i])
			if Economia.sell_value(sv, p) != c["vendite"][i]:
				male.append("rosa %d vendita %d" % [t, i])
			if not Riferimenti.conferma(Economia.wage_of(p), c["stipendi"], i):
				male.append("rosa %d stipendio %d" % [t, i])
			if not Riferimenti.conferma(Economia.wage_part(sv, i), c["quote"], i) or Economia.wage_res(sv, i) != c["riserve"][i]:
				male.append("rosa %d quota %d" % [t, i])
		if not Riferimenti.conferma(Economia.rep_cap(sv), c, "repCap"):
			male.append("rosa %d repCap" % t)
		if not Riferimenti.conferma(Economia.wage_season(sv.squad), c, "wageSeason") or Economia.wage_bill(sv) != c["wageBill"]:
			male.append("rosa %d monte stipendi" % t)
	ok("prezzi, cessioni, stipendi e quote identici alla PWA su %d giocatori in %d rose" % [giocatori, r["rose"].size()], male.is_empty(), "; ".join(male.slice(0, 6)))


func test_strutture() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_economia")
	var male: Array[String] = []
	for c in r["strutture"]:
		var sv: StatoCarriera = StatoCarriera.da_dizionario({"fac": {"camp": c["lv"], "viv": c["lv"], "stad": c["lv"]}})
		var costi: Array = []
		for k in ["camp", "viv", "stad", "xxx"]:
			costi.append(Economia.fac_cost(sv, k))
		if costi != c["costi"] or Economia.fac_recovery(sv) != c["rec"] or not Riferimenti.conferma(Economia.fac_injury_k(sv), c, "inj"):
			male.append("livello %d" % c["lv"])
	ok("costi e effetti delle strutture identici alla PWA ai livelli 0-5", male.is_empty(), ", ".join(male))
	var sv2: StatoCarriera = StatoCarriera.da_dizionario({"cash": 150, "season": 2, "round": 3})
	var esiti: Array[String] = []
	for a in r["acquisti"]:
		var res: bool = Economia.buy_fac(sv2, a["k"])
		if res != a["r"] or sv2.cash != a["cash"] or not Riferimenti.conferma(sv2.d.get("fac", {}), a, "fac"):
			esiti.append("acquisto %s" % a["k"])
	ok("la sequenza di acquisti (crediti, livelli, rifiuti) e' identica", esiti.is_empty(), ", ".join(esiti))
	ok("le notizie degli acquisti sono identiche", Riferimenti.conferma(sv2.d["news"], r, "news"))
	var male2: Array[String] = []
	for c in r["promo"]:
		if Economia.promo_prize(c["sr"]) != c["v"]:
			male2.append(c["sr"])
	ok("premio di promozione identico", male2.is_empty(), ", ".join(male2))
