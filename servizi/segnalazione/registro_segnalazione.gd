class_name RegistroSegnalazione
extends RefCounted
## «Segnala un problema»: tiene gli ultimi SG_KEEP secondi di partita (istantanee del gioco, un filmato a bassa risoluzione, gli eventi) e ne fa il file JSON
## da mandare a chi sviluppa. PWA: SG, sgTick, sgRecord, sgBuild (20-ui/29-segnala.js). Il formato e' lo stesso (v 2): si legge con
## `node legacy-pwa/tools/segnalazione.js <file>`. Legge la partita e non scrive nulla: non la cambia. Dentro non ci sono dati personali.
## Differenza dalla PWA: scene e replay si riconoscono guardando la sessione a ogni fotogramma (non con chiamate dal loro codice), e le immagini
## si comprimono solo al momento di salvare.

const SG_KEEP: float = 15.0
const SG_HZ: float = 10.0
const SG_FPS: float = 4.0
const SG_FW: int = 320
const SG_SHOT: int = 900
const SG_FPS_CINE: float = 10.0
const SG_FW_CINE: int = 420

var ses: SessioneMotore
## Chi disegna la partita: () -> Image dell'immagine di gioco in questo momento, o null.
var immagine: Callable = Callable()

var buf: Array = []
var film: Array = []   # {w, m, ..., img: Image}
var ev: Array = []
var pl: Dictionary = {}
var wt: float = 0.0
var _next: float = 0.0
var _fnext: float = 0.0
var _mode: String = ""
var _live: bool = false
var _cine: Variant = null
var _cine_esito: bool = false
var _replay: Variant = null


func _init(sessione: SessioneMotore) -> void:
	ses = sessione


## Contratto C4: niente riferimenti alla partita quando finisce.
func chiudi() -> void:
	ses = null
	immagine = Callable()
	azzera()


func azzera() -> void:
	buf.clear()
	film.clear()
	ev.clear()
	pl.clear()
	wt = 0.0
	_next = 0.0
	_fnext = 0.0
	_mode = ""
	_cine = null
	_cine_esito = false
	_replay = null


func vuoto() -> bool:
	return buf.is_empty() and film.is_empty()


static func _r(v: Variant) -> float:
	var x: float = float(v) if (v is float or v is int or v is bool) else 0.0
	return Js.arrotonda(x * 100.0) / 100.0 if is_finite(x) else 0.0


static func _chiave(p: Variant) -> Variant:
	return "%d.%d" % [p.t, p.id] if p != null else null


func _evento(tipo: String, o: Dictionary = {}) -> void:
	var e: Dictionary = {"w": _r(wt), "k": tipo}
	e.merge(o)
	ev.append(e)


## PWA: sgTick(dt). A ogni fotogramma, anche durante salti, tuffi e replay: orologio, cambi di fase, scene, filmato.
func fotogramma(dt: float) -> void:
	if ses == null or ses.sim == null:
		return
	var g: StatoPartita = ses.sim.g
	if not g.in_match:
		_live = false
		return
	if not _live:
		_live = true
		azzera()   # partita nuova: si ricomincia
	if g.paused == true:
		return
	wt += minf(dt, 0.1)
	if g.mode != _mode:
		_evento("fase", {"m": g.mode})
		_mode = g.mode
	_scene()
	var c: Variant = ses.stacco.cine if g.mode == "cine" else null
	var rp: Variant = ses.replay.on
	var scena: bool = c != null or rp != null
	if wt >= _fnext:
		_fnext = maxf(_fnext + 1.0 / (SG_FPS_CINE if scena else SG_FPS), wt)
		var img: Image = _scatta(SG_FW_CINE if scena else SG_FW)
		if img != null:
			var fr: Dictionary = {"w": _r(wt), "m": g.mode, "img": img}
			if c != null:
				fr.merge({"ph": c["phase"], "ct": _r(c["t"]), "q": str(c.get("quality", ""))})
			if rp != null:
				fr["rp"] = str(rp["lab"])
			film.append(fr)
	var vecchio: float = wt - SG_KEEP
	for elenco in [buf, film, ev]:
		while not (elenco as Array).is_empty() and elenco[0]["w"] < vecchio:
			(elenco as Array).pop_front()


