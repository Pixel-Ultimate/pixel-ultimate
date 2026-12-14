class_name Vignetta
extends Control
## La vignetta disegnata che accompagna una scusa o un litigio (scelta dell'app, docs/DIFFERENZE-NOTE.md: la PWA non ha le vignette): una scena a pixel con gli omini e,
## sotto, le battute dei giocatori nei fumetti. Si disegna con rettangoli e poligoni, senza immagini. Tipi: litigio, rave, judo, basket, fumo, ferie.

const LARGHEZZA: float = 360.0
const ALTEZZA: float = 112.0
const SCALA: int = 4   # gli omini sono pixel-art come in partita: si disegnano piccoli e si ingrandiscono
const KIT_ROSSO: Dictionary = {"shirt": "#ff4b4b", "shorts": "#1f2740", "socks": "#ff4b4b", "shoe": "#18202e"}
const KIT_BLU: Dictionary = {"shirt": "#2f7bff", "shorts": "#f2f5fa", "socks": "#2f7bff", "shoe": "#18202e"}
const KIT_GIALLO: Dictionary = {"shirt": "#ffcf3a", "shorts": "#f2f5fa", "socks": "#ffffff", "shoe": "#18202e"}
const KIT_ROSA: Dictionary = {"shirt": "#ff7ab8", "shorts": "#f2f5fa", "socks": "#ffffff", "shoe": "#18202e"}
const KIT_BIANCO: Dictionary = {"shirt": "#f4f1e6", "shorts": "#f4f1e6", "socks": "#f4f1e6", "shoe": "#18202e"}
const SPECIALI: Array[String] = ["Anonimo", "Società"]   # chi parla senza nome vero: si traduce

var tipo: String = "litigio"
var looks: Array = []   # gli aspetti dei giocatori che compaiono (dal nome completo); vuoto = omino qualunque
var _tela: Node2D
var _pittore: Pittore
var _omini: DisegnoOmini


func _init(t: String = "litigio", aspetti: Array = []) -> void:
	tipo = t
	looks = aspetti
	custom_minimum_size = Vector2(LARGHEZZA, ALTEZZA)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vista: SubViewport = SubViewport.new()
	vista.size = Vector2i(int(LARGHEZZA) / SCALA, int(ALTEZZA) / SCALA)
	vista.transparent_bg = true
	vista.disable_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vista)
	_tela = Node2D.new()
	vista.add_child(_tela)
	_pittore = Pittore.new(_tela)
	_omini = DisegnoOmini.new(_pittore, CameraPartita.new(), Effetti.new())
	_omini.pal = Stadio.PAL_BASE
	_tela.draw.connect(_disegna_omini)
	var quadro: TextureRect = TextureRect.new()
	quadro.texture = vista.get_texture()
	quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quadro)


## La vignetta con le battute sotto: `righe` e' [[nome, frase], ...]; `effetto` e' la riga gialla con cio' che succede; `aspetti` gli aspetti dei giocatori.
static func pannello(t: String, righe: Array, effetto: Array = [], aspetti: Array = []) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.add_child(Vignetta.new(t, aspetti))
	for r: Array in righe:
		col.add_child(_fumetto(str(r[0]), str(r[1])))
	if not effetto.is_empty():
		col.add_child(_effetti(effetto))
	return col


## Il riquadro «Cosa succede»: una fascia scura con la barra dorata, il titolo piccolo e una riga per ogni conseguenza (come i titoli della pagina «?»).
static func _effetti(righe: Array) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var stile: StyleBoxFlat = StyleBoxFlat.new()
	stile.bg_color = Color("#1a2640")
	stile.border_color = TemaPixel.ACCENT
	stile.border_width_left = 6
	stile.content_margin_left = 12
	stile.content_margin_right = 10
	stile.content_margin_top = 5
	stile.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", stile)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	p.add_child(col)
	var t: Label = TemaPixel.etichetta("Cosa succede", 13, TemaPixel.ACCENT, true)
	t.uppercase = true
	col.add_child(t)
	for r: Variant in righe:
		col.add_child(riga_effetto(str(r), 17))
	return p


