extends Collaudo
## Verifica la scala degli attributi, la generazione nell'app e la stabilità delle rose pubblicate.


func area() -> String:
	return "formule"


func livello() -> String:
	return "pr"


func _attributi_validi(st: Dictionary) -> bool:
	for k in Overall.KEYS:
		var v: Variant = st.get(k)
		if typeof(v) != TYPE_INT or v < 25 or v > 99:
			return false
	return true


func test_scala_e_profili() -> void:
	var errori: Array[String] = []
	for livello_atteso: int in range(25, 100):
		var uniforme: Dictionary = {}
		for k in Overall.KEYS:
			uniforme[k] = livello_atteso
		for ruolo: String in ["H", "C", "D"]:
			if not is_equal_approx(Overall.rate(uniforme, ruolo), float(livello_atteso)):
				errori.append("%s uniforme %d" % [ruolo, livello_atteso])
		for ruolo: String in ["H", "C", "D", "B"]:
			for seme: int in 24:
				var p: Dictionary = GiocatoriVeri.us_card("Prova", "Overall", 23, ruolo, livello_atteso, Rng.new(seme))
				var st: Dictionary = p["s"]
				if not _attributi_validi(st) or Overall.ovr(p) != livello_atteso:
					errori.append("%s %d, seme %d" % [ruolo, livello_atteso, seme])
				if ruolo == "H":
					StatisticheDaOverall.stats_linea_difesa(st, livello_atteso)
					if not _attributi_validi(st) or Overall.ovr(p) != livello_atteso:
						errori.append("H linea D %d, seme %d" % [livello_atteso, seme])
	ok("H, C, D e B raggiungono ogni Overall da 25 a 99 con dodici attributi validi", errori.is_empty(), str(errori.size()), ", ".join(errori.slice(0, 5)))
	var specialisti: Dictionary = {}
	for ruolo: String in ["H", "C", "D", "B"]:
		specialisti[ruolo] = StatisticheDaOverall.ut_stats(ruolo, 72, Rng.new(1))
	ok("a parità di Overall restano differenze tecniche e atletiche",
		specialisti["H"]["lan"] > specialisti["C"]["lan"] and specialisti["D"]["dif"] > specialisti["H"]["dif"] and specialisti["C"]["vel"] > specialisti["H"]["vel"])


func test_generazione_carriera() -> void:
	var serie: Array[float] = []
	var dif_massima: float = 0.0
	var errore_massimo: float = 0.0
	var valide: bool = true
	var distinte: Dictionary = {}
	for lv: int in [40, 55, 70, 85]:
		var tot: Dictionary = {"H": 0.0, "C": 0.0}
		var n: Dictionary = {"H": 0, "C": 0}
		for i: int in 480:
			var seme: String = "ovr|%d" % i
			var p: Dictionary = GiocatoriGenerati.gen_player(lv, 19, seme)
			var r: String = p["r"]
			var ovr: float = Overall.ovr_x(p)
			tot[r] += ovr
			n[r] += 1
			distinte[Overall.ovr(p)] = true
			valide = valide and _attributi_validi(p["s"])
			for k in Overall.KEYS:
				valide = valide and p["s"][k] <= Progressione.cap_x(p, k)

		var h: float = tot["H"] / n["H"]
		var c: float = tot["C"] / n["C"]
		dif_massima = maxf(dif_massima, absf(h - c))
		errore_massimo = maxf(errore_massimo, maxf(absf(lv - h), absf(lv - c)))
		serie.append((tot["H"] + tot["C"]) / 480.0)
	ok("i giovani rispettano il proprio talento e la scala degli attributi", valide)
	ok("nel vivaio i due ruoli centrano lo stesso livello medio", dif_massima < 0.35 and errore_massimo < 0.50,
		"scarto fra ruoli %.3f, scarto dal livello %.3f" % [dif_massima, errore_massimo])
	ok("il livello richiesto mantiene gerarchia e varietà", serie[3] - serie[2] > 14.0 and serie[2] - serie[1] > 14.0
		and serie[1] - serie[0] > 14.0 and distinte.size() >= 20, str(serie))


