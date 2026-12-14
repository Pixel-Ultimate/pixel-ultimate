class_name GiocatoriGenerati
extends RefCounted
## I giocatori inventati (vivaio, provini, rincalzi) e i giovani che entrano in rosa. PWA: genPlayer (30-carriera/04-rosa-linee.js), boostYoung, youthFromAcademy (30-carriera/11-carriera-dinamica.js).
## Solo i campionati maschili italiani (lnWomenNow() e' falso): i nomi sono quelli di Dati.generazione(). Nel Mixed (solo app) meta' sono ragazze.


## PWA: genPlayer(level,age,seedStr,potB). potB < 0 = non dato (potenziale = livello + 5..24).
static func gen_player(level: float, age: int, seed_str: String, pot_b: float = -1.0, lk: String = "") -> Dictionary:
	var rng: Rng = Rng.new(Js.hash_str(seed_str))
	var R: Callable = func(a: float, b: float) -> float: return a + rng.prossimo() * (b - a)
	var g: Dictionary = Dati.generazione()
	var nomi: Array = g["nomi"]
	var cogn: Array = g["cognomi"]
	if Mondo.us_league(lk):   # i nomi dei giocatori inventati seguono il paese della lega
		nomi = Dati.usa()["w_fn"] if lk == "UW" else Dati.usa()["fn"]
		cogn = Dati.usa()["ln"]
	elif lk != "" and (Dati.leghe()["pool"] as Dictionary).has(lk):
		nomi = Dati.leghe()["pool"][lk]["f"]
		cogn = Dati.leghe()["pool"][lk]["l"]
	var donna: bool = lk != "" and Mondo.lega_donne(lk)
	if Mondo.lega_mixed(lk):   # Mixed (solo app): ragazzi e ragazze a meta', decisi dal seme senza aggiungere estrazioni
		donna = Js.hash_str(seed_str + "|f") % 2 == 0
		if donna and lk == "UM":   # USA Mixed: nomi femminili americani
			nomi = Dati.usa()["w_fn"]
		elif donna:
			nomi = Dati.leghe()["pool"]["IW"]["f"]
			cogn = Dati.leghe()["pool"]["IW"]["l"]
	var nm: String = nomi[int(floorf(rng.prossimo() * nomi.size()))]
	var sur: String = cogn[int(floorf(rng.prossimo() * cogn.size()))]
	var full: String = "%s %s %s%d" % [sur, nm, char(65 + Js.hash_str(seed_str) % 26), Js.hash_str(seed_str + "x") % 90 + 10]
	var role: String = "H" if rng.prossimo() < 0.45 else "C"
	var d: float = 0.5 if role == "H" else -0.5
	var pb0: float = (level + R.call(5.0, 24.0)) if pot_b < 0.0 else pot_b
	var pb: float = 90.0 + (pb0 - 90.0) * 0.45 if pb0 > 90.0 else pb0
	var tg: Callable = func(x: float) -> int: return int(clampf(Js.arrotonda(pb + x + R.call(-4.0, 4.0)), 45.0, 99.0))
	var tl: int = tg.call(4.0 * d)
	var tf: int = tg.call(-4.0 * d)
	var tv: int = tg.call(0.0)
	var scarti: Dictionary = {}
	for k in Overall.KEYS:
		scarti[k] = 9.0 * d if k in ["lan", "buc", "spa"] else (3.0 * d if k == "vis" else -7.0 * d)
	# Il profilo di ruolo specializza il giovane. Il livello richiesto è
	# il centro della distribuzione prima di rumore, arrotondamento e tetti.
	var base: float = level if RegolePwa.solo_pwa else level - Overall.valuta(scarti, role)
	var st: Dictionary = {}
	for k in Overall.KEYS:
		var gr: String = "L" if (k == "lan" or k == "buc" or k == "spa") else ("V" if k == "vis" else "F")
		var tal: int = tl if gr == "L" else (tv if gr == "V" else tf)
		st[k] = int(clampf(Js.arrotonda(base + scarti[k] + R.call(-5.0, 5.0)), 25.0, Progressione.cap_val(full, k, float(tal))))
	return {"n": nm, "label": nm + " " + sur, "full": full, "sur": sur, "r": role, "age": age, "tl": tl, "tf": tf, "tv": tv, "s": st, "gen": true, "f": donna, "trait": Tratti.trait_for(full, st, role), "dev": Tratti.dev_of(full), "sk": 0, "cond": 100, "car": null}


