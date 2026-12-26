class_name Preparazione
extends SistemaSim
## Preparazione della partita: giocatori, rosa, squadre in campo, forma del giorno, inizio partita. PWA: 01-nucleo.js (newPlayer, mkP, newCounters, resetStats) e
## 12-allenamenti-rose.js (setSquad, applyRoster, applyForm, restoreForm, newGame).

## La rosa di base della tua squadra (ROSTERS[0] della PWA, 14 giocatori): con initTeams e' la rosa all'avvio, prima di setSquad.
const ROSTER_BASE_TUA: Array = [
	["Giulia","H",88,80,72,58,52,70,58,68,84,94,78,90,27,64],
	["Matteo","H",82,74,86,62,58,66,60,64,78,91,74,85,24,62],
	["Sofia","H",78,84,66,70,55,78,64,72,90,89,84,95,21,70],
	["Luca","C",64,58,60,74,88,84,78,80,62,75,93,80,25,82],
	["Marco","C",60,55,58,80,72,90,70,86,48,72,92,76,29,86],
	["Elena","C",66,60,62,68,80,76,92,74,70,78,97,84,18,78],
	["Andrea","C",58,52,55,84,94,72,66,90,56,70,99,74,30,90],
	["Beatrice","H",80,76,70,52,48,60,50,58,80,88,72,86,22,60],
	["Tommaso","H",74,70,78,56,54,62,54,60,72,85,76,80,26,62],
	["Alice","H",70,78,64,50,46,58,52,56,76,82,72,84,17,58],
	["Lorenzo","C",56,50,52,70,76,80,66,78,58,72,88,74,23,80],
	["Valentina","C",54,52,50,76,70,74,82,72,60,70,90,78,20,76],
	["Davide","C",52,48,50,66,84,70,72,76,54,72,91,72,28,74],
	["Nicola","C",50,46,48,72,68,86,64,84,52,70,94,76,29,88]]


## Le sette avversarie di base (ROSTERS[1] della PWA): nome, ruolo, 9 statistiche, talenti e eta'. Le prende initTeams: poi loadOpp le riscrive con la rosa vera.
const ROSTER_BASE_AVV: Array = [
	["Davide", "H", 84, 78, 76, 60, 54, 70, 56, 66, 82, 90, 76, 84, 26, 74],
	["Chiara", "H", 80, 82, 64, 66, 56, 74, 62, 70, 86, 88, 78, 88, 22],
	["Paolo", "H", 76, 70, 82, 64, 60, 68, 58, 66, 74, 86, 74, 80, 28],
	["Nico", "C", 62, 56, 58, 76, 86, 82, 74, 82, 66, 76, 90, 82, 24],
	["Fabio", "C", 60, 54, 56, 78, 70, 88, 68, 84, 52, 74, 88, 76, 27],
	["Irene", "C", 64, 58, 60, 70, 78, 74, 88, 76, 72, 78, 92, 84, 20],
	["Sara", "C", 56, 50, 54, 82, 90, 70, 64, 88, 58, 72, 94, 78, 23]]


## PWA: newCounters(). I contatori di un giocatore (per le statistiche della partita).
static func new_counters() -> Dictionary:
	return {"lan": [0, 0], "spa": [0, 0], "buc": [0, 0], "dif": 0, "sal": 0, "tuf": 0, "sca": 0, "vel": 0, "vis": 0, "res": 0, "pre": 0, "agi": 0, "mk": 0, "cut": 0, "rst": 0, "dec": 0, "g": 0, "a": 0, "pts": 0}


## PWA: statOrig(r,k). Statistica di una riga di rosa di prova (le righe corte non hanno Presa e Agilita': si ricavano da lancio, salto, scatto e velocita').
static func stat_orig(r: Array, k: String) -> float:
	if k == "res":
		return float(r[15]) if r.size() > 15 else 60.0
	if k == "pre":
		return Js.arrotonda(r[2] * 0.35 + r[6] * 0.25 + r[7] * 0.4)
	if k == "agi":
		return Js.arrotonda(r[7] * 0.7 + r[9] * 0.3)
	return float(r[2 + Campo.KEYS.find(k)])


## Verita' alla JavaScript (!!x) per i valori che possono mancare.
static func _t(v: Variant) -> bool:
	return v != null and not (v is bool and not v) and not ((v is int or v is float) and v == 0) and not (v is String and v == "")


