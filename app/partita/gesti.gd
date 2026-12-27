class_name GestiPartita
extends RefCounted
## I gesti di chi gioca sul campo, trasformati in comandi della sessione (con le coordinate in metri). PWA: i gestori pointerdown, pointermove,
## pointerup e pointercancel del campo, slMove, slDist, syncAimPoint, fingerAdd, il doppio tocco (20-ui/05-input-impostazioni.js), aimUp
## (06-diagnostica-mira.js) e la pressione lunga di frame(). Le soglie sono in pixel logici come i pixel CSS della PWA.

const SL_DEAD: float = 14.0                      # px: sotto questa lunghezza non c'e' direzione e il rilascio annulla
const SL_SENS: Array = [1.3, 1.14, 1.0, 0.86]    # sensibilita' (Impostazioni)
const CH_MAX: float = 55.0                       # metri del lancio massimo
const CH_D1: float = 20.0
const HAM_WIN: float = 0.35
const PID_TASTI: int = 9001                      # PWA: VIN.pid, il «dito» della tastiera e del controller
## PWA: CH_SPEEDS (velocita' iniziale, m/s, fino a 20 m) e CH_SLOWS (rallentamento oltre i 20 m: [a 20 m, a 55 m] come frazione dell'iniziale).
const CH_SPEEDS: Array = [14.0, 18.0, 23.0, 28.0]
const CH_SLOWS: Array = [[1.0, 0.93], [0.92, 0.72], [0.64, 0.1], [0.52, 0.07]]

var ses: SessioneMotore
var cam: CameraPartita
var sensibilita: int = 2      # SETT.ds
var velocita_carica: int = 2  # SETT.ci
var rallentamento: int = 1    # SETT.cs
var altezza_logica: float = 390.0   # CH della PWA
var scala_buffer: float = 0.5       # pixel del buffer per pixel logico (DPR/PXS)
var drag: Variant = null
var ddrag: Variant = null
## Una scena può ricevere la mira del gesto normale con il tempo di gioco fermo.
var lancio_scena: Callable
var tempo_scena: float = 0.0
var scatti: Dictionary = {}
var aim_pid: int = -1
var ham_t: float = -9.0
var tk_pid: int = -1   # superpoteri: il dito che guida il disco del telecinetico


func _init(sessione: SessioneMotore, camera: CameraPartita) -> void:
	ses = sessione
	cam = camera


func _g() -> StatoPartita:
	return ses.sim.g


## Il gesto in corso si dimentica (ganci.azzera_input, pausa, timeout).
func avvia_scatto(id: int) -> void:
	scatti[id] = true
	ses.comando("tieni", [true])


func occupato() -> bool:
	return drag != null or ddrag != null or tk_pid >= 0 or not scatti.is_empty() or _g().hold


func azzera() -> void:
	if not scatti.is_empty():
		scatti.clear()
		ses.comando("tieni", [false])
	drag = null
	ddrag = null
	aim_pid = -1
	tk_pid = -1


func tempo_mira() -> float:
	return float(_g().tick) + tempo_scena


## PWA: tkOk(). Il telecinetico e' trasformato e il tuo disco e' in volo: il dito sul campo indica dove guidarlo.
func tk_ok() -> bool:
	var g: StatoPartita = _g()
	return g.hero_on and not g.auto and g.mode == "play" and g.flight != null and int(g.flight["team"]) == 0 and g.pull == null and ses.sim.eroi.hero_on(ses.sim.eroi.hero_of(0, "tele"), "tele")


func _tele(pos: Vector2) -> void:
	var w: Vector2 = _world(pos)
	ses.comando("tele", [w.x, w.y])


func _buf(pos: Vector2) -> Vector2:
	return pos * scala_buffer


func _world(pos: Vector2) -> Vector2:
	var b: Vector2 = _buf(pos)
	return cam.to_world(b.x, b.y)


## PWA: slFull, slDist(len).
func sl_full() -> float:
	return 0.34 * altezza_logica * SL_SENS[sensibilita]


func sl_dist(l: float) -> float:
	var u: float = clampf((l - SL_DEAD) / (sl_full() - SL_DEAD), 0.0, 1.0)
	return 3.5 + (CH_MAX - 3.5) * (0.45 * u + 0.55 * u * u)


