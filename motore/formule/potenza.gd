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
	return power_of_sorted(decrescenti(vals))


## I numeri dal piu' grande al piu' piccolo. Sono numeri semplici: due valori uguali non si distinguono, quindi non serve l'ordinamento stabile con il confronto
## da chiamare a ogni coppia (il mercato e le simulazioni lo fanno decine di migliaia di volte). Ognuno si mette al suo posto in una lista gia' ordinata.
static func decrescenti(vals: Array) -> Array:
	var a: PackedFloat64Array = []
	for v: float in vals:
		a.insert(a.bsearch(v), v)
	a.reverse()
	return Array(a)


## Come power_of_vals, ma con i valori gia' in ordine decrescente: chi li tiene ordinati (il mercato del computer) evita di riordinarli a ogni confronto.
static func power_of_sorted(ordinati: Array, schierati: bool = false) -> float:
	var a: Array = ordinati.slice(0, 21)
	if a.is_empty():
		return 0.0
	# Nella rosa ogni gruppo può sempre richiamare chi lo precede, con il costo di un turno in più.
	# In partita i 14 posti sono vincolanti. La profondità residua dipende dalle due linee,
	# senza attribuire minuti a chi non entra o moltiplicare il peso del singolo più debole.
	var solo_pwa: bool = RegolePwa.solo_pwa
	var n: int = a.size()
	var fill: float = maxf(25, a.back() - PW_GAP) if solo_pwa else 25.0
	var ultimo: float = fill
	var totale: float = 0.0
	var s: float = 0.0
	var i: int = 0
	for g in 3:
		if not solo_pwa and g > 0:
			fill = maxf(25.0, (totale / 14.0 if schierati and g == 2 else ultimo) - PW_GAP)
		var t: float = 0.0
		for k in 7:
			ultimo = a[i] if i < n else fill
			if not solo_pwa and not schierati and g > 0:
				ultimo = maxf(ultimo, fill)
			t += ultimo
			i += 1
		totale += t
		s += PW_W[g] * t / 7
	return s


## Una voce per posto, compresi i doppi turni già penalizzati. Non rientrano gli esclusi.
static func forza_linee(valori: Array) -> float:
	return power_of_sorted(decrescenti(valori), true)


## PWA: rosterPower
static func roster_power(lista: Array) -> float:
	return power_of_vals(lista.map(func(o: Dictionary) -> float: return mean9(o)))


## PWA: pickSeven. In campo i migliori 3 handler e i migliori 4 cutter; se ne mancano, i migliori rimasti. La lista e' di schede (Dictionary) o di giocatori in campo (GiocatoreSim).
static func pick_seven(lista: Array, ruolo_di: Callable, valore_di: Callable) -> Array:
	# Ogni Overall si calcola una volta sola. Bastano i primi 3 e i primi 4: si tengono due graduatorie corte invece di ordinare tutta la rosa.
	var handler: Array = []
	var handler_v: PackedFloat64Array = []
	var cutter: Array = []
	var cutter_v: PackedFloat64Array = []
	var valori: PackedFloat64Array = []
	for giocatore: Variant in lista:
		var v: float = valore_di.call(giocatore)
		valori.append(v)
		var ruolo: String = ruolo_di.call(giocatore)
		if ruolo == "H":
			_in_graduatoria(handler, handler_v, 3, giocatore, v)
		elif ruolo == "C":
			_in_graduatoria(cutter, cutter_v, 4, giocatore, v)
	var scelti: Array = handler + cutter
	var mancano: int = 7 - scelti.size()
	if mancano > 0:
		var altri: Array = []
		var altri_v: PackedFloat64Array = []
		for i in lista.size():
			if not Js.contiene(scelti, lista[i]):
				_in_graduatoria(altri, altri_v, mancano, lista[i], valori[i])
		scelti.append_array(altri)
	return scelti


## Inserisce chi vale `v` in una graduatoria di al massimo `posti` voci. A parita' resta davanti chi c'era gia' (come un ordinamento stabile).
static func _in_graduatoria(chi: Array, quanto: PackedFloat64Array, posti: int, giocatore: Variant, v: float) -> void:
	var i: int = quanto.size()
	if i == posti and v <= quanto[i - 1]:
		return
	while i > 0 and v > quanto[i - 1]:
		i -= 1
	chi.insert(i, giocatore)
	quanto.insert(i, v)
	if chi.size() > posti:
		chi.resize(posti)
		quanto.resize(posti)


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
