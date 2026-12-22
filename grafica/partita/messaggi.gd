class_name MessaggiPartita
extends RefCounted
## I messaggi sul campo: riquadri neri sotto la barra (toasts), scritte che salgono dal punto dell'azione (floaters), fascia nera a tutto schermo per i
## cambi di possesso (band) e la fascia della meta con i coriandoli. PWA: HOOKS.toast (parte del disegno, 20-ui/01-base-camera.js), addFloater,
## drawToasts, drawBanner, bandY (02-pixel-art.js). La parte di HOOKS.toast che scrive nello stato e' in SessioneMotore._toast.

static var _esito_rx: RegEx = RegEx.create_from_string("Intercetto|Handblock|Bloccat|Blocco|terra|Fuori!|Stall")   # compilate una volta sola: prima ad ogni messaggio
static var _perso_rx: RegEx = RegEx.create_from_string("!? Disco perso")
var p: Pittore
var cam: CameraPartita
var effetti: Effetti
var toasts: Array = []
var floaters: Array = []
var band: Variant = null
var conf: Array = []
var _banner_conf: Variant = null   # il banner per cui sono gia' partiti i coriandoli (b.conf della PWA, che scriveva nello stato)
var disc_scr: Vector2 = Vector2(-99, -99)


func _init(pittore: Pittore, camera: CameraPartita, fx: Effetti) -> void:
	p = pittore
	cam = camera
	effetti = fx


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


## PWA: addFloater(txt,x,y,c,f).
func add_floater(txt: String, x: float, y: float, c: String = "#ffffff", f: String = "p") -> void:
	floaters.append({"txt": txt, "x": x, "y": y, "c": c, "f": f if f != "" else "p", "t": 1.1, "max": 1.1})
	if floaters.size() > 6:
		floaters.pop_front()


## Una fascia (band della PWA): testo, durata, colore (nome della tavolozza o CSS).
func fascia(txt: String, durata: float, colore: String, pal: Dictionary) -> void:
	band = {"txt": txt, "t": durata, "max": durata, "c": pal.get(colore, colore)}


## PWA: HOOKS.toast, la parte del disegno: polvere e scintille, anello della presa, scritte e fasce.
func toast(g: StatoPartita, pal: Dictionary, txt: String, benefit: Variant, ex: Variant) -> void:
	var d: Dictionary = g.disc
	var x: float = g.holder.x if g.holder != null else d["x"]
	var y: float = g.holder.y if g.holder != null else d["y"]
	var b: int = -1 if benefit == null else int(benefit)
	if txt == "Presa mancata":
		effetti.burst(d["x"], d["y"], "turf")
		band = {"txt": "PRESA MANCATA", "t": 1.25, "max": 1.25, "c": pal["green"] if b == 0 else pal["red"]}
		return
	if txt.begins_with("Presa"):
		effetti.burst(x, y, "dust")
		var plain: bool = txt == "Presa!" or txt == "Presa in corsa!"
		var gain: int = _ri(ex["gain"]) if (ex is Dictionary and Js.vero(ex.get("gain"))) else 0
		effetti.catch_pop(x, y, pal["gold"] if (gain >= 15 or not plain) else "#ffffff")
		if not plain:
			add_floater(txt.to_upper(), x, y, "#ffffff" if b == 0 else "#ffd9d9")
		elif b == 0:
			add_floater("+%d m" % gain if gain >= 4 else "Presa!", x, y, pal["gold"] if gain >= 15 else "#ffffff")
		return
	if txt.begins_with("Tuffo mancat") or txt.begins_with("Tuffi mancat"):
		add_floater(txt, d["x"], d["y"], "#ffffff", "t")
		return
	var r: RegEx = _esito_rx
	if r.search(txt) != null:
		var terra: bool = txt.contains("terra")
		var fuori: bool = txt.contains("Fuori")
		effetti.burst(d["x"] if (terra or fuori) else x, d["y"] if (terra or fuori) else y, "turf" if terra else ("dust" if fuori else "spark"))
		var testo: String = _perso_rx.sub(txt, "!").to_upper()
		band = {"txt": testo, "t": 1.25, "max": 1.25, "c": pal["green"] if b == 0 else (pal["red"] if b == 1 else "#ffffff")}
		return
	if txt.contains("brick"):
		effetti.burst(d["x"], d["y"], "dust")
	toasts.append({"txt": txt, "t": 1.8, "max": 1.8, "benefit": b})
	if toasts.size() > 3:
		toasts.pop_front()


