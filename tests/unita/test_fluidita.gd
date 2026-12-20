extends Collaudo


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_posizioni() -> void:
	var sim := MatchSim.new()
	var q := GiocatoreSim.new()
	sim.t[0].append(q)
	sim.g.mode = "play"
	sim.g.flight = {"sx": 0.0, "sy": 0.0, "tx": 3.0, "ty": 4.0}
	sim.g.disc.z = 0.0
	var o := DisegnoOmini.new(null, CameraPartita.new(), Effetti.new())
	q.x = 2.0
	o.movimento.acquisisci(sim)
	q.x = 2.25
	sim.g.disc.x = 0.5
	sim.g.disc.y = 1.0
	o.movimento.interpola(sim.g, Punto.SIM_STEP / 2.0, true)
	uguale("atleta a metà passo", 2.125, o.movimento.posizione(q).x)
	uguale("disco a metà passo", 0.25, o.movimento.disco_visivo.x)
	uguale("fisica invariata", 2.25, q.x)
	o.p = Pittore.new(RegistroDisegno.new())
	o.cam.s = 8.0
	o.disegna_disco(sim)
	uguale("disco disegnato a metà passo su entrambi gli assi", Vector2(2, 2), o.disc_scr)
	sim.g.flight = null
	sim.g.holder = q
	o.movimento.interpola(sim.g, 0.0, true)
	uguale("presa senza ritardo", 2.25, o.movimento.posizione(q).x)
	sim.chiudi()


func test_scia() -> void:
	var o := DisegnoOmini.new(null, CameraPartita.new(), Effetti.new())
	for hz: int in [60, 90, 120]:
		var volo := {}
		for i in range(hz + 1):
			o._tick = float(i) / hz
			o.movimento.campiona_scia(volo, Vector3.ZERO, o._tick)
		ok("durata scia a %d Hz" % hz, absf(1.0 - o.movimento.scia[0].t - 11.0 / 60.0) < 1.0 / hz)
	o.movimento.campiona_scia({}, Vector3.ONE, 1.0)
	uguale("il secondo lancio riparte senza scia", 1, o.movimento.scia.size())


func test_replay_e_particelle() -> void:
	var sim := MatchSim.new()
	var fx := Effetti.new()
	var o := DisegnoOmini.new(null, CameraPartita.new(), fx)
	o.movimento.campiona_scia({}, Vector3.ZERO, 0.0)
	sim.g.tick = 2.5
	o.disegna_giocatori(sim, 0.01, {"pal": {}, "uni": []}, {}, false, true)
	uguale("tempo visivo del replay", 2.5, o._tick)
	ok("il replay non trascina la scia della partita", o.movimento.scia.is_empty())
	sim.chiudi()
	for vita: float in [0.01, 0.4, 0.02, 0.8]:
		fx.add_fx({"life": vita, "t": "ring"})
	fx.update_fx(0.1)
	uguale("solo le particelle vive", 2, fx.parts.size())
	ok("l'ordine di disegno resta invariato", fx.parts[0].life < fx.parts[1].life)


func test_celle_pubblico() -> void:
	var sc := Scena.new()
	sc.uni = Stadio.UNI_BASE
	var pub := Pubblico.new(sc)
	var celle := {}
	var coerenti := true
	for meteo in 3:
		sc.wx = meteo
		for i in 512:
			var h: int = sc.ihash(i, 7)
			var t: int = i % 3 - 1
			var chiave := pub.chiave_fan(h, t, false, false, false, false, 0.0)
			var reg := pub.disegna_registro(h, t, false, {})
			var disegno := [reg.rett, reg.colori]
			if celle.has(chiave) and celle[chiave] != disegno:
				coerenti = false
			celle[chiave] = disegno
	ok("celle condivise solo a parità di disegno nei tre meteo", coerenti and celle.size() < 1536)


func test_cadenza_in_volo() -> void:
	var sim := MatchSim.new()
	sim.g.mode = "play"
	sim.g.flight = {}
	var q := GiocatoreSim.new()
	sim.t[0].append(q)
	for hz: int in [60, 90, 120]:
		var movimento := MovimentoVisivo.new()
		var resto := 0.0
		var regolare := true
		q.x = 0.0
		sim.g.disc.x = 0.0
		for i in range(1, hz + 1):
			resto = sim.punto.advance_simulation(resto, 1.0 / hz, func(dt: float) -> bool:
				movimento.acquisisci(sim)
				q.x += dt * 6.0
				sim.g.disc.x += dt * 18.0
				return true)
			movimento.interpola(sim.g, resto, hz > 60)
			var tempo := maxf(0.0, float(i) / hz - (Punto.SIM_STEP if hz > 60 else 0.0))
			regolare = regolare and is_equal_approx(movimento.posizione(q).x, tempo * 6.0)
			regolare = regolare and is_equal_approx(movimento.disco(sim.g).x, tempo * 18.0)
		ok("corsa e volo uniformi a %d Hz" % hz, regolare)
		# La pausa annulla l'interpolazione anche quando resta una frazione di passo.
		sim.g.paused = true
		movimento.interpola(sim.g, 0.001, true)
		uguale("pausa allineata al motore a %d Hz" % hz, 18.0, movimento.disco(sim.g).x)
		sim.g.paused = false
	sim.chiudi()


