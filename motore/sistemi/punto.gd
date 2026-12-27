class_name Punto
extends SistemaSim
## Flusso del punto e dell'aggiornamento: meta, intervallo, secondo tempo, passo di simulazione, update(dt) di ogni fotogramma, tuffo difensivo a tempo.
## Qui stanno anche le difficolta' dell'IA (DIFF_AI), l'identita' tattica delle squadre e i piccoli aiuti aiTeam, AIK, idOf, thinkFor. PWA: 10-punto-update.js.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const K_DEF: float = 0.85       # 1 = velocita' originale: tutto il gioco va al 95% in attacco, all'85% in difesa manuale e al 130% in difesa automatica (scorre da sola)
const K_ATT: float = 0.95
const K_DEF_AUTO: float = 1.3
const SIM_STEP: float = 1.0 / 60.0
# tuffo difensivo a tempo: quando l'avversario lancia e un tuo difensore e' a distanza di tuffo dal punto d'arrivo, il gioco va al rallentatore
const SLOW_TAIL: float = 0.8
const SLOW_K: float = 0.3
const DIVE_REM: float = 0.36
const DIVE_COOL: float = 20.0   # pausa minima tra due occasioni (s)
const DIVE_NEAR: float = 4.0    # distanza massima dal ricevitore (m)
# difesa automatica: i momenti a tempo (tuffo, duello in salto) restano ma sono rari
const DEF_EVT_COOL: float = 32.0
const DEF_EVT_P: float = 0.6
const DIVE_BONUS: Dictionary = {"green": 0.22, "yellow": 0.06, "red": -0.15}
## Difficolta' della partita veloce: 0 facile, 1 medio, 2 difficile, 3 estrema. Agisce solo sulla squadra avversaria (team 1) e non sulle statistiche.
## smart = quanto legge mismatch, marcature e probabilita' dei lanci; poach = aiuti lontano dal disco; react = ritardo di reazione sul lancio;
## adapt = quanto si adatta a cio' che ripeti; sw = cambi di marcatura quando un difensore e' battuto
const DIFF_AI: Array = [
	{"noise": 1.0, "think": 1.0, "wander": 1.0, "sprint": 0.0, "hb": 1.0, "mark": 1.0, "pat": 0.0, "smart": 0.35, "poach": 0.45, "react": 1.15, "adapt": 0.0, "sw": 0.3},
	{"noise": 0.95, "think": 1.02, "wander": 0.95, "sprint": 0.04, "hb": 1.07, "mark": 0.9, "pat": 0.95, "smart": 0.8, "poach": 0.8, "react": 1.0, "adapt": 0.35, "sw": 0.6},
	{"noise": 0.85, "think": 1.05, "wander": 0.8, "sprint": 0.08, "hb": 1.15, "mark": 0.75, "pat": 1.3, "smart": 1.2, "poach": 1.1, "react": 0.85, "adapt": 0.7, "sw": 0.9},
	{"noise": 0.75, "think": 1.0, "wander": 0.65, "sprint": 0.12, "hb": 1.22, "mark": 0.6, "pat": 1.3, "smart": 1.5, "poach": 1.3, "react": 0.72, "adapt": 0.9, "sw": 1.0}]
## Bonus di statistiche dei 7 avversari per livello (Facile, Medio, Difficile, Estrema).
const DIFF_PLUS: Array = [0, 2, 4, 6]
## IDENTITA' TATTICA delle squadre: nasce dal nome (fissa) e dalle qualita' dei 7 in campo.
const ID0: Dictionary = {"deep": 0.0, "pat": 0.0, "press": 0.3, "poach": 0.5, "tags": []}


