class_name Dinamica
extends RefCounted
## La carriera «viva» dopo le prime stagioni: premi di mantenimento delle strutture, sfida della dirigenza, dominio, imprevisti. PWA: TIRED_AT, KEEP_LV, FAC_REWARDS, keepShare, KEEP_MIN, seasonStartDyn, BCHAL,
## pickChallenge, chalTxt, chalEval, seasonEndDyn, domBoost, euPlus, evK, pickP, allCond, EVT, EVT_GAP, EVT_P, rollEvent, evtAnswer, dynAfterMatch (30-carriera/11-carriera-dinamica.js).
## crossLgOffer e crossLgTick (offerte dell'altra lega) sono in `LegaIncrociata` e si attivano con i ganci del contesto. Gli imprevisti sono dati e funzioni: `evt_testo` (titolo e testo), `evt_opzioni` (etichette), `evt_applica` (l'effetto).

const TIRED_AT: float = 35.0   # sotto questa condizione un giocatore e' «molto affaticato»
const KEEP_LV: int = 3
const KEEP_MIN: float = 0.5
const FAC_REWARDS: Array[String] = ["camp", "viv"]
const EVT_GAP: int = 4
const EVT_P: float = 0.16
# peso di ogni imprevisto nel sorteggio (l'ordine e' quello della PWA)
const EVT_ORDINE: Array[String] = ["sponsor", "sponsor2", "flu", "provino", "amichevole", "tifosi", "multa", "esame", "stage", "aumento", "maltempo", "spirito", "gruppo", "volontari"]
const EVT_PESO: Dictionary = {"gruppo": 2, "volontari": 2, "sponsor": 3, "sponsor2": 2, "flu": 3, "provino": 2, "amichevole": 3, "tifosi": 2, "multa": 2, "esame": 3, "stage": 2, "aumento": 2, "maltempo": 2, "spirito": 2}


## PWA: keepShare(k). La quota della stagione appena finita in cui la struttura e' rimasta al livello del premio (0..1).
static func keep_share(sv: StatoCarriera, k: String) -> float:
	var rnd: int = sv.int0("facRnd")
	if rnd == 0:
		return 0.0
	var days: Variant = sv.d.get("facDays")
	var d: int = int(days.get(k, 0)) if days is Dictionary else 0
	return clampf(float(d) / float(rnd), 0.0, 1.0)


