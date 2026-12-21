class_name TuffoTitolo
extends Control
## Corsa, presa in tuffo, rovescio e ritorno del disco sotto l'insegna.
## L'atlante contiene solo l'atleta. Campo, disco, luci e menu restano indipendenti.

const ATLANTE: Texture2D = preload("res://assets/immagini/rovescio.png")
const POSE: Array = preload("res://app/titolo/pose_rovescio.gd").FOTOGRAMMI
const FPS: float = 60.0
const PRESA: int = 116
const LANCIO: int = 295
const RIENTRO: int = 402
const ARRIVO: float = 7.87
const FINE: float = 9.78
const CENTRO := Vector2(422, 186.5)
const ORO := Color("#ffd23f")
const SUONI: Array = [
	[0.12, "sfx_lancio_basso_3", 2.4], [1.415, "sfx_tuffo", 2.25],
	[1.922, "sfx_presa", 2.35], [1.96, "pubblico_gioia_035_a", 2.05],
	[4.903, "sfx_lancio_basso_3", 3.8], [6.70, "sfx_lancio_alto_1", 3.28],
	[7.74, "sfx_tempismo_verde", 2.5], [8.25, "sfx_ui", 2.1],
]
const STELLE: Array = [[49, -17, 7.89], [-67, 13, 8.12], [85, 8, 8.51], [-40, -18, 8.99], [29, 14, 9.20]]

static var vista: bool = false

var t: float = 0.0
var fatto: bool = false
var _insegna: InsegnaTitolo
var _sotto: Control
var _avviso: Control
var _audio: ServizioAudio
var _ridotte: bool
var _fase: float = 0.0
var _suono: int = 0
var _scala: float = 1.0
var _origine := Vector2.ZERO
var _luce := GradientTexture2D.new()


func _init(insegna: InsegnaTitolo, sotto: Control) -> void:
	_insegna = insegna
	_insegna.disco_esterno = true
	_sotto = sotto
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ridotte = Animazioni.ridotto()
	fatto = vista or _ridotte
	var g := Gradient.new()
	g.set_color(0, Color("#ffe886"))
	g.set_color(1, Color("#ffe88600"))
	_luce.gradient = g
	_luce.fill = GradientTexture2D.FILL_RADIAL
	_luce.fill_from = Vector2(0.5, 0.5)
	_luce.fill_to = Vector2(1.0, 0.5)
	_luce.width = 128
	_luce.height = 128


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio") as ServizioAudio
	if not fatto and _audio != null:
		_audio.prepara_titolo(SUONI)
	_insegna.item_rect_changed.connect(queue_redraw)
	_sotto.item_rect_changed.connect(queue_redraw)
	set_process(not _ridotte)


## L'ultimo avviso sostituisce il precedente anche se i due si chiudono nello stesso frame.
func attendi(avviso: Control) -> void:
	_avviso = avviso


func _process(delta: float) -> void:
	if not is_visible_in_tree() or is_instance_valid(_avviso):
		return
	avanza(minf(delta, 0.05))


func avanza(dt: float) -> void:
	if _ridotte:
		return
	if fatto:
		_fase = fmod(_fase + dt * 3.2, TAU)
		queue_redraw()
		return
	# Tornando al titolo dopo aver scelto subito una modalità, non ripartire da capo.
	vista = true
	t = minf(t + dt, FINE)
	while _suono < SUONI.size() and t >= float(SUONI[_suono][0]):
		if _audio != null:
			_audio.effetto_titolo(SUONI[_suono][1], SUONI[_suono][2])
		_suono += 1
	var riflesso: float = (t - (1.94 if t < 5.0 else 7.61)) / 0.78
	if riflesso < 0.0 or riflesso > 1.0:
		riflesso = -1.0
	if _insegna.riflesso != riflesso:
		_insegna.riflesso = riflesso
		_insegna.queue_redraw()
	fatto = t >= FINE
	_fase = maxf(0.0, t - ARRIVO) * 3.2
	queue_redraw()


## Con notch o su tablet si adatta la corsa ai lati, senza allungare il corpo
## né separare la mano dal disco nella zona centrale della presa e del lancio.
func _x(x: float) -> float:
	var scarto: float = x - CENTRO.x
	var bordo: float = size.x - _origine.x if scarto >= 0.0 else -_origine.x
	var lato: float = absf(bordo / _scala - CENTRO.x)
	return x + signf(scarto) * (lato - CENTRO.x) * clampf((absf(scarto) - 112.0) / 310.0, 0.0, 1.0)


