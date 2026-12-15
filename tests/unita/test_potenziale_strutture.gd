extends Collaudo
## Revisione di dicembre 2026 (scelte dell'app, docs/DIFFERENZE-NOTE.md): la forbice del potenziale mostra solo la parte del margine che di solito si realizza (POT_FRENATA),
## e prezzo e manutenzione delle strutture crescono con la serie (Economia.fac_k).


func area() -> String:
	return "carriera"


func _carriera(squadra: String) -> StatoCarriera:
	return AvvioCarriera.avvia(squadra, ContestoCarriera.new(9), {"coach": null})


func test_la_frenata_scende_con_l_eta() -> void:
	vicino("a 19 anni si mostra meta' del margine", 0.5, Progressione._frenata(19.0))
	vicino("a 22 anni il 40%", 0.4, Progressione._frenata(22.0))
	vicino("dai 24 anni il 35%", 0.35, Progressione._frenata(30.0))


func test_la_forbice_dei_giovani_non_promette_tutto_il_margine() -> void:
	var sv: StatoCarriera = _carriera("BFD La Fotta Offence")
	var giovani: Array = []
	var rost: Dictionary = sv.d.get("rost", {})
	for club in rost:
		if rost[club] is Array:
			for o in rost[club]:
				if o is Dictionary and o.has("s") and int(o.get("age", 99)) <= 23 and Progressione.pot_x(o) - Overall.ovr_x(o) >= 8.0:
					giovani.append(o)
	ok("ci sono giovani con almeno 8 punti di margine per la prova", giovani.size() >= 5, str(giovani.size()))
	var fuori: int = 0
	var sotto_ora: int = 0
	var somma_alto: float = 0.0
	var somma_max: float = 0.0
	for o in giovani:
		var r: Array = Progressione.pot_range(o)
		var ora: float = Overall.ovr_x(o)
		var centro: float = Js.arrotonda(ora + (Progressione.pot_x(o) - ora) * Progressione._frenata(float(o["age"])))
		if centro < float(r[0]) or centro > float(r[1]):
			fuori += 1
		if float(r[0]) < Js.arrotonda(ora):
			sotto_ora += 1
		somma_alto += float(r[1])
		somma_max += Progressione.pot_x(o)
	uguale("la forbice contiene la parte del margine che di solito si realizza", 0, fuori)
	uguale("nessuna forbice scende sotto l'Overall di oggi", 0, sotto_ora)
	ok("in media il limite alto resta sotto il massimo teorico (statistiche tutte al massimo)", somma_alto < somma_max, "%.1f contro %.1f" % [somma_alto / giovani.size(), somma_max / giovani.size()])


func test_strutture_piu_care_nelle_serie_alte() -> void:
	var sv: StatoCarriera = _carriera("BFD La Fotta Offence")
	sv.sr = "C"
	vicino("in Serie C il prezzo resta quello di sempre", 1.0, Economia.fac_k(sv))
	var lv: int = sv.fac_lv("camp")
	if lv >= Economia.FAC_PRICES.size():
		return
	uguale("...e il centro sportivo costa come nel listino", Economia.FAC_PRICES[lv], Economia.fac_cost(sv, "camp"))
	var manut_c: int = Economia.fac_upkeep(sv, "camp")
	sv.sr = "B"
	vicino("in Serie B circa 1,7 volte", 1.0 + 0.3 * Economia.FAC_SERIE, Economia.fac_k(sv))
	sv.sr = "A"
	var k_a: float = Economia.fac_k(sv)
	vicino("in Serie A circa 2,5 volte", 1.0 + 0.65 * Economia.FAC_SERIE, k_a)
	uguale("in Serie A il centro sportivo costa il listino per il peso della serie", int(Js.arrotonda(float(Economia.FAC_PRICES[lv]) * k_a)), Economia.fac_cost(sv, "camp"))
	ok("...e anche la manutenzione e' piu' cara", Economia.fac_upkeep(sv, "camp") >= manut_c, "%d contro %d" % [Economia.fac_upkeep(sv, "camp"), manut_c])