func test_pioggia() -> void:
	var identiche := true
	for i in range(-80, 61):
		var sl := i / 100.0
		var scarti := Vector4i(0, Scena.ri(sl), Scena.ri(sl * 2), Scena.ri(sl * 3))
		for lunghezza in [2, 4]:
			var pixel: Array[Vector2i] = []
			for tratto in Meteo._tratti(scarti, lunghezza, true):
				for j in tratto.z:
					pixel.append(Vector2i(tratto.x, tratto.y + j))
			identiche = identiche and pixel.size() == lunghezza
			for j in lunghezza:
				identiche = identiche and pixel[j] == Vector2i(scarti[j], j)
	ok("stessi pixel per gocce corte e lunghe con 141 inclinazioni", identiche)


func test_cerchi() -> void:
	var registro := RegistroDisegno.new()
	var pittore := Pittore.new(registro)
	var identici := true
	for raggio in [4, 7, 9, 11, 16, 32]:
		for tratteggio in [0, 2, 3]:
			registro.svuota()
			pittore.pring(32.4, 23.8, raggio, 4, "#ffffff", 3, tratteggio)
			var rett := registro.rett.duplicate()
			registro.svuota()
			# Un arco esplicito percorre sempre il calcolo completo.
			pittore.pring(32.4, 23.8, raggio, 4, "#ffffff", 3, tratteggio, 0.0, 6.2832)
			identici = identici and registro.rett == rett
	ok("cerchi di mira e possesso identici, inclusi i pixel sovrapposti", identici)


func test_braccia_pubblico() -> void:
	var sc := Scena.new()
	sc.uni = Stadio.UNI_BASE
	var pub := Pubblico.new(sc)
	for meteo in 3:
		sc.wx = meteo
		var atlante := AtlanteTifosi.new()
		var identici := true
		for i in 180:
			var h := sc.ihash(i, 7)
			var t := i % 3 - 1
			var dietro := i % 5 == 0
			var lontano := i % 4 == 0
			var buio := -0.15 if i % 7 == 0 else 0.0
			var cella := atlante.cella_tifoso(pub, h, t, dietro, lontano, buio) + 1
			var area := Rect2i((cella % atlante.COLONNE) * atlante.CW, (cella / atlante.COLONNE) * atlante.CH, atlante.CW, atlante.CH)
			var reg := pub.disegna_registro(h, t, false, {"back": dietro, "far": lontano, "dark": buio, "arms": true})
			var attesa := Image.create_empty(atlante.CW, atlante.CH, false, Image.FORMAT_RGBA8)
			for k in reg.rett.size():
				var r := Rect2i(reg.rett[k])
				r.position += Vector2i(atlante.AX, atlante.AY)
				attesa.fill_rect(r, reg.colori[k])
			identici = identici and atlante.immagine.get_region(area).get_data() == attesa.get_data()
		ok("tifosi esultanti identici al disegno diretto, meteo %d" % meteo, identici)


## Segnalazione del 20/12/2026: «la visuale ogni tanto sembra tremare e scattare». Un fotogramma vero non dura mai esattamente 1/60 s (nemmeno a 60 Hz): il motore, a passi fissi,
## fa 0, 1 o 2 passi per fotogramma e chi corre a 6 m/s si ferma o salta di due passi. Con l'interpolazione (sempre accesa in partita) lo spostamento a schermo resta regolare.
func test_movimento_regolare_con_fotogrammi_irregolari() -> void:
	var caso := RandomNumberGenerator.new()
	for hz: int in [30, 60, 90, 120]:
		for scarto_ms: float in [0.5, 1.0, 2.0]:
			caso.seed = 11 + hz
			var sim := MatchSim.new()
			sim.g.mode = "play"
			var q := GiocatoreSim.new()
			sim.t[0].append(q)
			var movimento := MovimentoVisivo.new()
			var resto := 0.0
			var prima := 0.0
			var nominale: float = 6.0 / hz
			var peggiore := 0.0
			var passi_irregolari := 0
			for i in hz * 20:
				var conta := [0]
				resto = sim.punto.advance_simulation(resto, 1.0 / hz + caso.randf_range(-scarto_ms, scarto_ms) / 1000.0, func(dt: float) -> bool:
					movimento.acquisisci(sim)
					q.x += dt * 6.0
					conta[0] += 1
					return true)
				if hz <= 60 and conta[0] != maxi(1, 60 / hz):
					passi_irregolari += 1
				movimento.interpola(sim.g, resto, true)
				var x: float = movimento.posizione(q).x
				if i > 2:
					peggiore = maxf(peggiore, absf((x - prima) / nominale - 1.0))
				prima = x
			ok("a %d Hz con fotogrammi di ±%.1f ms lo spostamento a schermo non salta" % [hz, scarto_ms], peggiore < 0.15 * scarto_ms + 0.02, "scarto massimo %.0f%%" % (peggiore * 100.0))
			if hz <= 60 and scarto_ms >= 1.0:
				ok("a %d Hz con ±%.1f ms la prova e' significativa: il motore da solo sbaglia il numero di passi in qualche fotogramma" % [hz, scarto_ms], passi_irregolari > 0, "%d fotogrammi" % passi_irregolari)
			sim.chiudi()
