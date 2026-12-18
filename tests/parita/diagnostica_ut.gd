extends SuiteMotore
## I quattro passi di 14-test.js che richiedono il dominio Ultimate Team.
## Il motore resta indipendente dal dominio. Qui si collegano entrambi con lo stesso
## seme della suite. Partite e classifiche sono locali, senza accessi alla rete.


func _init(partite: int, seme: int) -> void:
	super(partite, seme)
	_passi[18][1] = _pacchetti
	_passi[19][1] = _potenziamenti
	_passi[20][1] = _classifica
	_passi[27][1] = _equipaggiamento


func _pacchetti() -> Array:
	var medie: Array = []
	var massima := 0
	var garantiti := true
	var crescente := true
	for q in 7:
		var punti := 0
		var pity := 0
		var serie := 0
		for i in 3000:
			var pacco: Dictionary = PacchettiUt.ut_pack_tiers(q, 5, pity, sim.rng)
			pity = pacco["pity"]
			var massimo: int = pacco["tiers"].max()
			garantiti = garantiti and (q < 2 or massimo >= 2) and (q < 6 or massimo >= 3)
			serie = 0 if massimo >= 3 else serie + 1
			massima = maxi(massima, serie)
			for livello in pacco["tiers"]:
				punti += PacchettiUt.ut_tier_ovr(livello, sim.rng)
		var media: float = punti / 15000.0
		crescente = crescente and (q == 0 or media > medie.back() + 0.3)
		medie.append(media)
	var valori: Array = medie.map(func(v: float) -> String: return Js.to_fixed(v, 0))
	return [
		row("Overall medio delle carte per qualità del pacchetto (0-6)", ", ".join(valori), crescente and medie[6] - medie[0] >= 12, "cresce a ogni qualità, di almeno 12 punti in tutto"),
		row("Garanzie: un Raro dalla qualità 2, un Epico nel pacchetto dei campioni", "sempre" if garantiti else "no", garantiti),
		row("Pacchetti di fila senza Epici, al massimo", str(massima), massima < PacchettiUt.UT_PITY, "meno di 6")]


func _potenziamenti() -> Array:
	var errori := 0
	var guadagno := 0
	for i in 400:
		var rng := Rng.new(900 + i)
		var rosa: Array = GenerazioneRose.make_roster(PacchettiUt.ut_tier_ovr(2, rng), "upg|%d" % i)
		var p := {"s": rosa[0 if i % 2 else 6]["s"].duplicate(), "r": "H" if i % 2 else "C"}
		var prima: int = Overall.ovr(p)
		p["ovr"] = prima
		var fatti := 0
		for k in 8:
			var linea: String = PacchettiUt.UT_LINES.keys()[int(rng.prossimo() * 4)]
			if PacchettiUt.ut_up_why(p, linea) == "":
				PacchettiUt.ut_do_up(p, linea)
				fatti += 1
		if fatti > PacchettiUt.UT_UP_MAX or p["up"] > PacchettiUt.UT_UP_MAX or p["ul"].values().max() > PacchettiUt.UT_UP_LINE:
			errori += 1
		guadagno += p["ovr"] - prima
	var base: Dictionary = GenerazioneRose.make_roster(70, "upg|base")[6]
	var a := {"s": base["s"].duplicate(), "r": "C"}
	a["ovr"] = Overall.ovr(a)
	var b: Dictionary = a.duplicate(true)
	for linea in ["a", "d"]:
		PacchettiUt.ut_do_up(a, "t")
		PacchettiUt.ut_do_up(b, linea)
	var diff := 0.0
	for k in Campo.KEYS:
		diff += absf(a["s"][k] - b["s"][k])
	diff /= Campo.KEYS.size()
	var media: float = guadagno / 400.0
	return [
		row("Nessuna carta supera 4 potenziamenti, né 2 per linea", "rispettato" if errori == 0 else str(errori), errori == 0),
		row("Overall guadagnato con 4 potenziamenti, in media", "+" + Js.to_fixed(media, 1), media >= 2 and media <= 9, "tra +2 e +9"),
		row("Due carte della stessa forza con potenziamenti diversi: differenza media per statistica", Js.to_fixed(diff, 1), diff >= 1.5, "almeno 1,5 punti: restano diverse")]


