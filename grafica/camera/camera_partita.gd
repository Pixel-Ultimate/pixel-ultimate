class_name CameraPartita
extends RefCounted
## La camera della partita: zoom (pull = tutto il campo, gioco = 1,5), inquadratura che segue disco e portatore, mira lunga, tuffo difensivo,
## e il passaggio tra metri del campo e pixel di gioco (sxw, syw, toWorld). PWA: cam, zoomTarget, updateCamera, sxw/syw/toWorld e la parte
## di resize() che calcola baseS, S, OY, CX, OYi (20-ui/01-base-camera.js). Legge lo stato della partita e non lo modifica: l'attesa dello
## zoom (G.zoomHold) la scrive la sessione, chiedendola ad attesa_zoom().

const ZOOM_T: float = 1.6       # secondi per passare da uno zoom all'altro
const ATT_FRAC: float = 0.16    # posizione del portatore sullo schermo in attacco (0 = bordo posteriore)
const DEF_ZOOM: float = 1.5
const ATT_ZOOM: float = 1.5
const CAM_MT: float = 3.0       # metri visibili oltre la linea laterale in alto (tribuna)
const CAM_MB: float = 3.0       # e in basso (panchine e cartelloni)
const AIM_EDGE: float = 8.0     # metri di campo sempre visibili oltre il punto mirato
const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const MID: float = Campo.MID
# Movimento piu' morbido dell'inquadratura (solo grafica, non lo zoom: l'attesa dello zoom fa parte del gioco). docs/DIFFERENZE-NOTE.md
## La molla dell'inquadratura e' piu' lenta all'inizio di un inseguimento esponenziale: la sua pulsazione e' la velocita' della PWA per questo fattore,
## cosi' arriva in tempi simili ma parte e si ferma senza strappi.
const MOLLA: float = 1.8
## Quanto in fretta (al secondo) la velocita' di inseguimento passa da quella durante lo zoom a quella normale, invece che di colpo.
const CAMBIO_PASSO: float = 3.0
## Metri di movimento verticale del punto seguito che la camera lascia correre senza muoversi (niente su e giu' a ogni passo del portatore).
const ZONA_Y: float = 0.9

# cam della PWA
var x: float = 0.0
var y: float = FIELD_W / 2.0
var z: float = 1.0
var z_f: float = 1.0
var z_to: float = 1.0
var z_p: float = 1.0
var dz: float = 0.0
var snap: bool = true
var fr: Variant = null           # cam.fr: frazione dello schermo dove sta il punto seguito (nasce al primo aggiornamento)
var _vx: float = 0.0             # velocita' della molla dell'inquadratura
var _vy: float = 0.0
var _passo_x: float = 5.0        # la velocita' di inseguimento in uso (va verso quella della PWA senza salti)
var _passo_y: float = 4.0
var _cy_tenuto: float = FIELD_W / 2.0   # il bersaglio verticale, che si sposta solo fuori dalla zona ZONA_Y

# misure dello schermo (resize) e della vista
var vw: int = 400
var vh: int = 224
var bar: int = 12
var base_s: float = 9.0
var s: float = 9.0
var oy: float = 0.0
var cx: int = 0
var oyi: int = 0


## PWA: la parte di resize() che riguarda la camera. vw, vh: buffer in pixel di gioco; barra: altezza della barra nera in alto.
func dimensioni(larghezza: int, altezza: int, barra: int) -> void:
	vw = larghezza
	vh = altezza
	bar = barra
	base_s = float(vh - bar) / (FIELD_W + 8.0)
	s = base_s * z
	oy = (vh + bar) / 2.0 - y * s
	cx = int(Js.arrotonda(x * s))
	oyi = int(Js.arrotonda(oy))


## PWA: sxw(x), syw(y). Dal campo (metri) al buffer (pixel di gioco), agganciati alla griglia: le linee ferme non tremano.
func sxw(wx: float) -> int:
	return int(Js.arrotonda(wx * s)) - cx


func syw(wy: float) -> int:
	return oyi + int(Js.arrotonda(wy * s))


## PWA: toWorld(px,py). Dal buffer al campo.
func to_world(px: float, py: float) -> Vector2:
	return Vector2((px + cx) / s, (py - oyi) / s)