## PWA: newPlayer(t,i,o). Un giocatore nuovo; o: {name, role, tl, tf, tv, age, s, full?, label?, f?, gen?, pos?, trait?, dev?, cond?, sk?, car?}.
static func new_player(team: int, i: int, o: Dictionary) -> GiocatoreSim:
	var p: GiocatoreSim = GiocatoreSim.new()
	var full: String = o["full"] if (o.get("full") != null and o["full"] != "") else o["name"]
	p.t = team
	p.i = i
	p.id = i
	p.slot = i
	p.look = Aspetto.make_look(full, _t(o.get("f")))
	p.f = _t(o.get("f"))
	p.pos = o.get("pos")
	p.name = o["name"]
	p.full = full
	p.label = o["label"] if (o.get("label") != null and o["label"] != "") else o["name"]
	p.gen = _t(o.get("gen"))
	p.role = o["role"]
	p.tl = o["tl"]
	p.tf = o["tf"]
	p.tv = o["tv"]
	p.age = o["age"]
	p.tal = Js.arrotonda((o["tl"] + o["tf"] + o["tv"]) / 3.0)
	p.tr = false
	if o.has("trait"):
		p.tratto = o["trait"]
	else:
		var tr: String = Tratti.trait_for(full, o["s"], o["role"])
		p.tratto = tr if tr != "" else null
	p.dev = o["dev"] if (o.get("dev") != null and o["dev"] != 0.0) else Tratti.dev_of(full)
	p.cond = o["cond"] if o.get("cond") != null else 100.0
	p.sk = o["sk"] if o.get("sk") != null else 1.0
	p.car = o["car"] if Js.vero(o.get("car")) else null
	p.m = new_counters()
	p.st = 100.0
	p.spr = false
	p.inj = 0.0
	p.inj_new = false
	p.s = o["s"]
	p.cs = "set"
	return p


## PWA: mkP(t,i,r). Un giocatore dalla riga di una rosa di prova.
static func mk_p(team: int, i: int, r: Array) -> GiocatoreSim:
	var st: Dictionary = {}
	for k in Campo.KEYS:
		st[k] = stat_orig(r, k)
	return new_player(team, i, {"name": r[0], "role": r[1], "tl": float(r[11]), "tf": float(r[12]), "tv": float(r[13]), "age": float(r[14]) if r[14] != 0 else 22.0, "s": st})


## PWA: initTeams() per la sola squadra avversaria: le sette di base. La tua squadra nasce con setSquad.
func init_avversari() -> void:
	MatchSim.scollega_giocatori(t[1])
	t[1].clear()
	for i in ROSTER_BASE_AVV.size():
		t[1].append(mk_p(1, i, ROSTER_BASE_AVV[i]))


## PWA: initTeams() + resetStats(): lo stato della PWA appena caricata (rose di base, formazione dei primi 7, statistiche azzerate). Lo usa la suite di prova.
func init_teams() -> void:
	init_avversari()
	MatchSim.scollega_giocatori(s.sq)
	s.sq.clear()
	for i in ROSTER_BASE_TUA.size():
		s.sq.append(mk_p(0, i, ROSTER_BASE_TUA[i]))
	s.rose.set_lineup([0, 1, 2, 3, 4, 5, 6])
	reset_stats()


## PWA: resetStats(). Azzera le statistiche della partita.
func reset_stats() -> void:
	var st: Dictionary = {}
	for k in ["clr", "thr", "cmp", "blk", "dive", "jump", "to", "hb", "sp", "sh", "drop", "lane", "pair", "gg", "iso", "ez", "dm"]:
		st[k] = [0, 0]
	g.st = st
	g.ai_rec = {}
	g.pt_log = []
	g.sch_r = {}
	g.def_r = {}


## PWA: shortSur(sur).
static func short_sur(sur: String) -> String:
	if sur == "" or sur.length() <= 13:
		return sur
	var w: PackedStringArray = sur.split(" ")
	return w[0] if (w.size() > 1 and w[0].length() >= 4) else sur


## PWA: applySurnames(list). Il cognome corto, con l'iniziale del nome se due giocatori hanno lo stesso cognome.
func apply_surnames(lista: Array) -> void:
	var cnt: Dictionary = {}
	for p in lista:
		if p.sur != null and p.sur != "":
			var ss: String = short_sur(p.sur)
			cnt[ss] = (cnt[ss] if cnt.has(ss) else 0) + 1
	for p in lista:
		if p.nick != null and p.nick != "":
			p.name = p.nick   # il soprannome scelto da te vale al posto del cognome
			continue
		if p.sur == null or p.sur == "":
			continue
		var lb: String = p.label if p.label != null else ""
		var fn: String = (lb.substr(0, lb.length() - p.sur.length()) if lb.ends_with(p.sur) else lb).strip_edges().split(" ")[0]
		var ss2: String = short_sur(p.sur)
		p.name = (ss2 + " " + fn[0] + ".") if (cnt[ss2] > 1 and fn != "") else ss2


