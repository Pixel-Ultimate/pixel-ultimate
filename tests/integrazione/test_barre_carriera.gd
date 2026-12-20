extends Collaudo
## La barra in alto e la colonna della carriera: le sei sezioni su ogni schermata con quella corrente accesa, il saldo che segue le spese, i segnalini come nella web e il menu.

const SEZIONI: Array[String] = ["home", "roster", "train", "market", "event", "club"]


func area() -> String:
	return "carriera"


func livello() -> String:
	return "pr"


func test_barre() -> void:
	ArchivioCarriera.cartella = "user://prova_barre/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	fumetti_gia_visti(sv)
	Sponsor.sp_choose(sv, 1)
	var male: Array[String] = []
	for sezione in SEZIONI:
		var sc: GuscioCarriera = (load(BarreCarriera.scena(sezione)) as PackedScene).instantiate() as GuscioCarriera
		albero.root.add_child(sc)
		await albero.process_frame
		await albero.process_frame
		var colonne: Array = sc.find_children("colonna", "PanelContainer", true, false)
		var accese: Array = BarreCarriera.SEZIONI.filter(func(x: Array) -> bool: return sc.sezione == x[0])
		if colonne.size() != 1 or sc.sezione != sezione or accese.size() != 1 or sc.find_children("sez_*", "Button", true, false).size() != 6 or sc.find_children("barra", "PanelContainer", true, false).size() != 1:
			male.append(str(sezione))
		sc.queue_free()
		await albero.process_frame
	ok("ogni sezione ha la barra, la colonna con sei pulsanti e se stessa accesa", male.is_empty(), str(male))
	var casa: GuscioCarriera = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate() as GuscioCarriera
	albero.root.add_child(casa)
	await albero.process_frame
	await albero.process_frame
	sv.d["mkN"] = 3
	sv.d.erase("mkSeen")
	ok("il mercato appena rinnovato ha «NEW»", BarreCarriera.segnalino(sv, "market") == ["NEW", TemaPixel.GOOD])
	sv.d["mkSeen"] = sv.d.get("mkN")
	ok("dopo averlo guardato no", BarreCarriera.segnalino(sv, "market").is_empty())
	ok("con le linee complete la squadra non ha segnalini", BarreCarriera.segnalino(sv, "roster").is_empty())
	(sv.d["lineO"] as Array).pop_back()
	ok("con una linea incompleta ha «!»", BarreCarriera.segnalino(sv, "roster") == ["!", TemaPixel.BAD_TESTO])
	sv.d["cash"] = 4321
	casa.aggiorna_barre()
	await albero.process_frame
	var cassa: Label = casa.find_child("cassa", true, false).get_child(0) as Label
	ok("il saldo in alto segue le spese", cassa.text.begins_with("4321"), cassa.text)
	(casa.find_child("menu", true, false) as Button).pressed.emit()
	await albero.process_frame
	var voci: Array = casa.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	ok("il menu ha Guida, Impostazioni e Menu principale", ["Guida", "Impostazioni", "Menu principale"].all(func(v: String) -> bool: return voci.has(v)), str(voci))
	ok("le Opzioni non sono piu' una voce a parte: stanno nelle Impostazioni", not voci.has("Opzioni"), str(voci))
	casa.queue_free()
	await albero.process_frame
	var prima: Dictionary = Layout.forzati
	Layout.forzati = {"left": 40, "top": 0, "right": 0, "bottom": 0}   # il ritaglio dello schermo a sinistra
	var specchio: GuscioCarriera = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate() as GuscioCarriera
	albero.root.add_child(specchio)
	await albero.process_frame
	await albero.process_frame
	var lato: Control = specchio.find_child("colonna", true, false) as Control
	ok("col ritaglio a sinistra la colonna passa a destra", lato.get_index() == lato.get_parent().get_child_count() - 1 and lato.global_position.x > specchio.size.x / 2.0, str(lato.global_position))
	Layout.forzati = prima
	specchio.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
