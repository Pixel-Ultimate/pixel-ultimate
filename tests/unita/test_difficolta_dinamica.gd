extends Collaudo
## La difficolta' Dinamica della Carriera (docs/PROPOSTA-DIFFICOLTA-DINAMICA.md): il contatore (tacche, scarto largo, limiti), i nomi dei livelli,
## le leve del motore (identiche alle difficolta' fisse ai livelli interi, interpolate in mezzo, con un tetto oltre Estrema) e che nelle prove di parita' non esista.


func area() -> String:
	return "carriera"


func livello() -> String:
	return "rapido"


func _carriera(d: Dictionary) -> StatoCarriera:
	var sv: StatoCarriera = StatoCarriera.new()
	sv.d = d
	return sv


func test_livelli_interi_identici_alle_fisse() -> void:
	var male: Array[String] = []
	for i in 4:
		var l: float = float(i)
		if Difficolta.scala(Stacco.CINE_DK, l, Difficolta.CINE_DK_TETTO) != float(Stacco.CINE_DK[i]):
			male.append("CINE_DK %d" % i)
		if Difficolta.scala(ComandiGiocatore.PM_SPD_APP, l) != float(ComandiGiocatore.PM_SPD_APP[i]):
			male.append("PM_SPD_APP %d" % i)
		if Difficolta.scala(MoralePartita.PIU, l) != float(MoralePartita.PIU[i]) or Difficolta.scala(MoralePartita.MENO, l) != float(MoralePartita.MENO[i]):
			male.append("morale %d" % i)
		if Difficolta.plus(l) != float(Punto.DIFF_PLUS[i]):
			male.append("DIFF_PLUS %d" % i)
		if i * 1.0 <= Difficolta.SIM_LIVELLO_MAX and (Difficolta.sim_diff(l) != float(PartiteSimulate.SIM_DIFF[i]) or Difficolta.plus_sim(l) != float(Punto.DIFF_PLUS[i])):
			male.append("simulate %d" % i)   # le simulate seguono le fisse fino a SIM_LIVELLO_MAX; oltre restano ferme (vedi sotto)
		var riga: Dictionary = Difficolta.riga_ai(l)
		for k in Punto.DIFF_AI[i]:
			if riga[k] != float(Punto.DIFF_AI[i][k]):
				male.append("DIFF_AI %d %s" % [i, k])
	ok("a Facile, Medio, Difficile ed Estrema ogni leva e' esattamente quella della difficolta' fissa", male.is_empty(), ", ".join(male))


func test_interpolazione_e_tetto() -> void:
	var plus: Array = []
	for p in Forza.DYN_MAX + 1:
		plus.append(Difficolta.plus(float(p) / float(Forza.DYN_TACCHE)))
	var crescente: bool = true
	for i in plus.size() - 1:
		crescente = crescente and plus[i + 1] > plus[i]
	ok("il bonus delle avversarie cresce a ogni tacca, da Facile a Estrema +5", crescente, str(plus))
	ok("a Estrema +5 il bonus e' +12, il doppio di Estrema", is_equal_approx(plus[-1], 12.0), str(plus[-1]))
	var meta: Dictionary = Difficolta.riga_ai(1.5)
	var fra: bool = true
	for k in meta:
		fra = fra and meta[k] >= minf(Punto.DIFF_AI[1][k], Punto.DIFF_AI[2][k]) and meta[k] <= maxf(Punto.DIFF_AI[1][k], Punto.DIFF_AI[2][k])
	ok("fra Medio e Difficile l'IA sta fra le due righe", fra, str(meta))
	var tetto: Dictionary = Difficolta.riga_ai(Difficolta.TETTO)
	var giusto: bool = true
	for k in tetto:
		giusto = giusto and is_equal_approx(tetto[k], float(Difficolta.DIFF_AI_OLTRE.get(k, Punto.DIFF_AI[3][k])))
	ok("a Estrema +5 l'IA arriva al tetto; think, pat, adapt e sw restano quelli di Estrema", giusto, str(tetto))
	ok("la barra di stacco si stringe fino a 0,5", is_equal_approx(Difficolta.scala(Stacco.CINE_DK, Difficolta.TETTO, Difficolta.CINE_DK_TETTO), 0.5)
		and Difficolta.scala(Stacco.CINE_DK, 5.0, Difficolta.CINE_DK_TETTO) < float(Stacco.CINE_DK[3]))
	ok("pull e morale oltre Estrema restano quelli di Estrema", Difficolta.scala(ComandiGiocatore.PM_SPD_APP, 6.0) == float(ComandiGiocatore.PM_SPD_APP[3])
		and Difficolta.scala(MoralePartita.PIU, 8.0) == float(MoralePartita.PIU[3]))
	ok("le partite simulate oltre il tetto restano ferme: correzione -3,0 e bonus +4,5", is_equal_approx(Difficolta.sim_diff(Difficolta.TETTO), -3.0) and is_equal_approx(Difficolta.sim_diff(3.0), -3.0)
		and is_equal_approx(Difficolta.plus_sim(Difficolta.TETTO), 4.5) and is_equal_approx(Difficolta.plus_sim(3.0), 4.5), "%s %s" % [Difficolta.sim_diff(Difficolta.TETTO), Difficolta.plus_sim(Difficolta.TETTO)])
	ok("fino a Estrema le simulate seguono la Dinamica: a Medio e mezzo il bonus e' fra +2 e +4", Difficolta.plus_sim(1.5) > 2.0 and Difficolta.plus_sim(1.5) < 4.0 and Difficolta.sim_diff(1.5) < -1.5 and Difficolta.sim_diff(1.5) > -2.7)
	var g: StatoPartita = StatoPartita.new()
	Difficolta.applica(g, 7.0)
	ok("il rischio dei possessi rapidi si ferma a Estrema +1", Difficolta.rischio(g) == Difficolta.RISCHIO_MAX)


