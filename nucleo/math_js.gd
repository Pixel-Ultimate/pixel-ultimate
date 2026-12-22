class_name MathJs
extends RefCounted
## Matematica di JavaScript (V8 12.4, quella di Node 22 e di Chrome) riprodotta BIT PER BIT, per il motore di gioco.
## Perche': misurato il 28/11/2026 su 300.000 valori, Math.hypot di V8 differisce da sqrt(a*a+b*b) nel 37% dei casi (normalizza e usa la
## somma di Kahan) e log, exp, sin, cos, atan2, pow, asin, acos differiscono dalla libreria C nel 2-13% dei casi; sui telefoni la libreria
## matematica cambia ancora. Il motore usa SOLO queste funzioni (tools/controlli.js lo controlla): cosi' la simulazione e' identica alla PWA
## e uguale su Android, iOS e computer. sqrt, abs, floor restano quelle di Godot: sono esatte ovunque (IEEE 754).
## Origine: v8/src/builtins/math.tq (MathHypot) e v8/src/base/ieee754.cc (derivato da fdlibm, Sun Microsystems), tag 12.4.254.
## Dentro la classe le chiamate tra funzioni omonime di quelle di Godot si scrivono SEMPRE MathJs.nome(): GDScript sceglierebbe la funzione globale.
## Limite: sin e cos esatti fino a |x| = 823550 (riduzione «media»); oltre, usano quelle di Godot e lo segnalano (nel gioco non succede).

