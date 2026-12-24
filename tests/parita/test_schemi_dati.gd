extends Collaudo
## Le tabelle degli schemi di motore/sistemi/schemi_dati.gd (generate dal codice della PWA) coincidono con il riferimento: nessun numero ricopiato male.


func area() -> String:
	return "motore"


func test_tabelle_schemi() -> void:
	var r: Dictionary = Riferimenti.carica("schemi_dati")
	var attuali: Dictionary = {"SLOTS": SchemiDati.SLOTS, "ZSLOTS": SchemiDati.ZSLOTS, "PLAYBOOK": SchemiDati.PLAYBOOK, "PB_VAR": SchemiDati.PB_VAR, "SCH_EFF": SchemiDati.SCH_EFF,
		"SCH_FIT": SchemiDati.SCH_FIT, "SCH_ATT": SchemiDati.SCH_ATT, "SCH_DEF": SchemiDati.SCH_DEF, "I34_SET": SchemiDati.I34_SET, "I34_GO0": SchemiDati.I34_GO0}
	for k in r:
		ok("%s identica alla PWA" % k, Riferimenti.conferma(attuali[k], r, k))
