class_name PulsanteGioco
extends Button
## I pulsanti di gioco a gradini con il disegno: tuffo e handblock (rossi, gialli quando e' il momento) e scatto con l'anello dell'energia.
## PWA: .tbtn (03-tema-retro.css), le icone di 01-campo-hud.html, placeBtn e tbPx (20-ui/05-input-impostazioni.js).

const FULMINE: String = "<path d='M19 3L8 18h7l-2 11 12-16h-7z'/>"
const TUFFO: String = "<circle cx='24' cy='9' r='3'/><path d='M21 12L10 19M21 12l7 3M10 19L3 17M10 19l-5 6M8 27h16'/>"
const MANO: String = "<path d='M9 16V8M14 15V5M19 15V6M24 16v-4M9 16v5a7 7 0 007 7h1a7 7 0 007-7v-5M9 21l-4-4'/>"
const SCURO: Color = Color("#233148")
const ROSSO: Color = Color("#b02632")
## .tbtn::before: il quadrato con gli angoli a due gradini, in frazioni del lato.
const GRADINI: Array = [0, 14, 7, 14, 7, 7, 14, 7, 14, 0, 86, 0, 86, 7, 93, 7, 93, 14, 100, 14, 100, 86, 93, 86, 93, 93, 86, 93, 86, 100, 14, 100, 14, 93, 7, 93, 7, 86, 0, 86]

var _disegno: Texture2D
var colore_attivo: Color = TemaPixel.ACCENT
var _fondo: Color
var _acceso: bool = false
var _anello: float = -1.0   ## la parte di anello piena (0-1); meno di 0 = niente anello
var _colore_anello: Color = Color.WHITE


func _init(nome: String, percorso: String, fondo: Color) -> void:
	tooltip_text = nome
	_fondo = fondo
	focus_mode = Control.FOCUS_NONE
	var img: Image = Image.new()
	if img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32' fill='none' stroke='white' stroke-width='3.4' stroke-linecap='square' stroke-linejoin='miter'>%s</svg>" % percorso, 4.0) == OK:
		_disegno = ImageTexture.create_from_image(img)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(k, StyleBoxEmpty.new())
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


## PWA: BSCALE: cinque dimensioni, differenze di circa il 7%.
const BSCALE: Array = [0.86, 0.93, 1.0, 1.07, 1.14]


## PWA: tbPx(): clamp(46px, 15.5vh, 54px) per la dimensione scelta (2 = «medi»).
static func lato(alto_vista: float, taglia: int = 2) -> float:
	return roundf(clampf(alto_vista * 0.155, 46.0, 54.0) * BSCALE[clampi(taglia, 0, BSCALE.size() - 1)])


## PWA: defCenter, btnCenter, placeBtn. Il centro di un pulsante: quello scelto (frazioni dello schermo) o il predefinito in basso a destra
## (scatto nell'angolo, handblock e tuffo alla sua sinistra). Resta sempre dentro lo schermo.
static func centro(nome: String, vista: Vector2, tb: float, posizioni: Dictionary) -> Vector2:
	var q: Variant = posizioni.get(nome)
	var c: Vector2 = Vector2(vista.x - 24.0 - tb / 2.0 - float({"sprint": 0.0, "throw": tb + 12.0, "hammer": 2.0 * tb + 22.0}[nome]), vista.y - 12.0 - tb / 2.0)
	if q is Array and (q as Array).size() == 2:
		c = Vector2(float(q[0]), float(q[1])) * vista
	return Vector2(clampf(c.x, 2.0 + tb / 2.0, maxf(2.0 + tb / 2.0, vista.x - 2.0 - tb / 2.0)), clampf(c.y, 2.0 + tb / 2.0, maxf(2.0 + tb / 2.0, vista.y - 2.0 - tb / 2.0)))


## I rettangoli sono comuni al torneo e all'editor, anche per le posizioni già salvate.
static func difesa(vista: Vector2, sicuri: Dictionary, posti: Dictionary = {}) -> Array[Rect2]:
	var base := Vector2(maxi(Layout.DISTANZA_TASTI, int(sicuri.get("left", 0))), vista.y - int(sicuri.get("bottom", 0)))
	var aree: Array[Rect2] = []
	for nome in ["leva", "cambio"]:
		var fattore := clampi(int(posti.get("scala_" + nome, 100)), 90 if nome == "cambio" else 80, 140) / 100.0
		var misura := (Vector2(84, 84) if nome == "leva" else Vector2(56, 54)) * fattore
		var c := base + Vector2(42 if nome == "leva" else 138, -52)
		if posti.has(nome):
			c = Vector2(posti[nome][0], posti[nome][1]) * vista
		var min_pos := Vector2(sicuri.get("left", 0) + 4, sicuri.get("top", 0) + 56)
		var max_pos := vista - misura - Vector2(sicuri.get("right", 0) + 4, sicuri.get("bottom", 0) + 4)
		aree.append(Rect2((c - misura / 2).clamp(min_pos, max_pos), misura))
	return aree


