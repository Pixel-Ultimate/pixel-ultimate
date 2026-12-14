extends Collaudo


func area() -> String:
	return "motore"


func test_anticipo_torneo_blocca_la_direzione_e_poi_restituisce_il_controllo() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "anticipo-A"), GenerazioneRose.make_roster(60, "anticipo-B"), {"rec": 1, "lvl": 1})
	var ses: SessioneMotore = SessioneMotore.new(sim)
	var g: StatoPartita = sim.g
	var p: GiocatoreSim = sim.t[0][0]
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.pull = null
	g.walk = null
	g.freeze = 0.0
	g.scheme_open = false
	g.holder = sim.t[1][0]
	g.ctrl_h = g.holder
	g.ctrl = p
	p.x = 50.0
	p.y = 18.0
	ses.comando("dir_difesa", [1.0, 0.0])
	ses.comando("pulsante_difesa", [true])
	ok("il comando fuori dal torneo non avvia l'anticipo", not sim.ia_def.in_anticipo(p))

	g.opt["difesa_torneo"] = true
	ses.comando("pulsante_difesa", [true])
	ok("il comando in torneo avvia l'anticipo sul difensore selezionato", sim.ia_def.in_anticipo(p))
	sim.ia_def.auto_ctrl()
	ok("il controllo automatico rispetta la selezione durante l'anticipo", g.ctrl == p)
	ses.comando("dir_difesa", [-1.0, 0.0])
	for i in 6:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("invertire il comando durante il passo non inverte il movimento", p.x > 50.0 and p.vx > 0.0)
	for i in 8:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("durante il recupero il passo non può più intercettare né ripartire", not sim.ia_def.in_anticipo(p) and not sim.ia_def.anticipo_pronto())
	for i in 20:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("dopo il recupero si può anticipare di nuovo", sim.ia_def.anticipo_pronto())
	ses.comando("dir_difesa", [1.0, 0.0])
	sim.ia_def.update_defenders(1.0 / 60.0)
	var fermo: float = p.x
	ses.comando("dir_difesa", [null])
	ok("il comando resta pronto subito dopo il rilascio", sim.ia_def.anticipo_pronto())
	g.ctrl = sim.t[0][1]
	ok("il nuovo difensore non eredita la direzione", not sim.ia_def.anticipo_pronto())
	g.ctrl = p
	for i in 30:
		sim.ia_def.update_defenders(1.0 / 60.0)
	vicino("al rilascio resta sulla linea scelta", fermo, p.x)
	ok("il difensore manuale copre la linea", sim.ia_def.copre_linea(p))
	ok("senza direzione il comando resta inattivo", not sim.ia_def.anticipo_pronto())
	for i in 20:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("scaduta la tenuta riprende la marcatura", not sim.ia_def.copre_linea(p))
	var volo: Dictionary = {"team": 1, "high": true, "tx": p.x, "ty": p.y}
	vicino("il salto dal punto di presa allarga il verde", 1.25, sim.prese._verde(volo, p))
	volo["tx"] = p.x + sim.prese.reach_of(volo, p) + sim.punto.dr_of(p)
	vicino("il tuffo al limite riduce il verde", 0.75, sim.prese._verde(volo, p))
	g.tick = 10.0
	p.dv = {"end": 9.5}
	ses.comando("dir_difesa", [0.0, 1.0])
	ok("il difensore sta ancora risalendo", not sim.ia_def.anticipo_pronto())
	g.tick = 11.0
	ok("dopo la risalita i dati del vecchio tuffo non bloccano il comando", sim.ia_def.anticipo_pronto())
	sim.ia_def.update_defenders(1.0 / 60.0)
	ses.comando("dir_difesa", [null])
	for i in 12:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ses.comando("pulsante_difesa", [true])
	ok("il tocco dopo 0,2 secondi avvia il passo", sim.ia_def.in_anticipo(p))
	sim.ia_def.update_defenders(1.0 / 60.0)
	ok("il passo conserva la direzione indicata", p.vy > 0.0 and is_zero_approx(p.vx))
	g.opt["difesa_torneo"] = false
	vicino("fuori torneo il verde ha la dimensione originale", 1.0, sim.prese._verde(volo, p))
	ses.chiudi()


func test_tuffo_automatico_parte_in_piedi_e_scivola_col_disco() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "tuffo-A"), GenerazioneRose.make_roster(60, "tuffo-B"), {"rec": 1, "lvl": 1})
	var ses: SessioneMotore = SessioneMotore.new(sim)
	var g: StatoPartita = sim.g
	var p: GiocatoreSim = sim.t[0][0]
	g.holder = p
	g.flight = null
	g.tick = 1.0
	g.gt = 1.0
	p.x = 40.0
	p.y = 18.0
	sim.prese.field_dive(p, {"x": 44.2, "y": 20.0})
	var disegno: DisegnoOmini = DisegnoOmini.new(null, null, null)
	vicino("il tuffo parte in piedi", 0.0, disegno.dive_prog(g, p))
	g.tick = 1.15
	g.gt = 1.15
	sim.prese.scivola_tuffi()
	vicino("posa a metà tuffo", 0.5, disegno.dive_prog(g, p))
	vicino("scivolata a metà", 41.0, p.x)
	vicino("il disco segue chi lo ha preso", p.x, g.disc["x"])
	g.gt = 1.31
	sim.prese.scivola_tuffi()
	vicino("il corpo si ferma prima delle mani", 42.0, p.x)
	vicino("il corpo raggiunge la profondità di presa", 20.0, p.y)
	ses.chiudi()


func test_handblock_un_tocco_per_lancio() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(17)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "hb-A"), GenerazioneRose.make_roster(60, "hb-B"), {"rec": 1, "lvl": 1})
	var ses: SessioneMotore = SessioneMotore.new(sim)
	var g: StatoPartita = sim.g
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.pull = null
	g.walk = null
	g.flight = null
	g.freeze = 0.0
	g.scheme_open = false
	g.holder = sim.t[1][0]
	g.marker = sim.t[0][0]
	g.marker.mark = g.holder
	g.holder.x = 50.0
	g.holder.y = 18.0
	g.ctrl = g.marker
	g.hb_ok = g.holder
	g.marker.x = g.holder.x + 1.0
	g.marker.y = g.holder.y
	g.k = Punto.K_DEF
	g.think = 0.12 * g.k
	ok("al centro del cerchio il tocco è valido", sim.lanci.try_handblock() > 0.99)
	ok("il secondo tocco non sostituisce il primo", sim.lanci.try_handblock() < 0.0)
	var residuo: float = g.think
	sim.punto.update(1.0 / 60.0)
	ok("il lancio confermato non viene rinviato", g.think < residuo and g.hb_confermato == g.holder)
	ses.chiudi()
