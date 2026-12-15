class_name Potenziali
extends RefCounted
## Il potenziale dei giovani e il freno alla crescita. PWA: POT_BANDS, POT_VIV, seriesPow, potRef, adultPot, potDraw, POT_OFF, potB, potNews, srGrowK, LEAD_K, carGrowK (30-carriera/29-potenziali.js);
## euTier, euTop (qui solo per l'Italia).
## euTop: il massimo delle forze delle serie piu' alte dei campionati che mandano squadre in Europa (Italia, Belgio, Francia, Germania, Regno Unito; per i campionati femminili, quelli Women).

const EU_GAP: float = 8.0   # nel mercato di queste serie la media non scende sotto il livello europeo meno 8
const POT_OFF: float = 1.1
const LEAD_K: float = 0.08
# Solo nell'app (docs/DIFFERENZE-NOTE.md): la resa degli allenamenti di ogni giocatore secondo quanto gioca e il livello della sua serie.
const IMPIEGO_BASE: float = 0.4   # chi non entra mai in linea rende in allenamento il 40% di un titolare
const IMPIEGO_PRIMA: float = 3.0   # quante partite «vale» l'impiego della stagione prima, a inizio stagione
# [peso %, da, a] = scarto del potenziale dal riferimento: delusione, nella media, buono, talento, fenomeno
const POT_BANDS: Dictionary = {
	"mkt": [[14, -9, -3], [44, -3, 4], [28, 4, 10], [11, 10, 16], [3, 16, 24]],
	"prov": [[6, -8, -3], [67, -3, 4], [22, 4, 9], [4.5, 9, 15], [0.5, 15, 22]],
}
const POT_VIV: Array[float] = [-1.4, -1.6, 1.6, 1.0, 0.4]


## PWA: euTier(). Serie piu' alta di un campionato che manda squadre in Europa (per ora solo la Serie A italiana).
static func eu_tier(sv: StatoCarriera) -> bool:
	if Mondo.is_ln(sv):
		return Js.vero(FormatiLeghe.def(str(sv.d["lk"])).get("eu")) and sv.d.get("ln") is Dictionary and StagioneLega.tiers(sv)[0]["id"] == sv.d["ln"]["tier"]
	return sv.d.get("lk") == null and sv.d.get("us") == null and sv.sr == "A"


static var _eu_top_c: Dictionary = {}


## PWA: euTop(). La forza massima tra le serie piu' alte dei campionati che mandano squadre in Europa (per i campionati femminili, tra quelli Women).
static func eu_top(sv: StatoCarriera) -> float:
	var women: bool = Mondo.donne_ora(sv)
	var key: String = "women" if women else "open"
	if _eu_top_c.has(key):
		return _eu_top_c[key]
	var best: float = -INF
	var team: Dictionary = Dati.italia()["team"]
	var serie_a: Array = Dati.italia()["serie"]["A"]
	for lk in Eucf.eu_leagues("IW" if women else "IT"):
		if lk == "IT":
			for n in serie_a:
				best = maxf(best, float(team[n]["power"]))
		else:
			var top_id: String = FormatiLeghe.def(lk)["tiers"][0]["id"]
			for r in FormatiLeghe.club_rows(lk):
				if r[1] == top_id:
					best = maxf(best, float(FormatiLeghe.by()[r[0]]["p"]))
	_eu_top_c[key] = best
	return best


## PWA: seriesPow(). Livello medio delle altre squadre della tua divisione.
static func series_pow(sv: StatoCarriera) -> float:
	var mem: Dictionary = sv.d.get("mem", {})
	var ns: Array = []
	for n in mem.get(sv.sr, []):
		if n != sv.team:
			ns.append(n)
	if ns.is_empty():
		return Forza.squad_level(sv)
	var t: float = 0.0
	for n in ns:
		t += Forza.team_level(sv, n)
	return t / ns.size()


