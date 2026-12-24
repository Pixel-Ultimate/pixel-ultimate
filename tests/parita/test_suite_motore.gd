extends Collaudo
## SuiteMotore (porting di 14-test.js) identica alla PWA: per ogni passo, stesse righe (nome, valore, esito, nota) con lo stesso numero di partite e lo stesso seme.
## Riferimenti: tests/riferimenti/suite_motore.json (tools/parita/genera-suite.js). Ogni passo parte da uno stato nuovo, come la PWA appena caricata;
## i passi che usano le partite del primo passo eseguono prima quello. I passi lunghi (molte partite) girano solo al livello «completo».
## Con SUITE_PASSI=0,6,8 si eseguono solo quei passi (sviluppo).

const SUITE_CON_UT = preload("res://tests/parita/diagnostica_ut.gd")
const PASSI_LUNGHI: Array = [1, 2, 3, 5, 6, 7, 9]   # molte partite: livello «completo» (in Godot una partita costa circa 10 s su un server)

var _r: Dictionary


func area() -> String:
	return "motore"


func livello() -> String:
	return "pr"


func _passi_da_eseguire() -> Array:
	var e: String = OS.get_environment("SUITE_PASSI")
	var out: Array = []
	if e != "":
		for x in e.split(","):
			out.append(int(x))
		return out
	for p in _r["passi"]:
		out.append(int(p["indice"]))
	return out


func test_suite_motore() -> void:
	_r = Riferimenti.carica("suite_motore")
	var completo: bool = OS.get_environment("SUITE_COMPLETA") == "1" or OS.get_cmdline_user_args().has("--livello=completo")
	for i in _passi_da_eseguire():
		var rif: Dictionary = _r["passi"][i]
		var suite: SuiteMotore = SUITE_CON_UT.new(int(_r["n"]), int(_r["seme"]))
		if not suite.portato(i):
			salta(rif["nome"], "manca il confronto diagnostico con %d righe della PWA" % rif["righe"].size())
			suite.chiudi()
			continue
		if PASSI_LUNGHI.has(i) and not completo and OS.get_environment("SUITE_PASSI") == "":
			salta(rif["nome"], "passo lungo disponibile con --livello=completo o SUITE_COMPLETA=1")
			suite.chiudi()
			continue
		if rif["base"]:
			suite.esegui_passo(0)
		var righe: Array = suite.esegui_passo(i)
		suite.chiudi()
		var male: Array[String] = []
		if righe.size() != rif["righe"].size():
			male.append("%d righe invece di %d" % [righe.size(), rif["righe"].size()])
		for j in mini(righe.size(), rif["righe"].size()):
			var a: Dictionary = righe[j]
			var b: Dictionary = rif["righe"][j]
			if rif["tempo"]:
				if a["name"] != b["name"]:
					male.append("riga %d: %s" % [j, a["name"]])
				continue
			if str(a["val"]).begins_with("rinviato alla tappa") and a["name"] == b["name"]:
				continue   # riga che dipende da un dominio non ancora portato (Ultimate Team): dichiarata, non confrontata
			for k in ["name", "val", "ok", "note"]:
				if not Riferimenti.conferma(a[k], b, k):
					male.append("riga %d %s: «%s» invece di «%s»" % [j, k, str(a[k]), str(b[k])])
		ok("%s: righe identiche alla PWA" % rif["nome"], male.is_empty(), "; ".join(male.slice(0, 4)))