## PWA: seasonStartDyn(). Inizio stagione: premi di mantenimento delle strutture e nuova sfida della dirigenza.
static func season_start_dyn(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if not (sv.d.get("facKeep") is Dictionary):
		sv.d["facKeep"] = {}
	var got: Array = []
	sv.d["fisShield"] = 0
	for k in FAC_REWARDS:
		var lv: int = sv.fac_lv(k)
		var f: float = keep_share(sv, k)
		var full: bool = f >= 0.9
		var pc: String = "%d%% della stagione" % int(Js.arrotonda(f * 100.0))
		sv.d["facKeep"][k] = (int(sv.d["facKeep"].get(k, 0)) + 1) if f >= KEEP_MIN else 0
		if f >= KEEP_MIN:
			if k == "camp":
				var c: int = GiocatoriGenerati.boost_young(sv, ctx, 23, 2 if full else 1)
				if c != 0:
					got.append(("ritiro estivo (%d giovane migliorato, %s)" if c == 1 and not RegolePwa.solo_pwa else "ritiro estivo (%d giovani migliorati, %s)") % [c, pc])   # nella PWA «1 giovani migliorati»
				sv.d["fisShield"] = 2 if full else 1
				got.append("prevenzione degli infortuni (%d %s)" % [sv.d["fisShield"], "infortuni dimezzati" if full else "infortunio dimezzato"])
			elif k == "viv":
				for m in sv.d.get("market", []):
					m["o"]["sk"] = maxi(int(m["o"].get("sk", 0)), 3 if full else 2)
				got.append("rapporto degli osservatori sul mercato" + ("" if full else " (parziale)"))
				if f >= 0.75:
					var o: Variant = GiocatoriGenerati.youth_from_academy(sv, ctx, "viv", float(int(Js.arrotonda(float(maxi(KEEP_LV, lv) - 2) * f))))
					if o != null:
						got.append("dal vivaio arriva %s (%d anni)" % [o.get("label") if o.get("label") else o.get("n"), o["age"]])
	if not got.is_empty():
		Notizie.alert_add(sv, "club", "Premi di mantenimento delle strutture: %s." % "; ".join(got))
	var raro: Variant = TalentiMondo.tuo(sv, ctx)
	if raro != null:
		Notizie.alert_add(sv, "up", "Dal vivaio arriva un ragazzo speciale: %s (%d anni, Overall %d). Se gioca, può diventare un campione." % [Notizie.pname(raro), raro["age"], Overall.ovr(raro)], {"imp": true})
	sv.d["facDays"] = {}
	sv.d["facRnd"] = 0
	ProgressioneClub.prog_season_start(sv)
	pick_challenge(sv, ctx)
	if ctx.lega_offerta.is_valid():
		ctx.lega_offerta.call(sv, ctx)   # offerte di un club di un'altra lega


# ---- sfida della dirigenza ----

const BCHAL_ID: Array[String] = ["imb", "gio", "bil", "att"]


## PWA: BCHAL[id].txt(c).
static func chal_testo(c: Dictionary) -> String:
	match c["id"]:
		"imb":
			return "Quasi imbattibili: chiudi il campionato con al massimo 2 sconfitte"
		"gio":
			return "Largo ai giovani: almeno 3 giocatori fino a 21 anni con 8 presenze in stagione"
		"bil":
			return "Conti in ordine: arriva all’ultima giornata con almeno %d crediti (ora %d)" % [c["base"] + c["x"], c["base"]]
	return "Spettacolo: segna almeno %d mete in campionato" % c["x"]


## PWA: BCHAL[id].ok(c).
static func chal_ok(sv: StatoCarriera, c: Dictionary) -> bool:
	match c["id"]:
		"imb":
			return sv.d["tab"][sv.team]["l"] <= 2
		"gio":
			return sv.squad.filter(func(p: Dictionary) -> bool: return p["age"] <= 21 and p.get("car") is Dictionary and p["car"]["ss"]["mp"] >= 8).size() >= 3
		"bil":
			return sv.cash >= c["base"] + c["x"]
	return sv.d["tab"][sv.team]["pf"] >= c["x"]


## PWA: pickChallenge(). Una sfida a stagione, solo per i club affermati.
static func pick_challenge(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	sv.d["chal"] = null
	if not (sv.sr == "A" or Mondo.is_us(sv) or sv.rep >= 55.0) or not (sv.d.get("sched") is Array):
		return
	var id: String = BCHAL_ID[int(floorf(ctx.rng.prossimo() * BCHAL_ID.size()))]
	var n: int = sv.d["sched"].size()
	sv.d["chal"] = {"id": id, "base": sv.cash, "x": int(Js.arrotonda(45.0 * float(Economia.SR_K[sv.sr]))) if id == "bil" else int(Js.arrotonda(float(n) * 6.2 * float(Forza.car_len(sv)) / float(Campo.MATCH_TARGET))), "reward": int(Js.arrotonda(45.0 * float(Economia.SR_K[sv.sr])))}


## PWA: chalTxt().
static func chal_txt(sv: StatoCarriera) -> String:
	var c: Variant = sv.d.get("chal")
	return chal_testo(c) if c is Dictionary else ""


## PWA: chalEval(). L'esito si fissa prima di qualunque premio di fine stagione.
static func chal_eval(sv: StatoCarriera) -> void:
	var c: Variant = sv.d.get("chal")
	if c is Dictionary and not c.get("done"):
		c["done"] = 1
		c["won"] = 1 if chal_ok(sv, c) else 0


## PWA: seasonEndDyn(rank). Fine stagione: sfida, obiettivi personali, dominio.
static func season_end_dyn(sv: StatoCarriera, rank: int) -> void:
	chal_eval(sv)
	ProgressioneClub.goals_end(sv)
	var c: Variant = sv.d.get("chal")
	if c is Dictionary and not c.get("paid"):
		c["paid"] = 1
		if c.get("won"):
			sv.cash += int(c["reward"])
			sv.rep = clampf(sv.rep + 3.0, 0.0, 100.0)
			var tr: Dictionary = sv.d.get("troph", {})
			tr["chal"] = int(tr.get("chal", 0)) + 1
			sv.d["troph"] = tr
			Notizie.news(sv, "Sfida della dirigenza vinta: +%d crediti e reputazione in più." % c["reward"])
		else:
			Notizie.news(sv, "Sfida della dirigenza non riuscita: nessuna penalità.")
	var d0: int = sv.int0("dom")
	var nxt: Variant = sv.d.get("next")
	if sv.sr == "A" and nxt is Dictionary and nxt.get("tit"):
		sv.d["dom"] = mini(6, d0 + 1)
	elif sv.sr != "A" or rank > 3:
		sv.d["dom"] = maxi(0, d0 - 1)
	if sv.int0("dom") > d0:
		Notizie.news(sv, "Dopo il vostro scudetto le rivali di Serie A investono per fermarvi: la prossima stagione sarà più dura.")


## PWA: domBoost(n). Quanto si alza il livello a cui tendono le squadre di Serie A quando domini.
static func dom_boost(sv: StatoCarriera, n: String) -> float:
	var mem: Dictionary = sv.d.get("mem", {})
	return 1.3 * float(sv.int0("dom")) if (mem.has("A") and (mem["A"] as Array).has(n)) else 0.0


## PWA: euPlus().
static func eu_plus(sv: StatoCarriera) -> int:
	var t: Variant = sv.d.get("troph")
	return mini(8, 2 * (int(t.get("eu", 0)) if t is Dictionary else 0))


# ---- imprevisti ----

static func _ev_k(sv: StatoCarriera) -> float:
	return float(Economia.SR_K[sv.sr])


static func _pick_p(sv: StatoCarriera, ctx: ContestoCarriera, f: Callable = Callable()) -> Variant:
	var L: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0 and (f.is_null() or f.call(p)))
	return L[int(floorf(ctx.rng.prossimo() * L.size()))] if not L.is_empty() else null


static func _all_cond(sv: StatoCarriera, d: float) -> void:
	for p in sv.squad:
		p["cond"] = clampf(float(p["cond"]) + d, 0.0, 100.0)


## PWA: EVT[id].ok(). Puo' capitare adesso?
static func evt_ok(sv: StatoCarriera, id: String) -> bool:
	match id:
		"flu":
			return sv.squad.size() >= 10
		"provino":
			return sv.squad.size() < 28
		"tifosi":
			var res: Array = sv.d.get("res", [])
			return res.size() >= 2 and res.slice(res.size() - 2).all(func(r: Dictionary) -> bool: return r["su"] > r["so"])
		"esame":
			return sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0).size() >= 10
		"aumento":
			return sv.squad.size() >= 7
		"maltempo":
			return not sv.d.get("tTeam") and AllenamentiCarriera.train_open(sv)
		"gruppo":   # imprevisti positivi: solo con il morale alto (scelta dell'app)
			return sv.mor >= Forza.MOR_ALTO and not RegolePwa.solo_pwa
		"volontari":
			return sv.mor >= Forza.MOR_ALTO and not RegolePwa.solo_pwa and sv.squad.any(func(p: Dictionary) -> bool: return int(p["age"]) <= 24 and int(p.get("inj", 0)) == 0)
	return true


