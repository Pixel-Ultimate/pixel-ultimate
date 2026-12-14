extends Collaudo
## Il ciclo completo di una stagione in ogni tipo di campionato con tutti i ganci accesi (mercato, EUCF, offerte tra le leghe): USA, USA Women, Belgio, Francia, Germania, Regno Unito, i Women europei, l'Italia Mixed e USA Mixed,
## giocata tutta con «Simula», poi la stagione nuova, poi il salvataggio e la riapertura. Non confronta con la PWA (lo fanno i test di parita'): controlla che le parti si incastrino e che il gioco non si fermi.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _gioca_stagione(sv: StatoCarriera, ctx: ContestoCarriera, limite: int) -> int:
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < limite:
		if PartitaCarriera.simula(sv, ctx).is_empty():
			break
		n += 1
	return n


func _ciclo(nome: String, seme: int) -> String:
	var ctx: ContestoCarriera = ContestoCarriera.new(seme)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia(nome, ctx, {"coach": null})
	var n: int = _gioca_stagione(sv, ctx, 90)
	if not bool(sv.d.get("done", false)):
		return "%s: la stagione non si chiude (partite %d)" % [nome, n]
	if n < 11:
		return "%s: solo %d partite in una stagione (minimo 11)" % [nome, n]
	# EUCF eventuale: si gioca tutto, poi la stagione nuova
	if Eucf.eu_before_new_season(sv):
		if not Eucf.open_season_europe(sv, ctx):
			return "%s: l'EUCF non si apre" % nome
		_gioca_stagione(sv, ctx, 12)
	# offerte e scambi: se ce ne sono, si rifiutano (la risposta non deve rompere nulla)
	for k in ["job", "trade"]:
		if sv.d.get(k) is Dictionary:
			LegaIncrociata.answer(sv, ctx, k, false)
	if not GiroStagione.new_season(sv, ctx) or sv.season != 2 or sv.event != "camp":
		return "%s: la stagione nuova non parte" % nome
	var n2: int = _gioca_stagione(sv, ctx, 8)
	if n2 < 3:
		return "%s: nella stagione nuova si gioca solo %d partite" % [nome, n2]
	# salvataggio e riapertura
	var dati: Dictionary = sv.a_dizionario()
	var sv2: StatoCarriera = StatoCarriera.da_dizionario(Salvataggi.decodifica(Salvataggi.codifica(dati)))
	var m: Variant = GiroStagione.next_match(sv2)
	if m == null or sv2.team != sv.team or sv2.season != sv.season:
		return "%s: la carriera riaperta non e' uguale" % nome
	return ""


## Un club Mixed italiano della serie data (il primo dei dati): la sua carriera gioca solo contro i Mixed.
func _club_mixed(serie: String, lega: String = "IM") -> String:
	for r in FormatiLeghe.cl(lega):
		if str(r[1]) == serie:
			return str(r[0])
	return ""


func test_cicli_di_tutte_le_leghe() -> void:
	var male: Array[String] = []
	var prove: Array = [["New York PoNY", 301], [ClubUsa.w_names()[3], 302], ["Mooncatchers", 303], ["Tchac", 304], ["M.U.C.", 305], ["Ka-Pow!", 306], ["BFD Shout", 307], ["Iceni", 308], ["Mooncup Astra", 309], ["Freezgo Women", 310], ["Heidees Women", 311], [_club_mixed("A"), 312], [_club_mixed("B"), 313], [_club_mixed("N1", "UM"), 314]]
	for p in prove:
		var d: String = _ciclo(str(p[0]), int(p[1]))
		if d != "":
			male.append(d)
	ok("ogni tipo di campionato gioca una stagione intera, la stagione nuova e si salva e riapre (%d carriere)" % prove.size(), male.is_empty(), "; ".join(male.slice(0, 4)))