## PWA: sgCine, sgCineOut, sgReplay.
func _scene() -> void:
	var c: Variant = ses.stacco.cine
	if c != null and (_cine == null or not is_same(c, _cine)):
		var spec: Dictionary = c["spec"]
		_evento("scena", {"kind": spec.get("kind"), "a": _chiave(spec.get("a")), "d": _chiave(spec.get("d")), "diver": _chiave(spec.get("diver")), "timing": 1 if c["timing"] else 0})
		_cine_esito = false
	_cine = c
	if c != null and c["phase"] == "res" and not _cine_esito:
		_cine_esito = true
		var out: Variant = c.get("out")
		var bonus: Variant = c.get("bonus")
		_evento("esito scena", {"kind": c["spec"].get("kind"), "out": JSON.stringify(_pulito(out)) if (out is Dictionary or out is Array) else str(out), "bonus": bonus})
	var rp: Variant = ses.replay.on
	if rp != null and (_replay == null or not is_same(rp, _replay)):
		_evento("replay", {"lab": str(rp["lab"])})
	_replay = rp


## I giocatori dentro un esito diventano la loro chiave: il file resta leggibile.
func _pulito(v: Variant) -> Variant:
	if v is GiocatoreSim:
		return _chiave(v)
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[str(k)] = _pulito(v[k])
		return d
	if v is Array:
		return (v as Array).map(_pulito)
	return null if v is Object or v is Callable else v


## PWA: sgRecord(step). A ogni passo del motore: lo stato di tutti.
func passo(_step: float) -> void:
	if ses == null or ses.sim == null:
		return
	var g: StatoPartita = ses.sim.g
	if not _live or g.paused == true or wt + 1e-8 < _next:
		return
	_next = maxf(_next + 1.0 / SG_HZ, wt)
	var tutti: Array = []
	tutti.append_array(ses.sim.t[0])
	tutti.append_array(ses.sim.t[1])
	for p in tutti:
		var k: String = _chiave(p)
		if pl.has(k):
			continue
		# le avversarie hanno nome intero e genere nella loro rosa (ro): si leggono da li'
		var ro: Variant = p.ro if p.t != 0 else null
		var intero: String = _campo(ro, "full", p.full)
		pl[k] = {"t": p.t, "n": p.name if p.name != "" else p.label, "full": intero if intero != "" else p.name, "pos": p.pos, "role": p.role,
			"age": p.age, "f": 1 if Js.vero(_campo(ro, "f", p.f)) else 0, "s": p.s.duplicate()}
	var f: Variant = g.flight
	var volo: Variant = null
	if f != null:
		volo = {"k": f.get("kind"), "hi": 1 if Js.vero(f.get("high")) else 0, "s": [_r(f.get("sx")), _r(f.get("sy"))], "e": [_r(f.get("tx")), _r(f.get("ty"))],
			"th": _chiave(f.get("thrower")), "to": _chiave(f.get("intended")), "p": _r(float(f.get("t", 0.0)) / float(f["T"])) if Js.vero(f.get("T")) else 0.0}
	var pb: Array = [null, null]
	for i in mini(2, g.pb.size()):
		var s: Variant = g.pb[i]
		if s != null:
			pb[i] = {"id": s.get("id"), "ph": s.get("phase"), "sg": s.get("stage"), "pr": 1 if Js.vero(s.get("prep")) else 0}
	var giocatori: Array = []
	for p in tutti:
		var ruolo: Variant = ""
		var s: Variant = g.pb[p.t] if g.pb.size() > p.t else null
		if s != null and s.get("role") != null:
			var ruoli: Variant = s["role"]
			if ruoli is Dictionary:
				ruolo = ruoli.get(p.id, ruoli.get(str(p.id), ""))
			elif ruoli is Array and p.id < (ruoli as Array).size():
				ruolo = ruoli[p.id]
		giocatori.append([_chiave(p), _r(p.x), _r(p.y), _r(p.vx), _r(p.vy), 1 if p.dv != null else 0, _chiave(p.mark), ruolo if Js.vero(ruolo) else ""])
	buf.append({
		"w": _r(wt), "m": g.mode, "pt": g.point_no, "sc": g.score.duplicate(), "po": g.poss, "st": _r(g.stall_t), "h": _chiave(g.holder),
		"c": _chiave(g.ctrl) if g.ctrl is GiocatoreSim else g.ctrl,
		"d": [_r(g.disc["x"]), _r(g.disc["y"]), _r(g.disc["z"])], "f": volo,
		"pull": 1 if g.pull != null else 0, "wk": 1 if g.walk != null else 0, "pb": pb, "p": giocatori})


static func _campo(d: Variant, chiave: String, altrimenti: Variant) -> Variant:
	if d is Dictionary and d.get(chiave) != null:
		return d[chiave]
	return altrimenti


