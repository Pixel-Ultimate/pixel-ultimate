class_name ClassificaUt
extends RefCounted
## Ultimate Team · Real player: la logica pura. PWA: 10-sim/19-ut-classifica.js (punti Elo, scelta dell'avversario, premi, traguardi di punti, compressione delle squadre online, stagioni mensili, divisioni,
## obiettivi). Niente rete e niente file: la rete sta in `servizi/online/`. I dati che arrivano da internet non si fidano mai: ogni numero rientra nei limiti delle carte vere e ogni nome viene ripulito.
## Gli istanti sono millisecondi Unix (interi); i giorni e i mesi seguono il calendario italiano (ora solare o legale, come `Intl` con Europe/Rome nella PWA).

const UTO_START: int = 1000   # punti iniziali
const UTO_K: int = 32   # peso di una partita
const UTO_MAXP: int = 5000   # tetto dei punti
const UTO_WIN: Array = [150, 500, 2000]   # finestre di ricerca dell'avversario
const UTO_DIFF: int = 2   # difficolta' fissa di Real player: Difficile (indice di DIFF_AI e DIFF_PLUS), uguale per tutti
const UTO_COIN_W: int = 40
const UTO_COIN_L: int = 15
const UTO_UPSET: Array = [[150, 60], [100, 40], [50, 20], [25, 10]]
const UTO_MILE: int = 100
const UTO_MILE_PK: Array = [[2, 5], [3, 6], [4, 7], [5, 8], [6, 9]]
const UTO_MILE_EQ: Array = [[2, 2], [3, 2], [4, 2], [5, 3], [6, 3]]
const REAL_TRAGUARDI: Array[int] = [1100, 1300, 1500, 2000, 2500, 3100, 3800, 4500, 5000]
const UTO_SEASON_DROP: int = 200
const UTO_SEASON_G: int = 10
const UTO_SEASON_TOP: int = 10
const UTO_MONTHS: Array[String] = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]
const UTO_DIV_N: int = 10
const UTO_DIV_STEP: int = 100
## [chiave, periodo (d = giorno, w = settimana), evento (g partita giocata, w vittoria, m mete segnate), traguardo, gettoni, testo]
const UTO_OBJ: Array = [["dg", "d", "g", 3, 20, "Gioca 3 partite"], ["dw", "d", "w", 1, 30, "Vinci 1 partita"], ["dm", "d", "m", 10, 20, "Segna 10 mete"],
		["wg", "w", "g", 15, 120, "Gioca 15 partite"], ["ww", "w", "w", 7, 150, "Vinci 7 partite"]]


## PWA: utoExp(a,b). La probabilita' attesa di vincere (Elo).
static func uto_exp(a: float, b: float) -> float:
	return 1.0 / (1.0 + MathJs.pow(10.0, (b - a) / 400.0))


## PWA: utoDelta(mine,opp,win). Punti guadagnati o persi: contro un avversario piu' forte si vince di piu' e si perde di meno. Mai zero.
static func uto_delta(mine: float, opp: float, win: bool) -> int:
	var d: int = int(Js.arrotonda(float(UTO_K) * ((1.0 if win else 0.0) - uto_exp(mine, opp))))
	return maxi(1, d) if win else mini(-1, d)


## PWA: utoName(s,max). Un nome ripulito: via i caratteri di controllo e <>&"'`\, spazi ripetuti ridotti a uno, al massimo `max` caratteri.
static func uto_name(s: Variant, massimo: int = 16) -> String:
	var t: String = ""   # String(s == null ? "" : s)
	if s is String:
		t = s
	elif s is int or s is float:
		t = Js.stringa(s)
	elif s != null:
		t = str(s)
	var out: String = ""
	for i in t.length():
		var c: int = t.unicode_at(i)
		if c < 32 or "<>&\"'`\\".contains(t[i]):
			continue
		out += t[i]
	var re: RegEx = RegEx.create_from_string("\\s+")
	out = re.sub(out, " ", true).strip_edges()
	return out.substr(0, massimo if massimo > 0 else 16)


## PWA: utoSame(a,b).
static func uto_same(a: Variant, b: Variant) -> bool:
	return Js.vero(a) and Js.vero(b) and uto_name(a).to_lower() == uto_name(b).to_lower()


