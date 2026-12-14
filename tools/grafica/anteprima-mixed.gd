extends SceneTree
## Anteprima della categoria Mixed: Partita veloce sulla divisione Mixed, la scelta della divisione e del campionato in Carriera,
## i club della Serie A Mixed e di una Conference USA Mixed e una partita Mixed con il pannello dei cambi (la nota del rapporto 4-3). Serve uno schermo (anche virtuale) con OpenGL:
##   SALVA=cartella xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/anteprima-mixed.gd


func _foto(nome: String, dove: String, attese: int = 8) -> void:
	for i in attese:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dove, nome])


func _scena(percorso: String) -> Node:
	var sc: Node = (load(percorso) as PackedScene).instantiate()
	root.add_child(sc)
	return sc


func _initialize() -> void:
	var dove: String = OS.get_environment("SALVA")
	await process_frame   # gli autoload partono dopo questo punto
	ServizioLingua.applica("it")
	CarrieraApp.chiudi()
	var veloce: GDScript = load("res://app/schermate/partita_veloce.gd") as GDScript
	veloce.get("scelte")["div"] = "x"
	veloce.call("prepara_divisione", "x")
	var sc: Node = _scena("res://app/schermate/partita_veloce.tscn")
	await _foto("1_partita_veloce", dove, 20)
	sc.free()
	var squadra: GDScript = load("res://app/schermate/carriera_squadra.gd") as GDScript
	for voce in [["2_divisione", {}], ["3_campionati", {"div": "x", "lega": "", "gruppo": ""}], ["4_serie_a", {"div": "x", "lega": "IM", "gruppo": "A"}], ["4b_usa_mixed", {"div": "x", "lega": "UM", "gruppo": "NE"}]]:
		squadra.set("ripresa", voce[1])
		sc = _scena("res://app/schermate/carriera_squadra.tscn")
		await _foto(str(voce[0]), dove, 20)
		sc.free()
	var scelte: Dictionary = veloce.get("scelte")
	var partita: GDScript = load("res://app/partita/partita.gd") as GDScript
	partita.call("configura_veloce", {"a": scelte["a"], "b": scelte["b"], "rosa_a": veloce.call("rosa", scelte["a"], 9), "rosa_b": veloce.call("rosa", scelte["b"], 7), "d": 1, "len": 7, "s": 0})
	sc = _scena("res://app/partita/partita.tscn")
	await _foto("5_partita", dove, 40)
	sc.get("pannelli").call("apri_cambi", false)
	await _foto("6_cambi", dove, 12)
	sc.free()
	quit()