## Editor e partita devono usare lo stesso layout anche dopo un cambio schermo.
static func comandi(vista: Vector2, tb: float, posti: Dictionary, sicuri: Dictionary, recupera: bool = true) -> Dictionary:
	var centri := disposizione(vista, tb, posti, sicuri, recupera)
	if centri.is_empty():
		return {}
	var aree := difesa(vista, sicuri, posti)
	var conflitto := aree[0].grow(4).intersects(aree[1])
	for area in aree:
		for nome in centri:
			var c: Vector2 = centri[nome]
			if area.grow(4).intersects(Rect2(c - Vector2.ONE * tb / 2, Vector2.ONE * tb)):
				conflitto = true
			if nome == "hammer" and area.intersects(Rect2(c - Vector2(38, tb / 2 + 24), Vector2(76, 19))):
				conflitto = true
	if conflitto:
		if recupera and not posti.is_empty():
			return comandi(vista, tb, {}, sicuri)
		if not recupera:
			return {}
	centri["leva"] = aree[0]
	centri["cambio"] = aree[1]
	return centri


static func disposizione(vista: Vector2, tb: float, posizioni: Dictionary, sicuri: Dictionary, ripristina: bool = true) -> Dictionary:
	var mezzo: Vector2 = Vector2.ONE * (tb * 0.5 + 4.0)
	var minimo: Vector2 = mezzo + Vector2(sicuri.get("left", 0), 54 + int(sicuri.get("top", 0)))
	var massimo: Vector2 = vista - mezzo - Vector2(sicuri.get("right", 0), sicuri.get("bottom", 0))
	var fissi: Array[Rect2] = difesa(vista, sicuri, posizioni)
	var posti: Dictionary = {}
	var occupati: Dictionary = {}
	var nomi: Array = ["sprint", "throw", "hammer"]
	for nome in nomi:
		var c := massimo - Vector2((tb + 10) * nomi.find(nome), 6)
		if posizioni.has(nome):
			c = centro(nome, vista, tb, posizioni).clamp(minimo, massimo)
			if c.x < massimo.x - 2.0 * (tb + 10):
				c.y = minf(c.y, massimo.y - 46.0)
			# Lascia spazio al battito del tasto e alla scritta «Anticipa».
			if nome == "hammer":
				c.y = maxf(c.y, minimo.y + 24)
				c.x = clampf(c.x, minimo.x - mezzo.x + 43, massimo.x + mezzo.x - 43)
			for area in fissi:
				if area.intersects(Rect2(c - mezzo, mezzo * 2)):
					var sopra: float = area.position.y - mezzo.y
					if sopra >= minimo.y + (24 if nome == "hammer" else 0):
						c.y = sopra
					else:
						c.x = area.end.x + mezzo.x
		var zona := Rect2(c - mezzo, mezzo * 2)
		var scritta := Rect2(c - Vector2(38, tb / 2 + 24), Vector2(76, 19))
		for altro in occupati:
			var r: Rect2 = occupati[altro]
			if not r.intersects(zona) and (nome != "hammer" or not r.intersects(scritta)):
				continue
			# Nell'editor si annulla il trascinamento. Cambiando schermo si ripristina
			# solo il tasto in conflitto, senza riscrivere le preferenze salvate.
			if not ripristina:
				return {}
			var restanti: Dictionary = posizioni.duplicate()
			if restanti.erase(nome if posizioni.has(nome) else altro):
				return disposizione(vista, tb, restanti, sicuri)
		posti[nome] = c
		occupati[nome] = zona
	return posti


func stato(acceso: bool) -> void:
	if acceso != _acceso:
		_acceso = acceso
		queue_redraw()


func anello(parte: float, colore: Color) -> void:
	if not is_equal_approx(parte, _anello) or colore != _colore_anello:
		_anello = parte
		_colore_anello = colore
		queue_redraw()


func acceso() -> bool:
	return _acceso


func _forma(r: Rect2) -> PackedVector2Array:
	var p: PackedVector2Array = PackedVector2Array()
	for i in range(0, GRADINI.size(), 2):
		p.append(r.position + Vector2(GRADINI[i], GRADINI[i + 1]) / 100.0 * r.size)
	return p


func _draw() -> void:
	var giu: Vector2 = Vector2(0, 2) if button_pressed or is_pressed() else Vector2.ZERO
	var r: Rect2 = Rect2(giu, size)
	draw_colored_polygon(_forma(r), Color.BLACK if _acceso else Color.WHITE)
	draw_colored_polygon(_forma(r.grow(-3.0)), colore_attivo if _acceso else _fondo)
	if _disegno != null:
		var d: Vector2 = size * 0.58
		draw_texture_rect(_disegno, Rect2(giu + (size - d) / 2.0, d), false, TemaPixel.PANEL if _acceso else Color.WHITE)
	if _anello >= 0.0:   # .ring: 18 px piu' largo del pulsante, raggio 44 su 100
		var k: float = (size.x + 18.0) / 100.0
		var centro: Vector2 = giu + size / 2.0
		draw_arc(centro, 44.0 * k, 0.0, TAU, 48, Color(0, 0, 0, 0.55), 12.0 * k)
		if _anello > 0.0:
			draw_arc(centro, 44.0 * k, -PI / 2.0, -PI / 2.0 + TAU * clampf(_anello, 0.0, 1.0), 48, _colore_anello, 9.0 * k)
