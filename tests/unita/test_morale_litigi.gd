extends Collaudo
## Morale e affiatamento (scelte dell'app, docs/DIFFERENZE-NOTE.md): la reazione ai break dentro la partita (MoralePartita), i litigi sotto soglia (Litigi), gli allenamenti e gli
## imprevisti con il morale alto, il colore della barra del morale.


class Mock:
	var s: Dictionary = {}


func area() -> String:
	return "carriera"


func _carriera() -> StatoCarriera:
	return AvvioCarriera.avvia("BFD La Fotta Offence", ContestoCarriera.new(777), {"coach": null})


func _squadra() -> Array:
	var l: Array = []
	for i in 3:
		var m: Mock = Mock.new()
		for k in Campo.KEYS:
			m.s[k] = 60.0
		l.append(m)
	return l


func _partita(morale: float, livello: int) -> StatoPartita:
	var g: StatoPartita = StatoPartita.new()
	g.mor_car = morale
	g.lvl = [0.0, float(livello)]
	return g


func _stat(sq: Array) -> float:
	return float((sq[0] as Mock).s[Campo.KEYS[0]])


func test_reazione_al_break() -> void:
	var alta: Array = _squadra()
	var g: StatoPartita = _partita(95.0, 0)
	MoralePartita.dopo_meta(g, alta, 1, 1)   # l'avversaria segna dopo aver battuto il pull: break subito
	ok("morale alto: dopo un break subito la squadra si carica (statistiche in piu')", _stat(alta) > 60.0 and g.mor_off > 0, str(_stat(alta)))
	var bassa: Array = _squadra()
	var g2: StatoPartita = _partita(15.0, 1)
	MoralePartita.dopo_meta(g2, bassa, 1, 1)
	ok("morale basso: dopo un break subito la squadra si sfalda (statistiche in meno)", _stat(bassa) < 60.0 and g2.mor_off < 0, str(_stat(bassa)))
	var media: Array = _squadra()
	var mio: Array = _squadra()
	var g4: StatoPartita = _partita(95.0, 0)
	MoralePartita.dopo_meta(g4, mio, 0, 0)   # un break fatto
	ok("morale alto: anche un break fatto carica la squadra", _stat(mio) > 60.0)
	var g3: StatoPartita = _partita(55.0, 1)
	MoralePartita.dopo_meta(g3, media, 1, 1)
	uguale("morale nella norma: nessun effetto", 60.0, _stat(media))
	MoralePartita.dopo_meta(g2, bassa, 0, 1)   # la meta dopo (non e' un break): l'effetto si spegne di un passo alla volta
	ok("l'effetto dura un punto e poi si spegne", _stat(bassa) > 57.0 and absf(g2.mor_off) < 3.0)
	var fuori: Array = _squadra()
	MoralePartita.dopo_meta(_partita(-1.0, 0), fuori, 1, 1)
	uguale("fuori dalla carriera (morale -1) non cambia niente", 60.0, _stat(fuori))


func test_difficolta_e_morale_nella_partita() -> void:
	var facile: StatoPartita = _partita(60.0, 0)
	var estrema: StatoPartita = _partita(60.0, 3)
	MoralePartita.dopo_meta(facile, _squadra(), 1, 0)
	MoralePartita.dopo_meta(estrema, _squadra(), 1, 0)
	ok("un punto subito abbassa il morale di piu' alla difficolta' alta", estrema.mor_car < facile.mor_car, "%s %s" % [estrema.mor_car, facile.mor_car])
	var f2: StatoPartita = _partita(60.0, 0)
	var e2: StatoPartita = _partita(60.0, 3)
	MoralePartita.dopo_meta(f2, _squadra(), 0, 1)
	MoralePartita.dopo_meta(e2, _squadra(), 0, 1)
	ok("un punto segnato alza il morale di piu' alla difficolta' bassa", f2.mor_car > e2.mor_car and e2.mor_car > 60.0, "%s %s" % [f2.mor_car, e2.mor_car])


