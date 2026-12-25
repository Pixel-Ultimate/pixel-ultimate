extends Collaudo
## Comportamenti dell'app a parità di situazione, senza il vincolo di parità con la PWA.

const DT: float = 1.0 / 60.0


func area() -> String:
	return "motore"


func _campo(team: int) -> MatchSim:
	var s := MatchSim.new()
	s.rng = Rng.new(7)
	s.prep.prepara_test(GenerazioneRose.make_roster(62, "a"), GenerazioneRose.make_roster(62, "b"), {"rec": team, "lvl": 3})
	var g := s.g
	g.mode = "play"
	g.auto = false
	g.puller = null
	g.holder = s.t[team][0]
	g.sch = {"att": "vert", "def": "man_out"}
	g.opp = g.sch.duplicate()
	for i in 7:
		var p: GiocatoreSim = s.t[team][i]
		p.x = 50.0 + g.dir[team] * i * 3.0
		p.y = Campo.MID if i == 0 else i * 5.0
		p.cut_t = 4.0
		p.s.vis = 90.0
		var q: GiocatoreSim = s.t[1 - team][i]
		q.x = 80.0
		q.y = 5.0 * i + 2.0
		q.mark = p
	return s


func test_chiamate() -> void:
	for iso in [true, false]:
		var s := _campo(0)
		s.playbook.start_play(0)
		var pb: Dictionary = s.g.pb[0]
		pb.stage = "go"
		var scelto: GiocatoreSim = pb.rp.C1
		if iso:
			s.ia_att.call_iso(scelto)
		else:
			s.ia_att.call_clear(0)
		var rispetta := true
		for i in 30:
			s.playbook.update_play(DT)
			s.ia_att.update_attackers(DT)
			for p in s.t[0]:
				if p != s.g.holder and (not iso or p != scelto):
					rispetta = rispetta and not s.ia_att.cutting(p)
		ok("ISO lascia un solo taglio" if iso else "CLEAR ferma la sequenza", rispetta and (not iso or scelto.cmd != null))
		s.chiudi()


func test_scarico() -> void:
	var s := _campo(0)
	var a := s.g.holder
	var b: GiocatoreSim = s.t[0][3]
	for i in 2:
		s.g.holder = a
		s.g.stall_t = 4.6
		s.ia_att.update_attackers(DT)
		var scarichi := []
		for p in s.t[0]:
			if p.cmd != null and p.cmd.k == "reset":
				scarichi.append(p)
				p.cmd = null
				p.cs = "set"
		uguale("scarico alla ricezione %d di A" % (i + 1), 1, scarichi.size())
		s.g.holder = b
		s.g.stall_t = 0.1
		s.ia_att.update_attackers(DT)
	s.chiudi()


func test_gittata() -> void:
	var s := _campo(1)
	var h := s.g.holder
	s.playbook.start_play(1)
	var pb: Dictionary = s.g.pb[1]
	pb.stage = "go"
	var lungo: GiocatoreSim = pb.rp.C4
	lungo.x = 12.0
	lungo.y = Campo.MID
	s.t[0][0].x = pb.rp.C2.x + 0.5
	s.t[0][0].y = pb.rp.C2.y
	h.s.spa = 30.0
	var scelta: GiocatoreSim = s.ia_lanc.ai_pick(h, true).best
	ok("lo schema chiuso lascia un passaggio entro gittata", MathJs.hypot(scelta.x - h.x, scelta.y - h.y) <= s.gittata.throw_max(h))
	h.s.spa = 85.0
	ok("con più Sparo lo stesso schema serve il profondo libero", s.ia_lanc.ai_pick(h, true).best == lungo)
	s.chiudi()


func _cambi_lato(s: MatchSim, vis: float, livello: int) -> int:
	s.g.lvl = [0, livello]
	var p: GiocatoreSim = s.t[1][3]
	p.y = Campo.MID
	p.s.vis = vis
	var n := 0
	for i in 60:
		s.t[0][0].x = 38.0 + 9.0 - i * 0.1
		s.t[0][0].y = 10.5
		if s.ia_att._lato_libero(p, s.g.holder, 38.0, 10.5) == 26.5:
			n += 1
	return n


func test_lettura() -> void:
	var s := _campo(1)
	for p in s.t[1]:
		p.x = 50.0
	var n := []
	for lv in 4:
		n.append(_cambi_lato(s, 60.0, lv))
	ok("a parità di Visione i quattro livelli distinguono vantaggi sempre minori", n[0] < n[1] and n[1] < n[2] and n[2] < n[3], str(n))
	ok("a pari difficoltà conta la Visione", _cambi_lato(s, 35.0, 2) < _cambi_lato(s, 85.0, 2))
	s.chiudi()


