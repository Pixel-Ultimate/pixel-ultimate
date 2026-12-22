extends Collaudo
## Il giro della carriera nell'app: gli slot, la scelta della squadra, la schermata principale, una partita giocata fino alla fine (il risultato entra nella carriera e si salva) e la riapertura dello slot.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


## Il testo di un pulsante; per una scheda a piu' righe, le sue scritte in fila.
func _scritta(b: Button) -> String:
	return b.text if b.text != "" else " · ".join(_testi(b))


## Preme il primo pulsante il cui testo comincia cosi'.
func _premi(radice: Node, inizio: String) -> void:
	# prima i pulsanti con il testo proprio; poi le schede, che hanno le scritte dentro (i pulsanti della colonna hanno anche loro un'etichetta dentro)
	var tutti: Array = radice.find_children("*", "Button", true, false)
	for e in tutti.filter(func(x: Button) -> bool: return x.text != "") + tutti.filter(func(x: Button) -> bool: return x.text == ""):
		if _scritta(e as Button).begins_with(inizio):
			(e as Button).pressed.emit()
			return


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		out.append((e as Label).text)
	return out


func _pulsanti(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Button", true, false):
		out.append(_scritta(e as Button))
	return out


func test_giro_della_carriera() -> void:
	primi_passi_gia_fatti()
	ArchivioCarriera.cartella = "user://prova_carriera_app/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	# slot vuoti
	var slot: Control = _scena("res://app/schermate/carriera_slot.tscn")
	await albero.process_frame
	uguale("tre slot liberi, tre «Nuova carriera»", 3, _pulsanti(slot).filter(func(t: String) -> bool: return t == "Nuova carriera").size())
	_premi(slot, "Nuova carriera")
	Navigazione.annulla()
	await albero.process_frame
	uguale("annullare l'apertura conserva lo slot della carriera", 0, CarrieraApp.slot)
	slot.queue_free()
	# scelta della squadra
	CarrieraApp.slot = 2
	var squadra: Control = _scena("res://app/schermate/carriera_squadra.tscn")
	await albero.process_frame
	ok("si sceglie prima la divisione, maschile o femminile", _pulsanti(squadra).any(func(t: String) -> bool: return t.begins_with("Maschile")) and _pulsanti(squadra).any(func(t: String) -> bool: return t.begins_with("Femminile")))
	_premi(squadra, "Maschile")
	await albero.process_frame
	ok("poi il campionato: Italia, USA, Belgio, Francia, Germania e Regno Unito", ["Campionato italiano", "USA Men’s Club", "Belgio · BUOC", "Francia · Championnat", "Germania · DFV", "Regno Unito · UKU"].all(func(n: String) -> bool: return _pulsanti(squadra).any(func(t: String) -> bool: return t.begins_with(n))), "; ".join(_pulsanti(squadra)))
	_premi(squadra, "Campionato italiano")
	await albero.process_frame
	ok("la Serie A ha i suoi club con la forza", _pulsanti(squadra).any(func(t: String) -> bool: return t.begins_with("BFD La Fotta Offence · ") and t.get_slice(" · ", 1).is_valid_int()), "; ".join(_pulsanti(squadra)))
	ok("per l'Italia c'e' anche la partenza da subentrato", _pulsanti(squadra).has("Subentrato") and _pulsanti(squadra).has("Scegli la squadra"))
	_premi(squadra, "Subentrato")
	await albero.process_frame
	ok("il subentro propone una squadra debole con «Accetta» e «Un’altra squadra»", _pulsanti(squadra).has("Accetta") and _pulsanti(squadra).has("Un’altra squadra"), "; ".join(_pulsanti(squadra)))
	_premi(squadra, "Scegli la squadra")
	await albero.process_frame
	_premi(squadra, "BFD La Fotta Offence")
	await albero.process_frame
	ok("toccando un club si vede la rosa prima di sceglierlo", _testi(squadra).has("Overall") and _testi(squadra).any(func(t: String) -> bool: return t.contains("età media")), "; ".join(_testi(squadra).slice(0, 8)))
	_premi(squadra, "Allena questa squadra")
	await albero.process_frame
	await albero.process_frame
	ok("scelta la squadra si passa all'allenatore con la bozza della carriera", not SchermataCarrieraAllenatore.bozza.is_empty() and SchermataCarrieraAllenatore.bozza["team"] == "BFD La Fotta Offence" and not SchermataCarrieraAllenatore.bozza["relief"], str(SchermataCarrieraAllenatore.bozza))
	squadra.queue_free()
	var allenatore: Control = _scena("res://app/schermate/carriera_allenatore.tscn")
	await albero.process_frame
	ok("la schermata dell'allenatore ha nome, cognome, dodici volti, le cinque difficolta' e «Inizia la carriera»", allenatore.find_children("*", "LineEdit", true, false).size() == 2 and allenatore.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text.begins_with("Volto ")).size() == 12 and ["Facile", "Medio", "Difficile", "Estrema", "Dinamica"].all(func(n: String) -> bool: return _pulsanti(allenatore).has(n)) and _pulsanti(allenatore).has("Inizia la carriera"), "; ".join(_pulsanti(allenatore)))
	(allenatore.find_children("*", "LineEdit", true, false)[0] as LineEdit).text_changed.emit("Gino")
	(allenatore.find_children("*", "LineEdit", true, false)[1] as LineEdit).text_changed.emit("Pilota")
	_premi(allenatore, "Dinamica")
	await albero.process_frame
	ok("la descrizione è chiusa anche per Dinamica", allenatore.find_child("spiegazione_difficolta", true, false) == null)
	(allenatore.find_child("dettagli_difficolta", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("la freccia apre i dettagli del livello selezionato", _testi(allenatore).has(Forza.CAR_DIFF["dyn"]["txt"]))
	_premi(allenatore, "Difficile")
	await albero.process_frame
	ok("scegliere la difficolta' ne mostra la spiegazione", _testi(allenatore).any(func(x: String) -> bool: return x.begins_with("Allenamenti una volta ogni 2 partite")), "; ".join(_testi(allenatore)))
	CarrieraApp.slot = 2
	(allenatore.find_child("dettagli_difficolta", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("chiudere i dettagli conserva la scelta", allenatore.find_child("spiegazione_difficolta", true, false) == null and SchermataCarrieraAllenatore.bozza["diff"] == "hard")
	_premi(allenatore, "Inizia la carriera")
	for i in 300:
		if CarrieraApp.attiva():
			break
		await albero.process_frame
	ok("la carriera nasce con l'allenatore e la difficolta' scelti, nello slot 2", CarrieraApp.attiva() and Allenatore.nome(CarrieraApp.sv) == "Gino Pilota" and CarrieraApp.sv.d["diff"] == "hard" and ArchivioCarriera.esiste(2), Allenatore.nome(CarrieraApp.sv))
	allenatore.queue_free()
	await albero.process_frame
	# inizio e schermata principale
	CarrieraApp.nuova("BFD La Fotta Offence", 2)
	ok("la carriera e' attiva e salvata nello slot 2", CarrieraApp.attiva() and ArchivioCarriera.esiste(2) and not ArchivioCarriera.esiste(1))
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	var t: Array[String] = _testi(casa)
	var prossima: Dictionary = GiroStagione.next_match(CarrieraApp.sv)
	ok("la schermata principale mostra l'avversaria e il pulsante per giocare con casa e difficolta'", t.has(str(prossima["name"])) and t.has("Inizia partita") and t.any(func(x: String) -> bool: return x.begins_with("Contro %s · " % prossima["name"])), "; ".join(t))
	ok("ci sono la classifica con la tua riga e le tre barre", casa.find_child("classifica", true, false) != null and t.has("Classifica provvisoria") and t.has("Tifosi") and t.has("Morale") and t.has("Affiatamento"), "; ".join(t))
	ok("ci sono «Simula», «Questa settimana» e «Consiglio»", ["gioca", "simula", "settimana", "consiglio"].all(func(n: String) -> bool: return casa.find_child(n, true, false) != null))
	var linea: Node = casa.find_child("linea", true, false)
	ok("la linea delle giornate ha l'ultima partita, quella di adesso e la prossima", linea != null and linea.get_child_count() == 3 and _testi(linea)[2].begins_with("Partita 1 di "), str(_testi(linea) if linea != null else []))
	Notizie.alert_add(CarrieraApp.sv, "up", "Una notizia da leggere direttamente nel riepilogo.")
	(casa.find_child("settimana", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("«Questa settimana» mostra il testo della notizia nella stessa finestra", _testi(casa).has("Una notizia da leggere direttamente nel riepilogo.") and casa.find_child("scheda_notizie", true, false) == null)
	var info: Button = casa.find_child("info_affiatamento", true, false) as Button
	ok("il punto interrogativo è nella riga di Affiatamento", info != null and _testi(info.get_parent()).has("Affiatamento"))
	casa.queue_free()
	await albero.process_frame
	# una partita fino alla fine
	PartitaApp.carriera_attiva = true
	var partita: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	ok("la partita e' quella di carriera", partita.carriera and partita.sim.g.my_name == CarrieraApp.sv.team and str(partita.sim.g.match_label).begins_with("Giornata 1"))
	partita.sim.g.score = [float(partita.sim.g.target), 3.0]
	partita.sessione._over()   # la strada vera della fine partita (HOOKS.over): prima il motore, poi l'interfaccia
	await albero.process_frame
	uguale("la partita e' stata registrata: giornata avanti", 1, CarrieraApp.sv.round)
	ok("la fine partita e' quella della carriera, non della partita veloce", partita.sim.g.finish is Dictionary and str(partita.sim.g.finish.get("msg")) != SessioneMotore.MESSAGGIO_PARTITA_VELOCE, str(partita.sim.g.finish))
	ok("il riquadro finale mostra i conti della giornata", _testi(partita).any(func(t: String) -> bool: return t.begins_with("Conti della giornata · ")))
	partita.queue_free()
	await albero.process_frame
	# riapertura dello slot
	var tab: Dictionary = (CarrieraApp.sv.d["tab"] as Dictionary)[CarrieraApp.sv.team]
	CarrieraApp.chiudi()
	var r: Dictionary = CarrieraApp.apri(2)
	ok("lo slot si riapre con la giornata e il risultato di prima", r["ok"] and CarrieraApp.sv.round == 1 and int(CarrieraApp.sv.d["tab"][CarrieraApp.sv.team]["w"]) == int(tab["w"]) and int(tab["w"]) == 1)
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA



func test_programma_automatico_al_ritorno_in_partita() -> void:
	ArchivioCarriera.cartella = "user://prova_auto_in_partita/"
	CarrieraApp.chiudi()
	CarrieraApp.nuova("Portland Rhino Slam!", 1, null, "med")
	var sv: StatoCarriera = CarrieraApp.sv
	Sponsor.sp_choose(sv, 1)
	AllenamentiCarriera.prog_of(sv)["on"] = true
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	uguale("aprendo Partita parte la seduta automatica", 3, sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("tr"))).size())
	var salvata: StatoCarriera = ArchivioCarriera.carica(1)["stato"]
	ok("la seduta di squadra è stata salvata", salvata != null and Js.vero(salvata.d.get("tTeam")))
	var avvisi: int = (sv.d["alerts"] as Array).size()
	casa.call("_mostra")
	await albero.process_frame
	uguale("ridisegnando Partita la stessa seduta non riparte", avvisi, (sv.d["alerts"] as Array).size())
	sv.d["played"] = 1
	sv.d["tTeam"] = false
	for p in sv.squad:
		p["tr"] = false
	casa.call("_mostra")
	await albero.process_frame
	ok("a Medio dopo una partita si allena di nuovo", Js.vero(sv.d.get("tTeam")))
	sv.d["diff"] = "hard"
	sv.d["tTeam"] = false
	for p in sv.squad:
		p["tr"] = false
	casa.call("_mostra")
	await albero.process_frame
	ok("a Difficile dopo una partita aspetta la prossima sessione", not Js.vero(sv.d.get("tTeam")))
	sv.d["played"] = int(Forza.car_diff(sv)["n"])
	casa.call("_mostra")
	await albero.process_frame
	ok("la prossima sessione parte con il programma già acceso", Js.vero(sv.d.get("tTeam")) and sv.squad.any(func(p: Dictionary) -> bool: return Js.vero(p.get("tr"))))
	casa.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func test_rosa_e_decisioni() -> void:
	ArchivioCarriera.cartella = "user://prova_carriera_app/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	fumetti_gia_visti(sv)
	# la schermata principale all'inizio della stagione propone lo sponsor (finche' non si sceglie vale l'equilibrato)
	var casa: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	await albero.process_frame
	ok("a inizio stagione si chiede di scegliere lo sponsor", casa.find_children("sponsor_*", "Button", true, false).size() == 3 and _testi(casa).any(func(t: String) -> bool: return t.contains(" a partita, bonus ")), "; ".join(_testi(casa).slice(0, 8)))
	Sponsor.sp_choose(sv, 1)
	casa.queue_free()
	await albero.process_frame
	# la rosa a carte: una carta per giocatore, e toccandola si apre la scheda con le azioni
	SchermataCarrieraRosa.vista = "carte"
	var carte: Control = _scena("res://app/schermate/carriera_rosa.tscn")
	var quante: Array = []
	for i in 300:
		quante = carte.find_children("carta*", "Button", true, false)
		if quante.size() == sv.squad.size():
			break
		await albero.process_frame
	uguale("nella vista a carte c'e' una carta per giocatore", sv.squad.size(), quante.size())
	var panchina: int = sv.squad.find_custom(func(p: Dictionary) -> bool: return not (sv.d["lineO"] as Array).has(p["full"]))
	var carta_panchina: Control = carte.find_child("carta%d" % panchina, true, false)
	await albero.process_frame
	var elenco_carte := carte.find_child("scorrimento_rosa", true, false) as ScrollContainer
	elenco_carte.scroll_vertical = 80
	var quota_carte := elenco_carte.scroll_vertical
	(carta_panchina.find_child("lineO", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("il cambio ATT mantiene carte e posizione", is_instance_valid(carta_panchina) and elenco_carte == carte.find_child("scorrimento_rosa", true, false) and elenco_carte.scroll_vertical == quota_carte)
	ok("si può aggiungere un ottavo giocatore dalle carte", (sv.d["lineO"] as Array).size() == 8 and _testi(carte).has(TestataRosa.avviso_eccesso(sv)))
	RosaLinee.fix_lines(sv)
	uguale("la selezione resta intera ma la partita schiera sette giocatori", [8, 7], [(sv.d["lineO"] as Array).size(), RosaLinee.match_line(sv, "lineO").size()])
	var primo: int = RosaLinee.by_full(sv, sv.d["lineO"][0])
	var carta_primo: Control = null
	for i in 300:
		carta_primo = carte.find_child("carta%d" % primo, true, false)
		if carta_primo != null and not carta_primo.is_queued_for_deletion():
			break
		await albero.process_frame
	(carta_primo.find_child("lineO", true, false) as Button).pressed.emit()
	ok("tolto il titolare entra il sostituto e sparisce l’avviso", TestataRosa.avviso_eccesso(sv) == "" and (sv.d["lineO"] as Array).has(sv.squad[panchina]["full"]))
	for i in 300:
		quante = carte.find_children("carta*", "Button", true, false)
		if quante.size() == sv.squad.size() and not quante[0].is_queued_for_deletion():
			break
		await albero.process_frame
	(quante[0] as Button).pressed.emit()
	await albero.process_frame
	var scheda: Array[String] = _pulsanti(carte)
	ok("la scheda ha le due linee, riposo, colloquio, cessione e la chiusura", ["ATT", "DIF", "Riposo"].all(func(t: String) -> bool: return scheda.has(t)) and ["Colloquio · ", "Cedi (+"].all(func(t: String) -> bool: return scheda.any(func(s: String) -> bool: return s.begins_with(t))) and carte.find_child("chiudi_scheda", true, false) != null, "; ".join(scheda.slice(-10)))
	ok("Indietro chiude la scheda senza uscire dalla rosa", carte.indietro_android() and not carte.finestra_aperta())
	carte.queue_free()
	await albero.process_frame
	# la rosa in tabella
	SchermataCarrieraRosa.vista = "tabella"
	var rosa: Control = _scena("res://app/schermate/carriera_rosa.tscn")
	var righe: int = 0
	for i in 300:
		righe = _pulsanti(rosa).filter(func(t: String) -> bool: return t == "ATT").size()
		if righe == sv.squad.size():
			break
		await albero.process_frame
	uguale("una riga per giocatore, col pulsante della linea d'attacco", sv.squad.size(), righe)
	await albero.process_frame
	var elenco_tabella := rosa.find_child("scorrimento_rosa", true, false) as ScrollContainer
	elenco_tabella.scroll_vertical = 80
	var quota_tabella := elenco_tabella.scroll_vertical
	_premi(rosa, "DIF")
	await albero.process_frame
	ok("il cambio DIF conserva la tabella e la posizione", elenco_tabella == rosa.find_child("scorrimento_rosa", true, false) and elenco_tabella.scroll_vertical == quota_tabella)
	_premi(rosa, "DIF")
	var cambi: Button = rosa.find_child("cambi_intelligenti", true, false) as Button
	var prima: bool = Js.vero(sv.d.get("autoSub"))
	cambi.pressed.emit()
	await albero.process_frame
	ok("«Cambi intelligenti» si accende e si spegne e la testata riassume le due linee", Js.vero(sv.d.get("autoSub")) != prima and rosa.find_child("riassunto_lineO", true, false) != null and rosa.find_child("riassunto_lineD", true, false) != null)
	_premi(rosa, "Linee consigliate")
	await albero.process_frame
	ok("le linee consigliate chiedono conferma dicendo chi entra e chi esce", _pulsanti(rosa).has("Applica linee") and _testi(rosa).any(func(t: String) -> bool: return t.begins_with("Entrano: ")), "; ".join(_testi(rosa).slice(-6)))
	_premi(rosa, "Annulla")
	SchermataCarrieraRosa.vista = "carte"
	rosa.queue_free()
	await albero.process_frame
	# l'allenamento: una seduta di squadra riesce e si segna
	var allen: Control = _scena("res://app/schermate/carriera_allenamento.tscn")
	await albero.process_frame
	ok("l'allenamento propone gli indirizzi", _pulsanti(allen).any(func(t: String) -> bool: return t.begins_with("Recupero")) and _pulsanti(allen).any(func(t: String) -> bool: return t.begins_with("Lancio") or t.begins_with("Tecnic")), "; ".join(_pulsanti(allen).slice(0, 8)))
	for coppia in [["dif", "scudo"], ["tat", "occhio"], ["rec", "sonno"]]:
		var seduta := allen.find_child("indirizzo_" + coppia[0], true, false)
		var icone := seduta.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is IconaSezione)
		ok("icona allenamento " + coppia[0], icone.size() == 1 and icone[0].nome == coppia[1])
	ok("Tattica indica visione e affiatamento", _testi(allen).has("Visione, affiatamento di squadra"))
	(allen.find_child("indirizzo_dif", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("la stima indica i punti attributo e non avvia la seduta", allen.find_child("conferma_seduta", true, false) != null and _testi(allen).any(func(x: String) -> bool: return x.contains("Punti attributo")) and allen.find_child("energia_squadra", true, false) != null and not Js.vero(sv.d.get("tTeam")))
	ok("la scheda squadra non mostra la lista individuale", allen.find_child("giocatore0", true, false) == null)
	(allen.find_child("linguetta_individuali", true, false) as Button).pressed.emit()
	await albero.process_frame
	(allen.find_child("giocatore0", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("la selezione permette la seduta individuale", allen.find_child("avvia_seduta", true, false) != null and allen.get("_selezionati") == [0])
	var acceso_prima: bool = AllenamentiCarriera.prog_of(sv)["on"]
	(allen.find_child("apri_programma", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("aprire il programma non lo attiva", allen.find_child("programma", true, false) != null and acceso_prima == AllenamentiCarriera.prog_of(sv)["on"] and not Js.vero(sv.d.get("tTeam")))
	(allen.find_child("linguetta_squadra", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("tornando a Squadra la selezione individuale si azzera", allen.get("_selezionati").is_empty() and allen.find_child("indirizzo_tec", true, false) != null)
	allen.set("_scelta", "rec")
	allen.call("_mostra")
	await albero.process_frame
	allen.call("_avvia", sv, CarrieraApp.ctx, allen.call("_opzione", "rec"), false)
	await albero.process_frame
	ok("la seduta di squadra e' fatta e salvata", sv.d.get("tTeam", false) == true and Js.vero(sv.d.get("mor")))
	allen.queue_free()
	await albero.process_frame
	# il club: una struttura si migliora e il costo esce dalla cassa; lo staff si assume
	sv.d["cash"] = 5000
	var club: Control = _scena("res://app/schermate/carriera_club.tscn")
	await albero.process_frame
	ok("il club ha le quattro schede", ["Generale", "Strutture e conti", "Staff", "Bacheca"].all(func(n: String) -> bool: return _pulsanti(club).has(n)), "; ".join(_pulsanti(club)))
	_premi(club, "Staff")
	await albero.process_frame
	ok("la scheda Staff mostra i tre ruoli con «Scegli chi assumere» o «Cambia»", _pulsanti(club).filter(func(t: String) -> bool: return t == "Scegli chi assumere" or t == "Cambia").size() == 3, "; ".join(_pulsanti(club)))
	_premi(club, "Strutture e conti")
	await albero.process_frame
	ok("la scheda Strutture mostra le tre strutture da migliorare", _pulsanti(club).filter(func(t: String) -> bool: return t.begins_with("Migliora")).size() == 3, "; ".join(_pulsanti(club)))
	var cassa1: int = sv.cash
	var costo: int = Economia.fac_cost(sv, "camp")
	(club.find_child("migliora_camp", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("migliorare una struttura passa da una conferma", sv.cash == cassa1 and _pulsanti(club).has("Migliora per %d" % costo) and _pulsanti(club).has("Annulla"), "; ".join(_pulsanti(club)))
	_premi(club, "Migliora per %d" % costo)
	await albero.process_frame
	ok("confermando, la struttura costa crediti e sale di livello", costo > 0 and sv.cash == cassa1 - costo and sv.fac_lv("camp") == 1)
	ok("il programma non si propone prima del massimo", club.find_child("preparazione_club", true, false) == null)
	var impianti: Dictionary = sv.d["fac"]
	sv.d["fac"] = {"camp": 5, "viv": 5, "stad": 5}
	club.call("_mostra")
	await albero.process_frame
	var programma: Button = club.find_child("preparazione_club", true, false)
	ok("il programma e' disponibile a impianti completi", programma != null and not programma.disabled)
	if programma != null and not programma.disabled:
		var prima_programma: int = sv.cash
		programma.pressed.emit()
		await albero.process_frame
		ok("serve conferma per finanziare", _pulsanti(club).has("Finanzia") and sv.cash == prima_programma)
		_premi(club, "Finanzia")
		await albero.process_frame
		ok("programma attivo senza secondo acquisto", Economia.preparazione_attiva(sv) and sv.cash == prima_programma - Economia.costo_preparazione(sv) and club.find_child("preparazione_club", true, false) == null)
	sv.d["fac"] = impianti
	sv.d.erase("preparazioneClub")
	# lo staff: assunzione con conferma e preventivo, poi la rescissione
	_premi(club, "Staff")
	await albero.process_frame
	club.call("_chiedi_assunzione", sv, "fit", 0)
	await albero.process_frame
	ok("l'assunzione passa da una conferma col preventivo", _pulsanti(club).any(func(t: String) -> bool: return t.begins_with("Assumi per")) and club.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Stipendio a stagione"))
	for b in club.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Assumi per"):
			(b as Button).pressed.emit()
			break
	await albero.process_frame
	ok("lo staff e' assunto", sv.staff_lv("fit") >= 1 and _pulsanti(club).has("Rescindi"), "; ".join(_pulsanti(club)))
	_premi(club, "Rescindi")
	await albero.process_frame
	ok("la rescissione chiede conferma", sv.staff_lv("fit") >= 1 and _pulsanti(club).has("Annulla"))
	(club.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Rescindi").back() as Button).pressed.emit()
	await albero.process_frame
	ok("confermando, il ruolo resta vacante", sv.staff_lv("fit") == 0)
	_premi(club, "Generale")
	await albero.process_frame
	ok("Generale mostra saldo, tifosi, reputazione, morale e affiatamento", ["Tifosi", "Reputazione", "Morale", "Affiatamento"].all(func(n: String) -> bool: return club.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == n)))
	(club.find_child("info_soc", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("i conti si aprono sotto il saldo", club.find_child("info_conti", true, false) != null and _testi(club).has("Saldo"))
	(club.find_child("info_soc", true, false) as Button).pressed.emit()
	SchermataCarrieraClub.scheda = "man"
	club.queue_free()
	await albero.process_frame
	# il mercato: giocatori veri, tabelle per categoria e un acquisto con conferma
	sv.d["cash"] = 3000
	sv.d["rep"] = 80
	ok("la carriera ha un mercato di giocatori veri", (sv.d.get("market", []) as Array).size() >= 10)
	var merc: Control = _scena("res://app/schermate/carriera_mercato.tscn")
	var acquistabili: bool = false
	for i in 300:
		acquistabili = _pulsanti(merc).any(func(t: String) -> bool: return t.contains("Acquista"))
		if acquistabili:
			break
		await albero.process_frame
	ok("il mercato mostra le categorie e dei giocatori da acquistare", _pulsanti(merc).any(func(t: String) -> bool: return t.begins_with("Internazionali")) and acquistabili, "; ".join(_pulsanti(merc).slice(0, 8)))
	var rosa0: int = sv.squad.size()
	for k in (sv.d["market"] as Array).size():
		if Mercato.can_sign(sv, sv.d["market"][k]) == "":
			merc.call("_riepilogo", sv, sv.d["market"][k])
			break
	await albero.process_frame
	ok("l'acquisto passa da una conferma", _pulsanti(merc).any(func(t: String) -> bool: return t.begins_with("Acquista per")))
	for b in merc.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Acquista per"):
			(b as Button).pressed.emit()
			break
	await albero.process_frame
	ok("confermando, il giocatore entra in rosa", sv.squad.size() == rosa0 + 1)
	merc.queue_free()
	await albero.process_frame
	# la posta: un avviso con decisione compare e si risolve
	# La simulazione precedente può aver lasciato avvisi propri della rosa e della stagione.
	sv.d["alerts"] = []
	Notizie.alert_add(sv, "off", "Un club offre crediti per un tuo giocatore.", {"full": sv.squad[0]["full"], "act": "unhappy", "seen": false})
	sv.squad[0]["mood"] = 2
	sv.d["alerts"][0]["sh"] = 1   # già mostrato: verifica l’accesso da Questa settimana
	var casa_decisioni: SchermataCarrieraHome = _scena("res://app/schermate/carriera_home.tscn") as SchermataCarrieraHome
	(casa_decisioni.find_child("settimana", true, false) as Button).pressed.emit()
	var posta: Control = casa_decisioni._finestra
	await albero.process_frame
	ok("Questa settimana contiene direttamente le scelte", posta.find_child("scheda_posta", true, false) == null and posta.find_child("risposta_prom", true, false) != null and posta.find_child("risposta_sell", true, false) != null)
	ok("le decisioni restano da leggere finché non rispondi", not Js.vero(sv.d["alerts"][0].get("seen")) and Js.vero(sv.d["alerts"][0].get("sh")))
	(posta.find_child("risposta_prom", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("promettere spazio calma il giocatore", int(sv.squad[0]["mood"]) == 1 and int(sv.squad[0]["prom"]) == 1 and Js.vero(sv.d["alerts"][0].get("done")) and Js.vero(sv.d["alerts"][0].get("seen")))
	var pensionando: Dictionary = sv.squad[1]
	pensionando["ret"] = 1
	Notizie.alert_add(sv, "ret", "Questa sarà la sua ultima stagione.", {"full": pensionando["full"], "act": "stay"})
	var ritiro: Dictionary = sv.d["alerts"][0]
	var saldo: float = sv.cash
	(posta as FinestraPosta)._mostra()
	(posta.find_child("risposta_declina_ritiro", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("rifiutare l’offerta di restare chiude la decisione senza cambiare ritiro e saldo", not Posta.al_open(sv, ritiro) and Js.vero(ritiro["seen"]) and pensionando["ret"] == 1 and sv.cash == saldo and posta.find_child("risposta_declina_ritiro", true, false) == null)
	casa_decisioni.queue_free()
	await albero.process_frame
	# un'emergenza apre la Posta da sola sopra la schermata Partita, una volta
	Notizie.alert_add(sv, "inj", "Un giocatore si è infortunato in allenamento: fuori per 2 giornate.")
	var tips_prima: Variant = sv.d.get("tips")
	var scelte: Dictionary = {"sp": sv.d.get("sp"), "evt": sv.d.get("evt"), "tips": tips_prima}
	sv.d["tips"] = Consigli.TIPS.keys().reduce(func(d: Dictionary, k: String) -> Dictionary:
		d[k] = 1
		return d, {})
	sv.d["evt"] = null
	var casa_p: Control = _scena("res://app/schermate/carriera_home.tscn")
	for i in 3:
		await albero.process_frame
	var aperte: Array = casa_p.get_children().filter(func(c: Node) -> bool: return c is FinestraPosta)
	ok("l’infortunio compare direttamente in Questa settimana", aperte.size() == 1 and _testi(aperte[0]).has("Un giocatore si è infortunato in allenamento: fuori per 2 giornate.") and Js.vero(sv.d["alerts"][0].get("sh")))
	if aperte.size() == 1:
		ok("la notizia mostrata in Questa settimana risulta letta", Posta.posta_unread(sv) == 0)
		(aperte[0] as FinestraPosta).chiudi_posta()
		for i in 3:
			await albero.process_frame
		ok("chiusa, non si riapre", casa_p.get_children().filter(func(c: Node) -> bool: return c is FinestraPosta and not c.is_queued_for_deletion()).is_empty())
	casa_p.queue_free()
	sv.d["evt"] = scelte["evt"]
	sv.d["tips"] = scelte["tips"]
	await albero.process_frame
	# il campionato: le tre classifiche e i risultati
	var camp: Control = _scena("res://app/schermate/carriera_campionato.tscn")
	await albero.process_frame
	ok("il campionato mostra le tre serie, il calendario e le statistiche", _pulsanti(camp).has("Serie A (tua)") != _pulsanti(camp).has("Serie A") and (_pulsanti(camp).has("Serie C") or _pulsanti(camp).has("Serie C (tua)")) and _pulsanti(camp).has("Calendario") and _pulsanti(camp).has("Statistiche"))
	ok("tre posizioni sul podio", camp.find_children("podio_*", "Label", true, false).size() == 3)
	ok("la classifica ha una riga per ogni squadra della serie", (sv.d["mem"][sv.sr] as Array).all(func(n: String) -> bool: return _testi(camp).has(n)) and camp.find_child("mia", true, false) != null)
	ok("in cima ci sono il campionato e la coppa europea, chiusa finche' non ci si qualifica", camp.find_child("competizione_camp", true, false) != null and (camp.find_child("competizione_eu", true, false) as Button).disabled == not Js.vero(sv.d.get("euUnlocked")))
	camp.set("_serie", "B")
	camp.call("_mostra")
	await albero.process_frame
	ok("anche la classifica di un'altra serie si legge", _testi(camp).size() > 20)
	camp.queue_free()
	await albero.process_frame
	# «Simula»: la partita si gioca da sola e la giornata avanza
	var giornata0: int = sv.round
	var casa2: Control = _scena("res://app/schermate/carriera_home.tscn")
	await albero.process_frame
	casa2.call("_simula", sv)
	await albero.process_frame
	ok("simulare una partita fa avanzare la giornata e mostra il risultato", sv.round == giornata0 + 1 and (_testi(casa2).has("Vittoria!") or _testi(casa2).has("Sconfitta")))
	casa2.queue_free()
	await albero.process_frame
	# la vendita passa dal dominio: un giocatore in meno e crediti in piu'
	var n0: int = sv.squad.size()
	var cassa0: int = sv.cash
	ok("la cessione di un giocatore riesce", VitaGiocatori.sell_player(sv, n0 - 1) and sv.squad.size() == n0 - 1 and sv.cash > cassa0)
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


## Blocchi visti su iPad (build 302) mentre l'app si chiudeva: Godot 4.7.2 va in errore se una lambda è l'ultima a tenere vivo il suo script, o se un thread usa gli script mentre li smonta.
func test_chiusura_dell_app() -> void:
	ArchivioCarriera.cartella = "user://prova_chiusura_app/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.nuova("Mooncatchers", 1)
	var contesto: ContestoCarriera = CarrieraApp.ctx
	var anonime: Array[String] = []
	for p: Dictionary in contesto.get_property_list():
		if p["type"] == TYPE_CALLABLE and (contesto.get(p["name"]) as Callable).is_custom():
			anonime.append(p["name"])
	ok("i ganci della carriera sono metodi, non lambda", anonime.is_empty(), ", ".join(anonime))
	ok("i ganci dell'app sono collegati", contesto.salva.is_valid() and contesto.riconoscimento.is_valid() and contesto.stadio_oro.is_valid())
	uguale("il gancio dello Stadio d'Oro risponde come prima", Premi.stadio_acceso(PremiApp.stato()), contesto.stadio_oro.call())
	# si chiude mentre la nuova stagione si calcola: `chiudi` (da Navigazione all'uscita) aspetta il thread
	CarrieraApp.nuova_stagione(albero)
	var compito: int = CarrieraApp._compito_stagione
	ok("la nuova stagione si calcola in un thread", compito >= 0)
	CarrieraApp.chiudi()
	uguale("dopo la chiusura il calcolo è finito", -1, CarrieraApp._compito_stagione)
	for i in 5:
		await albero.process_frame
	ok("chi aspettava la stagione riprende senza riaprire la carriera", not CarrieraApp.attiva() and contesto.salva.is_valid())
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