func _classifica() -> Array:
	var limiti := true
	var punti := [0, 500, 1000, 2500, 4900]
	for a in punti:
		for b in punti:
			var v: int = ClassificaUt.uto_delta(a, b, true)
			var s: int = ClassificaUt.uto_delta(a, b, false)
			limiti = limiti and v >= 1 and v <= ClassificaUt.UTO_K and s <= -1 and s >= -ClassificaUt.UTO_K
	var su: int = ClassificaUt.uto_delta(1000, 1400, true)
	var pari: int = ClassificaUt.uto_delta(1000, 1000, true)
	var giu: int = ClassificaUt.uto_delta(1000, 600, true)
	var pool: Array = []
	for i in 300:
		pool.append({"id": "u%d" % i, "p": Js.arrotonda(sim.rng.prossimo() * 3000), "pw": 60})
	var distanza := 0
	var validi := true
	for i in 400:
		var me: Dictionary = pool[i % pool.size()]
		var avv: Variant = ClassificaUt.uto_pick_opp(pool, me.id, me.p, "", sim.rng, "")
		if avv == null or avv.id == me.id:
			validi = false
		else:
			distanza += absi(avv.p - me.p)
	var medie := []
	for p in [500, 1500, 2500]:
		var tot := 0
		for i in 200:
			tot += ClassificaUt.uto_pick_opp(pool, "me", p, "", sim.rng, "").p
		medie.append(tot / 200.0)
	var due := [{"id": "a", "p": 1000, "pw": 60}, {"id": "b", "p": 1010, "pw": 60}]
	var ripetuti := 0
	for i in 40:
		if ClassificaUt.uto_pick_opp(due, "me", 1000, "a", sim.rng, "").id == "a":
			ripetuti += 1
	var solo: Variant = ClassificaUt.uto_pick_opp([{"id": "a", "p": 4000, "pw": 60}], "me", 100, "", sim.rng, "")
	var nessuno: Variant = ClassificaUt.uto_pick_opp([{"id": "me", "p": 100, "pw": 60}], "me", 100, "", sim.rng, "")
	var vecchio: Variant = ClassificaUt.uto_pick_opp([{"id": "old", "n": "Pippo ", "p": 100, "pw": 60}, {"id": "b", "n": "Pluto", "p": 900, "pw": 60}], "me", 100, "", sim.rng, "pippo")
	return [
		row("Punti Elo: contro un avversario più forte si vince di più, contro uno più debole di meno", "+%d / +%d / +%d" % [su, pari, giu], su > pari and pari > giu and pari == -ClassificaUt.uto_delta(1000, 1000, false), "+16 a parità, simmetrico"),
		row("Punti Elo: ogni partita sposta da 1 a 32 punti, a qualsiasi livello", _sn(limiti), limiti),
		row("Avversario scelto: punti vicini ai tuoi (differenza media su 300 giocatori), mai te stesso", "%d punti" % Js.arrotonda(distanza / 400.0), validi and distanza <= 60000, "al massimo 150"),
		row("Più punti hai, più forti sono gli avversari (punti medi a 500, 1500, 2500)", ", ".join(medie.map(func(v: float) -> int: return int(Js.arrotonda(v)))), medie[0] < medie[1] - 500 and medie[1] < medie[2] - 500, "salgono di oltre 500 a ogni passo"),
		row("L’ultimo avversario si evita se c’è un’alternativa; con un solo candidato lo si prende; da soli, nessuno", "%d ripetizioni su 40" % ripetuti, ripetuti == 0 and solo != null and solo.id == "a" and nessuno == null),
		row("Mai contro la tua squadra: anche un tuo profilo vecchio con lo stesso nome resta fuori", vecchio.id if vecchio else "nessuno", vecchio != null and vecchio.id == "b")] + _squadre() + _premi() + _stagioni()


