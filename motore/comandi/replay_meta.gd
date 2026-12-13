class_name ReplayMeta
extends SistemaSim
## Replay delle azioni decisive: la parte di regole di 20-ui/12-replay.js. Durante il gioco si tengono gli ultimi RP_KEEP secondi (30 fotogrammi
## al secondo); quando la meta e' spettacolare (Callahan, presa in tuffo, duello in aria vinto dopo un huck, huck da 35 m) gli ultimi RP_SPAN
## secondi si rivedono prima della fascia della meta, che si allunga di RP_DUR (G.banner.t): per questo il replay cambia il ritmo della partita
## e non puo' stare solo nella grafica. Il contenuto di ogni fotogramma (pose, aspetto) lo prepara la grafica con `cattura` (Callable senza argomenti).

const RP_KEEP: float = 3.0
const RP_SPAN: float = 1.6
const RP_SPEED: float = 0.75
const RP_DUR: float = RP_SPAN / RP_SPEED

var buf: Array = []        # [{t, at, dati}]
var _indice: int = 0
var on: Variant = null     # replay in corso: {fr, t, lab}
var pt: float = -1.0
var n: int = 0
var clock: float = 0.0
var next: float = 0.0
var cattura: Callable = Callable()
var riduci_animazioni: bool = false


## PWA: HOOKS.newMatch del replay. Partita nuova: memoria vuota.
func nuova_partita() -> void:
	buf.clear()
	pt = -1.0
	on = null


## RP.buf.length=0 (meta simulata, difesa saltata).
func svuota() -> void:
	buf.clear()


## PWA: rpRecord(step). Prima di ogni passo della simulazione.
func registra(step: float) -> void:
	if not g.in_match or g.drill != null or g.paused == true or g.auto or riduci_animazioni:
		return
	if g.point_no != pt:   # nuova meta: si ricomincia
		pt = g.point_no
		buf.clear()
		clock = 0.0
		next = 0.0
	if g.mode != "play":
		return
	clock += step
	if clock + 1e-8 < next:
		return
	next += 1.0 / 30.0
	if next <= clock + 1e-8:
		next = clock + 1.0 / 30.0
	buf.append({"t": clock, "at": float(g.tick), "dati": cattura.call() if cattura.is_valid() else null})
	while not buf.is_empty() and clock - buf[0]["t"] > RP_KEEP:
		buf.pop_front()


## PWA: rpLabel. Didascalia del replay; testo vuoto = l'azione non lo merita.
func etichetta() -> String:
	var b: Variant = g.banner
	var lp: Variant = g.last_play
	if b == null:
		return ""
	if b.get("kind") == "callahan":
		return "CALLAHAN"
	if lp == null or lp["pt"] != g.point_no:
		return ""
	if lp["ck"] == "tuffo":
		return "PRESA IN TUFFO"
	if lp["duel"] and lp["ck"] == "salto" and lp["gain"] >= 35.0:
		return "DUELLO VINTO IN ARIA"   # i duelli in salto in meta sono frequenti: solo dopo un huck
	if lp["gain"] >= 35.0:
		return "HUCK DA " + Js.stringa(Js.arrotonda(lp["gain"])) + " M"
	return ""


## PWA: rpCheck. All'inizio della fascia della meta: se l'azione lo merita parte il replay.
func controlla() -> void:
	if g.mode != "banner" or g.banner == null or g.banner.get("rp_chk") == true:
		return
	g.banner["rp_chk"] = true
	var lab: String = etichetta()
	var last: Variant = null if buf.is_empty() else buf[buf.size() - 1]
	if riduci_animazioni or lab == "" or not Js.vero(g.opt.get("cine")) or last == null or float(g.tick) - last["at"] > 0.5:
		return   # niente replay dopo una meta simulata o saltata (nessun fotogramma recente)
	var fr: Array = buf.filter(func(f: Dictionary) -> bool: return f["t"] >= last["t"] - RP_SPAN)
	if fr.size() < 10:
		return
	_indice = 0
	on = {"fr": fr, "t": 0.0, "lab": lab}
	g.banner["t"] += RP_DUR
	n += 1


## PWA: rpApply(dt). Fa avanzare il replay; restituisce {a, b, f} (i due fotogrammi e la frazione tra loro, b null all'ultimo) o null.
func applica(dt: float) -> Variant:
	var r: Variant = on
	if r == null:
		return null
	if g.mode != "banner" or g.banner == null or g.banner["t"] <= 2.4:
		fine(false)
		return null
	r["t"] += dt * RP_SPEED
	var fr: Array = r["fr"]
	var tt: float = fr[0]["t"] + r["t"]
	# Il tempo normalmente avanza: riparti dal campione precedente.
	# Conserva anche la ricerca a ritroso per un eventuale riavvolgimento.
	var i: int = mini(_indice, fr.size() - 1)
	while i > 0 and fr[i]["t"] > tt:
		i -= 1
	while i < fr.size() - 1 and fr[i + 1]["t"] <= tt:
		i += 1
	_indice = i
	var a: Dictionary = fr[i]
	if i + 1 >= fr.size():
		return {"a": a, "b": null, "f": 0.0}
	var b: Dictionary = fr[i + 1]
	return {"a": a, "b": b, "f": clampf((tt - a["t"]) / maxf(0.001, b["t"] - a["t"]), 0.0, 1.0)}


## PWA: rpEnd(skip). Un tocco salta il replay: la fascia torna alla sua durata.
func fine(salta: bool) -> void:
	if on == null:
		return
	on = null
	if salta and g.banner != null:
		g.banner["t"] = minf(g.banner["t"], 2.4)


## Un tocco durante il replay lo salta (rpEnd(true) del pointerdown della PWA).
func salta() -> void:
	fine(true)


## PWA: la parte finale di rpApply. Il fotogramma da disegnare tra a e b: i giocatori con x e y interpolate, il disco interpolato, chi ha il disco e il tipo di lancio di a.
## `a` e `b` sono i fotogrammi registrati (il contenuto lo ha preparato la grafica con `cattura`). Senza b si disegna a com'e'.
func interpola(r: Dictionary) -> Dictionary:
	var a: Dictionary = r["a"]
	var b: Variant = r["b"]
	var da: Dictionary = a["dati"]
	if b == null:
		return da
	var f: float = r["f"]
	var db: Dictionary = b["dati"]
	var giocatori: Array = []
	var pa: Array = da["p"]
	var pb: Array = db["p"]
	for j in pa.size():
		var q: Dictionary = (pa[j] as Dictionary).duplicate()
		if j < pb.size():
			q["x"] = lerpf(q["x"], pb[j]["x"], f)
			q["y"] = lerpf(q["y"], pb[j]["y"], f)
		giocatori.append(q)
	var d: Array = []
	for j in 3:
		d.append(lerpf(da["d"][j], db["d"][j], f))
	return {"p": giocatori, "d": d, "h": da["h"], "kind": da["kind"]}
