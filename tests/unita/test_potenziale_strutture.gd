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
	var attese: Array[float] = [0.614, 0.470, 0.373, 0.323]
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


func test_estrema_a_parita_di_forza() -> void:
	for nome in ["SBILF CUS Udine", "BFD Cheetahs", "Alba"]:
		var sv: StatoCarriera = AvvioCarriera.inizia(nome, ContestoCarriera.new(8), {})
		sv.d["diff"] = "xtr"
		var scarto: float = Forza.scarto_rapido(0.0, Forza.car_diff(sv), sv)
		for mete in [5, 7, 9]:
			var p: float = PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(scarto), mete)
			ok("Estrema contro pari forza per %s a %d mete" % [nome, mete], p >= 0.30 and p <= 0.35, str(p))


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
	uguale("quota indipendente dal pubblico", quota, Sponsor.quota_lega(sv, ctx))
	sv.d["fac"] = {"camp": 4}
	sv.sr = "C"
	uguale("prezzo del livello cinque in C", 220, Economia.fac_cost(sv, "camp"))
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
	ok("a Difficile la favorita resta avanti ma corre un rischio concreto", p > 0.90 and p < 0.995, str(p))   # con 30 punti in piu': dal 23/12/2026 le favorite nette vincono di piu' anche nelle simulate


func test_correttivo_difficile_solo_dove_si_puo_salire() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	sv.d["diff"] = "hard"
	var cd: Dictionary = Forza.car_diff(sv)
	vicino("in C simulare a Difficile resta piu' difficile di Medio", -0.70, Forza.scarto_rapido(0.0, cd, sv))
	vicino("a Medio il correttivo e' zero", 0.0, Forza.sostegno(sv, 1.0))
	vicino("a Estrema il correttivo e' zero", 0.0, Forza.sostegno(sv, 3.0))
	vicino("i livelli intermedi della Dinamica sono continui", 0.125, Forza.sostegno(sv, 2.5))
	sv.sr = "B"
	vicino("anche la B ha una promozione", 0.25, Forza.sostegno(sv, 2.0))
	sv.sr = "A"
	vicino("in A resta la curva ordinaria", -0.95, Forza.scarto_rapido(0.0, cd, sv))
	for club in ["ZOO", "Alba", "BFD Cheetahs", "BFD Borealis"]:
		var lega: StatoCarriera = AvvioCarriera.inizia(club, ContestoCarriera.new(8), {})
		vicino("serie di %s" % club, 0.25 if club == "BFD Borealis" else 0.0, Forza.sostegno(lega, 2.0))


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


func test_preparazione_e_prezzi_locali() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	var ctx: ContestoCarriera = ContestoCarriera.new(4)
	sv.cash = 600
	sv.d["diff"] = "med"
	sv.d["fac"] = {"camp": 5, "viv": 5, "stad": 4}
	ok("il programma richiede tutte le strutture", not Economia.finanzia_preparazione(sv) and sv.cash == 600)
	sv.d["fac"]["stad"] = 5
	sv.cash = 99
	ok("nessun addebito se i crediti non bastano", not Economia.finanzia_preparazione(sv) and sv.cash == 99)
	sv.cash = 100
	var giovane: Dictionary = sv.squad[0].duplicate(true)
	giovane["age"] = 21
	var adulto: Dictionary = giovane.duplicate(true)
	adulto["age"] = 22
	var prima: float = Staff.train_mul(sv, ctx, giovane)
	var prima_adulto: float = Staff.train_mul(sv, ctx, adulto)
	sv.d["diff"] = "hard"
	vicino("due gare fra le sedute", prima * 1.30, Staff.train_mul(sv, ctx, giovane))
	sv.d["diff"] = "xtr"
	vicino("tre gare fra le sedute", prima * 1.45, Staff.train_mul(sv, ctx, giovane))
	sv.d["diff"] = "med"
	ok("puoi pagare con la cassa esatta", Economia.finanzia_preparazione(sv) and sv.cash == 0)
	sv.cash = 100
	ok("non puoi acquistare due volte", not Economia.finanzia_preparazione(sv) and sv.cash == 100)
	vicino("programma fino a 21 anni", prima * 1.25, Staff.train_mul(sv, ctx, giovane))
	vicino("programma dai 22 anni", prima_adulto * 1.15, Staff.train_mul(sv, ctx, adulto))
	sv.season += 1
	ok("nessun rinnovo automatico", not Economia.preparazione_attiva(sv) and sv.cash == 100)
	sv.d["done"] = true
	ok("vietato comprare a campionato chiuso", not Economia.finanzia_preparazione(sv))
	sv.sr = "FR.N2"
	sv.d["fac"]["camp"] = 1
	uguale("nessuno sconto al secondo livello", 88, Economia.fac_cost(sv, "camp"))
	sv.d["fac"]["camp"] = 2
	uguale("terzo livello francese", 96, Economia.fac_cost(sv, "camp"))
	sv.sr = "DE.D3"
	uguale("terzo livello tedesco", 88, Economia.fac_cost(sv, "camp"))
	RegolePwa.solo_pwa = true
	uguale("in PWA vale il prezzo storico", 80, Economia.fac_cost(sv, "camp"))
	RegolePwa.solo_pwa = false


