class_name SuiteBase
extends RefCounted
## Base della suite di prova del motore (SuiteMotore): stato, aiuti di selfTestPlan e testMatch (14-test.js). La suite e' divisa in piu' file per
## restare leggibile: SuiteBase -> SuitePassiRegole -> SuitePassiCampo -> SuitePassiIa -> SuitePassiLunghi -> SuiteMotore (un passo e' un metodo _p_*).

const LANE_MAX: float = 0.14   # linee di passaggio verso chi taglia chiuse da un compagno che non taglia
const REV_MAX: float = 6.0     # ripensamenti al minuto

var n: int = 6
var seed: int = 2026
var base: Variant = null   # le partite del primo passo (S.base)
var ms: float = 0.0        # millisecondi per partita (S.ms)
var orologio: Callable = Callable()
var sim: MatchSim
var _hq: Dictionary = {}   # p._hq della PWA (solo per le prove): ultime velocita' di ogni attaccante
var _passi: Array = []


static func row(name: String, val: Variant, esito: bool, note: String = "") -> Dictionary:
	return {"name": name, "val": val, "ok": esito, "note": note}


static func pc(x: float) -> String:
	return Js.stringa(Js.arrotonda(x * 100.0)) + "%"


static func fx(x: float, d: int) -> String:
	return Js.to_fixed(x, d)


static func avg(a: Array) -> float:
	var t: float = 0.0
	for x in a:
		t += x
	return t / maxf(1.0, float(a.size()))


func ros(pw: float, tag: String) -> Array:
	return GenerazioneRose.make_roster(pw, "test|" + tag)


func run(ra: Array, rb: Array, k: int, o: Dictionary = {}) -> Array:
	var out: Array = []
	for i in k:
		var oo: Dictionary = o.duplicate()
		oo["rec"] = i % 2
		out.append(test_match(ra, rb, oo))
	return out


func sch_reset() -> void:
	sim.g.sch.merge({"att": "vert", "def": "man_out"}, true)
	sim.g.opp.merge({"att": "vert", "def": "man_out"}, true)


func margin(lista: Array) -> float:
	var a: Array = []
	for m in lista:
		a.append(m["score"][0] - m["score"][1])
	return avg(a)


## Preparazione comune di molti passi: le due rose, newGame e i parametri di una partita IA contro IA.
func prepara(ra: Array, rb: Array, auto: bool = true, lvl: Array = [0, 0]) -> void:
	var g: StatoPartita = sim.g
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = null
	sim.prep.new_game()
	g.auto = auto
	g.lvl = [float(lvl[0]), float(lvl[1])]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false


func update() -> void:
	sim.punto.update(1.0 / 60.0)


func dir_of(team: int) -> float:
	return sim.g.dir[team]


# ---------------------------------------------------------------- testMatch