## PWA: setSquad(list). La tua squadra: 7 in campo scelti tra i migliori, gli altri in panchina. list: voci di rosa (n, r, tl, tf, tv, age, s...).
func set_squad(lista: Array) -> void:
	MatchSim.scollega_giocatori(s.sq)
	s.sq.clear()
	for i in lista.size():
		var o: Dictionary = lista[i]
		var d: Dictionary = {"name": o["n"], "label": o.get("label"), "full": o.get("full"), "gen": o.get("gen"), "f": o.get("f"), "role": o["r"], "tl": o["tl"], "tf": o["tf"], "tv": o["tv"],
			"age": o["age"], "s": o["s"].duplicate(), "dev": o.get("dev"), "cond": o.get("cond"), "sk": o.get("sk"), "car": o.get("car"), "pos": o.get("pos")}
		if o.has("trait"):
			d["trait"] = o["trait"]
		var p: GiocatoreSim = new_player(0, i, d)
		p.cap_sviluppo = o.get("cap_sviluppo")
		p.sur = o.get("sur")
		p.inj = float(int(o.get("inj", 0)))
		p.abs = float(int(o.get("abs", 0)))
		p.hang = float(o.get("hang", 0.0))
		p.raise = float(o.get("raise", 0.0))
		p.tr = _t(o.get("tr"))
		if Js.vero(o.get("star")):
			p.star = true
			p.nat = o.get("nat")
		if Js.vero(o.get("ae")):
			p.ae = 1.0
		p.aw = o["aw"] if o.get("aw") != null else []
		p.ra = o.get("ra")
		p.ret = float(int(o.get("ret", 0)))
		p.ret_hold = float(int(o.get("retHold", 0)))
		p.inj_c = float(int(o.get("injC", 0)))
		p.inj_big = float(int(o.get("injBig", 0)))
		p.idle = float(int(o.get("idle", 0)))
		p.mood = float(int(o.get("mood", 0)))
		p.prom = float(int(o.get("prom", 0)))
		p.rw = float(int(o.get("rw", 0)))
		if o.get("spec") != null:
			p.spec = o["spec"]
		if o.get("goal") != null:
			p.goal = o["goal"]
		p.sad = float(int(o.get("sad", 0)))
		p.ext = float(int(o.get("ex", 0)))
		p.nick = o["nk"] if o.get("nk") != null else ""
		p.lm = o.get("lm")
		p.ti = float(int(o.get("ti", 0)))
		p.tk = float(o.get("tk", 0))
		p.pri = 1.0 if Js.vero(o.get("pri")) else 0.0
		p.hist = o["hi"] if o.get("hi") is Array else []
		s.sq.append(p)
	apply_surnames(s.sq)
	var tutti: Array = Potenza.pick_seven(s.sq.map(func(p: GiocatoreSim) -> Dictionary: return {"o": p, "r": p.role, "s": p.s}), func(x: Dictionary) -> String: return x["r"], func(x: Dictionary) -> float: return Overall.ovr_x({"s": x["s"], "role": x["r"]}))
	var ids: Array = []
	for x in tutti:
		ids.append(x["o"].id)
	s.rose.set_lineup(ids)


## PWA: oppBoost(plus). Avversari piu' forti per livello (DIFF_PLUS): si somma alle statistiche dei 7 che entrano in campo.
func opp_boost(plus: float) -> void:
	g.opp_plus = plus
	if plus != 0.0:
		for q in t[1]:
			for k in Campo.KEYS:
				q.s[k] = minf(99.0, q.s[k] + plus)


## PWA: applyRoster(list). La rosa avversaria: i 7 migliori in campo, gli altri in panchina, ognuno con la propria energia.
func apply_roster(lista: Array) -> void:
	s.opp = {"list": lista, "ln": null}
	for o in lista:
		o["st"] = 100.0   # le due linee (OPP.ln) le mette solo la partita di carriera
	var b7: Array = Potenza.best_seven(lista)
	for i in b7.size():
		s.rose.load_opp(t[1][i], b7[i], false)