func _squadre() -> Array:
	var pacco: Dictionary = ClassificaUt.uto_pack(GenerazioneRose.make_roster(66, "uto|t1"), range(7), null)
	var rosa: Variant = ClassificaUt.uto_unpack(pacco.m.duplicate(true), "x")
	var stessi: bool = rosa != null and rosa.size() == 14 and pacco.m.size() == 14
	var forza := 0.0
	if stessi:
		for i in 14:
			for k in Campo.KEYS:
				stessi = stessi and rosa[i].s[k] == pacco.m[i].s[k]
			if i < 7:
				forza += Overall.ovr_x(rosa[i])
	var pw: int = Js.arrotonda(forza / 7)
	var estreme := []
	for i in 7:
		var s := {}
		for k in Campo.KEYS:
			s[k] = -50 if k == "lan" and i == 0 else 9999
		estreme.append({"n": "<b>x</b>" + "a".repeat(60), "r": "Z", "a": -5, "x": "hack", "s": s})
	var lette: Variant = ClassificaUt.uto_unpack(estreme, "h")
	var pulite: bool = lette != null and lette.size() == 14
	if pulite:
		for i in 14:
			var o: Dictionary = lette[i]
			for k in Campo.KEYS:
				pulite = pulite and o.s[k] >= 25 and o.s[k] <= 99
			if i < 7:
				pulite = pulite and o.n.length() <= 20 and not o.n.contains("<") and not o.n.contains(">") and o.r == "C" and o.get("trait") == null
	estreme[6] = {"n": "y", "r": "H", "s": {"lan": "abc"}}
	var rifiutate: bool = ClassificaUt.uto_unpack(estreme, "j") == null and ClassificaUt.uto_unpack("boom", "j") == null and ClassificaUt.uto_unpack(null, "j") == null
	return [
		row("Squadra caricata e scaricata: 14 giocatori con le stesse statistiche e la stessa forza", "14 giocatori, forza %d contro %d" % [pw, pacco.pw], stessi and absi(pw - pacco.pw) <= 1),
		row("Dati ostili da internet: statistiche nei limiti 25-99, nomi senza simboli, ruolo e tratto validi", "ripuliti" if pulite else "no", pulite),
		row("Squadre incomplete o che non sono squadre: rifiutate", _sn(rifiutate), rifiutate)]


func _premi() -> Array:
	var premi := []
	for delta in [0, 25, 50, 100, 150, 400, -200, 2000]:
		var premio: Dictionary = ClassificaUt.uto_coins(1000, 1000 + delta, true)
		premi.append(premio.base + premio.bonus)
	var persa: Dictionary = ClassificaUt.uto_coins(1000, 1400, false)
	var giusti: bool = premi[0] == ClassificaUt.UTO_COIN_W and premi[6] == premi[0] and premi[7] == premi[5] and persa.bonus == 0 and persa.base == ClassificaUt.UTO_COIN_L
	for i in range(1, 6):
		giusti = giusti and (premi[i] > premi[i - 1] or (i == 5 and premi[i] == premi[4]))
	var traguardi: Array = [1, 2, 3, 4, 5, 9].map(ClassificaUt.uto_mile_pack)
	var soglia: int = ClassificaUt.UTO_START + ClassificaUt.UTO_MILE
	var validi: bool = ClassificaUt.uto_miles(soglia - 1) == 0 and ClassificaUt.uto_miles(soglia) == 1 and ClassificaUt.uto_miles(0) == 0 and ClassificaUt.uto_mile_pts(1) == soglia
	return [
		row("Gettoni: vittoria con avversario a +0, +25, +50, +100, +150, +400 punti; sconfitta", ", ".join(premi.slice(0, 6)) + "; " + str(persa.base), giusti, "crescono con la differenza fino a un massimo, nessun bonus a chi perde"),
		row("Traguardi di punti: pacchetti (qualità + 10 × carte) dal primo al quinto e oltre", ", ".join(traguardi), validi and traguardi[4] == traguardi[5] and traguardi[4] % 10 == 6 and _crescono(traguardi), "sempre migliori e più grandi, super pacchetto dal quinto")]


func _crescono(pacchi: Array) -> bool:
	for i in range(1, pacchi.size()):
		if pacchi[i] % 10 < pacchi[i-1] % 10 or floori(pacchi[i] / 10.0) % 10 < floori(pacchi[i-1] / 10.0) % 10:
			return false
	return true


