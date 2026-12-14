class_name SalvataggioFile
extends RefCounted
## Esportare e importare i salvataggi con un file, per cambiare dispositivo. PWA: exportSave, readSaveBackup, importSave (50-schermate/04-club.js).
## Nel file: la carriera aperta, tutti gli slot e le altre modalita' (Ultimate Team contro il computer, Real player, Superpoteri, torneo, allenamento),
## come nella PWA. Il profilo online e le impostazioni restano sul dispositivo. I file della PWA non si importano (decisione di progetto).
## Il file e' un involucro di `Salvataggi` (impronta SHA-256) di tipo «esportazione»: docs/CONTRATTI.md, Salvataggi.

const TIPO: String = "esportazione"
const VERSIONE: int = 1
const NOME: String = "pixel-ultimate-backup.json"
const MASSIMO_BYTE: int = 20000000   # un file piu' grande non e' un nostro backup
const NON_VALIDO: String = "File non valido o incompatibile con questa versione."


## Le modalita' oltre alla carriera: [chiave nel file, nome per il giocatore, percorso, versione]. PWA: backupExtras.
static func _altre() -> Array:
	return [
		["ut", "Ultimate Team contro l’IA", ArchivioUt.percorso(ArchivioUt.TIPO_COMPUTER), UltimateTeam.UT_SAVE_V],
		["ut_real", "Collezione sfide online", ArchivioUt.percorso(ArchivioUt.TIPO_REAL), UltimateTeam.UT_SAVE_V],
		["ut_eroi", "Superpoteri", ArchivioUt.percorso(ArchivioUt.TIPO_EROI), ArchivioUt.VERSIONE_EROI],
		[ArchivioUt.TIPO_COSMETICI, "Skin e gemme", ArchivioUt.percorso(ArchivioUt.TIPO_COSMETICI), ArchivioUt.VERSIONE_COSMETICI],
		["torneo", "Torneo", Torneo.percorso, Torneo.SALVATAGGIO_V],
		["progressi", "Allenamento", Allenamento.percorso, Allenamento.SALVATAGGIO_V],
	]


## Scrive il file di backup in `percorso`. Ritorna OK o l'errore.
static func esporta(percorso: String) -> Error:
	if not CarrieraApp.attiva():
		return ERR_UNCONFIGURED
	if ArchivioUt.recupera_risultato() != OK or (UtApp.caricata() and UtApp.salva() != OK):
		return ERR_FILE_CANT_WRITE
	var slot: Dictionary = {}
	for n in range(1, ArchivioCarriera.SLOT + 1):
		if n == CarrieraApp.slot:
			slot[str(n)] = CarrieraApp.sv.d
		elif ArchivioCarriera.esiste(n):
			var c: Dictionary = ArchivioCarriera.carica(n)
			if not c["ok"]:
				return ERR_FILE_CANT_READ
			slot[str(n)] = (c["stato"] as StatoCarriera).d
	var altre: Dictionary = {}
	for a in _altre():
		var r: Dictionary = Salvataggi.leggi(a[0], a[2], a[3])
		if not r["ok"] and Salvataggi.esiste(a[2]):
			return ERR_FILE_CANT_READ
		if r["ok"]:
			altre[a[0]] = {"v": a[3], "dati": r["contenuto"]}
	var contenuto: Dictionary = {"carriera_v": StatoCarriera.SALVATAGGIO_V, "slot": CarrieraApp.slot, "slots": slot, "altre": altre}
	return Salvataggi.scrivi(TIPO, percorso, contenuto, VERSIONE)


## Legge e controlla un file di backup senza scrivere nulla nei salvataggi. Ritorna {ok, errore, slot, slots: {n: StatoCarriera}, altre: {chiave: dati}}.
static func leggi(percorso: String) -> Dictionary:
	var no: Dictionary = {"ok": false, "errore": NON_VALIDO, "slot": 0, "slots": {}, "altre": {}}
	# il percorso scelto sul telefono e' un indirizzo content://: si legge e si lavora su una copia
	var f: FileAccess = FileAccess.open(percorso, FileAccess.READ)
	if f == null or f.get_length() > MASSIMO_BYTE:
		return no
	var testo: String = f.get_as_text()
	f.close()
	return leggi_testo(testo)


static func leggi_testo(testo: String) -> Dictionary:
	var no: Dictionary = {"ok": false, "errore": NON_VALIDO, "slot": 0, "slots": {}, "altre": {}}
	if testo.is_empty() or testo.length() > MASSIMO_BYTE or testo.to_utf8_buffer().size() > MASSIMO_BYTE:
		return no
	var copia: String = Condivisione.cartella + "importato.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Condivisione.cartella))
	var w: FileAccess = FileAccess.open(copia, FileAccess.WRITE)
	if w == null:
		return no
	if not w.store_string(testo):
		w.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(copia))
		return no
	w.close()
	var r: Dictionary = Salvataggi.leggi(TIPO, copia, VERSIONE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copia))
	if not r["ok"] or r["origine"] != "principale" or not (r["contenuto"] is Dictionary):
		return no
	return _controlla(Js.interi(r["contenuto"]), no)