## PWA: formDev(t). La forma del giorno: da -3 a +3, piu' spesso positiva con talento alto.
func form_dev(tal: float) -> float:
	var b: float = clampf((tal - 85.0) / 14.0, -1.0, 1.0)
	return clampf(Js.arrotonda(s.rng.intervallo(-3.0, 3.0) + b * 1.5), -3.0, 3.0)


static func _tal_of(p: GiocatoreSim, k: String) -> float:
	return p.tl if (k == "lan" or k == "buc" or k == "spa") else (p.tv if k == "vis" else p.tf)


## PWA: applyForm(dbl). A ogni partita ogni statistica devia da -3 a +3 (forma del giorno); l'originale resta in p.b.
func apply_form(dbl: Variant = null) -> void:
	for p in s.sq + t[1]:
		p.b = p.s.duplicate()
		# affiatamento e morale (solo carriera, g.form_b da -1,5 a +1,5) spostano di poco la forma del giorno della tua squadra
		var fb: float = 0.0
		if p.t == 0:
			fb = g.form_b - RoseSim.COND_PEN * (100.0 - p.cond) - (RoseSim.DBL_PEN if (dbl != null and dbl.has(p.id)) else 0.0) - (g.litigio_pena if g.litigio.has(p.full) else 0.0)
		var hk: float = 1.0 - _n(p.hang) if (p.t == 0 and _n(p.hang) != 0.0) else 1.0   # serata storta (carriera): statistiche ridotte in questa partita
		for k in Campo.KEYS:
			var extra: float = 0.0
			var dv: float = form_dev(_tal_of(p, k))
			if fb != 0.0:
				extra = float(int(fb)) + (signf(fb) if s.rng.prossimo() < absf(fmod(fb, 1.0)) else 0.0)
			var cap: float = Progressione.cap_val(p.full if p.full != "" else p.name, k, _tal_of(p, k))
			var v: float = clampf(p.b[k] + dv + extra, 1.0, maxf(p.b[k], minf(99.0, cap)))
			p.s[k] = maxf(1.0, Js.arrotonda(Pavimento.flow_floor(k, v) * hk)) if hk < 1.0 else Pavimento.flow_floor(k, v)   # il calo si toglie dopo il pavimento


static func _n(v: Variant) -> float:
	return 0.0 if v == null else float(v)


## PWA: restoreForm(). A fine partita le statistiche tornano quelle di prima della forma del giorno.
func restore_form() -> void:
	s.poser.poser_reset()
	s.eroi.hero_reset()
	for p in s.sq + t[1]:
		if p.b != null:
			p.s = p.b
			p.b = null


## PWA: newGame(). Azzera lo stato di una partita nuova (punteggio, statistiche, vento, superpoteri spenti).
func new_game() -> void:
	s.ganci.emetti("new_match")
	g.finish = null
	g.lvl_dyn = -1.0   # la Dinamica la rimette la partita di carriera, dopo (Difficolta.applica)
	g.ai_dyn = {}
	s.poser.poser_reset()
	s.eroi.hero_reset()
	g.draft_eroi.clear()
	g.hero_on = false
	g.hz = null
	g.dec = null
	g.hk = null
	g.cb = null
	g.cmb = null
	g.tm_k = 1.0
	g.injured = []
	g.vn = null   # campo e pubblico della partita: si ricalcola per ogni partita
	for p in s.sq + t[1]:
		p.st = Js.arrotonda(62.0 + 0.38 * p.cond) if p.t == 0 else 100.0   # chi arriva stanco dalla settimana parte con meno energia
		p.spr = false
		p.run = 0.0
		p.miss = 0.0
		p.hot = false
		p.cold = false
		p.m = new_counters()
	g.mixed = false   # solo app: lo riaccende chi avvia una partita Mixed
	g.score = [0, 0]
	g.ath = [{}, {}]
	g.mom_pt = 0.0
	g.primi = null
	g.stall_k = 1.0
	g.point_no = 1.0
	g.next_rec = 1.0
	g.start_rec = 1.0
	g.half_done = false
	g.dir = [1.0, -1.0]
	g.seen = {"att": {}, "def": {}}
	g.rep = [{"k": "", "n": 0}, {"k": "", "n": 0}]
	g.adw = {"k": "", "n": 0}
	g.obs = {"u": 0, "d": 0, "n": 0}
	g.reset_h = null
	g.duo = {}
	g.forfeit = false
	g.target = float(Campo.MATCH_TARGET)
	g.tmo = [0, 0]
	g.wx = 0.0
	s.vento.set_wind(0.0, 0.0)
	reset_stats()


