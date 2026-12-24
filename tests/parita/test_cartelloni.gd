extends Collaudo
## Parita' dell'identita' dei club e dei cartelloni con la PWA: chiavi e sigle dei club, maiuscole dei marchi, larghezze dei testi a pixel, sequenze dei cartelloni di vari stadi
## e le chiamate di disegno (rettangoli, testi, stemmi, ritagli) di boardFace, drawBoard (pannelli, striscioni, LED fermi, in cambio di scritta e alla meta) e cineBoard.
## Riferimento: tests/riferimenti/grafica_cartelloni.json (tools/parita/genera-grafica.js, eseguendo la PWA completa in un browser).

var _r: Dictionary = {}


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r


func _scena(stato: Dictionary, wx: int, tick: float, modo: String, team: Variant, cx: int, reg: RegistratorePittore) -> Scena:
	var sc: Scena = Scena.new()
	sc.cam = CameraPartita.new()
	sc.cam.cx = cx
	sc.p = reg
	sc.g = StatoPartita.new()
	sc.g.my_name = "Pixel FC"
	sc.g.opp_name = "Ospiti"
	sc.g.in_match = true
	sc.g.mode = modo
	sc.g.banner = null if team == null else {"team": team, "t": 3}
	sc.g.tick = tick
	sc.uni = Stadio.UNI_BASE
	sc.pal = Stadio.PAL_BASE
	sc.v = stato
	sc.wx = wx
	sc.tick = tick
	return sc


## Il primo punto in cui due liste di chiamate sono diverse (vuoto = uguali). Le chiamate px con superficie nulla non disegnano niente: la PWA le registra, qui non si fanno.
func _diverse(atteso: Array, ottenuto: Array) -> String:
	var a: Array = atteso.filter(func(c: Array) -> bool: return not (c[0] == "px" and (float(c[3]) <= 0.0 or float(c[4]) <= 0.0)))
	if a.size() != ottenuto.size():
		return "%d chiamate invece di %d (prime: %s | %s)" % [ottenuto.size(), a.size(), str(a.slice(0, 3)), str(ottenuto.slice(0, 3))]
	for i in a.size():
		if not Riferimenti.conferma(a[i], ottenuto, i):
			return "chiamata %d: ottenuta %s, attesa %s" % [i, str(ottenuto[i]), str(a[i])]
	return ""


func test_club() -> void:
	var male: Array[String] = []
	for c in _ref()["club"]:
		var n: String = c["n"]
		var icona: Dictionary = IdentitaClub.icona(n)
		var s: int = 0
		var i: int = 0
		var corse: int = 0
		for r in icona["r"]:
			for v in r:
				i += 1
				s = (s * 31 + int(v) + i) % 2147483647
				corse += 1
		if IdentitaClub.chiave(n) != c["chiave"]:
			male.append("chiave di «%s»: «%s» invece di «%s»" % [n, IdentitaClub.chiave(n), c["chiave"]])
		elif IdentitaClub.sigla(n) != c["sigla"]:
			male.append("sigla di «%s»: «%s» invece di «%s»" % [n, IdentitaClub.sigla(n), c["sigla"]])
		elif int(icona["n"]) != int(c["lato"]) or not Riferimenti.conferma(icona["p"], c, "colori") or corse != int(c["corse"]) or s != int(c["somma"]):
			male.append("stemma di «%s» diverso" % n)
	ok("%d club: chiave, sigla e stemma uguali alla PWA" % _ref()["club"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))


