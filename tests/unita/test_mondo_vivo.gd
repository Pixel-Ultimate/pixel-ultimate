extends Collaudo
## Il mondo della carriera dopo tante stagioni: talenti che continuano ad arrivare, campionati che non vince sempre la stessa, squadre straniere che cambiano, cambio di lega senza trovare
## una lega di anziani (TalentiMondo, RicambioEstero).


func area() -> String:
	return "campionati"


func _carriera(club: String, seme: int) -> Array:
	var ctx: ContestoCarriera = ContestoCarriera.new(seme)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	return [AvvioCarriera.inizia(club, ctx, {"coach": null}), ctx]


func _eta_media(ro: Array) -> float:
	return ro.reduce(func(t: float, o: Dictionary) -> float: return t + float(o["age"]), 0.0) / float(ro.size())


func test_i_talenti_continuano_ad_arrivare() -> void:
	var c: Array = _carriera("BFD Redbulls", 11)
	var sv: StatoCarriera = c[0]
	var forti: Array = []
	var fuori: int = 0
	for anno in 12:
		sv.d["season"] = sv.season + 1
		CampionatoIA.age_players(sv, c[1])
		CampionatoIA.evolve_league(sv, c[1])
		var tanti: int = 0
		for club in sv.d["rost"]:
			for o: Dictionary in sv.d["rost"][club]:
				tanti += int(Overall.ovr_x(o) >= 90.0)
				if int(o.get("fen", 0)) == sv.season:
					forti.append(club)
					fuori += int(int(o["age"]) > 21 or Progressione.pot_x(o) < Overall.ovr_x(o) + 3.0)
		if anno == 11:
			ok("dopo 12 stagioni restano fuoriclasse da 90 in su", tanti >= 2, str(tanti))
	ok("i talenti continuano ad arrivare, ma restano rari", forti.size() >= 1 and forti.size() <= 14, str(forti.size()))
	uguale("sono giovani e con margine", 0, fuori)


## Mai un appuntamento fisso: in tante estati ce ne sono di vuote e di buone, e un club che ha gia' il suo talento non ne riceve un altro.
func test_annate_buone_e_magre() -> void:
	var c: Array = _carriera("BFD Redbulls", 21)
	var sv: StatoCarriera = c[0]
	var vuote: int = 0
	var in_a: int = 0
	var doppi: int = 0
	for anno in 60:
		sv.d["season"] = sv.season + 1
		var nuovi: Array = TalentiMondo.estate(sv, c[1])
		vuote += int(nuovi.is_empty())
		in_a += nuovi.filter(func(t: Dictionary) -> bool: return t["fascia"] == 0).size()
		for club in sv.d["rost"]:
			var suoi: Array = (sv.d["rost"][club] as Array).filter(func(o: Dictionary) -> bool: return o.has("fen"))
			doppi += int(suoi.size() > 1)
			for o: Dictionary in suoi:
				if sv.season - int(o["fen"]) >= 6:
					o.erase("fen")   # qui nessuno invecchia: dopo sei stagioni il posto torna libero
	ok("piu' della meta' delle estati non porta nessuno", vuote > 30, str(vuote))
	ok("in Serie A al massimo uno ogni due estati, in media", in_a >= 4 and in_a <= 30, str(in_a))
	uguale("mai due nello stesso club", 0, doppi)


## Chi ha il marchio cresce di piu' d'estate, ma non tutti allo stesso modo; gli altri come prima.
func test_non_tutti_sbocciano() -> void:
	var v: Array = range(40).map(func(i: int) -> float: return TalentiMondo.crescita({"full": "Prova %d" % i, "age": 20, "fen": 2}))
	ok("alcuni poco, altri molto", v.min() < 1.6 and v.max() > 3.4 and v.min() >= 1.0, "%.2f-%.2f" % [v.min(), v.max()])
	vicino("da grandi crescono come tutti", 1.0, TalentiMondo.crescita({"full": "Prova 1", "age": 27, "fen": 2}))
	vicino("chi non ha il marchio non cambia", 1.0, TalentiMondo.crescita({"full": "Prova 1", "age": 20}))


func test_di_rado_il_talento_e_tuo() -> void:
	var c: Array = _carriera("BFD Redbulls", 9)
	var sv: StatoCarriera = c[0]
	var p: float = TalentiMondo.probabilita_tua(sv)
	ok("raro", p > 0.0 and p <= 0.09, str(p))
	sv.d["fac"]["viv"] = Economia.FAC_MAX
	ok("il vivaio aiuta un po'", TalentiMondo.probabilita_tua(sv) > p and TalentiMondo.probabilita_tua(sv) <= 0.11, str(TalentiMondo.probabilita_tua(sv)))
	var arrivato: Variant = null
	var stagioni: int = 0
	var prima: int = sv.squad.size()
	while arrivato == null and stagioni < 400:
		stagioni += 1
		arrivato = TalentiMondo.tuo(sv, c[1])
	ok("prima o poi arriva", arrivato != null, str(stagioni))
	uguale("entra in rosa", prima + 1, sv.squad.size())
	ok("giovane, forte, con margine", int(arrivato["age"]) <= 21 and Overall.ovr_x(arrivato) <= TalentiMondo.TUO_MAX + 2.0 and Progressione.pot_x(arrivato) > Overall.ovr_x(arrivato) + 3.0, "%.1f" % Overall.ovr_x(arrivato))
	for i in 60:
		uguale("finche' e' giovane non ne arriva un altro", null, TalentiMondo.tuo(sv, c[1]))
	for q: Dictionary in sv.squad:
		q.erase("fen")
		for k: String in Overall.KEYS:
			q["s"][k] = 95
	ok("con tanti campioni in rosa e' ancora piu' raro", TalentiMondo.probabilita_tua(sv) < p, str(TalentiMondo.probabilita_tua(sv)))
	RegolePwa.solo_pwa = true
	uguale("con le regole della PWA mai", null, TalentiMondo.tuo(sv, c[1]))
	RegolePwa.solo_pwa = false


