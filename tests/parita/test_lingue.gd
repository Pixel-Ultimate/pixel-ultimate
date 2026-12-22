extends Collaudo
## Parita' del traduttore con la PWA (lgTr, lgC, lgSigla) in inglese, francese e tedesco: un campione dei testi del dizionario, tutti i modelli con valori di prova e i casi limite.
## Piu' l'aggancio a Godot (etichette tradotte e ritorno all'italiano) e le scritte che esistono solo nell'app (dati/lingue/app.json). Riferimento: tests/riferimenti/lingue.json (tools/parita/genera-lingue.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_traduttore() -> void:
	var r: Dictionary = Riferimenti.carica("lingue")
	for l in ["en", "fr", "de"]:
		ServizioLingua.applica(l)
		var male: Array[String] = []
		for c in r[l]["testi"]:
			var mio: String = Traduttore.tr_testo(c[0])
			if mio != c[1]:
				male.append("«%s» → «%s» invece di «%s»" % [c[0], mio, c[1]])
		ok("%s: %d testi tradotti come nella PWA" % [l, (r[l]["testi"] as Array).size()], male.is_empty(), "%d diversi: %s" % [male.size(), "; ".join(male.slice(0, 3))])
		var campo: Array = (r[l]["campo"] as Array).map(func(c: Array) -> Array: return [c[0], Traduttore.campo(c[0])])
		ok("%s: testi del campo come nella PWA" % l, campo == r[l]["campo"], str(campo))
		var sigle: Array = (r[l]["sigle"] as Array).map(func(c: Array) -> Array: return [c[0], Traduttore.sigla(c[0])])
		ok("%s: sigle" % l, sigle == r[l]["sigle"], str(sigle))
	ServizioLingua.applica("it")


func test_aggancio_a_godot() -> void:
	ServizioLingua.applica("en")
	var l: Label = Label.new()
	ok("le etichette passano dal traduttore", str(l.tr("Impostazioni")) == "Settings", str(l.tr("Impostazioni")))
	ok("anche le scritte di piu' righe", str(l.tr("Impostazioni\nIndietro")) == "Settings\nBack", str(l.tr("Impostazioni\nIndietro")))
	ServizioLingua.applica("it")
	ok("tornando all'italiano la scritta resta l'originale", str(l.tr("Impostazioni")) == "Impostazioni" and Traduttore.tr_testo("Impostazioni") == "Impostazioni")
	for caso in [["en", "3.5"], ["fr", "3,5"], ["de", "3,5"], ["it", "3,5"]]:
		ServizioLingua.applica(caso[0])
		var scritto: String = str(l.tr("Affiatamento +3,5."))
		ok("%s: i decimali come si scrivono in quella lingua" % caso[0], scritto.contains(caso[1]) and str(l.tr("Rossi, 2, 3")) == "Rossi, 2, 3", scritto)
	ServizioLingua.applica("xx")
	ok("una lingua sconosciuta vale l'italiano", Traduttore.lingua == "it")
	l.free()


func test_scritte_dell_app() -> void:
	var app: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ServizioLingua.FILE_APP))
	var segni: RegEx = RegEx.create_from_string("\\{[#^=]?(\\d+)\\}")
	var male: Array[String] = []
	for k in app["testi"]:
		if (app["testi"][k] as Array).size() != 3 or (app["testi"][k] as Array).has(""):
			male.append(str(k))
	for m in app["modelli"]:
		var attesi: Array = segni.search_all(str(m[0])).map(func(x: RegExMatch) -> String: return x.get_string(1))
		attesi.sort()
		for i in range(1, 4):
			var suoi: Array = segni.search_all(str(m[i])).map(func(x: RegExMatch) -> String: return x.get_string(1)) if (m as Array).size() == 4 else []
			suoi.sort()
			if suoi != attesi:
				male.append("%s [%d]" % [m[0], i])
	ok("ogni scritta dell'app ha le tre traduzioni con gli stessi valori", male.is_empty(), "; ".join(male.slice(0, 5)))
	ServizioLingua.applica("en")
	var l: Label = Label.new()
	var casi: Array = [
		["Torna al titolo", "Back to title"],
		["Rosa 14/28 · reputazione 60: firmano giocatori fino a OVR 78", "Roster 14/28 · reputation 60: players up to OVR 78 will sign"],
		["Serie A, stagione 1, in rosso chi scende", "Serie A, season 1, red = relegation"],
		["Tutti 15", "All 15"],
	]
	for c in casi:
		ok("«%s»" % c[0], str(l.tr(c[0])) == c[1], str(l.tr(c[0])))
	var due: String = str(l.tr("Officine Bruno · Sicuro\n17 crediti a partita, bonus 92 crediti per scudetto"))
	ok("un pulsante su due righe resta su due righe, entrambe tradotte", due.split("\n").size() == 2 and not due.contains("crediti"), due)
	ServizioLingua.applica("it")
	l.free()


