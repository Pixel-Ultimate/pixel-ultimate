class_name RoseMixed
extends RefCounted
## Le rose Mixed (solo app, non c'e' nella PWA): i giocatori veri delle liste del proprietario (Dati.mixed()), con il genere di ognuno.
## Una rosa Mixed ha almeno ROSA_MIN giocatori e almeno GENERE_MIN per genere, perche' in campo si gioca 4+3: chi non ci arriva
## si completa con giocatori inventati (gen) al livello della panchina del club, cosi' la forza della squadra resta quella delle liste.
## Stesso seme = stessa rosa.

const ROSA_MIN: int = 16
const GENERE_MIN: int = 7
const POOL_UOMINI: String = "generazione"   # nomi italiani maschili di GenerazioneRose
const POOL_DONNE: String = "IW"             # nomi italiani femminili delle rose Women


## La rosa di un club Mixed. `seed_str`: il seme del chiamante (carriera o «qm|club»).
static func rosa(club: String, seed_str: String, _stagione: int) -> Array:
	var b: Dictionary = FormatiLeghe.by()[club]
	var righe: Array = (Dati.mixed()["pl"][b["lk"]] as Dictionary).get(club, [])
	var out: Array = []
	var donne: int = 0
	for r in righe.slice(0, RosaLinee.SQ_MAX):
		var sur: String = r[0]
		var nm: String = r[1]
		var full: String = (nm + " " + sur).strip_edges()
		var eta: Array = [int(r[2]), true] if int(r[2]) > 0 else GiocatoriVeri.ln_age_of(full, 0, 0)
		var f: bool = int(r[5]) == 1
		var rng: Rng = Rng.new(Js.hash_str(seed_str + "|mixed|" + club + "|" + full))
		var extra: Dictionary = {"f": f}
		if not eta[1]:
			extra["ae"] = 1
		out.append(GiocatoriVeri.us_card(sur, nm, int(eta[0]), str(r[3]), float(r[4]), rng, extra))
		donne += 1 if f else 0
	_completa(out, donne, club, float(b["p"]), seed_str)
	return RoseLega.ln_roster_names(out)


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


static func _completa(out: Array, donne: int, club: String, forza: float, seed_str: String) -> void:
	var serve: Array[bool] = mancanti(out.size() - donne, donne)
	if serve.is_empty():
		return
	var rg: Rng = Rng.new(Js.hash_str(seed_str + "|mixed-riempi|" + club))
	var usati: Dictionary = {}
	for o in out:
		usati[str(o["label"])] = true
	var maschi: Dictionary = Dati.generazione()
	var femmine: Dictionary = Dati.leghe()["pool"][POOL_DONNE]
	var handler: int = out.filter(func(o: Dictionary) -> bool: return o["r"] == "H").size()
	for i in serve.size():
		var f: bool = serve[i]
		var nomi: Array = femmine["f"] if f else maschi["nomi"]
		var cognomi: Array = femmine["l"] if f else maschi["cognomi"]
		var nm: String
		var sur: String
		while true:
			nm = nomi[int(floorf(rg.prossimo() * nomi.size()))]
			sur = cognomi[int(floorf(rg.prossimo() * cognomi.size()))]
			if not usati.has(nm + " " + sur):
				break
		usati[nm + " " + sur] = true
		var ruolo: String = "H" if handler < 6 else ("D" if rg.prossimo() < 0.2 else "C")
		handler += 1 if ruolo == "H" else 0
		var eta: int = 19 + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 5.0)) + int(floorf(rg.prossimo() * 4.0))
		# il livello della panchina: sotto la forza del club, decrescente, come i riempitivi delle leghe europee
		var livello: float = clampf(forza - 4.0 - float(i) * 1.0 - rg.prossimo() * 3.0, 36.0, 95.0)
		var rng: Rng = Rng.new(Js.hash_str(seed_str + "|" + club + "|" + sur + nm))
		out.append(GiocatoriVeri.us_card(sur, nm, eta, ruolo, livello, rng, {"f": f, "gen": true}))