## Traduce la frase prima di aggiungere il punto elenco.
static func riga_effetto(testo: String, dimensione: int) -> Label:
	var l: Label = TemaPixel.etichetta("• " + Traduttore.tr_testo(testo), dimensione, Color("#e4ebf6"))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _fumetto(nome: String, frase: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = TemaPixel.riquadro(Color("#f4f1e6"), Color("#10131c"), 2, Vector2(10, 5))
	p.add_theme_stylebox_override("panel", s)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	p.add_child(riga)
	var n: Label = TemaPixel.etichetta(nome + ":", 14, Color("#a0281f"), true)
	if not SPECIALI.has(nome):
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	riga.add_child(n)
	var f: Label = TemaPixel.etichetta("«" + frase + "»", 17, Color("#10131c"))
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(f)
	return p


func _look(i: int) -> Dictionary:
	if tipo == "ferie" and i == 1:
		return {"hair": "#7a3b1e", "skin": "#f0c9a4", "style": 3, "hs": 1, "bw": 1, "hd": 1}
	if tipo.begins_with("litigio") and i >= 2:
		return {"hair": "#2a1b10", "skin": "#e0b48c", "style": 1, "hs": 1, "bw": 1, "hd": 1}
	return looks[i] if i < looks.size() else Aspetto.DEF_LOOK


## Un omino di partita (stesso disegno di DisegnoOmini) con i piedi in (x, y) di vignetta.
func _omino(x: float, y: float, kit: Dictionary, i: int, f: int, cp: Dictionary) -> void:
	_omini.puppet(x / SCALA, y / SCALA, kit, _look(i), f, "cel", 0.0, 0.0, 0.0, {"cp": cp, "ca": -1.0})


func _disegna_omini() -> void:
	var p: Pittore = _pittore
	if tipo.begins_with("litigio"):
		_omini_litigio(int(tipo.trim_prefix("litigio")))
		return
	match tipo:
		"rave":
			_omino(180, 98, KIT_ROSSO, 0, 1, {"view": 2, "ab": 1, "hop": 0, "h": [[4, -7], [-4, -7]], "lg": [[-2, 0], [2, 0]]})
		"judo":   # due judoka si prendono per il bavero: la cintura nera e' larga e sta in vita
			_omino(135, 100, KIT_BIANCO, 0, 1, {"view": 0, "crouch": 1, "h": [[7, -4], [6, -5]], "lg": [[-4, 0], [4, 0]]})
			_omino(225, 100, KIT_BIANCO, 1, -1, {"view": 0, "crouch": 1, "h": [[7, -4], [6, -5]], "lg": [[-4, 0], [4, 0]]})
			p.px(_pie(135) - 3, _pie(100) - 9, 6, 2, "#161a2b")
			p.px(_pie(225) - 3, _pie(100) - 9, 6, 2, "#6a5acd")
		"basket":
			_omino(150, 100, KIT_BLU, 0, 1, {"view": 0, "h": [[5, -8], [3, -8]], "lg": [[-1, 0], [2, 3]]})
			p.px(160.0 / SCALA, 92.0 / SCALA, 3, 4, "#ffffff")   # la caviglia fasciata
		"fumo":
			_omino(180, 104, KIT_ROSSO, 0, 1, {"view": 2, "ab": 1, "h": [[3, 6], [-3, 6]], "lg": [[-2, 0], [2, 0]]})
			var fy: float = _pie(104)   # righe dell'omino (pixel logici): occhi a fy-17, bocca a fy-15, testa da fy-21
			for x: int in [42, 44, 45, 47]:   # gli occhi arrossati: rosso accanto alle pupille
				p.px(x, fy - 17, 1, 1, "#e8736a")
			p.px(43, fy - 16, 1, 1, "#e8736a")
			p.px(46, fy - 16, 1, 1, "#e8736a")
			p.px(46, fy - 15, 4, 1, "#f4f1e6")   # la sigaretta
			p.px(50, fy - 15, 1, 1, "#ff6a2a")   # la brace
			for i in 5:   # il fumo sale e fa una nuvoletta sopra la testa
				p.px(50 + (i % 2), fy - 16 - i, 1, 1, "#c9d0dc")
			_nuvoletta(p, 43, fy - 26)
		"ferie":   # in coppia, occhiali da sole, cappello di paglia e la valigia
			_omino(140, 102, KIT_GIALLO, 0, 1, {"view": 2, "ab": 1, "h": [[3, 6], [-3, 2]], "lg": [[-2, 0], [2, 0]]})
			_omino(205, 102, KIT_ROSA, 1, 1, {"view": 2, "ab": 1, "h": [[3, 2], [-3, 6]], "lg": [[-2, 0], [2, 0]]})
			var fp: float = _pie(102)
			for x: float in [140.0, 205.0]:
				p.px(_pie(x) - 3, fp - 17, 2, 1, "#161a2b")   # occhiali da sole: due lenti
				p.px(_pie(x), fp - 17, 2, 1, "#161a2b")
			p.px(_pie(140) - 5, fp - 21, 11, 1, "#e8c36a")   # cappello di paglia: tesa e calotta
			p.px(_pie(140) - 3, fp - 23, 7, 2, "#e8c36a")
			p.px(_pie(140) - 3, fp - 22, 7, 1, "#c0392b")
		"finta":
			_selfie(p)


func _selfie(p: Pittore) -> void:
	# Le mani della posa normale sono i punti di presa dei due oggetti.
	_omino(180, 104, KIT_BLU, 0, 1, {"view": 2, "ab": 1, "h": [[6, 3], [-7, -2]], "lg": [[-2, 0], [2, 0]]})
	var pelle: String = str(_look(0)["skin"])
	var bordo: String = "#14192d"
	# Telefono all’altezza del viso, con il pollice sul bordo.
	p.px(35, 5, 5, 7, bordo)
	p.px(36, 6, 3, 5, "#48cfce")
	p.px(36, 6, 1, 2, "#223955")
	p.px(38, 10, 1, 1, pelle)
	p.px(33, 3, 1, 5, "#fff3a6")
	p.px(31, 5, 5, 1, "#fff3a6")
	p.px(33, 5, 1, 1, "#ffffff")
	# Manubrio sollevato, dita chiuse intorno alla barra.
	p.px(51, 12, 5, 5, bordo)
	p.px(51, 15, 3, 2, pelle)
	p.px(53, 13, 2, 3, pelle)
	p.px(50, 11, 8, 3, bordo)
	p.px(51, 12, 6, 1, "#dce6f6")
	for x in [50, 56]:
		p.px(x, 10, 2, 5, bordo)
		p.px(x, 11, 1, 3, "#586983")
		p.px(x, 11, 1, 1, "#a8bad4")
	p.px(53, 11, 2, 3, pelle)


## Il pixel logico (la vignetta e' disegnata a 1/SCALA) piu' vicino a una coordinata di vignetta.
func _pie(v: float) -> float:
	return roundf(v / SCALA)


## Una nuvoletta di fumo a pixel (x, y: angolo in alto a sinistra, nello spazio logico).
func _nuvoletta(p: Pittore, x: float, y: float) -> void:
	p.px(x + 2, y, 5, 1, "#e4e9f1")
	p.px(x + 1, y + 1, 7, 1, "#e4e9f1")
	p.px(x, y + 2, 9, 2, "#e4e9f1")
	p.px(x + 1, y + 4, 7, 1, "#c9d0dc")


func _omini_litigio(t: int) -> void:
	var p: Pittore = _pittore
	var pelle_a: String = str(_look(0)["skin"])
	var pelle_b: String = str(_look(1)["skin"])
	var ka: Dictionary = KIT_ROSSO
	var kb: Dictionary = KIT_BLU
	if t >= 3:   # senza maglia: il torace e' della pelle
		ka = {"shirt": pelle_a, "shorts": "#1f2740", "socks": "#ff4b4b", "shoe": "#18202e"}
		kb = {"shirt": pelle_b, "shorts": "#f2f5fa", "socks": "#2f7bff", "shoe": "#18202e"}
	match t:
		0:
			_omino(115, 96, ka, 0, 1, {"view": 0, "h": [[6, -3], [4, -4]], "lg": [[-2, 0], [2, 0]]})
			_omino(245, 96, kb, 1, -1, {"view": 0, "h": [[6, -3], [4, -4]], "lg": [[-2, 0], [2, 0]]})
		1:   # dito puntato, a pochi passi l'uno dall'altro
			_omino(140, 96, ka, 0, 1, {"view": 0, "lean": 1, "h": [[8, -6], [4, -2]], "lg": [[-2, 0], [2, 0]]})
			_omino(225, 96, kb, 1, -1, {"view": 0, "lean": 1, "h": [[8, -6], [4, -2]], "lg": [[-2, 0], [2, 0]]})
		2:   # si afferrano per la maglia mentre i compagni provano a dividerli
			_omino(75, 92, KIT_BIANCO, 2, 1, {"view": 0, "h": [[6, -6], [5, -2]], "lg": [[-2, 0], [2, 0]]})
			_omino(300, 92, KIT_BIANCO, 3, -1, {"view": 0, "h": [[6, -6], [5, -2]], "lg": [[-2, 0], [2, 0]]})
			_omino(148, 98, ka, 0, 1, {"view": 0, "lean": 2, "h": [[9, -6], [8, -7]], "lg": [[-3, 0], [3, 0]]})
			_omino(218, 98, kb, 1, -1, {"view": 0, "lean": 2, "h": [[9, -6], [8, -7]], "lg": [[-3, 0], [3, 0]]})
		_:   # rissa: senza maglia, pugni, la polvere e le maglie a terra
			_omino(65, 92, KIT_BIANCO, 2, 1, {"view": 0, "h": [[6, -6], [5, -2]], "lg": [[-2, 0], [2, 0]]})
			_omino(310, 92, KIT_BIANCO, 3, -1, {"view": 0, "h": [[6, -6], [5, -2]], "lg": [[-2, 0], [2, 0]]})
			_omino(140, 100, ka, 0, 1, {"view": 0, "lean": 3, "h": [[10, -8], [4, 2]], "lg": [[-4, 0], [3, 0]]})
			_omino(228, 100, kb, 1, -1, {"view": 0, "lean": -2, "h": [[10, -4], [4, 2]], "lg": [[-3, 0], [2, 2]]})
			p.px(20, 23, 6, 2, "#ff4b4b")   # le maglie buttate a terra
			p.px(70, 24, 6, 2, "#2f7bff")


func _draw() -> void:
	match tipo:
		"rave":
			_rave()
		"judo":
			_judo()
		"basket":
			_basket()
		"fumo":
			_fumo()
		"ferie":
			_ferie()
		"finta":
			_finta()
		_:
			_litigio(int(tipo.trim_prefix("litigio")) if tipo.begins_with("litigio") else 0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(LARGHEZZA, ALTEZZA)), Color("#10131c"), false, 3.0)