func test_i_talenti_possono_nascere_anche_in_b_e_c() -> void:
	var c: Array = _carriera("BFD Redbulls", 5)
	ok("probabilita' piu' alta in alto, mai zero in basso", TalentiMondo.PROB[0] > TalentiMondo.PROB[1] and TalentiMondo.PROB[1] >= TalentiMondo.PROB[2] and TalentiMondo.PROB[2] > 0.0)
	for f in 3:
		var o: Dictionary = TalentiMondo.talento(c[0], c[1], "DiscoBolo", 60.0, f, "prova%d" % f)
		ok("fascia %d: gia' forte per la sua squadra" % f, Overall.ovr_x(o) >= 60.0 + TalentiMondo.ORA[f].x - 2.5 and Overall.ovr_x(o) <= TalentiMondo.ORA_MAX + 2.0, "%.1f" % Overall.ovr_x(o))
		ok("fascia %d: potenziale alto" % f, Progressione.pot_x(o) >= 80.0, "%.1f" % Progressione.pot_x(o))


func test_chi_vince_sempre_rallenta() -> void:
	var c: Array = _carriera("BFD Redbulls", 5)
	var sv: StatoCarriera = c[0]
	var club: String = (sv.d["mem"][sv.sr] as Array).filter(func(n: String) -> bool: return n != sv.team)[0]
	var calo: Array = []
	for i in 4:
		sv.d["next"] = {"champs": {sv.sr: club}}
		calo.append(float(TalentiMondo.alternanza(sv).get(club, 0.0)))
	ok("ogni titolo di fila pesa di piu'", calo[3] < calo[1] and calo[3] < 0.0, str(calo))
	ok("con un limite", calo[3] >= -TalentiMondo.CALO_MAX, str(calo))


func test_le_squadre_straniere_cambiano_sempre_allo_stesso_modo() -> void:
	var sv: StatoCarriera = _carriera("BFD Redbulls", 5)[0]
	var club: String = FormatiLeghe.cl("FR")[0][0]
	var prima: Array = RicambioEstero.rosa(sv, club, Mondo.rosa_anteprima(club))
	uguale("alla prima stagione la rosa e' quella di partenza", Mondo.rosa_anteprima(club).map(func(o: Dictionary) -> String: return o["full"]), prima.map(func(o: Dictionary) -> String: return o["full"]))
	sv.d["season"] = 10
	var dopo: Array = RicambioEstero.rosa(sv, club, Mondo.rosa_anteprima(club))
	uguale("due volte la stessa domanda, la stessa rosa", JSON.stringify(dopo), JSON.stringify(RicambioEstero.rosa(sv, club, Mondo.rosa_anteprima(club))))
	var nomi: Array = prima.map(func(o: Dictionary) -> String: return o["full"])
	var nuovi: int = dopo.filter(func(o: Dictionary) -> bool: return not nomi.has(o["full"])).size()
	ok("dopo nove anni una parte e' nuova", nuovi >= 3 and nuovi < dopo.size(), "%d su %d" % [nuovi, dopo.size()])
	ok("l'eta' resta da squadra vera", _eta_media(dopo) < 31.0, "%.1f" % _eta_media(dopo))
	ok("il livello resta vicino a quello del club", absf(Potenza.roster_power(dopo) - Potenza.roster_power(prima)) < 9.0)


func test_cambio_di_lega_avanti_negli_anni() -> void:
	var c: Array = _carriera("BFD Redbulls", 5)
	var sv: StatoCarriera = c[0]
	sv.d["season"] = 14
	var nuovo: StatoCarriera = LegaIncrociata.switch_league(sv, c[1], FormatiLeghe.cl("FR")[0][0], false)["sv"]
	var eta: float = 0.0
	var n: int = 0
	var vecchi: int = 0
	for club in nuovo.d["rost"]:
		for o: Dictionary in nuovo.d["rost"][club]:
			eta += float(o["age"])
			n += 1
			vecchi += int(int(o["age"]) >= 40)
	ok("nella lega nuova l'eta' media e' normale", eta / float(n) < 30.0, "%.1f" % (eta / float(n)))
	uguale("nessun quarantenne in campo", 0, vecchi)
	uguale("il mondo e' quello di prima", RicambioEstero.seme_mondo(sv), RicambioEstero.seme_mondo(nuovo))
	var mostrata: float = RicambioEstero.forza(sv, FormatiLeghe.cl("FR")[1][0])
	ok("la forza di un'offerta e' una potenza vera", mostrata > 30.0 and mostrata < 99.0, "%.1f" % mostrata)
