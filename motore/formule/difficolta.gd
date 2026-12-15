class_name Difficolta
extends RefCounted
## Difficolta' Dinamica della Carriera (solo app, docs/PROPOSTA-DIFFICOLTA-DINAMICA.md). Il livello e' un decimale: 0 Facile, 1 Medio, 2 Difficile, 3 Estrema,
## fino a 8 (Estrema +5). Con un livello intero da 0 a 3 ogni valore e' esattamente quello della difficolta' fissa; fra due livelli si interpola.
## Oltre Estrema salgono solo le leve che rendono piu' forte l'avversaria, verso un tetto a Estrema +5; le altre restano quelle di Estrema.

const ESTREMA: float = 3.0
const TETTO: float = 8.0
const PLUS_OLTRE: float = 1.2   # statistiche avversarie in piu' per ogni livello oltre Estrema: +12 a Estrema +5 (Preparazione.opp_boost tiene il massimo a 99)
const CINE_DK_TETTO: float = 0.5   # barra di stacco e tuffo a Estrema +5 (Estrema: 0,6)
## Partite simulate: fino a Estrema seguono le difficolta' fisse (a livello intero sono identiche); oltre, lo svantaggio delle avversarie scende da quello di Estrema (9,9 punti di forza)
## a questo valore a Estrema +5 e i punti di forza contano un po' meno (pendenza ridotta), cosi' chi e' al vertice da anni difficilmente ha +10 sulle altre e va premiato.
## A Estrema +5, in una partita a 7 punti, con +8 di forza si vince il 56%, con +10 il 74%, con +15 il 97%.
const SIM_SVANTAGGIO_TETTO: float = 7.4
const SIM_PENDENZA_TETTO: float = 0.72
const RISCHIO_MAX: float = 4.0   # il rischio dei possessi rapidi smette di crescere a Estrema +1
## IA a Estrema +5. Le chiavi che mancano (think, pat, adapt, sw) restano quelle di Estrema.
const DIFF_AI_OLTRE: Dictionary = {"noise": 0.6, "wander": 0.5, "sprint": 0.16, "hb": 1.3, "mark": 0.5, "smart": 1.7, "poach": 1.5, "react": 0.6}


## Il valore di una tabella a 4 livelli (Facile ... Estrema) al livello `l`. Fra due livelli interpola; oltre Estrema va verso `tetto`, raggiunto a Estrema +5,
## oppure resta quello di Estrema se `tetto` e' NAN. A un livello intero restituisce la voce della tabella senza calcoli, cosi' i valori fissi restano identici.
static func scala(tabella: Array, l: float, tetto: float = NAN) -> float:
	var ultimo: int = tabella.size() - 1
	var fine: float = float(tabella[ultimo])
	if l >= float(ultimo):
		if is_nan(tetto) or l == float(ultimo):
			return fine
		return lerpf(fine, tetto, minf(1.0, (l - float(ultimo)) / (TETTO - float(ultimo))))
	var i: int = maxi(0, floori(l))
	var t: float = maxf(0.0, l - float(i))
	var a: float = float(tabella[i])
	return a if t == 0.0 else a + (float(tabella[i + 1]) - a) * t


## Bonus a tutte le statistiche delle 7 avversarie (Punto.DIFF_PLUS, poi +1,2 per livello oltre Estrema).
static func plus(l: float) -> float:
	return scala(Punto.DIFF_PLUS, l, float(Punto.DIFF_PLUS[Punto.DIFF_PLUS.size() - 1]) + PLUS_OLTRE * (TETTO - ESTREMA))


## Lo svantaggio totale delle avversarie nelle partite simulate, in punti di forza: bonus alle statistiche e correzione dell'IA (PartiteSimulate.SIM_DIFF) insieme.
## Fino a Estrema e' quello delle difficolta' fisse (si interpola); oltre scende verso SIM_SVANTAGGIO_TETTO.
static func sim_svantaggio(l: float) -> float:
	var base: float = plus(minf(l, ESTREMA)) - scala(PartiteSimulate.SIM_DIFF, minf(l, ESTREMA))
	if l <= ESTREMA:
		return base
	return lerpf(base, SIM_SVANTAGGIO_TETTO, _oltre(l))


## Quanto contano i punti di forza nelle partite simulate: 1 fino a Estrema, poi scende verso SIM_PENDENZA_TETTO.
static func sim_pendenza(l: float) -> float:
	return 1.0 if l <= ESTREMA else lerpf(1.0, SIM_PENDENZA_TETTO, _oltre(l))


## Lo scarto che entra nella probabilita' di vincere un punto simulato (PartiteSimulate.sim_point_p), dato quanto la tua squadra e' piu' forte
## della rosa avversaria senza bonus (`forza_in_piu`, puo' essere negativo).
static func sim_scarto(forza_in_piu: float, l: float) -> float:
	return sim_pendenza(l) * (forza_in_piu - sim_svantaggio(l))


static func _oltre(l: float) -> float:
	return clampf((l - ESTREMA) / (TETTO - ESTREMA), 0.0, 1.0)


## I parametri dell'IA avversaria (le righe di Punto.DIFF_AI) al livello `l`.
static func riga_ai(l: float) -> Dictionary:
	var out: Dictionary = {}
	for k in Punto.DIFF_AI[0]:
		var colonna: Array = Punto.DIFF_AI.map(func(r: Dictionary) -> float: return float(r[k]))
		out[k] = scala(colonna, l, float(DIFF_AI_OLTRE[k]) if DIFF_AI_OLTRE.has(k) else NAN)
	return out


## Imposta la Dinamica sulla partita: il livello e la riga dell'IA, calcolata una volta qui e non a ogni passo (Punto.aik).
static func applica(g: StatoPartita, l: float) -> void:
	g.lvl_dyn = clampf(l, 0.0, TETTO)
	g.ai_dyn = riga_ai(g.lvl_dyn)


## Il livello che pesa sul rischio dei possessi rapidi (PossessoRapido): come il livello fisso, fermo a Estrema +1.
static func rischio(g: StatoPartita) -> float:
	return minf(g.lvl_dyn, RISCHIO_MAX)
