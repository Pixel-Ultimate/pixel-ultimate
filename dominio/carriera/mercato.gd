class_name Mercato
extends RefCounted
## Il mercato del giocatore. PWA: starLimit (09-vita-giocatori.js); mkMine, mkClubPool, mkTake, mkTakeR, mkAbroadClubs, mkAbroad (33-mercato-veri.js); buildMarket, canSign, signPlayer, scoutPlayer
## (06-mercato-internazionali.js); wouldStart, motBlock, fitOf (18-motivazioni.js); scoutCost (11-carriera-dinamica.js).
## Tutti i giocatori vengono da rose che esistono: dalle altre squadre del tuo campionato (chi compri lascia la sua squadra), svincolati veri, giocatori veri dei club degli altri campionati e
## stelle internazionali (STARS). Inventati restano solo i ragazzi del vivaio e del provino. `collega` mette i ganci del contesto (`mercato`, `estero`).

const MARKET_N: int = 15   # giocatori sul mercato
const MK_PRICE: Dictionary = {"club": 1.2, "est": 1.15, "fa": 1.0}   # prezzo rispetto al valore: cartellino di un club, trasferimento dall'estero, svincolato
const SCOUT_COST: int = 4   # parte fissa del costo di un'osservazione
# Solo app (docs/DIFFERENZE-NOTE.md): ogni tanto tra i giovani compare un ragazzo inventato, un po' piu' pronto e con piu' margine dei giovani veri.
const PORTATA_MIN: int = 3   # solo app: almeno tanti giocatori che il mercato mette alla tua portata (che puoi davvero firmare adesso)
const PORTATA_SOTTO: float = 2.0   # ...e mai troppo forti: almeno tanti punti sotto il livello dei tuoi titolari, cosi' servono a completare la rosa, non a rubare la scena
const PORTATA_SCELTA: int = 8   # si sorteggia tra i firmabili piu' forti entro quel limite (non sempre gli stessi)
const GEN_GIOVANE_P: float = 0.3   # probabilita' a ogni mercato (il mercato si rifa' qualche volta a stagione)
const GEN_GIOVANE_SOPRA: float = 3.0   # punti sopra il giovane vero piu' pronto
const GEN_GIOVANE_POT: Array[float] = [4.0, 14.0]   # scarto del potenziale dal riferimento: da «buono» a «talento»


## Ganci del contesto: il mercato del giocatore (buildMarket) e la ricerca all'estero (mkAbroad) che usa anche il mercato del computer.
static func collega(ctx: ContestoCarriera) -> void:
	ctx.mercato = Callable(Mercato, "build_market")
	ctx.estero = Callable(Mercato, "mk_abroad")


## PWA: starLimit(r). I giocatori internazionali piu' forti restano in attivita' piu' a lungo.
static func star_limit(r: Array) -> int:
	return maxi(int(r[2]) + 2, 37 + int(Js.arrotonda(float(int(r[4]) - 76) / 4.0)))


## PWA: mkMine(). I giocatori gia' in rosa (nome completo).
static func mk_mine(sv: StatoCarriera) -> Dictionary:
	var d: Dictionary = {}
	for p in sv.squad:
		d[p["full"]] = true
	return d


## PWA: mkClubPool(). I giocatori delle altre squadre del tuo campionato che si possono comprare ({o, n, v}): non i migliori di ogni club (le rivali dirette non cedono i titolari).
static func mk_club_pool(sv: StatoCarriera) -> Array:
	var mine: Dictionary = mk_mine(sv)
	var out: Array = []
	var riv: Array = sv.d.get("mem", {}).get(sv.sr, [])
	var rost: Dictionary = sv.d.get("rost", {})
	for n in rost:
		var ro: Variant = rost[n]
		if n == sv.team or ro == null or (ro as Array).size() <= 12:
			continue
		var ord: Array = Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, CampionatoIA.MK_KEEP_RIV if riv.has(n) else CampionatoIA.MK_KEEP)
		for o in ro:
			var top: bool = false
			for t in ord:
				if is_same(t, o):
					top = true
					break
			if not top and int(o.get("ret", 0)) != 1 and int(o.get("inj", 0)) == 0 and not mine.has(o.get("full")):
				out.append({"o": o, "n": n, "v": Overall.ovr_x(o)})
	return out