## PWA: utoPickOpp(list,me,pts,last,rng,my). Sceglie l'avversario tra i candidati {id, n, p, pw}: prima chi ha punti vicini ai tuoi, poi la finestra si allarga. Mai te stesso (ne' il tuo profilo ne' una squadra
## con il tuo nome: e' un tuo profilo vecchio); l'ultimo avversario si evita se c'e' un'alternativa. Ritorna null se non c'e' nessuno.
static func uto_pick_opp(lista: Array, me: String, pts: int, last: String, rng: Rng, mio: String) -> Variant:
	var c: Array = lista.filter(func(o: Variant) -> bool: return o is Dictionary and o.get("id") != me and not uto_same(o.get("n"), mio) and (o.get("p") is int or o.get("p") is float) and float(o.get("pw", 0)) > 0.0)
	if c.is_empty():
		return null
	var scegli: Callable = func(r: Array) -> Variant:
		var alt: Array = r.filter(func(o: Dictionary) -> bool: return o["id"] != last)
		if not alt.is_empty():
			r = alt
		return r[mini(r.size() - 1, int(floorf(rng.prossimo() * float(r.size()))))]
	for w in UTO_WIN:
		var r: Array = c.filter(func(o: Dictionary) -> bool: return absf(float(o["p"]) - float(pts)) <= float(w))
		if not r.is_empty():
			return scegli.call(r)
	var vicini: Array = Js.ordina_stabile(c, func(a: Dictionary, b: Dictionary) -> float: return absf(float(a["p"]) - float(pts)) - absf(float(b["p"]) - float(pts)))
	return scegli.call(vicini.slice(0, mini(5, vicini.size())))


## PWA: utoCoins(mine,opp,win). I gettoni di una partita: base e bonus (chi batte un avversario con piu' punti ne riceve di piu').
static func uto_coins(mine: int, opp: int, win: bool) -> Dictionary:
	if not win:
		return {"base": UTO_COIN_L, "bonus": 0}
	var d: int = opp - mine
	var bonus: int = 0
	for f in UTO_UPSET:
		if d >= int(f[0]):
			bonus = int(f[1])
			break
	return {"base": UTO_COIN_W, "bonus": bonus}


## PWA: utoMiles(p). Quanti traguardi di punti ha raggiunto chi ha p punti.
static func uto_miles(p: int) -> int:
	return maxi(0, int(floorf(float(p - UTO_START) / float(UTO_MILE))))


## PWA: utoMilePts(i). I punti del traguardo numero i (1 = il primo).
static func uto_mile_pts(i: int) -> int:
	return UTO_START + i * UTO_MILE


## PWA: utoMilePack(i). Il pacchetto di giocatori del traguardo: qualita' + 10 x carte.
static func uto_mile_pack(i: int) -> int:
	var m: Array = UTO_MILE_PK[clampi(i, 1, UTO_MILE_PK.size()) - 1]
	return int(m[0]) + int(m[1]) * 10


## PWA: utoMileEq(i). Il pacchetto equipaggiamento del traguardo (dal quinto il super, con un Epico garantito).
static func uto_mile_eq(i: int) -> int:
	var m: Array = UTO_MILE_EQ[clampi(i, 1, UTO_MILE_EQ.size()) - 1]
	return int(m[0]) + int(m[1]) * 10 + 300


## Quanti premi Real Player spettano a un profilo con questi punti.
static func premi_real(punti: int) -> int:
	var premi: int = 0
	for soglia in REAL_TRAGUARDI:
		if punti < soglia:
			break
		premi += 1
	return premi


static func pacchetto_real(indice: int, accessori: bool = false) -> int:
	# A 2500 il premio è ancora Platino. Il primo Super pacchetto arriva a 3100.
	var fascia: int = 4 if indice == 5 else indice
	return uto_mile_eq(fascia) if accessori else uto_mile_pack(fascia)