static func _controlla(d: Dictionary, no: Dictionary) -> Dictionary:
	if not (d.get("slots") is Dictionary) or not (d.get("slot") is int) or not (d.get("carriera_v") is int) or d["carriera_v"] > StatoCarriera.SALVATAGGIO_V:
		return no
	if not d.get("altre", {}) is Dictionary or d["carriera_v"] < 1:
		return no
	var tipi: Array = _altre().map(func(a: Array) -> String: return a[0])
	for k in d.get("altre", {}):
		if not tipi.has(k) or not d["altre"][k] is Dictionary:
			return no
	var slots: Dictionary = {}
	for k in d["slots"]:
		if not ["1", "2", "3"].has(str(k)):
			return no
		var c: Dictionary = ArchivioCarriera.stato_da_file(d["slots"][k], d["carriera_v"])
		if not c["ok"]:
			return no
		slots[int(str(k))] = c["stato"]
	if not slots.has(d["slot"]):
		return no
	var altre: Dictionary = {}
	for a in _altre():
		var voce: Variant = d.get("altre", {}).get(a[0])
		if voce == null:
			continue
		if not (voce is Dictionary) or not (voce.get("v") is int) or voce["v"] > a[3] or voce["v"] < 1 or not _forma_altra(a[0], voce.get("dati")):
			return no
		altre[a[0]] = voce
	return {"ok": true, "errore": "", "slot": d["slot"], "slots": slots, "altre": altre}


static func _forma_altra(chiave: String, d: Variant) -> bool:
	if not (d is Dictionary):
		return false
	match chiave:
		"torneo":
			if not (d.get("rounds") is Array and d.get("team") is String and d.get("size") in Torneo.DIMENSIONI and d.get("res") is Array and d.get("st") in ["play", "won", "out"]):
				return false
			var n: int = d["size"]
			var club: Array = Torneo.club()
			if not d.get("len") is int or not Durata.salvata_valida(d["len"]) or d["res"].size() != d["rounds"].size() - (1 if d["st"] == "play" else 0):
				return false
			for i in d["rounds"].size():
				var turno: Variant = d["rounds"][i]
				if n < 2 or not turno is Array or turno.size() != n or not turno.all(func(t: Variant) -> bool: return t is String and club.has(t)):
					return false
				if i < d["res"].size():
					var risultati: Variant = d["res"][i]
					if not risultati is Array or risultati.size() * 2 != n:
						return false
					for r in risultati:
						if not r is Array or r.size() != 2 or not r[0] is int or not r[1] is int:
							return false
				elif not turno.has(d["team"]):
					return false
				n = n >> 1
			return not d["rounds"].is_empty() and d["rounds"][0].has(d["team"])
		"progressi":
			return d.get("best") is Dictionary
		ArchivioUt.TIPO_COSMETICI:
			return d.get("skin_own") is Array and d.get("gemme") is int and d.get("kit") is Dictionary
		"ut_eroi":
			return d.get("hc") is Dictionary and d["hc"].values().all(func(n: Variant) -> bool: return n is int and n >= 0) and d.get("packs") is Array and d.get("coins") is int and d["coins"] >= 0 and d.get("stat") is Dictionary
	if not (d.get("col") is Array and d.get("sel") is Array and d.get("coins") is int and d["coins"] >= 0):
		return false
	if not d.get("packs", []) is Array or not d.get("stat", {}) is Dictionary or d["sel"].size() > 7:
		return false
	for carta in d["col"]:
		if not carta is Dictionary or not carta.get("s") is Dictionary or not carta.get("r") is String:
			return false
	for indice in d["sel"]:
		if not indice is int or d["sel"].count(indice) != 1 or indice < 0 or indice >= d["col"].size():
			return false
	return true


## I nomi delle altre modalita' presenti nel file.
static func nomi_altre(backup: Dictionary) -> Array:
	return _altre().filter(func(a: Array) -> bool: return backup["altre"].has(a[0])).map(func(a: Array) -> String: return a[1])


