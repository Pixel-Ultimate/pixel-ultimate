class_name Litigi
extends RefCounted
## I litigi nello spogliatoio (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non li ha). Sotto 50 di affiatamento, dopo una partita due giocatori possono litigare. Piu' l'affiatamento
## e' basso, piu' il litigio e' probabile e grave. Gli interventi automatici del club arrivano in Posta e non costano crediti:
##   sotto 50 (lieve):    pena in campo piccola; fanno pace da soli se l'affiatamento risale, altrimenti dopo 3 partite interviene il club
##   sotto 40:            pena media; pace da sola possibile, il club interviene dopo 3 partite
##   sotto 30 (serio):    pena alta; il club interviene alla seconda partita se il colloquio non ha portato alla pace
##   sotto 20 (gravissimo): pena altissima; non si risolve da solo: dopo un avviso critico, se alla seconda partita non hanno fatto pace, il club cede uno dei due
##                          (quello con l'Overall piu' basso) a metà del valore. Con una rosa corta il club organizza un incontro.
## Solo nei litigi seri e gravissimi l'allenatore puo' intervenire (dalla Posta), una volta a giornata, con una sola proposta: nel serio il colloquio con i due,
## nel gravissimo la mediazione del club (intervento()). Quelli lievi e medi si chiariscono da soli o ci pensa il club: niente decisioni da prendere.
## Ogni intervento aumenta la probabilita' che facciano pace alla partita dopo, mai oltre AIUTO_MAX: il rischio non si azzera. Dopo una pace (o
## l'intervento del club) per PAUSA partite non nascono litigi nuovi, cosi' una squadra in difficolta' non scivola in una spirale.
## La gravita' e' quella dell'affiatamento al momento del litigio e puo' solo salire. Lo stato sta in `sv.d["lit"]` ({a, b, c0, n, t; aiuto e iv degli interventi; riu nei salvataggi di prima, non piu' usato}) e `sv.d["litPausa"]`: si salvano con la carriera e nei salvataggi vecchi mancano.

const SOGLIE: Array[float] = [50.0, 40.0, 30.0, 20.0]   # la gravita' t e' quante soglie l'affiatamento ha passato, meno una
const PROBABILITA: Array[float] = [0.12, 0.25, 0.4, 0.6]   # a partita, per gravita'
const PENA: Array[float] = [1.5, 2.5, 3.5, 5.0]   # punti di forma in meno in partita, per ognuno dei due
const MALUS_SIMULATA: Array[float] = [0.45, 0.75, 1.05, 1.5]   # punti di forza in meno nelle partite simulate
const PARTITE_MAX: Array[int] = [3, 3, 2, 2]   # partite dopo le quali il club interviene (gravissimo: 2, cosi' prima c'e' sempre l'avviso critico)
const AFFIATAMENTO_CLUB: Array[float] = [8.0, 8.0, 10.0, 12.0]
const SALITA: float = 6.0   # di quanto deve crescere l'affiatamento perche' facciano pace da soli (4 a Facile e Medio)
const SALITA_FACILE: float = 4.0
const PACE_ALTA: float = 50.0   # oppure basta che torni a questo valore
const QUOTA_CESSIONE: float = 0.5   # della valutazione, nella cessione forzata (gravita' 3)
# Gli interventi dell'allenatore: nome, costo in crediti (per il fattore della serie), probabilita' di pace che aggiungono, affiatamento.
const INTERVENTI: Dictionary = {
	"colloquio": {"n": "Colloquio con i due", "costo": 6.0, "aiuto": 0.25, "chem": 0.0},
	"mediazione": {"n": "Mediazione del club", "costo": 20.0, "aiuto": 0.4, "chem": 0.0},
}
const GRAVITA_INTERVENTO: int = 2   # da «serio» in su l'allenatore puo' intervenire
const AIUTO_MAX: float = 0.75   # la pace non e' mai sicura
const PAUSA: int = 3   # partite senza litigi nuovi dopo che uno si e' chiuso
# Le battute dei due giocatori (le dicono nella vignetta e nell'avviso), una coppia per gravita'; e, una partita prima dell'intervento del club, l'avvertimento.
const FRASI_LITE: Array = [
	["Ma che passaggio era? Così non si gioca!", "Se ti smarcassi ogni tanto, te la passerei!"],
	["Basta, mi hai stufato! Sbagli sempre tu!", "Io? Impara a giocare di squadra!"],
	["Ripetilo se hai il coraggio!", "Lo ripeto quando vuoi!"],
	["Ti faccio nero, vieni qua!", "Ti aspetto, fatti sotto!"],
]
const FRASI_AVVISO: Array[String] = ["Mister, tra noi due non è cambiato niente.", "O ci pensa il club alla prossima partita, o qui non si risolve."]
const FRASI_CRITICO: Array[String] = ["Mister, o se ne va lui o me ne vado io.", "Per una volta siamo d'accordo."]
const TITOLI_LITE: Array[String] = ["Lite nello spogliatoio", "Lite accesa", "Si mettono le mani addosso", "Rissa nello spogliatoio"]
## Cosa succede, per gravita' (la finestra dopo la vignetta): la pena in campo (PENA). Come si risolve sta nella pagina «?», non qui.
const EFFETTI_LITE: Array = [
	["In campo: −1,5 di forma ai due."],
	["In campo: −2,5 di forma ai due."],
	["In campo: −3,5 di forma ai due."],
	["In campo: −5 di forma ai due."],
]
const NOMI: Array[String] = ["lieve", "medio", "serio", "gravissimo"]


