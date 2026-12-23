class_name CampionatoIA
extends RefCounted
## L'evoluzione delle squadre del computer e gli svincolati. PWA: leagueAnchors, histFloor, CLUB_POL, clubPol, aiNeed, evolveLeague (30-carriera/08-evoluzione-campionato.js); MK_FA_*, faAdd, faYear, MK_KEEP*,
## mkMine, mkClubPool, mkTake, mkTakeR (30-carriera/33-mercato-veri.js); clubLvl (35-usa/05-lega-incrociata.js); agePlayers (30-carriera/03-calendario-stagione.js).
## Solo il campionato italiano. Il «blasone» di ogni club (`SV.hist[n]` nella PWA) sta qui in `sv.blasone`: nella PWA e' una proprieta' di `SV.hist`, che e' anche l'elenco delle stagioni (un array),
## e quindi non finisce nel salvataggio (docs/DIFFERENZE-NOTE.md): dopo un ricaricamento il blasone riparte dal livello di quel momento. Nella stessa sessione i risultati sono identici.

const TAL_AI: float = 94.0   # fin dove la spinta verso il livello storico alza il talento di un giocatore del computer
const CLUB_POL: Array = [["giovani", "punta sul vivaio"], ["equilibrio", "rosa equilibrata"], ["esperienza", "punta sui veterani"]]
const MK_YOUNG: int = 21
const MK_KEEP: int = 3
const MK_KEEP_RIV: int = 7
const MK_FA_MAX: int = 40
const MK_FA_AGE: int = 34
const MK_FA_YRS: int = 2
# Solo app (docs/DIFFERENZE-NOTE.md, «Rifinitura della Carriera»): parametri del mondo del computer.
const SALVA_GIOVANI: float = 0.6           # probabilita' che un under 24 salti la correzione in giu' (PWA 0,4)
const SALVA_24_25: float = 0.3             # ...e un giocatore di 24-25 anni (PWA 0)
const ONDA_PERSISTE: float = 0.7           # annate delle serie: quanto resta dell'onda dell'anno prima
const ONDA_PASSO: float = 1.6              # ...ampiezza del passo casuale di ogni anno
const ONDA_MAX: float = 3.0                # ...limite, in punti di livello
const TECNICA: Array[String] = ["lan", "buc", "spa", "vis", "pre"]   # come nell'invecchiamento: dai 30 anni la tecnica cala piu' piano del fisico
const TECNICA_VETERANI: float = 0.5        # quota della correzione in giu' che tocca la tecnica di chi ha almeno 30 anni (PWA 1)
const RITORNO_BLASONE: float = 0.12        # solo app: quanto il livello storico di un club sceso sotto il suo blasone ci risale ogni stagione (PWA 0)
const FORZA_CORREZIONE: float = 0.88       # quanto della distanza dal livello si corregge in una stagione (PWA 0,8): compensa chi ora e' protetto


## PWA: clubLvl(n). Quanto e' prestigioso il club nella sua lega (0..1).
static func club_lvl(n: String) -> float:
	return Mondo.club_lvl(n)


## PWA: clubPol(n). La politica del club (fissa per squadra).
static func club_pol(n: String) -> Array:
	return CLUB_POL[Js.hash_str("pol|" + n) % 3]


static func _blasone(sv: StatoCarriera) -> Dictionary:
	if not (sv.d.get("blasone") is Dictionary):
		sv.d["blasone"] = {}
	return sv.d["blasone"]


## PWA: histFloor(n). Quanto puo' scendere al massimo il livello di un club rispetto al suo blasone.
static func hist_floor(sv: StatoCarriera, n: String) -> float:
	var b: Dictionary = _blasone(sv)
	return float(b[n]) - 4.0 - (1.0 - club_lvl(n)) * 8.0 if b.has(n) else 0.0


