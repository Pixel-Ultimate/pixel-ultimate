class_name Tifosi
extends RefCounted
## Tifosi, umore e motivazioni del mercato. PWA: fansOf, fansBump, fansSeason, starsOf, moodKey, teamMoodKey (30-carriera/20-tifosi-umore.js); MOT, motAssign, motMul, mkReprice (30-carriera/18-motivazioni.js).
## Le parti con le faccine e le stelle disegnate (moodFace, starsHTML) sono interfaccia; motBlock e fitOf arrivano con il mercato (dipendono da cmpTarget e dall'identita' di squadra).

const MOT: Dictionary = {
	"min": ["Vuole giocare", "firma solo se sarebbe titolare nel suo ruolo"],
	"amb": ["Ambizioso", "non scende in Serie C; a un club di Serie A costa il 10% in meno"],
	"ric": ["Ingaggio alto", "costa il 20% in più"],
	"pro": ["Cerca un progetto", "sconto del 15% con Vivaio o Campo di allenamento almeno al livello 2"],
}


## PWA: fansOf(). I tifosi (0-100); nelle carriere senza il campo partono dalla reputazione.
static func fans_of(sv: StatoCarriera) -> float:
	var v: Variant = sv.d.get("fans")
	return clampf(float(v) if v != null else sv.rep, 0.0, 100.0)


## PWA: fansBump(win,extra). Dopo una partita: le Tribune li fanno salire di piu' dopo una vittoria e scendere di meno dopo una sconfitta.
static func fans_bump(sv: StatoCarriera, win: bool, extra: float = 0.0) -> void:
	var st: float = float(sv.fac_lv("stad"))
	var f: float = fans_of(sv)
	var d: float = (2.6 + 0.25 * st if win else minf(-0.4, -3.2 + 0.25 * st)) + extra + (50.0 - f) * 0.02
	sv.d["fans"] = clampf(f + d, 0.0, 100.0)


## PWA: fansSeason(rank,nsr,sr). A fine stagione: scudetto, promozione, retrocessione (le serie si confrontano come testi: «A» < «B» < «C»).
static func fans_season(sv: StatoCarriera, rank: int, nsr: String, sr: String) -> void:
	var d: float = 0.0
	if sr == "A" and rank == 1:
		d += 6.0
	if nsr < sr:
		d += 5.0
	elif nsr > sr:
		d -= 7.0
	sv.d["fans"] = clampf(fans_of(sv) + d, 0.0, 100.0)


## PWA: starsOf(ovr). Da mezza a cinque stelle.
static func stars_of(ovr: float) -> float:
	return Js.arrotonda(clampf((ovr - 36.0) / 12.0, 0.5, 5.0) * 2.0) / 2.0


## PWA: moodKey(p). L'umore di un giocatore: g contento, o cosi' cosi', s deluso, a arrabbiato.
static func mood_key(sv: StatoCarriera, p: Dictionary) -> String:
	var m: int = int(p.get("mood", 0))
	if m == 2:
		return "a"
	if m == 1:
		return "s"
	if int(p.get("idle", 0)) >= 3 or sv.mor < 40.0:
		return "o"
	return "g"


## PWA: teamMoodKey(). L'umore della squadra.
static func team_mood_key(sv: StatoCarriera) -> String:
	return "g" if sv.mor >= 70.0 else ("o" if sv.mor >= 45.0 else ("s" if sv.mor >= 25.0 else "a"))


## PWA: motAssign(m,R). Assegna la motivazione a un giocatore del mercato (m: {star, from, kind}); R e' un Callable che restituisce un numero in [0,1).
static func mot_assign(m: Dictionary, R: Callable) -> void:
	var u: float = R.call()
	var cat: String = "int" if m.get("star") else ("sale" if m.get("from") else ("you" if m.get("kind") == "Giovane promessa" else "free"))
	var mot: String
	if cat == "int":
		mot = "amb" if u < 0.5 else ("ric" if u < 0.75 else "")
	elif cat == "sale":
		mot = "min" if u < 0.35 else ("amb" if u < 0.5 else ("ric" if u < 0.6 else ""))
	elif cat == "free":
		mot = "min" if u < 0.4 else ("ric" if u < 0.55 else "")
	else:
		mot = "pro" if u < 0.4 else ""
	m["mot"] = mot


## PWA: motMul(m). Moltiplicatore del prezzo secondo la motivazione.
static func mot_mul(sv: StatoCarriera, m: Dictionary) -> float:
	var mot: String = str(m.get("mot", ""))
	if mot == "ric":
		return 1.2
	if mot == "amb" and sv.sr == "A":
		return 0.9
	if mot == "pro" and (sv.fac_lv("viv") >= 2 or sv.fac_lv("camp") >= 2):
		return 0.85
	return 1.0


## PWA: mkReprice(). I prezzi seguono le condizioni del momento: si ricalcolano dal prezzo base.
static func mk_reprice(sv: StatoCarriera) -> void:
	for m in sv.d.get("market", []):
		if m.get("base") == null:
			m["base"] = m["price"]
		m["price"] = int(Js.arrotonda(float(m["base"]) * mot_mul(sv, m)))
