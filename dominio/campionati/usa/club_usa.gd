class_name ClubUsa
extends RefCounted
## I club del campionato USA (maschile, Women e, solo app, Mixed): conference, rating e forza di partenza. PWA: US_RAW, US_TEAM, US_NAMES, US_BYCONF, UW_NAMES, UW_BYCONF, usClubs, usGroups, usConfOf (35-usa/01-club-usa.js).
## I club Mixed (serie «UM») vengono da Dati.mixed()["us"]: [club, conference, rating USA Ultimate, forza, citta'], gia' in ordine di ranking.

static var _team: Dictionary = {}
static var _names: Array = []
static var _w_names: Array = []
static var _m_names: Array = []


static func _costruisci() -> void:
	if not _team.is_empty():
		return
	var usa: Dictionary = Dati.usa()
	var raw: Array = usa["raw"]
	var ord: Array = Js.ordina_stabile(raw, func(a: Array, b: Array) -> float: return float(b[3] - a[3]))
	var rmax: int = ord[0][3]
	var rmin: int = ord[ord.size() - 1][3]
	var ovr_pow: Dictionary = Dati.ovr()["pow"]
	var fix: Dictionary = usa["pow_fix"]
	for i in ord.size():
		var r: Array = ord[i]
		var p: Variant = ovr_pow.get(r[0])
		if not Js.vero(p):
			p = fix.get(r[0])
		if not Js.vero(p):
			p = Js.arrotonda((72.0 + float(r[3] - rmin) / float(rmax - rmin) * 19.5) * 10.0) / 10.0
		_team[r[0]] = {"series": "U", "conf": r[2], "city": r[1], "rank": i + 1, "rating": r[3], "power": p}
	for r in raw:
		_names.append(r[0])   # l'ordine delle Conference resta quello dell'elenco
	var w: Array = usa["w_clubs"]
	for i in w.size():
		var c: Array = w[i]
		_team[c[0]] = {"series": "UW", "conf": c[1], "rank": i + 1, "rating": c[2], "power": c[3]}
		_w_names.append(c[0])
	var m: Array = Dati.mixed().get("us", [])   # solo app
	for i in m.size():
		var c2: Array = m[i]
		_team[c2[0]] = {"series": "UM", "conf": c2[1], "city": c2[4], "rank": i + 1, "rating": c2[2], "power": c2[3]}
		_m_names.append(c2[0])


## PWA: US_TEAM. club -> {series («U» o «UW»), conf, city?, rank, rating, power}.
static func team() -> Dictionary:
	_costruisci()
	return _team


## PWA: US_NAMES.
static func names() -> Array:
	_costruisci()
	return _names


## PWA: UW_NAMES.
static func w_names() -> Array:
	_costruisci()
	return _w_names


## Solo app: i club USA Mixed, in ordine di ranking.
static func m_names() -> Array:
	_costruisci()
	return _m_names


## PWA: usClubs(lk). I club della lega («US» maschile, «UW» Women, «UM» Mixed solo app).
static func clubs(lk: String) -> Array:
	return w_names() if lk == "UW" else (m_names() if lk == "UM" else names())


## La serie (chiave di premi, trofei e nomi) di una lega USA: «U» per gli uomini, la sigla della lega per Women e Mixed.
static func serie(lk: String) -> String:
	return "U" if lk == "US" else lk


## PWA: usGroups(lk). I club per conference, nell'ordine dell'elenco.
static func groups(lk: String) -> Dictionary:
	var g: Dictionary = {}
	for c in Dati.usa()["ck"]:
		g[c] = []
	for n in clubs(lk):
		g[team()[n]["conf"]].append(n)
	return g
