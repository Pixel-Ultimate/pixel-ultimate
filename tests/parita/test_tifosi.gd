extends Collaudo
## Parita' P0 di tifosi, umore e motivazioni del mercato con la PWA (20-tifosi-umore.js, 18-motivazioni.js). Riferimento: tests/riferimenti/carriera_tifosi.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_tifosi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_tifosi")
	var male: Array[String] = []
	for i in r["fans"].size():
		var c: Dictionary = r["fans"][i]
		var d: Dictionary = {"fac": {"stad": c["stad"]}, "rep": c["rep"]}
		if c["prima"] != null:
			d["fans"] = c["prima"]
		var sv: StatoCarriera = StatoCarriera.da_dizionario(d)
		for s in c["seq"]:
			Tifosi.fans_bump(sv, s["w"], 0.0 if s.get("x") == null else float(s["x"]))
			if not Riferimenti.conferma(sv.d["fans"], s, "f"):
				male.append("%d fansBump" % i)
		for f in c["fs"]:
			sv.d["fans"] = f["antes"]
			Tifosi.fans_season(sv, int(f["rank"]), f["nsr"], f["sr"])
			if not Riferimenti.conferma(sv.d["fans"], f, "dopo"):
				male.append("%d fansSeason %s" % [i, str(f)])
		sv.d.erase("fans")
		if not Riferimenti.conferma(Tifosi.fans_of(sv), c, "of"):
			male.append("%d fansOf" % i)
	ok("tifosi (partite e fine stagione) identici alla PWA su %d carriere" % r["fans"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
	male.clear()
	for c in r["umore"]:
		var sv2: StatoCarriera = StatoCarriera.da_dizionario({"mor": c["mor"]})
		var p: Dictionary = {"idle": c["idle"]}
		if c.get("mood") != null:
			p["mood"] = c["mood"]
		if Tifosi.mood_key(sv2, p) != c["k"]:
			male.append("umore %s" % str(c))
	ok("faccine dell'umore identiche alla PWA", male.is_empty(), "; ".join(male.slice(0, 5)))


func test_motivazioni() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_tifosi")
	var male: Array[String] = []
	for c in r["mot"]:
		var m: Dictionary = {"star": c["m"]["star"], "kind": c["m"]["kind"]}
		if c["m"].get("from") != null:
			m["from"] = c["m"]["from"]
		var rng: Rng = Rng.new(int(c["seme"]))
		Tifosi.mot_assign(m, func() -> float: return rng.prossimo())
		if m["mot"] != c["mot"]:
			male.append("motAssign %d" % c["seme"])
	ok("motivazioni assegnate come nella PWA su %d giocatori del mercato" % r["mot"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
	male.clear()
	for c in r["prezzi"]:
		var sv: StatoCarriera = StatoCarriera.da_dizionario({"sr": c["sr"], "fac": c["fac"], "market": c["prima"].map(func(x: Dictionary) -> Dictionary:
			var m: Dictionary = {"price": x["price"]}
			if x.get("mot") != null:
				m["mot"] = x["mot"]
			return m)})
		for j in sv.d["market"].size():
			if not Riferimenti.conferma(Tifosi.mot_mul(sv, sv.d["market"][j]), c["mul"], j):
				male.append("motMul")
		Tifosi.mk_reprice(sv)
		for j in sv.d["market"].size():
			if sv.d["market"][j]["price"] != c["dopo"][j]["price"] or sv.d["market"][j]["base"] != c["dopo"][j]["base"]:
				male.append("mkReprice")
	ok("moltiplicatori e ricalcolo dei prezzi identici alla PWA", male.is_empty(), "; ".join(male.slice(0, 5)))
