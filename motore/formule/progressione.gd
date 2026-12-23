class_name Progressione
extends RefCounted
## Crescita, talento e limiti delle statistiche. PWA: 10-sim/11-progressione.js (si completa con la tappa M4).


## PWA: capVal(name, k, t). Massimo di una statistica = talento del gruppo +-3 (fisso per giocatore e statistica), tra 50 e 99.
static func cap_val(nome: String, k: String, t: float) -> float:
	return clampf(t + ((Js.hash_str(Identita.seme(nome) + "|" + k) % 7) - 3), 50, 99)


# ---------------------------------------------------------------- talento, potenziale, esperienza e crescita (11-progressione.js, 20-sorprese-crescita.js, 11b-specializzazioni.js)
# Le funzioni valgono per un giocatore in campo (GiocatoreSim) e per la scheda di una rosa (Dictionary): si leggono i campi con get().

const POT_W: Array = [9, 5, 3, 0]
## Solo app (revisione di dicembre 2026, docs/DIFFERENZE-NOTE.md): `pot_x` e' l'Overall con TUTTE le statistiche al massimo, ma la crescita rallenta salendo di livello (lvl_f) e finisce verso i 28-30 anni:
## in 7 stagioni, simulando 600 giovani, chi gioca sempre realizza in mediana il 42% del margine e gli altri club il 33%. La forbice mostrata parte quindi da una quota del margine
## (secondo l'eta': ai piu' giovani resta piu' tempo) e non da tutto: cosi' contiene circa due casi su tre e i talenti tardivi la superano.
const POT_FRENATA: Array = [[20, 0.5], [23, 0.4], [99, 0.35]]   # [eta' massima, quota del margine che si mostra]
const XP_STAT: Dictionary = {"lan": ["lan"], "spa": ["spa"], "buc": ["buc"], "dif": ["dif"], "sal": ["sal"], "tuf": ["tuf"], "sca": ["sca", "agi"], "vel": ["vel"], "vis": ["vis"], "pre": ["pre"],
	"mk": ["dif", "agi"], "cut": ["sca", "vel", "agi"], "rst": ["vis", "lan"], "res": ["res"]}
const XP_RATE: float = 0.0228   # punti statistica per punto esperienza (a 24-27 anni, crescita normale): circa 0,65 punti a partita
const XP_ROLE: Dictionary = {"H": 1.3, "C": 0.95, "D": 0.82}   # in campo gli handler raccolgono meno esperienza di cutter e difensori
## Esperienza media di una partita per ruolo (misurata in simulazione): serve alle partite simulate e alla crescita delle altre squadre.
const XP_SIM: Dictionary = {"H": {"lan": 7.5, "buc": 1.2, "spa": 1.5, "vis": 1.6, "rst": 1.2, "sca": 1.2, "mk": 1, "cut": 1, "res": 2},
	"C": {"sca": 3.2, "cut": 3, "vel": 1.4, "pre": 1.6, "sal": 1.6, "vis": 2, "lan": 2.2, "mk": 1.2, "dif": 1, "res": 2.4},
	"D": {"dif": 3.4, "mk": 3.6, "tuf": 1.4, "sal": 1.4, "sca": 2, "cut": 1.6, "lan": 1.6, "res": 2.4}}
const SPECS: Dictionary = {
	"reg": {"n": "Regista", "keys": ["lan", "buc"], "d": "Lancio e Buco: il playmaker che si libera dal marcatore"},
	"huck": {"n": "Lanciatore lungo", "keys": ["spa", "lan"], "d": "Sparo e Lancio: per gli huck che arrivano in meta"},
	"sal": {"n": "Saltatore", "keys": ["sal", "pre", "tuf"], "d": "Salto, Presa e Tuffo: le prese contese e i tuffi"},
	"vel": {"n": "Scattista", "keys": ["vel", "sca", "agi"], "d": "Velocità, Scatto e Agilità: il cutter che brucia il marcatore"},
	"gua": {"n": "Guardiano", "keys": ["dif", "tuf", "res"], "d": "Difesa, Tuffo e Resistenza: il difensore che non molla mai"},
	"let": {"n": "Lettore di gioco", "keys": ["vis", "pre"], "d": "Visione e Presa: la scelta giusta, le mani sicure"}}
const SPEC_B: float = 0.3   # bonus massimo ai punti di una seduta che tocca l'indirizzo (giovane, tanto margine)


## Una scheda {s, role} per le formule di Overall, da un giocatore in campo o da una voce di rosa.
static func _vista(x: Variant) -> Dictionary:
	if x is Dictionary:
		return x
	return {"s": x.s, "role": x.role}


