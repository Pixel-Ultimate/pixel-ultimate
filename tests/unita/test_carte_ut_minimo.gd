extends Collaudo
## Le carte dei pacchetti di Ultimate Team non scendono sotto l'Overall 42 (i giocatori veri piu' bassi del catalogo vengono alzati), in ogni tipo di pacchetto.


func area() -> String:
	return "campionati"


func test_nessuna_carta_sotto_il_minimo() -> void:
	var rng: Rng = Rng.new(11)
	var minimo: int = 999
	var quante: int = 0
	for v in [0, 1, 2, 3, 4, 5, 6]:
		var ut: Dictionary = UltimateTeam.nuovo()
		ut["packs"] = [v]
		for c in UltimateTeam.open_pack(ut, rng):
			minimo = mini(minimo, int(c["ovr"]))
			quante += 1
	ok("%d carte aperte da tutti i tipi di pacchetto" % quante, quante >= 70)
	ok("la piu' bassa vale almeno %d (trovata %d)" % [CarteUt.OVR_MINIMO, minimo], minimo >= CarteUt.OVR_MINIMO)
	var catalogo_basso: int = CarteUt.catalogo().filter(func(x: Dictionary) -> bool: return int(x["ov"]) < CarteUt.OVR_MINIMO).size()
	uguale("nel catalogo dei giocatori veri nessuno e' sotto il minimo", 0, catalogo_basso)


func test_crisafulli_fotta_defense() -> void:
	var club := "BFD La Fotta Defense"
	for rosa in [Italia.rosa_anteprima(club), Italia.rosa_avversaria(club, "carriera"), Mondo.q_roster(club, 9, 1), Mondo.q_roster(club, 7, 1)]:
		var liam: Array = rosa.filter(func(p: Dictionary) -> bool: return p.get("label") == "Liam Crisafulli")
		uguale("Liam compare una volta nella rosa", 1, liam.size())
		if not liam.is_empty():
			uguale("Overall di base", 88, Overall.ovr(liam[0]))
	var carte := CarteUt.catalogo().filter(func(x: Dictionary) -> bool: return x["c"]["full"] == "Crisafulli Liam")
	uguale("una sola carta di Liam", 1, carte.size())
	if not carte.is_empty():
		var carta: Dictionary = carte[0]["c"]
		uguale("club della carta", club, carta["cl"])
		uguale("Overall nel catalogo", 98, carte[0]["ov"])
		uguale("Overall dalle statistiche della carta", 98, Overall.ovr(carta))