## PWA: startQuick() (30-carriera/10-partita-avvio.js), la parte che cambia lo stato di gioco: due rose, difficolta' d (0 Facile ... 3 Estrema), durata in mete e chi inizia in attacco
## (0 la tua squadra, 1 l'avversaria). Le rose le prepara chi chiama (qRoster); il nome della squadra di casa (la tua) decide lo stadio.
func avvia_veloce(nome_a: String, nome_b: String, rosa_a: Array, rosa_b: Array, d: int, lunghezza: int, inizia: int, mixed: bool = false) -> void:
	var dd: int = clampi(d, 0, 3)
	init_avversari()
	set_squad(rosa_a)
	apply_roster(rosa_b)
	opp_boost(float(Punto.DIFF_PLUS[dd]))
	for p in s.sq:
		p.inj_new = false
		p.inj = 0.0
		p.cond = 100.0
	g.form_b = 0.0
	g.lines = null
	g.inj_k = 1.0
	apply_form()
	g.opp_name = nome_b
	g.my_name = nome_a
	new_game()
	g.mixed = mixed   # solo app: la regola 4-3 delle partite Mixed
	g.target = float(Durata.len_salvata(lunghezza))
	s.vento.roll_wind()
	g.lvl = [0.0, float(dd)]
	g.opp_plus = float(Punto.DIFF_PLUS[dd])
	g.idn = [null, Punto.team_identity(nome_b, t[1])]
	g.xtr = dd == 3
	g.hint = dd == 0
	g.routes = dd <= 1
	g.in_match = true
	g.recorded = false
	g.next_rec = 0.0 if inizia == 0 else 1.0
	g.start_rec = g.next_rec
	s.schier.start_point(int(g.start_rec))


## PWA: startUT() (40-modalita/01-ultimate-team-simulazioni.js), la parte che cambia lo stato di gioco: la tua squadra (le carte, con l'equipaggiamento gia' applicato) con i titolari scelti, l'avversaria del turno
## con la difficolta' d (0 Facile ... 3 Estrema). L'equipaggiamento vale solo in partita: le carte restano com'erano. Il pavimento del gioco di squadra (flowAll) sostituisce la forma del giorno.
## `nome_mio`: il nome della tua squadra (Real player: il nome scelto; il torneo contro il computer: «Ultimate Team»). `eroi` (solo Superpoteri): {hc: livelli delle tue carte eroe, hk: eroe dato a ogni carta
## (per posizione nella rosa)}; i tuoi eroi sono le carte assegnate ai titolari, quelli avversari arrivano con la squadra scaricata (`hero`, `hlv`).
func avvia_ut(rosa_mia: Array, titolari: Array, rosa_opp: Array, nome_opp: String, etichetta: String, d: int, nome_mio: String = "Ultimate Team", eroi: Variant = null, difesa: Array = []) -> void:
	if not RegolePwa.solo_pwa:
		g.opt["ultimate_team"] = true
		g.opt["def"] = 1
	var dd: int = clampi(d, 0, 3)
	init_avversari()
	set_squad(rosa_mia)
	s.rose.set_lineup(titolari.duplicate())
	apply_roster(rosa_opp)
	opp_boost(float(Punto.DIFF_PLUS[dd]))
	for p in s.sq:
		p.inj_new = false
		p.inj = 0.0
		p.cond = 100.0
	g.form_b = 0.0
	g.lines = null
	g.inj_k = 1.0
	g.opp_name = nome_opp
	g.my_name = nome_mio
	g.match_label = etichetta
	new_game()
	s.vento.roll_wind()
	g.lvl = [0.0, float(dd)]
	g.opp_plus = float(Punto.DIFF_PLUS[dd])
	g.idn = [null, Punto.team_identity(nome_opp, t[1])]
	g.xtr = dd == 3
	g.hint = dd == 0
	g.routes = dd <= 1
	g.in_match = true
	g.recorded = false
	if eroi != null:
		_eroi_ut(rosa_opp, eroi)
	if difesa.size() == 7:
		g.lines = {"o": titolari.duplicate(), "d": difesa.duplicate(), "auto": false}
		var seconda := rosa_opp.filter(func(p: Dictionary) -> bool: return p.get("ut_dif", false))
		if seconda.size() == 7:
			s.opp["ln"] = {"lo": rosa_opp.slice(0, 7), "ld": seconda, "dbl": []}
		else:
			s.rose.opp_lines_set()
	s.pavimento.flow_all()
	s.schier.start_point(int(g.next_rec))