## Il peso di un imprevisto nel sorteggio. Con il morale alto le richieste di premio sono meno frequenti e, da 85 in su, spariscono (scelta dell'app).
static func evt_peso(sv: StatoCarriera, id: String) -> float:
	if id == "aumento" and sv.mor >= Forza.MOR_ALTO and not RegolePwa.solo_pwa:
		return 0.0 if sv.mor >= 85.0 else float(EVT_PESO[id]) / 2.0
	return float(EVT_PESO[id])


## PWA: EVT[id].mk(). I dati sorteggiati (null = non puo' capitare).
static func evt_mk(sv: StatoCarriera, ctx: ContestoCarriera, id: String) -> Variant:
	match id:
		"sponsor":
			return {"c": int(Js.arrotonda((18.0 + ctx.rng.prossimo() * 16.0) * _ev_k(sv)))}
		"sponsor2":
			return {"c": int(Js.arrotonda(55.0 * _ev_k(sv)))}
		"flu":
			var sani: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0)
			return {"n": Js.ordina_v8(sani, func(_a: Dictionary, _b: Dictionary) -> float: return ctx.rng.prossimo() - 0.5).slice(0, 3).map(func(p: Dictionary) -> String: return p["full"])}
		"amichevole":
			return {"c": int(Js.arrotonda(14.0 * _ev_k(sv)))}
		"multa":
			return {"c": int(Js.arrotonda(12.0 * _ev_k(sv)))}
		"esame":
			var p: Variant = _pick_p(sv, ctx, func(q: Dictionary) -> bool: return q["age"] <= 27)
			return {"f": p["full"]} if p != null else null
		"stage":
			return {"c": int(Js.arrotonda(22.0 * _ev_k(sv)))}
		"aumento":
			var ord: Array = Js.ordina_stabile(sv.squad.duplicate(), func(x: Dictionary, y: Dictionary) -> float: return Overall.ovr_x(y) - Overall.ovr_x(x))
			var q: Dictionary = ord[int(floorf(ctx.rng.prossimo() * 3.0))]
			return {"f": q["full"], "c": int(Js.arrotonda(Economia.wage_of(q) * 0.6)) + 3}
	return {}


