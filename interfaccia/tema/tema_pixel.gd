class_name TemaPixel
extends RefCounted
## Il tema pixel dell'interfaccia: colori, font e riquadri della PWA (10-css/03-tema-retro.css, 13-sistema-ui.css, 15-gerarchia.css, 22-tema-azzurro.css).
## Componenti del piano (docs/PIANO-MIGRAZIONE-GODOT.md, sezione 3.6). Niente angoli tondi; le sfumature sono solo quelle leggere del tema azzurro.

const BG: Color = Color("#3d5779")
const PANEL: Color = Color("#2e4361")
const INK: Color = Color("#f4f4f4")
const MUTE: Color = Color("#d4deea")
const LINE: Color = Color("#6985ad")
const CHIP: Color = Color("#3f5a80")
const ACCENT: Color = Color("#ffd23f")
const ACCENT_INK: Color = Color("#1a1c2c")
const BORDO: Color = Color("#1b283b")   # --E: bordi e spessori di pulsanti e pannelli
const INTESTAZIONE: Color = Color("#a9c8ff")   # --hd: i titoli delle sezioni
const AVVISO: Color = Color("#ffb15c")   # --warn
const GOOD: Color = Color("#4fe58f")
const BAD: Color = Color("#ff6b70")
## Lo stesso rosso schiarito per le SCRITTE su pannello: #ff6b70 su PANEL ha un contrasto di 3,6:1 (su BG 2,7:1), sotto i 4,5:1 consigliati per il testo; questo arriva a 5,3:1 e resta rosso corallo.
## Barre, punti di legenda e bordi usano ancora BAD, che li fa risaltare di piu' (tests/unita/test_contrasto.gd misura entrambi).
const BAD_TESTO: Color = Color("#ffa3a6")
const SCRIM: Color = Color(22 / 255.0, 31 / 255.0, 45 / 255.0, 0.78)

const FONT_TESTO: String = Caratteri.TESTO
const FONT_NUMERI: String = Caratteri.NUMERI

## Pixel in piu' tra le lettere del testo (vedi font()).
const SPAZIO_LETTERE: int = 1
## Un pulsante che va a capo non ha una larghezza sua: in una fila (HBox, HFlow) si stringeva a una lettera per riga, alto centinaia di punti, e allungava anche i vicini.
const LARGHEZZA_MINIMA_A_CAPO: float = 160.0

static var _font: Dictionary = {}
static var _stili_pulsante: Dictionary[String, Dictionary] = {}


## I font dell'interfaccia. Il testo (Jersey 10) ha un pixel in piu' tra le lettere: la PWA gli da' letter-spacing .02em (03-tema-retro.css) e senza
## la «i» e la «l» toccavano la lettera vicina.
static func font(file: String) -> Font:
	if not _font.has(file):
		var f: FontFile = Caratteri.carica(file)
		if file == FONT_TESTO:
			var v: FontVariation = FontVariation.new()
			v.base_font = f
			v.spacing_glyph = SPAZIO_LETTERE
			_font[file] = v
		else:
			_font[file] = f
	return _font[file]


## Un riquadro piatto con bordo (come i pulsanti e i pannelli della PWA, a pixel).
static func riquadro(fondo: Color, bordo: Color, spessore: int = 2, margine: Vector2 = Vector2(10, 4)) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(0)
	s.anti_aliasing = false
	s.content_margin_left = margine.x
	s.content_margin_right = margine.x
	s.content_margin_top = margine.y
	s.content_margin_bottom = margine.y
	return s


## Un blocco della PWA: vedi StileBlocco.
static func blocco(fondo: Color, bordo: Color, margine: Vector2, base: int = 0, luce: float = 0.0, filo: float = 0.0, ombra_dentro: float = 0.0, giu: int = 0) -> StileBlocco:
	var b: StileBlocco = StileBlocco.new()
	b.fondo = fondo
	b.bordo = bordo
	b.base = base
	b.colore_base = BORDO
	b.luce = luce
	b.filo = filo
	b.ombra_dentro = ombra_dentro
	b.giu = giu
	b.margini(margine)
	return b


