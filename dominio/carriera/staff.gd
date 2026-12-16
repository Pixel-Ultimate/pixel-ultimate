class_name Staff
extends RefCounted
## Lo staff tecnico del club: preparatore, fisioterapista, analista; stipendi, candidati e assunzioni, effetti sugli allenamenti e sugli infortuni.
## PWA: STAFF, STAFF_MAX, STAFF_WAGE, TRAIN_CAP, trCostK, trainMul, physRecovery, staffInjuryK, injuryStop, specCost, setSpec (30-carriera/12-progressione-club.js);
## STAFF_TR, stTrOf, stPerson, hasTr, staffWage, staffRemaining, staffContract, staffLeave, staffMoodKey, stLook, stNew, staffCands, staffRenew, staffHireCost, staffHire, staffYear, staffInit
## (30-carriera/25-staff-persone.js). Non portati qui: tacticPlan e staffScoutMail (usano l'identita' di squadra e gli schemi: con la partita di carriera).
## staffInit porta solo la parte per una carriera nuova: i rami «salvataggi di prima» non servono (i salvataggi della PWA non si importano).

const STAFF: Dictionary = {
	"fit": {"n": "Preparatore atletico", "d": "Fa rendere di più gli allenamenti",
		"steps": ["Crescita più rapida", "Meno fatica nelle sedute intense", "Lavoro individuale più efficace"]},
	"fis": {"n": "Fisioterapista", "d": "Previene gli infortuni e accelera il recupero",
		"steps": ["Meno infortuni", "Recupero più rapido e stop brevi", "Stop più brevi anche negli infortuni seri"]},
	"ana": {"n": "Analista tattico", "d": "Sblocca schemi per la carriera",
		"steps": ["Stack laterale e Zona a coppa", "Esagono, Weave e Uomo con aiuti", "T1, 1 in 3-4 e un consiglio in Posta per i derby"]},
}
const STAFF_ORDINE: Array[String] = ["fit", "fis", "ana"]
const STAFF_TR: Dictionary = {
	"young": {"n": "Sviluppo giovani", "r": "fit", "d": "Gli under 22 crescono di più in allenamento"},
	"res": {"n": "Resistenza", "r": "fit", "d": "I giocatori perdono meno condizione in allenamento"},
	"fis": {"n": "Riabilitazione", "r": "fis", "d": "Accorcia gli stop più lunghi"},
	"rec": {"n": "Recupero rapido", "r": "fis", "d": "I giocatori recuperano più condizione tra le partite"},
}
const STAFF_MAX: int = 3
const STAFF_WAGE: Array[int] = [0, 24, 80, 200]
const STAFF_RENEW: int = 12
const TRAIN_CAP: float = 1.5


static func tr_di(k: String) -> Array:
	var out: Array = []
	for t in STAFF_TR:
		if STAFF_TR[t]["r"] == k:
			out.append(t)
	return out


## PWA: stPerson(k). La persona che ricopre il ruolo (null se vuoto).
static func person(sv: StatoCarriera, k: String) -> Variant:
	var stp: Variant = sv.d.get("stp")
	return stp.get(k) if stp is Dictionary else null


## PWA: hasTr(k,id). La caratteristica vale solo se il ruolo e' ricoperto.
static func has_tr(sv: StatoCarriera, k: String, id: String) -> bool:
	var s: Variant = person(sv, k)
	return s != null and s.get("tr") == id and sv.staff_lv(k) >= 1


## PWA: trCostK(). Quanta condizione costa un allenamento (centro sportivo, intensita', resistenza).
static func tr_cost_k(sv: StatoCarriera) -> float:
	var t: float = 0.0
	if sv.int0("tInt") == 2:
		t = [0.0, 0.0, 0.1, 0.15][sv.staff_lv("fit")]
	return (1.0 - 0.04 * sv.fac_lv("camp")) * (1.0 - t - (0.04 if has_tr(sv, "fit", "res") else 0.0))