## PWA: leagueAnchors(). Livello storico di ogni squadra (quello di inizio carriera) e ciclo: annate buone e anni di ricostruzione.
static func league_anchors(sv: StatoCarriera) -> void:
	if not (sv.d.get("anc") is Dictionary):
		sv.d["anc"] = {}
	if not (sv.d.get("cyc") is Dictionary):
		sv.d["cyc"] = {}
	var anc: Dictionary = sv.d["anc"]
	var rost: Dictionary = sv.d.get("rost", {})
	var team: Dictionary = Dati.italia()["team"]
	for n in rost:
		if not anc.has(n) and rost[n] is Array and not (rost[n] as Array).is_empty():
			var t: Variant = team.get(n)
			var sr: String = t["series"] if t != null else "C"
			if sv.season <= 1:
				anc[n] = Js.arrotonda(Potenza.roster_level(rost[n]) * 10.0) / 10.0
			elif t == null and not RegolePwa.solo_pwa:
				# Solo app: un club di un'altra lega (non e' tra i club italiani) che entra dopo la prima stagione ancora il suo livello a quello vero della rosa. Con il tetto
				# 62 della serie C italiana un club estero forte avrebbe un blasone troppo basso e tornerebbe verso il basso (docs/DIFFERENZE-NOTE.md).
				anc[n] = Js.arrotonda(Potenza.roster_level(rost[n]) * 10.0) / 10.0
			else:
				anc[n] = float(t["power"]) if (t != null and sr != "C") else minf(Potenza.roster_level(rost[n]), 62.0)
	var b: Dictionary = _blasone(sv)
	for n in anc:
		if not b.has(n):
			b[n] = anc[n]


## Solo app: di quanto la rosa di un club e' sotto il suo blasone (0 se non lo e', o se il blasone non c'e' ancora).
static func sotto_blasone(sv: StatoCarriera, n: String) -> float:
	var b: Dictionary = _blasone(sv)
	var ro: Variant = sv.d.get("rost", {}).get(n)
	if not b.has(n) or not (ro is Array) or (ro as Array).is_empty():
		return 0.0
	return maxf(0.0, float(b[n]) - Potenza.roster_level(ro))


## PWA: aiNeed(ro,o). Quanto un giocatore servirebbe a una rosa: differenza tra lui e il titolare piu' debole nel suo ruolo.
static func ai_need(ro: Array, o: Dictionary) -> float:
	var pos: String = "H" if Overall.pos_of(o) == "H" else "C"
	var same: Array = Js.ordina_stabile(ro.filter(func(x: Dictionary) -> bool: return ("H" if Overall.pos_of(x) == "H" else "C") == pos), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var slot: int = 3 if pos == "H" else 4
	if same.is_empty():
		return 12.0
	var w: Dictionary = same[mini(slot, same.size()) - 1]
	return Overall.ovr_x(o) - Overall.ovr_x(w)


## PWA: faAdd(o,club). Un giocatore lasciato libero da un club entra tra gli svincolati (i piu' forti, se sono troppi).
static func fa_add(sv: StatoCarriera, o: Dictionary, club: String = "") -> void:
	if int(o.get("ret", 0)) == 1 or int(o["age"]) > MK_FA_AGE or (Mondo.donne_ora(sv) != Js.vero(o.get("f")) and not Mondo.mixed_ora(sv)):   # nel Mixed entrano tutti
		return
	var fa: Array = sv.d.get("fa", [])
	sv.d["fa"] = fa
	for x in fa:
		if x["full"] == o["full"]:
			return
	o["faS"] = sv.season
	o["faC"] = club
	o["inj"] = 0
	fa.append(o)
	if fa.size() > MK_FA_MAX:
		# si riordina e si accorcia la stessa lista (come sort + length nella PWA): chi la sta scorrendo, per esempio il mercato d'estate, deve vedere la stessa
		fa.assign(Js.ordina_stabile(fa, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)).slice(0, MK_FA_MAX))


