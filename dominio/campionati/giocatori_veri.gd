class_name GiocatoriVeri
extends RefCounted
## Le schede dei giocatori veri dei club USA ed europei: chiavi dei nomi, eta' (esatte, limitate dalle giovanili o stimate), livelli minimi (premi, reputazione, storia UFA), carta da ruolo e Overall,
## scheda delle stelle del mercato. PWA: usNameKey, usCard, usAgeOf, usAward, usOut (35-usa/02-roster-usa.js); usRepFloor, usCapOf (03-reputazione.js); usHistFloor (00-storia-ufa.js);
## lnHiOf, ageCap, lnAgeOf, lnClubAge, lnRosterSources (37-leghe/02-roster-lega.js); starPlayer (30-carriera/06-mercato-internazionali.js).

static var _rep: Dictionary = {}
static var _cap: Dictionary = {}
static var _hi: Dictionary = {}
static var _us_age_noti: Dictionary = {}
static var _homonym: Dictionary = {}
static var _out: Dictionary = {}
static var _hi_pronto: bool = false


## PWA: usNameKey(s) = ovrKey(s): la chiave di un nome, uguale per «Mattia Brini» e «Brini Mattia» (vedi Identita.chiave).
static func name_key(s: String) -> String:
	return Identita.chiave(s)


static func _chiavi(lista: Array) -> Dictionary:
	var d: Dictionary = {}
	for n in lista:
		d[name_key(str(n))] = true
	return d


static func omonimi() -> Dictionary:
	if _homonym.is_empty():
		_homonym = _chiavi(["Joe Miller", "Chris Allen"])
	return _homonym


## PWA: usOut(sur,nm). Giocatori che giocano sia in Europa sia in America e che il gioco tiene solo in Europa.
static func us_out(sur: String, nm: String) -> bool:
	if _out.is_empty():
		_out = _chiavi(Dati.usa()["out"])
	return _out.has(name_key(nm + " " + sur))


## usOut con la chiave del nome gia' calcolata (US_OUT.has(k)).
static func us_out_chiave(k: String) -> bool:
	if _out.is_empty():
		_out = _chiavi(Dati.usa()["out"])
	return _out.has(k)


## PWA: usRepFloor(k). Livello minimo dalla reputazione su piu' anni.
static func us_rep_floor(k: String) -> int:
	if _rep.is_empty():
		var rep: Dictionary = Dati.usa()["rep"]
		for n in rep:
			_rep[name_key(n)] = rep[n]
	return int(_rep.get(k, 0))


## PWA: usCapOf(sur,nm). Limite massimo per chi un solo torneo spingerebbe troppo in alto (99 = nessun limite).
static func us_cap_of(sur: String, nm: String) -> int:
	if _cap.is_empty():
		var cap: Dictionary = Dati.usa()["cap"]
		for n in cap:
			_cap[name_key(n)] = cap[n]
	return int(_cap.get(name_key(nm + " " + sur), 99))


## PWA: usHistFloor(k). Livello minimo dai premi UFA su piu' stagioni.
static func us_hist_floor(k: String) -> int:
	var h: Variant = Dati.usa()["ufa_hist"].get(k)
	if h == null:
		return 0
	var p: float = float(h[0])
	var f: int = 93 if p >= 20.0 else (91 if p >= 12.0 else (90 if p >= 9.0 else (88 if p >= 7.0 else (86 if p >= 5.0 else (84 if p >= 3.5 else (82 if p >= 2.5 else (80 if p >= 1.5 else (78 if p >= 1.0 else 0))))))))
	return (f - (0 if Js.vero(h[1]) else 4)) if f != 0 else 0


## PWA: usAward(sur,nm). Il livello minimo: il maggiore tra premio UFA 2026, reputazione, rosa UFA e storia UFA, con il limite di usCapOf. 0 per i nomi comuni.
static func us_award(sur: String, nm: String) -> int:
	var k: String = name_key(nm + " " + sur)
	if omonimi().has(k):
		return 0
	var usa: Dictionary = Dati.usa()
	var premio: int = [0, 90, 87, 81][int(usa["ufa_award"].get(k, 0))]
	var in_rosa: int = 78 if _ufa_roster().has(k) else 0
	return mini(us_cap_of(sur, nm), maxi(maxi(premio, us_rep_floor(k)), maxi(in_rosa, us_hist_floor(k))))


static var _ufa: Dictionary = {}


