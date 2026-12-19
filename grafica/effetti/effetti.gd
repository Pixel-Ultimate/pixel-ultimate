class_name Effetti
extends RefCounted
## Polvere, scintille, zolle, anelli delle prese: le particelle della partita. PWA: parts, addFx, burst, catchPop, updateFx (20-ui/01-base-camera.js),
## drawFx (02-pixel-art.js). Usa il SUO generatore del caso (`rng`): nella PWA era Math.random, lo stesso della simulazione (docs/DIFFERENZE-NOTE.md, D-01).

const MAX_PARTI: int = 240

var parts: Array = []
var rng: Rng = Rng.new(7777)


func rnd(a: float, b: float) -> float:
	return rng.intervallo(a, b)


## PWA: addFx(o).
func add_fx(o: Dictionary) -> void:
	if parts.size() < MAX_PARTI:
		parts.append(o)


## PWA: burst(x,y,kind). Polvere («dust»), zolla di prato («turf») o scintille, piu' un anello che si allarga.
func burst(x: float, y: float, kind: String) -> void:
	if kind == "dust" or kind == "turf":
		for i in 9:
			var a: float = rng.prossimo() * 6.283
			var sp: float = rnd(0.5, 2.2)
			add_fx({"t": "dust", "x": x, "y": y, "vx": cos(a) * sp, "vy": sin(a) * sp * 0.6, "z": 0.3, "vz": rnd(0.4, 1.4), "life": 0.7, "max": 0.7, "r": rnd(0.25, 0.5)})
	else:
		for i in 14:
			var a2: float = rng.prossimo() * 6.283
			var sp2: float = rnd(3.0, 9.0)
			add_fx({"t": "spark", "x": x, "y": y, "vx": cos(a2) * sp2, "vy": sin(a2) * sp2 * 0.7, "z": 1.0, "vz": rnd(1.0, 4.0), "life": 0.45, "max": 0.45})
	if kind == "turf":   # il disco a terra alza qualche filo d'erba
		for i in 6:
			var a3: float = rng.prossimo() * 6.283
			var sp3: float = rnd(0.8, 2.4)
			add_fx({"t": "blade", "x": x, "y": y, "vx": cos(a3) * sp3, "vy": sin(a3) * sp3 * 0.5, "z": 0.1, "vz": rnd(2.5, 4.5), "life": 0.6, "max": 0.6})
	add_fx({"t": "ring", "x": x, "y": y, "life": 0.5, "max": 0.5})


## PWA: catchPop(x,y,c). Presa: anello che scatta attorno alle mani (oro per le prese lunghe) e due scintille.
func catch_pop(x: float, y: float, c: String) -> void:
	add_fx({"t": "pop", "x": x, "y": y, "z": 3.0, "c": c, "life": 0.3, "max": 0.3})
	for i in 3:
		add_fx({"t": "spark", "x": x, "y": y, "vx": rnd(-3.0, 3.0), "vy": rnd(-1.0, 1.0), "z": 3.0, "vz": rnd(1.0, 3.0), "life": 0.3, "max": 0.3})


## PWA: updateFx(dt).
func update_fx(dt: float) -> void:
	# Compattazione stabile in un solo passaggio anche quando scade un intero gruppo.
	var vivi: int = 0
	var freno: float = -1.0
	for i in parts.size():
		var p: Dictionary = parts[i]
		p["life"] -= dt
		if p["life"] <= 0.0:
			continue
		if vivi != i:
			parts[vivi] = p
		vivi += 1
		if p["t"] != "ring":
			if not p.has("vx"):   # l'anello della presa (pop) non ha velocita': nella PWA x, y e z diventano NaN e non si disegna (DIFFERENZE-NOTE, P-01)
				p["nan"] = true
				continue
			if p["t"] == "smoke":   # il fumo frena e resta a mezz'aria
				if freno < 0.0:
					freno = exp(-dt * 3.0)
				p["vx"] *= freno
				p["vy"] *= freno
				p["vz"] *= freno
			p["x"] += p["vx"] * dt
			p["y"] += p["vy"] * dt
			p["z"] += p["vz"] * dt
			p["vz"] -= (10.0 if p["t"] == "spark" else -0.4) * dt
			if p["z"] < 0.0:
				p["z"] = 0.0
				p["vz"] *= -0.3
	if vivi < parts.size():
		parts.resize(vivi)


## PWA: drawFx().
func draw_fx(pt: Pittore, cam: CameraPartita, pal: Dictionary) -> void:
	var s: float = cam.s
	for p in parts:
		if p.get("nan", false):
			continue
		var k: float = p["life"] / p["max"]
		var x: int = cam.sxw(p["x"])
		var y: int = cam.syw(p["y"])
		var t: String = p["t"]
		if t == "dust":
			var sz: int = 2 if k > 0.5 else 1
			pt.px(x, y - p["z"] * s * 0.5, sz, sz, "#e8dcb8" if k > 0.4 else "#c9d9ae")
		elif t == "spark":
			pt.px(x, y - p["z"] * s * 0.5, 2 if k > 0.5 else 1, 2 if k > 0.5 else 1, p.get("c", "#fff3b0") if k > 0.5 else p.get("c2", "#ffd23f"))
		elif t == "smoke":   # bomba di fumo dei superpoteri
			var a: float = 1.0 - k
			var gg: float = 1.0 - pow(1.0 - minf(1.0, a * 6.0), 2.0)
			var sh: float = k / 0.35 if k < 0.35 else 1.0
			var r: float = maxf(1.0, p["r"] * (0.55 + 0.45 * gg) * s * sh)
			var yy: float = y - p["z"] * s * 0.5
			pt.pell(x, yy + r * 0.15, r, r * 0.75, p.get("c2", "#9aa4b3"))
			pt.pell(x - r * 0.12, yy - r * 0.1, r * 0.8, r * 0.6, p.get("c", "#d9dee6"))
			if r > 3.0:
				pt.pell(x - r * 0.35, yy - r * 0.3, r * 0.35, r * 0.28, "#f4f6f9")
		elif t == "blade":   # zolla d'erba alzata dal disco
			var yb: float = y - p["z"] * s * 0.5
			pt.px(x, yb - 1, 1, 3, Pittore.OUT)
			pt.px(x, yb, 1, 2, pal["dim"] if k > 0.5 else pal["grass2"])
		elif t == "pop":   # presa: un anello quadrato che si apre in 4 scatti attorno alle mani
			var st: int = mini(3, int((1.0 - k) * 4.0))
			var rr: int = 3 + st * 2
			var yp: int = int(Js.arrotonda(y - p["z"] * s * 0.5))
			var c: String = p.get("c", "#ffffff") if st < 2 else "#d9ecc8"
			if st < 3:
				pt.px(x - rr, yp - rr, 2 * rr + 1, 1, c)
				pt.px(x - rr, yp + rr, 2 * rr + 1, 1, c)
				pt.px(x - rr, yp - rr, 1, 2 * rr + 1, c)
				pt.px(x + rr, yp - rr, 1, 2 * rr + 1, c)
			else:
				for d in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
					pt.px(x + d[0] * rr, yp + d[1] * rr, 1, 1, c)
		else:
			var r2: float = 4.0 + (1.0 - k) * 14.0
			pt.pring(x, y, r2, r2 * 0.55, "#ffffff" if k > 0.5 else "#d9ecc8", 1, 0 if k > 0.5 else 2)
