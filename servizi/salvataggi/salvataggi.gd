class_name Salvataggi
extends RefCounted
## Il sistema di salvataggio nativo (piano, sezione 9): un file JSON con un involucro versionato e l'impronta SHA-256 del contenuto, scrittura atomica con copie a rotazione e lettura che
## recupera da una copia se il file principale e' rotto. Non importa i salvataggi della PWA. Tutti i metodi sono statici: i percorsi li decide chi chiama (di solito in user://salvataggi/).
##
## Involucro: {formato: «pixel-ultimate», tipo, v (versione dei dati di quel tipo), app, salvato (ms), sha256, contenuto}.
## Scrittura: contenuto -> nome.tmp (riletto e confrontato) -> il vecchio file diventa .bak1 (e .bak1 -> .bak2 -> .bak3) -> .tmp prende il posto del file. Un principale illeggibile non entra nella rotazione: si tiene
## da parte come .rotto, cosi' le copie buone non si perdono. Dopo la lettura JSON i campi interi tornano `int` con `interi()` (Godot legge tutti i numeri come decimali).

const FORMATO: String = "pixel-ultimate"
const COPIE: int = 3
const CARTELLA: String = "user://salvataggi/"

const LIMITE_FILE_VERIFICATI: int = 16
static var _file_verificati: Dictionary[String, Array] = {}
static var _mutex_file_verificati: Mutex = Mutex.new()

const LIMITE_DECIMALI: int = 2048
const MARCA_DECIMALE: String = "§d:"   # prefisso dei decimali salvati come bit esatti (vedi codifica)


## Il JSON di Godot scrive e legge i decimali con circa 15 cifre: 0.1+0.2 tornerebbe 0.3 e una carriera lunga si sposterebbe a ogni salvataggio.
## I decimali che non tornano uguali dopo scrittura e lettura si salvano quindi come testo «§d:» + i 16 caratteri esadecimali dei loro bit; gli altri restano numeri normali (file leggibili, campioni vecchi validi).
static func codifica(v: Variant) -> Variant:
	return _codifica(v, {})


## Con `copia` spento un contenitore in cui non c'e' niente da cambiare resta lo stesso oggetto, senza copie: e' il caso di quasi tutta una carriera, che si salva a ogni scelta
## del giocatore. Serve solo a chi scrive subito il testo (`prepara`): l'originale non si tocca mai.
static func _codifica(v: Variant, decimali: Dictionary[float, Variant], normalizza: bool = false, copia: bool = true) -> Variant:
	var tipo: int = typeof(v)
	if tipo == TYPE_DICTIONARY:
		var d: Dictionary = v
		var mia: bool = copia
		if copia:
			d = {}
			d.merge(v)
		for k: Variant in v:
			var x: Variant = v[k]
			var t: int = typeof(x)
			var y: Variant
			if t == TYPE_FLOAT:
				y = _codifica_decimale(x, decimali, normalizza)
				if typeof(y) == TYPE_FLOAT:
					continue
			elif t == TYPE_DICTIONARY or t == TYPE_ARRAY:
				y = _codifica(x, decimali, normalizza, copia)
				if is_same(x, y):
					continue
			else:
				continue
			if not mia:
				d = {}
				d.merge(v)
				mia = true
			d[k] = y
		return d
	if tipo == TYPE_ARRAY:
		var a: Array = v
		var mia: bool = copia
		if copia:
			a = []
			a.assign(v)
		for i in (v as Array).size():
			var x: Variant = v[i]
			var t: int = typeof(x)
			var y: Variant
			if t == TYPE_FLOAT:
				y = _codifica_decimale(x, decimali, normalizza)
				if typeof(y) == TYPE_FLOAT:
					continue
			elif t == TYPE_DICTIONARY or t == TYPE_ARRAY:
				y = _codifica(x, decimali, normalizza, copia)
				if is_same(x, y):
					continue
			else:
				continue
			if not mia:
				a = []
				a.assign(v)
				mia = true
			a[i] = y
		return a
	return _codifica_decimale(v, decimali, normalizza) if tipo == TYPE_FLOAT else v


