class_name StatoMotore
extends RefCounted
## Ponte di parita' tra la PWA e il motore Godot (lato Godot di tools/parita/stato-motore.js):
##   carica(rif)   ricostruisce una MatchSim da uno stato esportato dalla PWA (G, giocatori, stato del Rng);
##   albero(sim)   l'operazione inversa: lo stato di una MatchSim in forma di dizionari (chiavi in snake_case, giocatori come {"$": nome});
##   canonico(x)   testo canonico (stesse regole di JavaScript) e impronta SHA-256: due stati identici danno lo stesso testo;
##   riassunto(sim) cifra a 32 bit di un fotogramma (FNV-1a su posizione, velocita', energia, disco, punteggio).
## Serve solo ai test: il gioco non lo usa.

const RISERVATE: Dictionary = {"trait": "tratto"}   # parole riservate di GDScript: il campo ha un altro nome

static var _b: PackedByteArray = PackedByteArray()


## stageT -> stage_t (stessa regola di snake() in stato-motore.js: si divide solo tra minuscola o cifra e maiuscola, «H1» resta com'e')
static func snake(nome: String) -> String:
	if RISERVATE.has(nome):
		return RISERVATE[nome]
	var fuori: String = ""
	for i in nome.length():
		var c: String = nome[i]
		var maiuscola: bool = c != c.to_lower()
		var prec: String = nome[i - 1] if i > 0 else ""
		var prec_ok: bool = prec != "" and (prec == prec.to_lower())   # minuscola, cifra o simbolo
		if maiuscola and prec_ok and prec != "_":
			fuori += "_" + c.to_lower()
		else:
			fuori += c
	return fuori


# ---------------------------------------------------------------- caricamento

## Ricostruisce la partita dallo stato esportato (gia' decodificato: decimali veri, interi int).
static func carica(rif: Dictionary) -> MatchSim:
	var sim: MatchSim = MatchSim.new()
	var reg: Dictionary = {}   # nome -> oggetto (giocatore o voce della rosa avversaria)
	var errori: Array[String] = []
	sim.sq = []
	for i in (rif["sq"] as Array).size():
		var p: GiocatoreSim = GiocatoreSim.new()
		reg["sq.%d" % i] = p
		sim.sq.append(p)
	sim.t[0].clear()
	sim.t[1].clear()   # i sistemi tengono un riferimento a sim.t: si svuota, non si sostituisce
	for i in (rif["t1"] as Array).size():
		var q: GiocatoreSim = GiocatoreSim.new()
		reg["t1.%d" % i] = q
		sim.t[1].append(q)
	var voci: Array = []
	for i in (rif["opp"] as Array).size():
		var d: Dictionary = {}
		reg["o.%d" % i] = d
		voci.append(d)
	sim.opp = {"list": voci, "ln": null}
	for i in (rif["sq"] as Array).size():
		_riempi(sim.sq[i], rif["sq"][i], reg, errori)
	for i in (rif["t1"] as Array).size():
		_riempi(sim.t[1][i], rif["t1"][i], reg, errori)
	for i in voci.size():
		var risolto: Variant = _risolvi(rif["opp"][i], reg, errori, "opp.%d" % i)
		for k in risolto:
			voci[i][k] = risolto[k]
	for r in rif["t0"]:
		sim.t[0].append(reg[r["$"]])
	if rif.get("opp_ln") != null:
		var l: Dictionary = rif["opp_ln"]
		sim.opp["ln"] = {"lo": _risolvi(l["lo"], reg, errori, "opp_ln.lo"), "ld": _risolvi(l["ld"], reg, errori, "opp_ln.ld"), "dbl": _risolvi(l["dbl"]["$set"], reg, errori, "opp_ln.dbl")}
	_riempi(sim.g, rif["g"], reg, errori)
	sim.rng = Rng.new(0)
	sim.rng.imposta_stato(int(rif["rng"]))
	if not errori.is_empty():
		push_error("Stato non caricabile: %s" % "; ".join(errori.slice(0, 8)))
	sim.set_meta("errori_caricamento", errori)
	return sim


static func _riempi(obj: Object, d: Dictionary, reg: Dictionary, errori: Array[String]) -> void:
	for chiave in d:
		var nome: String = snake(chiave)
		if not (nome in obj):
			errori.append("campo sconosciuto %s (%s)" % [nome, obj.get_script().get_global_name()])
			continue
		var v: Variant = _risolvi(d[chiave], reg, errori, nome)
		if typeof(obj.get(nome)) == TYPE_INT and (v is float or v is int):
			v = int(v)
		obj.set(nome, v)


