extends SceneTree
## Anteprima visiva di fumetti, «Consiglio» e conferenza stampa nelle schermate della carriera:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-consigli.gd
## La carriera di prova sta in una cartella a parte di user:// e si cancella alla fine.


func _foto(nome: String, dove: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _scena(percorso: String) -> Node:
	var sc: Node = (load(percorso) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ReteApp.collegata = true   # le anteprime non usano il database vero
	ArchivioCarriera.cartella = "user://anteprima_consigli/"
	ArchivioCarriera.elimina(1)
	CarrieraApp.chiudi()
	await process_frame
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var sv: StatoCarriera = CarrieraApp.sv
	var sc: Node = _scena("res://app/schermate/carriera_home.tscn")
	await _foto("1_fumetto", dove)
	sc.chiudi_finestra()
	sc.queue_free()
	Sponsor.sp_choose(sv, 1)
	sv.d["evt"] = null
	sc = _scena("res://app/schermate/carriera_home.tscn")
	await process_frame
	await process_frame
	sc.consiglio()
	await _foto("2_consiglio", dove)
	sc.queue_free()
	var rivale: String = (sv.d["mem"][sv.sr] as Array).filter(func(n: String) -> bool: return n != sv.team)[0]
	var rosa: Dictionary = sv.squad[0]
	rosa["lm"] = {"g": 3, "a": 2, "b": 1}
	CarrieraApp.stampa = ConferenzaStampa.contesto(sv, true, 7, 2, rivale)
	sc = _scena("res://app/schermate/carriera_home.tscn")
	await _foto("3_conferenza", dove)
	sc.queue_free()
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	quit()
