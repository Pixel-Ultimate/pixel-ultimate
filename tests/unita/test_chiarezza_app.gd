extends Collaudo
## Revisione di dicembre 2026 (scelte dell'app, docs/DIFFERENZE-NOTE.md): testi e nomi piu' chiari: la giornata leggibile, gli omonimi in Rosa, il numero d'ordine nei cognomi USA,
## l'obiettivo di crescita che tiene conto del livello.


func area() -> String:
	return "carriera"


func _carriera() -> StatoCarriera:
	var ctx: ContestoCarriera = ContestoCarriera.new(4)
	return AvvioCarriera.avvia("BFD La Fotta Offence", ctx, {"coach": null})


func test_la_giornata_si_legge_come_partita() -> void:
	uguale("nell'app «Partita 7 di 15»", "Partita 7 di 15", Cruscotto._giornata_di(7, 15))
	uguale("e la prossima «Partita 8»", "Partita 8", Cruscotto._giornata_poi(8))
	var sv: StatoCarriera = _carriera()
	var linea: Array = Cruscotto.linea(sv, ContestoCarriera.new(4))
	var testi: Array = linea.map(func(n: Array) -> String: return str(n[1]))
	ok("la linea della Home usa «Partita N di M»", testi.any(func(t: String) -> bool: return t.begins_with("Partita ") and t.contains(" di ")), str(testi))
	RegolePwa.solo_pwa = true
	uguale("con le regole della PWA resta «G7 di 15»", "G7 di 15", Cruscotto._giornata_di(7, 15))
	RegolePwa.solo_pwa = false


func _giocatore(cognome: String, nome: String) -> Dictionary:
	var sv: StatoCarriera = _carriera()
	var p: Dictionary = (sv.squad[0] as Dictionary).duplicate(true)
	p["sur"] = cognome
	p["label"] = "%s %s" % [nome, cognome]
	p.erase("nick")
	p["full"] = "%s|%s" % [nome, cognome]
	return p


func test_due_omonimi_con_la_stessa_iniziale_si_distinguono() -> void:
	var sv: StatoCarriera = _carriera()
	var a: Dictionary = _giocatore("Laffi", "Alberto")
	var b: Dictionary = _giocatore("Laffi", "Arturo")
	var c: Dictionary = _giocatore("Laffi", "Marco")
	sv.squad = [a, b, c]
	RosaLinee.apply_surnames(sv)
	ok("i due «A.» non sono piu' uguali", a["name"] != b["name"], "%s / %s" % [a["name"], b["name"]])
	uguale("Alberto diventa «Laffi Al.»", "Laffi Al.", a["name"])
	uguale("Arturo diventa «Laffi Ar.»", "Laffi Ar.", b["name"])
	uguale("chi ha un'iniziale sola resta «Laffi M.»", "Laffi M.", c["name"])
	var d: Dictionary = _giocatore("Rossi", "Luca")
	var e: Dictionary = _giocatore("Rossi", "Marco")
	sv.squad = [d, e]
	RosaLinee.apply_surnames(sv)
	uguale("gli omonimi con iniziali diverse restano come prima", "Rossi L.", d["name"])
	RegolePwa.solo_pwa = true
	sv.squad = [a, b]
	RosaLinee.apply_surnames(sv)
	uguale("con le regole della PWA gli omonimi restano «Laffi A.»", "Laffi A.", a["name"])
	RegolePwa.solo_pwa = false


func test_il_numero_d_ordine_fa_parte_del_cognome_usa() -> void:
	var r: Array = RoseUsa.ff_split("Alan Walker II")
	uguale("«Alan Walker II» ha cognome «Walker II»", "Walker II", r[0])
	uguale("e nome «Alan»", "Alan", r[1])
	uguale("un cognome normale non cambia", ["Rossi", "Mario"], RoseUsa.ff_split("Mario Rossi"))
	uguale("le particelle valgono ancora", ["van Dijk", "Mark"], RoseUsa.ff_split("Mark van Dijk"))


func test_l_obiettivo_di_crescita_scala_col_livello() -> void:
	var sv: StatoCarriera = _carriera()
	var candidati: Array = []
	for club in (sv.d.get("rost", {}) as Dictionary):
		for o in (sv.d["rost"][club] as Array):
			if o is Dictionary and o.has("s") and int(o.get("age", 99)) <= 24 and Overall.ovr_x(o) < ProgressioneClub.cap_ovr(o) - 3.0:
				candidati.append(o)
	ok("ci sono giovani con margine per provare l'obiettivo", candidati.size() >= 5, str(candidati.size()))
	var visti: Dictionary = {}
	for o in candidati:
		var ora: float = Overall.ovr_x(o)
		var g: Dictionary = ProgressioneClub.goal_for(sv, o)
		if g["id"] != "grow":
			continue
		var atteso: int = 3 if ora < 75.0 else (2 if ora < 85.0 else 1)
		visti[atteso] = true
		if int(g["tgt"]) != int(Js.arrotonda(ora)) + atteso:
			ok("obiettivo di crescita a Overall %.1f" % ora, false, "%d invece di %d" % [int(g["tgt"]), int(Js.arrotonda(ora)) + atteso])
	ok("vengono provati almeno due livelli diversi (sotto 75 e oltre)", visti.size() >= 2, str(visti.keys()))
	RegolePwa.solo_pwa = true
	var sempre_tre: bool = true
	for o in candidati:
		var g2: Dictionary = ProgressioneClub.goal_for(sv, o)
		if g2["id"] == "grow" and int(g2["tgt"]) != int(Js.arrotonda(Overall.ovr_x(o))) + 3:
			sempre_tre = false
	RegolePwa.solo_pwa = false
	ok("con le regole della PWA e' sempre +3", sempre_tre)
