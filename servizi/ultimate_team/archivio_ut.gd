class_name ArchivioUt
extends RefCounted
## Il salvataggio di Ultimate Team su file (servizio `Salvataggi`: involucro versionato, impronta SHA-256, scrittura atomica, copie). PWA: utSave/utLoad con le chiavi «ultimate-ut» (torneo contro il computer),
## «ultimate-ut-real» (Real player) e «ultimate-ut-eroi» (Superpoteri). Le tre squadre sono separate: i Superpoteri giocano con quella di Real player e hanno un salvataggio loro per eroi, gettoni e traguardi.
## Non si importano i salvataggi della PWA (decisione di progetto).

const TIPO_COMPUTER: String = "ut"
const TIPO_REAL: String = "ut_real"
const TIPO_EROI: String = "ut_eroi"
const VERSIONE_EROI: int = 3
const TIPO_COSMETICI: String = "cosmetici"
const VERSIONE_COSMETICI: int = 1
const ESITO: String = "ut_esito"
const PROFILO: String = "ut_profilo"
const PROFILO_EROI: String = "ut_profilo_eroi"
const OBIETTIVI: String = "ut_obiettivi"
const VERSIONI: Dictionary = {
	TIPO_REAL: UltimateTeam.UT_SAVE_V, TIPO_COMPUTER: UltimateTeam.UT_SAVE_V,
	TIPO_EROI: VERSIONE_EROI, TIPO_COSMETICI: VERSIONE_COSMETICI,
	PROFILO: 1, PROFILO_EROI: 1, OBIETTIVI: 1,
}

static var cartella: String = Salvataggi.CARTELLA


static func percorso(tipo: String) -> String:
	return cartella + tipo + ".json"


## Nessun file: prima apertura. Un archivio presente ma illeggibile non deve diventare una squadra vuota.
static func _leggi(tipo: String) -> Variant:
	var r: Dictionary = Salvataggi.leggi(tipo, percorso(tipo), VERSIONI[tipo])
	if r["ok"] and r["contenuto"] is Dictionary:
		return r["contenuto"]
	return false if Salvataggi.esiste(percorso(tipo)) else null


static func carica(rp: bool, hm: bool, rng: Rng) -> Dictionary:
	if recupera_risultato() != OK:
		return {}
	var squadra: Variant = _leggi(TIPO_REAL if rp or hm else TIPO_COMPUTER)
	if squadra != null and (not squadra is Dictionary or not squadra.get("col") is Array):
		return {}
	var ut: Dictionary = UltimateTeam.da_dizionario(squadra)
	ut["rp"] = rp
	if hm:
		var eroi: Variant = _leggi(TIPO_EROI)
		if eroi is bool:
			return {}
		ut = EroiUt.da_dizionario(ut, eroi, rng)
	return ut if aggiorna_cosmetici(ut) == OK else {}


static func _solo_cosmetici(dati: Variant) -> Dictionary:
	var e: Dictionary = EquipaggiamentoUt.eq_init(dati)
	return {"gemme": e["gemme"], "skin": e["skin"], "skin_own": e["skin_own"], "kit": e["kit"]}


## Il portafoglio è comune. Prima scrittura: somma i saldi dei due vecchi archivi e unisce gli acquisti.
## Superpoteri condivideva già l'equipaggiamento di Real player.
static func cosmetici() -> Dictionary:
	if recupera_risultato() != OK:
		return {}
	var dati: Variant = _leggi(TIPO_COSMETICI)
	if dati is bool:
		return {}
	if dati is Dictionary:
		return _solo_cosmetici(dati)
	var comune: Dictionary = _solo_cosmetici(null)
	var ultimo: int = -1
	for tipo in [TIPO_COMPUTER, TIPO_REAL]:
		var ut: Variant = _leggi(tipo)
		if ut is bool:
			return {}
		if not ut is Dictionary:
			continue
		var e: Dictionary = _solo_cosmetici(ut.get("eq"))
		comune["gemme"] += e["gemme"]
		for skin in e["skin_own"]:
			if not comune["skin_own"].has(skin):
				comune["skin_own"].append(skin)
		var data: int = FileAccess.get_modified_time(percorso(tipo))
		if data >= ultimo:
			ultimo = data
			comune["skin"] = e["skin"]
			comune["kit"] = e["kit"]
	return comune


static func _collega_cosmetici(ut: Dictionary, comune: Dictionary) -> void:
	(ut["eq"] as Dictionary).merge(comune.duplicate(true), true)
	ut["_cosmetici_base"] = comune.duplicate(true)


static func aggiorna_cosmetici(ut: Dictionary) -> Error:
	var comune: Dictionary = cosmetici()
	if comune.is_empty():
		return ERR_FILE_CANT_READ
	_collega_cosmetici(ut, comune)
	return OK