## PWA: bandY(). La fascia va nella meta' dello schermo lontana dal disco.
func band_y() -> int:
	return _ri(cam.vh * 0.66) if (disc_scr.y > 0 and disc_scr.y < cam.vh * 0.52) else _ri(cam.vh * 0.24)


## PWA: drawToasts(dt).
func draw_toasts(g: StatoPartita, dt: float, pal: Dictionary) -> void:
	var tk: float = float(g.tick)
	for t in toasts:
		t["t"] -= dt
	while not toasts.is_empty() and toasts[0]["t"] <= 0.0:
		toasts.pop_front()
	var i: int = floaters.size() - 1
	while i >= 0:
		var f: Dictionary = floaters[i]
		f["t"] -= dt
		if f["t"] <= 0.0:
			floaters.remove_at(i)
			i -= 1
			continue
		var age: float = f["max"] - f["t"]
		var y: int = cam.syw(f["y"]) - DisegnoOmini.PH - 12 - _ri(minf(1.0, age / 0.5) * 10.0) - (-2 if age < 0.08 else 0)
		if f["t"] > 0.25 or (int(tk * 24.0) & 1):
			p.ptext(f["txt"], clampi(cam.sxw(f["x"]), 20, cam.vw - 20), y, {"f": f["f"], "c": f["c"]})
		i -= 1
	if g.mode == "banner":
		return
	if band != null:
		band["t"] -= dt
		if band["t"] <= 0.0:
			band = null
		else:
			if not band.has("y"):
				band["y"] = band_y()   # si decide una volta: la fascia non salta mentre e' sullo schermo
			var age2: float = band["max"] - band["t"]
			var e: float = _ease_out(clampf(age2 / 0.14, 0.0, 1.0))
			var o: float = _ease_out(clampf(1.0 - band["t"] / 0.14, 0.0, 1.0))
			var hh: int = 24
			var by: int = band["y"]
			var vw: int = cam.vw
			var x: int = -_ri(vw * (1.0 - e)) + _ri(vw * o)
			p.px(x, by, vw, hh, "#000000")
			p.px(x, by - 2, vw, 1, "#000000")
			p.px(x, by + hh + 1, vw, 1, "#000000")
			p.px(x, by, 6, hh, band["c"])
			p.px(x + vw - 6, by, 6, hh, band["c"])
			p.ptext(band["txt"], x + vw / 2.0, by + 4, {"f": "P", "c": "#ffffff", "o": false})
	for j in toasts.size():
		var t2: Dictionary = toasts[j]
		var w: int = Pittore.ptw(t2["txt"], "t") + 14
		var x2: int = _ri(cam.vw / 2.0 - w / 2.0)
		var y2: int = (int(band["y"]) + 31 if (band != null and band.has("y") and band["y"] < cam.vh / 2.0) else cam.bar + 5) + j * 16
		var col: String = pal["green"] if t2["benefit"] == 0 else (pal["red"] if t2["benefit"] == 1 else "#ffffff")
		if t2["t"] < 0.2 and (int(tk * 24.0) & 1):
			continue
		# le etichette di vento e meteo stanno in alto a destra: un messaggio lungo che le toccherebbe scende sotto di loro
		var lw: int = Meteo.larghezza_etichetta(g) if g.in_match else 0
		var lh: int = 18 if lw != 0 else 0
		var senza_fascia_alta: bool = not (band != null and band.has("y") and band["y"] < cam.vh / 2.0)
		var yy: int = cam.bar + 4 + lh + 2 + j * 16 if (lh != 0 and senza_fascia_alta and x2 + w > cam.vw - lw - 8 and y2 < cam.bar + 4 + lh) else y2
		p.pbox(x2, yy, w, 13, "#000000")
		p.px(x2 + 3, yy + 4, 4, 5, col)
		p.ptext(t2["txt"], x2 + 10, yy + 3, {"f": "t", "a": "l", "c": "#ffffff", "o": false})


