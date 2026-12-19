class_name AtlanteTifosi
extends RefCounted
## L'atlante dei tifosi: un'immagine sola con ogni tifoso diverso della tribuna (e i seggiolini vuoti), ognuno in due celle vicine: a riposo e con le braccia alzate.
## Lo legge lo shader dei tifosi (tifosi.gdshader). Si riempie a inizio partita, una volta, con lo stesso disegno della PWA (Pubblico._corpo); per questo sullo
## schermo non cambia un pixel. La griglia cresce in altezza solo quando servono altre celle. Cella: 12x14 pixel, con il punto (x, y) del tifoso in (AX, AY): contiene il corpo, il cappello e l'ombrello (il piu' alto).

const CW: int = 12   # larga abbastanza per la bandiera, che sta a destra del tifoso (fino a x+7)
const CH: int = 14
const AX: int = 4
const AY: int = 13
const LARGHEZZA: int = 1024
const ALTEZZA_MASSIMA: int = 1024
const ALTEZZA_INIZIALE: int = CH * 8
const COLONNE: int = LARGHEZZA / CW
const CELLE: int = COLONNE * (ALTEZZA_MASSIMA / CH)

var immagine: Image
var texture: ImageTexture
var _celle: Dictionary = {}   # chiave -> prima cella (la seconda, con le braccia, e' la successiva)
var _prossima: int = 0
var _sporco: bool = false
var pieno: bool = false


func svuota() -> void:
	immagine = null
	_celle.clear()
	_prossima = 0
	pieno = false
	_sporco = false


func quanti() -> int:
	return _prossima / 2


## La cella (a riposo) del tifoso: la crea al primo uso. -1 se l'atlante e' pieno (non succede con le tribune di oggi: ~2000 tifosi su 4600 posti).
func cella_tifoso(pub: Pubblico, h: int, t: int, indietro: bool, lontano: bool, buio: float) -> int:
	var chiave: int = pub.chiave_fan(h, t, false, indietro, lontano, false, buio)
	var c: Variant = _celle.get(chiave)
	if c != null:
		return int(c)
	var i: int = _alloca()
	if i < 0:
		return -1
	var reg := pub.disegna_registro(h, t, false, {"back": indietro, "far": lontano, "dark": buio})
	_scrivi(reg, i)
	# Il tifoso seduto cambia solo i quattro pixel delle braccia. Le due
	# celle possono trovarsi su righe diverse dell'atlante.
	var da := Vector2i((i % COLONNE) * CW, (i / COLONNE) * CH)
	var a := Vector2i(((i + 1) % COLONNE) * CW, ((i + 1) / COLONNE) * CH)
	immagine.blit_rect(immagine, Rect2i(da, Vector2i(CW, CH)), a)
	var pelle := Pittore.colore(pub.colore_braccia(h, buio))
	immagine.fill_rect(Rect2i(a.x + AX - 2, a.y + AY - 8, 1, 2), pelle)
	immagine.fill_rect(Rect2i(a.x + AX + 2, a.y + AY - 8, 1, 2), pelle)
	_celle[chiave] = i
	return i


## La cella del seggiolino vuoto di quel colore (contorno nero e seduta, come in crowdRow).
func cella_seggiolino(colore: String) -> int:
	var chiave: String = "s" + colore
	var c: Variant = _celle.get(chiave)
	if c != null:
		return int(c)
	var i: int = _alloca()
	if i < 0:
		return -1
	var reg: RegistroDisegno = RegistroDisegno.new()
	var p: Pittore = Pittore.new(reg)
	p.px(-2, -3, 5, 3, Pittore.OUT)
	p.px(-1, -2, 3, 2, colore)
	_scrivi(reg, i)
	_scrivi(reg, i + 1)
	_celle[chiave] = i
	return i


## Le due posizioni (w = 0 e 1) della bandiera sopra il tifoso. Il disegno sta 8 righe piu' in basso nella cella: lo shader rialza l'istanza di 8.
func cella_bandiera(pub: Pubblico, t: int, paese: bool) -> int:
	var chiave: String = "f%d%s" % [t, paese]
	var c: Variant = _celle.get(chiave)
	if c != null:
		return int(c)
	var i: int = _alloca()
	if i < 0:
		return -1
	for w in 2:
		_scrivi(pub.disegna_bandiera(t, paese, w), i + w, 8)
	_celle[chiave] = i
	return i


## Il lampo bianco 3x2 delle macchine fotografiche (a 7 pixel sopra i piedi del tifoso).
func cella_lampo() -> int:
	var c: Variant = _celle.get("lampo")
	if c != null:
		return int(c)
	var i: int = _alloca()
	if i < 0:
		return -1
	var reg: RegistroDisegno = RegistroDisegno.new()
	Pittore.new(reg).px(-1, -7, 3, 2, "#ffffff")
	_scrivi(reg, i)
	_scrivi(reg, i + 1)
	_celle["lampo"] = i
	return i


## La torcia del telefono nello Stadio d'Oro, in uno dei colori al neon.
func cella_torcia(colore: int) -> int:
	var chiave: String = "torcia%d" % colore
	var c: Variant = _celle.get(chiave)
	if c != null:
		return int(c)
	var i: int = _alloca()
	if i < 0:
		return -1
	var reg: RegistroDisegno = RegistroDisegno.new()
	var pit: Pittore = Pittore.new(reg)
	pit.px(-1, -9, 2, 3, "#ffffff")
	pit.px(-2, -8, 4, 1, StadioOro.neon(colore))
	_scrivi(reg, i)
	_scrivi(reg, i + 1)
	_celle[chiave] = i
	return i


func _alloca() -> int:
	if _prossima + 2 > CELLE:
		pieno = true
		return -1
	var i: int = _prossima
	_prossima += 2
	var altezza: int = ((i + 1) / COLONNE + 1) * CH
	if immagine == null:
		immagine = Image.create_empty(LARGHEZZA, ALTEZZA_INIZIALE, false, Image.FORMAT_RGBA8)
	elif altezza > immagine.get_height():
		var area: Rect2i = Rect2i(Vector2i.ZERO, immagine.get_size())
		var nuova: Image = Image.create_empty(LARGHEZZA, mini(ALTEZZA_MASSIMA, area.size.y * 2), false, Image.FORMAT_RGBA8)
		nuova.blit_rect(immagine, area, Vector2i.ZERO)
		immagine = nuova
	return i


## Scrive i rettangoli del registro nella cella, tagliati ai suoi bordi (un tifoso non puo' sporcare i vicini).
func _scrivi(reg: RegistroDisegno, cella: int, dy: int = 0) -> void:
	var ox: int = (cella % COLONNE) * CW
	var oy: int = (cella / COLONNE) * CH
	var area: Rect2i = Rect2i(ox, oy, CW, CH)
	for i in reg.rett.size():
		var r: Rect2 = reg.rett[i]
		var d: Rect2i = Rect2i(int(r.position.x) + ox + AX, int(r.position.y) + oy + AY + dy, int(r.size.x), int(r.size.y)).intersection(area)
		if d.size.x > 0 and d.size.y > 0:
			immagine.fill_rect(d, reg.colori[i])
	_sporco = true


## Carica sulla GPU quello che e' cambiato.
func aggiorna() -> void:
	if not _sporco or immagine == null:
		return
	if texture == null:
		texture = ImageTexture.create_from_image(immagine)
	elif texture.get_height() == immagine.get_height():
		texture.update(immagine)
	else:
		texture.set_image(immagine)
	# La prossima ricostruzione riparte dai posti correnti. Basta la copia del renderer.
	immagine = null
	_sporco = false
