class_name RoseDonne
extends RefCounted
## Le rose femminili. PWA: uwRoster, UW_SURNAMES (35-usa/02-roster-women.js); womenRoster (37-leghe/07-women.js). Sono leghe come le altre, con una regola in piu': le squadre femminili giocano solo tra loro.
## Stessa scheda delle altre leghe (usCard): eta' e profilo sono stabili anche cambiando modalita'.


## PWA: uwRoster(club,seed). La rosa di un club USA Women.
static func uw_roster(club: String, seed_str: String, _stagione: int) -> Array:
	var usa: Dictionary = Dati.usa()
	var roster: Array = []
	for r in usa["w_rosters"][club]:
		var name: String = r[0]
		var role: String = r[1]
		var overall: int = r[2]
		var age: int = r[3]
		var cognome: Variant = usa["w_surnames"].get(name)
		var sur: String
		var nm: String
		if cognome != null:
			sur = cognome
			nm = name.substr(0, name.length() - str(cognome).length() - 1)
		else:
			var sn: Array = RoseUsa.ff_split(name)
			sur = sn[0]
			nm = sn[1]
		var rng: Rng = Rng.new(Js.hash_str(seed_str + "|" + club + "|" + Identita.seme(name)))
		roster.append(GiocatoriVeri.us_card(sur, nm, absi(age), role, float(overall), rng, {"f": true, "ae": 1} if age < 0 else {"f": true}))
	RevisioneOvr.applica_tornei(club, roster)
	return SostituzioniAtleti.rosa(club, RoseLega.ln_roster_names(roster))


## PWA: womenRoster(club,seedStr). La rosa di un club di una lega europea femminile.
static func women_roster(club: String, seed_str: String, _stagione: int) -> Array:
	var leghe: Dictionary = Dati.leghe()
	var league: String = FormatiLeghe.by()[club]["lk"]
	var out: Array = []
	if league != "IW":
		for r in leghe["pl"][league][club]:
			var name: String = r[0]
			var role: String = r[1]
			var level: int = r[2]
			var generated: Variant = r[3] if r.size() > 3 else null
			var hi: int = int(r[4]) if r.size() > 4 and r[4] != null else 0
			var split: int = name.find(" ")
			var nm: String = name.substr(0, split)
			var sur: String = name.substr(split + 1)
			var rng: Rng = Rng.new(Js.hash_str(seed_str + "|women|" + club + "|" + Identita.seme(name)))
			var ag: Array = GiocatoriVeri.ln_age_of(name, 0, hi)
			var extra: Dictionary = {"f": true, "gen": Js.vero(generated)}
			if not ag[1]:
				extra["ae"] = 1
			out.append(GiocatoriVeri.us_card(sur, nm, ag[0], role, float(level), rng, extra))
		RevisioneOvr.applica_tornei(club, out)
		return SostituzioniAtleti.rosa(club, RoseLega.ln_roster_names(out))
	for r in (leghe["pl"]["IW"][club] as Array).slice(0, RosaLinee.SQ_MAX):
		var sur2: String = r[0]
		var nm2: String = r[1]
		var age: int = int(r[2])
		var hi2: int = int(r[3]) if r[3] != null else 0
		var role2: String = r[4]
		var level2: int = r[5]
		var name2: String = nm2 + " " + sur2
		var rng2: Rng = Rng.new(Js.hash_str(seed_str + "|women|" + club + "|" + Identita.seme(name2)))
		var ya: Array = [-age, false] if age < 0 else GiocatoriVeri.ln_age_of(name2, age, hi2)
		out.append(GiocatoriVeri.us_card(sur2, nm2, ya[0], role2, float(level2), rng2, {"f": true} if ya[1] else {"f": true, "ae": 1}))
	RevisioneOvr.applica_tornei(club, out)
	return SostituzioniAtleti.rosa(club, RoseLega.ln_roster_names(out))
