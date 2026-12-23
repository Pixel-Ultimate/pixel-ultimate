extends Collaudo
## Parita' del traduttore con la PWA (lgTr, lgC, lgSigla) in inglese, francese e tedesco: un campione dei testi del dizionario, tutti i modelli con valori di prova e i casi limite.
## Quella prova usa il dizionario della PWA com'e' (RegolePwa.solo_pwa): nel gioco valgono anche le scritte rilette e lo spagnolo (dati/lingue/), controllati qui sotto.
## Piu' l'aggancio a Godot (etichette tradotte e ritorno all'italiano) e le scritte che esistono solo nell'app (dati/lingue/app.json). Riferimento: tests/riferimenti/lingue.json (tools/parita/genera-lingue.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_traduttore() -> void:
	var r: Dictionary = Riferimenti.carica("lingue")
	RegolePwa.solo_pwa = true
	for l in ServizioLingua.LINGUE_PWA:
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
	RegolePwa.solo_pwa = false
	ServizioLingua.applica("it")


## L'unico modello della PWA che l'app non usa: si prendeva ogni frase che comincia per G e contiene «di» («Giro di boa»). Al suo posto c'e' «G{#0} di {#1}» (app.json).
const TOLTO: String = "G{0} di {1}"


## I segnaposto e i segni HTML di una scritta, in ordine: la traduzione deve avere gli stessi.
func _segni(s: String) -> Array:
	var out: Array = []
	for m in RegEx.create_from_string("\\{[#^=]?(\\d+)\\}|</?[a-z][^>]*>").search_all(s.replace("Coin", "Moneta").replace("Pièce", "Moneta").replace("Münze", "Moneta").replace("Moneda", "Moneta")):
		out.append(m.get_string(1) if m.get_string(1) != "" else m.get_string())
	out.sort()
	return out


## dati/lingue/<lingua>.json: ogni voce corregge (o, in spagnolo, traduce) una scritta che la PWA ha davvero, con gli stessi segnaposto e gli stessi grassetti; allo spagnolo non ne manca nessuna.
func test_scritte_rilette() -> void:
	var pwa: Dictionary = Dati.tabella("lingua_en")
	var frasi: Dictionary = {}
	for m in pwa["pat"]:
		frasi[m[0]] = true
	for l in ServizioLingua.COLONNE:
		var suo: Dictionary = ServizioLingua._leggi(ServizioLingua.CARTELLA + l + ".json")
		var male: Array[String] = []
		for k in suo["testi"]:
			if not pwa["txt"].has(k) or _segni(k) != _segni(suo["testi"][k]):
				male.append(k)
		for k in suo["ricchi"]:
			if not pwa["blk"].has(k) or _segni(k) != _segni(suo["ricchi"][k]):
				male.append(k)
		for m in suo["modelli"]:
			if m[1] == "" and m[0] == TOLTO:
				continue
			if not frasi.has(m[0]) or _segni(m[0]) != _segni(m[1]):
				male.append(m[0])
		ok("%s: le scritte rilette sono quelle della PWA, con gli stessi segni" % l, male.is_empty(), "%d: %s" % [male.size(), " | ".join(male.slice(0, 4))])
	var es: Dictionary = ServizioLingua._leggi(ServizioLingua.CARTELLA + "es.json")
	var mancano: Array = pwa["txt"].keys().filter(func(k: String) -> bool: return str(es["testi"].get(k, "")).strip_edges() == "")
	mancano.append_array(frasi.keys().filter(func(k: String) -> bool: return k != TOLTO and not (es["modelli"] as Array).any(func(m: Array) -> bool: return m[0] == k and m[1] != "")))
	ok("lo spagnolo ha tutte le scritte e i modelli della PWA", mancano.is_empty(), "%d: %s" % [mancano.size(), " | ".join(mancano.slice(0, 4))])