func _posizione_disco(i: int) -> Vector2:
	if i < RIENTRO:
		var posa: Array = POSE[i]
		return Vector2(_x(posa[8]), posa[9])
	var u: float = clampf((i / FPS - 6.7) / 1.17, 0.0, 1.0)
	return Vector2(_x(422.0 + 508.0 * pow(1.0 - u, 2.4)), 165.0 + 17.0 * u + 31.0 * sin(PI * u))


func _draw() -> void:
	var alto: float = _insegna.global_position.y + _insegna.fondo_targa() - global_position.y
	var banda: float = _sotto.global_position.y - global_position.y - alto
	if banda <= 0.0 or size.x <= 0.0:
		return
	var centro := Vector2(_insegna.global_position.x - global_position.x + _insegna.size.x * 0.5, alto + banda * 0.5)
	_scala = minf(banda / 131.0, size.x / 550.0)
	_origine = centro - CENTRO * _scala
	draw_set_transform(_origine, 0.0, Vector2.ONE * _scala)
	var i: int = roundi(t * FPS)
	var tempo: float = FINE if fatto else t
	var disco: Vector2 = _posizione_disco(i) if not fatto else Vector2(422, 182)
	var larghezza: float = 27.0
	var angolo: float = 0.0
	if tempo >= 6.7:
		var u: float = clampf((tempo - 6.7) / 1.17, 0.0, 1.0)
		larghezza = 70.0 + 46.0 * pow(1.0 - u, 2.0)
		var moto: float = sin(_fase) * smoothstep(7.8, 8.41, tempo)
		disco.y += 2.7 * moto
		angolo = -0.23 * (1.0 - u) + 0.046 * sin(TAU * u) + 0.04 * moto
	else:
		angolo = float(POSE[i][10]) * 0.001
		if i > LANCIO:
			var u: float = clampf((tempo - LANCIO / FPS) / (6.21 - LANCIO / FPS), 0.0, 1.0)
			var k: float = u + 0.60 * u * pow(1.0 - u, 2.0)
			larghezza += 89.0 * k * k
			angolo = -0.11 - 0.08 * sin(PI * k) + 0.31 * k * k
	if tempo > LANCIO / FPS:
		var bagliore: float = (0.24 + 0.22 * smoothstep(6.79, 7.85, tempo)) * smoothstep(4.92, 5.10, tempo)
		_alone(disco, Vector2(45 + larghezza * 1.55, 24 + larghezza * 0.73), bagliore)
	if not fatto:
		if i < PRESA:
			_scia(i, 11)
		elif i > LANCIO and i < 396:
			_scia(i, mini(17, i - LANCIO))
		elif i > RIENTRO and tempo < 7.77:
			_scia(i, mini(19, i - RIENTRO))
		_lampo(Vector2(455, 189), t - 1.925, 1.0)
		_lampo(Vector2(422, 182), t - 7.72, 1.5)
		if i < POSE.size():
			_atleta(POSE[i])
	if tempo > 7.57:
		_ali(disco, tempo)
	_disco(disco, larghezza, angolo, minf(tempo, ARRIVO))


func _atleta(posa: Array) -> void:
	var anca := Vector2(_x(posa[6]), posa[7])
	var volo: float = smoothstep(1.32, 1.87, t) * (1.0 - smoothstep(2.62, 3.1, t))
	var raggio: float = 22.0 + 25.0 * volo
	for j in range(-3, 4):
		var dx: float = roundf(raggio * sqrt(1.0 - j * j / 15.6))
		draw_rect(Rect2(anca.x + 4 - dx, 236 + j, 2 * dx, 1), Color("#152a2e65"))
	if t < 1.55:
		for j in 6:
			_erba(1 + j * 49, t - 0.23 - j * 0.217, 5, -0.52)
	_erba(241, t - 1.42, 12, -0.8)
	_erba(389, t - 2.23, 31, -1.0)
	_erba(444, t - 2.28, 15, 0.68)
	_erba(401, t - 5.02, 9, -0.58)
	if t > 5.53:
		for j in 6:
			_erba(484 + j * 73, t - 5.53 - j * 0.213, 5, -0.44)
	var sorgente := Rect2(posa[0], posa[1], posa[2], posa[3])
	var destinazione := Rect2(anca + Vector2(posa[4], posa[5]), sorgente.size * 2.0)
	draw_texture_rect_region(ATLANTE, destinazione, sorgente)


