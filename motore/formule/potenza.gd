class_name Potenza
extends RefCounted
## LA formula di forza delle squadre (una sola per tutte le leghe: docs/CONTRATTI.md) e il livello dei 7 titolari.
## PWA: PW_W, PW_GAP, PW_LV, powerOfVals, rosterPower, rosterLevel, mean9, pickSeven, bestSeven (10-sim/12-allenamenti-rose.js).
## Potenza = 60% media dei 7 migliori + 35% dall'8o al 14o + 5% dal 15o al 21o; nell'app i rincalzi non possono ridurre il valore della rosa.
## Il LIVELLO (rosterLevel) e' un'altra cosa: media dei 7 titolari (3 handler e 4 cutter). Non si confrontano tra loro.

const PW_W: Array[float] = [0.60, 0.35, 0.05]
const PW_GAP: int = 8
const PW_LV: int = 2


## PWA: mean9 = ovrX (forza di un giocatore = Overall nel suo ruolo)
static func mean9(o: Dictionary) -> float:
	return Overall.ovr_x(o)


## PWA: powerOfVals
static func power_of_vals(vals: Array) -> float:
	return power_of_sorted(Js.ordina_stabile(vals, func(x: float, y: float) -> float: return y - x))


## Come power_of_vals, ma con i valori gia' in ordine decrescente: chi li tiene ordinati (il mercato del computer) evita di riordinarli a ogni confronto.
static func power_of_sorted(ordinati: Array, schierati: bool = false) -> float:
	var a: Array = ordinati.slice(0, 21)
	if a.is_empty():
		return 0.0
	# Nella rosa ogni gruppo può sempre richiamare chi lo precede, con il costo di un turno in più.
	# In partita i 14 posti sono vincolanti. La profondità residua dipende dalle due linee,
	# senza attribuire minuti a chi non entra o moltiplicare il peso del singolo più debole.
	var fill: float = maxf(25, a.back() - PW_GAP) if RegolePwa.solo_pwa else 25.0
	var ultimo: float = fill
	var totale: float = 0.0
	var s: float = 0.0
	var i: int = 0
	for g in 3:
		if not RegolePwa.solo_pwa and g > 0:
			fill = maxf(25.0, (totale / 14.0 if schierati and g == 2 else ultimo) - PW_GAP)
		var t: float = 0.0
		for k in 7:
			ultimo = a[i] if i < a.size() else fill
			if not RegolePwa.solo_pwa and not schierati and g > 0:
				ultimo = maxf(ultimo, fill)
			t += ultimo
			i += 1
		totale += t
		s += PW_W[g] * t / 7
	return s


## Una voce per posto, compresi i doppi turni già penalizzati. Non rientrano gli esclusi.
static func forza_linee(valori: Array) -> float:
	return power_of_sorted(Js.ordina_stabile(valori, func(x: float, y: float) -> float: return y - x), true)


## PWA: rosterPower
static func roster_power(lista: Array) -> float:
	return power_of_vals(lista.map(func(o: Dictionary) -> float: return mean9(o)))


static func _contiene(lista: Array, o: Dictionary) -> bool:   # Array.includes sugli oggetti: per identita', non per contenuto
	for x in lista:
		if is_same(x, o):
			return true
	return false


## PWA: pickSeven. In campo i migliori 3 handler e i migliori 4 cutter; se ne mancano, i migliori rimasti.
static func pick_seven(lista: Array, ruolo_di: Callable, valore_di: Callable) -> Array:
	# La rosa non cambia durante la scelta. Calcoliamo l'Overall una volta
	# per giocatore, anche se compare più volte nei confronti dell'ordinamento.
	var valutati: Array[Array] = []
	var handler: Array[Array] = []
	var cutter: Array[Array] = []
	for giocatore: Dictionary in lista:
		var voce: Array = [giocatore, float(valore_di.call(giocatore))]
		valutati.append(voce)
		var ruolo: String = ruolo_di.call(giocatore)
		if ruolo == "H":
			handler.append(voce)
		elif ruolo == "C":
			cutter.append(voce)
	var per_valore: Callable = func(a: Array, b: Array) -> float: return b[1] - a[1]
	var h: Array = Js.ordina_stabile(handler, per_valore).slice(0, 3)
	var c: Array = Js.ordina_stabile(cutter, per_valore).slice(0, 4)
	var scelti: Array = (h + c).map(func(voce: Array) -> Dictionary: return voce[0])
	if scelti.size() < 7:
		var resto: Array = valutati.filter(func(voce: Array) -> bool: return not _contiene(scelti, voce[0]))
		for voce: Array in Js.ordina_stabile(resto, per_valore).slice(0, 7 - scelti.size()):
			scelti.append(voce[0])
	return scelti


## PWA: bestSeven (handler prima, poi cutter)
static func best_seven(lista: Array) -> Array:
	var sette: Array = pick_seven(lista, func(o: Dictionary) -> String: return o["r"], mean9)
	return Js.ordina_stabile(sette, func(a: Dictionary, b: Dictionary) -> float: return (0 if a["r"] == "H" else 1) - (0 if b["r"] == "H" else 1))


## PWA: rosterLevel
static func roster_level(lista: Array) -> float:
	var b: Array = best_seven(lista)
	var s: float = 0.0
	for o in b:
		s += mean9(o)
	return s / b.size()