## Importa nello slot `destinazione` la carriera che era aperta quando si e' esportato; `tutti` = ogni slot del file nel suo posto.
## Ritorna l'errore ("" se riuscito). Le carriere sostituite restano tra le copie precedenti dello slot. PWA: importSave.
static func importa(backup: Dictionary, destinazione: int, tutti: bool, anche_altre: bool) -> String:
	if not backup.get("ok", false):
		return NON_VALIDO
	if tutti:
		destinazione = backup["slot"]
	if destinazione < 1 or destinazione > ArchivioCarriera.SLOT:
		return NON_VALIDO
	var da_scrivere: Dictionary = {}
	if tutti:
		da_scrivere.assign(backup["slots"])
	else:
		da_scrivere[destinazione] = backup["slots"][backup["slot"]]
	var fallito: String = "Import non riuscito. Controlla il file e lo spazio disponibile."
	var destinazioni: Array = [ArchivioCarriera.percorso_indice()]
	for n in da_scrivere:
		if not n is int or n < 1 or n > ArchivioCarriera.SLOT or not da_scrivere[n] is StatoCarriera:
			return NON_VALIDO
		if not ArchivioCarriera.stato_da_file(da_scrivere[n].d, StatoCarriera.SALVATAGGIO_V)["ok"]:
			return NON_VALIDO
		destinazioni.append(ArchivioCarriera.percorso(n))
	if anche_altre:
		if ArchivioUt.recupera_risultato() != OK:
			return fallito
		for a in _altre():
			if backup["altre"].has(a[0]):
				var voce: Variant = backup["altre"][a[0]]
				if not voce is Dictionary or not voce.get("v") is int or voce["v"] < 1 or voce["v"] > a[3] or not _forma_altra(a[0], voce.get("dati")):
					return NON_VALIDO
				destinazioni.append(a[2])
	if not _proteggi(destinazioni):
		return fallito
	if not _scrivi(da_scrivere, backup, anche_altre) or Salvataggi.elimina(_registro()) != OK:
		recupera()
		return fallito
	_pulisci()
	if anche_altre:
		UtApp.chiudi()
		Torneo.errore_salvataggio = OK
		Torneo.carica()
		Allenamento.carica()
	CarrieraApp.chiudi()
	var aperta: Dictionary = CarrieraApp.apri(destinazione)
	return "" if aperta["ok"] else fallito


static func _scrivi(slot: Dictionary, backup: Dictionary, altre: bool) -> bool:
	for n in slot:
		if ArchivioCarriera.salva(slot[n], n) != OK:
			return false
	if altre:
		for a in _altre():
			if backup["altre"].has(a[0]):
				var voce: Dictionary = backup["altre"][a[0]]
				if Salvataggi.scrivi(a[0], a[2], voce["dati"], voce["v"]) != OK:
					return false
	return true


## Il registro contiene solo indici della lista locale. Nessun percorso proviene dal backup.
static func _registro() -> String:
	return ArchivioCarriera.cartella + "importazione.json"


static func _percorsi() -> Array:
	var lista: Array = [ArchivioCarriera.percorso_indice()]
	for n in range(1, ArchivioCarriera.SLOT + 1):
		lista.append(ArchivioCarriera.percorso(n))
	for a in _altre():
		lista.append(a[2])
	return lista


static func _pulisci() -> void:
	for file in _percorsi():
		for suffisso in ["", ".bak1", ".bak2", ".bak3", ".rotto"]:
			var copia: String = file + suffisso + ".prima"
			if FileAccess.file_exists(copia):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(copia))


static func _proteggi(destinazioni: Array) -> bool:
	if not recupera():
		return false
	var stato: Dictionary = {}
	var lista: Array = _percorsi()
	for file in destinazioni:
		var esistenti: Array = []
		stato[str(lista.find(file))] = esistenti
		for suffisso in ["", ".bak1", ".bak2", ".bak3", ".rotto"]:
			var nome: String = ProjectSettings.globalize_path(file + suffisso)
			if DirAccess.dir_exists_absolute(nome):
				return false
			if FileAccess.file_exists(nome):
				if DirAccess.copy_absolute(nome, nome + ".prima") != OK or FileAccess.get_sha256(nome) != FileAccess.get_sha256(nome + ".prima"):
					return false
				esistenti.append(suffisso)
	return Salvataggi.scrivi("importazione", _registro(), stato, 1) == OK


## Un arresto a metà importazione equivale a un annullamento, anche alla riapertura.
static func recupera() -> bool:
	if not FileAccess.file_exists(_registro()):
		return true
	var r: Dictionary = Salvataggi.leggi("importazione", _registro(), 1)
	if not r["ok"] or not r["contenuto"] is Dictionary:
		return false
	var lista: Array = _percorsi()
	for k in r["contenuto"]:
		if not str(k).is_valid_int() or int(k) < 0 or int(k) >= lista.size() or not r["contenuto"][k] is Array:
			return false
		for suffisso in ["", ".bak1", ".bak2", ".bak3", ".rotto"]:
			var nome: String = ProjectSettings.globalize_path(lista[int(k)] + suffisso)
			if r["contenuto"][k].has(suffisso):
				if FileAccess.file_exists(nome + ".prima") and DirAccess.rename_absolute(nome + ".prima", nome) != OK:
					return false
				if not FileAccess.file_exists(nome):
					return false
			elif FileAccess.file_exists(nome) and DirAccess.remove_absolute(nome) != OK:
				return false
	if Salvataggi.elimina(_registro()) != OK:
		return false
	_pulisci()
	return true