static func _nome(x: Variant) -> String:
	var f: Variant = x.get("full")
	if f != null and f != "":
		return f
	var n: Variant = x.get("name")
	if n != null and n != "":
		return n
	var m: Variant = x.get("n")
	return m if m != null else ""


## PWA: talOf(p,k) / talX(x,k). Il talento del gruppo della statistica: lanci (Lan, Buc, Spa), fisico, visione.
static func tal_of(x: Variant, k: String) -> float:
	return x.get("tl") if (k == "lan" or k == "buc" or k == "spa") else (x.get("tv") if k == "vis" else x.get("tf"))


## PWA: capOf(p,k) / capX(x,k). Il massimo di una statistica per un giocatore.
static func cap_x(x: Variant, k: String) -> float:
	var limiti: Variant = x.get("cap_sviluppo")
	if not RegolePwa.solo_pwa and limiti is Dictionary and limiti.has(k):
		return float(limiti[k])
	return cap_val(_nome(x), k, tal_of(x, k))


## PWA: growLeft(a). Margine di crescita per eta': a 20 anni si puo' arrivare fino al proprio massimo, a 30 resta poco, a 35 quasi nulla.
static func grow_left(a: float) -> float:
	return 1.0 if a <= 20.0 else (0.85 if a <= 23.0 else (0.65 if a <= 26.0 else (0.4 if a <= 29.0 else (0.2 if a <= 32.0 else 0.07))))


## PWA: potX(x). L'Overall che avrebbe con tutte le statistiche al massimo, pesato sul margine dell'eta'.
static func pot_x(x: Variant) -> float:
	var c: Dictionary = {}
	for k in Campo.KEYS:
		c[k] = maxf(x.get("s")[k], cap_x(x, k))
	var v: Dictionary = _vista(x)
	var top: float = maxf(Overall.rate(c, Overall.role_r(v)), Overall.rate(c, "D"))
	var now: float = Overall.ovr_x(v)
	return now + (top - now) * grow_left(x.get("age"))


## Solo app: la quota del margine di crescita che si mostra nella forbice (POT_FRENATA).
static func _frenata(eta: float) -> float:
	for f: Array in POT_FRENATA:
		if eta <= float(f[0]):
			return float(f[1])
	return float(POT_FRENATA[POT_FRENATA.size() - 1][1])


## PWA: potRange(x). L'intervallo del potenziale che si conosce (si stringe con l'osservazione: sk).
## `frenata` (solo app): la forbice mostrata parte dalla quota del margine che di solito si realizza; il prezzo (Economia.price_of) la chiede senza, cosi' i valori di mercato non cambiano.
static func pot_range(x: Variant, frenata: bool = true) -> Array:
	var sk: Variant = x.get("sk")
	var w: float = Js.arrotonda(POT_W[int(clampf(1.0 if sk == null else float(sk), 0.0, 3.0))] * clampf(grow_left(x.get("age")) * 1.4, 0.25, 1.0))
	var v: float = pot_x(x)
	if not RegolePwa.solo_pwa:
		var ora: float = Overall.ovr_x(_vista(x))
		if x.get("cap_sviluppo") is Dictionary and v > ora + 1.0:
			w = maxf(3.0, w)
		if frenata:
			v = ora + (v - ora) * _frenata(float(x.get("age", 25)))
	var h: int = Js.hash_str("pot|" + Identita.seme(_nome(x)))
	if w == 0.0:
		return [Js.arrotonda(v), Js.arrotonda(v)]
	var off: float = (float(h % 1000) / 1000.0 * 2.0 - 1.0) * (w - 1.5)
	return [maxf(Js.arrotonda(Overall.ovr_x(_vista(x))), Js.arrotonda(v + off - w)), minf(99.0, Js.arrotonda(v + off + w))]


## PWA: devLabel(d).
static func dev_label(d: float) -> String:
	return "rapida" if d >= 1.2 else ("normale" if d >= 0.95 else "lenta")


## PWA: lvlF(v). Oltre 70 ogni punto costa di piu': arrivare a 95 richiede anni, non mesi.
static func lvl_f(v: float) -> float:
	return 1.0 if v < 70.0 else (0.72 if v < 80.0 else (0.5 if v < 88.0 else (0.3 if v < 94.0 else 0.2)))


## PWA: ageMul(a). I giovani crescono in fretta, gli adulti si stabilizzano, i veterani quasi non crescono piu'.
static func age_mul(a: float) -> float:
	return 1.5 if a <= 19.0 else (1.25 if a <= 23.0 else (1.0 if a <= 27.0 else (0.65 if a <= 30.0 else (0.4 if a <= 33.0 else 0.22))))


