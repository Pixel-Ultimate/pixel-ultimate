class_name Riferimenti
extends RefCounted
## Legge i riferimenti (tests/riferimenti/*.json): le uscite del gioco salvate, contro cui i test controllano che nulla cambi per sbaglio.
## Sono nati dalla PWA durante il porting; ora li mantiene Godot. Dopo una modifica VOLUTA si rigenerano con `npm run riferimenti`, poi si controlla il diff.
## Stesso formato dei dati: decimali come bit esatti, interi come int (la decodifica e' quella di Dati).

static var _rigenera: bool = OS.get_environment("RIGENERA_RIFERIMENTI") == "1"
static var _aperti: Dictionary = {}   # nome -> dati letti (solo quando si rigenera)
static var _cambi: Dictionary = {}    # nome -> [[percorso, valore], ...]


static func carica(nome: String) -> Variant:
	var testo: String = FileAccess.get_file_as_string("res://tests/riferimenti/%s.json" % nome)
	var json: JSON = JSON.new()
	if testo.is_empty() or json.parse(testo) != OK:
		push_error("Riferimento non leggibile: " + nome)
		return null
	var dati: Variant = Dati.decodifica((json.data as Dictionary)["dati"])
	if _rigenera:
		_aperti[nome] = dati
	return dati


## Il confronto di un valore con quello salvato in `dove[chiave]`. Quando si rigenera, un valore diverso viene annotato e conta come uguale.
static func conferma(ottenuto: Variant, dove: Variant, chiave: Variant) -> bool:
	var salvato: Variant = dove.get(chiave) if dove is Dictionary else dove[chiave]
	if uguali(ottenuto, salvato):
		return true
	return _rigenera and _annota(ottenuto, dove, chiave)


## Come `prima_differenza`, ma sul valore salvato in `dove[chiave]`: "" se uguali (o se si rigenera e il valore nuovo e' annotato).
static func differenza(ottenuto: Variant, dove: Variant, chiave: Variant, ignora_radice: Array = [], percorso: String = "") -> String:
	var salvato: Variant = dove.get(chiave) if dove is Dictionary else dove[chiave]
	var d: String = prima_differenza(ottenuto, salvato, ignora_radice, percorso)
	if d != "" and _rigenera and _annota(ottenuto, dove, chiave):
		return ""
	return d


static func _annota(ottenuto: Variant, dove: Variant, chiave: Variant) -> bool:
	for nome: String in _aperti:
		var percorso: Variant = _percorso(_aperti[nome], dove, [])
		if percorso != null:
			var nuovo: Variant = ottenuto.duplicate(true) if ottenuto is Array or ottenuto is Dictionary else ottenuto
			if not _cambi.has(nome):
				_cambi[nome] = []
			_cambi[nome].append([percorso + [chiave], nuovo])
			return true
	return false   # il contenitore non viene da un file: il confronto resta fallito


static func _percorso(nodo: Variant, cercato: Variant, finora: Array) -> Variant:
	if is_same(nodo, cercato):
		return finora
	var chiavi: Array = (nodo as Dictionary).keys() if nodo is Dictionary else (range((nodo as Array).size()) if nodo is Array else [])
	for k in chiavi:
		var p: Variant = _percorso(nodo[k], cercato, finora + [k])
		if p != null:
			return p
	return null


## Riscrive i file con i valori annotati, partendo da una lettura pulita (le prove possono aver modificato quella in uso).
static func salva() -> void:
	for nome: String in _cambi:
		var file: String = "res://tests/riferimenti/%s.json" % nome
		var tutto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
		var dati: Variant = Dati.decodifica(tutto["dati"])
		for c: Array in _cambi[nome]:
			var nodo: Variant = dati
			var percorso: Array = c[0]
			for i in percorso.size() - 1:
				nodo = nodo[percorso[i]]
			nodo[percorso.back()] = c[1]
		tutto["dati"] = _codifica(dati)
		var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
		f.store_string(JSON.stringify(_interi(tutto), " ", false) + "\n")
		print("riferimento rigenerato: %s (%d valori)" % [file, _cambi[nome].size()])


static func _codifica(x: Variant) -> Variant:
	if x is float:
		if x == floorf(x) and absf(x) < 9.0e15:
			return int(x)
		var b: PackedByteArray = PackedByteArray()
		b.resize(8)
		b.encode_double(0, x)
		b.reverse()
		return "f:" + b.hex_encode()
	if x is Dictionary:
		var d: Dictionary = {}
		for k in x:
			d[k] = _codifica(x[k])
		return d
	if typeof(x) >= TYPE_ARRAY:
		var a: Array = []
		for v in x:
			a.append(_codifica(v))
		return a
	return x


## La parte fuori da «dati» torna dal JSON con i numeri decimali: gli interi si riscrivono senza virgola.
static func _interi(x: Variant) -> Variant:
	if x is float and x == floorf(x):
		return int(x)
	if x is Dictionary:
		for k in x:
			x[k] = _interi(x[k])
	elif x is Array:
		for i in (x as Array).size():
			x[i] = _interi(x[i])
	return x


static func da_bit(esadecimale: String) -> float:
	return Dati.da_bit(esadecimale)


## Uguaglianza «alla JavaScript»: 1 e 1.0 sono lo stesso numero (nel file dei riferimenti un decimale con valore intero e' scritto come intero),
## liste e dizionari si confrontano in profondita'. Per il resto stretta: tipi diversi (testo contro numero) sono diversi.
static func uguali(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b) or (is_nan(float(a)) and is_nan(float(b)))
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not uguali(a[i], b[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k in a:
			if not (b as Dictionary).has(k) or not uguali(a[k], b[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


## Il primo campo diverso tra due strutture (con il percorso), "" se uguali. `ignora_radice`: chiavi della radice da non guardare. Un campo assente e uno null sono lo stesso; uno in piu' e' una differenza.
static func prima_differenza(a: Variant, b: Variant, ignora_radice: Array = [], percorso: String = "") -> String:
	if a is Dictionary and b is Dictionary:
		for k in b:
			if percorso == "" and ignora_radice.has(k):
				continue
			var d: String = prima_differenza(a.get(k), b[k], ignora_radice, percorso + "/" + str(k))
			if d != "":
				return d
		for k in a:
			if percorso == "" and ignora_radice.has(k):
				continue
			if not b.has(k) and a[k] != null:
				return "%s/%s in piu'" % [percorso, str(k)]
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: %d elementi invece di %d" % [percorso, a.size(), b.size()]
		for i in a.size():
			var d2: String = prima_differenza(a[i], b[i], ignora_radice, percorso + "[%d]" % i)
			if d2 != "":
				return d2
		return ""
	if not uguali(a, b):
		return "%s: %s invece di %s" % [percorso, str(a).left(100), str(b).left(100)]
	return ""
