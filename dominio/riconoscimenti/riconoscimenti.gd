class_name Riconoscimenti
extends RefCounted
## I Riconoscimenti: i badge di tutte le carriere (uno per campionato vinto e per difficolta', il podio dell'EUCF), quelli di Ultimate Team (primi 10 del mese) e
## quelli assegnati dall'amministratore. Valgono per il dispositivo, non per una carriera: il registro e' un dizionario {chiave: voce} che qui si legge e si
## cambia, e che il servizio salva. L'ora arriva da chi chiama (millisecondi). Elenchi: dati/json/riconoscimenti.json (esportati dalla PWA).
## PWA: 50-schermate/34-riconoscimenti.js

const DIFFICOLTA: Array[String] = ["easy", "med", "hard", "xtr"]   # RIC_DIFF

static var _per_chiave: Dictionary = {}
static var _per_chiave_pwa: bool = false   # con quale valore di `RegolePwa.solo_pwa` e' stata costruita la tabella


static func _t() -> Dictionary:
	return Dati.tabella("riconoscimenti")


## Solo app: i gruppi in cui la schermata divide i campionati. Women e Mixed sono elencati, tutto il resto e' Open.
const GRUPPO_WOMEN: Array[String] = ["IW", "BEW", "FRW", "DEW", "UKW", "UW"]
const GRUPPO_MIXED: Array[String] = ["IM", "UM"]


## Il gruppo di un campionato dalla sua chiave (IT, BEW, UM...): «open», «women» o «mixed».
static func gruppo(lk: String) -> String:
	if GRUPPO_WOMEN.has(lk):
		return "women"
	return "mixed" if GRUPPO_MIXED.has(lk) else "open"


## RIC_LG: i campionati, ognuno {k, name, rb, hang, comps}.
static func campionati() -> Array:
	return _t()["lg"] if RegolePwa.solo_pwa else BadgeLegheApp.con_nuovi(_t()["lg"])


## Solo app: il campionato ha un posto nell'EUCF? Lo hanno l'Italia, le leghe europee e le loro Women (la tabella dei paesi di `dati/json/europa.json`);
## USA, USA Women, USA Mixed e Italia Mixed non lo giocano, quindi i loro Riconoscimenti non mostrano il podio dell'EUCF.
static func ha_eucf(lk: String) -> bool:
	return (Dati.europa()["cc"] as Dictionary).has(lk)


## RIC_EU, RIC_UT, RIC_AL.
static func eu() -> Dictionary:
	return _t()["eu"]


static func ut() -> Dictionary:
	return _t()["ut"]


static func altro() -> Dictionary:
	return _t()["al"]


## RIC_COMP: i badge delle carriere (campionati ed EUCF), quelli che contano nel totale.
static func competizioni() -> Array:
	return _t()["comp"] if RegolePwa.solo_pwa else _t()["comp"] + BadgeLegheApp.competizioni()


static func materiali() -> Dictionary:
	return _t()["mat"]


## RIC_BY: la definizione di un badge dalla sua chiave ({} se non c'e').
static func def(chiave: String) -> Dictionary:
	if _per_chiave.is_empty() or _per_chiave_pwa != RegolePwa.solo_pwa:
		_per_chiave_pwa = RegolePwa.solo_pwa
		_per_chiave.clear()
		for c in competizioni() + ut()["comps"] + altro()["comps"]:
			_per_chiave[c["k"]] = c
	return _per_chiave.get(chiave, {})


## PWA: ricComp(id). La definizione del badge di una voce «chiave:difficolta'». Come nella PWA (slice fino all'ultimo «:»), senza «:» si toglie l'ultimo carattere:
## per questo «UT10» viene letto come «UT1» (difetto annotato in docs/DIFFERENZE-NOTE.md).
static func di_id(id: String) -> Dictionary:
	var i: int = id.rfind(":")
	return def(id.substr(0, i) if i >= 0 else id.left(-1))


