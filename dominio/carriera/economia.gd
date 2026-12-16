class_name Economia
extends RefCounted
## Crediti, prezzi, stipendi e strutture del club. PWA: SR_K (30-carriera/04-rosa-linee.js), priceOf, sellPct, sellValue, repCap, wageOf, promoPrize, wageSeason, wageBill, wagePart, wageRes,
## FAC, facCost, facRecovery, facInjuryK, buyFac (30-carriera/05-economia.js). L'incasso delle partite (matchMoney) e il bilancio previsionale arrivano con le loro tappe.

## Peso della serie nei premi e negli stipendi. PWA: SR_K, piu' una voce per ogni livello delle leghe europee (lnRegTier: «BE.N1», «DE.D2»...).
static var SR_K: Dictionary = _sr_k_iniziale()

static func _sr_k_iniziale() -> Dictionary:
	var out: Dictionary = {"C": 1.0, "B": 1.3, "A": 1.65, "U": 1.65, "UW": 1.65, "UM": 1.65}   # UM: solo app, come le altre leghe USA
	var liv: Dictionary = FormatiLeghe.livelli_registrati()
	for k in liv:
		out[k] = float(liv[k]["t"]["k"])
	return out


const WAGE_FULL: int = 14
const WAGE_HALF: int = 20
const FAC_MAX: int = 5
# Solo app: il fattore d'eta' del prezzo a 30 e 31 anni. Nella PWA si passa da 1 a 0,55 in un compleanno, mentre il calo fisico comincia piano a 30 anni.
const PREZZO_30: float = 0.85
const PREZZO_31: float = 0.7
const FAC: Dictionary = {
	"camp": ["Centro sportivo", "Allenati meglio e limita gli infortuni"],
	"viv": ["Vivaio e osservatori", "Trova più giovani e spendi meno per osservarli"],
	"stad": ["Tribune", "Migliora il campo, ospita più tifosi e incassa dagli affitti"],
}
const FAC_BASE_VALUES: Array[int] = [40, 55, 75, 100, 125]   # il valore storico delle strutture: serve agli affitti dello stadio
const FAC_PRICES_PWA: Array[int] = [45, 60, 80, 105, 140]
const FAC_PRICES: Array[int] = [45, 60, 80, 135, 220]
const FAC_RECOVERY: Array[int] = [0, 0, 1, 1, 2, 3]


## Il listino è comune a tutti i club. I migliori restano più costosi
## anche quando si acquista da un campionato con poche divisioni.
static func fattore_cartellino(v: float) -> float:
	if RegolePwa.solo_pwa:
		return 1.0
	return 0.36 + 0.44 * clampf((v - 82.0) / 11.0, 0.0, 1.0)


## PWA: priceOf(o). Il prezzo di un giocatore: Overall, margine di crescita, eta'.
static func price_of(o: Dictionary) -> int:
	var v: float = Overall.ovr_x(o)
	var pr: Array = Progressione.pot_range(o, false)   # il valore non dipende dalla forbice frenata che si mostra
	var pm: float = (float(pr[0]) + float(pr[1])) / 2.0
	var base: float = maxf(0.0, v - 34.0)
	var eta: float = 1.25 if o["age"] <= 21 else (0.55 if o["age"] >= 31 else 1.0)
	if not RegolePwa.solo_pwa and (int(o["age"]) == 30 or int(o["age"]) == 31):   # solo app: il valore cala per gradi, come il fisico (docs/DIFFERENZE-NOTE.md)
		eta = PREZZO_30 if int(o["age"]) == 30 else PREZZO_31
	return int(maxf(3.0, Js.arrotonda(base * base / 11.0 * fattore_cartellino(v) * eta * (1.0 + maxf(0.0, pm - v) / 60.0))))


## PWA: sellPct(). La prima cessione immediata della stagione rende il 40%, ogni altra 4 punti in meno fino al 16%.
static func sell_pct(sv: StatoCarriera) -> float:
	return maxf(0.16, 0.4 - 0.04 * float(sv.int0("sellN")))


