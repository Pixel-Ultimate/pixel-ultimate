class_name StratoScenario
extends Node2D
## La scenografia sopra e sotto il campo (tribune, pubblico, cartelloni, bordocampo) come strato trattenuto: disegnata nelle coordinate del mondo con una camera
## tutta sua (stessa scala, origine fissa) e spostata con la camera di gioco di un numero intero di pixel, quindi i pixel sono quelli che disegnerebbe la PWA.
## Si ridisegna solo quando cambiano la scala (zoom), lo stadio o le divise, il modo di gioco (la meta fa esultare il pubblico), quando la camera esce dal tratto
## disegnato, e ogni INTERVALLO secondi per le cose che si muovono (tifosi che saltellano, nuvole, LED dei cartelloni).

const MARGINE_X: float = 30.0       # metri disegnati oltre le mete
const FINESTRA: float = 14.0        # metri disegnati oltre i bordi dello schermo: ridisegna quando la camera si avvicina al bordo
const SOGLIA_ZOOM: float = 0.07     # durante lo zoom non si ridisegna per variazioni di scala sotto il 7% (lo strato si adatta in tutte e due le direzioni)
const ATTESA_ZOOM: int = 10         # ne piu di una volta ogni ATTESA_ZOOM + 1 fotogrammi
const INTERVALLO: float = 0.12      # secondi tra due ridisegni per l'animazione (circa 8 Hz)
const ALTEZZA_SOPRA: float = 330.0  # pixel sopra il bordo alto del campo: tribune alte e cielo

var vista: VistaPartita
var cam_sc: CameraPartita = CameraPartita.new()
var scena: Scena = Scena.new()
var pubblico: Pubblico
var tribune: Tribune
var _chiave: Array = []
var _x_lo: float = -1e9
var _x_hi: float = 1e9
var _ultimo: float = -1.0
var cielo: StratoCielo
var gpu: PubblicoGpu   # il pubblico seduto, disegnato dalla GPU (sta dopo questo strato)
var led: StratoLed     # il LED del parapetto, a ogni fotogramma
var _sostegni: Sostegni
var _nascosto: bool = false   # il bordo alto del campo e' sotto la barra: la scenografia non si vede e non si disegna
var _ultimo_cielo: float = -1.0
var _s_disegnata: float = 0.0
var _attesa: int = 0
var redraw_n: int = 0
var redraw_us: int = 0   # per la misura: quanti ridisegni dello strato e quanto sono costati


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scena.cam = cam_sc
	pubblico = Pubblico.new(scena)
	tribune = Tribune.new(scena, pubblico)
	cielo = StratoCielo.new()
	cielo.padre = self
	cielo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(cielo)
	cielo.show_behind_parent = true   # il cielo sta dietro alle tribune
	led = StratoLed.new()
	led.padre = self
	add_child(led)


