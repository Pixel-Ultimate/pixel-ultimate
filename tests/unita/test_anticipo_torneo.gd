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
	p.st = 14.0
	ses.comando("pulsante_difesa", [true])
	ok("senza energia non parte", not sim.ia_def.in_anticipo(p) and p.st == 14.0)
	p.st = 100.0
	ses.comando("pulsante_difesa", [true])
	ok("il comando in torneo avvia l'anticipo sul difensore selezionato", sim.ia_def.in_anticipo(p))
	ses.comando("pulsante_difesa", [true])
	vicino("energia pagata una volta sola", 85.0, p.st)
	sim.ia_def.auto_ctrl()
	ok("il controllo automatico rispetta la selezione durante l'anticipo", g.ctrl == p)
	ses.comando("dir_difesa", [-1.0, 0.0])
	for i in 6:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("invertire il comando durante il passo non inverte il movimento", p.x > 50.0 and p.vx > 0.0)
	vicino("scatto a velocità piena", 2.3 * sim.mov.vmax_of(p), p.vx)
	for i in 16:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("durante il recupero il passo non può più intercettare né ripartire", not sim.ia_def.in_anticipo(p) and not sim.ia_def.anticipo_pronto())
	vicino("distanza dello scatto", 50.0 + 0.30 * 2.3 * sim.mov.vmax_of(p), p.x)
	for i in 31:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("a 0,88 s il difensore è ancora sbilanciato", not sim.ia_def.anticipo_pronto())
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


func test_duello_manualita_e_rilascio() -> void:
	var sim: MatchSim = MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "duello-A"), GenerazioneRose.make_roster(60, "duello-B"), {"rec": 1, "lvl": 1})
	var ses: SessioneMotore = SessioneMotore.new(sim)
	var g: StatoPartita = sim.g
	var q: GiocatoreSim = sim.t[0][1]
	var uomo: GiocatoreSim = sim.t[1][1]
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.opt["difesa_torneo"] = true
	g.pull = null
	g.walk = null
	g.flight = null
	g.freeze = 0.0
	g.scheme_open = false
	g.sch["def"] = "man_in"
	g.holder = sim.t[1][0]
	g.ctrl_h = g.holder
	g.marker = sim.t[0][0]
	g.marker.mark = g.holder
	g.ctrl = q
	q.mark = uomo
	q.x = 50.0
	q.y = 18.0
	uomo.x = 51.0
	uomo.y = 18.0
	uomo.vx = 0.0
	uomo.vy = 6.0
	g.ctrl_by = false
	ok("nessun aggancio automatico", sim.ia_def.avversario_duello() == null)
	g.ctrl_by = true
	sim.ia_def.auto_ctrl()
	ok("la selezione manuale conserva l'uomo", sim.ia_def.avversario_duello() == uomo)
	g.holder.x = 35.0
	g.holder.y = 18.0
	ses.comando("dir_difesa", [0.0, 1.0])
	ok("il taglio attraversa lo spazio raggiungibile", sim.ia_def.occasione_anticipo())
	ses.comando("dir_difesa", [0.0, -1.0])
	ok("direzione opposta disponibile senza suggerimento", sim.ia_def.anticipo_pronto() and not sim.ia_def.occasione_anticipo())
	uomo.vy = 0.0
	ok("nessun suggerimento sul ricevitore fermo", not sim.ia_def.occasione_anticipo())
	uomo.vy = 6.0
	g.flight = {"team": 1, "sx": 40.0, "sy": 18.0, "tx": 60.0, "ty": 18.0, "cx": 0.0, "cy": 0.0, "t": 0.50, "T": 1.0, "e": 1.0, "H": 0.1}
	ses.comando("dir_difesa", [1.0, 0.0])
	ok("disco basso intercettabile durante il passo", sim.ia_def.occasione_anticipo())
	g.flight["H"] = 4.0
	ok("nessun segnale se il disco è alto", not sim.ia_def.occasione_anticipo())
	g.flight = null
	var guida: Vector2 = sim.ia_def._guida_duello(q, uomo, Vector2.RIGHT)
	ok("aiuto laterale limitato", guida.x == 1.0 and guida.y > 0.0 and guida.y <= 0.301)
	uomo.x = 55.0
	ok("libero oltre quattro metri", sim.ia_def._guida_duello(q, uomo, Vector2.RIGHT) == Vector2.RIGHT)
	uomo.x = 51.0
	ses.comando("dir_difesa", [1.0, 0.0])
	sim.ia_def.update_defenders(1.0 / 60.0)
	ses.comando("dir_difesa", [null])
	ok("il passo ricorda lo stick senza correzione", sim.ia_def.direzione_anticipo() == Vector2.RIGHT)
	var y0: float = q.y
	for i in 12:
		sim.ia_def.update_defenders(1.0 / 60.0)
	vicino("arresto breve", y0, q.y)
	for i in 15:
		sim.ia_def.update_defenders(1.0 / 60.0)
	ok("accompagna senza intercetto di linea garantito", q.y > y0 and not sim.ia_def.copre_linea(q))
	g.sch["def"] = "zone"
	ok("nessun duello in zona", sim.ia_def.avversario_duello() == null)
	g.sch["def"] = "man_in"
	q.mark = g.holder
	ok("nessun duello sul lanciatore", sim.ia_def.avversario_duello() == null)
	q.mark = uomo
	g.opt["difesa_torneo"] = false
	ok("nessun duello fuori torneo", sim.ia_def.avversario_duello() == null)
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