func test_lega_indipendente_dal_livello() -> void:
	var indipendente: bool = true
	for i: int in 60:
		var seme: String = "ovr-lega|%d" % i
		var casa: Dictionary = GiocatoriGenerati.gen_player(65, 19, seme, 99.0)
		for lega: String in ["US", "UW", "BE", "FRW", "IW"]:
			# A questo livello e potenziale il tetto individuale legato al
			# nome resta sopra gli attributi, quindi si isola l'effetto della lega.
			var estero: Dictionary = GiocatoriGenerati.gen_player(65, 19, seme, 99.0, lega)
			indipendente = indipendente and casa["s"] == estero["s"] and casa["r"] == estero["r"]
	ok("a parità di profilo e potenziale, la lega non assegna punti", indipendente)


func test_squadre_generate() -> void:
	var precedente: float = 0.0
	var errori: Array[String] = []
	for lv: int in [45, 60, 75, 90]:
		var h: float = 0.0
		var c: float = 0.0
		var potenza: float = 0.0
		for i: int in 150:
			var rosa: Array = GenerazioneRose.make_roster(lv, "ovr|%d" % i)
			for p: Dictionary in rosa:
				if not _attributi_validi(p["s"]):
					errori.append("attributi %s" % p["n"])
				if p["r"] == "H":
					h += Overall.ovr_x(p)
				else:
					c += Overall.ovr_x(p)
			potenza += Potenza.roster_power(rosa)
		potenza /= 150.0
		var scarto: float = h / 900.0 - c / 1200.0
		if absf(scarto) >= (1.25 if lv == 90 else 0.75) or potenza - precedente < 12.0:
			errori.append("%d, scarto fra ruoli %.3f, potenza %.3f" % [lv, scarto, potenza])
		precedente = potenza
	ok("le rose inventate conservano la scala della forza senza bonus di ruolo", errori.is_empty(), ", ".join(errori))


func test_carte_difensore() -> void:
	var valide: bool = true
	for lv: int in range(25, 100):
		var carta: Dictionary = CarteUt.ut_player("D", lv, Rng.new(lv))
		valide = valide and Overall.pos_of(carta) == "D" and carta["ovr"] == lv and Overall.ovr(carta) == lv
	ok("una carta difensore generata conserva il ruolo e l'Overall estratti", valide)

func _rosa(club: String) -> Array:
	if Dati.italia()["team"].has(club):
		return Italia.rosa_avversaria(club, "audit-overall")
	return Mondo.foreign_roster(club, "audit-overall", 1)


func _overall_assegnati(club: String) -> Dictionary:
	var valori: Dictionary = {}
	if Dati.italia()["real"].has(club):
		for r: Dictionary in Dati.italia()["real"][club]:
			if int(r.get("ov", 0)) > 0:
				valori[GiocatoriVeri.name_key(r["nm"] + " " + r["sur"])] = r["ov"]
		return valori
	var lega: String = Mondo.club_lega(club)
	if lega == "UW":
		for r: Array in Dati.usa()["w_rosters"][club]:
			valori[GiocatoriVeri.name_key(r[0])] = r[2]
	elif lega == "IW":
		for r: Array in Dati.leghe()["pl"][lega][club]:
			valori[GiocatoriVeri.name_key(r[1] + " " + r[0])] = r[5]
	elif Mondo.lega_donne(lega):
		for r: Array in Dati.leghe()["pl"][lega][club]:
			valori[GiocatoriVeri.name_key(r[0])] = r[2]
	else:
		var righe: Array = RevisioneOvr.entries(club)
		if righe.is_empty():
			righe = RevisioneOvr.part(club)
		for r: Dictionary in righe:
			valori[r["k"]] = r["ov"]
	return valori