func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _litigio(t: int = 0) -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#3a4a66"))
	for i in 6:   # gli armadietti dello spogliatoio
		_r(8.0 + i * 60.0, 10, 52, 66, Color("#56688a"))
		_r(12.0 + i * 60.0, 14, 44, 3, Color("#2a3650"))
		_r(46.0 + i * 60.0, 40, 5, 12, Color("#c9d6ea"))
	if t >= 2:   # un armadietto sfondato
		_r(128, 10, 52, 66, Color("#3c4a66"))
		draw_line(Vector2(135, 20), Vector2(170, 60), Color("#1a2236"), 3.0)
	_r(0, 92, LARGHEZZA, 20, Color("#2a3650"))   # panca/pavimento
	var rosso: Color = Color("#e0463c")
	match t:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(172, 22), Vector2(190, 22), Vector2(180, 46), Vector2(194, 46), Vector2(164, 90), Vector2(172, 56), Vector2(160, 56)]), Color("#ffd23f"))
			for p: Vector2 in [Vector2(96, 30), Vector2(264, 30)]:   # i segni di rabbia
				_croce(p, 6.0, rosso)
		1:
			for p: Vector2 in [Vector2(110, 22), Vector2(250, 22), Vector2(130, 12), Vector2(230, 12)]:
				_croce(p, 7.0, rosso)
			_r(176, 28, 8, 26, rosso)   # punto esclamativo grande tra i due
			_r(176, 60, 8, 8, rosso)
		2:
			for p: Vector2 in [Vector2(120, 16), Vector2(240, 16), Vector2(180, 8)]:
				_croce(p, 8.0, rosso)
			draw_colored_polygon(PackedVector2Array([Vector2(172, 30), Vector2(190, 30), Vector2(182, 50), Vector2(194, 50), Vector2(168, 84), Vector2(174, 58), Vector2(162, 58)]), Color("#ffd23f"))
		_:
			for p: Vector2 in [Vector2(100, 14), Vector2(260, 14), Vector2(180, 6)]:
				_croce(p, 9.0, rosso)
			_stella_botto(Vector2(184, 36), 24.0)   # il pugno che arriva a segno
			for p: Vector2 in [Vector2(120, 94), Vector2(250, 96), Vector2(185, 98)]:   # la polvere della rissa
				draw_circle(p, 9, Color("#c9d0dc", 0.7))


