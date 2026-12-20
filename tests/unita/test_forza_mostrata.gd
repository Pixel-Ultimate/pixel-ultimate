extends Collaudo
## La forza che si vede deve essere la stessa prima e dopo l'inizio della carriera (segnalazione del 20/12/2026: «scelgo le squadre con una potenza, entro in carriera e ne hanno un'altra»).
## Misura fatta con tools/diagnostica: la tua squadra parte sempre con il numero della scelta; gli avversari al massimo di un punto di scarto (rosa generata con un altro seme);
## la differenza grande era il bonus di difficolta' (+2 Medio, +4 Difficile, +6 Estrema) sommato al numero «loro» della Home: ora si mostra a parte.


func area() -> String:
	return "carriera"


func _anteprima(lk: String, n: String) -> Array:
	if lk == "IT":
		return Italia.rosa_anteprima(n)
	if Mondo.us_league(lk):
		return RoseUsa.us_roster(n, "preview|" + n, {}, 1)
	return RoseLega.ln_roster(n, "preview|" + n, {}, 1)


func test_la_tua_squadra_parte_con_la_forza_della_scelta() -> void:
	for scelta: Array in [["IT", "BFD La Fotta Offence"], ["IT", "DiscoBolo"], ["FR", FormatiLeghe.cl("FR")[0][0]], ["BE", FormatiLeghe.cl("BE")[0][0]], ["US", ClubUsa.team().keys()[0]]]:
		var lk: String = scelta[0]
		var n: String = scelta[1]
		var sv: StatoCarriera = AvvioCarriera.inizia(n, ContestoCarriera.new(4242), {"coach": null, "slot": 1})
		var mostrata: float = Potenza.roster_power(_anteprima(lk, n))
		uguale("%s (%s): forza della scelta = forza a inizio carriera" % [n, lk], int(Js.arrotonda(mostrata)), int(Js.arrotonda(Forza.squad_power(sv))))


func test_gli_avversari_cambiano_al_massimo_di_poco() -> void:
	var sv: StatoCarriera = AvvioCarriera.inizia("BFD La Fotta Offence", ContestoCarriera.new(777), {"coach": null, "slot": 1})
	var peggiore: float = 0.0
	for n: String in (sv.d["rost"] as Dictionary):
		peggiore = maxf(peggiore, absf(Potenza.roster_power(_anteprima("IT", n)) - Potenza.roster_power(sv.d["rost"][n])))
	ok("nessun club italiano cambia piu' di 2 punti tra scelta e carriera (la rosa generata ha un altro seme)", peggiore <= 2.0, "scarto massimo %.2f" % peggiore)


func test_il_bonus_di_difficolta_si_mostra_a_parte() -> void:
	var sv: StatoCarriera = AvvioCarriera.inizia("BFD La Fotta Offence", ContestoCarriera.new(777), {"coach": null, "slot": 1})
	var club: String = (sv.d["rost"] as Dictionary).keys()[0]
	var m: Dictionary = {"name": club, "roster": sv.d["rost"][club]}
	var base: float = Potenza.roster_power(m["roster"])
	for v: Array in [["easy", 0], ["med", 2], ["hard", 4], ["xtr", 6]]:
		sv.d["diff"] = v[0]
		var f: Dictionary = RiquadriCasa.forza_avversaria(sv, m)
		ok("%s: il numero base resta quello della rosa (come nella scelta)" % v[0], is_equal_approx(float(f["base"]), base))
		uguale("%s: il bonus mostrato a parte" % v[0], int(v[1]), int(f["plus"]))
