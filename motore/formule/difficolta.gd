class_name Difficolta
extends RefCounted
## Difficolta' Dinamica della Carriera (solo app, docs/PROPOSTA-DIFFICOLTA-DINAMICA.md). Il livello e' un decimale: 0 Facile, 1 Medio, 2 Difficile, 3 Estrema,
## fino a 8 (Estrema +5). Con un livello intero da 0 a 3 ogni valore e' esattamente quello della difficolta' fissa; fra due livelli si interpola.
## Oltre Estrema salgono solo le leve che rendono piu' forte l'avversaria, verso un tetto a Estrema +5; le altre restano quelle di Estrema.

const ESTREMA: float = 3.0
const TETTO: float = 8.0
const PLUS_OLTRE: float = 1.2   # statistiche avversarie in piu' per ogni livello oltre Estrema: +12 a Estrema +5 (Preparazione.opp_boost tiene il massimo a 99)
const CINE_DK_TETTO: float = 0.5   # barra di stacco e tuffo a Estrema +5 (Estrema: 0,6)
## Fino a che livello le partite simulate seguono la Dinamica: oltre, restano a quel livello. Estrema (3) = lo svantaggio piu' alto che gia' hanno le difficolta' fisse:
## una squadra +10 vince il 51% delle partite, una +15 il 96%. Per renderle piu' morbide basta abbassare questo numero (a 2, Difficile, una squadra +8 vince il 68%).
const SIM_LIVELLO_MAX: float = 3.0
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


## Le partite simulate NON seguono la Dinamica oltre Estrema: da Facile a Estrema valgono come le difficolta' fisse (si interpola), poi restano a Estrema.
## Una squadra molto piu' forte non deve trovarsi quasi senza possibilita' in una partita che non si gioca (SIM_LIVELLO_MAX: svantaggio totale al massimo 9,9 punti di forza).
## La correzione dell'IA (PartiteSimulate.SIM_DIFF) al livello `l`.
static func sim_diff(l: float) -> float:
	return scala(PartiteSimulate.SIM_DIFF, minf(l, SIM_LIVELLO_MAX))


## Il bonus alle statistiche delle avversarie nelle partite simulate: quello della Dinamica fino a `SIM_LIVELLO_MAX`, poi fermo (a Estrema: +6).
static func plus_sim(l: float) -> float:
	return plus(minf(l, SIM_LIVELLO_MAX))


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
