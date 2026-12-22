class_name VoloPull
extends RefCounted
## Il volo del pull nell'app (con RegolePwa.solo_pwa il pull resta quello della PWA): il disco avanza nell'aria con portanza e resistenza calcolate sulla
## velocita' RELATIVA all'aria. Cosi' e' il vento a frenarlo, spingerlo o curvarlo, senza alcun limite messo a mano sulla distanza.
## Logica pura: la traiettoria si calcola una volta al rilascio; l'anteprima usa la stessa funzione, quindi mostra il volo vero.
## Tarature e misure: docs/DIFFERENZE-NOTE.md, «Volo del pull».

const PASSO: float = 1.0 / 30.0   # secondi tra due punti della traiettoria
const T_MAX: float = 12.0         # sicurezza: nessun pull vero dura tanto
const GRAVITA: float = 9.81
const QUOTA: float = 1.1          # altezza della mano al rilascio (m)
const K: float = 0.195            # 1/2 x densita' dell'aria x area / massa di un disco da 175 g
const CL0: float = 0.15           # portanza e resistenza in funzione dell'angolo d'attacco: la resistenza e' piu' bassa del vero,
const CLA: float = 1.4            # altrimenti i pull sarebbero troppo corti per questo campo
const CD0: float = 0.06
const CDA: float = 1.2
const A0: float = -0.07
const SALITA: float = 12.0 * PI / 180.0   # angolo di partenza
const MUSO: float = 4.0 * PI / 180.0      # inclinazione del disco
const V_MIN: float = 14.0         # m/s a carica 0
const V_MAX: float = 28.5         # m/s a carica 1: il massimo che un braccio puo' dare, nessun errore lo supera
const VENTO: float = 0.5          # parte del vento che il disco sente: vicino a terra soffia meno. Il vento si sente ma non decide la partita
const RITMO: float = 1.55          # il volo si vede piu' in fretta del vero, per tenere il ritmo della partita


## Velocita' di partenza per una carica 0..1.
static func velocita(carica: float) -> float:
	return lerpf(V_MIN, V_MAX, clampf(carica, 0.0, 1.0))


## Volo da (0, 0): restituisce (x, y, secondi) del punto in cui tocca terra. ang: direzione; ds, dm: errori su salita e inclinazione (radianti); vx, vy: vento.
## Se `punti` non e' null vi scrive la traiettoria, un punto ogni PASSO; l'ultimo e' l'atterraggio.
static func vola(v: float, ang: float, vx_a: float, vy_a: float, ds: float = 0.0, dm: float = 0.0, punti: Variant = null) -> Vector3:
	var wx: float = vx_a * VENTO
	var wy: float = vy_a * VENTO
	var ca: float = MathJs.cos(ang)
	var sa: float = MathJs.sin(ang)
	var sm: float = MathJs.sin(MUSO + dm)
	var nx: float = -sm * ca   # normale del disco
	var ny: float = -sm * sa
	var nz: float = MathJs.cos(MUSO + dm)
	var ce: float = MathJs.cos(SALITA + ds)
	var vx: float = v * ce * ca
	var vy: float = v * ce * sa
	var vz: float = v * MathJs.sin(SALITA + ds)
	var x: float = 0.0
	var y: float = 0.0
	var z: float = QUOTA
	var tt: float = 0.0
	var scrivi: bool = punti != null
	if scrivi:
		punti.append(Vector3(x, y, z))
	while tt < T_MAX:
		var ux: float = vx - wx
		var uy: float = vy - wy
		var u2: float = ux * ux + uy * uy + vz * vz
		var u: float = maxf(0.001, sqrt(u2))
		var un: float = (ux * nx + uy * ny + vz * nz) / u
		var att: float = -un * (1.0 + un * un / 6.0)   # arcoseno di -un: gli angoli in gioco sono piccoli
		var lx: float = nx - un * ux / u   # direzione della portanza: la normale senza la parte lungo il moto
		var ly: float = ny - un * uy / u
		var lz: float = nz - un * vz / u
		var fl: float = K * (CL0 + CLA * clampf(att, -0.35, 0.45)) * u2 / maxf(0.000001, sqrt(lx * lx + ly * ly + lz * lz))
		var da: float = clampf(att, -0.8, 0.8) - A0
		var fd: float = K * (CD0 + CDA * da * da) * u
		vx += (fl * lx - fd * ux) * PASSO
		vy += (fl * ly - fd * uy) * PASSO
		vz += (fl * lz - fd * vz - GRAVITA) * PASSO
		var dz: float = vz * PASSO
		if z + dz <= 0.0:   # l'ultimo tratto si ferma a terra, non un passo sotto
			var q: float = z / maxf(0.000001, -dz)
			x += vx * PASSO * q
			y += vy * PASSO * q
			tt += PASSO * q
			if scrivi:
				punti.append(Vector3(x, y, 0.0))
			return Vector3(x, y, tt)
		x += vx * PASSO
		y += vy * PASSO
		z += dz
		tt += PASSO
		if scrivi:
			punti.append(Vector3(x, y, z))
	return Vector3(x, y, tt)


## Punto della traiettoria dopo `secondi` di volo vero (durata: quelli dati da vola).
static func punto(punti: PackedVector3Array, durata: float, secondi: float) -> Vector3:
	var ultimo: int = punti.size() - 1
	if ultimo < 1 or secondi >= durata:
		return punti[ultimo]
	var i: int = clampi(int(secondi / PASSO), 0, ultimo - 1)
	var da: float = i * PASSO
	var lungo: float = PASSO if i < ultimo - 1 else maxf(0.000001, durata - da)   # l'ultimo tratto e' piu' corto
	return punti[i].lerp(punti[i + 1], clampf((secondi - da) / lungo, 0.0, 1.0))
