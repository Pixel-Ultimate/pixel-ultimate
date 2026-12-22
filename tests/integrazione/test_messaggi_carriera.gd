extends Collaudo
## I messaggi che la Carriera scrive davvero (Posta, notizie di mercato, premi): nelle altre lingue nessuno deve restare in italiano, intero o a meta'.
## Piu' il consiglio dell'analista prima del derby, che nasce aprendo la schermata Partita.

const LINGUE: Array[String] = ServizioLingua.COLONNE
## Parole che in un messaggio tradotto non possono comparire (non stanno nei nomi dei club ne' dei giocatori del campione). «Firma» e' anche spagnolo.
const ITALIANO: String = "(?i)\\b(della|delle|degli|gli|che|sono|squadra|squadre|partita|partite|stagione|giornata|giocatori|mete|anni|lascia|lasciano|contro|dalla|nella|alla|crediti|rosa|firma|rivale|posto|posti|hanno|altri|senza|acquisti|scambi|svincolati|più)\\b"


func area() -> String:
	return "carriera"


func livello() -> String:
	return "pr"


func _raccogli(dove: Variant, in_qui: Dictionary) -> void:
	if dove is String:
		in_qui[dove] = true
	elif dove is Array:
		for x in dove:
			_raccogli(x, in_qui)
	elif dove is Dictionary:
		for k in ["txt", "mv", "data"]:
			if (dove as Dictionary).has(k):
				_raccogli(dove[k], in_qui)


func _non_tradotti(testi: Dictionary) -> Array[String]:
	var male: Array[String] = []
	var prima: String = Traduttore.lingua
	for l in LINGUE:
		var italiano: RegEx = RegEx.create_from_string(ITALIANO.replace("firma|", "") if l == "es" else ITALIANO)
		ServizioLingua.applica(l)
		for t: String in testi:
			var suo: String = Traduttore.tr_testo(t)
			if italiano.search(suo) != null:
				male.append("%s: %s" % [l, suo])
	ServizioLingua.applica(prima)
	return male


## Un cognome che e' anche una parola del dizionario («Conti», «Grandi») non va tradotto.
func _nomi_tradotti(testo: String, nomi: Array) -> Array[String]:
	var male: Array[String] = []
	var prima: String = Traduttore.lingua
	for l in LINGUE:
		ServizioLingua.applica(l)
		var suo: String = Traduttore.tr_testo(testo)
		if not nomi.all(func(n: String) -> bool: return suo.contains(n)):
			male.append("%s: %s" % [l, suo])
	ServizioLingua.applica(prima)
	return male


## Una stagione simulata piu' i casi che in una stagione non capitano sempre.
func test_messaggi_tradotti() -> void:
	var ctx: ContestoCarriera = ContestoCarriera.new(3)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia("Mooncatchers", ctx, {"coach": null})
	Sponsor.sp_choose(sv, 1)
	var testi: Dictionary = {}
	for i in 60:
		if GiroStagione.next_match(sv) == null or PartitaCarriera.simula(sv, ctx).is_empty():
			break
		_raccogli(sv.d["alerts"], testi)
	ok("la stagione simulata ha scritto i suoi messaggi", testi.size() > 10, str(testi.size()))
	# contratti: uno, due, sei e otto giocatori in scadenza
	for n in [1, 2, 6, 8]:
		for p in sv.squad:
			p["ctr"] = 3
		for p in sv.squad.slice(0, n):
			p["ctr"] = 1
		for ultime in [false, true]:
			Contratti.avvisa(sv, ultime)
	# mercato delle altre squadre: ogni operazione, con e senza la tua serie
	var o: Dictionary = sv.squad[0]
	var mie: Array = sv.d["mem"][sv.sr]
	for club in [mie[0], "Club lontano"]:
		MercatoIA.ai_market_news(sv, [{"k": "buy", "o": o, "a": "Club Uno", "b": club, "fee": 40, "ov": 9.0}, {"k": "swap", "o": o, "x": sv.squad[1], "a": "Club Uno", "b": club, "ov": 8.0},
			{"k": "est", "o": o, "fc": "Club Due", "b": club, "fee": 30, "ov": 7.0}, {"k": "fa", "o": o, "b": club, "ov": 6.0}, {"k": "fa", "o": o, "b": club, "ov": 5.0}])
	Notizie.alert_add(sv, "mood", "%s: «%s» %s: «%s»" % ["Conti", Litigi.FRASI_CRITICO[0], "Grandi", Litigi.FRASI_CRITICO[1]])
	ProgressioneClub.goals_assign(sv)
	_raccogli(sv.d["alerts"], testi)
	for k in Economia.FAC:
		testi["Hai 130 crediti: %s al livello 2 costa 60. %s." % [Economia.FAC[k][0], Economia.FAC[k][1]]] = true
	var male: Array[String] = _non_tradotti(testi)
	male.append_array(_nomi_tradotti("Conti: «%s» Grandi: «%s»" % Litigi.FRASI_CRITICO, ["Conti", "Grandi"]))
	male.append_array(_nomi_tradotti("Coach Conti", ["Conti"]))
	ok("%d messaggi della Carriera tradotti in tutte le lingue, con i nomi lasciati come sono" % testi.size(), male.is_empty(), "%d: %s" % [male.size(), " | ".join(male.slice(0, 4))])


func test_consiglio_dell_analista() -> void:
	var cartella: String = ArchivioCarriera.cartella
	ArchivioCarriera.cartella = "user://prova_messaggi_carriera/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1, null, "med")
	var sv: StatoCarriera = CarrieraApp.sv
	Sponsor.sp_choose(sv, 1)
	sv.d["staff"] = {"fit": 0, "fis": 0, "ana": Staff.STAFF_MAX}
	sv.d["riv"] = GiroStagione.next_match(sv)["name"]
	for volta in 2:
		var casa: Control = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate() as Control
		albero.root.add_child(casa)
		await albero.process_frame
		casa.queue_free()
		await albero.process_frame
	var consigli: Array = (sv.d["alerts"] as Array).filter(func(a: Dictionary) -> bool: return a["k"] == "staff" and str(a["txt"]).begins_with("Contro %s prova " % sv.d["riv"]))
	uguale("prima del derby l'analista scrive il consiglio, una volta sola", 1, consigli.size())
	var testi: Dictionary = {}
	_raccogli(consigli, testi)
	var male: Array[String] = _non_tradotti(testi)
	ok("ed e' tradotto", male.is_empty(), " | ".join(male))
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = cartella