## ATTENZIONE: `_b` e' un buffer di lavoro condiviso (e statico): le funzioni di questa classe NON sono sicure se chiamate da due thread insieme. Oggi i calcoli lunghi in un thread
## (cambio stagione, calcoli pronti) non usano mai MathJs in parallelo con la partita sul thread principale; chi cambia questo vincolo deve dare a ogni thread il suo buffer.
static var _b: PackedByteArray = _nuovo_buffer()
## Costanti lunghe di fdlibm come BIT ESATTI: Godot legge male alcune costanti decimali lunghe scritte nel codice (misurato: per esempio
## 9.33263618503218878990e-302 e 1.2246467991473531772E-16), mentre i decimali corti li legge giusti. I bit li ha calcolati JavaScript
## dal testo originale di V8 (accanto a ogni valore). Il blocco si rigenera, non si scrive a mano.
static var _K: PackedFloat64Array = _costanti([
	"40862e42fefa39ef",  # 7.09782712893383973096e+02
	"40874910d52d3051",  # 7.45133219101941108420e+02
	"3ff71547652b82fe",  # 1.44269504088896338700e+00
	"3fc555555555553e",  # 1.66666666666666019037e-01
	"3f66c16c16bebd93",  # 2.77777777770155933842e-03
	"3f11566aaf25de2c",  # 6.61375632143793436117e-05
	"3ebbbd41c5d26bf1",  # 1.65339022054652515390e-06
	"3e66376972bea4d0",  # 4.13813679705723846039e-08
	"4005bf0a8b145769",  # 2.718281828459045
	"7e37e43c8800759c",  # 1.0e+300
	"0170000000000000",  # 9.33263618503218878990e-302
	"7fe0000000000000",  # 8.988465674311579539e307
	"3fe62e42fee00000",  # 6.93147180369123816490e-01
	"3dea39ef35793c76",  # 1.90821492927058770002e-10
	"4350000000000000",  # 1.80143985094819840000e+16
	"3fe5555555555593",  # 6.666666666666735130e-01
	"3fd999999997fa04",  # 3.999999999940941908e-01
	"3fd2492494229359",  # 2.857142874366239149e-01
	"3fcc71c51d8e78af",  # 2.222219843214978396e-01
	"3fc7466496cb03de",  # 1.818357216161805012e-01
	"3fc39a09d078c69f",  # 1.531383769920937332e-01
	"3fc2f112df3e5244",  # 1.479819860511658591e-01
	"3fd5555555555555",  # 0.33333333333333333
	"3fa555555555554c",  # 4.16666666666666019037e-02
	"3f56c16c16c15177",  # 1.38888888888741095749e-03
	"3efa01a019cb1590",  # 2.48015872894767294178e-05
	"3e927e4f809c52ad",  # 2.75573143513906633035e-07
	"3e21ee9ebdb4b1c4",  # 2.08757232129817482790e-09
	"3da8fae9be8838d4",  # 1.13596475577881948265e-11
	"3fc5555555555549",  # 1.66666666666666324348e-01
	"3f8111111110f8a6",  # 8.33333333332248946124e-03
	"3f2a01a019c161d5",  # 1.98412698298579493134e-04
	"3ec71de357b1fe7d",  # 2.75573137070700676789e-06
	"3e5ae5e68a2b9ceb",  # 2.50507602534068634195e-08
	"3de5d93a5acfd57c",  # 1.58969099521155010221e-10
	"3fe45f306dc9c883",  # 6.36619772367581382433e-01
	"3ff921fb54400000",  # 1.57079632673412561417e+00
	"3dd0b4611a626331",  # 6.07710050650619224932e-11
	"3dd0b4611a600000",  # 6.07710050630396597660e-11
	"3ba3198a2e037073",  # 2.02226624879595063154e-21
	"3ba3198a2e000000",  # 2.02226624871116645580e-21
	"397b839a252049c1",  # 8.47842766036889956997e-32
	"3fddac670561bb4f",  # 4.63647609000806093515e-01
	"3fe921fb54442d18",  # 7.85398163397448278999e-01
	"3fef730bd281f69b",  # 9.82793723247329054082e-01
	"3ff921fb54442d18",  # 1.57079632679489655800e+00
	"3c7a2b7f222f65e2",  # 2.26987774529616870924e-17
	"3c81a62633145c07",  # 3.06161699786838301793e-17
	"3c7007887af0cbbd",  # 1.39033110312309984516e-17
	"3c91a62633145c07",  # 6.12323399573676603587e-17
	"3fd555555555550d",  # 3.33333333333329318027e-01
	"3fc999999998ebc4",  # 1.99999999998764832476e-01
	"3fc24924920083ff",  # 1.42857142725034663711e-01
	"3fbc71c6fe231671",  # 1.11111104054623557880e-01
	"3fb745cdc54c206e",  # 9.09088713343650656196e-02
	"3fb3b0f2af749a6d",  # 7.69187620504482999495e-02
	"3fb10d66a0d03d51",  # 6.66107313738753120669e-02
	"3fadde2d52defd9a",  # 5.83357013379057348645e-02
	"3fa97b4b24760deb",  # 4.97687799461593236017e-02
	"3fa2b4442c6a6c2f",  # 3.65315727442169155270e-02
	"3f90ad3ae322da11",  # 1.62858201153657823623e-02
	"7e37e43c8800759c",  # 1.0e300
	"01a56e1fc2f8f359",  # 1.0e-300
	"3fe921fb54442d18",  # 7.8539816339744827900E-01
	"3ff921fb54442d18",  # 1.5707963267948965580E+00
	"400921fb54442d18",  # 3.1415926535897931160E+00
	"3ca1a62633145c07",  # 1.2246467991473531772E-16
	"3fc5555555555555",  # 1.66666666666666657415e-01
	"3fd4d61203eb6f7d",  # 3.25565818622400915405e-01
	"3fc9c1550e884455",  # 2.01212532134862925881e-01
	"3fa48228b5688f3b",  # 4.00555345006794114027e-02
	"3f49efe07501b288",  # 7.91534994289814532176e-04
	"3f023de10dfdf709",  # 3.47933107596021167570e-05
	"40033a271c8a2d4b",  # 2.40339491173441421878e+00
	"40002ae59c598ac8",  # 2.02094576023350569471e+00
	"3fe6066c1b8d0159",  # 6.88283971605453293030e-01
	"3fb3b8c5b12e9282",  # 7.70381505559019352791e-02
	"400921fb54442d18",  # 3.14159265358979311600e+00
	"3fe2b80340000000",  # 5.84962487220764160156e-01
	"3e4cfdeb43cfd006",  # 1.35003920212974897128e-08
	"4340000000000000",  # 9007199254740992.0
	"3fe3333333333303",  # 5.99999999999994648725e-01
	"3fdb6db6db6fabff",  # 4.28571428578550184252e-01
	"3fd55555518f264d",  # 3.33333329818377432918e-01
	"3fd17460a91d4101",  # 2.72728123808534006489e-01
	"3fcd864a93c9db65",  # 2.30660745775561754067e-01
	"3fca7e284a454eef",  # 2.06975017800338417784e-01
	"3fe62e42fefa39ef",  # 6.93147180559945286227e-01
	"3fe62e4300000000",  # 6.93147182464599609375e-01
	"3e205c610ca86c39",  # 1.90465429995776804525e-09
	"3c971547652b82fe",  # 8.0085662595372944372e-0017
	"3feec709dc3a03fd",  # 9.61796693925975554329e-01
	"3feec709e0000000",  # 9.61796700954437255859e-01
	"3e3e2fe0145b01f5",  # 7.02846165095275826516e-09
	"3ff7154760000000",  # 1.44269502162933349609e+00
	"3e54ae0bf85ddf44",  # 1.92596299112661746887e-08
	"3fd5555555555555",  # 0.3333333333333333333333
])


static func _costanti(esadecimali: Array) -> PackedFloat64Array:
	var k: PackedFloat64Array = PackedFloat64Array()
	var b: PackedByteArray = PackedByteArray()
	b.resize(8)
	for h in esadecimali:
		b.encode_u32(4, (h as String).substr(0, 8).hex_to_int())
		b.encode_u32(0, (h as String).substr(8, 8).hex_to_int())
		k.append(b.decode_double(0))
	return k


static func _nuovo_buffer() -> PackedByteArray:
	var b: PackedByteArray = PackedByteArray()
	b.resize(8)
	return b


