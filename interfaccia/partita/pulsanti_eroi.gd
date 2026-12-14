class_name PulsantiEroi
extends VBoxContainer
## Superpoteri: un pulsante tondo per ciascuno dei tuoi eroi (al massimo tre) con l'anello del timer, l'anello della combo che si stringe e la barra delle combo.
## A sinistra, a meta' altezza. PWA: heroHud e i gestori di #heroB (20-ui/20-superpoteri.js), 19-superpoteri.css.

const LATO: float = 54.0

signal combo_mancata

var ses: SessioneMotore
var _bottoni: Array = []
var _barra: Control = null
var _chiave: String = ""


func _init(sessione: SessioneMotore) -> void:
	ses = sessione
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## I pulsanti a cui un tocco appartiene (i gesti sul campo li ignorano).
func copre(pos: Vector2) -> bool:
	return is_visible_in_tree() and _bottoni.any(func(b: BottoneEroe) -> bool: return b.get_global_rect().has_point(pos))


func aggiorna() -> void:
	var s: MatchSim = ses.sim
	var g: StatoPartita = s.g
	visible = g.hero_on and g.hz != null and (g.mode == "play" or g.mode == "ready" or g.mode == "banner") and not g.scheme_open
	if not visible:
		return
	var chiavi: Array = g.hk[0] if (g.hk != null and g.hk[0] != null) else Superpoteri.HERO_K
	if _barra == null or ",".join(chiavi) != _chiave:
		_ricrea(chiavi)
	if not g.draft_eroi.is_empty():
		for b in _bottoni:
			b.stato_carica(DraftEroi.carica(g, 0, b.eroe), s.eroi.hero_ready(0, b.eroe), s.eroi.combo_ready(0, b.eroe))
		_barra.hide()
		return
	var gt: float = float(g.gt) if g.gt != null else 0.0
	for b in _bottoni:
		var k: String = b.eroe
		var combo: bool = s.eroi.combo_ready(0, k)
		if not combo:
			b.da = -1.0
		elif b.da < 0.0:
			b.da = gt
		var fase: float = fase_combo(b.da, gt)
		var p: GiocatoreSim = s.eroi.hero_of(0, k)
		var resta: float = float(g.hz[0][k])
		var attivo: bool = p != null and p.hx != null and float(p.hx) > 0.0
		var eroe: Dictionary = Superpoteri.HERO[k]
		var parte: float = 1.0
		if attivo:
			parte = float(p.hx) / (float(p.hxd) if Js.vero(p.hxd) else float(eroe["dur"]))
		elif resta > 0.0:   # con i livelli di Ultimate Team durata e ricarica cambiano
			var tutto: float = float(g.hzm[0][k]) if (g.hzm != null and Js.vero(g.hzm[0].get(k))) else float(eroe["dur"]) + float(eroe["cd"])
			parte = 1.0 - resta / tutto
		var testo: String = "%d" % ceili(float(p.hx)) if attivo else ("%d" % ceili(resta) if resta > 0.0 else "")
		b.stato(parte, s.eroi.hero_ready(0, k), attivo, p == null, testo, 1.9 - 0.9 * fase if combo else 0.0, fase >= 1.0 - Superpoteri.CB_WIN)
	_barra.visible = chiavi.any(func(k: String) -> bool: return chiavi.any(func(o: String) -> bool: return o != k and Superpoteri.HERO_COMBO.has(s.eroi.combo_key(k, o))))
	(_barra as BarraCombo).imposta(float(g.cb[0]) if g.cb != null else 0.0)


## PWA: cbPhase(b). L'anello si stringe in CB_PER secondi di gioco e riparte; la parte finale (CB_WIN) e' quella buona.
static func fase_combo(da: float, gt: float) -> float:
	return 0.0 if da < 0.0 else fmod(gt - da, Superpoteri.CB_PER) / Superpoteri.CB_PER


func _ricrea(chiavi: Array) -> void:
	_chiave = ",".join(chiavi)
	for c in get_children():
		c.queue_free()
	_bottoni = []
	for k in chiavi:
		var b: BottoneEroe = BottoneEroe.new(k)
		b.button_down.connect(_usa.bind(b))
		add_child(b)
		_bottoni.append(b)
	_barra = BarraCombo.new()
	add_child(_barra)


func _usa(b: BottoneEroe) -> void:
	if not ses.sim.g.draft_eroi.is_empty():
		ses.comando("eroe", [b.eroe, ses.sim.eroi.combo_ready(0, b.eroe)])
		return
	if not ses.sim.eroi.combo_ready(0, b.eroe):
		ses.comando("eroe", [b.eroe, false])
		return
	var g: StatoPartita = ses.sim.g
	var a_tempo: bool = fase_combo(b.da, float(g.gt) if g.gt != null else 0.0) >= 1.0 - Superpoteri.CB_WIN   # aggancio a tempo
	ses.comando("eroe", [b.eroe, a_tempo])
	if not a_tempo:
		combo_mancata.emit()


