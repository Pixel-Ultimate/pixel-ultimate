extends Collaudo
## Parita' della conferenza stampa e dei consigli con la PWA: contesto, domanda, effetti di ogni risposta, elenco dei consigli, il consiglio scelto e i testi dei fumetti.
## Riferimento: tests/riferimenti/carriera_stampa.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func _prepara(sv: StatoCarriera, set: Dictionary) -> void:
	for k in ["cash", "played", "round", "season", "mkN", "mkSeen"]:
		sv.d[k] = int(set[k])
	for k in ["fans", "mor"]:
		sv.d[k] = float(set[k])
	sv.d["tTeam"] = set["tTeam"]
	sv.d["diff"] = set["diff"]
	sv.d["fac"] = (set["fac"] as Dictionary).duplicate()
	sv.d["obj"] = (set["obj"] as Dictionary).duplicate() if set["obj"] is Dictionary else null
	sv.d["po"] = {"wasFinal": true} if set["wasFinal"] else null
	for i in sv.squad.size():
		var v: Array = set["sq"][i]
		var p: Dictionary = sv.squad[i]
		p["inj"] = int(v[0])
		p["abs"] = 1 if int(v[1]) and int(v[0]) else 0
		p["cond"] = float(v[2])
		p["mood"] = int(v[3])
		p["idle"] = int(v[4])
		p["m"] = {"g": int(v[5]), "a": int(v[6]), "dif": int(v[7]), "pts": int(v[8])}
		p["lm"] = {"g": int(v[5]), "a": int(v[6]), "b": int(v[7])} if int(v[8]) and int(v[9]) else null


func test_conferenza_e_consigli_come_nella_pwa() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_stampa")
	var male: Array[String] = []
	var passi: int = 0
	var aperte: int = 0
	for c in r["casi"]:
		var sv: StatoCarriera = AvvioCarriera.avvia(c["nome"], ContestoCarriera.new(int(c["seme"])), {"coach": null})
		var n: int = 0
		for p in c["passi"]:
			n += 1
			passi += 1
			_prepara(sv, p["set"])
			var linea: Array = (sv.d["lineO"] as Array).duplicate()
			if p["set"]["rotta"]:
				sv.d["lineO"] = linea.slice(0, 6)
			var testi: Array = []
			for k in 4:
				testi.append(Consigli.testo(sv, k * 3))
			var consigli: Array = Consigli.lista(sv)
			var ctx: Dictionary = ConferenzaStampa.contesto(sv, p["win"], int(p["su"]), int(p["so"]), p["opp"])
			var pr: Dictionary = ConferenzaStampa.domanda(sv, ctx)
			var merita: bool = ConferenzaStampa.merita(ctx)
			aperte += int(merita)
			var eff: String = ConferenzaStampa.applica(sv, pr["opts"][int(p["scelta"])])
			var mio: Dictionary = {"consigli": consigli, "testi": testi, "ctx": ctx, "merita": merita, "pr": pr, "eff": eff, "mor": sv.mor, "fans": sv.d["fans"],
				"umori": sv.squad.map(func(g: Dictionary) -> Array: return [int(g["mood"]), int(g["idle"])])}
			var suo: Dictionary = {}
			for k in mio:
				suo[k] = p[k]
			var d: String = Riferimenti.prima_differenza(mio, suo)
			sv.d["lineO"] = linea
			if d != "":
				male.append("%s, passo %d: %s" % [c["nome"], n, d])
				break
	ok("conferenza stampa e consigli identici alla PWA (%d situazioni, %d con conferenza)" % [passi, aperte], male.is_empty() and aperte > 0 and aperte < passi, "; ".join(male.slice(0, 5)))
	uguale("i testi dei fumetti", "", Riferimenti.differenza(Consigli.TIPS, r, "tips"))
	uguale("le lezioni di «Scopri di più»", "", Riferimenti.differenza(Consigli.TIP_LES, r, "lezioni"))


func test_fumetto_una_volta_sola() -> void:
	var sv: StatoCarriera = StatoCarriera.new()
	sv.d["team"] = "Prova"
	uguale("la prima volta c'e' il testo", Consigli.TIPS["roster"], Consigli.prendi_fumetto(sv, "roster"))
	uguale("la seconda no", "", Consigli.prendi_fumetto(sv, "roster"))
	uguale("le altre schermate restano", Consigli.TIPS["market"], Consigli.prendi_fumetto(sv, "market"))