# --- parole a 32 bit di un double (GET_HIGH_WORD, GET_LOW_WORD, INSERT_WORDS, SET_HIGH_WORD, SET_LOW_WORD) ---
static func _alta(x: float) -> int:
	_b.encode_double(0, x)
	return Js.int32(_b.decode_u32(4))


static func _bassa(x: float) -> int:
	_b.encode_double(0, x)
	return _b.decode_u32(0)


static func _parole(alta: int, bassa: int) -> float:
	_b.encode_u32(4, alta & 0xFFFFFFFF)
	_b.encode_u32(0, bassa & 0xFFFFFFFF)
	return _b.decode_double(0)


static func _con_alta(x: float, alta: int) -> float:
	return _parole(alta, _bassa(x))


static func _con_bassa(x: float, bassa: int) -> float:
	return _parole(_alta(x), bassa)


## Math.hypot(a, b) di V8: normalizza per il massimo e somma i quadrati con la compensazione di Kahan.
static func hypot(a: float, b: float) -> float:
	var aa: float = absf(a)
	var ab: float = absf(b)
	# somma di Kahan srotolata sui due valori (niente lista a ogni chiamata: e' la funzione piu' usata dal motore). Stesse operazioni, stesso ordine:
	# al primo giro somma e compensazione sono 0, quindi al secondo l'addendo e' il quadrato esatto. Il valore piu' grande diviso per se stesso fa 1.
	if aa >= ab and aa > 0.0 and aa < INF:
		var na: float = ab / aa
		return sqrt(1.0 + na * na) * aa
	if ab > aa and ab < INF:
		var nb: float = aa / ab
		return sqrt(nb * nb + 1.0) * ab
	# restano i casi speciali: tutti e due 0, un infinito (vince anche su NaN) o un NaN (ogni confronto sopra e' falso)
	if aa == INF or ab == INF:
		return INF
	return NAN if is_nan(a) or is_nan(b) else 0.0


## Math.exp
static func exp(x: float) -> float:
	# Gli esponenti piccoli (i filtri di movimento e marcatura, dieci volte per passo) saltano la riduzione dell'argomento: e' il ramo k = 0 di fdlibm,
	# scritto da solo. I limiti stanno dentro quelli del ramo completo (2^-28 e 0,5 ln 2).
	var ax: float = absf(x)
	if ax > 1.0e-8 and ax < 0.34:
		var q: float = x * x
		var r: float = x - q * (_K[3] + q * (-_K[4] + q * (_K[5] + q * (-_K[6] + q * _K[7]))))
		return 1.0 - ((x * r) / (r - 2.0) - x)
	var O_THRESHOLD: float = _K[0]
	var U_THRESHOLD: float = -_K[1]
	var INVLN2: float = _K[2]
	var P1: float = _K[3]
	var P2: float = -_K[4]
	var P3: float = _K[5]
	var P4: float = -_K[6]
	var P5: float = _K[7]
	var E: float = _K[8]
	var HUGE: float = _K[9]
	var TWOM1000: float = _K[10]
	var TWO1023: float = _K[11]
	var ln2hi: Array[float] = [_K[12], -_K[12]]
	var ln2lo: Array[float] = [_K[13], -_K[13]]
	var half: Array[float] = [0.5, -0.5]
	var hi: float = 0.0
	var lo: float = 0.0
	var k: int = 0
	var hx: int = _alta(x)
	var xsb: int = (hx >> 31) & 1
	hx &= 0x7FFFFFFF
	if hx >= 0x40862E42:
		if hx >= 0x7FF00000:
			if ((hx & 0xFFFFF) | _bassa(x)) != 0:
				return x + x
			return x if xsb == 0 else 0.0
		if x > O_THRESHOLD:
			return HUGE * HUGE
		if x < U_THRESHOLD:
			return TWOM1000 * TWOM1000
	if hx > 0x3FD62E42:
		if hx < 0x3FF0A2B2:
			if x == 1.0:
				return E
			hi = x - ln2hi[xsb]
			lo = ln2lo[xsb]
			k = 1 - xsb - xsb
		else:
			k = int(INVLN2 * x + half[xsb])
			var tk: float = k
			hi = x - tk * ln2hi[0]
			lo = tk * ln2lo[0]
		x = hi - lo
	elif hx < 0x3E300000:
		if HUGE + x > 1.0:
			return 1.0 + x
	else:
		k = 0
	var t: float = x * x
	var twopk: float
	if k >= -1021:
		twopk = _parole(0x3FF00000 + (k << 20), 0)
	else:
		twopk = _parole(0x3FF00000 + ((k + 1000) << 20), 0)
	var c: float = x - t * (P1 + t * (P2 + t * (P3 + t * (P4 + t * P5))))
	if k == 0:
		return 1.0 - ((x * c) / (c - 2.0) - x)
	var y: float = 1.0 - ((lo - (x * c) / (2.0 - c)) - hi)
	if k >= -1021:
		if k == 1024:
			return y * 2.0 * TWO1023
		return y * twopk
	return y * twopk * TWOM1000


