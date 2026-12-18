extends SceneTree
## Anteprima visiva di titolo, Tutorial, Guida e Primi passi. Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-imparare.gd
## I progressi di prova stanno in file a parte di user:// e si cancellano alla fine.


func _foto(nome: String, dove: String, fotogrammi: int = 8) -> void:
	for i in fotogrammi:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _scena(percorso: String) -> Node:
	var sc: Node = (load(percorso) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	ReteApp.collegata = true   # le anteprime non usano il database vero
	var dove: String = OS.get_environment("SALVA")
	TestiManuale.percorso = "user://anteprima_tutorial.json"
	PrimiPassi.percorso = "user://anteprima_primi.json"
	Salvataggi.elimina(TestiManuale.percorso)
	Salvataggi.elimina(PrimiPassi.percorso)
	var sc: Node = _scena("res://app/main.tscn")
	await _foto("1_titolo", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/tutorial.tscn")
	await _foto("2_tutorial", dove)
	sc.mostra("ini", "ini-gioco")
	await _foto("3_lezione", dove)
	sc.queue_free()
	sc = _scena("res://app/schermate/guida.tscn")
	await _foto("4_guida", dove)
	sc.queue_free()
	var partita_app: GDScript = load("res://app/partita/partita.gd")
	partita_app.veloce = {}
	sc = _scena("res://app/partita/partita.tscn")
	for i in 5:
		await process_frame
	# L'app mostra i consigli contestuali. Il percorso a passi esiste solo nella PWA.
	sc.pannelli._chiudi()
	sc.consigli.riprendi()
	sc.consigli._mostra("pull")
	await _foto("5_primi_spiegazione", dove, 20)
	sc.consigli.riprendi()
	sc.sim.g.mode = "play"
	sc.sim.g.holder = sc.sim.t[0][0]
	sc.consigli._mostra("throw")
	await _foto("6_primi_prova", dove, 20)
	sc.queue_free()
	await process_frame
	Salvataggi.elimina(TestiManuale.percorso)
	Salvataggi.elimina(PrimiPassi.percorso)
	quit()
