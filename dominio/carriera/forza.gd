class_name Forza
extends RefCounted
## La forza delle squadre in carriera. PWA: teamPow, teamLevel (30-carriera/04-rosa-linee.js); teamFormB, squadPower, squadLevel, myPow, matchPow, myLinesLevel, matchLevel, carDiff, carLen,
## PW_MY (30-carriera/10-partita-avvio.js); LINE_REF (10-sim/21-due-linee.js).

const PW_MY: float = 0.6   # unica taratura sulla potenza della tua squadra in partita (punti fissi G1-G6 della PWA)
const LINE_REF: float = 3.0
const MOR_ALTO: float = 70.0   # da qui il morale e' «alto»: allenamenti piu' produttivi, meno richieste di premi, imprevisti positivi
const CAR_DIFF: Dictionary = {
	"easy": {"name": "Facile", "n": 1, "ai": 0, "txt": "Allenamenti a ogni partita. Avversarie che scelgono in modo semplice."},
	"med": {"name": "Medio", "n": 1, "ai": 1, "txt": "Allenamenti a ogni partita. Avversarie che leggono i mismatch e si adattano un po’ al tuo gioco, con +2 a tutte le statistiche."},
	"hard": {"name": "Difficile", "n": 2, "ai": 2, "txt": "Allenamenti una volta ogni 2 partite. Avversarie che decidono, si posizionano e reagiscono meglio, con +4 a tutte le statistiche."},
	"xtr": {"name": "Estrema", "n": 3, "ai": 3, "txt": "Avversarie ancora più attente, con +6 a tutte le statistiche; la traiettoria del lancio si vede solo all’inizio."},
	"dyn": {"name": "Dinamica", "txt": "Parte da Medio. Ogni tre gare, anche simulate, sale con tre vittorie, scende con tre sconfitte o con due se il saldo degli scarti è pesante. Negli altri casi resta stabile. Può superare Estrema, fino a Estrema +5. In Dinamica non si vincono riconoscimenti."},
}
const CAR_DIFF_ORDINE: Array[String] = ["easy", "med", "hard", "xtr"]   # le difficolta' fisse, dalla piu' facile
const CAR_DIFF_SCELTE: Array[String] = ["easy", "med", "hard", "xtr", "dyn"]   # i pulsanti delle schermate
## Difficolta' Dinamica (solo app, docs/PROPOSTA-DIFFICOLTA-DINAMICA.md): il contatore `dynP` si aggiorna ogni tre gare,
## 3 tacche per livello, da 0 (Facile) a 24 (Estrema +5). Una carriera nuova parte da Medio. Il motore riceve il livello decimale dynP / 3 (Difficolta).
const DYN: String = "dyn"
const DYN_TACCHE: int = 3
const DYN_MAX: int = 24
const DYN_INIZIO: int = 3


# Partita rapida dell'utente in Carriera. Il motore in campo conserva i
# propri bonus. Qui l'effetto congiunto di statistiche e IA entra una sola
# volta, come scarto al centro della curva. Stesso calcolo per il bilancio.
const SIM_PESO: float = 0.30
# A parità effettiva nella gara a 7 mete: 61,4 / 47,0 / 37,3 / 32,3%.
# A Estrema il centro tiene tutte e tre le durate (5, 7, 9) fra 30 e 35%.
const SIM_CENTRO: Array[float] = [0.85, -0.22, -0.95, -1.355]
const SIM_TETTO: float = -4.20
# Chi e' nettamente piu' forte: in campo con 8 punti in piu' si vince 9 volte su 10 e con 13 quasi sempre, mentre la simulata si fermava all'85-91%. Da SIM_NETTO in su (piu' meta' del
# bonus della difficolta', che l'avversaria ha anche in campo) il vantaggio cresce di piu'; sotto non cambia niente.
const SIM_NETTO: float = 8.0
const SIM_NETTO_PASSO: float = 0.30        # per i primi SIM_NETTO_PIENO punti oltre la soglia
const SIM_NETTO_PIENO: float = 4.0
const SIM_NETTO_CODA: float = 0.10         # ...e per quelli dopo
const SIM_VANTAGGIO_MAX: float = 4.2
const SIM_NETTO_MAX: float = 2.2


