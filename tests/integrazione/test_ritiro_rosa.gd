extends Collaudo
## In Squadra chi ha annunciato che questa e' la sua ultima stagione ha una scritta chiara, come «Contratto in scadenza»: nella lista, in una legenda in testata
## e sulle carte («ULT» con la spiegazione al tocco). Chi non si ritira non ne ha.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		out.append((e as Label).text)
	return out


func _scena(vista: String) -> Control:
	SchermataCarrieraRosa.vista = vista
	var radice: Control = (load("res://app/schermate/carriera_rosa.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _attendi(radice: Control, quanti: int) -> void:
	for i in 300:
		if radice.find_children("ATT", "Button", true, false).size() + radice.find_children("carta*", "Button", true, false).size() >= quanti:
			break
		await albero.process_frame
	await albero.process_frame


func test_ritiro_in_squadra() -> void:
	primi_passi_gia_fatti()
	ArchivioCarriera.cartella = "user://prova_ritiro_rosa/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	fumetti_gia_visti(sv)
	for p in sv.squad:
		p["ret"] = 0
		p["ctr"] = 3   # nessun contratto in scadenza: la legenda del contratto non deve coprire quella del ritiro
		p["inj"] = 0
	ok("la regola: chi non ha annunciato il ritiro no", not Contratti.ultima_stagione(sv.squad[0]))
	sv.squad[0]["ret"] = 1
	ok("la regola: chi ha annunciato il ritiro si", Contratti.ultima_stagione(sv.squad[0]))

	var lista: Control = _scena("tabella")
	await _attendi(lista, sv.squad.size())
	var scritte: Array[String] = _testi(lista)
	uguale("una riga della lista e la legenda dicono «Ultima stagione»", 2, scritte.filter(func(t: String) -> bool: return t == "Ultima stagione").size())
	ok("la legenda in testata spiega «ULT»", scritte.has("ULT") and scritte.filter(func(x: String) -> bool: return x == "Ultima stagione").size() == 2, "; ".join(scritte.slice(0, 14)))
	ok("senza contratti in scadenza non c'e' la legenda del contratto", not scritte.has("Contratto in scadenza"))
	lista.queue_free()
	await albero.process_frame

	sv.squad[0]["inj"] = 2
	var con_infortunio: Control = _scena("tabella")
	await _attendi(con_infortunio, sv.squad.size())
	uguale("un infortunio ha la precedenza sulla riga del giocatore (resta la sola legenda)", 1, _testi(con_infortunio).filter(func(t: String) -> bool: return t == "Ultima stagione").size())
	con_infortunio.queue_free()
	await albero.process_frame
	sv.squad[0]["inj"] = 0

	var carte: Control = _scena("carte")
	await _attendi(carte, sv.squad.size())
	var con_ult: Array = carte.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "ULT")
	uguale("sulle carte «ULT» compare una volta (e una nella legenda)", 2, con_ult.size())
	var spiegata: bool = false
	for b in carte.find_children("carta*", "Button", true, false):
		if (b as Button).tooltip_text.contains(Traduttore.tr_testo("Ultima stagione: si ritira a fine stagione")):
			spiegata = true
	ok("al tocco la carta spiega il ritiro", spiegata)
	carte.queue_free()
	await albero.process_frame

	sv.squad[0]["ret"] = 0
	var nessuno: Control = _scena("tabella")
	await _attendi(nessuno, sv.squad.size())
	var senza: Array[String] = _testi(nessuno)
	ok("se nessuno si ritira, niente scritte di ritiro", not senza.has("Ultima stagione") and not senza.has("ULT"))
	nessuno.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
