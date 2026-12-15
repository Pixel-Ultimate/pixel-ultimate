class_name Stagione
extends RefCounted
## La stagione regolare vista dai conti e dallo staff. PWA: regularGames, regularPhase (30-carriera/26-economia-partita.js). Qui solo il campionato italiano a girone unico:
## i rami USA ed Europa arrivano con la tappa M9.


## Solo le divisioni nazionali con una serie superiore.
static func serie_inferiore(sv: StatoCarriera) -> bool:
	if Mondo.is_ln(sv) and sv.d.get("ln") is Dictionary:
		return StagioneLega.tiers(sv)[0]["id"] != sv.d["ln"]["tier"]
	return sv.sr in ["C", "B"]


## PWA: regularGames(). Quante giornate gioca la tua squadra (con un numero dispari di squadre una riposa a turno).
static func regular_games(sv: StatoCarriera) -> int:
	if Mondo.is_us(sv):
		return StagioneUsa.US_CAL.size()
	var mem: Dictionary = sv.d.get("mem", {})
	var index: int = mem.get(sv.sr, []).find(sv.team)
	var n: int = 0
	for day in sv.d.get("sched", []):
		for pair in day:
			if pair.has(index):
				n += 1
				break
	return n


## PWA: regularPhase(). Si sta giocando la stagione regolare (non i playoff, non l'Europa, non a stagione chiusa).
static func regular_phase(sv: StatoCarriera) -> bool:
	var po: Variant = sv.d.get("po")
	if Mondo.is_us(sv):
		return sv.event == "camp" and not sv.d.get("done", false) and sv.d["us"]["ph"] == "reg"
	if Mondo.is_ln(sv):
		return sv.event == "camp" and not sv.d.get("done", false) and sv.d["ln"]["ph"] == "grp"
	return sv.event == "camp" and not sv.d.get("done", false) and not (po is Dictionary and po.get("on", false))