## PWA: drawBanner(dt). La meta: fascia nera nel terzo basso, scritta grande nel colore della squadra, chi segna, l'assist, il punteggio, coriandoli.
func draw_banner(g: StatoPartita, dt: float, pal: Dictionary, last_fl: Variant) -> void:
	var b: Variant = g.banner
	if g.mode != "banner" or b == null:
		conf.clear()
		return
	var x_cel: float = float(b.get("cel_x", 0.0))
	if b["t"] > 2.4 + x_cel:
		return   # prima c'e' il replay
	var vw: int = cam.vw
	var vh: int = cam.vh
	var tk: float = float(g.tick)
	var team: int = int(b["team"])
	var age: float = 2.4 + x_cel - b["t"]
	var col: String = "#6aa0ff" if team == 0 else "#ff7b80"
	if not is_same(_banner_conf, b):
		_banner_conf = b
		conf.clear()
		for i in 90:
			conf.append({"x": effetti.rng.prossimo() * vw, "y": -effetti.rng.prossimo() * vh * 0.7, "vx": effetti.rnd(-14.0, 14.0), "vy": effetti.rnd(50.0, 120.0),
				"c": [col, pal["gold"], "#ffffff", "#2f7bff" if team == 0 else "#ff4b4b"][i % 4], "w": 1 + (i % 2)})
	if age < 0.06:
		p.px(0, 0, vw, vh, "rgba(255,255,255,.55)")
	var e: float = _ease_out(clampf(age / 0.22, 0.0, 1.0))
	var hh: int = 44
	var y0: int = vh - hh - 12
	var x: int = -_ri(vw * (1.0 - e))
	if b["t"] >= 0.18:
		p.px(x, y0, vw, hh, "#000000")
		p.px(x, y0 - 3, vw, 1, "#000000")
		p.px(x, y0 + hh + 2, vw, 1, "#000000")
		p.px(x, y0 + 2, vw, 2, col)
		p.px(x, y0 + hh - 4, vw, 2, col)
		var cal: bool = b.get("kind") == "callahan"
		var title: String = "CALLAHAN!" if cal else "META!"
		var pop: int = -2 if (age < 0.3 and age > 0.22) else 0
		var blink: bool = cal and (int(tk * 8.0) & 1) == 1
		var scorer: GiocatoreSim = b["scorer"]
		var assist: Variant = null   # l'ultimo lancio della squadra che segna e' l'assist
		if not cal and last_fl != null and int(last_fl["team"]) == team and last_fl["thrower"] != null and last_fl["thrower"] != scorer:
			assist = last_fl["thrower"]
		var l1: String = scorer.name
		var l2: String = "intercetta e segna" if cal else ("assist " + assist.name if assist != null else "segna")
		var l3: String = "%s %d - %d %s" % [_abbr(g.my_name, "Blu"), int(g.score[0]), int(g.score[1]), _abbr(g.opp_name, "Rossi")]
		var rw: int = maxi(Pittore.ptw(l1, "p", true), maxi(Pittore.ptw(l2, "t"), Pittore.ptw(l3, "t")))
		var tf: String = "B"
		var tw: int = Pittore.ptw(title, "B")
		if tw + rw + 22 > vw - 8:
			tf = "P"
			tw = Pittore.ptw(title, "P")
		var sx: int = x + _ri((vw - (tw + rw + 16)) / 2.0)
		var rx: int = sx + tw + 16
		if age > 0.2:
			p.ptext(title, sx, y0 + (7 if tf == "B" else 14) + pop, {"f": tf, "a": "l", "c": "#ffffff" if blink else ((pal["green"] if team == 0 else pal["red"]) if cal else col), "o": false, "sh": 2})
			if age > 0.4:
				p.px(rx - 8, y0 + 9, 1, hh - 18, "#3a4466")
				p.ptext(l1, rx, y0 + 8, {"letterale": true, "f": "p", "a": "l", "c": pal["gold"] if Js.vero(scorer.star) else "#ffffff", "o": false})
				p.ptext(l2, rx, y0 + 19, {"f": "t", "a": "l", "c": "#a9b6d6", "o": false})
				if age > 0.55:
					p.ptext(l3, rx, y0 + 29, {"f": "t", "a": "l", "c": "#ffffff", "o": false})
	for c in conf:
		c["x"] += c["vx"] * dt
		c["y"] += c["vy"] * dt
		c["vx"] += sin(tk * 5.0 + c["y"] * 0.1) * 30.0 * dt
		if c["y"] > vh + 4:
			continue
		p.px(c["x"], c["y"], c["w"], c["w"], c["c"])


## PWA: teamAbbr(n) = clubAbbr: la sigla del club.
static func _abbr(nome: Variant, predefinito: String) -> String:
	return IdentitaClub.sigla(nome if Js.vero(nome) else Traduttore.tr_testo(predefinito))
