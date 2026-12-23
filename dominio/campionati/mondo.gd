class_name Mondo
extends RefCounted
## Il mondo dei club: a quale lega appartiene ogni club, il suo prestigio, quali club si possono incontrare e le loro rose. Le squadre femminili stanno in un mondo a parte.
## PWA: clubLega, lgNow, lgName, lnPlayable, lnLvl, clubLvl, allClubs, foreignClubs, foreignRoster (35-usa/05-lega-incrociata.js); isWomenClub, lnWomen, lnWomenNow (37-leghe/07-women.js);
## usStarTaken, lnStarTaken, mkClubLv (30-carriera/06-mercato-internazionali.js, 33-mercato-veri.js). `sv.lk` e' la lega della carriera: assente (o «IT») per l'Italia.

static var _ln_lvl: Dictionary = {}


## PWA: usLeague(lk). Solo app: anche «UM», USA Mixed, che gioca nel formato USA.
static func us_league(lk: String) -> bool:
	return lk == "US" or lk == "UW" or lk == "UM"


## PWA: isUS().
static func is_us(sv: StatoCarriera) -> bool:
	return us_league(str(sv.d.get("lk", "")))


## PWA: isLN().
static func is_ln(sv: StatoCarriera) -> bool:
	var lk: String = str(sv.d.get("lk", ""))
	return lk != "" and FormatiLeghe.esiste(lk)


## PWA: lnWomen(lk).
static func lega_donne(lk: String) -> bool:
	return lk == "UW" or ((Dati.leghe()["def"] as Dictionary).has(lk) and FormatiLeghe.donne(lk))


## PWA: lnWomenNow().
static func donne_ora(sv: StatoCarriera) -> bool:
	var lk: String = str(sv.d.get("lk", ""))
	return lk != "" and lega_donne(lk)


## Solo app: la lega e' Mixed (USA Mixed o una lega Mixed del formato europeo).
static func lega_mixed(lk: String) -> bool:
	return lk == "UM" or (FormatiLeghe.esiste(lk) and FormatiLeghe.mixed(lk))


## Solo app: la carriera e' in una lega Mixed.
static func mixed_ora(sv: StatoCarriera) -> bool:
	var lk: String = str(sv.d.get("lk", ""))
	return lk != "" and lega_mixed(lk)


## Solo app: il club gioca nel Mixed.
static func club_mixed(n: String) -> bool:
	return lega_mixed(club_lega(n))


## PWA: isWomenClub(n).
static func club_donne(n: String) -> bool:
	if Dati.usa()["w_rosters"].has(n):
		return true
	var b: Variant = FormatiLeghe.by().get(n)
	return b != null and lega_donne(b["lk"])


## PWA: clubLega(n). La lega di un club: «US», «UW», «UM» (solo app), la sigla di una lega europea o «IT».
static func club_lega(n: String) -> String:
	var t: Variant = ClubUsa.team().get(n)
	if t != null:
		return "US" if t["series"] == "U" else str(t["series"])
	var b: Variant = FormatiLeghe.by().get(n)
	return b["lk"] if b != null else "IT"


## PWA: lgNow().
static func lg_now(sv: StatoCarriera) -> String:
	if is_us(sv) or is_ln(sv):
		return str(sv.d["lk"])
	return "IT"


## PWA: lgName(lk).
static func lg_name(lk: String) -> String:
	if us_league(lk):
		return StagioneUsa.league_name(lk)
	return "campionato " + str(FormatiLeghe.def(lk)["de"]) if FormatiLeghe.esiste(lk) else "campionato italiano"


## PWA: lnPlayable(n). Il club sta in uno dei livelli giocabili della sua lega.
static func ln_playable(n: String) -> bool:
	var b: Dictionary = FormatiLeghe.by()[n]
	for tr in FormatiLeghe.def(b["lk"])["tiers"]:
		if tr["id"] == b["t"]:
			return true
	return false


## PWA: lnClubs(lk). I club giocabili di una lega europea, nell'ordine dei dati.
static func ln_clubs(lk: String) -> Array:
	var out: Array = []
	for r in FormatiLeghe.cl(lk):
		var t: String = FormatiLeghe.initial_tier(lk, str(r[1]))
		for tr in FormatiLeghe.def(lk)["tiers"]:
			if tr["id"] == t:
				out.append(r[0])
				break
	return out


## PWA: lnLvl(n). La posizione del club nella forza dei club del suo paese (tutti i livelli), da 1 (il piu' forte) a 0.
static func ln_lvl(n: String) -> float:
	if _ln_lvl.is_empty():
		var by: Dictionary = FormatiLeghe.by()
		for lk in FormatiLeghe.ids() + FormatiLeghe.ids_mixed():
			var all: Array = Js.ordina_stabile(ln_clubs(lk), func(a: String, b: String) -> float: return float(by[b]["p"]) - float(by[a]["p"]))
			for i in all.size():
				_ln_lvl[all[i]] = 1.0 - float(i) / float(maxi(1, all.size() - 1))
	return float(_ln_lvl.get(n, 0.0))


## PWA: clubLvl(n). 0..1: quanto e' prestigioso il club nella sua lega.
static func club_lvl(n: String) -> float:
	var us: Variant = ClubUsa.team().get(n)
	if us != null:
		return 1.0 - float(int(us["rank"]) - 1) / float(ClubUsa.clubs(club_lega(n)).size() - 1)
	if FormatiLeghe.by().has(n):
		return ln_lvl(n)
	var t: Variant = Dati.italia()["team"].get(n)
	return 1.0 - float(int(t["rank"]) - 1) / 45.0 if t != null else 0.5


