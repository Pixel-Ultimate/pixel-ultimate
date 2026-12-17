class_name Vento
extends SistemaSim
## Vento e meteo della partita (g.wind, g.wx): sposta i lanci, allarga la dispersione, cambia la gittata. PWA: 15-vento.js.
## Nei test e in allenamento c'e' sempre calma (newGame azzera il vento). Il vento si spegne dalle Impostazioni (g.opt.wind).

const WIND_V: Array = [0.0, 2.0, 4.0, 6.5]   # metri al secondo
const WIND_N: Array = ["Calma", "Brezza", "Vento", "Vento forte"]
const WIND_K: float = 0.45
const WIND_SIG: float = 0.07
const WIND_RANGE: float = 1.2
const PULL_WK: float = 1.3
const WX_N: Array = ["Sereno", "Pioggia", "Neve"]   # G.wx: 0 sereno, 1 pioggia, 2 neve
const WX_CATCH: Array = [0.0, 0.03, 0.04]   # il disco bagnato o gelato: prese un po' piu' difficili
const WX_SIG: Array = [1.0, 1.05, 1.07]     # e lanci un po' meno precisi
## Solo nell'app, pull (vedi IaLanciatore.pull_plan):
const PULL_WK_ERR: float = 0.10   # quanto il vento allarga l'errore del pull per ogni livello di vento (nella PWA 0,15)
const PULL_T_RIF: float = 3.0     # secondi di volo di un pull "tipico" (circa 55 m): lo spostamento del vento e' PULL_WK * vento * (tempo di volo / PULL_T_RIF)
const PULL_WF_MIN: float = 0.6    # limiti di quel fattore: un pull cortissimo sente il vento un po' meno, uno lunghissimo un po' di piu'
const PULL_WF_MAX: float = 1.2
const PULL_CONTRO: float = 0.06   # col vento contrario l'errore di distanza in eccesso si smorza di 1 / (1 + PULL_CONTRO * metri di vento contrario): frenato dal vento, il disco non va lungo


## PWA: setWind(lv,a).
func set_wind(lv: float, a: float = 0.0) -> void:
	var l: int = clampi(int(lv), 0, 3)
	g.wind = {"lv": l, "a": a, "v": WIND_V[l], "x": MathJs.cos(a) * WIND_V[l], "y": MathJs.sin(a) * WIND_V[l]}


## PWA: windFor(r). Sorteggio del vento: calma 35%, brezza 35%, vento 22%, vento forte 8%. r: funzione che restituisce un caso in [0,1).
func wind_for(r: Callable) -> Array:
	if g.opt.get("wind") == false:
		return [0, 0.0]
	var u: float = r.call()
	var lv: int = 0 if u < 0.35 else (1 if u < 0.7 else (2 if u < 0.92 else 3))
	return [lv, r.call() * PI * 2.0]


## PWA: rollWind(r). Vento e meteo della partita.
func roll_wind(r: Callable = Callable()) -> void:
	var rr: Callable = r if r.is_valid() else Callable(s.rng, "prossimo")
	var w: Array = wind_for(rr)
	set_wind(w[0], w[1])
	set_wx(weather_for(rr))


## PWA: weatherFor(r). Sereno 62%, pioggia 26%, neve 12%.
func weather_for(r: Callable) -> int:
	if g.opt.get("wind") == false:
		return 0
	var u: float = r.call()
	return 0 if u < 0.62 else (1 if u < 0.88 else 2)


## PWA: setWx(v).
func set_wx(v: float) -> void:
	g.wx = float(clampi(int(v), 0, 2))


## PWA: windOn(skill,dx,dy,dist,T,hi,scoob). Deriva, dispersione e gittata dovute al vento (null se calma).
func wind_on(skill: float, dx: float, dy: float, dist: float, tt: float, hi: bool, scoob: bool) -> Variant:
	var w: Dictionary = g.wind
	if w.is_empty() or w["lv"] == 0:
		return null
	var expo: float = tt * (1.5 if hi else (1.2 if scoob else 1.0))
	var res: float = 1.0 - clampf(0.25 + 0.6 * skill / 100.0, 0.0, 0.88)   # res: la parte di deriva che il lanciatore non riesce a compensare
	return {"x": w["x"] * WIND_K * expo * res, "y": w["y"] * WIND_K * expo * res, "k": 1.0 + WIND_SIG * w["lv"] * (1.6 if hi else 1.0), "along": (dx * w["x"] + dy * w["y"]) / dist}
