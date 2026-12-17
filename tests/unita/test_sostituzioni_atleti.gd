extends Collaudo


func area() -> String:
	return "sostituzioni"


func test_riserva() -> void:
	var p := {"full": "Atleta Demo", "cl": "Club Demo", "age": 25, "r": "C", "pos": "D", "s": {},
		"up": 3, "ul": {"t": 1, "d": 2}, "a": 8, "g": 12, "tot": 20}
	for k in Overall.KEYS:
		p["s"][k] = 60 + p["s"].size()
	var registro := {}
	registro["Club Demo\nAtleta Demo".sha256_text()] = "demo"
	var carte := SostituzioniAtleti._applica([p], "", true, registro)
	var rosa := SostituzioniAtleti._applica([p], "Club Demo", false, registro)
	var nuova: Dictionary = carte[0]
	ok("identità sostituita", nuova.get("gen", false) and nuova["full"] != p["full"])
	uguale("identità coerente", nuova["full"], rosa[0]["full"])
	uguale("altro club", [p], SostituzioniAtleti._applica([p], "Altro", false, registro))
	uguale("secondo caricamento", carte, SostituzioniAtleti._applica(carte, "", true, registro))
	uguale("Overall", Overall.ovr(p), Overall.ovr(nuova))
	for campo in ["cl", "r", "pos", "s", "up", "ul", "a", "g", "tot"]:
		uguale("carta " + campo, p[campo], nuova[campo])
		uguale("rosa " + campo, p[campo], rosa[0][campo])
	nuova["s"]["lan"] = 99
	nuova["ul"]["t"] = 8
	uguale("abilità indipendenti", 60, p["s"]["lan"])
	uguale("potenziamenti indipendenti", 1, p["ul"]["t"])
	for eta in range(16, 61):
		p["age"] = eta
		var riserva := SostituzioniAtleti.sostituisci(p, "demo", true)
		ok("cambio età %d" % eta, riserva["age"] != eta)