## PWA: mkTake(pool,t,R,f,tol,k). Uno a caso tra i k piu' vicini all'Overall t (filtro f facoltativo), tolto dall'elenco; null se nessuno e' entro tol punti.
static func mk_take(pool: Array, t: float, R: Rng, f: Callable, tol: float, k: int) -> Variant:
	var c: Array = []
	for i in pool.size():
		var x: Dictionary = pool[i]
		if f.is_valid() and not f.call(x):
			continue
		var d: float = absf(x["v"] - t)
		if d <= (tol if tol != 0.0 else 8.0):
			c.append([d, i])
	if c.is_empty():
		return null
	c = Js.ordina_stabile(c, func(a: Array, b: Array) -> float: return a[0] - b[0])
	var s: Array = c.slice(0, k if k != 0 else 5)
	var i2: int = s[int(floorf(R.prossimo() * s.size()))][1]
	var x2: Dictionary = pool[i2]
	pool.remove_at(i2)
	return x2


## PWA: mkTakeR. Prima i giocatori veri; quelli nati nel gioco (i giovani entrati nelle rose negli anni) solo se nessun vero ha l'Overall giusto.
static func mk_take_r(pool: Array, t: float, R: Rng, f: Callable, tol: float, k: int = 0) -> Variant:
	var primo: Variant = mk_take(pool, t, R, func(x: Dictionary) -> bool: return not x["o"].get("gen") and (not f.is_valid() or f.call(x)), tol, k)
	if primo != null:
		return primo
	return mk_take(pool, t, R, f, tol, k)


## PWA: mkAbroadClubs(t). Club di altre leghe (stesso mondo: maschile o femminile) di livello vicino a t.
static func mk_abroad_clubs(sv: StatoCarriera, t: float) -> Array:
	var lk: String = Mondo.lg_now(sv)
	return Mondo.all_clubs(sv).filter(func(n: String) -> bool: return Mondo.club_lega(n) != lk and absf(Mondo.club_lv(n) - t) <= 7.0)


## PWA: mkAbroad(t,R,skip). Un giocatore vero di un club straniero, con l'Overall vicino a t: le eta' della rosa sono quelle del 2026, poi passano gli anni della carriera. Ritorna {o, club} o null.
static func mk_abroad(sv: StatoCarriera, t: float, R: Rng, skip: Variant) -> Variant:
	var cl: Array = mk_abroad_clubs(sv, t)
	var ab: Array = sv.d.get("abroad", [])
	var mine: Dictionary = mk_mine(sv)
	var tries: int = 0
	while tries < 4 and not cl.is_empty():
		tries += 1
		var n: String = cl.pop_at(int(floorf(R.prossimo() * cl.size())))
		var ro: Array = RicambioEstero.rosa(sv, n, Mondo.foreign_roster(n, Js.stringa(sv.d.get("seed")) + "|est|" + n, sv.season))   # in app e' gia' alla stagione di adesso
		var ord: Array = Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, CampionatoIA.MK_KEEP)
		var pool: Array = []
		for o in ro:
			var top: bool = false
			for q in ord:
				if is_same(q, o):
					top = true
					break
			if (o.get("gen") and not o.has("nato")) or top or ab.has(o["full"]) or mine.has(o["full"]) or (skip != null and skip.has(o["full"])):
				continue
			pool.append({"o": o, "n": n, "v": Overall.ovr_x(o)})
		var x: Variant = mk_take(pool, t, R, Callable(), 6.0, 3)
		if x == null:
			continue
		var o2: Dictionary = x["o"]
		var rg: Rng = Rng.new(Js.hash_str(Js.stringa(sv.d.get("seed")) + "|estage|" + Identita.seme(str(o2["full"]))))
		if RegolePwa.solo_pwa:
			for y in range(1, sv.season):
				Progressione.age_player(rg, o2)
		if int(o2["age"]) > CampionatoIA.MK_FA_AGE:
			continue
		o2["sk"] = int(o2.get("sk", 0))
		o2["cond"] = 100
		o2["car"] = null
		return {"o": o2, "club": n}
	return null