static func _nome(sv: StatoCarriera, full: Variant, predef: String) -> String:
	var i: int = RosaLinee.by_full(sv, str(full))
	return Notizie.pname(sv.squad[i]) if i >= 0 else predef


## PWA: EVT.bonus.t(a). La partita straordinaria di un giocatore (il premio lo prepara EconomiaPartita.bonus_roll).
static func _testo_bonus(sv: StatoCarriera, a: Dictionary) -> Array:
	var i: int = RosaLinee.by_full(sv, str(a["f"]))
	var prova: String = "una prova super"
	var chi: String = "Un giocatore"
	if i >= 0:
		chi = Notizie.pname(sv.squad[i])
		var lm: Variant = sv.squad[i].get("lm")
		if lm is Dictionary:
			prova = Presentazioni.ga_txt(int(lm["g"]), int(lm["a"]))
			if int(lm["b"]) != 0:
				prova += " e %d %s" % [int(lm["b"]), "difesa" if int(lm["b"]) == 1 else "difese"]
	return ["Partita straordinaria", "%s ha giocato una partita fuori dal comune (%s). La società ha deciso di riconoscerglielo con un premio di %d crediti." % [chi, prova, int(a["c"])]]


## PWA: EVT[id].t(a). [titolo, testo]. Oltre agli imprevisti di questo modulo: il premio (`bonus`) e le scuse (`sc_*`), che la PWA aggiunge alla stessa tabella EVT.
static func evt_testo(sv: StatoCarriera, id: String, a: Dictionary) -> Array:
	if id == "bonus":
		return _testo_bonus(sv, a)
	if id.begins_with("sc_"):
		return Scuse.testo(sv, id.trim_prefix("sc_"), a)
	match id:
		"sponsor":
			return ["Uno sponsor in più", "Un’azienda della zona vuole il suo nome sulle vostre maglie per qualche partita."]
		"sponsor2":
			return ["Uno sponsor ingombrante", "Una società di scommesse offre %d crediti. Non a tutti nell’ambiente piacerà." % a["c"]]
		"flu":
			var nomi: Array = []
			for f in a["n"]:
				var i: int = RosaLinee.by_full(sv, str(f))
				var t: String = Notizie.pname(sv.squad[i]) if i >= 0 else ""
				if t != "":
					nomi.append(t)
			return ["Influenza nello spogliatoio", ", ".join(nomi) + " sono a letto con la febbre: torneranno scarichi."]
		"provino":
			return ["Un provino", "Un ragazzo del posto, mai visto prima, chiede di allenarsi con voi. Di lui non si sa nulla."]
		"amichevole":
			return ["Torneo amichevole", "Vi invitano a un torneo sulla sabbia nel fine settimana libero: un piccolo compenso e tanto gioco insieme, ma si torna stanchi."]
		"tifosi":
			return ["Entusiasmo", "Due vittorie di fila: al campo arriva più gente e la squadra lo sente."]
		"multa":
			return ["Multa della federazione", "Documenti di iscrizione consegnati in ritardo: %d crediti di multa." % a["c"]]
		"esame":
			return ["Impegni fuori dal campo", _nome(sv, a["f"], "Un giocatore") + " ha un esame (o un turno di lavoro) proprio nel giorno della prossima partita."]
		"stage":
			return ["Un allenatore ospite", "Un tecnico di fama passa in città e propone uno stage per i più giovani."]
		"aumento":
			return ["Richiesta di un premio", _nome(sv, a["f"], "Un titolare") + " ritiene di meritare un riconoscimento per quanto sta dando."]
		"gruppo":
			return ["Spogliatoio carico", "L’ambiente è ottimo: dopo la seduta i giocatori si fermano a scherzare e a lavorare insieme, e la squadra lo sente."]
		"volontari":
			return ["Sessione extra volontaria", "Alcuni giocatori, carichi dopo i risultati, chiedono di restare ad allenarsi oltre il programma."]
		"maltempo":
			return ["Campo allagato", "Ha piovuto tutta la settimana: l’allenamento di squadra di questa giornata salta. Restano i lavori individuali."]
	return ["Premio Spirit of the Game", "Le avversarie vi hanno votato come la squadra più corretta dell’ultimo turno."]