func test_nomi_e_messaggi() -> void:
	var prima: String = Traduttore.lingua
	for codice in ["en", "fr", "de"]:
		ServizioLingua.applica(codice)
		var livello: String = {"en": "Low", "fr": "Bas", "de": "Niedrig"}[codice]
		ok("%s: Basso nelle impostazioni è un livello" % codice, Traduttore.tr_testo("Basso") == livello)
		var errori: Array[String] = []
		for nome in ["Basso", "Conti", "Negozio", "Ottavi", "Grandi", "Rossi", "Massimo", "Rosa", "Basso · Conti"]:
			for frase in ["%s · scegli chi inserire al suo posto", "Da adesso Beniamino Basso è «%s» in campo.", "%s (2 partite di stop)", "%s potenziato (Difesa): ora vale 85.", "Vendere %s?"]:
				var it: String = frase % nome
				var tradotta: String = Traduttore.tr_testo(it)
				if tradotta == it or not tradotta.contains(nome) or tradotta.contains("Difesa"):
					errori.append(tradotta)
		ok("%s: si traducono le istruzioni ma non i nomi" % codice, errori.is_empty(), str(errori.slice(0, 3)))
		var testo: String = Traduttore.campo("assist Basso")
		ok("%s: il nome di chi ha fatto l’assist resta invariato" % codice, testo.ends_with("Basso") and testo != "assist Basso", testo)
	ServizioLingua.applica(prima)


## Ultimate Team: nome del primo pacchetto e accessori dell'equipaggiamento (statistica e rarità). Nella PWA restavano in italiano: «iniziale pack», «+3 Lancio».
func test_pacchetti_e_equipaggiamento() -> void:
	var prima: String = Traduttore.lingua
	for codice in ["en", "fr", "de"]:
		ServizioLingua.applica(codice)
		var errori: Array[String] = []
		for it in EquipaggiamentoUt.EQ_ITEMS:
			var nome: String = Overall.LBL[it["st"]]
			var attesa: String = Traduttore.tr_testo(nome)
			for frase in ["+%d %s" % [int(EquipaggiamentoUt.EQ_PLUS[1]), nome], "%s +%d" % [nome, int(EquipaggiamentoUt.EQ_PLUS[2])], "Bonus a tutta la squadra: %s +3 · Salto +6" % nome]:
				var tradotta: String = Traduttore.tr_testo(frase)
				if tradotta.contains(nome) or not tradotta.contains(attesa):
					errori.append(tradotta)
		for r in EquipaggiamentoUt.EQ_RAR:
			var frase: String = "Scarpini %s: +3 Scatto a tutta la squadra." % str(r[0]).to_lower()
			if Traduttore.tr_testo(frase).contains(str(r[0]).to_lower()):
				errori.append(Traduttore.tr_testo(frase))
		for frase in ["+3 · indossato", "+3 · equipaggia", "Pacchetto iniziale"]:
			if Traduttore.tr_testo(frase).contains(frase.split(" ")[-1]):
				errori.append(Traduttore.tr_testo(frase))
		ok("%s: pacchetto iniziale e accessori tradotti" % codice, errori.is_empty(), str(errori.slice(0, 3)))
	ServizioLingua.applica(prima)