## Il generatore storico stabilisce gli attributi, il bacino stabilisce i nuovi tetti.
static func prospetto(sv: StatoCarriera, club: String, livello: float, eta: int, seme: String, pot_b: float) -> Dictionary:
	var p: Dictionary = gen_player(livello, eta, seme, pot_b, str(sv.d.get("lk", "")))
	if not RegolePwa.solo_pwa:
		ProfiliPotenziale.assegna(p, ProfiliPotenziale.riferimento(sv, club), seme)
	return p


## PWA: boostYoung(maxAge,n). +1 in n statistiche a caso (sotto il proprio massimo) ai giocatori fino a maxAge. Ritorna quanti ne hanno guadagnato.
static func boost_young(sv: StatoCarriera, ctx: ContestoCarriera, max_age: int, n: int) -> int:
	var c: int = 0
	for p in sv.squad:
		if p["age"] > max_age:
			continue
		var sotto: Array = Overall.KEYS.filter(func(k: String) -> bool: return p["s"][k] < Progressione.cap_x(p, k))
		var ks: Array = Js.ordina_v8(sotto, func(_a: String, _b: String) -> float: return ctx.rng.prossimo() - 0.5).slice(0, n)
		for k in ks:
			p["s"][k] += 1
		if not ks.is_empty():
			c += 1
	return c


## setSquad(squadData().concat([o])): il nuovo giocatore entra in rosa (gli altri si normalizzano come in setSquad) e si ricalcolano i nomi mostrati.
static func aggiungi_a_rosa(sv: StatoCarriera, o: Dictionary) -> void:
	for p in sv.squad:
		RosaLinee.normalizza_scheda(p)
	# setSquad fa di ogni voce di rosa (n, r...) una scheda completa (name, role, talento, aspetto...): vale anche per i ragazzi del vivaio e dei provini
	var nuovo: Dictionary = o.duplicate(true) if o.has("role") else AvvioCarriera.da_voce_roster(o.duplicate(true))
	nuovo["cond"] = 100
	Contratti.firma(nuovo)
	RosaLinee.normalizza_scheda(nuovo)
	sv.d["squad"] = sv.squad + [nuovo]
	RosaLinee.apply_surnames(sv)


## PWA: youthFromAcademy(tag,bonus). Un ragazzo cresciuto in casa (vivaio o provino): entra in rosa se c'e' posto. Ritorna il giocatore o null.
static func youth_from_academy(sv: StatoCarriera, ctx: ContestoCarriera, tag: String, bonus: float = 0.0) -> Variant:
	if sv.squad.size() >= 28:
		return null
	var kind: String = "prov" if tag == "prov" else "viv"
	var ref: float = Potenziali.pot_ref(sv, kind)
	var R: Callable = func() -> float: return ctx.rng.prossimo()
	var d: Dictionary = Potenziali.pot_draw(kind, ref, R, float(sv.fac_lv("viv")) if kind == "viv" else 0.0)
	var livello: float = ref - 13.0 + ctx.rng.prossimo() * 6.0 + bonus
	var eta: int = 16 + int(floorf(ctx.rng.prossimo() * 3.0))
	var seme: String = "%s|%s|%d|%d|%d" % [Js.stringa(sv.d.get("seed")), tag, sv.season, sv.round, sv.squad.size()]
	var o: Dictionary = prospetto(sv, sv.team, livello, eta, seme, Potenziali.pot_b(d["p"]))
	o["sk"] = 1
	aggiungi_a_rosa(sv, o)
	RosaLinee.fix_lines(sv)
	return sv.squad[sv.squad.size() - 1]