## PWA: mkClubLv(n). Il livello di un club di un altro campionato (per cercare all'estero giocatori dell'Overall giusto).
static func club_lv(n: String) -> float:
	var us: Variant = ClubUsa.team().get(n)
	if us != null:
		return float(us["power"])
	var b: Variant = FormatiLeghe.by().get(n)
	if b != null:
		return float(b["p"])
	var t: Variant = Dati.italia()["team"].get(n)
	return float(t["power"]) if t != null else 60.0


## PWA: allClubs(). Ogni club da cui si puo' partire e da cui si puo' comprare: le squadre femminili stanno in un mondo a parte.
static func all_clubs(sv: StatoCarriera) -> Array:
	var out: Array = []
	if mixed_ora(sv):   # solo app: il Mixed e' un mondo a parte, come le squadre femminili
		for lk in FormatiLeghe.ids_mixed():
			out.append_array(ln_clubs(lk))
		out.append_array(ClubUsa.m_names())
		return out
	if donne_ora(sv):
		out.append_array(ClubUsa.w_names())
		for n in FormatiLeghe.names():
			if club_donne(n) and ln_playable(n):
				out.append(n)
		return out
	var it: Dictionary = Dati.italia()
	for s in ["A", "B", "C"]:
		for n in it["serie"][s]:
			if it["real"].has(n):
				out.append(n)
	out.append_array(ClubUsa.names())
	for n in FormatiLeghe.names():
		if ln_playable(n) and not club_donne(n):
			out.append(n)
	return out


## PWA: foreignClubs(). I club di tutte le altre leghe.
static func foreign_clubs(sv: StatoCarriera) -> Array:
	var me: String = lg_now(sv)
	return all_clubs(sv).filter(func(n: String) -> bool: return club_lega(n) != me and n != sv.team)


## PWA: foreignRoster(n,seed). La rosa di un club di un'altra lega.
static func foreign_roster(n: String, seed_str: String, stagione: int) -> Array:
	if ClubUsa.team().has(n):
		return RoseUsa.us_roster(n, seed_str, {}, stagione)
	if FormatiLeghe.by().has(n):
		return RoseLega.ln_roster(n, seed_str, {}, stagione)
	return Italia.rosa_reale(n, seed_str + "|" + n, 9)


## PWA: qRoster(n). La rosa di un club in Partita veloce e nel Torneo, con il seme «qm|club»: i club italiani con una rosa vera la
## completano fino a `minimo` giocatori. `stagione`: SV.season, 1 fuori dalla carriera. Sta nel dominio perché la usano sia le
## schermate sia la preparazione dei calcoli nelle build (CalcoliPronti).
static func q_roster(nome: String, minimo: int, stagione: int) -> Array:
	if ClubUsa.team().has(nome) or FormatiLeghe.by().has(nome):
		return foreign_roster(nome, "qm|" + nome, stagione)
	var real: Dictionary = Dati.italia()["real"]
	if real.has(nome):
		return Italia.rosa_reale(nome, "qm|" + nome, minimo)
	return GenerazioneRose.make_roster(float(Dati.italia()["team"][nome]["power"]), "qm|" + nome)


## PWA: LEAGUES[].roster(n). La rosa con cui un club comincia: quella che si vede scegliendo la squadra e con cui parte la carriera.
static func rosa_anteprima(nome: String, stagione: int = 1) -> Array:
	if ClubUsa.team().has(nome):
		return RoseUsa.us_roster(nome, "preview|" + nome, {}, stagione)
	if FormatiLeghe.by().has(nome):
		return RoseLega.ln_roster(nome, "preview|" + nome, {}, stagione)
	return Italia.rosa_anteprima(nome)


## PWA: qPower(n), con i decimali: LA forza mostrata di un club fuori da una carriera in corso (Partita veloce, Torneo, scelta della squadra).
## Nell'app e' sempre Potenza.roster_power della rosa di partenza, cosi' lo stesso club ha lo stesso numero in ogni schermata; in carriera la stessa formula usa la rosa di oggi
## (Forza.team_pow) e, per i club che la carriera non simula, RicambioEstero.forza. La forza dichiarata nei dati serve solo a costruire le rose e non si mostra mai.
static func q_power(nome: String, stagione: int) -> float:
	if not RegolePwa.solo_pwa:
		return Potenza.roster_power(rosa_anteprima(nome, stagione))
	return Potenza.roster_power(q_roster(nome, 7, stagione))


## PWA: usStarTaken(r). Nelle carriere USA la stella gioca gia' in un club e non compare piu' sul mercato.
static func us_star_taken(sv: StatoCarriera, r: Array) -> bool:
	return is_us(sv) and Dati.usa()["star_club"].has(str(r[0]) + "|" + str(r[1]))


## PWA: lnStarTaken(r).
static func ln_star_taken(sv: StatoCarriera, r: Array) -> bool:
	if not is_ln(sv):
		return false
	var c: Variant = Dati.leghe()["star_club"].get(str(r[0]) + "|" + str(r[1]))
	return c != null and FormatiLeghe.by().has(c) and FormatiLeghe.by()[c]["lk"] == sv.d.get("lk")
