class_name FormatiLeghe
extends RefCounted
## I campionati europei: quali sono, i club di ognuno e il loro livello. PWA: LN_DEF, LN_OLD, LN_CL, LN_BY, LN_NAMES, lnInitialTier, lnClubRows (37-leghe/01-formati.js).
## Qui solo i dati derivati che servono alle rose; le fasi della stagione (gironi, playoff, promozioni) sono in `StagioneLega`.
## Solo app: le leghe Mixed (Dati.mixed(), «IM» e poi «UM») usano gli stessi formati ma stanno in un mondo a parte. `ids()` e `names()` restano
## Open e Women, nell'ordine della PWA: chi estrae club o giocatori da quegli elenchi non vede mai il Mixed e le estrazioni non cambiano.

static var _by: Dictionary = {}
static var _ids: Array = []


## PWA: LN_IDS. Le leghe nell'ordine dei dati.
static func ids() -> Array:
	if _ids.is_empty():
		_ids = (Dati.leghe()["def"] as Dictionary).keys()
	return _ids


## Le leghe Mixed (solo app), nell'ordine dei dati.
static func ids_mixed() -> Array:
	return (Dati.mixed().get("def", {}) as Dictionary).keys()


## La lega esiste (Open, Women o Mixed).
static func esiste(lk: String) -> bool:
	return (Dati.leghe()["def"] as Dictionary).has(lk) or (Dati.mixed().get("def", {}) as Dictionary).has(lk)


## PWA: LN_DEF[lk].
static func def(lk: String) -> Dictionary:
	var d: Dictionary = Dati.leghe()["def"]
	return d[lk] if d.has(lk) else Dati.mixed()["def"][lk]


## PWA: LN_CL[lk]. I club della lega: [nome, livello, girone dei dati, forza].
static func cl(lk: String) -> Array:
	var c: Dictionary = Dati.leghe()["cl"]
	return c[lk] if c.has(lk) else Dati.mixed()["cl"][lk]


## La lega e' Mixed (solo app).
static func mixed(lk: String) -> bool:
	return Js.vero(def(lk).get("x"))


## PWA: lnInitialTier(lk,t). Il livello di partenza di un club dei dati (il Regno Unito riunisce N2 in N1; il Belgio ha la mappa dei vecchi livelli).
static func initial_tier(lk: String, t: String) -> String:
	if lk == "UK" and t == "N2":
		return "N1"
	if lk == "BE":
		var m: Dictionary = Dati.leghe()["old"]["BE"]["map"]
		return str(m[t]) if m.has(t) and Js.vero(m[t]) else t
	return t


## PWA: LN_BY. club -> {lk, t (livello), g (girone dei dati), p (forza iniziale)}.
static func by() -> Dictionary:
	if _by.is_empty():
		var cl: Dictionary = Dati.leghe()["cl"]
		var ovr_pow: Dictionary = Dati.ovr()["pow"]
		var fix: Dictionary = Dati.leghe()["pow_fix"]
		for lk in ids():
			for r in cl[lk]:
				var n: String = r[0]
				var p: Variant = ovr_pow.get(n)
				if not Js.vero(p):
					p = fix.get(n)
				if not Js.vero(p):
					p = r[3]
				_by[n] = {"lk": lk, "t": initial_tier(lk, str(r[1])), "g": r[2], "p": p}
		for lk in ids_mixed():   # dopo quelli della PWA: l'ordine delle voci di Open e Women resta lo stesso
			for r in cl(lk):
				_by[r[0]] = {"lk": lk, "t": str(r[1]), "g": r[2], "p": r[3]}
	return _by


## PWA: LN_NAMES. Tutti i club delle leghe europee.
static func names() -> Array:
	var out: Array = []
	var cl: Dictionary = Dati.leghe()["cl"]
	for lk in ids():
		for r in cl[lk]:
			out.append(r[0])
	return out