## ms e mse restano espressi in scatti da 100 punti, anche nei vecchi salvataggi.
## Si assegnano soltanto i premi delle nuove soglie successive a quelle già contabilizzate.
static func assegna_premi_real(ut: Dictionary, punti: int) -> int:
	var guadagnati: int = premi_real(punti)
	var prima: int = premi_real(uto_mile_pts(int(ut.get("ms", 0))))
	var accessori: int = premi_real(uto_mile_pts(int(ut.get("mse", 0))))
	for i in range(prima + 1, guadagnati + 1):
		(ut["packs"] as Array).append(pacchetto_real(i))
		ut["ms"] = uto_miles(REAL_TRAGUARDI[i - 1])
	for i in range(accessori + 1, maxi(prima, guadagnati) + 1):
		(ut["packs"] as Array).append(pacchetto_real(i, true))
		ut["mse"] = uto_miles(REAL_TRAGUARDI[i - 1])
	return maxi(0, guadagnati - prima)


## PWA: utoPack(col,sel,hl). La tua squadra come si carica online: 7 titolari e fino a 7 riserve (le migliori), statistiche per nome. `col` e' gia' con l'equipaggiamento addosso.
## hl (solo Superpoteri): livelli delle carte eroe {chiave: livello}; i titolari con un eroe (hk) lo portano in `h` = chiave + livello, al massimo HERO_N. Ritorna {m, pw}.
static func uto_pack(col: Array, sel: Array, hl: Variant, difesa: Array = []) -> Dictionary:
	var st: Array = []
	for i in sel:
		if int(i) >= 0 and int(i) < col.size() and col[int(i)] != null:
			st.append(int(i))
	var libere: Array = []
	for i in col.size():
		if not sel.has(i):
			libere.append(i)
	var panca: Array = Js.ordina_stabile(libere, func(a: int, b: int) -> float: return Overall.ovr_x(col[b]) - Overall.ovr_x(col[a])).slice(0, 7)
	if difesa.size() == 7:
		var extra := difesa.filter(func(i: int) -> bool: return libere.has(i))
		panca = (extra + panca.filter(func(i: int) -> bool: return not extra.has(i))).slice(0, 7)
	var nh: int = 0
	var m: Array = []
	for i in st + panca:
		var p: Dictionary = col[i]
		var s: Dictionary = {}
		for k in Overall.KEYS:
			s[k] = clampi(int(Js.arrotonda(float(p["s"][k]))), 25, 99)
		var o: Dictionary = {"n": uto_name(p.get("n"), 20), "r": "H" if p.get("r") == "H" else "C", "a": clampi(int(p.get("age", 0)), 16, 60), "s": s}
		if o["n"] == "":
			o["n"] = "Giocatore"
		if Js.vero(p.get("trait")) and Tratti.TRAITS.has(p["trait"]):
			o["x"] = p["trait"]
		if hl is Dictionary and Js.vero(p.get("hk")) and Superpoteri.HERO.has(p["hk"]) and Js.vero(hl.get(p["hk"])) and st.has(i) and nh < Superpoteri.HERO_N:
			o["h"] = str(p["hk"]) + str(clampi(int(hl[p["hk"]]), 1, Superpoteri.HERO_LV_MAX))
			nh += 1
		if difesa.has(i):
			o["dif"] = true
		m.append(o)
	var somma: float = 0.0
	var posti := st + difesa
	for i in posti:
		somma += Overall.ovr_x(col[i])
	return {"m": m, "pw": int(Js.arrotonda(somma / float(posti.size()))) if not st.is_empty() else 0}


## Number(v) di JavaScript per i dati che arrivano da internet: null e' 0, un testo vuoto e' 0; null (di GDScript) qui vuol dire NaN o infinito, cioe' «non e' un numero valido».
static func _numero(v: Variant) -> Variant:
	if v is int or v is float:
		return float(v) if is_finite(float(v)) else null
	if v is bool:
		return 1.0 if v else 0.0
	if v == null:
		return 0.0
	if v is String:
		var t: String = (v as String).strip_edges()
		if t == "":
			return 0.0
		return float(t) if t.is_valid_float() else null
	return null


## Object.values(m) di un oggetto con chiavi come «0», «1», ...: prima gli indici in ordine numerico, poi il resto nell'ordine in cui sono arrivati.
static func _valori(m: Variant) -> Array:
	if m is Array:
		return m
	if not (m is Dictionary):
		return []
	var idx: Array = []
	var altri: Array = []
	for k in m:
		var ks: String = str(k)
		if ks.is_valid_int() and ks == str(int(ks)) and int(ks) >= 0:
			idx.append(int(ks))
		else:
			altri.append(k)
	idx = Js.ordina_stabile(idx, func(a: int, b: int) -> float: return float(a - b))
	var out: Array = []
	for i in idx:
		out.append(m[str(i)] if m.has(str(i)) else m[i])
	for k in altri:
		out.append(m[k])
	return out


