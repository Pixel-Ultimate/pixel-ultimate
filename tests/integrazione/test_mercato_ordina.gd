extends Collaudo
## «Solo chi posso prendere» e «Ordina per» del Mercato (PWA: mkOnly e mkSort).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_filtro_e_ordine() -> void:
	ArchivioCarriera.cartella = "user://prova_mercato_ordina/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	PartitaCarriera.simula(sv, CarrieraApp.ctx)
	SchermataCarrieraMercato.ordine = "def"
	SchermataCarrieraMercato.solo_possibili = false
	var s: SchermataCarrieraMercato = (load("res://app/schermate/carriera_mercato.tscn") as PackedScene).instantiate() as SchermataCarrieraMercato
	albero.root.add_child(s)
	await albero.process_frame
	var mercato: Array = sv.d.get("market", [])
	ok("c'e' un mercato da provare", mercato.size() > 3, str(mercato.size()))
	uguale("senza scelte si vedono tutti, nell'ordine del mercato", range(mercato.size()), s.righe(sv, mercato))
	SchermataCarrieraMercato.ordine = "price"
	var prezzi: Array = s.righe(sv, mercato).map(func(i: int) -> int: return int(mercato[i]["price"]))
	var attesi: Array = prezzi.duplicate()
	attesi.sort()
	uguale("per prezzo dal meno caro", attesi, prezzi)
	SchermataCarrieraMercato.ordine = "ovr"
	var forze: Array = s.righe(sv, mercato).map(func(i: int) -> float: return Overall.ovr_x(mercato[i]["o"]))
	ok("per Overall dal piu' forte", range(1, forze.size()).all(func(k: int) -> bool: return forze[k - 1] >= forze[k]), str(forze))
	sv.cash = 0
	SchermataCarrieraMercato.solo_possibili = true
	ok("senza soldi resta solo chi si puo' prendere", s.righe(sv, mercato).all(func(i: int) -> bool: return Mercato.can_sign(sv, mercato[i]) == ""))
	var menu: Tendina = s.find_child("ordina", true, false) as Tendina
	ok("l'ordine si sceglie da un menu del gioco, con tutte le chiavi", menu != null and menu.item_count == SchermataCarrieraMercato.ORDINI.size())
	for i in menu.item_count:
		if menu.get_item_metadata(i) == "age":
			menu.item_selected.emit(i)
			break
	await albero.process_frame
	uguale("la scelta resta", "age", SchermataCarrieraMercato.ordine)
	SchermataCarrieraMercato.ordine = "def"
	SchermataCarrieraMercato.solo_possibili = false
	var spunta: Button = s.find_child("solo_possibili", true, false) as Button
	spunta.pressed.emit()
	await albero.process_frame
	ok("la casella «Solo chi posso prendere» si accende", SchermataCarrieraMercato.solo_possibili)
	(s.find_child("solo_possibili", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("e si spegne", not SchermataCarrieraMercato.solo_possibili)
	(s.find_child("dettagli", true, false) as Button).pressed.emit()
	await albero.process_frame
	var scheda: FinestraGiocatore = s.find_child("scheda_mercato", true, false) as FinestraGiocatore
	ok("«Dettagli» apre una scheda con il rapporto e l’osservazione", scheda != null and scheda.find_child("rapporto_mercato", true, false) != null and scheda.find_child("osserva", true, false) != null)
	var rapporto := scheda.find_child("rapporto_mercato", true, false) as Control
	var attributi := scheda.find_child("attributi_mercato", true, false) as Control
	ok("all'apertura si legge il rapporto", rapporto.visible and not attributi.visible)
	(scheda.find_child("mostra_attributi", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("gli attributi hanno una pagina dedicata", attributi.visible and not rapporto.visible)
	(scheda.find_child("mostra_rapporto", true, false) as Button).pressed.emit()
	ok("si può tornare al rapporto", rapporto.visible and not attributi.visible)
	(scheda.find_child("chiudi_scheda", true, false) as Button).pressed.emit()
	ok("chiudendo la scheda resta visibile la carta in mercato", not s.finestra_aperta() and s.find_child("dettagli", true, false) != null)
	s.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
