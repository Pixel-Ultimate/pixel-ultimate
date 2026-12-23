class_name RoseMixed
extends RefCounted
## Le rose Mixed (solo app, non c'e' nella PWA): i giocatori veri delle liste del proprietario (Dati.mixed()), con il genere di ognuno.
## Una rosa Mixed ha almeno ROSA_MIN giocatori e almeno GENERE_MIN per genere, perche' in campo si gioca 4+3: chi non ci arriva
## si completa con giocatori inventati (gen). Dove le liste danno i «posti» (club USA con pochi nomi noti) gli inventati hanno il ruolo e
## l'Overall di quei posti, cosi' la squadra ha la forza delle liste; gli altri sono al livello della panchina del club.
## I nomi inventati seguono il paese della lega. Stesso seme = stessa rosa.

const ROSA_MIN: int = 16
const GENERE_MIN: int = 7
const POOL_DONNE: String = "IW"             # nomi italiani femminili delle rose Women


## La rosa di un club Mixed. `seed_str`: il seme del chiamante (carriera o «qm|club»).
static func rosa(club: String, seed_str: String, _stagione: int) -> Array:
	var lk: String = Mondo.club_lega(club)   # «UM» (formato USA) o una lega Mixed del formato europeo
	var righe: Array = (Dati.mixed()["pl"][lk] as Dictionary).get(club, [])
	var out: Array = []
	var donne: int = 0
	for r in righe.slice(0, RosaLinee.SQ_MAX):
		var sur: String = r[0]
		var nm: String = r[1]
		var full: String = (nm + " " + sur).strip_edges()
		var eta: Array = [int(r[2]), true] if int(r[2]) > 0 else GiocatoriVeri.ln_age_of(full, 0, 0)
		var f: bool = int(r[5]) == 1
		var rng: Rng = Rng.new(Js.hash_str(seed_str + "|mixed|" + club + "|" + Identita.seme(full)))
		var extra: Dictionary = {"f": f}
		if not eta[1]:
			extra["ae"] = 1
		out.append(GiocatoriVeri.us_card(sur, nm, int(eta[0]), str(r[3]), float(r[4]), rng, extra))
		donne += 1 if f else 0
	var posti: Array = (Dati.mixed().get("posti", {}) as Dictionary).get(club, [])
	var rg: Rng = Rng.new(Js.hash_str(seed_str + "|mixed-riempi|" + club))
	var usati: Dictionary = {}
	for o in out:
		usati[str(o["label"])] = true
	for i in mini(posti.size(), RosaLinee.SQ_MAX - out.size()):
		var f2: bool = donne <= out.size() - donne   # il posto va al genere che ne ha meno
		out.append(_inventato(lk, club, f2, str(posti[i][0]), float(posti[i][1]), rg, usati, seed_str))
		donne += 1 if f2 else 0
	_completa(out, donne, lk, club, Mondo.club_lv(club), seed_str, rg, usati)
	return SostituzioniAtleti.rosa(club, RoseLega.ln_roster_names(out))


## Quanti giocatori inventati servono, e di che genere: prima i minimi per genere, poi la rosa minima alternando.
static func mancanti(uomini: int, donne: int) -> Array[bool]:
	var out: Array[bool] = []
	for i in maxi(0, GENERE_MIN - donne):
		out.append(true)
	for i in maxi(0, GENERE_MIN - uomini):
		out.append(false)
	var totale: int = uomini + donne + out.size()
	var f: bool = donne <= uomini
	while totale < ROSA_MIN:
		out.append(f)
		f = not f
		totale += 1
	return out


static func _completa(out: Array, donne: int, lk: String, club: String, forza: float, seed_str: String, rg: Rng, usati: Dictionary) -> void:
	var serve: Array[bool] = mancanti(out.size() - donne, donne)
	var handler: int = out.filter(func(o: Dictionary) -> bool: return o["r"] == "H").size()
	for i in serve.size():
		var ruolo: String = "H" if handler < 6 else ("D" if rg.prossimo() < 0.2 else "C")
		handler += 1 if ruolo == "H" else 0
		# il livello della panchina: sotto la forza del club, decrescente, come i riempitivi delle leghe europee
		var livello: float = clampf(forza - 4.0 - float(i) * 1.0 - rg.prossimo() * 3.0, 36.0, 95.0)
		out.append(_inventato(lk, club, serve[i], ruolo, livello, rg, usati, seed_str))


## I nomi per gli inventati: [nomi, cognomi] del paese della lega e del genere.
static func _nomi(lk: String, f: bool) -> Array:
	if lk == "UM":
		var u: Dictionary = Dati.usa()
		return [u["w_fn"] if f else u["fn"], u["ln"]]
	var femmine: Dictionary = Dati.leghe()["pool"][POOL_DONNE]
	var maschi: Dictionary = Dati.generazione()
	return [femmine["f"], femmine["l"]] if f else [maschi["nomi"], maschi["cognomi"]]


## Un giocatore inventato (gen) di ruolo e livello dati, con un nome non ancora usato nella rosa.
static func _inventato(lk: String, club: String, f: bool, ruolo: String, livello: float, rg: Rng, usati: Dictionary, seed_str: String) -> Dictionary:
	var pool: Array = _nomi(lk, f)
	var nm: String
	var sur: String
	while true:
		nm = pool[0][int(floorf(rg.prossimo() * (pool[0] as Array).size()))]
		sur = pool[1][int(floorf(rg.prossimo() * (pool[1] as Array).size()))]
		if not usati.has(nm + " " + sur):
			break
	usati[nm + " " + sur] = true
	var eta: int = 19 + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 4.0))
	var rng: Rng = Rng.new(Js.hash_str(seed_str + "|" + club + "|" + Identita.seme(sur + nm)))
	return GiocatoriVeri.us_card(sur, nm, eta, ruolo, clampf(livello, 36.0, 99.0), rng, {"f": f, "gen": true})
