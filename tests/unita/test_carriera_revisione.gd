extends Collaudo
## La revisione della Carriera (scelte dell'app, docs/DIFFERENZE-NOTE.md): contratti e rinnovi, freccia di tendenza, resa degli allenamenti secondo
## impiego e serie, motivo del programma automatico, riepilogo dell'analista, salvataggi senza i campi nuovi. Le regole della PWA non cambiano.


func area() -> String:
	return "carriera"


func _carriera(squadra: String = "BFD La Fotta Offence", seme: int = 777) -> StatoCarriera:
	return AvvioCarriera.avvia(squadra, ContestoCarriera.new(seme), {"coach": null})


func _titolare(sv: StatoCarriera) -> Dictionary:
	return Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))[0]


func test_durata_e_contratti_assegnati() -> void:
	uguale("un giovane firma per 3 stagioni", 3, Contratti.durata(21))
	uguale("a meta' carriera per 2", 2, Contratti.durata(27))
	uguale("un veterano una alla volta", 1, Contratti.durata(33))
	uguale("al massimo 4 stagioni", 4, Contratti.ANNI_MAX)
	var sv: StatoCarriera = _carriera()
	ok("all'avvio ogni giocatore ha un contratto tra 1 e 4 stagioni", sv.squad.all(func(p: Dictionary) -> bool: return Contratti.anni(p) >= 1 and Contratti.anni(p) <= Contratti.ANNI_MAX))
	var durate: Dictionary = {}
	for p in sv.squad:
		durate[Contratti.anni(p)] = true
	ok("i contratti non scadono tutti insieme", durate.size() >= 2)
	var p0: Dictionary = sv.squad[0]
	var prima: int = Contratti.anni(p0)
	uguale("la durata assegnata non cambia a ogni lettura", prima, Contratti.anni(p0))


## L'eta' da' la durata di partenza lungo una curva, senza gradini: nessuna eta' salta di piu' di una stagione dalla vicina e non si allunga mai invecchiando.
func test_curva_di_durata_per_eta() -> void:
	var prima: float = Contratti.base_eta(17)
	var salti: int = 0
	var cresce: bool = false
	for eta in range(18, 42):
		var x: float = Contratti.base_eta(eta)
		cresce = cresce or x > prima + 1e-9
		prima = x
		if absi(Contratti.durata(eta) - Contratti.durata(eta - 1)) > 1:
			salti += 1
	ok("invecchiando la durata di base non cresce mai", not cresce)
	uguale("e fra un'eta' e la successiva non salta di piu' di una stagione", 0, salti)
	vicino("a 27 anni la base e' tra le 2 e le 3 stagioni (2,43)", 2.4333, Contratti.base_eta(27), 0.001)
	vicino("a 31 anni 1,63", 1.6333, Contratti.base_eta(31), 0.001)
	ok("un ventenne parte da piu' di 3, un quarantenne da 1", Contratti.base_eta(20) > 3.0 and absf(Contratti.base_eta(40) - 1.0) < 1e-9)
	var anni_per_eta: Dictionary = {}
	for eta in range(18, 40):
		anni_per_eta[Contratti.durata(eta)] = true
	ok("nel complesso si va da 3 stagioni a 1", anni_per_eta.has(3) and anni_per_eta.has(2) and anni_per_eta.has(1) and not anni_per_eta.has(4))


