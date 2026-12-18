extends Collaudo
## I calcoli pronti della build (CalcoliPronti): riletti dal file sono identici bit per bit a quelli calcolati dal gioco, e si usano
## solo con lo stesso commit, lo stesso formato e le stesse regole. Senza file, in sviluppo o con un commit diverso il gioco calcola.

const CARTELLA: String = "user://prova_calcoli_pronti/"
const COMMIT: String = "prova-calcoli-pronti"


func area() -> String:
	return "campionati"


func _pulisci() -> void:
	var file: Array[String] = [CalcoliPronti.FORZE, CalcoliPronti.CATALOGO, ArchivioCalcoli.GIOVANI]
	for nome: String in ArchivioCalcoli.TABELLE:
		file.append(nome + ".bin")
	for nome: String in file:
		if FileAccess.file_exists(CARTELLA + nome):
			DirAccess.remove_absolute(CARTELLA + nome)


func test_identici_al_calcolo() -> void:
	_pulisci()
	uguale("la preparazione scrive i file", OK, CalcoliPronti.genera(COMMIT, CARTELLA))
	for nome: String in ArchivioCalcoli.TABELLE:
		var pronta: Dictionary = ArchivioCalcoli.tabella(nome, COMMIT, CARTELLA)
		ok("tabella %s identica al JSON" % nome, not pronta.is_empty() and var_to_bytes(pronta) == var_to_bytes(Dati.leggi_json(nome)))
	var mappa: Dictionary = ArchivioCalcoli.giovani(COMMIT, CARTELLA)
	ok("fasce dei giovani identiche al calcolo", not mappa.is_empty() and var_to_bytes(mappa) == var_to_bytes(Precocita.calcola(Dati.italia(), Dati.generazione()["nomi"])))
	ok("tabelle e fasce obsolete ignorate", ArchivioCalcoli.tabella("usa", "altro", CARTELLA).is_empty() and ArchivioCalcoli.giovani("altro", CARTELLA).is_empty())
	var forze: Dictionary = CalcoliPronti.forze(COMMIT, CARTELLA)
	var calcolate: Dictionary = {}
	for nome: String in Mondo.all_clubs(StatoCarriera.new()):
		calcolate[nome] = Mondo.q_power(nome, 1)
	ok("le forze rilette sono identiche bit per bit a quelle calcolate (%d club)" % calcolate.size(), not forze.is_empty() and var_to_bytes(forze) == var_to_bytes(calcolate))
	var catalogo: Array = CalcoliPronti.catalogo(COMMIT, CARTELLA)
	ok("il catalogo riletto è identico bit per bit a CarteUt.catalogo() (%d carte)" % catalogo.size(), not catalogo.is_empty() and var_to_bytes(catalogo) == var_to_bytes(CarteUt.catalogo()))
	# Le schermate leggono la forza da SchermataPartitaVeloce: deve essere la stessa di Mondo.q_power, per ogni tipo di club.
	var esempi: Array[String] = []
	for nome: String in calcolate:
		var tipo: String = "usa" if ClubUsa.team().has(nome) else ("lega" if FormatiLeghe.by().has(nome) else ("vera" if Dati.italia()["real"].has(nome) else "inventata"))
		if not esempi.any(func(e: String) -> bool: return e.begins_with(tipo + ":")):
			esempi.append(tipo + ":" + nome)
	var diverse: Array[String] = []
	for e: String in esempi:
		var nome: String = e.get_slice(":", 1)
		if SchermataPartitaVeloce.forza_vera(nome) != float(calcolate[nome]):
			diverse.append(e)
	uguale("Partita veloce dà le stesse forze per ogni tipo di club (%s)" % ", ".join(esempi), [] as Array[String], diverse)


func test_forze_aggiornate_al_cambio_di_regole() -> void:
	var club: String = "BFD La Fotta Offence"
	RegolePwa.solo_pwa = true
	var forza_originale: float = SchermataPartitaVeloce.forza_vera(club)
	RegolePwa.solo_pwa = false
	var forza_app: float = SchermataPartitaVeloce.forza_vera(club)
	uguale("al cambio di regole la forza è quella della rosa aggiornata", Mondo.q_power(club, 1), forza_app)
	ok("la forza aggiornata differisce da quella delle regole PWA", forza_app > forza_originale)


func test_quando_non_si_usano() -> void:
	_pulisci()
	CalcoliPronti.genera(COMMIT, CARTELLA)
	ok("un commit diverso non li usa", CalcoliPronti.forze("altro", CARTELLA).is_empty() and CalcoliPronti.catalogo("altro", CARTELLA).is_empty())
	ok("la build di sviluppo (commit «locale») non li usa", CalcoliPronti.forze(CalcoliPronti.SENZA_BUILD, CARTELLA).is_empty())
	var regole: bool = RegolePwa.solo_pwa
	RegolePwa.solo_pwa = not regole
	ok("con altre regole (prove di parità) non si usano", CalcoliPronti.forze(COMMIT, CARTELLA).is_empty())
	RegolePwa.solo_pwa = regole
	_pulisci()
	ok("senza file non si usano", CalcoliPronti.forze(COMMIT, CARTELLA).is_empty() and CalcoliPronti.catalogo(COMMIT, CARTELLA).is_empty())


func test_catalogo_dato_a_carte_ut() -> void:
	var originale: Array = CarteUt.catalogo()
	CarteUt.usa_catalogo([{"c": {"full": "Prova"}, "ps": "H", "ov": 50}])
	ok("un catalogo già pronto non viene sostituito", is_same(originale, CarteUt.catalogo()))
	CarteUt._catalogo = []
	CarteUt.usa_catalogo([])
	ok("un catalogo vuoto non cambia niente", not CarteUt.pronto())
	CarteUt.usa_catalogo(originale)
	ok("il catalogo della build rende pronte le carte senza ricostruirle", CarteUt.pronto() and is_same(originale, CarteUt.catalogo()))