## PWA: potRef(kind). Il riferimento del potenziale: il livello della serie conta piu' della tua squadra.
static func pot_ref(sv: StatoCarriera, kind: String) -> float:
	var S: float = series_pow(sv)
	if kind != "prov" and eu_tier(sv):
		S = maxf(S, eu_top(sv) - EU_GAP)
	var T: float = Forza.squad_level(sv)
	var rp: float = 0.0 if kind == "adult" else clampf((float(int(sv.rep)) - 50.0) * 0.04, -2.0, 2.0)
	if kind == "prov":
		return S
	var wT: float = 0.4 if kind == "viv" else (0.2 if kind == "adult" else 0.3)
	return (S + wT * (T - S) if T <= S else S + 0.4 * (T - S)) + rp


## PWA: potB(P). Da potenziale voluto a base dei talenti di genPlayer (che sopra 90 li comprime).
static func pot_b(P: float) -> float:
	var b: float = P - POT_OFF
	return 90.0 + (b - 90.0) / 0.45 if b > 90.0 else b


## PWA: adultPot(l0,age,R). Adulto del mercato: livello l0, potenziale con il margine dell'eta'.
static func adult_pot(l0: float, age: int, R: Callable) -> float:
	return pot_b(l0 + 1.5 + maxf(0.0, RoseVere.real_gap(age, R.call())))


## PWA: potDraw(kind,ref,R,viv). Ritorna {p, band}: il potenziale estratto e la fascia.
static func pot_draw(kind: String, ref: float, R: Callable, viv: float = 0.0) -> Dictionary:
	var B: Array = POT_BANDS["prov" if kind == "prov" else "mkt"]
	var w: Array = []
	for i in B.size():
		w.append(maxf(0.2, float(B[i][0]) + (0.0 if kind == "prov" else viv * POT_VIV[i])))
	var t: float = 0.0
	for x in w:
		t += x
	var r: float = float(R.call()) * t
	var i: int = 0
	while i < w.size() - 1:
		r -= w[i]
		if r <= 0.0:
			break
		i += 1
	return {"p": clampf(ref + B[i][1] + float(R.call()) * (B[i][2] - B[i][1]), 45.0, 99.0), "band": i}


## PWA: potNews(). Dopo l'estate: le sorprese dei tuoi diventano notizie; quelle delle altre squadre restano silenziose.
static func pot_news(sv: StatoCarriera) -> void:
	for p in sv.squad:
		if not p.get("pvx"):
			continue
		var testo: String
		if p["pvx"] < 0:
			Notizie.alert_add(sv, "dec", "%s (%d anni) sembra essersi fermat%s: il suo potenziale è più basso di quanto si pensava." % [Notizie.pname(p), p["age"], Notizie.oa(p)], {"full": p["full"]})
		else:
			Notizie.alert_add(sv, "up", "%s (%d anni) ha sorpreso tutti: il suo potenziale è più alto di quanto si pensava." % [Notizie.pname(p), p["age"]], {"full": p["full"]})
		p.erase("pvx")
	var rost: Dictionary = sv.d.get("rost", {})
	for n in rost:
		for o in rost[n]:
			if o != null and o.get("pvx"):
				o.erase("pvx")


## PWA: srGrowK(sr). Crescita secondo la serie: piu' facile in basso, via via piu' dura.
static func sr_grow_k(sr: String) -> float:
	return clampf(1.35 - (float(Economia.SR_K.get(sr, 1.0)) - 1.0) * 0.7, 0.9, 1.35)