## PWA: ricKeyOk(k).
static func chiave_valida(k: String) -> bool:
	return not di_id(k).is_empty() or (ut()["comps"] + altro()["comps"]).any(func(c: Dictionary) -> bool: return c["k"] == k)


## PWA: ricGive(comp), la parte del registro. Una volta sola per competizione e difficolta'; ritorna true se il badge e' nuovo.
static func dai(registro: Dictionary, comp: String, diff: Variant, squadra: String, stagione: int, ora: int) -> bool:
	if squadra == "" or def(comp).is_empty():
		return false
	var d: String = str(diff) if diff is String and DIFFICOLTA.has(diff) else "easy"
	var id: String = comp + ":" + d
	if registro.has(id):
		return false
	registro[id] = {"t": squadra, "s": stagione, "at": ora, "nw": 1}
	return true


## Espande anche i risultati storici. Ogni voce conserva il primo sblocco
## e il proprio stato di lettura. I badge online e speciali restano separati.
static func completa_podio_e_difficolta(registro: Dictionary) -> void:
	var ids: Array = registro.keys()
	var valide: Dictionary = {}
	for c in competizioni():
		valide[c["k"]] = true
	for id in ids:
		var parti: PackedStringArray = str(id).split(":")
		if parti.size() != 2 or not valide.has(parti[0]) or not registro[id] is Dictionary:
			continue
		var livello: int = DIFFICOLTA.find(parti[1])
		var podio: Array = ["E1", "E2", "E3"]
		var premi: Array = podio.slice(podio.find(parti[0])) if podio.has(parti[0]) else [parti[0]]
		for premio in premi:
			for i in range(livello + 1):
				var chiave: String = premio + ":" + DIFFICOLTA[i]
				if not registro.has(chiave):
					registro[chiave] = registro[id].duplicate(true)
					registro[chiave]["nw"] = 1


## PWA: ricUtGive(pos,season,name). Posizione di fine mese (1, 2, 3 o 10), mese e nome online: un mese conta una volta sola, lo stesso badge si somma.
static func dai_mese(registro: Dictionary, pos: int, stagione: String, nome: String, ora: int) -> bool:
	var c: Dictionary = def("UT" + str(pos))
	if c.is_empty() or not ClassificaUt.uto_season_ok(stagione):
		return false
	var w: Dictionary = (registro.get(c["k"], {"n": 0, "m": []}) as Dictionary)
	if not (w.get("m") is Array):
		w["m"] = []
	for x in ut()["comps"]:
		var v: Variant = registro.get(x["k"])
		if v is Dictionary and v.get("m") is Array and (v["m"] as Array).has(stagione):
			return false
	(w["m"] as Array).append(stagione)
	w["n"] = (w["m"] as Array).size()
	w["t"] = ClassificaUt.uto_name(nome)
	w["at"] = ora
	w["nw"] = 1
	registro[c["k"]] = w
	return true


## PWA: ricBtn(), il numero del pulsante: quanti badge ci sono (quelli di Ultimate Team contano le volte).
static func quanti(registro: Dictionary) -> int:
	var n: int = 0
	for k in registro:
		if chiave_valida(k):
			n += 1 if not di_id(k).is_empty() else int((registro[k] as Dictionary).get("n", 0))
	return n


static func ha_novita(registro: Dictionary) -> bool:
	return registro.keys().any(func(k: String) -> bool: return chiave_valida(k) and Js.vero((registro[k] as Dictionary).get("nw")))


## PWA: ricClose(). Quelli nuovi smettono di brillare quando li hai visti; true se qualcosa e' cambiato.
static func segna_visti(registro: Dictionary) -> bool:
	var cambiato: bool = false
	for k in registro:
		var v: Variant = registro[k]
		if v is Dictionary and Js.vero(v.get("nw")):
			v.erase("nw")
			cambiato = true
	return cambiato
