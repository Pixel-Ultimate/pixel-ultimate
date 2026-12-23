extends Collaudo
## Soldi, avvisi e partite simulate della Carriera dopo l'audit del 23/12/2026: conseguenze di chi non investe (Ambizione), avviso prima di andare in rosso (Bilancio), avvisi della panchina
## raggruppati, mete e assist come in campo (Statistiche), favorite nette piu' sicure nelle simulate (Forza).


func area() -> String:
	return "carriera"


func _carriera() -> Array:
	var ctx: ContestoCarriera = ContestoCarriera.new(21)
	Mercato.collega(ctx)
	return [AvvioCarriera.inizia("BFD Redbulls", ctx, {"coach": null}), ctx]


## Tre inizi di stagione con la cassa piena e la stessa rosa.
func _fermo(diff: String, cassa: int) -> StatoCarriera:
	var sv: StatoCarriera = _carriera()[0]
	sv.d["diff"] = diff
	sv.cash = cassa
	sv.d["amb"] = null
	for i in 3:
		Ambizione.aggiorna(sv)
	return sv


func test_cassa_piena_e_squadra_ferma() -> void:
	var sv: StatoCarriera = _fermo("med", 3000)
	uguale("la dirigenza alza l'obiettivo di un posto", 1, Ambizione.scatti(sv))
	ok("una parte del pubblico resta a casa", Ambizione.pubblico(sv) < 1.0 and Ambizione.pubblico(sv) > 0.8)
	uguale("nessuna tassa: la cassa non si tocca", 3000, sv.cash)
	Ambizione.aggiorna(sv)
	uguale("se continua, un altro posto", 2, Ambizione.scatti(sv))
	sv.cash = 50
	vicino("appena si investe il pubblico torna", 1.0, Ambizione.pubblico(sv))
	Ambizione.aggiorna(sv)
	uguale("e la stagione dopo l'obiettivo e' di nuovo quello normale", 0, Ambizione.scatti(sv))


func test_a_facile_pesa_la_meta() -> void:
	var facile: StatoCarriera = _fermo("easy", 3000)
	var medio: StatoCarriera = _fermo("med", 3000)
	uguale("a Facile il primo anno l'obiettivo non cambia", 0, Ambizione.scatti(facile))
	vicino("e il pubblico cala della meta'", (1.0 - Ambizione.pubblico(medio)) * 0.5, 1.0 - Ambizione.pubblico(facile))
	uguale("chi non ha la cassa piena non se ne accorge", 0, Ambizione.scatti(_fermo("med", 200)))


func test_avviso_prima_di_andare_in_rosso() -> void:
	var c: Array = _carriera()
	var sv: StatoCarriera = c[0]
	sv.cash = 100
	uguale("spesa piu' alta della cassa: subito", 0, Bilancio.rosso_fra(sv, c[1], 101.0))
	sv.cash = 100000
	uguale("con tanti soldi nessun avviso", "", Bilancio.avviso_rosso(sv, c[1], 10.0, 1.0))
	sv.cash = 100
	var piano: int = Bilancio.rosso_fra(sv, c[1], 0.0, 60.0)
	var forte: int = Bilancio.rosso_fra(sv, c[1], 0.0, 200.0)
	ok("una spesa fissa troppo alta porta in rosso entro poche partite", piano > 0 and forte > 0 and forte <= piano, "%d %d" % [piano, forte])
	ok("la frase dice quante partite", Bilancio.avviso_rosso(sv, c[1], 0.0, 60.0).contains(str(piano)) or piano == 1)


func test_un_avviso_solo_per_chi_resta_in_panchina() -> void:
	var sv: StatoCarriera = _carriera()[0]
	sv.d["alerts"] = []
	var tre: Array = sv.squad.slice(0, 3)
	for p in tre:
		p["idle"] = 6
	VitaGiocatori._avviso_panchina(sv, tre)
	uguale("tre scontenti insieme, un avviso", 1, sv.d["alerts"].size())
	for p in tre:
		ok("il nome c'e'", str(sv.d["alerts"][0]["txt"]).contains(Notizie.pname(p)))
	VitaGiocatori._avviso_panchina(sv, [tre[0]])
	uguale("chi si lamenta di nuovo ha ancora il suo messaggio", 2, sv.d["alerts"].size())
	ok("ma non interrompe", not sv.d["alerts"].any(func(a: Dictionary) -> bool: return str(a["txt"]).contains("di nuovo") and Js.vero(a.get("imp"))))


func test_mete_e_assist_come_in_campo() -> void:
	var ro: Array = []
	for i in 14:
		ro.append({"r": "H" if i % 2 == 0 else "C", "s": Overall.KEYS.reduce(func(d: Dictionary, k: String) -> Dictionary: d[k] = 60 + i; return d, {})})
	for cosa: String in ["g", "a"]:
		var pesi: Array = Statistiche.pesi_simulata(ro, cosa, 3, true)
		var tot: float = 0.0
		var h: float = 0.0
		for i in ro.size():
			tot += pesi[i]
			h += pesi[i] if ro[i]["r"] == "H" else 0.0
		vicino("«%s»: la quota degli Handler e' quella misurata in campo" % cosa, Statistiche.QUOTA_H[cosa], h / tot, 0.0001)
		uguale("«%s»: chi ha segnato non si serve da solo" % cosa, 0.0, float(pesi[3]))
	var soli: Array = ro.filter(func(o: Dictionary) -> bool: return o["r"] == "H")
	ok("con soli Handler segna comunque qualcuno", float(Statistiche.pesi_simulata(soli, "g", -1, false).max()) > 0.0)


func test_simulata_piu_netta_solo_da_otto_punti() -> void:
	var sv: StatoCarriera = StatoCarriera.new()
	for diff: String in ["easy", "med", "hard", "xtr"]:
		sv.d["diff"] = diff
		var cd: Dictionary = Forza.car_diff(sv)
		var p: Callable = func(d: float) -> float: return PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(Forza.scarto_rapido(d, cd)), 7)
		ok("%s: a +12 la favorita vince almeno tre volte su quattro" % diff, p.call(12.0) >= 0.72, "%.2f" % p.call(12.0))
		ok("%s: a +20 quasi sempre" % diff, p.call(20.0) >= 0.88 and p.call(20.0) < 1.0, "%.2f" % p.call(20.0))
		var prima: float = -1.0
		for d in range(-20, 31):
			ok("%s: la probabilita' cresce con il divario (%d)" % [diff, d], p.call(float(d)) >= prima - 0.0001)
			prima = p.call(float(d))
