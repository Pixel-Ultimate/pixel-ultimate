extends Collaudo
## Parita' dello Stadio d'Oro con la PWA: tavolozza, sequenza dei cartelloni e chiamate di disegno di cielo, tetto, fronte, nastro, cornici, campo e primi piani, con e senza
## la festa della meta. Riferimento: tests/riferimenti/stadio_oro.json (tools/parita/genera-stadio-oro.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_tavolozza_e_cartelloni() -> void:
	var r: Dictionary = Riferimenti.carica("stadio_oro")
	var male: Array[String] = []
	for c in r["tavolozza"]:
		var o: Dictionary = StadioOro.tavolozza({"grass": "a", "grass2": "b", "dot": "c", "apron": "d", "apron2": "e", "line": "f", "dim": "g", "num": "h", "turf": "i", "gold": "j"}, int(c["wx"]))
		for k in c["pal"]:
			var suo: String = c["pal"][k]
			var mio: String = o[k]
			if suo != mio and (suo.length() < 2 or RegistratorePittore.colore_norm(suo) != RegistratorePittore.colore_norm(mio)):
				male.append("wx %d, %s: %s invece di %s" % [int(c["wx"]), k, mio, suo])
	ok("tavolozza dello Stadio d'Oro con sole, pioggia e neve", male.is_empty(), "; ".join(male.slice(0, 5)))
	var base: Array = range(8).map(func(i: int) -> Dictionary: return {"t": ["s%d" % i]})
	var mia: Array = StadioOro.sequenza(base).map(func(it: Dictionary) -> Dictionary: return {"bg": it.get("bg"), "ic": it.get("ic"), "t": it["t"]})
	ok("sequenza dei cartelloni", Riferimenti.conferma(mia, r, "sequenza"), str(mia))


func test_chiamate_di_disegno() -> void:
	var r: Dictionary = Riferimenti.carica("stadio_oro")
	var male: Array[String] = []
	var n: int = 0
	for c in r["casi"]:
		var par: Dictionary = c["par"]
		var reg: RegistratorePittore = RegistratorePittore.new(null)
		var sc: Scena = Scena.new()
		sc.p = reg
		sc.cam = CameraPartita.new()
		sc.cam.s = float(par["cam"][0])
		sc.cam.cx = int(par["cam"][1])
		sc.cam.oyi = int(par["cam"][2])
		sc.cam.vw = int(par["cam"][3])
		sc.cam.vh = int(par["cam"][4])
		sc.cam.bar = int(par["cam"][5])
		sc.g = StatoPartita.new()
		sc.g.tick = float(par["tick"])
		sc.g.mode = "banner" if par["festa"] else "ready"
		sc.g.banner = {"team": 0, "t": 3} if par["festa"] else null
		sc.x_lo = sc.cam.cx / sc.cam.s
		sc.x_hi = (sc.cam.cx + sc.cam.vw) / sc.cam.s
		match str(c["nome"]):
			"cielo":
				StadioOro.cielo(sc, int(par["top"]), int(par["bottom"]), sc.cam.vw)
			"tetto":
				StadioOro.tetto(sc, int(par["roofT"]), int(par["roofB"]), int(par["front"]))
			"fronte":
				StadioOro.fronte(sc, int(par["y0"]))
			"nastro":
				StadioOro.nastro(sc, int(par["y"]), int(par["h"]), sc.cam.vw, int(par["shift"]))
			"cornice":
				StadioOro.cornice(sc, int(par["a"]), int(par["b"]), int(par["y"]), int(par["k"]))
			"primo_piano":
				StadioOro.tetto_primo_piano(sc, int(par["w"]), int(par["top"]), int(par["roofH"]), int(par["front"]), float(par["shift"]))
			"campo":
				var x0: int = sc.sxw(0.0)
				var x1: int = sc.sxw(Campo.FIELD_L)
				StadioOro.campo_fermo(sc, x0, x1, sc.syw(0.0), sc.syw(Campo.FIELD_W))
				StadioOro.campo_festa(sc, x0, x1, sc.syw(0.0), sc.syw(Campo.FIELD_W))
		n += reg.chiamate.size()
		var attese: Array = c["calls"]
		var dove: String = ""
		if attese.size() != reg.chiamate.size():
			dove = "%d chiamate invece di %d" % [reg.chiamate.size(), attese.size()]
		for i in mini(attese.size(), reg.chiamate.size()):
			var a: Array = attese[i]
			var m: Array = reg.chiamate[i]
			var uguali: bool = reg.canonica(a) == reg.canonica(m) if a[0] == "px" and m[0] == "px" else _simili(a, m)
			if not uguali:
				dove += " prima differenza alla %d: %s invece di %s" % [i, str(m), str(a)]
				break
		if dove != "":
			male.append("%s (festa %s, tick %s): %s" % [c["nome"], str(par["festa"]), str(par["tick"]), dove])
	ok("%d chiamate di disegno uguali alla PWA in %d casi" % [n, (r["casi"] as Array).size()], male.is_empty(), "; ".join(male.slice(0, 4)))


## PWA: careerVenue(m). L'impianto e' d'oro solo con il premio acceso e uno stadio di livello 6.
func test_solo_al_livello_massimo_con_il_premio() -> void:
	var casi: Array = Riferimenti.carica("carriera_partita")["casi"]
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	var sv: StatoCarriera = AvvioCarriera.avvia(casi[0]["nome"], ctx, {"coach": null})
	for giornata in 20:
		sv.d["round"] = giornata
		if GiroStagione.next_match(sv) != null and EconomiaPartita.venue_of(sv) == "H":
			break
	var vip: Callable = func(livello_stadio: int, premio: Variant) -> bool:
		sv.d["fac"]["stad"] = livello_stadio
		ctx.stadio_oro = Callable() if premio == null else func() -> bool: return premio
		return PartitaCarriera.career_venue(sv, ctx, null).get("vip") == true
	ok("in casa", EconomiaPartita.venue_of(sv) == "H")
	ok("d'oro al livello massimo con il premio", vip.call(5, true))
	ok("non sotto il livello massimo, col premio spento o senza gancio", not vip.call(4, true) and not vip.call(5, false) and not vip.call(5, null))


## Riflessi e fari hanno coordinate decimali: si confrontano con una tolleranza minima.
func _simili(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 0.001
	if a is Array and b is Array:
		var x: Array = a
		var y: Array = b
		if x.size() != y.size():
			return false
		for i in x.size():
			if not _simili(x[i], y[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b