## Quanto deve risalire l'affiatamento perche' i due facciano pace da soli: 4 punti a Facile e Medio (un allenamento e due partite bastano), 6 nelle altre difficolta'.
static func salita(sv: StatoCarriera) -> float:
	return SALITA_FACILE if int(Forza.car_diff(sv)["ai"]) <= 1 else SALITA


## La gravita' per un affiatamento: -1 se non c'e' rischio di litigi.
static func gravita(chem: float) -> int:
	var t: int = -1
	for i in SOGLIE.size():
		if chem < SOGLIE[i]:
			t = i
	return t


static func attivo(sv: StatoCarriera) -> Variant:
	var l: Variant = sv.d.get("lit")
	return l if l is Dictionary else null


## I nomi dei due che litigano e sono ancora in rosa (vuota se non c'e' nessun litigio).
static func coppia(sv: StatoCarriera) -> Array:
	var l: Variant = attivo(sv)
	if l == null:
		return []
	return [l["a"], l["b"]].filter(func(n: String) -> bool: return RosaLinee.by_full(sv, n) >= 0)


## Punti di forma in meno in partita per ognuno dei due (0 senza litigio).
static func pena(sv: StatoCarriera) -> float:
	var l: Variant = attivo(sv)
	return float(PENA[int(l["t"])]) if (l != null and not coppia(sv).is_empty()) else 0.0


static func malus_simulata(sv: StatoCarriera) -> float:
	var l: Variant = attivo(sv)
	return float(MALUS_SIMULATA[int(l["t"])]) if (l != null and not coppia(sv).is_empty()) else 0.0


## Dopo ogni partita (da `Dinamica.dyn_after_match`): fa nascere un litigio o fa avanzare quello in corso.
static func dopo_partita(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if RegolePwa.solo_pwa:
		return
	var l: Variant = attivo(sv)
	if l != null:
		_avanza(sv, ctx, l)
		return
	var t: int = gravita(sv.chem)
	if t < 0 or sv.int0("played") < sv.int0("litPausa") or sv.squad.size() < 8 or ctx.rng.prossimo() > float(PROBABILITA[t]):
		return
	var sani: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0)
	if sani.size() < 2:
		return
	var i: int = int(floorf(ctx.rng.prossimo() * sani.size()))
	var a: Dictionary = sani[i]
	sani.remove_at(i)
	var b: Dictionary = sani[int(floorf(ctx.rng.prossimo() * sani.size()))]
	sv.d["litN"] = sv.int0("litN") + 1
	sv.d["lit"] = {"numero": sv.d["litN"], "spesa": 0, "a": a["full"], "b": b["full"], "c0": sv.chem, "n": 0, "t": t}
	var n1: String = Notizie.pname(a)
	var n2: String = Notizie.pname(b)
	sv.d["lit"]["nomi"] = [n1, n2]
	var frasi: Array = FRASI_LITE[t]
	Notizie.alert_add(sv, "mood", "%s: «%s» %s: «%s»" % [n1, frasi[0], n2, frasi[1]], {"imp": true, "act": "lite", "full": a["full"], "data": {"faseLite": TITOLI_LITE[t], "numero": sv.d["litN"]}})
	sv.d["vig"] = {"k": "litigio%d" % t, "t": TITOLI_LITE[t], "s": "", "e": EFFETTI_LITE[t], "f": [a["full"], b["full"]], "r": [[n1, frasi[0]], [n2, frasi[1]]]}


## Quanto e' probabile che i due facciano pace alla prossima partita grazie agli interventi (0 senza interventi).
static func aiuto(sv: StatoCarriera) -> float:
	var l: Variant = attivo(sv)
	return float(l.get("aiuto", 0.0)) if l != null else 0.0