func test_indizio_anticipo_temporaneo() -> void:
	var guida := HudPartita.GuidaAnticipo.new([])
	ok("prima occasione", guida.mostra(true, 0))
	ok("stessa occasione", guida.mostra(true, 100) and guida.visti == 1)
	ok("rilascio", not guida.mostra(false, 120))
	ok("breve interruzione", guida.mostra(true, 180) and guida.visti == 1)
	guida.mostra(false, 300)
	ok("seconda occasione", guida.mostra(true, 1500) and guida.visti == 2)
	var altra := HudPartita.GuidaAnticipo.new(["def", "anticipo_1", "anticipo_2"])
	ok("riprende alla terza", altra.mostra(true, 0) and altra.visti == 3)
	ok("terza visibile fino alla fine", altra.mostra(true, 150))
	altra.mostra(false, 200)
	ok("quarta senza aiuto", altra.finita() and not altra.mostra(true, 3000))
	var finita := HudPartita.GuidaAnticipo.new(HudPartita.GuidaAnticipo.ID)
	ok("nessun indizio nelle partite successive", finita.finita() and not finita.mostra(true, 0))


func test_salta_solo_tutorial_anticipo() -> void:
	for n in range(3):
		var consigli: Array = ["def"]
		consigli.append_array(HudPartita.GuidaAnticipo.ID.slice(0, n))
		ok("salto disponibile prima della fine", not HudPartita.GuidaAnticipo.completata(consigli))
		HudPartita.GuidaAnticipo.salta(consigli)
		HudPartita.GuidaAnticipo.salta(consigli)
		ok("conserva gli altri consigli senza duplicati", consigli.size() == 4 and consigli.has("def"))
		var guida := HudPartita.GuidaAnticipo.new(consigli)
		ok("nessun indizio dopo il salto", HudPartita.GuidaAnticipo.completata(consigli) and not guida.mostra(true, 0))

		HudPartita.GuidaAnticipo.ripeti(consigli)
		ok("ripeti conserva gli altri consigli", consigli == ["def"] and HudPartita.GuidaAnticipo.new(consigli).mostra(true, 0))


func test_scatto_e_secondo_tocco_sul_campo() -> void:
	for caso in ["diretto", "attraversamento", "dietro", "verde", "vicino", "coda", "presto", "scaduto", "lontano", "alto", "opposto"]:
		_prova_scatto(caso)


func test_assistenza_direzione() -> void:
	vicino("minimo", 3.0, rad_to_deg(IaDifesa.limite_assistenza(40, 40)))
	vicino("difesa al 60%", 8.4, rad_to_deg(IaDifesa.limite_assistenza(100, 40)))
	vicino("massimo", 12.0, rad_to_deg(IaDifesa.limite_assistenza(100, 100)))