## PWA: teamIdentity(seedStr,list). deep: -1 gioco corto ... +1 gioco lungo; pat: -1 ritmo alto ... +1 possesso paziente; press: probabilita' di marcare in anticipo; poach: quanto aiutano lontano dal disco.
static func team_identity(seed_str: String, lista: Array) -> Dictionary:
	var r: Rng = Rng.new(Js.hash_str("idn|" + seed_str))
	var avg: Callable = func(k: String) -> float:
		var tot: float = 0.0
		for o in lista:
			tot += o["s"][k]
		return tot / lista.size()
	var deep: float = clampf((r.prossimo() * 2.0 - 1.0) * 0.7 + ((avg.call("spa") + avg.call("vel")) / 2.0 - avg.call("lan")) / 22.0, -1.0, 1.0)
	var pat: float = clampf((r.prossimo() * 2.0 - 1.0) * 0.7 + (avg.call("vis") - avg.call("vel")) / 25.0, -1.0, 1.0)
	var press: float = clampf(0.3 + (r.prossimo() - 0.5) * 0.6 + (avg.call("dif") - avg.call("lan")) / 60.0, 0.05, 0.9)
	var poach: float = clampf(0.5 + (r.prossimo() - 0.5) * 0.8 + (avg.call("vis") - 60.0) / 80.0, 0.1, 1.0)
	var tags: Array = []
	if deep > 0.3:
		tags.append("gioco lungo")
	elif deep < -0.3:
		tags.append("gioco corto")
	if pat > 0.3:
		tags.append("possesso paziente")
	elif pat < -0.3:
		tags.append("ritmo alto")
	if press > 0.55:
		tags.append("difesa in anticipo")
	elif press < 0.2:
		tags.append("difesa di contenimento")
	if poach > 0.75:
		tags.append("aiuti e raddoppi")
	return {"deep": deep, "pat": pat, "press": press, "poach": poach, "tags": tags}


## PWA: idOf(t). L'identita' tattica della squadra (quella predefinita se non ne ha).
func id_of(team: int) -> Dictionary:
	if g.idn.size() > team and g.idn[team] != null:
		return g.idn[team]
	return ID0


## PWA: aiTeam(t). Squadra guidata dall'IA anche nelle scelte tattiche.
func ai_team(team: int) -> bool:
	return team == 1 or g.auto


## PWA: AIK(t). I parametri di difficolta' dell'IA per la squadra t (la tua squadra usa sempre il livello 0).
func aik(team: int) -> Dictionary:
	if team == 1 and not g.ai_dyn.is_empty():
		return g.ai_dyn   # difficolta' Dinamica: la riga interpolata, pronta dall'avvio
	return DIFF_AI[int(g.lvl[1]) if (team == 1 and g.lvl.size() > 1 and g.lvl[1] != null) else 0]


## PWA: thinkFor(t,lo,hi,p). Tempo di riflessione: la Visione fa decidere prima (99 -> 16% piu' rapido, 30 -> 12% piu' lento; 60 = standard).
func think_for(team: int, lo: float, hi: float, p: Variant = null) -> float:
	var base: float = s.rng.intervallo(lo, hi) * aik(team)["think"]
	return base * (1.0 + (60.0 - p.s.vis) * 0.004 if p != null else 1.0)


## Solo nell'app: quanto oltre la portata ci si puo' tuffare (m): DR_APP[0] con Tuffo 40, DR_APP[1] con Tuffo 100.
## Nella PWA erano 3 e 5,4 m: nelle partite intere un difensore bloccava il disco in tuffo anche da 6 m, piu' del doppio di qualsiasi altro intercetto.
const DR_APP: Array = [1.6, 3.2]
## Solo nell'app: quanto cala la probabilita' di un tuffo per ogni metro oltre la portata (nella PWA 0,10).
const TUFFO_CALO_APP: float = 0.14


## PWA: drOf(p). Quanto oltre la portata ci si puo' tuffare: da 3 m (Tuffo 40) a 5,4 m (Tuffo 100); nell'app da 1,6 a 3,2 m (DR_APP).
func dr_of(p: GiocatoreSim) -> float:
	var tf: float = clampf((s.atl.ath_stat(p, "tuf") - 40.0) / 60.0, 0.0, 1.0)
	if RegolePwa.solo_pwa:
		return 3.0 + 2.4 * tf
	return lerpf(DR_APP[0], DR_APP[1], tf)


## Quanto cala la probabilita' di un tuffo per ogni metro oltre la portata. PWA: 0,10; nell'app TUFFO_CALO_APP.
func tuffo_calo() -> float:
	return 0.1 if RegolePwa.solo_pwa else TUFFO_CALO_APP


## PWA: defEvt(f). In difesa automatica i momenti a tempo sono rari: dopo ognuno passa almeno DEF_EVT_COOL secondi.
func def_evt(f: Dictionary) -> bool:
	if f["team"] != 1 or s.defman() or g.auto:
		return true   # in attacco e in difesa manuale gli stacchi ci sono sempre
	if g.skip == true or Superpoteri._n(g.dive_cool) > 0.0 or s.rng.prossimo() > DEF_EVT_P:
		return false
	g.dive_cool = DEF_EVT_COOL
	return true