## PWA: sgImg(wd, q). L'immagine di gioco rimpicciolita (la compressione si fa solo quando si salva).
func _scatta(larghezza: int) -> Image:
	if not immagine.is_valid():
		return null
	var img: Image = immagine.call()
	if img == null or img.is_empty():
		return null
	if img.get_width() > larghezza:
		img.resize(larghezza, maxi(1, roundi(img.get_height() * float(larghezza) / img.get_width())), Image.INTERPOLATE_BILINEAR)
	return img


static func _jpg(img: Image, q: float) -> String:
	var c: Image = img.duplicate()
	c.convert(Image.FORMAT_RGB8)
	return "data:image/jpeg;base64," + Marshalls.raw_to_base64(c.save_jpg_to_buffer(q))


## PWA: sgBuild(). `contesto`: {build, schermo: [w, h], modo, lega, serie}, le cose che sa solo l'app.
func componi(contesto: Dictionary) -> Dictionary:
	var g: StatoPartita = ses.sim.g
	var ora: Dictionary = Time.get_datetime_dict_from_system()
	var fine: Array = []
	for f in film:
		var o: Dictionary = (f as Dictionary).duplicate()
		o["img"] = _jpg(o["img"], 0.6)
		fine.append(o)
	var foto: Image = _scatta(SG_SHOT)
	return {"app": "ultimate-frisbee", "kind": "segnalazione", "v": 2, "quando": Time.get_datetime_string_from_system(true) + "Z",
		"ora": "%d/%d/%d, %02d:%02d:%02d" % [ora["day"], ora["month"], ora["year"], ora["hour"], ora["minute"], ora["second"]],
		"build": contesto.get("build", ""), "schermo": contesto.get("schermo", [0, 0]), "campo": {"L": Campo.FIELD_L, "W": Campo.FIELD_W, "EZ": Campo.EZ}, "fine": _r(wt),
		"partita": {"label": _testo(g.match_label), "mia": _testo(g.my_name), "avv": _testo(g.opp_name), "target": g.target, "score": g.score.duplicate(), "meta": g.point_no,
			"poss": g.poss, "mode": g.mode, "sch": g.sch.duplicate(), "opp": g.opp.duplicate(), "lvl": g.lvl.duplicate(), "oppPlus": g.opp_plus, "dir": g.dir.duplicate(),
			"wind": g.wind.duplicate(), "wx": g.wx if g.wx != 0.0 else null, "def": g.opt.get("def"), "cine": g.opt.get("cine"),
			"modo": contesto.get("modo", "fuori carriera"), "lega": contesto.get("lega"), "serie": contesto.get("serie")},
		"giocatori": pl, "fr": buf, "ev": ev, "film": fine, "foto": _jpg(foto, 0.75) if foto != null else null}


static func _testo(v: Variant) -> String:
	return str(v) if Js.vero(v) else ""


static func nome_file() -> String:
	var d: Dictionary = Time.get_datetime_dict_from_system()
	return "segnalazione-%d%02d%02d-%02d%02d.json" % [d["year"], d["month"], d["day"], d["hour"], d["minute"]]


## PWA: sgSave(). Scrive il file e apre «Condividi». Ritorna il messaggio per il giocatore.
var ultimo_file: String = ""


func salva(contesto: Dictionary) -> String:
	ultimo_file = ""
	if vuoto():
		return "Niente da salvare: gioca qualche secondo e riprova."
	var percorso: String = Condivisione.prepara(nome_file())
	var f: FileAccess = FileAccess.open(percorso, FileAccess.WRITE)
	if f == null:
		return "Salvataggio non riuscito su questo dispositivo."
	var scritto: bool = f.store_string(JSON.stringify(componi(contesto), "", false))
	f.flush()
	var esito: Error = f.get_error()
	f.close()
	if not scritto or esito != OK:
		return "Salvataggio non riuscito su questo dispositivo."
	if OS.get_name() == "iOS":
		ultimo_file = percorso
		return "Segnalazione pronta. Copia il testo e invialo insieme alla descrizione."
	var r: Dictionary = Condivisione.condividi(percorso, "Segnalazione Ultimate Frisbee")
	if r["condiviso"]:
		return "File pronto: mandalo in chat con due righe su cosa è successo."
	if r["errore"] != "":
		return "Salvataggio non riuscito su questo dispositivo."
	return "Su questo dispositivo la condivisione non è disponibile. File salvato in: %s" % r["percorso"]