## PWA: faYear(). Ogni estate gli svincolati invecchiano come tutti; chi e' libero da troppo o e' troppo anziano smette.
static func fa_year(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var fa: Array = sv.d.get("fa", [])
	for o in fa:
		Progressione.age_player(ctx.rng, o)
	sv.d["fa"] = fa.filter(func(o: Dictionary) -> bool: return o["age"] <= MK_FA_AGE + 1 and sv.season - int(o.get("faS", 0)) <= MK_FA_YRS)


## PWA: agePlayers(). Nuova stagione: tutti i giocatori (anche i tuoi) invecchiano di un anno e le statistiche cambiano di conseguenza.
static func age_players(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var rost: Dictionary = sv.d.get("rost", {})
	for n in rost:
		for o in rost[n]:
			if not RegolePwa.solo_pwa and o.get("prove_sviluppo") is Dictionary:
				var rng: Rng = Rng.da_testo("seduta|%s|%d" % [Identita.seme(str(o.get("full", ""))), sv.season])
				var indirizzo: Dictionary = Allenamenti.CATS[int(Js.hash_str(Identita.seme(str(o.get("full", "")))) % Allenamenti.CATS.size())]
				var cambi: Array = []
				for _seduta: int in 5:
					cambi.append_array(Allenamenti.train_category(rng, o, indirizzo)["changes"])
				ProvePotenziale.allenamento(o, sv.season - 1, cambi)
				ProvePotenziale.valuta(o, sv.season - 1)
			Progressione.age_player(ctx.rng, o)
	for p in sv.squad:
		Progressione.age_player(ctx.rng, p)


## PWA: evolveLeague(). Tutte le altre squadre crescono, invecchiano, perdono i veterani, lanciano giovani e si scambiano giocatori.
static func evolve_league(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var R: Callable = func() -> float: return ctx.rng.prossimo()
	var ret: Array = []
	var moves: int = 0
	var up: Array = []
	var dn: Array = []
	league_anchors(sv)
	var rost: Dictionary = sv.d["rost"]
	var by_ovr_desc: Callable = func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a)
	for n in rost:
		var ro: Array = rost[n]
		if ro.is_empty():
			continue
		var top: Array = Js.ordina_stabile(ro, by_ovr_desc)
		var starters: Array = top.slice(0, 9)
		for o in ro:
			var parts: Dictionary = ctx.scala_xp(Progressione.sim_parts(ctx.rng, o, 1.0 if Js.indice(starters, o) >= 0 else 0.4))
			var estate: float = 14.0 * TalentiMondo.crescita(o)
			for k in parts:
				parts[k] *= estate
			Progressione.grow_by(ctx.rng, o, parts, Progressione.XP_ROLE[Overall.pos_of(o)])
		var out: int = 0
		var pw: float = Potenza.roster_level(ro)
		for o in Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return float(b["age"] - a["age"])):
			if out >= 2 or ro.size() <= 10:
				break
			var sc: float = VitaGiocatori.ai_ret_score(o, pw, Js.indice(starters, o) >= 0)
			if o.get("ret") or (sc > 0.0 and ctx.rng.prossimo() < clampf(0.3 + sc * 0.3, 0.0, 0.95)):
				ro.remove_at(Js.indice(ro, o))
				out += 1
				if Overall.ovr(o) >= pw - 3.0:
					ret.append("%s (%s, %d anni)" % [o.get("label") if o.get("label") else o.get("n"), n, o["age"]])
	var names: Array = rost.keys().filter(func(n: String) -> bool: return not (rost[n] as Array).is_empty() and rost[n].size() > 12)
	var i: int = 0
	while i < 14 and names.size() > 2:
		i += 1
		var a: String = names[int(floorf(R.call() * names.size()))]
		if rost[a].size() <= 12:
			continue
		var ro2: Array = Js.ordina_stabile(rost[a], by_ovr_desc)
		var o2: Dictionary = ro2[5 + int(floorf(R.call() * maxf(1.0, float(ro2.size() - 5))))]   # le rose in gioco hanno piu' di 12 giocatori: l'indice e' sempre valido
		var b: Variant = null
		var bn: float = -99.0
		for k in 3:
			var c: String = names[int(floorf(R.call() * names.size()))]
			if c == a or absf(Forza.team_pow(sv, a) - Forza.team_pow(sv, c)) > 12.0 or rost[c].size() >= 22:
				continue
			var nd: float = ai_need(rost[c], o2)
			if nd > bn:
				bn = nd
				b = c
		if b == null:
			continue
		rost[a].remove_at(Js.indice(rost[a], o2))
		rost[b].append(o2)
		moves += 1
	var anc: Dictionary = sv.d["anc"]
	var cyc: Dictionary = sv.d["cyc"]
	var blas: Dictionary = _blasone(sv)
	var onda: Dictionary = {} if RegolePwa.solo_pwa else onda_serie(sv, R)
	var spinte: Dictionary = TalentiMondo.alternanza(sv)
	var fasce: Array = [] if RegolePwa.solo_pwa else TalentiMondo.fasce(sv)
	var ritmo: float = TalentiMondo.ritmo(sv, fasce[0].size()) if not fasce.is_empty() else 1.0
	for n in rost:
		var ro3: Array = rost[n]
		if ro3.is_empty():
			continue
		var acad: float = 0.5 + float(Js.hash_str("%s|acad|%d" % [n, sv.season]) % 100) / 100.0
		var lvl: float = Potenza.roster_level(ro3)
		var hl: float = maxf(0.0, hist_floor(sv, n) + 4.0 - lvl) if blas.has(n) else 0.0
		var pol: String = club_pol(n)[0]
		var ricambio: bool = pianifica_ricambio(ro3)
		var ny: int = 3 if pol == "giovani" else (1 if pol == "esperienza" else 2)
		var pk: float = 1.2 if pol == "giovani" else (0.85 if pol == "esperienza" else 1.0)
		var j: int = 0
		while j < ny or ro3.size() < 14:
			if ro3.size() >= 22:
				break
			var livello: float = lvl - 9.0 + R.call() * 5.0
			if ricambio and j == 0:
				livello += 3.5
			var eta: int = 16 + int(floorf(R.call() * 4.0))
			var dp: Dictionary = Potenziali.pot_draw("mkt", lvl + 2.0 + 0.5 * hl, R, (acad * pk - 1.0) * 4.0)
			ro3.append(GiocatoriGenerati.prospetto(sv, n, livello, eta, "%s|yo|%s|%d|%d" % [Js.stringa(sv.d.get("seed")), n, sv.season, j], Potenziali.pot_b(dp["p"])))
			j += 1
		while ro3.size() > 20:
			var w: Dictionary = Js.ordina_stabile(ro3, func(a2: Dictionary, b2: Dictionary) -> float: return Overall.ovr_x(a2) - Overall.ovr_x(b2))[0]
			ro3.remove_at(Js.indice(ro3, w))
			fa_add(sv, w, n)
		var prev: float = float(cyc.get(n, 0.0)) if cyc.get(n) else 0.0
		cyc[n] = clampf(prev * 0.75 + (R.call() * 2.0 - 1.0) * 2.6, -7.0, 7.0)
		var gap: float = clampf(float(anc[n]) + float(cyc[n]) + float(onda.get(n, 0.0)) + float(spinte.get(n, 0.0)) + Dinamica.dom_boost(sv, n) - Potenza.roster_level(ro3), -3.0, 3.0) * (0.8 if RegolePwa.solo_pwa else FORZA_CORREZIONE)
		var best: Array = Js.ordina_stabile(ro3, by_ovr_desc).slice(0, 11)
		if absf(gap) > 0.3:
			for o in best:
				# Solo app: i prospetti (tetti propri) e gli under 26 non vengono spinti in su dall'ancora, cosi' il loro potenziale resta quello estratto;
				# la correzione verso il basso invece vale per tutti, altrimenti i livelli delle serie salgono di stagione in stagione (C +10 in 15 anni).
				if not RegolePwa.solo_pwa and gap > 0.0 and (o.has("cap_sviluppo") or int(o["age"]) <= 25):
					continue
				if gap > 0.0 and o["age"] > 29:
					continue
				if gap < 0.0 and RegolePwa.solo_pwa and o["age"] < 24 and R.call() < 0.4:
					continue
				# Solo app: giovani un po' piu' protetti dalla correzione in giu', cosi' chi cresce arriva in prima squadra invece di fermarsi a 24 anni.
				if gap < 0.0 and not RegolePwa.solo_pwa and int(o["age"]) <= 25 and R.call() < (SALVA_GIOVANI if int(o["age"]) < 24 else SALVA_24_25):
					continue
				if gap < 0.0 and TalentiMondo.protetto(o, ritmo, R):
					continue
				var g: float = gap * (1.5 if gap > 0.0 else 1.7)
				# Solo app: dai 30 anni la correzione in giu' toglie tutto al fisico e meta' alla tecnica: i veterani perdono anche tecnica, ma piu' piano.
				var veterano: bool = not RegolePwa.solo_pwa and gap < 0.0 and int(o["age"]) >= 30
				if gap > 0.0:
					o["tl"] = int(maxf(o["tl"], minf(TAL_AI, maxf(maxf(o["s"]["lan"], o["s"]["buc"]), o["s"]["spa"]) + 3.0)))
					o["tv"] = int(maxf(o["tv"], minf(TAL_AI, float(o["s"]["vis"]) + 3.0)))
					var mx: float = -1.0e9
					for k in ["dif", "sal", "sca", "tuf", "vel", "res", "pre", "agi"]:
						mx = maxf(mx, float(o["s"][k]))
					o["tf"] = int(maxf(o["tf"], minf(TAL_AI, mx + 3.0)))
				for k in Overall.KEYS:
					var gk: float = g * TECNICA_VETERANI if veterano and TECNICA.has(k) else g
					var d: int = int(gk) + (int(signf(gk)) if R.call() < absf(fmod(gk, 1.0)) else 0)
					if d != 0:
						o["s"][k] = int(clampf(float(o["s"][k] + d), 25.0, maxf(float(o["s"][k]), Progressione.cap_x(o, k)) if d > 0 else 99.0))
		if cyc[n] - prev > 2.2:
			up.append(n)
		elif cyc[n] - prev < -2.2:
			dn.append(n)
		# Solo app: un club sceso sotto il suo blasone ci torna piano (la societa' rinforza la rosa), cosi' le squadre storiche con tanti veterani
		# non perdono per sempre la loro forza quando quella generazione smette. Chi sale sopra il blasone resta libero di salire.
		var ritorno: float = 0.0 if RegolePwa.solo_pwa or not blas.has(n) else maxf(0.0, float(blas[n]) - float(anc[n])) * RITORNO_BLASONE
		anc[n] = clampf(maxf(float(anc[n]) + (Potenza.roster_level(ro3) - Dinamica.dom_boost(sv, n) - float(anc[n])) * 0.18 + ritorno + (R.call() * 2.0 - 1.0) * 0.5, hist_floor(sv, n)), 36.0, 94.0)
	for t: Dictionary in TalentiMondo.estate(sv, ctx).slice(0, 2):
		Notizie.news(sv, "Da tenere d’occhio: %s (%d anni, Overall %d) si affaccia in prima squadra con %s." % [t["o"]["label"], t["o"]["age"], int(Js.arrotonda(Overall.ovr_x(t["o"]))), t["club"]])
	if not ret.is_empty():
		Notizie.news(sv, "Si ritirano: %s%s." % [", ".join(ret.slice(0, 4)), " e altri" if ret.size() > 4 else ""])
	var mine: Array = sv.d["mem"][sv.sr]
	var u: Array = up.filter(func(n: String) -> bool: return mine.has(n)).slice(0, 2)
	var dd: Array = dn.filter(func(n: String) -> bool: return mine.has(n)).slice(0, 2)
	if not u.is_empty() or not dd.is_empty():
		Notizie.news(sv, "Voci dal campionato: %s%s%s." % [(" e ".join(u) + " in crescita") if not u.is_empty() else "", "; " if (not u.is_empty() and not dd.is_empty()) else "", (" e ".join(dd) + " in fase di ricostruzione") if not dd.is_empty() else ""])
	Notizie.news(sv, "Mercato delle altre squadre: %d trasferimenti, nuovi giovani in ogni rosa." % moves)


## Solo app: le annate delle serie. Ogni serie ha un'onda che sale e scende piano (un passo casuale all'anno, con memoria), sommata al livello
## a cui la correzione porta le sue squadre: cosi' in qualche stagione una serie intera e' un po' piu' forte, in altre un po' piu' debole.
## Restituisce l'onda di ogni squadra; lo stato e' in sv.d["onda"] (nei salvataggi vecchi parte da zero).
static func onda_serie(sv: StatoCarriera, R: Callable) -> Dictionary:
	if not (sv.d.get("onda") is Dictionary):
		sv.d["onda"] = {}
	var stato: Dictionary = sv.d["onda"]
	var per_squadra: Dictionary = {}
	var mem: Dictionary = sv.d.get("mem", {})
	for sr in ["A", "B", "C"]:
		stato[sr] = clampf(float(stato.get(sr, 0.0)) * ONDA_PERSISTE + (R.call() * 2.0 - 1.0) * ONDA_PASSO, -ONDA_MAX, ONDA_MAX)
		for n in mem.get(sr, []):
			per_squadra[n] = stato[sr]
	return per_squadra


## PWA: abroadAdd(o). Chi arriva dall'estero non gioca piu' nel suo club straniero.
static func abroad_add(sv: StatoCarriera, o: Dictionary) -> void:
	if not o.get("full"):
		return
	var ab: Array = sv.d.get("abroad", [])
	sv.d["abroad"] = ab
	if not ab.has(o["full"]):
		ab.append(o["full"])
		# Un trasferimento cambia la rosa effettiva, mai il sorteggio già fatto.
		var ed: Variant = sv.d.get("eu")
		if ed is Dictionary and ed.get("forzeEstere") is Dictionary:
			ed["forzeEstere"].clear()
	if ab.size() > 300:
		ab.pop_front()


## Tra i nove più forti, un reparto anziano o senza eredi richiede un
## prospetto già vicino alla rotazione. Vale solo per il primo nuovo arrivo.
static func pianifica_ricambio(rosa: Array) -> bool:
	if RegolePwa.solo_pwa or rosa.size() < 9:
		return false
	var ordine: Array = Js.ordina_stabile(rosa, func(a: Dictionary, b: Dictionary) -> float: return Potenza.mean9(b) - Potenza.mean9(a))
	var veterani: int = 0
	var giovani: int = 0
	for i: int in 9:
		var eta: int = int(ordine[i]["age"])
		veterani += int(eta >= 30)
		giovani += int(eta <= 23)
	return giovani == 0 or (veterani >= 3 and giovani <= 2)