func test_gravita_dei_litigi() -> void:
	uguale("sopra 50 non si litiga", -1, Litigi.gravita(60.0))
	uguale("sotto 50: lieve", 0, Litigi.gravita(45.0))
	uguale("sotto 40: medio", 1, Litigi.gravita(35.0))
	uguale("sotto 30: serio", 2, Litigi.gravita(25.0))
	uguale("sotto 20: gravissimo", 3, Litigi.gravita(10.0))
	ok("piu' e' grave, piu' pesa in campo", Litigi.PENA[0] < Litigi.PENA[1] and Litigi.PENA[1] < Litigi.PENA[2] and Litigi.PENA[2] < Litigi.PENA[3])


func _litigio(sv: StatoCarriera, t: int, chem: float) -> void:
	sv.chem = chem
	sv.d["lit"] = {"a": sv.squad[0]["full"], "b": sv.squad[1]["full"], "c0": chem, "n": 0, "t": t}


func test_litigi_nascono() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	sv.chem = 80.0
	for i in 40:
		Litigi.dopo_partita(sv, ctx)
	ok("con l'affiatamento alto non si litiga mai", Litigi.attivo(sv) == null)
	sv.chem = 10.0
	for i in 60:
		if Litigi.attivo(sv) != null:
			break
		Litigi.dopo_partita(sv, ctx)
	ok("con l'affiatamento basso prima o poi due giocatori litigano", Litigi.attivo(sv) != null)
	uguale("la gravita' e' quella dell'affiatamento: gravissimo", 3, int(Litigi.attivo(sv)["t"]))
	uguale("la coppia ha due giocatori della rosa", 2, Litigi.coppia(sv).size())
	ok("c'e' l'avviso nelle notizie, detto dai giocatori", (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool: return str(a["txt"]).contains("«")))
	vicino("la pena in campo e' quella della gravita'", Litigi.PENA[3], Litigi.pena(sv))


func test_litigio_lieve_si_risolve_da_solo() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	_litigio(sv, 0, 45.0)
	sv.chem = 45.0 + Litigi.SALITA + 1.0
	Litigi.dopo_partita(sv, ctx)
	ok("lieve: se l'affiatamento risale fanno pace da soli", Litigi.attivo(sv) == null)


func test_litigio_serio_non_si_risolve_da_solo() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	_litigio(sv, 2, 25.0)
	sv.chem = 60.0   # l'affiatamento e' risalito molto, ma sotto 30 non basta
	var cassa: int = sv.cash
	Litigi.dopo_partita(sv, ctx)
	ok("serio: anche con l'affiatamento risalito non fanno pace da soli", Litigi.attivo(sv) != null)
	Litigi.dopo_partita(sv, ctx)
	ok("serio: alla seconda partita interviene il club senza addebiti", Litigi.attivo(sv) == null and sv.cash == cassa)
	ok("il club manda un avviso importante", (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool:
		return Js.vero(a.get("imp")) and str(a["txt"]).begins_with("Il club è intervenuto")))


func test_litigio_gravissimo_cede_un_giocatore() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	_litigio(sv, 3, 10.0)
	var rosa: int = sv.squad.size()
	var cassa: int = sv.cash
	Litigi.dopo_partita(sv, ctx)
	var numero: int = sv.d["lit"]["numero"]
	uguale("gravissimo: alla prima partita nessuna cessione improvvisa", rosa, sv.squad.size())
	var critico: Array = (sv.d["alerts"] as Array).filter(func(a: Dictionary) -> bool: return str(a["txt"]).begins_with("Situazione critica"))
	ok("...ma un avviso critico importante che dice chi verrebbe ceduto", critico.size() == 1 and Js.vero(critico[0].get("imp")))
	var aperti: Array = (sv.d["alerts"] as Array).filter(func(a: Dictionary) -> bool: return a.get("act") == "lite" and Posta.al_open(sv, a))
	ok("...e resta aperta una sola decisione, la mediazione", aperti.size() == 1 and Litigi.intervento(sv) == "mediazione", str(aperti.size()))
	Litigi.dopo_partita(sv, ctx)
	uguale("senza pace, alla seconda partita il club cede uno dei due", rosa - 1, sv.squad.size())
	ok("...e la decisione del litigio finito si chiude", not (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool: return a.get("act") == "lite" and Posta.al_open(sv, a)))
	ok("...e incassa solo una parte del suo valore", sv.cash > cassa and Litigi.attivo(sv) == null)
	uguale("stesso numero fino alla chiusura", numero, sv.d["esitoLite"]["numero"])
	uguale("incasso effettivo", sv.cash - cassa, sv.d["esitoLite"]["incasso"])
	uguale("cessione automatica gratuita", 0, sv.d["esitoLite"]["spesa"])
	ok("la cessione genera un avviso importante", (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool:
		return Js.vero(a.get("imp")) and str(a["txt"]).contains("il club cede")))