static func _ufa_roster() -> Dictionary:
	if _ufa.is_empty():
		for k in Dati.usa()["ufa_roster"]:
			_ufa[k] = true
	return _ufa


## PWA: lnHiOf(k). Limite d'eta' dalle convocazioni giovanili nei dati europei (0 = nessuno).
static func ln_hi_of(k: String) -> int:
	if not _hi_pronto:
		_hi_pronto = true
		var leghe: Dictionary = Dati.leghe()
		for lk in FormatiLeghe.ids():
			if FormatiLeghe.donne(lk):
				continue
			var club: Dictionary = leghe["pl"][lk]
			for c in club:
				for r in club[c]:
					if int(r[3]) > 0:
						var key: String = name_key(str(r[1]) + " " + str(r[0]))
						_hi[key] = mini(int(_hi.get(key, 99)), int(r[3]))
		var hi: Dictionary = leghe["age_hi"]
		for n in hi:
			var key2: String = name_key(n)
			_hi[key2] = mini(int(_hi.get(key2, 99)), int(hi[n]))
	return int(_hi.get(k, 0))


## PWA: ageCap(h,hh). Sotto il limite dei tornei giovanili: tra limite-3 e limite-1 (almeno 16), cosi' chi ha giocato lo stesso torneo non ha tutti la stessa eta'.
static func age_cap(h: int, hh: int) -> int:
	return maxi(16, h - 1 - (hh / 625) % 3)


## PWA: usAgeOf(sur,nm,def,exact). Eta' nel 2026: esatta se e' nelle schede, altrimenti il limite delle convocazioni giovanili quando la stima lo supera, altrimenti la stima. Ritorna [eta', esatta?].
static func us_age_of(sur: String, nm: String, def: int, exact: bool = false) -> Array:
	var usa: Dictionary = Dati.usa()
	var ovr: Dictionary = Dati.ovr()
	var k: String = name_key(nm + " " + sur)
	var h0: int = ln_hi_of(k)
	var hi: int = int(usa["age_hi"].get(k, 99)) if Js.vero(usa["age_hi"].get(k)) else 99
	var h: int = mini(hi, h0 if h0 != 0 else 99)
	var verified: Variant = usa["roster_age"].get(k)
	if not Js.vero(verified):
		verified = usa["age"].get(k)
	if Js.vero(verified):
		return [int(verified), true]
	if exact:
		return [def, true]
	var stima: Variant = ovr["eta_est"].get(k)
	if Js.vero(stima):
		return [int(stima), false]
	return [age_cap(h, Js.hash_str("hi|" + Identita.seme(k))), false] if (h < 99 and def > h) else [def, false]


## PWA: lnAgeOf(full,age,hi). Eta' di un giocatore europeo: esatta se nota (anche dalle schede UFA), altrimenti la stima USA, o 20-35. Ritorna [eta', esatta?].
static func ln_age_of(full: String, age: int, hi: int) -> Array:
	var k: String = name_key(full)
	var ovr: Dictionary = Dati.ovr()
	if Js.vero(ovr["eta_int"].get(k)):
		return [int(ovr["eta_int"][k]), true]
	if age > 0:
		return [age, true]
	var usa: Dictionary = Dati.usa()
	if Js.vero(usa["age"].get(k)):
		return [int(usa["age"][k]), true]
	if Js.vero(ovr["eta_est"].get(k)):
		return [int(ovr["eta_est"][k]), false]
	if _us_age_noti.is_empty():
		for c in usa["core"]:
			for r in usa["core"][c]:
				_us_age_noti[name_key(str(r[1]) + " " + str(r[0]))] = r[2]
	var hh: int = Js.hash_str("ln|" + Identita.seme(full))
	var stimata: int = int(_us_age_noti[k]) if _us_age_noti.has(k) else 20 + hh % 5 + (hh / 5) % 5 + (hh / 25) % 5 + (hh / 125) % 4   # 20-35 anni, con la media intorno ai 27
	var lim_us: int = int(usa["age_hi"][k]) if Js.vero(usa["age_hi"].get(k)) else 99
	var lim_ln: int = ln_hi_of(k)
	var h: int = mini(mini(hi if hi > 0 else 99, lim_us), lim_ln if lim_ln != 0 else 99)
	return [age_cap(h, hh) if (h < 99 and stimata > h) else stimata, false]


