extends SceneTree
## Anteprima visiva del Club e della fine stagione: la scheda di fine stagione, Societa', Strutture, Staff (con la conferma di un'assunzione), la Bacheca (stagioni, traguardi, record). Serve uno schermo (anche virtuale) con OpenGL:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-club.gd
## La carriera di prova sta in una cartella a parte di user:// e si cancella alla fine.


func _foto(nome: String, dove: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _premi(sc: Node, esatto: String) -> void:
	for e in sc.find_children("*", "Button", true, false):
		if (e as Button).text == esatto:
			(e as Button).pressed.emit()
			return


func _scena(percorso: String) -> Node:
	var sc: Node = (load(percorso) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	ReteApp.collegata = true
	var dove: String = OS.get_environment("SALVA")
	ArchivioCarriera.cartella = "user://anteprima_club/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	var allenatore: GDScript = load("res://app/schermate/carriera_allenatore.gd")
	allenatore.apri_nuova("BFD La Fotta Offence", false)
	var coach_sc: Node = _scena("res://app/schermate/carriera_allenatore.tscn")
	await _foto("0_allenatore", dove)
	coach_sc.queue_free()
	allenatore.bozza = {}
	CarrieraApp.nuova("BFD La Fotta Offence", 3)
	CarrieraApp.sv.d["tips"] = {"home": 1, "roster": 1, "market": 1, "club": 1, "train": 1, "event": 1}   # senza fumetti sopra le schermate
	var sv: StatoCarriera = CarrieraApp.sv
	Sponsor.sp_choose(sv, 1)   # lo sponsor si sceglie a inizio stagione: senza, la schermata lo chiederebbe sopra a tutto
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < 90:
		if PartitaCarriera.simula(sv, CarrieraApp.ctx).is_empty():
			break
		n += 1
	var sc: Node = _scena("res://app/schermate/carriera_home.tscn")
	await _foto("1_fine_stagione", dove)
	sc.queue_free()
	GiroStagione.new_season(sv, CarrieraApp.ctx)
	sc = _scena("res://app/schermate/carriera_club.tscn")
	await _foto("2_societa", dove)
	_premi(sc, "Strutture")
	await _foto("3_strutture", dove)
	sv.d["cash"] = 3000
	_premi(sc, "Staff")
	sc.call("_mostra")
	sc.call("_candidati", sv, "fit")
	await _foto("5b_candidati", dove)
	sc.call("_chiedi_assunzione", sv, "fit", 1)
	await _foto("6_staff_conferma", dove)
	sc.call("chiudi_finestra")
	Staff.hire(sv, "fit", 1)
	sc.call("_mostra")
	await _foto("7_staff", dove)
	_premi(sc, "Bacheca")
	await _foto("4_bacheca", dove)
	_premi(sc, "Traguardi")
	await _foto("5_traguardi", dove)
	sc.queue_free()
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	quit()