func test_litigio_gravissimo_con_rosa_corta() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	sv.squad.resize(RosaLinee.SQ_MIN + 1)
	_litigio(sv, 3, 10.0)
	var cassa: int = sv.cash
	Litigi.dopo_partita(sv, ctx)
	ok("rosa corta: nessun preavviso di cessione", not (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool:
		return str(a["txt"]).begins_with("Situazione critica")))
	Litigi.dopo_partita(sv, ctx)
	ok("rosa corta: l’incontro è gratuito e la rosa resta intera", Litigi.attivo(sv) == null and sv.cash == cassa and sv.squad.size() == RosaLinee.SQ_MIN + 1)


func test_interventi_nel_litigio() -> void:
	var sv: StatoCarriera = _carriera()
	_litigio(sv, 2, 25.0)
	sv.cash = 500
	uguale("nel litigio serio la sola proposta e' il colloquio con i due", "colloquio", Litigi.intervento(sv))
	ok("senza interventi la pace non ha spinte", Litigi.aiuto(sv) == 0.0)
	ok("le altre proposte non ci sono", Litigi.perche_no(sv, "mediazione") != "" and not Litigi.INTERVENTI.has("riunione"))
	var cassa: int = sv.cash
	var m: String = Litigi.intervieni(sv, "colloquio")
	ok("il colloquio aiuta e costa crediti", Litigi.aiuto(sv) > 0.0 and sv.cash == cassa - Litigi.costo(sv, "colloquio"), m)
	ok("un solo intervento per giornata", Litigi.perche_no(sv, "colloquio") != "")
	sv.d["lit"]["t"] = 3
	sv.d["played"] = sv.int0("played") + 1
	uguale("se diventa gravissimo la proposta e' la mediazione del club", "mediazione", Litigi.intervento(sv))
	Litigi.intervieni(sv, "mediazione")
	sv.d["played"] = sv.int0("played") + 1
	Litigi.intervieni(sv, "mediazione")
	uguale("spese cumulative", cassa - sv.cash, sv.d["lit"]["spesa"])
	vicino("gli interventi non azzerano mai il rischio", Litigi.AIUTO_MAX, Litigi.aiuto(sv))
	for t in [0, 1]:
		var lieve: StatoCarriera = _carriera()
		_litigio(lieve, t, 45.0)
		ok("nel litigio %s nessuna proposta: si chiariscono da soli o ci pensa il club" % Litigi.NOMI[t], Litigi.intervento(lieve) == "" and Litigi.perche_no(lieve, "colloquio") != "")
	var paci: int = 0
	for seme in 200:
		var s2: StatoCarriera = _carriera()
		_litigio(s2, 2, 25.0)
		s2.d["lit"]["aiuto"] = Litigi.AIUTO_MAX
		Litigi.dopo_partita(s2, ContestoCarriera.new(seme))
		if Litigi.attivo(s2) == null:
			paci += 1
	ok("con l'aiuto massimo fanno pace spesso ma non sempre (%d su 200)" % paci, paci > 120 and paci < 185)
	var s3: StatoCarriera = _carriera()
	_litigio(s3, 2, 25.0)
	s3.cash = 0
	ok("senza crediti il colloquio non si puo' fare", Litigi.perche_no(s3, "colloquio") != "")