func test_zona() -> void:
	var s := _campo(0)
	s.g.opp.def = "zone"
	s.ia_def.update_defenders(DT)
	var prima := s.g.marker
	for q in s.t[1]:
		if q != prima and q.zs != prima.zs:
			q.x = s.g.holder.x + 1.5
			q.y = s.g.holder.y
			break
	s.ia_def.update_defenders(DT)
	var posti := {}
	for q in s.t[1]:
		if q != s.g.marker:
			posti[q.zs] = true
	ok("sei zone distinte subito dopo il cambio del marcatore", prima != s.g.marker and posti.size() == 6)
	s.chiudi()


func test_schemi_esauriti() -> void:
	var s := _campo(1)
	for k in SchemiDati.SCH_ATT:
		s.g.ai_rec[k] = [0, 3]
	s.g.seen.def = {"man_out": 7}
	s.g.opp.att = ""
	s.rng = Rng.new(1)
	s.schier.opp_schemes()
	ok("anche se tutti gli schemi hanno reso poco sceglie un attacco valido", SchemiDati.SCH_ATT.has(s.g.opp.att))
	s.chiudi()


## Stessi nomi, livello e geometria. Cambiano gli attributi della rosa caricata in partita.
func _letture_rosa(forza: int) -> int:
	var s := MatchSim.new()
	s.rng = Rng.new(32)
	s.prep.avvia_veloce("A", "B", GenerazioneRose.make_roster(62, "a"), GenerazioneRose.make_roster(forza, "b"), 1, 7, 1)
	for p in s.t[1]:
		p.x = 50.0
		p.y = Campo.MID
	for q in s.t[0]:
		q.x = 80.0
	s.t[0][0].y = 10.5
	var letture := 0
	for i in 7:
		var h: GiocatoreSim = s.t[1][(i + 1) % 7]
		for j in 60:
			s.t[0][0].x = 47.0 - j * 0.1
			if s.ia_att._lato_libero(s.t[1][i], h, 38.0, 10.5) == 26.5:
				letture += 1
	s.chiudi()
	return letture


func test_forza_rosa() -> void:
	var deboli := _letture_rosa(45)
	var forti := _letture_rosa(80)
	ok("a livello medio la rosa più forte legge più spazi", forti > deboli, str([deboli, forti]))


func test_controllo_torneo() -> void:
	_lancio_torneo(roundi((IaDifesa.ANTICIPO_PASSO + IaDifesa.ANTICIPO_RECUPERO) / DT) + 1)
	_lancio_torneo(6)


func _lancio_torneo(attesa: int) -> void:
	var s := _campo(1)
	var g := s.g
	g.opt.def = 1
	g.opt.difesa_torneo = true
	s.ia_def.update_defenders(DT)
	var iniziale: GiocatoreSim = g.ctrl
	g.cdir = {"x": -1.0, "y": 0.0}
	s.ia_def.avvia_anticipo()
	g.cdir = null
	for i in attesa:
		s.ia_def.update_defenders(DT)
	var rc: GiocatoreSim = s.t[1][3]
	s.lanci.do_throw(g.holder, rc.x, rc.y, rc)
	if attesa == 6:
		ok("il lancio durante il passo non interrompe l'anticipo", g.ctrl == iniziale and s.ia_def.in_anticipo(iniziale))
		var fine: int = roundi((IaDifesa.ANTICIPO_PASSO + IaDifesa.ANTICIPO_RECUPERO) / DT)
		for i in range(attesa, fine - 1):
			s.ia_def.update_defenders(DT)
		ok("nessun cambio fino all'ultimo passo di recupero", g.ctrl == iniziale and s.ia_def.recupero_anticipo())
		s.ia_def.update_defenders(DT)
	for candidato in s.t[0]:
		ok("dopo il recupero guida chi arriva prima sul disco", g.ctrl._t <= candidato._t)
	g.ctrl = iniziale
	g.ctrl_by = true
	s.ia_def.auto_ctrl()
	ok("selezione esplicita prioritaria (lancio al passo %d)" % attesa, g.ctrl == iniziale)
	s.chiudi()


