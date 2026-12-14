extends Collaudo
## Il Mixed (solo app): i dati generati da tools/dati/mixed.py, le rose con il genere di ogni giocatore e il mondo a parte.
## Le estrazioni di Open e Women non devono vedere i club Mixed.


func area() -> String:
	return "campionati"


func livello() -> String:
	return "pr"


func test_dati() -> void:
	var m: Dictionary = Dati.mixed()
	ok("c'è la lega Italia Mixed con Serie A e Serie B", m["def"].has("IM") and (m["def"]["IM"]["tiers"] as Array).map(func(t: Dictionary) -> String: return t["id"]) == ["A", "B"])
	var serie: Dictionary = {}
	for r in m["cl"]["IM"]:
		serie[r[1]] = int(serie.get(r[1], 0)) + 1
	uguale("12 squadre in Serie A e 18 in Serie B", {"A": 12, "B": 18}, serie)
	var male: Array[String] = []
	for club in m["pl"]["IM"]:
		for r in m["pl"]["IM"][club]:
			if not (str(r[3]) in ["H", "C", "D"]) or int(r[4]) < 30 or int(r[4]) > 99 or not (int(r[5]) in [0, 1]):
				male.append("%s %s (%s)" % [r[1], r[0], club])
	ok("ogni giocatore ha ruolo, Overall e genere", male.is_empty(), ", ".join(male.slice(0, 4)))
	var nomi: Dictionary = {}
	for lk in FormatiLeghe.ids():
		for r in FormatiLeghe.cl(lk):
			nomi[r[0]] = true
	for n in Dati.italia()["team"]:
		nomi[n] = true
	var doppi: Array = (m["cl"]["IM"] as Array).filter(func(r: Array) -> bool: return nomi.has(r[0])).map(func(r: Array) -> String: return r[0])
	ok("nessun club Mixed ha il nome di un club Open o Women", doppi.is_empty(), str(doppi))


func test_mondo_a_parte() -> void:
	ok("i club Mixed non sono negli elenchi di Open e Women", not FormatiLeghe.names().has("BFD Mix White") and not FormatiLeghe.ids().has("IM"))
	ok("ma il gioco sa dove giocano", Mondo.club_lega("BFD Mix White") == "IM" and Mondo.club_mixed("BFD Mix White") and not Mondo.club_mixed("BFD La Fotta Offence") and not Mondo.club_donne("BFD Mix White"))
	var sv: StatoCarriera = StatoCarriera.new()
	sv.d["lk"] = "IM"
	var club: Array = Mondo.all_clubs(sv)
	ok("una carriera Mixed vede solo club Mixed", club.size() == (Dati.mixed()["cl"]["IM"] as Array).size() + ClubUsa.m_names().size() and club.all(func(n: String) -> bool: return Mondo.club_mixed(n)), str(club.size()))
	sv.d["lk"] = ""
	ok("una carriera Open non vede club Mixed", not Mondo.all_clubs(sv).any(func(n: String) -> bool: return Mondo.club_mixed(n)))


func test_rose() -> void:
	var corte: Array[String] = []
	for club in (Dati.mixed()["cl"]["IM"] as Array).map(func(r: Array) -> String: return r[0]) + ClubUsa.m_names():
		var rosa: Array = Mondo.q_roster(club, 7, 1)
		var donne: int = rosa.filter(func(g: Dictionary) -> bool: return bool(g["f"])).size()
		if rosa.size() < RoseMixed.ROSA_MIN or donne < RoseMixed.GENERE_MIN or rosa.size() - donne < RoseMixed.GENERE_MIN:
			corte.append("%s: %d (%d donne)" % [club, rosa.size(), donne])
	ok("ogni rosa Mixed ha almeno %d giocatori e %d per genere" % [RoseMixed.ROSA_MIN, RoseMixed.GENERE_MIN], corte.is_empty(), "; ".join(corte.slice(0, 4)))
	var rosa: Array = Mondo.q_roster("MIXBAOBAB", 7, 1)
	var inventate: int = rosa.filter(func(g: Dictionary) -> bool: return bool(g["f"]) and bool(g.get("gen", false))).size()
	uguale("MIXBAOBAB (5 donne nelle liste) completa con 2 giocatrici inventate", 2, inventate)
	var vera: Dictionary = Mondo.q_roster("BFD Mix White", 7, 1).filter(func(g: Dictionary) -> bool: return g["label"] == "Susanna Casarini")[0]
	ok("una giocatrice vera tiene genere e ruolo delle liste", bool(vera["f"]) and vera.get("pos") == "D")
	uguale("stesso seme, stessa rosa", var_to_str(Mondo.q_roster("UFO B", 7, 1)), var_to_str(Mondo.q_roster("UFO B", 7, 1)))
	vicino("la forza di BFD Mix White resta vicina a quella delle liste", 84.7, Potenza.roster_power(Mondo.q_roster("BFD Mix White", 7, 1)), 6.0)


