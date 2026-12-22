class_name EroiUt
extends RefCounted
## Ultimate Team · Superpoteri: gli eroi (la parte di calcolo). PWA: HERO_PK, HERO_START_PK, HERO_DUP, UT_HERO_MILE, utHeroMile, utHeroHc, utHeroPackName, utHeroPackTip, utHeroOpen, utHeroFix, utHeroAuto, utHeroSub,
## utHeroBot, utHeroBotRoster (40-modalita/08-ut-superpoteri.js); heroAssign, heroRand (10-sim/27-superpoteri.js: qui sulle carte, che sono dizionari).
## La modalita' gioca con la squadra di Real player (giocatori, titolari, equipaggiamento) e ci mette sopra gli eroi, con un portafoglio suo (gettoni, risultati, pacchetti eroi). Una carta eroe e' un potere:
## si da' a un titolare (`hk` sulla carta, solo in memoria: nel salvataggio di Real player non entra), al massimo HERO_N in campo. I doppioni fanno salire l'eroe di livello (`ut["hc"][eroe]` = copie trovate = livello,
## fino a HERO_LV_MAX); oltre il massimo diventano gettoni. Pacchetti eroi: ruolo HERO_PK (codice = qualita' + 10 x carte + 400).

const HERO_PK: int = 4
const HERO_START_PK: int = 430
const HERO_DUP: int = 40   # gettoni per un doppione di un eroe gia' al livello massimo
const UT_HERO_MILE: Array = [[2, 2], [3, 2], [4, 3], [5, 3], [6, 3]]   # traguardi di punti: [qualita', carte], sempre migliori


## PWA: utHeroMile(i). Il pacchetto eroi del traguardo di punti i (1-5).
static func ut_hero_mile(i: int) -> int:
	var m: Array = UT_HERO_MILE[clampi(i, 1, UT_HERO_MILE.size()) - 1]
	return int(m[0]) + int(m[1]) * 10 + HERO_PK * 100


## PWA: utHeroHc(o). Dal salvataggio: solo eroi veri e livelli validi.
static func ut_hero_hc(o: Variant) -> Dictionary:
	var h: Dictionary = {}
	if o is Dictionary:
		for k in Superpoteri.HERO_K:
			if o.get(k) != null and int(o[k]) > 0:
				h[k] = clampi(int(o[k]), 1, Superpoteri.HERO_LV_MAX)
	return h


## PWA: utHeroPackName(v).
static func ut_hero_pack_name(v: int) -> String:
	var q: int = CarteUt.ut_pk_q(v)
	if q == 0:
		return "Pacchetto eroi iniziale"
	if q >= 6:
		return "Super pacchetto eroi"
	if q >= 2:
		return "Pacchetto eroi " + str(PacchettiUt.UT_PQN[q]).split(" ")[1]
	return "Pacchetto eroi"


## PWA: utHeroPackTip(v).
static func ut_hero_pack_tip(v: int) -> String:
	var q: int = CarteUt.ut_pk_q(v)
	if q == 0:
		return "tre eroi diversi"
	return "almeno un eroe che non hai ancora" if q >= 4 else "eroi nuovi o livelli in più"


## PWA: heroRand(). Tre eroi a caso (V8: `sort(() => Math.random() - 0.5)`).
static func hero_rand(rng: Rng) -> Array:
	return Js.ordina_v8(Superpoteri.HERO_K.duplicate(), func(_a: String, _b: String) -> float: return rng.prossimo() - 0.5).slice(0, Superpoteri.HERO_N)