func test_rose_esistenti() -> void:
	var club: Array = Dati.italia()["team"].keys() + ClubUsa.team().keys() + FormatiLeghe.names()
	var diversi: Array[String] = []
	var invalidi: Array[String] = []
	var discordanti: Array[String] = []
	var n: int = 0
	var assegnati: int = 0
	for nome: String in club:
		var attuale: Array = _rosa(nome)
		RegolePwa.solo_pwa = true
		var riferimento: Array = _rosa(nome)
		RegolePwa.solo_pwa = false
		n += attuale.size()
		var controllata: Array = attuale.duplicate(true)
		if nome == "BFD La Fotta Defense":
			# L'app aggiunge Liam in fondo. Il confronto con la PWA resta completo per i compagni.
			var aggiunto: Dictionary = controllata.back() if not controllata.is_empty() else {}
			if controllata.size() == riferimento.size() + 1 and aggiunto.get("full") == "Crisafulli Liam":
				uguale("Liam Crisafulli nella rosa aggiuntiva", 88, Overall.ovr(aggiunto))
				controllata.pop_back()
		if controllata.size() == riferimento.size():
			for i: int in controllata.size():
				var scheda: Dictionary = controllata[i]
				var origine: Dictionary = riferimento[i]
				if ["II", "III", "IV", "Jr", "Jr.", "Sr", "Sr."].has(str(origine.get("sur", ""))):   # «Alan Walker II»: l'app tiene il numero d'ordine nel cognome (RoseUsa.ff_split), quindi nome, cognome e tratto cambiano di proposito
					for campo: String in ["n", "full", "sur", "trait"]:
						scheda[campo] = origine[campo]
				var base: int = Overall.ovr(origine)
				var atteso: int = RevisioneOvr.target_torneo(nome, origine["full"], base, origine.get("gen", false))
				if atteso != base and Overall.ovr(scheda) == atteso:
					for campo: String in ["s", "tl", "tf", "tv"]:
						scheda[campo] = origine[campo]
		if controllata != riferimento:
			diversi.append(nome)
		if attuale.is_empty():
			invalidi.append(nome)
		var valori: Dictionary = _overall_assegnati(nome)
		for p: Dictionary in attuale:
			var ovr: int = Overall.ovr(p)
			if not _attributi_validi(p["s"]) or ovr < 25 or ovr > 99:
				invalidi.append("%s / %s" % [nome, p["full"]])
			var chiave: String = GiocatoriVeri.name_key(p["label"])
			if valori.has(chiave):
				assegnati += 1
				if ovr != RevisioneOvr.target_torneo(nome, p["label"], int(valori[chiave]), p.get("gen", false)):
					discordanti.append("%s / %s (%d → %d)" % [nome, p["full"], valori[chiave], ovr])
	ok("rose e gerarchie di tutti i club rispettano i dati di partenza", diversi.is_empty(),
		"%d club, %d posti" % [club.size(), n], ", ".join(diversi.slice(0, 10)))
	ok("tutti gli attributi e gli Overall dei club sono presenti e nei limiti", invalidi.is_empty(),
		str(invalidi.size()), ", ".join(invalidi.slice(0, 10)))
	ok("gli Overall nominali assegnati coincidono con quelli prodotti dagli attributi", assegnati > 2500 and discordanti.is_empty(),
		"%d verificati" % assegnati, ", ".join(discordanti.slice(0, 10)))

func test_revisioni_tornei() -> void:
	for club: String in RevisioneOvr.TARGET_TORNEI:
		var valori: Dictionary = {}
		for p: Dictionary in _rosa(club):
			valori[GiocatoriVeri.name_key(p["full"])] = Overall.ovr(p)
		for nome: String in RevisioneOvr.TARGET_TORNEI[club]:
			uguale(nome, RevisioneOvr.TARGET_TORNEI[club][nome], valori.get(nome, -1))
	var mercato: Dictionary = {}
	for r: Array in RevisioneOvr.stelle_mercato():
		mercato[GiocatoriVeri.name_key(str(r[0]) + " " + str(r[1]))] = r[4]
	for nome: String in RevisioneOvr.TARGET_MERCATO:
		uguale(nome + " sul mercato", RevisioneOvr.TARGET_MERCATO[nome], mercato.get(nome, -1))