func test_corsie_e_finte() -> void:
	var s := _campo(0)
	var h := s.g.holder
	var p: GiocatoreSim = s.t[0][3]
	var q: GiocatoreSim = s.t[0][4]
	p.role = "C"
	p.tratto = "explosive"
	p.x = 62.0
	p.y = Campo.MID
	p.tx = 80.0
	p.ty = Campo.MID
	p.cs = "finta"
	p.cut_t = 0.25
	s.t[1][3].x = 63.0
	s.t[1][3].y = Campo.MID
	ok("il marcatore davanti consente la finta", LetturaGioco.puo_fintare(s, p, h))
	ok("la finta riserva la corsia", not LetturaGioco.corsia_libera(s, q, h, 65.0, Campo.MID))
	ok("il lato opposto resta utilizzabile", LetturaGioco.corsia_libera(s, q, h, 65.0, 5.0))
	s.ia_att.update_attackers(DT)
	ok("primo passo opposto alla destinazione", p.vx < 0.0)
	for i in 45:
		s.ia_att.update_attackers(DT)
	ok("dopo la finta riparte sul taglio prenotato", p.cs == "cut" and p.vx > 0.0 and p.tx == 80.0)
	s.g.stall_t = 6.0
	ok("niente finte con lo stall alto", not LetturaGioco.puo_fintare(s, p, h))
	s.chiudi()


func test_continuazione() -> void:
	var s := _campo(1)
	var h := s.g.holder
	var r: GiocatoreSim = s.t[1][1]
	var a: GiocatoreSim = s.t[1][2]
	for p in s.t[1]:
		p.x = 50.0
		p.y = Campo.MID
	r.x = 38.0
	a.x = 25.0
	var libera := LetturaGioco.continuazione(s, h, r, s.t[0])
	s.t[0][0].x = 31.0
	s.t[0][0].y = Campo.MID
	ok("la linea chiusa sul secondo passaggio riduce il valore del primo", libera > LetturaGioco.continuazione(s, h, r, s.t[0]))
	h.tratto = "general"
	s.t[0][0].x = 80.0
	ok("il regista pesa di più la continuazione", LetturaGioco.continuazione(s, h, r, s.t[0]) > libera)
	r.x = 12.0
	vicino("nessun premio per la continuazione dopo una meta", 0.0, LetturaGioco.continuazione(s, h, r, s.t[0]))
	s.chiudi()


func test_identita_e_profili() -> void:
	var s := _campo(1)
	var h := s.g.holder
	var p: GiocatoreSim = s.t[1][4]
	p.tratto = null
	s.g.idn[1] = {"deep": -0.8}
	var corto := LetturaGioco.profondita(s, p, h, 0.4)
	s.g.idn[1].deep = 0.8
	var lungo := LetturaGioco.profondita(s, p, h, 0.4)
	p.tratto = "deep"
	ok("identità di squadra e specialista del profondo hanno effetti distinti", corto < lungo and lungo < LetturaGioco.profondita(s, p, h, 0.4))
	s.chiudi()


func test_posizioni_zona() -> void:
	var s := _campo(0)
	s.g.opp.def = "zone"
	for i in 6:
		var p: GiocatoreSim = s.t[0][i + 1]
		p.x = s.g.holder.x + SchemiDati.ZSLOTS[i][0]
		p.y = s.g.holder.y + SchemiDati.ZSLOTS[i][1]
	s.ia_def.update_defenders(DT)
	var assegnati := {}
	for p in s.g.minacce_zona:
		if p != null and p != s.g.holder:
			assegnati[p] = true
	uguale("sei minacce diverse con sei ricevitori in zona", 6, assegnati.size())
	s.g.holder = s.t[0][2]
	s.ia_def.update_defenders(DT)
	ok("al cambio di portatore la zona esclude subito chi ha il disco", not s.g.minacce_zona.has(s.g.holder))
	s.chiudi()


func test_corsia_attuale_prima_di_quella_prevista() -> void:
	var s := _campo(0)
	var h := s.g.holder
	var p: GiocatoreSim = s.t[0][3]
	var a: GiocatoreSim = s.t[0][1]
	var b: GiocatoreSim = s.t[0][2]
	p.x = 60.0
	p.y = Campo.MID
	a.cs = "cut"
	a.x = 50.0
	a.y = 5.0
	a.tx = 70.0
	a.ty = Campo.MID
	b.cs = "cut"
	b.x = 72.0
	b.y = Campo.MID
	var uscita: Variant = s.ia_att.lane_dodge(p, h, s.t[0])
	ok("il compagno libera la linea già giocabile prima di quella futura", uscita != null and uscita.id == b.id)
	s.chiudi()


