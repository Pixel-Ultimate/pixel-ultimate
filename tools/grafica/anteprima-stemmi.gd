extends SceneTree
## Anteprima visiva degli stemmi dei club nelle schermate: slot, scelta della squadra, schermata principale, classifica, playoff, Partita veloce e Torneo. Usa lo slot 1 di una cartella di prova.
## Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script res://tools/grafica/anteprima-stemmi.gd


func _initialize() -> void:
	ReteApp.collegata = true   # le anteprime non aprono mai il collegamento vero
	var dove: String = OS.get_environment("SALVA")
	await process_frame
	ArchivioCarriera.cartella = "user://anteprima_stemmi/"
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var visti: Dictionary = {}
	for k in Consigli.TIPS:
		visti[k] = 1
	CarrieraApp.sv.d["tips"] = visti
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	for i in 5:
		PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
	CarrieraApp.salva()
	await _foto(dove, "1_home", "carriera_home")
	await _foto(dove, "2_classifica", "carriera_campionato")
	while GiroStagione.next_match(CarrieraApp.sv) != null:
		if PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx).is_empty():
			break
	await _foto(dove, "3_playoff", "carriera_campionato", "fin")
	await _foto(dove, "4_squadra", "carriera_squadra")
	await _foto(dove, "5_slot", "carriera_slot")
	await _foto(dove, "6_veloce", "partita_veloce")
	var torneo: GDScript = load("res://app/modalita/torneo.gd")
	torneo.percorso = "user://anteprima_stemmi/torneo.json"
	torneo.crea(Rng.new(7), "Grem", 8, "lg", 0, 7)
	torneo.simula_la_tua(Rng.new(8))
	var T: Node = (load("res://app/schermate/torneo.tscn") as PackedScene).instantiate()
	root.add_child(T)
	for i in 20:
		await process_frame
	if dove != "":
		root.get_texture().get_image().save_png("%s/7_torneo.png" % dove)
	T.queue_free()
	torneo.nuovo()
	CarrieraApp.chiudi()
	ArchivioCarriera.elimina(1)
	quit(0)


func _foto(dove: String, nome: String, scena: String, scheda: String = "") -> void:
	if not CarrieraApp.attiva():
		CarrieraApp.apri(1)
	var s: Node = (load("res://app/schermate/%s.tscn" % scena) as PackedScene).instantiate()
	root.add_child(s)
	await process_frame
	if scheda != "":
		s.set("_scheda", scheda)
		s.call("_mostra")
	for i in 20:
		await process_frame
	if dove != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])
	s.queue_free()
	await process_frame