## A Difficile si attenua lo svantaggio di chi simula in una serie con promozioni.
## In Dinamica il correttivo sfuma tra i gradini adiacenti.
static func sostegno(sv: StatoCarriera, livello: float) -> float:
	if sv == null or livello <= 1.0 or livello >= 3.0 or not Stagione.serie_inferiore(sv):
		return 0.0
	return 0.25 * maxf(0.0, 1.0 - absf(livello - 2.0))


static func scarto_rapido(divario: float, cd: Dictionary, sv: StatoCarriera = null) -> float:
	var livello: float = float(cd.get("liv", cd["ai"]))
	# Oltre sei punti la rosa continua a contare, ma con rendimenti decrescenti.
	var vicino: float = clampf(divario, -6.0, 6.0)
	var vantaggio: float = SIM_PESO * vicino + 0.12 * (divario - vicino)
	# Chi ha costruito una rosa superiore può sfruttarla anche in massima serie.
	# La coda resta a rendimenti decrescenti e il tetto non cambia.
	var inferiore: bool = sv != null and Stagione.serie_inferiore(sv)
	var premio: float = 0.06 + (0.0 if inferiore else 0.05 * clampf(livello - 1.0, 0.0, 1.0))
	# Nelle leghe senza promozioni la favorita può già puntare al titolo
	# dalla prima stagione. Da Medio a Difficile sfuma il solo premio aggiuntivo.
	var unica: bool = sv != null and (Mondo.is_us(sv) or (Mondo.is_ln(sv) and StagioneLega.tiers(sv).size() == 1))
	var quota: float = clampf(2.0 - livello, 0.0, 1.0) if unica else 1.0
	vantaggio += quota * (premio * maxf(0.0, vicino) + 0.05 * maxf(0.0, divario - vicino))
	var oltre: float = maxf(0.0, divario - SIM_NETTO - 0.5 * float(cd.get("plus", 0.0)))
	var netto: float = minf(SIM_NETTO_MAX, SIM_NETTO_PASSO * minf(oltre, SIM_NETTO_PIENO) + SIM_NETTO_CODA * maxf(0.0, oltre - SIM_NETTO_PIENO))
	return clampf(vantaggio, -SIM_VANTAGGIO_MAX, SIM_VANTAGGIO_MAX) + netto + Difficolta.scala(SIM_CENTRO, livello, SIM_TETTO) + sostegno(sv, livello)


static func _inj(p: Dictionary) -> bool:
	return int(p.get("inj", 0)) != 0


## PWA: carDiff(). {name, n, plus, ai}: ritmo degli allenamenti, vantaggio delle avversarie e livello dell'IA.
static func car_diff(sv: StatoCarriera) -> Dictionary:
	var k: String = str(sv.d.get("diff")) if sv.d.get("diff") else "easy"
	if not CAR_DIFF.has(k) or (k == DYN and RegolePwa.solo_pwa):
		k = "easy"
	if k == DYN:
		return _car_diff_dinamica(sv)
	var d: Dictionary = (CAR_DIFF[k] as Dictionary).duplicate()
	if RegolePwa.solo_pwa and k in ["med", "hard"]:
		d["n"] += 1
	d["plus"] = Punto.DIFF_PLUS[CAR_DIFF_ORDINE.find(k)]
	return d


## La Dinamica: ritmo degli allenamenti, affiatamento e litigi seguono il livello intero (`ai`, fermo a Estrema); bonus delle avversarie e IA seguono il livello decimale (`liv`).
static func _car_diff_dinamica(sv: StatoCarriera) -> Dictionary:
	var p: int = dyn_punti(sv)
	var d: Dictionary = (CAR_DIFF[CAR_DIFF_ORDINE[mini(CAR_DIFF_ORDINE.size() - 1, _dyn_gradino(p))]] as Dictionary).duplicate()
	var l: float = float(p) / float(DYN_TACCHE)
	d["name"] = "Dinamica · %s" % dyn_nome(p)
	d["txt"] = CAR_DIFF[DYN]["txt"]
	d["plus"] = Difficolta.plus(l)
	d["liv"] = l
	d["dyn"] = true
	return d