## PWA: zoomTarget.
func zoom_target(g: StatoPartita) -> float:
	if g.mode == "ready":
		return minf(1.0, vw / (FIELD_L + 6.0) / base_s)
	if g.mode == "play" or g.mode == "cine":
		if int(g.poss) != g.opt.get("lato_locale", 0) and g.opt.get("difesa_eventi", false):
			return 1.33
		return DEF_ZOOM if int(g.poss) != g.opt.get("lato_locale", 0) else ATT_ZOOM
	return 1.0


## L'attesa dello zoom (zoomWait di frame()): con il disco in mano e lo zoom che sta cambiando l'azione aspetta.
func attesa_zoom(g: StatoPartita) -> bool:
	return g.mode == "play" and g.holder != null and g.pull == null and g.flight == null and (z_p < 1.0 or absf(zoom_target(g) - z_to) > 0.001)


## Una molla smorzata al punto critico (arriva senza oscillare): da `da` verso `a` con velocita' `v` e pulsazione `w`. Ritorna [posizione, velocita'].
static func _molla(da: float, a: float, v: float, w: float, dt: float) -> Vector2:
	var k: float = w * dt
	var e: float = 1.0 / (1.0 + k + 0.48 * k * k + 0.235 * k * k * k)
	var diff: float = da - a
	var t: float = (v + w * diff) * dt
	return Vector2(a + (diff + t) * e, (v - w * t) * e)