func test_dopo_un_litigio_una_pausa() -> void:
	var sv: StatoCarriera = _carriera()
	_litigio(sv, 0, 45.0)
	sv.chem = 45.0 + Litigi.SALITA + 1.0
	Litigi.dopo_partita(sv, ContestoCarriera.new(5))
	ok("fanno pace", Litigi.attivo(sv) == null)
	sv.chem = 5.0
	var ctx: ContestoCarriera = ContestoCarriera.new(9)
	for i in Litigi.PAUSA - 1:
		Litigi.dopo_partita(sv, ctx)
		sv.d["played"] = sv.int0("played") + 1
	ok("per qualche partita non nasce un litigio nuovo, anche con l'affiatamento a terra", Litigi.attivo(sv) == null)


func test_litigio_finisce_se_uno_lascia() -> void:
	var sv: StatoCarriera = _carriera()
	_litigio(sv, 1, 35.0)
	sv.d["lit"]["a"] = "Nessuno Qui"
	Litigi.dopo_partita(sv, ContestoCarriera.new(5))
	ok("se uno dei due lascia la squadra il litigio finisce", Litigi.attivo(sv) == null)


func test_regole_della_pwa_fermano_le_novita() -> void:
	var sv: StatoCarriera = _carriera()
	RegolePwa.solo_pwa = true
	sv.chem = 5.0
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	for i in 30:
		Litigi.dopo_partita(sv, ctx)
	sv.mor = 100.0
	var senza_litigi: bool = Litigi.attivo(sv) == null
	var allenamento: float = Forza.mor_allenamento(sv)
	var gruppo: bool = Dinamica.evt_ok(sv, "gruppo")
	var g: StatoPartita = _partita(95.0, 0)
	var sq: Array = _squadra()
	MoralePartita.dopo_meta(g, sq, 1, 1)
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA: niente litigi", senza_litigi)
	uguale("...allenamenti normali", 1.0, allenamento)
	ok("...niente imprevisti positivi", not gruppo)
	uguale("...niente reazione ai break", 60.0, _stat(sq))


func test_serie_negativa_di_lancio() -> void:
	var sim: MatchSim = MatchSim.new()
	var p: GiocatoreSim = GiocatoreSim.new()
	sim.lanci.register_throw(p, false, "")
	sim.lanci.register_throw(p, false, "")
	ok("due lanci sbagliati di fila: serie negativa", p.cold)
	sim.lanci.register_throw(p, true, "")
	sim.lanci.register_throw(p, true, "")
	ok("fuori dalla carriera bastano due lanci riusciti (come nella PWA)", not p.cold)
	for chem in [[40.0, 4], [75.0, 3], [90.0, 2]]:
		var q: GiocatoreSim = GiocatoreSim.new()
		sim.g.chem_car = chem[0]
		sim.lanci.register_throw(q, false, "")
		sim.lanci.register_throw(q, false, "")
		for i in int(chem[1]) - 1:
			sim.lanci.register_throw(q, true, "")
		var ancora: bool = q.cold
		sim.lanci.register_throw(q, true, "")
		ok("con affiatamento %d servono %d lanci riusciti per uscirne" % [int(chem[0]), int(chem[1])], ancora and not q.cold)
	sim.chiudi()