## La copia del clone (G.dec[squadra]): in JavaScript eredita dal giocatore vero (Object.create) e ha propri solo alcuni campi.
const CLONE_PROPRI: Array[String] = ["fake", "o", "x", "y", "vx", "vy", "mark", "fl", "fl_d", "cmd", "dv", "cfx", "arm_t", "m", "st", "spr", "_brk", "cs", "tx", "ty", "r_t", "md", "fool", "ice", "shade", "wolf", "hero", "s"]


static func _clone_da(d: Dictionary, errori: Array[String]) -> GiocatoreSim:
	var c: GiocatoreSim = GiocatoreSim.new()
	var vero: GiocatoreSim = d["o"]
	for pr in vero.get_property_list():
		if (int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			c.set(pr["name"], vero.get(pr["name"]))
	for k in d:
		if not (str(k) in c):
			errori.append("campo del clone sconosciuto %s" % str(k))
			continue
		var v: Variant = d[k]
		if typeof(c.get(str(k))) == TYPE_INT and (v is float or v is int):
			v = int(v)
		c.set(str(k), v)
	return c


static func _risolvi(v: Variant, reg: Dictionary, errori: Array[String], percorso: String) -> Variant:
	if v is int or v is float:
		return float(v)   # in JavaScript ogni numero e' un decimale: niente divisioni tra interi per sbaglio
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_risolvi(x, reg, errori, percorso))
		return a
	if v is Dictionary:
		if v.size() == 1 and v.has("$"):
			if not reg.has(v["$"]):
				errori.append("riferimento %s mancante (%s)" % [v["$"], percorso])
				return null
			return reg[v["$"]]
		if v.size() == 1 and v.has("$map"):
			var mappa: Dictionary = {}
			for coppia in v["$map"]:
				mappa[_risolvi(coppia[0], reg, errori, percorso)] = _risolvi(coppia[1], reg, errori, percorso + ".map")
			return mappa
		var o: Dictionary = {}
		for k in v:
			var chiave: Variant = int(k) if (k as String).is_valid_int() else snake(k)
			o[chiave] = _risolvi(v[k], reg, errori, percorso + "." + str(k))
		if o.get("fake") == true and o.get("o") is GiocatoreSim:
			return _clone_da(o, errori)   # la copia del clone dei superpoteri: un giocatore che eredita dal vero
		return o
	return v


# ---------------------------------------------------------------- esportazione

static func albero(sim: MatchSim) -> Dictionary:
	var nomi: Dictionary = {}   # id istanza -> nome
	for i in sim.sq.size():
		nomi[(sim.sq[i] as Object).get_instance_id()] = "sq.%d" % i
	for i in sim.t[1].size():
		if not nomi.has((sim.t[1][i] as Object).get_instance_id()):
			nomi[(sim.t[1][i] as Object).get_instance_id()] = "t1.%d" % i
	var voci: Array = sim.opp["list"]
	var ctx: Dictionary = {"nomi": nomi, "voci": voci}
	var t0: Array = []
	for p in sim.t[0]:
		t0.append({"$": nomi[(p as Object).get_instance_id()]})
	var sq: Array = []
	for p in sim.sq:
		sq.append(_oggetto(p, ctx))
	var t1: Array = []
	for p in sim.t[1]:
		t1.append(_oggetto(p, ctx))
	var opp: Array = []
	for o in voci:
		opp.append(_valore(o, ctx, 1, true))
	var ln: Variant = sim.opp.get("ln")
	var opp_ln: Variant = null
	if ln != null:   # le due linee dell'avversario (carriera): liste di voci della rosa; dbl e' un insieme (Set nella PWA)
		opp_ln = {"lo": _valore(ln["lo"], ctx, 1, false), "ld": _valore(ln["ld"], ctx, 1, false), "dbl": {"$set": _valore(ln["dbl"], ctx, 1, false)}}
	return {"rng": sim.rng.stato(), "g": _oggetto(sim.g, ctx), "sq": sq, "t0": t0, "t1": t1, "opp": opp, "opp_ln": opp_ln}


## I campi di StatoPartita che esistono solo nell'app (novita' di docs/DIFFERENZE-NOTE.md): la PWA non li ha, quindi non entrano nell'impronta.
const CAMPI_SOLO_APP: Array[String] = ["mor_car", "mor_off", "litigio", "litigio_pena", "chem_car", "draft_eroi", "mixed", "lvl_dyn", "ai_dyn"]