static func _ease_io(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## PWA: updateCamera(dt, replayDisc). mira: il punto mirato da chi lancia ({wx, wy}) o null; replay_disc: [x, y] del disco nel replay o null.
func aggiorna(g: StatoPartita, dt: float, mira: Variant = null, replay_disc: Variant = null, disco_visivo: Variant = null) -> void:
	var defend: bool = g.mode == "play" and int(g.poss) != g.opt.get("lato_locale", 0) and g.pull == null
	var zt: float = zoom_target(g)
	if snap:
		z = zt
		z_f = zt
		z_to = zt
		z_p = 1.0
	else:
		if absf(zt - z_to) > 0.001:   # nuovo zoom: parte una transizione lenta
			z_f = z
			z_to = zt
			z_p = 0.0
		if z_p < 1.0:
			z_p = minf(1.0, z_p + dt / ZOOM_T)
			z = lerpf(z_f, z_to, _ease_io(z_p))
	var zooming: bool = z_p < 1.0
	# scena del tuffo difensivo: zoom lento (1,5 -> 1,8) centrato su chi si tuffa; poi torna piano a 1,5
	var dz_t: float = 0.2 if (g.dive_scene and g.dive_focus != null) else 0.0
	dz += (dz_t - dz) * (1.0 - exp(-dt * (1.6 if dz_t > dz else 2.4)))
	if absf(dz) < 0.0005 and dz_t == 0.0:
		dz = 0.0
	s = base_s * z * (1.0 + dz)
	var vis_w: float = vw / s
	var vis_h: float = (vh - bar) / s   # l'altezza utile e' quella sotto la barra nera
	var pt: int = 1 - int(g.poss)
	var pu: Variant = g.pull
	var dc: float
	var fx: float
	var fy: float
	var ref: Dictionary = g.ref
	var disc: Variant = g.disc if disco_visivo == null else disco_visivo
	if g.mode == "ready":
		dc = g.dir[pt]
		fx = g.puller.x if (pt == 0 and g.puller != null) else ref["x"]
		fy = MID
	elif pu != null:
		dc = g.dir[pt]
		fx = ref["x"] if pu["landed"] else lerpf(disc["x"], pu["tx"], 0.5)
		fy = ref["y"] if pu["landed"] else lerpf(disc["y"], pu["ty"], 0.5)
	else:
		var f: Variant = g.flight
		dc = g.dir[int(g.poss)]
		fx = lerpf(disc["x"], f["tx"], 0.5) if f != null else (g.holder.x if g.holder != null else ref["x"])
		fy = lerpf(disc["y"], f["ty"], 0.5) if f != null else (g.holder.y if g.holder != null else ref["y"])
	if replay_disc != null:
		fx = replay_disc[0]
		fy = replay_disc[1]
	var bl: float = clampf(dz / 0.2, 0.0, 1.0)
	if bl > 0.001 and g.dive_focus != null:
		fx = lerpf(fx, g.dive_focus["x"], bl)
		fy = lerpf(fy, g.dive_focus["y"], bl)
	# in attacco il portatore sta vicino al bordo posteriore: si vede il piu' possibile del campo davanti. In difesa il disco e' al centro.
	var frac_t: float = 0.5 if (defend or bl > 0.001) else (ATT_FRAC if dc > 0 else 1.0 - ATT_FRAC)
	if snap or fr == null:
		fr = frac_t
	else:
		fr = float(fr) + (frac_t - float(fr)) * (1.0 - exp(-dt * 2.2))
	var tg: float = fx - float(fr) * vis_w
	var lo: float = -5.0
	var hi: float = FIELD_L + 5.0 - vis_w
	# MIRA LUNGA: se il punto mirato arriva a AIM_EDGE metri dal bordo la visuale lo segue
	var am: Variant = mira if (mira != null and g.mode == "play" and g.flight == null and g.pull == null and g.holder != null and g.holder.t == 0) else null
	if am != null:
		var e: float = minf(AIM_EDGE, vis_w / 3.0)
		if am["wx"] > tg + vis_w - e:
			tg = am["wx"] - vis_w + e
		elif am["wx"] < tg + e:
			tg = am["wx"] - e
	tg = (FIELD_L - vis_w) / 2.0 if (hi < lo or vis_w >= FIELD_L + 2.0) else clampf(tg, lo, hi)
	# se lo zoom non lascia vedere tutta l'altezza del campo la camera segue il disco anche in verticale
	var cy: float = FIELD_W / 2.0 + (CAM_MB - CAM_MT) / 2.0 if vis_h >= FIELD_W + CAM_MT + CAM_MB else clampf(fy, vis_h / 2.0 - CAM_MT, FIELD_W - vis_h / 2.0 + CAM_MB)
	if am != null and vis_h < FIELD_W + CAM_MT + CAM_MB:
		var e2: float = minf(AIM_EDGE / 2.0, vis_h / 3.0)
		cy = clampf(clampf(cy, am["wy"] - vis_h / 2.0 + e2, am["wy"] + vis_h / 2.0 - e2), vis_h / 2.0 - CAM_MT, FIELD_W - vis_h / 2.0 + CAM_MB)
	if snap or RegolePwa.solo_pwa:
		if not snap:   # come la PWA (prove di parita'): inseguimento esponenziale con il passo che cambia di colpo
			x += (tg - x) * (1.0 - exp(-dt * (2.2 if zooming else 5.0)))
			y += (cy - y) * (1.0 - exp(-dt * (2.2 if zooming else 4.0)))
		else:
			x = tg
			y = cy
		_vx = 0.0
		_vy = 0.0
		_passo_x = 2.2 if zooming else 5.0
		_passo_y = 2.2 if zooming else 4.0
		_cy_tenuto = cy
		snap = false
	else:
		# PWA: x += (tg - x) * (1 - exp(-dt * k)), con k che cambia di colpo a fine zoom. Qui k cambia piano e l'inseguimento e' una molla.
		var a: float = 1.0 - exp(-dt * CAMBIO_PASSO)
		_passo_x += ((2.2 if zooming else 5.0) - _passo_x) * a
		_passo_y += ((2.2 if zooming else 4.0) - _passo_y) * a
		if cy > _cy_tenuto + ZONA_Y:
			_cy_tenuto = cy - ZONA_Y
		elif cy < _cy_tenuto - ZONA_Y:
			_cy_tenuto = cy + ZONA_Y
		var lim_lo: float = vis_h / 2.0 - CAM_MT
		var lim_hi: float = FIELD_W - vis_h / 2.0 + CAM_MB
		var cy_t: float = cy if lim_hi <= lim_lo else clampf(_cy_tenuto, lim_lo, lim_hi)   # campo tutto visibile: la camera sta ferma al centro
		var mx: Vector2 = _molla(x, tg, _vx, _passo_x * MOLLA, dt)
		x = mx.x
		_vx = mx.y
		var my: Vector2 = _molla(y, cy_t, _vy, _passo_y * MOLLA, dt)
		y = my.x
		_vy = my.y
	oy = (vh + bar) / 2.0 - y * s
	cx = int(Js.arrotonda(x * s))
	oyi = int(Js.arrotonda(oy))
