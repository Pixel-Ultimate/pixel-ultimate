class_name Rng
extends RefCounted
## Generatore casuale con seme: mulberry32, identico bit per bit a quello della PWA (12-allenamenti-rose.js).
## Nel motore il caso passa SEMPRE da un Rng ricevuto, mai da randf(): stesso seme = stessa partita, nei test e nella parita' con la PWA.
## Ogni metodo fa le stesse estrazioni, nello stesso ordine, della funzione JavaScript corrispondente (Appendice A, regola 10).

var _a: int


func _init(seme: int = 0) -> void:
	_a = Js.int32(seme)


## Stato interno (32 bit senza segno) e ripristino: servono ai test di parita' per ripartire dal punto in cui la PWA si trovava.
func stato() -> int:
	return Js.uint32(_a)


func imposta_stato(valore: int) -> void:
	_a = Js.int32(valore)


## Il numero successivo in [0, 1): come chiamare la funzione restituita da mulberry32(seme) (o Math.random nei test della PWA).
## Le stesse operazioni di mulberry32 (Js.int32, Js.imul, `>>>`) scritte qui sui 32 bit senza segno: il generatore si
## chiama centinaia di migliaia di volte nella preparazione delle rose e in ogni partita, e in GDScript le sei chiamate annidate
## costavano più del calcolo. Somme, scorrimenti, xor e prodotti modulo 2^32 danno gli stessi bit della versione con segno;
## i prodotti si fanno a pezzi di 16 bit come Js.imul, così non superano mai i 64 bit.
func prossimo() -> float:
	var a: int = (_a + 0x6D2B79F5) & 0xFFFFFFFF
	_a = a - Js.DUE_32 if a >= 0x80000000 else a
	var x: int = a ^ (a >> 15)
	var y: int = 1 | a
	var t: int = ((x & 0xFFFF) * (y & 0xFFFF) + (((((x >> 16) & 0xFFFF) * (y & 0xFFFF) + (x & 0xFFFF) * ((y >> 16) & 0xFFFF)) & 0xFFFF) << 16)) & 0xFFFFFFFF
	x = t ^ (t >> 7)
	y = 61 | t
	var m: int = ((x & 0xFFFF) * (y & 0xFFFF) + (((((x >> 16) & 0xFFFF) * (y & 0xFFFF) + (x & 0xFFFF) * ((y >> 16) & 0xFFFF)) & 0xFFFF) << 16)) & 0xFFFFFFFF
	t = ((t + m) & 0xFFFFFFFF) ^ t
	return float(t ^ (t >> 14)) / 4294967296.0


## rnd(a,b) della PWA: a + caso*(b-a).
func intervallo(a: float, b: float) -> float:
	return a + prossimo() * (b - a)


## pick(lista) della PWA: un elemento a caso.
func scegli(lista: Array) -> Variant:
	return lista[int(floorf(prossimo() * lista.size()))]


## randn() della PWA (Box-Muller): attenzione alla costante 6.2831853, che NON e' TAU: va tenuta cosi' per la parita'.
func normale() -> float:
	var u: float = 0.0
	var v: float = 0.0
	while u == 0.0:
		u = prossimo()
	while v == 0.0:
		v = prossimo()
	return sqrt(-2.0 * MathJs.log(u)) * MathJs.cos(6.2831853 * v)   # log e cos di V8, non quelle di Godot


## Un Rng con il seme ricavato da un testo, come mulberry32(hashStr(testo)) nella PWA.
static func da_testo(testo: String) -> Rng:
	return Rng.new(Js.hash_str(testo))