## PWA: xpParts(m). Punti esperienza per tipo di azione (m: i contatori della partita di un giocatore).
static func xp_parts(m: Dictionary) -> Dictionary:
	var lan: Array = m["lan"]
	var spa: Array = m["spa"]
	var buc: Array = m["buc"]
	return {"lan": maxf(0.0, lan[0] * 1.0 - lan[1] * 0.4 + (m["dec"] if m.get("dec") != null else 0) * 0.5), "spa": maxf(0.0, spa[0] * 2.6 - spa[1] * 0.5), "buc": maxf(0.0, buc[0] * 1.8 - buc[1] * 0.5),
		"dif": m["dif"] * 2.6, "sal": m["sal"] * 0.9, "tuf": m["tuf"] * 2.2, "sca": m["sca"] * 0.45, "vel": m["vel"] * 0.9, "vis": m["vis"] * 1.3, "pre": m["pre"] * 1.2,
		"mk": (m["mk"] if m.get("mk") != null else 0) * 1.4, "cut": (m["cut"] if m.get("cut") != null else 0) * 0.8, "rst": (m["rst"] if m.get("rst") != null else 0) * 1.6, "res": minf(4.0, m["res"] * 0.05)}


## PWA: xpTotal(m).
static func xp_total(m: Dictionary) -> float:
	var q: Dictionary = xp_parts(m)
	var t: float = 0.0
	for k in q:
		t += q[k]
	return t


## PWA: growBy(x,parts,mult). Applica la crescita a un giocatore (in campo o in scheda): ritorna i cambi [{k, from, to}].
static func grow_by(rng: Rng, x: Variant, parts: Dictionary, mult: float = 1.0) -> Array:
	var tot: float = 0.0
	var w: Dictionary = {}
	var st: Dictionary = x.get("s")
	for e in parts:
		var v: float = parts[e]
		if v <= 0.0:
			continue
		tot += v
		for k in XP_STAT[e]:
			var room: float = clampf((cap_x(x, k) - st[k]) / 10.0, 0.0, 1.0)   # rendimenti decrescenti vicino al potenziale
			w[k] = (w[k] if w.has(k) else 0.0) + v / XP_STAT[e].size() * room
	var dev: Variant = x.get("dev")
	var pts: float = tot * XP_RATE * (dev if (dev != null and dev != 0.0) else 1.0) * age_mul(x.get("age")) * (mult if mult != 0.0 else 1.0)
	var n: int = int(floorf(pts))
	if rng.prossimo() < pts - n:
		n += 1
	var ks: Array = []
	for k in w:
		if w[k] > 0.0:
			ks.append(k)
	var out: Dictionary = {}
	var i: int = 0
	while i < n and not ks.is_empty():
		i += 1
		var t: float = 0.0
		for k in ks:
			t += w[k]
		if t <= 0.0:
			break
		var r: float = rng.prossimo() * t
		var pk: String = ks[0]
		for k in ks:
			r -= w[k]
			if r <= 0.0:
				pk = k
				break
		if st[pk] < cap_x(x, pk):
			if rng.prossimo() > lvl_f(st[pk]):
				continue
			if not out.has(pk):
				out[pk] = {"k": pk, "from": st[pk]}
			st[pk] += 1
			out[pk]["to"] = st[pk]
			w[pk] *= 0.6
		else:
			w[pk] = 0.0
	return out.values()


## PWA: simParts(x,share). L'esperienza di una partita simulata: 30 punti a partita, come la media delle partite giocate.
static func sim_parts(rng: Rng, x: Variant, share: Variant = null) -> Dictionary:
	var b: Dictionary = XP_SIM[Overall.pos_of(_vista(x))]
	var o: Dictionary = {}
	var t: float = 0.0
	for k in b:
		t += b[k]
	var f: float = 30.0 / t * (1.0 if share == null else float(share)) * (0.6 + 0.8 * rng.prossimo())
	for k in b:
		o[k] = b[k] * f
	return o


## PWA: matchGrowth(team,mult). Dopo una partita giocata: crescita a XP di chi e' sceso in campo (mult: moltiplicatore della carriera, carGrowK).
static func match_growth(sim: MatchSim, team: int, mult: float = 1.0, sfida: Callable = Callable()) -> Array:
	var out: Array = []
	for p in (sim.sq if team == 0 else sim.t[team]):
		var parts: Dictionary = xp_parts(p.m)
		var lk: float = sim.durata.len_k()
		if lk < 1.0:
			for k in parts:
				parts[k] *= lk   # partita lunga: stessa esperienza di una partita ai 7
		p.xp_last = Js.arrotonda(xp_total(p.m) * lk * 10.0) / 10.0
		var fattore: float = float(sfida.call(Overall.rate(p.s, Overall.pos_of(_vista(p))))) if sfida.is_valid() else 1.0
		for c in grow_by(sim.rng, p, parts, fattore * XP_ROLE[Overall.pos_of(_vista(p))] * (mult if mult != 0.0 else 1.0)):
			out.append({"p": p, "k": c["k"], "from": c["from"], "to": c["to"], "gain": c["to"] - c["from"]})
	return out