## PWA: lnRosterSources(lk). Le integrazioni delle rose del Belgio e della Germania: {names, ages}, null per le altre leghe.
static func fonti_rosa(lk: String) -> Variant:
	var leghe: Dictionary = Dati.leghe()
	if lk == "BE":
		return {"names": leghe["be_add"], "ages": leghe["be_age"]}
	if lk == "DE":
		return {"names": leghe["de_add"], "ages": leghe["de_age"]}
	return null


## PWA: lnClubAge(club,full,ag). L'eta' limitata dall'intervallo delle integrazioni del club (se c'e').
static func ln_club_age(club: String, full: String, ag: Array) -> Array:
	if ag[1]:
		return ag
	var b: Variant = FormatiLeghe.by().get(club)
	var fonti: Variant = fonti_rosa(b["lk"]) if b != null else null
	var range: Variant = fonti["ages"].get(name_key(full)) if fonti != null else null
	if range == null:
		return ag
	var lo: int = int(range[0])
	var hi: int = int(range[1])
	var age: int = age_cap(hi, Js.hash_str("ln|" + Identita.seme(full))) if (hi != 0 and ag[0] > hi) else int(ag[0])
	return [maxi(lo, age), false]


## PWA: usCard(sur,nm,age,role,ovr0,rng,extra). Una scheda da ruolo e Overall (le statistiche seguono utStats): cap = massimo raggiungibile, un po' sopra la statistica piu' alta.
static func us_card(sur: String, nm: String, age: int, role: String, ovr0: float, rng: Rng, extra: Dictionary = {}) -> Dictionary:
	var st: Dictionary = StatisticheDaOverall.ut_stats(role, ovr0, rng)
	var top: float = -INF
	for k in Overall.KEYS:
		top = maxf(top, st[k])
	var cap: float = clampf(top + (8.0 if age <= 24 else (4.0 if age <= 29 else 2.0)) + floorf(rng.prossimo() * 4.0), 60.0, 99.0)
	var full: String = sur + " " + nm
	if extra.get("gen"):
		full += " " + String.chr(65 + Js.hash_str(Identita.seme(sur + nm)) % 26) + str(Js.hash_str(Identita.seme(sur + nm) + "x") % 90 + 10)
	var rr: String = "H" if role == "H" else "C"
	var o: Dictionary = {"n": sur, "label": nm + " " + sur, "full": full, "sur": sur, "r": rr, "age": age, "tl": cap, "tf": cap, "tv": cap, "s": st, "gen": false, "f": false, "trait": Tratti.trait_for(full, st, rr),
			"dev": 1.2 if age <= 24 else 1.0, "sk": 0, "cond": 100, "car": null}
	if role == "D":
		o["pos"] = "D"
	for k in extra:
		o[k] = extra[k]
	return o


## PWA: starPlayer(r,rng). La scheda di un giocatore internazionale vero: statistiche dal ruolo e dall'Overall, eta' vera piu' le stagioni di carriera gia' passate. `stagione`: SV.season.
static func star_player(r: Array, rng: Rng, stagione: int) -> Dictionary:
	var sur: String = r[0]
	var nm: String = r[1]
	var age1: int = int(r[2])
	var role: String = r[3]
	var ag: Array = us_age_of(sur, nm, age1, Js.vero(r[7]) if r.size() > 7 else false)
	var age0: int = ag[0]
	var st: Dictionary = StatisticheDaOverall.ut_stats(role, float(r[4]), rng)
	var rr: String = "H" if role == "H" else "C"
	var full: String = sur + " " + nm
	var age: int = age0 + maxi(0, stagione - 1)
	var top: float = -INF
	for k in Overall.KEYS:
		top = maxf(top, st[k])
	var cap: float = clampf(top + (7.0 if age0 <= 25 else (3.0 if age0 <= 29 else 1.0)), 60.0, 99.0)
	var o: Dictionary = {"n": nm, "label": nm + " " + sur, "full": full, "sur": sur, "r": rr, "age": age0, "tl": cap, "tf": cap, "tv": cap, "s": st, "gen": false, "star": true, "f": false, "trait": r[6],
			"dev": 1.3 if age0 <= 25 else 1.0, "sk": 2, "cond": 100, "car": null, "nat": r[5]}
	if role == "D":
		o["pos"] = "D"
	if not ag[1]:
		o["ae"] = 1
	for y in range(age0, age):
		Progressione.age_player(rng, o)   # gli anni passano anche per loro
	return o