## PWA: trainMul(p,single). Moltiplicatore degli allenamenti di un giocatore: effetti di strutture e staff con un tetto.
static func train_mul(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary, single: bool = false) -> float:
	var lv: int = sv.staff_lv("fit")
	var team: float = 1.0 + 0.06 * lv
	var individual: float = 1.08 if single and lv == 3 else 1.0
	var youth: float = 1.08 if p["age"] < 22 and has_tr(sv, "fit", "young") else 1.0
	var k: float = Potenziali.car_grow_k(sv, ctx) if RegolePwa.solo_pwa else Potenziali.resa_allenamento(sv, ctx, p)
	if Economia.preparazione_attiva(sv):
		k *= 1.25 if int(p["age"]) < 22 else 1.15
	# Sedute più distanziate: recuperiamo parte del lavoro perso, senza più tiri
	# per gli infortuni. Anche l'anteprima chiama train_mul.
	if not RegolePwa.solo_pwa:
		var intervallo: int = int(Forza.car_diff(sv)["n"])
		k *= 1.30 if intervallo == 2 else (1.45 if intervallo >= 3 else 1.0)
	return k * minf(TRAIN_CAP, (1.0 + 0.05 * sv.fac_lv("camp")) * team * individual * youth)


## PWA: physRecovery(). Condizione recuperata in piu' a settimana grazie al fisioterapista.
static func phys_recovery(sv: StatoCarriera) -> int:
	return [0, 0, 3, 5][sv.staff_lv("fis")] + (1 if has_tr(sv, "fis", "rec") else 0)


## PWA: staffInjuryK(). Quanto centro sportivo e fisioterapista riducono gli infortuni.
static func staff_injury_k(sv: StatoCarriera) -> float:
	return maxf(0.45, Economia.fac_injury_k(sv) * (1.0 - 0.1 * sv.staff_lv("fis")))


## PWA: injuryStop(days). La durata dello stop dopo un infortunio, accorciata dal fisioterapista.
static func injury_stop(sv: StatoCarriera, days: int) -> int:
	var lv: int = sv.staff_lv("fis")
	var cut: int = 2 if lv == 3 and days >= 5 else (1 if lv >= 2 and days >= 2 else 0)
	var extra: int = 1 if days >= 3 and has_tr(sv, "fis", "fis") else 0
	return maxi(maxi(1, days - cut - extra), int(ceilf(days / 2.0)))


## PWA: specCost(p). Quanto costa scegliere (o cambiare) l'indirizzo di sviluppo.
static func spec_cost(p: Dictionary) -> int:
	return int(Js.arrotonda((40.0 + 2.0 * maxf(0.0, Overall.ovr_x(p) - 50.0)) * (1.5 if p.get("spec") else 1.0)))


## PWA: setSpec(p,id). Ritorna il messaggio (stringa vuota se non cambia nulla).
static func set_spec(sv: StatoCarriera, p: Dictionary, id: String) -> String:
	if not Progressione.SPECS.has(id) or p.get("spec") == id:
		return ""
	var c: int = spec_cost(p)
	if sv.cash < c:
		return "Servono %d crediti." % c
	sv.cash -= c
	var was: Variant = p.get("spec")
	p["spec"] = id
	var nome: String = Progressione.SPECS[id]["n"]
	Notizie.news(sv, Notizie.pname(p) + (" cambia indirizzo" if was else " sceglie un indirizzo") + ": " + nome + ".")
	return "%s: indirizzo «%s» (%d crediti)." % [Notizie.pname(p), nome, c]


# ---- stipendi dello staff ----

static func _legacy_rate(sv: StatoCarriera, k: String) -> int:
	var l: Variant = sv.d.get("staffLegacy")
	return int(l.get(k, 0)) if l is Dictionary else 0


## PWA: staffPrepaid(k). Chi e' stato assunto in questa stagione ha gia' il suo stipendio pagato.
static func prepaid(sv: StatoCarriera, k: String) -> bool:
	var s: Variant = person(sv, k)
	return s != null and s.get("hiredIn") == sv.season


## PWA: staffAnnual(k,level). Lo stipendio annuale del ruolo (level -1 = quello attuale).
static func annual(sv: StatoCarriera, k: String, level: int = -1) -> int:
	return STAFF_WAGE[sv.staff_lv(k) if level < 0 else level]


## PWA: staffPart(year,game,total). La quota dello stipendio annuale di una giornata (la somma delle giornate fa esattamente l'annuale).
static func part(year: int, game: int, total: int) -> int:
	if total > 0 and game < total:
		return int(floorf(float(year * (game + 1)) / float(total))) - int(floorf(float(year * game) / float(total)))
	return 0


