extends Collaudo
## I lanci lunghi nell'app (docs/DIFFERENZE-NOTE.md): da 30 metri in su chi ha poco Sparo è meno preciso, chi è bravo resta com'era.
## Con le regole della PWA (tests/parita) non cambia nulla.


func area() -> String:
	return "motore"


func livello() -> String:
	return "rapido"


func test_chi_e_bravo_non_cambia() -> void:
	var uguali: bool = true
	for spa in [80.0, 85.0, 92.0, 99.0]:
		for metri in [20.0, 30.0, 36.0, 45.0, 60.0]:
			uguali = uguali and Lanci.lungo_k(spa, metri) == 1.0
	ok("da Sparo 80 in su la precisione resta la stessa a ogni distanza", uguali)


func test_sotto_i_trenta_metri_non_cambia() -> void:
	var uguali: bool = true
	for spa in [20.0, 45.0, 60.0, 79.0]:
		for metri in [5.0, 18.0, 29.9, 30.0]:
			uguali = uguali and Lanci.lungo_k(spa, metri) == 1.0
	ok("fino a 30 metri nessuno perde precisione", uguali)


func test_cresce_poco_alla_volta() -> void:
	var regolare: bool = true
	for i in 60:
		for j in 60:
			var k: float = Lanci.lungo_k(20.0 + i, 25.0 + j * 0.5)
			var meno_bravo: float = Lanci.lungo_k(19.0 + i, 25.0 + j * 0.5)
			var piu_lontano: float = Lanci.lungo_k(20.0 + i, 25.5 + j * 0.5)
			regolare = regolare and k >= 1.0 and k <= 1.0 + Lanci.LUNGO_ERR + 1e-9 and meno_bravo >= k and piu_lontano >= k and meno_bravo - k < 0.05 and piu_lontano - k < 0.08
	ok("l'errore cresce con la distanza e con lo Sparo che manca, senza scalini e con un tetto", regolare)


## Il cerchio della mira e il lancio vero usano lo stesso progetto: la regola deve arrivare fin lì.
func _sigma(spa: float, metri: float) -> float:
	var suite: SuiteMotore = SuiteMotore.new(1, 4242)
	var sim: MatchSim = suite.sim
	var th: GiocatoreSim = sim.t[0][0]
	th.s = th.s.duplicate()
	th.s.spa = spa
	th.x = 20.0
	th.y = Campo.MID
	sim.g.marker = null
	sim.vento.set_wind(0.0, 0.0)
	var sig: float = sim.lanci.plan_throw(th, 20.0 + metri, Campo.MID, 0)["sig"]
	suite.chiudi()
	return sig


func test_arriva_al_lancio_vero() -> void:
	for caso in [[60.0, 36.0], [60.0, 25.0], [88.0, 36.0]]:
		var app: float = _sigma(caso[0], caso[1])
		RegolePwa.solo_pwa = true
		var pwa: float = _sigma(caso[0], caso[1])
		RegolePwa.solo_pwa = false
		var atteso: float = Lanci.lungo_k(caso[0], caso[1])
		ok("Sparo %d a %d metri: dispersione ×%.2f rispetto alla PWA" % [caso[0], caso[1], atteso], pwa > 0.0 and absf(app / pwa - atteso) < 1e-9, "%.3f / %.3f" % [app, pwa])
	ok("un buon lanciatore resta molto più preciso di uno scarso", _sigma(88.0, 36.0) * 4.0 < _sigma(60.0, 36.0))
	RegolePwa.solo_pwa = true
	ok("con le regole della PWA non cambia nulla", Lanci.lungo_k(40.0, 50.0) == 1.0)
	RegolePwa.solo_pwa = false