## Math.log
static func log(x: float) -> float:
	var LN2_HI: float = _K[12]
	var LN2_LO: float = _K[13]
	var TWO54: float = _K[14]
	var LG1: float = _K[15]
	var LG2: float = _K[16]
	var LG3: float = _K[17]
	var LG4: float = _K[18]
	var LG5: float = _K[19]
	var LG6: float = _K[20]
	var LG7: float = _K[21]
	var hx: int = _alta(x)
	var lx: int = _bassa(x)
	var k: int = 0
	if hx < 0x00100000:
		if ((hx & 0x7FFFFFFF) | lx) == 0:
			return -INF
		if hx < 0:
			return NAN
		k -= 54
		x *= TWO54
		hx = _alta(x)
	if hx >= 0x7FF00000:
		return x + x
	k += (hx >> 20) - 1023
	hx &= 0x000FFFFF
	var i: int = (hx + 0x95F64) & 0x100000
	x = _con_alta(x, hx | (i ^ 0x3FF00000))
	k += (i >> 20)
	var f: float = x - 1.0
	var dk: float
	if (0x000FFFFF & (2 + hx)) < 3:
		if f == 0.0:
			if k == 0:
				return 0.0
			dk = k
			return dk * LN2_HI + dk * LN2_LO
		var r0: float = f * f * (0.5 - _K[22] * f)
		if k == 0:
			return f - r0
		dk = k
		return dk * LN2_HI - ((r0 - dk * LN2_LO) - f)
	var s: float = f / (2.0 + f)
	dk = k
	var z: float = s * s
	i = hx - 0x6147A
	var w: float = z * z
	var j: int = 0x6B851 - hx
	var t1: float = w * (LG2 + w * (LG4 + w * LG6))
	var t2: float = z * (LG1 + w * (LG3 + w * (LG5 + w * LG7)))
	i |= j
	var r: float = t2 + t1
	if i > 0:
		var hfsq: float = 0.5 * f * f
		if k == 0:
			return f - (hfsq - s * (hfsq + r))
		return dk * LN2_HI - ((hfsq - (s * (hfsq + r) + dk * LN2_LO)) - f)
	if k == 0:
		return f - s * (f - r)
	return dk * LN2_HI - ((s * (f - r) - dk * LN2_LO) - f)


static func _kernel_cos(x: float, y: float) -> float:
	var C1: float = _K[23]
	var C2: float = -_K[24]
	var C3: float = _K[25]
	var C4: float = -_K[26]
	var C5: float = _K[27]
	var C6: float = -_K[28]
	var ix: int = _alta(x) & 0x7FFFFFFF
	if ix < 0x3E400000:
		if int(x) == 0:
			return 1.0
	var z: float = x * x
	var r: float = z * (C1 + z * (C2 + z * (C3 + z * (C4 + z * (C5 + z * C6)))))
	if ix < 0x3FD33333:
		return 1.0 - (0.5 * z - (z * r - x * y))
	var qx: float
	if ix > 0x3FE90000:
		qx = 0.28125
	else:
		qx = _parole(ix - 0x00200000, 0)
	var iz: float = 0.5 * z - qx
	var a: float = 1.0 - qx
	return a - (iz - (z * r - x * y))


static func _kernel_sin(x: float, y: float, iy: int) -> float:
	var S1: float = -_K[29]
	var S2: float = _K[30]
	var S3: float = -_K[31]
	var S4: float = _K[32]
	var S5: float = -_K[33]
	var S6: float = _K[34]
	var ix: int = _alta(x) & 0x7FFFFFFF
	if ix < 0x3E400000:
		if int(x) == 0:
			return x
	var z: float = x * x
	var v: float = z * x
	var r: float = S2 + z * (S3 + z * (S4 + z * (S5 + z * S6)))
	if iy == 0:
		return x + v * (S1 + z * r)
	return x - ((z * (0.5 * y - v * r) - y) - v * S1)


const _NPIO2_HW: Array[int] = [
	0x3FF921FB, 0x400921FB, 0x4012D97C, 0x401921FB, 0x401F6A7A, 0x4022D97C,
	0x4025FDBB, 0x402921FB, 0x402C463A, 0x402F6A7A, 0x4031475C, 0x4032D97C,
	0x40346B9C, 0x4035FDBB, 0x40378FDB, 0x403921FB, 0x403AB41B, 0x403C463A,
	0x403DD85A, 0x403F6A7A, 0x40407E4C, 0x4041475C, 0x4042106C, 0x4042D97C,
	0x4043A28C, 0x40446B9C, 0x404534AC, 0x4045FDBB, 0x4046C6CB, 0x40478FDB,
	0x404858EB, 0x404921FB]