## I messaggi della carriera sono pezzi attaccati: quello che il dizionario non conosce intero si traduce frase per frase, senza che un modello corto si mangi il resto.
func test_messaggi_composti() -> void:
	const CASI: Array = [
		["Giro di boa: capolista SMOG (6–1), ultima BFD.", {"en": "Halfway"}],
		["Giornata 3 di 13 conclusa: 2° nella Serie B. Prossima: Zero Gravity.", {"es": "Jornada 3 de 13 terminada: 2.° en la Serie B. Próximo: Zero Gravity."}],
		["Semifinale persa contro One Tribe: lo scudetto sfuma. Stagione conclusa: 4° posto. Restate in Serie A.", {"de": "Halbfinale gegen One Tribe verloren"}],
		["Si ritirano: Ugo Verdi (UFO, 36 anni), Ivo Neri (RAMS, 37 anni) e altri.", {"es": "Se retiran: Ugo Verdi (UFO, 36 años), Ivo Neri (RAMS, 37 años) y otros."}],
		["Restate in 1. Liga: 5° su 11.", {"es": "Os quedáis en 1. Liga: 5.° de 11.", "de": "Ihr bleibt in der 1. Liga: Platz 5 von 11."}],
		["Playoff scudetto · Finale: Zero Gravity – —    passa il turno", {"es": "Playoffs por el título · Final: Zero Gravity – — pasa la ronda"}],
		["principale: il file è rovinato o incompleto", {"es": "archivo principal: el archivo está dañado o incompleto"}],
		["Meta 1", {"en": "Point 1", "fr": "Point 1", "de": "Punkt 1", "es": "Punto 1"}],   # come tutti gli altri numeri, non «Goal 1»
		["Stagione regolare conclusa: 1° posto, qualificati direttamente ai Nationals!", {"en": "Regular season over: 1st place, straight", "fr": "Saison régulière terminée\u00a0: 1re place", "es": "Temporada regular terminada: 1.er puesto"}],
		["dal 3° posto previsto al 11°", {"en": "from the expected 3rd place to 11th", "fr": "de la 3e place prévue à la 11e", "es": "del 3.er puesto previsto al 11.°"}],
		["Ranking nazionale: 22°.", {"en": "National ranking: 22nd.", "fr": "Ranking national\u00a0: 22e."}],
		["«Che serata, mister… ho ancora la musica nelle orecchie.»", {"en": "“What a night, coach… I still have the music in my ears.”"}],
		# squadre con un punto o un'iniziale in fondo al nome: il risultato resta con la sua frase e la frase dopo si traduce
		["Interregionale 7 di 7 vinta contro Portland Rhino Slam! 7–3. Prossima: Boston DiG.", {"en": "Interregional 7 of 7 won against Portland Rhino Slam! 7–3. Next: Boston DiG."}],
		["Quarti di finale: SMASH'D. Derby perso: morale in calo.", {"es": "Cuartos de final: SMASH'D. Derbi perdido:", "fr": "Quarts de finale\u00a0: SMASH'D. Derby perdu"}],
		["Gironi conclusi: 10° posto. Lower pool · partita 1 di 3: SOLENT Blue.", {"de": "Gruppenphase beendet: Platz 10. Lower pool · Spiel 1 von 3: SOLENT Blue."}],
		# imprevisti: titolo ed esito
		["Partita straordinaria: Premio pagato: −4 crediti, spogliatoio contento.", {"en": "Extraordinary match: Bonus paid: −4"}],
		["Scudetto + semifinale all’EUCF", {}],
		["Marco Nones si è ritirato a 52 anni dopo 1 partita, 1 meta e 1 assist con la squadra.", {"en": "Marco Nones has retired at 52 after 1 match, 1 goal and 1 assist for the team.", "es": "Marco Nones se ha retirado a los 52 años tras 1 partido, 1 gol y 1 asistencia con"}],
		["Ugo Rossi è il nuovo analista tattico (livello 3).", {"fr": "Ugo Rossi est le nouvel analyste tactique"}],
		["Premi di mantenimento delle strutture: ritiro estivo (1 giovane migliorato, 92% della stagione); prevenzione degli infortuni (1 infortunio dimezzato).", {"en": "Facility upkeep rewards: summer camp (1 young player improved, 92% of the season); injury prevention (1 injury halved)."}],
		["Ada Verdi si sente ascoltata: umore migliore.", {"es": "Ada Verdi se siente escuchada:"}],
		["Ugo Verdi e Ivo Neri hanno fatto pace dopo il tuo intervento.", {"es": "Ugo Verdi e Ivo Neri han hecho las paces"}],
		["I giocatori perdono meno condizione in allenamento.", {"de": "Spieler verlieren im Training weniger Fitness."}],   # il codice aggiunge il punto
		["Verde: Nationals diretti · Giallo: Play-in (gare secche, chi vince va ai Nationals) · Rosso: eliminate. A parità di vittorie contano gli scontri diretti, poi la differenza mete.", {"es": "Verde: Nationals directos"}],
		["Pacchetto equipaggiamento platino", {"de": "Platin-Ausrüstungspack", "es": "Sobre de equipamiento de platino"}],
	]
	var italiano: RegEx = RegEx.create_from_string("(?i)\\b(conclus\\w|prossima|persa|vinta|posto|anni|altri|ritirano|sfuma|passa|boa|ultima|orecchie|rovinato|meta|straordinaria|pagato|perso|semifinale all|ritirato|partita|nuovo|migliorato|infortunio|ascoltata|hanno|equipaggiamento|giocatori|diretti|vince)\\b")
	for codice in ServizioLingua.COLONNE:
		ServizioLingua.applica(codice)
		for caso in CASI:
			var scritta: String = str(TranslationServer.translate(caso[0]))
			ok("%s: %s" % [codice, caso[0]], italiano.search(scritta) == null and scritta.begins_with(str(caso[1].get(codice, ""))), scritta)
	ServizioLingua.applica("fr")
	uguale("fr: lo spazio prima dei due punti non va a capo", "Quarts de finale\u00a0: Zero Gravity – BFD", str(TranslationServer.translate("Quarti di finale: Zero Gravity – BFD")))
	ServizioLingua.applica("it")


