extends Collaudo
## Gli slot delle carriere (ArchivioCarriera): salvataggio e riapertura identici, riassunto, indice, controllo della forma, versione futura, recupero da copia e file campione della versione 1.

func area() -> String:
	return "app"


func _carriera() -> StatoCarriera:
	var ctx: ContestoCarriera = ContestoCarriera.new(321)
	return AvvioCarriera.avvia("BFD La Fotta Offence", ctx, {"coach": null})


func _prepara() -> void:
	ArchivioCarriera.cartella = "user://prova_archivio/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)


func _chiudi() -> void:
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArchivioCarriera.percorso_indice()))
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA


func test_salva_e_riapri_identica() -> void:
	_prepara()
	var sv: StatoCarriera = _carriera()
	uguale("salvataggio riuscito", OK, ArchivioCarriera.salva(sv, 2))
	var c: Dictionary = ArchivioCarriera.carica(2)
	ok("la carriera si riapre", c["ok"] and c["avviso"] == "", str(c["errore"]))
	var prima: Dictionary = sv.a_dizionario()
	prima.erase("savedAt")
	var dopo: Dictionary = (c["stato"] as StatoCarriera).a_dizionario()
	dopo.erase("savedAt")
	uguale("lo stato riaperto e' identico a quello salvato", "", Riferimenti.prima_differenza(dopo, prima))
	uguale("lo slot e' ricordato", 2, (c["stato"] as StatoCarriera).int0("slot"))
	_chiudi()


func test_elenco_e_indice() -> void:
	_prepara()
	var sv: StatoCarriera = _carriera()
	ArchivioCarriera.salva(sv, 1)
	var el: Array = ArchivioCarriera.elenco()
	ok("tre slot, il primo pieno e gli altri vuoti", el.size() == 3 and el[0].get("team") == sv.team and el[1].is_empty() and el[2].is_empty())
	uguale("riassunto: stagione e giornata", [sv.season, sv.round], [el[0]["season"], el[0]["round"]])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArchivioCarriera.percorso_indice()))
	ok("senza indice il riassunto si ricostruisce dalle carriere", ArchivioCarriera.elenco()[0].get("team") == sv.team)
	ArchivioCarriera.elimina(1)
	ok("eliminato lo slot, torna vuoto", ArchivioCarriera.elenco()[0].is_empty() and not ArchivioCarriera.esiste(1))
	uguale("uno slot fuori misura si rifiuta", ERR_PARAMETER_RANGE_ERROR, ArchivioCarriera.salva(sv, 4))
	_chiudi()


func test_forma_non_valida_e_recupero() -> void:
	_prepara()
	var sv: StatoCarriera = _carriera()
	ArchivioCarriera.salva(sv, 1)
	var rotta: StatoCarriera = StatoCarriera.da_dizionario(sv.a_dizionario())
	rotta.d["squad"] = []
	Salvataggi.scrivi(ArchivioCarriera.TIPO, ArchivioCarriera.percorso(3), rotta.d, StatoCarriera.SALVATAGGIO_V, "", true)
	var c: Dictionary = ArchivioCarriera.carica(3)
	ok("una carriera senza rosa non si apre", not c["ok"] and c["errore"] != "")
	# file principale troncato: si recupera la copia
	ArchivioCarriera.salva(sv, 1)
	var f: FileAccess = FileAccess.open(ArchivioCarriera.percorso(1), FileAccess.WRITE)
	f.store_string('{"formato": "pixel-ultimate", "tipo": "carr')
	f.close()
	var r: Dictionary = ArchivioCarriera.carica(1)
	ok("principale troncato: si usa la copia e si avvisa", r["ok"] and r["avviso"] != "")
	_chiudi()


func test_versione_futura() -> void:
	_prepara()
	var sv: StatoCarriera = _carriera()
	Salvataggi.scrivi(ArchivioCarriera.TIPO, ArchivioCarriera.percorso(1), sv.d, StatoCarriera.SALVATAGGIO_V + 1, "", true)
	var c: Dictionary = ArchivioCarriera.carica(1)
	ok("un formato piu' recente non si apre e si dice chiaro", not c["ok"] and c["futuro"] and c["errore"] != "")
	_chiudi()


## Il file campione della versione 1 (tests/salvataggi/fixture/v1/carriera.json) si legge sempre: se il formato cambia senza migrazione, qui si rompe.
func test_file_campione_v1() -> void:
	ArchivioCarriera.cartella = "res://tests/salvataggi/fixture/v1/"
	var c: Dictionary = ArchivioCarriera.carica(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
	ok("il campione v1 si apre", c["ok"], str(c["errore"]))
	if c["ok"]:
		var sv: StatoCarriera = c["stato"]
		ok("campione v1: squadra, stagione e rosa", sv.team != "" and sv.season >= 1 and sv.squad.size() >= 7)


func test_riassunto_trofei_mondo() -> void:
	var sv: StatoCarriera = _carriera()
	sv.d["troph"] = {"A": 1, "eu": 2, "U": 1, "UW": 1, "UM": 1, "DE.L1": 1, "IM.A": 2, "promo": 4, "aw": 5, "b7": 6, "chal": 3}
	uguale("riassunto conta tutti i titoli di campionato e coppa di ogni lega", 9, ArchivioCarriera.riassunto(sv)["cups"])