## PWA: heroAssign(list,keys) sulle carte. Sceglie gli eroi tra una lista di giocatori: il telecinetico a un handler, il lupo al piu' veloce, la giraffa a chi salta di piu'... Scrive `hero` su ogni carta.
## (Le carte hanno `r` e non `role`: il bonus «ruolo» della PWA non scatta, come li' quando si assegna sulle copie delle carte.)
static func hero_assign(lista: Array, keys: Variant = null) -> void:
	var ks: Array = keys if keys != null else Superpoteri.HERO_K
	var free: Array = []
	for p in lista:
		if p != null:
			free.append(p)
			p["hero"] = null
			p["hx"] = 0.0
	var pick: Callable = func(k: String, f: Callable) -> void:
		if free.is_empty() or not ks.has(k):
			return
		var ord: Array = Js.ordina_stabile(free, func(a: Dictionary, b: Dictionary) -> float: return f.call(b) - f.call(a))
		free.clear()
		free.append_array(ord)
		var p: Dictionary = free.pop_front()
		p["hero"] = k
		if p.get("trait") == "poser":
			p["trait"] = null
	var role: Callable = func(p: Dictionary) -> String: return str(p.get("role", ""))
	pick.call("tele", func(p: Dictionary) -> float: return float(p["s"]["lan"] + p["s"]["vis"]) + (20.0 if role.call(p) == "H" else 0.0))
	pick.call("lupo", func(p: Dictionary) -> float: return float(p["s"]["vel"] + p["s"]["sca"] + p["s"]["agi"]))
	pick.call("giraffa", func(p: Dictionary) -> float: return float(p["s"]["sal"] * 2 + p["s"]["pre"]))
	pick.call("polpo", func(p: Dictionary) -> float: return float(p["s"]["dif"] * 2 + p["s"]["agi"]))
	pick.call("clone", func(p: Dictionary) -> float: return float(p["s"]["vel"] + p["s"]["agi"]) + (20.0 if role.call(p) == "C" else 0.0))
	pick.call("ghiaccio", func(p: Dictionary) -> float: return float(p["s"]["vis"] + p["s"]["dif"]))
	pick.call("mietitore", func(p: Dictionary) -> float: return float(p["s"]["res"] * 2 + p["s"]["dif"]))
	pick.call("vento", func(p: Dictionary) -> float: return float(p["s"]["spa"] * 2 + p["s"]["lan"]))
	pick.call("tempo", func(p: Dictionary) -> float: return float(p["s"]["vis"] * 2 + p["s"]["lan"]))


## PWA: utHeroOpen(v). Apre un pacchetto eroi: le carte eroe non entrano nella rosa, vanno nella collezione degli eroi (`hc`). Ritorna le carte eroe {hk, lv, nw?|max?}; scrive ut["eqMsg"].
static func ut_hero_open(ut: Dictionary, v: int, rng: Rng) -> Array:
	var q: int = CarteUt.ut_pk_q(v)
	var n: int = CarteUt.ut_pack_size(v, (ut["col"] as Array).is_empty())
	var out: Array = []
	var first: bool = q == 0 and (ut["hc"] as Dictionary).is_empty()
	var pool: Array = Js.ordina_v8(Superpoteri.HERO_K.duplicate(), func(_a: String, _b: String) -> float: return rng.prossimo() - 0.5)
	var g: int = 0
	var hc: Dictionary = ut["hc"]
	for i in n:
		var k: String
		if first:
			k = pool[i % pool.size()]
		else:
			var miss: Array = Superpoteri.HERO_K.filter(func(x: String) -> bool: return not hc.has(x) and not out.any(func(c: Dictionary) -> bool: return c["hk"] == x))
			if q >= 4 and i == 0 and not miss.is_empty():
				k = miss[int(floorf(rng.prossimo() * miss.size()))]
			else:
				k = Superpoteri.HERO_K[int(floorf(rng.prossimo() * Superpoteri.HERO_K.size()))]
		var had: int = int(hc.get(k, 0))
		if had >= (Superpoteri.HERO_LV_MAX if RegolePwa.solo_pwa else DraftEroi.LV_MAX):
			g += HERO_DUP
			out.append({"hk": k, "lv": had, "max": true})
		else:
			hc[k] = had + 1
			out.append({"hk": k, "lv": had + 1, "nw": had == 0})
	if g != 0:
		ut["coins"] = int(ut["coins"]) + g
		ut["eqMsg"] = "Eroi già al livello massimo: +%d gettoni." % g
	if not (ut["col"] as Array).any(func(c: Dictionary) -> bool: return Js.vero(c.get("hk"))):
		ut_hero_auto(ut, rng)   # i primi eroi vanno subito in campo
	return out


## PWA: utHeroFix(). Gli eroi stanno solo sui titolari, uno per eroe, al massimo HERO_N: chi esce dai titolari lo perde.
static func ut_hero_fix(ut: Dictionary) -> void:
	var seen: Dictionary = {}
	var col: Array = ut["col"]
	for i in col.size():
		var c: Dictionary = col[i]
		if not Js.vero(c.get("hk")):
			continue
		if not (ut["sel"] as Array).has(i) or not (ut["hc"] as Dictionary).has(c["hk"]) or seen.has(c["hk"]) or seen.size() >= Superpoteri.HERO_N:
			c.erase("hk")
			continue
		seen[c["hk"]] = true


