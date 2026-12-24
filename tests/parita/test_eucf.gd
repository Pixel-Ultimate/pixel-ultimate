extends Collaudo
## Parita' P0 dell'EUCF con la PWA (36-europa/01-eucf.js): il campo (euField, euPick con le forze che cambiano di edizione), il sorteggio, ogni tua partita (euRecord: premi, eliminazioni, prossima partita,
## titolo) fino alla fine del torneo. Undici carriere con risultati diversi (italiane, delle leghe europee e Women). Riferimento: tests/riferimenti/carriera_eucf.json (tools/parita/genera-carriera.js).

func area() -> String:
	return "campionati"


func test_eucf() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_eucf")
	var male: Array[String] = []
	for c in r["casi"]:
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		Eucf.collega(ctx)
		var sv: StatoCarriera = AvvioCarriera.inizia(c["nome"], ctx, {"coach": null})
		sv.d["euUnlocked"] = true
		sv.d["eu"] = Eucf.new_eu(sv, sv.season)
		sv.d["event"] = "eu"
		sv.d["cash"] = 500
		ctx.rng = Rng.new(int(c["seme2"]))
		var R2: Rng = Rng.new(int(c["seme2"]) + 1)
		var d: String = ""
		for k in c["passi"].size():
			var passo: Dictionary = c["passi"][k]
			var m: Variant = GiroStagione.next_match(sv)
			if passo.get("fine"):
				d = Riferimenti.prima_differenza(m, null, [], "/fine")
				if d == "":
					d = Riferimenti.differenza(sv.d["eu"], passo, "eu", [], "/eu-fine")
				break
			if m == null:
				d = "passo %d: nessuna avversaria" % k
				break
			var win: bool = R2.prossimo() < float(c["pv"])
			var a: int = int(floorf(R2.prossimo() * 5.0))
			var su: int = (11 - a) if win else int(floorf(R2.prossimo() * 10.0))
			var so: int = int(floorf(R2.prossimo() * 10.0)) if win else (11 - a)
			var ros: Variant = null
			if m.get("roster") != null:
				ros = (m["roster"] as Array).map(func(o: Dictionary) -> String: return o["full"]).slice(0, 3)
			d = Riferimenti.differenza({"name": m["name"], "label": m["label"], "power": m.get("power"), "roster": ros}, passo, "m", [], "/avversaria%d" % k)
			if d != "":
				break
			var msg: String = Eucf.eu_record(sv, ctx, win, su, so)
			d = Riferimenti.prima_differenza({"win": win, "su": su, "so": so, "msg": msg, "eu": sv.d["eu"], "cash": sv.cash, "eup": sv.d.get("eup"), "rep": sv.rep, "troph": sv.d.get("troph"), "news": (sv.d["news"] as Array).slice(0, 2)},
					{"win": passo["win"], "su": passo["su"], "so": passo["so"], "msg": passo["msg"], "eu": passo["eu"], "cash": passo["cash"], "eup": passo["eup"], "rep": passo["rep"], "troph": passo["troph"], "news": passo["news"]}, [], "/passo%d" % k)
			if d == "":
				d = Riferimenti.differenza(ctx.rng.prossimo(), passo, "next", [], "/caso%d" % k)
			if d != "":
				break
			if sv.d["eu"]["state"] != "on":
				break
		if d != "":
			male.append("%s: %s" % [c["nome"], d])
	ok("EUCF identico alla PWA (%d carriere, campo, sorteggio e ogni partita)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 4)))