func _prova_scatto(caso: String) -> void:
	var sim := MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "scatto-A"), GenerazioneRose.make_roster(60, "scatto-B"), {"rec": 1, "lvl": 1})
	var ses := SessioneMotore.new(sim)
	var g := sim.g
	var q: GiocatoreSim = sim.t[0][1]
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.opt["difesa_torneo"] = true
	g.pull = null
	g.walk = null
	g.freeze = 0.0
	g.scheme_open = false
	g.holder = null
	g.ctrl = q
	g.k = Punto.K_DEF
	q.x = 50.0
	q.y = 18.0
	q.st = 100.0
	ses.comando("dir_difesa", [-1.0 if caso == "opposto" else 1.0, 0.0])
	ses.comando("pulsante_difesa", [true])
	var v: float = sim.mov.vmax_of(q) * IaDifesa.ANTICIPO_VELOCITA
	var scarto := -0.2 if caso == "dietro" else 0.25 if caso in ["diretto", "attraversamento"] else (5.0 if caso == "lontano" else 1.7)
	# Disco in diagonale rispetto alla corsa, distanza minima dopo 0,25 s.
	var f := {"team": 1, "thrower": sim.t[1][0], "intended": null, "cat": "",
		"sx": 50.0 - 0.25 * v + scarto, "sy": 8.0, "tx": 50.0 + 0.75 * v + scarto, "ty": 28.0,
		"cx": 0.0, "cy": 0.0, "t": 0.25, "T": 1.0, "e": 1.0, "H": 4.0 if caso == "alto" else 0.1}
	if caso == "vicino":
		f["sy"] = 18.0 - 20.0 * 0.33
		f["ty"] = f["sy"] + 20.0
	if caso == "coda":
		f["sx"] = 50.0 + v * IaDifesa.ANTICIPO_PASSO + scarto
		f["tx"] = f["sx"]
		f["sy"] = 18.0 - 20.0 * 0.62
		f["ty"] = f["sy"] + 20.0
	g.flight = f
	if caso == "verde":
		var asse := Vector2.RIGHT.rotated(deg_to_rad(-10.0))
		var aiuto := sim.intercetti.assisti_scatto(f, q, asse, v, IaDifesa.ANTICIPO_PASSO, deg_to_rad(9.0))
		ok("correzione limitata verso il disco", aiuto.angle() > asse.angle() and absf(asse.angle_to(aiuto)) <= deg_to_rad(9.01))
		var opposta := sim.intercetti.assisti_scatto(f, q, Vector2.LEFT, v, IaDifesa.ANTICIPO_PASSO, deg_to_rad(12.0))
		ok("nessuna inversione assistita", opposta == Vector2.LEFT)
	sim.punto._tuffo_anticipo()
	var verde := caso in ["verde", "vicino", "coda"]
	var atteso: bool = verde or caso in ["presto", "scaduto"]
	if atteso and caso != "vicino":
		ok("nessun cerchio in anticipo: " + caso, g.dive_win == null)
		f["t"] = 0.54 if caso == "coda" else 0.42
		sim.punto._tuffo_anticipo()
	ok("cerchio solo sul quasi intercetto: " + caso, (g.dive_win != null) == atteso)
	if g.dive_win != null:
		var w: Dictionary = g.dive_win
		if caso != "scaduto":
			w["t"] = w["tp"] if verde else 0.0
			ses.comando("pulsante_difesa", [true])
			w["t"] = w["tp"]
			ses.comando("pulsante_difesa", [true])
			ok("conta solo il primo tocco: " + caso, (w["color"] == "green") == verde)
		vicino("il tuffo non paga un altro scatto", 85.0, q.st)
	f["t"] = 0.57 if caso == "attraversamento" else 0.5
	if g.dive_win != null:
		f["t"] = g.dive_win["contatto"] + 0.001
	q.x += v * minf(f["t"] - 0.25, IaDifesa.ANTICIPO_PASSO) * (-1.0 if caso == "opposto" else 1.0)
	var pt := sim.lanci.flight_at(f, f["t"])
	var preso := sim.intercetti.verifica_anticipo(f, pt, sim.intercetti.disc_z(f, f["t"]))
	ok("intercetto sul campo: " + caso, preso == (verde or caso in ["diretto", "dietro", "attraversamento"]) and g.mode == "play" and g.dive_win == null)
	if caso == "presto":
		ok("il difensore cade e il volo continua", q.dv != null and g.flight != null)
	ses.chiudi()


func test_senza_scatto_nessun_cerchio_tuffo() -> void:
	var sim := MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "A"), GenerazioneRose.make_roster(60, "B"), {"rec": 1, "lvl": 1})
	var g := sim.g
	g.mode = "play"
	g.opt["difesa_torneo"] = true
	g.opt["def"] = 1
	g.ctrl = sim.t[0][1]
	g.flight = {"team": 1, "t": 0.1, "T": 0.2}
	g.dive_win = {"p": g.ctrl, "anticipo": true}
	sim.punto._tuffo_anticipo()
	sim.punto.dive_offer(0.01)
	ok("un nuovo volo non eredita il cerchio", g.dive_win == null)
	var origine := {"sx": 0.0, "sy": 0.0}
	ok("intercetto vicino al lanciatore", sim.intercetti._oltre_lanciatore(origine, {"x": 1.5, "y": 0.0}, 0.08))
	ok("il disco appena rilasciato resta protetto", not sim.intercetti._oltre_lanciatore(origine, {"x": 0.2, "y": 0.0}, 0.01))
	sim.chiudi()


