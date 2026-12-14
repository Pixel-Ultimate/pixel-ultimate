class_name Durata
extends SistemaSim
## L’intervallo arriva alla metà del punteggio obiettivo, arrotondata in su.

const METE: Array[int] = [5, 7, 9]


static func len_ok(n: int) -> int:
	if RegolePwa.solo_pwa:
		return n if n in [7, 11, 15] else Campo.MATCH_TARGET
	return n if n in METE else Campo.MATCH_TARGET


## Un incontro già iniziato (anche in un torneo) conserva il punteggio originario.
static func len_salvata(n: int) -> int:
	return n if n in [6, 8, 11, 15] else len_ok(n)


## Il punteggio obiettivo di un salvataggio (partita sospesa, torneo, file di backup) e' accettabile se il gioco lo sa riprendere com'e':
## le durate di oggi (5, 7, 9) e quelle delle versioni precedenti (6, 8, 11, 15).
static func salvata_valida(n: int) -> bool:
	return len_salvata(n) == n


static func scelte() -> Array:
	var voci: Array = []
	for n in METE:
		voci.append([n, "%d punti" % n, ""])
	return voci


## PWA: halfAt().
func half_at() -> int:
	return int(ceilf((g.target if g.target != 0.0 else float(Campo.MATCH_TARGET)) / 2.0))


## PWA: lenK(). 1 ai 7 punti, 0,64 agli 11, 0,47 ai 15.
func len_k() -> float:
	return float(Campo.MATCH_TARGET) / (g.target if g.target != 0.0 else float(Campo.MATCH_TARGET))