func _croce(p: Vector2, r: float, c: Color) -> void:
	draw_line(p + Vector2(-r, -r), p + Vector2(r, r), c, 3.0)
	draw_line(p + Vector2(r, -r), p + Vector2(-r, r), c, 3.0)


## Lo scoppio giallo di un colpo (come i «pow» dei fumetti).
func _stella_botto(c: Vector2, r: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 16:
		var ang: float = TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.5))
	draw_colored_polygon(pts, Color("#ffd23f"))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#e0463c"), 2.0)


func _rave() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#1b0f3a"))
	var colori: Array[Color] = [Color("#ff3fa4", 0.55), Color("#3fd2ff", 0.55), Color("#ffd23f", 0.55)]
	for i in 3:   # i fasci di luce
		var x: float = 60.0 + i * 120.0
		draw_colored_polygon(PackedVector2Array([Vector2(180, 0), Vector2(x - 30, ALTEZZA), Vector2(x + 30, ALTEZZA)]), colori[i])
	draw_circle(Vector2(180, 14), 11, Color("#c9d6ea"))   # la palla a specchi
	draw_line(Vector2(180, 0), Vector2(180, 4), Color("#c9d6ea"), 2.0)
	_r(0, 96, LARGHEZZA, 16, Color("#2a1a55"))
	for p: Vector2 in [Vector2(90, 50), Vector2(270, 40), Vector2(300, 74), Vector2(60, 76)]:   # le note
		draw_circle(p, 5, Color("#ffffff"))
		_r(p.x + 4, p.y - 16, 2, 16, Color("#ffffff"))