## Un pulsante in un certo stile («hud»: nero con bordo bianco, in partita; «go»: giallo, l'azione principale; «sec»: azzurro grigio; «pericolo»: rosso scuro; «acceso»: scelto).
static func _crea_stili_pulsante(tipo: String) -> Dictionary:
	var m: Vector2 = Vector2(16, 5) if tipo == "go" else Vector2(10, 3)
	var fondo: Color = Color.BLACK
	var testo: Color = Color.WHITE
	var stati: Dictionary = {}
	match tipo:
		"go":
			fondo = ACCENT
			testo = ACCENT_INK
			stati["normal"] = blocco(fondo, BORDO, m, 4, 0.0, 0.5, 0.12)
		"sec":
			fondo = CHIP
			testo = INK
			stati["normal"] = blocco(fondo, BORDO, m, 4, 0.10, 0.18)
		"pericolo":
			fondo = Color("#7a1f2b")
			stati["normal"] = blocco(fondo, Color.BLACK, m, 4, 0.08, 0.14)
		"acceso":
			fondo = ACCENT
			testo = ACCENT_INK
			stati["normal"] = blocco(fondo, BORDO, m, 0, 0.0, 0.0, 0.28)
		_:
			stati["normal"] = riquadro(fondo, Color.WHITE, 2, m)
	if tipo in ["go", "sec", "pericolo", "acceso"]:
		var n: StileBlocco = stati["normal"]
		stati["hover"] = blocco(fondo.lightened(0.08), n.bordo, m, n.base, n.luce, n.filo, n.ombra_dentro)
		stati["pressed"] = blocco(fondo.darkened(0.12), n.bordo, m, 1 if n.base > 0 else 0, 0.0, 0.0, 0.0, 3 if n.base > 0 else 0)
		var spento: StileBlocco = blocco(fondo.lerp(PANEL, 0.55), n.bordo.lerp(PANEL, 0.4), m)
		stati["disabled"] = spento
	else:
		stati["hover"] = riquadro(fondo.lightened(0.08), Color.WHITE, 2, m)
		stati["pressed"] = riquadro(fondo.darkened(0.12), Color.WHITE, 2, m)
		stati["disabled"] = riquadro(fondo.darkened(0.4), Color.WHITE.darkened(0.4), 2, m)
	stati["focus"] = riquadro(Color(0, 0, 0, 0), ACCENT, 2, m)
	return {"stati": stati, "testo": testo}


static func stile_pulsante(b: Button, tipo: String) -> void:
	if tipo not in ["go", "sec", "pericolo", "acceso"]:
		tipo = "hud"
	if not _stili_pulsante.has(tipo):
		_stili_pulsante[tipo] = _crea_stili_pulsante(tipo)
	var preset: Dictionary = _stili_pulsante[tipo]
	var testo: Color = preset["testo"]
	for k in preset["stati"]:
		b.add_theme_stylebox_override(k, preset["stati"][k])
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, testo)
	b.add_theme_color_override("font_disabled_color", Color(testo, 0.55) if tipo != "go" else Color(INK, 0.55))
	b.add_theme_font_override("font", font(FONT_TESTO))
	b.add_theme_font_size_override("font_size", 24 if tipo == "go" else 22)
	b.focus_mode = Control.FOCUS_NONE


## Se un controllo cambia i margini, copia il riquadro di quello stato.
static func riquadro_personale(b: Button, stato: String) -> StyleBox:
	var copia: StyleBox = b.get_theme_stylebox(stato).duplicate() as StyleBox
	b.add_theme_stylebox_override(stato, copia)
	return copia


static func pulsante(testo: String, tipo: String = "hud") -> Button:
	var b: Button = PulsantePixel.new()   # stesso aspetto di Button, ma con l'area di tocco allargata fino a 44 punti (Apple HIG)
	b.text = testo
	if Traduttore.tr_testo(testo).length() > 30:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # un testo lungo va a capo invece di allargare il pulsante oltre lo schermo
		b.custom_minimum_size.x = LARGHEZZA_MINIMA_A_CAPO
	stile_pulsante(b, tipo)
	return b


