extends SceneTree
## Anteprima visiva delle schermate della carriera (slot, scelta della squadra, schermata principale, fine partita). Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-carriera.gd
## Le carriere di prova stanno in una cartella a parte di user:// e si cancellano alla fine.


func _foto(nome: String, dove: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _initialize() -> void:
	ReteApp.collegata = true
	var dove: String = OS.get_environment("SALVA")
	ArchivioCarriera.cartella = "user://anteprima_carriera/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	var sc: Node = (load("res://app/schermate/carriera_slot.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("1_slot_vuoti", dove)
	sc.queue_free()
	CarrieraApp.slot = 1
	sc = (load("res://app/schermate/carriera_squadra.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("2_squadra", dove)
	sc.queue_free()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	CarrieraApp.sv.d["tips"] = {"home": 1, "roster": 1, "market": 1, "club": 1, "train": 1, "event": 1}   # senza fumetti sopra le schermate
	sc = (load("res://app/schermate/carriera_slot.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("3_slot_pieno", dove)
	sc.queue_free()
	sc = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("4_principale", dove)
	sc.queue_free()
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	CarrieraApp.sv.d["cash"] = 900
	for nome in ["rosa", "allenamento", "mercato", "club"]:
		sc = (load("res://app/schermate/carriera_%s.tscn" % nome) as PackedScene).instantiate()
		root.add_child(sc)
		await _foto("7_" + nome, dove)
		sc.queue_free()
	var partita_app: GDScript = load("res://app/partita/partita.gd")
	partita_app.carriera_attiva = true
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	root.add_child(p)
	for i in 30:
		await process_frame
	p.sim.g.score = [float(p.sim.g.target), 3.0]
	p.sessione.a_over.call()
	await _foto("5_fine_partita", dove)
	p.queue_free()
	await process_frame
	sc = (load("res://app/schermate/carriera_home.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	await _foto("6_principale_dopo", dove)
	sc.queue_free()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	quit()