func _stagioni() -> Array:
	var oggi: int = 1795694400000
	var nomi := [ClassificaUt.uto_season_next("2026-11"), ClassificaUt.uto_season_next("2026-11.02"), ClassificaUt.uto_season_now(oggi, "2026-11.02"),
		ClassificaUt.uto_season_now(1796212800000, "2026-11.03"), ClassificaUt.uto_season_now(oggi, "2026-12.02"),
		ClassificaUt.uto_season_before("2026-11.02", "2026-11.02", "2026-11"), ClassificaUt.uto_season_before("2026-12", "2026-11.03", "2026-11.02"), ClassificaUt.uto_season_name("2026-11.03")]
	var punti: Array = [900, 1000, 1150, 1199, 1200, 1300, 2050].map(ClassificaUt.uto_season_start)
	var mesi: Array = [1796079540000, 1796079600000, 1817071140000, 1817071200000].map(ClassificaUt.uto_season)
	var date: bool = ClassificaUt.uto_season_prev("2027-01") == "2026-12" and ClassificaUt.uto_season_prev("2026-11") == "2026-10" and ClassificaUt.uto_season_name("2026-11") == "novembre 2026" and not ClassificaUt.uto_season_ok("2026-13") and not ClassificaUt.uto_season_ok(null)
	var classifica: Dictionary = ClassificaUt.uto_season_rank([{"id": "a", "p": 1300, "w": 9, "g": 12}, {"id": "b", "p": 1500, "w": 3, "g": 4},
		{"id": "c", "p": 1300, "w": 10, "g": 14}, {"id": "d", "p": 1100, "w": 6, "g": 10}])
	var id: Callable = func(x: Dictionary) -> String: return x.id
	var ordine: String = " ".join(classifica.ok.map(id)) + " | fuori: " + " ".join(classifica.wait.map(id))
	var badge: Array = [1, 2, 3, 4, 10, 11, 0].map(ClassificaUt.uto_season_badge)
	var divisioni: Array = [800, 1000, 1099, 1100, 1550, 1899, 1900, 3000].map(func(p: int) -> int: return ClassificaUt.uto_div(p).n)
	var st := {}
	var a: Dictionary = ClassificaUt.uto_obj_add(st, oggi, {"g": 1, "w": 1, "m": 6})
	var b: Dictionary = ClassificaUt.uto_obj_add(st, oggi, {"g": 2, "w": 0, "m": 5})
	var c: Dictionary = ClassificaUt.uto_obj_add(st, oggi, {"g": 1, "w": 1, "m": 3})
	var dopo: Dictionary = ClassificaUt.uto_obj_add(st, oggi + 86400000, {"g": 0, "w": 0, "m": 0})
	var premi: bool = a.coins == 30 and a.done == ["Vinci 1 partita"] and b.coins == 40 and b.done == ["Gioca 3 partite", "Segna 10 mete"] and c.coins == 0
	var settimana: bool = ClassificaUt.uto_week(oggi) == "2026-11-23" and ClassificaUt.uto_week(oggi + 3 * 86400000) == "2026-11-23" and ClassificaUt.uto_week(oggi + 4 * 86400000) == "2026-11-30"
	return [
		row("Stagioni a mano (amministratore): la nuova, quella in corso, quella prima, il nome", ", ".join(nomi), nomi[0] == "2026-11.02" and nomi[1] == "2026-11.03" and nomi[2] == nomi[0] and nomi[3] == "2026-12" and nomi[4] == nomi[5] and nomi[6] == nomi[1]),
		row("Stagioni: punti con cui si riparte (900, 1000, 1150, 1199, 1200, 1300, 2050)", ", ".join(punti), punti == [1000, 1000, 1000, 1000, 1000, 1100, 1850], "200 in meno, mai sotto 1000"),
		row("Stagioni: il mese cambia a mezzanotte, ora italiana (anche con l’ora legale)", ", ".join(mesi), date and mesi == ["2026-11", "2026-12", "2027-07", "2027-08"]),
		row("Stagioni: classifica del mese solo con almeno 10 partite; a parità di punti più vittorie", ordine, ordine == "c a d | fuori: b"),
		row("Stagioni: badge di fine mese per il 1°, 2°, 3° e dal 4° al 10°", ", ".join(badge), badge == [1, 2, 3, 10, 10, 0, 0]),
		row("Divisioni: da 10 (fino a 1099 punti) a 1 (da 1900)", ", ".join(divisioni), divisioni == [10, 10, 10, 9, 5, 2, 1, 1] and ClassificaUt.uto_div(1000).next == 1100 and ClassificaUt.uto_div(2000).next == null),
		row("Obiettivi: premio una volta sola, giornalieri azzerati il giorno dopo, settimanali il lunedì", "%d, %d, %d gettoni · giorno dopo %d/%d" % [a.coins, b.coins, c.coins, st.c.dg, st.c.wg], premi and settimana and dopo.coins == 0 and st.c.dg == 0 and st.c.wg == 4)]