## PWA: testMatch(ra,rb,o). Una partita IA contro IA: punteggio, statistiche e controlli (blocchi, numeri, ripensamenti, linee di passaggio chiuse).
func test_match(ra: Array, rb: Array, o: Dictionary = {}) -> Dictionary:
	var g: StatoPartita = sim.g
	var t: Array = sim.t
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = o.get("fix")
	sim.prep.new_game()
	if o.get("len"):
		g.target = float(o["len"])
	if o.get("wind"):
		sim.vento.set_wind(o["wind"][0], o["wind"][1])
	g.auto = true
	var lv: float = float(int(o.get("lvl", 0)))
	g.lvl = [lv, lv]
	if o.has("dyn"):
		Difficolta.applica(g, float(o["dyn"]))   # solo app: la difficolta' Dinamica della Carriera a un livello decimale
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false
	sim.prep.apply_form()
	if o.has("hero"):
		g.hero_on = true
		sim.eroi.hero_init(sim.eroi.hero_rand(), sim.eroi.hero_rand())
		if not (o["hero"] is int and o["hero"] == 1):
			sim.eroi.hero_assign(t[0], g.hk[0])
		if not (o["hero"] is int and o["hero"] == 0):
			sim.eroi.hero_assign(t[1], g.hk[1])
	g.start_rec = float(int(o.get("rec", 0)))
	g.next_rec = g.start_rec
	sim.schier.start_point(int(g.start_rec))
	var dt: float = 1.0 / 60.0
	var r: Dictionary = {"time": 0.0, "nan": 0, "stuck": false, "hold": 0, "pts": 0, "ptT": [], "rev": 0, "revT": 0.0, "halfAt": -1, "lane": 0, "laneT": 0}
	var stato: Dictionary = {"pt": 0.0, "last": 0, "rec": -1, "fr": 0}
	var step: Callable = func() -> void:
		sim.punto.update(dt)
		r["time"] += dt
		stato["pt"] += dt
		stato["fr"] += 1
		if g.mode == "half":
			r["halfAt"] = int(maxf(g.score[0], g.score[1]))
			sim.punto.start_second_half()
		if stato["rec"] < 0 and g.mode == "ready":
			stato["rec"] = g.poss
		var tot: int = int(g.score[0] + g.score[1])
		if tot != stato["last"]:
			var sc: int = int(g.banner["team"]) if g.banner != null else (0 if g.score[0] > g.score[1] else 1)
			if sc == stato["rec"]:
				r["hold"] += 1
			r["pts"] += 1
			r["ptT"].append(stato["pt"])
			stato["pt"] = 0.0
			stato["last"] = tot
			stato["rec"] = -1
		if stato["pt"] > 240.0:
			r["stuck"] = true
			return
		if stato["fr"] % 6 == 0:   # ripensamenti: chi non ha il disco, mentre il portatore aspetta, inverte la corsa
			if g.mode == "play" and g.holder != null and g.flight == null and g.pull == null and g.hold_t > 1.0:
				var hh: GiocatoreSim = g.holder   # linee di passaggio intasate: un compagno che non taglia sta a meno di 2 m dalla linea tra il portatore e chi taglia
				for c in t[g.poss]:
					if c == hh or not sim.ia_att.cutting(c):
						continue
					var vx: float = c.x - hh.x
					var vy: float = c.y - hh.y
					var l2: float = vx * vx + vy * vy
					if l2 < 25.0:
						continue
					r["laneT"] += 1
					for q in t[g.poss]:
						if q == hh or q == c or sim.ia_att.cutting(q):
							continue
						var u: float = ((q.x - hh.x) * vx + (q.y - hh.y) * vy) / l2
						if u < 0.15 or u > 0.9:
							continue
						if MathJs.hypot(hh.x + vx * u - q.x, hh.y + vy * u - q.y) < 2.0:
							r["lane"] += 1
							break
				for p in t[g.poss]:
					if p == g.holder:
						_hq[p] = null
						continue
					if _hq.get(p) == null:
						_hq[p] = []
					var qq: Array = _hq[p]
					var sp: float = MathJs.hypot(p.vx, p.vy)
					qq.append([p.vx, p.vy])
					if qq.size() > 4:
						qq.pop_front()
					r["revT"] += 0.1
					if qq.size() == 4 and sp > 2.5:
						var o0: Array = qq[0]
						var so: float = MathJs.hypot(o0[0], o0[1])
						if so > 2.5 and (o0[0] * p.vx + o0[1] * p.vy) / (so * sp) < -0.5:
							r["rev"] += 1
							qq.clear()
			else:
				for p in t[0] + t[1]:
					_hq[p] = null
		if stato["fr"] % 30 == 0:
			for p in t[0] + t[1]:
				if is_nan(p.x) or is_inf(p.x) or is_nan(p.y) or is_inf(p.y):
					r["nan"] += 1
					p.x = 50.0
					p.y = 18.0
	var fps: float = float(o.get("fps", 60))
	var remainder: float = 0.0
	var passo: Callable = func(_d: float) -> bool:
		step.call()
		return g.mode != "over" and not r["stuck"] and r["time"] < 3600.0
	while g.mode != "over" and not r["stuck"] and r["time"] < 3600.0:
		remainder = sim.punto.advance_simulation(remainder, 1.0 / fps, passo)
	r["score"] = g.score.duplicate()
	r["st"] = g.st.duplicate(true)
	var xp: float = 0.0
	for p in sim.sq:
		if p.m["pts"] > 0:
			xp += Progressione.xp_total(p.m) * Progressione.XP_ROLE[Overall.pos_of({"s": p.s, "role": p.role})]
	r["xp"] = xp / 7.0 * sim.durata.len_k()
	sim.prep.restore_form()
	return r


func _somma(lista: Array, f: Callable) -> float:
	var t: float = 0.0
	for m in lista:
		t += f.call(m)
	return t


func _media(lista: Array, f: Callable) -> float:
	var a: Array = []
	for m in lista:
		a.append(f.call(m))
	return avg(a)


func _ora() -> float:
	return float(orologio.call()) if orologio.is_valid() else 0.0


# ---------------------------------------------------------------- passi


## setSquad, applyRoster e newGame come all'inizio di molti passi (senza i parametri della partita IA contro IA).
func _base(ra: Array, rb: Array) -> void:
	var g: StatoPartita = sim.g
	sim.prep.set_squad(ra)
	sim.prep.apply_roster(rb)
	g.lines = null
	g.form_b = 0.0
	g.drill = null
	g.inj_k = 0.0
	g.fix = null
	sim.prep.new_game()


static func _insieme(ids: Array) -> String:
	var a: Array = Js.ordina_stabile(ids, func(x: Variant, y: Variant) -> float: return float(x) - float(y))   # come [...ids].sort((a,b)=>a-b)
	var t: PackedStringArray = PackedStringArray()
	for x in a:
		t.append(Js.stringa(x))
	return ",".join(t)


func _fresh() -> void:
	prepara_auto_form()


## newGame e parametri della partita IA contro IA, forma del giorno, calma (fresh() del passo «Disco fuori»).
func prepara_auto_form() -> void:
	var g: StatoPartita = sim.g
	sim.prep.new_game()
	g.auto = true
	g.lvl = [0.0, 0.0]
	g.opp_plus = 0.0
	g.idn = [null, null]
	g.xtr = false
	g.hint = false
	g.in_match = true
	g.scheme_open = false
	sim.prep.apply_form()
	sim.vento.set_wind(0.0, 0.0)


func _tick(massimo: int, stop: Callable) -> int:
	var c: int = 0
	while c < massimo and not stop.call():
		c += 1
		update()
	return c


## Gioca un possesso della squadra che riceve il pull finche' ha il disco (G.skip: la difesa automatica si risolve da sola). Ritorna i fotogrammi giocati.
func _possesso(team: int, ogni: Callable = Callable(), massimo: int = 14400) -> int:
	var g: StatoPartita = sim.g
	var c: int = 0
	while c < massimo and g.mode == "play" and g.poss == team:
		c += 1
		update()
		if ogni.is_valid() and ogni.call() == true:
			break
	return c


static func _sn(v: bool) -> String:
	return "sì" if v else "no"