## Le classifiche hanno una colonna «giocate» e le notizie una sigla «stagione·giornata»: in italiano usano le stesse lettere della PWA, nelle altre lingue no.
func test_sigle_dell_app() -> void:
	var italiano: RegEx = RegEx.create_from_string("(?i)\\b(infortunat\\w|rinnova|stagioni|estate|operazioni|estiva|affaticati|propone|scambio|colpi)\\b")
	const NOTIZIE: Array = [
		{"k": "inj", "txt": "Giulio Lodi si è infortunato in modo serio: 7 partite di stop."},
		{"k": "ok", "txt": "Giulio Lodi rinnova per 2 stagioni: stipendio da 14 a 15 a stagione."},
		{"k": "mkt", "txt": "Mercato d’estate: 12 operazioni tra le altre squadre (12 acquisti). I colpi più grandi:"},
	]
	uguale("titoli corti in italiano", ["Giulio Lodi si è infortunato in modo serio", "Giulio Lodi rinnova per 2 stagioni", "Mercato d’estate: 12 operazioni tra le altre squadre"], NOTIZIE.map(func(a: Dictionary) -> String: return Posta.al_short(a)))
	for codice in ServizioLingua.COLONNE:
		ServizioLingua.applica(codice)
		for a: Dictionary in NOTIZIE:
			var corto: String = Posta.al_short(a)
			ok("%s: titolo corto di «%s»" % [codice, a["txt"]], italiano.search(corto) == null and not corto.ends_with(".") and not corto.contains("("), corto)
	for caso in [["it", "G", "S2·G3"], ["en", "GP", "S2·MD3"], ["fr", "J", "S2·J3"], ["de", "Sp", "S2·ST3"], ["es", "PJ", "T2·J3"]]:
		ServizioLingua.applica(caso[0])
		uguale("%s: colonna delle partite giocate" % caso[0], caso[1], Traduttore.sigla_giocate())
		uguale("%s: stagione e giornata" % caso[0], caso[2], Traduttore.stagione_e_giornata(2, 3))
	for caso in [["it", "1° 2° 3° 11° 22°"], ["en", "1st 2nd 3rd 11th 22nd"], ["fr", "1er 2e 3e 11e 22e"], ["de", "1. 2. 3. 11. 22."], ["es", "1.° 2.° 3.° 11.° 22.°"]]:
		ServizioLingua.applica(caso[0])
		uguale("%s: numeri d'ordine da soli" % caso[0], caso[1], " ".join([1, 2, 3, 11, 22].map(Traduttore.posto)))
	ServizioLingua.applica("it")


