extends Collaudo
## Parita' delle esultanze con la PWA (20-ui/27-esultanze.js): per ogni meta di prova la PWA completa registra, ogni 0,05 s, la posa di chi esulta (posizione sullo schermo, verso,
## posa) e le chiamate di disegno di omini (ombra, puppet e puppetDive), scia del tuffo, fumetto, stellina e maglia, disco. Il porting (Esultanze + DisegnoOmini) rifa' gli stessi fotogrammi
## con lo stesso caso (mulberry32 con lo stesso seme: le estrazioni devono essere nello stesso ordine) e deve dare le stesse somme di controllo.
## Riferimento: tests/riferimenti/grafica_cartelloni.json, voce «esultanze» (tools/parita/genera-grafica.js).

var _r: Dictionary = {}


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r


## L'aspetto fisso dei giocatori di prova (LOOKS del generatore).
static func _look(n: int) -> Dictionary:
	var l: Dictionary = {"skin": ["#f0c9a4", "#c68642", "#8d5524"][n % 3], "hair": ["#3a2616", "#e0b040", "#161616", "#8a3a1a"][n % 4], "style": n % 5, "beard": 1 if n == 4 else 0}
	if n == 2:
		l["band"] = "#ffd23f"
	return l


func _sintesi(rec: RegistratorePittore) -> Array:
	var righe: PackedStringArray = PackedStringArray()
	for c in rec.chiamate:
		righe.append(rec.canonica(c))
	return [rec.chiamate.size(), RegistratorePittore.fnv(";".join(righe))]


## Le chiamate di una posa (registro dei rettangoli) nel formato dei riferimenti.
func _da_registro(reg: RegistroDisegno, rec: RegistratorePittore) -> Array:
	rec.chiamate.clear()
	for i in reg.rett.size():
		var r: Rect2 = reg.rett[i]
		if r.size.x > 0.0 and r.size.y > 0.0:
			rec.chiamate.append(["px", r.position.x, r.position.y, r.size.x, r.size.y, reg.colori[i]])
	return _sintesi(rec)


## Una meta di prova: gli stessi giocatori, le stesse posizioni e lo stesso stato della PWA. Restituisce i fotogrammi e il tipo di esultanza.
func _esegui(c: Dictionary, ric: RegistratorePittore) -> Dictionary:
	var sim: MatchSim = MatchSim.new()
	var g: StatoPartita = sim.g
	for t in 2:
		sim.t[t] = []
		for i in 7:
			var q: GiocatoreSim = GiocatoreSim.new()
			q.t = t
			q.i = i
			q.x = 40.0 + ((i * 5 + int(c["pos"]) * 3 + t * 20) % 18) + (25.0 if (int(c["pos"]) % 2 == 1 and t == 0) else 0.0)
			q.y = 12.0 + ((i * 7 + int(c["pos"]) * 2 + t * 3) % 14)
			q.look = _look(i + t * 3)
			sim.t[t].append(q)
	g.mode = "banner"
	g.in_match = true
	g.drill = null
	g.score = (c["sc"] as Array).duplicate()
	g.target = 7.0
	g.hero_on = false
	g.last_play = c["lp"]
	g.wx = float(c["wx"])
	g.point_no = 3.0
	g.dir = [1.0, -1.0]
	var lv: int = int(c["lv"])
	g.vn = {"lv": lv, "tier": 2 if lv >= 4 else (1 if lv >= 2 else 0), "home": "Pixel FC", "big": false}
	var sc: GiocatoreSim = sim.t[0][int(c["scorer"])]
	g.banner = {"t": 2.4, "team": 0, "scorer": sc, "kind": "normal"}
	var cam: CameraPartita = CameraPartita.new()
	cam.s = 4.6
	cam.cx = 100
	cam.oyi = 40
	cam.vw = 422
	cam.vh = 205
	cam.bar = 12
	var fx: Effetti = Effetti.new()
	fx.rng = Rng.new(int(c["seed"]))
	var omini: DisegnoOmini = DisegnoOmini.new(ric, cam, fx)
	omini.pal = Stadio.PAL_BASE
	omini.uni = Stadio.UNI_BASE
	var es: Esultanze = omini.esultanze
	var fr: Array = []
	var kind: String = ""
	var len: float = 2.4
	var nodo: NodoOmino = NodoOmino.new()
	for fi in 100:
		var a: float = fi * 0.05
		if a >= len - 1e-9:
			break
		g.tick = float(1000 + fi * 3)
		omini._tick = float(g.tick)
		g.banner["t"] = len - a
		var M: Variant = es.fotogramma(sim)
		if M == null:
			fr.append(null)
			continue
		kind = es.st["kind"]
		len = es.st["len"] if es.st["len"] > 0.0 else 2.4
		var stato: PackedStringArray = PackedStringArray()
		for q in M:
			var C: Dictionary = M[q]
			stato.append(",".join([str(q.t * 10 + q.i), str(C["x"]), str(C["y"]), str(C["f"]), String(C.get("pose", "")), str(int(C["dive"]["dir"]) if C.has("dive") else 0)]))
		ric.chiamate.clear()
		es.terreno(ric, g)
		var gr: Array = _sintesi(ric)
		var pl: Array = []
		for q in M:
			var C: Dictionary = M[q]
			var ac: Dictionary = DisegnoOmini.argomenti_cel(C)
			omini.a_ph_corrente = ac["ph"]
			var reg: RegistroDisegno = omini._disegna_posa(q, int(C["x"]), int(C["y"]), 0.0, 1, false, 0, 0, 0.0, ac["fp"], ac["pp"], ac["run"], 0.0, ac["ex"], false, g, nodo)
			var s: Array = _da_registro(reg, ric)
			if not C.has("dive"):
				var an: Dictionary = omini._a(q)
				an["hx"] = nodo.mano.x + int(C["x"])
				an["hy"] = nodo.mano.y + int(C["y"])
				an["ht"] = omini._tick
				s.append_array([an["hx"], an["hy"]])
			if OS.get_environment("CEL_DETTAGLIO") == str(int(c["idx"])) and OS.get_environment("CEL_FOT") == str(fi):
				for k in reg.rett.size():
					print("DETT ", ric.canonica(["px", reg.rett[k].position.x, reg.rett[k].position.y, reg.rett[k].size.x, reg.rett[k].size.y, reg.colori[k]]))
			pl.append(s)
		ric.chiamate.clear()
		es.sopra(ric, g)
		var ov: Array = _sintesi(ric)
		ric.chiamate.clear()
		var usato: bool = es.disco(sim)
		fr.append([RegistratorePittore.fnv(";".join(stato)), gr, pl, ov, [1 if usato else 0] + _sintesi(ric)])
	nodo.free()
	sim.chiudi()
	return {"fr": fr, "kind": kind, "len": len}


