extends Collaudo
## La nuova stagione calcolata in un thread (CarrieraApp.nuova_stagione): da' lo stesso identico risultato del calcolo sul thread principale (stesso seme, stesse estrazioni),
## il velo d'attesa si chiude, il gancio di salvataggio torna acceso e il salvataggio, a calcolo finito, produce un file valido.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _fine_stagione(nome: String, seme: int) -> Array:
	var ctx: ContestoCarriera = ContestoCarriera.new(seme)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia(nome, ctx, {"coach": null})
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 90:
		if PartitaCarriera.simula(sv, ctx).is_empty():
			break
		n += 1
	if Eucf.eu_before_new_season(sv):
		Eucf.open_season_europe(sv, ctx)
		n = 0
		while GiroStagione.next_match(sv) != null and n < 12:
			if PartitaCarriera.simula(sv, ctx).is_empty():
				break
			n += 1
	for k in ["job", "trade"]:
		if sv.d.get(k) is Dictionary:
			LegaIncrociata.answer(sv, ctx, k, false)
	return [sv, ctx]


func test_thread_uguale_al_thread_principale() -> void:
	ArchivioCarriera.cartella = "user://prova_nuova_stagione/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	for nome in ["BFD La Fotta Offence", "New York PoNY"]:
		var a: Array = _fine_stagione(nome, 21)
		var b: Array = _fine_stagione(nome, 21)
		var sincrona: bool = GiroStagione.new_season(a[0], a[1])
		CarrieraApp.chiudi()
		CarrieraApp.sv = b[0]
		CarrieraApp.ctx = b[1]
		CarrieraApp.ctx.salva = Callable(CarrieraApp, "salva")
		CarrieraApp.slot = 1
		var gancio: Callable = CarrieraApp.ctx.salva
		var in_thread: bool = await CarrieraApp.nuova_stagione(albero)
		ok("%s: la nuova stagione in thread parte come quella sincrona" % nome, sincrona and in_thread and (b[0] as StatoCarriera).season == 2 and (b[0] as StatoCarriera).event == "camp")
		ok("%s: stesso stato, bit per bit, dopo il thread" % nome, JSON.stringify((a[0] as StatoCarriera).a_dizionario()).hash() == JSON.stringify((b[0] as StatoCarriera).a_dizionario()).hash())
		ok("%s: il gancio di salvataggio torna acceso" % nome, (b[1] as ContestoCarriera).salva == gancio)
		ok("%s: il velo d'attesa e' chiuso" % nome, albero.root.get_node_or_null("velo_attesa") == null or (albero.root.get_node("velo_attesa") as Node).is_queued_for_deletion())
		CarrieraApp.salva()
		ok("%s: il salvataggio dopo il thread riesce" % nome, CarrieraApp.errore_salvataggio == OK)


func test_pulizia() -> void:
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	var residui: int = 0   # si controlla PRIMA di tornare alla cartella vera: altrimenti si guarderebbero i salvataggi del giocatore
	for s in range(1, ArchivioCarriera.SLOT + 1):
		if ArchivioCarriera.esiste(s):
			residui += 1
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
	ok("cartella di prova ripulita: nessuno slot rimasto", residui == 0, "%d slot rimasti" % residui)
