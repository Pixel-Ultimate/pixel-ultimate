class_name EquipaggiamentoUt
extends RefCounted
## Ultimate Team · equipaggiamento: modello (puro calcolo). PWA: EQ_ITEMS, EQ_RAR, EQ_PLUS, EQ_DUP, EQ_PQ, EQ_PK, eqCode, EQ_KIT_COL, EQ_KIT_HOT, EQ_KIT_PAT, EQ_KIT0, eqInit, eqHas, eqBonus, eqApply, eqDraw,
## eqGain, eqPatHit (10-sim/25-ut-equipaggiamento.js); utEqOpen (40-modalita/07-ut-equipaggiamento.js).
## Sei accessori, ognuno alza una statistica di TUTTA la squadra (titolari e riserve) finche' e' equipaggiato; ognuno esiste in tre rarita' (Comune, Raro, Epico) con bonus EQ_PLUS. Lo stato (`ut["eq"]`):
##   own: {chiave: maschera di bit delle rarita' possedute (bit 0 Comune, 1 Raro, 2 Epico)}; on: {chiave: rarita' equipaggiata} (assente = posto vuoto);
##   kit: {s, p, c, b, m}: colori di maglia, pantaloncini, calzettoni e secondo colore della maglia (tavolozza EQ_KIT_COL) e motivo della maglia (EQ_KIT_PAT).
## I pacchetti equipaggiamento stanno in ut["packs"] come gli altri, con il ruolo 3: qualita' + 10 x accessori + 300.

const EQ_ITEMS: Array = [
	{"k": "boot", "n": "Scarpini", "st": "sca"},
	{"k": "drink", "n": "Energy drink", "st": "res"},
	{"k": "coach", "n": "Coach", "st": "vis"},
	{"k": "glove", "n": "Guantini", "st": "lan"},
	{"k": "band", "n": "Fascia da braccio", "st": "spa"},
	{"k": "prep", "n": "Preparatore atletico", "st": "sal"},
]
const EQ_RAR: Array = [["Comune", "com"], ["Raro", "rar"], ["Epico", "epi"]]
const EQ_PLUS: Array = [3, 6, 9]   # bonus alla statistica per rarita': un set completo di Epici vale circa +5 di Overall
const EQ_DUP: Array = [15, 40, 100]   # gettoni per un doppione (un accessorio con la stessa rarita' che hai gia')
## probabilita' (%) di Comune, Raro, Epico per qualita' del pacchetto (1 = Negozio, 2-6 = premi sempre migliori); dalla 3 almeno un Raro, dalla 6 almeno un Epico
const EQ_PQ: Array = [[85.0, 14.0, 1.0], [75.0, 22.0, 3.0], [62.0, 31.0, 7.0], [50.0, 39.0, 11.0], [38.0, 46.0, 16.0], [25.0, 52.0, 23.0], [0.0, 60.0, 40.0]]
const EQ_PK: int = 3   # ruolo dei pacchetti equipaggiamento nel numero del pacchetto
const EQ_KIT_COL: Array = ["#2f7bff", "#e8383d", "#ff8a1f", "#2fbf5a", "#9be22d", "#ffd23f", "#8a4dff", "#f2f5fa", "#8d97ab", "#101827"]
const EQ_KIT_HOT: Array = ["#e8383d", "#ff8a1f"]   # con la maglia rossa o arancione l'avversaria, di solito in rosso, si cambia
const EQ_KIT_PAT: Array = [["uni", "Tinta unita"], ["str", "Strisce"], ["rig", "Righe"], ["fas", "Fascia"], ["dia", "Diagonale"], ["met", "Metà"]]
const EQ_KIT0: Dictionary = {"s": "#2f7bff", "p": "#f2f5fa", "c": "#2f7bff", "b": "#f2f5fa", "m": "uni"}
const EQ_KIT_ORO: Dictionary = {"s": "#282331", "p": "#282331", "c": "#ffcb3d", "b": "#ffcb3d", "m": "oro"}   # la divisa Oro Nero sul manichino (KIT_ORO in campo)


const GEMME_VITTORIA: int = 20
const GEMME_SCONFITTA: int = 5
const SKIN_TIFOSO: String = "tifoso"
const KIT_TIFOSO: Dictionary = {"s": "#dca87f", "p": "#e9c252", "c": "#e9c252", "b": "#dca87f", "m": "uni"}