## PWA: utHeroAuto(). Assegna da solo: i tre eroi di livello piu' alto, ognuno al titolare piu' adatto.
static func ut_hero_auto(ut: Dictionary, rng: Rng) -> void:
	if (ut["sel"] as Array).size() < 7:
		return
	var col: Array = ut["col"]
	for c in col:
		c.erase("hk")
	var hc: Dictionary = ut["hc"]
	var ks: Array = Js.ordina_v8(hc.keys(), func(a: String, b: String) -> float:
		var d: float = float(hc[b] - hc[a])
		return d if d != 0.0 else rng.prossimo() - 0.5).slice(0, Superpoteri.HERO_N)
	var cp: Array = (ut["sel"] as Array).map(func(i: int) -> Dictionary: return (col[i] as Dictionary).duplicate())
	hero_assign(cp, ks)
	for j in cp.size():
		if Js.vero(cp[j].get("hero")):
			col[ut["sel"][j]]["hk"] = cp[j]["hero"]


## PWA: utHeroBotRoster(). Nessun altro giocatore online: una squadra del computer della tua forza, con tre eroi a caso di livello che cresce con i tuoi punti. `seme` = «uhbot|punti|ora».
static func ut_hero_bot_roster(ut: Dictionary, punti: int, punti_iniziali: int, seme: String, rng: Rng) -> Array:
	var ros: Array = CarteUt.ut_opp_roster(clampf(float(UltimateTeam.power(ut)), 40.0, 95.0), seme)
	var lv: int = clampi(1 + int(floorf(float(punti - punti_iniziali) / 150.0)), 1, Superpoteri.HERO_LV_MAX)
	hero_assign(ros.slice(0, 7), hero_rand(rng))
	for o in ros:
		if Js.vero(o.get("hero")):
			o["hlv"] = lv
	return ros


## PWA: utSave() per i Superpoteri: il salvataggio degli eroi (la squadra sta in quello di Real player). `ha`: eroe -> firma della carta a cui e' dato.
static func a_dizionario(ut: Dictionary) -> Dictionary:
	var ha: Dictionary = {}
	for c in ut["col"]:
		if Js.vero(c.get("hk")):
			ha[c["hk"]] = card_sig(c)
	return {"v": 3, "hc": ut["hc"], "ms": int(ut.get("ms", 0)), "msh": int(ut.get("msh", 0)), "packs": ut["packs"], "coins": ut["coins"], "stat": ut["stat"], "ha": ha}


## PWA: utCardSig(c). La firma di una carta: nome e ruolo.
static func card_sig(c: Dictionary) -> String:
	return "%s|%s" % [c["full"] if Js.vero(c.get("full")) else c.get("n"), c["r"]]


## PWA: utLoadHero(). Dalla squadra di Real player (`reale`, gia' caricata con `UltimateTeam.da_dizionario`) e dal salvataggio degli eroi: lo stato dei Superpoteri.
static func da_dizionario(reale: Dictionary, h: Variant, rng: Rng) -> Dictionary:
	var ut: Dictionary = reale
	ut["hm"] = true
	ut["rp"] = true
	ut["coins"] = 0
	ut["stat"] = {"w": 0, "t": 0, "up": 0}
	ut["hc"] = {}
	ut["packs"] = []
	ut["ms"] = 0
	ut["msh"] = 0
	if not (h is Dictionary):
		return ut
	ut["coins"] = int(h.get("coins", 0))
	var stat: Dictionary = {"w": 0, "t": 0, "up": 0}
	if h.get("stat") is Dictionary:
		stat.merge(h["stat"], true)
	ut["stat"] = stat
	ut["hc"] = ut_hero_hc(h.get("hc"))
	ut["ms"] = maxi(int(h.get("ms", 0)), int(h.get("msh", 0)))
	ut["msh"] = ut["ms"]
	ut["packs"] = (h.get("packs", []) as Array).filter(func(v: Variant) -> bool: return (v is int or v is float) and CarteUt.ut_pk_role(int(v)) == HERO_PK)
	var ha: Dictionary = h.get("ha", {}) if h.get("ha") is Dictionary else {}
	for k in ha:
		if not (ut["hc"] as Dictionary).has(k):
			continue
		for i in ut["sel"]:
			var c: Dictionary = ut["col"][i]
			if not Js.vero(c.get("hk")) and card_sig(c) == ha[k]:
				c["hk"] = k
				break
	if (ut["sel"] as Array).size() == 7 and not (ut["hc"] as Dictionary).is_empty() and not (ut["col"] as Array).any(func(c: Dictionary) -> bool: return Js.vero(c.get("hk"))):
		ut_hero_auto(ut, rng)   # nessun eroe in campo (per esempio la prima volta con questa squadra): i piu' forti
	ut_hero_fix(ut)
	return ut
