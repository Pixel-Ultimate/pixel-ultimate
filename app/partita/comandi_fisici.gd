class_name ComandiFisici
extends RefCounted
## PWA: 20-ui/07-tastiera-controller.js. Tastiera e controller fanno le stesse cose dei gesti sul campo:
## - frecce o WASD (stick o croce) = direzione, agganciata al compagno piu' vicino a quella direzione e seguito mentre corre;
## - Spazio o J (A, RT, RB) = lancio: si tiene premuto per caricare, si rilascia per tirare; in difesa handblock; durante uno sparo scatto; nello stacco tocco;
## - Maiusc o K (X, B) = lancio alto (Hammer); in difesa tuffo;
## - E = chiama il taglio, Q = isolamento (in difesa cambia difensore, anche Tab), C = clear, F = anticipo o contenimento; Invio (Y) in difesa salta il possesso;
## - Esc annulla il lancio che si sta caricando; Esc o P mettono e tolgono la pausa. LB: cambia difensore o chiama il taglio.

const MAG_CONE: float = 0.56   # 32 gradi: entro questo angolo la direzione si aggancia a un compagno
const SOGLIA_STICK: float = 0.45
const TASTI_DIR: Dictionary = {KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT,
	KEY_W: Vector2.UP, KEY_S: Vector2.DOWN, KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT}
const TASTI_LANCIO: Array = [KEY_SPACE, KEY_J]
const TASTI_ALTO: Array = [KEY_SHIFT, KEY_K]
const TASTI_SINGOLI: Array = [KEY_E, KEY_Q, KEY_C, KEY_F, KEY_TAB, KEY_ENTER, KEY_KP_ENTER]

var ses: SessioneMotore
var gesti: GestiPartita
## true se una finestra (pausa, cambi, schemi, fine...) o una spiegazione e' aperta: i comandi di gioco non valgono.
var finestra_aperta: Callable = func() -> bool: return false
## Mette la pausa o la toglie se e' quella aperta; restituisce true se ha fatto qualcosa.
var pausa: Callable = func() -> bool: return false

var _tenuti: Dictionary = {}        # i tasti di direzione premuti
var _tasti_lancio: Dictionary = {}  # codice -> true se e' un lancio alto
var _pad: Dictionary = {"th": false, "hm": false, "ang": null, "y": false, "lb": false}
var _th: bool = false
var _hm: bool = false
var _viva: bool = false             # una carica avviata da qui
var _scatto: bool = false
var _ultimo_ang: Variant = null
var _ultimo_t: float = 0.0
var _dispositivo: int = -1
var _guidava: bool = false          # difesa manuale guidata da tastiera o stick


func _init(sessione: SessioneMotore, g: GestiPartita) -> void:
	ses = sessione
	gesti = g
	_aggiorna_dispositivo()
	Input.joy_connection_changed.connect(_aggiorna_dispositivo)


func _aggiorna_dispositivo(_id: int = -1, _connesso: bool = false) -> void:
	var collegati: Array = Input.get_connected_joypads()
	_dispositivo = -1 if collegati.is_empty() else int(collegati[0])


func _g() -> StatoPartita:
	return ses.sim.g


## PWA: kbOn().
func attivi() -> bool:
	var g: StatoPartita = _g()
	return (g.in_match or g.drill != null) and not g.scheme_open and (g.mode == "play" or g.mode == "ready" or g.mode == "cine")


## La direzione premuta, in radianti del campo (lo schermo e il campo hanno gli stessi assi), o null.
func angolo() -> Variant:
	var v: Vector2 = Vector2.ZERO
	for c in _tenuti:
		v += TASTI_DIR[c]
	if v != Vector2.ZERO:
		return atan2(v.y, v.x)
	return _pad["ang"]


static func _differenza(a: float, b: float) -> float:
	return absf(atan2(sin(a - b), cos(a - b)))


## Il compagno verso cui punta `a`, entro `cono`; null se non ce n'e'.
func _verso(a: float, cono: float) -> GiocatoreSim:
	var h: GiocatoreSim = _g().holder
	var scelto: GiocatoreSim = null
	var migliore: float = 9.0
	for q in ses.sim.t[0]:
		if q == h:
			continue
		var dx: float = q.x - h.x
		var dy: float = q.y - h.y
		var d: float = MathJs.hypot(dx, dy)
		if d < 4.0:
			continue
		var df: float = _differenza(atan2(dy, dx), a)
		var punti: float = df + d * 0.002
		if df < cono and punti < migliore:
			migliore = punti
			scelto = q
	return scelto


