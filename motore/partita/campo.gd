class_name Campo
extends RefCounted
## Misure del campo e costanti di base del motore. PWA: 00-inizio.js, 01-nucleo.js (FIELD_L, FIELD_W, EZ, MID, KEYS, SHOW, SPARO_D...).

const FIELD_L: float = 100.0
const FIELD_W: float = 37.0
const EZ: float = 18.0
const MID: float = FIELD_W / 2.0   # 18.5
const KEYS: Array[String] = ["lan", "buc", "spa", "dif", "sal", "sca", "tuf", "vel", "vis", "res", "pre", "agi"]   # pre = Presa, agi = Agilita'
const SHOW: Array[String] = ["lan", "buc", "spa", "pre", "dif", "sal", "sca", "agi", "tuf", "vel", "res", "vis"]   # ordine di visualizzazione
const SPARO_D: float = 30.0   # da 30 m in su si usa lo sparo
const MATCH_TARGET: int = 7
const HALF_REST: int = 4


## inEZ(p, team): p e' dentro la meta che la squadra `team` attacca?
static func in_ez(p: Variant, dir_team: float) -> bool:
	return p.x >= FIELD_L - EZ if dir_team > 0.0 else p.x <= EZ


## PWA: segDist(px,py,ax,ay,bx,by). Distanza del punto p dal segmento a-b.
static func seg_dist(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx: float = bx - ax
	var dy: float = by - ay
	var l2: float = dx * dx + dy * dy
	var tt: float = ((px - ax) * dx + (py - ay) * dy) / l2 if l2 != 0.0 else 0.0
	tt = clampf(tt, 0.0, 1.0)
	return MathJs.hypot(px - (ax + dx * tt), py - (ay + dy * tt))
