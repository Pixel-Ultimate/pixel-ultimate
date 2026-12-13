class_name Forza
extends RefCounted
## La forza delle squadre in carriera. PWA: teamPow, teamLevel (30-carriera/04-rosa-linee.js); teamFormB, squadPower, squadLevel, myPow, matchPow, myLinesLevel, matchLevel, carDiff, carLen,
## PW_MY (30-carriera/10-partita-avvio.js); LINE_REF (10-sim/21-due-linee.js).

const PW_MY: float = 0.6   # unica taratura sulla potenza della tua squadra in partita (punti fissi G1-G6 della PWA)
const LINE_REF: float = 3.0
const MOR_ALTO: float = 70.0   # da qui il morale e' «alto»: allenamenti piu' produttivi, meno richieste di premi, imprevisti positivi
const CAR_DIFF: Dictionary = {
	"easy": {"name": "Facile", "n": 1, "ai": 0, "txt": "Allenamenti a ogni partita. Avversarie che scelgono in modo semplice."},
	"med": {"name": "Medio", "n": 1, "ai": 1, "txt": "Allenamenti a ogni partita. Avversarie che leggono i mismatch e si adattano un po’ al tuo gioco, con +2 a tutte le statistiche."},
	"hard": {"name": "Difficile", "n": 2, "ai": 2, "txt": "Allenamenti una volta ogni 2 partite. Avversarie che decidono, si posizionano e reagiscono meglio, con +4 a tutte le statistiche."},
	"xtr": {"name": "Estrema", "n": 3, "ai": 3, "txt": "Avversarie ancora più attente, con +6 a tutte le statistiche; la traiettoria del lancio si vede solo all’inizio."},
}
const CAR_DIFF_ORDINE: Array[String] = ["easy", "med", "hard", "xtr"]


static func _inj(p: Dictionary) -> bool:
	return int(p.get("inj", 0)) != 0


## PWA: carDiff(). {name, n, plus, ai}: ritmo degli allenamenti, vantaggio delle avversarie e livello dell'IA.
static func car_diff(sv: StatoCarriera) -> Dictionary:
	var k: String = str(sv.d.get("diff")) if sv.d.get("diff") else "easy"
	if not CAR_DIFF.has(k):
		k = "easy"
	var d: Dictionary = (CAR_DIFF[k] as Dictionary).duplicate()
	if RegolePwa.solo_pwa and k in ["med", "hard"]:
		d["n"] += 1
	d["plus"] = Punto.DIFF_PLUS[CAR_DIFF_ORDINE.find(k)]
	return d


## PWA: carLen(). Durata delle partite di carriera: 5, 7 o 9 punti.
static func car_len(sv: StatoCarriera) -> int:
	return Durata.len_ok(sv.int0("len"))


## PWA: teamFormB(). Bonus (o malus) di forma: intesa e morale.
static func team_form_b(sv: StatoCarriera) -> float:
	return clampf((sv.chem - 50.0) / 50.0 * 0.9 + (sv.mor - 50.0) / 50.0 * 0.6, -1.5, 1.5)


## Con il morale alto ci si impegna di piu' in allenamento: da 70 in su i punti guadagnati crescono fino al 15% in piu' (scelta dell'app, docs/DIFFERENZE-NOTE.md). Sotto 70 vale 1.
static func mor_allenamento(sv: StatoCarriera) -> float:
	if RegolePwa.solo_pwa:
		return 1.0
	return 1.0 + clampf((sv.mor - MOR_ALTO) / (100.0 - MOR_ALTO), 0.0, 1.0) * 0.15


## Piu' sali di difficolta' e piu' e' facile perdere affiatamento e difficile guadagnarlo (scelta dell'app, docs/DIFFERENZE-NOTE.md). Indice = Forza.car_diff(sv)["ai"].
const CHEM_GUADAGNO: Array = [1.0, 0.9, 0.8, 0.7]
const CHEM_PERDITA: Array = [1.0, 1.15, 1.3, 1.5]


## Cambia l'affiatamento di `delta` (positivo o negativo) tenendo conto della difficolta'. Con le regole della PWA (test di parita') il valore e' quello di prima.
static func cambia_chem(sv: StatoCarriera, delta: float) -> void:
	var f: float = 1.0
	if not RegolePwa.solo_pwa:
		var i: int = clampi(int(car_diff(sv)["ai"]), 0, 3)
		f = float((CHEM_GUADAGNO if delta > 0.0 else CHEM_PERDITA)[i])
	sv.chem = clampf(sv.chem + delta * f, 0.0, 100.0)