static func _codifica_decimale(f: float, decimali: Dictionary[float, Variant], normalizza: bool) -> Variant:
	var finito: bool = is_finite(f)
	# Stessa rappresentazione di Js.interi per il documento compatto.
	if normalizza and finito and f == floorf(f) and absf(f) < 9007199254740992.0:
		return int(f)
	if finito:
		var precedente: Variant = decimali.get(f)
		if precedente != null:
			return precedente if precedente is String else f
	var codice: Variant = f
	if not finito or float(JSON.parse_string("[" + JSON.stringify(f) + "]")[0]) != f:
		var b: PackedByteArray = PackedByteArray()
		b.resize(8)
		b.encode_double(0, f)
		codice = MARCA_DECIMALE + b.hex_encode()
	# I decimali ricorrenti condividono la verifica per questa sola scrittura.
	if finito and decimali.size() < LIMITE_DECIMALI:
		decimali[f] = codice
	return codice


## Il contrario di codifica: rimette i decimali esatti al posto del testo con i bit.
## Ritorna una copia; con `in_sede` cambia direttamente il contenuto ricevuto (appena letto dal file).
static func decodifica(v: Variant, in_sede: bool = false) -> Variant:
	var tipo: int = typeof(v)
	if tipo == TYPE_DICTIONARY:
		var d: Dictionary = v
		if not in_sede:
			d = {}
			d.merge(v)
		for k: Variant in d:
			var x: Variant = d[k]
			var t: int = typeof(x)
			if t == TYPE_STRING:
				if x.begins_with(MARCA_DECIMALE):
					d[k] = _decodifica_testo(x)
			elif t == TYPE_DICTIONARY or t == TYPE_ARRAY:
				d[k] = decodifica(x, in_sede)
		return d
	if tipo == TYPE_ARRAY:
		var a: Array = v
		if not in_sede:
			a = []
			a.assign(v)
		for i in a.size():
			var x: Variant = a[i]
			var t: int = typeof(x)
			if t == TYPE_STRING:
				if x.begins_with(MARCA_DECIMALE):
					a[i] = _decodifica_testo(x)
			elif t == TYPE_DICTIONARY or t == TYPE_ARRAY:
				a[i] = decodifica(x, in_sede)
		return a
	return _decodifica_testo(v) if tipo == TYPE_STRING else v


static func _decodifica_testo(v: String) -> Variant:
	if v.begins_with(MARCA_DECIMALE) and v.length() == MARCA_DECIMALE.length() + 16:
		return v.substr(MARCA_DECIMALE.length()).hex_decode().decode_double(0)
	return v


## L'impronta di un contenuto: SHA-256 del JSON con le chiavi in ordine (uguale per lo stesso contenuto, qualunque sia l'ordine di inserimento).
## I numeri interi si normalizzano prima: dopo la lettura JSON sono decimali (7.0) e senza questo passo l'impronta cambierebbe.
static func impronta(contenuto: Variant) -> String:
	return JSON.stringify(interi(contenuto), "", true).sha256_text()


static func _percorso_copia(percorso: String, n: int) -> String:
	return "%s.bak%d" % [percorso, n]


static func _assoluto(percorso: String) -> String:
	return ProjectSettings.globalize_path(percorso)


## Scrive un salvataggio in modo atomico. versione = SALVATAGGIO_V del tipo. Ritorna OK o l'errore.
static func scrivi(tipo: String, percorso: String, contenuto: Variant, versione: int, app: String = "", compatto: bool = false) -> Error:
	return scrivi_preparato(tipo, percorso, prepara(tipo, contenuto, versione, app, compatto), versione)


## La ricevuta e il file finale condividono la stessa serializzazione.
static func prepara(tipo: String, contenuto: Variant, versione: int, app: String = "", compatto: bool = false) -> String:
	var involucro: Dictionary = {"formato": FORMATO, "tipo": tipo, "v": versione, "app": app, "salvato": int(Time.get_unix_time_from_system() * 1000.0)}
	if compatto:
		# Il contenuto canonico serve sia all'impronta sia al file. Evita una
		# seconda copia dell'intera carriera e una seconda serializzazione.
		var corpo: String = JSON.stringify(_codifica(contenuto, {}, true, false), "", true)
		involucro["sha256"] = corpo.sha256_text()
		var intestazione: String = JSON.stringify(involucro, "", true)
		return intestazione.trim_suffix("}") + ',"contenuto":' + corpo + "}\n"
	var cod: Variant = _codifica(contenuto, {}, false, false)
	involucro["sha256"] = impronta(cod)
	involucro["contenuto"] = cod
	return JSON.stringify(involucro, "\t", true) + "\n"