static func _oggetto(obj: Object, ctx: Dictionary) -> Dictionary:
	var d: Dictionary = {}
	for pr in obj.get_property_list():
		if (int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or (obj is StatoPartita and CAMPI_SOLO_APP.has(pr["name"])):
			continue
		var v: Variant = _valore(obj.get(pr["name"]), ctx, 1, false)
		if v != null:
			d[pr["name"]] = v
	return d


static func _valore(v: Variant, ctx: Dictionary, prof: int, radice: bool) -> Variant:
	if v == null:
		return null
	if v is Object:
		var id: int = (v as Object).get_instance_id()
		if (ctx["nomi"] as Dictionary).has(id):
			return {"$": ctx["nomi"][id]}
		if v is GiocatoreSim and v.fake == true:
			var cd: Dictionary = {}
			for nome in CLONE_PROPRI:
				if (nome == "wolf" or nome == "hero" or nome == "s") and v.wolf != true:
					continue
				var val: Variant = _valore(v.get(nome), ctx, 1, false)
				if val != null:
					cd[nome] = val
			return cd
		push_error("oggetto non previsto nello stato: %s" % str(v))
		return null
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_valore(x, ctx, prof + 1, false))
		return a
	if v is Dictionary:
		if not radice:
			for i in (ctx["voci"] as Array).size():
				if is_same(v, ctx["voci"][i]):
					return {"$": "o.%d" % i}
		if v.size() > 0 and (v.keys()[0] is Object):
			var coppie: Array = []
			for k in v:
				coppie.append([_valore(k, ctx, prof + 1, false), _valore(v[k], ctx, prof + 1, false)])
			return {"$map": coppie}
		var o: Dictionary = {}
		for k in v:
			var x: Variant = _valore(v[k], ctx, prof + 1, false)
			if x != null:
				o[str(k)] = x
		return o
	return v


# ---------------------------------------------------------------- testo canonico

static func _hex_double(x: float) -> String:
	if x == 0.0:
		x = 0.0   # -0 e 0 sono lo stesso numero
	if _b.size() != 8:
		_b.resize(8)
	_b.encode_double(0, x)
	var s: String = ""
	for i in range(7, -1, -1):
		s += "%02x" % _b[i]
	return s


static func canonico(x: Variant) -> String:
	if x == null:
		return "n"
	if x is bool:
		return "T" if x else "F"
	if x is int or x is float:
		return "d" + _hex_double(float(x))
	if x is String:
		return "s%d:%s" % [(x as String).to_utf8_buffer().size(), x]
	if x is Array:
		var parti: PackedStringArray = PackedStringArray()
		for v in x:
			parti.append(canonico(v))
		return "[" + ",".join(parti) + "]"
	if x is Dictionary:
		if x.size() == 1 and x.has("$"):
			return "@" + str(x["$"])
		if x.size() == 1 and x.has("$set"):
			var ss: Array = []
			for c in x["$set"]:
				ss.append(canonico(c))
			ss.sort()
			return "S[" + ",".join(PackedStringArray(ss)) + "]"
		if x.size() == 1 and x.has("$map"):
			var ms: Array = []
			for c in x["$map"]:
				ms.append(canonico(c[0]) + ">" + canonico(c[1]))
			ms.sort()
			return "M[" + ",".join(PackedStringArray(ms)) + "]"
		var chiavi: Array = []
		for k in x:
			if x[k] != null:
				chiavi.append(str(k))
		chiavi.sort()
		var parti2: PackedStringArray = PackedStringArray()
		for k in chiavi:
			var val: Variant = x[k] if x.has(k) else x[int(k)]
			parti2.append(k + "=" + canonico(val))
		return "{" + ",".join(parti2) + "}"
	push_error("tipo non canonico: %s" % str(x))
	return "?"


static func impronta(stato: Variant) -> String:
	return canonico(stato).sha256_text()


# ---------------------------------------------------------------- riassunto di un fotogramma

static func _w(h: int, v: int) -> int:
	return Js.imul(h ^ (v & 0xFFFFFFFF), 16777619)


static func _d(h: int, x: float) -> int:
	if x == 0.0:
		x = 0.0
	if _b.size() != 8:
		_b.resize(8)
	_b.encode_double(0, x)
	h = _w(h, _b.decode_u32(4))
	return _w(h, _b.decode_u32(0))


static func riassunto(sim: MatchSim) -> int:
	var g: StatoPartita = sim.g
	var h: int = Js.int32(0x811c9dc5)
	h = _w(h, Js.hash_str(g.mode))
	h = _d(h, float(g.score[0]))
	h = _d(h, float(g.score[1]))
	h = _d(h, float(g.poss))
	h = _w(h, g.holder.t * 100 + g.holder.i + 1 if g.holder != null else 0)
	h = _d(h, float(g.disc["x"]))
	h = _d(h, float(g.disc["y"]))
	h = _d(h, float(g.disc["z"]))
	for team in [0, 1]:
		for p in sim.t[team]:
			h = _d(h, p.x)
			h = _d(h, p.y)
			h = _d(h, p.vx)
			h = _d(h, p.vy)
			h = _d(h, p.st)
	h = _w(h, 1 if g.flight != null else 0)
	if g.flight != null:
		h = _d(h, float(g.flight["t"]))
	return Js.uint32(h)