## PWA: utoUnpack(m,seed). La squadra scaricata -> la rosa (14 giocatori: i 7 titolari dichiarati e la panchina). null se non e' una squadra valida.
static func uto_unpack(m: Variant, seme: Variant) -> Variant:
	var arr: Array = _valori(m)
	var out: Array = []
	var re: RegEx = RegEx.create_from_string("^([a-z]+)([1-9])$")
	for e in arr.slice(0, 14):
		if not (e is Dictionary) or not (e.get("s") is Dictionary):
			continue
		var s: Dictionary = {}
		var valido: bool = true
		for k in Overall.KEYS:
			var v: Variant = _numero(e["s"].get(k))
			if v == null:
				valido = false
				break
			s[k] = clampi(int(Js.arrotonda(v)), 25, 99)
		if not valido:
			continue
		var r: String = "H" if e.get("r") == "H" else "C"
		var n: String = uto_name(e.get("n"), 20)
		if n == "":
			n = "Giocatore"
		var o: Dictionary = {"n": n, "full": n, "label": n, "gen": true, "r": r, "age": clampi(int(e.get("a", 0)), 16, 60), "tl": 99, "tf": 99, "tv": 99, "s": s,
				"ovr": int(Js.arrotonda(Overall.ovr_x({"s": s, "r": r}))), "trait": e["x"] if (e.get("x") is String and Tratti.TRAITS.has(e["x"])) else null, "up": 0}
		var hm: RegExMatch = re.search(e["h"]) if e.get("h") is String else null
		if hm != null and Superpoteri.HERO.has(hm.get_string(1)) and out.filter(func(x: Dictionary) -> bool: return x.has("hero")).size() < Superpoteri.HERO_N and not out.any(func(x: Dictionary) -> bool: return x.get("hero") == hm.get_string(1)):
			o["hero"] = hm.get_string(1)
			o["hlv"] = clampi(int(hm.get_string(2)), 1, Superpoteri.HERO_LV_MAX)
		if e.get("dif") is bool and e.dif:
			o["ut_dif"] = true
		out.append(o)
	if out.size() < 7:
		return null
	if out.size() < 14:   # panchina incompleta: riserve piu' deboli di circa 12 punti, sempre le stesse per quel seme
		var pw: float = 0.0
		for o in out.slice(0, 7):
			pw += float(o["ovr"])
		pw /= 7.0
		var fill: Array = GenerazioneRose.make_roster(float(maxi(30, int(Js.arrotonda(pw)) - 12)), "uto|" + str(seme))
		for o in fill:
			if out.size() >= 14:
				break
			out.append(o)
	return out


# ---------------------------------------------------------------- calendario italiano

## Giorni dal 1970-01-01 di una data (calendario gregoriano).
static func _giorni(y: int, m: int, d: int) -> int:
	var a: int = y - (1 if m <= 2 else 0)
	var era: int = int(floorf(float(a) / 400.0))
	var yoe: int = a - era * 400
	var doy: int = int(floorf(float(153 * (m + (-3 if m > 2 else 9)) + 2) / 5.0)) + d - 1
	var doe: int = yoe * 365 + int(floorf(float(yoe) / 4.0)) - int(floorf(float(yoe) / 100.0)) + doy
	return era * 146097 + doe - 719468


## La data (anno, mese, giorno) di un numero di giorni dal 1970-01-01.
static func _data(giorni: int) -> Array:
	var z: int = giorni + 719468
	var era: int = int(floorf(float(z) / 146097.0))
	var doe: int = z - era * 146097
	var yoe: int = int(floorf(float(doe - int(floorf(float(doe) / 1460.0)) + int(floorf(float(doe) / 36524.0)) - int(floorf(float(doe) / 146096.0))) / 365.0))
	var y: int = yoe + era * 400
	var doy: int = doe - (365 * yoe + int(floorf(float(yoe) / 4.0)) - int(floorf(float(yoe) / 100.0)))
	var mp: int = int(floorf(float(5 * doy + 2) / 153.0))
	var d: int = doy - int(floorf(float(153 * mp + 2) / 5.0)) + 1
	var m: int = mp + (3 if mp < 10 else -9)
	return [y + (1 if m <= 2 else 0), m, d]