func test_forza_nelle_gare_rapide() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	sv.d["diff"] = "hard"
	var cd: Dictionary = Forza.car_diff(sv)
	vicino("vantaggio di cinque in C", 1.10, Forza.scarto_rapido(5.0, cd, sv))
	sv.sr = "A"
	vicino("vantaggio di cinque in A", 1.10, Forza.scarto_rapido(5.0, cd, sv))
	vicino("scarto negativo a Difficile in A", -2.45, Forza.scarto_rapido(-5.0, cd, sv))
	for sr in ["C", "A"]:
		sv.sr = sr
		var coerente: bool = true
		for diff in range(-20, 21):
			var precedente: float = INF
			for i in Forza.DYN_MAX + 1:
				var p: float = Forza.scarto_rapido(float(diff), {"ai": 0, "liv": i / 3.0}, sv)
				coerente = coerente and p <= precedente + 0.000001
				precedente = p
		ok("salire di difficolta' non facilita le partite in " + sr, coerente)


func test_correttivo_serie_unica() -> void:
	for nome in ["ZOO", "Alba", "BFD Cheetahs", "BFD Borealis", "SBILF CUS Udine"]:
		var sv: StatoCarriera = AvvioCarriera.inizia(nome, ContestoCarriera.new(8), {})
		sv.d["diff"] = "hard"
		vicino("vantaggio della favorita a Difficile " + nome, 0.55 if nome in ["ZOO", "Alba"] else 1.10, Forza.scarto_rapido(5.0, Forza.car_diff(sv), sv))
		sv.d["diff"] = "med"
		vicino("a Medio il premio resta " + nome, 1.58, Forza.scarto_rapido(5.0, Forza.car_diff(sv), sv))


func test_crescita_senza_modificare_le_rose() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	var sette: float = Forza.squad_level(sv)
	var prima: float = Forza.squad_power(sv)
	var nazionale: float = Economia.riferimento_nazionale(sv)
	ok("il riferimento considera anche le serie superiori", nazionale > sette + 20.0)
	sv.d["fac"] = {"viv": 0}
	vicino("ricerca iniziale", sette + 6.0, Economia.limite_progetto(sv))
	sv.d["fac"]["viv"] = 5
	vicino("il vivaio amplia il raggio", sette + 11.0, Economia.limite_progetto(sv))
	vicino("nessun incremento automatico della forza", prima, Forza.squad_power(sv))
	sv.cash = 0
	sv.d["bacini_potenziale"] = {"a": sette, "b": sette, "c": sette, "d": sette}
	vicino("il riferimento limita la ricerca", sette, Economia.limite_progetto(sv))
	sv.d.erase("bacini_potenziale")
	sv = _carriera("SBILF CUS Udine")
	RegolePwa.solo_pwa = true
	vicino("ricerca PWA invariata", 0.0, Economia.limite_progetto(sv))
	RegolePwa.solo_pwa = false


