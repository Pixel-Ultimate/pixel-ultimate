class_name SerieAtletica
extends SistemaSim
## Serie atletica: la terza riuscita dello stesso tipo (intercetto/handblock, tuffo, presa in salto) da' un bonus di 5 punti per cinque mete. PWA: 07d-serie-atletica.js.
## g.ath[squadra] e' un dizionario giocatore (chiave: id, o posizione nella rosa avversaria) -> {dif, tuf, sal, until}.

const ATH_STREAK_N: int = 3
const ATH_STREAK_POINTS: int = 5
const ATH_STREAK_BONUS: float = 5.0


## PWA: athKey(p).
func ath_key(p: GiocatoreSim) -> int:
	if p.t == 0:
		return p.id
	var lista: Array = s.opp["list"]
	for i in lista.size():
		if is_same(lista[i], p.ro):
			return i
	return -1


## PWA: athBonus(p).
func ath_bonus(p: GiocatoreSim) -> float:
	if g.ath.size() <= p.t:
		return 0.0
	var team: Dictionary = g.ath[p.t]
	if team.is_empty():
		return 0.0   # nessuna serie in corso (quasi sempre): inutile cercare il posto del giocatore nella rosa
	var e: Variant = team.get(ath_key(p))
	if e == null:
		return 0.0
	return ATH_STREAK_BONUS if (0.0 if e.get("until") == null else e["until"]) >= g.point_no else 0.0


## PWA: athStat(p,k).
func ath_stat(p: GiocatoreSim, k: String) -> float:
	var base: float = p.s[k]
	return base if base >= 99.0 else minf(99.0, base + ath_bonus(p))


## PWA: athSuccess(p,kind).
func ath_success(p: GiocatoreSim, kind: String) -> void:
	if g.ath.is_empty() or g.drill != null or (g.primi != null and g.primi != "") or p.get("fake") != null:
		return
	var key: int = ath_key(p)
	if key < 0:
		return
	var team: Dictionary = g.ath[p.t]
	if not team.has(key):
		team[key] = {"dif": 0, "tuf": 0, "sal": 0, "until": 0}
	var state: Dictionary = team[key]
	state[kind] += 1
	if state[kind] < ATH_STREAK_N:
		return
	state[kind] = 0
	state["until"] = g.point_no + ATH_STREAK_POINTS - 1