## L'unica proposta per il litigio in corso: "colloquio" se e' serio, "mediazione" se e' gravissimo; "" se non c'e' litigio o e' lieve o medio.
static func intervento(sv: StatoCarriera) -> String:
	var l: Variant = attivo(sv)
	if l == null or coppia(sv).size() < 2 or int(l["t"]) < GRAVITA_INTERVENTO:
		return ""
	return "mediazione" if int(l["t"]) >= 3 else "colloquio"


## L'intervento `id` e' possibile adesso? Ritorna "" se si', altrimenti il motivo.
static func perche_no(sv: StatoCarriera, id: String) -> String:
	var l: Variant = attivo(sv)
	if l == null or coppia(sv).size() < 2:
		return "Non c'è nessun litigio in corso."
	if int(l.get("iv", -1)) == sv.int0("played"):
		return "Hai già fatto un intervento: aspetta la prossima partita."
	if id != intervento(sv):
		return "In questo litigio non serve: si chiariscono da soli o ci pensa il club."
	if sv.cash < costo(sv, id):
		return "Non hai abbastanza crediti."
	return ""


static func costo(sv: StatoCarriera, id: String) -> int:
	return int(Js.arrotonda(float(INTERVENTI[id]["costo"]) * float(Economia.SR_K.get(sv.sr, 1.0))))


## L'allenatore interviene nel litigio in corso. Ritorna il messaggio.
static func intervieni(sv: StatoCarriera, id: String) -> String:
	var no: String = perche_no(sv, id)
	if no != "":
		return no
	var l: Dictionary = attivo(sv)
	var x: Dictionary = INTERVENTI[id]
	var prezzo: int = costo(sv, id)
	sv.cash -= prezzo
	_prepara_lite(sv, l)
	l["spesa"] = int(l["spesa"]) + prezzo
	l["iv"] = sv.int0("played")
	l["aiuto"] = minf(AIUTO_MAX, float(l.get("aiuto", 0.0)) + float(x["aiuto"]))
	if float(x["chem"]) != 0.0:
		Forza.cambia_chem(sv, float(x["chem"]))
	return "%s fatto: alla prossima partita la probabilità che facciano pace è del %d%%." % [x["n"], int(Js.arrotonda(float(l["aiuto"]) * 100.0))]


static func _chiudi(sv: StatoCarriera) -> void:
	sv.d["lit"] = null
	sv.d["litPausa"] = sv.int0("played") + PAUSA
	_chiudi_avvisi(sv)


## Le decisioni di un litigio finito non restano nella Posta (prima restavano aperte finche' ne nasceva un altro).
static func _chiudi_avvisi(sv: StatoCarriera) -> void:
	for x in sv.d.get("alerts", []):
		if x.get("act") == "lite":
			x["done"] = 1


## Le vecchie carriere non registravano il totale pagato prima dell’aggiornamento.
static func _prepara_lite(sv: StatoCarriera, l: Dictionary) -> void:
	if not l.has("numero"):
		sv.d["litN"] = sv.int0("litN") + 1
		l["numero"] = sv.d["litN"]
	if not l.has("spesa"):
		l["parziale"] = l.has("iv")
		l["spesa"] = 0


## L’esito resta in Posta anche dopo aver chiuso il riepilogo.
static func _esito(sv: StatoCarriera, l: Dictionary, testo: String, motivo: String, via: String = "", incasso: int = 0) -> void:
	var dati: Dictionary = {"faseLite": "Litigio concluso", "numero": l["numero"], "coppia": " · ".join(l.get("nomi", [l["a"], l["b"]])),
		"motivo": motivo, "spesa": l["spesa"], "parziale": l.get("parziale", false), "via": via, "incasso": incasso}
	Notizie.alert_add(sv, "mood", testo, {"imp": true, "data": dati})
	sv.d["esitoLite"] = dati
	if sv.d.get("vig") is Dictionary and str(sv.d["vig"]["k"]).begins_with("litigio"):
		sv.d.erase("vig")