## Il contatore della Dinamica. Senza `dynP` (carriera mai giocata in Dinamica) vale il livello della difficolta' fissa scelta, o Medio.
static func dyn_punti(sv: StatoCarriera) -> int:
	var p: Variant = sv.d.get("dynP")
	if p is int or p is float:
		return clampi(int(p), 0, DYN_MAX)
	var i: int = CAR_DIFF_ORDINE.find(str(sv.d.get("diff")))
	return DYN_INIZIO if i < 0 else i * DYN_TACCHE


static func _dyn_gradino(p: int) -> int:
	return floori(float(p) / float(DYN_TACCHE))


## Peso del risultato di una partita a `durata` punti finita `su` a `so`: 1 tacca, 2 con uno scarto di almeno meta' della durata (per eccesso).
static func dyn_passo(durata: int, su: int, so: int) -> int:
	if su == so:
		return 0
	var largo: bool = absi(su - so) >= int(ceilf(float(durata) / 2.0))
	return (2 if largo else 1) * (1 if su > so else -1)


## Aggiorna le tacche ogni tre gare giocate in Dinamica, anche tra stagioni diverse. Ritorna la frase da mostrare se cambia il livello, altrimenti "".
static func dyn_aggiorna(sv: StatoCarriera, durata: int, su: int, so: int) -> String:
	var da: int = dyn_punti(sv)
	# Una serie di tre gare permette di consolidare un miglioramento.
	# Due vittorie mantengono il livello. Per salire occorre un filotto.
	var partite: int = clampi(sv.int0("dynGare"), 0, 2) + 1
	var vinte: int = clampi(sv.int0("dynVinte"), 0, partite - 1) + int(su > so)
	var margine: int = clampi(sv.int0("dynScarto"), -4, 4) + dyn_passo(durata, su, so)
	if partite < 3:
		sv.d["dynGare"] = partite
		sv.d["dynVinte"] = vinte
		sv.d["dynScarto"] = margine
		return ""
	sv.d.erase("dynGare")
	sv.d.erase("dynVinte")
	sv.d.erase("dynScarto")
	var passo: int = 0
	if vinte == 3:
		passo = 2 if margine >= 5 else 1
	elif vinte == 0 or (vinte == 1 and margine <= -2):
		passo = -2 if margine <= -5 else -1
	var a: int = clampi(da + passo, 0, DYN_MAX)
	sv.d["dynP"] = a
	if _dyn_gradino(a) == _dyn_gradino(da):
		return ""
	return ("Difficoltà dinamica: sali a %s." if a > da else "Difficoltà dinamica: scendi a %s.") % dyn_nome(a)


## Il nome del livello: Facile, Medio, Difficile, Estrema, Estrema +1 ... +5.
static func dyn_nome(p: int) -> String:
	var gr: int = _dyn_gradino(clampi(p, 0, DYN_MAX))
	if gr < CAR_DIFF_ORDINE.size():
		return str(CAR_DIFF[CAR_DIFF_ORDINE[gr]]["name"])
	return "Estrema +%d" % (gr - CAR_DIFF_ORDINE.size() + 1)


## Dove sei arrivato in Dinamica, per le Impostazioni: il livello e le tacche verso il successivo.
static func dyn_stato(sv: StatoCarriera) -> String:
	var p: int = dyn_punti(sv)
	if p >= DYN_MAX:
		return "Livello attuale: %s, il più alto." % dyn_nome(p)
	return "Livello attuale: %s. Tacche verso %s: %d su %d." % [dyn_nome(p), dyn_nome((_dyn_gradino(p) + 1) * DYN_TACCHE), p % DYN_TACCHE, DYN_TACCHE]


