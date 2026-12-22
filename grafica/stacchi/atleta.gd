class_name Atleta
extends RefCounted
## Gli omini a pixel delle scene laterali (salto e tuffo). PWA: 20-ui/03-stacchi.js, da «OMINI A PIXEL»: lo scheletro delle pose (skelOf, SK_LOAD/PUSH/FLY, skMix, diveMo, diveAt),
## il disegno su una griglia grossa (athlete), la mano che prende (handPos), il disco preso (heldAt, heldDisc, discSprite).
## L'omino si disegna pixel per pixel in un'immagine (segmenti e poligoni riempiti con un indice di materiale, luce e ombra dai vicini, contorno quasi nero) e poi si ingrandisce
## di Z (di solito 2). Qui lo disegna `disegna`, che riempie un'immagine con gli stessi byte della PWA (provato pixel per pixel, tests/parita/test_stacchi.gd).
## `rasterizza` gira su piu' processori insieme (AtletiInParallelo). Regola per tutto cio' che chiama: ogni operazione (+, <, ==, not…) vuole operandi con il tipo dichiarato;
## un numero letto da un Array o da un Dictionary passa prima in una variabile tipizzata. La prima volta che esegue un'operazione senza tipo, Godot 4.7 scrive nel codice
## della funzione quale versione usare: se due processori ci arrivano insieme l'app si ferma (segnale 11). Lo prova tests/unita/test_gara_omini.gd; docs/CONTRATTI.md.
## Maglie a motivi (un.pat) e divisa Oro Nero: un.man, e il riflesso che scorre alla fase un.lp (0-1, -1 = niente; la calcola chi disegna la scena).

const OUTRGB: Array = [14, 12, 24]
const DV_CT: float = 0.45
const DV_LOAD: float = 0.12
const DV_PUSH: float = 0.24
const DV_ROT: float = 1.47
const DV_HIP: float = 0.86
## Materiali: indice nella tavolozza dell'omino.
const M_SK: int = 1
const M_SKF: int = 2
const M_HR: int = 3
const M_SH: int = 4
const M_PT: int = 5
const M_PTF: int = 6
const M_SO: int = 7
const M_SHO: int = 8
const M_SOL: int = 9
const M_HD: int = 10
const M_SKD: int = 11
const M_EYE: int = 12
const M_MO: int = 13
const M_WH: int = 14
const M_HSK: int = 15
const M_BND: int = 16
const LINEA: Array = [M_BND, M_SK, M_SKF, M_SH, M_PT, M_PTF, M_SO, M_SHO]   # materiali che fanno la linea scura dove finiscono su un altro
const AUTO: Array = [M_BND, M_SK, M_SKF, M_HR, M_SH, M_PT, M_PTF, M_SO, M_SHO]   # materiali con luce e ombra automatiche
## Teste (12x13, profilo verso destra): S pelle, s pelle in ombra, H capelli, h capelli scuri, E occhio, M bocca, W elastico della coda. [righe, centro x, centro y].
## PWA: PX_HEAD_S (03-stacchi.js): la testa dei pixel grossi (si usa quando la grandezza del pixel e' fissata, come nel titolo).
const HEAD_S: Array = [["..HHHH.", ".HHHHHH", "hHHHHhH", "hHSSSES", "hSSSSSS", ".sSSSM.", "..ss..."], 3, 3]

const HEAD: Array = [
	[["...H..H.....", "..HHH.HH.H..", ".HHHHHHHHHH.", "HHHHHHHHHHH.", "hHHHHHhHHHH.", "hHHHhSSShHH.", "hHHhSSSSShS.", "hHsSSSSSESS.", "hhsSsSSSESSS", ".hsSSSSSSSS.", "..sSSSSSMSS.", "...sSSSSSS..", ".....ssSS..."], 6, 6],
	[["............", "...HHHHHH...", ".HHHHHHHHHH.", "HHHHHHHHHHH.", "hHHHHHhHHHH.", "hHHHhSSShHH.", "hHHhSSSSShS.", "hHHSSSSSESS.", "hhHSsSSSESSS", "hhHSSSSSSSS.", "hhhSSSSSMSS.", "...sSSSSSS..", ".....ssSS..."], 6, 6],
	[["............", "...HHHHHH...", ".HHHHHHHHHH.", "HHHHHHHHHHH.", "hHHHHHhHHHH.", "hHHHhSSShHH.", "hHHhSSSSShS.", "hHhSSSSSESS.", "hhhSsSSSESSS", "hhhSSSSSSSS.", "hHhSSSSSMSS.", "hHhsSSSSSS..", "hHh..ssSS...", "hHh.........", "hHh.........", "hhh........."], 6, 6],
	[["...............", "......HHHHHH...", "....HHHHHHHHHH.", "...HHHHHHHHHHH.", ".hHWHHHHHhHHHH.", "hHHWHHHhSSShHH.", "hH.hHHhSSSSShS.", ".h.hHsSSSSSESS.", "...hhsSsSSSESSS", "....hsSSSSSSSS.", ".....sSSSSSMSS.", "......sSSSSSS..", "........ssSS..."], 9, 6],
	[["............", "............", ".hhhhhhhhhh.", "hhhhhhhhhhh.", "hhhhhhhhhhh.", "ssSSSSSSSSS.", "ssSSSSSSShS.", "sssSSSSSESS.", "sssSsSSSESSS", ".ssSSSSSSSS.", "..sSSSSSMSS.", "...sSSSSSS..", ".....ssSS..."], 6, 6],
]
const SK_LOAD: Dictionary = {"L": [[[-0.04, 0.0], [-0.2, 0.42], [-0.55, 0.66]], [[0.06, 0.0], [0.4, 0.34], [0.12, 0.8]]], "A": [[[-0.08, -0.48], [-0.3, -0.28], [-0.5, -0.12]], [[0.08, -0.48], [-0.14, -0.26], [-0.36, -0.08]]], "sh": [0.06, -0.52]}
const SK_PUSH: Dictionary = {"L": [[[-0.04, 0.0], [0.36, 0.26], [0.2, 0.68]], [[0.04, 0.0], [-0.03, 0.5], [-0.08, 0.97]]], "A": [[[-0.08, -0.48], [0.2, -0.72], [0.38, -0.98]], [[0.08, -0.48], [0.16, -0.92], [0.24, -1.34]]], "sh": [0.03, -0.52]}
const SK_FLY: Dictionary = {"L": [[[-0.03, 0.0], [-0.05, 0.5], [-0.02, 0.97]], [[0.04, 0.0], [0.11, 0.5], [0.26, 0.9]]], "A": [[[-0.08, -0.48], [0.2, -0.66], [0.38, -0.88]], [[0.08, -0.48], [0.1, -0.95], [0.11, -1.42]]], "sh": [0.0, -0.52]}
## Stile del disegno (prove del menu iniziale): z = grandezza fissa del pixel dell'omino, hk = testa piu' grande, flat = colori piatti, no_sh = senza ombra a terra.
const OPT: Dictionary = {"z": 0, "hk": 1.0, "flat": false, "no_sh": false}
const GRIP_RIM: bool = true   # PX_GRIP 'rim': la mano stringe il disco dal bordo