## PWA: pointerdown sul campo.
func giu(id: int, pos: Vector2, centro_leva: Variant = null) -> void:
	var g: StatoPartita = _g()
	if tk_ok():
		if tk_pid >= 0 and tk_pid != id:
			return
		tk_pid = id
		_tele(pos)
		return
	if ses.replay.on != null:
		ses.comando("salta_replay")   # un tocco salta il replay
		return
	if g.mode == "cine":
		ses.comando("stacco_tocco")
		return
	if g.mode == "ready":
		ses.comando("pull")   # pull a tempo: ogni tocco ferma un indicatore
		return
	if ses.comando("tuffo"):   # difesa automatica: durante il rallentatore basta toccare
		return
	if g.mode != "play" or g.freeze > 0.0 or g.zoom_hold == true or g.walk != null:
		return
	var sprint_now: bool = g.flight != null and Js.vero(g.flight.get("sparo")) and g.sprint != null and g.pull == null
	if sprint_now:
		avvia_scatto(id)   # sparo in volo: tieni premuto per far scattare il tuo corridore
	var in_dif: bool = ses.comandi.in_defense()
	if in_dif and not g.auto and not ses.sim.defman():
		return
	if in_dif and not g.auto:   # difesa manuale: il dito guida il difensore cerchiato
		if g.opt.get("difesa_eventi", false) and centro_leva == null:
			# Il campo seleziona soltanto, anche con la leva già premuta.
			var punto := _world(pos)
			ses.comando("prendi", [punto.x, punto.y])
			return
		if ddrag == null:
			var origine: Vector2 = centro_leva if centro_leva != null else pos
			ddrag = {"o": origine, "f": pos, "pid": id, "t0": float(g.tick), "mv": false}
			if centro_leva != null:
				ddrag["leva"] = true
				muovi(id, pos)
		return
	if sprint_now:
		return
	if drag != null and id != aim_pid:   # un altro dito mentre si mira: lancio alto
		_finger_add(id)
		return
	var h: GiocatoreSim = g.holder
	if h != null and h.t == 0 and g.flight == null and drag == null:
		aim_pid = id
		drag = {"o": pos, "f": pos, "s": tempo_mira(), "d": 0.0, "dir_ok": false, "ang": 0.0, "was": false, "iso": false, "multi": false, "sl": true,
			"tw": _world(pos), "pids": {id: true}, "x": cam.sxw(h.x), "y": cam.syw(h.y), "btn": "throw"}
		ses.comando("alto", [0])
		if float(g.tick) - ham_t < HAM_WIN:   # doppio tocco: il secondo tocco, tenuto premuto, e' un lancio alto
			ham_t = -9.0
			drag["multi"] = true
			drag["iso"] = true
			drag["btn"] = "hammer"
			ses.comando("alto", [1])
			_segnala_lancio_alto()


## PWA: fingerAdd(id). Un secondo dito sul campo durante la mira: lancio alto (il tipo non scende mai).
func _finger_add(id: int) -> void:
	drag["pids"][id] = true
	drag["multi"] = true
	var st: int = 1 if drag["pids"].size() >= 2 else 0
	var g: StatoPartita = _g()
	if st > (int(g.high) if (g.high is int or g.high is float) else (1 if g.high == true else 0)):
		ses.comando("alto", [st])
		drag["btn"] = "hammer"
		_segnala_lancio_alto()


## Solo app: quando il lancio alto si arma (doppio tocco o secondo dito) una breve vibrazione e un clic dicono che e' scattato, senza guardare lo schermo.
## Non cambia il motore: sono solo ganci verso vibrazione e audio, come i «tick» dei tocchi sul campo.
func _segnala_lancio_alto() -> void:
	ses.sim.ganci.emetti("vibe", [10])
	ses.sim.ganci.emetti("sfx", ["ui"])


## PWA: pointermove.
func muovi(id: int, pos: Vector2) -> void:
	if id == tk_pid:
		if tk_ok():
			_tele(pos)
		else:
			tk_pid = -1
			ses.comando("tele", [null])
		return
	if ddrag != null and id == ddrag["pid"]:
		ddrag["f"] = pos
		var v: Vector2 = pos - ddrag["o"]
		var l: float = v.length()
		var soglia: float = 6.0 if ddrag.get("leva", false) else 12.0
		if l > soglia:
			ddrag["mv"] = true
			ses.comando("dir_difesa", [v.x / l, v.y / l])
		elif ddrag["mv"]:
			ses.comando("dir_difesa", [null])
		return
	if id != aim_pid or drag == null:
		return
	var vv: Vector2 = pos - drag["o"]   # slMove
	var ln: float = vv.length()
	drag["f"] = pos
	if ln >= SL_DEAD:
		drag["dir_ok"] = true
		drag["was"] = true
		drag["ang"] = atan2(-vv.y, -vv.x)
		drag["d"] = sl_dist(ln)
	else:
		drag["dir_ok"] = false
		drag["d"] = 0.0


