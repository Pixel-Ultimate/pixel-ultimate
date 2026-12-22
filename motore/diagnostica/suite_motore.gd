class_name SuiteMotore
extends SuitePassiLunghi
## Suite di prova del motore (porting di 14-test.js): partite IA contro IA e prove mirate che controllano stabilita', ritmo e regole, equilibrio degli schemi,
## peso della forza e degli attributi, pull, vento, timeout, schemi, mira, gittata, duelli, poser, superpoteri. Ogni passo usa il suo generatore casuale
## (seme + i * 7919) e restituisce righe {name, val, ok, note} identiche a quelle della PWA (tests/parita/test_suite_motore.gd).
## La usano i test (CI) e, dalla tappa M6, la Diagnostica nel gioco. I passi di Ultimate Team arrivano con la tappa M10 (dominio/ultimate_team).
## Il motore non legge l'orologio: chi chiama puo' passare `orologio` (millisecondi) per il passo «Prestazioni».

const RINVIATI: Dictionary = {"Pacchetti di Ultimate Team": "M10", "Potenziamenti di Ultimate Team": "M10", "Real player di Ultimate Team": "M10", "Equipaggiamento di Ultimate Team": "M10"}


func _init(n_partite: int = 6, seme: int = 2026) -> void:
	n = maxi(2, n_partite)
	seed = seme
	sim = MatchSim.new()
	sim.prep.init_teams()   # lo stato della PWA appena caricata (initTeams, resetStats)
	_passi = [
		["Stabilità, ritmo e regole", _p_stabilita], ["Equilibrio degli schemi", _p_equilibrio], ["Forza delle squadre: partite giocate e simulate", _p_forza],
		["Peso degli attributi", _p_attributi], ["Crescita dei giocatori", _p_crescita], ["Pull e difesa automatica", _p_pull], ["Durata della partita", _p_durata],
		["Vento", _p_vento], ["Timeout", _p_timeout], ["Adattamento della difesa e aderenza agli schemi", _p_adattamento], ["Cambia tutti e 7", _p_cambia7],
		["Compagni lontani dal portatore e tuffi che finiscono", _p_lontani], ["Brick e partenza dal centro dopo il pull", _p_brick], ["Disco fuori dal campo", _p_fuori],
		["Mira e chiamate", _p_mira], ["Gittata, fiducia e cognomi", _p_gittata], ["Duelli e letture dell’IA", _p_duelli], ["Specializzazioni e intesa", _p_spec],
		["Pacchetti di Ultimate Team", Callable()], ["Potenziamenti di Ultimate Team", Callable()], ["Real player di Ultimate Team", Callable()],
		["Livelli dell’IA", _p_livelli], ["Tratto Poser", _p_poser], ["Prestazioni", _p_prestazioni], ["Schema 1 in 3-4", _p_i34], ["Ripresa dalla linea di meta", _p_ripresa],
		["Salto da fermo o in corsa nella scena laterale", _p_salto], ["Equipaggiamento di Ultimate Team", Callable()], ["Superpoteri: i nove eroi e le combo", _p_superpoteri]]


## Il passo i e' portato? (quelli di Ultimate Team arrivano con la tappa indicata in RINVIATI)
func portato(i: int) -> bool:
	return (_passi[i][1] as Callable).is_valid()


func chiudi() -> void:
	sim.chiudi()


## PWA: selfTestRun(S,i). Esegue il passo i col suo generatore casuale; suoni, stacchi e scritte restano spenti (i ganci sono vuoti).
func esegui_passo(i: int) -> Array:
	var g: StatoPartita = sim.g
	var c0: Variant = g.opt.get("cine")
	g.opt["cine"] = false
	sim.rng = Rng.new(seed + i * 7919)
	var righe: Array
	if not portato(i):
		righe = [row(_passi[i][0], "rinviato alla tappa " + RINVIATI.get(_passi[i][0], "?"), false, "serve il dominio di Ultimate Team")]
	else:
		righe = (_passi[i][1] as Callable).call()
	g.opt["cine"] = c0
	g.auto = false
	g.skip = false
	sim.vento.set_wind(0.0, 0.0)
	g.fix = null
	g.in_match = false
	g.drill = null
	g.mode = "menu"
	return righe


