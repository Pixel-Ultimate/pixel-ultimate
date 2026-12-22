class_name Js
extends RefCounted
## Aritmetica di JavaScript riprodotta esattamente, per portare il codice della PWA senza cambiare i risultati
## (docs/PIANO-MIGRAZIONE-GODOT.md, Appendice A). Gli interi di GDScript sono a 64 bit: qui si rifanno a mano gli
## arrotondamenti a 32 bit che JavaScript fa da solo con |0, >>>, Math.imul.

const DUE_32: int = 4294967296


## ToInt32 di JavaScript (x|0) per un intero: tiene i 32 bit bassi, con segno.
static func int32(x: int) -> int:
	x = x & 0xFFFFFFFF
	return x - DUE_32 if x >= 0x80000000 else x


## ToUint32 (x>>>0).
static func uint32(x: int) -> int:
	return x & 0xFFFFFFFF


## Scorrimento senza segno a destra (x>>>n).
static func urshift(x: int, n: int) -> int:
	return (x & 0xFFFFFFFF) >> n


## Math.imul: prodotto a 32 bit con segno. Si moltiplica a pezzi di 16 bit per non superare i 64 bit.
static func imul(a: int, b: int) -> int:
	var ah: int = (a >> 16) & 0xFFFF
	var al: int = a & 0xFFFF
	var bh: int = (b >> 16) & 0xFFFF
	var bl: int = b & 0xFFFF
	return int32(al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16))


## Math.round: il piu' vicino, e a parita' verso +infinito (-2.5 -> -2). round() di Godot va lontano dallo zero (-2.5 -> -3).
## Restituisce un decimale come JavaScript; il chiamante converte con int() quando serve un intero.
static func arrotonda(x: float) -> float:
	var r: float = floorf(x)
	return r + 1.0 if x - r >= 0.5 else r


## hashStr della PWA (11-progressione.js): h = (h*31 + codice)|0 sulle unita' UTF-16, poi valore assoluto.
## Le unita' UTF-16 contano: un carattere fuori dal piano base (un'emoji) vale due unita', come in charCodeAt.
## Il conto si fa sui 32 bit senza segno (h*31 + codice resta sotto i 2^37) e si riporta con segno solo alla fine: gli stessi bit
## di int32 a ogni passo, senza una chiamata per carattere (la funzione serve per decine di migliaia di semi nelle rose).
static func hash_str(s: String) -> int:
	var h: int = 0
	var buf: PackedByteArray = s.to_utf16_buffer()
	for i in range(0, buf.size(), 2):
		h = (h * 31 + buf.decode_u16(i)) & 0xFFFFFFFF
	return absi(h - DUE_32 if h >= 0x80000000 else h)


## Array.prototype.sort con comparatore: ORDINAMENTO STABILE (a parita' resta l'ordine di partenza), come in JavaScript.
## sort_custom di Godot non e' stabile: con valori uguali l'ordine cambierebbe e con lui i risultati (rose, classifiche).
## `confronta(a, b)` restituisce un numero come in JavaScript: negativo = a prima di b.
static func ordina_stabile(lista: Array, confronta: Callable) -> Array:
	var a: Array = lista.duplicate()
	var tmp: Array = []
	tmp.resize(a.size())
	var larghezza: int = 1
	var n: int = a.size()
	while larghezza < n:
		var inizio: int = 0
		while inizio < n:
			var meta: int = mini(inizio + larghezza, n)
			var fine: int = mini(inizio + 2 * larghezza, n)
			var i: int = inizio
			var j: int = meta
			var k: int = inizio
			while i < meta and j < fine:
				if float(confronta.call(a[j], a[i])) < 0.0:   # solo se il secondo va strettamente prima: a parita' vince il primo (stabile)
					tmp[k] = a[j]
					j += 1
				else:
					tmp[k] = a[i]
					i += 1
				k += 1
			while i < meta:
				tmp[k] = a[i]
				i += 1
				k += 1
			while j < fine:
				tmp[k] = a[j]
				j += 1
				k += 1
			inizio += 2 * larghezza
		var s: Array = a
		a = tmp
		tmp = s
		larghezza *= 2
	return a


## Array.indexOf sugli oggetti: il posto di `o` cercato per identita' (lo stesso oggetto, non uno con lo stesso contenuto), -1 se non c'e'.
static func indice(lista: Array, o: Variant) -> int:
	for i in lista.size():
		if is_same(lista[i], o):
			return i
	return -1


## Array.includes sugli oggetti, per identita'. `Array.has` di Godot confronta il contenuto: due giocatori con la stessa scheda sembrerebbero lo stesso.
static func contiene(lista: Array, o: Variant) -> bool:
	for x in lista:
		if is_same(x, o):
			return true
	return false