## PWA: vinAngle(). La direzione agganciata al compagno.
func angolo_agganciato() -> Variant:
	var a: Variant = angolo()
	var g: StatoPartita = _g()
	var h: GiocatoreSim = g.holder
	if a == null or h == null or h.t != 0 or g.mode != "play" or g.flight != null or gesti.lancio_scena.is_valid():
		return a
	var q: GiocatoreSim = _verso(a, MAG_CONE)
	return a if q == null else atan2(q.y - h.y, q.x - h.x)


## PWA: vinPushDir().
func _spingi_direzione() -> void:
	if not _viva or gesti.aim_pid != GestiPartita.PID_TASTI:
		return
	var a: Variant = angolo_agganciato()
	var tick: float = gesti.tempo_mira()
	if a != null:
		_ultimo_ang = a
		_ultimo_t = tick
	elif _ultimo_ang != null and tick - _ultimo_t < 0.16:
		a = _ultimo_ang   # freccia e Spazio rilasciati quasi insieme: il lancio non si annulla
	gesti.carica_direzione(a)


## PWA: vinDown(hm).
func _premuto(alto: bool) -> void:
	if not attivi() or finestra_aperta.call():
		return
	var g: StatoPartita = _g()
	if g.mode == "cine":
		ses.comando("stacco_tocco")
		return
	if g.flight != null and Js.vero(g.flight.get("sparo")) and g.sprint != null and g.pull == null:
		ses.comando("tieni", [true])   # sparo in volo: tenere premuto = scatto
		_scatto = true
		return
	if ses.comandi.in_defense():
		ses.comando("pulsante_difesa", [alto])
		return
	if g.mode == "ready":
		if not alto:
			ses.comando("pull")
		return
	_viva = gesti.carica_giu(alto)
	_ultimo_ang = null
	_spingi_direzione()


## PWA: vinUp().
func _rilasciato() -> void:
	if _scatto:
		_scatto = false
		ses.comando("tieni", [false])
		return
	if _viva:
		_spingi_direzione()
		_viva = false
		gesti.su(GestiPartita.PID_TASTI, Vector2.ZERO)


## PWA: vinSync(). Un comando e' premuto se lo e' da una delle due fonti.
func _allinea() -> void:
	var th: bool = _pad["th"] or _tasti_lancio.values().has(false)
	var hm: bool = _pad["hm"] or _tasti_lancio.values().has(true)
	if th != _th:
		_th = th
		if th:
			_premuto(false)
		else:
			_rilasciato()
	if hm != _hm:
		_hm = hm
		if hm:
			_premuto(true)
		else:
			_rilasciato()
	_spingi_direzione()


## PWA: kbAction(c) e lo skip di Invio. true se il tasto ha fatto qualcosa.
func _singolo(codice: Key) -> bool:
	if gesti.lancio_scena.is_valid():
		return false
	var g: StatoPartita = _g()
	if g.mode != "play":
		return false
	if ses.comandi.in_defense():
		match codice:
			KEY_ENTER, KEY_KP_ENTER:
				ses.comando("salta_difesa")
			KEY_Q, KEY_TAB:
				ses.comando("cambia_difensore")
			KEY_F:
				ses.comando("marcatura")
			_:
				return false
		return true
	var h: GiocatoreSim = g.holder
	if h == null or h.t != 0 or g.flight != null:
		return false
	if codice == KEY_C:
		ses.comando("chiamata", [h.x, h.y - 1.4, false])
		return true
	if codice == KEY_E or codice == KEY_Q:
		_chiama(codice == KEY_Q)
		return true
	return false


## PWA: vinMate() e quickCall sul compagno a cui punta la direzione.
func _chiama(lunga: bool) -> void:
	if gesti.lancio_scena.is_valid():
		return
	var a: Variant = angolo()
	var h: GiocatoreSim = _g().holder
	if a == null or h == null or h.t != 0:
		return
	var q: GiocatoreSim = _verso(a, 0.7)
	if q != null:
		ses.comando("chiamata", [q.x, q.y - 1.4, lunga])