# ---------------------------------------------------------------- aiuti (come in selfTestPlan)


func _p_superpoteri() -> Array:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	var e: Superpoteri = sim.eroi
	var ra: Array = ros(62, "ha")
	var rb: Array = ros(62, "hb")
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	sim.prep.new_game()
	var rk: Array = e.hero_rand()
	e.hero_init(rk, rk)
	e.hero_assign(t[0], rk)
	var distinti: Dictionary = {}
	for k in rk:
		distinti[k] = true
	var con_eroe: int = 0
	for x in t[0]:
		if x.hero != null:
			con_eroe += 1
	var three: bool = rk.size() == Superpoteri.HERO_N and distinti.size() == Superpoteri.HERO_N and con_eroe == Superpoteri.HERO_N
	for k in rk:
		if e.hero_of(0, k) == null:
			three = false
	g.hero_on = true
	e.hero_init()
	e.hero_assign(t[0])
	e.hero_assign(t[1])   # per provare i poteri: tutti in campo
	var lu: GiocatoreSim = e.hero_of(0, "lupo")
	var gi: GiocatoreSim = e.hero_of(0, "giraffa")
	var po: GiocatoreSim = e.hero_of(0, "polpo")
	var q: GiocatoreSim = null
	for x in t[1]:
		if x.hero != "giraffa":
			q = x
			break
	g.mode = "play"
	g.pull = null
	for tm in [0, 1]:
		for k in Superpoteri.HERO_K:
			g.hz[tm][k] = 0.0
	var base_s: Dictionary = lu.s
	var v0: float = lu.s.vel
	var used: bool = e.hero_use(0, "lupo")
	var v_u: float = lu.s.vel
	var up: bool = used and lu.s.vel >= minf(99.0, v0 + 10.0) and is_same(lu.hrb, base_s)
	var again: bool = not e.hero_use(0, "lupo")
	for i in int(ceilf(Superpoteri.HERO["lupo"]["dur"] * 10.0)) + 2:
		e.hero_tick(0.1)
	var back: bool = is_same(lu.s, base_s) and not (Superpoteri._n(lu.hx) > 0.0) and g.hz[0]["lupo"] > 0.0
	var f: Dictionary = {"high": true, "err": 0.0, "sp": {"cd": 0.0}, "intended": gi}
	var a_o: Dictionary = {"p": gi, "d": 0.8}
	var d_o: Dictionary = {"p": q, "d": 0.2}
	var reach: Callable = func(p: GiocatoreSim) -> float: return sim.prese.reach_of(f, p)
	gi._t = 0.0
	q._t = 0.0
	var s0: Dictionary = sim.prese.duel_score(f, a_o, d_o, reach)
	e.hero_use(0, "giraffa")
	var s1: Dictionary = sim.prese.duel_score(f, a_o, d_o, reach)
	var gir: bool = s1["sa"] - s1["sd"] > 80.0 and s1["sa"] - s1["sd"] > s0["sa"] - s0["sd"]
	var r0: float = sim.intercetti.lane_r(po, false)
	e.hero_use(0, "polpo")
	var pr: float = sim.intercetti.lane_r(po, false) / r0
	var pol: bool = pr > 2.0
	var fl: Dictionary = {"sx": 10.0, "sy": 20.0, "tx": 40.0, "ty": 20.0, "cx": 0.0, "cy": 0.0, "t": 1.0, "T": 2.0, "e": 1.0, "team": 0}
	var fs0: float = sim.lanci.flight_s(fl, 0.5)
	var p0: Dictionary = sim.lanci.flight_at(fl, fs0)
	var d0: float = MathJs.hypot(fl["tx"] - p0["x"], fl["ty"] - p0["y"])
	var turns: int = 0
	for i in 10:
		if e.hero_steer(fl, {"x": p0["x"], "y": p0["y"] + 30.0}, 0.05):
			turns += 1
	var p1: Dictionary = sim.lanci.flight_at(fl, fs0)
	var d1: float = MathJs.hypot(fl["tx"] - p1["x"], fl["ty"] - p1["y"])
	var ang: float = MathJs.atan2(fl["ty"] - p1["y"], fl["tx"] - p1["x"])
	var tk: bool = turns == 10 and MathJs.hypot(p1["x"] - p0["x"], p1["y"] - p0["y"]) < 1e-6 and absf(d1 - d0) < 1e-6 and absf(ang - Superpoteri.HERO_TK_ROT * 0.5) < 1e-3
	# clone: la copia non e' in T, chi marca il vero a volte la segue, chi lancia la conta tra i difensori; corre lontano dal vero e sparisce con lui
	var cl: GiocatoreSim = e.hero_of(0, "clone")
	g.poss = 0
	g.holder = null
	for x in t[0]:
		if x != cl and x.hero != "tele":
			g.holder = x
			break
	g.flight = null
	e.hero_use(0, "clone")
	var dc: Variant = g.dec[0]
	var c_ok: bool = dc != null and dc.fake == true and dc.o == cl and not t[0].has(dc) and e.hero_seen(0).size() == t[0].size() + 1 and e.hero_seen(0).has(dc)
	var mq: GiocatoreSim = t[1][0]
	var mk0: Variant = mq.mark
	mq.mark = cl
	var fooled: int = 0
	for i in 300:
		dc.fool.clear()
		if e.hero_mark_of(mq) == dc:
			fooled += 1
	var h0: GiocatoreSim = g.holder
	g.holder = cl
	dc.fool.clear()
	var sees: bool = e.hero_mark_of(mq) == cl
	g.holder = h0
	mq.mark = mk0
	for i in 25:
		e.hero_tick(0.1)
	var sep: float = MathJs.hypot(g.dec[0].x - cl.x, g.dec[0].y - cl.y) if g.dec[0] != null else 0.0
	e.hero_end(cl)
	var gone: bool = g.dec[0] == null
	# stregone: l'onda congela chi e' vicino (non chi e' lontano), poi il gelo passa; mietitore: gli avversari perdono energia, i tuoi no
	for k in Superpoteri.HERO_K:
		g.hz[1][k] = 99.0
	for x in t[1]:
		if Superpoteri._n(x.hx) > 0.0:
			e.hero_end(x)   # qui il computer non usa i suoi poteri (e chiude quelli in corso)
	var wz: GiocatoreSim = e.hero_of(0, "ghiaccio")
	var qs: Array = []
	for x in t[1]:
		if x.hero != "lupo":
			qs.append(x)
	var qn: GiocatoreSim = qs[0]
	var qf: GiocatoreSim = qs[1]
	qn.x = clampf(wz.x + 3.0, 1.0, Campo.FIELD_L - 1.0)
	qn.y = wz.y
	qf.x = wz.x - 35.0 if wz.x > Campo.FIELD_L / 2.0 else wz.x + 35.0
	qf.y = wz.y
	var vn0: float = sim.mov.vmax_of(qn)
	var vf0: float = sim.mov.vmax_of(qf)
	e.hero_use(0, "ghiaccio")
	var vn1: float = sim.mov.vmax_of(qn)
	var vf1: float = sim.mov.vmax_of(qf)
	for i in int(Superpoteri.ICE_T * 10.0) + 2:
		e.hero_tick(0.1)
	var vn2: float = sim.mov.vmax_of(qn)
	var ice: bool = vn1 < vn0 * 0.6 and vf1 == vf0 and vn2 == vn0 and not (Superpoteri._n(qn.frz) > 0.0)
	var rp: GiocatoreSim = e.hero_of(0, "mietitore")
	for x in t[0] + t[1]:
		x.st = 100.0
	e.hero_use(0, "mietitore")
	var dk: float = e.hero_drain(t[1][0])
	var dm: float = e.hero_drain(t[0][0])
	for i in 20:
		e.hero_tick(0.1)
	var mx: float = -INF
	for x in t[1]:
		mx = maxf(mx, x.st)
	var drop: float = 100.0 - mx
	var mine: float = INF
	for x in t[0]:
		mine = minf(mine, x.st)
	var reap: bool = drop >= 9.0 and mine == 100.0 and dk == Superpoteri.REAP_K and dm == 1.0 and Superpoteri._n(rp.hx) > 0.0
	e.hero_end(rp)
	# signore del vento: la sua squadra lancia piu' lontano, l'altra piu' corto; finita la trasformazione torna tutto com'era
	e.hero_assign(t[0], ["vento"])
	var vt: GiocatoreSim = e.hero_of(0, "vento")
	var a0: GiocatoreSim = t[0][0]
	var b0: GiocatoreSim = t[1][0]
	var ma: float = sim.gittata.throw_max(a0)
	var mb: float = sim.gittata.throw_max(b0)
	e.hero_use(0, "vento")
	var ma1: float = sim.gittata.throw_max(a0)
	var mb1: float = sim.gittata.throw_max(b0)
	var hw: Array = [e.hero_wind(0), e.hero_wind(1)]
	e.hero_end(vt)
	var wind: bool = ma1 == ma + Superpoteri.VENTO_R and mb1 == mb - Superpoteri.VENTO_R and hw[0] == 1.0 and hw[1] == -1.0 and sim.gittata.throw_max(a0) == ma and e.hero_wind(0) == 0.0
	# signore del tempo: in difesa lo stall avversario corre; in attacco il rallentatore per te, e per l'IA stall piu' lento e lanci piu' precisi
	e.hero_assign(t[0], ["tempo", "giraffa", "polpo", "ghiaccio"])
	for k in Superpoteri.HERO_K:
		g.hz[0][k] = 0.0
	g.auto = false
	g.mode = "play"
	g.pull = null
	g.flight = null
	g.dive_win = null
	var tp: GiocatoreSim = e.hero_of(0, "tempo")
	g.poss = 1
	g.holder = t[1][0]
	e.hero_use(0, "tempo")
	var sk1: float = e.hero_stall_k(1)
	g.poss = 0
	for x in t[0]:
		if x != tp:
			g.holder = x
			break
	g.tm_k = 1.0
	for i in 60:
		e.hero_time_tick(1.0 / 60.0)
	var slow: float = g.tm_k
	g.auto = true
	var sk0: float = e.hero_stall_k(0)
	var aim: float = e.hero_aim_k(0)
	g.auto = false
	var tempo_ok: bool = sk1 == Superpoteri.TEMPO_STALL and slow < 0.65 and sk0 == Superpoteri.TEMPO_OWN and aim == Superpoteri.TEMPO_AIM
	# combo: la barra si riempie con i passaggi completati, poi l'aggancio della giraffa mentre il signore del tempo e' trasformato fa partire «Volo lento»
	g.cb = [0.0, 0.0]
	g.cmb = [null, null]
	g.cbl = null
	e.combo_tick(0.0)
	var no_bar: bool = not e.combo_ready(0, "giraffa")
	g.st["cmp"][0] += 29
	e.combo_tick(0.01)
	var full: bool = g.cb[0] >= 1.0
	var gi2: GiocatoreSim = e.hero_of(0, "giraffa")
	var ok_r: bool = e.combo_ready(0, "giraffa")
	e.hero_use(0, "giraffa", true)
	var cmb_ok: bool = no_bar and full and ok_r and e.combo_on(0, "giraffa+tempo") and g.cb[0] == 0.0 and e.hero_reach(gi2) > 1.5 and not e.combo_ready(0, "polpo")
	for i in int(Superpoteri.COMBO_DUR * 10.0) + 2:
		e.combo_tick(0.1)
	var cmb_end: bool = g.cmb[0] == null
	for x in t[0]:
		if Superpoteri._n(x.hx) > 0.0:
			e.hero_end(x)
	g.tm_k = 1.0
	# le altre combo: ognuna cambia quello che deve (qui la combo si accende a mano, con gli eroi trasformati)
	e.hero_assign(t[0], ["lupo", "polpo", "vento", "giraffa", "tele", "mietitore", "ghiaccio"])
	for x in t[0]:
		if x.hero != null:
			x.hx = 5.0
			x.hxd = 5.0
	var cm: Callable = func(k: String) -> void: g.cmb = [{"k": k, "t": 5.0, "b0": 0}, null]
	var lw: GiocatoreSim = e.hero_of(0, "lupo")
	var gf: GiocatoreSim = e.hero_of(0, "giraffa")
	var cr: Array = []
	cm.call("lupo+polpo")
	g.poss = 1
	g.holder = t[1][0]
	cr.append(e.hero_stall_k(1) >= 1.5)
	cr.append(e.hero_aim_k(1) == 1.25)
	cm.call("lupo+vento")
	cr.append(absf(e.hero_slow(lw) - Superpoteri.COMBO_RUN) < 1e-9)
	cr.append(e.hero_drop_k(lw) == Superpoteri.COMBO_DROP)
	cm.call("giraffa+vento")
	cr.append(e.hero_range(0) == 2.0 * Superpoteri.VENTO_R)
	cm.call("giraffa+tele")
	cr.append(e.hero_drop_k(gf) == Superpoteri.COMBO_DROP)
	cr.append(e.hero_reach(gf) > 1.5)
	cm.call("tele+vento")
	var fl2: Dictionary = {"sx": 10.0, "sy": 20.0, "tx": 40.0, "ty": 20.0, "cx": 0.0, "cy": 0.0, "t": 1.0, "T": 2.0, "e": 1.0, "team": 0}
	var pp0: Dictionary = sim.lanci.flight_at(fl2, sim.lanci.flight_s(fl2, 0.5))
	var dd0: float = MathJs.hypot(fl2["tx"] - pp0["x"], fl2["ty"] - pp0["y"])
	for i in 20:
		e.hero_steer(fl2, {"x": fl2["tx"] + 30.0, "y": fl2["ty"]}, 0.1)
	var pp1: Dictionary = sim.lanci.flight_at(fl2, sim.lanci.flight_s(fl2, 0.5))
	var dd1: float = MathJs.hypot(fl2["tx"] - pp1["x"], fl2["ty"] - pp1["y"])
	cr.append(dd1 > dd0 + 5.0 and dd1 <= dd0 + Superpoteri.COMBO_EXT + 1e-6)
	cm.call("ghiaccio+mietitore")
	for k in Superpoteri.HERO_K:
		g.hz[0][k] = 99.0
		g.hz[1][k] = 99.0
	var qa: GiocatoreSim = t[1][0]
	var qb: GiocatoreSim = t[1][1]
	qa.frz = 3.0
	qb.frz = 0.0
	qa.st = 100.0
	qb.st = 100.0
	g.poss = 0
	g.holder = null
	e.hero_tick(0.5)
	cr.append(absf((100.0 - qa.st) - 2.0 * (100.0 - qb.st)) < 1e-6 and qb.st < 100.0)
	var combos_ok: bool = not cr.has(false)
	g.cmb = [null, null]
	for x in t[0] + t[1]:
		x.hx = 0.0
		x.frz = 0.0
	# IA: tra due compagni liberi allo stesso modo sceglie quello trasformato
	sim.schier.place_teams(0)
	g.pb = []
	g.flight = null
	g.poss = 0
	g.open = false
	g.mode = "play"
	var th: GiocatoreSim = t[0][0]
	var m1: GiocatoreSim = t[0][1]
	var m2: GiocatoreSim = t[0][2]
	th.x = 50.0
	th.y = Campo.MID
	m1.x = 50.0 + dir_of(0) * 14.0
	m2.x = m1.x
	m1.y = Campo.MID - 8.0
	m2.y = Campo.MID + 8.0
	g.holder = th
	for i in range(3, t[0].size()):
		t[0][i].x = 50.0 - dir_of(0) * 25.0
		t[0][i].y = 4.0 + (i - 3) * 4.0
	for i in t[1].size():
		t[1][i].x = 50.0 - dir_of(0) * 40.0
		t[1][i].y = 3.0 + i * 5.0
		t[1][i].mark = null
	for x in t[0] + t[1]:
		x.vx = 0.0
		x.vy = 0.0
		x.hero = null
		x.hx = 0.0
	var share: Callable = func() -> float:
		var aa: int = 0
		var bb: int = 0
		for i in 300:
			var qq: GiocatoreSim = sim.ia_lanc.ai_pick(th, false)["best"]
			if qq == m2:
				aa += 1
			elif qq == m1:
				bb += 1
		return float(aa) / maxi(1, aa + bb)
	var sh0: float = share.call()
	m2.hero = "polpo"
	m2.hx = 5.0
	var sh1: float = share.call()
	m2.hx = 0.0
	m2.hero = null
	# livelli di Ultimate Team: al livello 5 la trasformazione dura il 40% in piu' e la ricarica il 32% in meno
	var gl: GiocatoreSim = e.hero_of(0, "giraffa")
	if gl == null:
		gl = t[0][1]
	gl.hero = "giraffa"
	gl.hx = 0.0
	gl.hlv = 5
	g.hz[0]["giraffa"] = 0.0
	g.mode = "play"
	g.pull = null
	e.hero_use(0, "giraffa")
	var dur: float = Superpoteri.HERO["giraffa"]["dur"]
	var cd: float = Superpoteri.HERO["giraffa"]["cd"]
	var lv_ok: bool = absf(gl.hx - dur * 1.4) < 1e-6 and absf(g.hz[0]["giraffa"] - (dur * 1.4 + cd * 0.68)) < 1e-6
	e.hero_end(gl)
	gl.hlv = 0
	# (la squadra caricata online con gli eroi, utoPack e utoUnpack, e' di Ultimate Team: tappa M10)
	sim.schier.place_teams(0)
	var reset: bool = true
	for x in t[0] + t[1]:
		if Superpoteri._n(x.hx) > 0.0 or x.hrb != null or Superpoteri._n(x.frz) > 0.0:
			reset = false
	var both: Array = run(ra, rb, n, {"hero": "both"})
	var ok_b: bool = true
	var use_b: bool = true
	var con_st: int = 0
	for m in both:
		if m["stuck"] or m["nan"] > 0 or maxf(m["score"][0], m["score"][1]) != Campo.MATCH_TARGET:
			ok_b = false
		var h: Variant = m["st"].get("hero")
		if h != null:
			con_st += 1
		if not (h != null and h[0] > 0 and h[1] > 0):
			use_b = false
	var cr_t: PackedStringArray = PackedStringArray()
	for x in cr:
		cr_t.append(_sn(x))
	return [row("Tre eroi per squadra, ognuno col suo pulsante e il suo timer", ", ".join(PackedStringArray(rk)) if three else "no", three),
		row("Lupo mannaro: statistiche fisiche piu' alte, poi tornano com'erano e il timer riparte", "Velocità " + Js.stringa(v0) + " → " + Js.stringa(v_u) + ", poi " + ("di nuovo " + Js.stringa(lu.s.vel) if back else "non torna") + ("" if again else " (doppio uso!)"), up and back and again),
		row("Giraffa: vince i duelli in aria; Polpo: braccia piu' lunghe per intercettare", "duello " + Js.stringa(Js.arrotonda(s0["sa"] - s0["sd"])) + " → " + Js.stringa(Js.arrotonda(s1["sa"] - s1["sd"])) + ", raggio ×" + fx(pr, 1), gir and pol),
		row("Telecinetico: il disco cambia direzione, ma non la distanza che gli resta (e gira poco alla volta)", fx(d0, 1) + " m → " + fx(d1, 1) + " m, girato di " + Js.stringa(Js.arrotonda(ang * 180.0 / PI)) + "°", tk),
		row("Clone: la copia non prende dischi, inganna il marcatore e chi lancia, si allontana dal vero e sparisce con lui", "segue la copia " + Js.stringa(Js.arrotonda(fooled / 3.0)) + "% · dal vero " + fx(sep, 1) + " m", c_ok and fooled > 60 and fooled < 250 and sees and sep > 4.0 and gone),
		row("Stregone di ghiaccio: l'onda rallenta chi ha vicino, non chi e' lontano, e il gelo passa", "velocità " + fx(vn0, 1) + " → " + fx(vn1, 1) + " m/s (lontano " + fx(vf1, 1) + "), poi " + fx(vn2, 1), ice),
		row("Mietitore: gli avversari perdono energia in fretta (e gli scatti costano di più), i tuoi no", "−" + Js.stringa(Js.arrotonda(drop)) + " in 2 s, scatti ×" + Js.stringa(dk), reap),
		row("Signore del vento: i tuoi lanci arrivano piu' lontano, quelli avversari piu' corti, poi torna tutto come prima", "gittata " + Js.stringa(Js.arrotonda(ma)) + " → " + Js.stringa(Js.arrotonda(ma1)) + " m, avversari " + Js.stringa(Js.arrotonda(mb)) + " → " + Js.stringa(Js.arrotonda(mb1)) + " m", wind),
		row("Signore del tempo: stall avversario piu' veloce in difesa, rallentatore in attacco (per l'IA stall lento e lanci precisi)", "stall ×" + Js.stringa(sk1) + ", rallentatore " + Js.stringa(Js.arrotonda(slow * 100.0)) + "%, IA ×" + Js.stringa(sk0) + " e mira ×" + Js.stringa(aim), tempo_ok),
		row("Combo: la barra si riempie giocando, l'aggancio fa partire «Volo lento» e la barra si svuota", ("barra piena" if full else "barra vuota") + ", " + ("combo partita" if (e.combo_on(0, "giraffa+tempo") or not cmb_end) else "combo no") + (", poi finita" if cmb_end else ""), cmb_ok and cmb_end),
		row("Le altre combo: Branco, Corsa nel vento, Corrente ascensionale, Ascensore, Uragano, Gelo mortale", " ".join(cr_t), combos_ok),
		row("L'IA cerca i compagni trasformati: tra due ricevitori uguali sceglie quasi sempre l'eroe", Js.stringa(Js.arrotonda(sh0 * 100.0)) + "% → " + Js.stringa(Js.arrotonda(sh1 * 100.0)) + "%", sh1 >= 0.85 and sh1 > sh0 + 0.25),
		row("Livelli degli eroi (Ultimate Team): durata piu' lunga e ricarica piu' corta", "giraffa al livello 5: " + fx(dur * 1.4, 1) + " s", lv_ok),
		row("Squadra online con gli eroi: solo i titolari li portano e chi la scarica li ritrova", "rinviato alla tappa M10", false, "serve il dominio di Ultimate Team (utoPack, utoUnpack)"),
		row("A ogni punto le trasformazioni finiscono", _sn(reset), reset),
		row("Partite con gli eroi: finiscono regolarmente e le due IA usano i poteri", "%d su %d" % [con_st, n], ok_b and use_b)]