## PWA: staffWage(). Lo stipendio dello staff da pagare dopo questa partita.
static func wage(sv: StatoCarriera) -> int:
	if not Stagione.regular_phase(sv):
		return 0
	var total: int = Stagione.regular_games(sv)
	var game: int = sv.int0("sgp")
	var w: int = 0
	for k in STAFF_ORDINE:
		if not prepaid(sv, k):
			var l: int = _legacy_rate(sv, k)
			w += l if l != 0 else part(annual(sv, k), game, total)
	return w


## PWA: staffRemaining(k,left). Quanto resta da pagare per le partite che mancano (left -1 = quelle della stagione regolare ancora da giocare).
static func remaining(sv: StatoCarriera, k: String, left: int = -1000000) -> int:
	if left == -1000000:
		left = Stagione.regular_games(sv) - sv.int0("sgp")
	if left <= 0 or prepaid(sv, k):
		return 0
	var old: int = _legacy_rate(sv, k)
	var year: int = annual(sv, k)
	var total: int = Stagione.regular_games(sv)
	if old != 0:
		return old * left
	if total != 0:
		return year - int(floorf(float(year * mini(total, sv.int0("sgp"))) / float(total)))
	return 0


## PWA: staffSeasonWage().
static func season_wage(sv: StatoCarriera) -> int:
	var t: int = 0
	for k in STAFF_ORDINE:
		t += annual(sv, k)
	return t


static func _contract(sv: StatoCarriera, k: String, level: int) -> void:
	var staff: Dictionary = sv.d.get("staff", {})
	staff[k] = level
	sv.d["staff"] = staff
	var l: Variant = sv.d.get("staffLegacy")
	if l is Dictionary:
		l.erase(k)


## PWA: legacyStaffRate(k): il vecchio stipendio a giornata che vale fino a fine stagione (0 se non c'e').
static func vecchio_stipendio(sv: StatoCarriera, k: String) -> int:
	return _legacy_rate(sv, k)


## PWA: staffLeave(k).
static func leave(sv: StatoCarriera, k: String) -> bool:
	if not STAFF.has(k) or sv.staff_lv(k) == 0:
		return false
	var p: Variant = person(sv, k)
	_contract(sv, k, 0)
	(sv.d["stp"] as Dictionary).erase(k)
	if p != null:
		Notizie.news(sv, "Staff: %s lascia il club." % p["n"])
	return true


## PWA: staffMoodKey(). L'umore dello staff segue quello dello spogliatoio.
static func mood_key(sv: StatoCarriera) -> String:
	return "g" if sv.mor >= 60.0 else ("o" if sv.mor >= 40.0 else "s")


# ---- candidati e assunzioni ----

## PWA: stLook(key,age).
static func look(key: String, age: int) -> Dictionary:
	var l: Dictionary = Aspetto.make_look("staff|" + key, false)
	if age >= 55:
		l["hair"] = "#a9a9b0" if age >= 60 else "#4a4a52"
	return l


## PWA: stNew(k,rng,lv,ageMin,ageMax,withTr). Un candidato: nome, eta', aspetto, caratteristica e livello.
static func new_person(k: String, rng: Rng, lv: int, age_min: int, age_max: int, with_tr: bool) -> Dictionary:
	var a: int = age_min + int(floorf(rng.prossimo() * float(age_max - age_min + 1)))
	var gen: Dictionary = Dati.generazione()
	var nomi: Array = gen["nomi"]
	var cogn: Array = gen["cognomi"]
	var n: String = str(nomi[int(floorf(rng.prossimo() * nomi.size()))]) + " " + str(cogn[int(floorf(rng.prossimo() * cogn.size()))])
	var trs: Array = tr_di(k)
	var tr: String = ""
	if with_tr and not trs.is_empty() and rng.prossimo() < 0.75:
		tr = trs[int(floorf(rng.prossimo() * trs.size()))]
	return {"n": n, "a": a, "lk": look("%s|%s|%d" % [k, n, a], a), "tr": tr, "lv": lv}


