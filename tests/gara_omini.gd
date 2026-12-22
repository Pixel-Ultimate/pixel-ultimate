extends SceneTree
## La gara fra processori sugli omini delle scene: lanciata da tests/unita/test_gara_omini.gd in un processo a parte, perche' se il difetto torna il processo si ferma (segnale 11).
## Il difetto si vede solo alla prima esecuzione di una funzione: a ogni giro si rilegge atleta.gd da capo e otto processi disegnano insieme la stessa posa.
## Uso: godot --headless --path . --script tests/gara_omini.gd -- <secondi> [file con il codice da provare]

const INSIEME: int = 8
const SORGENTE: String = "res://grafica/stacchi/atleta.gd"

var _atleti: Array = []
var _divise: Array = []
var _giocatori: Array = []
var _caso: Array = []


func _disegna(i: int) -> void:
	_atleti[i].rasterizza(_divise, _caso[0], _caso[1], _caso[2], 0.7, 14.0, _caso[3], _giocatori[i])


func _initialize() -> void:
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	var codice: String = FileAccess.get_file_as_string(argomenti[1] if argomenti.size() > 1 else SORGENTE).replace("class_name Atleta\n", "")
	var divisa: Dictionary = {"shirt": "#a02030", "shorts": "#202040", "socks": "#ffffff", "shoe": "#101010"}
	var travestito: Dictionary = divisa.duplicate()
	travestito["skin"] = "drago"
	_divise = [divisa, travestito]
	for i in INSIEME:
		var q: GiocatoreSim = GiocatoreSim.new()
		q.t = i % 2
		q.look = {"skin": "#e0b090", "hair": "#503010", "style": i % 5, "bw": 1.0}
		_giocatori.append(q)
	var casi: Array = [[1, "run", 0.0, false], [1, "up", 0.3, false], [-1, "dive", 1.2, false], [1, "ready", 0.0, false], [1, Atleta.sk_fly_d(), 1.4, true]]
	var fine: int = Time.get_ticks_msec() + int(argomenti[0]) * 1000
	var giri: int = 0
	while Time.get_ticks_msec() < fine:
		for caso in casi:
			var nuovo: GDScript = GDScript.new()
			nuovo.source_code = codice
			if nuovo.reload() != OK:
				quit(3)
				return
			_atleti.clear()
			for i in INSIEME:
				_atleti.append(nuovo.new())
			_caso = caso
			WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_disegna, INSIEME, -1, true))
			giri += 1
	print("giri ", giri)
	quit()