## PWA: scoreGoal(team,p,kind). Meta: punteggio, banner, contatori, registro per il riepilogo.
func score_goal(team: int, p: GiocatoreSim, kind: Variant = null) -> void:
	var primi: String = g.primi if g.primi != null else ""
	if primi != "" and (team == 1 or primi != "score"):
		g.primi_miss = true
		g.flight = null
		return
	if g.drill != null:
		g.flight = null   # allenamento: niente punteggio, si ricomincia
		s.ganci.emetti("sfx", ["goal", team])
		s.ganci.emetti("toast", ["Meta!" if team == 0 else "Meta avversaria", team])
		s.ia_def.drill_evt("goal", team, p, kind)
		return
	if not g.seen.is_empty():   # gli schemi che hai appena usato: l'avversario se li ricorda
		var ka: String = g.sch["att"]
		var kd: String = g.sch["def"]
		g.seen["att"][ka] = (g.seen["att"][ka] if g.seen["att"].has(ka) else 0) + 1
		g.seen["def"][kd] = (g.seen["def"][kd] if g.seen["def"].has(kd) else 0) + 1
	# per il riepilogo della partita
	g.pt_log.append({"rec": 1 - int(g.pull_team), "by": team, "att": g.sch["att"], "def": g.sch["def"]})
	if not RegolePwa.solo_pwa:
		g.pt_log.back()["od"] = g.opp["def"]   # la difesa dell'IA in questo punto: la cambia se il tuo schema la buca
	var r_tab: Dictionary = g.sch_r if team == 0 else g.def_r
	var k2: String = g.sch["att"] if team == 0 else g.sch["def"]
	if not r_tab.has(k2):
		r_tab[k2] = [0, 0]
	r_tab[k2][1] += 1
	# break subiti di fila con lo stesso schema d'attacco: dal secondo l'interfaccia lo segnala prima del pull
	if g.adw.is_empty():
		g.adw = {"k": "", "n": 0}
	var a: Dictionary = g.adw
	if team == 1 and int(g.pull_team) == 1:
		var k: String = g.rep[0]["k"] if (not g.rep.is_empty() and g.rep[0]["k"] != "") else g.sch["att"]
		if a["k"] == k:
			a["n"] += 1
		else:
			a["k"] = k
			a["n"] = 1
	else:
		a["n"] = 0
	if primi == "":
		s.rose.check_injuries()
	if team == 1:
		var k3: String = g.opp["att"]
		if not g.ai_rec.has(k3):
			g.ai_rec[k3] = [0, 0]
		g.ai_rec[k3][0] += 1
	g.score[team] += 1
	MoralePartita.dopo_meta(g, s.sq, team, int(g.pull_team))
	g.mode = "banner"
	s.ganci.emetti("sfx", ["goal", team])
	s.ganci.emetti("shake", [7 if team == 0 else 4])
	g.banner = {"t": 2.4, "team": team, "scorer": p, "kind": kind}
	g.flight = null
	if g.score[team] >= g.target:
		s.ganci.emetti("meta_decisiva")
	s.ganci.emetti("vibe", [40])


## PWA: halfTime(). Pausa a meta' partita: si recupera pochissima energia e chi ha iniziato in difesa (il pull) riparte in attacco.
func half_time() -> void:
	g.mode = "half"
	g.half_done = true
	for p in s.sq:
		p.st = minf(100.0, p.st + float(Campo.HALF_REST))
	for q in t[1]:
		q.st = minf(100.0, q.st + float(Campo.HALF_REST))
	g.next_rec = 1.0 - g.start_rec
	s.ganci.emetti("half")
	if not g.injured.is_empty():
		s.ganci.emetti("injury", [g.injured])


## PWA: startSecondHalf().
func start_second_half() -> void:
	g.point_no += 1.0
	g.dir = [-g.dir[0], -g.dir[1]]
	s.schier.start_point(int(g.next_rec))
	s.ganci.emetti("menu")


## PWA: advanceSimulation(remainder,elapsed,step). Esegue passi da SIM_STEP finche' c'e' tempo; step ritorna false per fermarsi. Ritorna il tempo che avanza.
func advance_simulation(remainder: float, elapsed: float, step: Callable) -> float:
	remainder += elapsed
	while remainder >= SIM_STEP - 1e-9:
		remainder -= SIM_STEP
		if step.call(SIM_STEP) == false:
			return 0.0
	return maxf(0.0, remainder)