## PWA: EVT[id].o(a). Le scelte: [{t: etichetta, ok: disponibile adesso}].
static func evt_opzioni(sv: StatoCarriera, id: String, a: Dictionary) -> Array:
	if id == "bonus":
		return [{"t": "Ottimo (−%d crediti, +2 morale)" % int(a["c"]), "ok": true}]
	if id.begins_with("sc_"):
		return Scuse.opzioni(id.trim_prefix("sc_")).map(func(t: String) -> Dictionary: return {"t": t, "ok": true})
	match id:
		"sponsor":
			return [{"t": "Incassa %d crediti" % a["c"], "ok": true}]
		"sponsor2":
			return [{"t": "Accetta: +%d crediti, −4 reputazione" % a["c"], "ok": true}, {"t": "Rifiuta: +1 reputazione", "ok": true}]
		"flu":
			return [{"t": "Capito", "ok": true}]
		"provino":
			return [{"t": "Prendilo in rosa", "ok": true}, {"t": "No, grazie", "ok": true}]
		"amichevole":
			return [{"t": "Partecipa: +%d crediti, +3 affiatamento, −12 condizione" % a["c"], "ok": true}, {"t": "Riposo: +6 condizione", "ok": true}]
		"tifosi":
			return [{"t": "Bene!", "ok": true}]
		"multa":
			return [{"t": "Paga", "ok": true}]
		"esame":
			return [{"t": "Va bene, salta una partita", "ok": true}, {"t": "Chiedigli di esserci: −5 morale", "ok": true}]
		"stage":
			return [{"t": "Organizza lo stage (%d crediti)" % a["c"], "ok": sv.cash >= a["c"]}, {"t": "Solo una chiacchierata: +3 affiatamento", "ok": true}]
		"aumento":
			return [{"t": "Premio di %d crediti: +4 morale" % a["c"], "ok": sv.cash >= a["c"]}, {"t": "Non ora: −5 morale", "ok": true}]
		"gruppo":
			return [{"t": "Ottimo!", "ok": true}]
		"volontari":
			return [{"t": "Falli lavorare: −6 condizione, i giovani migliorano", "ok": true}, {"t": "Meglio riposare: +4 condizione", "ok": true}]
		"maltempo":
			return [{"t": "Pazienza", "ok": true}]
	return [{"t": "Grazie!", "ok": true}]