## Un evento della tastiera. true se era un comando di gioco (l'interfaccia non deve usarlo anche lei).
func tasto(e: InputEventKey) -> bool:
	var codice: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	if not e.pressed:
		if _tenuti.erase(codice) or _tasti_lancio.erase(codice):
			_allinea()
			return attivi()
		return false
	if e.ctrl_pressed or e.meta_pressed or e.alt_pressed:
		return false
	if codice == KEY_ESCAPE and _viva and attivi():
		_viva = false
		gesti.carica_annulla()
		return true
	if (codice == KEY_ESCAPE or codice == KEY_P) and not e.echo:
		return pausa.call()
	if finestra_aperta.call() or not attivi():
		return false
	if codice in TASTI_SINGOLI and (not (codice == KEY_ENTER or codice == KEY_KP_ENTER) or ses.comandi.in_defense()):
		if not e.echo:
			_singolo(codice)
		return true
	var direzione: bool = TASTI_DIR.has(codice)
	if not direzione and not (codice in TASTI_LANCIO) and not (codice in TASTI_ALTO):
		return false
	if not e.echo:
		if direzione:
			_tenuti[codice] = true
		else:
			_tasti_lancio[codice] = codice in TASTI_ALTO
		_allinea()
	return true


## Lo stato del primo controller collegato: {stick (Vector2), lancio, alto, y, lb}; vuoto senza controller.
func leggi_controller() -> Dictionary:
	if _dispositivo < 0:
		return {}
	var d: int = _dispositivo
	var v: Vector2 = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT):
		v.x = -1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT):
		v.x = 1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP):
		v.y = -1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN):
		v.y = 1.0
	return {"stick": v,
		"lancio": Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5,
		"alto": Input.is_joy_button_pressed(d, JOY_BUTTON_X) or Input.is_joy_button_pressed(d, JOY_BUTTON_B),
		"y": Input.is_joy_button_pressed(d, JOY_BUTTON_Y),
		"lb": Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER)}


## PWA: padPoll().
func controller(stato: Dictionary) -> void:
	var acceso: bool = not stato.is_empty() and attivi() and _g().paused != true and not finestra_aperta.call()
	var v: Vector2 = stato.get("stick", Vector2.ZERO)
	_pad["ang"] = atan2(v.y, v.x) if acceso and v.length() > SOGLIA_STICK else null
	_pad["th"] = acceso and bool(stato.get("lancio", false))
	_pad["hm"] = acceso and bool(stato.get("alto", false))
	var y: bool = bool(stato.get("y", false))
	var lb: bool = bool(stato.get("lb", false))
	if acceso and y and not _pad["y"] and ses.comandi.in_defense():
		ses.comando("salta_difesa")
	if acceso and lb and not _pad["lb"]:
		if ses.comandi.in_defense():
			ses.comando("cambia_difensore")
		else:
			_chiama(false)
	_pad["y"] = y
	_pad["lb"] = lb
	_allinea()


## PWA: le righe di frame() prima della simulazione (padPoll, vinPushDir, guida del difensore).
func fotogramma(stato_controller: Dictionary) -> void:
	controller(stato_controller)
	var g: StatoPartita = _g()
	if gesti.ddrag == null and ses.comandi.in_defense() and ses.sim.defman() and not g.auto:
		var a: Variant = angolo()
		if a != null:
			ses.comando("dir_difesa", [cos(a), sin(a)])
			_guidava = true
		elif _guidava:
			ses.comando("dir_difesa", [null])
			_guidava = false


## PWA: clearMatchInput(), la parte di tastiera e controller: pausa e perdita del fuoco. Il lancio in carica si butta, non parte.
func azzera() -> void:
	gesti.carica_annulla()
	if _scatto:
		ses.comando("tieni", [false])
	dimentica()


## Solo lo stato dei tasti, senza comandi: per il gancio azzera_input, che arriva mentre il motore sta gia' eseguendo un comando.
func dimentica() -> void:
	_tenuti.clear()
	_tasti_lancio.clear()
	_pad = {"th": false, "hm": false, "ang": null, "y": false, "lb": false}
	_viva = false
	_scatto = false
	_th = false
	_hm = false