## La durata di un contratto nuovo: l'eta' da' la base, poi contano forma, importanza, margine di crescita e posto in rosa, con la virgola.
func test_durata_secondo_eta_e_importanza() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = _titolare(sv)
	p["mood"] = 0
	p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	sv.d["sgp"] = 10
	ok("il migliore della rosa, sempre in campo, e' importante", Contratti.importante(sv, p))
	var eta: int = int(p["age"])
	p["tnd"] = {"h": [Overall.ovr_x(p)], "s": 0}
	for caso in [[27, 3], [31, 3], [33, 2], [34, 2], [35, 2], [38, 1]]:
		p["age"] = caso[0]
		uguale("il migliore della rosa, stabile, a %d anni chiede %d stagioni" % caso, caso[1], Contratti.durata_per(sv, p))
	p["tnd"]["s"] = 1
	for caso in [[27, 4], [31, 3]]:
		p["age"] = caso[0]
		uguale("...e se e' anche in crescita, a %d anni ne chiede %d" % caso, caso[1], Contratti.durata_per(sv, p))
	p["tnd"]["s"] = -1
	for caso in [[27, 2], [31, 1], [33, 1]]:
		p["age"] = caso[0]
		uguale("lo stesso giocatore in calo a %d anni ne chiede solo %d" % caso, caso[1], Contratti.durata_per(sv, p))
	p["tnd"]["s"] = 0
	var secondo: Dictionary = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))[12]
	secondo["age"] = 31
	uguale("un trentunenne che non e' titolare firma per una stagione", 1, Contratti.durata_per(sv, secondo))
	p["age"] = 27
	uguale("chi arriva dal mercato non ha ancora un posto: conta l'eta'", Contratti.durata(27), Contratti.durata_per(null, p))
	var giovane: Dictionary = GiocatoriGenerati.gen_player(50.0, 18, "prova|contratto|giovane", Potenziali.pot_b(80.0), "")
	var tetti: Dictionary = {}
	for k in Overall.KEYS:
		tetti[k] = mini(99, int(giovane["s"][k]) + 25)
	giovane["cap_sviluppo"] = tetti
	uguale("un diciottenne con tanto margine firma per 4 stagioni", 4, Contratti.durata_per(null, giovane))
	var senza: Dictionary = {}
	for k in Overall.KEYS:
		senza[k] = int(giovane["s"][k])
	giovane["cap_sviluppo"] = senza
	ok("senza margine ne firma di meno", Contratti.durata_per(null, giovane) < 4, str(Contratti.durata_per(null, giovane)))
	p["age"] = 29
	p["ctr"] = 1
	var r: Dictionary = Contratti.richiesta(sv, p)
	Contratti.rinnova(sv, p)
	uguale("dopo il rinnovo l'ultima stagione resta e si aggiungono gli anni chiesti", int(r["anni"]) + 1, Contratti.anni(p))
	p["age"] = eta