# ---- stato del disegno in corso
var _n: int = 0
## Grandezza fissa del pixel per chi disegna fuori dalle scene (il titolo: TD_Z). 0 = quella solita.
var z_fisso: int = 0
# La scia mostra solo i pixel pari della scacchiera. Evita di calcolare quelli trasparenti.
var _passo_pixel: int = 1
var _id: PackedByteArray = PackedByteArray()
var _c0: float = 0.0
var _hs: float = 1.0
var _cr: float = 1.0
var _sr: float = 0.0
var _face: int = 1
# Limiti di ogni riga, con due righe vuote ai bordi per il contorno.
var _sx := PackedInt32Array()
var _dx := PackedInt32Array()
var _by0: int = 0
var _by1: int = 0


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func oz(hu: float) -> int:
	return maxi(1, _ri(hu / 20.0))


static func sk_fly_d() -> Dictionary:
	var d: Dictionary = SK_FLY.duplicate(true)
	d["dv"] = true
	return d


## Scheletro della posa in unita' hu dall'anca (0,0 = anca, y verso il basso, profilo verso destra): gambe L, braccia A (spalla, gomito, mano), spalla sh.
static func skel_of(pose: String, tt: float) -> Dictionary:
	var L: Array
	var A: Array
	var sh: Array = [0.0, -0.52]
	if pose == "up":
		L = [[[-0.05, 0.0], [-0.13, 0.42], [-0.42, 0.66]], [[0.06, 0.0], [-0.03, 0.45], [-0.3, 0.74]]]
		A = [[[-0.1, -0.48], [-0.3, -0.26], [-0.36, -0.02]], [[0.1, -0.48], [0.1, -0.95], [0.06, -1.38]]]
		sh = [-0.04, -0.52]   # salto a una mano: quella vicina va al disco, l'altra resta indietro per l'equilibrio
	elif pose == "dive":
		L = [[[-0.03, 0.0], [-0.06, 0.5], [-0.03, 0.96]], [[0.04, 0.0], [0.1, 0.52], [0.22, 0.94]]]
		A = [[[-0.08, -0.48], [-0.06, -0.95], [-0.03, -1.4]], [[0.08, -0.48], [0.09, -0.95], [0.1, -1.4]]]
	elif pose == "run":
		var shx: float = 0.14
		var shy: float = -0.52
		sh = [shx, shy]
		L = []
		A = []
		for i in 2:
			var ph: float = tt + i * PI
			var sn: float = sin(ph)
			var th: float = sn * 0.85
			var sk: float = th - 0.25 - 0.9 * maxf(0.0, -sn)
			var knx: float = 0.02 + sin(th) * 0.46
			var kny: float = cos(th) * 0.46
			L.append([[0.0, 0.0], [knx, kny], [knx + sin(sk) * 0.44, kny + cos(sk) * 0.44]])
			var al: float = -sn * 0.85
			var elx: float = shx + sin(al) * 0.3
			var ely: float = shy + 0.04 + cos(al) * 0.3
			var be: float = al + 1.25
			A.append([[shx, shy + 0.04], [elx, ely], [elx + sin(be) * 0.27, ely + cos(be) * 0.27]])
	else:
		var b: float = sin(tt * 6.0) * 0.02
		L = [[[-0.09, 0.0], [-0.17, 0.45 + b], [-0.16, 0.9]], [[0.09, 0.0], [0.2, 0.45 + b], [0.14, 0.9]]]
		A = [[[-0.08, -0.46], [-0.3, -0.3], [-0.36, -0.08]], [[0.08, -0.46], [0.27, -0.34], [0.42, -0.48]]]   # pronto: braccio vicino avanti e in alto, l'altro indietro
	return {"L": L, "A": A, "sh": sh}


static func _mx(p: Array, q: Array, k: float) -> Array:
	var px: float = p[0]
	var py: float = p[1]
	var qx: float = q[0]
	var qy: float = q[1]
	return [px + (qx - px) * k, py + (qy - py) * k]


## Fonde due pose-oggetto (movimento continuo del tuffo): la posa risultante alza la testa come nel tuffo (dv).
static func sk_mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var L: Array = []
	var A: Array = []
	for i in 2:
		var l: Array = []
		var aa: Array = []
		for j in 3:
			l.append(_mx(a["L"][i][j], b["L"][i][j], k))
			aa.append(_mx(a["A"][i][j], b["A"][i][j], k))
		L.append(l)
		A.append(aa)
	var r: Dictionary = {"L": L, "A": A, "sh": _mx(a["sh"], b["sh"], k), "dv": true}
	if b.has("ch"):
		r["ch"] = b["ch"]
	return r