const ERBA: Array[Color] = [Color("#aada57"), Color("#5b973d"), Color("#def697"), Color("#396343")]


func _erba(x: float, eta: float, quanti: int, spinta: float) -> void:
	if eta < 0 or eta > 0.75:
		return
	for j in quanti:
		var q: float = eta - (j * 17 % 13) * 0.01
		var dy: float = q * (245.0 * q - (53 + j * 47 % 98) * absf(spinta))
		if q > 0 and dy < 0:
			var dx: float = (20 + j * 31 % 90) * spinta * q - j % 12
			var lato: float = maxf(1, (j % 5 + 1) * absf(spinta))
			draw_rect(Rect2(_x(x) + dx, 235 + dy, lato, lato), ERBA[j % 4])


func _scia(i: int, lunga: int) -> void:
	var prima: Vector2 = _posizione_disco(i - lunga)
	for j in lunga:
		var dopo: Vector2 = _posizione_disco(i - lunga + j + 1)
		var k: float = float(j) / lunga
		draw_line(prima, dopo, Color(1, 1, 1, k * 0.6), 1.0 + 2.0 * k)
		if j % 4 != 0:
			draw_line(prima + Vector2(0, 4), dopo + Vector2(0, 4), Color(ORO, k * 0.6), 1.0)
		prima = dopo


func _alone(p: Vector2, raggio: Vector2, intensita: float) -> void:
	draw_texture_rect(_luce, Rect2(p - raggio, raggio * 2), false, Color(1, 1, 1, intensita))


func _lampo(p: Vector2, eta: float, scala: float) -> void:
	if eta < 0.0 or eta > 0.48:
		return
	var k: float = eta / 0.48
	_alone(p, Vector2(60, 55), 0.85 * (1.0 - k))
	for j in 9:
		var asse: Vector2 = Vector2.from_angle(j * TAU / 9.0 + 0.1)
		var punto: Vector2 = p + asse * (12.0 + 24.0 * sqrt(k)) * scala
		for n in roundi(4.0 * (1.0 - k)):
			draw_rect(Rect2(punto - asse * n * 3.0, Vector2(3, 3)), Color(ORO if j % 2 else Color.WHITE, 1.0 - k))


func _ali(p: Vector2, tempo: float) -> void:
	var k: float = smoothstep(7.57, 8.14, tempo)
	for lato in [-1, 1]:
		for j in 3:
			var l: float = roundf((100.0 - j * 27.0) * k)
			var x: float = p.x + lato * (47 + j * 3) - (l if lato < 0 else 0.0)
			var y: float = p.y - 10 + j * 8
			draw_rect(Rect2(x, y + 3, l, 4), Color(Color("#1b283b"), k))
			draw_rect(Rect2(x, y, l, 4), Color(ORO, k))
			if j == 0:
				draw_rect(Rect2(p.x + lato * (55 + l) - 2, y, 4, 4), Color(Color("#fff1c5"), k))
	for stella in STELLE:
		var u: float = (tempo - stella[2]) / 0.44
		if u > 0.0 and u < 1.0:
			var q: Vector2 = p + Vector2(stella[0], stella[1])
			var r: float = roundf(8.0 * sin(PI * u))
			draw_rect(Rect2(q.x - 1, q.y - r, 2, r * 2), Color("#fff2a1"))
			draw_rect(Rect2(q.x - r, q.y - 1, r * 2, 2), Color("#fff2a1"))


func _disco(p: Vector2, larghezza: float, angolo: float, tempo: float) -> void:
	draw_set_transform(_origine + p * _scala, angolo, Vector2.ONE * (_scala * larghezza / 240.0))
	for q in InsegnaTitolo.DISCO:
		draw_rect(Rect2(q[0] - 120, q[1] - 48, q[2], q[3]), Color(q[4]))
	var giro: float = 1.94 if tempo >= 1.94 and tempo < LANCIO / FPS else tempo
	draw_rect(Rect2(-72 + (int(giro * 16) % 6) * 24, -24, 19, 24), Color("#ffffffa8"))