const SKIN: Dictionary = {
	"blu": ["Blu standard", 0], "colori": ["Colori divisa", 100],
	"robot": ["Robot", 450], "scheletro": ["Scheletro", 500], "pirata": ["Pirata", 350],
	"astronauta": ["Astronauta", 600], "alieno": ["Alieno", 700], "drago": ["Dragone", 900],
	SKIN_TIFOSO: ["Tifoso", 0],
}


static func gemme_partita(e: Dictionary, vittoria: bool) -> int:
	var premio: int = GEMME_VITTORIA if vittoria else GEMME_SCONFITTA
	e["gemme"] = int(e.get("gemme", 0)) + premio
	return premio


static func scegli_skin(e: Dictionary, id: String, gratuito: bool = false) -> bool:
	if not SKIN.has(id):
		return false
	if id != "blu" and not e["skin_own"].has(id):
		if id == SKIN_TIFOSO:
			return false
		var prezzo: int = SKIN[id][1]
		if not gratuito:
			if int(e["gemme"]) < prezzo:
				return false
			e["gemme"] -= prezzo
		e["skin_own"].append(id)
	e["skin"] = id
	return true


static func divisa(e: Dictionary) -> Dictionary:
	match e.get("skin"):
		"colori": return e["kit"]
		SKIN_TIFOSO: return e["kit"] if e.get("skin_own", []).has("colori") else KIT_TIFOSO
		_: return e["kit"] if e.get("skin", "blu") != "blu" and e.get("skin_own", []).has("colori") else EQ_KIT0


## PWA: eqCode(q,n). Il numero di un pacchetto equipaggiamento: qualita' + 10 x accessori + 300.
static func eq_code(q: int, n: int) -> int:
	return clampi(q, 0, 6) + 10 * clampi(n, 1, 9) + 100 * EQ_PK


## PWA: eqInit(o). Lo stato valido anche da un salvataggio vecchio o rovinato.
static func eq_init(o: Variant = null) -> Dictionary:
	var e: Dictionary = {"own": {}, "on": {}, "kit": EQ_KIT0.duplicate(), "gemme": 0, "skin": "blu", "skin_own": []}
	if o is Dictionary:
		e["gemme"] = maxi(0, int(o.get("gemme", 0)))
		var possedute: Variant = o.get("skin_own")
		if possedute is Array:
			for id in possedute:
				if id is String and id != "blu" and SKIN.has(id) and not e["skin_own"].has(id):
					e["skin_own"].append(id)
		var attiva: Variant = o.get("skin")
		if e["skin_own"].has(attiva):
			e["skin"] = attiva
		for it in EQ_ITEMS:
			var k: String = it["k"]
			var own: Variant = o.get("own")
			var m: int = int(own.get(k, 0)) if own is Dictionary else 0
			if m & 7 != 0:
				e["own"][k] = m & 7
			var on: Variant = o.get("on")
			var r: Variant = on.get(k) if on is Dictionary else null
			if r != null and float(r) >= 0.0 and float(r) < 3.0 and ((int(e["own"].get(k, 0)) >> int(r)) & 1) == 1:
				e["on"][k] = int(r)
		var kit: Variant = o.get("kit")
		if kit is Dictionary:
			for z in ["s", "p", "c", "b"]:
				if EQ_KIT_COL.has(kit.get(z)):
					e["kit"][z] = kit[z]
			if EQ_KIT_PAT.any(func(x: Array) -> bool: return x[0] == kit.get("m")):
				e["kit"]["m"] = kit["m"]
	return e


## PWA: eqHas(e,k,r).
static func eq_has(e: Variant, k: String, r: int) -> bool:
	return e is Dictionary and e.get("own") is Dictionary and ((int(e["own"].get(k, 0)) >> r) & 1) == 1


## PWA: eqBonus(e). Il bonus alle statistiche degli accessori equipaggiati: {sca: 9, vis: 3, ...}.
static func eq_bonus(e: Variant) -> Dictionary:
	var b: Dictionary = {}
	if not (e is Dictionary) or not (e.get("on") is Dictionary):
		return b
	for it in EQ_ITEMS:
		var r: Variant = e["on"].get(it["k"])
		if r != null and int(r) >= 0 and int(r) < 3 and eq_has(e, it["k"], int(r)):
			b[it["st"]] = int(b.get(it["st"], 0)) + int(EQ_PLUS[int(r)])
	return b


