extends SceneTree
## Prepara i calcoli pronti della build (servizi/calcoli/calcoli_pronti.gd) dopo l'importazione e prima dell'esportazione:
##   godot --headless --path . --script res://tools/calcoli-pronti.gd
## Prende il commit da res://build_info.json (scritto da tools/build-info.js): senza quel file si ferma con errore, perché il gioco
## userebbe i calcoli solo con il commit giusto.


func _initialize() -> void:
	var commit: String = _commit()
	if commit.is_empty():
		printerr("[calcoli-pronti] manca res://build_info.json con il commit: esegui prima node tools/build-info.js")
		quit(1)
		return
	var inizio: int = Time.get_ticks_msec()
	var errore: Error = CalcoliPronti.genera(commit)
	if errore != OK:
		printerr("[calcoli-pronti] scrittura non riuscita: %s" % error_string(errore))
		quit(1)
		return
	print("[calcoli-pronti] %d tabelle, mappa dei giovani, %s e %s pronti in %d ms (commit %s)" % [ArchivioCalcoli.TABELLE.size(), CalcoliPronti.FORZE, CalcoliPronti.CATALOGO, Time.get_ticks_msec() - inizio, commit])
	quit(0)


func _commit() -> String:
	var commit: String = CalcoliPronti.commit_build()
	return "" if commit == CalcoliPronti.SENZA_BUILD else commit
