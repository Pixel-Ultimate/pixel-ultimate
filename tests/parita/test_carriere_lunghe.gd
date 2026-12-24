extends Collaudo
## Parita' di carriere lunghe: tre stagioni intere (campionato, coppa europea, estate, mercato delle avversarie), partita per partita, in Italia, USA, Belgio, Germania e Regno Unito,
## anche femminili, senza spendere, con la rosa ridotta a 16 e con strutture e staff al massimo (anche dominando, col vantaggio in campo); il caso si risemina prima di ogni passo. Sono le carriere dei punti fissi
## dell'economia (legacy-pwa/tools/bilanci). Le soglie non si ripetono qui: valgono per il seme della prova della PWA e, con carriere identiche, Godot non puo' dare numeri diversi.
## Riferimento: tests/riferimenti/carriere_lunghe.json (tools/parita/genera-bilanci.js).

func area() -> String:
	return "carriera"


func livello() -> String:
	return "completo"


var _seme: int = 5000


func _semina(ctx: ContestoCarriera) -> void:
	_seme += 1
	ctx.rng = Rng.new(_seme)


func _scelte(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var sp: Variant = sv.d.get("sp")
	if sp is Dictionary and sp.get("off") is Array:
		Sponsor.sp_choose(sv, 1)
	var k: int = 0
	while sv.d.get("evt") is Dictionary and k < 3:
		k += 1
		Dinamica.evt_answer(sv, ctx, 0)
	sv.d["evt"] = null


func _massimo(sv: StatoCarriera) -> void:
	for k in Economia.FAC:
		sv.d["fac"][k] = Economia.FAC_MAX
	if not (sv.d.get("staff") is Dictionary):
		sv.d["staff"] = {}
	for k in Staff.STAFF:
		sv.d["staff"][k] = Staff.STAFF_MAX


## Una carriera giocata come in pagina-economia.js. `fermo` e' la prima partita diversa dal riferimento ("" se tutto uguale).
func _gioca(r: Dictionary) -> Dictionary:
	var caso: Dictionary = r["caso"]
	_seme = 5000
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	_semina(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia(str(r["team"]), ctx, {"coach": null})
	sv.d["diff"] = "easy"
	AllenamentiCarriera.prog_of(sv)["on"] = true
	_scelte(sv, ctx)
	var pieno: bool = Js.vero(caso.get("pieno"))
	if pieno:
		_massimo(sv)
		sv.cash = maxi(sv.cash, 450)
	var stagioni: Array = []
	var fermo: String = ""
	var attese: Array = r["stagioni"]
	for s in 3:
		var venduto: int = 0
		if Js.vero(caso.get("trim")):
			while sv.squad.size() > int(caso["trim"]):
				var peggiori: Array = Js.ordina_stabile(sv.squad.duplicate(), func(a: Dictionary, b: Dictionary) -> float: return float(Overall.ovr(a) - Overall.ovr(b)))
				var c: int = sv.cash
				if not VitaGiocatori.sell_player(sv, sv.squad.find(peggiori[0])):
					break
				venduto += sv.cash - c
		var st: Dictionary = {"c0": sv.cash, "min": sv.cash, "rosso": 0, "esonero": false, "vendite": venduto, "partite": []}
		var rif: Array = attese[s]["partite"] if s < attese.size() else []
		var gioca: Callable = func() -> void:
			_semina(ctx)
			if pieno:
				_massimo(sv)
			AllenamentiCarriera.auto_train(sv, ctx)
			RosaLinee.auto_lines(sv)
			RosaLinee.fix_lines(sv)
			ctx.vantaggio = float(caso.get("vantaggio", 0))
			PartitaCarriera.simula(sv, ctx)
			ctx.vantaggio = 0.0
			_scelte(sv, ctx)
			st["min"] = mini(st["min"], sv.cash)
			if sv.cash < 0:
				st["rosso"] += 1
			if sv.d.get("fired") is Dictionary:
				st["esonero"] = true
			st["partite"].append([sv.cash, sv.squad.size(), int(Js.arrotonda(Forza.squad_power(sv) * 10.0)), sv.round])
		var g: int = 0
		var controlla: Callable = func(n: int) -> String:
			var mio: Variant = st["partite"][n - 1]
			var suo: Variant = rif[n - 1] if n <= rif.size() else "niente"
			return "" if n <= rif.size() and Riferimenti.uguali(mio, suo) else "stagione %d partita %d: [crediti, rosa, forza x10, giornata] %s invece di %s" % [s + 1, n, str(mio), str(suo)]
		while not Js.vero(sv.d.get("done")) and g < 48 and not st["esonero"] and fermo == "":
			gioca.call()
			g += 1
			fermo = controlla.call(g)
		if fermo != "":
			break
		var prossimo: Variant = sv.d.get("next")
		st["eu"] = prossimo is Dictionary and Js.vero(prossimo.get("qual"))
		_semina(ctx)
		if not st["esonero"] and Eucf.open_season_europe(sv, ctx):
			while Eucf.eu_active(sv) and not st["esonero"] and g < 80:
				gioca.call()
				g += 1
				fermo = controlla.call(g)
				if fermo != "":
					break
		if fermo != "":
			break
		prossimo = sv.d.get("next")
		st["sr"] = sv.sr
		st["rank"] = prossimo["rank"] if prossimo is Dictionary else null
		st["titolo"] = prossimo is Dictionary and Js.vero(prossimo.get("tit"))
		st["c1"] = sv.cash
		stagioni.append(st)
		var d: String = Riferimenti.differenza(st, attese, s, [], "/stagione%d" % (s + 1))
		if d != "":
			fermo = d
			break
		if st["esonero"]:
			break
		_semina(ctx)
		if not GiroStagione.new_season(sv, ctx):
			break
		_scelte(sv, ctx)
	return {"caso": caso, "team": r["team"], "fermo": fermo}


func test_carriere_lunghe() -> void:
	for r in Riferimenti.carica("carriere_lunghe"):
		var x: Dictionary = _gioca(r)
		var nome: String = "%s%s%s" % [x["team"], " al massimo" if Js.vero(x["caso"].get("pieno")) else "", " con la rosa a 16" if Js.vero(x["caso"].get("trim")) else ""]
		if Js.vero(x["caso"].get("vantaggio")):
			nome += " e vantaggio in campo"
		ok("tre stagioni identiche alla PWA: %s" % nome, x["fermo"] == "", x["fermo"])
