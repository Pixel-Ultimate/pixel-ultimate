class_name RevisioneOvr
extends RefCounted
## La revisione Overall 2026 delle rose di fuori Italia: le righe del foglio di un club dopo le modifiche volute, le correzioni singole dei club fuori dal foglio e la correzione finale di una rosa.
## PWA: ovrKey, ovrOutSet, ovrAgeData, ovrPart, ovrEntries (30-carriera/00-ovr-2026.js); ovrSet, ovrFix (38-ovr/01-applica.js). Le rose italiane si compongono a parte (ovrMergeIT, gia' nei dati).
## `stagione` e' SV.season: le stelle invecchiano di una stagione per ogni stagione di carriera passata.

## Valori individuali e correzioni della rotazione. Riscontri in docs/OVERALL-PREMI-TORNEI-2026.md.
const TARGET_TORNEI: Dictionary = {
	"BFD La Fotta Offence": {"luca tognetti": 92},
	"BFD Shout": {"arianna ascari": 89},
	"Boston Brute Squad": {"levke walczak": 96},
	"Boston DiG": {"decraene tobe": 96},
	"Chicago Machine": {"elliot hawkins": 94},
	"Clapham Ultimate": {"foord justin": 93, "connor mchale": 91, "reynolds thomas": 91},
	"Freezgo Women": {"bornot eva": 92},
	"M.U.C.": {"hornschemeyer torben": 94, "denis holzer": 93, "aaron wolf": 90, "fabian maierhofer": 82},
	"Monkey Women": {"alice collet": 85},
	"Mooncatchers": {"daan de marree": 97},
	"Mooncup Astra": {"duc le maiwenn": 92},
	"MUC": {"linnea seibert": 83, "lisa schutz": 91, "emma falke": 86},
	"Raleigh Ring of Fire": {"cooper justin williams": 96},
	"Wall City": {"greenwald hartley": 91, "ondrej rydlo": 93},
}
const TARGET_MERCATO: Dictionary = {"foord justin": 93, "go johnson tannor": 91, "daan de marree": 97, "decraene tobe": 96, "ondrej rydlo": 93}

## Per ciascun club, l'Overall massimo a cui applicare lo scarto della rotazione.
## Confronti pluriennali in docs/OVERALL-PREMI-TORNEI-2026.md.
## I valori individuali hanno precedenza sugli scarti di squadra.
const ROTAZIONE_TORNEI: Dictionary = {
	"Bad Skid": [85, 2],
	"BFD Cheetahs": [80, 3],
	"BFD Shout": [89, 1],
	"Boston Brute Squad": [91, 1],
	"Bristol Women": [86, 1],
	"Chicago Machine": [89, 1],
	"Clapham Ultimate": [88, 1],
	"Cotarica Grandes": [87, 1],
	"CUS Padova Tane Malefiche": [84, -2],
	"DiscoBolo": [87, 1],
	"Freezgo Women": [85, 2],
	"Heidees Women": [85, 2],
	"M.U.C.": [87, 1],
	"Mooncup Astra": [88, 3],
	"MUC": [85, 1],
	"Portland Rhino Slam!": [89, 1],
	"Raleigh Ring of Fire": [89, 2],
	"San Francisco Fury": [90, 1],
	"San Francisco Revolver": [90, 1],
	"Tchac": [88, 2],
	"Tequila Junior": [81, 2],
	"Wall City": [88, 2],
	"Washington Scandal": [91, 1],
	"Zamperl": [77, 2],
}


static func target_torneo(club: String, nome: String, base: int, generato: bool = false) -> int:
	if RegolePwa.solo_pwa:
		return base
	var individuali: Dictionary = TARGET_TORNEI.get(club, {})
	if not generato and not individuali.is_empty():
		var target: int = int(individuali.get(chiave(nome), 0))
		if target > 0:
			return target
	var rotazione: Array = ROTAZIONE_TORNEI.get(club, [])
	if not rotazione.is_empty() and base <= int(rotazione[0]):
		return clampi(base + int(rotazione[1]), 25, 99)
	return base


## Dopo la selezione della rosa, così il nuovo valore non cambia il taglio o la stima dei compagni.
static func applica_tornei(club: String, rosa: Array) -> void:
	if RegolePwa.solo_pwa or (not TARGET_TORNEI.has(club) and not ROTAZIONE_TORNEI.has(club)):
		return
	for p: Dictionary in rosa:
		var prima: int = Overall.ovr(p)
		var dopo: int = target_torneo(club, p["full"], prima, p.get("gen", false))
		if dopo == prima:
			continue
		_sposta_attributi(p, prima, dopo)
		if dopo > prima:
			for talento: String in ["tl", "tf", "tv"]:
				p[talento] = minf(99.0, float(p[talento]) + dopo - prima)


