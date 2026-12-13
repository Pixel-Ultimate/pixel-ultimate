extends Collaudo
## Nella scheda del giocatore: le tre parti, il confronto, indirizzo di sviluppo e osservazione, soprannome, priorita' di allenamento (al massimo tre), premi e storico.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_scheda() -> void:
	ArchivioCarriera.cartella = "user://prova_scheda_azioni/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	sv.squad[0]["hist"] = [[1, 60], [2, 64]]
	sv.squad[0]["ti"] = 1
	var s: SchermataCarrieraRosa = (load("res://app/schermate/carriera_rosa.tscn") as PackedScene).instantiate() as SchermataCarrieraRosa
	albero.root.add_child(s)
	await albero.process_frame
	s._scheda(sv, 0)
	await albero.process_frame
	var menu: OptionButton = s.find_child("confronta", true, false) as OptionButton
	ok("la scheda si apre sugli attributi, con il confronto vuoto (solo app: «Nessuno»)", menu != null and menu.selected == 0 and s.find_child("confronto", true, false) == null)
	var cedi: Node = s.find_child("cedi", true, false)
	var linguetta: Node = s.find_child("linguetta_att", true, false)
	ok("le azioni stanno in cima, prima delle linguette", cedi != null and linguetta != null and cedi.get_parent().get_index() < linguetta.get_parent().get_index())
	menu.item_selected.emit(1)
	await albero.process_frame
	ok("scelto un compagno il confronto compare", (s.find_child("confronta", true, false) as OptionButton).selected == 1 and s.find_child("confronto", true, false) != null)
	(s.find_child("confronta", true, false) as OptionButton).item_selected.emit(0)
	await albero.process_frame
	ok("e con «Nessuno» sparisce di nuovo", s.find_child("confronto", true, false) == null)
	(s.find_child("linguetta_pre", true, false) as Button).pressed.emit()
	await albero.process_frame
	var prestazioni: Array = s.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	ok("le prestazioni mostrano i premi e l'umore", prestazioni.has("Titoli ×1") and prestazioni.has("Umore") and prestazioni.has("Condizione e contratto"))
	sv.squad[0]["sk"] = 1
	sv.d["cash"] = 5000
	(s.find_child("linguetta_svi", true, false) as Button).pressed.emit()
	await albero.process_frame
	var cassa: int = sv.cash
	(s.find_child("spec_reg", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("l'indirizzo di sviluppo si sceglie e si paga", sv.squad[0]["spec"] == "reg" and sv.cash < cassa)
	(s.find_child("osserva", true, false) as Button).pressed.emit()
	await albero.process_frame
	uguale("l'osservazione fa conoscere meglio il giocatore", 2, int(sv.squad[0]["sk"]))
	var rapporto: Array = RapportoGiocatore.righe_osservatore(sv, sv.squad[0])
	ok("alla seconda osservazione ci sono forze e debolezze", str(rapporto[0]).begins_with("Punti di forza: ") and str(rapporto[1]).begins_with("Punti deboli: "), str(rapporto))
	var scritte: Array = s.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	ok("lo sviluppo mostra lo storico", scritte.has("S2 64"), str(scritte.slice(-8)))
	ok("la priorità si gestisce da Allena", s.find_child("priorita", true, false) == null)
	var allenamento: Control = load("res://app/schermate/carriera_allenamento.tscn").instantiate()
	albero.root.add_child(allenamento)
	await albero.process_frame
	(allenamento.find_child("linguetta_individuali", true, false) as Button).pressed.emit()
	await albero.process_frame
	for i in 4:
		var riga: Node = allenamento.find_child("giocatore%d" % i, true, false)
		(riga.find_child("priorita", true, false) as Button).pressed.emit()
		await albero.process_frame
	uguale("le priorità sono al massimo tre", 3, sv.squad.filter(func(q: Dictionary) -> bool: return Js.vero(q.get("pri"))).size())
	var riga_prima: Node = allenamento.find_child("giocatore0", true, false)
	(riga_prima.find_child("priorita", true, false) as Button).pressed.emit()
	ok("si può togliere la priorità dalla stella", not Js.vero(sv.squad[0]["pri"]))
	allenamento.queue_free()
	await albero.process_frame
	s._soprannome(sv, 0)
	await albero.process_frame
	(s.find_child("campo_soprannome", true, false) as LineEdit).text = "Razzo!<>"
	(s.find_child("ok_soprannome", true, false) as Button).pressed.emit()
	await albero.process_frame
	uguale("il soprannome si salva ripulito", "Razzo", str(sv.squad[0]["nick"]))
	s.queue_free()
	await albero.process_frame
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
