class_name Scena
extends RefCounted
## Il contesto di disegno della scenografia (tribune, pubblico, cartelloni, bordocampo): il pittore, la camera dello strato, la tavolozza, le divise,
## lo stadio e il tempo. Le funzioni di disegno della PWA (23-tribune.js, 18-cartelloni.js, 24-bordocampo-persone.js...) leggono tutto questo come variabili
## globali (ctx, PAL, UNI, G, venueNow(), sxw...): qui e' un oggetto solo, passato a chi disegna. Le coordinate sono quelle della PWA (sxw, syw, toWorld),
## calcolate dalla camera dello strato: lo strato si sposta poi di un numero intero di pixel, quindi i pixel sono gli stessi che la PWA disegnerebbe.

var p: Pittore
var cam: CameraPartita
var g: StatoPartita
var pal: Dictionary = {}
var uni: Array = []
var v: Dictionary = {}
var lv: int = 0
var wx: int = 0
var land: String = "IT"
var tick: float = 0.0
## Il tratto di mondo (metri) da disegnare: la PWA disegna solo quello che si vede; lo strato un po' di piu' (toWorld(0,0).x e toWorld(VW,0).x della PWA).
var x_lo: float = 0.0
var x_hi: float = 100.0
var fx: Effetti
## Il tuo sponsor (SV.sp.name della PWA: viene dalla carriera, tappa M9); vuoto fuori dalla carriera.
var sponsor_mio: String = ""
## Disegni da fare ritagliati a un rettangolo (il cambio di scritta dei LED): [{area, fn}], li esegue StratoCartelloni con il ritaglio acceso.
var ritagli: Array = []


func sxw(m: float) -> int:
	return cam.sxw(m)


func syw(m: float) -> int:
	return cam.syw(m)


func vw() -> int:
	return cam.vw


func vh() -> int:
	return cam.vh


func bar() -> int:
	return cam.bar


func s() -> float:
	return cam.s


func cx() -> int:
	return cam.cx


func oyi() -> int:
	return cam.oyi


func px(x: float, y: float, w: float, h: float, c: String) -> void:
	p.px(x, y, w, h, c)


func pell(x: float, y: float, rx: float, ry: float, c: String) -> void:
	p.pell(x, y, rx, ry, c)


func ihash(a: int, b: int) -> int:
	return Pittore.ihash(a, b)


func shade(c: String, k: float) -> String:
	return Pittore.c_shade(c, k)


static func ri(x: float) -> int:
	return int(Js.arrotonda(x))


## PWA: vnSide(V). Squadra di casa in campo: 0 tu (blu), 1 l'avversaria.
func side() -> int:
	return 1 if v.get("v") == "A" else 0


## Una squadra segna? (G.banner.team) -9 se no.
func banner_team() -> int:
	if g.mode == "banner" and g.banner != null:
		return int(g.banner["team"])
	return -9


## PWA: aisleNear / aisleHW (23-tribune.js).
func aisle_near(wxm: float) -> float:
	var d: float = fposmod(wxm - Tribune.AISLE_OFF, Tribune.AISLE_STEP)
	return minf(d, Tribune.AISLE_STEP - d)


func aisle_hw() -> int:
	return maxi(2, ri(Tribune.AISLE_W * s() / 2.0))