## PWA: lnWomen(lk) (parte). La lega e' femminile.
static func donne(lk: String) -> bool:
	return Js.vero(def(lk).get("w"))


## PWA: lnKey(lk,t). Il valore di SV.sr nelle leghe europee: una voce per livello.
static func key(lk: String, t: String) -> String:
	return lk + "." + t


## PWA: LN_OLD[lk]. Il formato delle stagioni precedenti (null per le leghe che non ne hanno).
static func old(lk: String) -> Variant:
	return Dati.leghe()["old"].get(lk)


## PWA: lnRegTier (parte). Tutti i livelli, vecchi e nuovi, con chiave «lk.livello»: nome, coefficiente economico e posizione. Servono a SERIES_NAME e SR_K.
static func livelli_registrati() -> Dictionary:
	var out: Dictionary = {}
	for lk in ids() + ids_mixed():
		var o: Variant = old(lk)
		if o != null:
			var lista: Array = (o["tiers"] as Array).duplicate()
			if o.get("extra") != null:
				lista.append(o["extra"])
			for i in lista.size():
				out[key(lk, lista[i]["id"])] = {"lk": lk, "i": i, "t": lista[i]}
		var tiers: Array = def(lk)["tiers"]
		for i in tiers.size():
			out[key(lk, tiers[i]["id"])] = {"lk": lk, "i": i, "t": tiers[i]}
	return out


## PWA: lnIsOld(lk,T). La composizione T di un salvataggio e' nel formato vecchio (livelli che non ci sono piu', competizioni o gironi in numero diverso)?
static func is_old(lk: String, T: Variant) -> bool:
	var d: Dictionary = def(lk)
	if not (T is Dictionary) or old(lk) == null:
		return false
	var tiers: Array = d["tiers"]
	for id in T:
		if not tiers.any(func(t: Dictionary) -> bool: return t["id"] == id):
			return true
	for t in tiers:
		if not T.has(t["id"]) or (T[t["id"]] as Array).size() != int(t["comps"]):
			return true
		for c in T[t["id"]]:
			if Js.vero(c.get("pools")) and (c["pools"] as Array).size() != int(t["pools"]):
				return true
	return false


## PWA: lnSeasonDef(lk,T). Il formato della stagione in corso: quello nuovo, o il vecchio finche' una stagione iniziata nel formato vecchio non e' finita.
static func season_def(lk: String, T: Variant) -> Dictionary:
	var d: Dictionary = def(lk)
	var o: Variant = old(lk)
	if o == null or not is_old(lk, T):
		return d
	var x: Variant = o["extra"] if (o.get("extra") != null and T.has(o["extra"]["id"]) and Js.vero(T[o["extra"]["id"]])) else null
	var out: Dictionary = d.duplicate()
	var tiers: Array = (o["tiers"] as Array).duplicate()
	if x != null:
		tiers.append(o["extra"])
	out["tiers"] = tiers
	out["mv"] = o["mvX"] if x != null else o["mv"]
	return out


## PWA: lnGeoX(n). Longitudine indicativa della citta' di un club (da ovest a est).
static func geo_x(n: String) -> float:
	var g: Dictionary = Dati.leghe()["geo_x"]
	return float(g[n]) if g.has(n) else 3.0


## PWA: lnPoolName(tr,i). Il nome del girone: A e B, oppure Ovest ed Est.
static func pool_name(tr: Dictionary, i: int) -> String:
	if Js.vero(tr.get("geo")):
		return ["Ovest", "Est"][i]
	return "AB"[i]


## PWA: lnClubRows(lk). Le righe dei club giocabili [nome, livello iniziale, girone dei dati, forza].
static func club_rows(lk: String) -> Array:
	var out: Array = []
	var tiers: Array = def(lk)["tiers"]
	for r in cl(lk):
		var t: String = initial_tier(lk, str(r[1]))
		if tiers.any(func(tr: Dictionary) -> bool: return tr["id"] == t):
			out.append([r[0], t, r[2], r[3]])
	return out