## PWA: eqApply(p,e). Copia del giocatore con il bonus (la carta resta com'e': il bonus vale solo finche' l'accessorio e' equipaggiato).
static func eq_apply(p: Dictionary, e: Variant) -> Dictionary:
	var b: Dictionary = eq_bonus(e)
	if b.is_empty():
		return p
	var s: Dictionary = (p["s"] as Dictionary).duplicate()
	for k in b:
		s[k] = mini(99, int(s[k]) + int(b[k]))
	var out: Dictionary = p.duplicate()
	out["s"] = s
	return out


## PWA: eqDraw(q,n,rng). Pesca gli accessori di un pacchetto: n diversi tra loro, con le rarita' della qualita' q.
static func eq_draw(q: int, n: int, rng: Rng) -> Array:
	var t: Array = EQ_PQ[clampi(q, 0, 6)]
	var keys: Array = EQ_ITEMS.map(func(it: Dictionary) -> String: return it["k"])
	var out: Array = []
	n = clampi(n, 1, EQ_ITEMS.size())
	for i in n:
		var k: String = keys.pop_at(int(floorf(rng.prossimo() * keys.size())))
		var x: float = rng.prossimo() * 100.0
		var r: int = 0
		while r < 2 and x >= float(t[r]):
			x -= float(t[r])
			r += 1
		out.append({"eq": true, "k": k, "r": r})
	var raise: Callable = func(minimo: int) -> void:
		var mx: int = 0
		for o in out:
			mx = maxi(mx, int(o["r"]))
		if mx < minimo:
			var j: int = 0
			for i in range(1, n):
				if out[i]["r"] < out[j]["r"]:
					j = i
			out[j]["r"] = minimo
	if q >= 3:
		raise.call(1)
	if q >= 6:
		raise.call(2)
	return out


## PWA: eqGain(e,items). Mette gli accessori nella collezione: un doppione diventa gettoni; uno nuovo si equipaggia da solo se e' meglio di quello che indossi.
## Ritorna i gettoni dei doppioni; su ogni accessorio scrive dup (era un doppione) e wear (e' stato equipaggiato).
static func eq_gain(e: Dictionary, items: Array) -> int:
	var coins: int = 0
	for o in items:
		if eq_has(e, o["k"], int(o["r"])):
			o["dup"] = true
			coins += int(EQ_DUP[int(o["r"])])
			continue
		e["own"][o["k"]] = int(e["own"].get(o["k"], 0)) | (1 << int(o["r"]))
		var cur: Variant = e["on"].get(o["k"])
		if cur == null or int(cur) < int(o["r"]):
			e["on"][o["k"]] = int(o["r"])
			o["wear"] = true
	return coins


## PWA: eqPatHit(m,u,v). Il punto (u da sinistra a destra, v dalle spalle in giu', entrambi 0-1) e' del secondo colore del motivo della maglia?
static func eq_pat_hit(m: String, u: float, v: float) -> bool:
	match m:
		"str":
			return int(floorf(u * 6.0)) % 2 == 1
		"rig":
			return int(floorf(v * 6.0)) % 2 == 1
		"fas":
			return v >= 0.34 and v < 0.62
		"dia":
			return absf(u - v) < 0.17
		"met":
			return u >= 0.5
		"oro":   # divisa Oro Nero: gallone a V e rombo sul petto (non si sceglie: la da' l'amministratore)
			return absf(v - (0.62 - absf(u - 0.5) * 0.9)) < 0.09 or absf(u - 0.5) * 1.4 + absf(v - 0.22) < 0.16
	return false


## PWA: eqItem(k).
static func eq_item(k: String) -> Dictionary:
	for it in EQ_ITEMS:
		if it["k"] == k:
			return it
	return {}


## PWA: utEqOpen(v). Apre un pacchetto equipaggiamento: gli accessori entrano nella collezione, i doppioni diventano gettoni. Ritorna gli accessori; scrive ut["eqMsg"].
static func ut_eq_open(ut: Dictionary, v: int, rng: Rng) -> Array:
	var it: Array = eq_draw(CarteUt.ut_pk_q(v), CarteUt.ut_pack_size(v, (ut["col"] as Array).is_empty()), rng)
	var c: int = eq_gain(ut["eq"], it)
	ut["coins"] = int(ut["coins"]) + c
	var nw: int = it.filter(func(o: Dictionary) -> bool: return Js.vero(o.get("wear"))).size()
	var m: String = ""
	if nw != 0:
		m = ("Un accessorio nuovo è già equipaggiato" if nw == 1 else "%d accessori nuovi sono già equipaggiati" % nw) + ": li trovi in Equipaggiamento."
	if c != 0:
		m += " Doppioni: +%d gettoni." % c
	ut["eqMsg"] = m
	return it