## PWA: buildMarket(). 15 giocatori veri di livello vicino al tuo: giovani promesse dei club del tuo campionato, in vendita da club alla tua portata, dall'estero (stelle e giocatori dei club stranieri),
## svincolati veri, il resto dalle altre squadre del tuo campionato. I campioni restano rari: le stelle solo se alla portata del tuo livello.
static func build_market(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var lv: float = Forza.squad_level(sv)
	sv.d["mkN"] = sv.int0("mkN") + 1
	var sd: String = "%s|mk|%d|%d" % [Js.stringa(sv.d.get("seed")), sv.season, sv.int0("mkN")]
	var R: Rng = Rng.new(Js.hash_str(sd))
	var out: Array = []
	var viv: int = sv.fac_lv("viv")
	var nY: int = 4 + mini(viv, 2)
	var nSale: int = 3
	var women: bool = Mondo.donne_ora(sv)
	var nAb: int = 3 + (1 if (sv.rep >= 70.0 and R.prossimo() < 0.4) else 0)
	var nStar: int = 0 if women else mini(nAb, 1 + (1 if sv.rep >= 40.0 else 0))
	var nFree: int = 3
	var ry: float = Potenziali.pot_ref(sv, "mkt")
	var la: float = Potenziali.pot_ref(sv, "adult")
	var ready_bonus: int = mini(3, viv)
	var pool: Array = mk_club_pool(sv)
	var aggiungi: Callable = func(x: Dictionary, kind: String) -> void:
		if not x["o"].has("sk"):
			x["o"]["sk"] = 0
		out.append({"o": x["o"], "kind": kind, "from": x["n"]})
	# giovani: i ragazzi delle rose attorno al livello dei giovani della tua serie
	for i in nY:
		var x: Variant = mk_take_r(pool, ry - 8.0 + R.prossimo() * 5.0 + float(ready_bonus), R, func(y: Dictionary) -> bool: return int(y["o"]["age"]) <= CampionatoIA.MK_YOUNG, 9.0)
		if x != null:
			aggiungi.call(x, "Giovane promessa")
	if not RegolePwa.solo_pwa:
		var gen: Variant = giovane_generato(sv, sd, ry + float(ready_bonus))
		if gen != null:
			out.append({"o": gen, "kind": "Giovane promessa", "from": null})
	# in vendita: club alla tua portata, giocatori fino a 9 punti sopra il tuo livello
	# Uno degli slot è dedicato a un rinforzo mirato. Il prezzo, i contratti,
	# le motivazioni e le tutele dei titolari delle rivali restano invariati.
	var obiettivo: float = Economia.limite_progetto(sv)
	if obiettivo > lv + 3.0:
		var adatto: Callable = func(y: Dictionary) -> bool:
			return y["v"] <= obiettivo and y["v"] > lv + 2.0 and int(y["o"]["age"]) <= 29
		var rinforzo: Variant = mk_take_r(pool, obiettivo - 0.5, R, adatto, 4.0, 4)
		if rinforzo != null:
			aggiungi.call(rinforzo, "In vendita")
			nSale -= 1
	for i in nSale:
		var x2: Variant = mk_take_r(pool, lv - 4.0 + R.prossimo() * 12.0, R, func(y: Dictionary) -> bool: return int(y["o"]["age"]) > CampionatoIA.MK_YOUNG and y["v"] <= lv + 9.0, 8.0)
		if x2 != null:
			aggiungi.call(x2, "In vendita")
	# internazionali: le stelle vere (niente giocatori troppo anziani o troppo deboli), poi giocatori dei club stranieri
	var have: Dictionary = mk_mine(sv)
	var ab: Array = sv.d.get("abroad", [])
	var spool: Array = RevisioneOvr.stelle_mercato().filter(func(r: Array) -> bool:
		var nome: String = str(r[0]) + " " + str(r[1])
		return not have.has(nome) and not ab.has(nome) and not Mondo.us_star_taken(sv, r) and not Mondo.ln_star_taken(sv, r) and float(r[4]) <= lv + 10.0 + (3.0 if sv.rep >= 60.0 else 0.0) and int(r[4]) >= 78 \
				and GiocatoriVeri.us_age_of(r[0], r[1], int(r[2]))[0] + maxi(0, sv.season - 1) <= mini(37, star_limit(r)))
	spool = Js.ordina_stabile(spool, func(a: Array, b: Array) -> float: return absf(float(a[4]) - (lv + 5.0)) - absf(float(b[4]) - (lv + 5.0))).slice(0, 14)
	var i: int = 0
	while i < nStar and not spool.is_empty():
		var r: Array = spool.pop_at(int(floorf(R.prossimo() * spool.size())))
		var o: Dictionary = GiocatoriVeri.star_player(r, Rng.new(Js.hash_str(Js.stringa(sv.d.get("seed")) + "|star|" + str(r[0]) + str(r[1]))), sv.season)
		out.append({"o": o, "kind": "Stella internazionale" if Overall.ovr(o) >= 86 else "Giocatore internazionale", "from": null, "nat": r[5], "star": true})
		i += 1
	var seen: Dictionary = {}
	for m in out:
		seen[m["o"]["full"]] = true
	while out.filter(func(m: Dictionary) -> bool: return m.get("star") or m.get("fc")).size() < nAb:
		var x3: Variant = mk_abroad(sv, la - 3.0 + R.prossimo() * 9.0, R, seen)
		if x3 == null:
			break
		seen[x3["o"]["full"]] = true
		var lega: String = Mondo.lg_name(Mondo.club_lega(x3["club"]))
		if lega.begins_with("campionato "):
			lega = lega.substr(11)
		out.append({"o": x3["o"], "kind": "Giocatore internazionale", "from": null, "fc": x3["club"], "nat": x3["club"] + " · " + lega})
	# svincolati veri: chi le squadre hanno lasciato libero, attorno al livello degli adulti
	var fa: Array = []
	for o in sv.d.get("fa", []):
		if not have.has(o["full"]):
			fa.append({"o": o, "n": null, "v": Overall.ovr_x(o)})
	for k in nFree:
		var x4: Variant = mk_take_r(fa, la - 5.0 + R.prossimo() * 9.0, R, Callable(), 6.0)
		if x4 == null:
			break
		if not x4["o"].has("sk"):
			x4["o"]["sk"] = 0
		out.append({"o": x4["o"], "kind": "Svincolato", "from": null, "fa": true})
	# il resto dalle squadre del tuo campionato, attorno al livello degli adulti (se non basta, da tutte le rose)
	var j: int = 0
	while out.size() < MARKET_N and j < MARKET_N * 3:
		var x5: Variant = mk_take_r(pool, la - 5.0 + R.prossimo() * 9.0, R, func(y: Dictionary) -> bool: return int(y["o"]["age"]) > CampionatoIA.MK_YOUNG, 8.0 if j < MARKET_N else 40.0)
		if x5 != null:
			aggiungi.call(x5, "In vendita")
		j += 1
	var Rf: Callable = func() -> float: return R.prossimo()
	for m in out:
		var molt: float = float(MK_PRICE["club"]) if Js.vero(m.get("from")) else (float(MK_PRICE["est"]) if (m.get("star") or m.get("fc")) else float(MK_PRICE["fa"]))
		m["price"] = int(Js.arrotonda(float(Economia.price_of(m["o"])) * molt))
		m["base"] = m["price"]
		Tifosi.mot_assign(m, Rf)
	sv.d["market"] = out
	Tifosi.mk_reprice(sv)   # motivazioni e prezzi che ne dipendono
	if not RegolePwa.solo_pwa:
		alla_portata(sv, out, pool, fa, sd, lv)


## Solo app: se il mercato ha meno di PORTATA_MIN giocatori firmabili adesso (all'inizio, in Serie A, in Serie B o nei club ricchi di reputazione ma poveri di cassa, era sempre cosi'),
## aggiunge svincolati e giocatori dei club che puoi davvero firmare (prezzo, reputazione, motivazioni) e che stanno almeno PORTATA_SOTTO punti sotto il livello dei titolari: tra i piu' forti
## di questi (PORTATA_SCELTA) ne sorteggia quanti ne servono. Estrae con un generatore suo (dal seme del mercato): le estrazioni del resto del mercato non cambiano. Ritorna quanti ne ha aggiunti.
static func alla_portata(sv: StatoCarriera, out: Array, pool: Array, fa: Array, sd: String, lv: float) -> int:
	var servono: int = PORTATA_MIN - out.filter(func(m: Dictionary) -> bool: return can_sign(sv, m) == "").size()
	if servono <= 0:
		return 0
	var R: Rng = Rng.new(Js.hash_str(sd + "|portata"))
	var Rf: Callable = func() -> float: return R.prossimo()
	var visti: Dictionary = {}
	for m in out:
		visti[m["o"]["full"]] = true
	var cap: float = Economia.rep_cap(sv)
	var cand: Array = []
	for x in fa + pool:
		if x["v"] <= lv - PORTATA_SOTTO and float(Overall.ovr(x["o"])) <= cap and not visti.has(x["o"]["full"]):
			cand.append(x)
	cand = Js.ordina_stabile(cand, func(a: Dictionary, b: Dictionary) -> float: return float(b["v"]) - float(a["v"]))   # i piu' forti per primi
	var firmabili: Array = []
	for x in cand:
		if firmabili.size() >= PORTATA_SCELTA:
			break
		var da_club: bool = x["n"] != null
		var m: Dictionary = {"o": x["o"], "kind": "In vendita" if da_club else "Svincolato", "from": x["n"]}
		if not da_club:
			m["fa"] = true
		var senza_sk: bool = not m["o"].has("sk")
		if senza_sk:
			m["o"]["sk"] = 0   # serve al prezzo; se poi non lo si sceglie si toglie, cosi' le rose delle altre squadre non cambiano
		m["base"] = int(Js.arrotonda(float(Economia.price_of(m["o"])) * float(MK_PRICE["club"] if da_club else MK_PRICE["fa"])))
		Tifosi.mot_assign(m, Rf)
		m["price"] = int(Js.arrotonda(float(m["base"]) * Tifosi.mot_mul(sv, m)))
		if can_sign(sv, m) == "":
			m["senza_sk"] = senza_sk
			firmabili.append(m)
		elif senza_sk:
			m["o"].erase("sk")
	var aggiunti: int = 0
	while aggiunti < servono and not firmabili.is_empty():
		var scelto: Dictionary = firmabili.pop_at(int(floorf(R.prossimo() * float(firmabili.size()))))
		scelto.erase("senza_sk")
		out.append(scelto)
		aggiunti += 1
	for m in firmabili:   # i firmabili non scelti tornano com'erano
		if bool(m["senza_sk"]):
			m["o"].erase("sk")
	return aggiunti


## Solo app: il giovane inventato del mercato, o null. Usa un generatore suo (dal seme del mercato), cosi' le estrazioni del resto del mercato non cambiano.
## ry e' il riferimento dei giovani della serie: i veri arrivano fino a ry - 3, questo parte da li' e sale di GEN_GIOVANE_SOPRA.
static func giovane_generato(sv: StatoCarriera, sd: String, ry: float) -> Variant:
	var R: Rng = Rng.new(Js.hash_str(sd + "|gen"))
	if R.prossimo() >= GEN_GIOVANE_P:
		return null
	var livello: float = ry - 3.0 + GEN_GIOVANE_SOPRA + R.prossimo() * 2.0
	var eta: int = 17 + int(floorf(R.prossimo() * 3.0))
	var pot: float = ry + GEN_GIOVANE_POT[0] + R.prossimo() * (GEN_GIOVANE_POT[1] - GEN_GIOVANE_POT[0])
	var o: Dictionary = GiocatoriGenerati.prospetto(sv, sv.team, livello, eta, sd + "|gen|o", Potenziali.pot_b(pot))
	return o


## PWA: wouldStart(o). Sarebbe titolare nel suo ruolo.
static func would_start(sv: StatoCarriera, o: Dictionary) -> bool:
	var t: Variant = ProgressioneClub.cmp_target(sv, o)
	return t == null or Overall.ovr_x(o) >= Overall.ovr_x(t)


## PWA: motBlock(m). Perche' non firma (stringa vuota = nessun ostacolo).
static func mot_block(sv: StatoCarriera, m: Dictionary) -> String:
	if m.get("mot") == "min" and not would_start(sv, m["o"]):
		return "Vuole un posto da titolare"
	if m.get("mot") == "amb" and sv.sr == "C":
		return "Non scende in Serie C"
	return ""


## PWA: canSign(m). Perche' non si puo' comprare (stringa vuota = si puo').
static func can_sign(sv: StatoCarriera, m: Dictionary) -> String:
	if sv.cash < 0:
		return "Fondi insufficienti"
	if sv.squad.size() >= RosaLinee.SQ_MAX:
		return "Rosa al completo (%d)" % RosaLinee.SQ_MAX
	if sv.cash < int(m["price"]):
		return "Fondi insufficienti"
	if Overall.ovr(m["o"]) > Economia.rep_cap(sv):
		return "Non interessato: serve più reputazione"
	return mot_block(sv, m)


## PWA: fitOf(o). Compatibilita' tattica con il gioco della tua squadra (lungo o corto): 1 adatto, 0 neutro, -1 poco adatto.
static func fit_of(sv: StatoCarriera, o: Dictionary) -> int:
	var top: Array = Potenza.pick_seven(sv.squad, func(p: Dictionary) -> String: return p["role"], Potenza.mean9)
	if top.size() < 7:
		return 0
	var idn: Dictionary = Punto.team_identity(sv.team, top)
	if absf(idn["deep"]) <= 0.3:
		return 0
	var s: Dictionary = o["s"]
	var lng: float = float(s["spa"] - s["lan"]) / 10.0 if Overall.pos_of(o) == "H" else float((s["vel"] + s["sal"]) - (s["agi"] + s["sca"])) / 14.0
	if absf(lng) < 0.35:
		return 0
	return 1 if signf(lng) == signf(idn["deep"]) else -1


## PWA: signPlayer(i). Compra il giocatore i del mercato: lascia il suo club (che ne prende uno giovane al suo posto), entra in rosa con l'affiatamento che cala un po'.
static func sign_player(sv: StatoCarriera, ctx: ContestoCarriera, i: int) -> bool:
	var market: Array = sv.d.get("market", [])
	if i < 0 or i >= market.size() or can_sign(sv, market[i]) != "":
		return false
	var m: Dictionary = market[i]
	sv.d["cash"] = sv.cash - int(m["price"])
	market.remove_at(i)
	var fa: Variant = sv.d.get("fa")
	if m.get("fa") and fa is Array:
		for k in fa.size():
			if is_same(fa[k], m["o"]) or fa[k]["full"] == m["o"]["full"]:
				fa.remove_at(k)
				break
	if m.get("star") or m.get("fc"):
		CampionatoIA.abroad_add(sv, m["o"])
	var rost: Dictionary = sv.d.get("rost", {})
	if Js.vero(m.get("from")) and rost.has(m["from"]):
		var ro: Array = rost[m["from"]]
		for k in ro.size():
			if is_same(ro[k], m["o"]) or (Js.vero(ro[k].get("full")) and ro[k]["full"] == m["o"].get("full")):
				ro.remove_at(k)
				break
		if ro.size() < 14:
			var lv0: float = Potenza.roster_power(ro)
			var R: Callable = func() -> float: return ctx.rng.prossimo()
			var eta: int = 17 + int(floorf(ctx.rng.prossimo() * 4.0))
			var seme: String = "%s|rep|%s|%d|%d" % [Js.stringa(sv.d.get("seed")), m["from"], sv.season, ro.size()]
			var pb: float = Potenziali.pot_b(Potenziali.pot_draw("mkt", lv0, R, 0.0)["p"])
			ro.append(GiocatoriGenerati.prospetto(sv, str(m["from"]), lv0 - 8.0, eta, seme, pb))
	var o: Dictionary = (m["o"] as Dictionary).duplicate(true)
	o["sk"] = maxi(1, int(o.get("sk", 0)))
	o["cond"] = 100
	o["car"] = null
	var lO: Array = sv.d.get("lineO", [])
	var lD: Array = sv.d.get("lineD", [])
	var scheda: Dictionary = AvvioCarriera.da_voce_roster(o)   # setSquad: dalla voce di rosa (n, r...) alla scheda della carriera (name, role...)
	GiocatoriGenerati.aggiungi_a_rosa(sv, scheda)
	sv.d["lineO"] = lO
	sv.d["lineD"] = lD
	RosaLinee.fix_lines(sv)
	var nuovo: Dictionary = sv.squad[sv.squad.size() - 1]
	Forza.cambia_chem(sv, -(4.0 - 2.0 * float(fit_of(sv, nuovo))))
	Notizie.news(sv, "Acquistato %s (%s, %d) per %d crediti%s." % [o.get("label"), Overall.POS_NAME[Overall.pos_of(o)], Overall.ovr(o), int(m["price"]), (" da " + str(m["from"])) if Js.vero(m.get("from")) else ((" da " + str(m["fc"])) if m.get("fc") else "")])
	return true


## PWA: scoutCost(x). Il costo di un'osservazione: parte fissa e valore del giocatore, meno col vivaio.
static func scout_cost(sv: StatoCarriera, x: Variant) -> int:
	return maxi(2, int(Js.arrotonda((float(SCOUT_COST) + 0.08 * (float(Economia.price_of(x)) if x != null else 0.0)) * (1.0 - 0.15 * float(sv.fac_lv("viv"))))))


## PWA: scoutPlayer(x). Osserva un giocatore (fino a 3 volte): ne rivela di piu'.
static func scout_player(sv: StatoCarriera, x: Variant) -> bool:
	if x == null or int(x.get("sk", 0)) >= 3 or sv.cash < scout_cost(sv, x):
		return false
	sv.d["cash"] = sv.cash - scout_cost(sv, x)
	x["sk"] = int(x.get("sk", 0)) + 1
	return true