func test_eventi_leva_e_selezione() -> void:
	var sim := MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "eventi-A"), GenerazioneRose.make_roster(60, "eventi-B"), {"rec": 1, "lvl": 1})
	var ses := SessioneMotore.new(sim)
	var g := sim.g
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.opt["difesa_torneo"] = true
	g.pull = null
	g.walk = null
	g.freeze = 0.0
	g.scheme_open = false
	g.holder = sim.t[1][0]
	g.ctrl = sim.t[0][0]
	var cam := CameraPartita.new()
	cam.dimensioni(1280, 720, 48)
	vicino("zoom torneo invariato", 1.5, cam.zoom_target(g))
	g.opt["difesa_eventi"] = true
	vicino("zoom difesa eventi", 1.33, cam.zoom_target(g))
	var gesti := GestiPartita.new(ses, cam)
	gesti.giu(1, Vector2(300, 240))
	gesti.muovi(1, Vector2(500, 300))
	ok("trascinare sul campo non muove", g.cdir == null and gesti.ddrag == null)
	gesti.giu(2, Vector2(140, 400), Vector2(100, 400))
	ok("la leva muove", g.cdir != null)
	var u: GiocatoreSim = sim.t[1][1]
	u.x = 50
	u.y = 18
	var q: GiocatoreSim = sim.t[0][1]
	for d in sim.t[0]:
		d.mark = null
	q.mark = u
	q.st = 100.0
	ses.comando("prendi", [50.0, 16.6])
	ok("il tocco seleziona il marcatore senza interrompere la leva", g.ctrl == q and g.cdir != null)
	ses.comando("pulsante_difesa", [true])
	vicino("scatto eventi", 0.35, sim.ia_def.residuo_scatto())
	gesti.su(2, Vector2(140, 400))
	ok("rilascio leva", g.cdir == null)


func test_eventi_assistenza_dopo_rilascio() -> void:
	var sim := MatchSim.new()
	sim.rng = Rng.new(7)
	sim.prep.prepara_test(GenerazioneRose.make_roster(60, "eventi-A"), GenerazioneRose.make_roster(60, "eventi-B"), {"rec": 1, "lvl": 1})
	var g := sim.g
	g.mode = "play"
	g.poss = 1
	g.auto = false
	g.opt["def"] = 1
	g.opt["difesa_torneo"] = true
	g.opt["difesa_eventi"] = true
	g.pull = null
	g.walk = null
	g.freeze = 0.0
	g.scheme_open = false
	g.sch["def"] = "man_in"
	g.holder = sim.t[1][0]
	g.ctrl_h = g.holder
	g.marker = sim.t[0][0]
	g.marker.mark = g.holder
	var q: GiocatoreSim = sim.t[0][1]
	g.ctrl = q
	g.ctrl_by = false
	q.mark = sim.t[1][1]
	q.x = 50
	q.y = 18
	q.mark.x = 54
	q.mark.y = 18
	g.cdir = {"x":0.0, "y":1.0}
	sim.ia_def.update_defenders(0.01)
	g.cdir = null
	for i in 10:
		sim.ia_def.update_defenders(0.01)
	var x := q.x
	for i in 12:
		sim.ia_def.update_defenders(0.01)
	ok("il difensore riprende la marcatura", q.x > x)
	ok("Anticipa conserva la direzione manuale", sim.ia_def.direzione_anticipo() == Vector2.DOWN)


func test_eventi_anticipo_perfetto() -> void:
	for caso in ["perfetto", "presto", "tardi", "opposto", "alto", "torneo", "prima_lancio"]:
		var sim := MatchSim.new()
		sim.rng = Rng.new(7)
		sim.prep.prepara_test(GenerazioneRose.make_roster(60, "perfetto-A"), GenerazioneRose.make_roster(60, "perfetto-B"), {"rec": 1, "lvl": 1})
		var g := sim.g
		g.mode = "play"
		g.poss = 1
		g.auto = false
		g.opt["def"] = 1
		g.opt["difesa_torneo"] = true
		g.opt["difesa_eventi"] = caso != "torneo"
		g.pull = null
		g.walk = null
		g.freeze = 0.0
		g.scheme_open = false
		var q: GiocatoreSim = sim.t[0][1]
		g.ctrl = q
		q.st = 100.0
		q.y = 18.0
		var v := sim.mov.vmax_of(q) * IaDifesa.ANTICIPO_VELOCITA
		var tempo := 0.34 if caso == "presto" else (0.05 if caso == "tardi" else 0.20)
		q.x = 56.0 - (20.0 + v) * tempo
		g.flight = {"team": 1, "sx": 60.0, "sy": 18.0, "tx": 40.0, "ty": 18.0, "cx": 0.0, "cy": 0.0, "t": 0.20, "T": 1.0, "e": 1.0, "H": 4.0 if caso == "alto" else 0.1}
		if caso == "prima_lancio":
			g.flight = null
			g.holder = sim.t[1][0]
		g.cdir = {"x": -1.0 if caso == "opposto" else 1.0, "y": 0.0}
		var r := sim.intercetti.portata_scatto(q)
		sim.ia_def.avvia_anticipo()
		var perfetto: bool = caso == "perfetto"
		ok("qualifica " + caso, sim.ia_def.passo_perfetto(q) == perfetto)
		vicino("energia " + caso, 90.0 if perfetto else 85.0, q.st)
		vicino("portata " + caso, r * (1.15 if perfetto else 1.0), sim.intercetti.portata_scatto(q))
		vicino("durata " + caso, 0.30 if caso == "torneo" else 0.35, sim.ia_def.residuo_scatto())
		if perfetto:
			vicino("recupero perfetto", 0.70, sim.ia_def._tempo_anticipo)