## PWA: EVT[id].o(a)[i][1](). L'effetto della scelta; ritorna il testo dell'esito.
static func evt_applica(sv: StatoCarriera, ctx: ContestoCarriera, id: String, a: Dictionary, i: int) -> String:
	if id == "bonus":
		sv.cash -= int(a["c"])
		sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
		Forza.cambia_chem(sv, 0.5)
		return "Premio pagato: −%d crediti, spogliatoio contento." % int(a["c"])
	if id.begins_with("sc_"):
		return Scuse.applica(sv, id.trim_prefix("sc_"), a, i)
	match id:
		"sponsor":
			sv.cash += a["c"]
			return "+%d crediti." % a["c"]
		"sponsor2":
			if i == 0:
				sv.cash += a["c"]
				sv.rep = clampf(sv.rep - 4.0, 0.0, 100.0)
				return "+%d crediti, reputazione in calo." % a["c"]
			sv.rep = clampf(sv.rep + 1.0, 0.0, 100.0)
			return "Scelta apprezzata: +1 reputazione."
		"flu":
			for f in a["n"]:
				var k: int = RosaLinee.by_full(sv, str(f))
				if k >= 0:
					sv.squad[k]["cond"] = clampf(float(sv.squad[k]["cond"]) - 30.0, 0.0, 100.0)
			return "Tre giocatori perdono 30 di condizione: falli recuperare."
		"provino":
			if i == 0:
				var o: Variant = GiocatoriGenerati.youth_from_academy(sv, ctx, "prov", 0.0)
				return ("%s (%d anni) entra in rosa: il suo potenziale è tutto da scoprire." % [o.get("label") if o.get("label") else o.get("n"), o["age"]]) if o != null else "Rosa piena: non c’è posto."
			return "Il ragazzo proverà altrove."
		"amichevole":
			if i == 0:
				sv.cash += a["c"]
				Forza.cambia_chem(sv, 3.0)
				_all_cond(sv, -12.0)
				return "Bel torneo: gruppo più unito, gambe più pesanti."
			_all_cond(sv, 6.0)
			return "Un fine settimana di riposo: +6 di condizione a tutti."
		"tifosi":
			sv.mor = clampf(sv.mor + 8.0, 0.0, 100.0)
			return "+8 morale."
		"multa":
			sv.cash -= a["c"]
			return "−%d crediti." % a["c"]
		"esame":
			if i == 0:
				var k2: int = RosaLinee.by_full(sv, str(a["f"]))
				if k2 >= 0:
					sv.squad[k2]["inj"] = 1
					sv.squad[k2]["abs"] = 1
				return "Assente alla prossima partita."
			sv.mor = clampf(sv.mor - 5.0, 0.0, 100.0)
			return "Ci sarà, ma lo spogliatoio non ha gradito."
		"stage":
			if i == 0:
				sv.cash -= a["c"]
				var n: int = GiocatoriGenerati.boost_young(sv, ctx, 24, 2)
				return "%d giovani migliorano in due statistiche." % n
			Forza.cambia_chem(sv, 3.0)
			return "+3 affiatamento."
		"aumento":
			if i == 0:
				sv.cash -= a["c"]
				sv.mor = clampf(sv.mor + 4.0, 0.0, 100.0)
				return "Premio pagato: l’ambiente apprezza."
			sv.mor = clampf(sv.mor - 5.0, 0.0, 100.0)
			return "Richiesta respinta: qualche muso lungo."
		"gruppo":
			Forza.cambia_chem(sv, 2.0)
			_all_cond(sv, 4.0)
			return "+2 affiatamento e +4 di condizione a tutti."
		"volontari":
			if i == 0:
				_all_cond(sv, -6.0)
				var m: int = GiocatoriGenerati.boost_young(sv, ctx, 24, 1)
				return "%d giovani migliorano in una statistica." % m
			_all_cond(sv, 4.0)
			return "Un po’ di riposo in più: +4 di condizione a tutti."
		"maltempo":
			sv.d["tTeam"] = true
			return "Niente seduta di squadra fino alla prossima partita."
	sv.rep = clampf(sv.rep + 3.0, 0.0, 100.0)
	return "+3 reputazione."