## PWA: carLen(). Durata delle partite di carriera: 5, 7 o 9 punti.
static func car_len(sv: StatoCarriera) -> int:
	return Durata.len_ok(sv.int0("len"))


## PWA: teamFormB(). Bonus (o malus) di forma: intesa e morale.
static func team_form_b(sv: StatoCarriera) -> float:
	return clampf((sv.chem - 50.0) / 50.0 * 0.9 + (sv.mor - 50.0) / 50.0 * 0.6, -1.5, 1.5)


## Con il morale alto ci si impegna di piu' in allenamento: da 70 in su i punti guadagnati crescono fino al 15% in piu' (scelta dell'app, docs/DIFFERENZE-NOTE.md). Sotto 70 vale 1.
static func mor_allenamento(sv: StatoCarriera) -> float:
	if RegolePwa.solo_pwa:
		return 1.0
	return 1.0 + clampf((sv.mor - MOR_ALTO) / (100.0 - MOR_ALTO), 0.0, 1.0) * 0.15


## Piu' sali di difficolta' e piu' e' facile perdere affiatamento e difficile guadagnarlo (scelta dell'app, docs/DIFFERENZE-NOTE.md). Indice = Forza.car_diff(sv)["ai"].
const CHEM_GUADAGNO: Array = [1.0, 0.9, 0.8, 0.7]
const CHEM_PERDITA: Array = [1.0, 1.15, 1.3, 1.5]


## Cambia l'affiatamento di `delta` (positivo o negativo) tenendo conto della difficolta'. Con le regole della PWA (test di parita') il valore e' quello di prima.
static func cambia_chem(sv: StatoCarriera, delta: float) -> void:
	var f: float = 1.0
	if not RegolePwa.solo_pwa:
		var i: int = clampi(int(car_diff(sv)["ai"]), 0, 3)
		f = float((CHEM_GUADAGNO if delta > 0.0 else CHEM_PERDITA)[i])
	sv.chem = clampf(sv.chem + delta * f, 0.0, 100.0)


## Una sconfitta pesa sul gruppo anche quando il morale è già basso.
static func spogliatoio_dopo_partita(sv: StatoCarriera, vittoria: bool) -> void:
	var vecchie_regole: bool = RegolePwa.solo_pwa
	var delta: float = 6.0 if vittoria else (-5.0 if vecchie_regole else -8.0)
	var recupero: float = 0.1 if vittoria or vecchie_regole else 0.045
	sv.mor = clampf(sv.mor + delta + (60.0 - sv.mor) * recupero - EconomiaPartita.red_pen(sv), 0.0, 100.0)
	cambia_chem(sv, 0.5 if vecchie_regole else (1.5 if vittoria else -2.5))


## PWA: squadPower(). Potenza della tua squadra: tutta la rosa, senza penalita' di giornata.
static func squad_power(sv: StatoCarriera) -> float:
	return Potenza.power_of_vals(sv.squad.map(func(p: Dictionary) -> float: return Potenza.mean9(p)))


## PWA: squadLevel(). Livello dei tuoi 7 titolari (3 handler e 4 cutter).
static func squad_level(sv: StatoCarriera) -> float:
	var b: Array = Potenza.pick_seven(sv.squad, func(p: Dictionary) -> String: return Overall.role_r(p), Potenza.mean9)
	var t: float = 0.0
	for p in b:
		t += Potenza.mean9(p)
	return t / b.size()


static func _squadra(n: String) -> Variant:
	var team: Dictionary = Dati.italia()["team"]
	return team.get(n)