## PWA: pointerup (e aimUp).
func su(id: int, pos: Vector2) -> void:
	var g: StatoPartita = _g()
	if id == tk_pid:
		tk_pid = -1
		ses.comando("tele", [null])
		return
	if drag != null and id != aim_pid:
		drag["pids"].erase(id)
	if scatti.erase(id) and scatti.is_empty():
		ses.comando("tieni", [false])
	if ddrag != null and id == ddrag["pid"]:
		if not ddrag.get("leva", false) and not ddrag["mv"] and float(g.tick) - ddrag["t0"] < 0.35:
			var w: Vector2 = _world(pos)
			ses.comando("prendi", [w.x, w.y])
		ddrag = null
		ses.comando("dir_difesa", [null])
		return
	if id == aim_pid and drag != null:
		sync_aim_point()
		var d: Dictionary = drag
		var w2: Vector2 = cam.to_world(d["x"], d["y"])
		var exq: float = 1.18 if d["sl"] and tempo_mira() - d["s"] < 0.22 else 1.0   # lancio affrettato: solo trascinando
		var tap_w: Variant = null
		if d["sl"] and not d["was"] and not d["iso"] and not d["multi"] and tempo_mira() - d["s"] < 0.35:
			tap_w = [d["tw"].x, d["tw"].y]
		drag = null
		aim_pid = -1
		if lancio_scena.is_valid():
			lancio_scena.call(w2, d["dir_ok"])
			ses.comando("alto", [false])
			return
		var esito: String = ses.comando("rilascia", [w2.x, w2.y, d["dir_ok"], exq, tap_w])
		if esito == "doppio":
			ham_t = float(g.tick)   # tocco sul campo libero: arma il doppio tocco del lancio alto


## PWA: pointercancel.
func annulla(id: int) -> void:
	if id == tk_pid:
		tk_pid = -1
		ses.comando("tele", [null])
		return
	if drag != null and id != aim_pid:
		drag["pids"].erase(id)
	if ddrag != null and id == ddrag["pid"]:
		ddrag = null
		ses.comando("dir_difesa", [null])
	if scatti.erase(id) and scatti.is_empty():
		ses.comando("tieni", [false])
	if id == aim_pid and drag != null:
		drag = null
		aim_pid = -1
		ses.comando("alto", [false])


## L'app si interrompe (tendina delle notifiche, Centro di controllo, altra app) con le dita sullo schermo: il sistema puo' non mandare mai il loro rilascio
## (iOS le dimentica e basta). Ogni gesto in corso si annulla come farebbe un tocco annullato: niente lancio, leva e scatto lasciati.
func annulla_tutti() -> void:
	var dita: Array = scatti.keys()
	if drag != null:
		dita.append(aim_pid)
	if ddrag != null:
		dita.append(ddrag["pid"])
	if tk_pid >= 0:
		dita.append(tk_pid)
	for id: int in dita:
		annulla(id)


## Su iOS un tocco che il sistema si riprende (la tendina, un gesto dal bordo) arriva come un normale rilascio nel punto (-1, -1), senza `canceled`:
## senza questo controllo tirare giu' la tendina mentre si mira lancerebbe il disco. Un dito vero non si alza mai fuori dall'angolo dello schermo.
static func segna_annullato(t: InputEventScreenTouch) -> void:
	if not t.pressed and t.position.x < 0.0 and t.position.y < 0.0:
		t.canceled = true


## PWA: chargeDist(t, st). Metri caricati dopo `t` secondi tenendo premuto un tasto: alla velocita' iniziale fino a 20 m, poi sempre piu' piano fino a 55 m.
static func distanza_carica(t: float, ci: int, cs: int) -> float:
	var v1: float = CH_SPEEDS[ci]
	var v2: float = v1 * CH_SLOWS[cs][0]
	var v3: float = v1 * CH_SLOWS[cs][1]
	var t1: float = CH_D1 / v1
	if t <= t1:
		return v1 * maxf(0.0, t)
	var k: float = (v2 - v3) / (CH_MAX - CH_D1)
	if k < 1e-6:
		return minf(CH_MAX, CH_D1 + v2 * (t - t1))
	return minf(CH_MAX, CH_D1 + (v2 / k) * (1.0 - exp(-k * (t - t1))))