## Array.prototype.sort di V8 per le liste corte (meno di 64 elementi: ordinamento a inserzione binaria dopo il riconoscimento della prima sequenza). Serve quando il comparatore
## e' CASUALE (`sort(()=>Math.random()-0.5)`): il risultato dipende da QUALI confronti si fanno e in che ordine, quindi un ordinamento diverso (come ordina_stabile) darebbe un altro mescolamento.
## Con un comparatore normale i due danno lo stesso risultato. `confronta(a, b)` ritorna un numero come in JavaScript.
static func ordina_v8(lista: Array, confronta: Callable) -> Array:
	var a: Array = lista.duplicate()
	var n: int = a.size()
	if n < 2:
		return a
	# CountAndMakeRun(0, n)
	var run: int = 2
	var scendente: bool = float(confronta.call(a[1], a[0])) < 0.0
	var prec: Variant = a[1]
	var idx: int = 2
	while idx < n:
		var cur: Variant = a[idx]
		var ord: float = float(confronta.call(cur, prec))
		if scendente:
			if ord >= 0.0:
				break
		elif ord < 0.0:
			break
		prec = cur
		run += 1
		idx += 1
	if scendente:
		var i: int = 0
		var j: int = run - 1
		while i < j:
			var t: Variant = a[i]
			a[i] = a[j]
			a[j] = t
			i += 1
			j -= 1
	# BinaryInsertionSort(0, run, n)
	for start in range(run, n):
		var left: int = 0
		var right: int = start
		var pivot: Variant = a[start]
		while left < right:
			var mid: int = left + ((right - left) >> 1)
			if float(confronta.call(pivot, a[mid])) < 0.0:
				right = mid
			else:
				left = mid + 1
		var p: int = start
		while p > left:
			a[p] = a[p - 1]
			p -= 1
		a[left] = pivot
	return a


## ATTENZIONE: `_bf` e' un buffer di lavoro statico condiviso: queste funzioni non sono sicure se chiamate da due thread insieme (vedi `MathJs._b`).
static var _bf: PackedByteArray = PackedByteArray()


## Number.prototype.toFixed(d) di JavaScript, esatto: l'intero n piu' vicino a x * 10^d sul valore binario vero di x, a parita' il piu' grande
## (printf e String.num di Godot a parita' arrotondano in un altro modo). Per |x| >= 1e21 JavaScript scrive il numero intero: qui non serve.
static func to_fixed(x: float, d: int) -> String:
	if is_nan(x):
		return "NaN"
	var neg: bool = x < 0.0
	var a: float = absf(x)
	if _bf.size() != 8:
		_bf.resize(8)
	_bf.encode_double(0, a)
	var bits: int = _bf.decode_s64(0)
	var esp: int = (bits >> 52) & 0x7FF
	var mant: int = bits & 0xFFFFFFFFFFFFF
	var e: int
	if esp == 0:
		e = -1074
	else:
		mant = mant | (1 << 52)
		e = esp - 1075
	var p10: int = 1
	for i in d:
		p10 *= 10
	var q: int
	if e >= 0:
		if e > 9:
			return ("-" if neg else "") + String.num(a, d)   # oltre 2^62: non succede nei testi del gioco
		q = (mant << e) * p10
	else:
		var k: int = -e
		var num: int = mant * p10   # mant < 2^53 e p10 <= 10^3: sta in 64 bit
		if k >= 64:
			q = 0   # num / 2^k < 0,5
		elif k == 63:
			q = 1 if num >= 0x4000000000000000 else 0   # num / 2^63 >= 0,5
		else:
			q = num >> k
			var resto: int = num - (q << k)
			if resto >= (1 << (k - 1)):
				q += 1   # a parita' il piu' grande, come JavaScript
	var cifre: String = str(q)
	if d > 0:
		while cifre.length() <= d:
			cifre = "0" + cifre
		cifre = cifre.substr(0, cifre.length() - d) + "." + cifre.substr(cifre.length() - d)
	if neg:
		cifre = "-" + cifre   # (-0,001).toFixed(1) = "-0.0" in JavaScript; -0 non e' negativo
	return cifre


## Un numero scritto come lo scrive JavaScript quando lo unisce a un testo: gli interi senza decimali («6», non «6.0»).
static func stringa(x: Variant) -> String:
	if x is int:
		return str(x)
	var f: float = float(x)
	if is_nan(f):
		return "NaN"
	if f == floorf(f) and absf(f) < float(1 << 62):
		return str(int(f))   # gli interi (JavaScript scrive senza decimali fino a 1e21; nel gioco non si va oltre int64)
	var s: String = String.num(f, 17)
	# il piu' corto che rilegge lo stesso numero (come Number.prototype.toString)
	for cifre in range(1, 18):
		var t: String = String.num(f, cifre)
		if t.to_float() == f:
			return t
	return s


## Verita' alla JavaScript (if(x), !!x): falsi null, false, 0, NaN e il testo vuoto; tutto il resto (anche liste e oggetti vuoti) e' vero.
static func vero(x: Variant) -> bool:
	match typeof(x):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return x
		TYPE_INT:
			var intero: int = x   # con il tipo dichiarato: la chiama anche il disegno su piu' processori (docs/CONTRATTI.md)
			return intero != 0
		TYPE_FLOAT:
			var decimale: float = x
			return decimale != 0.0 and not is_nan(decimale)
		TYPE_STRING, TYPE_STRING_NAME:
			return not String(x).is_empty()
	return true