## Una sconfitta pesa sul gruppo anche quando il morale è già basso.
static func spogliatoio_dopo_partita(sv: StatoCarriera, vittoria: bool) -> void:
	var vecchie_regole: bool = RegolePwa.solo_pwa
	var delta: float = 6.0 if vittoria else (-5.0 if vecchie_regole else -8.0)
	var recupero: float = 0.1 if vittoria or vecchie_regole else 0.045
	sv.mor = clampf(sv.mor + delta + (60.0 - sv.mor) * recupero - EconomiaPartita.red_pen(sv), 0.0, 100.0)
	cambia_chem(sv, 0.5 if vecchie_regole else (1.5 if vittoria else -2.5))


## PWA: squadPower(). Potenza della tua squadra: tutta la rosa, senza penalita' di giornata.
static func squad_power(sv: StatoCarriera) -> float:
	return Potenza.power_of_vals(sv.squad.map(func(p: Dictionary) -> float: return Potenza.mean9(p)))


## PWA: squadLevel(). Livello dei tuoi 7 titolari (3 handler e 4 cutter).
static func squad_level(sv: StatoCarriera) -> float:
	var b: Array = Potenza.pick_seven(sv.squad, func(p: Dictionary) -> String: return Overall.role_r(p), Potenza.mean9)
	var t: float = 0.0
	for p in b:
		t += Potenza.mean9(p)
	return t / b.size()


static func _squadra(n: String) -> Variant:
	var team: Dictionary = Dati.italia()["team"]
	return team.get(n)


## PWA: teamPow(n). Potenza di una squadra (la tua, quella del computer o, senza rosa, la forza statica del club portata alla scala della potenza).
static func team_pow(sv: StatoCarriera, n: String) -> float:
	if n == sv.team:
		return squad_power(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	if rost.has(n) and not (rost[n] as Array).is_empty():
		return Potenza.roster_power(rost[n])
	var t: Variant = _squadra(n)
	return float(t["power"]) - Potenza.PW_LV if t != null else 50.0


## PWA: teamLevel(n). Livello dei 7 titolari: riferimento di crescita e mercato.
static func team_level(sv: StatoCarriera, n: String) -> float:
	if n == sv.team:
		return squad_level(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	if rost.has(n) and not (rost[n] as Array).is_empty():
		return Potenza.roster_level(rost[n])
	var t: Variant = _squadra(n)
	return float(t["power"]) if t != null else 50.0


## PWA: myPow(cond). Potenza di oggi della tua squadra nelle partite simulate: infortunati fuori, chi sta in due linee occupa due posti e rende DBL_PEN in meno,
## con cond chi e' scarico rende COND_PEN per ogni punto di condizione che manca.
static func my_pow(sv: StatoCarriera, cond: bool) -> float:
	var lo: Array = RosaLinee.match_line(sv, "lineO")
	var ld: Array = RosaLinee.match_line(sv, "lineD")
	if lo.is_empty() or ld.is_empty():
		return squad_power(sv)
	var v: Array = []
	for i in sv.squad.size():
		var p: Dictionary = sv.squad[i]
		if _inj(p):
			continue
		var n: int = (1 if lo.has(i) else 0) + (1 if ld.has(i) else 0)
		var hang: float = float(p["hang"]) if p.get("hang") else 0.0
		var x: float = Potenza.mean9(p) * (1.0 - hang) - (RoseSim.DBL_PEN if n == 2 else 0.0)
		if cond:
			x -= RoseSim.COND_PEN * (100.0 - (100.0 if p.get("cond") == null else float(p["cond"])))
		for k in maxi(1, n):
			v.append(x)
	return Potenza.power_of_vals(v) + PW_MY


## PWA: matchPow(n).
static func match_pow(sv: StatoCarriera, n: String) -> float:
	return my_pow(sv, false) if n == sv.team else team_pow(sv, n)


## PWA: myLinesLevel(). Livello in partita della tua squadra (le due linee scelte, riportate alla scala dei 7 titolari): serve solo al freno di crescita.
static func my_lines_level(sv: StatoCarriera) -> float:
	var lo: Array = RosaLinee.match_line(sv, "lineO")
	var ld: Array = RosaLinee.match_line(sv, "lineD")
	if lo.is_empty() or ld.is_empty():
		return squad_level(sv)
	var media: Callable = func(l: Array) -> float:
		var t: float = 0.0
		for id in l:
			t += Potenza.mean9(sv.squad[id]) - (RoseSim.DBL_PEN if lo.has(id) and ld.has(id) else 0.0)
		return t / l.size()
	return (media.call(lo) + media.call(ld)) / 2.0 + LINE_REF


## PWA: matchLevel(n).
static func match_level(sv: StatoCarriera, n: String) -> float:
	return my_lines_level(sv) if n == sv.team else team_level(sv, n)