## PWA: update(dt). Un fotogramma di simulazione.
func update(dt: float) -> void:
	if g.mode == "draft":
		return
	var dtr: float = dt   # tempo reale (il rallentatore agisce solo sul tempo di gioco)
	var kt: float = (K_DEF if (g.auto or s.defman()) else K_DEF_AUTO) if (g.poss == 1 and g.pull == null) else K_ATT
	if g.opt.get("due_umani", false):
		kt = K_ATT
	g.k = g.k + (kt - g.k) * (1.0 - MathJs.exp(-dt * 3.0)) if g.k != 0.0 else kt   # il cambio di velocita' e' graduale
	if g.slow_tail > 0.0:
		g.slow_tail -= dtr
	if g.opt.get("difesa_torneo", false):
		_tuffo_anticipo()
	g.dive_scene = g.dive_win != null or g.slow_tail > 0.0
	var st: float = SLOW_K if g.dive_scene else 1.0
	if g.dive_win != null and g.dive_win.get("anticipo", false):
		g.slow_k = g.dive_win["scala"]
	else:
		g.slow_k = g.slow_k + (st - g.slow_k) * (1.0 - MathJs.exp(-dtr * 10.0))
	if Superpoteri._n(g.dive_cool) > 0.0:
		g.dive_cool -= dtr
	for team in t:
		for p in team:
			if p.dv != null and p.dv.get("end") == null and not (g.dive != null and g.dive["p"] == p):
				p.dv["end"] = 0.0 if g.tick == null else float(g.tick)   # tuffo rimasto senza proprietario: il giocatore si rialza comunque
	dt *= g.k * g.slow_k * s.eroi.hero_time_tick(dtr)   # hero_time_tick: il rallentatore del signore del tempo
	if g.edge != null:
		g.edge["t"] -= dt
		if g.edge["t"] <= 0.0:
			g.edge = null   # il vantaggio del pull dura pochi secondi di gioco
	if g.mode == "banner":
		g.banner["t"] -= dt
		if g.banner["t"] <= 0.0:
			if maxf(g.score[0], g.score[1]) >= g.target:
				g.mode = "over"
				s.ganci.emetti("over")
			elif not g.half_done and maxf(g.score[0], g.score[1]) >= s.durata.half_at():
				half_time()
			else:
				g.next_rec = 1.0 - g.banner["team"]
				g.point_no += 1.0
				g.dir = [-g.dir[0], -g.dir[1]]
				s.schier.start_point(int(g.next_rec))
				s.ganci.emetti("menu")
				if not g.injured.is_empty():
					s.ganci.emetti("injury", [g.injured])
		return
	if g.mode == "ready":
		if not g.scheme_open and (int(g.pull_team) == 1 or g.auto or g.opt.get("due_umani", false)):
			g.ready_t -= dt
			if g.ready_t <= 0.0:
				s.ia_lanc.ai_pull()
		return
	if g.mode != "play":
		return
	s.poser.poser_tick()   # tratto Poser (24-poser.js): chi ha il disco sotto stall rende di piu'
	g.gt = (0.0 if g.gt == null else float(g.gt)) + dt   # tempo di gioco (vale anche nei test e nelle mete simulate, dove G.tick non avanza)
	s.eroi.hero_tick(dt)   # superpoteri: timer, trasformazioni e IA
	if g.drill != null and g.drill["wait"] > 0.0:
		g.drill["wait"] -= dtr
		if g.drill["wait"] <= 0.0:
			if g.drill["done"]:
				g.drill["wait"] = 0.0
				s.ganci.emetti("drill", ["end"])
				return
			s.ia_def.drill_start()
			return
	if g.freeze > 0.0:
		g.freeze -= dt
		# Anche durante la pausa della presa il tempo di gioco avanza.
		if not RegolePwa.solo_pwa:
			s.prese.scivola_tuffi()
		return
	if g.primi != "defDive" and g.primi != "handblock" and g.primi != "score":
		s.playbook.update_play(dt)
		s.ia_att.update_attackers(dt)
		if g.opt.get("difesa_torneo", false) and g.flight != null and not g.flight.has("anticipo"):
			_tuffo_anticipo()
		s.ia_def.update_defenders(dt)
		s.ia_def.separate()
	if not RegolePwa.solo_pwa:
		s.prese.scivola_tuffi()   # chi ha preso in tuffo scivola verso il punto della presa (novita' dell'app)
	if g.flight != null:   # lo scatto sui lanci lunghi consuma energia: meno con la Resistenza alta
		var corridori: Array = []
		if g.sprint != null and g.hold:
			corridori.append(g.sprint["p"])
		corridori.append_array(g.ai_sprint)
		for q in corridori:
			if q.fl != null and q.st > 0.0 and MathJs.hypot(q.x - q.fl["x"], q.y - q.fl["y"]) > 0.6:
				q.st = maxf(0.0, q.st - Movimento.SPRINT_DRAIN * s.eroi.hero_drain(q) * (1.5 - q.s.res / 100.0) * (0.7 if q.tratto == "iron" else 1.0) * (Movimento.AI_SPRINT_COST if g.ai_sprint.has(q) else 1.0) * dt)   # l'IA scatta piu' spesso e si stanca meno
	s.lanci.update_disc(dt)
	if g.mode != "play":
		return
	if g.goal_wait != null:
		var w: Dictionary = g.goal_wait
		w["t"] -= dt
		g.stall_t = 0.0
		g.think = maxf(g.think, 1.0)
		if w["t"] <= 0.0:
			g.goal_wait = null
			score_goal(w["team"], w["p"], w.get("kind"))
		return   # presa in tuffo in meta: il tuffo si vede, poi la meta
	dive_offer(dtr)
	var h: GiocatoreSim = g.holder
	if h != null and g.flight == null:
		g.hold_t += dt
		if g.walk != null:   # dopo un turnover: prima raggiunge il disco; se e' nella meta che attacca, poi cammina fino alla linea di meta
			var wk: Dictionary = g.walk
			var tg: Variant = wk["line"] if wk.get("stage", 0) != 0 else wk["pick"]
			if MathJs.hypot(h.x - tg["x"], h.y - tg["y"]) < 0.6:
				if wk.get("stage", 0) == 0 and wk.get("line") != null:
					wk["stage"] = 1
				else:
					g.walk = null
					g.think = s.rng.intervallo(0.7, 1.1)
		var waiting: bool = g.walk != null
		if waiting:
			g.think = maxf(g.think, 0.6)
			g.stall_t = 0.0
		if not waiting and g.marker != null and MathJs.hypot(g.marker.x - h.x, g.marker.y - h.y) < 3.8:
			g.stall_t += dt * (g.stall_k if h.t == 0 else 1.0) * s.eroi.hero_stall_k(h.t)   # g.stall_k: il tutorial in partita rallenta (o ferma) il conteggio
		if g.stall_t >= 10.0:
			s.ganci.emetti("sfx", ["whistle"])
			s.ganci.emetti("toast", ["Stall! Disco perso", 1 - h.t])
			s.prese.turnover(1 - h.t, h.x, h.y, g.marker, "", 1 - h.t)
			return
		if g.hb_ok != h or waiting:
			g.hb_confermato = null
		if not RegolePwa.solo_pwa and g.hb_att != null and g.hb_att["q"] != g.marker:
			g.hb_att = null
		if g.opt.get("due_umani", false):
			return
		if h.t == 1 and not g.auto and s.defman() and g.skip != true:   # il cerchio dell'handblock deve sempre partire intero: se il tuo marcatore arriva quando manca poco al lancio, l'avversario aspetta
			var mk: GiocatoreSim = g.marker
			if mk != null and mk.t == 0 and g.hb_ok != h and MathJs.hypot(mk.x - h.x, mk.y - h.y) < 3.8:
				var need: float = s.lanci.hb_dur(h, mk) * (g.k if g.k != 0.0 else K_DEF) + 0.04
				if g.think < need:
					g.think = need
				g.hb_ok = h
		if h.t == 1 and g.primi != null and g.primi != "":
			if g.primi == "handblock":
				g.think -= dt
				if g.think <= 0.0:
					s.lanci.do_throw(h, t[1][1].x, t[1][1].y, t[1][1], 0)
			return
		if (h.t == 1 or g.auto) and not waiting:
			var lv: Dictionary = aik(h.t)
			# La ricerca di un compagno libero finisce appena compare il cerchio.
			var manuale: bool = h.t == 1 and not g.auto and not RegolePwa.solo_pwa and s.defman() and g.skip != true
			if manuale and (g.hb_att != null or s.lanci.hb_window() != null):
				g.hb_confermato = h
			var confermato: bool = manuale and g.hb_confermato == h
			if not confermato and not g.open and s.playbook.pb_wait(h):
				var mk2: GiocatoreSim = g.marker
				var hold: float = ((s.lanci.hb_dur(h, mk2) if (mk2 != null and mk2.t == 0) else 0.85) + 0.12) * (g.k if g.k != 0.0 else K_DEF)
				if g.think < hold:
					g.think = hold   # schema a sequenza: non lancia finche' non e' pronto
			var pat_t: float = lv["pat"] + maxf(0.0, id_of(h.t)["pat"]) * 0.9
			if not confermato and pat_t > 0.0 and g.stall_t < 7.0 and g.hold_t < 7.0 and not g.open:   # il passaggio d'apertura dopo il pull non aspetta nessuno: la difesa e' ancora lontana
				var mk3: GiocatoreSim = g.marker
				var hold2: float = ((s.lanci.hb_dur(h, mk3) if (mk3 != null and mk3.t == 0) else 0.85) + 0.12) * (g.k if g.k != 0.0 else K_DEF)
				if g.think < hold2 and s.ia_lanc.ai_pick(h)["open"] < pat_t:
					g.think = hold2   # difficolta': aspetta un ricevitore libero
			g.think -= dt
			if manuale and not confermato and s.lanci.hb_window() != null:
				g.hb_confermato = h
			if g.think <= 0.0 or g.stall_t > 8.6:
				g.hb_confermato = null
				s.ia_lanc.ai_throw(h)