func test_morale_alto_in_carriera() -> void:
	var sv: StatoCarriera = _carriera()
	sv.mor = 60.0
	uguale("sotto 70 gli allenamenti rendono come sempre", 1.0, Forza.mor_allenamento(sv))
	sv.mor = 100.0
	vicino("al massimo del morale gli allenamenti rendono il 15% in piu'", 1.15, Forza.mor_allenamento(sv))
	sv.mor = 50.0
	ok("gli imprevisti positivi richiedono il morale alto", not Dinamica.evt_ok(sv, "gruppo") and not Dinamica.evt_ok(sv, "volontari"))
	sv.mor = 80.0
	ok("con il morale alto gli imprevisti positivi possono capitare", Dinamica.evt_ok(sv, "gruppo"))
	vicino("le richieste di premio dimezzano con il morale alto", 1.0, Dinamica.evt_peso(sv, "aumento"))
	sv.mor = 90.0
	vicino("...e spariscono dall'85", 0.0, Dinamica.evt_peso(sv, "aumento"))
	sv.mor = 40.0
	vicino("con il morale normale pesano come nella PWA", 2.0, Dinamica.evt_peso(sv, "aumento"))


func test_colore_barra_morale() -> void:
	var rosso: Color = RiquadriCasa.colore_morale(0.0)
	var verde: Color = RiquadriCasa.colore_morale(100.0)
	ok("la barra e' rossa al minimo", rosso.r > rosso.g and rosso.r > rosso.b)
	ok("la barra e' verde al massimo", verde.g > verde.r and verde.g > verde.b)


func test_affiatamento_per_difficolta() -> void:
	var guadagni: Array = []
	var perdite: Array = []
	for k: String in ["easy", "med", "hard", "xtr"]:
		var sv: StatoCarriera = _carriera()
		sv.d["diff"] = k
		sv.chem = 50.0
		Forza.cambia_chem(sv, 3.0)
		guadagni.append(sv.chem - 50.0)
		sv.chem = 50.0
		Forza.cambia_chem(sv, -3.0)
		perdite.append(50.0 - sv.chem)
	vicino("facile: +3 intero", 3.0, float(guadagni[0]))
	vicino("estrema: +3 diventa 2,1", 2.1, float(guadagni[3]))
	vicino("facile: -3 intero", 3.0, float(perdite[0]))
	vicino("estrema: -3 diventa 4,5", 4.5, float(perdite[3]))
	ok("piu' sali di difficolta', meno si guadagna", guadagni[0] > guadagni[1] and guadagni[1] > guadagni[2] and guadagni[2] > guadagni[3])
	ok("piu' sali di difficolta', piu' si perde", perdite[0] < perdite[1] and perdite[1] < perdite[2] and perdite[2] < perdite[3])
	var sv2: StatoCarriera = _carriera()
	sv2.d["diff"] = "xtr"
	sv2.chem = 99.0
	Forza.cambia_chem(sv2, 3.0)
	vicino("l'affiatamento non supera 100", 100.0, sv2.chem)
	sv2.chem = 1.0
	Forza.cambia_chem(sv2, -3.0)
	vicino("...ne' scende sotto 0", 0.0, sv2.chem)
	RegolePwa.solo_pwa = true
	sv2.chem = 50.0
	Forza.cambia_chem(sv2, -3.0)
	RegolePwa.solo_pwa = false
	vicino("con le regole della PWA la difficolta' non conta", 47.0, sv2.chem)


func test_pagina_guida() -> void:
	var p: PackedScene = load("res://app/schermate/guida_squadra.tscn") as PackedScene
	ok("la pagina «Morale e affiatamento» esiste", p != null)
	var barre: VBoxContainer = RiquadriCasa.barre(_carriera())
	var b: Button = barre.find_child("info_affiatamento", true, false) as Button
	ok("il tasto «?» è nella riga di Affiatamento", b != null and b.get_parent() == barre.get_child(2))
	barre.free()