## USA Mixed gioca nel formato USA di Open e Women: 8 Conference da 6 (le regioni vere), rose dal foglio completate con i roster ufficiali.
func test_usa() -> void:
	var gr: Dictionary = ClubUsa.groups("UM")
	ok("48 club USA Mixed in 8 Conference da 6", ClubUsa.m_names().size() == 48 and gr.size() == 8 and gr.values().all(func(v: Array) -> bool: return v.size() == 6), str(gr.values().map(func(v: Array) -> int: return v.size())))
	ok("ognuno nella sua regione vera", StagioneUsa.conf_of("Hybrid") == "GL" and StagioneUsa.conf_of("XIST") == "NE" and StagioneUsa.conf_of("Odyssée") == "NE" and StagioneUsa.conf_of("Austin Disco Club") == "SC")
	ok("e' una lega USA e Mixed", Mondo.club_lega("Hybrid") == "UM" and Mondo.us_league("UM") and Mondo.club_mixed("Hybrid") and not Mondo.club_donne("Hybrid") and not FormatiLeghe.esiste("UM"))
	uguale("il nome della lega", "USA Mixed Club", StagioneUsa.league_name("UM"))
	ok("i club USA Mixed non sono fra Open e Women", not ClubUsa.names().has("Hybrid") and not ClubUsa.w_names().has("Hybrid"))
	# Good Company: il foglio dava un solo nome e 20 posti; ora i posti hanno i nomi del roster ufficiale, con l'Overall dei posti
	var rosa: Array = Mondo.q_roster("Good Company", 7, 1)
	var veri: Array = rosa.filter(func(g: Dictionary) -> bool: return not bool(g.get("gen", false)))
	var donne: int = rosa.filter(func(g: Dictionary) -> bool: return bool(g["f"])).size()
	ok("Good Company ha la rosa vera", veri.size() >= 21 and rosa.size() <= RosaLinee.SQ_MAX, "%d veri su %d" % [veri.size(), rosa.size()])
	ok("con uomini e donne quasi alla pari", absi(donne * 2 - rosa.size()) <= 4, "%d donne su %d" % [donne, rosa.size()])
	vicino("e la forza delle liste", float(ClubUsa.team()["Good Company"]["power"]), Potenza.roster_power(rosa), 4.0)
	ok("Robin Meyers e' in rosa come uomo (fonte trovata)", Mondo.q_roster("Mischief", 7, 1).any(func(g: Dictionary) -> bool: return g["label"] == "Robin Meyers" and not bool(g["f"])))
	ok("Shannon Granger gioca da uomo (pronome dichiarato)", Mondo.q_roster("Good Company", 7, 1).any(func(g: Dictionary) -> bool: return g["label"] == "Shannon Granger" and not bool(g["f"])))
	# un club che il foglio non aveva: forza stimata dal rating USA Ultimate, rosa tutta vera
	var nuova: Array = Mondo.q_roster("Dispatch", 7, 1)
	ok("Dispatch (club nuovo) ha una rosa vera", nuova.size() >= RoseMixed.ROSA_MIN and nuova.all(func(g: Dictionary) -> bool: return not bool(g.get("gen", false))))
	vicino("con la forza stimata", float(ClubUsa.team()["Dispatch"]["power"]), Potenza.roster_power(nuova), 4.0)
	var inventati: Array = []
	for i in 40:
		inventati.append(GiocatoriGenerati.gen_player(70.0, 20, "prova|%d" % i, -1.0, "UM"))
	var w_fn: Array = Dati.usa()["w_fn"]
	ok("i giovani inventati di USA Mixed hanno nomi americani", inventati.filter(func(g: Dictionary) -> bool: return bool(g.get("f"))).all(func(g: Dictionary) -> bool: return w_fn.has(str(g["n"]))))


func test_mancanti() -> void:
	uguale("rosa già a posto", [] as Array[bool], RoseMixed.mancanti(9, 9))
	uguale("mancano 2 donne", [true, true] as Array[bool], RoseMixed.mancanti(10, 5))
	uguale("14 giocatori: si arriva a 16 alternando", 2, RoseMixed.mancanti(8, 6).size())