## PWA: rollEvent(force). Dopo una partita: almeno 4 giornate tra un imprevisto e l'altro, poi 16% a giornata.
static func roll_event(sv: StatoCarriera, ctx: ContestoCarriera, force: bool = false) -> void:
	if sv.d.get("evt") or sv.event != "camp" or sv.d.get("done", false):
		return
	sv.d["evtGap"] = sv.int0("evtGap") + 1
	if not force and (sv.d["evtGap"] < EVT_GAP or ctx.rng.prossimo() > EVT_P):
		return
	var last: Variant = sv.d.get("evtLast")
	var ids: Array = EVT_ORDINE.filter(func(id: String) -> bool: return id != last and evt_ok(sv, id))
	var tot: float = 0.0
	for id in ids:
		tot += evt_peso(sv, id)
	var r: float = ctx.rng.prossimo() * tot
	var pick: String = ids[0] if not ids.is_empty() else ""
	for id in ids:
		r -= evt_peso(sv, id)
		if r <= 0.0:
			pick = id
			break
	var a: Variant = evt_mk(sv, ctx, pick) if pick != "" else null
	if a == null:
		return
	sv.d["evt"] = {"id": pick, "a": a}
	sv.d["evtGap"] = 0
	sv.d["evtLast"] = pick


## PWA: evtAnswer(i). Applica la scelta e ritorna il testo dell'esito ("" se non c'e' o non e' disponibile).
static func evt_answer(sv: StatoCarriera, ctx: ContestoCarriera, i: int) -> String:
	var e: Variant = sv.d.get("evt")
	if not (e is Dictionary):
		return ""
	var ops: Array = evt_opzioni(sv, e["id"], e["a"])
	if i < 0 or i >= ops.size() or not ops[i]["ok"]:
		return ""
	var res: String = evt_applica(sv, ctx, e["id"], e["a"], i)
	var t: String = evt_testo(sv, e["id"], e["a"])[0]
	sv.d["evt"] = null
	Notizie.alert_add(sv, "evt", t + ": " + res, {"seen": true})
	return res


## PWA: dynAfterMatch(). Dopo ogni partita: manutenzione, intesa, avviso sulla fatica, eventuale imprevisto e scusa.
static func dyn_after_match(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if sv.event == "camp":
		sv.d["facRnd"] = sv.int0("facRnd") + 1
		if not (sv.d.get("facDays") is Dictionary):
			sv.d["facDays"] = {}
		for k in FAC_REWARDS:
			if sv.fac_lv(k) >= KEEP_LV:
				sv.d["facDays"][k] = int(sv.d["facDays"].get(k, 0)) + 1
	ProgressioneClub.prog_after_match(sv)
	var tired: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0 and float(p["cond"]) < TIRED_AT)
	var tn: int = tired.size()
	var more: bool = tn > sv.int0("tiredN")
	sv.d["tiredN"] = tn
	if more:
		var chi: String
		if tired.size() == 1:
			chi = Notizie.pname(tired[0]) + " è molto affaticat" + Notizie.oa(tired[0])
		else:
			chi = ", ".join(tired.slice(0, 4).map(func(p: Dictionary) -> String: return Notizie.pname(p))) + (" e altri" if tired.size() > 4 else "") + " sono molto affaticati"
		Notizie.alert_add(sv, "tired", chi + ": con il Recupero o una partita in panchina il rischio di infortunio rientra.")
	Litigi.dopo_partita(sv, ctx)
	Contratti.dopo_partita(sv)
	Tendenza.osserva_rosa(sv)
	roll_event(sv, ctx)
	Scuse.roll(sv, ctx)
	if ctx.lega_tick.is_valid():
		ctx.lega_tick.call(sv, ctx)   # scadenza delle offerte dell'altra lega e, ogni tanto, una proposta di scambio
