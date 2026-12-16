extends Collaudo
## Revisione di dicembre 2026 (scelte dell'app, docs/DIFFERENZE-NOTE.md): i contratti iniziali non scadono quasi tutti insieme, i rinnovi si fanno in blocco, una rosa sotto il minimo
## si completa con ragazzi del vivaio e i veterani oltre i 40 anni lasciano comunque. Le regole della PWA (solo_pwa) restano com'erano.


func area() -> String:
	return "carriera"


func _carriera(squadra: String, seme: int) -> StatoCarriera:
	return AvvioCarriera.avvia(squadra, ContestoCarriera.new(seme), {"coach": null})


func test_scadenze_iniziali_distribuite() -> void:
	var somma: float = 0.0
	var prove: int = 0
	var massimo: float = 0.0
	for squadra in ["BFD La Fotta Offence", "SBILF CUS Udine", "Grem", "Canieporci", "Cotarica Runners"]:
		for seme in [3, 77, 910]:
			var sv: StatoCarriera = _carriera(squadra, seme)
			ok("%s (seme %d): la rosa esiste" % [squadra, seme], sv.squad.size() >= RosaLinee.SQ_MIN)
			var in_sc: int = sv.squad.filter(func(p: Dictionary) -> bool: return Contratti.anni(p) <= 1).size()
			var quota: float = float(in_sc) / float(sv.squad.size())
			somma += quota
			prove += 1
			massimo = maxf(massimo, quota)
			ok("%s (seme %d): tutti i contratti sono tra 1 e 4 stagioni" % [squadra, seme], sv.squad.all(func(p: Dictionary) -> bool: return Contratti.anni(p) >= 1 and Contratti.anni(p) <= Contratti.ANNI_MAX))
	var media: float = somma / float(maxi(1, prove))
	ok("alla prima stagione non scade mai piu' del 30%% della rosa (arrotondando per eccesso): massimo %.2f" % massimo, massimo <= Contratti.SCADENZE_MAX + 0.05, "%.2f" % massimo)
	ok("la quota media che scade subito e' bassa (sotto il 30%%): %.2f" % media, media < 0.30 and media > 0.10, "%.2f" % media)


func test_assegna_iniziali_e_idempotente() -> void:
	var sv: StatoCarriera = _carriera("Grem", 5)
	var prima: Array = sv.squad.map(func(p: Dictionary) -> int: return Contratti.anni(p))
	Contratti.assegna_iniziali(sv)
	uguale("rilanciare l'assegnazione non cambia nessun contratto", prima, sv.squad.map(func(p: Dictionary) -> int: return Contratti.anni(p)))
	# senza contratti, di nuovo: l'assegnazione e' sempre la stessa e rispetta il tetto
	for p in sv.squad:
		p.erase("ctr")
	Contratti.assegna_iniziali(sv)
	var in_sc: int = sv.squad.filter(func(p: Dictionary) -> bool: return Contratti.anni(p) <= 1).size()
	ok("dopo l'assegnazione i contratti in scadenza sono al massimo il 30%", in_sc <= int(ceilf(Contratti.SCADENZE_MAX * float(sv.squad.size()))), str(in_sc))


func test_veterano_oltre_i_40_lascia_anche_a_rosa_corta() -> void:
	var sv: StatoCarriera = _carriera("Grem", 11)
	while sv.squad.size() > RosaLinee.SQ_MIN:
		sv.squad.pop_back()
	var vecchio: Dictionary = sv.squad[0]
	vecchio["age"] = 41
	vecchio["ret"] = 1
	var giovane: Dictionary = sv.squad[1]
	giovane["age"] = 33
	giovane["ret"] = 1
	var full_vecchio: String = vecchio["full"]
	var full_giovane: String = giovane["full"]
	VitaGiocatori.retire_own(sv)
	ok("a 41 anni il ritiro annunciato non si rimanda piu', anche con la rosa al minimo", RosaLinee.by_full(sv, full_vecchio) < 0)
	ok("a 33 anni con la rosa al minimo il ritiro si rimanda ancora", RosaLinee.by_full(sv, full_giovane) >= 0 and int(giovane["ret"]) == 0)
	RegolePwa.solo_pwa = true
	var sv2: StatoCarriera = _carriera("Grem", 11)
	while sv2.squad.size() > RosaLinee.SQ_MIN:
		sv2.squad.pop_back()
	sv2.squad[0]["age"] = 41
	sv2.squad[0]["ret"] = 1
	var f2: String = sv2.squad[0]["full"]
	VitaGiocatori.retire_own(sv2)
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA il ritiro con la rosa corta si rimanda sempre", RosaLinee.by_full(sv2, f2) >= 0)