func test_passi_del_contatore() -> void:
	uguale("vittoria a 7 con 3 punti di scarto: una tacca", 1, Forza.dyn_passo(7, 7, 4))
	uguale("vittoria a 7 con 4 punti di scarto (meta', per eccesso): due tacche", 2, Forza.dyn_passo(7, 7, 3))
	uguale("sconfitta a 7 di 3 punti: una tacca in meno", -1, Forza.dyn_passo(7, 4, 7))
	uguale("sconfitta larga a 7: due tacche in meno", -2, Forza.dyn_passo(7, 2, 7))
	uguale("a 5 punti basta uno scarto di 3", 2, Forza.dyn_passo(5, 5, 2))
	uguale("a 9 punti uno scarto di 4 non basta", 1, Forza.dyn_passo(9, 9, 5))
	uguale("a 9 punti serve uno scarto di 5", 2, Forza.dyn_passo(9, 9, 4))
	uguale("a 11 punti serve uno scarto di 6", 2, Forza.dyn_passo(11, 11, 5))
	uguale("a 15 punti uno scarto di 7 non basta", 1, Forza.dyn_passo(15, 15, 8))
	uguale("il pareggio non muove niente", 0, Forza.dyn_passo(7, 6, 6))


func test_contatore_e_nomi() -> void:
	uguale("una carriera nuova in Dinamica parte da Medio", Forza.DYN_INIZIO, Forza.dyn_punti(_carriera({"diff": "dyn"})))
	uguale("senza contatore si parte dal livello della difficolta' fissa", 6, Forza.dyn_punti(_carriera({"diff": "hard"})))
	var nomi: Array = [0, 3, 6, 9, 12, 24].map(func(p: int) -> String: return Forza.dyn_nome(p))
	uguale("i nomi dei livelli", ["Facile", "Medio", "Difficile", "Estrema", "Estrema +1", "Estrema +5"], nomi)
	var sv: StatoCarriera = _carriera({"diff": "dyn", "dynP": 5})
	uguale("da Medio (2 tacche su 3) una vittoria porta a Difficile e lo dice", "Difficoltà dinamica: sali a Difficile.", Forza.dyn_aggiorna(sv, 7, 7, 5))
	uguale("il contatore e' nel salvataggio", 6, sv.d["dynP"])
	uguale("una vittoria che non cambia livello non dice niente", "", Forza.dyn_aggiorna(sv, 7, 7, 6))
	uguale("una sconfitta larga riporta a Medio", "Difficoltà dinamica: scendi a Medio.", Forza.dyn_aggiorna(sv, 7, 1, 7))
	sv.d["dynP"] = 1
	Forza.dyn_aggiorna(sv, 7, 0, 7)
	uguale("sotto Facile non si scende", 0, sv.d["dynP"])
	sv.d["dynP"] = Forza.DYN_MAX - 1
	uguale("si sale fino a Estrema +5", "Difficoltà dinamica: sali a Estrema +5.", Forza.dyn_aggiorna(sv, 7, 7, 0))
	Forza.dyn_aggiorna(sv, 7, 7, 0)
	uguale("e non oltre", Forza.DYN_MAX, sv.d["dynP"])
	uguale("in cima lo stato lo dice", "Livello attuale: Estrema +5, il più alto.", Forza.dyn_stato(sv))
	sv.d["dynP"] = 7
	uguale("altrimenti le tacche verso il livello dopo", "Livello attuale: Difficile. Tacche verso Estrema: 1 su 3.", Forza.dyn_stato(sv))