## PWA: potSurprise(o). Tra i 18 e i 22 anni, in una sola estate fissata per ogni giocatore, il suo limite puo' cambiare: il 12% dei giovani generati si ferma, il 6% scopre di avere piu' margine.
static func pot_surprise(o: Variant) -> void:
	var gen: Variant = o.get("gen")
	var age: float = o.get("age")
	if not (gen == true) or age < 18.0 or age > 22.0:
		return
	var h: int = Js.hash_str("pv|" + Identita.seme(_nome(o)))
	if age != 18.0 + h % 5:
		return
	var r: int = (h / 7) % 100
	var d: float = 0.0
	if r < 12:
		d = -(3.0 + (h / 701) % 5)
	elif r >= 94:
		d = 3.0 + (h / 1301) % 4
	if d == 0.0:
		return
	var grp: Array = [["tl", ["lan", "buc", "spa"]], ["tv", ["vis"]], ["tf", ["dif", "sal", "sca", "agi", "tuf", "vel", "res", "pre"]]]
	var st: Dictionary = o.get("s")
	for e in grp:
		var low: float = -INF
		for k in e[1]:
			low = maxf(low, st[k])
		low += 3.0
		var cur: float = o.get(e[0])
		var nuovo: float = clampf(maxf(cur + d, minf(cur, low)) if d < 0.0 else cur + d, 50.0, 99.0)
		_scrivi(o, e[0], nuovo)
	if o is Dictionary:
		if o.has("tal"):
			o["tal"] = Js.arrotonda((o["tl"] + o["tf"] + o["tv"]) / 3.0)
	else:
		o.tal = Js.arrotonda((o.tl + o.tf + o.tv) / 3.0)
	_scrivi(o, "pvx", d)


static func _scrivi(o: Variant, k: String, v: Variant) -> void:
	if o is Dictionary:
		o[k] = v
	else:
		o.set(k, v)


## PWA: specRoom(p). Margine residuo dell'indirizzo di sviluppo (0..1), per la fascia d'eta'.
static func spec_room(p: Variant) -> float:
	var sp: Variant = p.get("spec")
	if sp == null or not SPECS.has(sp):
		return 0.0
	var keys: Array = SPECS[sp]["keys"]
	var tot: float = 0.0
	for k in keys:
		tot += clampf((cap_x(p, k) - p.get("s")[k]) / 12.0, 0.0, 1.0) * lvl_f(p.get("s")[k])
	return tot / keys.size() * grow_left(p.get("age"))


## PWA: specBonus(p,keys). Bonus ai punti di una seduta che tocca l'indirizzo del giocatore.
static func spec_bonus(p: Variant, keys: Array) -> float:
	var sp: Variant = p.get("spec")
	if sp == null or not SPECS.has(sp):
		return 0.0
	for k in keys:
		if (SPECS[sp]["keys"] as Array).has(k):
			return SPEC_B * spec_room(p)
	return 0.0


## PWA: agePlayer(o,R) (10-sim/12-allenamenti-rose.js). Un anno in piu': fino a 25 anni le statistiche crescono un po', da 26 a 29 restano uguali, da 30 in su calano (i lanci no). Mai oltre il talento.
## Il caso `R` si estrae in questo ordine: per ogni statistica prima il «rallentamento» (solo se ha il tratto Ironman o cresce in fretta), poi la variazione.
static func age_player(rng: Rng, o: Dictionary) -> void:
	var a: int = o["age"]
	for k in Overall.KEYS:
		var lan: bool = k == "lan" or k == "buc" or k == "spa"
		var tal: float = o["tl"] if lan else (o["tv"] if k == "vis" else o["tf"])
		var cap: float = cap_val(_nome(o), k, float(tal)) if RegolePwa.solo_pwa else maxf(float(o["s"][k]), cap_x(o, k))
		var d: int = 0
		var dev: float = float(o["dev"]) if o.get("dev") else 1.0
		var slow: bool = (o.get("trait") == "iron" or dev >= 1.25) and rng.prossimo() < 0.5
		if a < 20:
			d = int(floorf(rng.prossimo() * 2.0))
		elif a < 23:
			d = 1 if rng.prossimo() < 0.35 else 0
		elif a >= 30 and not lan and k != "vis" and k != "pre":
			d = 0 if slow else -(1 + int(floorf(rng.prossimo() * 2.0)))
		elif a >= 36 and rng.prossimo() < 0.3:
			d = -1
		o["s"][k] = int(clampf(float(o["s"][k] + d), 25.0, cap))
	o["age"] += 1
	if RegolePwa.solo_pwa:
		pot_surprise(o)
