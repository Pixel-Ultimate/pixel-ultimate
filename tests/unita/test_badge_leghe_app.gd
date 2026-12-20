extends Collaudo
## Revisione di dicembre 2026 (scelta dell'app): i campionati Mixed e Women senza badge nella PWA ora ne hanno uno (dominio/riconoscimenti/badge_leghe_app.gd).


func area() -> String:
	return "carriera"


## Tutte le chiavi con cui una Carriera chiede un badge a fine stagione: il valore di `sv.sr` di ogni livello di ogni campionato.
func _chiavi_dei_campionati() -> Array[String]:
	var chiavi: Array[String] = ["A", "B", "C", "U", "UW", "UM"]
	for lk: String in FormatiLeghe.ids() + FormatiLeghe.ids_mixed():
		for t: Dictionary in FormatiLeghe.def(lk)["tiers"]:
			chiavi.append(FormatiLeghe.key(lk, str(t["id"])))
	return chiavi


func test_ogni_campionato_ha_il_suo_badge() -> void:
	var senza: Array[String] = []
	for k: String in _chiavi_dei_campionati():
		if Riconoscimenti.def(k).is_empty():
			senza.append(k)
	ok("ogni livello di ogni campionato ha un badge", senza.is_empty(), ", ".join(senza))


func test_si_assegnano_una_volta_per_difficolta() -> void:
	var registro: Dictionary = {}
	for k: String in ["IM.A", "IM.B", "BEW.N1", "FRW.N1", "DEW.N1", "UKW.N1", "UM"]:
		ok("%s: il primo titolo dà il badge" % k, Riconoscimenti.dai(registro, k, "hard", "Squadra", 3, 1000))
		ok("%s: il secondo con la stessa difficoltà no" % k, not Riconoscimenti.dai(registro, k, "hard", "Squadra", 4, 2000))
	Riconoscimenti.completa_podio_e_difficolta(registro)
	ok("vincere in Difficile sblocca anche Facile e Medio", registro.has("UM:easy") and registro.has("UM:med") and registro.has("IM.B:easy"))
	ok("chiavi dei badge nuovi valide per il registro", Riconoscimenti.chiave_valida("BEW.N1:hard"))


func test_si_disegnano_diversi_dai_cugini() -> void:
	var coppie: Array = [["IM.A", "A"], ["IM.B", "B"], ["BEW.N1", "BE.N1"], ["FRW.N1", "FR.N1"], ["DEW.N1", "DE.D1"], ["UKW.N1", "UK.N1"], ["UM", "UW"]]
	for c: Array in coppie:
		var nuovo: Array = DisegnoBadge.rettangoli(c[0], "easy", false)
		ok("%s: ha un disegno" % c[0], nuovo.size() > 20)
		ok("%s: non è identico a %s" % [c[0], c[1]], nuovo != DisegnoBadge.rettangoli(c[1], "easy", false))


func test_con_le_regole_della_pwa_non_ci_sono() -> void:
	var base: int = Riconoscimenti.competizioni().size()
	RegolePwa.solo_pwa = true
	var pwa: int = Riconoscimenti.competizioni().size()
	var campionati_pwa: int = Riconoscimenti.campionati().size()
	var nuovo_in_pwa: bool = not Riconoscimenti.def("UM").is_empty()
	RegolePwa.solo_pwa = false
	ok("la PWA ha 19 badge di carriera e 8 campionati", pwa == 19 and campionati_pwa == 8, "%d, %d" % [pwa, campionati_pwa])
	ok("i badge nuovi non compaiono con le regole della PWA", not nuovo_in_pwa)
	uguale("nell'app sono 7 in piu', e lo stesso elenco torna dopo la PWA", pwa + 7, base)
	ok("i campionati restano ordinati: il Mixed e le Women accanto ai cugini", Riconoscimenti.campionati().map(func(l: Dictionary) -> String: return str(l["k"])) == ["IT", "IW", "IM", "BE", "BEW", "FR", "FRW", "DE", "DEW", "UK", "UKW", "US", "UW", "UM"])


func test_solo_i_campionati_europei_hanno_l_eucf() -> void:
	for lk: String in ["IT", "IW", "BE", "BEW", "FR", "FRW", "DE", "DEW", "UK", "UKW"]:
		ok("%s gioca l'EUCF" % lk, Riconoscimenti.ha_eucf(lk))
	for lk: String in ["US", "UW", "UM", "IM"]:
		ok("%s non gioca l'EUCF: niente podio nei suoi Riconoscimenti" % lk, not Riconoscimenti.ha_eucf(lk))
	# l'elenco coincide con quello delle leghe che mandano squadre all'EUCF (campo «eu» dei formati): nessun campionato in piu' o in meno
	for lk: String in FormatiLeghe.ids():
		ok("%s: ha_eucf coincide con i posti EUCF del formato" % lk, Riconoscimenti.ha_eucf(lk) == (int(FormatiLeghe.def(lk).get("eu", 0)) > 0))


func test_i_gruppi_della_schermata() -> void:
	var gruppi: Dictionary = {}
	for l: Dictionary in Riconoscimenti.campionati():
		var g: String = Riconoscimenti.gruppo(str(l["k"]))
		gruppi[g] = (gruppi.get(g, []) as Array) + [str(l["k"])]
	uguale("Open", ["IT", "BE", "FR", "DE", "UK", "US"], gruppi["open"])
	uguale("Women", ["IW", "BEW", "FRW", "DEW", "UKW", "UW"], gruppi["women"])
	uguale("Mixed", ["IM", "UM"], gruppi["mixed"])
