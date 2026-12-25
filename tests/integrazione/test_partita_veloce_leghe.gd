extends Collaudo
## La partita veloce con le squadre di tutti i campionati (PWA: qLgs, qDivAll, qRoster): la schermata si apre, cambia divisione e campionato, e ogni campionato offre club con una rosa valida.
## Non confronta con la PWA (le rose sono provate da test_rose_leghe e test_rose_club): controlla l'incastro della schermata.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _pulsanti(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Button", true, false):
		out.append((e as Button).text)
	return out


func _premi(radice: Node, testo: String) -> void:
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text == testo or e.name == testo:
			(e as Button).pressed.emit()
			return


func _squadre(radice: Node) -> Array:
	return radice.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b.has_meta("club")).map(func(b: Node) -> String: return b.get_meta("club"))


func _attendi_squadre(sc: Control) -> void:
	var gioca: Button = sc.find_child("gioca", true, false) as Button
	for i in 300:
		if not gioca.disabled:
			return
		await albero.process_frame


func test_schermata_e_rose() -> void:
	SchermataPartitaVeloce.scelte = {"div": "", "a": "", "b": "", "d": 0, "len": 7, "s": 1}
	var sc: Control = (load("res://app/schermate/partita_veloce.tscn") as PackedScene).instantiate() as Control
	albero.root.add_child(sc)
	ok("nessun duello in Partita veloce", not _pulsanti(sc).has("1vs1 Wi-Fi"))
	await _attendi_squadre(sc)
	ok("si parte con Grem contro un'altra squadra italiana, e attacca l'avversaria", SchermataPartitaVeloce.scelte["a"] == "Grem" and SchermataPartitaVeloce.lega_di(SchermataPartitaVeloce.scelte["b"]) == "IT" and SchermataPartitaVeloce.scelte["s"] == 1, str(SchermataPartitaVeloce.scelte))
	var squadra: Node = sc.find_child("scegli_a", true, false)
	var gioca: Button = sc.find_child("gioca", true, false) as Button
	var veloce: SchermataPartitaVeloce = sc as SchermataPartitaVeloce
	var scelte: Dictionary = SchermataPartitaVeloce.scelte
	ok("le rose pronte corrispondono alla generazione richiesta dalla partita", veloce._rosa_a == SchermataPartitaVeloce.rosa(scelte["a"], 9) and veloce._rosa_b == SchermataPartitaVeloce.rosa(scelte["b"], 7))
	for lato in ["a", "b"]:
		var colori: Control = sc.find_child("divisa_" + lato, true, false)
		var riquadro: Control = colori.get_parent().get_parent()
		ok("colori divisa contenuti " + lato, riquadro.get_global_rect().encloses(colori.get_global_rect()))
		_premi(sc, "rosa_" + lato)
		await albero.process_frame
		var popup: Node = sc.find_child("anteprima_rosa", true, false)
		ok("anteprima consultabile " + lato, popup != null and not _pulsanti(popup).has("Allena questa squadra") and not _pulsanti(popup).has("☆ Segna come squadra del cuore"))
		if popup != null:
			var r: Array = veloce._rosa_a if lato == "a" else veloce._rosa_b
			var grid: GridContainer = popup.find_children("*", "GridContainer", true, false)[0]
			ok("rosa completa " + lato, grid.get_child_count() == 4 + 4 * r.size())
			_premi(popup, "Chiudi")
			await albero.process_frame
	_premi(sc, "d_1")
	_premi(sc, "len_9")
	_premi(sc, "s_0")
	uguale("le opzioni aggiornano la configurazione", [1, 9, 0], [SchermataPartitaVeloce.scelte["d"], SchermataPartitaVeloce.scelte["len"], SchermataPartitaVeloce.scelte["s"]])
	ok("cambiare un'opzione mantiene le squadre già visibili e Gioca disponibile", is_same(squadra, sc.find_child("scegli_a", true, false)) and not gioca.disabled)
	var prima: String = SchermataPartitaVeloce.scelte["b"]
	_premi(sc, "scambia")
	uguale("lo scambio inverte le due squadre", [prima, "Grem"], [SchermataPartitaVeloce.scelte["a"], SchermataPartitaVeloce.scelte["b"]])
	_premi(sc, "scegli_a")
	await albero.process_frame
	var b: Array[String] = _pulsanti(sc)
	ok("la divisione maschile ha Italia, USA, Belgio, Francia, Germania e Regno Unito", ["Maschile", "Femminile", "Italia", "USA", "Belgio", "Francia", "Germania", "Regno Unito"].all(func(t: String) -> bool: return b.has(t)), "; ".join(b))
	_premi(sc, "USA")
	for i in 300:
		if _squadre(sc).size() == 6:
			break
		await albero.process_frame
	ok("gli USA hanno le loro otto Conference", _pulsanti(sc).filter(func(t: String) -> bool: return t.ends_with("Conference")).size() == 8 and _squadre(sc).size() == 6, "squadre %d" % _squadre(sc).size())
	var scelta: String = _squadre(sc)[0]
	(sc.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x.has_meta("club"))[0] as Button).pressed.emit()
	await albero.process_frame
	uguale("toccando una squadra la si sceglie", scelta, SchermataPartitaVeloce.scelte["a"])
	_premi(sc, "Femminile")
	await _attendi_squadre(sc)
	_premi(sc, "scegli_a")
	await albero.process_frame
	var f: Array[String] = _pulsanti(sc)
	ok("la divisione femminile ha i suoi campionati", ["Italia Women", "Regno Unito Women", "Belgio Women", "Francia Women", "Germania Women", "USA Women"].all(func(t: String) -> bool: return f.has(t)), "; ".join(f))
	sc.queue_free()
	await albero.process_frame
	SchermataPartitaVeloce.scelte = {"div": "", "a": "", "b": "", "d": 0, "len": 7, "s": 1}
	var male: Array[String] = []
	for nome in ["New York PoNY", "Tchac", "M.U.C.", "Clapham Ultimate", "Mooncatchers", "BFD Shout", "Iceni", "Freezgo Women", "Heidees Women", ClubUsa.w_names()[2]]:
		var r9: Array = SchermataPartitaVeloce.rosa(nome, 9)
		var r7: Array = SchermataPartitaVeloce.rosa(nome, 7)
		if r9.size() < 9 or r7.size() < 7 or Potenza.roster_power(r9) < 30.0:
			male.append("%s: rosa di %d/%d giocatori" % [nome, r9.size(), r7.size()])
	ok("i club di ogni campionato hanno una rosa per la partita veloce", male.is_empty(), "; ".join(male))


func test_cache_rosa_isolata_e_limitata() -> void:
	var n: String = "Grem"
	var prima: Array = SchermataPartitaVeloce.rosa(n, 9)
	var originale: Dictionary = prima[0].duplicate(true)
	prima[0]["s"]["lan"] = -1
	uguale("una rosa consegnata al motore non modifica quella in cache", originale, SchermataPartitaVeloce.rosa(n, 9)[0])
	for club: String in SchermataPartitaVeloce.club("IT").slice(0, SchermataPartitaVeloce.LIMITE_ROSE + 2):
		SchermataPartitaVeloce.rosa(club, 9)
	ok("la cache di rose resta limitata visitando più club", SchermataPartitaVeloce._rose.size() <= SchermataPartitaVeloce.LIMITE_ROSE)
	var versione: int = Precocita.revisione
	Precocita.azzera()
	SchermataPartitaVeloce.rosa(n, 9)
	ok("dopo un reset della mappa la cache contiene solo rose nuove", SchermataPartitaVeloce._revisione_cache > versione and SchermataPartitaVeloce._rose.size() == 1)