## PWA: diveCandidate(f). Il difensore che puo' tuffarsi sul disco in arrivo (prima quello che guidi).
func dive_candidate(f: Dictionary) -> Variant:
	var l: Dictionary = {"x": f["tx"], "y": f["ty"]}
	var p0: Variant = g.ctrl
	if p0 != null and p0.t == 1 - int(f["team"]):
		var d: float = MathJs.hypot(p0.x - l["x"], p0.y - l["y"])
		var r: float = s.prese.reach_of(f, p0)
		if d > r and d <= r + dr_of(p0) + 0.5:
			return p0   # prima di tutti il difensore che stai guidando
	var best: Variant = null
	var bd: float = 1e9
	for p in t[1 - int(f["team"])]:
		var d2: float = MathJs.hypot(p.x - l["x"], p.y - l["y"])
		var r2: float = s.prese.reach_of(f, p)
		if d2 > r2 and d2 <= r2 + dr_of(p) + 0.5 and d2 - r2 < bd and (f["intended"] == null or MathJs.hypot(p.x - f["intended"].x, p.y - f["intended"].y) <= DIVE_NEAR):
			bd = d2 - r2
			best = p
	return best


## Torneo: una sola previsione per lancio, anche se lo scatto precede il rilascio.
func _tuffo_anticipo() -> void:
	var f: Variant = g.flight
	var q: GiocatoreSim = g.ctrl
	if g.dive_win != null and (f == null or not g.dive_win.get("anticipo", false) or f.get("anticipo") != q or g.dive_win.get("p") != q):
		g.dive_win = null
	if f == null or q == null or g.auto or g.skip == true or not s.defman() or not s.ia_def.impegnato(q):
		if g.dive_win != null and g.dive_win.get("anticipo", false):
			g.dive_win = null
		return
	if f["team"] != 1 and not g.opt.get("due_umani", false):
		return
	if not f.has("anticipo"):
		if not s.ia_def.in_anticipo(q):
			return
		f["anticipo"] = q
		f["campione_scatto"] = Vector3(q.x, q.y, f["t"])
		f["fine_scatto"] = f["t"] + s.ia_def.residuo_scatto() * s.eroi.velocita_disco(f)
		var stima := s.intercetti.prevedi_anticipo(f, q, s.ia_def.velocita_scatto(q), s.ia_def.residuo_scatto())
		if stima.is_empty() or stima["diretto"]:
			return
		f["tuffo_previsto"] = stima
	if f.get("anticipo") != q or not f.has("tuffo_previsto"):
		return
	# Attendi l'ultimo decimo prima del contatto, anche se il disco passa durante il passo.
	var previsione: Dictionary = f["tuffo_previsto"]
	var residuo: float = (previsione["tempo"] - f["t"]) / s.eroi.velocita_disco(f)
	if residuo > 0.10:
		return
	f.erase("tuffo_previsto")
	if residuo <= 0.0:
		return
	# Il cerchio segue il volo, anche se cambia la velocità del gioco.
	var durata: float = previsione["tempo"] - f["t"]
	var difesa := clampf(s.atl.ath_stat(q, "dif") / 100.0, 0.0, 1.0)
	var verde: float = 0.09 + 0.065 * difesa + 0.065 * previsione["precisione"]
	g.dive_win = {
		"anticipo": true, "p": q, "inizio": f["t"], "contatto": previsione["tempo"],
		"scala": clampf(residuo / (0.60 * (g.k if g.k > 0.0 else K_DEF)), 0.10, 0.85),
		"t": 0.0, "W": durata, "tp": durata * 0.74, "tol": durata * verde / 0.4,
		"done": false, "color": null
	}