func test_aggancio_a_godot() -> void:
	ServizioLingua.applica("en")
	var l: Label = Label.new()
	ok("le etichette passano dal traduttore", str(l.tr("Impostazioni")) == "Settings", str(l.tr("Impostazioni")))
	ok("anche le scritte di piu' righe", str(l.tr("Impostazioni\nIndietro")) == "Settings\nBack", str(l.tr("Impostazioni\nIndietro")))
	ServizioLingua.applica("it")
	ok("tornando all'italiano la scritta resta l'originale", str(l.tr("Impostazioni")) == "Impostazioni" and Traduttore.tr_testo("Impostazioni") == "Impostazioni")
	for caso in [["en", "3.5"], ["fr", "3,5"], ["de", "3,5"], ["es", "3,5"], ["it", "3,5"]]:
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
		if (app["testi"][k] as Array).size() != ServizioLingua.COLONNE.size() or (app["testi"][k] as Array).has(""):
			male.append(str(k))
	for m in app["modelli"]:
		var attesi: Array = segni.search_all(str(m[0])).map(func(x: RegExMatch) -> String: return x.get_string(1))
		attesi.sort()
		for i in range(1, ServizioLingua.COLONNE.size() + 1):
			var suoi: Array = segni.search_all(str(m[i])).map(func(x: RegExMatch) -> String: return x.get_string(1)) if (m as Array).size() == ServizioLingua.COLONNE.size() + 1 else []
			suoi.sort()
			if suoi != attesi:
				male.append("%s [%d]" % [m[0], i])
	ok("ogni scritta dell'app ha una traduzione per lingua con gli stessi valori", male.is_empty(), "; ".join(male.slice(0, 5)))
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
	for codice in ServizioLingua.COLONNE:
		ServizioLingua.applica(codice)
		var livello: String = {"en": "Low", "fr": "Bas", "de": "Niedrig", "es": "Bajo"}[codice]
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
	for codice in ServizioLingua.COLONNE:
		ServizioLingua.applica(codice)
		var errori: Array[String] = []
		for it in EquipaggiamentoUt.EQ_ITEMS:
			var nome: String = Overall.LBL[it["st"]]
			var attesa: String = Traduttore.tr_testo(nome)
			for frase in ["+%d %s" % [int(EquipaggiamentoUt.EQ_PLUS[1]), nome], "%s +%d" % [nome, int(EquipaggiamentoUt.EQ_PLUS[2])], "Bonus a tutta la squadra: %s +3 · Salto +6" % nome]:
				var tradotta: String = Traduttore.tr_testo(frase)
				if (nome != attesa and tradotta.contains(nome)) or not tradotta.contains(attesa):   # «Salto» in spagnolo e' uguale
					errori.append(tradotta)
		for r in EquipaggiamentoUt.EQ_RAR:
			var frase: String = "Scarpini %s: +3 Scatto a tutta la squadra." % str(r[0]).to_lower()
			var rarita: String = str(r[0]).to_lower()
			if Traduttore.tr_testo(rarita) != rarita and Traduttore.tr_testo(frase).contains(rarita):   # «raro» in spagnolo e' uguale
				errori.append(Traduttore.tr_testo(frase))
		for frase in ["+3 · indossato", "+3 · equipaggia", "Pacchetto iniziale"]:
			if Traduttore.tr_testo(frase).contains(frase.split(" ")[-1]):
				errori.append(Traduttore.tr_testo(frase))
		ok("%s: pacchetto iniziale e accessori tradotti" % codice, errori.is_empty(), str(errori.slice(0, 3)))
	ServizioLingua.applica(prima)