func test_vignette_e_battute() -> void:
	var sv: StatoCarriera = _carriera()
	sv.chem = 10.0
	sv.d["lit"] = null
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	for i in 30:
		Litigi.dopo_partita(sv, ctx)
		if Litigi.attivo(sv) != null:
			break
	ok("un litigio fa nascere la vignetta", sv.d.get("vig") is Dictionary and str(sv.d["vig"]["k"]).begins_with("litigio"))
	ok("la vignetta ha le battute dei due giocatori", (sv.d["vig"]["r"] as Array).size() == 2)
	ok("l'avviso e' detto dai giocatori", str((sv.d["alerts"] as Array)[0]["txt"]).contains("«"))
	for k: String in ["rave", "judo", "basket", "fumo", "ferie"]:
		ok("la scusa %s ha la sua battuta" % k, Scuse.frase(k) != "")
	RegolePwa.solo_pwa = true
	var t: Array = Scuse.testo(sv, "fumo", {"f": sv.squad[0]["full"]})
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA il testo della scusa e' quello originale", str(t[1]).contains("canne"))
	var t2: Array = Scuse.testo(sv, "fumo", {"f": sv.squad[0]["full"]})
	ok("nell'app la scusa e' anonima e parla di nuvole", str(t2[1]).begins_with("Anonimo") and str(t2[1]).contains("nuvole") and not str(t2[1]).contains("canne"))
	uguale("titolo nuovo della scusa", "Testa tra le nuvole", str(t2[0]))


func test_finta_e_soglia_facile() -> void:
	vicino("sopra 40 non salta mai", 0.0, FintaAllenamento.probabilita(40.0))
	vicino("a 30 la probabilita' sale", 0.04 + 10.0 * 0.004, FintaAllenamento.probabilita(30.0))
	vicino("la probabilita' ha un tetto", FintaAllenamento.P_MAX, FintaAllenamento.probabilita(0.0))
	var sv: StatoCarriera = _carriera()
	sv.mor = 0.0
	var ctx: ContestoCarriera = ContestoCarriera.new(3)
	var salti: int = 0
	var furbi: Array = []
	for i in 60:
		sv.mor = 10.0
		sv.round = i
		var p: Dictionary = sv.squad[i % sv.squad.size()]
		if FintaAllenamento.prova(sv, ctx, p):
			salti += 1
			ok("il giocatore %s fa il furbo una volta sola a stagione" % p["full"], not furbi.has(p["full"]))
			furbi.append(p["full"])
			vicino("la multa abbassa il morale", 10.0 - FintaAllenamento.MULTA_MORALE, sv.mor)
	ok("con il morale a 10 qualche seduta viene saltata", salti > 0 and salti < 60)
	ok("nasce la vignetta della foto finta", sv.d["vig"]["k"] == "finta")
	sv.mor = 80.0
	var ancora: bool = false
	for i in 40:
		sv.round = 100 + i
		ancora = ancora or FintaAllenamento.prova(sv, ctx, sv.squad[0])
	ok("con il morale alto nessuno fa il furbo", not ancora)
	sv.d["diff"] = "easy"
	vicino("a Facile bastano 4 punti per far pace", 4.0, Litigi.salita(sv))
	sv.d["diff"] = "med"
	vicino("a Medio bastano 4 punti", 4.0, Litigi.salita(sv))
	sv.d["diff"] = "hard"
	vicino("da Difficile ne servono 6", 6.0, Litigi.salita(sv))
	for t in 4:
		ok("il litigio di gravita' %d ha titolo, battute e effetti" % t, Litigi.TITOLI_LITE[t] != "" and (Litigi.FRASI_LITE[t] as Array).size() == 2 and (Litigi.EFFETTI_LITE[t] as Array).size() == 1)