## PWA: sellValue(o). Chi ha annunciato il ritiro vale poco, un infortunato un po' meno.
static func sell_value(sv: StatoCarriera, o: Dictionary) -> int:
	var ritiro: float = 0.35 if int(o.get("ret", 0)) == 1 else 1.0
	var inf: float = 0.8 if int(o.get("inj", 0)) != 0 else 1.0
	var scadenza: float = Contratti.SCONTO_SCADENZA if (not RegolePwa.solo_pwa and o.get("ctr") != null and int(o["ctr"]) <= 1) else 1.0   # solo app: chi e' in scadenza vale meno (Contratti)
	return int(Js.arrotonda(float(price_of(o)) * sell_pct(sv) * ritiro * inf * scadenza))


## PWA: repCap(). Overall massimo dei giocatori disposti a venire, in base alla reputazione.
static func rep_cap(sv: StatoCarriera) -> float:
	var limite: float = 48.0 + sv.rep * 0.5
	if RegolePwa.solo_pwa or sv.team.is_empty():
		return limite
	# Anche una debuttante deve poter ingaggiare le riserve della categoria.
	# Il riferimento iniziale dei rivali evita di alzare il limite con i propri acquisti.
	limite = maxf(limite, limite_progetto(sv))
	var livelli: Dictionary = sv.d.get("bacini_potenziale", {})
	var valori: Array = []
	for n in EconomiaPartita.eco_peers(sv):
		if n != sv.team and livelli.has(n):
			valori.append(float(livelli[n]))
	if valori.is_empty():
		return limite
	valori = Js.ordina_stabile(valori, func(a: float, b: float) -> float: return a - b)
	if Stagione.serie_inferiore(sv):
		# La mediana inferiore è un riferimento stabile. Un punto per livello di Centro e Vivaio.
		var mediana_bassa: float = valori[floori(0.5 * float(valori.size() - 1))]
		var strutture: int = sv.fac_lv("camp") + sv.fac_lv("viv")
		return maxf(limite, floorf(mediana_bassa) + float(strutture) - 1.0)
	var quartile: float = valori[floori(0.25 * float(valori.size() - 1))]
	return maxf(limite, floorf(quartile) - 1.0)


## PWA: wageOf(o). Lo stipendio per partita di un giocatore, secondo l'Overall (e l'eventuale aumento p.raise).
static func wage_of(o: Dictionary) -> float:
	var x: float = maxf(0.0, Overall.ovr_x(o) - 40.0)
	var raise: float = float(o["raise"]) if o.get("raise") else 0.0
	var rinnovo: float = 0.0 if RegolePwa.solo_pwa else float(o.get("rinn", 0.0))   # solo app: l'aumento ottenuto ai rinnovi (Contratti)
	return (4.0 + x * x / 50.0) * (1.0 + raise) * (1.0 + rinnovo)


## PWA: promoPrize(sr). Premio della lega a chi sale di categoria.
static func promo_prize(sr: String) -> int:
	return int(Js.arrotonda(150.0 * float(SR_K.get(sr, 1.0))))


## PWA: wageW(i). Quota pagata dello stipendio per posizione (0 = il piu' alto).
static func wage_w(i: int) -> float:
	return 1.0 if i < WAGE_FULL else (0.5 if i < WAGE_HALF else 0.25)


## PWA: wageSeason(list). I 14 stipendi piu' alti per intero, le riserve a meta' e un quarto.
static func wage_season(lista: Array) -> float:
	var v: Array = lista.map(func(o: Dictionary) -> float: return wage_of(o))
	v = Js.ordina_stabile(v, func(a: float, b: float) -> float: return b - a)
	var tot: float = 0.0
	for i in v.size():
		tot += v[i] * wage_w(i)
	return tot


## PWA: wageBill(). Il monte stipendi a partita della tua rosa.
static func wage_bill(sv: StatoCarriera) -> int:
	return int(Js.arrotonda(wage_season(sv.squad) / 15.0))