func test_gerarchia_squadre_women_italia() -> void:
	for seme: String in ["audit-overall", "qm", "carriera"]:
		var cheetahs: Array = Mondo.foreign_roster("BFD Cheetahs", seme, 1)
		var junior: Array = Mondo.foreign_roster("Tequila Junior", seme, 1)
		var tane: Array = Mondo.foreign_roster("CUS Padova Tane Malefiche", seme, 1)
		ok("la potenza segue l'ordine Cheetahs, Tane, Tequila Junior (%s)" % seme,
			Potenza.roster_power(cheetahs) > Potenza.roster_power(tane) and Potenza.roster_power(tane) > Potenza.roster_power(junior))
		var valori_tane: Array = tane.map(Potenza.mean9)
		var valori_cheetahs: Array = cheetahs.map(Potenza.mean9)
		var somma: Callable = func(a: float, b: float) -> float: return a + b
		ok("le Tane mantengono il picco e le Cheetahs la media più alta (%s)" % seme,
			valori_tane.max() > valori_cheetahs.max() and valori_cheetahs.reduce(somma, 0.0) / cheetahs.size() > valori_tane.reduce(somma, 0.0) / tane.size())


func test_riserve_e_linee_in_simulazione() -> void:
	var valori: Array = []
	valori.resize(14)
	valori.fill(80.0)
	vicino("quattordici giocatori da 80", 79.6, Potenza.power_of_vals(valori))
	vicino("la riserva da 50 non penalizza i posti vuoti", 79.6, Potenza.power_of_vals(valori + [50.0]))
	var monotona := true
	for n in range(1, 23):
		var lista: Array = []
		for i in n:
			lista.append(99.0 - 3.0 * i)
		for x in [25.0, 40.0, 59.0, 84.0, 99.0]:
			if Potenza.power_of_vals(lista + [x]) < Potenza.power_of_vals(lista) - 0.00001:
				monotona = false
	ok("aggiungere un giocatore non riduce la forza della rosa", monotona)
	var sv := StatoCarriera.new()
	sv.d = {"squad": [], "lineO": [], "lineD": []}
	for i in 15:
		var s: Dictionary = {}
		for k in Overall.KEYS:
			s[k] = 92 if i == 0 else (50 if i == 14 else 80)
		sv.squad.append({"full": str(i), "r": "H" if i % 7 < 3 else "C", "s": s, "cond": 100})
		if i < 14:
			sv.d["lineO" if i < 7 else "lineD"].append(str(i))
	var piena: float = Forza.my_pow(sv, true)
	vicino("il computer usa la stessa scala prima del bonus di carriera", piena - Forza.PW_MY, Forza.forza_avversaria(sv.squad))
	sv.squad[14]["cond"] = 10
	vicino("la condizione di chi riposa non pesa", piena, Forza.my_pow(sv, true))
	sv.d["lineO"][0] = "14"
	var stanca: float = Forza.my_pow(sv, true)
	sv.squad[14]["cond"] = 100
	var debole: float = Forza.my_pow(sv, true)
	ok("la riserva schierata e la sua condizione cambiano la forza", piena > debole and debole > stanca)
	sv.d["lineO"][0] = "0"
	sv.squad[0]["inj"] = 2
	vicino("entra il sostituto reale dell'infortunato", debole, Forza.my_pow(sv, true))
	sv.squad[0]["inj"] = 0
	sv.d["lineD"][0] = "0"
	ok("il doppio turno ha un costo", Forza.my_pow(sv, true) < piena)