## PWA: staffCands(k). Tre candidati, uno per livello.
static func cands(sv: StatoCarriera, k: String) -> Array:
	var cand: Dictionary = sv.d.get("cand", {})
	sv.d["cand"] = cand
	if not cand.has(k):
		var candn: Variant = sv.d.get("candN")
		var n: int = int(candn.get(k, 0)) if candn is Dictionary else 0
		var rng: Rng = Rng.new(Js.hash_str("%s|cand|%s|%d|%d" % [Js.stringa(sv.d.get("seed")), k, sv.season, n]))
		cand[k] = [new_person(k, rng, 1, 26, 35, true), new_person(k, rng, 2, 36, 48, true), new_person(k, rng, 3, 50, 62, true)]
	return cand[k]


## PWA: staffRenew(k). Cambia i candidati pagando.
static func renew(sv: StatoCarriera, k: String) -> bool:
	if not STAFF.has(k) or sv.cash < STAFF_RENEW:
		return false
	sv.cash -= STAFF_RENEW
	var candn: Dictionary = sv.d.get("candN", {})
	candn[k] = int(candn.get(k, 0)) + 1
	sv.d["candN"] = candn
	var cand: Variant = sv.d.get("cand")
	if cand is Dictionary:
		cand.erase(k)
	return true


## PWA: staffHireCost(k,lv). La firma dei profili piu' esperti costa di piu', senza cambiare lo stipendio.
static func hire_cost(sv: StatoCarriera, k: String, lv: int) -> int:
	return int(ceilf(float(annual(sv, k, lv)) * (1.0 + lv / 10.0)))


## PWA: staffHire(k,i). Assume il candidato i; ritorna il testo (vuoto se non si puo').
static func hire(sv: StatoCarriera, k: String, i: int) -> String:
	if not STAFF.has(k):
		return ""
	var lista: Array = cands(sv, k)
	if i < 0 or i >= lista.size():
		return ""
	var c: Dictionary = lista[i]
	var cost: int = hire_cost(sv, k, c["lv"])
	if sv.cash < cost:
		return ""
	var old: Variant = person(sv, k)
	sv.cash -= cost
	if not sv.d.has("stp"):
		sv.d["stp"] = {}
	if not sv.d.has("staff"):
		sv.d["staff"] = {}
	_contract(sv, k, c["lv"])
	sv.d["stp"][k] = {"n": c["n"], "a": c["a"], "lk": c["lk"], "tr": c["tr"], "hiredIn": sv.season}
	var cand: Variant = sv.d.get("cand")
	if cand is Dictionary:
		cand.erase(k)
	var txt: String = "%s è il nuovo %s (livello %d)%s." % [c["n"], str(STAFF[k]["n"]).to_lower(), c["lv"], (": %s lascia il club" % old["n"]) if old != null else ""]
	Notizie.news(sv, "Staff: " + txt)
	return txt


## PWA: staffYear(). A ogni nuova stagione: chi c'e' invecchia di un anno e i candidati si rinnovano.
static func year(sv: StatoCarriera) -> void:
	sv.d.erase("staffLegacy")
	sv.d.erase("staffMail")
	for k in STAFF_ORDINE:
		var p: Variant = person(sv, k)
		if p != null:
			p["a"] += 1
	sv.d["cand"] = {}


## PWA: staffInit(), per una carriera nuova: i contenitori e una persona per ogni ruolo gia' ricoperto.
static func init(sv: StatoCarriera) -> void:
	for c in ["stp", "cand", "candN"]:
		if not (sv.d.get(c) is Dictionary):
			sv.d[c] = {}
	sv.d["staffV"] = 1
	if sv.d.get("evt") is Dictionary and sv.d["evt"].get("id") == "staff":
		sv.d["evt"] = null
	for k in STAFF_ORDINE:
		var lv: int = sv.staff_lv(k)
		if lv < 1:
			sv.d["stp"].erase(k)
			continue
		if not sv.d["stp"].has(k):
			sv.d["stp"][k] = new_person(k, Rng.new(Js.hash_str("%s|stp|%s" % [Js.stringa(sv.d.get("seed")), k])), lv, 34, 52, true)
		else:
			var p: Dictionary = sv.d["stp"][k]
			p.erase("pot")
			p.erase("x")
			var tr: Variant = STAFF_TR.get(p.get("tr"))
			if tr == null or tr["r"] != k:
				p["tr"] = ""
