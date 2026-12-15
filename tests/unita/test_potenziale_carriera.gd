extends Collaudo


func area() -> String:
	return "carriera"


func livello() -> String:
	return "pr"


func _giocatore(nome: String = "Giorgio Prova") -> Dictionary:
	var p: Dictionary = GiocatoriGenerati.gen_player(57.0, 20, nome)
	p["full"] = nome
	return p


func test_fasce_e_ovr_iniziali() -> void:
	var trovato: bool = false
	var invariati: bool = true
	var validi: bool = true
	for i: int in 1200:
		var p: Dictionary = _giocatore(str(i))
		var iniziali: Dictionary = p["s"].duplicate()
		ProfiliPotenziale.assegna(p, ProfiliPotenziale.NODI.x, str(i))
		invariati = invariati and p["s"] == iniziali
		var limiti: Dictionary = p["cap_sviluppo"]
		var valore: float = Overall.valuta(limiti, Overall.role_r(p))
		trovato = trovato or valore >= 82.5
		for k: String in Overall.KEYS:
			validi = validi and limiti[k] >= iniziali[k] and limiti[k] <= 99
	ok("La fascia bassa include prospetti eccezionali", trovato)
	ok("Il profilo di potenziale conserva tutti gli attributi iniziali", invariati and validi)
	var pesi: Vector4 = ProfiliPotenziale.pesi(ProfiliPotenziale.NODI.x)
	uguale("Potenziale da rotazione della prima fascia", pesi.z, 4.5)
	uguale("Potenziale eccezionale della prima fascia", pesi.w, 0.75)


func _prove(p: Dictionary, vivaio: int, seconda_meta: bool) -> void:
	var avversario: float = Overall.rate(p["s"], Overall.pos_of(p))
	ProvePotenziale.partita(p, 1, 0, 50.0, avversario, Vector3(15, 0, 0), vivaio)
	if seconda_meta:
		ProvePotenziale.partita(p, 1, 1, 50.0, avversario, Vector3(15, 0, 0), vivaio)
	ProvePotenziale.allenamento(p, 1, [{"k": "lan"}])


func test_bonus_condizionato_e_persistente() -> void:
	var nome: String = ""
	for i: int in 500:
		var candidato: String = "prospetto-%d" % i
		var tiro: float = Rng.da_testo("apertura|%s|1" % candidato).prossimo()
		if tiro >= ProvePotenziale.PROBABILITA_BASE and tiro < ProvePotenziale.PROBABILITA_BASE + ProvePotenziale.BONUS_VIVAIO:
			nome = candidato
			break
	var base: Dictionary = _giocatore(nome)
	ProfiliPotenziale.prepara_riserva(base)
	base["riserva_sviluppo"]["lan"] = mini(99, int(base["cap_sviluppo"]["lan"]) + 4)
	var vivaio: Dictionary = base.duplicate(true)
	var minimo: Dictionary = base.duplicate(true)
	var incompleto: Dictionary = base.duplicate(true)
	_prove(minimo, 0, true)
	_prove(vivaio, Economia.FAC_MAX, true)
	_prove(incompleto, Economia.FAC_MAX, false)
	ok("Una mezza stagione non basta anche col vivaio al massimo", not ProvePotenziale.valuta(incompleto, 1))
	ok("Lo stesso esito può sbloccare il margine grazie al vivaio", not ProvePotenziale.valuta(minimo, 1) and ProvePotenziale.valuta(vivaio, 1))
	ok("L'apertura non ritocca gli altri attributi né l'Overall corrente", vivaio["s"] == base["s"] and vivaio["cap_sviluppo"]["vel"] == base["cap_sviluppo"]["vel"])
	ok("La stessa stagione non può essere valutata due volte", not ProvePotenziale.valuta(vivaio, 1))
	var sv: StatoCarriera = StatoCarriera.new()
	sv.squad = [vivaio]
	var ricaricato: StatoCarriera = StatoCarriera.da_dizionario(JSON.parse_string(JSON.stringify(sv.a_dizionario())))
	var trasferito: Dictionary = AvvioCarriera.da_voce_roster(PartitaCarriera.voce_di_rosa(ricaricato.squad[0]))
	ok("Salvataggio e trasferimento conservano tetti e valutazione già conclusa", trasferito["cap_sviluppo"] == vivaio["cap_sviluppo"] and not ProvePotenziale.valuta(trasferito, 1))


func test_valutazione_butta_i_conteggi_ma_non_il_risultato() -> void:
	var a: Dictionary = _giocatore("compattazione")
	ProfiliPotenziale.prepara_riserva(a)
	a["riserva_sviluppo"]["lan"] = mini(99, int(a["cap_sviluppo"]["lan"]) + 4)
	_prove(a, 3, true)
	ok("In corso di stagione i conteggi ci sono", (a["prove_sviluppo"] as Dictionary).has("blocchi") and (a["prove_sviluppo"] as Dictionary).has("allenate"))
	var b: Dictionary = a.duplicate(true)
	var con: bool = ProvePotenziale._valuta(b, 1)   # la valutazione senza buttare i conteggi
	var senza: bool = ProvePotenziale.valuta(a, 1)
	ok("Buttare i conteggi non cambia l'esito della valutazione", con == senza and a["cap_sviluppo"] == b["cap_sviluppo"] and a["aperture_sviluppo"] == b["aperture_sviluppo"])
	var prove: Dictionary = a["prove_sviluppo"]
	ok("Dopo la valutazione restano solo stagione e segno «chiuse»", prove == {"stagione": 1, "chiuse": true})
	var prima: Dictionary = a.duplicate(true)
	ProvePotenziale.partita(a, 1, 0, 50.0, 70.0, Vector3(15, 0, 0), 3)
	ProvePotenziale.allenamento(a, 1, [{"k": "lan"}])
	ok("Una stagione chiusa non accumula altro e non si rivaluta", a == prima and not ProvePotenziale.valuta(a, 1))
	ProvePotenziale.partita(a, 2, 0, 50.0, 70.0, Vector3(15, 0, 0), 3)
	ok("La stagione dopo ricomincia da una scheda nuova", (a["prove_sviluppo"] as Dictionary).has("blocchi") and int(a["prove_sviluppo"]["stagione"]) == 2)
	var vecchio: Dictionary = _giocatore("vecchia-scheda")
	_prove(vecchio, 0, false)
	ProvePotenziale.valuta(vecchio, 2)
	ok("Anche la scheda di una stagione passata mai valutata viene buttata", (vecchio["prove_sviluppo"] as Dictionary) == {"stagione": 1, "chiuse": true})


func test_ingresso_reale_nei_campionati() -> void:
	var club: Array = [Dati.italia()["serie"]["C"][0], Mondo.ln_clubs("BE")[0], Mondo.ln_clubs("UKW")[0], ClubUsa.names()[0], ClubUsa.w_names()[0]]
	for nome: String in club:
		var ctx: ContestoCarriera = ContestoCarriera.new(81)
		var sv: StatoCarriera = AvvioCarriera.inizia(nome, ctx)
		var profilo: Variant = GiocatoriGenerati.youth_from_academy(sv, ctx, "prov")
		var valido: bool = profilo is Dictionary and profilo.has("cap_sviluppo") and sv.d["bacini_potenziale"].has(nome)
		ok("Il provino usa il bacino della Carriera di " + nome, valido)