## __ieee754_rem_pio2: riduce x a [-pi/4, pi/4]. Restituisce [n, y0, y1]: la riduzione «media» fino a 2^19*pi/2 e, oltre, quella a 24 bit per volta (__kernel_rem_pio2).
static func _rem_pio2(x: float) -> Array:
	var INVPIO2: float = _K[35]
	var PIO2_1: float = _K[36]
	var PIO2_1T: float = _K[37]
	var PIO2_2: float = _K[38]
	var PIO2_2T: float = _K[39]
	var PIO2_3: float = _K[40]
	var PIO2_3T: float = _K[41]
	var hx: int = _alta(x)
	var ix: int = hx & 0x7FFFFFFF
	var z: float
	var y0: float
	var y1: float
	if ix <= 0x3FE921FB:
		return [0, x, 0.0]
	if ix < 0x4002D97C:
		if hx > 0:
			z = x - PIO2_1
			if ix != 0x3FF921FB:
				y0 = z - PIO2_1T
				y1 = (z - y0) - PIO2_1T
			else:
				z -= PIO2_2
				y0 = z - PIO2_2T
				y1 = (z - y0) - PIO2_2T
			return [1, y0, y1]
		z = x + PIO2_1
		if ix != 0x3FF921FB:
			y0 = z + PIO2_1T
			y1 = (z - y0) + PIO2_1T
		else:
			z += PIO2_2
			y0 = z + PIO2_2T
			y1 = (z - y0) + PIO2_2T
		return [-1, y0, y1]
	if ix <= 0x413921FB:
		var t: float = absf(x)
		var n: int = int(t * INVPIO2 + 0.5)
		var fn: float = n
		var r: float = t - fn * PIO2_1
		var w: float = fn * PIO2_1T
		if n < 32 and ix != _NPIO2_HW[n - 1]:
			y0 = r - w
		else:
			var j: int = ix >> 20
			y0 = r - w
			var i: int = j - ((_alta(y0) >> 20) & 0x7FF)
			if i > 16:
				t = r
				w = fn * PIO2_2
				r = t - w
				w = fn * PIO2_2T - ((t - r) - w)
				y0 = r - w
				i = j - ((_alta(y0) >> 20) & 0x7FF)
				if i > 49:
					t = r
					w = fn * PIO2_3
					r = t - w
					w = fn * PIO2_3T - ((t - r) - w)
					y0 = r - w
		y1 = (r - y0) - w
		if hx < 0:
			return [-n, -y0, -y1]
		return [n, y0, y1]
	# argomento grande (|x| > 2^19*pi/2): riduzione con il prodotto per 2/pi a 24 bit per volta, come __ieee754_rem_pio2 -> __kernel_rem_pio2
	var e0: int = (ix >> 20) - 1046   # ilogb(|x|) - 23
	var zz: float = _parole(ix - (e0 << 20), _bassa(x))
	var tx: Array = [0.0, 0.0, 0.0]
	for k in 2:
		tx[k] = float(int(zz))
		zz = (zz - tx[k]) * 16777216.0
	tx[2] = zz
	var nx: int = 3
	while tx[nx - 1] == 0.0:
		nx -= 1
	var rr: Array = MathJsRiduzione.kernel_rem_pio2(tx, e0, nx)
	if hx < 0:
		return [-int(rr[0]), -float(rr[1]), -float(rr[2])]
	return rr


## Math.sin
static func sin(x: float) -> float:
	var ix: int = _alta(x) & 0x7FFFFFFF
	if ix <= 0x3FE921FB:
		return _kernel_sin(x, 0.0, 0)
	if ix >= 0x7FF00000:
		return x - x
	var r: Array = _rem_pio2(x)
	match (r[0] as int) & 3:
		0:
			return _kernel_sin(r[1], r[2], 1)
		1:
			return _kernel_cos(r[1], r[2])
		2:
			return -_kernel_sin(r[1], r[2], 1)
		_:
			return -_kernel_cos(r[1], r[2])


## Math.cos
static func cos(x: float) -> float:
	var ix: int = _alta(x) & 0x7FFFFFFF
	if ix <= 0x3FE921FB:
		return _kernel_cos(x, 0.0)
	if ix >= 0x7FF00000:
		return x - x
	var r: Array = _rem_pio2(x)
	match (r[0] as int) & 3:
		0:
			return _kernel_cos(r[1], r[2])
		1:
			return -_kernel_sin(r[1], r[2], 1)
		2:
			return -_kernel_cos(r[1], r[2])
		_:
			return _kernel_sin(r[1], r[2], 1)


static var _ATANHI: Array[float] = [_K[42], _K[43], _K[44], _K[45]]
static var _ATANLO: Array[float] = [_K[46], _K[47], _K[48], _K[49]]
static var _AT: Array[float] = [_K[50], -_K[51], _K[52], -_K[53],
	_K[54], -_K[55], _K[56], -_K[57],
	_K[58], -_K[59], _K[60]]