## PWA: teamPow(n). Potenza di una squadra (la tua, quella del computer o, senza rosa, la forza statica del club portata alla scala della potenza).
static func team_pow(sv: StatoCarriera, n: String) -> float:
	if n == sv.team:
		return squad_power(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	if rost.has(n) and not (rost[n] as Array).is_empty():
		return Potenza.roster_power(rost[n])
	var t: Variant = _squadra(n)
	return float(t["power"]) - Potenza.PW_LV if t != null else 50.0


## PWA: teamLevel(n). Livello dei 7 titolari: riferimento di crescita e mercato.
static func team_level(sv: StatoCarriera, n: String) -> float:
	if n == sv.team:
		return squad_level(sv)
	var rost: Dictionary = sv.d.get("rost", {})
	if rost.has(n) and not (rost[n] as Array).is_empty():
		return Potenza.roster_level(rost[n])
	var t: Variant = _squadra(n)
	return float(t["power"]) if t != null else 50.0


## PWA: myPow(cond). Potenza di oggi della tua squadra nelle partite simulate: infortunati fuori, chi sta in due linee occupa due posti e rende DBL_PEN in meno,
## con cond chi e' scarico rende COND_PEN per ogni punto di condizione che manca.
static func my_pow(sv: StatoCarriera, cond: bool) -> float:
	var lo: Array = RosaLinee.match_line(sv, "lineO")
	var ld: Array = RosaLinee.match_line(sv, "lineD")
	if lo.is_empty() or ld.is_empty():
		return squad_power(sv)
	var v: Array = []
	for i in sv.squad.size():
		var p: Dictionary = sv.squad[i]
		if _inj(p):
			continue
		var n: int = (1 if lo.has(i) else 0) + (1 if ld.has(i) else 0)
		if n == 0 and not RegolePwa.solo_pwa:
			continue
		var hang: float = float(p["hang"]) if p.get("hang") else 0.0
		var x: float = Potenza.mean9(p) * (1.0 - hang) - (RoseSim.DBL_PEN if n == 2 else 0.0)
		if cond:
			x -= RoseSim.COND_PEN * (100.0 - (100.0 if p.get("cond") == null else float(p["cond"])))
		for k in maxi(1, n):
			v.append(x)
	return (Potenza.power_of_vals(v) if RegolePwa.solo_pwa else Potenza.forza_linee(v)) + PW_MY


## Il computer schiera gli stessi sette più sette della partita giocata, con lo stesso costo dei doppi turni.
static func forza_avversaria(rosa: Array) -> float:
	if RegolePwa.solo_pwa or rosa.is_empty():
		return Potenza.roster_power(rosa)
	var linee: Dictionary = RoseSim.two_lines(rosa)
	var valori: Array = []
	for p: Dictionary in linee["lo"] + linee["ld"]:
		valori.append(Potenza.mean9(p) - (RoseSim.DBL_PEN if Js.contiene(linee["dbl"], p) else 0.0))
	return Potenza.forza_linee(valori)


## PWA: matchPow(n).
static func match_pow(sv: StatoCarriera, n: String) -> float:
	if n == sv.team:
		return my_pow(sv, false)
	var rosa: Array = sv.d.get("rost", {}).get(n, [])
	return team_pow(sv, n) if rosa.is_empty() else forza_avversaria(rosa)


## PWA: myLinesLevel(). Livello in partita della tua squadra (le due linee scelte, riportate alla scala dei 7 titolari): serve solo al freno di crescita.
static func my_lines_level(sv: StatoCarriera) -> float:
	var lo: Array = RosaLinee.match_line(sv, "lineO")
	var ld: Array = RosaLinee.match_line(sv, "lineD")
	if lo.is_empty() or ld.is_empty():
		return squad_level(sv)
	var media: Callable = func(l: Array) -> float:
		var t: float = 0.0
		for id in l:
			t += Potenza.mean9(sv.squad[id]) - (RoseSim.DBL_PEN if lo.has(id) and ld.has(id) else 0.0)
		return t / l.size()
	return (media.call(lo) + media.call(ld)) / 2.0 + LINE_REF


## PWA: matchLevel(n).
static func match_level(sv: StatoCarriera, n: String) -> float:
	return my_lines_level(sv) if n == sv.team else team_level(sv, n)
