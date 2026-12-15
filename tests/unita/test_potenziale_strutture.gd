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


func test_equilibrio_carriera_simulata() -> void:
	var sv: StatoCarriera = StatoCarriera.new()
	var attese: Array[float] = [0.614, 0.453, 0.294, 0.172]
	for i in Forza.CAR_DIFF_ORDINE.size():
		sv.d["diff"] = Forza.CAR_DIFF_ORDINE[i]
		var cd: Dictionary = Forza.car_diff(sv)
		var d: float = Forza.scarto_rapido(0.0, cd)
		var prob: float = PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(d), 7)
		vicino("partita equilibrata a %s" % cd["name"], attese[i], prob, 0.001)
		ok("squadra migliore favorita rispetto alla parita' a %s" % cd["name"], Forza.scarto_rapido(5.0, cd) > d)
		sv.d["diff"] = Forza.DYN
		sv.d["dynP"] = i * Forza.DYN_TACCHE
		vicino("Dinamica sul gradino %d" % i, d, Forza.scarto_rapido(0.0, Forza.car_diff(sv)))
	sv.d["dynP"] = Forza.DYN_MAX
	vicino("Dinamica al limite", Forza.SIM_TETTO, Forza.scarto_rapido(0.0, Forza.car_diff(sv)))


func test_il_vivaio_aiuta_solo_le_riserve_giovani() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	var ctx: ContestoCarriera = ContestoCarriera.new(8)
	var p: Dictionary = sv.squad[0].duplicate(true)
	sv.d["sgp"] = 10
	sv.d["fac"] = {"viv": 0}
	p["age"] = 21
	p["car"] = {"ss": {"mp": 0}, "ls": {"mp": 0}}
	var prima: float = Potenziali.resa_allenamento(sv, ctx, p)
	sv.d["fac"]["viv"] = 5
	vicino("il minimo sale dal 40 al 55 per cento", 0.55 / 0.4, Potenziali.resa_allenamento(sv, ctx, p) / prima)
	p["age"] = 22
	vicino("da 22 anni la resa resta uguale", prima, Potenziali.resa_allenamento(sv, ctx, p))
	p["age"] = 21
	p["car"] = {"ss": {"mp": 10}, "ls": {"mp": 50}}
	vicino("nessun extra se gioca sempre", prima / 0.4, Potenziali.resa_allenamento(sv, ctx, p))


func test_costi_mercato_e_quota_sponsor() -> void:
	var sv: StatoCarriera = _carriera("BFD La Fotta Offence")
	var ctx: ContestoCarriera = ContestoCarriera.new(9)
	sv.rep = 10
	sv.d["fans"] = 20
	var quota: int = Sponsor.quota_lega(sv, ctx)
	ok("un campionato costoso riceve una quota limitata", quota > 0 and quota <= 17, str(quota))
	ok("il mercato tiene conto del livello dei rivali", Economia.rep_cap(sv) > 53.0)
	sv.d["fans"] = 100
	ok("chi incassa di piu' dal pubblico riceve meno", Sponsor.quota_lega(sv, ctx) < quota)
	sv.d["fac"] = {"camp": 4}
	sv.sr = "C"
	uguale("prezzo del livello cinque in C", 170, Economia.fac_cost(sv, "camp"))
	RegolePwa.solo_pwa = true
	uguale("prezzo storico PWA", 140, Economia.fac_cost(sv, "camp"))
	uguale("nessuna quota PWA", 0, Sponsor.quota_lega(sv, ctx))
	vicino("mercato storico PWA", 53.0, Economia.rep_cap(sv))
	RegolePwa.solo_pwa = false


func test_una_favorita_puo_perdere_anche_con_grande_vantaggio() -> void:
	var sv: StatoCarriera = StatoCarriera.new()
	sv.d["diff"] = "hard"
	var cd: Dictionary = Forza.car_diff(sv)
	var diff: float = Forza.scarto_rapido(30.0, cd)
	var p: float = PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(diff), 7)
	ok("a Difficile la favorita resta avanti ma corre un rischio concreto", p > 0.70 and p < 0.90, str(p))


func test_correttivo_difficile_solo_dove_si_puo_salire() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	sv.d["diff"] = "hard"
	var cd: Dictionary = Forza.car_diff(sv)
	vicino("in C simulare a Difficile resta piu' difficile di Medio", -0.70, Forza.scarto_rapido(0.0, cd, sv))
	vicino("a Medio il correttivo e' zero", 0.0, Forza.sostegno(sv, 1.0))
	vicino("a Estrema il correttivo e' zero", 0.0, Forza.sostegno(sv, 3.0))
	vicino("i livelli intermedi della Dinamica sono continui", 0.45, Forza.sostegno(sv, 2.5))
	sv.sr = "B"
	vicino("anche la B ha una promozione", 0.9, Forza.sostegno(sv, 2.0))
	sv.sr = "A"
	vicino("in A resta la curva ordinaria", -1.60, Forza.scarto_rapido(0.0, cd, sv))
	for club in ["ZOO", "Alba", "BFD Cheetahs", "BFD Borealis"]:
		var lega: StatoCarriera = AvvioCarriera.inizia(club, ContestoCarriera.new(8), {})
		vicino("serie di %s" % club, 0.90 if club == "BFD Borealis" else 0.0, Forza.sostegno(lega, 2.0))


func test_attrattiva_delle_strutture_nelle_serie_inferiori() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	sv.rep = 0.0
	for k in sv.d["bacini_potenziale"]:
		sv.d["bacini_potenziale"][k] = 62.9
	sv.d["fac"] = {"camp": 1, "viv": 2, "stad": 5}
	vicino("il centro e il vivaio contribuiscono, le tribune no", 64.0, Economia.rep_cap(sv))
	sv.sr = "A"
	vicino("in A torna il riferimento al primo quartile", 61.0, Economia.rep_cap(sv))
	sv.sr = "C"
	sv.rep = 80.0
	vicino("la reputazione puo' superare il limite minimo", 88.0, Economia.rep_cap(sv))