## Math.atan
static func atan(x: float) -> float:
	var hx: int = _alta(x)
	var ix: int = hx & 0x7FFFFFFF
	var id: int
	if ix >= 0x44100000:
		if ix > 0x7FF00000 or (ix == 0x7FF00000 and _bassa(x) != 0):
			return x + x
		return _ATANHI[3] + _ATANLO[3] if hx > 0 else -_ATANHI[3] - _ATANLO[3]
	if ix < 0x3FDC0000:
		if ix < 0x3E400000:
			if _K[61] + x > 1.0:
				return x
		id = -1
	else:
		x = absf(x)
		if ix < 0x3FF30000:
			if ix < 0x3FE60000:
				id = 0
				x = (2.0 * x - 1.0) / (2.0 + x)
			else:
				id = 1
				x = (x - 1.0) / (x + 1.0)
		elif ix < 0x40038000:
			id = 2
			x = (x - 1.5) / (1.0 + 1.5 * x)
		else:
			id = 3
			x = -1.0 / x
	var z: float = x * x
	var w: float = z * z
	var s1: float = z * (_AT[0] + w * (_AT[2] + w * (_AT[4] + w * (_AT[6] + w * (_AT[8] + w * _AT[10])))))
	var s2: float = w * (_AT[1] + w * (_AT[3] + w * (_AT[5] + w * (_AT[7] + w * _AT[9]))))
	if id < 0:
		return x - x * (s1 + s2)
	z = _ATANHI[id] - ((x * (s1 + s2) - _ATANLO[id]) - x)
	return -z if hx < 0 else z


## Math.atan2(y, x)
static func atan2(y: float, x: float) -> float:
	var TINY: float = _K[62]
	var PI_O_4: float = _K[63]
	var PI_O_2: float = _K[64]
	var PI_: float = _K[65]
	var PI_LO: float = _K[66]
	var hx: int = _alta(x)
	var lx: int = _bassa(x)
	var ix: int = hx & 0x7FFFFFFF
	var hy: int = _alta(y)
	var ly: int = _bassa(y)
	var iy: int = hy & 0x7FFFFFFF
	if (ix | (((lx | ((-lx) & 0xFFFFFFFF)) & 0xFFFFFFFF) >> 31)) > 0x7FF00000 or (iy | (((ly | ((-ly) & 0xFFFFFFFF)) & 0xFFFFFFFF) >> 31)) > 0x7FF00000:
		return x + y
	if (Js.int32(hx - 0x3FF00000) | lx) == 0:
		return MathJs.atan(y)
	var m: int = ((hy >> 31) & 1) | ((hx >> 30) & 2)
	if (iy | ly) == 0:
		match m:
			0, 1:
				return y
			2:
				return PI_ + TINY
			_:
				return -PI_ - TINY
	if (ix | lx) == 0:
		return -PI_O_2 - TINY if hy < 0 else PI_O_2 + TINY
	if ix == 0x7FF00000:
		if iy == 0x7FF00000:
			match m:
				0:
					return PI_O_4 + TINY
				1:
					return -PI_O_4 - TINY
				2:
					return 3.0 * PI_O_4 + TINY
				_:
					return -3.0 * PI_O_4 - TINY
		match m:
			0:
				return 0.0
			1:
				return -0.0
			2:
				return PI_ + TINY
			_:
				return -PI_ - TINY
	if iy == 0x7FF00000:
		return -PI_O_2 - TINY if hy < 0 else PI_O_2 + TINY
	var k: int = (iy - ix) >> 20
	var z: float
	if k > 60:
		z = PI_O_2 + 0.5 * PI_LO
		m &= 1
	elif hx < 0 and k < -60:
		z = 0.0
	else:
		z = MathJs.atan(absf(y / x))   # MathJs. esplicito: senza, GDScript chiamerebbe atan() di Godot (diversa nel 3% dei casi)
	match m:
		0:
			return z
		1:
			return -z
		2:
			return PI_ - (z - PI_LO)
		_:
			return (z - PI_LO) - PI_


static var _PS: Array[float] = [_K[67], -_K[68], _K[69],
	-_K[70], _K[71], _K[72]]
static var _QS: Array[float] = [-_K[73], _K[74], -_K[75], _K[76]]


static func _ps(z: float) -> float:
	return z * (_PS[0] + z * (_PS[1] + z * (_PS[2] + z * (_PS[3] + z * (_PS[4] + z * _PS[5])))))


static func _qs(z: float) -> float:
	return 1.0 + z * (_QS[0] + z * (_QS[1] + z * (_QS[2] + z * _QS[3])))