func test_finanze_senza_premio_al_divario() -> void:
	for nome in ["SBILF CUS Udine", "BFD Borealis", "ZOO"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(8)
		var sv: StatoCarriera = AvvioCarriera.inizia(nome, ctx, {})
		sv.cash = 700
		sv.d["fans"] = 100
		sv.d.erase("sp")
		Sponsor.sp_offer(sv, ctx)
		var piena: Array = sv.d["sp"]["off"].duplicate(true)
		sv.cash = 10
		sv.d["fans"] = 5
		sv.d["bacini_potenziale"] = {"a": 97.0, "b": 96.0, "c": 95.0, "d": 94.0}
		sv.d.erase("sp")
		Sponsor.sp_offer(sv, ctx)
		for i: int in 3:
			uguale("offerta indipendente dal distacco, dai tifosi e dal saldo " + nome, piena[i]["fix"], sv.d["sp"]["off"][i]["fix"])


func test_listino_e_biglietti() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	var k: float = sqrt(EconomiaPartita.eco_k(sv, ctx))
	vicino("ricavo per spettatore", 0.07 * k, EconomiaPartita.tix_price(sv, ctx))
	sv.d["fans"] = 0
	vicino("base di spettatori del campionato", 0.85, EconomiaPartita.fattore_pubblico(sv))
	sv.d["fans"] = 50
	vicino("crescita con il seguito", 1.25, EconomiaPartita.fattore_pubblico(sv))
	sv.d["fans"] = 100
	vicino("stesso massimo di prima", 1.65, EconomiaPartita.fattore_pubblico(sv))
	vicino("coefficiente iniziale", 0.36, Economia.fattore_cartellino(65.0))
	vicino("inizio della fascia alta", 0.36, Economia.fattore_cartellino(82.0))
	vicino("progressione senza salti", 0.56, Economia.fattore_cartellino(87.0))
	vicino("limite delle stelle", 0.80, Economia.fattore_cartellino(98.0))
	var p: Dictionary = sv.squad[0].duplicate(true)
	p["age"] = 25
	var prezzo: int = Economia.price_of(p)
	ok("il prezzo minimo è rispettato", prezzo >= 3)
	ok("cessione inferiore al prezzo", Economia.sell_value(sv, p) < prezzo)
	RegolePwa.solo_pwa = true
	vicino("listino storico PWA", 1.0, Economia.fattore_cartellino(75.0))
	sv.d["fans"] = 0
	vicino("pubblico storico PWA", 0.35, EconomiaPartita.fattore_pubblico(sv))
	vicino("ricavo storico PWA", 0.07 * k, EconomiaPartita.tix_price(sv, ctx))
	ok("il nuovo prezzo si applica al giocatore", absf(float(prezzo) - 0.36 * Economia.price_of(p)) <= 1.0 or prezzo == 3)
	RegolePwa.solo_pwa = false


func test_ricambio_della_rotazione() -> void:
	var sv: StatoCarriera = _carriera("SBILF CUS Udine")
	var ro: Array = sv.squad.slice(0, 9).duplicate(true)
	for p in ro:
		p["age"] = 26
	ok("senza ricambi si investe sul primo prospetto", CampionatoIA.pianifica_ricambio(ro))
	ro[0]["age"] = 23
	ok("con un giovane e nessun veterano si prosegue normalmente", not CampionatoIA.pianifica_ricambio(ro))
	for i: int in range(1, 4):
		ro[i]["age"] = 30
	ok("tre veterani e un solo giovane richiedono un ricambio", CampionatoIA.pianifica_ricambio(ro))
	ro[4]["age"] = 21
	ro[5]["age"] = 20
	ok("con tre giovani il reparto è coperto", not CampionatoIA.pianifica_ricambio(ro))
	ok("rosa incompleta", not CampionatoIA.pianifica_ricambio(ro.slice(0, 8)))
	ro[5]["age"] = 26
	RegolePwa.solo_pwa = true
	ok("nessun intervento in PWA", not CampionatoIA.pianifica_ricambio(ro))
	RegolePwa.solo_pwa = false