func test_car_diff() -> void:
	var fissa: Dictionary = Forza.car_diff(_carriera({"diff": "xtr"}))
	var dyn: Dictionary = Forza.car_diff(_carriera({"diff": "dyn", "dynP": 9}))
	ok("Dinamica a Estrema: stessi allenamenti, IA e bonus della Estrema fissa", dyn["ai"] == fissa["ai"] and dyn["n"] == fissa["n"] and float(dyn["plus"]) == float(fissa["plus"]) and dyn["dyn"], str(dyn))
	uguale("e si chiama col livello", "Dinamica · Estrema", dyn["name"])
	var oltre: Dictionary = Forza.car_diff(_carriera({"diff": "dyn", "dynP": 15}))
	ok("oltre Estrema allenamenti e affiatamento restano quelli di Estrema, le avversarie crescono", oltre["ai"] == 3 and oltre["n"] == fissa["n"] and is_equal_approx(float(oltre["plus"]), 8.4) and is_equal_approx(float(oltre["liv"]), 5.0), str(oltre))
	var meta: Dictionary = Forza.car_diff(_carriera({"diff": "dyn", "dynP": 4}))
	ok("fra Medio e Difficile il gradino intero e' Medio, il bonus sta in mezzo", meta["ai"] == 1 and float(meta["plus"]) > 2.0 and float(meta["plus"]) < 4.0, str(meta))
	RegolePwa.solo_pwa = true
	var pwa: Dictionary = Forza.car_diff(_carriera({"diff": "dyn", "dynP": 15}))
	RegolePwa.solo_pwa = false
	ok("nelle prove di parita' la Dinamica non esiste: vale Facile", pwa["ai"] == 0 and not pwa.has("dyn") and float(pwa["plus"]) == 0.0, str(pwa))


## Una squadra molto piu' forte non deve ritrovarsi con poche possibilita' in una partita simulata, nemmeno a Estrema +5: chi e' al vertice da anni difficilmente ha +10
## sulle altre. Svantaggio totale 7,5: con +8 di forza si vince oltre una partita a 7 punti su due, con +10 quattro su cinque, con +15 quasi sempre.
func test_simulate_non_diventano_impossibili() -> void:
	var cd: Dictionary = Forza.car_diff(_carriera({"diff": "dyn", "dynP": Forza.DYN_MAX}))
	var totale: float = Forza.plus_simulata(cd) - Difficolta.sim_diff(float(cd["liv"]))
	ok("a Estrema +5 lo svantaggio totale nelle simulate e' 7,5, non quello di Estrema (9,9)", is_equal_approx(totale, 7.5), str(totale))
	var chance: Callable = func(forza_in_piu: float) -> float: return PartiteSimulate.match_win_p(PartiteSimulate.sim_point_p(forza_in_piu - totale), 7)
	ok("con +8 di forza la partita a 7 punti si vince piu' di una volta su due", chance.call(8.0) > 0.5, str(chance.call(8.0)))
	ok("con +10 quattro volte su cinque, con +15 quasi sempre", chance.call(10.0) > 0.78 and chance.call(15.0) > 0.97, "%s %s" % [chance.call(10.0), chance.call(15.0)])
	ok("anche con soli +5 resta una possibilita' vera (oltre il 15%)", chance.call(5.0) > 0.15, str(chance.call(5.0)))
	ok("nelle partite giocate le avversarie restano a +12", is_equal_approx(float(cd["plus"]), 12.0))