## Math.asin
static func asin(x: float) -> float:
	var PIO2_HI: float = _K[45]
	var PIO2_LO: float = _K[49]
	var PIO4_HI: float = _K[43]
	var t: float = 0.0
	var hx: int = _alta(x)
	var ix: int = hx & 0x7FFFFFFF
	if ix >= 0x3FF00000:
		if ((ix - 0x3FF00000) | _bassa(x)) == 0:
			return x * PIO2_HI + x * PIO2_LO
		return NAN
	elif ix < 0x3FE00000:
		if ix < 0x3E400000:
			if _K[61] + x > 1.0:
				return x
		else:
			t = x * x
		return x + x * (_ps(t) / _qs(t))
	var w: float = 1.0 - absf(x)
	t = w * 0.5
	var p: float = _ps(t)
	var q: float = _qs(t)
	var s: float = sqrt(t)
	if ix >= 0x3FEF3333:
		w = p / q
		t = PIO2_HI - (2.0 * (s + s * w) - PIO2_LO)
	else:
		w = _con_bassa(s, 0)
		var c: float = (t - w * w) / (s + w)
		var r: float = p / q
		p = 2.0 * s * r - (PIO2_LO - 2.0 * c)
		q = PIO4_HI - 2.0 * w
		t = PIO4_HI - (p - q)
	return t if hx > 0 else -t


## Math.acos
static func acos(x: float) -> float:
	var PI_: float = _K[77]
	var PIO2_HI: float = _K[45]
	var PIO2_LO: float = _K[49]
	var hx: int = _alta(x)
	var ix: int = hx & 0x7FFFFFFF
	if ix >= 0x3FF00000:
		if ((ix - 0x3FF00000) | _bassa(x)) == 0:
			return 0.0 if hx > 0 else PI_ + 2.0 * PIO2_LO
		return NAN
	var z: float
	var s: float
	var r: float
	var w: float
	if ix < 0x3FE00000:
		if ix <= 0x3C600000:
			return PIO2_HI + PIO2_LO
		z = x * x
		r = _ps(z) / _qs(z)
		return PIO2_HI - (x - (PIO2_LO - x * r))
	elif hx < 0:
		z = (1.0 + x) * 0.5
		s = sqrt(z)
		r = _ps(z) / _qs(z)
		w = r * s - PIO2_LO
		return PI_ - 2.0 * (s + w)
	z = (1.0 - x) * 0.5
	s = sqrt(z)
	var df: float = _con_bassa(s, 0)
	var c: float = (z - df * df) / (s + df)
	r = _ps(z) / _qs(z)
	w = r * s + c
	return 2.0 * (df + w)