## PWA: carGrowK(). Freno alla crescita di chi domina la propria divisione; calcolato una volta a giornata (cache nel contesto, come la `cgk` della PWA).
static func car_grow_k(sv: StatoCarriera, ctx: ContestoCarriera) -> float:
	if sv.team == "" or not RegolePwa.solo_pwa:
		return 1.0
	var key: String = "%s|%d|%s|%d" % [sv.team, sv.season, sv.sr, sv.int0("played")]
	if ctx.cgk["key"] == key:
		return ctx.cgk["v"]
	var k: float = sr_grow_k(sv.sr)
	var mem: Dictionary = sv.d.get("mem", {})
	var ns: Array = []
	for n in mem.get(sv.sr, []):
		if n != sv.team:
			ns.append(n)
	var lead: float = 0.0
	if not ns.is_empty():
		var mx: float = eu_top(sv) if eu_tier(sv) else 0.0
		for n in ns:
			mx = maxf(mx, Forza.match_level(sv, n))
		lead = Forza.match_level(sv, sv.team) - mx
	var europe: float = clampf(1.0 - LEAD_K * lead, 0.5, 1.0) if lead > 0.0 else 1.0
	# Nei Nationals Open il riferimento europeo lascia crescere anche chi ha gia' un ampio margine in patria: con le gare aggiuntive il freno nazionale conta sopra quattro punti di vantaggio effettivo.
	var domestic: float = 1.0
	if sv.d.get("lk") == "UK" and not ns.is_empty():
		var best: float = -INF
		for n in ns:
			best = maxf(best, Forza.team_pow(sv, n))
		var gap: float = Forza.squad_power(sv) - best
		domestic = clampf(1.0 - 0.16 * maxf(0.0, gap - 4.0), 0.45, 1.0)
	ctx.cgk = {"key": key, "v": k * minf(europe, domestic)}
	return ctx.cgk["v"]


## Solo nell'app. Quanto gioca un giocatore, da 0 (mai in linea) a 1 (sempre): le partite giocate in questa stagione, con all'inizio il peso
## dell'impiego della stagione prima (0,5 per chi non ha storia), cosi' una seduta d'estate o un esordio non decidono da soli.
static func impiego(sv: StatoCarriera, p: Dictionary) -> float:
	var c: Variant = p.get("car")
	var prima: float = 0.5
	var giocate: float = 0.0
	if c is Dictionary:
		var ls: Variant = c.get("ls")
		if ls is Dictionary:
			prima = clampf(float(ls.get("mp", 0)) / float(maxi(1, Stagione.regular_games(sv))), 0.0, 1.0)
		giocate = float(c["ss"]["mp"]) if c.get("ss") is Dictionary else 0.0
	var squadra: float = float(sv.int0("sgp") + sv.int0("seu"))
	return clampf((minf(giocate, squadra) + IMPIEGO_PRIMA * prima) / (squadra + IMPIEGO_PRIMA), 0.0, 1.0)


## Solo nell'app. Il livello della serie (series_pow), calcolato una volta a giornata come car_grow_k.
static func livello_serie(sv: StatoCarriera, ctx: ContestoCarriera) -> float:
	var key: String = "%s|%d|%s|%d" % [sv.team, sv.season, sv.sr, sv.int0("played")]
	if ctx.serie_k["key"] != key:
		ctx.serie_k = {"key": key, "v": series_pow(sv)}
	return ctx.serie_k["v"]


## Solo nell'app: prende il posto di car_grow_k negli allenamenti. Chi gioca poco rende meno (impiego); chi e' molto piu' forte della sua serie rende
## meno, chi e' poco sotto un po' di piu' (la stessa sfida delle partite, ProvePotenziale.sfida). Il vivaio aiuta gli Under 22 che trovano meno spazio.
static func resa_allenamento(sv: StatoCarriera, ctx: ContestoCarriera, p: Dictionary) -> float:
	if sv.team == "":
		return 1.0
	var divario: float = livello_serie(sv, ctx) - Overall.rate(p["s"], Overall.pos_of(p))
	var minimo: float = IMPIEGO_BASE
	if not RegolePwa.solo_pwa and int(p.get("age", 22)) < 22:
		minimo += 0.03 * clampi(sv.fac_lv("viv"), 0, Economia.FAC_MAX)
	return lerpf(minimo, 1.0, impiego(sv, p)) * ProvePotenziale.sfida(divario)