static func _sposta_attributi(p: Dictionary, prima: int, dopo: int) -> void:
	var passo: int = 1 if dopo > prima else -1
	var stats: Dictionary = p["s"]
	var livello: int = prima
	while livello != dopo:
		var modificati: Array[String] = []
		for k: String in Overall.KEYS:
			var valore: int = clampi(int(stats[k]) + passo, 25, 99)
			if valore != stats[k]:
				stats[k] = valore
				modificati.append(k)
		livello = Overall.ovr(p)
		# Sulle soglie di arrotondamento, una somma in virgola mobile può saltare un intero.
		while (livello - dopo) * passo > 0:
			var k: String = modificati.pop_back()
			stats[k] -= passo
			livello = Overall.ovr(p)


static func stelle_mercato() -> Array:
	if RegolePwa.solo_pwa:
		return Dati.stelle()
	var stelle: Array = []
	for r: Array in Dati.stelle():
		var target: int = int(TARGET_MERCATO.get(chiave(str(r[0]) + " " + str(r[1])), 0))
		if target > 0:
			r = r.duplicate()
			r[4] = target
		stelle.append(r)
	return stelle


static var _entries: Dictionary = {}
static var _parti: Dictionary = {}
static var _dual: Dictionary = {}


static func chiave(s: String) -> String:
	return GiocatoriVeri.name_key(s)


## PWA: ovrOutSet(club). Chi non fa piu' parte del club (chiavi dei nomi).
static func out_set(club: String) -> Dictionary:
	var d: Dictionary = {}
	for n in Dati.ovr()["out"].get(club, []):
		d[chiave(str(n))] = true
	return d


## PWA: ovrAgeData(club,k,r). Eta' (con il segno di esatta o stimata) di una riga del foglio.
static func age_data(club: String, k: String, r: Array) -> Dictionary:
	var verified: int = 0 if Dati.italia()["team"].has(club) else int(Dati.ovr()["eta_int"].get(k, 0))
	var segni: String = str(r[5])
	return {"age": verified if verified != 0 else int(r[3]), "ex": verified != 0 or segni.contains("e"), "est": verified == 0 and segni.contains("a")}


## PWA: ovrPart(club). Le correzioni singole di un club fuori dal foglio.
static func part(club: String) -> Array:
	if _parti.has(club):
		return _parti[club]
	var out: Array = []
	for r in Dati.ovr()["part"].get(club, []):
		var k: String = chiave(str(r[1]) + " " + str(r[0]))
		var e: Dictionary = {"sur": r[0], "nm": r[1], "k": k, "ov": r[2], "rl": r[4], "ld": str(r[5]).contains("d"), "conf": r[6], "part": true}
		e.merge(age_data(club, k, r))
		out.append(e)
	_parti[club] = out
	return out


## PWA: ovrEntries(club). Le righe del club dopo le modifiche volute: tolti i giocatori usciti, Overall forzati, scarto di club e ritocchi dai tornei, aggiunti i nuovi; [] se il club non e' nel foglio.
static func entries(club: String) -> Array:
	if _entries.has(club):
		return _entries[club]
	var ovr: Dictionary = Dati.ovr()
	var out: Dictionary = out_set(club)
	var fo: Dictionary = {}
	var force: Dictionary = ovr["force"].get(club, {})
	for n in force:
		fo[chiave(n)] = force[n]
	var sh: int = int(ovr["shift"].get(club, 0))
	var ad: Dictionary = ovr["adj"].get(club, {})
	var foglio: Array = ovr["dati"].get(club, [])
	var nS: int = foglio.size()
	var righe: Array = foglio + ovr["add"].get(club, [])
	var rows: Array = []
	for i in righe.size():
		var r: Array = righe[i]
		var d: int = 0
		if i < nS:
			d = 0 if r[6] == "a" else ((sh if r[6] == "b" else 0) + int(ad.get(str(r[1]) + " " + str(r[0]), 0)))
		var k: String = chiave(str(r[1]) + " " + str(r[0]))
		if out.has(k):
			continue
		var forzato: int = int(fo.get(k, 0))
		var ov: int = forzato if forzato != 0 else maxi(25, mini(maxi(int(r[2]), int(ovr["cap_est"]) if d > 0 else 0), int(r[2]) + d))
		var e: Dictionary = {"sur": r[0], "nm": r[1], "k": k, "ov": ov, "rl": r[4], "ld": str(r[5]).contains("d"), "conf": r[6]}
		e.merge(age_data(club, k, r))
		rows.append(e)
	_entries[club] = rows
	return rows


static func _top(st: Dictionary) -> float:
	var top: float = -INF
	for k in Overall.KEYS:
		top = maxf(top, st[k])
	return top