func _judo() -> void:   # il dojo: parete di legno, tatami, uno striscione
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#c9a66b"))
	for i in 9:
		draw_line(Vector2(i * 45.0, 0), Vector2(i * 45.0, 76), Color("#b08f55"), 2.0)
	_r(0, 76, LARGHEZZA, 36, Color("#5e9a4a"))   # il tatami
	for i in 8:
		draw_line(Vector2(i * 48.0, 76), Vector2(i * 48.0 - 24, ALTEZZA), Color("#3f7a33"), 2.0)
	_r(130, 8, 100, 30, Color("#f4f1e6"))   # lo striscione con il sole rosso
	draw_rect(Rect2(130, 8, 100, 30), Color("#10131c"), false, 2.0)
	draw_circle(Vector2(180, 23), 9, Color("#e0463c"))


func _basket() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#8fd0ff"))
	_r(0, 88, LARGHEZZA, 24, Color("#6aa84f"))
	_r(280, 20, 6, 70, Color("#56688a"))   # il canestro
	_r(262, 14, 30, 22, Color("#ffffff"))
	draw_rect(Rect2(262, 14, 30, 22), Color("#10131c"), false, 2.0)
	draw_arc(Vector2(262, 40), 12, 0.0, PI, 10, Color("#ff8a2a"), 3.0)
	draw_circle(Vector2(236, 78), 11, Color("#ff8a2a"))   # il pallone
	draw_arc(Vector2(236, 78), 11, 0.0, TAU, 16, Color("#10131c"), 2.0)
	draw_line(Vector2(225, 78), Vector2(247, 78), Color("#10131c"), 2.0)
	for p: Vector2 in [Vector2(182, 84), Vector2(196, 74)]:   # «ahi!»
		draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color("#ffd23f"), 3.0)
		draw_line(p + Vector2(0, -5), p + Vector2(0, 5), Color("#ffd23f"), 3.0)