## PWA: diveOffer(dtr). Cerchio standard vicino al punto di arrivo.
func dive_offer(dtr: float) -> void:
	if g.opt.get("difesa_torneo", false):
		return   # il cerchio di Anticipa avanza con il disco
	var f: Variant = g.flight
	var w: Variant = g.dive_win
	if w != null:
		w["t"] += dtr * (g.tm_k if g.tm_k != 0.0 else 1.0)   # con il signore del tempo il cerchio va piano quanto il gioco
		if f == null or w["t"] >= w["W"] + 0.2:
			g.dive_win = null
		return
	if f == null or f.get("_offer") == true or f["team"] != 1 or (g.auto and g.test_dive == null) or g.skip == true or Superpoteri._n(g.dive_cool) > 0.0:
		return
	var rem: float = f["T"] - f["t"]
	if rem > DIVE_REM:
		return
	f["_offer"] = true
	var p: Variant = dive_candidate(f)
	if p == null:
		return
	var man: bool = s.defman() or g.auto
	if not man and s.rng.prossimo() > DEF_EVT_P:
		return
	var ww: float = maxf(0.8, rem / ((g.k if g.k != 0.0 else K_DEF) * SLOW_K))
	g.dive_win = {"p": p, "t": 0.0, "W": ww, "tp": ww * 0.78, "tol": ww * 0.32, "done": false, "color": null}
	g.dive_cool = DIVE_COOL if man else DEF_EVT_COOL
	g.dive_focus = p   # la tolleranza in secondi e' proporzionale alla durata: cerchio piu' veloce = tempismo piu' stretto