## PWA: ovrSet(o,e,rng). Il giocatore del foglio sovrascrive le statistiche di quello generato (stesso nome): Overall esatto nel ruolo del foglio, potenziale come per gli altri giocatori veri.
static func ovr_set(o: Dictionary, e: Dictionary, rng: Rng, stagione: int) -> void:
	var role: String = str(e["rl"]) if Js.vero(e.get("rl")) else ("D" if o.get("pos") == "D" else str(o["r"]))
	var L: float = float(e["ov"])
	var st: Dictionary = StatisticheDaOverall.ut_stats(role, L, rng)
	if e.get("ld") and role == "H":
		StatisticheDaOverall.stats_linea_difesa(st, L)
	var age: int = (int(e["age"]) + (maxi(0, stagione - 1) if o.get("star") else 0)) if (e.get("ex") and int(e.get("age", 0)) != 0) else int(o["age"])
	var cap: float = clampf(_top(st) + (8.0 if age <= 24 else (4.0 if age <= 29 else 2.0)) + floorf(rng.prossimo() * 4.0), 60.0, 99.0)
	o["s"] = st
	o["r"] = "H" if role == "H" else "C"
	if role == "D":
		o["pos"] = "D"
	else:
		o.erase("pos")
	o["tl"] = cap
	o["tf"] = cap
	o["tv"] = cap
	o["age"] = age
	if e.get("ex"):
		o.erase("ae")
	if not o.get("star"):
		o["trait"] = Tratti.trait_for(str(o["full"]), st, o["r"])   # le stelle tengono il loro tratto


static func _dual_us() -> Dictionary:
	if _dual.is_empty():
		for s in Dati.ovr()["dual_us"]:
			var i: int = str(s).find("|")
			_dual[str(s).substr(0, i) + "|" + chiave(str(s).substr(i + 1))] = true
	return _dual


## PWA: ovrFix(club,out,seedStr,kind). La correzione finale della rosa di un club (kind: «US» o «LN»): club e rose che non sono nel foglio restano come sono, a parte chi e' uscito.
static func fix(club: String, out: Array, seed_str: String, kind: String, stagione: int) -> Array:
	var E: Array = entries(club)
	var gone: Dictionary = out_set(club)
	var P: Array = [] if not E.is_empty() else part(club)
	if E.is_empty() and gone.is_empty() and P.is_empty():
		return out
	var res: Array = out.filter(func(o: Dictionary) -> bool: return not gone.has(chiave(str(o["full"]))))
	if not P.is_empty():   # club non nel foglio: solo le correzioni singole sui giocatori che ci sono
		var by: Dictionary = {}
		for o in res:
			by[chiave(str(o["full"]))] = o
		for e in P:
			if by.has(e["k"]):
				ovr_set(by[e["k"]], e, Rng.new(Js.hash_str(seed_str + "|ovp|" + club + "|" + Identita.seme(str(e["k"])))), stagione)
		return res
	if E.is_empty():
		return res
	if E.size() >= 14:
		res = res.filter(func(o: Dictionary) -> bool: return not o.get("gen"))   # la rosa del foglio e' vera: niente riempimento inventato
	var have: Dictionary = {}
	for o in res:
		have[chiave(str(o["full"]))] = o
	var us: bool = kind == "US"
	var ovr_d: Dictionary = Dati.ovr()
	for e in E:
		if us and _dual_us().has(club + "|" + e["k"]):
			continue
		var rng: Rng = Rng.new(Js.hash_str(seed_str + "|ovr|" + club + "|" + Identita.seme(str(e["k"]))))
		if have.has(e["k"]):
			ovr_set(have[e["k"]], e, rng, stagione)
			continue
		var role: String = str(e["rl"]) if Js.vero(e.get("rl")) else "C"
		var a0: Array = GiocatoriVeri.us_age_of(e["sur"], e["nm"], int(e["age"]) if int(e.get("age", 0)) != 0 else 22 + Js.hash_str(Identita.seme(str(e["k"]))) % 12) if us else GiocatoriVeri.ln_age_of(str(e["sur"]) + " " + str(e["nm"]), 0, 0)
		var ag: Array
		if e.get("ex") and int(e.get("age", 0)) != 0:
			ag = [int(e["age"]), true]
		elif a0[1] or Js.vero(ovr_d["eta_est"].get(e["k"])) or int(e.get("age", 0)) == 0 or us:
			ag = a0
		else:
			ag = [int(e["age"]), false]
		if not us:
			ag = GiocatoriVeri.ln_club_age(club, str(e["nm"]) + " " + str(e["sur"]), ag)
		var c: Dictionary = GiocatoriVeri.us_card(e["sur"], e["nm"], ag[0], role, float(e["ov"]), rng, {} if ag[1] else {"ae": 1})
		if e.get("ld") and role == "H":
			StatisticheDaOverall.stats_linea_difesa(c["s"], float(e["ov"]))
			var cap: float = clampf(_top(c["s"]) + (8.0 if ag[0] <= 24 else (4.0 if ag[0] <= 29 else 2.0)), 60.0, 99.0)
			c["tl"] = cap
			c["tf"] = cap
			c["tv"] = cap
		c["nat"] = club
		res.append(c)
		have[e["k"]] = c
	if res.size() > RosaLinee.SQ_MAX:
		res = Js.ordina_stabile(res, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, RosaLinee.SQ_MAX)   # il limite di rosa del gioco: restano i piu' forti
	return res
