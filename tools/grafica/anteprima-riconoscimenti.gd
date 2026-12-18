extends SceneTree
## Anteprima visiva dei Riconoscimenti:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-riconoscimenti.gd
## Usa un registro di prova in una cartella a parte di user://.


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	ReteApp.collegata = true   # le anteprime non usano il database vero
	RegistroRiconoscimenti.percorso = "user://anteprima_riconoscimenti/registro.json"
	var registro: Dictionary = {}
	for v in [["A", "easy"], ["A", "med"], ["A", "hard"], ["A", "xtr"], ["B", "med"], ["C", "easy"], ["E1", "xtr"], ["E3", "hard"]]:
		Riconoscimenti.dai(registro, v[0], v[1], "BFD La Fotta Offence", 2, 1795000000000)
	Riconoscimenti.dai_mese(registro, 1, "2026-10", "Pino", 1795000000000)
	RegistroRiconoscimenti.salva(registro)
	RegistroPremi.percorso = "user://anteprima_riconoscimenti/premi.json"
	Salvataggi.elimina(RegistroPremi.percorso)
	await process_frame
	var s: Node = (load("res://app/schermate/riconoscimenti.tscn") as PackedScene).instantiate()
	root.add_child(s)
	await process_frame
	s.scegli("A:xtr")
	for v in [["1_italia", "IT"], ["2_ut", "UT"]]:
		if v[1] != "IT":
			s.apri_scheda(v[1])
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [dove, v[0]])
	PremiApp.applica({"d": true, "w": true})   # i premi di un sostenitore
	s.queue_free()
	await process_frame
	s = (load("res://app/schermate/riconoscimenti.tscn") as PackedScene).instantiate()
	root.add_child(s)
	await process_frame
	s.apri_scheda("AL")
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png("%s/3_altro.png" % dove)
	s.queue_free()
	await process_frame
	Salvataggi.elimina(RegistroRiconoscimenti.percorso)
	Salvataggi.elimina(RegistroPremi.percorso)
	quit()