## La posa come scheletro: un nome o gia' una posa-oggetto.
static func sk_of(pose: Variant, tt: float) -> Dictionary:
	return pose if pose is Dictionary else skel_of(String(pose), tt)


static func ease_io(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## PWA: diveMo(v,xs,xc,u,tt). Il movimento del tuffo nel tempo v dallo stacco (v<0: corsa): carica, spinta, volo fino alla presa e caduta in scivolata.
static func dive_mo(v: float, xs: float, xc: float, tt: float) -> Dictionary:
	if v <= 0.0:
		return {"dx": xs, "hip": 0.9, "rot": 0.0, "pose": "run", "tt": tt}
	var k: float = minf(v, DV_CT) / DV_CT
	var s: float = k * k * (2.0 - k)   # parte da fermo e arriva alla presa ancora in corsa
	var dx: float = xs + (xc - xs) * s
	var hip: float
	var rot: float
	var pose: Variant
	if v < DV_LOAD:
		var e: float = ease_io(v / DV_LOAD)
		pose = sk_mix(skel_of("run", tt), SK_LOAD, e)
		hip = 0.9 - 0.22 * e
		rot = 0.32 * e
	elif v < DV_PUSH:
		var e2: float = ease_io((v - DV_LOAD) / (DV_PUSH - DV_LOAD))
		pose = sk_mix(SK_LOAD, SK_PUSH, e2)
		hip = 0.68 + 0.12 * e2
		rot = 0.32 + 0.53 * e2
	elif v < DV_CT:
		var q: float = (v - DV_PUSH) / (DV_CT - DV_PUSH)
		var e3: float = ease_io(q)
		pose = sk_mix(SK_PUSH, SK_FLY, e3)
		hip = 0.8 + (DV_HIP - 0.8) * e3 + 0.06 * sin(PI * q)
		rot = 0.85 + (DV_ROT - 0.85) * e3
	else:
		var q2: float = v - DV_CT
		var f: float = clampf(q2 / 0.32, 0.0, 1.0)
		pose = sk_fly_d()
		dx = xc + (xc - xs) / DV_CT * 0.42 * (1.0 - exp(-q2 / 0.42))
		hip = DV_HIP - (DV_HIP - 0.27) * f * f - 0.03 * clampf((q2 - 0.32) / 0.5, 0.0, 1.0)
		rot = DV_ROT + 0.06 * f
	return {"dx": dx, "hip": hip, "rot": rot, "pose": pose, "tt": tt}


## PWA: diveAt(tx,u). Dove sta l'anca perche' la mano della presa arrivi in tx nell'istante della presa.
static func dive_at(tx: float, u: float) -> float:
	var h: Dictionary = hand_pos(0.0, 0.0, DV_HIP, 1, DV_ROT, u, SK_FLY)
	return tx - float(h["x"])


## PWA: handPos(x,gy,hipH,face,rot,hu,pose). La mano vicina (quella che prende) nella posa, in pixel del gioco.
static func hand_pos(x: float, gy: float, hip_h: float, face: int, rot: float, hu: float, pose: Variant = "dive") -> Dictionary:
	var S: Dictionary = sk_of(pose, 0.0)
	var h: Array = S["A"][0 if (S.has("ch") and S["ch"] == 0) else 1][2]   # ch: la mano che prende (0 = quella lontana)
	var cr: float = cos(rot)
	var sr: float = sin(rot)
	return {"x": _ri(x) + face * (cr * h[0] - sr * h[1]) * hu, "y": _ri(gy - hip_h * hu) + (sr * h[0] + cr * h[1]) * hu}


## PWA: heldAt. Il centro del disco preso (e punto d'arrivo del volo): la mano lo stringe dal bordo.
static func held_at(x: float, gy: float, hip_h: float, face: int, rot: float, hu: float, pose: Variant) -> Dictionary:
	var p: Dictionary = hand_pos(x, gy, hip_h, face, rot, hu, pose)
	var ax: float = face * sin(rot)
	var ay: float = -cos(rot)
	var rx: float = maxf(5.0, _ri(0.17 * hu * 1.7))
	var ry: float = maxf(2.0, _ri(rx * 0.42))
	var k: float = (1.0 / MathJs.hypot(ax / rx, ay / ry) - 1.0) if GRIP_RIM else 0.0
	return {"x": p["x"] + ax * k, "y": p["y"] + ay * k, "hx": p["x"], "hy": p["y"]}


## Greatest (novita' dell'app): come held_at, ma il disco sta in fondo all'avambraccio, nella direzione in cui punta (gomito -> mano), non lungo il busto:
## cosi' resta attaccato alla mano anche quando il braccio ruota per il lancio. Con il braccio in avanti del tuffo e' lo stesso punto di held_at.
static func held_at_arm(x: float, gy: float, hip_h: float, face: int, rot: float, hu: float, pose: Variant) -> Dictionary:
	var S: Dictionary = sk_of(pose, 0.0)
	var arm: Array = S["A"][0 if (S.has("ch") and S["ch"] == 0) else 1]
	var cr: float = cos(rot)
	var sr: float = sin(rot)
	var bx: float = _ri(x)
	var by: float = _ri(gy - hip_h * hu)
	var el: Array = arm[1]
	var h: Array = arm[2]
	var ex: float = bx + face * (cr * el[0] - sr * el[1]) * hu
	var ey: float = by + (sr * el[0] + cr * el[1]) * hu
	var hx: float = bx + face * (cr * h[0] - sr * h[1]) * hu
	var hy: float = by + (sr * h[0] + cr * h[1]) * hu
	var dl: float = maxf(0.001, MathJs.hypot(hx - ex, hy - ey))
	var ax: float = (hx - ex) / dl
	var ay: float = (hy - ey) / dl
	var rx: float = maxf(5.0, _ri(0.17 * hu * 1.7))
	var ry: float = maxf(2.0, _ri(rx * 0.42))
	var k: float = (1.0 / MathJs.hypot(ax / rx, ay / ry) - 1.0) if GRIP_RIM else 0.0
	return {"x": hx + ax * k, "y": hy + ay * k, "hx": hx, "hy": hy}


## PWA: discSprite(x,y,r,spin). Disco grande a pixel (come quello del campo, ingrandito).
static func disc_sprite(p: Pittore, x: float, y: float, r: float, spin: float) -> void:
	var xi: int = _ri(x)
	var yi: int = _ri(y)
	var ri_: int = maxi(5, _ri(r * 1.7))
	var ry: int = maxi(2, _ri(ri_ * 0.42))
	p.pell(xi, yi, ri_ + 1, ry + 1, Pittore.OUT)
	p.pell(xi, yi, ri_, ry, "#f6f8f4")
	p.px(xi - ri_ + 2, yi + ry - 1, 2 * ri_ - 3, 1, "#b9c6d8")
	p.px(xi - ri_ + 3, yi - ry + 1, 2 * ri_ - 5, 1, "#ffffff")
	var s: int = posmod(int(spin) % 4 + 4, 4)
	p.px(xi - ri_ + 3 + s * 2, yi, 3, 1, "#7f9bd0")


## PWA: heldDisc. Disco in mano, con la mano sopra il bordo.
static func held_disc(p: Pittore, x: float, gy: float, hip_h: float, face: int, rot: float, hu: float, pose: Variant, who: Variant, spin: float, lungo_braccio: bool = false) -> void:
	var q: Dictionary = held_at_arm(x, gy, hip_h, face, rot, hu, pose) if lungo_braccio else held_at(x, gy, hip_h, face, rot, hu, pose)
	disc_sprite(p, q["x"], q["y"], 0.17 * hu, spin)
	if not GRIP_RIM:
		return
	var lk: Dictionary = who.look if (who != null and not who.look.is_empty()) else DisegnoOmini.DEF_LOOK
	var sk: Array = rgb(lk["skin"])
	var hx: int = _ri(q["hx"])
	var hy: int = _ri(q["hy"])
	var s: int = maxi(2, _ri(hu * 0.06))
	p.px(hx - s - 1, hy - s - 1, 2 * s + 3, 2 * s + 3, "rgb(%s)" % ",".join(PackedStringArray(OUTRGB.map(func(v: Variant) -> String: return str(v)))))
	p.px(hx - s, hy - s, 2 * s + 1, 2 * s + 1, _css(sk))
	p.px(hx - s, hy - s, 2 * s + 1, 1, _css(tone(sk, 0.22)))
	p.px(hx - s, hy + s, 2 * s + 1, 1, _css(tone(sk, -0.3)))


static func _css(c: Array) -> String:
	return "rgb(%s,%s,%s)" % [str(c[0]), str(c[1]), str(c[2])]


## PWA: pxRgb(c). Da testo CSS («#rrggbb» o «rgb(r,g,b)») a [r, g, b].
static func rgb(c: String) -> Array:
	if c.begins_with("#"):
		var n: int = c.substr(1).hex_to_int()
		return [n >> 16, (n >> 8) & 255, n & 255]
	var m: PackedStringArray = PackedStringArray()
	var cur: String = ""
	for ch in c:
		if (ch >= "0" and ch <= "9") or ch == ".":
			cur += ch
		elif cur != "":
			m.append(cur)
			cur = ""
	if cur != "":
		m.append(cur)
	return [float(m[0]), float(m[1]), float(m[2])]


## PWA: pxTone(c,k).
static func tone(c: Array, k: float) -> Array:
	var r: Array = []
	for i in c.size():
		var v: float = c[i]
		r.append(_ri(v * (1.0 + k) if k < 0.0 else v + (255.0 - v) * k))
	return r


## Ombra della pelle per «@shadow» nelle teste in costume: identica a rgb(Pittore.shade(hex, k)) senza toccare i dizionari statici condivisi tra i thread.
static func _ombra_pelle(hex: String, k: float = -0.16) -> Array:
	if not hex.begins_with("#"):
		return [0.0, 0.0, 0.0]
	var c: Array = rgb(hex)
	var f: float = 1.0 + k
	var rosso: float = c[0]
	var verde: float = c[1]
	var blu: float = c[2]
	return [float(int(rosso * f)), float(int(verde * f)), float(int(blu * f))]


func _t(p: Array) -> Array:
	var px: float = p[0]
	var py: float = p[1]
	var X: float = _cr * px - _sr * py
	var Y: float = _sr * px + _cr * py
	return [_c0 + _face * X * _hs, _c0 + Y * _hs]


## Segmento rastremato a bordi netti (raggi in hu).
func _seg(a: Array, b: Array, r0: float, r1: float, m: int) -> void:
	var p: Array = _t(a)
	var q: Array = _t(b)
	var ra: float = r0 * _hs
	var rb: float = r1 * _hs
	var rm: float = maxf(ra, rb)
	# Il centro del pixel dista al massimo sqrt(r² + 0.15) dal segmento.
	var margine := sqrt(rm * rm + 0.15)
	var px0: float = p[0]
	var py0: float = p[1]
	var qx0: float = q[0]
	var qy0: float = q[1]
	var x0 := maxi(0, floori(minf(px0, qx0) - margine))
	var x1 := mini(_n - 1, floori(maxf(px0, qx0) + margine))
	var y0 := maxi(0, floori(minf(py0, qy0) - margine))
	var y1 := mini(_n - 1, floori(maxf(py0, qy0) + margine))
	var dx: float = qx0 - px0
	var dy: float = qy0 - py0
	var l2: float = dx * dx + dy * dy
	if l2 == 0.0:
		l2 = 1.0
	_by0 = mini(_by0, y0)
	_by1 = maxi(_by1, y1)
	# Per i segmenti obliqui interseca la riga con la fascia attorno alla retta.
	var obliquo := absf(dy) > margine and absf(dx) > margine
	var pendenza := dx / dy if obliquo else 0.0
	var fascia := margine * sqrt(1.0 + pendenza * pendenza)
	for j in range(y0, y1 + 1):
		var py: float = j + 0.5
		var proj_y: float = (py - py0) * dy
		var offset: int = j * _n
		var inizio := x0
		var fine := x1
		if obliquo:
			var centro := px0 + (py - py0) * pendenza
			inizio = maxi(inizio, floori(centro - fascia))
			fine = mini(fine, floori(centro + fascia))
		_sx[j + 1] = mini(_sx[j + 1], inizio)
		_dx[j + 1] = maxi(_dx[j + 1], fine)
		for i in range(inizio + ((inizio + j) & (_passo_pixel - 1)), fine + 1, _passo_pixel):
			var px_: float = i + 0.5
			var t: float = clampf(((px_ - px0) * dx + proj_y) / l2, 0.0, 1.0)
			var ex: float = px0 + dx * t - px_
			var ey: float = py0 + dy * t - py
			var r: float = ra + (rb - ra) * t
			if ex * ex + ey * ey <= r * r + 0.15:
				_id[offset + i] = m


## Poligono pieno (punti in hu).
func _poly(pts: Array, m: int) -> void:
	var PX: PackedFloat64Array = PackedFloat64Array()
	var PY: PackedFloat64Array = PackedFloat64Array()
	var x0: float = 1e9
	var x1: float = -1e9
	var y0: float = 1e9
	var y1: float = -1e9
	for q in pts:
		var t: Array = _t(q)
		var tx: float = t[0]
		var ty: float = t[1]
		PX.append(tx)
		PY.append(ty)
		x0 = minf(x0, tx)
		x1 = maxf(x1, tx)
		y0 = minf(y0, ty)
		y1 = maxf(y1, ty)
	var np: int = PX.size()
	var ya: int = maxi(0, int(floor(y0)))
	var yb: int = mini(_n - 1, int(ceil(y1)))
	var xa: int = maxi(0, int(floor(x0)))
	var xb: int = mini(_n - 1, int(ceil(x1)))
	_by0 = mini(_by0, ya)
	_by1 = maxi(_by1, yb)
	# riempimento a righe (pari-dispari sul centro del pixel): stesso risultato del test pixel per pixel della PWA, ma si calcolano solo gli incroci di ogni riga
	var xs: PackedFloat64Array = PackedFloat64Array()
	for j in range(ya, yb + 1):
		var py: float = j + 0.5
		xs.clear()
		var b: int = np - 1
		for a in np:
			if (PY[a] > py) != (PY[b] > py):
				xs.append((PX[b] - PX[a]) * (py - PY[a]) / (PY[b] - PY[a]) + PX[a])
			b = a
		xs.sort()
		var k: int = 0
		while k + 1 < xs.size():
			# dentro per x in [xs[k], xs[k+1]): i + 0,5 >= xs[k] e i + 0,5 < xs[k+1]
			var i0: int = maxi(xa, int(ceil(xs[k] - 0.5)))
			var i1: int = mini(xb, int(ceil(xs[k + 1] - 0.5)) - 1)
			_sx[j + 1] = mini(_sx[j + 1], i0)
			_dx[j + 1] = maxi(_dx[j + 1], i1)
			for i in range(i0 + ((i0 + j) & (_passo_pixel - 1)), i1 + 1, _passo_pixel):
				_id[j * _n + i] = m
			k += 2


## Segmento a estremi dritti (larghezze in hu); x0/x1 allungano gli estremi lungo l'osso, per chiudere le giunture.
func _quad(a: Array, b: Array, w0: float, w1: float, m: int, x0: float, x1: float) -> void:
	var ax: float = a[0]
	var ay: float = a[1]
	var bx: float = b[0]
	var by: float = b[1]
	var dx: float = bx - ax
	var dy: float = by - ay
	var l: float = MathJs.hypot(dx, dy)
	if l == 0.0:
		l = 1.0
	var ux: float = dx / l
	var uy: float = dy / l
	var nx: float = -uy
	var ny: float = ux
	var Ax: float = ax - ux * x0
	var Ay: float = ay - uy * x0
	var Bx: float = bx + ux * x1
	var By: float = by + uy * x1
	_poly([[Ax + nx * w0 / 2.0, Ay + ny * w0 / 2.0], [Bx + nx * w1 / 2.0, By + ny * w1 / 2.0], [Bx - nx * w1 / 2.0, By - ny * w1 / 2.0], [Ax - nx * w0 / 2.0, Ay - ny * w0 / 2.0]], m)


func _arm(a: Array, sk: int, man: bool) -> void:
	var s: Array = a[0]
	var e: Array = a[1]
	var h: Array = a[2]
	_quad(s, e, 0.17, 0.15, sk, 0.03, 0.07)
	_quad(e, h, 0.15, 0.13, sk, 0.03, 0.02)   # braccio e avambraccio, gomito chiuso
	var hx: float = h[0]
	var hy: float = h[1]
	var ex: float = e[0]
	var ey: float = e[1]
	var hd: Array = [hx + (hx - ex) * 0.25, hy + (hy - ey) * 0.25]
	_quad(h, hd, 0.19, 0.19, sk, 0.04, 0.0)   # mano a blocco
	_quad(s, _mx(s, e, 0.5), 0.22, 0.21, M_BND if man else M_SH, 0.06, 0.0)   # manica: finisce con un taglio dritto


func _leg(l: Array, sk: int, pt: int, bw: float) -> void:
	var hp: Array = l[0]
	var kn: Array = l[1]
	var ft: Array = l[2]
	var h0: Array = _mx(hp, kn, 0.18)
	_seg(h0, kn, 0.105, 0.085, sk)
	_seg(kn, ft, 0.085, 0.07, sk)   # la coscia parte sotto l'orlo della maglia
	_seg(_mx(kn, ft, 0.45), ft, 0.08, 0.075, M_SO)   # calza
	var ftx: float = ft[0]
	var fty: float = ft[1]
	var toex: float = ftx + 0.19
	var toey: float = fty + 0.02
	_seg([ftx - 0.03, fty + 0.01], [toex, toey], 0.085, 0.07, M_SHO)
	_seg([ftx - 0.04, fty + 0.075], [toex + 0.02, toey + 0.06], 0.022, 0.022, M_SOL)   # scarpa e suola
	_seg(h0, _mx(hp, kn, 0.6), 0.125 * bw, 0.12 * bw, pt)   # pantaloncino


## PWA: athlete(x,gy,hipH,face,pose,rot,tt,hu,alpha,ghost,who). Disegna l'omino: l'ombra a pixel sul prato e poi l'immagine ingrandita di Z.
## kits: le divise (cine.kits); look del giocatore in who.look, squadra in who.t.
func disegna(p: Pittore, kits: Array, x: float, gy: float, hip_h: float, face: int, pose: Variant, rot: float, tt: float, hu: float, alpha: Variant, ghost: bool, who: Variant) -> void:
	ombra(p, x, gy, hip_h, hu, ghost)
	var im: Dictionary = rasterizza(kits, face, pose, rot, tt, hu, ghost, who)
	disegna_immagine(p, ImageTexture.create_from_image(im["img"]), im["n"], im["c0"], x, gy, hip_h, hu, alpha, ghost)


## L'ombra a pixel sul prato (non per le scie).
static func ombra(p: Pittore, x: float, gy: float, hip_h: float, hu: float, ghost: bool) -> void:
	if ghost or OPT["no_sh"]:
		return
	var k: float = clampf(1.0 - (hip_h - 0.9) * 0.25, 0.45, 1.0)
	p.pell(x, gy + hu * 0.04, _ri(hu * 0.6 * k), maxi(2, _ri(hu * 0.1 * k)), "rgba(40,70,30,.38)")


## L'immagine dell'omino (n x n) ingrandita di Z, con il centro dell'anca nel punto giusto.
static func disegna_immagine(p: Pittore, tex: Texture2D, n: int, c0: int, x: float, gy: float, hip_h: float, hu: float, alpha: Variant, ghost: bool) -> void:
	var Z: int = int(OPT["z"]) if int(OPT["z"]) != 0 else oz(hu)
	var hx: int = _ri(x)
	var hy: int = _ri(gy - hip_h * hu)
	p.immagine_scalata(tex, hx - c0 * Z, hy - c0 * Z, n * Z, n * Z, 0.85 if ghost else (1.0 if alpha == null else float(alpha)))


## Il disegno vero e proprio: restituisce {img, n, c0}. L'immagine e' n x n a 8 bit per canale (RGBA), uguale a quella della PWA.
func rasterizza(kits: Array, face: int, pose: Variant, rot: float, tt: float, hu: float, ghost: bool, who: Variant) -> Dictionary:
	var Z: int = z_fisso if z_fisso != 0 else (int(OPT["z"]) if int(OPT["z"]) != 0 else oz(hu))
	var hs: float = hu / Z
	var hk: float = oz(hu) / float(Z) * float(OPT["hk"])
	var R: int = int(ceil(1.85 * hs))
	var n: int = 2 * R + 2
	var c0: int = R + 1
	_n = n
	_c0 = c0
	_hs = hs
	_face = face
	_passo_pixel = 2 if ghost else 1
	_id = PackedByteArray()
	_id.resize(n * n)
	_sx.resize(n + 2)
	_sx.fill(n)
	_dx.resize(n + 2)
	_dx.fill(-1)
	_by0 = n
	_by1 = -1
	var side: int = who.t
	var suo: Dictionary = who.look
	var lk: Dictionary = suo if not suo.is_empty() else DisegnoOmini.DEF_LOOK
	var piatti: bool = OPT["flat"]
	var un: Dictionary = kits[side]
	var costume: String = str(un.get("skin", ""))
	var tinta: String = AspettoSkin.tinta(costume, str(lk["skin"]))
	var bw: float = float(lk.get("bw", 1)) if Js.vero(lk.get("bw", 1)) else 1.0
	var S: Dictionary = sk_of(pose, tt)
	var L: Array = S["L"]
	var A: Array = S["A"]
	var sh: Array = S["sh"]
	var shx: float = sh[0]
	var shy: float = sh[1]
	_cr = cos(rot)
	_sr = sin(rot)
	var man: bool = Js.vero(un.get("man"))
	if costume == "drago":
		_poly([[-0.06, 0.02], [-0.38, 0.1], [-0.67, -0.07], [-0.85, -0.34], [-0.67, -0.22], [-0.4, -0.09], [-0.06, -0.13]], M_SK)
	elif costume == "astronauta":
		_poly([[shx - 0.36, shy + 0.05], [shx - 0.12, shy + 0.04], [-0.07, -0.08], [-0.3, -0.04]], M_PTF)
	# dietro: braccio e gamba lontani (pelle piu' scura), poi la gamba vicina, il bacino e il busto
	_arm(A[0], M_SKF, man)
	_leg(L[0], M_SKF, M_PTF, bw)
	_leg(L[1], M_SK, M_PT, bw)
	var hipx: float = 0.0
	var hipy: float = 0.03
	var Lt: float = MathJs.hypot(shx - hipx, shy - hipy)
	var ux: float = (shx - hipx) / Lt
	var uy: float = (shy - hipy) / Lt
	var nx: float = -uy
	var ny: float = ux
	var tp: Callable = func(t: float, f: float) -> Array: return [hipx + ux * Lt * t + nx * f * bw, hipy + uy * Lt * t + ny * f * bw]   # t: 0 anca -> 1 spalla; f>0 petto
	_poly([tp.call(-0.42, -0.15), tp.call(-0.42, 0.15), tp.call(-0.05, 0.17), tp.call(-0.05, -0.17)], M_PT)   # bacino
	_poly([tp.call(-0.2, -0.18), tp.call(0.35, -0.17), tp.call(0.75, -0.19), tp.call(1.02, -0.15), tp.call(1.1, 0.02), tp.call(1.02, 0.16), tp.call(0.7, 0.2), tp.call(0.35, 0.16), tp.call(-0.2, 0.18)], M_SH)
	_seg(sh, [shx + 0.03, shy - 0.14], 0.08, 0.08, M_SK)   # collo
	# testa: sprite ruotato con la figura, centro sopra la spalla
	var nome_posa: String = pose if pose is String else ""
	var dv: bool = nome_posa == "dive" or (pose is Dictionary and Js.vero(pose.get("dv")))
	var dk: float = clampf(rot / 1.25, 0.0, 1.0) if dv else 0.0
	var hrot: float = 0.0 if hk < 0.8 else rot * (1.0 - 0.75 * dk)
	var hcr: float = cos(hrot)
	var hsr: float = sin(hrot)
	var hc: Array = _t([shx + 0.04 - 0.26 * dk, shy - 0.36 * float(OPT["hk"]) + 0.06 * dk])
	var sm: bool = hk < 0.8
	var HD: Array = HEAD_S if sm else HEAD[int(lk.get("style", 0)) % HEAD.size()]
	var hd: Array = HD[0]
	var hq: float = float(OPT["hk"]) if sm else hk
	var hw: int = (hd[0] as String).length()
	var hh: int = hd.size()
	var hcx: float = HD[1]
	var hcy: float = HD[2]
	var hmap: Dictionary = {"S": M_HSK, "s": M_SKD, "H": M_HR, "h": M_HD, "E": M_EYE, "M": M_MO, "W": M_WH}
	var materiali_skin: Array = []
	if AspettoSkin.TESTE.has(costume):
		var testa_skin: Array = AspettoSkin.TESTE[costume]
		hd = testa_skin[1][0]
		var colori: Dictionary = testa_skin[2]
		hw = (hd[0] as String).length()
		hh = hd.size()
		hcx = (hw - 1) * 0.5
		hcy = hh * 0.58
		hq = hk * 1.3
		hmap = {}
		for chiave in colori:
			hmap[chiave] = 18 + materiali_skin.size()
			var c: String = colori[chiave]
			materiali_skin.append(_ombra_pelle(tinta) if c == "@shadow" else rgb(tinta if c == "@skin" else c))
	# Rettangolo che contiene la testa ruotata, anche per capelli lunghi e skin decentrate.
	var rx: float = maxf(hcx, hw - hcx)
	var ry: float = maxf(hcy, hh - hcy)
	var ex: float = hq * (absf(hcr) * rx + absf(hsr) * ry)
	var ey: float = hq * (absf(hsr) * rx + absf(hcr) * ry)
	var testa_x: float = hc[0]
	var testa_y: float = hc[1]
	var ix0: int = maxi(0, floori(testa_x - ex))
	var ix1: int = mini(n - 1, ceili(testa_x + ex))
	var iy0 := maxi(0, floori(testa_y - ey))
	var iy1 := mini(n - 1, ceili(testa_y + ey))
	_by0 = mini(_by0, iy0)
	_by1 = maxi(_by1, iy1)
	for j in range(iy0, iy1 + 1):
		_sx[j + 1] = mini(_sx[j + 1], ix0)
		_dx[j + 1] = maxi(_dx[j + 1], ix1)
		var dy: float = (j + 0.5 - testa_y) / hq
		for i in range(ix0 + ((ix0 + j) & (_passo_pixel - 1)), ix1 + 1, _passo_pixel):
			var dx: float = (i + 0.5 - testa_x) * face / hq
			var qx: int = int(floor(hcr * dx + hsr * dy + hcx))
			var qy: int = int(floor(-hsr * dx + hcr * dy + hcy))
			if qx < 0 or qy < 0 or qx >= hw or qy >= hh:
				continue
			var ch: String = (hd[qy] as String)[qx]
			if ch != ".":
				_id[j * n + i] = M_BND if (materiali_skin.is_empty() and man and qy == (2 if sm else 5)) else hmap[ch]
	_arm(A[1], M_SK, man)   # davanti: braccio vicino
	# Il molleggio a volte muove le ginocchia di meno di un pixel. Riusa la
	# colorazione solo quando la mappa dei materiali è identica per intero.
	var pronto: bool = not ghost and nome_posa == "ready"
	if pronto:
		var stile: Array = [face, hs, rot, tinta, lk["hair"], un, piatti]
		if _stile_pronto == stile and _id_pronto == _id:
			return _pronto.duplicate()
		_stile_pronto = stile.duplicate(true)
		_id_pronto = _id
	# colori
	var skin: Array = rgb(tinta)
	var cs: Array = skin if costume == EquipaggiamentoUt.SKIN_TIFOSO else rgb(un["shirt"])
	var y0: int = maxi(0, _by0 - 1)
	var y1: int = mini(n - 1, _by1 + 1)
	var out: PackedByteArray = PackedByteArray()
	out.resize(n * n * 4)
	if ghost:
		# La scia usa solo la sagoma a scacchiera e un colore della maglia.
		var gc: int = _rgba(tone(cs, 0.35))
		for j in range(y0, y1 + 1):
			var x0 := _sx[j + 1]
			var x1 := _dx[j + 1]
			for i in range(x0 + ((x0 + j) & 1), x1 + 1, 2):
				var pos: int = j * n + i
				if _id[pos] != 0:
					out.encode_u32(pos * 4, gc)
		return {"img": Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, out), "n": n, "c0": c0, "data": out}
	var fr: int = 1 if face > 0 else -1
	var idv: PackedByteArray = _id
	var motivo: String = str(un.get("pat", ""))
	# I worker hanno ciascuno il proprio Atleta. La tavolozza dipende dai
	# colori del giocatore e della divisa, mai dalla posizione degli arti.
	var colori: Array = [tinta, lk["hair"], cs, un["shorts"], un["socks"], un["shoe"], un.get("man"), un.get("shirtB"), motivo, materiali_skin, piatti]
	if _colori != colori:
		_colori = colori
		_prepara_palette(un, skin, cs, rgb(lk["hair"]), man, materiali_skin, motivo)
	var pal: PackedInt32Array = _palette
	var linea: PackedByteArray = _linea
	var auto: PackedByteArray = _auto
	var lp: float = float(un.get("lp", -1.0)) if Js.vero(un.get("oro")) else -1.0   # divisa Oro Nero: il riflesso che scorre
	var lk0: int = int(Js.arrotonda(n * 0.35 + lp * n * 1.1))
	var lw: int = maxi(2, int(Js.arrotonda(n / 40.0)))
	for j in range(y0, y1 + 1):
		var row_start: int = j * n
		var has_below: bool = j + 1 < n
		var has_above: bool = j > 0
		# Il contorno usa i quattro vicini, anche su righe senza materiale.
		var x0 := maxi(0, mini(_sx[j + 1] - 1, mini(_sx[j], _sx[j + 2])))
		var x1 := mini(n - 1, maxi(_dx[j + 1] + 1, maxi(_dx[j], _dx[j + 2])))
		for i in range(x0, x1 + 1):
			var p: int = row_start + i
			var k: int = idv[p]
			var r: int = -1   # indice nella palette (0 base, 1 chiaro, 2 scuro) o -2 per il contorno
			if k != 0:
				var dn: int = idv[p + n] if has_below else 0
				var bi: int = i - fr
				var bk: int = idv[row_start + bi] if (bi >= 0 and bi < n) else 0
				if linea[k] != 0 and ((dn != 0 and dn != k and linea[dn] != 0 and k != M_SO and dn != M_SO) or (bk != 0 and bk != k and linea[bk] != 0 and k != M_SO and bk != M_SO)):
					r = -2
				elif auto[k] != 0:
					var up: int = idv[p - n] if has_above else 0
					var fi: int = i + fr
					var fw: int = idv[p + fr] if fi >= 0 and fi < n else 0
					if (up != k or fw != k) and dn == k:
						r = 1
					elif dn != k or bk != k:
						r = 2
					else:
						# Ombra larga 3 pixel sul lato opposto alla luce.
						var avanti: int = i + 3 * fr
						var dietro: int = i - 3 * fr
						var thick: bool = fw == k and avanti >= 0 and avanti < n and idv[p + 2 * fr] == k and idv[p + 3 * fr] == k
						var dark: bool = thick and (dietro < 0 or dietro >= n or idv[p - 2 * fr] != k or idv[p - 3 * fr] != k)
						r = 2 if dark else 0
				else:
					r = 0
			elif (i > 0 and idv[p - 1] != 0) or (i + 1 < n and idv[p + 1] != 0) \
					or (has_above and idv[p - n] != 0) or (has_below and idv[p + n] != 0):
				r = -2
			if r == -1:
				continue
			if r == -2:
				out.encode_u32(p * 4, 0xff180c0e)   # RGBA (14, 12, 24, 255)
			else:
				var riga: int = k
				if motivo != "" and k == M_SH and auto[k] != 0:   # dal pixel alle coordinate del busto (t lungo il busto, f verso il petto)
					var px: float = (i + 0.5 - c0) / (face * hs)
					var py: float = (j + 0.5 - c0) / hs
					var dx: float = _cr * px + _sr * py - hipx
					var dy: float = -_sr * px + _cr * py - hipy
					var tu: float = (dx * ux + dy * uy) / Lt
					var fv: float = (dx * nx + dy * ny) / bw
					if tu > -0.25 and tu < 1.15 and absf(fv) < 0.22 and EquipaggiamentoUt.eq_pat_hit(motivo, (fv + 0.2) / 0.4, (1.1 - tu) / 1.3):
						riga = 17
				out.encode_u32(p * 4, pal[riga * 3 + r])
				if lp >= 0.0 and k == M_SH and absi(i + j - lk0) < lw:
					var chiaro: Array = tone([out[p * 4], out[p * 4 + 1], out[p * 4 + 2]], 0.7)
					for c in 3:
						out[p * 4 + c] = int(chiaro[c])
	var risultato: Dictionary = {"img": Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, out), "n": n, "c0": c0, "data": out}
	if pronto:
		_pronto = risultato.duplicate()
	return risultato


