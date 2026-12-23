class_name SchemiApp
extends RefCounted
## Solo app: le tarature degli schemi che si staccano dalla PWA. Le tabelle di SchemiDati sono generate dal suo codice e restano com'erano (le usano le prove di parita').
## T1 rendeva troppo: 65% di attacchi tenuti contro il 52% degli altri, e due vittorie su tre a parita' di forza. Qui la difesa ha un po' piu' vantaggio, soprattutto con zona e aiuti che
## contro T1 erano quasi inutili: 60% di attacchi tenuti e di vittorie. Alzare ancora FIT non serve: misurato, non cambia nulla (docs/DIFFERENZE-NOTE.md).

## Come SCH_FIT: quanto la difesa e' favorita, da -1 a +1.
const FIT: Dictionary = {"t1": {"man_out": 0.55, "man_in": 0.55, "zone": 0.15, "man_poach": 0.45}}
## Come SCH_EFF: quanto rende lo schema contro ogni difesa (consigli dell'analista e partite simulate).
const EFF: Dictionary = {"t1": {"man_out": 34, "man_in": 29, "zone": 38, "man_poach": 42}}

## Uno schema «segna troppo» se in partita ha gia' giocato almeno TROPPO_PUNTI punti e ne ha chiusi in meta almeno TROPPO_QUOTA: di solito capita a T1 e a chi e' molto piu' forte, non agli
## schemi normali (45-59% di mete). Solo allora l'IA lascia le difese che quello schema sta bucando (due punti o piu', in meta quasi sempre).
const TROPPO_PUNTI: int = 4
const TROPPO_QUOTA: float = 0.7
const BUCATA_PUNTI: int = 2
const BUCATA_QUOTA: float = 0.65
const BUCATA_PESO: float = 0.35   # quanto resta probabile sceglierla quando l'IA va a caso


static func fit(att: String, dif: String) -> float:
	var tabella: Dictionary = SchemiDati.SCH_FIT if RegolePwa.solo_pwa or not FIT.has(att) else FIT
	return tabella[att].get(dif, 0.0) if tabella.has(att) else 0.0


static func eff(att: String, dif: String) -> int:
	return int((SchemiDati.SCH_EFF if RegolePwa.solo_pwa or not EFF.has(att) else EFF)[att][dif])


## Le difese dell'IA che lo schema d'attacco `att` sta bucando in questa partita (dal registro dei punti: `od` e' la difesa che l'IA aveva in quel punto).
static func bucate(pt_log: Array, att: Variant) -> Array:
	var conti: Dictionary = {}
	var giocati: int = 0
	var mete: int = 0
	for e: Dictionary in pt_log:
		if att == null or e.get("att") != att or not e.has("od"):
			continue
		var c: Array = conti.get_or_add(e["od"], [0, 0])
		c[0] += 1
		c[1] += int(int(e["by"]) == 0)
		giocati += 1
		mete += int(int(e["by"]) == 0)
	if giocati < TROPPO_PUNTI or float(mete) < TROPPO_QUOTA * float(giocati):
		return []
	return conti.keys().filter(func(d: String) -> bool: return conti[d][0] >= BUCATA_PUNTI and float(conti[d][1]) >= BUCATA_QUOTA * float(conti[d][0]))