func _equipaggiamento() -> Array:
	var rng := Rng.new(77)
	var errori := 0
	var epici := []
	var precedente := 0.0
	var rari := 0.0
	var crescenti := true
	for q in range(1, 7):
		var n_carte: int = 3 if q >= 5 else 2
		var conteggi := [0, 0, 0]
		for i in 600:
			var visti := {}
			var migliore := 0
			for carta in EquipaggiamentoUt.eq_draw(q, n_carte, rng):
				visti[carta.k] = true
				migliore = maxi(migliore, carta.r)
				conteggi[carta.r] += 1
			if visti.size() != n_carte or (q >= 3 and migliore < 1) or (q >= 6 and migliore < 2):
				errori += 1
		var epi: float = conteggi[2] / (600.0 * n_carte)
		var rar: float = epi + conteggi[1] / (600.0 * n_carte)
		crescenti = crescenti and epi >= precedente and rar >= rari
		precedente = epi
		rari = rar
		epici.append(str(int(Js.arrotonda(epi * 100))) + "%")
	var e: Dictionary = EquipaggiamentoUt.eq_init()
	var c1: int = EquipaggiamentoUt.eq_gain(e, [{"k": "boot", "r": 0}, {"k": "coach", "r": 2}])
	var c2: int = EquipaggiamentoUt.eq_gain(e, [{"k": "boot", "r": 2}, {"k": "boot", "r": 2}, {"k": "coach", "r": 0}])
	var tiene: bool = e.on.boot == 2 and e.on.coach == 2 and c1 == 0 and c2 == EquipaggiamentoUt.EQ_DUP[2]
	var p := {"n": "x", "r": "C", "s": {}}
	for k in Campo.KEYS:
		p.s[k] = 95
	var copia: Dictionary = EquipaggiamentoUt.eq_apply(p, e)
	var bonus: bool = copia.s.sca == 99 and copia.s.vis == 99 and copia.s.lan == 95 and p.s.sca == 95 and EquipaggiamentoUt.eq_bonus(e).sca == EquipaggiamentoUt.EQ_PLUS[2]
	var vecchio: Dictionary = EquipaggiamentoUt.eq_init({"own": {"boot": 9, "drink": 1}, "on": {"boot": 1, "drink": 2}, "kit": {"s": "#ff0000", "p": "#101827"}})
	var valido: bool = vecchio.own.boot == 1 and not vecchio.on.has("boot") and not vecchio.on.has("drink") and vecchio.kit.s == EquipaggiamentoUt.EQ_KIT0.s and vecchio.kit.p == "#101827"
	var premi: Array = [1, 2, 3, 4, 5].map(ClassificaUt.uto_mile_eq)
	return [
		row("Pacchetti: rarità sempre migliori con la qualità, accessori diversi e garanzie rispettate", "Epici %s · errori %d" % [" ".join(epici), errori], crescenti and errori == 0),
		row("Doppioni in gettoni, il migliore si indossa da solo", "scarpini %s, coach %s, gettoni %d+%d" % [EquipaggiamentoUt.EQ_RAR[e.on.boot][0], EquipaggiamentoUt.EQ_RAR[e.on.coach][0], c1, c2], tiene),
		row("Il bonus vale per la squadra in partita (massimo 99) e non cambia la carta", "Scatto 95 → %d, Lancio %d, carta %d" % [copia.s.sca, copia.s.lan, p.s.sca], bonus),
		row("Salvataggi rovinati e traguardi: valori validi, accessori sempre migliori", ("ok" if valido else "no") + ", " + " ".join(premi), valido and _crescono(premi) and premi.all(func(v: int) -> bool: return floori(v / 100.0) == EquipaggiamentoUt.EQ_PK))]