var _stile_pronto: Array = []
var _id_pronto: PackedByteArray = PackedByteArray()
var _pronto: Dictionary = {}
var _colori: Array = []
var _palette: PackedInt32Array = PackedInt32Array()
var _linea: PackedByteArray = PackedByteArray()
var _auto: PackedByteArray = PackedByteArray()


## encode_u32 scrive prima il byte meno significativo.
static func _rgba(c: Array) -> int:
	return int(c[0]) | (int(c[1]) << 8) | (int(c[2]) << 16) | 0xff000000


func _prepara_palette(un: Dictionary, skin: Array, cs: Array, hair: Array, man: bool, materiali_skin: Array, motivo: String) -> void:
	var sorts: Array = rgb(un["shorts"])
	var base: Array = [null, skin, tone(skin, -0.2), hair, cs, sorts, tone(sorts, -0.15), rgb(un["socks"]), rgb(un["shoe"]),
		[238, 242, 248], tone(hair, -0.4), tone(skin, -0.22), [20, 18, 30], tone(skin, -0.5), [255, 255, 255], skin, rgb(un["man"]) if man else skin]
	if motivo != "":
		base.append(rgb(un["shirtB"]))
	var n: int = 18 + materiali_skin.size()
	_palette.resize(n * 3)
	_linea.resize(n)
	_auto.resize(n)
	var piatti: bool = OPT["flat"]
	for k in range(1, base.size()):
		_palette[k * 3] = _rgba(base[k])
		_palette[k * 3 + 1] = _rgba(tone(base[k], 0.22))
		_palette[k * 3 + 2] = _rgba(tone(base[k], -0.3))
		_linea[k] = int(LINEA.has(k))
		_auto[k] = int(AUTO.has(k) and not piatti)
	for i in materiali_skin.size():
		_palette[(18 + i) * 3] = _rgba(materiali_skin[i])