static func scrivi_preparato(tipo: String, percorso: String, testo: String, versione: int, da_ricevuta_verificata: bool = false) -> Error:
	var esito: Error = DirAccess.make_dir_recursive_absolute(_assoluto(percorso).get_base_dir())
	if esito != OK:
		return esito
	var tmp: String = percorso + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var scritto: bool = f.store_string(testo)
	f.flush()
	esito = f.get_error()
	f.close()
	if not scritto or esito != OK:
		return ERR_FILE_CANT_WRITE
	# Confronta tutti i byte, involucro compreso. Per i documenti appena generati e
	# già riletti nella ricevuta basta questo confronto. Al riavvio si verifica anche il JSON.
	var sha_file: String = testo.sha256_text()
	var valido: bool = FileAccess.get_sha256(tmp) == sha_file
	if valido and not da_ricevuta_verificata:
		var letto: Dictionary = _leggi_file(tmp, tipo, false)
		valido = letto["ok"] and letto["v"] == versione
	if not valido:
		DirAccess.remove_absolute(_assoluto(tmp))
		return ERR_FILE_CORRUPT
	if FileAccess.file_exists(percorso):
		esito = _conserva_precedente(percorso, tipo, versione)
		if esito != OK:
			DirAccess.remove_absolute(_assoluto(tmp))
			return esito
	esito = DirAccess.rename_absolute(_assoluto(tmp), _assoluto(percorso))
	if esito == OK:
		_mutex_file_verificati.lock()
		_file_verificati.erase(percorso)
		if _file_verificati.size() >= LIMITE_FILE_VERIFICATI:
			_file_verificati.erase(_file_verificati.keys()[0])
		_file_verificati[percorso] = [tipo, sha_file, versione]
		_mutex_file_verificati.unlock()
	return esito


## Un file già verificato si riconosce dai byte effettivi. Se sono cambiati,
## si controlla l'involucro prima di ammetterlo tra le copie.
static func _conserva_precedente(percorso: String, tipo: String, versione: int) -> Error:
	_mutex_file_verificati.lock()
	var noto: Array = _file_verificati.get(percorso, [])
	_mutex_file_verificati.unlock()
	var precedente: int
	if not noto.is_empty() and noto[0] == tipo and FileAccess.get_sha256(percorso) == noto[1]:
		precedente = noto[2]
	else:
		var r: Dictionary = _leggi_file(percorso, tipo, false)
		if not r["ok"]:
			return DirAccess.copy_absolute(_assoluto(percorso), _assoluto(percorso + ".rotto"))
		precedente = r["v"]
	if precedente > versione:
		return ERR_UNAVAILABLE
	if DirAccess.dir_exists_absolute(_assoluto(_percorso_copia(percorso, 1))):
		return ERR_FILE_CANT_WRITE
	for n in range(COPIE, 1, -1):
		var da: String = _percorso_copia(percorso, n - 1)
		if FileAccess.file_exists(da):
			var e: Error = DirAccess.rename_absolute(_assoluto(da), _assoluto(_percorso_copia(percorso, n)))
			if e != OK:
				return e
	# Il principale resta al suo posto fino alla sostituzione atomica con il temporaneo.
	return DirAccess.copy_absolute(_assoluto(percorso), _assoluto(_percorso_copia(percorso, 1)))


## `decodifica_contenuto` spento: solo la verifica. `numeri_interi`: il contenuto torna gia' con i numeri interi al loro tipo (come Js.interi), senza altre copie.
## Legge e controlla un file: {ok, errore, v, sha256, contenuto, futuro}. «futuro» = creato da una versione piu' recente (non si tocca).
static func _leggi_file(percorso: String, tipo: String, decodifica_contenuto: bool = true, numeri_interi: bool = false) -> Dictionary:
	var r: Dictionary = {"ok": false, "errore": "", "v": 0, "sha256": "", "contenuto": null, "futuro": false}
	if not FileAccess.file_exists(percorso):
		r["errore"] = "non c'è"
		return r
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(percorso)) != OK or not (json.data is Dictionary):
		r["errore"] = "il file è rovinato o incompleto"
		return r
	var d: Dictionary = json.data
	if d.get("formato") != FORMATO or d.get("tipo") != tipo or not d.has("contenuto") or not d.has("sha256"):
		r["errore"] = "non è un salvataggio di questo tipo"
		return r
	# l'impronta (vedi impronta()) si calcola sui numeri interi: se servono proprio quelli, o se il contenuto non serve, si normalizza in sede senza copiare tutto
	var normale: Variant = Js.interi(d["contenuto"], numeri_interi or not decodifica_contenuto)
	if str(d["sha256"]) != JSON.stringify(normale, "", true).sha256_text():
		r["errore"] = "l'impronta non torna: il file è stato modificato o danneggiato"
		return r
	r["ok"] = true
	r["v"] = int(d.get("v", 0))
	r["sha256"] = d["sha256"]
	if decodifica_contenuto:
		r["contenuto"] = decodifica(normale if numeri_interi else d["contenuto"], true)
	return r