func test_cambi_marcatura() -> void:
	var s := _campo(0)
	var att: Array = s.t[0]
	var dif: Array = s.t[1]
	for i in 7:
		dif[i].x = att[i].x
		dif[i].y = att[i].y
	dif[1].mark = att[2]
	dif[2].mark = att[1]
	s.g.sw_t = 0.0
	s.ia_def.update_defenders(DT)
	var marcati := {}
	for q in dif:
		marcati[q.mark] = true
	uguale("gli scambi conservano le sette marcature", 7, marcati.size())
	ok("i due difensori incrociati si scambiano l'uomo a difficoltà estrema", dif[1].mark == att[1] and dif[2].mark == att[2])
	s.chiudi()


func test_cambio_per_rischio_torneo() -> void:
	var s := _campo(1)
	var g := s.g
	g.opt.def = 1
	g.opt.difesa_torneo = true
	g.marker = s.t[0][0]
	s.ia_def.auto_ctrl()
	ok("parti lontano dal marcatore", g.ctrl != null and g.ctrl != g.marker)
	var primo: GiocatoreSim = g.ctrl
	var secondo := s.ia_def.prossimo_difensore()
	s.ia_def.cycle_ctrl()
	ok("la freccia indica chi riceve il controllo", g.ctrl == secondo and g.ctrl != primo)
	s.ia_def.cycle_ctrl()
	ok("il secondo tocco torna alla priorità massima", g.ctrl == primo)
	g.ctrl = g.marker
	s.ia_def.cycle_ctrl()
	ok("anche dal marcatore prende il primo", g.ctrl == primo)
	g.ctrl_by = false
	g.cdir = {"x": 1.0, "y": 0.0}
	g.ctrl = g.marker
	s.ia_def.auto_ctrl()
	ok("la leva mantiene il controllo", g.ctrl == g.marker)
	s.chiudi()


func test_cambio_conserva_bersaglio_alla_pressione() -> void:
	var sim := _campo(1)
	sim.g.opt.def = 1
	sim.g.opt.difesa_torneo = true
	sim.ia_def.update_defenders(DT)
	var prossimo := sim.ia_def.prossimo_difensore()
	var indice: int = sim.t[0].find(prossimo)
	sim.ia_def._ordine.reverse()
	sim.ia_def.cycle_ctrl(indice)
	ok("il rilascio rispetta la freccia vista alla pressione", sim.g.ctrl == prossimo)
	ok("cambio visibile sul difensore scelto", sim.ia_def.cambio_recente())
	sim.g.holder = sim.t[1][2]
	sim.ia_def.update_defenders(DT)
	ok("il nuovo portatore non ruba il cambio appena eseguito", sim.g.ctrl == prossimo)
	sim.chiudi()


func test_duello_locale() -> void:
	for lato in [0, 1]:
		var s := _campo(lato)
		var g := s.g
		g.poss = lato
		g.pull = null
		g.walk = null
		g.freeze = 0
		g.scheme_open = false
		g.think = -1
		var ses := SessioneMotore.new(s)
		var meta := Vector2(48, 7)
		ok("duello disabilitato di base", not ses.lancio_duello(lato, meta))
		ses.abilita_duello_locale()
		ok("ruoli separati", not ses.lancio_duello(1 - lato, meta) and not ses.guida_duello(lato, 2, Vector2.LEFT))
		ok("ingressi errati", not ses.lancio_duello(lato, Vector2.INF) and not ses.guida_duello(1 - lato, -1, Vector2.LEFT))
		ok("difensore selezionato", ses.guida_duello(1 - lato, 2, Vector2.LEFT))
		var q: GiocatoreSim = s.t[1 - lato][2]
		for i in 10:
			s.punto.update(DT)
		ok("difensore guidato", g.ctrl == q and q.x < 80)
		ok("nessun lancio IA", g.holder == s.t[lato][0] and g.flight == null)
		ok("rilascio leva", ses.guida_duello(1 - lato, 2, Vector2.ZERO) and g.cdir == null)
		ok("lancio umano", ses.lancio_duello(lato, meta) and g.flight != null and g.flight.team == lato)
		ok("lancio doppio respinto", not ses.lancio_duello(lato, meta))
		s.prese.turnover(1 - lato, q.x, q.y, q, "")
		s.punto.update(DT)
		ok("cambio possesso", g.ctrl != null and g.ctrl.t == lato and g.cdir == null)
		ok("vecchio attacco bloccato", not ses.lancio_duello(lato, meta))
		ok("ruoli invertiti", ses.guida_duello(lato, 3, Vector2.RIGHT) and ses.lancio_duello(1 - lato, meta))
		ses.chiudi()