static func _avanza(sv: StatoCarriera, ctx: ContestoCarriera, l: Dictionary) -> void:
	_prepara_lite(sv, l)
	var a: int = RosaLinee.by_full(sv, str(l["a"]))
	var b: int = RosaLinee.by_full(sv, str(l["b"]))
	if a < 0 or b < 0:   # uno dei due non e' piu' in squadra
		sv.d["lit"] = null
		_chiudi_avvisi(sv)
		var nomi: Array = l.get("nomi", [l["a"], l["b"]])
		_esito(sv, l, "Uscita dalla rosa", "Uscita dalla rosa", " · ".join(nomi) if a < 0 and b < 0 else nomi[0 if a < 0 else 1])
		return
	var n1: String = Notizie.pname(sv.squad[a])
	var n2: String = Notizie.pname(sv.squad[b])
	l["nomi"] = [n1, n2]
	l["t"] = maxi(int(l["t"]), gravita(sv.chem))   # se l'affiatamento scende ancora il litigio si aggrava
	var t: int = int(l["t"])
	l["n"] = int(l["n"]) + 1
	var spinta: float = float(l.get("aiuto", 0.0))
	if spinta > 0.0:   # il caso si estrae solo se c'e' stato un intervento: senza, la partita resta quella di prima
		if ctx.rng.prossimo() < spinta:
			_chiudi(sv)
			sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
			_esito(sv, l, "%s e %s hanno fatto pace dopo il tuo intervento." % [n1, n2], "Pace dopo il tuo intervento")
			return
		l["aiuto"] = spinta * 0.5   # l'effetto di un intervento svanisce, non si accumula senza limite
	if t <= 1 and (sv.chem >= float(l["c0"]) + salita(sv) or sv.chem >= PACE_ALTA):
		_chiudi(sv)
		sv.mor = clampf(sv.mor + 2.0, 0.0, 100.0)
		_esito(sv, l, "%s e %s hanno fatto pace da soli: l’affiatamento è risalito." % [n1, n2], "Pace spontanea")
	elif int(l["n"]) >= int(PARTITE_MAX[t]):
		_il_club_interviene(sv, l, a, b, n1, n2)
	elif int(l["n"]) == int(PARTITE_MAX[t]) - 1:
		var rischio_cessione: bool = _rischio_cessione(sv, t)
		var frasi: Array[String] = FRASI_CRITICO if rischio_cessione else FRASI_AVVISO
		_chiudi_avvisi(sv)   # il pulsante dell'intervento passa all'avviso nuovo
		Notizie.alert_add(sv, "mood", "%s: «%s» %s: «%s»" % [n1, frasi[0], n2, frasi[1]], {"imp": true, "act": "lite", "full": l["a"], "data": {"faseLite": TITOLI_LITE[t], "numero": l["numero"]}})
		var avviso: String = "Se la lite continua, dopo la prossima partita il club interverrà gratis."
		if rischio_cessione:   # l'avviso critico: chi verrebbe ceduto, e che c'e' ancora una partita per intervenire
			var via: Dictionary = _da_cedere(sv, a, b)
			avviso = "Senza pace alla prossima partita, il club cederà %s a metà valore." % Notizie.pname(via)
			Notizie.alert_add(sv, "mood", "Situazione critica: se %s e %s non fanno pace entro la prossima partita, il club cederà %s a metà del suo valore. Intervieni dalla Posta." % [n1, n2, Notizie.pname(via)], {"imp": true, "data": {"faseLite": TITOLI_LITE[t], "numero": l["numero"]}})
		sv.d["vig"] = {"k": "litigio%d" % t, "t": TITOLI_LITE[t], "s": avviso, "e": [], "f": [str(l["a"]), str(l["b"])], "r": [[n1, frasi[0]], [n2, frasi[1]]]}


## Chi il club cederebbe: quello con l'Overall piu' basso.
static func _da_cedere(sv: StatoCarriera, a: int, b: int) -> Dictionary:
	return sv.squad[a] if Overall.ovr_x(sv.squad[a]) <= Overall.ovr_x(sv.squad[b]) else sv.squad[b]


static func _rischio_cessione(sv: StatoCarriera, t: int) -> bool:
	return t >= 3 and sv.squad.size() > RosaLinee.SQ_MIN + 1


static func _il_club_interviene(sv: StatoCarriera, l: Dictionary, a: int, b: int, n1: String, n2: String) -> void:
	var t: int = int(l["t"])
	_chiudi(sv)
	if _rischio_cessione(sv, t):
		var via: Dictionary = _da_cedere(sv, a, b)
		var incasso: int = int(Js.arrotonda(float(Economia.sell_value(sv, via)) * QUOTA_CESSIONE))
		VitaGiocatori.keep_former(sv, via)
		sv.cash += incasso
		VitaGiocatori.leave_squad(sv, [via["full"]])
		sv.chem = clampf(sv.chem + float(AFFIATAMENTO_CLUB[3]), 0.0, 100.0)
		sv.mor = clampf(sv.mor - 3.0, 0.0, 100.0)
		_esito(sv, l, "Il litigio tra %s e %s è fuori controllo: il club cede %s (incassa solo %d crediti, metà del suo valore). Lo spogliatoio ritrova un po’ di calma." % [n1, n2, Notizie.pname(via), incasso], "Cessione forzata", Notizie.pname(via), incasso)
		return
	sv.chem = clampf(sv.chem + float(AFFIATAMENTO_CLUB[t]), 0.0, 100.0)
	_esito(sv, l, "Il club è intervenuto nel litigio tra %s e %s: incontro con i due giocatori, affiatamento in risalita." % [n1, n2], "Incontro organizzato dal club")
