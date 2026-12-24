extends Collaudo
## Parita' delle ombre a 16 bit (ramp16, sprShade) con la PWA: i quattro toni di ogni colore e le chiamate di disegno degli sprite del bordocampo con le loro mappe di colori.
## Riferimento: tests/riferimenti/grafica_cartelloni.json (tools/parita/genera-grafica.js).

var _r: Dictionary = {}


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r


func test_rampe() -> void:
	var male: Array[String] = []
	for c in _ref()["rampe"]:
		var r: Array = Ombre16.ramp16(c["c"], int(c["dep"]))
		if not Riferimenti.conferma(r, c, "r"):
			male.append("ramp16(%s, %d) = %s invece di %s" % [c["c"], c["dep"], str(r), str(c["r"])])
	ok("%d rampe di toni (ramp16) uguali alla PWA" % _ref()["rampe"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))


func test_sprite() -> void:
	var male: Array[String] = []
	var tab: Dictionary = Dati.tabella("sprite")
	for c in _ref()["sprite"]:
		var reg: RegistratorePittore = RegistratorePittore.new(null)
		Ombre16.spr_shade(reg, c["x"], c["y"], tab[c["nome"]], c["m"], c["fl"])
		var atteso: Array = (c["calls"] as Array).filter(func(x: Array) -> bool: return float(x[3]) > 0.0 and float(x[4]) > 0.0)
		var d: String = ""
		if atteso.size() != reg.chiamate.size():
			d = "%d rettangoli invece di %d" % [reg.chiamate.size(), atteso.size()]
		else:
			for i in atteso.size():
				if not Riferimenti.uguali(atteso[i], reg.chiamate[i]):
					d = "rettangolo %d: %s invece di %s" % [i, str(reg.chiamate[i]), str(atteso[i])]
					break
		if d != "":
			male.append("%s%s: %s" % [c["nome"], " (specchiato)" if c["fl"] else "", d])
	ok("%d sprite colorati con le ombre a 16 bit (sprShade) uguali alla PWA" % _ref()["sprite"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))
