extends Collaudo
## Parita' dei dettagli del prato con la PWA: gli sprite delle chiazze (terra, erba secca, terra calpestata, pozzanghere: somma di tutti i pixel), le chiazze di ogni campo, e le chiamate
## di disegno di usura e erbacce, pozzanghere, ombra della tribuna e stemma di centrocampo (gli sprite si riconoscono dalla somma dei pixel).
## Riferimento: tests/riferimenti/grafica_cartelloni.json (tools/parita/genera-grafica.js).

var _r: Dictionary = {}


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r["prato"]


func _prato(pal: Dictionary, reg: RegistratorePittore, cam: CameraPartita) -> PratoDettagli:
	var pr: PratoDettagli = PratoDettagli.new(reg, cam)
	pr.pal = pal
	return pr


func _cam(c: Array) -> CameraPartita:
	var cam: CameraPartita = CameraPartita.new()
	cam.s = float(c[0])
	cam.cx = int(c[1])
	cam.oyi = int(c[2])
	cam.vw = 422
	cam.vh = 205
	cam.bar = 12
	return cam


func test_sprite() -> void:
	var male: Array[String] = []
	var per_tipo: Dictionary = {}
	for c in _ref()["sprite"]:
		var pr: PratoDettagli = _prato({"grass": c["grass"], "dot": c["dot"], "line": "#f6f8f2"}, RegistratorePittore.new(), CameraPartita.new())
		var s: Dictionary
		match c["tipo"]:
			"soil":
				s = pr.sprite_terra(c["W"], c["H"], c["seed"], c["o"])
			"dry":
				s = pr.sprite_secco(c["W"], c["H"], c["seed"])
			"scuff":
				s = pr.sprite_calpestato(c["W"], c["H"], c["seed"], c["mud"])
			_:
				s = pr.sprite_pozzanghera(c["W"], c["H"], c["seed"], c["muddy"])
		per_tipo[c["tipo"]] = int(per_tipo.get(c["tipo"], 0)) + 1
		var r: Array = [s["TW"], s["TH"], RegistratorePittore.fnv_byte((s["img"] as Image).get_data())]
		if not Riferimenti.conferma(r, c, "r"):
			male.append("%s %dx%d seme %d (%s): %s invece di %s" % [c["tipo"], c["W"], c["H"], c["seed"], str(c.get("o", c.get("mud", c.get("muddy", "")))), str(r), str(c["r"])])
	ok("%d sprite del prato (%s) uguali alla PWA pixel per pixel" % [_ref()["sprite"].size(), ", ".join(per_tipo.keys())], male.is_empty(), "; ".join(male.slice(0, 3)))


func test_chiazze() -> void:
	var male: Array[String] = []
	var pr: PratoDettagli = _prato({"grass": "#8ab66b", "dot": "#a8cb8d", "line": "#f6f8f2"}, RegistratorePittore.new(), CameraPartita.new())
	for c in _ref()["chiazze"]:
		var v: Dictionary = {"home": c["home"], "ev": c["ev"], "lv": 1}
		if not Riferimenti.conferma(pr.chiazze_usura(v, float(c["w"])), c, "usura"):
			male.append("chiazze di usura di «%s» (usura %s) diverse" % [str(c["home"]), str(c["w"])])
		if not Riferimenti.conferma(pr.chiazze_terra(v), c, "terra"):
			male.append("chiazze di terra di «%s» diverse" % str(c["home"]))
	ok("%d elenchi di chiazze (usura e terra battuta) uguali alla PWA" % _ref()["chiazze"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))


func test_chiamate() -> void:
	var male: Array[String] = []
	var per_tipo: Dictionary = {}
	var tot: int = 0
	for i in _ref()["chiamate"].size():
		var c: Dictionary = _ref()["chiamate"][i]
		var est: Dictionary = c["est"]
		var reg: RegistratorePittore = RegistratorePittore.new()
		var cam: CameraPartita = _cam(est["cam"])
		var pr: PratoDettagli = _prato({"grass": est["grass"], "dot": est["dot"], "line": est["line"]}, reg, cam)
		var g: StatoPartita = StatoPartita.new()
		g.in_match = est["inMatch"]
		g.drill = null
		g.wx = float(est["wx"])
		g.dir = [float(est["dir"]), -float(est["dir"])]
		g.tick = float(est["tick"])
		g.my_name = "Pixel FC"
		var v: Dictionary = est["vn"]
		match c["par"]["tipo"]:
			"usura":
				pr.usura(g, v)
			"pozze":
				pr.pozzanghere(g, v, 0)
			"ombra":
				pr.ombra_tribuna(g, v, int(c["par"]["y0"]))
			"centro":
				pr.centro_campo(g, v)
		per_tipo[c["par"]["tipo"]] = int(per_tipo.get(c["par"]["tipo"], 0)) + 1
		var att: Array = c["calls"]
		tot += reg.chiamate.size()
		var nome: String = "caso %d (%s)" % [i, str(c["par"])]
		if att.size() != reg.chiamate.size():
			male.append("%s: %d chiamate invece di %d (prime: %s | %s)" % [nome, reg.chiamate.size(), att.size(), str(reg.chiamate.slice(0, 2)), str(att.slice(0, 2))])
			continue
		for k in att.size():
			var a: String = ",".join((att[k] as Array).map(func(v: Variant) -> String: return RegistratorePittore._fmt(v)))   # il riferimento ha gia' i colori come r.g.b.a
			var b: String = reg.canonica(reg.chiamate[k])
			if a != b:
				male.append("%s, chiamata %d: ottenuta %s, attesa %s" % [nome, k, b, a])
				break
	ok("%d casi di disegno del prato (%s), %d chiamate, uguali alla PWA" % [_ref()["chiamate"].size(), ", ".join(per_tipo.keys()), tot], male.is_empty(), "; ".join(male.slice(0, 3)))