## Legge un salvataggio: prova il file e poi le copie .bak1, .bak2, .bak3. migrazioni: {versione: Callable(contenuto) -> contenuto} (migra_da_N_a_N+1, pura).
## Ritorna {ok, contenuto, origine («principale» o «bak1»...), avviso, errore, futuro}. Un file di una versione futura non si usa e non si sostituisce con una copia.
static func leggi(tipo: String, percorso: String, versione_corrente: int, migrazioni: Dictionary = {}, numeri_interi: bool = false) -> Dictionary:
	var esito: Dictionary = {"ok": false, "contenuto": null, "origine": "", "avviso": "", "errore": "", "futuro": false}
	var candidati: Array = [[percorso, "principale"]]
	for n in range(1, COPIE + 1):
		candidati.append([_percorso_copia(percorso, n), "bak%d" % n])
	var primo_errore: String = ""
	for c in candidati:
		var r: Dictionary = _leggi_file(c[0], tipo, true, numeri_interi)
		if not r["ok"]:
			if primo_errore == "" and r["errore"] != "non c'è":
				primo_errore = "%s: %s" % [c[1], r["errore"]]
			continue
		if int(r["v"]) > versione_corrente:
			esito["futuro"] = true
			esito["errore"] = "Questo salvataggio è stato creato da una versione più recente del gioco (formato %d, questa conosce il %d): non viene aperto né modificato." % [int(r["v"]), versione_corrente]
			return esito
		var contenuto: Variant = r["contenuto"]
		var v: int = int(r["v"])
		while v < versione_corrente:
			if not migrazioni.has(v):
				esito["errore"] = "Manca la conversione del formato %d al %d." % [v, v + 1]
				return esito
			contenuto = (migrazioni[v] as Callable).call(contenuto)
			v += 1
		esito["ok"] = true
		esito["contenuto"] = contenuto
		esito["origine"] = c[1]
		if c[1] != "principale":
			esito["avviso"] = "Il salvataggio principale non si poteva leggere (%s): è stata recuperata una copia precedente (%s)." % [primo_errore, c[1]]
		return esito
	esito["errore"] = primo_errore if primo_errore != "" else "non c'è nessun salvataggio"
	return esito


## Legge solo la copia numero `n` (1 = quella prima dell'ultima scrittura): per tornare indietro quando lo chiede il giocatore. {ok, contenuto, errore}.
static func leggi_copia(tipo: String, percorso: String, versione_corrente: int, migrazioni: Dictionary = {}, n: int = 1, numeri_interi: bool = false) -> Dictionary:
	var r: Dictionary = _leggi_file(_percorso_copia(percorso, n), tipo, true, numeri_interi)
	if not r["ok"] or int(r["v"]) > versione_corrente:
		return {"ok": false, "contenuto": null, "errore": r["errore"] if not r["ok"] else "creata da una versione più recente del gioco"}
	var contenuto: Variant = r["contenuto"]
	for v in range(int(r["v"]), versione_corrente):
		if not migrazioni.has(v):
			return {"ok": false, "contenuto": null, "errore": "manca la conversione del formato"}
		contenuto = (migrazioni[v] as Callable).call(contenuto)
	return {"ok": true, "contenuto": contenuto, "errore": ""}


static func esiste(percorso: String) -> bool:
	if FileAccess.file_exists(percorso):
		return true
	for n in range(1, COPIE + 1):
		if FileAccess.file_exists(_percorso_copia(percorso, n)):
			return true
	return false


## Cancella il salvataggio e le sue copie (solo su richiesta esplicita del giocatore).
static func elimina(percorso: String) -> Error:
	for p in [percorso + ".tmp", percorso + ".rotto"] + range(COPIE, 0, -1).map(func(n: int) -> String: return _percorso_copia(percorso, n)) + [percorso]:
		if FileAccess.file_exists(p):
			var e: Error = DirAccess.remove_absolute(_assoluto(p))
			if e != OK:
				return e
	return OK


## Dopo la lettura JSON i numeri sono tutti decimali: i valori con parte intera esatta tornano `int` (la logica sta in Js.interi, nel nucleo, cosi' la usa anche il dominio).
static func interi(v: Variant) -> Variant:
	return Js.interi(v)