## Dal ciclo dell'app, dopo l'aggiornamento della camera. Decide se lo strato va ridisegnato e lo sposta.
func aggiorna() -> void:
	var cam: CameraPartita = vista.cam
	var g: StatoPartita = vista.stato
	var c: CameraPartita = cam_sc
	var visibile: float = cam.vw / cam.s
	var in_zoom: bool = cam.z_p < 1.0 or absf(cam.dz) > 0.0005
	var cambia: bool = false
	# come drawStands della PWA (`if(y0<=BAR)return`): se il bordo alto del campo e' sotto la barra non c'e' niente da vedere sopra di esso. Con la camera stretta
	# sul gioco e' quasi sempre cosi': niente ridisegni, niente cielo, niente tifosi
	var si_vede: bool = cam.oyi > cam.bar
	if not si_vede:
		if not _nascosto:
			_nascosto = true
			visible = false
			if gpu != null:
				gpu.visible = false
		return
	if _nascosto:   # torna nel campo visivo: si ridisegna subito
		_nascosto = false
		visible = true
		if gpu != null:
			gpu.visible = true
		cambia = true
	var cambia_scala: bool = absf(cam.s - _s_disegnata) > 1e-6
	if cambia_scala:
		if in_zoom and _s_disegnata > 0.0 and (absf(cam.s - _s_disegnata) < SOGLIA_ZOOM * _s_disegnata or _attesa < ATTESA_ZOOM):
			_attesa += 1   # durante lo zoom la scenografia si ridisegna solo se la scala e' cambiata di piu' di SOGLIA_ZOOM (e al piu' ogni ATTESA_ZOOM + 1 fotogrammi): nel frattempo lo strato si adatta in larghezza (i tifosi no: sono alla GPU); a zoom fermo si ridisegna esatta
		elif vista.posto_per_ridisegno(11000):
			cambia = true
	var k: Array = [vista._chiave_look, g.mode == "banner", g.mode == "ready", g.dir[0], g.in_match, int(g.wx)]
	if k != _chiave:
		_chiave = k
		cambia = true
	if cam.x < _x_lo + 4.0 or cam.x + visibile > _x_hi - 4.0:
		cambia = true
	var t: float = float(g.tick)
	var venue: Dictionary = Stadio.venue_now(g)
	var lv_ora: int = Stadio.vn_lv(venue)
	var con_gpu: bool = gpu != null and PubblicoGpu.attivo
	# la folla seduta saltella (livelli 2-5): con la GPU i tifosi si muovono da soli e il LED del parapetto ha un nodo suo, quindi lo strato non si ridisegna piu' per muoversi
	# nello Stadio d'Oro alla meta si muovono lampadine, nastro e pennoni: lo strato si ridisegna anche con la GPU
	var anima: bool = lv_ora >= 2 and (not con_gpu or (StadioOro.attivo(venue) and StadioOro.festa(g)))
	if anima and (t - _ultimo >= INTERVALLO or t < _ultimo):
		cambia = true
	if cambia:
		_attesa = 0
		_s_disegnata = cam.s
		c.s = cam.s
		c.bar = 0
		c.cx = int(Js.arrotonda(-MARGINE_X * cam.s))
		c.oyi = int(ALTEZZA_SOPRA)
		c.vw = int(ceil((Campo.FIELD_L + 2.0 * MARGINE_X) * cam.s))
		c.vh = int(ALTEZZA_SOPRA + ceil((Campo.FIELD_W + 40.0) * cam.s))
		_x_lo = cam.x - FINESTRA
		_x_hi = cam.x + visibile + FINESTRA
		_ultimo = t
		queue_redraw()
	if cambia or t - _ultimo_cielo >= INTERVALLO or t < _ultimo_cielo:
		_ultimo_cielo = t
		cielo.queue_redraw()
	if con_gpu:
		gpu.aggiorna(cam, g, lv_ora, venue.get("big") == true)
	if lv_ora >= 4:
		led.queue_redraw()
	var r: float = cam.s / _s_disegnata
	scale = Vector2(r, r)   # in tutte e due le direzioni, riancorato al bordo del campo (vedi StratoMondo)
	position = Vector2(int(Js.arrotonda(-MARGINE_X * cam.s)) - cam.cx, int(Js.arrotonda(cam.oyi - r * ALTEZZA_SOPRA)))
	if con_gpu and lv_ora == 1:
		# Stessa trasformazione dei gradini, ma davanti ai tifosi anche nello zoom.
		if _sostegni == null:
			_sostegni = Sostegni.new()
			_sostegni.cam = cam_sc
			gpu.add_child(_sostegni)
		_sostegni.visible = true
		_sostegni.position = position - gpu.position
		_sostegni.scale = scale
		if cambia:
			_sostegni.queue_redraw()
	elif _sostegni != null:
		_sostegni.visible = false


class Sostegni:
	extends Node2D
	var cam: CameraPartita

	func _draw() -> void:
		var centro := Campo.FIELD_L / 2.0
		Tribune.sostegni(Pittore.new(self), cam.syw(0.0) - 3,
			cam.sxw(centro - Tribune.BLEACH_HALF), cam.sxw(centro + Tribune.BLEACH_HALF))


## Il cielo (con le nuvole) dello stadio di oggi.
func disegna_cielo(nodo: CanvasItem) -> void:
	if vista == null or vista.stato == null or vista.look.is_empty():
		return
	_prepara(nodo)
	var t0: int = Time.get_ticks_usec()
	tribune.solo_cielo = true
	tribune.senza_cielo = false
	# lo Stadio d'Oro: stelle e fuochi stanno nel tratto di cielo che si vede ora
	tribune.cielo_x = maxi(0, vista.cam.cx - cam_sc.cx)
	tribune.cielo_w = vista.cam.vw
	tribune.draw_stands(cam_sc.syw(0.0))
	vista.ultimo_disegno_us += Time.get_ticks_usec() - t0


func _prepara(nodo: CanvasItem) -> void:
	var g: StatoPartita = vista.stato
	var s: Scena = scena
	s.p = vista.pittore_strato(nodo)
	s.g = g
	s.pal = vista.look["pal"]
	s.uni = vista.look["uni"]
	s.v = Stadio.venue_now(g)
	s.lv = Stadio.vn_lv(s.v)
	s.wx = int(g.wx)
	s.land = str(s.v.get("land", "IT"))
	s.tick = float(g.tick)
	s.x_lo = _x_lo
	s.x_hi = _x_hi


func _draw() -> void:
	if vista == null or vista.stato == null or vista.look.is_empty():
		return
	_prepara(self)
	var t0: int = Time.get_ticks_usec()
	var y0: int = cam_sc.syw(0.0)
	tribune.solo_cielo = false
	tribune.senza_cielo = true
	var con_gpu: bool = gpu != null and PubblicoGpu.attivo
	pubblico.raccolta = [] if con_gpu else null
	tribune.draw_stands(y0)
	if con_gpu:
		gpu.imposta(scena, pubblico, pubblico.raccolta)
		pubblico.raccolta = null
	elif gpu != null:
		gpu.imposta(scena, pubblico, [])   # disegno diretto: niente tifosi alla GPU
	vista.ultimo_disegno_us += Time.get_ticks_usec() - t0
	redraw_n += 1
	redraw_us += Time.get_ticks_usec() - t0