## Dopo la lettura JSON i numeri sono tutti decimali: i valori con parte intera esatta tornano `int` (campi come punteggi, contatori, identificativi).
## Da usare sui contenuti fatti di interi; un decimale vero con valore intero (5.0) diventa 5: in quei casi si converte il campo a mano.
## Ritorna una copia; con `in_sede` cambia direttamente il contenuto ricevuto (solo per chi lo ha appena letto ed e' l'unico ad averlo).
## I contenitori si copiano in blocco e si toccano solo i decimali e i contenitori interni: una carriera ha decine di migliaia di valori e si converte a ogni
## salvataggio e a ogni lettura, una chiamata per ciascuno costava piu' della scrittura su disco.
static func interi(v: Variant, in_sede: bool = false) -> Variant:
	var tipo: int = typeof(v)
	if tipo == TYPE_DICTIONARY:
		var d: Dictionary = v
		if not in_sede:
			d = {}
			d.merge(v)   # una copia senza tipi dichiarati: un Dictionary[String, float] rifiuterebbe gli interi
		for k: Variant in d:
			var x: Variant = d[k]
			var t: int = typeof(x)
			if t == TYPE_FLOAT:
				if x == floorf(x) and absf(x) < 9007199254740992.0:   # falso anche per NaN e infiniti
					d[k] = int(x)
			elif t == TYPE_DICTIONARY or t == TYPE_ARRAY:
				d[k] = interi(x, in_sede)
		return d
	if tipo == TYPE_ARRAY:
		var a: Array = v
		if not in_sede:
			a = []
			a.assign(v)
		for i in a.size():
			var x: Variant = a[i]
			var t: int = typeof(x)
			if t == TYPE_FLOAT:
				if x == floorf(x) and absf(x) < 9007199254740992.0:
					a[i] = int(x)
			elif t == TYPE_DICTIONARY or t == TYPE_ARRAY:
				a[i] = interi(x, in_sede)
		return a
	if tipo == TYPE_FLOAT and v == floorf(v) and absf(v) < 9007199254740992.0:
		return int(v)
	return v


## String.prototype.localeCompare (ordinamento «da dizionario» di ICU) per i nomi di persone: prima conta la lettera senza accento e senza maiuscole, poi gli accenti, poi la minuscola prima della maiuscola.
## Spazio e punteggiatura vengono prima delle cifre e queste prima delle lettere; tra i segni, il trattino viene prima dell'apostrofo (come in ICU, non come nei codici dei caratteri).
## Non e' l'intero algoritmo di ICU: copre nomi e cognomi (lettere, spazi, apostrofi, trattini, punti); per altri testi il risultato puo' differire.
static func confronta_locale(a: String, b: String) -> int:
	var pa: String = _chiave_primaria(a)
	var pb: String = _chiave_primaria(b)
	if pa != pb:
		return -1 if pa < pb else 1
	var sa: String = a.to_lower()
	var sb: String = b.to_lower()
	if sa != sb:
		return -1 if sa < sb else 1   # accenti (secondo livello)
	if a != b:
		return -1 if a > b else 1   # terzo livello: la minuscola viene prima della maiuscola
	return 0


const _BASI: Dictionary = {"àáâãäåāăą": "a", "çćĉċč": "c", "ďđ": "d", "èéêëēĕėęě": "e", "ĝğġģ": "g", "ĥħ": "h", "ìíîïĩīĭįı": "i", "ĵ": "j", "ķ": "k", "ĺļľŀł": "l", "ñńņňŉ": "n",
	"òóôõöøōŏő": "o", "ŕŗř": "r", "śŝşšș": "s", "ţťŧț": "t", "ùúûüũūŭůűų": "u", "ŵ": "w", "ýÿŷ": "y", "źżž": "z"}


static var _base_di: Dictionary = {}   # lettera accentata minuscola -> lettera base (da _BASI, al primo uso)


## Toglie gli accenti dalle lettere latine piu' comuni (nomi europei): «Ünïcode» -> «Unicode», «ß» -> «ss».
static func senza_accenti(s: String) -> String:
	if s.to_utf8_buffer().size() == s.length():   # solo caratteri ASCII, quasi tutti i nomi: niente da togliere
		return s
	if _base_di.is_empty():
		var basi: Dictionary = {"ß": "ss", "æ": "ae", "œ": "oe"}
		for chiavi: String in _BASI:
			for c in chiavi:
				basi[c] = _BASI[chiavi]
		_base_di = basi   # in un colpo solo: la legge anche il calcolo della nuova stagione, fuori dal thread principale
	var out: String = ""
	for c in s:
		var lc: String = c.to_lower()
		var base: String = _base_di.get(lc, lc)
		out += base if c == lc else base.to_upper()
	return out


static func _chiave_primaria(s: String) -> String:
	return senza_accenti(s).to_lower().replace(" ", "\u0001").replace("-", "\u0002").replace("'", "\u0003").replace("’", "\u0003").replace(".", "\u0004")
