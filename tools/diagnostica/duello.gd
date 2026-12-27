extends SceneTree
## Due processi Godot indipendenti, senza account, rete esterna o salvataggi.
const Stanza = preload("res://servizi/online/stanza_duello.gd")
var rete := Stanza.new()
var ses: SessioneMotore
var verifica_durate := false
var host := false
var inviato := false
var volo := false
var fine := 0
var scadenza := 0
var errore := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	scadenza = Time.get_ticks_msec() + 60000
	if args.size() == 1 and args[0] == "durate":
		verifica_durate = true
		_durate.call_deferred()
		return
	host = args.is_empty()
	if host:
		var s := MatchSim.new()
		s.rng = Rng.new(7)
		s.prep.prepara_test(GenerazioneRose.make_roster(62, "A"), GenerazioneRose.make_roster(62, "B"), {"rec": 1, "lvl": 2, "len": 1})
		var g := s.g
		g.mode = "play"
		g.poss = 1
		g.pull = null
		g.puller = null
		g.walk = null
		g.freeze = 0
		g.scheme_open = false
		g.holder = s.t[1][0]
		g.sch = {"att": "vert", "def": "man_out"}
		g.opp = g.sch.duplicate()
		for i in 7:
			var p: GiocatoreSim = s.t[1][i]
			p.x = 50 + g.dir[1] * (28 + (8 if i == 2 else -i))
			p.y = Campo.MID if i == 0 else i * 5
			p.cut_t = 4
			var q: GiocatoreSim = s.t[0][i]
			q.x = 50
			q.y = 5 * i + 2
			q.mark = p
		ses = SessioneMotore.new(s)
		if rete.crea(ses) != OK:
			quit(1)
			return
		print("INVITO ", rete.server.get_local_port(), " ", rete.codice)
	else:
		errore = args.size() == 3
		if rete.entra(int(args[0]), args[1]) != OK:
			quit(1)


func _process(dt: float) -> bool:
	if verifica_durate:
		return false
	if Time.get_ticks_msec() > scadenza:
		push_error("Tempo esaurito: " + rete.fase)
		quit(1)
		return true
	if fine > 0:
		if Time.get_ticks_msec() >= fine:
			quit(0)
			return true
		return false
	rete.aggiorna(dt)
	if rete.fase == "chiusa":
		if errore:
			print("INVITO RESPINTO")
		quit(0 if errore else 1)
		return true
	if rete.fase != "gioco":
		return false
	if errore:
		quit(1)
		return true
	if not inviato:
		if host:
			inviato = rete.comando("guida", Vector2.LEFT, 2)
		else:
			inviato = rete.comando("lancio", rete.stato.posizioni[9])
	var st := rete.stato
	if st.volo:
		volo = true
	if volo and not st.volo and st.ack == 1 and st.modo == "banner" and st.punti == [0, 1]:
		print("ESITO ", st.tick, " ", st.poss, " ", st.portatore, " ", st.disco, " ", st.punti)
		fine = Time.get_ticks_msec() + (400 if host else 50)
	return false


func _finalize() -> void:
	rete.chiudi()
	if ses != null:
		ses.chiudi()


## Godot headless con -- durate. Le mete sono simulate, il resto segue la partita reale.
func _durate() -> void:
	for target in [5, 7, 9]:
		var sala := preload("res://app/schermate/duello_wifi.gd").new()
		sala.scelte = {"a": "One Tribe Next Gen", "b": "CUS Padova Barbastreji", "len": target, "s": 1}
		sala.rose = [GenerazioneRose.make_roster(62, "A"), GenerazioneRose.make_roster(62, "B")]
		root.add_child(sala)
		sala.set_process(false)
		sala._apri(Stanza.LOCALE)
		var guest := Stanza.new()
		_verifica(Stanza.pin_valido(sala.rete.codice))
		if target == 5:
			_verifica(Stanza.pin_valido("0007") and not Stanza.pin_valido("123") and not Stanza.pin_valido("12a4"))
			var errato := "%04d" % ((int(sala.rete.codice) + 1) % 10000)
			_verifica(guest.cerca(errato, Stanza.LOCALE) == OK)
			for k in 6:
				guest.aggiorna(0.05)
				sala._process(0.05)
			_verifica(guest.fase == "ricerca" and sala.rete.fase == "attesa")
			guest._scadenza = 0
			guest.aggiorna(0.05)
			_verifica(guest.fase == "chiusa" and not guest.errore.is_empty())
		_verifica(guest.cerca(sala.rete.codice, Stanza.LOCALE) == OK)
		for k in 50:
			guest.aggiorna(0.05)
			sala._process(0.05)
			if guest.fase == "gioco":
				break
		var sim=sala.ses.sim
		var g=sim.g
		_verifica(g.target==target)
		var primo=g.start_rec
		for i in target+2:
			for k in 600:
				guest.aggiorna(0.05)
				sala._process(0.05)
				if g.mode=="play" and g.pull==null and g.holder!=null: break
			_verifica(g.mode=="play" and g.holder!=null)
			var dir=g.dir[0]
			var team=1 if i<2 else 0
			sim.punto.score_goal(team,sim.t[team][0])
			for k in 102:
				guest.aggiorna(0.05)
				sala._process(0.05)
			if i<target+1: _verifica(g.dir[0]==-dir)
		print("FINE ",target," ",g.mode," ",guest.stato.punti, " ",g.half_done)
		_verifica(g.half_done and guest.stato.modo=="over" and guest.stato.punti==[target,2])
		sala.ancora.pressed.emit()
		for j in 6:
			sala._process(0.05)
			guest.aggiorna(0.05)
		_verifica(guest.stato.gara==0 and guest.stato.voti==[true,false])
		guest.comando("rivincita",Vector2.ZERO,0)
		for j in 12:
			sala._process(0.05)
			guest.aggiorna(0.05)
		print("RIVINCITA ",guest.stato.gara," ",guest.stato.punti," ",sala.ses.sim.g.start_rec)
		_verifica(guest.stato.gara==1 and guest.stato.punti==[0,0] and sala.ses.sim.g.start_rec!=primo)

		guest.chiudi()
		sala.free()
	quit(1 if errore else 0)


func _verifica(ok: bool) -> void:
	if not ok:
		errore = true
		push_error("Verifica del duello fallita")
