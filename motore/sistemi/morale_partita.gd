class_name MoralePartita
extends RefCounted
## Il morale della tua squadra DENTRO la partita di carriera (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non lo ha). Parte dal morale della carriera, sale a ogni meta
## segnata e scende a ogni meta subita (di piu' con un break). Dopo un break la squadra reagisce secondo il morale: con il morale alto si carica (statistiche in piu'
## per il punto dopo), con il morale basso si sfalda (statistiche in meno). Fra 45 e 65 non succede niente, cosi' una squadra nella norma gioca come sempre.
## La difficolta' pesa sul morale che scende e che sale: ai livelli alti i punti subiti pesano di piu' e quelli segnati di meno.

const CENTRO: float = 55.0
const ZONA_MORTA: float = 10.0
const PESO_META: float = 3.0
const PESO_BREAK: float = 6.0
const REAZIONE_ALTA: float = 2.5   # statistiche in piu' al massimo del morale (facile)
const REAZIONE_BASSA: float = 3.0   # statistiche in meno al minimo del morale (difficolta' media)
const PIU: Array = [1.25, 1.0, 0.85, 0.7]   # quanto sale il morale, per livello di difficolta'
const MENO: Array = [0.75, 1.0, 1.25, 1.5]   # quanto scende


## 0 nella zona morta, fino a 1 ai estremi.
static func intensita(morale: float) -> float:
	return clampf((absf(morale - CENTRO) - ZONA_MORTA) / (50.0 - ZONA_MORTA), 0.0, 1.0)


## Dopo una meta: aggiorna il morale della partita e, se serve, sposta le statistiche della tua squadra. `team` ha segnato; `pull_team` ha battuto il pull.
static func dopo_meta(g: StatoPartita, mia_squadra: Array, team: int, pull_team: int) -> void:
	if g.mor_car < 0.0 or RegolePwa.solo_pwa:
		return
	var liv: int = clampi(int(g.lvl[1]), 0, 3)
	var piu: float = Difficolta.scala(PIU, g.lvl_dyn) if g.lvl_dyn >= 0.0 else float(PIU[liv])   # Dinamica: interpolato, oltre Estrema resta quello di Estrema
	var meno: float = Difficolta.scala(MENO, g.lvl_dyn) if g.lvl_dyn >= 0.0 else float(MENO[liv])
	var break_mio: bool = team == 0 and pull_team == 0
	var break_subito: bool = team == 1 and pull_team == 1
	var peso: float = PESO_BREAK if (break_mio or break_subito) else PESO_META
	g.mor_car = clampf(g.mor_car + (peso * piu if team == 0 else -peso * meno), 0.0, 100.0)
	var nuovo: int = g.mor_off - int(signf(float(g.mor_off)))   # l'effetto dura un punto e poi si spegne
	var forza: float = intensita(g.mor_car)
	if break_subito:
		nuovo = int(Js.arrotonda(REAZIONE_ALTA * forza * piu)) if g.mor_car > CENTRO else -int(Js.arrotonda(REAZIONE_BASSA * forza * meno))
	elif break_mio and g.mor_car > CENTRO:   # un tuo break carica la squadra come un break subito la carica: con il morale basso, invece, non cambia niente
		nuovo = int(Js.arrotonda(REAZIONE_ALTA * forza * piu))
	_sposta(g, mia_squadra, nuovo)


static func _sposta(g: StatoPartita, mia_squadra: Array, nuovo: int) -> void:
	var d: int = nuovo - g.mor_off
	g.mor_off = nuovo
	if d == 0:
		return
	for p in mia_squadra:
		for k in Campo.KEYS:
			p.s[k] = clampf(p.s[k] + float(d), 1.0, 99.0)