func test_esultanze() -> void:
	var male: Array[String] = []
	var tipi: Dictionary = {}
	var fotogrammi: int = 0
	for i in _ref()["esultanze"].size():
		var c: Dictionary = _ref()["esultanze"][i]
		c["idx"] = i
		var ric: RegistratorePittore = RegistratorePittore.new()
		var r: Dictionary = _esegui(c, ric)
		tipi[c["kind"]] = int(tipi.get(c["kind"], 0)) + 1
		var nome: String = "meta %d (seme %d, %s)" % [i, c["seed"], c["kind"]]
		if r["kind"] != c["kind"]:
			male.append("%s: esultanza %s invece di %s" % [nome, r["kind"], c["kind"]])
			continue
		var att: Array = c["fr"]
		if r["fr"].size() != att.size():
			male.append("%s: %d fotogrammi invece di %d" % [nome, r["fr"].size(), att.size()])
			continue
		for k in att.size():
			fotogrammi += 1
			if not Riferimenti.conferma(r["fr"][k], att, k):
				var cosa: String = "?"
				if att[k] == null or r["fr"][k] == null:
					cosa = "presenza"
				else:
					for n in ["posizioni", "scia", "omini", "fumetto", "disco"]:
						if not Riferimenti.conferma(r["fr"][k][["posizioni", "scia", "omini", "fumetto", "disco"].find(n)], att[k], ["posizioni", "scia", "omini", "fumetto", "disco"].find(n)):
							cosa = n
							break
				male.append("%s: diverso al fotogramma %d (%s)" % [nome, k, cosa])
				if OS.get_environment("CEL_DETTAGLIO") == str(i):
					print("ATT ", att[k])
					print("OTT ", r["fr"][k])
				break
	var elenco: PackedStringArray = PackedStringArray()
	for k in tipi:
		elenco.append("%s %d" % [k, tipi[k]])
	ok("%d mete di prova (%s), %d fotogrammi di esultanza uguali alla PWA" % [_ref()["esultanze"].size(), ", ".join(elenco), fotogrammi], male.is_empty(), "; ".join(male.slice(0, 6)))


func test_esultanze_liberate_con_il_disegno() -> void:
	var disegno: DisegnoOmini = DisegnoOmini.new(null, null, null)
	var esultanze: WeakRef = weakref(disegno.esultanze)
	var pose: WeakRef = weakref(disegno.esultanze.get("_pose"))
	disegno = null
	ok("chiudendo il disegno si liberano esultanze e pose", esultanze.get_ref() == null and pose.get_ref() == null)