func _fumo() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#4b5568"))
	_r(0, 96, LARGHEZZA, 16, Color("#323a4a"))


func _ferie() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#8fd0ff"))
	draw_circle(Vector2(320, 24), 18, Color("#ffd23f"))   # il sole
	_r(0, 62, LARGHEZZA, 20, Color("#3a8fd1"))   # il mare
	for i in 6:
		draw_line(Vector2(10.0 + i * 62.0, 70), Vector2(30.0 + i * 62.0, 70), Color("#8fd0ff"), 2.0)
	_r(0, 82, LARGHEZZA, 30, Color("#f0dca0"))   # la sabbia
	_r(36, 30, 6, 60, Color("#7a5230"))   # la palma
	for a: float in [-2.7, -2.1, -1.0, -0.4, -1.6]:
		draw_line(Vector2(39, 32), Vector2(39, 32) + Vector2(cos(a), sin(a)) * 32.0, Color("#3f9a3a"), 5.0)
	draw_line(Vector2(300, 40), Vector2(300, 100), Color("#7a5230"), 3.0)   # l'ombrellone
	draw_colored_polygon(PackedVector2Array([Vector2(268, 52), Vector2(332, 52), Vector2(300, 30)]), Color("#e0463c"))
	_r(252, 82, 26, 18, Color("#a0281f"))   # la valigia
	draw_rect(Rect2(252, 82, 26, 18), Color("#10131c"), false, 2.0)
	_r(259, 77, 12, 5, Color("#10131c"))


func _finta() -> void:
	_r(0, 0, LARGHEZZA, ALTEZZA, Color("#ae8190"))
	_r(0, 80, 360, 8, Color("#794c60"))
	_r(0, 88, 360, 24, Color("#644052"))
	_r(120, 96, 120, 12, Color("#c26761"))
	_r(128, 100, 104, 4, Color("#eea969"))
	# Finestra, cielo notturno, luna e tende.
	_r(20, 8, 76, 52, Color("#53394d"))
	_r(24, 12, 68, 44, Color("#273862"))
	draw_circle(Vector2(70, 28), 10, Color("#fff1bb"))
	draw_circle(Vector2(74, 25), 9, Color("#273862"))
	_r(36, 20, 4, 4, Color.WHITE)
	_r(46, 34, 3, 3, Color.WHITE)
	_r(52, 12, 4, 44, Color("#e8bf9f"))
	_r(16, 56, 84, 5, Color("#f2c99e"))
	for x in [12, 88]:
		_r(x, 6, 12, 58, Color("#733958"))
		_r(x + 4, 8, 4, 52, Color("#b84865"))
	# Comodino e abat-jour.
	_r(82, 68, 36, 28, Color("#512f3b"))
	_r(86, 72, 28, 12, Color("#cd805d"))
	_r(96, 76, 8, 4, Color("#ffde90"))
	_r(98, 50, 4, 18, Color("#663e42"))
	_r(90, 42, 20, 12, Color("#ffd079"))
	_r(86, 50, 28, 6, Color("#fff2ac"))
	# Letto con testiera, cuscino e coperta a righe.
	_r(336, 35, 12, 65, Color("#583845"))
	_r(248, 76, 96, 14, Color("#583845"))
	_r(248, 88, 10, 12, Color("#583845"))
	_r(248, 60, 88, 20, Color("#ffedcf"))
	_r(300, 48, 32, 12, Color("#fffaeb"))
	_r(304, 44, 24, 4, Color("#fffaeb"))
	_r(244, 56, 52, 30, Color("#286783"))
	_r(244, 56, 52, 9, Color("#66c3ca"))
	for x in [252, 280]:
		_r(x, 56, 4, 30, Color("#9fe4df"))