static func etichetta(testo: String, dimensione: int = 24, colore: Color = INK, numeri: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = testo
	if Traduttore.tr_testo(testo).length() > 34:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # una riga lunga va a capo invece di allargare la schermata oltre lo schermo
	l.add_theme_font_override("font", font(FONT_NUMERI if numeri else FONT_TESTO))
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	return l


## L'intestazione di una sezione dentro una schermata: azzurro chiaro (il giallo resta all'azione principale e alla scelta).
static func intestazione(testo: String, dimensione: int = 20) -> Label:
	return etichetta(testo, dimensione, INTESTAZIONE)


## Nelle righe fitte di pulsanti le altre lingue hanno parole piu' lunghe: carattere piu' piccolo perche' la riga stia nello schermo.
static func stringi_se_tradotto(b: Button, dimensione: int = 18) -> void:
	if Traduttore.lingua != "it":
		b.add_theme_font_size_override("font_size", dimensione)


## Una scritta su una riga sola che non entra (un cognome doppio, una parola tradotta) si rimpicciolisce quanto basta, non oltre `minima`; se non basta restano i puntini.
static func fai_entrare(l: Label, minima: int) -> void:
	var piena: int = l.get_theme_font_size("font_size")
	l.resized.connect(func() -> void:
		var carattere: Font = l.get_theme_font("font")
		var testo: String = l.atr(l.text)
		var misura: int = piena
		while misura > minima and carattere.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x > l.size.x:
			misura -= 1
		if misura != l.get_theme_font_size("font_size"):
			l.add_theme_font_size_override("font_size", misura))


static func fascia_riepilogo(contenuto: Control) -> PanelContainer:
	var fascia := PanelContainer.new()
	var stile := riquadro(Color("#22324e"), LINE, 1, Vector2(6, 3))
	stile.border_width_left = 4
	stile.border_color = INTESTAZIONE
	fascia.add_theme_stylebox_override("panel", stile)
	fascia.add_child(contenuto)
	return fascia


## Il titolo di una schermata (.shead h2): carattere largo, oro, con l'ombra.
static func titolo(testo: String, dimensione: int = 18) -> Label:
	var l: Label = etichetta(testo, dimensione, ACCENT, true)
	l.uppercase = true
	l.add_theme_color_override("font_shadow_color", BORDO)
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


## Il titolo in cima a un riquadro che scorre: l'accento di una maiuscola («DÉFAITE», «TÁCTICAS») esce dalla riga e verrebbe tagliato, quindi gli si lascia lo spazio sopra.
static func titolo_in_cima(testo: String, dimensione: int) -> Label:
	var l: Label = titolo(testo, dimensione)
	for c in Traduttore.tr_testo(testo).to_upper():
		if c.unicode_at(0) >= 0xC0 and c.unicode_at(0) <= 0xDD:
			var sopra: StyleBoxEmpty = StyleBoxEmpty.new()
			sopra.content_margin_top = ceilf(dimensione * 0.3)
			l.add_theme_stylebox_override("normal", sopra)
			break
	return l


## Un pannello (come .panel della PWA): fondo, bordo chiaro, contorno scuro e ombra.
## Lo spazio che il riquadro di pannello() aggiunge in larghezza intorno al contenuto (bordo e margini interni).
static func pannello_cornice() -> float:
	return blocco(PANEL, Color(1, 1, 1, 0.85), Vector2(14, 8)).get_minimum_size().x


static func pannello() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StileBlocco = blocco(PANEL, Color(1, 1, 1, 0.85), Vector2(14, 8))
	s.alone = 3
	s.ombra = 8
	p.add_theme_stylebox_override("panel", s)
	return p


## Il fondo scuro dietro una finestra (.overlay della PWA).
static func velo() -> ColorRect:
	var c: ColorRect = ColorRect.new()
	c.color = SCRIM
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## Svuota font e stili statici alla chiusura dell'app.
static func chiudi() -> void:
	_font.clear()
	Caratteri.chiudi()
	_stili_pulsante.clear()