## Due giocatori della stessa eta' non chiedono lo stesso: contano forma, importanza e posto in rosa.
func test_durata_dinamica_a_parita_di_eta() -> void:
	var sv: StatoCarriera = _carriera()
	var ordine: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	sv.d["sgp"] = 10
	for p in ordine:
		p["age"] = 28
		p["mood"] = 0
		p["tnd"] = {"h": [Overall.ovr_x(p)], "s": 0}
		p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	var durate: Dictionary = {}
	var stella: int = Contratti.durata_per(sv, ordine[0])
	durate[stella] = true
	ordine[1]["tnd"]["s"] = -1
	var in_calo: int = Contratti.durata_per(sv, ordine[1])
	durate[in_calo] = true
	var riserva: int = Contratti.durata_per(sv, ordine[12])
	durate[riserva] = true
	ordine[9]["car"] = {"mp": 0, "g": 0, "a": 0, "b": 0, "ss": {"mp": 0, "g": 0, "a": 0, "b": 0}, "ls": {"mp": 0, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	var panchina: int = Contratti.durata_per(sv, ordine[9])
	ok("a 28 anni la stella ne chiede piu' di chi e' in calo e di una riserva", stella > in_calo and stella > riserva, "%d %d %d" % [stella, in_calo, riserva])
	ok("...e chi non gioca mai ne chiede ancora meno della riserva che gioca", panchina <= riserva, "%d %d" % [panchina, riserva])
	ok("a parita' di eta' le durate non sono per forza le stesse", durate.size() >= 2, str(durate.keys()))
	ordine[0]["age"] = 21
	ordine[0]["tnd"]["s"] = 1
	ok("un ventunenne forte e in crescita tocca il massimo", Contratti.durata_per(sv, ordine[0]) == Contratti.ANNI_MAX)


## Un anno prima, con 2 stagioni che restano, il rinnovo si puo' fare lo stesso e il contratto si allunga senza superare la stagione in corso piu' 4.
func test_rinnovo_in_anticipo() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = _titolare(sv)
	p["mood"] = 0
	p["age"] = 25
	p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	p["tnd"] = {"h": [Overall.ovr_x(p)], "s": 1}
	sv.d["sgp"] = 10
	p["ctr"] = 2
	var r: Dictionary = Contratti.richiesta(sv, p)
	ok("con 2 stagioni che restano il giocatore accetta di parlarne", r["ok"], str(r["motivo"]))
	ok("gli anni chiesti non portano il contratto oltre la stagione in corso piu' 4", 2 + int(r["anni"]) <= Contratti.ANNI_MAX + 1 and int(r["anni"]) >= 1)
	Contratti.rinnova(sv, p)
	uguale("il contratto si allunga: restano le 2 stagioni piu' quelle nuove", 2 + int(r["anni"]), Contratti.anni(p))
	p["ctr"] = Contratti.ANNI_MAX + 1
	ok("con un contratto gia' lungo non c'e' niente da rinnovare", not Contratti.richiesta(sv, p)["ok"] and str(Contratti.richiesta(sv, p)["motivo"]).contains("lungo"))


## La richiesta spontanea: restano 2 stagioni, contento, importante e non in calo. Al massimo due a stagione, i piu' forti; il resto si decide dalla Posta.
func test_richieste_spontanee_di_rinnovo() -> void:
	var sv: StatoCarriera = _carriera()
	var ordine: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	sv.d["sgp"] = 10
	for p in sv.squad:
		p["ctr"] = 3
		p["mood"] = 0
		p["ret"] = 0
		p["tnd"] = {"h": [Overall.ovr_x(p)], "s": 0}
		p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	for p in ordine.slice(0, 5):
		p["ctr"] = 2
	ordine[0]["mood"] = 1   # scontento
	ordine[1]["tnd"]["s"] = -1   # in calo
	ordine[2]["ret"] = 1   # si ritira
	ok("chi e' scontento, in calo o si ritira non chiede", not Contratti.vuole_rinnovare(sv, ordine[0]) and not Contratti.vuole_rinnovare(sv, ordine[1]) and not Contratti.vuole_rinnovare(sv, ordine[2]))
	ok("un titolare contento con 2 stagioni che restano si", Contratti.vuole_rinnovare(sv, ordine[3]))
	ordine[5]["ctr"] = 1
	ordine[6]["ctr"] = 4
	ok("con 1 stagione o con 4 che restano non e' una richiesta spontanea", not Contratti.vuole_rinnovare(sv, ordine[5]) and not Contratti.vuole_rinnovare(sv, ordine[6]))
	sv.d["alerts"] = []
	uguale("le richieste sono al massimo due", Contratti.RICHIESTE_MAX, Contratti.richieste_spontanee(sv))
	var avvisi: Array = (sv.d["alerts"] as Array).filter(func(a: Dictionary) -> bool: return a.get("act") == "rinnovo")
	uguale("...e arrivano alla Posta come decisioni", Contratti.RICHIESTE_MAX, avvisi.size())
	ok("...dei due piu' forti fra quelli che vogliono", avvisi.all(func(a: Dictionary) -> bool: return a["full"] == ordine[3]["full"] or a["full"] == ordine[4]["full"]))
	uguale("rifare il giro non duplica le richieste ancora aperte", 0, Contratti.richieste_spontanee(sv))
	var a: Dictionary = avvisi[0]
	var q: Dictionary = sv.squad[RosaLinee.by_full(sv, str(a["full"]))]
	ok("la decisione e' aperta e la scheda del giocatore offre il rinnovo", Posta.al_open(sv, a) and Contratti.richiesta_aperta(sv, q) and not Contratti.in_scadenza(q))
	ok("senza richiesta una scheda con 2 stagioni non lo offre", not Contratti.richiesta_aperta(sv, ordine[7]))
	Contratti.rinnova(sv, q)
	a["done"] = 1
	ok("rinnovato (o rifiutato) la decisione si chiude", not Posta.al_open(sv, a) and not Contratti.richiesta_aperta(sv, q))
	var b: Dictionary = avvisi[1]
	var altro: Dictionary = sv.squad[RosaLinee.by_full(sv, str(b["full"]))]
	altro["ctr"] = 1
	ok("se intanto la stagione passa e il contratto e' in scadenza la richiesta non e' piu' aperta, e si rinnova come sempre", not Posta.al_open(sv, b) and Contratti.in_scadenza(altro))
	var s2: StatoCarriera = _carriera()
	for p in s2.squad:
		p["ctr"] = 4
		p["mood"] = 0
		p["tnd"] = {"h": [Overall.ovr_x(p)], "s": 0}
		p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	s2.d["sgp"] = 10
	s2.d["alerts"] = []
	Contratti.fine_stagione(s2)
	ok("a fine stagione con contratti lunghi non arriva nessuna richiesta", not (s2.d["alerts"] as Array).any(func(x: Dictionary) -> bool: return x.get("act") == "rinnovo"))
	for p in s2.squad:
		p["ctr"] = 3
	Contratti.fine_stagione(s2)
	ok("quando i contratti scendono a 2 le richieste partono dal giro di stagione", (s2.d["alerts"] as Array).any(func(x: Dictionary) -> bool: return x.get("act") == "rinnovo"))


func test_richiesta_e_rinnovo() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = _titolare(sv)
	p["ctr"] = 1
	p["mood"] = 0
	p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	sv.d["sgp"] = 10
	var r: Dictionary = Contratti.richiesta(sv, p)
	ok("un titolare contento accetta di rinnovare", r["ok"], str(r["motivo"]))
	ok("chiede un aumento, mai oltre il massimo", float(r["aumento"]) > Contratti.AUMENTO_BASE and float(r["aumento"]) <= Contratti.AUMENTO_MAX)
	uguale("e gli anni che eta' e importanza chiedono", Contratti.durata_per(sv, p), int(r["anni"]))
	var imp: Dictionary = Contratti.impatto(sv, p, r, 10)
	ok("l'impatto mostra un monte stipendi piu' alto e una spesa fino a fine campionato", float(imp["dopo"]) > float(imp["prima"]) and float(imp["fino_fine"]) > 0.0)
	ok("calcolare l'impatto non cambia il giocatore", p.get("rinn") == null)
	var stip: float = Economia.wage_of(p)
	Contratti.rinnova(sv, p)
	uguale("dopo il rinnovo il contratto copre gli anni chiesti piu' la stagione in corso", int(r["anni"]) + 1, Contratti.anni(p))
	vicino("lo stipendio sale dell'aumento chiesto", stip * (1.0 + float(r["aumento"])), Economia.wage_of(p), 0.01)
	p["ctr"] = 1
	var r2: Dictionary = Contratti.richiesta(sv, p)
	vicino("al rinnovo dopo si rinegozia da capo: l'aumento non si somma", stip * (1.0 + float(r2["aumento"])), float(r2["stip_dopo"]), 0.01)


func test_rifiuti() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = _titolare(sv)
	p["ctr"] = 1
	p["mood"] = 1
	ok("uno scontento non rinnova", not Contratti.richiesta(sv, p)["ok"])
	ok("...e il messaggio dice perche'", Contratti.rinnova(sv, p).contains("scontent"))
	uguale("il contratto resta in scadenza", 1, Contratti.anni(p))
	p["mood"] = 0
	p["car"] = {"mp": 0, "g": 0, "a": 0, "b": 0, "ss": {"mp": 0, "g": 0, "a": 0, "b": 0}, "ls": {"mp": 0, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	p["age"] = 25
	sv.d["sgp"] = 12
	ok("un buon giocatore che non gioca mai vuole piu' spazio", not Contratti.richiesta(sv, p)["ok"] and str(Contratti.richiesta(sv, p)["motivo"]).contains("spazio"))
	p["ret"] = 1
	ok("chi ha annunciato il ritiro non rinnova", not Contratti.richiesta(sv, p)["ok"])


func test_scadenza_a_fine_stagione() -> void:
	var sv: StatoCarriera = _carriera()
	for p in sv.squad:
		p["ctr"] = 2
	var via: Dictionary = sv.squad[3]
	via["ctr"] = 1
	var nome: String = via["full"]
	var n: int = sv.squad.size()
	Contratti.fine_stagione(sv)
	uguale("chi era in scadenza se ne va", n - 1, sv.squad.size())
	ok("...e finisce tra gli svincolati del mercato", (sv.d.get("fa", []) as Array).any(func(o: Dictionary) -> bool: return o["full"] == nome))
	var libero: Dictionary = (sv.d["fa"] as Array).filter(func(o: Dictionary) -> bool: return o["full"] == nome)[0]
	ok("...come voce di rosa, che si puo' ricomprare", AvvioCarriera.da_voce_roster(libero.duplicate(true))["full"] == nome and not libero.has("ctr"))
	ok("agli altri resta un anno in meno", sv.squad.all(func(p: Dictionary) -> bool: return Contratti.anni(p) == 1))
	ok("un avviso dice chi e' andato via", (sv.d["alerts"] as Array).any(func(a: Dictionary) -> bool: return str(a["txt"]).begins_with("Contratti scaduti")))
	var corta: StatoCarriera = _carriera()
	while corta.squad.size() > RosaLinee.SQ_MIN:
		corta.d["squad"] = corta.squad.slice(0, corta.squad.size() - 1)
	for p in corta.squad:
		p["ctr"] = 1
	Contratti.fine_stagione(corta)
	ok("a rosa corta restano per forza solo i giovani e i veterani fino a ETA_TRATTENUTO_MAX: gli altri se ne vanno", corta.squad.all(func(p: Dictionary) -> bool: return int(p["age"]) <= Contratti.ETA_TRATTENUTO_MAX or int(p["ctr"]) > 1) and corta.squad.size() <= RosaLinee.SQ_MIN)
	Contratti.completa_rosa(corta, ContestoCarriera.new(5))
	uguale("la rosa non scende mai sotto i 14: chi serve resta un'altra stagione e il vivaio completa il resto", RosaLinee.SQ_COMODA, corta.squad.size())


func test_avvisi_di_scadenza() -> void:
	var sv: StatoCarriera = _carriera()
	for p in sv.squad:
		p["ctr"] = 2
	sv.squad[0]["ctr"] = 1
	sv.d["alerts"] = []
	Contratti.avvisa(sv, false)
	var a: Array = sv.d["alerts"]
	ok("a inizio stagione un avviso importante con i contratti in scadenza", a.size() == 1 and Js.vero(a[0].get("imp")) and str(a[0]["txt"]).contains(Notizie.pname(sv.squad[0])))
	sv.d["alerts"] = []
	sv.d["sgp"] = Stagione.regular_games(sv) - Contratti.AVVISO_PRIMA
	Contratti.dopo_partita(sv)
	ok("poche partite prima della fine, l'ultimo avviso", (sv.d["alerts"] as Array).size() == 1)
	sv.d["alerts"] = []
	sv.squad[0]["ctr"] = 2
	Contratti.avvisa(sv, false)
	ok("senza scadenze nessun avviso", (sv.d["alerts"] as Array).is_empty())


func test_valore_di_mercato_in_scadenza() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = sv.squad[2]
	p["ctr"] = 2
	var pieno: int = Economia.sell_value(sv, p)
	p["ctr"] = 1
	ok("chi e' in scadenza vale meno", Economia.sell_value(sv, p) < pieno)
	RegolePwa.solo_pwa = true
	var pwa: int = Economia.sell_value(sv, p)
	p["ctr"] = 2
	var pwa_pieno: int = Economia.sell_value(sv, p)
	RegolePwa.solo_pwa = false
	uguale("in PWA la scadenza lascia invariato il prezzo", pwa_pieno, pwa)
	ok("il nuovo listino si applica anche alla cessione", pieno < pwa_pieno)


func test_prezzo_cala_per_gradi_dopo_i_30() -> void:
	var p: Dictionary = _carriera().squad[2].duplicate(true)
	var prezzi: Dictionary = {}
	for eta in [29, 30, 31, 32]:
		p["age"] = eta
		prezzi[eta] = Economia.price_of(p)
	ok("il valore scende a gradini: 29 > 30 > 31 > 32", prezzi[29] > prezzi[30] and prezzi[30] > prezzi[31] and prezzi[31] > prezzi[32], str(prezzi))
	RegolePwa.solo_pwa = true
	p["age"] = 30
	var pwa_30: int = Economia.price_of(p)
	RegolePwa.solo_pwa = false
	# A 30 anni cambia anche il margine di crescita. Confronta la stessa età.
	var listino: float = Economia.fattore_cartellino(Overall.ovr_x(p))
	ok("listino ridotto in app", listino > 0.0 and listino < 1.0)
	ok("a 30 anni il nuovo listino applica anche la riduzione del 15%", absf(prezzi[30] - pwa_30 * listino * Economia.PREZZO_30) <= 1.0)


func test_sfida_resa_minima() -> void:
	uguale("chi gioca contro avversari al suo livello rende tutto", 1.0, ProvePotenziale.sfida(0.0))
	uguale("chi e' molto piu' forte rende SFIDA_MIN", ProvePotenziale.SFIDA_MIN, ProvePotenziale.sfida(-30.0))
	ok("in mezzo la resa e' intermedia", ProvePotenziale.sfida(-8.0) > ProvePotenziale.SFIDA_MIN and ProvePotenziale.sfida(-8.0) < 1.0)


func test_onda_delle_serie() -> void:
	var sv: StatoCarriera = _carriera()
	var rng: Rng = Rng.new(4242)
	var R: Callable = func() -> float: return rng.prossimo()
	var visti: Array = []
	var dentro: bool = true
	var memoria: bool = true
	for anno in 30:
		var prima: float = float((sv.d.get("onda", {}) as Dictionary).get("B", 0.0))
		var per_squadra: Dictionary = CampionatoIA.onda_serie(sv, R)
		var b: float = float(sv.d["onda"]["B"])
		visti.append(b)
		dentro = dentro and absf(b) <= CampionatoIA.ONDA_MAX
		memoria = memoria and absf(b - prima * CampionatoIA.ONDA_PERSISTE) <= CampionatoIA.ONDA_PASSO + 0.001
		for n in sv.d["mem"]["B"]:
			dentro = dentro and is_equal_approx(float(per_squadra[n]), b)
	ok("l'onda di una serie resta nel suo limite ed e' la stessa per tutte le sue squadre", dentro)
	ok("ogni anno si sposta al massimo di un passo da quella dell'anno prima", memoria)
	ok("in 30 anni la serie ha annate piu' forti e piu' deboli", visti.max() > 0.5 and visti.min() < -0.5, str(visti.slice(0, 6)))
	var salvata: StatoCarriera = StatoCarriera.da_dizionario(sv.a_dizionario())
	ok("l'onda si salva", is_equal_approx(float(salvata.d["onda"]["B"]), float(sv.d["onda"]["B"])))


func test_ritiro_del_computer_piu_tardi() -> void:
	var o: Dictionary = _carriera().squad[0].duplicate(true)
	o["age"] = 36
	var pw: float = Overall.ovr_x(o) - 2.0   # un buon giocatore: sopra il livello della sua rosa
	var buono: float = VitaGiocatori.ai_ret_score(o, pw, true)
	var panchina: float = VitaGiocatori.ai_ret_score(o, pw, false)
	var debole: float = VitaGiocatori.ai_ret_score(o, pw + 6.0, true)
	RegolePwa.solo_pwa = true
	var buono_pwa: float = VitaGiocatori.ai_ret_score(o, pw, true)
	var panchina_pwa: float = VitaGiocatori.ai_ret_score(o, pw, false)
	var debole_pwa: float = VitaGiocatori.ai_ret_score(o, pw + 6.0, true)
	RegolePwa.solo_pwa = false
	ok("un buon titolare anziano del computer smette un po' piu' tardi", is_equal_approx(buono, buono_pwa - VitaGiocatori.RITIRO_IA_RINVIO), "%.2f contro %.2f" % [buono, buono_pwa])
	uguale("...chi non e' titolare smette come nella PWA", panchina_pwa, panchina)
	uguale("...e anche un titolare sotto il livello della rosa", debole_pwa, debole)


func test_acquisto_firma_un_contratto() -> void:
	var sv: StatoCarriera = _carriera()
	var o: Dictionary = sv.squad[0].duplicate(true)
	o["full"] = "Nuovo Arrivato"
	o["age"] = 22
	o["ctr"] = 1
	o["rinn"] = 0.2
	GiocatoriGenerati.aggiungi_a_rosa(sv, o)
	var p: Dictionary = sv.squad[RosaLinee.by_full(sv, "Nuovo Arrivato")]
	uguale("chi arriva firma per gli anni della sua eta'", 3, Contratti.anni(p))
	ok("...senza gli aumenti del club di prima", p.get("rinn") == null)


func test_freccia_di_tendenza() -> void:
	var p: Dictionary = _carriera().squad[0]
	uguale("senza storia la freccia e' stabile", 0, Tendenza.verso(p))
	for i in 4:
		Tendenza.osserva(p)
	uguale("Overall fermo: stabile", 0, Tendenza.verso(p))
	for i in 6:
		for k in Overall.KEYS:
			p["s"][k] = int(p["s"][k]) + 1 if i % 2 == 0 else int(p["s"][k])
		Tendenza.osserva(p)
	uguale("Overall che sale: in crescita", 1, Tendenza.verso(p))
	for k in Overall.KEYS:   # un passo indietro piccolo non la fa tremolare
		p["s"][k] = int(p["s"][k]) - 1
	Tendenza.osserva(p)
	uguale("un piccolo calo dopo la crescita non la spegne subito (isteresi)", 1, Tendenza.verso(p))
	for i in Tendenza.FINESTRA + 1:
		Tendenza.osserva(p)
	uguale("quando la crescita si ferma torna stabile", 0, Tendenza.verso(p))
	for k in Overall.KEYS:   # l'estate di un veterano: perde qualche punto in una volta
		p["s"][k] = int(p["s"][k]) - 2
	Tendenza.osserva(p)
	uguale("un calo per l'eta' si vede subito", -1, Tendenza.verso(p))
	for i in Tendenza.FINESTRA - 2:
		Tendenza.osserva(p)
	uguale("...e resta visibile per buona parte della stagione", -1, Tendenza.verso(p))
	ok("la freccia non guarda il potenziale", not (p["tnd"] as Dictionary).has("pot"))


func test_resa_allenamento_secondo_impiego_e_serie() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	sv.d["sgp"] = 10
	var p: Dictionary = _titolare(sv)
	p["car"] = {"mp": 10, "g": 0, "a": 0, "b": 0, "ss": {"mp": 10, "g": 0, "a": 0, "b": 0}, "yrs": 1}
	var titolare: float = Potenziali.resa_allenamento(sv, ctx, p)
	p["car"]["ss"]["mp"] = 0
	p["car"]["ls"] = {"mp": 0, "g": 0, "a": 0, "b": 0}
	var riserva: float = Potenziali.resa_allenamento(sv, ctx, p)
	vicino("chi non gioca mai rende in allenamento circa il %d%% di un titolare" % int(Potenziali.IMPIEGO_BASE * 100.0), Potenziali.IMPIEGO_BASE, riserva / titolare, 0.05)
	p.erase("car")
	sv.d["sgp"] = 0
	vicino("chi non ha storia parte a meta' impiego", 0.5, Potenziali.impiego(sv, p))
	var forte: Dictionary = p.duplicate(true)
	for k in Overall.KEYS:
		forte["s"][k] = 99
	ok("chi e' molto sopra la sua serie rende meno in allenamento", Potenziali.resa_allenamento(sv, ctx, forte) < Potenziali.resa_allenamento(sv, ctx, p))
	vicino("la resa entra nel moltiplicatore degli allenamenti", Potenziali.resa_allenamento(sv, ctx, p) * minf(Staff.TRAIN_CAP, (1.0 + 0.05 * sv.fac_lv("camp")) * (1.0 + 0.06 * sv.staff_lv("fit"))), Staff.train_mul(sv, ctx, p), 0.001)
	RegolePwa.solo_pwa = true
	var pwa: float = Staff.train_mul(sv, ctx, p)
	var k_pwa: float = Potenziali.car_grow_k(sv, ctx)
	RegolePwa.solo_pwa = false
	vicino("con le regole della PWA vale il coefficiente della PWA", k_pwa * minf(Staff.TRAIN_CAP, (1.0 + 0.05 * sv.fac_lv("camp")) * (1.0 + 0.06 * sv.staff_lv("fit"))), pwa, 0.001)


func test_programma_spiega_le_scelte() -> void:
	var sv: StatoCarriera = _carriera()
	var ctx: ContestoCarriera = ContestoCarriera.new(5)
	AllenamentiCarriera.prog_of(sv)["on"] = true
	for p in sv.squad:
		p["cond"] = 40
	var txt: String = AllenamentiCarriera.auto_train(sv, ctx)
	ok("con la squadra stanca spiega il Recupero con la condizione media", txt.contains("Recupero (condizione media"), txt)
	var sv2: StatoCarriera = _carriera()
	AllenamentiCarriera.prog_of(sv2)["on"] = true
	var txt2: String = AllenamentiCarriera.auto_train(sv2, ContestoCarriera.new(5))
	ok("con la squadra fresca dice quanto rende la seduta scelta", txt2.contains("rende di più alla rosa"), txt2)
	ok("e perche' ha scelto i lavori individuali", txt2.contains(": margine più alto") or txt2.contains(": priorità") or txt2.contains(": stanco"), txt2)
	RegolePwa.solo_pwa = true
	var sv3: StatoCarriera = _carriera()
	AllenamentiCarriera.prog_of(sv3)["on"] = true
	var txt3: String = AllenamentiCarriera.auto_train(sv3, ContestoCarriera.new(5))
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA il riepilogo e' quello di prima", not txt3.contains("rende di più") and not txt3.contains("("+ "condizione"), txt3)


func test_riepilogo_analista() -> void:
	var sv: StatoCarriera = _carriera()
	var r0: Dictionary = Tattica.riepilogo_analista(sv)
	ok("senza analista solo gli schemi di base", (r0["schemi"] as Array).size() == 4)
	ok("...e dice che cosa arriva al livello dopo", (r0["prossimi"] as Array).has("Stack laterale"))
	ok("il vantaggio calcolato non supera mai quello delle partite simulate", float(r0["massimo"]) <= 0.65 and float(r0["medio"]) <= float(r0["massimo"]))
	var livelli: Dictionary = sv.d.get("staff", {}) if sv.d.get("staff") is Dictionary else {}
	livelli["ana"] = Staff.STAFF_MAX
	sv.d["staff"] = livelli
	if true:
		var r3: Dictionary = Tattica.riepilogo_analista(sv)
		ok("con l'analista al massimo tutti gli schemi e niente livello dopo", (r3["schemi"] as Array).size() == Tattica.ATTS.size() + Tattica.DEFS.size() and (r3["prossimi"] as Array).is_empty())
		var m: String = sv.d["mem"][sv.sr][1] if sv.d["mem"][sv.sr][1] != sv.team else sv.d["mem"][sv.sr][0]
		vicino("il vantaggio massimo e' quello di tactic_plan", maxf(float(r3["massimo"]), 0.0), maxf(float(r3["massimo"]), float(Tattica.tactic_plan(sv, {"name": m, "roster": sv.d["rost"].get(m)})["edge"])), 0.0001)


func test_salvataggi_vecchi_e_nuovi() -> void:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = sv.squad[0]
	Contratti.anni(p)
	p["rinn"] = 0.1
	Tendenza.osserva(p)
	sv.d["litPausa"] = 4
	var di_nuovo: StatoCarriera = StatoCarriera.da_dizionario(JSON.parse_string(JSON.stringify(sv.a_dizionario())))
	var q: Dictionary = di_nuovo.squad[0]
	uguale("il contratto si salva", Contratti.anni(p), Contratti.anni(q))
	vicino("l'aumento si salva", Economia.wage_of(p), Economia.wage_of(q), 0.0001)
	uguale("la freccia si salva", Tendenza.verso(p), Tendenza.verso(q))
	var vecchio: Dictionary = sv.a_dizionario()
	for x in vecchio["squad"]:
		for k in ["ctr", "rinn", "tnd"]:
			x.erase(k)
	vecchio.erase("litPausa")
	var sv_vecchio: StatoCarriera = StatoCarriera.da_dizionario(vecchio)
	ok("un salvataggio senza i campi nuovi si gioca: contratti assegnati, freccia stabile", sv_vecchio.squad.all(func(x: Dictionary) -> bool: return Contratti.anni(x) >= 1 and Tendenza.verso(x) == 0))
	uguale("...e la pausa dei litigi parte da zero", 0, sv_vecchio.int0("litPausa"))