## PWA: endDive(). Chiude il tuffo in corso: chi si e' buttato si rialza.
func end_dive() -> void:
	var dv: Variant = g.dive
	g.dive = null
	g.dive_win = null
	if dv != null and dv["p"].dv != null and dv["p"].dv.get("end") == null:
		dv["p"].dv["end"] = 0.0 if g.tick == null else float(g.tick)


## PWA: diveTap(). Tocco sul pulsante TUFFO: il tempismo decide il colore (verde, giallo, rosso).
func dive_tap() -> bool:
	var w: Variant = g.dive_win
	var f: Variant = g.flight
	if w == null or w["done"] or f == null:
		return false
	var q: float = clampf(1.0 - absf(w["t"] - w["tp"]) / w["tol"], 0.0, 1.0)
	var color: String = "green" if q >= 0.6 else ("yellow" if q >= 0.25 else "red")
	w["done"] = true
	w["color"] = color
	w["q"] = q
	s.ganci.emetti("sfx", ["timing", q])
	s.ganci.emetti("sfx", ["dive"])
	if w.get("anticipo", false):
		return true   # verifica_anticipo risolve il contatto sul campo
	g.dive = {"p": w["p"], "qual": q, "color": color}
	w["p"].fl = {"x": f["tx"], "y": f["ty"]}
	w["p"].fl_d = 0.0
	w["p"].boost = 1.0   # il difensore si butta verso il punto d'arrivo
	w["p"].dv = {"t0": 0.0 if g.tick == null else float(g.tick), "dir": 1 if f["tx"] >= w["p"].x else -1, "end": null}   # animazione del tuffo (la disegna l'interfaccia)
	return true
