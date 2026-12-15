extends Collaudo
## Il ciclo completo di una stagione con tutti i ganci accesi (mercato e EUCF): una stagione di Serie A giocata tutta con «Simula» (e playoff), poi, se ci si qualifica, l'EUCF fino alla fine, poi la stagione
## nuova. Non confronta con la PWA (lo fanno i test di parita'): controlla che le parti si incastrino e che il gioco non si fermi mai.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_stagione_ed_europa() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(4242)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.avvia("BFD La Fotta Offence", ctx, {"coach": null})
	# Qui serve la qualificazione. La probabilità di vincere si prova a parte.
	ctx.vantaggio = 250.0
	var guardia: int = 0
	while GiroStagione.next_match(sv) != null and guardia < 80:
		var r: Dictionary = PartitaCarriera.simula(sv, ctx)
		guardia += 1
		if r.is_empty():
			break
	ok("la stagione italiana si chiude da sola giocando le partite", bool(sv.d.get("done", false)) and guardia < 80, "partite: %d" % guardia)
	ctx.vantaggio = 0.0
	var qualificati: bool = Eucf.eu_before_new_season(sv)
	ok("la prima della Serie A e' qualificata all'EUCF e la stagione nuova e' bloccata finche' non si gioca", qualificati and not GiroStagione.new_season(sv, ctx), "qualificati: %s" % str(qualificati))
	if not qualificati:
		return
	ok("si apre l'EUCF", Eucf.open_season_europe(sv, ctx) and sv.event == "eu")
	var g2: int = 0
	while GiroStagione.next_match(sv) != null and g2 < 12:
		PartitaCarriera.simula(sv, ctx)
		g2 += 1
	ok("l'EUCF finisce dopo al massimo 7 tue partite", g2 >= 3 and g2 <= 7 and sv.d["eu"]["state"] != "on", "partite europee: %d, stato %s" % [g2, str(sv.d["eu"]["state"])])
	ok("senza EUCF da giocare la stagione nuova parte", GiroStagione.new_season(sv, ctx) and sv.season == 2 and sv.event == "camp")