func test_maiuscole_e_larghezze() -> void:
	var male: Array[String] = []
	for u in _ref()["upc"]:
		if Cartelloni.upc(u["t"]) != u["v"]:
			male.append("UPC(«%s») = «%s» invece di «%s»" % [u["t"], Cartelloni.upc(u["t"]), u["v"]])
	ok("maiuscole dei marchi (UPC) uguali alla PWA", male.is_empty(), "; ".join(male.slice(0, 5)))
	var peggio: Array[String] = []
	for w in _ref()["tw"]:
		if Pittore.ptw(w["t"], "t") != int(w["t8"]) or Pittore.ptw(w["t"], "p") != int(w["p8"]):
			peggio.append("«%s»: %d/%d invece di %d/%d" % [w["t"], Pittore.ptw(w["t"], "t"), Pittore.ptw(w["t"], "p"), w["t8"], w["p8"]])
	ok("larghezze dei testi a pixel (Tiny5 e Press Start 2P) uguali alla PWA", peggio.is_empty(), "; ".join(peggio.slice(0, 5)))


func _item(it: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for k in ["bg", "ink", "ac", "ic", "t", "nm", "s", "crest"]:
		o[k] = it.get(k)
	return o


func test_sequenze() -> void:
	var male: Array[String] = []
	for i in _ref()["sequenze"].size():
		var s: Dictionary = _ref()["sequenze"][i]
		var sc: Scena = _scena(s["stato"], 0, 0.0, "ready", null, 0, RegistratorePittore.new(null))
		var cart: Cartelloni = Cartelloni.new(sc)
		var seq: Array = cart.sequenza()
		var atteso: Array = s["seq"]
		if seq.size() != atteso.size():
			male.append("stato %d: %d cartelloni invece di %d" % [i, seq.size(), atteso.size()])
			continue
		for j in seq.size():
			if not Riferimenti.conferma(_item(seq[j]), atteso, j):
				male.append("stato %d, cartellone %d: %s invece di %s" % [i, j, str(_item(seq[j])), str(atteso[j])])
				break
	ok("sequenze dei cartelloni di %d stadi uguali alla PWA" % _ref()["sequenze"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))
	var peggio: Array[String] = []
	var sc2: Scena = _scena({}, 0, 0.0, "ready", null, 0, RegistratorePittore.new(null))
	var cart2: Cartelloni = Cartelloni.new(sc2)
	for c in _ref()["casa"]:
		if not Riferimenti.conferma(cart2.sponsor_di_casa(c["home"]), c, "sp"):
			peggio.append("sponsor di casa di «%s»: %s invece di %s" % [str(c["home"]), str(cart2.sponsor_di_casa(c["home"])), str(c["sp"])])
	ok("sponsor del club di casa uguali alla PWA", peggio.is_empty(), "; ".join(peggio.slice(0, 3)))


## Le sequenze usate dai riferimenti delle facce e dei cartelloni: la 0 e la 1 di «sequenze».
func _seq(i: int) -> Array:
	var s: Dictionary = _ref()["sequenze"][i]
	var sc: Scena = _scena(s["stato"], 0, 0.0, "ready", null, 0, RegistratorePittore.new(null))
	return Cartelloni.new(sc).sequenza()


func test_facce() -> void:
	var male: Array[String] = []
	var seqs: Array = [_seq(0), _seq(1)]
	for f in _ref()["facce"]:
		var reg: RegistratorePittore = RegistratorePittore.new(null)
		var s: Dictionary = _ref()["sequenze"][int(f["s"])]
		var sc: Scena = _scena(s["stato"], 0, 0.0, "ready", null, 0, reg)
		Cartelloni.new(sc).faccia(seqs[int(f["s"])][int(f["i"])], 100, f["w"], 40)
		var d: String = _diverse(f["calls"], reg.chiamate)
		if d != "":
			male.append("stadio %d, cartellone %d, larghezza %d: %s" % [f["s"], f["i"], f["w"], d])
	ok("%d facce di cartellone (icona o stemma e testo piu' lungo che ci sta) uguali alla PWA" % _ref()["facce"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))


func test_cartelloni() -> void:
	var male: Array[String] = []
	var seq: Array = _seq(0)
	var stato: Dictionary = _ref()["sequenze"][0]["stato"]
	var ritagli: int = 0
	for c in _ref()["cartelloni"]:
		var reg: RegistratorePittore = RegistratorePittore.new(null)
		var cx: int = 137 if int(c["wx"]) == 2 else 0
		var sc: Scena = _scena(stato, int(c["wx"]), c["tick"], c["mode"], c["team"], cx, reg)
		var cart: Cartelloni = Cartelloni.new(sc)
		sc.ritagli = []
		cart.disegna_cartellone(100, 100 + int(c["w"]), 40, int(c["k"]), int(c["st"]), seq, int(c["off"]))
		var nome: String = "st %d, k %d, off %d, wx %d, w %d, tick %s, %s" % [c["st"], c["k"], c["off"], c["wx"], c["w"], str(c["tick"]), c["mode"]]
		var atteso: Array = c["calls"]
		var i_clip: int = -1
		var i_rest: int = -1
		for i in atteso.size():
			if atteso[i][0] == "clip":
				i_clip = i
			elif atteso[i][0] == "restore":
				i_rest = i
		if i_clip < 0:
			var d: String = _diverse(atteso, reg.chiamate)
			if d != "" or not sc.ritagli.is_empty():
				male.append("%s: %s" % [nome, d if d != "" else "ritaglio inatteso"])
			continue
		# cambio di scritta: il contorno, poi il contenuto ritagliato (e le righe dei LED, che la PWA disegna subito dopo il ritaglio) e la neve
		ritagli += 1
		var area_att: Array = [atteso[i_clip][1], atteso[i_clip][2], atteso[i_clip][3], atteso[i_clip][4]]
		if sc.ritagli.size() != 1:
			male.append("%s: %d ritagli invece di 1" % [nome, sc.ritagli.size()])
			continue
		var area: Rect2 = sc.ritagli[0]["area"]
		if not Riferimenti.uguali([area.position.x, area.position.y, area.size.x, area.size.y], area_att):
			male.append("%s: area del ritaglio %s invece di %s" % [nome, str(area), str(area_att)])
			continue
		if not Riferimenti.uguali(atteso[0], reg.chiamate[0]):
			male.append("%s: contorno %s invece di %s" % [nome, str(reg.chiamate[0]), str(atteso[0])])
			continue
		var reg2: RegistratorePittore = RegistratorePittore.new(null)
		(sc.ritagli[0]["fn"] as Callable).call(reg2)
		var dopo: Array = atteso.slice(i_clip + 1, i_rest) + atteso.slice(i_rest + 1, i_rest + 5)   # contenuto + 3 righe LED e il filo di luce
		var d2: String = _diverse(dopo, reg2.chiamate)
		if d2 != "":
			male.append("%s: contenuto del ritaglio: %s" % [nome, d2])
	ok("%d cartelloni disegnati (striscioni, pannelli, LED fermi, in cambio di scritta con %d ritagli, alla meta) uguali alla PWA" % [_ref()["cartelloni"].size(), ritagli], male.is_empty(), "; ".join(male.slice(0, 3)))


func test_primo_piano() -> void:
	var male: Array[String] = []
	var seqs: Array = [_seq(0), _seq(1)]
	for f in _ref()["cine"]:
		var reg: RegistratorePittore = RegistratorePittore.new(null)
		var s: Dictionary = _ref()["sequenze"][int(f["s"])]
		var sc: Scena = _scena(s["stato"], 0, 0.0, "ready", null, 0, reg)
		Cartelloni.new(sc).cartellone_primo_piano(10, 10, f["w"], f["h"], seqs[int(f["s"])][int(f["i"])])
		var d: String = _diverse(f["calls"], reg.chiamate)
		if d != "":
			male.append("stadio %d, cartellone %d, %dx%d: %s" % [f["s"], f["i"], f["w"], f["h"], d])
	ok("%d cartelloni dei primi piani (cineBoard) uguali alla PWA" % _ref()["cine"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))
