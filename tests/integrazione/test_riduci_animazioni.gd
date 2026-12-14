extends Collaudo
## «Riduci animazioni» e scossa dello schermo: con l'impostazione del sistema accesa (qui forzata) la partita non ha replay, scossa ne' luci della festa,
## la festa del titolo resta sul fotogramma fermo; spenta, la scossa dura tre decimi e si smorza (PWA: 90-avvio/01-ciclo-principale.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_scossa() -> void:
	var s: Scossa = Scossa.new()
	ok("senza colpi il disegno sta fermo", s.passo(0.05) == Vector2.ZERO)
	s.colpo(9.0)
	var massimo: float = 0.0
	for i in 5:
		var v: Vector2 = s.passo(0.05)
		massimo = maxf(massimo, maxf(absf(v.x), absf(v.y)))
	ok("un colpo sposta il disegno, mai oltre 0,45 volte la sua forza", massimo > 0.0 and massimo <= 4.0, str(massimo))
	s.passo(0.1)
	ok("dopo tre decimi e' finita", s.resta == 0.0 and s.passo(0.05) == Vector2.ZERO)
	s.colpo(9.0)
	s.passo(0.15)
	s.colpo(3.0)
	ok("un colpo piccolo non cancella quello grande ancora in corso", is_equal_approx(s.ampiezza, 4.5) and s.resta == Scossa.DURATA, str(s.ampiezza))
	s.ridotta = true
	s.resta = 0.0
	s.colpo(9.0)
	ok("con «riduci animazioni» nessuna scossa", s.passo(0.05) == Vector2.ZERO)


func test_partita_e_festa() -> void:
	Animazioni.forzato = 1
	var p: Node = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	await albero.process_frame
	var ses: SessioneMotore = p.get("sessione")
	ok("la partita spegne replay, scene lunghe, scossa e luci", ses.replay.riduci_animazioni and ses.stacco.riduci_animazioni and (p.get("scossa") as Scossa).ridotta and StadioOro.fermo)
	p.queue_free()
	await albero.process_frame
	Animazioni.forzato = 0
	p = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	await albero.process_frame
	ses = p.get("sessione")
	var scossa: Scossa = p.get("scossa")
	(p.get("sim") as MatchSim).ganci.emetti("shake", [7])
	ok("senza l'impostazione restano replay e luci, e la meta scuote lo schermo", not ses.replay.riduci_animazioni and not StadioOro.fermo and scossa.resta > 0.0)
	p.queue_free()
	await albero.process_frame
	Animazioni.forzato = -1


func test_campioni_replay() -> void:
	var sim: MatchSim = MatchSim.new()
	var replay: ReplayMeta = ReplayMeta.new(sim)
	sim.g.mode = "banner"
	sim.g.banner = {"t": 5.0}
	var fr: Array = []
	for i in 49:
		fr.append({"t": 2.0 + i / 30.0})
	for hz in [30, 60, 90, 120]:
		replay.on = {"fr": fr, "t": 0.0}
		var esatto: bool = true
		for i in range(ceili(ReplayMeta.RP_DUR * hz) + 2):
			var passo: Dictionary = replay.applica(1.0 / hz)
			var tt: float = fr[0]["t"] + replay.on["t"]
			var j: int = 0
			while j + 1 < fr.size() and fr[j + 1]["t"] <= tt:
				j += 1
			var b: Variant = fr[j + 1] if j + 1 < fr.size() else null
			var f: float = (tt - fr[j]["t"]) / (b["t"] - fr[j]["t"]) if b != null else 0.0
			esatto = esatto and is_same(passo["a"], fr[j]) and is_same(passo["b"], b) and passo["f"] == f
		ok("stessi campioni e interpolazione a %d Hz anche al riavvio" % hz, esatto)
	replay.chiudi()
	sim.chiudi()