## PWA: timeTo(d). Secondi per caricare `d` metri; -1 se non bastano 9 secondi.
static func tempo_carica(d: float, ci: int, cs: int) -> float:
	var t: float = 0.0
	while t < 9.0:
		if distanza_carica(t, ci, cs) >= d - 0.01:
			return t
		t += 0.01
	return -1.0


## PWA: aimDown dei pulsanti, in attacco: comincia la carica a pressione (tastiera e controller). false se adesso non si puo' lanciare.
func carica_giu(alto: bool) -> bool:
	var g: StatoPartita = _g()
	var h: GiocatoreSim = g.holder
	if g.mode != "play" or g.freeze > 0.0 or g.zoom_hold == true or g.walk != null or g.flight != null or h == null or h.t != 0 or drag != null:
		return false
	aim_pid = PID_TASTI
	drag = {"o": Vector2.ZERO, "f": Vector2.ZERO, "s": tempo_mira(), "d": 0.0, "dir_ok": false, "ang": 0.0, "was": false, "iso": false, "multi": false, "sl": false,
		"tw": Vector2.ZERO, "pids": {}, "x": cam.sxw(h.x), "y": cam.syw(h.y), "btn": "hammer" if alto else "throw"}
	ses.comando("alto", [alto])
	return true


## PWA: aimMove per tastiera e controller: la direzione (radianti del campo) o null. Non si inverte, al contrario del trascinamento.
func carica_direzione(angolo: Variant) -> void:
	if drag == null or aim_pid != PID_TASTI:
		return
	drag["dir_ok"] = angolo != null
	if angolo != null:
		drag["ang"] = float(angolo)
	sync_aim_point()


## L'annullamento (Esc) della carica in corso.
func carica_annulla() -> void:
	if drag == null or aim_pid != PID_TASTI:
		return
	drag = null
	aim_pid = -1
	ses.comando("alto", [false])


## PWA: syncAimPoint(). Il punto mirato sul campo, agganciato ai pixel del buffer (la camera lo segue).
func sync_aim_point() -> void:
	var g: StatoPartita = _g()
	var h: GiocatoreSim = g.holder
	if drag == null or h == null:
		return
	if not drag["sl"]:
		drag["d"] = distanza_carica(tempo_mira() - drag["s"], velocita_carica, rallentamento)
	var d: float = drag["d"]
	_soglie(d)
	if drag["dir_ok"]:
		var wx: float = h.x + cos(drag["ang"]) * d
		var wy: float = h.y + sin(drag["ang"]) * d
		drag["x"] = cam.sxw(wx)
		drag["y"] = cam.syw(wy)
		drag["wx"] = wx
		drag["wy"] = wy
	else:
		drag["x"] = cam.sxw(h.x)
		drag["y"] = cam.syw(h.y)


## PWA: i due scatti della carica (in syncAimPoint): a 20 m rallenta, da SPARO_D e' uno sparo. Trascinando si puo' tornare indietro: risuonano di nuovo.
func _soglie(d: float) -> void:
	if drag["sl"]:
		if d < CH_D1 - 1.5:
			drag["p20"] = false
		if d < Campo.SPARO_D - 1.5:
			drag["p30"] = false
	if d >= Campo.SPARO_D and not drag.get("p30", false):
		drag["p30"] = true
		drag["p20"] = true
		ses.sim.ganci.emetti("vibe", [14])
		ses.sim.ganci.emetti("sfx", ["tick", 2])
	elif d >= CH_D1 and not drag.get("p20", false):
		drag["p20"] = true
		ses.sim.ganci.emetti("vibe", [7])
		ses.sim.ganci.emetti("sfx", ["tick", 1])


## La fase 2 del fotogramma: pressione lunga su un compagno = isolamento.
func fase2() -> void:
	var g: StatoPartita = _g()
	if drag != null and drag["sl"] and not drag["was"] and not drag["iso"] and float(g.tick) - drag["s"] > 0.5:
		drag["iso"] = true
		ses.comando("chiamata", [drag["tw"].x, drag["tw"].y, true])


## Il punto mirato per la chiamata dei compagni (syncCall): null se non si sta mirando.
func mira() -> Variant:
	if drag == null:
		return null
	sync_aim_point()
	var w: Vector2 = cam.to_world(drag["x"], drag["y"])
	return [w.x, w.y]


## Per la camera e il disegno: {wx, wy} del punto mirato con una direzione, o null.
func mira_camera() -> Variant:
	if drag == null or not drag["dir_ok"] or not drag.has("wx"):
		return null
	return {"wx": drag["wx"], "wy": drag["wy"]}