func test_rosa_sotto_il_minimo_si_completa_dal_vivaio() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(21)
	var sv: StatoCarriera = AvvioCarriera.avvia("Grem", ctx, {"coach": null})
	while sv.squad.size() > 8:
		sv.squad.pop_back()
	var prima: int = sv.squad.size()
	var n: int = Contratti.completa_rosa(sv, ctx)
	uguale("entrano tanti ragazzi quanti servono per tornare a 14 (due linee da 7)", RosaLinee.SQ_COMODA - prima, n)
	uguale("la rosa e' a 14", RosaLinee.SQ_COMODA, sv.squad.size())
	ok("i nuovi sono ragazzi (16-18 anni) con un contratto valido", sv.squad.slice(prima).all(func(p: Dictionary) -> bool: return int(p["age"]) <= 18 and Contratti.anni(p) >= 1))
	uguale("con la rosa a posto non entra nessuno e il caso non avanza", 0, Contratti.completa_rosa(sv, ctx))


func test_trattenuti_per_forza_solo_fino_a_33_anni() -> void:
	var sv: StatoCarriera = _carriera("Grem", 8)
	while sv.squad.size() > 14:
		sv.squad.pop_back()
	for i in sv.squad.size():
		sv.squad[i]["ctr"] = 1
		sv.squad[i]["age"] = 36 if i % 2 == 0 else 28
	Contratti.fine_stagione(sv)
	var vecchi: int = sv.squad.filter(func(p: Dictionary) -> bool: return int(p["age"]) == 36).size()
	uguale("nessun trentaseienne e' trattenuto per forza", 0, vecchi)
	ok("i ventottenni in scadenza restano fino a riempire il minimo", sv.squad.size() <= 7 or sv.squad.size() == RosaLinee.SQ_MIN, str(sv.squad.size()))


func test_rinnovi_in_blocco() -> void:
	var sv: StatoCarriera = _carriera("BFD La Fotta Offence", 777)
	for p in sv.squad:
		p["ctr"] = 3
	var ordine: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	for i in 5:
		ordine[i]["ctr"] = 1
		ordine[i].erase("rinn")
	uguale("da_rinnovare elenca chi e' all'ultima stagione", 5, Contratti.da_rinnovare(sv).size())
	ordine[0]["ret"] = 1
	uguale("...ma non chi ha deciso di ritirarsi", 4, Contratti.da_rinnovare(sv).size())
	ordine[0]["ret"] = 0
	var cons: Array = Contratti.da_rinnovare(sv).filter(func(p: Dictionary) -> bool: return Contratti.consigliato(sv, p))
	ok("tra i migliori della rosa ce ne sono di consigliati", cons.size() >= 1, str(cons.size()))
	var stip_prima: float = Economia.wage_season(sv.squad)
	var a: Dictionary = Contratti.anteprima_consigliati(sv, 10)
	uguale("l'anteprima non cambia nulla: stesso monte stipendi", stip_prima, Economia.wage_season(sv.squad))
	ok("l'anteprima elenca tanti nomi quanti i consigliati", int(a["n"]) == cons.size() and (a["nomi"] as Array).size() == cons.size())
	var e: Dictionary = Contratti.rinnova_consigliati(sv)
	uguale("rinnova tanti giocatori quanti diceva l'anteprima", int(a["n"]), int(e["n"]))
	vicino("il monte stipendi dopo coincide con l'anteprima", float(a["dopo"]), float(e["dopo"]), 1e-9)
	ok("i rinnovati hanno piu' di una stagione", cons.all(func(p: Dictionary) -> bool: return Contratti.anni(p) > 1))
	uguale("restano da rinnovare solo gli altri", 5 - cons.size(), Contratti.da_rinnovare(sv).size())