## PWA: wagePart(p). Quota dello stipendio pagata per il giocatore in posizione `idx` della rosa.
static func wage_part(sv: StatoCarriera, idx: int) -> float:
	if sv.squad.size() <= WAGE_FULL:
		return 1.0
	var ids: Array = range(sv.squad.size())
	ids = Js.ordina_stabile(ids, func(a: int, b: int) -> float: return wage_of(sv.squad[b]) - wage_of(sv.squad[a]))
	return wage_w(ids.find(idx))


## PWA: wageRes(p). Riserva: oltre i 14 stipendi piu' alti.
static func wage_res(sv: StatoCarriera, idx: int) -> bool:
	return wage_part(sv, idx) < 1.0


## PWA: facTotalCost(lv). Quanto sono costati i primi `lv` livelli.
static func fac_total_cost(lv: int) -> int:
	var t: int = 0
	for i in mini(lv, FAC_BASE_VALUES.size()):
		t += FAC_BASE_VALUES[i]
	return t


## Solo app (revisione di dicembre 2026): in Serie A, dopo 2-3 stagioni, tutte le strutture erano gia' al massimo e la cassa cresceva senza uno scopo (simulazione: da 188 a 3530 crediti in 8 anni).
## Prezzo e manutenzione delle strutture seguono il peso della serie (SR_K: C 1, B 1,3, A 1,65): FAC_SERIE ne amplifica lo scarto da 1, cosi' in A costano 2,5 volte, in B 1,7, in C come prima.
const FAC_SERIE: float = 2.3


## Il moltiplicatore di prezzo e manutenzione delle strutture per la serie (1 nelle regole della PWA).
static func fac_k(sv: StatoCarriera) -> float:
	if RegolePwa.solo_pwa:
		return 1.0
	return maxf(1.0, 1.0 + (float(SR_K.get(sv.sr, 1.0)) - 1.0) * FAC_SERIE)   # mai meno che in Serie C


## PWA: facUpkeep(next) (30-carriera/11-carriera-dinamica.js). La manutenzione a partita di centro sportivo e vivaio (`next`: la struttura che si sta per migliorare).
static func fac_upkeep(sv: StatoCarriera, next: String = "") -> int:
	return int(Js.arrotonda(float(sv.fac_lv("camp") + sv.fac_lv("viv") + (1 if next == "camp" or next == "viv" else 0)) * 0.2 * fac_k(sv)))


## Adeguamenti ai margini osservati nei diversi campionati.
## Solo dal terzo livello. Acquisto e preventivo usano lo stesso listino.
const COSTI_LOCALI: Dictionary = {
	"FR.N2": 0.82, "FR.N1": 0.90,
	"U": 0.88, "UW": 0.88, "UM": 0.88,
	"DE.D3": 1.10, "DE.D2": 1.10, "BEW.N1": 1.08,
}


## PWA: facCost(k). Prezzo del prossimo livello della struttura (0 se non esiste o e' al massimo).
static func fac_cost(sv: StatoCarriera, k: String) -> int:
	if not FAC.has(k):
		return 0
	var lv: int = sv.fac_lv(k)
	var prezzi: Array[int] = FAC_PRICES_PWA if RegolePwa.solo_pwa else FAC_PRICES
	var locale: float = 1.0 if RegolePwa.solo_pwa or lv < 2 else float(COSTI_LOCALI.get(sv.sr, 1.0))
	return int(Js.arrotonda(float(prezzi[lv]) * fac_k(sv) * locale)) if lv < prezzi.size() else 0


## PWA: facRecovery(). Condizione recuperata in piu' a settimana grazie al centro sportivo.
static func fac_recovery(sv: StatoCarriera) -> int:
	return FAC_RECOVERY[mini(sv.fac_lv("camp"), FAC_RECOVERY.size() - 1)]


## PWA: facInjuryK(). Quanto il centro sportivo riduce gli infortuni.
static func fac_injury_k(sv: StatoCarriera) -> float:
	return 1.0 - 0.08 * float(sv.fac_lv("camp"))