## L'ultima domenica del mese (giorni dal 1970).
static func _ultima_domenica(y: int, m: int) -> int:
	var ultimo: int = _giorni(y, m, 31)   # marzo e ottobre hanno 31 giorni
	var dow: int = posmod(ultimo + 4, 7)   # 0 = domenica (il 1970-01-01 era giovedi')
	return ultimo - dow


## Europe/Rome: 1 ora in piu' dell'UTC d'inverno, 2 d'estate (dall'ultima domenica di marzo alle 01:00 UTC all'ultima di ottobre alle 01:00 UTC).
static func _scarto_roma_ms(t: int) -> int:
	var y: int = _data(int(floorf(float(t) / 86400000.0)))[0]
	var inizio: int = _ultima_domenica(y, 3) * 86400000 + 3600000
	var fine: int = _ultima_domenica(y, 10) * 86400000 + 3600000
	return 7200000 if (t >= inizio and t < fine) else 3600000


static func _data_roma(t: int) -> Array:
	return _data(int(floorf(float(t + _scarto_roma_ms(t)) / 86400000.0)))


## PWA: utoSeason(t). La stagione di un istante: «AAAA-MM» secondo il calendario italiano.
static func uto_season(t: int) -> String:
	var d: Array = _data_roma(t)
	return "%04d-%02d" % [d[0], d[1]]


## PWA: utoDay(t). Il giorno di un istante: «AAAA-MM-GG» secondo il calendario italiano.
static func uto_day(t: int) -> String:
	var d: Array = _data_roma(t)
	return "%04d-%02d-%02d" % [d[0], d[1], d[2]]


## PWA: utoWeek(t). Il lunedi' della settimana italiana, «AAAA-MM-GG».
static func uto_week(t: int) -> String:
	var p: PackedStringArray = uto_day(t).split("-")
	var g: int = _giorni(int(p[0]), int(p[1]), int(p[2]))
	var dow: int = posmod(g + 4, 7)   # 0 = domenica
	var lun: Array = _data(g - posmod(dow + 6, 7))
	return "%04d-%02d-%02d" % [lun[0], lun[1], lun[2]]


# ---------------------------------------------------------------- stagioni

## PWA: utoSeasonOk(s).
static func uto_season_ok(s: Variant) -> bool:
	if not (s is String):
		return false
	var re: RegEx = RegEx.create_from_string("^20\\d{2}-(0[1-9]|1[0-2])(\\.\\d{2})?$")
	return re.search(s) != null


## PWA: utoSeasonName(s).
static func uto_season_name(s: Variant) -> String:
	if not uto_season_ok(s):
		return ""
	var t: String = s
	return "%s %s%s" % [UTO_MONTHS[int(t.substr(5, 2)) - 1], t.substr(0, 4), (" · %dª stagione" % int(t.substr(8))) if t.length() > 7 else ""]


## PWA: utoSeasonPrev(s). Il mese prima.
static func uto_season_prev(s: String) -> String:
	var y: int = int(s.substr(0, 4))
	var m: int = int(s.substr(5, 2))
	return "%d-%02d" % [y, m - 1] if m > 1 else "%d-12" % (y - 1)


## PWA: utoSeasonNow(t,man). La stagione in corso: quella del mese, o quella aperta a mano se e' piu' recente (ma mai di un mese che non e' ancora arrivato).
static func uto_season_now(t: int, man: Variant) -> String:
	var m: String = uto_season(t)
	return man if (uto_season_ok(man) and String(man) > m and String(man).substr(0, 7) == m) else m


## PWA: utoSeasonNext(cur). La stagione che l'amministratore apre adesso: dopo quella in corso, nello stesso mese.
static func uto_season_next(cur: String) -> String:
	return "%s.%02d" % [cur.substr(0, 7), mini(99, (int(cur.substr(8)) if cur.length() > 7 else 1) + 1)]