## Math.pow (e l'operatore **)
static func pow(x: float, y: float) -> float:
	const BP: Array[float] = [1.0, 1.5]
	var DP_H: Array[float] = [0.0, _K[78]]
	var DP_L: Array[float] = [0.0, _K[79]]
	var TWO53: float = _K[80]
	var HUGE: float = _K[61]
	var TINY: float = _K[62]
	var L1: float = _K[81]
	var L2: float = _K[82]
	var L3: float = _K[83]
	var L4: float = _K[84]
	var L5: float = _K[85]
	var L6: float = _K[86]
	var P1: float = _K[3]
	var P2: float = -_K[4]
	var P3: float = _K[5]
	var P4: float = -_K[6]
	var P5: float = _K[7]
	var LG2: float = _K[87]
	var LG2_H: float = _K[88]
	var LG2_L: float = -_K[89]
	var OVT: float = _K[90]
	var CP: float = _K[91]
	var CP_H: float = _K[92]
	var CP_L: float = -_K[93]
	var IVLN2: float = _K[2]
	var IVLN2_H: float = _K[94]
	var IVLN2_L: float = _K[95]
	var hx: int = _alta(x)
	var lx: int = _bassa(x)
	var hy: int = _alta(y)
	var ly: int = _bassa(y)
	var ix: int = hx & 0x7fffffff
	var iy: int = hy & 0x7fffffff
	var i: int
	var j: int
	var k: int
	var n: int
	var z: float
	var t: float
	var t1: float
	var t2: float
	var u: float
	var v: float
	var w: float
	var r: float
	if (iy | ly) == 0:
		return 1.0
	if ix > 0x7ff00000 or (ix == 0x7ff00000 and lx != 0) or iy > 0x7ff00000 or (iy == 0x7ff00000 and ly != 0):
		return x + y
	var yisint: int = 0
	if hx < 0:
		if iy >= 0x43400000:
			yisint = 2
		elif iy >= 0x3ff00000:
			k = (iy >> 20) - 0x3ff
			if k > 20:
				j = ly >> (52 - k)
				if Js.int32(j << (52 - k)) == Js.int32(ly):
					yisint = 2 - (j & 1)
			elif ly == 0:
				j = iy >> (20 - k)
				if (j << (20 - k)) == iy:
					yisint = 2 - (j & 1)
	if ly == 0:
		if iy == 0x7ff00000:
			if ((ix - 0x3ff00000) | lx) == 0:
				return y - y
			elif ix >= 0x3ff00000:
				return y if hy >= 0 else 0.0
			return -y if hy < 0 else 0.0
		if iy == 0x3ff00000:
			return 1.0 / x if hy < 0 else x
		if hy == 0x40000000:
			return x * x
		if hy == 0x3fe00000 and hx >= 0:
			return sqrt(x)
	var ax: float = absf(x)
	if lx == 0:
		if ix == 0x7ff00000 or ix == 0 or ix == 0x3ff00000:
			z = ax
			if hy < 0:
				z = 1.0 / z
			if hx < 0:
				if ((ix - 0x3ff00000) | yisint) == 0:
					z = NAN
				elif yisint == 1:
					z = -z
			return z
	n = (hx >> 31) + 1
	if (n | yisint) == 0:
		return NAN
	var s: float = 1.0
	if (n | (yisint - 1)) == 0:
		s = -1.0
	if iy > 0x41e00000:
		if iy > 0x43f00000:
			if ix <= 0x3fefffff:
				return HUGE * HUGE if hy < 0 else TINY * TINY
			if ix >= 0x3ff00000:
				return HUGE * HUGE if hy > 0 else TINY * TINY
		if ix < 0x3fefffff:
			return s * HUGE * HUGE if hy < 0 else s * TINY * TINY
		if ix > 0x3ff00000:
			return s * HUGE * HUGE if hy > 0 else s * TINY * TINY
		t = ax - 1.0
		w = (t * t) * (0.5 - t * (_K[96] - t * 0.25))
		u = IVLN2_H * t
		v = t * IVLN2_L - w * IVLN2
		t1 = _con_bassa(u + v, 0)
		t2 = v - (t1 - u)
	else:
		n = 0
		if ix < 0x00100000:
			ax *= TWO53
			n -= 53
			ix = _alta(ax)
		n += (ix >> 20) - 0x3ff
		j = ix & 0x000fffff
		ix = j | 0x3ff00000
		if j <= 0x3988E:
			k = 0
		elif j < 0xBB67A:
			k = 1
		else:
			k = 0
			n += 1
			ix -= 0x00100000
		ax = _con_alta(ax, ix)
		u = ax - BP[k]
		v = 1.0 / (ax + BP[k])
		var ss: float = u * v
		var s_h: float = _con_bassa(ss, 0)
		var t_h: float = _parole(((ix >> 1) | 0x20000000) + 0x00080000 + (k << 18), 0)
		var t_l: float = ax - (t_h - BP[k])
		var s_l: float = v * ((u - s_h * t_h) - s_h * t_l)
		var s2: float = ss * ss
		r = s2 * s2 * (L1 + s2 * (L2 + s2 * (L3 + s2 * (L4 + s2 * (L5 + s2 * L6)))))
		r += s_l * (s_h + ss)
		s2 = s_h * s_h
		t_h = _con_bassa(3.0 + s2 + r, 0)
		t_l = r - ((t_h - 3.0) - s2)
		u = s_h * t_h
		v = s_l * t_h + t_l * ss
		var p_h0: float = _con_bassa(u + v, 0)
		var p_l0: float = v - (p_h0 - u)
		var z_h: float = CP_H * p_h0
		var z_l: float = CP_L * p_h0 + p_l0 * CP + DP_L[k]
		t = n
		t1 = _con_bassa(((z_h + z_l) + DP_H[k]) + t, 0)
		t2 = z_l - (((t1 - t) - DP_H[k]) - z_h)
	var y1: float = _con_bassa(y, 0)
	var p_l: float = (y - y1) * t1 + y * t2
	var p_h: float = y1 * t1
	z = p_l + p_h
	j = _alta(z)
	i = Js.int32(_bassa(z))
	if j >= 0x40900000:
		if ((j - 0x40900000) | i) != 0:
			return s * HUGE * HUGE
		if p_l + OVT > z - p_h:
			return s * HUGE * HUGE
	elif (j & 0x7fffffff) >= 0x4090cc00:
		if (Js.int32(j - 0xc090cc00) | i) != 0:
			return s * TINY * TINY
		if p_l <= z - p_h:
			return s * TINY * TINY
	i = j & 0x7fffffff
	k = (i >> 20) - 0x3ff
	n = 0
	if i > 0x3fe00000:
		n = j + (0x00100000 >> (k + 1))
		k = ((n & 0x7fffffff) >> 20) - 0x3ff
		t = _parole(n & ~(0x000fffff >> k), 0)
		n = ((n & 0x000fffff) | 0x00100000) >> (20 - k)
		if j < 0:
			n = -n
		p_h -= t
	t = _con_bassa(p_l + p_h, 0)
	u = t * LG2_H
	v = (p_l - (t - p_h)) * LG2 + t * LG2_L
	z = u + v
	w = v - (z - u)
	t = z * z
	t1 = z - t * (P1 + t * (P2 + t * (P3 + t * (P4 + t * P5))))
	r = (z * t1) / ((t1 - 2.0) - (w + z * w))
	z = 1.0 - (r - z)
	j = _alta(z)
	j += Js.int32(n << 20)
	if (j >> 20) <= 0:
		return s * z * Vector2(2.0, 0.0).x ** n   # scalbn con la potenza di Godot: solo per risultati subnormali, che nel gioco non capitano   # scalbn: solo per risultati subnormali, che nel gioco non capitano
	return s * _con_alta(z, _alta(z) + Js.int32(n << 20))
