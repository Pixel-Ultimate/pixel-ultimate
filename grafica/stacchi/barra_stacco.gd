class_name BarraStacco
extends Node2D
## Durante la mira la traccia e la linguetta restano sullo schermo. Il cursore
## segue la stessa posizione che Stacco.tocco legge, anche quando il fondale è fermo.

var cursore: Node2D = Node2D.new()
var _etichetta: Node2D = Node2D.new()
var _p: Pittore = Pittore.new(self)
var _pc: Pittore = Pittore.new(cursore)
var _pe: Pittore = Pittore.new(_etichetta)
var _misure: Vector4i
var _hw: float = 0.0
var _yw: float = 0.0
var _verde: bool = false
var _testo: String = ""
var _w: int = 0


func _ready() -> void:
	add_child(cursore)
	add_child(_etichetta)   # il bordo dell'istruzione copre la punta del cursore
	cursore.draw.connect(_disegna_cursore)
	_etichetta.draw.connect(_disegna_etichetta)


func aggiorna(c: Dictionary, w: int, h: int) -> void:
	var m: Vector4i = _geometria(w, h)
	var verde: bool = absf(c["pos"] - 0.5) <= c["hw"]
	var testo: String = _istruzione(c)
	if m != _misure or _hw != c["hw"] or _yw != c["yw"] or verde != _verde:
		_hw = c["hw"]
		_yw = c["yw"]
		_verde = verde
		queue_redraw()
	if m != _misure or _w != w or testo != _testo:
		_w = w
		_testo = testo
		_etichetta.queue_redraw()
	if m != _misure:
		_misure = m
		cursore.queue_redraw()
	cursore.position.x = _ri(m.x + m.z * c["pos"])


func _draw() -> void:
	_traccia(_p, _misure, _hw, _yw, _verde)


func _disegna_cursore() -> void:
	_indice(_pc, _misure, 0, false)


func _disegna_etichetta() -> void:
	_linguetta(_pe, _testo, _w, _misure.y - _misure.w / 2.0 - 5)


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


## Ascissa sinistra, ordinata centrale, larghezza e altezza in pixel di gioco.
static func _geometria(w: float, h: float) -> Vector4i:
	var bw: int = _ri(w * 0.46)
	return Vector4i(_ri(w / 2.0 - bw / 2.0), _ri(h * 0.865), bw, maxi(10, _ri(h * 0.05)))


static func _traccia(p: Pittore, m: Vector4i, hw: float, giallo: float, verde: bool) -> void:
	var bx: int = m.x
	var by: int = m.y
	var bw: int = m.z
	var bh: int = m.w
	p.pbox(bx - 5, by - bh / 2.0 - 5, bw + 10, bh + 10, Pittore.OUT)
	p.px(bx, by - bh / 2.0, bw, bh, "#2b3157")
	var yh: float = hw + giallo
	var yx: int = _ri(bx + bw * (0.5 - yh))
	var yw: int = _ri(bw * yh * 2.0)
	p.px(yx, by - bh / 2.0, yw, bh, "#ffd23f")
	var gx: int = _ri(bx + bw * (0.5 - hw))
	var gw: int = _ri(bw * hw * 2.0)
	p.px(gx, by - bh / 2.0, gw, bh, "#a8ffd0" if verde else "#4fe58f")
	p.px(bx, by - bh / 2.0, bw, 1, "rgba(255,255,255,.25)")


static func _indice(p: Pittore, m: Vector4i, nx: int, bloccato: bool) -> void:
	var by: int = m.y
	var bh: int = m.w
	p.px(nx - 2, by - bh / 2.0 - 5, 5, bh + 10, Pittore.OUT)
	p.px(nx - 1, by - bh / 2.0 - 4, 3, bh + 8, "#ffd23f" if bloccato else "#ffffff")


static func _istruzione(c: Dictionary) -> String:
	if c["spec"]["kind"] == "greatest":
		return "PRENDI IL DISCO!" if c["stage"] == 1 else "LANCIA AL COMPAGNO!"
	return "TOCCA NEL VERDE"


static func _linguetta(p: Pittore, txt: String, w: float, top: float) -> void:
	var tw2: int = Pittore.ptw(txt, "p") + 12
	var tx2: int = _ri(w / 2.0 - tw2 / 2.0)
	var ty2: float = top - 14.0
	p.pbox(tx2 - 1, ty2 - 1, tw2 + 2, 16, Pittore.OUT)
	p.pbox(tx2, ty2, tw2, 15, "#0c1330", "#4fe58f")
	p.ptext(txt, w / 2.0, ty2 + 4, {"f": "p", "c": "#ffffff", "o": false})


## PWA: drawMeter. Anche sul telefono, dal tocco in poi si anima l'intera barra.
static func disegna(p: Pittore, c: Dictionary, w: float, h: float) -> void:
	var m: Vector4i = _geometria(w, h)
	var by: int = m.y
	var bh: int = m.w
	var al: float = clampf(1.0 - (c["rt"] - 0.5) / 0.3, 0.0, 1.0) if c["phase"] == "res" else 1.0
	if al <= 0.0:
		return
	p.alfa_globale = al
	_traccia(p, m, c["hw"], c["yw"], absf(c["pos"] - 0.5) <= c["hw"] and not c["locked"])
	_indice(p, m, _ri(m.x + m.z * c["pos"]), c["locked"])
	# istruzione ed esito in una linguetta attaccata alla cornice della barra; l'esito entra come un timbro
	var top: float = by - bh / 2.0 - 5
	if c["locked"] and c["spec"]["kind"] == "greatest":
		pass   # nel Greatest niente linguetta dell'esito (Perfetto, Buono...): la scena si vede meglio
	elif c["locked"]:
		var age: float = c["t"] - (c["lock_t"] if c.has("lock_t") else c["t"])
		var bonus: float = c["bonus"]
		var qc: String = "#6dff9e" if bonus >= 1.0 else ("#ffe27a" if bonus >= 0.5 else "#ff8a8a")
		var big: bool = age < 0.09
		var f: String = "P" if (big or bonus >= 1.0) else "p"
		var fh: int = 16 if f == "P" else 8
		var q: String = String(c["quality"]).to_upper()
		var tw: int = Pittore.ptw(q, f) + (18 if big else 12)
		var th: int = fh + (10 if big else 7)
		var tx: int = _ri(w / 2.0 - tw / 2.0)
		var ty: float = top - th + (-2.0 if big else 1.0)
		p.pbox(tx - 1, ty - 1, tw + 2, th + 2, Pittore.OUT)
		p.pbox(tx, ty, tw, th, "#0c1330", "#ffffff" if big else qc)
		p.ptext(q, w / 2.0, ty + _ri((th - fh) / 2.0) + (1 if f == "P" else 0), {"f": f, "c": qc, "o": false})
	else:
		_linguetta(p, _istruzione(c), w, top)
	p.alfa_globale = 1.0