## PWA: buyFac(k). Compra il livello successivo; false se non c'e' o non bastano i crediti.
static func buy_fac(sv: StatoCarriera, k: String) -> bool:
	var c: int = fac_cost(sv, k)
	if c == 0 or sv.cash < c:
		return false
	sv.cash -= c
	var fac: Dictionary = sv.d.get("fac", {})
	fac[k] = int(fac.get(k, 0)) + 1
	sv.d["fac"] = fac
	Notizie.news(sv, "Struttura migliorata: %s al livello %d." % [FAC[k][0], fac[k]])
	return true


## A strutture complete il club può finanziare un programma facoltativo per
## la sola stagione corrente. Nessun rinnovo o addebito automatico.
static func strutture_complete(sv: StatoCarriera) -> bool:
	for k in FAC:
		if sv.fac_lv(k) < FAC_MAX:
			return false
	return true


static func costo_preparazione(sv: StatoCarriera) -> int:
	return int(Js.arrotonda(100.0 * float(SR_K.get(sv.sr, 1.0))))


static func preparazione_attiva(sv: StatoCarriera) -> bool:
	return not RegolePwa.solo_pwa and sv.int0("preparazioneClub") == sv.season and sv.season > 0


static func puo_preparare(sv: StatoCarriera) -> bool:
	return not RegolePwa.solo_pwa and not preparazione_attiva(sv) and strutture_complete(sv) and Stagione.regular_phase(sv) and sv.cash >= costo_preparazione(sv) and not sv.d.get("fired") is Dictionary


static func finanzia_preparazione(sv: StatoCarriera) -> bool:
	if not puo_preparare(sv):
		return false
	sv.cash -= costo_preparazione(sv)
	sv.d["preparazioneClub"] = sv.season
	Notizie.news(sv, "Preparazione personalizzata finanziata fino a fine stagione.")
	return true


const PAUSA_ATTIVITA_SQUADRA: int = 3
const ATTIVITA_SQUADRA: Dictionary = {
	"cena": {"nome": "Cena di squadra", "prezzo": 15, "intesa": 5.0},
	"vacanza": {"nome": "Vacanza di squadra", "prezzo": 32, "intesa": 12.0},
}


static func costo_attivita(sv: StatoCarriera, id: String) -> int:
	return int(Js.arrotonda(float(ATTIVITA_SQUADRA[id]["prezzo"]) * float(SR_K[sv.sr])))


static func attesa_attivita(sv: StatoCarriera) -> int:
	return maxi(0, sv.int0("prossimaAttivitaSquadra") - sv.int0("played"))


static func organizza_attivita(sv: StatoCarriera, id: String) -> bool:
	if not ATTIVITA_SQUADRA.has(id) or sv.chem >= 100.0 or attesa_attivita(sv) > 0:
		return false
	var costo: int = costo_attivita(sv, id)
	if sv.cash < costo:
		return false
	sv.cash -= costo
	sv.chem = minf(100.0, sv.chem + float(ATTIVITA_SQUADRA[id]["intesa"]))
	sv.d["prossimaAttivitaSquadra"] = sv.int0("played") + PAUSA_ATTIVITA_SQUADRA
	return true


## Riferimento nazionale dei sette titolari, fissato nei bacini a inizio carriera.
## Se una squadra è molto avanti, lascia spazio per avvicinarsi anche alla prima.
static func riferimento_nazionale(sv: StatoCarriera) -> float:
	if RegolePwa.solo_pwa or sv.team.is_empty() or sv.squad.is_empty():
		return 0.0
	var livelli: Dictionary = sv.d.get("bacini_potenziale", {})
	if livelli.size() < 4:
		return 0.0
	var v: Array = Js.ordina_stabile(livelli.values(), func(a: float, b: float) -> float: return a - b)
	return maxf(float(v[-3]), float(v[-1]) - 3.0)


## Il vivaio estende il raggio di ricerca. L'interesse dei giocatori resta
## limitato dal livello della squadra e dalla presenza di un progetto credibile.
static func limite_progetto(sv: StatoCarriera) -> float:
	var obiettivo: float = riferimento_nazionale(sv)
	if obiettivo <= 0.0:
		return 0.0
	var livello: float = Forza.squad_level(sv)
	return minf(obiettivo, livello + 6.0 + sv.fac_lv("viv"))
