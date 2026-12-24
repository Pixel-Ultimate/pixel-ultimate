extends Collaudo
## Parita' del cruscotto della carriera: la linea delle giornate e «Questa settimana», dopo ogni partita di due stagioni di quattro carriere (Italia con EUCF, USA, lega europea).
## Riferimento: tests/riferimenti/cruscotto.json (tools/parita/genera-cruscotto.js).


func area() -> String:
	return "carriera"


var _seme: int = 9000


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


## "" se tutti i passi coincidono, altrimenti il primo diverso.
func _gioca(r: Dictionary) -> String:
	_seme = 9000
	var ctx: ContestoCarriera = ContestoCarriera.new(1)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	_semina(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia(str(r["team"]), ctx, {"coach": null})
	sv.d["diff"] = "easy"
	AllenamentiCarriera.prog_of(sv)["on"] = true
	var passi: Array = r["passi"]
	var stato: Dictionary = {"i": 0, "male": "", "g": 0}
	var foto: Callable = func() -> void:
		var i: int = stato["i"]
		stato["i"] = i + 1
		if stato["male"] != "":
			return
		var mio: Dictionary = {"linea": Cruscotto.linea(sv, ctx), "todo": Cruscotto.da_fare(sv)}
		if i >= passi.size() or not Riferimenti.conferma(mio, passi, i):
			stato["male"] = "passo %d: %s invece di %s" % [i, str(mio), str(passi[i] if i < passi.size() else "niente")]
	var gioca: Callable = func() -> void:
		_semina(ctx)
		AllenamentiCarriera.auto_train(sv, ctx)
		RosaLinee.auto_lines(sv)
		RosaLinee.fix_lines(sv)
		PartitaCarriera.simula(sv, ctx)
		foto.call()
		_scelte(sv, ctx)
		stato["g"] += 1
	foto.call()
	_scelte(sv, ctx)
	for s in 2:
		stato["g"] = 0
		while not Js.vero(sv.d.get("done")) and stato["g"] < 48 and stato["male"] == "":
			gioca.call()
		_semina(ctx)
		if Eucf.open_season_europe(sv, ctx):
			foto.call()
			while Eucf.eu_active(sv) and stato["g"] < 80 and stato["male"] == "":
				gioca.call()
		_semina(ctx)
		if stato["male"] != "" or not GiroStagione.new_season(sv, ctx):
			break
		foto.call()
		_scelte(sv, ctx)
	if stato["male"] == "" and stato["i"] != passi.size():
		return "%d passi invece di %d" % [stato["i"], passi.size()]
	return stato["male"]


func test_cruscotto() -> void:
	for r in Riferimenti.carica("cruscotto"):
		var male: String = _gioca(r)
		ok("linea delle giornate e «Questa settimana» identiche alla PWA: %s" % r["team"], male == "", male)
