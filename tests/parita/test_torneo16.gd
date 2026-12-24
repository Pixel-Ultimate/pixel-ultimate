extends Collaudo
## Parita' P0 del torneo a 16 squadre con la PWA (t16Begin, t16Round, t16User, t16Quarters): sorteggio dei gironi, ogni turno fino al campione, con e senza finale per il 3° posto, con la tua partita giocata o
## simulata. Si confronta tutto lo stato dopo ogni turno. Riferimento: tests/riferimenti/carriera_torneo16.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


func test_torneo_a_16() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_torneo16")
	var male: Array[String] = []
	for c in r["casi"]:
		var R: Rng = Rng.new(int(c["s"]) * 7 + 1)
		for i in 16:   # le forze e i gruppi li ha estratti il generatore con lo stesso flusso: qui si prendono dal riferimento e si salta lo stesso numero di estrazioni
			R.prossimo()
			R.prossimo()
		if int(c["s"]) % 4 != 0:
			R.prossimo()   # la scelta della tua squadra
		var rates: Dictionary = c["rates"]
		var grps: Dictionary = c["grps"]
		var ctx: Dictionary = {"rate": func(t: String) -> float: return float(rates[t]), "grp": func(t: String) -> String: return str(grps[t]), "bronze": c["bronze"],
				"play": func(a: String, b: String) -> Array:
					var sa: int = int(floorf(R.prossimo() * 8.0))
					var sb: int = int(floorf(R.prossimo() * 8.0))
					if sa == sb:
						sa += 1
					return [a, b, sa, sb, a if sa > sb else b]}
		var N: Dictionary = Torneo16.begin(ctx, c["teams"], c["me"])
		var d: String = Riferimenti.differenza(N, c["snaps"], 0, [], "/N0")
		var k: int = 0
		while d == "" and int(N["rd"]) < 7:
			var u: Variant = Torneo16.user(N, c["me"])
			d = Riferimenti.differenza(u, c["rec"][k], "u", [], "/user%d" % k)
			if d != "":
				break
			Torneo16.gioca_turno(ctx, N, c["rec"][k]["r"])
			k += 1
			d = Riferimenti.differenza(N, c["snaps"], k, [], "/N%d" % k)
		if d != "":
			male.append("caso %d: %s" % [int(c["s"]), d])
	ok("torneo a 16 identico alla PWA (%d tornei, ogni turno)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