func test_bilanciamento_spogliatoio() -> void:
	var sv: StatoCarriera = _carriera()
	sv.d["diff"] = "med"
	sv.mor = 60.0
	sv.chem = 50.0
	for i in 3:
		Forza.spogliatoio_dopo_partita(sv, false)
	ok("tre sconfitte a Medio scendono sotto 40 di morale", sv.mor < 40.0)
	vicino("tre sconfitte riducono l’affiatamento", 41.375, sv.chem)
	var base: float = sv.chem
	Forza.spogliatoio_dopo_partita(sv, true)
	vicino("una vittoria aiuta l’affiatamento", base + 1.35, sv.chem)
	sv.cash = 0
	ok("senza crediti non si paga la cena", not Economia.organizza_attivita(sv, "cena"))
	sv.cash = 250
	var costo: int = Economia.costo_attivita(sv, "cena")
	var vacanza: int = Economia.costo_attivita(sv, "vacanza")
	ok("la cena costa meno della vacanza", costo < vacanza)
	base = sv.chem
	ok("la cena addebita il prezzo e recupera cinque punti", Economia.organizza_attivita(sv, "cena") and sv.cash == 250 - costo)
	vicino("recupero dopo la cena", base + 5.0, sv.chem)
	ok("la pausa vale sia per la cena sia per la vacanza", not Economia.organizza_attivita(sv, "cena") and not Economia.organizza_attivita(sv, "vacanza"))
	uguale("i tentativi durante la pausa non addebitano crediti", 250 - costo, sv.cash)
	sv = StatoCarriera.da_dizionario(sv.a_dizionario())
	sv.d["played"] = sv.int0("played") + 2
	ok("dopo due partite il blocco è ancora attivo anche riaprendo il salvataggio", Economia.attesa_attivita(sv) == 1 and not Economia.organizza_attivita(sv, "vacanza"))
	sv.d["played"] = sv.int0("played") + 1
	uguale("dopo tre partite si può organizzare una nuova attività", 0, Economia.attesa_attivita(sv))
	sv.chem = 97.0
	ok("la vacanza non supera cento di affiatamento", Economia.organizza_attivita(sv, "vacanza") and sv.chem == 100.0)
	sv.chem = 97.0
	ok("anche la vacanza blocca la cena", not Economia.organizza_attivita(sv, "cena"))
	sv.d["played"] = sv.int0("played") + 3
	sv.chem = 100.0
	ok("al massimo non si può spendere ancora", not Economia.organizza_attivita(sv, "vacanza"))
	ok("i malus crescono con la gravità", Litigi.PENA == [1.5, 2.5, 3.5, 5.0])


func test_imprevisti_rari() -> void:
	var sv: StatoCarriera = _carriera()
	var chi: String = str(sv.squad[0]["full"])
	ok("all'inizio la foto falsa e' possibile", Imprevisti.finta_possibile(sv, chi))
	Imprevisti.segna_finta(sv, chi)
	ok("nella stessa settimana non ne arriva un'altra", not Imprevisti.finta_possibile(sv, str(sv.squad[1]["full"])))
	sv.round += 1
	ok("la settimana dopo puo' toccare a un altro", Imprevisti.finta_possibile(sv, str(sv.squad[1]["full"])))
	ok("ma non di nuovo allo stesso giocatore", not Imprevisti.finta_possibile(sv, chi))
	sv.season += 1
	ok("nella stagione nuova il registro riparte", Imprevisti.finta_possibile(sv, chi))
	# Scuse: con il morale a zero e la pausa rispettata ne arriva una; la partita dopo no, e allo stesso giocatore mai due volte in stagione.
	sv = _carriera()
	sv.event = "camp"
	sv.mor = 0.0
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	var avute: Array = []
	var partite: Array = []
	for g in 80:
		sv.d.erase("evt")
		Scuse.roll(sv, ctx)
		if sv.d.get("evt"):
			var a: Dictionary = sv.d["evt"]["a"]
			ok("scusa a un giocatore nuovo (%s)" % a["f"], not avute.has(a["f"]))
			avute.append(a["f"])
			partite.append(g)
	ok("con il morale a zero le scuse arrivano", partite.size() >= 2)
	var pausa_ok: bool = true
	for i in range(1, partite.size()):
		pausa_ok = pausa_ok and int(partite[i]) - int(partite[i - 1]) >= Scuse.SCUSE_PAUSA_APP
	ok("tra una scusa e l'altra passano almeno %d partite" % Scuse.SCUSE_PAUSA_APP, pausa_ok)
	sv.d.erase("evt")
	Scuse.roll(sv, ctx, true)
	ok("la scusa forzata (prova) ignora la pausa", sv.d.get("evt") != null or avute.size() >= sv.squad.size())