## PWA: utHeroMatch(ros). Superpoteri: i tuoi eroi sono le carte assegnate ai titolari (con il loro livello), al massimo HERO_N; quelli avversari arrivano con la squadra scaricata, ognuno al giocatore in campo
## che era la sua carta o, se non e' tra i 7, al piu' debole senza eroe.
func _eroi_ut(rosa_opp: Array, eroi: Dictionary) -> void:
	g.hero_on = true
	if not RegolePwa.solo_pwa:
		DraftEroi.inizializza(g)
		s.eroi.hero_init([], [])
		return
	var mine: Array = []
	var oppk: Array = []
	var hc: Dictionary = eroi["hc"]
	var hk: Array = eroi["hk"]
	var titolari: Array = eroi["titolari"]
	for i in s.sq.size():
		var p: GiocatoreSim = s.sq[i]
		p.hero = null
		p.hlv = 0
		var k: Variant = hk[i] if i < hk.size() else null
		if k != null and hc.has(k) and int(hc[k]) > 0 and titolari.has(i) and mine.size() < Superpoteri.HERO_N and not mine.has(k):
			p.hero = k
			p.hlv = int(hc[k])
			mine.append(k)
	for p in t[1]:
		p.hero = null
		p.hlv = 0
	var somma: Callable = func(p: GiocatoreSim) -> float:
		var tot: float = 0.0
		for k in Campo.KEYS:
			tot += float(p.s[k])
		return tot
	for o in rosa_opp:
		if not Js.vero(o.get("hero")):
			continue
		if oppk.size() >= Superpoteri.HERO_N or oppk.has(o["hero"]):
			continue
		var dest: Variant = null
		for q in t[1]:
			if is_same(q.ro, o) and q.hero == null:
				dest = q
				break
		if dest == null:
			var liberi: Array = t[1].filter(func(q: GiocatoreSim) -> bool: return q.hero == null)
			liberi = Js.ordina_stabile(liberi, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return somma.call(a) - somma.call(b))
			dest = liberi[0] if not liberi.is_empty() else null
		if dest != null:
			dest.hero = o["hero"]
			dest.hlv = int(o.get("hlv", 1)) if Js.vero(o.get("hlv")) else 1
			oppk.append(o["hero"])
	s.eroi.hero_init(mine, oppk)


## Prepara una partita IA contro IA come fa testMatch (14-test.js) e mette la palla in gioco. ra, rb: rose (liste di voci); o: {rec, lvl, wind, hero, len, fix}.
func prepara_test(ra: Array, rb: Array, o: Dictionary) -> void:
	if o.has("cond"):
		for x in ra:
			x["cond"] = float(o["cond"])   # rosa che arriva stanca dalla settimana (carriera)
	if o.has("corta"):
		rb = rb.slice(0, int(o["corta"]))   # rosa avversaria corta: qualcuno gioca in entrambe le linee
	init_avversari()
	set_squad(ra)
	apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = o.get("fix")
	new_game()
	if o.has("len"):
		g.target = float(o["len"])
	if o.has("wind"):
		s.vento.set_wind(o["wind"][0], o["wind"][1])
	if o.get("inj"):
		g.inj_k = float(o["inj"])   # infortuni come in carriera (testMatch li spegne)
	if o.get("lines"):
		g.lines = {"o": [0, 1, 2, 3, 4, 5, 6], "d": [7, 8, 9, 10, 11, 12, 13], "auto": true}   # due linee con i cambi intelligenti, anche per l'avversario
		s.rose.opp_lines_set()
	g.auto = true
	var lv: float = float(int(o.get("lvl", 0)))
	g.lvl = [lv, lv]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false
	apply_form()
	if o.has("hero"):
		g.hero_on = true
		s.eroi.hero_init(s.eroi.hero_rand(), s.eroi.hero_rand())
		if o["hero"] != 1:
			s.eroi.hero_assign(t[0], g.hk[0])
		if o["hero"] != 0:
			s.eroi.hero_assign(t[1], g.hk[1])   # superpoteri: 'both', 0 o 1 (chi ha gli eroi)
	g.start_rec = float(int(o.get("rec", 0)))
	g.next_rec = g.start_rec
	s.schier.start_point(int(g.start_rec))
