extends Collaudo
## Parita' P0 di crescita e potenziale con la PWA (11-progressione.js, 11b-specializzazioni.js, 20-sorprese-crescita.js): potenziale e suo intervallo, limiti delle statistiche,
## punti esperienza, crescita a XP con lo stesso seme, esperienza delle partite simulate, sorprese di crescita, bonus delle specializzazioni.


func area() -> String:
	return "formule"


func _scheda(o: Dictionary) -> Dictionary:
	var d: Dictionary = o.duplicate(true)
	if d["spec"] == null:
		d.erase("spec")
	return d


func test_progressione() -> void:
	var r: Dictionary = Riferimenti.carica("progressione")
	var male: Array[String] = []
	for i in r["rosa"].size():
		var o: Dictionary = _scheda(r["rosa"][i])
		var c: Dictionary = r["campi"][i]
		if Progressione.pot_x(o) != c["potX"]:
			male.append("potX[%d]" % i)
		if not Riferimenti.conferma(Progressione.pot_range(o), c, "potRange"):
			male.append("potRange[%d]" % i)
		var caps: Array = []
		for k in Campo.KEYS:
			caps.append(Progressione.cap_x(o, k))
		if not Riferimenti.conferma(caps, c, "cap"):
			male.append("capX[%d]" % i)
		if o.has("spec") and (Progressione.spec_room(o) != c["specRoom"] or Progressione.spec_bonus(o, ["lan", "sca", "pre"]) != c["specBonus"]):
			male.append("specializzazione[%d]" % i)
	ok("potenziale, intervallo, limiti e specializzazioni identici alla PWA su %d giocatori" % r["rosa"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
	male.clear()
	for c in r["scale"]:
		if Progressione.grow_left(float(c["a"])) != c["gl"] or Progressione.age_mul(float(c["a"])) != c["am"]:
			male.append("eta' %d" % c["a"])
	for c in r["lvlf"]:
		if Progressione.lvl_f(float(c["v"])) != c["f"]:
			male.append("lvlF %d" % c["v"])
	ok("margine per eta', moltiplicatore di eta' e costo dei livelli identici", male.is_empty(), "; ".join(male))
	var m: Dictionary = r["m"]
	var parts: Dictionary = Progressione.xp_parts(m)
	ok("punti esperienza identici (xpParts e xpTotal)", Riferimenti.conferma(parts, r, "parti") and Progressione.xp_total(m) == r["tot"])
	male.clear()
	for c in r["crescite"]:
		var x: Dictionary = _scheda(r["rosa"][int(c["i"])])
		var cambi: Array = Progressione.grow_by(Rng.new(int(c["seme"])), x, Progressione.xp_parts(m), 1.0 if int(c["i"]) % 3 == 0 else 0.8)
		if not Riferimenti.conferma(cambi, c, "cambi") or not Riferimenti.conferma(x["s"], c, "dopo"):
			male.append("crescita[%d]" % c["i"])
	ok("crescita a esperienza con lo stesso seme identica (%d giocatori)" % r["crescite"].size(), male.is_empty(), "; ".join(male))
	male.clear()
	for c in r["simp"]:
		var x2: Dictionary = _scheda(r["rosa"][int(c["i"])])
		var p: Dictionary = Progressione.sim_parts(Rng.new(int(c["seme"])), x2, null if int(c["i"]) % 2 == 1 else 0.5)
		if not Riferimenti.conferma(p, c, "parti"):
			male.append("simParts[%d]" % c["i"])
	ok("esperienza delle partite simulate identica", male.is_empty(), "; ".join(male))
	male.clear()
	var cambiate: int = 0
	for c in r["sorprese"]:
		var o2: Dictionary = {"gen": true, "age": float(c["age"]), "full": c["full"], "name": "x", "tl": float(c["tl"]), "tf": float(c["tf"]), "tv": float(c["tv"]), "tal": 68.0,
			"s": {"lan": 60, "buc": 58, "spa": 55, "dif": 60, "sal": 62, "sca": 64, "tuf": 58, "vel": 63, "vis": 61, "res": 60, "pre": 57, "agi": 59}}
		Progressione.pot_surprise(o2)
		var d: Dictionary = c["dopo"]
		var uguale_: bool = o2["tl"] == d["tl"] and o2["tf"] == d["tf"] and o2["tv"] == d["tv"] and o2["tal"] == d["tal"] and ((d["pvx"] == null and not o2.has("pvx")) or (d["pvx"] != null and o2.get("pvx") == d["pvx"]))
		if not uguale_:
			male.append("sorpresa[%d]" % c["i"])
		if d["pvx"] != null:
			cambiate += 1
	ok("sorprese di crescita identiche su 60 giovani (%d cambiati)" % cambiate, male.is_empty() and cambiate > 0, "; ".join(male))