func test_difesa_wifi_entrambi_i_lati() -> void:
	for lato in 2:
		var sim := MatchSim.new()
		sim.rng = Rng.new(7)
		sim.prep.prepara_test(GenerazioneRose.make_roster(60, "wifi-A"), GenerazioneRose.make_roster(60, "wifi-B"), {"rec": 1 - lato, "lvl": 1})
		var ses := SessioneMotore.new(sim)
		ses.abilita_duello_locale()
		var g := sim.g
		g.mode = "play"
		g.poss = 1 - lato
		g.pull = null
		g.walk = null
		g.freeze = 0.0
		g.scheme_open = false
		var q: GiocatoreSim = sim.t[lato][1]
		var h: GiocatoreSim = sim.t[1 - lato][0]
		g.ctrl = q
		g.marker = q
		g.holder = h
		h.x = 40
		q.x = 41
		h.y = 18
		q.y = 18
		ok("mira visibile", ses.mira_duello(1 - lato, true) and sim.lanci.hb_window() != null)
		ok("tentativo sulla finta", ses.difesa_duello(lato, "handblock", Vector2.ZERO, 0))
		ok("finta senza lancio", ses.mira_duello(1 - lato, false) and g.flight == null and g.hb_att == null)
		ses.mira_duello(1 - lato, true)
		ses.aggiorna_rilascio(0.79)
		ok("recupero dopo finta", not ses.difesa_duello(lato, "handblock", Vector2.ZERO, 0))
		ses.aggiorna_rilascio(0.02)
		ok("nuovo tentativo", ses.difesa_duello(lato, "handblock", Vector2.ZERO, 0))
		ses.aggiorna_rilascio(0.15)
		ok("tempismo perfetto", g.hb_att.qual == 1.0)
		ses.aggiorna_rilascio(0.20)
		ok("troppo presto", g.hb_att.qual < 0.6)
		ses.aggiorna_rilascio(0.46)
		ok("preparazione del lancio", ses.lancio_duello(1 - lato, Vector2(62, 18)) and not g.hb_wifi.is_empty())
		ses.aggiorna_rilascio(0.09)
		ok("solo difesa", not ses.difesa_duello(1 - lato, "handblock", Vector2.ZERO, 0))
		ok("handblock manuale", ses.difesa_duello(lato, "handblock", Vector2.ZERO, 0) and g.hb_att.qual > 0.99)
		ok("un tentativo", not ses.difesa_duello(lato, "handblock", Vector2.ZERO, 0))
		g.hb_wifi.clear()
		g.hb_att = null
		g.holder = null
		g.marker = null
		q.st = 100.0
		q.x = 56.0 - (20.0 + sim.mov.vmax_of(q) * IaDifesa.ANTICIPO_VELOCITA) * 0.20
		g.flight = {"team": 1 - lato, "sx": 60.0, "sy": 18.0, "tx": 40.0, "ty": 18.0, "cx": 0.0, "cy": 0.0, "t": 0.20, "T": 1.0, "e": 1.0, "H": 0.1}
		g.cdir = {"x": 1.0, "y": 0.0}
		ok("anticipo perfetto Wi-Fi", ses.difesa_duello(lato, "anticipa", Vector2.ZERO, 0) and sim.ia_def.passo_perfetto(q))
		vicino("durata Wi-Fi", 0.35, sim.ia_def.residuo_scatto())
		ok("cambio bloccato in scatto", not ses.difesa_duello(lato, "cambio", Vector2.ZERO, 0))
		ses.chiudi()
