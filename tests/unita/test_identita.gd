extends Collaudo
## I nomi inventati al posto di quelli delle persone sotto i 18 anni (dati/identita.gd): i semi equivalenti non spostano nessuna estrazione e un salvataggio vecchio cambia solo i nomi.
## Che nei file non resti nessun nome da sostituire lo controlla `node tools/dati/identita.js cerca`.


func area() -> String:
	return "campionati"


func test_semi_equivalenti() -> void:
	var semi: Dictionary = Dati.tabella("identita")["semi"]
	ok("la tabella c'e'", semi.size() >= 4 * 250)
	var lunghezze: bool = true
	for nome: String in semi:
		lunghezze = lunghezze and not nome.is_empty() and str(semi[nome]).length() > 3 and semi[nome] != nome
	ok("ogni nome ha il suo seme", lunghezze)
	uguale("un nome qualunque resta com'e'", "Rossi Mario", Identita.seme("Rossi Mario"))


## I nomi nuovi stanno davvero nelle rose e non coincidono con nessun'altra persona della stessa squadra.
func test_rose_con_i_nomi_nuovi() -> void:
	var nuovi: Dictionary = {}
	for r: Array in Dati.tabella("identita")["nuovi"].values():
		nuovi[Identita.chiave("%s %s" % [r[0], r[1]])] = true
	uguale("nessun nome ripetuto", Dati.tabella("identita")["nuovi"].size(), nuovi.size())
	var visti: int = 0
	var adulti: int = 0
	var doppi: int = 0
	for club: String in Dati.italia()["real"]:
		var nomi: Dictionary = {}
		for o: Dictionary in Italia.rosa_avversaria(club, "prova"):
			doppi += 1 if nomi.has(o["full"]) else 0
			nomi[o["full"]] = true
			if nuovi.has(Identita.chiave(o["full"])):
				visti += 1
				adulti += 1 if int(o["age"]) >= 18 else 0
	ok("si vedono in campo", visti > 80)
	uguale("solo sotto i 18 anni", 0, adulti)
	uguale("nessun omonimo in squadra", 0, doppi)


func test_salvataggio_vecchio() -> void:
	Identita.nuovo("Rossi Mario")   # carica la tabella
	var impronta: String = Identita.chiave("Prova Ragazzo").sha256_text().substr(0, 20)
	Identita._nuovi[impronta] = ["Verdi", "Elio", "prova ragazzo".sha256_text().substr(0, 8)]
	var d: Dictionary = {
		"squad": [{"full": "Prova Ragazzo", "label": "Ragazzo Prova", "name": "Prova R.", "sur": "Prova", "age": 16, "s": {"lan": 61}}, {"full": "Rossi Mario", "name": "Rossi", "sur": "Rossi", "age": 30}],
		"rost": {"Club": [{"full": "Prova Ragazzo", "n": "Prova", "label": "Ragazzo Prova", "sur": "Prova", "gen": false}]},
		"abroad": ["Prova Ragazzo", "Rossi Mario"], "gol": {"Prova Ragazzo": 3},
		"susp": {"my": [{"f": "Prova Ragazzo", "st": 80}]},
		"alerts": [{"full": "Prova Ragazzo", "txt": "Ragazzo Prova (16 anni) gioca poco."}],
		"generato": {"full": "Prova Ragazzo", "n": "Prova", "gen": true}}
	Identita.aggiorna(d)
	uguale("rosa", {"full": "Verdi Elio", "label": "Elio Verdi", "name": "Verdi E.", "sur": "Verdi", "age": 16, "s": {"lan": 61}}, d["squad"][0])
	uguale("gli altri restano", {"full": "Rossi Mario", "name": "Rossi", "sur": "Rossi", "age": 30}, d["squad"][1])
	uguale("avversari", "Verdi", d["rost"]["Club"][0]["n"])
	uguale("elenchi", ["Verdi Elio", "Rossi Mario"], d["abroad"])
	uguale("chiavi", {"Verdi Elio": 3}, d["gol"])
	uguale("partita sospesa", "Verdi Elio", d["susp"]["my"][0]["f"])
	uguale("avvisi", "Elio Verdi (16 anni) gioca poco.", d["alerts"][0]["txt"])
	Identita._nuovi.erase(impronta)


func test_ritorno_al_nome_vero() -> void:
	Identita.nuovo("Rossi Mario")   # carica la tabella
	var ritorni: Dictionary = Dati.tabella("identita")["ritorni"]
	ok("ci sono i ritorni", not ritorni.is_empty())
	var impronta: String = Identita.chiave("Finto Inventato").sha256_text().substr(0, 20)
	Identita._ritorni[impronta] = ["Vero", "Elio", "finto inventato".sha256_text().substr(0, 8)]
	var d: Dictionary = {"squad": [{"full": "Finto Inventato", "sur": "Finto", "age": 16}]}
	Identita.aggiorna(d)
	uguale("il nome inventato torna vero", {"full": "Vero Elio", "sur": "Vero", "age": 16}, d["squad"][0])
	Identita._ritorni.erase(impronta)


func test_si_fa_una_volta_sola() -> void:
	var prima: String = ArchivioCarriera.cartella
	ArchivioCarriera.cartella = "res://tests/salvataggi/fixture/v1/"
	var r: Dictionary = ArchivioCarriera.carica(1)
	ArchivioCarriera.cartella = prima
	ok("il campione si apre", r["ok"])
	uguale("segnato", Identita.NOMI_V, r["stato"].d.get("nomi_v"))