## PWA: utoSeasonBefore(cur,man,manP). La stagione prima di quella in corso: la piu' recente tra il mese prima e le stagioni aperte a mano. null se non ce n'e'.
static func uto_season_before(cur: String, man: Variant, man_p: Variant) -> Variant:
	var c: Array = []
	for x in [uto_season_prev(cur), man, man_p]:
		if uto_season_ok(x) and String(x) < cur:
			c.append(String(x))
	c = Js.ordina_stabile(c, func(a: String, b: String) -> float: return -1.0 if a < b else (1.0 if a > b else 0.0))
	return c.back() if not c.is_empty() else null


## PWA: utoSeasonStart(p). I punti con cui si riparte a inizio stagione: 200 in meno, mai sotto 1000.
static func uto_season_start(p: int) -> int:
	return maxi(UTO_START, p - UTO_SEASON_DROP)


## PWA: utoSeasonRank(rows). La classifica di una stagione: chi ha giocato almeno UTO_SEASON_G partite, per punti, poi vittorie; le altre righe dopo, senza posizione. {ok, wait}.
static func uto_season_rank(rows: Array) -> Dictionary:
	var per: Callable = func(a: Dictionary, b: Dictionary) -> float:
		var d: float = float(b["p"] - a["p"])
		if d != 0.0:
			return d
		d = float(b["w"] - a["w"])
		if d != 0.0:
			return d
		d = float(a["g"] - b["g"])
		if d != 0.0:
			return d
		return -1.0 if String(a["id"]) < String(b["id"]) else 1.0
	return {"ok": Js.ordina_stabile(rows.filter(func(r: Dictionary) -> bool: return int(r["g"]) >= UTO_SEASON_G), per), "wait": Js.ordina_stabile(rows.filter(func(r: Dictionary) -> bool: return int(r["g"]) < UTO_SEASON_G), per)}


## PWA: utoSeasonBadge(pos). Il badge di fine stagione per una posizione: 1, 2, 3, oppure 10 (dal 4° al 10°); 0 = nessuno.
static func uto_season_badge(pos: int) -> int:
	return pos if (pos >= 1 and pos <= 3) else (10 if (pos >= 4 and pos <= UTO_SEASON_TOP) else 0)


# ---------------------------------------------------------------- divisioni e obiettivi

## PWA: utoDiv(p). La divisione dal punteggio, una ogni 100 punti (10 = fino a 1099, 1 = da 1900): {n, next}.
static func uto_div(p: int) -> Dictionary:
	var i: int = clampi(int(floorf(float(p - UTO_START) / float(UTO_DIV_STEP))), 0, UTO_DIV_N - 1)
	return {"n": UTO_DIV_N - i, "next": (UTO_START + (i + 1) * UTO_DIV_STEP) if i < UTO_DIV_N - 1 else null}


## PWA: utoDivName(n).
static func uto_div_name(n: int) -> String:
	return "Divisione %d%s" % [n, " · Élite" if n == 1 else ""]


## PWA: utoObjAdd(st,t,ev). Aggiunge un evento {g, w, m} agli obiettivi; st = {d, w, c:{obiettivo: avanzamento}, r:{obiettivo: 1 se premiato}} si azzera da solo al cambio di giorno e di settimana.
## Ritorna {coins, done}: i gettoni vinti e i nomi dei completati (ogni premio una volta per periodo).
static func uto_obj_add(st: Dictionary, t: int, ev: Dictionary) -> Dictionary:
	var d: String = uto_day(t)
	var w: String = uto_week(t)
	if not st.has("c"):
		st["c"] = {}
	if not st.has("r"):
		st["r"] = {}
	for par in [["d", d, "d"], ["w", w, "w"]]:
		if st.get(par[2]) != par[1]:
			st[par[2]] = par[1]
			for o in UTO_OBJ:
				if o[1] == par[0]:
					st["c"].erase(o[0])
					st["r"].erase(o[0])
	var coins: int = 0
	var done: Array = []
	for o in UTO_OBJ:
		st["c"][o[0]] = mini(int(o[3]), int(st["c"].get(o[0], 0)) + int(ev.get(o[2], 0)))
		if int(st["c"][o[0]]) >= int(o[3]) and not Js.vero(st["r"].get(o[0])):
			st["r"][o[0]] = 1
			coins += int(o[4])
			done.append(o[5])
	return {"coins": coins, "done": done}