## Sincronizza solo le modifiche locali, così un premio vinto fuori da Ultimate Team
## resta disponibile anche se una rosa era già aperta in memoria.
static func _prepara_cosmetici(ut: Dictionary, dati: Dictionary) -> Error:
	var comune: Dictionary = cosmetici()
	if comune.is_empty():
		return ERR_FILE_CANT_READ
	var base: Dictionary = ut.get("_cosmetici_base", _solo_cosmetici(null))
	var e: Dictionary = _solo_cosmetici(ut["eq"])
	var variazione: int = int(e["gemme"]) - int(base["gemme"])
	if variazione < -int(comune["gemme"]):
		return ERR_INVALID_DATA
	var prima: Dictionary = comune.duplicate(true)
	comune["gemme"] += variazione
	for skin in e["skin_own"]:
		if not comune["skin_own"].has(skin):
			comune["skin_own"].append(skin)
	for chiave in ["skin", "kit"]:
		if e[chiave] != base[chiave]:
			comune[chiave] = e[chiave]
	if comune != prima or not FileAccess.file_exists(percorso(TIPO_COSMETICI)):
		dati[TIPO_COSMETICI] = comune
	else:
		_collega_cosmetici(ut, comune)
	return OK


static func gemme_partita(vittoria: bool) -> Error:
	var comune: Dictionary = cosmetici()
	if comune.is_empty():
		return ERR_FILE_CANT_READ
	EquipaggiamentoUt.gemme_partita(comune, vittoria)
	return Salvataggi.scrivi(TIPO_COSMETICI, percorso(TIPO_COSMETICI), comune, VERSIONE_COSMETICI)


## Salva lo stato della modalita'. Nei Superpoteri la squadra va nel salvataggio di Real player (senza gli eroi, e solo se la squadra c'e' gia': nasce li') e il resto in quello degli eroi.
static func salva(ut: Dictionary, risultato: bool = false, dati: Dictionary = {}, cartella_online: String = "") -> Error:
	if risultato and FileAccess.file_exists(percorso(ESITO)):
		var recupero: Error = recupera_risultato(cartella_online)
		return aggiorna_cosmetici(ut) if recupero == OK else recupero
	var errore: Error = _prepara_cosmetici(ut, dati)
	if errore != OK:
		return errore
	if Js.vero(ut.get("hm")):
		var r: Variant = _leggi(TIPO_REAL)
		if r is bool:
			return ERR_FILE_CANT_READ
		if r is Dictionary and r.get("col") is Array:
			r["col"] = (ut["col"] as Array).map(func(c: Dictionary) -> Dictionary:
				var o: Dictionary = c.duplicate(true)
				o.erase("hk")
				return o)
			r["sel"] = ut["sel"]
			r["selD"] = UltimateTeam.difesa(ut)
			r["manual"] = ut["manual"]
			r["eq"] = ut["eq"]
			dati[TIPO_REAL] = r
		dati[TIPO_EROI] = EroiUt.a_dizionario(ut)
	else:
		var tipo: String = TIPO_REAL if Js.vero(ut.get("rp")) else TIPO_COMPUTER
		dati[tipo] = UltimateTeam.a_dizionario(ut)
	# Solo a fine partita. Prima di toccare i singoli file rendiamo recuperabili tutti
	# i saldi finali. Anche dopo una chiusura non si ricalcolano punti o premi.
	var file_pronti: Dictionary = {}
	for tipo in dati:
		if not VERSIONI.has(tipo) or not dati[tipo] is Dictionary:
			return ERR_INVALID_DATA
		file_pronti[tipo] = Salvataggi.prepara(tipo, dati[tipo], VERSIONI[tipo], "", risultato)
	if risultato:
		errore = Salvataggi.scrivi(ESITO, percorso(ESITO), file_pronti, 1, "", true)
		if errore != OK:
			return errore
	errore = _scrivi(file_pronti, cartella_online, ut, dati, risultato)
	if errore == OK and risultato:
		return Salvataggi.elimina(percorso(ESITO))
	return errore


static func recupera_risultato(cartella_online: String = "") -> Error:
	if not FileAccess.file_exists(percorso(ESITO)):
		return OK
	var r: Dictionary = Salvataggi.leggi(ESITO, percorso(ESITO), 1)
	if not r["ok"] or not r["contenuto"] is Dictionary:
		return ERR_FILE_CORRUPT
	var e: Error = _scrivi(r["contenuto"], cartella_online, {})
	return Salvataggi.elimina(percorso(ESITO)) if e == OK else e


static func _scrivi(dati: Dictionary, cartella_online: String, ut: Dictionary, originali: Dictionary = {}, appena_preparati: bool = false) -> Error:
	for tipo in dati:
		if not VERSIONI.has(tipo) or not dati[tipo] is String:
			return ERR_FILE_CORRUPT
	for tipo in dati:
		var file: String = percorso(tipo)
		if not cartella_online.is_empty() and tipo in [PROFILO, PROFILO_EROI, OBIETTIVI]:
			file = cartella_online + tipo + ".json"
		if ut.is_empty() and FileAccess.file_exists(file) and FileAccess.get_sha256(file) == (dati[tipo] as String).sha256_text():
			continue   # file già confermato prima dell'interruzione
		var e: Error = Salvataggi.scrivi_preparato(tipo, file, dati[tipo], VERSIONI[tipo], appena_preparati)
		if e != OK:
			return e
		if tipo == TIPO_COSMETICI and not ut.is_empty():
			_collega_cosmetici(ut, originali[tipo])
	return OK


## Cancella un salvataggio (solo su richiesta esplicita del giocatore).
static func elimina(tipo: String) -> void:
	Salvataggi.elimina(percorso(tipo))
