extends Collaudo


func area() -> String:
	return "campionati"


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


func test_salvataggio_e_ospiti() -> void:
	var p := {"full": "Atleta Demo", "n": "Demo", "age": 26, "r": "C", "s": {}, "car": {"g": 15}, "cond": 85}
	for k in Overall.KEYS:
		p["s"][k] = 77
	var reg := {}
	reg["Club Demo\nAtleta Demo".sha256_text()] = "demo"
	var d := {"team": "Club Demo", "squad": [p.duplicate(true)], "susp": {}}
	SostituzioniAtleti.carriera(d, reg)
	uguale("sospensione invariata", p, d["squad"][0])
	d.erase("susp")
	SostituzioniAtleti.carriera(d, reg)
	var nuovo: Dictionary = d["squad"][0]
	ok("vecchia carriera", nuovo["full"] != p["full"])
	for k in ["s", "r", "cond", "car"]:
		uguale("progressi " + k, p[k], nuovo[k])
	var salvato := StatoCarriera.da_dizionario(d).a_dizionario()
	SostituzioniAtleti.carriera(salvato, reg)
	uguale("riapertura", d, salvato)
	var col := [p]
	for i in range(6):
		var altra := p.duplicate(true)
		altra["n"] = "Altra%d" % i
		col.append(altra)
	var pk := ClassificaUt.uto_pack(col, range(7), null)
	var ospiti: Array = ClassificaUt.uto_unpack(pk["m"], "prova")
	var copie := {}
	copie[SostituzioniAtleti.impronta_online(ospiti[0], "ut", "prova")] = "demo"
	var prima := ospiti.duplicate(true)
	SostituzioniAtleti.ospiti(ospiti, "uh", "prova", copie)
	SostituzioniAtleti.ospiti(ospiti, "ut", "altro", copie)
	uguale("altre squadre", prima, ospiti)
	var doppia := [ospiti[0].duplicate(true), ospiti[0].duplicate(true)]
	SostituzioniAtleti.ospiti(doppia, "ut", "prova", copie)
	uguale("omonimi ambigui", [prima[0], prima[0]], doppia)
	SostituzioniAtleti.ospiti(ospiti, "ut", "prova", copie)
	uguale("stessa identità", nuovo["full"], ospiti[0]["full"])
	uguale("valori online", prima[0]["s"], ospiti[0]["s"])
	uguale("compagni", prima.slice(1), ospiti.slice(1))


func test_registro_esterno() -> void:
	# Vettore sintetico condiviso con il gestore Firebase.
	var p := {"n": "Demo", "age": 25, "r": "C", "s": {}, "trait": "trait", "hero": "eroe", "hlv": 2}
	for k in Overall.KEYS:
		p["s"][k] = 77
	var chiave := "c995119e52fa42edb9260bac23cdb709856cfadd9e384344df7cc5fa8a99070f"
	uguale("impronta del gestore", chiave, SostituzioniAtleti.impronta_online(p, "ut", "test"))
	var copie := {}
	copie[chiave] = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
	SostituzioniAtleti.ospiti([p], "ut", "test", copie)
	uguale("cognome del gestore", "Nivoli", p["n"])
	uguale("età del gestore", 24, p["age"])