## .hcb: la barra che si riempie giocando.
class BarraCombo:
	extends Control
	var _v: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(LATO, 8)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func imposta(v: float) -> void:
		_v = v
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		var dentro: Rect2 = Rect2(Vector2(2, 2), size - Vector2(4, 4))
		draw_rect(dentro, Color("#304564"))
		var pieno: Color = Color("#8a4dff")
		if _v >= 1.0:
			pieno = Color("#ffd23f") if (not Animazioni.ridotto() and (Time.get_ticks_msec() / 300) % 2 == 1) else Color("#3ddc97")
		draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * clampf(_v, 0.0, 1.0), dentro.size.y)), pieno)


## .hb: tondo, con l'anello del timer, l'icona a pixel e i secondi.
class BottoneEroe:
	extends Button
	var eroe: String
	var da: float = -1.0   ## da quando la combo e' pronta (secondi di gioco), -1 = non lo e'
	var _parte: float = 0.0
	var _pronto: bool = false
	var _attivo: bool = false
	var _testo: String = ""
	var _cerchio: float = 0.0
	var _buono: bool = false
	var _draft: bool = false
	var _combo: bool = false
	var _icona: IconaEroe

	func _init(k: String) -> void:
		eroe = k
		tooltip_text = str(Superpoteri.HERO[k]["n"])
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(LATO, LATO)
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		_icona = IconaEroe.new(k, Vector2(36, 36))
		_icona.position = Vector2(9, 9)
		_icona.size = Vector2(36, 36)
		_icona.show_behind_parent = false
		add_child(_icona)

	func stato(parte: float, pronto: bool, attivo: bool, spento: bool, testo: String, cerchio: float, buono: bool) -> void:
		_parte = parte
		_pronto = pronto
		_attivo = attivo
		_testo = testo
		_cerchio = cerchio
		_buono = buono
		modulate.a = 0.35 if spento else 1.0
		_icona.modulate = Color.WHITE if (pronto or attivo) else Color(0.7, 0.7, 0.75, 0.55)
		queue_redraw()

	func stato_carica(parte: float, pronto: bool, combo: bool) -> void:
		_draft = true
		_combo = combo
		_parte = parte
		_pronto = pronto
		_icona.hide()
		custom_minimum_size = Vector2(128, 38)
		queue_redraw()


	func _spicchio(centro: Vector2, raggio: float, parte: float, colore: Color) -> void:
		if parte >= 0.999:
			draw_circle(centro, raggio, colore)
		elif parte > 0.01:
			var punti: PackedVector2Array = PackedVector2Array([centro])
			var n: int = maxi(2, ceili(48 * parte))
			for i in n + 1:
				punti.append(centro + Vector2.from_angle(-PI / 2.0 + TAU * parte * i / n) * raggio)
			draw_colored_polygon(punti, colore)

	func _draw() -> void:
		if _draft:
			draw_rect(Rect2(Vector2.ZERO, size), TemaPixel.BORDO)
			var colore: Color = Color("#713da0") if _combo else (Color("#b63345") if _pronto else TemaPixel.CHIP)
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 5)), colore)
			var f: Font = TemaPixel.font(TemaPixel.FONT_TESTO)
			var nome: String = Traduttore.tr_testo(str(Superpoteri.HERO[eroe]["n"]))
			nome = ("+ " if _combo else ("! " if _pronto else "")) + nome
			var dim: int = 15
			while dim > 12 and f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x > size.x - 10.0:
				dim -= 1
			draw_string(f, Vector2(5, 21), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, TemaPixel.INK)
			draw_rect(Rect2(5, 26, size.x - 10.0, 6), TemaPixel.BORDO)
			draw_rect(Rect2(5, 26, (size.x - 10.0) * clampf(_parte, 0, 1), 6), TemaPixel.ACCENT)
			return
		var c: Vector2 = size / 2.0
		var r: float = size.x / 2.0
		draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.45))
		if _pronto and not Animazioni.ridotto() and (Time.get_ticks_msec() / 450) % 2 == 1:
			draw_circle(c, r + 3.0, Color(1, 210 / 255.0, 63 / 255.0, 0.55))
		draw_circle(c, r, Color(1, 1, 1, 0.18))
		_spicchio(c, r, 1.0 if _pronto else _parte, Color("#3ddc97") if _attivo else TemaPixel.ACCENT)
		draw_circle(c, r - 4.0, Color("#304564"))
		if _cerchio > 0.0:
			draw_arc(c, r * _cerchio, 0.0, TAU, 48, Color("#3ddc97") if _buono else TemaPixel.ACCENT, 3.0)

	func _notification(cosa: int) -> void:
		if cosa == NOTIFICATION_READY:   # i secondi sopra l'icona
			var sopra: Control = Control.new()
			sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sopra.draw.connect(func() -> void:
				if _testo != "":
					var f: Font = TemaPixel.font(TemaPixel.FONT_TESTO)
					var dove: Vector2 = Vector2(size.x - f.get_string_size(_testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 4.0, size.y + 2.0)
					sopra.draw_string_outline(f, dove, _testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color.BLACK)
					sopra.draw_string(f, dove, _testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE))
			draw.connect(sopra.queue_redraw)
			add_child(sopra)
